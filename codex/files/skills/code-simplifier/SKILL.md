---
name: code-simplifier
description: Simplify recently modified code for clarity and consistency while preserving behavior. Use when asked to simplify, polish, or clean up a specific change or diff.
---

Start from the requested diff or the code changed for the current task. Read the surrounding code and the applicable repository instructions before editing.

Prefer clear names and straightforward control flow. Flatten unnecessary nesting and remove redundant state, branches, comments, or wrappers where doing so leaves the existing behavior intact. Keep useful abstractions and established local idioms. Preserve public interfaces, side effects, error behavior, and edge cases.

Keep edits within the requested scope and run the focused checks that cover the change. Summarize what became simpler and any verification gaps.
