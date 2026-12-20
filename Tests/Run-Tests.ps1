# 建置並執行全部自動測試。請先建置同組態的 PCMan (Sgr66Tests 會讀取它的選單資源)。
# 人工測試站與需要開啟 PCMan 的測試不在此列，見 Tests/README.md。
param([ValidateSet('Debug', 'Release')][string]$Configuration = 'Release')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { throw '找不到 vswhere.exe，請確認已安裝 Visual Studio。' }
$msbuild = & $vswhere -latest -products * -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' |
    Select-Object -First 1
if (-not $msbuild) { throw '找不到 MSBuild。' }

$failed = @()
Push-Location $root
try {
    foreach ($project in Get-ChildItem (Join-Path $PSScriptRoot '*.vcxproj')) {
        $name = $project.BaseName
        Write-Host "== $name"
        & $msbuild $project.FullName "/p:Configuration=$Configuration" /p:Platform=Win32 /m /v:minimal /nologo
        if ($LASTEXITCODE) { $failed += "$name (建置失敗)"; continue }
        $arguments = @(if ($name -eq 'WindowsTerminalRowTests') { 'Lite/Data' })
        & (Join-Path $PSScriptRoot "bin\$Configuration\$name.exe") @arguments
        if ($LASTEXITCODE) { $failed += "$name (結束碼 $LASTEXITCODE)" }
    }
    foreach ($name in 'Test-ColorClipboard', 'Test-TerminalBoundaryFixture', 'Test-Sgr66Fixture') {
        Write-Host "== $name"
        try { & (Join-Path $PSScriptRoot "$name.ps1") } catch { $failed += "$name ($_)" }
    }
}
finally { Pop-Location }

if ($failed) { throw "測試未通過：$($failed -join '、')" }
Write-Host '全部測試通過。'
