#!/usr/bin/env bash
set -euo pipefail
umask 077

codex_home="$1"
[[ "$codex_home" == /* ]] || codex_home="$PWD/$codex_home"
dry_run="$2"
files="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/files"
stage=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-codex.XXXXXXXX")
server_pid=""

cleanup() {
  if [ -n "$server_pid" ]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
  rm -rf -- "$stage"
}
trap cleanup EXIT

read_codex_response() {
  local response
  while IFS= read -r -t 15 response <&4; do
    if jq -e --argjson id "$1" '.id == $id' > /dev/null <<< "$response"; then
      jq -e 'if has("error") then error(.error.message) else true end' > /dev/null <<< "$response"
      return
    fi
  done
  echo "Codex app server stopped responding during config update" >&2
  return 1
}

render_config() {
  local request
  request=$(jq -c --arg statusline "$codex_home/statusline.jq" '
    .["mcp_servers.dotfiles_statusline.args"] = ["-nRc", "--unbuffered", "-f", $statusline]
    | {id: 1, method: "config/batchWrite", params: {
        edits: [to_entries[] | {keyPath: .key, value: .value, mergeStrategy: "replace"}]
      }}
  ' "$files/config.json")

  if [ -f "$stage/original-config.toml" ]; then
    cp "$stage/original-config.toml" "$stage/config.toml"
  fi
  mkfifo "$stage/requests" "$stage/replies"
  # The server must receive EOF only after it has replied to the write request.
  (cd "$stage" && CODEX_HOME="$stage" exec codex app-server --stdio) < "$stage/requests" > "$stage/replies" &
  server_pid=$!
  exec 3> "$stage/requests" 4< "$stage/replies"
  printf '%s\n' '{"id":0,"method":"initialize","params":{"clientInfo":{"name":"dotfiles","version":"1"}}}' >&3
  read_codex_response 0
  printf '%s\n' '{"method":"initialized"}' "$request" >&3
  read_codex_response 1
  exec 3>&- 4<&-
  wait "$server_pid"
  server_pid=""
}

render_hooks() {
  local previous="$stage/original-hooks.json"
  if [ ! -f "$previous" ]; then
    cp "$files/hooks.json" "$stage/hooks.json"
    return
  fi

  jq --slurpfile managed "$files/hooks.json" '
    def upsert_group($group):
      ($group.hooks[0].command) as $command |
      (map((.hooks | length) == 1 and .hooks[0].command == $command) | index(true)) as $index |
      .[$index // length] = $group;
    reduce ($managed[0].hooks | to_entries[]) as $event
      (.; .hooks[$event.key] |= reduce $event.value[] as $group (. // []; upsert_group($group)))
  ' "$previous" > "$stage/hooks.json"
  if jq -e --slurpfile merged "$stage/hooks.json" '. == $merged[0]' "$previous" > /dev/null; then
    cp "$previous" "$stage/hooks.json"
  fi
}

copy_atomic() {
  local source="$1" target="$2" temporary
  temporary=$(mktemp "$target.XXXXXXXX")
  if ! cp "$source" "$temporary" || ! mv -f "$temporary" "$target"; then
    rm -f "$temporary"
    return 1
  fi
}

apply_update() {
  local name="$1" previous="$stage/original-$1" target="$codex_home/$1"
  if cmp -s "$previous" "$stage/$name"; then
    printf '%s unchanged\n' "$name"
  elif [ "$dry_run" = "1" ]; then
    printf '%s planned\n' "$name"
  else
    if [ -e "$target" ] || [ -e "$previous" ]; then
      if ! cmp -s "$target" "$previous"; then
        printf '%s changed during installation. Rerun the Codex role.\n' "$target" >&2
        return 1
      fi
      copy_atomic "$previous" "$target.bak"
    fi
    if [ -L "$target" ]; then
      target=$(realpath -- "$target")
    fi
    copy_atomic "$stage/$name" "$target"
    printf '%s updated\n' "$name"
  fi
}

for name in config.toml hooks.json; do
  if [ -f "$codex_home/$name" ]; then
    cp "$codex_home/$name" "$stage/original-$name"
  fi
done
render_config
render_hooks
apply_update config.toml
apply_update hooks.json
