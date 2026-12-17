---
name: terminal-looks
description: Use when someone wants to restyle their Claude Code terminal on Windows with a themed startup banner and status line, switch or preview a design, make a new one, or remove it.
---

# terminal-looks

A startup banner and a status line for Claude Code in PowerShell. Each design is one JSON file in `themes/`: astro, synthwave, forest, amber, mono.

The paths below assume this folder is at `~/.claude/skills/terminal-looks`. If it is elsewhere, use that path.

## Preview

Run in the user's own terminal, since captured output loses the colors:

```powershell
. "$HOME\.claude\skills\terminal-looks\scripts\banner.ps1"; Show-TerminalBanner -Theme forest
```

## Install

Ask which design they want, and whether Claude's own text should take the theme color.

1. Save the theme name, alone on one line, to `~/.claude/terminal-look.txt`.
2. Copy `~/.claude/settings.json` to `settings.json.before-terminal-looks`. Keep an existing copy, since it holds their original settings.
3. Change `settings.json` with the Edit tool. Do not rewrite it with `ConvertTo-Json`: PowerShell 5.1 cuts off nested settings. If a `statusLine` already exists, show it and ask before replacing it.

   ```json
   "statusLine": {
     "type": "command",
     "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File \"C:\\Users\\<user>\\.claude\\skills\\terminal-looks\\scripts\\statusline.ps1\""
   }
   ```

4. For the banner, add this line once to `$PROFILE.CurrentUserAllHosts`, creating the file if needed. If any of their profiles already defines `claude`, ask first. After a yes, put the line below their function, in the same file, so it takes over. Leave their function in place: it comes back on removal.

   ```powershell
   . "$HOME\.claude\skills\terminal-looks\scripts\launcher.ps1"
   ```

5. Only if they wanted the text color and the theme has `claudeText`: write `~/.claude/themes/terminal-looks.json` and set `"theme": "custom:terminal-looks"` in `settings.json`.

   If they use a light theme, use `light` as `base`.

   ```json
   { "name": "Terminal Looks", "base": "dark", "overrides": { "text": "<claudeText>" } }
   ```

6. Tell them to open a new terminal. If scripts are blocked there, explain `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` and let them decide. A ZIP download also needs `Get-ChildItem -Recurse "$HOME\.claude\skills\terminal-looks" | Unblock-File`.

## Switch

Change the name in `~/.claude/terminal-look.txt`. If they use the color file, update its `text`. A theme without `claudeText` (mono) has no color, so restore `theme` from `settings.json.before-terminal-looks`.

## New design

Copy a file in `themes/` and edit it. `art` is up to 14 rows of at most 16 characters, drawn right of the logo. `{name}` in a row switches to that entry in `colors`. Keep `icon` ASCII. Then run `test.ps1` from the repository, or preview it.

## Remove

Delete the profile line, `~/.claude/terminal-look.txt` and `~/.claude/themes/terminal-looks.json`. In `settings.json`, restore `statusLine` and `theme` to what `settings.json.before-terminal-looks` has, and remove any it does not have. Leave that copy in place and tell them where it is.
