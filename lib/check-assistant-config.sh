#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
claude_files="$repo_dir/claude/files"
codex_files="$repo_dir/codex/files"

if ! command -v jq > /dev/null 2>&1; then
  printf 'Claude and Codex config check requires jq. Run make install-tag TAG=jq first.\n' >&2
  exit 1
fi

jq -ne \
  --slurpfile claude "$claude_files/settings.json" \
  --slurpfile codex "$codex_files/config.json" \
  --slurpfile codex_hooks "$codex_files/hooks.json" '
  def require($ok; $message): if $ok then . else error($message) end;

  # Claude can ignore the top-level effortLevel. Require per-model settings.
  def claude_efforts:
    .model as $model
    | [(.modelSettings // {} | to_entries[])
       | select(.key == $model or (.key | startswith("claude-\($model)-")))
       | .value.effortLevel]
    | unique;

  def has_hook($event; $tool; $command):
    any(.hooks[$event][]?; .matcher as $matcher
      | ($tool | test($matcher // ""))
        and any(.hooks[]?; .type == "command" and .command == $command));

  def codex_hook($script):
    "bash \"${CODEX_HOME:-$HOME/.codex}/dotfiles-hooks/\($script)\"";

  $claude[0] as $claude | $codex[0] as $codex | $codex_hooks[0] as $codex_hooks
  | require(($codex.model_reasoning_effort | type == "string" and length > 0)
      and ($claude | claude_efforts) == [$codex.model_reasoning_effort];
      "Claude per-model effortLevel must match Codex model_reasoning_effort")
  | require(($claude.env.CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN == "1")
      == ($codex["tui.alternate_screen"] == "never");
      "Claude and Codex alternate-screen settings differ")
  | require($claude.sandbox.enabled == true and $codex.sandbox_mode == "workspace-write";
      "Claude and Codex must both enable their workspace sandbox")
  | require($claude.statusLine.type == "command" and $claude.statusLine.command == "~/.claude/statusline.sh"
      and $codex["features.tui_extensions_statusline"] == true
      and $codex["mcp_servers.dotfiles_statusline.command"] == "jq"
      and $codex["tui.status_line_provider"] == {server: "dotfiles_statusline", tool: "statusline"};
      "Claude and Codex must both point to their managed status lines")
  | require(($claude | has_hook("PreToolUse"; "Bash"; "~/.claude/hooks/block-dangerous.sh"))
      and ($codex_hooks | has_hook("PreToolUse"; "Bash"; codex_hook("check-command.sh")));
      "Claude and Codex must both register the shell command guard")
  | require((all("Edit", "Write"; . as $tool | $claude
        | has_hook("PreToolUse"; $tool; "~/.claude/hooks/protect-files.sh")
          and has_hook("PostToolUse"; $tool; "~/.claude/hooks/check-syntax.sh")))
      and ($codex_hooks | has_hook("PreToolUse"; "apply_patch"; codex_hook("check-patch.sh") + " protect-files")
        and has_hook("PostToolUse"; "apply_patch"; codex_hook("check-patch.sh") + " check-syntax"));
      "Claude and Codex must both register protected-file and shell-syntax guards")
  | true' > /dev/null

check_statusline() {
  local used="$1" window="$2" pct="$3" reset="$4" expected="Sample high · $5"
  local fixture claude_line codex_line

  fixture=$(jq -nc --argjson used "$used" --argjson window "$window" --argjson pct "$pct" --argjson reset "$reset" '
    {
      claude: {
        model: {display_name: "Claude Sample"}, effort: {level: "high"},
        context_window: {context_window_size: $window, current_usage: {input_tokens: $used}},
        rate_limits: {five_hour: {used_percentage: $pct, resets_at: $reset}}
      },
      codex: {
        jsonrpc: "2.0", id: 1, method: "resources/read", params: {
          uri: "ui://dotfiles-statusline/footer",
          _meta: {"com.openai/codex-statusline-state": {
            thread: {
              model: {display_name: "Sample", reasoning_level: "high"},
              usage: {context: {context_window_size: $window, used_tokens: $used}}
            },
            account: {rate_limits: [{limit_id: "codex", primary_limit: {window_minutes: 10080, used_percent: 25},
              secondary_limit: {window_minutes: 300, used_percent: $pct, resets_at: $reset}}]}
          }}
        }
      }
    }')
  claude_line=$(jq -c .claude <<< "$fixture" | TERM=xterm NO_COLOR= bash "$claude_files/statusline.sh")
  codex_line=$(jq -c .codex <<< "$fixture" | TERM=xterm NO_COLOR= jq -nRc --unbuffered -f "$codex_files/statusline.jq" | jq -er '.result.contents[0].text | fromjson | strings')
  if [ "$claude_line" != "$expected" ]; then
    printf 'Claude status line drift for context %s, five-hour usage %s. Expected %q, got %q.\n' "$used" "$pct" "$expected" "$claude_line" >&2
    return 1
  fi
  if [ "$codex_line" != "$expected" ]; then
    printf 'Codex status line drift for context %s, five-hour usage %s. Expected %q, got %q.\n' "$used" "$pct" "$expected" "$codex_line" >&2
    return 1
  fi
}

check_statusline 14000 475000 null null 'ctx:14k/475k (3%)'
check_statusline 0 100000 37 1 'ctx:0/100k (0%) · 5h:37% · now'
check_statusline 69999 100000 89.49 null 'ctx:69k/100k (70%) · 5h:89%'
check_statusline 90000 100000 89.5 null 'ctx:90k/100k (90%) · 5h:90%'
check_statusline 69000 100000 105 1 'ctx:69k/100k (69%) · 5h:100% · now'
check_statusline null 100000 null null 'ctx:100k window'
check_statusline 14000 null null null 'ctx:14k used'

printf 'Claude and Codex managed settings and status lines are in sync.\n'
