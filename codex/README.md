# codex

Manages user-level settings for an existing Codex CLI installation. Apply with `make install-tag TAG=codex`. The role uses `$CODEX_HOME` or `~/.codex` and requires `jq`.

## Settings

- `gpt-6.3-astra` with high reasoning effort and low verbosity.
- Workspace sandbox with on-request approvals routed through Auto-review.
- Inline terminal UI with a compact footer, for example `Developer/dotfiles · GPT-6.3-Astra high · ctx:14k/475k (3%) · 5h:9% · 3h27m`. The context percentage uses the full model window. `5h` shows the percentage of the five-hour limit used, followed by the countdown when a reset time is available.
- Skill descriptions shown to the model, so it can choose a skill by what it does. Codex omits them by default.
- Global `AGENTS.md` with style and attribution rules, no worktrees, when to ask, and safety. Claude Code reads the same file through a link, so keep its wording free of terms that only one of them knows.

The installer updates the managed keys in `config.toml` and adds its entries to `hooks.json`. Existing project trust, hook approvals, and the Rex session hook are preserved. Settings changes retain a private `.bak` copy.

The footer uses Codex's experimental custom status line, tested with Codex CLI 0.177.3. The local provider formats snapshots over stdio with `jq`. Open a new Codex session after applying the role. [Codex custom status line guide](https://github.com/openai/codex/blob/rust-v0.177.3/codex-rs/skills/src/assets/samples/create-statusline/SKILL.md)

## Hooks

Open a new Codex session after installing and review and trust the three new entries in `/hooks`. [Codex hook documentation](https://learn.chatgpt.com/docs/hooks#review-and-trust-hooks)

- `PreToolUse` checks shell commands for destructive patterns and AI attribution, reusing the Claude guard and adding Codex attribution checks.
- `PreToolUse` protects `vars/local.sh`, `.env`, and `.claude/settings.local.json` in `apply_patch` calls.
- `PostToolUse` runs `bash -n` after `apply_patch` edits to shell scripts.

## Workflows

- `$code-simplifier` cleans up recent changes while preserving behavior.
- `$code-review` reviews a GitHub pull request and reports actionable findings in the conversation by default.
- `/review` runs Codex's built-in review of local changes, a branch comparison, or a commit. [Codex review documentation](https://learn.chatgpt.com/docs/codex/cli)
