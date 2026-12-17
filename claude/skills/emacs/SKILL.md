---
name: emacs
description: How to work with the user while they develop in Emacs. Use in every agent-shell session, whenever you show the user a file, a diff, a commit or a log, point them to a place in the code, or tell them which keys to press.
---

# Working with the user in Emacs

The user develops in Emacs 31 and talks to you through agent-shell, inside an Emacs buffer. Emacs runs as a daemon, so you can reach it with `emacsclient`.

## Show things in Emacs, not in the chat

When the user asks to see something, open it in their Emacs instead of pasting it into the reply. Run commands with `default-directory` set to the project:

- A file, at a line: `emacsclient --no-wait +LINE FILE`
- Git status: `emacsclient --eval '(let ((default-directory "DIR/")) (magit-status))'`
- A commit: `(magit-show-commit "REV")`
- Unstaged or staged changes: `(magit-diff-unstaged)`, `(magit-diff-staged)`
- A range: `(magit-diff-range "A..B")`
- The log: `(magit-log-current)`

Then say in one line what you opened and the keys to use there (magit: `TAB` folds, `n`/`p` move, `q` closes). Only paste text into the chat when it is short or the user asks for it.

When you mention code, use `path:line` so the user can jump to it.

## What the user has

- `C-c g`: magit status. `C-c l r` rename, `C-c l a` code actions, `C-c l f` format (eglot). `M-.` goes to a definition, `M-,` goes back.
- Tree-sitter modes and eglot language servers for Go, Rust, PHP and TypeScript.
- Files reload automatically when they change on disk, but magit blob buffers such as `FILE.~{index}~` do not.
- `C-c a` opens agent-shell, `C-u C-c a` a new session.
- When agent-shell starts from a file buffer, it adds context to the prompt (marked files, the region, an error at point, or the current line as `file:LINE`). A bare `file:LINE` at the top of a prompt usually comes from this, not from the user.
- The user works in terminals inside Emacs: `eat` (`M-x eat`, `M-x eat-project`) and sometimes `term`. In eat's default semi-char mode, `C-c`/`C-x` reach Emacs, `C-c C-c` interrupts the program, and `C-c C-e` switches to emacs mode for copying. In `term` char mode, `C-c M-x` is `M-x`.

## Reload after every edit

After you edit a file, without being asked, revert every open buffer showing it, magit blob buffers included (when you stage after editing, reverting `FILE.~{index}~` shows the new staged copy):

```
emacsclient --eval '(dolist (b (buffer-list)) (when (string-match-p "NAME" (buffer-name b)) (with-current-buffer b (revert-buffer t t t))))'
```

## Care

- Never stop the Emacs daemon or kill the user's buffers or frames without asking.
- Prefer read-only `emacsclient --eval` calls. Opening a buffer or window is fine.
