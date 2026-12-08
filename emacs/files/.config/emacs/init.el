;;; init.el --- Non-modal terminal Emacs with VS Code-style keys -*- lexical-binding: t; -*-

;; Managed by dotfiles (emacs role). Edits made here are overwritten on the
;; next install; Customize writes to custom.el instead of this file.

;;; Packages

(require 'package)
(setq package-archives
      '(("gnu"    . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa"  . "https://melpa.org/packages/"))
      ;; Prefer stable GNU/NonGNU releases; MELPA only for what isn't there
      package-archive-priorities '(("gnu" . 10) ("nongnu" . 5) ("melpa" . 0))
      ;; Missing packages are installed on first launch
      use-package-always-ensure t)

;;; Files and state

(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file 'noerror 'nomessage)

;; Keep backup/auto-save files out of project directories
(let ((backups (locate-user-emacs-file "backups/"))
      (autosaves (locate-user-emacs-file "auto-save/")))
  (make-directory backups t)
  (make-directory autosaves t)
  (setq backup-directory-alist `(("." . ,backups))
        auto-save-file-name-transforms `((".*" ,autosaves t))
        create-lockfiles nil))

(global-auto-revert-mode 1)
(setq global-auto-revert-non-file-buffers t)
(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)

;;; PATH for language servers

(defun my/prepend-path (dir)
  "Put DIR first on `exec-path' and PATH when it exists."
  (when (file-directory-p dir)
    (add-to-list 'exec-path dir)
    (setenv "PATH" (concat dir path-separator (getenv "PATH")))))

;; Reuse servers installed by Neovim's Mason (neovim role)
(my/prepend-path (expand-file-name "~/.local/share/nvim/mason/bin"))
;; nvm exposes node only via an interactive-zsh function; Node-based servers
;; need it on PATH no matter how Emacs was launched
(when-let* ((nodes (file-expand-wildcards (expand-file-name "~/.nvm/versions/node/*/bin"))))
  (my/prepend-path (car (last (sort nodes #'string-version-lessp)))))

;;; UI

(setq inhibit-startup-screen t
      initial-scratch-message nil
      ring-bell-function #'ignore
      use-short-answers t
      scroll-conservatively 101
      scroll-margin 3)
(menu-bar-mode -1)
(column-number-mode 1)
(setq project-mode-line t)
(setq-default indent-tabs-mode nil)
(electric-pair-mode 1)
(which-key-mode 1)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)
(add-hook 'text-mode-hook #'display-line-numbers-mode)

;; Mouse: click to place cursor/select windows, wheel scrolling, tree clicks.
;; Hold Option (or Shift, depending on terminal) to use terminal selection.
(xterm-mouse-mode 1)

;; Solid window divider instead of the default "|"
(unless standard-display-table
  (setq standard-display-table (make-display-table)))
(set-display-table-slot standard-display-table 'vertical-border ?│)

;;; macOS clipboard (terminal Emacs has no native clipboard access)

(when (executable-find "pbcopy")
  (defun my/clipboard-copy (text)
    (let ((process-connection-type nil)
          (process-environment (cons "LANG=en_US.UTF-8" process-environment))
          (coding-system-for-write 'utf-8))
      (let ((proc (start-process "pbcopy" nil "pbcopy")))
        (process-send-string proc text)
        (process-send-eof proc))))
  (defun my/clipboard-paste ()
    (let* ((process-environment (cons "LANG=en_US.UTF-8" process-environment))
           (coding-system-for-read 'utf-8)
           (text (shell-command-to-string "pbpaste")))
      (unless (or (string-empty-p text) (equal text (car kill-ring)))
        text)))
  (setq interprogram-cut-function #'my/clipboard-copy
        interprogram-paste-function #'my/clipboard-paste))

;;; Keyboard protocol

;; Kitty keyboard protocol: lets C-S-<letter>, C-., C-<tab> and Cmd (super)
;; reach Emacs in terminals that support it. Without support those keys are
;; simply not received; every action below also has a plain fallback.
(use-package kkp
  :config (global-kkp-mode 1))

;;; Syntax highlighting (tree-sitter)

;; Use tree-sitter modes everywhere; grammars are cloned and compiled
;; (git + cc) into tree-sitter/ the first time a language is opened.
(setopt treesit-enabled-modes t
        treesit-auto-install-grammar 'always)

(use-package swift-mode)
(use-package gdscript-mode)

;;; Completion UI

(use-package vertico
  :init (vertico-mode 1))

(use-package orderless
  :custom
  ;; Space-separated fragments in any order; flex gives VS Code-style fuzzy
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles basic partial-completion))))
  (orderless-matching-styles '(orderless-literal orderless-regexp orderless-flex)))

(use-package marginalia
  :init (marginalia-mode 1))

(use-package consult
  :bind (([remap switch-to-buffer] . consult-buffer)
         ([remap goto-line]        . consult-goto-line)
         ([remap imenu]            . consult-imenu))
  :custom
  (xref-show-xrefs-function #'consult-xref)
  (xref-show-definitions-function #'consult-xref))

;; Inline completion suggestions while typing (TAB accepts)
(add-hook 'prog-mode-hook #'completion-preview-mode)

;;; File tree

(use-package treemacs
  :defer t
  :custom (treemacs-width 32)
  :config
  (treemacs-follow-mode 1)
  (treemacs-filewatch-mode 1)
  ;; Show only the current project's tree, switching with the buffer
  (treemacs-project-follow-mode 1)
  ;; Single click opens files / toggles directories
  (keymap-set treemacs-mode-map "<mouse-1>" #'treemacs-single-click-expand-action))

(defun my/toggle-explorer ()
  "Show or hide the file tree without leaving the current window."
  (interactive)
  (require 'treemacs)
  (if (eq (treemacs-current-visibility) 'visible)
      (delete-window (treemacs-get-local-window))
    (save-selected-window
      (if (project-current)
          (treemacs-add-and-display-current-project-exclusively)
        (treemacs)))))

(defun my/focus-explorer ()
  "Open the file tree if needed and move focus to it."
  (interactive)
  (require 'treemacs)
  (unless (eq (treemacs-current-visibility) 'visible)
    (my/toggle-explorer))
  (treemacs-select-window))

;;; Projects

(defun my/quick-open ()
  "Open a file from the current project, or any file outside a project."
  (interactive)
  (if (project-current)
      (project-find-file)
    (call-interactively #'find-file)))

;;; Language servers

(use-package eglot
  :ensure nil
  :hook ((python-ts-mode rust-ts-mode go-ts-mode
          js-ts-mode typescript-ts-mode tsx-ts-mode
          c-ts-mode c++-ts-mode lua-ts-mode bash-ts-mode
          json-ts-mode yaml-ts-mode toml-ts-mode swift-mode)
         . eglot-ensure)
  :custom
  (eglot-autoshutdown t)
  (eglot-extend-to-xref t)
  (eglot-events-buffer-config '(:size 0))
  :config
  ;; taplo (from Mason) instead of Eglot's default tombi
  (add-to-list 'eglot-server-programs '((toml-ts-mode) . ("taplo" "lsp" "stdio")))
  ;; Eglot ships no Swift entry; sourcekit-lsp comes with Xcode
  (add-to-list 'eglot-server-programs '(swift-mode . ("xcrun" "sourcekit-lsp"))))

;;; VS Code-style keys

;; C-c / C-x / C-v copy, cut, paste when text is selected (otherwise C-c and
;; C-x stay Emacs prefixes); C-z undo; typing replaces the selection.
(setq cua-keep-region-after-copy t)
(cua-mode 1)

(defun my/bind (keys command)
  "Bind each of KEYS globally to COMMAND."
  (dolist (key keys)
    (keymap-global-set key command)))

;; Cmd (s-) variants only arrive when the terminal passes Cmd through via the
;; kitty protocol; Cmd+Shift arrives as either s-X or S-s-x.
(my/bind '("C-p" "s-p")                         #'my/quick-open)
(my/bind '("C-S-p" "s-P" "S-s-p" "<f1>")        #'execute-extended-command)
(my/bind '("C-s" "s-s")                         #'save-buffer)
(my/bind '("C-f" "s-f")                         #'consult-line)
(my/bind '("C-S-f" "s-F" "S-s-f" "M-F")         #'consult-ripgrep)
(my/bind '("C-y" "C-S-z" "s-Z" "S-s-z")         #'undo-redo)
(my/bind '("s-z")                               #'undo)
(my/bind '("s-c")                               #'kill-ring-save)
(my/bind '("s-x")                               #'kill-region)
(my/bind '("s-v")                               #'yank)
(my/bind '("s-a")                               #'mark-whole-buffer)
(my/bind '("C-w" "s-w")                         #'kill-current-buffer)
(my/bind '("C-b" "s-b")                         #'my/toggle-explorer)
(my/bind '("C-S-e" "s-E" "S-s-e" "M-0")         #'my/focus-explorer)
(my/bind '("C-<tab>")                           #'consult-buffer)
;; Terminals send C-/ as C-_ unless the kitty protocol is active
(my/bind '("C-/" "C-_" "s-/")                   #'comment-line)
(my/bind '("<escape>")                          #'keyboard-escape-quit)

;; Code navigation
(my/bind '("<f12>")                             #'xref-find-definitions)
(my/bind '("S-<f12>")                           #'xref-find-references)
(my/bind '("C--" "M-,")                         #'xref-go-back)
(my/bind '("C-S-o" "s-O" "S-s-o" "M-o")         #'consult-imenu)
(my/bind '("C-t" "s-t")                         #'xref-find-apropos)
(my/bind '("<f2>")                              #'eglot-rename)
(my/bind '("C-." "s-." "C-c .")                 #'eglot-code-actions)

;;; init.el ends here
