#!/usr/bin/env bash
# Installs terminal Emacs and deploys init.el. Packages (Vertico, Consult,
# Treemacs, …) install from ELPA/MELPA on first launch; tree-sitter grammars
# compile on first use of each language. Language servers come from Neovim's
# Mason (neovim role) and node via the nvm role, resolved at launch time.
ensure_brew_formula emacs

ensure_dir "$HOME/.config/emacs"

# ~/.emacs and ~/.emacs.d take precedence over ~/.config/emacs; warn instead of
# moving them so existing setups aren't silently disabled
for _emacs_legacy in "$HOME/.emacs" "$HOME/.emacs.el" "$HOME/.emacs.d"; do
  if [ -e "$_emacs_legacy" ]; then
    _log_note "$(_shorten "$_emacs_legacy")" "shadows ~/.config/emacs — remove to use this config"
  fi
done

deploy_file "$DOTFILES_DIR/emacs/files/.config/emacs/init.el" "$HOME/.config/emacs/init.el"
_sanitize_bak "$HOME/.config/emacs/init.el"
# sanitize-ignore lists state files Emacs and its packages create at runtime
_sanitize_dir "$HOME/.config/emacs" "$DOTFILES_DIR/emacs/sanitize-ignore" "init.el"
