# wiz-step.ps1 - optional input action, then screenshot + list of on-screen texts/clickables.
# Usage: .\wiz-step.ps1 -Name 01-welcome [-Tap 'X Y'] [-Key KEYCODE]
param([string]$Name = 'step', [string]$Tap = '', [string]$Key = '', [int]$Wait = 4)
$root = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$adb  = Join-Path $root 'tools\platform-tools\adb.exe'
$dir  = Join-Path $root 'ports\lineageos\logs\test19-live\wizard'
New-Item -ItemType Directory -Force $dir | Out-Null
if ($Tap) { & $adb shell "input tap $Tap"; Start-Sleep $Wait }
if ($Key) { & $adb shell "input keyevent $Key"; Start-Sleep $Wait }
& $adb shell 'screencap -p /sdcard/wiz.png' | Out-Null
& $adb pull /sdcard/wiz.png (Join-Path $dir "$Name.png") | Out-Null
& $adb shell 'uiautomator dump /sdcard/ui.xml' | Out-Null
& $adb pull /sdcard/ui.xml (Join-Path $dir "$Name.xml") | Out-Null
(& $adb shell 'dumpsys window | grep mCurrentFocus' | Out-String).Trim()
[xml]$x = Get-Content (Join-Path $dir "$Name.xml") -Raw
$x.SelectNodes('//node') | Where-Object { $_.text -or ($_.clickable -eq 'true') -or $_.'content-desc' } |
    ForEach-Object { '{0,-40} {1,-25} click={2} chk={3} {4}' -f ($_.text + ' ' + $_.'content-desc').Trim(), ($_.'resource-id' -replace '.*:id/',''), $_.clickable, $_.checked, $_.bounds }
