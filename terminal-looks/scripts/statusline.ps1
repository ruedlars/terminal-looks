# Claude Code sends session JSON on stdin; this prints one line. Keep the output ASCII.
param([string]$Theme)

# A status bar must never print errors into the UI.
$ErrorActionPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'common.ps1')

# Without this, non-ASCII folder and user names arrive garbled in PowerShell 5.1.
$utf8 = [Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = $utf8
$session = [IO.StreamReader]::new([Console]::OpenStandardInput(), $utf8).ReadToEnd() | ConvertFrom-Json
$look = try { Get-Theme $Theme } catch { Get-Theme 'astro' }
$muted = Get-Ansi $look.colors.muted

function Get-LevelColor([double]$left) {
    $level = if ($left -gt 50) { 'good' } elseif ($left -gt 25) { 'ok' } elseif ($left -gt 10) { 'warn' } else { 'bad' }
    return Get-Ansi $look.colors.$level
}

function Format-Tokens([long]$count) {
    if ($count -ge 1000000) { return '{0:0.0}M' -f ($count / 1000000) }
    if ($count -ge 1000) { return '{0:0}k' -f ($count / 1000) }
    return "$count"
}

# Totals the main transcript and its subagent transcripts.
# Re-reads everything on each refresh; cache by file offset if long sessions get slow.
function Get-TokenSegment([string]$transcript) {
    if (-not $transcript -or -not (Test-Path $transcript)) { return }
    $files = @($transcript)
    $subagents = Join-Path ($transcript -replace '\.jsonl$', '') 'subagents'
    if (Test-Path $subagents) { $files += (Get-ChildItem $subagents -Recurse -Filter *.jsonl).FullName }

    # Field order differs between records, so each one is matched by name.
    $fields = foreach ($key in 'input_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens', 'output_tokens') {
        [regex]('"' + $key + '":(\d+)')
    }
    $messageId = [regex]'"id":"(?!toolu_|srvtoolu_)([^"]+)"'
    # Advisor calls are billed separately, inside usage.iterations.
    $advisor = [regex]'\{(?:[^{}]|\{[^{}]*\})*?"type":"advisor_message"(?:[^{}]|\{[^{}]*\})*\}'

    # One reply spans several lines with the same usage, so keep one line per message id.
    $replies = @{}
    foreach ($file in $files) {
        # ReadWrite share because Claude Code is still appending.
        $reader = [IO.StreamReader]::new([IO.FileStream]::new($file, 'Open', 'Read', 'ReadWrite'))
        while ($null -ne ($line = $reader.ReadLine())) {
            $at = $line.IndexOf('"usage":{', [StringComparison]::Ordinal)
            # Tool results repeat subagent usage, so only assistant lines count.
            if ($at -ge 0 -and $line.Contains('"type":"assistant"')) {
                $replies[$messageId.Match($line).Groups[1].Value] = @($line, $at)
            }
        }
        $reader.Dispose()
    }
    if (-not $replies.Count) { return }

    [long]$new = 0; [long]$cached = 0; [long]$out = 0
    foreach ($reply in $replies.Values) {
        $line, $at = $reply
        $blocks = @(@{ text = $line; from = $at })
        foreach ($match in $advisor.Matches($line, $at)) { $blocks += @{ text = $match.Value; from = 0 } }
        foreach ($block in $blocks) {
            $counts = foreach ($field in $fields) { [long]$field.Match($block.text, $block.from).Groups[1].Value }
            $new += $counts[0] + $counts[1]
            $cached += $counts[2]
            $out += $counts[3]
        }
    }
    $total = Format-Tokens ($new + $cached + $out)
    return "${muted}session $Bold$(Get-Ansi $look.gradient[0])$total tok$Reset$muted (new $(Format-Tokens $new), cached $(Format-Tokens $cached), out $(Format-Tokens $out))$Reset"
}

# Claude Code reports how much is used; show what is left.
function Get-LimitSegment([string]$label, $window, [string]$timeFormat) {
    if ($null -eq $window.used_percentage) { return }
    $left = [Math]::Max(0, [Math]::Min(100, [int](100 - $window.used_percentage)))
    $segment = "$muted$label $(Get-LevelColor $left)$left% left$Reset"
    if ($window.resets_at) {
        $resets = [DateTimeOffset]::FromUnixTimeSeconds([long]$window.resets_at).LocalDateTime
        $segment += "$muted $Dim(r $($resets.ToString($timeFormat)))$Reset"
    }
    return $segment
}

$model = $session.model.display_name
if (-not $model) { $model = 'Claude' }
$dir = $session.workspace.current_dir
if (-not $dir) { $dir = (Get-Location).Path }

$segments = @(
    "$(Get-Gradient $look.icon $look.gradient) $Bold$(Get-Ansi $look.gradient[0])$model$Reset"
    "$(Get-Ansi $look.colors.folder)~ $(Split-Path $dir -Leaf)$Reset"
)

$branch = git -C $dir rev-parse --abbrev-ref HEAD 2>$null
if ($branch) { $segments += "$(Get-Ansi $look.colors.good)* $branch$Reset" }

$used = $session.context_window.used_percentage
if ($null -ne $used) {
    $filled = [Math]::Max(0, [Math]::Min(10, [int]($used / 10)))
    $bar = if ($filled -ge 10) { '=' * 10 } else { ('=' * $filled) + '>' + ('.' * (9 - $filled)) }
    $segments += "${muted}ctx [$(Get-LevelColor (100 - $used))$bar$muted] $([int]$used)%$Reset"
}

$segments += Get-TokenSegment $session.transcript_path
$segments += Get-LimitSegment '5h' $session.rate_limits.five_hour 'HH:mm'
$segments += Get-LimitSegment 'wk' $session.rate_limits.seven_day 'ddd HH:mm'

Write-Host (($segments | Where-Object { $_ }) -join "$muted  |  $Reset")
