# Handoff: Emacs config work

For an agent picking up this work, for example a Claude Code session in agent-shell. Read this and `README.md` first.

Last updated: 2026-12-14.

## Goal

An Emacs config for general and agentic development, following Emacs and Emacs Lisp best practices. It is built up step by step: start basic, then add features one at a time on request.

## Current state

Repo: `~/.emacs.d` (git, branch `main`, pushed to a private GitHub repo `emacs-config`).

| File | Contents |
|---|---|
| `early-init.el` | Startup speed (GC deferred, file handlers off), GUI chrome removed and default frame size (200×70) set via `default-frame-alist`, no splash screen |
| `init.el` | package.el with GNU, NonGNU and MELPA (GNU preferred); `use-package` with `:ensure t` by default; `custom.el` kept separate; core defaults; auto-revert; server start; line numbers; `gruvbox-dark-medium`; magit (`C-c g`); tree-sitter (built-in settings on Emacs 31+, treesit-auto on older); eglot (auto-starts in Go, Rust, PHP, TypeScript and TSX tree-sitter modes, keys under `C-c l`; `eglot-server-programs` overrides for intelephense and a TypeScript `tsserver.fallbackPath`); `~/.local/bin` on `exec-path`/`PATH`; agent-shell |
| `systemd/emacs.service.d/override.conf` | Copy of `~/.config/systemd/user/emacs.service.d/override.conf`: makes `emacs.service` run `/snap/bin/emacs --fg-daemon` |
| `README.md` | Setup guide for people |
| `HANDOFF.md` | Notes for picking the work up in a new agent session |

Conventions used in the Lisp files:

- `lexical-binding: t` header and `;;; file ends here` footer
- `;;;;` section headings
- Built-in packages configured with `(use-package NAME :ensure nil ...)`
- Personal functions prefixed `my-`, private variables `my--`
- Line numbers only in `prog-mode`, `text-mode` and `conf-mode`
- User keybindings under `C-c <letter>` (`C-c a` is `agent-shell`, `C-c g` is `magit-status`, `C-c l` is the eglot prefix)
- Version-specific setup uses `:if` on `emacs-major-version`, because the config must work on both 30.2 and 31.1

## Environment

- Two Emacs installs: the snap (Emacs 31.1, `/snap/bin/emacs`) and the distribution package (Emacs 30.2, `/usr/bin/emacs`). On `PATH`, `/usr/bin` comes first, so plain `emacs` and `emacsclient` are 30.2.
- The user wants the daemon to be the **snap Emacs 31.1**. `emacs.service` is enabled for login with the override above.
- **Open issue:** the daemon running now was started by hand as `emacs --daemon`, so it is **Emacs 30.2**, not the systemd service. The service itself is not running. The fix (not done yet, needs the user's OK because it closes their windows and buffers) is to stop the stray daemon and run `systemctl --user start emacs`.
- The user works in an Emacs client frame, often inside `term` (char mode). There `C-c M-x` is `M-x`, and `C-c C-c` interrupts the program in the terminal.
- Installed language servers: `gopls`, `rust-analyzer`, and in `~/.local` via npm: `intelephense`, `typescript-language-server`, `typescript@6` (TypeScript 7 has no `tsserver.js`, so don't upgrade it). Downloading phpactor (a PHP server that can rename) was blocked by the permission classifier, so PHP uses intelephense, whose free tier can't rename.
- Tree-sitter grammars compile into `~/.emacs.d/tree-sitter/` (gitignored), shared by Emacs 30 and 31. Installed: go, gomod, php, phpdoc, html, css, javascript, jsdoc, typescript, tsx. The php grammar is too new for Emacs 30's `php-ts-mode` (query error, no highlighting). Fine on 31, another reason to fix the daemon.
- An agent can reach the running Emacs with `emacsclient --eval '...'`. Reload the config with `emacsclient --eval '(load-file user-init-file)'`.

## agent-shell

- Emacs packages: `agent-shell`, `acp`, `shell-maker` (MELPA).
- Adapter: `npm install -g --prefix ~/.local @agentclientprotocol/claude-agent-acp`, giving `~/.local/bin/claude-agent-acp` (version 0.117.1 at install). It answered an ACP `initialize` request correctly.
- Authentication reuses the Claude Code CLI login (`agent-shell-anthropic-make-authentication :login t`). Claude Code is the preferred agent.
- `/resume` does not work inside agent-shell ("isn't available in this environment"). Carry context between sessions with this file.
- agent-shell writes prompt history to `~/.emacs.d/agent/`. It is gitignored because it holds the user's prompts.
- Starting a session asks `Start shell (default: New shell):` in the minibuffer.
- Sessions started from `~` use `~` as the working directory. Start one from a buffer in `~/.emacs.d` to work in the config repo.

## Suggested next steps

Offered to the user, not done yet:

1. Fix the daemon so it runs the snap Emacs 31.1 (see the open issue above).
2. A desktop launcher that opens `emacsclient -c`, and `desktop-save-mode` to restore open files after a restart.
3. Completion: vertico, orderless, marginalia, consult. (Also corfu for in-buffer completion, which pairs well with eglot.)

Done: magit, eglot, tree-sitter (2026-12-14).


## Working agreements

- Only edit the config (any file in this repo) when the user specifically asks for a config change. Otherwise do things at runtime or ask first.

- Explain changes in plain terms. The user is setting up Emacs step by step.
- Test changes before reporting them: run `emacs --batch -l ~/.emacs.d/early-init.el -l ~/.emacs.d/init.el` and/or reload in the running Emacs with `emacsclient`.
- Ask before stopping Emacs processes or deleting anything.
- Commit changes to this repo with clear messages. Never commit `custom.el`, `elpa/`, `agent/` or history files.
