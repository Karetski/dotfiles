#!/usr/bin/env bash
set -euo pipefail

check="$1"
hook_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
payload=$(cat)
cwd=$(jq -er '.cwd' <<< "$payload")
patch=$(jq -er '.tool_input.command' <<< "$payload")
cd -- "$cwd"

check_path() {
  jq -n --arg path "$1" '{tool_input: {file_path: $path}}' | bash "$hook_dir/$check.sh"
}

while IFS= read -r line; do
  line=${line%$'\r'}
  case "$line" in
    '*** Add File: '*|'*** Update File: '*|'*** Delete File: '*|'*** Move to: '*)
      file_path=${line#*: }
      [[ "$file_path" == /* ]] || file_path="$cwd/$file_path"
      check_path "$file_path"
      if [[ "$check" == "protect-files" ]]; then
        resolved_path=$(realpath -q -- "$file_path" || true)
        if [[ -n "$resolved_path" && "$resolved_path" != "$file_path" ]]; then
          check_path "$resolved_path"
        fi
      fi
      ;;
  esac
done <<< "$patch"
