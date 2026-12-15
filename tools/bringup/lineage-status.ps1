# lineage-status.ps1 - snapshot of the Quest 1 LineageOS bring-up over adb.
# Usage:  .\lineage-status.ps1            (one snapshot)
#         .\lineage-status.ps1 -Loop -Interval 30
# Output: ports\lineageos\logs\test19-live\<timestamp>\ (screen.png, status.txt) + summary.log
param(
    [switch]$Loop,
    [int]$Interval = 30,
    [string]$Serial = '<HEADSET_SERIAL>',
    [string]$Tag = ''
)

$root   = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$adb    = Join-Path $root 'tools\platform-tools\adb.exe'
$outDir = Join-Path $root 'ports\lineageos\logs\test19-live'
New-Item -ItemType Directory -Force $outDir | Out-Null

function Invoke-Adb { & $adb -s $Serial @args 2>&1 | Out-String }

function Save-Snapshot {
    $ts   = Get-Date -Format 'yyyyMMdd-HHmmss'
    $name = if ($Tag) { "$ts-$Tag" } else { $ts }
    $dir  = Join-Path $outDir $name
    New-Item -ItemType Directory -Force $dir | Out-Null

    $state = (& $adb -s $Serial get-state 2>&1 | Out-String).Trim()
    if ($state -ne 'device') {
        $line = "$ts  adb=$state (headset not reachable)"
        Add-Content (Join-Path $outDir 'summary.log') $line
        Write-Host $line -ForegroundColor Yellow
        return
    }

    # Screenshot: write on device, pull (never redirect binary through PowerShell)
    Invoke-Adb shell 'screencap -p /sdcard/lstatus.png' | Out-Null
    Invoke-Adb pull /sdcard/lstatus.png (Join-Path $dir 'screen.png') | Out-Null

    $focus  = (Invoke-Adb shell 'dumpsys window | grep mCurrentFocus').Trim()
    $boot   = (Invoke-Adb shell 'getprop sys.boot_completed').Trim()
    $uptime = (Invoke-Adb shell 'uptime').Trim()
    $gles   = (Invoke-Adb shell 'dumpsys SurfaceFlinger | grep GLES').Trim()
    $rend   = (Invoke-Adb shell 'getprop debug.hwui.renderer').Trim()
    $batt   = (Invoke-Adb shell 'dumpsys battery | grep -e level -e temperature -e status').Trim()
    $crash  = Invoke-Adb shell 'logcat -d -b crash -t 50'
    # no double quotes inside device commands (PowerShell 5.1 mangles them for native exes)
    $therm  = Invoke-Adb shell 'for z in /sys/class/thermal/thermal_zone*; do echo $(cat $z/type 2>/dev/null) $(cat $z/temp 2>/dev/null); done'
    $rpm    = (Invoke-Adb shell 'cat /sys/devices/oculus,fan/hwmon/hwmon*/pwm1').Trim()
    $fan    = "pwm1: $rpm`n" + (Invoke-Adb shell 'for f in $(find /sys -iname \*fan\* 2>/dev/null | head -20); do if [ -f $f ]; then echo $f = $(cat $f 2>/dev/null); else echo $f; fi; done')

    $report = @"
time:      $ts
boot:      $boot
uptime:    $uptime
renderer:  '$rend'
focus:     $focus
gles:      $gles
battery:
$batt

== thermal zones (type temp) ==
$therm
== fan nodes ==
$fan
== crash buffer (last 50) ==
$crash
"@
    Set-Content -Encoding utf8 (Join-Path $dir 'status.txt') $report

    # Hottest zone for the summary (values are milli-degC on this kernel)
    $hot = $therm -split "`n" | ForEach-Object {
        $p = $_.Trim() -split ' '
        if ($p.Count -ge 2 -and $p[-1] -match '^-?\d+$') { [pscustomobject]@{ T = $p[0]; V = [int]$p[-1] } }
    } | Sort-Object V -Descending | Select-Object -First 1
    $hotTxt = if ($hot) { '{0}={1:N1}C' -f $hot.T, ($hot.V / 1000) } else { 'n/a' }
    $lvl    = if ($batt -match 'level:\s*(\d+)') { $Matches[1] + '%' } else { '?' }
    $fo     = if ($focus -match '\s(\S+)\}') { $Matches[1] } else { $focus }
    $crashN = ([regex]::Matches($crash, 'FATAL EXCEPTION|Abort message|signal \d+')).Count

    $line = "$ts  boot=$boot  focus=$fo  batt=$lvl  hot=$hotTxt  fan=$($rpm -replace 'RPM: ','')rpm  crashHits=$crashN  -> $name"
    Add-Content (Join-Path $outDir 'summary.log') $line
    Write-Host $line
}

do {
    Save-Snapshot
    if ($Loop) { Start-Sleep -Seconds $Interval }
} while ($Loop)
