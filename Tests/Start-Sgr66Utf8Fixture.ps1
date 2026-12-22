# Loopback-only UTF-8 SGR 66 display/copy test. No login, credentials or payload log.
# Several PCMan windows can stay connected, so an old and a new build can be compared.
param(
    [ValidateRange(1024,65535)][int]$Port = 22367,
    # PCMan.exe files to start and connect, e.g. an old and a new build.
    [string[]]$Launch = @(),
    [ValidateRange(1,1440)][int]$Minutes = 60
)
$ErrorActionPreference = 'Stop'
$esc = [char]27
$utf8 = [Text.UTF8Encoding]::new($false)
$latin1 = [Text.Encoding]::GetEncoding(28591)
$names = @{}

# Colors are complete SGR parameter lists. The "expected" samples use ordinary
# single-color ASCII, so they are correct in every build.
function Get-Dual([string]$Left, [string]$Right, [string]$Text) {
    return "${esc}[0;${Left};66;0;${Right}m${Text}${esc}[m"
}
function Get-Sample([string]$Left, [string]$Right) {
    return "${esc}[0;${Left}m##${esc}[0;${Right}m##${esc}[m"
}
function Get-Screen([string]$Name) {
    $rows = [Collections.Generic.List[string]]::new()
    $rows.Add("${esc}[0m${esc}[2J${esc}[1;1HUTF-8 一字雙色測試：${Name}")
    $rows.Add("${esc}[2;1H每列的中文字，左半與右半應和「預期」的 ## ## 同色")
    $row = 4
    foreach ($case in @(
        @('1 白／黃', '1;37', '1;33', '中'),
        @('2 紅／綠', '31', '32', '文'),
        @('3 不同底色', '1;37;44', '1;33;41', '字'),
        @('4 左半閃爍', '5;1;31', '1;32', '閃'),
        @('5 右半閃爍', '1;31', '5;1;32', '爍'),
        @('6 單色對照', '1;36', '1;36', '單')
    )) {
        $rows.Add("${esc}[${row};1H$($case[0])${esc}[${row};18H$(Get-Dual $case[1] $case[2] $case[3])" +
            "${esc}[${row};24H預期 $(Get-Sample $case[1] $case[2])")
        $row++
    }
    $rows.Add("${esc}[10;1H7 連續漸層${esc}[10;18H" + (Get-Dual '31' '1;31' '漸') + (Get-Dual '1;31' '1;33' '層') +
        (Get-Dual '1;33' '1;32' '文') + (Get-Dual '1;32' '1;36' '字') + "  每半格換色，顏色應連續變化")
    $rows.Add("${esc}[11;1H8 只影響一字${esc}[11;18H${esc}[31;66;32m中中${esc}[m  第一字左紅右綠，第二字全綠")
    $rows.Add("${esc}[12;1H9 英文字母${esc}[12;18H${esc}[31;66;32mXY${esc}[m    X 紅、Y 綠")
    $rows.Add("${esc}[14;1H彩色複製：只選取下一列的「複製」二字，用「複製（包含 ANSI 彩色）」再貼上")
    $rows.Add("${esc}[15;1H" + (Get-Dual '1;37' '1;33' '複') + (Get-Dual '31' '32' '製'))
    $rows.Add("${esc}[18;1H按 Enter 重畫；字若變成亂碼，請將編碼改為 UTF-8 再按 Enter")
    $rows.Add("${esc}[19;1H")
    return -join $rows
}
function Send-Text($Client, [string]$Text) {
    $bytes = $utf8.GetBytes($Text)
    $stream = $Client.GetStream()
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Flush()
}
function Read-Reply($Client) {
    $stream = $Client.GetStream()
    $text = ''
    $buffer = [byte[]]::new(4096)
    while ($stream.DataAvailable -and $text.Length -lt 65536) {
        $count = $stream.Read($buffer, 0, $buffer.Length)
        if ($count -le 0) { break }
        $text += $latin1.GetString($buffer, 0, $count)
        Start-Sleep -Milliseconds 50 # Let a longer paste arrive in one report.
    }
    return $text
}
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, $Port)
$clients = [Collections.Generic.List[object]]::new()
try {
    $listener.Start()
    $pending = [Collections.Generic.Queue[string]]::new()
    # powershell -File passes 'a,b' as one string.
    foreach ($exe in ($Launch -split ',')) { $pending.Enqueue((Resolve-Path -LiteralPath $exe).Path) }
    Write-Output "測試站：telnet://127.0.0.1:$Port（編碼請選 UTF-8）。按 Ctrl+C 結束。"
    $deadline = [DateTime]::UtcNow.AddMinutes($Minutes)
    $launched = ''
    $waitUntil = [DateTime]::MinValue
    while ([DateTime]::UtcNow -lt $deadline) {
        if ($pending.Count -and -not $launched) {
            # One at a time, so each window shows which build it is.
            $exe = $pending.Dequeue()
            $launched = Split-Path (Split-Path $exe -Parent) -Leaf
            $waitUntil = [DateTime]::UtcNow.AddSeconds(20)
            [void](Start-Process $exe -ArgumentList "telnet://127.0.0.1:$Port" -WorkingDirectory (Split-Path $exe -Parent) -PassThru)
        }
        if ($listener.Pending()) {
            $client = $listener.AcceptTcpClient()
            $client.NoDelay = $true
            $name = if ($launched) { $launched } else { "連線 $($clients.Count + 1)" }
            $launched = ''
            $names[$client] = $name
            $clients.Add($client)
            Send-Text $client (Get-Screen $name)
            Write-Output "已連線：$name"
        }
        elseif ($launched -and [DateTime]::UtcNow -gt $waitUntil) {
            Write-Warning "$launched 沒有連線，請先關閉其他 PCMan 再重試。"
            $launched = ''
        }
        foreach ($client in @($clients)) {
            try {
                if ($client.Client.Poll(0, [Net.Sockets.SelectMode]::SelectRead) -and $client.Available -eq 0) {
                    [void]$clients.Remove($client); $client.Dispose(); continue
                }
                $reply = Read-Reply $client
                if ($reply -match '\[[0-9;]*m') {
                    $result = if ($reply -match '\[(?:[0-9]+;)*66;[0-9;]*m') { '有 SGR 66（保留雙色）' } else { '沒有 SGR 66（只有單色）' }
                    Send-Text $client "${esc}[16;1H${esc}[K收到彩色貼上：${result}${esc}[19;1H"
                    Write-Output "$($names[$client])：收到彩色貼上，$result"
                }
                elseif ($reply -match '\r') { Send-Text $client (Get-Screen $names[$client]) }
            }
            catch [IO.IOException], [ObjectDisposedException], [InvalidOperationException] {
                [void]$clients.Remove($client); $client.Dispose()
            }
        }
        Start-Sleep -Milliseconds 100
    }
}
finally {
    foreach ($client in $clients) { $client.Dispose() }
    $listener.Stop()
}
