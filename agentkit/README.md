# agentkit

Connects [agentkit](https://github.com/Karetski/agentkit), a separate repo with skills, always-on coding conduct and a hook, to Claude Code and Codex. The role runs agentkit's own `install.py` and does nothing if there is no checkout at `~/Developer/agentkit`. Set `AGENTKIT_DIR` in `vars/local.sh` to use another location.

agentkit adds to files that the `claude` and `codex` roles deploy: `~/.claude/settings.json` and `~/.codex/AGENTS.md`, which `~/.claude/CLAUDE.md` links to. Those roles therefore use `deploy_with_agentkit`, which puts agentkit's parts into the file before deploying it. A plain `deploy_file` would remove them on every run.

After changing agentkit's `AGENTS.md`, run `make install` again to refresh the copy in `~/.codex/AGENTS.md`. Codex skips the hook until you trust it through `/hooks`.
