#!/usr/bin/env bash
# Claude Code status line script.
# The Claude Code harness pipes a JSON payload to stdin on each render tick;
# this script parses it and prints status segments separated by middle dots.

input=$(cat)

# ── Directory ────────────────────────────────────────────────────────────────
# Show only the last two path components (e.g. "dotfiles/neovim")
current_dir_full=$(printf '%s\n' "$input" | jq -r '.workspace.current_dir // ""')
current_dir=$(printf '%s\n' "$current_dir_full" | jq -Rrs '
  rtrimstr("\n")
  | if . == "/" then . else split("/") | map(select(length > 0)) | .[-2:] | join("/") end
  | gsub("[\u0000-\u001f\u007f-\u009f]"; "")')

# ── Model ────────────────────────────────────────────────────────────────────
# Strip "Claude " prefix and any trailing date stamp (6+ digits)
# so "Claude Opus 4.7 20250101" collapses to "Opus 4.7".
model=$(printf '%s\n' "$input" | jq -r '
  [
    (.model.display_name | strings | sub("^Claude "; "") | sub(" [0-9]{6,}$"; "")),
    .effort.level
  ]
  | map(strings | select(length > 0))
  | join(" ")
  | gsub("[\u0000-\u001f\u007f-\u009f]"; "")')

# ── Context window usage ─────────────────────────────────────────────────────
# Use the full model window. Claude's percentage can track auto-compaction.
IFS='|' read -r ctx_size ctx_used < <(printf '%s\n' "$input" | jq -r '
  .context_window
  | [
      ((.context_window_size | numbers | select(. > 0)) // ""),
      ((.current_usage | objects
        | [.input_tokens, .cache_creation_input_tokens, .cache_read_input_tokens]
        | map(numbers) | add | select(. >= 0)) // "")
    ]
  | join("|")')

# Compact token count: 84321 -> "84k", 1000000 -> "1M", 1500000 -> "1.5M"
fmt_tokens() {
  LC_NUMERIC=C awk -v n="$1" 'BEGIN {
    if (n >= 1000000) { s = sprintf("%.1f", int(n / 100000 + 0.5) / 10); sub(/\.0$/, "", s); print s "M" }
    else if (n >= 1000) printf "%dk\n", n / 1000
    else printf "%d\n", n
  }'
}

ctx_str=""
if [ -n "$ctx_used" ] && [ -n "$ctx_size" ]; then
  ctx_pct=$(( (ctx_used * 100 + ctx_size / 2) / ctx_size ))
  ctx_str="ctx:$(fmt_tokens "$ctx_used")/$(fmt_tokens "$ctx_size") (${ctx_pct}%)"
elif [ -n "$ctx_size" ]; then
  ctx_str="ctx:$(fmt_tokens "$ctx_size") window"
elif [ -n "$ctx_used" ]; then
  ctx_str="ctx:$(fmt_tokens "$ctx_used") used"
fi

# ── 5-hour rate limit ────────────────────────────────────────────────────────
IFS='|' read -r five_pct five_resets_at < <(printf '%s\n' "$input" | jq -r '
  .rate_limits.five_hour
  | [
      ((.used_percentage | numbers | round | [0, ., 100] | sort | .[1]) // ""),
      ((.resets_at | numbers | floor) // "")
    ]
  | join("|")')

# Convert reset timestamp to a human-readable countdown (e.g. "3h12m")
five_reset_str=""
if [ -n "$five_pct" ] && [ -n "$five_resets_at" ]; then
  now=$(date +%s)
  remaining=$(( five_resets_at - now ))
  if [ "$remaining" -gt 0 ]; then
    hrs=$(( remaining / 3600 ))
    mins=$(( (remaining % 3600) / 60 ))
    if [ "$hrs" -gt 0 ]; then
      five_reset_str="${hrs}h${mins}m"
    else
      five_reset_str="${mins}m"
    fi
  else
    five_reset_str="now"
  fi
fi

# ── Plugins line ─────────────────────────────────────────────────────────────
# Second line listing enabled plugins relevant to this cwd (user-scoped or
# project-scoped where cwd is under projectPath). Effective state resolves
# local > project > user. Claude Code only treats a plugin as enabled when
# enabledPlugins[id] === true (or a non-empty array of skill names) — anything
# else, including an absent key, counts as disabled.
plugins_file="$HOME/.claude/plugins/installed_plugins.json"
plugins_line=""
if [ -f "$plugins_file" ] && [ -n "$current_dir_full" ]; then
  relevant=$(jq -r --arg cwd "$current_dir_full" '
    .plugins
    | to_entries[]
    | select(
        .value
        | any(
            .scope == "user"
            or ((.projectPath // "") as $p | ($p | length) > 0 and ($cwd | startswith($p)))
          )
      )
    | .key
  ' "$plugins_file" 2>/dev/null || true)

  enabled_parts=()
  while IFS= read -r name; do
    [ -z "$name" ] && continue
    state="false"
    for f in "$current_dir_full/.claude/settings.local.json" \
             "$current_dir_full/.claude/settings.json" \
             "$HOME/.claude/settings.json"; do
      [ -f "$f" ] || continue
      v=$(jq -r --arg n "$name" '
        (.enabledPlugins // {})[$n]
        | if . == true or (type == "array" and length > 0) then "true"
          elif . == false then "false"
          else "" end
      ' "$f" 2>/dev/null || true)
      if [ -n "$v" ]; then state="$v"; break; fi
    done
    [ "$state" = "true" ] && enabled_parts+=("${name%@*}")
  done <<< "$relevant"

  if [ "${#enabled_parts[@]}" -gt 0 ]; then
    plugins_line="${enabled_parts[*]}"
  fi
fi

# ── Assemble segments ────────────────────────────────────────────────────────
sep=" · "
parts=()
[ -n "$current_dir" ] && parts+=("$current_dir")
[ -n "$model" ] && parts+=("$model")
[ -n "$ctx_str" ] && parts+=("$ctx_str")
if [ -n "$five_pct" ]; then
  parts+=("5h:${five_pct}%")
  [ -n "$five_reset_str" ] && parts+=("$five_reset_str")
fi

result=""
for part in "${parts[@]}"; do
  [ -n "$result" ] && result="${result}${sep}${part}" || result="$part"
done
printf '%s' "$result"
if [ -n "$plugins_line" ]; then
  printf '\n%s' "$plugins_line"
fi
