#!/usr/bin/env bash

install_codex_settings() {
  if ! command -v codex > /dev/null 2>&1; then
    _log_skip "codex" "CLI is installed separately"
    return
  fi
  if ! command -v jq > /dev/null 2>&1; then
    if [ "$DRY_RUN" = "1" ]; then
      _log_dry "codex" "requires jq before settings can be planned"
      return
    fi
    _log_err "codex requires jq. Run make install-tag TAG=jq first."
    return 1
  fi

  local codex_home="${CODEX_HOME:-$HOME/.codex}"
  local codex_files="$DOTFILES_DIR/codex/files"
  local hook status name updates

  ensure_dir "$codex_home" "0700"
  ensure_dir "$codex_home/dotfiles-hooks"
  for hook in "$DOTFILES_DIR/claude/files/hooks/"*.sh "$codex_files/hooks/"*.sh; do
    deploy_file "$hook" "$codex_home/dotfiles-hooks/$(basename "$hook")" "0755"
  done
  deploy_with_agentkit "$codex_files/AGENTS.md" "$codex_home/AGENTS.md" "0644"
  deploy_file "$codex_files/statusline.jq" "$codex_home/statusline.jq" "0644"
  ensure_dir "$codex_home/skills/code-review"
  deploy_file "$codex_files/skills/code-review/SKILL.md" "$codex_home/skills/code-review/SKILL.md" "0644"
  ensure_dir "$codex_home/skills/code-simplifier"
  deploy_file "$codex_files/skills/code-simplifier/SKILL.md" "$codex_home/skills/code-simplifier/SKILL.md" "0644"

  updates=$(bash "$DOTFILES_DIR/codex/update-settings.sh" "$codex_home" "$DRY_RUN")
  while read -r name status; do
    case "$status" in
      unchanged) _log_skip "$(_shorten "$codex_home/$name")" "no change" ;;
      planned)   _log_dry "$(_shorten "$codex_home/$name")" "would update managed settings" ;;
      updated)   _log_ok "$(_shorten "$codex_home/$name")" "updated managed settings" ;;
    esac
    _sanitize_bak "$codex_home/$name"
  done <<< "$updates"
  _sanitize_bak "$codex_home/AGENTS.md"
  _sanitize_bak "$codex_home/statusline.jq"
}

install_codex_settings
