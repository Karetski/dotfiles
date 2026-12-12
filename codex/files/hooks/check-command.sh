#!/usr/bin/env bash
set -euo pipefail

payload=$(cat)
bash "$(dirname "${BASH_SOURCE[0]}")/block-dangerous.sh" <<< "$payload"

command=$(jq -r '.tool_input.command // ""' <<< "$payload")
if grep -Eq 'git[[:space:]].*commit|gh[[:space:]]+(pr|issue)[[:space:]]' <<< "$command" &&
   grep -Eiq 'co-authored-by:.*codex|generated (with|by) (\[)?codex|chatgpt\.com/(c/|codex/(tasks|sessions)/)' <<< "$command"; then
  echo 'Blocked: command adds AI attribution. Remove it and retry.' >&2
  exit 2
fi
