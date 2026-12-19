[CmdletBinding()]
param(
    [ValidateSet('Windows', 'Android')][string]$Platform = 'Windows',
    [ValidateSet('observed', 'cold', 'dashboard', 'groups', 'speed', 'background', 'minimized',
        'tray', 'resume', 'pages', 'theme', 'soak')][string]$Scenario = 'observed',
    [ValidateRange(1, 86400)][int]$Seconds = 60,
    [ValidateRange(1, 600)][int]$Interval = 2,
    [ValidatePattern('^\d+\.\d+\.\d+\.\d+$')][string]$Version,
    [ValidatePattern('^[0-9a-f]{7,40}$')][string]$Commit,
    [ValidatePattern('^[0-9a-f]{7,40}$')][string]$Core,
    [ValidateSet('unknown', 'debug', 'profile', 'release')][string]$Mode = 'unknown',
    [ValidateRange(1, 1000)][int]$RefreshHz,
    [ValidateRange(0, 10000000)][Nullable[int]]$Groups,
    [ValidateRange(0, 10000000)][Nullable[int]]$Nodes,
    [ValidateRange(0, 10000000)][Nullable[int]]$Rules,
    [ValidateRange(0, 10000000)][Nullable[int]]$Connections
)

function ConvertFrom-NikkiMemInfo([string]$Dump) {
    $pss = [regex]::Match($Dump, '(?m)^\s*TOTAL(?: PSS:)?\s+(\d+)\b')
    if (!$pss.Success) { throw 'Missing process PSS' }
    $result = @{ pssKiB = [long]$pss.Groups[1].Value }
    foreach ($key in 'Native Heap', 'Graphics', 'Java Heap') {
        $value = [regex]::Match($Dump, "(?m)^\s*$key\s*:\s*(\d+)\b")
        if ($value.Success) { $result[$key.Replace(' ', '') + 'KiB'] = [long]$value.Groups[1].Value }
    }
    return $result
}

function Get-NikkiAndroidSample {
    $name = 'com.sqlpxc.nikkiclash'
    $app = (adb shell pidof $name 2>$null | Out-String).Trim()
    if (!$app -and $LASTEXITCODE -eq 1) { return }
    if ($LASTEXITCODE -or $app -notmatch '^\d+$') { throw 'Android process unavailable or ambiguous' }
    $dump = adb shell dumpsys meminfo $app 2>$null | Out-String
    if ($LASTEXITCODE) { throw 'Android memory query failed' }
    $owner = (adb shell pidof $name 2>$null | Out-String).Trim()
    if ($LASTEXITCODE -or $app -ne $owner) { throw 'Process changed during measurement' }
    @{ role = 'Shared'; identity = $app; values = ConvertFrom-NikkiMemInfo $dump }
}

function Get-NikkiDesktopSamples {
    $names = @{
        'NikkiClash.exe' = 'UI'
        'NikkiClashCore.exe' = 'Core'
        'NikkiClashHelperService.exe' = 'Helper'
    }
    $filter = ($names.Keys | ForEach-Object { "Name='$_'" }) -join ' OR '
    $fields = 'Name', 'ProcessId', 'CreationDate', 'WorkingSetSize', 'PrivatePageCount',
        'KernelModeTime', 'UserModeTime', 'HandleCount'
    foreach ($item in (Get-CimInstance Win32_Process -Filter $filter -Property $fields -ErrorAction Stop)) {
        $ticks = if ($null -ne $item.KernelModeTime -and $null -ne $item.UserModeTime) {
            [long]$item.KernelModeTime + [long]$item.UserModeTime
        }
        @{
            role = $names[$item.Name]
            identity = "$($item.ProcessId)/$($item.CreationDate.Ticks)"
            ticks = $ticks
            values = @{
                workingSetBytes = $item.WorkingSetSize
                privateBytes = $item.PrivatePageCount
                handles = $item.HandleCount
            }
        }
    }
}

function Get-NikkiSampleRows([string[]]$Roles, [object[]]$Samples, [hashtable]$Previous,
                             [double]$At, [bool]$Failed) {
    foreach ($role in $Roles) {
        $items = @($Samples | Where-Object { $_.role -eq $role })
        $row = [ordered]@{ second = [math]::Round($At, 3); role = $role }
        if ($Failed -or $items.Count -ne 1) {
            $row.status = if ($Failed) { 'unavailable' } elseif (!$items.Count) { 'absent' } else { 'ambiguous' }
            $Previous.Remove($role)
        } else {
            $item = $items[0]
            $prior = $Previous[$role]
            $same = $prior -and $prior.identity -eq $item.identity
            $row.status = if (!$prior) { 'first' } elseif ($same) { 'ok' } else { 'restarted' }
            foreach ($key in $item.values.Keys) { $row[$key] = $item.values[$key] }
            if ($same -and $At -gt $prior.at -and $null -ne $prior.ticks -and
                $null -ne $item.ticks -and $item.ticks -ge $prior.ticks) {
                $cpu = ($item.ticks - $prior.ticks) / 1e7
                $row.cpuSeconds = [math]::Round($cpu, 6)
                $row.cpuOneCorePct = [math]::Round(100 * $cpu / ($At - $prior.at), 3)
            }
            $Previous[$role] = @{ identity = $item.identity; ticks = $item.ticks; at = $At }
        }
        [pscustomobject]$row
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }
$ErrorActionPreference = 'Stop'
$android = $Platform -eq 'Android'
if ($android) {
    if (!(Get-Command adb -ErrorAction SilentlyContinue)) { throw 'Requires adb and one authorized Android device' }
    $system = (adb shell getprop ro.build.version.sdk 2>$null | Out-String).Trim()
    if ($LASTEXITCODE -or $system -notmatch '^\d+$') { throw 'Select one authorized device first' }
    $system = 'API ' + $system
    $roles = @('Shared')
} else {
    if (!$IsWindows) { throw 'Windows samples require PowerShell 7 on Windows' }
    $system = [Environment]::OSVersion.Version.ToString()
    $roles = 'UI', 'Core', 'Helper'
}
$previous = @{}
$clock = [Diagnostics.Stopwatch]::StartNew()
$offsets = if ($android -and $Scenario -eq 'background') {
    0, 2, 15, 60
} else {
    for ($i = 0; $i -lt $Seconds; $i += $Interval) { $i }
    $Seconds
}
$rows = foreach ($offset in $offsets) {
    $delay = [int](1000 * $offset - $clock.Elapsed.TotalMilliseconds)
    if ($delay -gt 0) { Start-Sleep -Milliseconds $delay }
    $failed = $false
    $at = $clock.Elapsed.TotalSeconds
    try {
        $samples = if ($android) { Get-NikkiAndroidSample } else { Get-NikkiDesktopSamples }
    } catch {
        $failed = $true
        $samples = @()
    }
    Get-NikkiSampleRows $roles @($samples) $previous $at $failed
}
[ordered]@{
    platform = $Platform
    system = $system
    source = if ($android) { 'dumpsys meminfo' } else { 'Win32_Process' }
    logicalProcessors = if (!$android) { [Environment]::ProcessorCount }
    refreshHz = if ($RefreshHz) { $RefreshHz }
    scenario = $Scenario
    version = $Version
    commit = $Commit
    core = $Core
    mode = $Mode
    workload = @{ groups = $Groups; nodes = $Nodes; rules = $Rules; connections = $Connections }
    offsets = $offsets
    samples = @($rows)
} | ConvertTo-Json -Depth 5 -Compress
if (!($rows | Where-Object { $_.status -in 'ok', 'first', 'restarted' })) {
    throw 'No usable samples. Check process visibility and permissions.'
}
