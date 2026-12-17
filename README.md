# terminal-looks

A Claude Code skill that gives your terminal a startup banner and a status line. Windows and PowerShell only (tested on Windows PowerShell 5.1).

The status line shows the model, folder, git branch, context used, tokens this session and how much of your plan limits is left:

```
<===> Opus  |  ~ my-project  |  ctx [====>.....] 42%  |  session 55k tok (new 4k, cached 50k, out 800)  |  5h 70% left (r 16:06)  |  wk 20% left (r Tue 01:40)
```

Plan limits only appear on Pro and Max, after the first reply.

## Designs

| Name | Look |
|---|---|
| `astro` | cyan to violet, rocket |
| `synthwave` | pink to yellow, sunset over a grid |
| `forest` | greens, pine trees and a moon |
| `amber` | old amber monitor |
| `mono` | greys, logo only |

## Previews

Drawn from the scripts' output with example numbers. Your terminal font will look a little different.

### astro

![astro design](docs/astro.png)

### synthwave

![synthwave design](docs/synthwave.png)

### forest

![forest design](docs/forest.png)

### amber

![amber design](docs/amber.png)

### mono

![mono design](docs/mono.png)

## Install

```powershell
git clone https://github.com/ruedlars/terminal-looks
Copy-Item -Recurse terminal-looks\terminal-looks "$HOME\.claude\skills\"
```

Then ask Claude Code: `set up terminal-looks with the forest design`. It backs up your settings before changing them.

To do it by hand, follow the steps in [SKILL.md](terminal-looks/SKILL.md).

## Edit

- Colors, text and art: `terminal-looks/themes/<name>.json`
- The big logo: `terminal-looks/logo.txt`
- What the status line shows: `$segments` near the end of `scripts/statusline.ps1`

Check your changes with `powershell -NoProfile -File test.ps1`.

Not affiliated with Anthropic.
