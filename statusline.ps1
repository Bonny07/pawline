# pawline - Claude Code status line (Windows)
# https://github.com/Bonny07/pawline
#
# Works on Windows PowerShell 5.1 AND PowerShell 7+.
# The source is pure ASCII (glyphs are built from code points), so it is
# immune to file-encoding issues regardless of how it gets downloaded.
#
# Usage: Add to settings.json (usually at %USERPROFILE%\.claude\settings.json):
#   "statusLine": {
#     "type": "command",
#     "command": "powershell -ExecutionPolicy Bypass -NoProfile -File \"C:\\Users\\<you>\\.claude\\statusline.ps1\""
#   }

try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$raw = [Console]::In.ReadToEnd()
try { $data = ConvertFrom-Json $raw } catch { Write-Output 'Claude Code'; exit 0 }
if ($null -eq $data) { Write-Output 'Claude Code'; exit 0 }

# --- Colors (ANSI true color - needs Windows Terminal or another modern terminal) ---
$e = [char]0x1b
$C_BLUE   = "$e[38;2;0;153;255m"
$C_CYAN   = "$e[38;2;86;182;194m"
$C_GREEN  = "$e[38;2;0;175;80m"
$C_ORANGE = "$e[38;2;255;176;85m"
$C_ORED   = "$e[38;2;255;120;60m"
$C_YELLOW = "$e[38;2;230;200;0m"
$C_RED    = "$e[38;2;255;85;85m"
$C_WHITE  = "$e[38;2;220;220;220m"
$C_DIM    = "$e[2m"
$C_R      = "$e[0m"

# --- Glyphs (from code points so the source file stays pure ASCII) ---
$G_BAR   = [string][char]0x2502                # box-drawing vertical bar
$G_FULL  = [string][char]0x25CF                # filled circle
$G_EMPTY = [string][char]0x25CB                # empty circle
$G_TIMER = [string][char]0x23F1                # stopwatch
$G_PAW   = [char]::ConvertFromUtf32(0x1F43E)   # paw prints

$SEP = " ${C_DIM}${G_BAR}${C_R} "

# --- Parse (PS 5.1 has no ?? operator; missing properties just read as $null) ---
$model = $data.model.display_name
if (-not $model) { $model = 'Unknown' }
$model = $model -replace '\s*\(.*context\)', ''

$usedPct = $data.context_window.used_percentage
if ($null -eq $usedPct) { $usedPct = 0 }
$usedInt = [int][math]::Round([double]$usedPct)

$totalIn  = 0.0; if ($data.context_window.total_input_tokens)  { $totalIn  = [double]$data.context_window.total_input_tokens }
$totalOut = 0.0; if ($data.context_window.total_output_tokens) { $totalOut = [double]$data.context_window.total_output_tokens }
$cost     = 0.0; if ($data.cost.total_cost_usd)                { $cost     = [double]$data.cost.total_cost_usd }
$durMs    = 0.0; if ($data.cost.total_duration_ms)             { $durMs    = [double]$data.cost.total_duration_ms }
$add = 0; if ($data.cost.total_lines_added)   { $add = [int]$data.cost.total_lines_added }
$rm  = 0; if ($data.cost.total_lines_removed) { $rm  = [int]$data.cost.total_lines_removed }

# --- Project name: current folder, from the JSON payload ---
$cwd = $data.workspace.current_dir
if (-not $cwd) { $cwd = (Get-Location).Path }
$proj = Split-Path -Leaf $cwd

# --- Token formatting ---
function Format-Token([double]$n) {
  if ($n -ge 1000000) { return ('{0:F1}M' -f ($n / 1000000)) }
  if ($n -ge 1000)    { return ('{0:F0}K' -f ($n / 1000)) }
  return ([int]$n).ToString()
}

# --- Cost ---
if ($cost -ge 0.01) { $costStr = '${0:F2}' -f $cost } else { $costStr = '${0:F3}' -f $cost }

# --- Duration ---
$durMin = [int][math]::Floor($durMs / 60000)
$durSec = [int][math]::Floor(($durMs % 60000) / 1000)
if ($durMin -ge 60) { $durStr = '{0}h{1}m' -f [int][math]::Floor($durMin / 60), ($durMin % 60) }
elseif ($durMin -gt 0) { $durStr = "${durMin}m" }
else { $durStr = "${durSec}s" }

# --- Effort (live value from Claude Code; absent when the model has no effort param) ---
$effortStr = ''
$effortLevel = $data.effort.level
if ($effortLevel) {
  switch ([string]$effortLevel) {
    'max'    { $c = $C_RED;    $label = 'MAX' }
    'xhigh'  { $c = $C_ORED;   $label = 'XHIGH' }
    'high'   { $c = $C_ORANGE; $label = 'HIGH' }
    'medium' { $c = $C_YELLOW; $label = 'MED' }
    'low'    { $c = $C_GREEN;  $label = 'LOW' }
    default  { $c = $C_DIM;    $label = ([string]$effortLevel).ToUpper() }
  }
  $effortStr = "${SEP}${c}${label}${C_R}"
}

# --- Context usage bar ---
$pctColor = $C_GREEN
if ($usedInt -ge 50) { $pctColor = $C_ORANGE }
if ($usedInt -ge 70) { $pctColor = $C_YELLOW }
if ($usedInt -ge 90) { $pctColor = $C_RED }
$filled = [int][math]::Max(0, [math]::Min(10, [math]::Floor($usedInt / 10)))
$empty  = 10 - $filled
$bar = ($G_FULL * $filled) + ("${C_DIM}${G_EMPTY}${C_R}${pctColor}" * $empty)
$ctxStr = "${pctColor}${bar} ${usedInt}%${C_R}"

# --- Rate limits (Pro/Max subscriptions only; each window can be absent) ---
function Format-Limit($pct, [string]$name) {
  if ($null -eq $pct) { return '' }
  $p = [int][math]::Round([double]$pct)
  $c = $C_GREEN
  if ($p -ge 50) { $c = $C_ORANGE }
  if ($p -ge 70) { $c = $C_YELLOW }
  if ($p -ge 90) { $c = $C_RED }
  return "${SEP}${c}${name} ${p}%${C_R}"
}
$rlStr = (Format-Limit $data.rate_limits.five_hour.used_percentage '5h') +
         (Format-Limit $data.rate_limits.seven_day.used_percentage '7d')

# --- Assemble ---
$out = ''
if ($proj) { $out += "${C_CYAN}${proj}${C_R}${SEP}" }
$out += "${C_BLUE}${model}${C_R}"
$out += $effortStr
$out += "${SEP}${ctxStr}"
$out += "${SEP}${C_DIM}in${C_R}${C_WHITE}$(Format-Token $totalIn)${C_R} ${C_DIM}out${C_R}${C_WHITE}$(Format-Token $totalOut)${C_R}"
if ($add -gt 0 -or $rm -gt 0) { $out += "${SEP}${C_GREEN}+${add}${C_R} ${C_RED}-${rm}${C_R}" }
$out += "${SEP}${C_DIM}${G_TIMER}${C_R} ${C_WHITE}${durStr}${C_R}"
$out += "${SEP}${C_WHITE}${costStr}${C_R}"
$out += $rlStr
$out += " ${G_PAW}"

Write-Output $out
