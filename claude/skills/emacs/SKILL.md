---
name: emacs
description: The user's Emacs setup and how to act on it. Use when the session runs inside Emacs (agent-shell), when asked to do something in Emacs, open or show a file or buffer, reload or test the Emacs config, change keybindings or packages, or when you need to know which Emacs version, daemon or keys the user has.
---

# The user's Emacs

You are running inside Emacs through agent-shell (Claude Code over ACP). The user reads your replies in an Emacs buffer.

## Talking to the running Emacs

- Reach the running Emacs with `emacsclient --eval '(...)'`. It prints the result.
- Open a file for the user: `emacsclient --no-wait FILE` (or `+LINE FILE` for a line).
- Reload the config: `emacsclient --eval '(load-file user-init-file)'`.
- Check the config without touching the running Emacs:
  `emacs --batch -l ~/.emacs.d/early-init.el -l ~/.emacs.d/init.el`
- Prefer read-only evaluations. Anything that closes buffers, frames or the daemon needs the user's OK first.

## Versions and the daemon

- Two installs: Emacs 31.1 from the snap (`/snap/bin/emacs`) and Emacs 30.2 from the distribution (`/usr/bin/emacs`). `/usr/bin` comes first on `PATH`, so plain `emacs` and `emacsclient` are 30.2.
- The user wants the daemon to be the snap Emacs 31.1 via `systemctl --user start emacs` (override in `~/.emacs.d/systemd/emacs.service.d/override.conf`). Check what is actually running with `emacsclient --eval 'emacs-version'` before assuming.
- The config must work on both 30 and 31. Version-specific setup uses `:if` on `emacs-major-version`.

## The config (`~/.emacs.d`, a git repo)

- `early-init.el`: startup speed, no GUI chrome, frames 200x70.
- `init.el`: package.el (GNU, NonGNU, MELPA) with `use-package` and `:ensure t`; `custom.el` kept separate; gruvbox-dark-medium; magit; tree-sitter; eglot; agent-shell.
- `claude/`: this plugin. agent-shell passes it to every Claude session through `:session-meta`, so skills added under `claude/skills/` load in all agent-shell sessions.
- Conventions: `lexical-binding: t` header and `;;; FILE ends here` footer; `;;;;` section headings; built-in packages as `(use-package NAME :ensure nil ...)`; personal functions `my-`, private variables `my--`.
- Never commit `custom.el`, `elpa/`, `agent/`, `tree-sitter/` or history files.

## Keybindings

- User keys live under `C-c <letter>`: `C-c a` agent-shell, `C-c g` magit-status, `C-c l` eglot prefix (`r` rename, `a` code actions, `f` format).
- In agent-shell: `RET` sends, `M-J` newline, `C-c C-c` interrupts, `C-c C-v` model, `C-c C-m` mode. `C-u C-c a` starts a new session.
- The user often works in `term` in char mode. There `C-c M-x` is `M-x`, and `C-c C-c` interrupts the program in the terminal.
- When agent-shell starts from a file buffer, it adds context to the prompt (marked files, the region, an error at point, or the current line as `file:LINE`). A bare `file:LINE` at the top of a prompt usually comes from this, not from the user.

## Tools on the machine

- User-installed tools live in `~/.local/bin` (npm with `--prefix ~/.local`, no sudo).
- Language servers: gopls, rust-analyzer, intelephense, typescript-language-server with `typescript@6` (TypeScript 7 has no `tsserver.js`, don't upgrade).
- Tree-sitter grammars compile into `~/.emacs.d/tree-sitter/`, shared by Emacs 30 and 31. The PHP grammar is too new for Emacs 30's `php-ts-mode`.
