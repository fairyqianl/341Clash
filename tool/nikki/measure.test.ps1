$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'measure.ps1')

$memory = ConvertFrom-NikkiMemInfo "    Native Heap:    110`n    Graphics:        20`n    TOTAL PSS:     1200  TOTAL RSS: 3000"
if ($memory.pssKiB -ne 1200 -or $memory.NativeHeapKiB -ne 110 -or $memory.GraphicsKiB -ne 20) {
    throw 'Wrong PSS fields'
}
if ((ConvertFrom-NikkiMemInfo 'TOTAL 321 99').pssKiB -ne 321) { throw 'Legacy total' }
$rejected = $false
try { ConvertFrom-NikkiMemInfo 'Permission Denial' } catch { $rejected = $true }
if (!$rejected) { throw 'Permission errors cannot be zero PSS' }

$previous = @{}
$item = @{ identity = 'first-secret'; role = 'UI'; ticks = 10000000; values = @{ handles = 3 } }
$first = Get-NikkiSampleRows 'UI' @($item) $previous 0 $false
if ($first.status -ne 'first' -or $first.handles -ne 3 -or $null -ne $first.cpuOneCorePct) { throw 'First sample' }
$item.ticks = 15000000
$next = Get-NikkiSampleRows 'UI' @($item) $previous 2 $false
if ($next.cpuOneCorePct -ne 25 -or $next.cpuSeconds -ne 0.5) { throw 'CPU delta' }
if (($next | ConvertTo-Json) -match 'secret|identity|ticks') { throw 'Private fields exposed' }
$item.identity = 'second'
$item.ticks = 20000000
$restart = Get-NikkiSampleRows 'UI' @($item) $previous 4 $false
if ($restart.status -ne 'restarted' -or $null -ne $restart.cpuSeconds) { throw 'Restart' }
if ((Get-NikkiSampleRows 'UI' @($item, $item) $previous 6 $false).status -ne 'ambiguous') { throw 'Multiple' }
if ((Get-NikkiSampleRows 'UI' @() $previous 8 $false).status -ne 'absent') { throw 'Missing' }
if ((Get-NikkiSampleRows 'UI' @() $previous 10 $true).status -ne 'unavailable') { throw 'Unavailable' }
if ((Get-NikkiSampleRows 'UI' @($item) $previous 12 $false).status -ne 'first') { throw 'Gap' }
'PSS fields, CPU deltas, restarts, missing and ambiguous processes, permissions and redaction passed'
