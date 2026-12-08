# emacs

Terminal Emacs set up as a lightweight, **non-modal** VS Code alternative for reading code and making small edits. Installs the `emacs` Homebrew formula (terminal-only build, so `emacs` opens in the terminal) and deploys `~/.config/emacs/init.el`.

Packages install from GNU ELPA / NonGNU ELPA / MELPA on first launch (stable GNU releases preferred). Tree-sitter grammars are cloned and compiled (`git` + `cc`) into `~/.config/emacs/tree-sitter/` the first time each language is opened. `~/.emacs` or `~/.emacs.d` take precedence over `~/.config/emacs`; the install warns if either exists.

## Packages

| Package | Purpose |
|---------|---------|
| `treemacs` | File tree, follows the current project and file; single click opens |
| `vertico` + `orderless` + `marginalia` | Fuzzy completion UI for every prompt (files, commands, buffers) |
| `consult` | Find in file, project ripgrep search, outline, buffer switching, xref results |
| `kkp` | Kitty keyboard protocol, so `Ctrl+Shift+…`, `Ctrl+.`, `Ctrl+Tab` and `Cmd` reach Emacs |
| `swift-mode`, `gdscript-mode` | Languages without built-in modes |
| Built-in `eglot` | LSP: definition, references, rename, code actions, outline |
| Built-in `project.el`, tree-sitter modes, `which-key`, `cua-mode`, `completion-preview-mode` | Projects, highlighting, key hints, VS Code-style editing, inline completion |

## Language servers

Eglot starts automatically for Python, Rust, Go, JS/TS/TSX, C/C++, Lua, Bash, JSON, YAML, TOML and Swift. Servers come from Neovim's Mason (`~/.local/share/nvim/mason/bin`, `neovim` role), with the newest nvm node prepended to `PATH` for Node-based servers. Overrides: `taplo` for TOML, `xcrun sourcekit-lsp` for Swift. GDScript connects to the Godot editor on port 6005 via `gdscript-mode` (`M-x eglot` with Godot running).

## Key bindings

Ctrl-only shortcuts work in any terminal. `Ctrl+Shift+…`, `Ctrl+.`, `Ctrl+Tab`, `Ctrl+-` and `Cmd+…` need a terminal that supports the kitty keyboard protocol (Ghostty does) and doesn't claim the key itself; the fallback column works everywhere (`M-` = Option as Meta).

| Action | Key | Fallback |
|--------|-----|----------|
| Quick open file in project | `C-p` / `Cmd+P` | |
| Command palette | `C-S-p` / `Cmd+Shift+P` | `F1`, `M-x` |
| Save | `C-s` / `Cmd+S` | |
| Find in file | `C-f` / `Cmd+F` | |
| Search in project (ripgrep) | `C-S-f` / `Cmd+Shift+F` | `M-F` |
| Replace in file | | `M-%` |
| Copy / cut / paste selection | `C-c` / `C-x` / `C-v` (with selection) | |
| Undo / redo | `C-z` / `C-y`, `C-S-z` | |
| Comment line | `C-/` / `Cmd+/` | |
| Close buffer | `C-w` / `Cmd+W` | |
| Switch buffer / recent file | `C-Tab` | `C-x b` |
| Toggle file tree | `C-b` / `Cmd+B` | |
| Focus file tree | `C-S-e` / `Cmd+Shift+E` | `M-0` |
| Go to definition | `F12` | `M-.` |
| Find references | `Shift+F12` | `M-?` |
| Go back | `C--` | `M-,` |
| Outline (symbols in file) | `C-S-o` / `Cmd+Shift+O` | `M-o` |
| Workspace symbols | `C-t` / `Cmd+T` | |
| Rename symbol | `F2` | |
| Code actions / quick fix | `C-.` / `Cmd+.` | `C-c .` |
| Go to line | | `M-g g` |
| Cancel | `Esc` (kitty protocol) | `C-g` |

Remaining Emacs defaults are unchanged (`C-g` cancel, `C-x` / `C-c` prefixes when nothing is selected, `C-a` / `C-e` line start/end). Clipboard goes through `pbcopy` / `pbpaste`. Mouse is enabled; hold Option (or Shift, depending on the terminal) for terminal-native text selection.
