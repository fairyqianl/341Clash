$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_KIND -ne 'github-hosted' -or !$IsWindows) {
    throw 'Requires a disposable hosted Windows runner'
}

function Invoke-NikkiInstaller([string]$File, [string[]]$Options) {
    $arguments = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-') + $Options
    $proc = Start-Process -FilePath (Resolve-Path -LiteralPath $File).Path -ArgumentList $arguments -WindowStyle Hidden -PassThru -Wait
    if ($proc.ExitCode -ne 0) { throw "Installer exit code $($proc.ExitCode)" }
}

$stage = Join-Path $env:RUNNER_TEMP 'nikki-package-check'
$target = Join-Path $stage 'installed'
$zip = Join-Path $stage 'portable'
$prefix = "dist/NikkiClash-$env:VERSION_NO_V-windows-amd64"
$key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\9E4A2D18-7B3F-4C6E-A195-3D8F6B2E40C7_is1'
$uninstaller = Join-Path $target 'unins000.exe'
if ((Test-Path -LiteralPath $key) -or (Test-Path -LiteralPath $stage)) { throw 'Not a fresh runner' }
New-Item -ItemType Directory -Path $stage | Out-Null
Expand-Archive -LiteralPath "$prefix-portable.zip" -DestinationPath $zip
$apps = @(Get-ChildItem -LiteralPath $zip -Recurse -File -Filter NikkiClash.exe)
if ($apps.Count -ne 1) { throw 'Invalid portable app layout' }
$root = $apps[0].DirectoryName
if (Test-Path -LiteralPath (Join-Path $root 'unins000.exe')) { throw 'Unexpected portable uninstaller' }
$destination = '/DIR="' + $target + '"'
if ($env:GITHUB_REF -eq 'refs/heads/codex/nikki-concord-096') {
    $old = Join-Path $stage 'baseline.exe'
    $url = "$env:GITHUB_SERVER_URL/$env:GITHUB_REPOSITORY/releases/download/v0.9.5.5/NikkiClash-0.9.5.5-windows-amd64-setup.exe"
    Invoke-WebRequest -Uri $url -OutFile $old -MaximumRetryCount 2
    if ((Get-FileHash -LiteralPath $old).Hash -ne '9cdf566488a2a2910ff9a40acb113fb38ee54ada729f0258d595d9132a2d1cde') {
        throw 'Unexpected v0.9.5.5 installer digest'
    }
    Invoke-NikkiInstaller $old @($destination)
    if ((Get-ItemProperty -LiteralPath $key).DisplayVersion -ne '0.9.5.5') { throw 'Missing baseline install' }
    Write-Output '::notice::Verified v0.9.5.5 install before in-place upgrade'
}
Invoke-NikkiInstaller "$prefix-setup.exe" @($destination)
if ((Get-ItemProperty -LiteralPath $key).DisplayVersion -ne $env:VERSION_NO_V -or !(Test-Path -LiteralPath $uninstaller)) {
    throw 'Installer did not register the four-part version and uninstaller'
}
$bundle = (Resolve-Path 'build/windows/x64/runner/Release').Path
$files = Get-ChildItem -LiteralPath $bundle -Recurse -File
foreach ($file in $files) {
    $name = [IO.Path]::GetRelativePath($bundle, $file.FullName)
    $digest = (Get-FileHash -LiteralPath $file.FullName).Hash
    foreach ($dir in @($root, $target)) {
        if ((Get-FileHash -LiteralPath (Join-Path $dir $name)).Hash -ne $digest) { throw "Package mismatch $name" }
    }
}
Invoke-NikkiInstaller $uninstaller @()
if ((Test-Path -LiteralPath $key) -or (Test-Path -LiteralPath (Join-Path $target 'NikkiClash.exe'))) {
    throw 'Uninstall did not remove NikkiClash'
}
Write-Output "::notice::Validated $($files.Count) Windows files in both packages, version $env:VERSION_NO_V and silent uninstall"
