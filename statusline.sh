#!/usr/bin/env bash
# pawline - Claude Code status line (macOS / Linux)
# https://github.com/Bonny07/pawline
#
# Usage: Add to ~/.claude/settings.json:
#   "statusLine": {
#     "type": "command",
#     "command": "bash ~/.claude/statusline.sh"
#   }

input=$(cat)

# --- Colors (RGB true color) ---
C_BLUE="\033[38;2;0;153;255m"
C_CYAN="\033[38;2;86;182;194m"
C_GREEN="\033[38;2;0;175;80m"
C_ORANGE="\033[38;2;255;176;85m"
C_ORED="\033[38;2;255;120;60m"
C_YELLOW="\033[38;2;230;200;0m"
C_RED="\033[38;2;255;85;85m"
C_WHITE="\033[38;2;220;220;220m"
C_DIM="\033[2m"
C_R="\033[0m"
SEP=" ${C_DIM}│${C_R} "

# --- Parse JSON input ---
model=$(echo "$input" | jq -r '.model.display_name // "Unknown"' | sed 's/ (.*context)//')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // 0')
used_int=$(printf "%.0f" "$used_pct")
total_in=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0')
total_out=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')
cost_usd=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
dur_ms=$(echo "$input" | jq -r '.cost.total_duration_ms // 0')
lines_add=$(echo "$input" | jq -r '.cost.total_lines_added // 0')
lines_rm=$(echo "$input" | jq -r '.cost.total_lines_removed // 0')
effort=$(echo "$input" | jq -r '.effort.level // empty')
five_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
seven_pct=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')

# --- Project name: current folder, from the JSON payload ---
cwd=$(echo "$input" | jq -r '.workspace.current_dir // empty')
[ -z "$cwd" ] && cwd=$(pwd)
proj=$(basename "$cwd")

# --- Tokens (human readable) ---
fmt_tok() {
  local n=$1
  if [ "$n" -ge 1000000 ]; then
    echo "$(echo "$n" | awk '{printf "%.1fM", $1/1000000}')"
  elif [ "$n" -ge 1000 ]; then
    echo "$(echo "$n" | awk '{printf "%.0fK", $1/1000}')"
  else
    echo "$n"
  fi
}
in_str=$(fmt_tok "$total_in")
out_str=$(fmt_tok "$total_out")

# --- Cost ---
cost_str=$(echo "$cost_usd" | awk '{
  if ($1 >= 0.01) printf "$%.2f", $1
  else printf "$%.3f", $1
}')

# --- Duration ---
dur_min=$(( dur_ms / 60000 ))
dur_sec=$(( (dur_ms % 60000) / 1000 ))
if [ "$dur_min" -ge 60 ]; then
  dur_hr=$(( dur_min / 60 ))
  dur_rm=$(( dur_min % 60 ))
  dur_str="${dur_hr}h${dur_rm}m"
elif [ "$dur_min" -gt 0 ]; then
  dur_str="${dur_min}m"
else
  dur_str="${dur_sec}s"
fi

# --- Effort (live value from Claude Code; absent when the model has no effort param) ---
effort_str=""
if [ -n "$effort" ]; then
  case "$effort" in
    max)    effort_color="$C_RED"; effort_label="MAX" ;;
    xhigh)  effort_color="$C_ORED"; effort_label="XHIGH" ;;
    high)   effort_color="$C_ORANGE"; effort_label="HIGH" ;;
    medium) effort_color="$C_YELLOW"; effort_label="MED" ;;
    low)    effort_color="$C_GREEN"; effort_label="LOW" ;;
    *)      effort_color="$C_DIM"; effort_label=$(echo "$effort" | tr '[:lower:]' '[:upper:]') ;;
  esac
  effort_str="${SEP}${effort_color}${effort_label}${C_R}"
fi

# --- Context usage bar (filled ● / empty ○) ---
pct_color="$C_GREEN"
[ "$used_int" -ge 50 ] && pct_color="$C_ORANGE"
[ "$used_int" -ge 70 ] && pct_color="$C_YELLOW"
[ "$used_int" -ge 90 ] && pct_color="$C_RED"

bar_filled=$(( used_int / 10 ))
[ "$bar_filled" -gt 10 ] && bar_filled=10
[ "$bar_filled" -lt 0 ] && bar_filled=0
bar_empty=$(( 10 - bar_filled ))
bar=""
for i in $(seq 1 $bar_filled); do bar="${bar}●"; done
for i in $(seq 1 $bar_empty); do bar="${bar}${C_DIM}○${C_R}${pct_color}"; done
ctx_str="${pct_color}${bar} ${used_int}%${C_R}"

# --- Rate limits (Pro/Max subscriptions only; each window can be absent) ---
fmt_limit() {
  local pct=$1 name=$2 p color
  [ -z "$pct" ] && return
  p=$(printf "%.0f" "$pct")
  color="$C_GREEN"
  [ "$p" -ge 50 ] && color="$C_ORANGE"
  [ "$p" -ge 70 ] && color="$C_YELLOW"
  [ "$p" -ge 90 ] && color="$C_RED"
  printf '%s' "${SEP}${color}${name} ${p}%${C_R}"
}
rl_str="$(fmt_limit "$five_pct" "5h")$(fmt_limit "$seven_pct" "7d")"

# --- Assemble output ---
out=""

# Project name (current folder)
if [ -n "$proj" ]; then
  out="${C_CYAN}${proj}${C_R}${SEP}"
fi

# Model + Effort
out="${out}${C_BLUE}${model}${C_R}${effort_str}"

# Context
out="${out}${SEP}${ctx_str}"

# Tokens
out="${out}${SEP}${C_DIM}in${C_R}${C_WHITE}${in_str}${C_R} ${C_DIM}out${C_R}${C_WHITE}${out_str}${C_R}"

# Lines changed (only if > 0)
if [ "$lines_add" -gt 0 ] || [ "$lines_rm" -gt 0 ]; then
  out="${out}${SEP}${C_GREEN}+${lines_add}${C_R} ${C_RED}-${lines_rm}${C_R}"
fi

# Duration
out="${out}${SEP}${C_DIM}⏱${C_R} ${C_WHITE}${dur_str}${C_R}"

# Cost
out="${out}${SEP}${C_WHITE}${cost_str}${C_R}"

# Rate limits
out="${out}${rl_str}"

# Paw!
out="${out} 🐾"

echo -e "$out"
