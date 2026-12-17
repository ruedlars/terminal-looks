$Esc = [char]27
$Reset = "$Esc[0m"
$Dim = "$Esc[2m"
$Bold = "$Esc[1m"

function Get-Ansi([string]$hex) {
    $rgb = [Convert]::ToInt32($hex.TrimStart('#'), 16)
    return "$Esc[38;2;$($rgb -shr 16);$(($rgb -shr 8) -band 255);$($rgb -band 255)m"
}

# Theme comes from -Theme, then ~/.claude/terminal-look.txt, then astro.
# A bad name in the file must not stop claude from starting, so only -Theme throws.
function Get-ThemePath([string]$name) { Join-Path $PSScriptRoot "..\themes\$name.json" }

function Get-Theme([string]$name) {
    $choice = Join-Path $HOME '.claude\terminal-look.txt'
    if (-not $name) {
        if (Test-Path $choice) { $name = "$(Get-Content $choice -TotalCount 1)".Trim() }
        if (-not $name -or -not (Test-Path (Get-ThemePath $name))) { $name = 'astro' }
    }
    $path = Get-ThemePath $name
    if (-not (Test-Path $path)) { throw "No theme called '$name' in the themes folder." }
    # ReadAllText reads UTF-8; Get-Content in PowerShell 5.1 would mangle the art.
    return [IO.File]::ReadAllText((Resolve-Path $path).Path) | ConvertFrom-Json
}

function Get-Gradient([string]$text, $stops) {
    $last = [Math]::Max($text.Length - 1, 1)
    $out = ''
    for ($i = 0; $i -lt $text.Length; $i++) {
        $position = $i / $last * ($stops.Count - 1)
        $index = [Math]::Min([int][Math]::Floor($position), $stops.Count - 2)
        $mix = $position - $index
        $from = [Convert]::ToInt32($stops[$index].TrimStart('#'), 16)
        $to = [Convert]::ToInt32($stops[$index + 1].TrimStart('#'), 16)
        $channels = foreach ($shift in 16, 8, 0) {
            $a = ($from -shr $shift) -band 255
            $b = ($to -shr $shift) -band 255
            [int]($a + ($b - $a) * $mix)
        }
        $out += "$Esc[38;2;$($channels -join ';')m$($text[$i])"
    }
    return $out + $Reset
}
