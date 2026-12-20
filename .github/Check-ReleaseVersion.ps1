# 發布前檢查：tag 的日期必須與 Version_Set_Lite.bat、changelog.txt 最新一版相同
param([Parameter(Mandatory)][string]$Tag)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

if ($Tag -notmatch '^(\d{8})(v\d+)?$') { throw "tag「$Tag」格式不符，應為 20261206 或 20261206v2。" }
$date = $Matches[1]

$set = [IO.File]::ReadAllText((Join-Path $root 'Version_Set_Lite.bat'))
$parts = foreach ($name in 'MajorVersion', 'MinorVersion', 'PatchLevel') {
    if ($set -notmatch "(?m)^SET $name=(\d+)") { throw "Version_Set_Lite.bat 找不到 $name。" }
    [int]$Matches[1]
}
$version = '{0}{1:D2}{2:D2}' -f $parts
if ($version -ne $date) { throw "tag 是 $date，但 Version_Set_Lite.bat 的版本是 $version。" }

$log = [IO.File]::ReadAllText((Join-Path $root 'Lite/Data/changelog.txt'))
if ($log -notmatch '^(\d{4})/(\d{2})/(\d{2}):') { throw 'changelog.txt 第一行不是版本日期。' }
$latest = $Matches[1] + $Matches[2] + $Matches[3]
if ($latest -ne $date) { throw "tag 是 $date，但 changelog.txt 最新一版是 $latest。" }

Write-Host "版本一致：$date"
