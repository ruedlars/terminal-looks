# Dot-source this from your PowerShell profile to see the banner when you type `claude`.
. (Join-Path $PSScriptRoot 'banner.ps1')

function claude {
    # ExternalScript covers npm installs; neither type matches this function, so no recursion.
    $cli = Get-Command claude -CommandType Application, ExternalScript | Select-Object -First 1
    if (-not $cli) { Write-Host 'Claude Code was not found on PATH.'; return }
    if ($MyInvocation.ExpectingInput) {
        $input | & $cli.Source @args
        return
    }
    # Skip the banner for one-shot commands so their output stays clean.
    if (-not ($args -match '^(-p|--print|-v|--version|-h|--help)$')) {
        Clear-Host
        Show-TerminalBanner
    }
    & $cli.Source @args
}
