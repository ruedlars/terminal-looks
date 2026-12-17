. (Join-Path $PSScriptRoot 'common.ps1')

function Show-TerminalBanner([string]$Theme) {
    $look = Get-Theme $Theme
    $muted = Get-Ansi $look.colors.muted

    $windowWidth = 0
    try { $windowWidth = [Console]::WindowWidth } catch { $windowWidth = 0 }  # no console when piped
    if ($windowWidth -gt 0 -and $windowWidth -lt 78) {
        Write-Host (Get-Gradient $look.title $look.gradient)
        Write-Host (Get-Gradient $look.tagline $look.gradient)
        return
    }

    $logo = [IO.File]::ReadAllLines((Join-Path $PSScriptRoot '..\logo.txt'))
    $left = @(
        @{ text = $look.sky[0] }
        @{ text = $look.sky[1] }
        @{ text = '' }
        foreach ($row in $logo) { @{ text = "   $row"; glow = $true } }
        @{ text = '' }
        @{ text = "   $($look.title)"; glow = $true }
        @{ text = $look.sky[2] }
        @{ text = "           $($look.status)" }
        @{ text = $look.sky[3] }
    )

    Write-Host ''
    for ($i = 0; $i -lt [Math]::Max($left.Count, $look.art.Count); $i++) {
        $text = [string]$left[$i].text
        $painted = if ($left[$i].glow) { Get-Gradient $text $look.gradient } else { "$muted$text" }
        $art = [string]$look.art[$i]
        foreach ($color in $look.colors.PSObject.Properties) {
            $art = $art.Replace("{$($color.Name)}", (Get-Ansi $color.Value))
        }
        # Pad by the plain length, since color codes take no space on screen.
        Write-Host ($painted + (' ' * [Math]::Max(1, 60 - $text.Length)) + $art + $Reset)
    }

    $edge = Get-Ansi $look.colors.icon
    $rule = [string][char]0x2550 * ($look.tagline.Length + 4)
    $side = "$edge$([char]0x2551)$Reset"
    Write-Host ''
    Write-Host "   $edge$([char]0x2554)$rule$([char]0x2557)$Reset"
    Write-Host "   $side  $(Get-Gradient $look.tagline $look.gradient)  $side"
    Write-Host "   $edge$([char]0x255A)$rule$([char]0x255D)$Reset"
    Write-Host ''
}
