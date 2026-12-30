#!/usr/bin/env bash

# Runs after the claude and codex roles, which deploy the files it adds to
if [ ! -f "$AGENTKIT_DIR/install.py" ]; then
  _log_skip "agentkit" "no checkout at $(_shorten "$AGENTKIT_DIR")"
elif python3 "$AGENTKIT_DIR/install.py" --check > /dev/null 2>&1; then
  _log_skip "agentkit" "no change"
elif [ "$DRY_RUN" = "1" ]; then
  _log_dry "agentkit" "would update"
else
  python3 "$AGENTKIT_DIR/install.py" > /dev/null
  _log_ok "agentkit" "updated"
fi
