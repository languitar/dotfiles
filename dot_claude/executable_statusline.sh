#!/usr/bin/env bash
# Claude Code status line:
#   left:  model (effort) · context usage
#   right: rate limits (5h / 7d) with time until reset
# When the terminal is narrow, details are dropped step by step (see LEVELS).
export LC_ALL=C.UTF-8 # so ${#var} counts characters, not bytes
input=$(cat)

model=$(jq -r '.model.display_name // .model.id // "?"' <<<"$input")
effort=$(jq -r '.effort.level // empty' <<<"$input")

# Context window usage: tokens currently in context, window size, percentage.
read -r used size pct < <(jq -r '
  (.context_window // {}) as $c
  | ($c.current_usage // {}) as $u
  | (($u.input_tokens // 0) + ($u.cache_creation_input_tokens // 0)
     + ($u.cache_read_input_tokens // 0)) as $used
  | ($c.context_window_size // 0) as $size
  | ($c.used_percentage
     // (if $size > 0 then ($used * 100 / $size) else null end)) as $pct
  | "\($used) \($size) \(if $pct == null then "" else ($pct | floor) end)"
' <<<"$input")

# Rate limits: percentage used and reset epoch for each window ("-" if absent).
read -r p5 r5 p7 r7 < <(jq -r '
  def f(x): if x == null then "-" else x end;
  (.rate_limits // {}) as $r
  | "\(f($r.five_hour.used_percentage | if . then floor else . end)) \(f($r.five_hour.resets_at))
     \(f($r.seven_day.used_percentage | if . then floor else . end)) \(f($r.seven_day.resets_at))"
' <<<"$input" | tr '\n' ' ')

RESET=$'\e[0m'
color_for() { # green <50, yellow <80, red otherwise
  if   [ "$1" -lt 50 ]; then printf '\e[32m'
  elif [ "$1" -lt 80 ]; then printf '\e[33m'
  else                       printf '\e[31m'
  fi
}
fmt_k() { awk -v n="$1" 'BEGIN { if (n >= 1000) printf "%.0fk", n/1000; else printf "%d", n }'; }
fmt_until() { # seconds until epoch -> 2h13m / 3d4h / 45m
  local s=$(( $1 - $(date +%s) ))
  [ "$s" -lt 0 ] && s=0
  local d=$(( s / 86400 )) h=$(( s % 86400 / 3600 )) m=$(( s % 3600 / 60 ))
  if   [ "$d" -gt 0 ]; then printf '%dd%dh' "$d" "$h"
  elif [ "$h" -gt 0 ]; then printf '%dh%02dm' "$h" "$m"
  else                      printf '%dm' "$m"
  fi
}

# Precompute pieces that don't depend on the detail level.
bar=""
if [ -n "$pct" ]; then
  filled=$(( pct / 10 )); [ "$filled" -gt 10 ] && filled=10
  for ((i = 0; i < 10; i++)); do
    if [ "$i" -lt "$filled" ]; then bar+="█"; else bar+="░"; fi
  done
fi
[ "$r5" != "-" ] && t5=$(fmt_until "$r5")
[ "$r7" != "-" ] && t7=$(fmt_until "$r7")

# Detail flags, switched off progressively by the shrink loop below.
show_bar=1 show_tokens=1 show_resets=1 show_effort=1 show_7d=1
show_right=1

render() {
  left="$model"
  [ "$show_effort" = 1 ] && [ -n "$effort" ] && left+=" ($effort)"
  if [ -n "$pct" ]; then
    local c; c="ctx"
    [ "$show_bar" = 1 ] && c+=" $bar"
    left+=" · $(color_for "$pct")$c ${pct}%${RESET}"
    [ "$show_tokens" = 1 ] && [ "${size:-0}" -gt 0 ] \
      && left+=" ($(fmt_k "$used")/$(fmt_k "$size"))"
  fi

  right=""
  [ "$show_right" = 1 ] || return
  if [ "$p5" != "-" ]; then
    right+="$(color_for "$p5")5h ${p5}%${RESET}"
    [ "$show_resets" = 1 ] && [ -n "$t5" ] && right+=" ↻$t5"
  fi
  if [ "$show_7d" = 1 ] && [ "$p7" != "-" ]; then
    right+="${right:+ · }$(color_for "$p7")7d ${p7}%${RESET}"
    [ "$show_resets" = 1 ] && [ -n "$t7" ] && right+=" ↻$t7"
  fi
}

strip() { sed $'s/\e\\[[0-9;]*m//g' <<<"$1"; }

# Claude Code renders the status line with its own padding, so leave room
# on the right; below 4 the line gets truncated.
margin=${STATUSLINE_RIGHT_MARGIN:-4}
min_gap=2
cols=${COLUMNS:-$(tput cols 2>/dev/null || echo 0)}
width=$(( cols - margin ))

# Shrink steps, applied in order until the line fits.
LEVELS=(
  "show_bar=0"     # ctx ░░░░ 5%   -> ctx 5%
  "show_tokens=0"  # (52k/1000k)   -> gone
  "show_resets=0"  # ↻2h12m        -> gone
  "show_effort=0"  # (medium)      -> gone
  "show_7d=0"      # 7d 21%        -> gone
  "show_right=0"   # rate limits   -> gone
)

# Builds $line for the current flags; fails if it doesn't fit.
fits() {
  render
  local l r; l=$(strip "$left"); r=$(strip "$right")
  if [ -n "$right" ]; then
    local gap=$(( width - ${#l} - ${#r} ))
    [ "$gap" -ge "$min_gap" ] || return 1
    line="$left$(printf '%*s' "$gap" '')$right"
  else
    [ "${#l}" -le "$width" ] || return 1
    line="$left"
  fi
}

line=""
if [ "$cols" -gt 0 ]; then
  for step in "" "${LEVELS[@]}"; do
    [ -n "$step" ] && eval "$step"
    fits && break
  done
  [ -z "$line" ] && line="$left" # nothing fits: show the minimal left side
else
  render; line="$left${right:+ · $right}" # unknown width: no alignment
fi

printf '%s' "$line"
