# Run with: powershell -NoProfile -File test.ps1
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
# PowerShell 5.1 pipes ASCII by default; Claude Code sends UTF-8.
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$skill = Join-Path $PSScriptRoot 'terminal-looks'
$ansi = "$([char]27)\[[0-9;]*m"
$failures = @()
function Assert($condition, $message) { if (-not $condition) { $script:failures += $message } }

$temp = Join-Path ([IO.Path]::GetTempPath()) "terminal-looks-$PID"
# A non-ASCII folder name, built from a code so this file stays ASCII.
$folder = "d$([char]0xE9)mo"
New-Item -ItemType Directory -Force (Join-Path $temp $folder) | Out-Null
$transcript = Join-Path $temp 'session.jsonl'
$record = '{"type":"assistant","message":{"id":"msg_1","usage":{"input_tokens":1200,"cache_creation_input_tokens":3000,"cache_read_input_tokens":50000,"output_tokens":800}}}'
# Written twice on purpose: one reply spans several lines and must be counted once.
[IO.File]::WriteAllText($transcript, "$record`n$record`n")

$session = @{
    model           = @{ display_name = 'Opus' }
    workspace       = @{ current_dir = (Join-Path $temp $folder) }
    transcript_path = $transcript
    context_window  = @{ used_percentage = 42 }
    rate_limits     = @{ five_hour = @{ used_percentage = 30 }; seven_day = @{ used_percentage = 80 } }
} | ConvertTo-Json -Depth 5 -Compress

. (Join-Path $skill 'scripts\banner.ps1')
$themes = Get-ChildItem (Join-Path $skill 'themes') -Filter *.json
Assert ($themes.Count -gt 0) 'no themes found'

foreach ($file in $themes) {
    $name = $file.BaseName
    # Out-String would wrap long rows and hide a banner that is too wide.
    $banner = ((Show-TerminalBanner -Theme $name 6>&1 | ForEach-Object { "$_" }) -join "`n") -replace $ansi, ''
    Assert ($banner.Contains($(Get-Theme $name).title)) "${name}: banner has no title"
    $widest = ($banner -split "`r?`n" | ForEach-Object { $_.TrimEnd().Length } | Measure-Object -Maximum).Maximum
    Assert ($widest -le 78) "${name}: banner is $widest columns wide"
    Assert ($banner -notmatch '\{[a-z]+\}') "${name}: art uses a color that is not in 'colors'"

    $line = ($session | powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $skill 'scripts\statusline.ps1') -Theme $name | Out-String) -replace $ansi, ''
    foreach ($expected in 'Opus', "~ $folder", '42%', 'session 55k tok', '5h 70% left', 'wk 20% left') {
        Assert ($line.Contains($expected)) "${name}: statusline is missing '$expected'"
    }
    Assert ($line.Replace($folder, '') -notmatch '[^\x00-\x7F]') "${name}: statusline must stay ASCII"
}

# A wrong name in terminal-look.txt must fall back, not stop claude from starting.
Set-Variable -Force -Name HOME -Value $temp
New-Item -ItemType Directory -Force (Join-Path $temp '.claude') | Out-Null
foreach ($bad in 'nosuch', '') {
    [IO.File]::WriteAllText((Join-Path $temp '.claude\terminal-look.txt'), $bad)
    Assert ((Get-Theme).title -eq (Get-Theme 'astro').title) "'$bad' in terminal-look.txt did not fall back to astro"
}

Remove-Item -Recurse -Force $temp
if ($failures) { $failures; exit 1 }
"OK: $($themes.Count) themes"
