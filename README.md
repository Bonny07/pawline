# pawline 🐾

A custom status line for [Claude Code](https://docs.claude.com/en/docs/claude-code) CLI that displays real-time session info with color-coded indicators.

```
MYPROJECT │ Fable 5 │ MAX │ ●●○○○ 47% │ in24K out3K │ +42 -8 │ 3m │ $0.52 │ 5h 23% │ 7d 41% 🐾
```

## What it shows

| Section | Description |
|---------|-------------|
| **Project** | Current folder name (cyan) |
| **Model** | Current model name (blue) |
| **Effort** | Live reasoning effort from the session — MAX (red) / XHIGH (orange-red) / HIGH (orange) / MED (yellow) / LOW (green). Hidden when the model has no effort parameter |
| **Context** | Context window usage with a 5-dot progress bar (20% per dot), color shifts at 50% / 70% / 90% |
| **Tokens** | Input and output token counts (auto-scales to K/M) |
| **Lines** | Lines added/removed (only shown when > 0) |
| **Duration** | Session time elapsed |
| **Cost** | Running USD cost |
| **Rate limits** | 5-hour and 7-day rate limit usage (Pro/Max subscriptions; only shown when available) |

## Setup

### Quick install / update (one-liner)

**Windows (PowerShell):**

```powershell
iwr -useb https://raw.githubusercontent.com/Bonny07/pawline/master/install.ps1 | iex
```

**macOS / Linux:**

```bash
curl -fsSL https://raw.githubusercontent.com/Bonny07/pawline/master/install.sh | bash
```

Installs the status line script into `~/.claude/` and adds the `statusLine` entry to `settings.json` if it isn't configured yet (an existing entry is never touched). **Re-run the same command any time to update to the latest version.** From a cloned repo you can run `.\install.ps1` / `./install.sh` instead — they use the local files.

### macOS / Linux

1. Copy `statusline.sh` to `~/.claude/`:

```bash
cp statusline.sh ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh
```

2. Add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline.sh"
  }
}
```

### Windows (PowerShell)

1. Copy `statusline.ps1` to `%USERPROFILE%\.claude\`:

```powershell
Copy-Item statusline.ps1 "$env:USERPROFILE\.claude\statusline.ps1"
```

2. Add to `%USERPROFILE%\.claude\settings.json` (use your real profile path):

```json
{
  "statusLine": {
    "type": "command",
    "command": "powershell -ExecutionPolicy Bypass -NoProfile -File \"C:\\Users\\<you>\\.claude\\statusline.ps1\""
  }
}
```

> **Note:** Works on the built-in Windows PowerShell 5.1 — no PowerShell 7 required. The script source is pure ASCII (glyphs are built from code points), so file encoding never breaks it. RGB colors require Windows Terminal or another ANSI-capable terminal; the legacy `cmd.exe` console does not support them.

### Dependencies

- **macOS/Linux:** `jq` (JSON parser) — install via `brew install jq` / `apt install jq`
- **Windows:** No extra dependencies (uses PowerShell's built-in `ConvertFrom-Json`)

## Customization

### Project name

The status line shows the current folder name, taken from the `workspace.current_dir` field Claude Code sends on stdin. Edit the "Project name" section in the script if you prefer something else (e.g. the git repo name from `workspace.repo.name`).

### Colors

All colors use RGB true color (`\033[38;2;R;G;Bm`). Edit the color variables at the top of the script to match your terminal theme.

### Available data

Claude Code pipes a JSON payload to the script on stdin — model, workspace, context window, cost, effort, rate limits, git worktree, PR info and more. See the [status line docs](https://docs.claude.com/en/docs/claude-code/statusline) for the full schema if you want to surface additional fields.

## Screenshot

```
MYPROJECT │ Opus 4.6 │ MED │ ●●○○○ 47% │ in156K out12K │ +120 -34 │ 12m │ $2.18 🐾
                              ↑ context bar turns orange at 50%
```

## License

MIT
