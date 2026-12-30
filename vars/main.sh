#!/usr/bin/env bash
# Shared variables for all install scripts.
# Machine-specific overrides go in vars/local.sh (gitignored).

# Checkout of https://github.com/Karetski/agentkit, used if it exists
AGENTKIT_DIR="${AGENTKIT_DIR:-$HOME/Developer/agentkit}"

# Roles that prompt before applying (unless ENABLE_OPTIONAL_<NAME>=1 in local.sh)
OPTIONAL_ROLES=(
  claude
  docker-desktop
  bun
)
