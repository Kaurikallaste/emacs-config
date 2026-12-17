;;; init.el --- Main configuration -*- lexical-binding: t; -*-

;;; Commentary:
;; Base configuration for general and agentic development.
;; Written for Emacs 31.

;;; Code:

;;;; Startup housekeeping

;; Restore GC and file handlers deferred in early-init.el once started.
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 64 1024 1024)
                  gc-cons-percentage 0.1
                  file-name-handler-alist my--file-name-handler-alist)
            (message "Emacs ready in %s with %d GCs."
                     (emacs-init-time "%.2fs") gcs-done)))

;; Keep Customize's writes out of init.el.
(setq custom-file (locate-user-emacs-file "custom.el"))
(when (file-exists-p custom-file)
  (load custom-file nil 'nomessage))

;;;; Package management

(require 'package)
(setq package-archives
      '(("gnu"    . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa"  . "https://melpa.org/packages/"))
      package-archive-priorities
      '(("gnu" . 30) ("nongnu" . 20) ("melpa" . 10)))
(package-initialize)

(require 'use-package)
(setq use-package-always-ensure t
      use-package-expand-minimally t)

;;;; Core defaults

(use-package emacs
  :ensure nil
  :custom
  ;; Files
  (make-backup-files nil)
  (auto-save-default t)
  (auto-save-file-name-transforms
   `((".*" ,(locate-user-emacs-file "auto-save/") t)))
  (create-lockfiles nil)
  (global-auto-revert-non-file-buffers t)
  ;; Editing
  (indent-tabs-mode nil)
  (tab-width 4)
  (require-final-newline t)
  (sentence-end-double-space nil)
  (xref-search-program 'ripgrep)
  ;; UI
  (use-short-answers t)
  (ring-bell-function #'ignore)
  (scroll-conservatively 101)
  (scroll-margin 2)
  :config
  (make-directory (locate-user-emacs-file "auto-save/") t)
  (global-auto-revert-mode 1)   ; pick up changes made on disk (e.g. by agents)
  (column-number-mode 1)
  (show-paren-mode 1)
  (delete-selection-mode 1)
  (savehist-mode 1)
  (save-place-mode 1)
  (recentf-mode 1))

;;;; Server

;; Start a server so `emacsclient' (editors, git, agents) can reach this
;; session.  Skipped when one is already running, e.g. under --daemon.
(use-package server
  :ensure nil
  :hook (after-init . my-server-start-maybe)
  :preface
  (defun my-server-start-maybe ()
    "Start the Emacs server unless one is already running."
    (require 'server)
    (unless (server-running-p)
      (server-start))))

;;;; Session

;; Reopen last session's buffers when Emacs starts.  Run as a daemon
;; (open windows with `emacsclient -c'), buffers already outlive their
;; windows; this brings them back after the daemon restarts, e.g. after
;; a reboot.  A daemon starts with no window, so only buffers come back,
;; not the window layout.  Saved to ~/.emacs.d/.emacs.desktop.
(use-package desktop
  :ensure nil
  :custom
  ;; Always save without asking; a daemon has nowhere to show the prompt.
  (desktop-save t)
  ;; Load the saved session even if a crashed Emacs left its lock behind,
  ;; but not while another running Emacs holds it.
  (desktop-load-locked-desktop 'check-pid)
  :config
  (desktop-save-mode 1))

;;;; Line numbers

(use-package display-line-numbers
  :ensure nil
  :hook ((prog-mode text-mode conf-mode) . display-line-numbers-mode)
  :custom
  (display-line-numbers-width 3)
  (display-line-numbers-grow-only t))

;;;; Theme

(use-package gruvbox-theme
  :config
  (load-theme 'gruvbox-dark-medium t))

(set-face-attribute 'default nil :font "JetBrains Mono-11")

;;;; Buffers

;; ibuffer on C-x C-b: buffers grouped by kind, with internal *...* log
;; buffers hidden.  `/ /' shows all buffers again; `m' marks, `D' kills.
(use-package ibuffer
  :ensure nil
  :bind ("C-x C-b" . ibuffer)
  :hook (ibuffer-mode . my-ibuffer-setup)
  :custom
  (ibuffer-show-empty-filter-groups nil)
  (ibuffer-saved-filter-groups
   '(("default"
      ("Agents" (mode . agent-shell-mode))
      ("Magit" (or (name . "\\`magit") (name . "\\`COMMIT_EDITMSG\\'")))
      ("Compilation" (or (mode . compilation-mode) (mode . grep-mode)))
      ("Files" (visiting-file)))))
  :preface
  (defun my-ibuffer-setup ()
    "Group buffers and hide internal ones in a new ibuffer."
    (setq ibuffer-filtering-qualifiers
          '((not (or (and (starred-name)
                          (not (or (mode . compilation-mode)
                                   (mode . grep-mode))))
                     (name . "\\`acp-client-stderr")))))
    (ibuffer-switch-to-saved-filter-groups "default")))

;;;; Version control

;; Magit: a full Git interface.  `C-c g' opens the status buffer for the
;; current repository; press `?' there for the list of commands.
(use-package magit
  :bind ("C-c g" . magit-status))

;; `M-x my/config-pull' fetches this config from its git remote and
;; fast-forwards to it.  It refuses to merge, so local commits or
;; uncommitted edits are never touched; git's output goes to the
;; *config-pull* buffer.  Restart Emacs afterwards to load the changes.
(defun my/config-pull ()
  "Pull updates to this Emacs config from its git remote (fast-forward only)."
  (interactive)
  (let* ((default-directory user-emacs-directory)
         (buf (get-buffer-create "*config-pull*"))
         (old (string-trim (shell-command-to-string "git rev-parse HEAD"))))
    (with-current-buffer buf
      (let ((inhibit-read-only t)) (erase-buffer))
      (special-mode))
    (message "Pulling config...")
    (make-process
     :name "config-pull"
     :buffer buf
     :command '("git" "pull" "--ff-only")
     :sentinel
     (lambda (proc _event)
       (when (memq (process-status proc) '(exit signal))
         (let* ((default-directory user-emacs-directory)
                (new (string-trim (shell-command-to-string "git rev-parse HEAD")))
                (count (string-trim
                        (shell-command-to-string
                         (format "git rev-list --count %s..%s" old new)))))
           (cond
            ((/= (process-exit-status proc) 0)
             (display-buffer buf)
             (message "Config pull failed; see *config-pull*."))
            ((equal old new)
             (message "Config already up to date."))
            (t
             (message "Pulled %s commit%s; restart Emacs to load them."
                      count (if (equal count "1") "" "s"))))))))))

;;;; Markdown

;; markdown-mode: highlighting for .md files (headings, emphasis, links,
;; lists), with code blocks coloured in their own language.
(use-package markdown-mode
  :custom
  (markdown-fontify-code-blocks-natively t)
  (markdown-header-scaling t))

;;;; Org

;; `C-c o c' captures a TODO into ~/org/todo.org; `C-c o a' opens the
;; agenda (press `t' there for every TODO in ~/org).
(use-package org
  :ensure nil
  :bind (("C-c o a" . org-agenda)
         ("C-c o c" . org-capture))
  :custom
  (org-default-notes-file "~/org/todo.org")
  (org-agenda-files '("~/org"))
  (org-capture-templates
   '(("t" "Todo" entry (file "") "* TODO %?\n  %U"))))

;;;; Terminal

;; eat: a fast terminal emulator in pure elisp.  `M-x eat' opens one,
;; `M-x eat-project' one in the project root.
(use-package eat)

;;;; Evil

;; Vim keys everywhere.  evil-collection adds them to magit, dired,
;; ibuffer and friends; evil-org to Org and the agenda.  agent-shell,
;; term and eat start in insert state so typing goes straight through.
(use-package evil
  ;; NonGNU's 1.15.0 errors on Emacs 31 (void `evil-mode-buffers', evil#1983).
  :pin melpa
  :init
  (setq evil-want-keybinding nil
        evil-undo-system 'undo-redo)
  :config
  (evil-set-initial-state 'agent-shell-mode 'insert)
  (evil-set-initial-state 'term-mode 'insert)
  (evil-set-initial-state 'eat-mode 'insert)
  (defun my/goto-definition-or-references ()
    "Go to the definition, or list its references when already on it."
    (interactive)
    (let ((buffer (current-buffer))
          (bounds (bounds-of-thing-at-point 'symbol)))
      (evil-goto-definition)
      (when (and bounds
                 (eq (current-buffer) buffer)
                 (<= (car bounds) (point) (cdr bounds)))
        (xref-find-references (xref-backend-identifier-at-point (xref-find-backend))))))
  (evil-define-key 'motion 'global "gd" #'my/goto-definition-or-references)
  (evil-mode 1))

(use-package evil-collection
  :after evil
  :config
  (evil-collection-init))

(use-package evil-org
  :after (evil org)
  :hook (org-mode . evil-org-mode)
  :config
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

;;;; Code intelligence

;; Tree-sitter major modes (e.g. `python-ts-mode') parse code properly,
;; giving better highlighting and indentation.  Use the tree-sitter mode
;; for every language that has one, and offer to download and compile a
;; missing grammar the first time a file needs it.
(use-package treesit
  :ensure nil
  :custom
  (treesit-enabled-modes t)
  (treesit-auto-install-grammar 'ask))

;; Eglot: the built-in client for language servers (completion, go to
;; definition, rename, diagnostics).  Start it in any buffer with `M-x
;; eglot'.  It starts on its own only in modes listed in the hook below,
;; whose language servers are installed on this machine.
(use-package eglot
  :ensure nil
  :hook ((go-ts-mode rust-ts-mode php-ts-mode typescript-ts-mode tsx-ts-mode)
         . eglot-ensure)
  :bind (:map eglot-mode-map
              ("C-c l a" . eglot-code-actions)
              ("C-c l f" . eglot-format-buffer)
              ("C-c l r" . eglot-rename))
  :custom
  (eglot-autoshutdown t)        ; stop the server when its last buffer closes
  :config
  ;; PHP: use intelephense, which eglot doesn't list by default.
  ;;   npm install -g --prefix ~/.local intelephense
  (add-to-list 'eglot-server-programs
               '((php-mode phps-mode php-ts-mode) . ("intelephense" "--stdio")))
  ;; TypeScript/JavaScript: a project's own `typescript' package is used
  ;; when present; otherwise fall back to the global one.
  ;;   npm install -g --prefix ~/.local typescript typescript-language-server
  (add-to-list 'eglot-server-programs
               `(((js-mode :language-id "javascript")
                  (js-ts-mode :language-id "javascript")
                  (tsx-ts-mode :language-id "typescriptreact")
                  (typescript-ts-mode :language-id "typescript")
                  (typescript-mode :language-id "typescript"))
                 . ("typescript-language-server" "--stdio"
                    :initializationOptions
                    (:tsserver
                     (:fallbackPath
                      ,(expand-file-name
                        "~/.local/lib/node_modules/typescript/lib")))))))

;;;; Completion

;; Fido: a vertical list of matches under the minibuffer prompt (M-x,
;; C-x C-f, C-x b), with fuzzy matching.  RET picks the highlighted
;; match, C-n/C-p move, M-j takes exactly what was typed (e.g. a new
;; file name).  `completions-detailed' adds docs and info beside matches.
(use-package icomplete
  :ensure nil
  :custom
  (completions-detailed t)
  :init
  (fido-vertical-mode 1))

;; Corfu: a completion popup at point while typing, fed by eglot (or any
;; mode with completion).  TAB/RET insert, C-n/C-p or arrows move, C-g
;; closes.  The popupinfo extension shows docs next to the candidate.
(use-package corfu
  :custom
  (corfu-auto t)                ; pop up without pressing a key
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)         ; after 2 characters
  (corfu-cycle t)               ; wrap around at the ends of the list
  (corfu-popupinfo-delay '(0.5 . 0.2))
  :init
  (global-corfu-mode 1)
  (corfu-popupinfo-mode 1))

;; TAB indents, or completes when the line is already indented.
(setq tab-always-indent 'complete)

;;;; Agents

;; Make user-installed tools (claude, claude-agent-acp) visible to Emacs
;; even when started as a daemon with a minimal environment.
;; claude-agent-acp needs nvm's node; the system one (v18) is too old.
(dolist (bin (list (car (last (sort (file-expand-wildcards "~/.nvm/versions/node/v*/bin" t)
                                    #'string-version-lessp)))
                   (expand-file-name "~/.local/bin")))
  (when bin
    (add-to-list 'exec-path bin)
    (unless (member bin (split-string (or (getenv "PATH") "") path-separator))
      (setenv "PATH" (concat bin path-separator (getenv "PATH"))))))

;; agent-shell: chat with coding agents over ACP (Agent Client Protocol).
;; Claude Code needs the adapter:
;;   npm install -g --prefix ~/.local @agentclientprotocol/claude-agent-acp
(use-package agent-shell
  :commands (agent-shell agent-shell-anthropic-start-claude-code)
  :bind (("C-c a" . agent-shell)
         ("C-c s" . agent-shell-switch-buffer)
         ("C-c w" . my/agent-shell-ticket-worktree))
  :init
  (defun my/agent-shell-ticket-worktree (ticket)
    "Start an agent shell in a new git worktree and branch named TICKET."
    (interactive "sTicket key: ")
    (require 'agent-shell-worktree)
    (let (path)
      (cl-letf (((symbol-function 'agent-shell-worktree--generate-name)
                 (lambda () ticket))
                ((symbol-function 'read-directory-name)
                 (lambda (_prompt default &rest _) (setq path default))))
        (agent-shell-new-worktree-shell))
      (agent-shell-insert :text (format "Work on Jira ticket %s." ticket)
                          :shell-buffer (seq-first (agent-shell-project-buffers path)))))
  :config
  ;; Reuse the Claude Code CLI login (subscription), no API key needed.
  (setq agent-shell-anthropic-authentication
        (agent-shell-anthropic-make-authentication :login t))
  (setq agent-shell-markdown-image-max-width 0.2)
  (setq agent-shell-persistent-prompt-enabled nil)
  (defvar my/mermaid-jobs (make-hash-table :test #'equal))
  (defun my/mermaid-slice (start end png)
    (let* ((image (create-image png))
           (size (image-size image t))
           lines)
      (remove-text-properties start end '(display nil))
      (save-excursion
        (goto-char start)
        (while (< (point) end)
          (unless (eolp)
            (push (cons (point) (min end (line-end-position))) lines))
          (forward-line 1)))
      (let ((height (ceiling (cdr size) (max 1 (length lines))))
            (y 0))
        (dolist (line (nreverse lines))
          (put-text-property (car line) (cdr line) 'display
                             `((slice 0 ,y ,(car size) ,height) ,image))
          (setq y (+ y height))))))
  (defun my/mermaid-show (png)
    (dolist (buffer (agent-shell-buffers))
      (with-current-buffer buffer
        (save-excursion
          (goto-char (point-min))
          (let ((inhibit-read-only t) match)
            (while (setq match (text-property-search-forward 'my/mermaid png t))
              (my/mermaid-slice (prop-match-beginning match) (prop-match-end match) png)))))))
  (defun my/mermaid-render (context)
    (dolist (block (map-elt context :source-blocks))
      (when (and (equal (map-elt block :language) "mermaid") (map-elt block :complete)
                 (not (get-text-property (map-elt (map-elt block :block) :start) 'agent-shell-markdown-frozen)))
        (let* ((range (map-elt block :block))
               (start (map-elt range :start))
               (end (map-elt range :end))
               (png (expand-file-name (concat (md5 (map-elt block :body)) ".png")
                                      (agent-shell-cache-dir "mermaid"))))
          (put-text-property start end 'my/mermaid png)
          (cond
           ((file-exists-p png)
            (add-text-properties start end `(agent-shell-markdown-frozen t
                                             agent-shell-markdown-source ,(buffer-substring-no-properties start end)))
            (my/mermaid-slice start end png))
           ((not (gethash png my/mermaid-jobs))
            (let ((input (make-temp-file "mermaid" nil ".mmd" (map-elt block :body))))
              (puthash png 'running my/mermaid-jobs)
              (make-process
               :name "mmdc" :buffer " *mmdc*" :noquery t
               :command (list "mmdc" "-q" "-p" (expand-file-name "mermaid-puppeteer.json" user-emacs-directory) "-t" "dark" "-b" "transparent" "-i" input "-o" png)
               :sentinel (lambda (proc _)
                           (unless (process-live-p proc)
                             (delete-file input)
                             (if (and (zerop (process-exit-status proc)) (file-exists-p png))
                                 (progn (remhash png my/mermaid-jobs) (my/mermaid-show png))
                               (puthash png 'failed my/mermaid-jobs)))))))))))
    nil)
  (add-hook 'agent-shell-markdown-render-functions #'my/mermaid-render)
  (add-to-list 'global-mode-string
               '(:eval (when-let* ((statuses (mapcar (lambda (b) (agent-shell-status :shell-buffer b))
                                                     (agent-shell-buffers))))
                         (concat " AI:"
                                 (mapconcat (lambda (s)
                                              (propertize (format " %d %s" (seq-count (apply-partially #'eq s) statuses) s)
                                                          'face (pcase s
                                                                  ('busy 'agent-shell-warning)
                                                                  ('ready 'agent-shell-success)
                                                                  ('blocked '(:foreground "black" :background "red"))
                                                                  (_ 'agent-shell-error))))
                                            (seq-uniq statuses)
                                            ",")
                                 " "))))
  ;; Statuses change in background shells, which doesn't redraw other windows.
  (run-with-timer 2 2 #'force-mode-line-update t)
  ;; evil-collection makes insert-state RET a newline; submit instead
  ;; (S-RET still inserts a newline).
  (with-eval-after-load 'evil-collection-agent-shell
    (evil-define-key 'insert agent-shell-mode-map
      (kbd "RET") #'shell-maker-submit
      (kbd "<return>") #'shell-maker-submit))
  ;; Load the plugin in ~/.emacs.d/claude/ (skills on how to work with me
  ;; in Emacs) in every Claude session, whatever its directory.
  ;; claude-agent-acp passes `_meta.claudeCode.options' to the Agent SDK.
  (setq agent-shell-preferred-agent-config
        (cons `(:session-meta
                . ((claudeCode
                    . ((options
                        . ((plugins
                            . [((type . "local")
                                (path . ,(expand-file-name
                                          "claude" user-emacs-directory)))])))))))
              (agent-shell-anthropic-make-claude-code-config))))

;;; init.el ends here
