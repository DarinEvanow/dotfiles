#!/usr/bin/env bash
# Claude Code status line: model effort · directory (git branch) · context bar · usage limits
# Example: Opus high · dotfiles (main) · ▓▓░░░░░░░░ 14% 136k/1M · 5h 23% 2h14m · 7d 41% 3d4h
# Claude Code pipes session JSON on stdin; see https://code.claude.com/docs/en/statusline
input=$(cat)

j() { jq -r "$1" <<<"$input"; }

# Compact token counts: 136205 -> 136k, 1000000 -> 1M
human() {
  local n=${1:-0}
  if   (( n >= 1000000 )); then awk -v n="$n" 'BEGIN { s = sprintf("%.1f", n/1e6); sub(/\.0$/, "", s); print s "M" }'
  elif (( n >= 1000 ));    then echo "$(( n / 1000 ))k"
  else echo "$n"; fi
}

model=$(j '.model.display_name // "Claude"')
# Absent when the model doesn't support the effort parameter.
effort=$(j '.effort.level // empty')
dir=$(j '.workspace.current_dir // .cwd // empty')
size=$(j '.context_window.context_window_size // 0')
# Tokens in the window: input + cache writes + cache reads (what used_percentage is based on).
used=$(j '(.context_window.current_usage // {}) | ((.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0))')
pct=$(j '.context_window.used_percentage // 0 | floor')

dim=$'\e[2m'; reset=$'\e[0m'
level_color() {
  if   (( $1 >= 80 )); then printf '\e[31m'
  elif (( $1 >= 50 )); then printf '\e[33m'
  else printf '\e[32m'; fi
}
color=$(level_color "$pct")

# Time until a unix epoch: 8040s -> 2h14m, 273600s -> 3d4h
until_reset() {
  local s=$(( ${1:-0} - $(date +%s) ))
  (( s <= 0 )) && return
  if   (( s >= 86400 )); then echo "$(( s / 86400 ))d$(( s % 86400 / 3600 ))h"
  elif (( s >= 3600 ));  then echo "$(( s / 3600 ))h$(( s % 3600 / 60 ))m"
  else echo "$(( s / 60 ))m"; fi
}

# Subscription usage windows; rate_limits is absent for API-key sessions and before the first response.
limit_segment() {
  local label=$1 key=$2 p r left
  p=$(j ".rate_limits.$key.used_percentage // empty | floor")
  [[ -z "$p" ]] && return
  r=$(j ".rate_limits.$key.resets_at // empty")
  left=$(until_reset "$r")
  printf '%s%s %s%%%s' "$(level_color "$p")" "$label" "$p" "$reset"
  [[ -n "$left" ]] && printf ' %s%s%s' "$dim" "$left" "$reset"
}
five_hour=$(limit_segment 5h five_hour)
seven_day=$(limit_segment 7d seven_day)

width=10
filled=$(( pct * width / 100 )); (( filled > width )) && filled=$width
bar=""
for (( i = 0; i < width; i++ )); do
  if (( i < filled )); then bar+="▓"; else bar+="░"; fi
done

location=""
if [[ -n "$dir" ]]; then
  location=$(basename "$dir")
  branch=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null)
  [[ -n "$branch" ]] && location+=" ($branch)"
fi

context="${color}${bar} ${pct}%${reset}"
(( size > 0 )) && context+=" ${dim}$(human "$used")/$(human "$size")${reset}"

printf '%s' "$model"
[[ -n "$effort" ]] && printf ' %s%s%s' "$dim" "$effort" "$reset"
[[ -n "$location" ]] && printf ' · %s' "$location"
printf ' · %s' "$context"
[[ -n "$five_hour" ]] && printf ' · %s' "$five_hour"
[[ -n "$seven_day" ]] && printf ' · %s' "$seven_day"
printf '\n'
