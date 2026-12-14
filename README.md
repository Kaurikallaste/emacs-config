# Emacs config

A small Emacs configuration for general and agentic development.

- No menu bar, toolbar or scrollbars; new windows open at 200×70 characters
- Line numbers in code, text and config files
- Gruvbox dark theme (`gruvbox-dark-medium`)
- Sensible defaults: no backup or lock files, spaces instead of tabs, `y`/`n` answers, saved history and cursor positions
- Auto-revert, so files changed on disk (for example by an agent) reload automatically
- Starts a server automatically for `emacsclient`
- [agent-shell](https://github.com/xenodium/agent-shell) for Claude Code inside Emacs (`C-c a`)
- [Magit](https://magit.vc) for Git (`C-c g`)
- Markdown highlighting, with code blocks coloured in their own language
- Tree-sitter modes for better highlighting and indentation, with grammars installed on first use
- Eglot language-server support (starts by itself for Go, Rust, PHP and TypeScript)

Requires Emacs 29 or later. Tested on Emacs 30.2 and 31.1.

## Files

| Path | Purpose |
|---|---|
| `early-init.el` | Runs before the first window: removes GUI elements, speeds up startup |
| `init.el` | Main config: packages, defaults, server, line numbers, theme, Git, code intelligence, agents |
| `claude/` | Claude Code plugin loaded in every agent-shell session: skills under `claude/skills/` that describe this Emacs setup and how to work with me |
| `systemd/emacs.service.d/override.conf` | Makes the systemd user service run the snap Emacs as a daemon |

Packages install themselves from GNU ELPA, NonGNU ELPA and MELPA on first start (`elpa/` is not tracked). Settings saved through Customize go to `custom.el`, which is also not tracked.

## Setup

### 1. Clone the config

```sh
git clone <this-repo> ~/.emacs.d
```

Emacs ignores `~/.emacs.d` if a `~/.emacs` or `~/.emacs.el` file exists, so remove those first. When both `~/.emacs.d` and `~/.config/emacs` exist, Emacs uses `~/.emacs.d`.

### 2. Start Emacs

```sh
emacs
```

The first start downloads and installs packages (gruvbox, magit, agent-shell and their dependencies). Later starts are quick.

### 3. Claude Code with agent-shell

agent-shell talks to Claude Code through an ACP adapter. You need Node.js and the Claude Code CLI.

```sh
# Claude Code CLI (log in once; agent-shell reuses this login)
claude

# The ACP adapter, installed into ~/.local (no sudo)
npm install -g --prefix ~/.local @agentclientprotocol/claude-agent-acp
which claude-agent-acp   # should print ~/.local/bin/claude-agent-acp
```

`init.el` adds `~/.local/bin` to Emacs's `exec-path` and `PATH`, so this works even when Emacs runs as a daemon.

In Emacs:

- `C-c a` (`agent-shell`): start or switch to an agent session (`C-u C-c a` for a new one)
- `M-x agent-shell-anthropic-start-claude-code`: start a Claude Code session directly
- In the session: `RET` sends, `M-J` inserts a newline, `C-c C-c` interrupts, `C-c C-v` picks the model, `C-c C-m` picks the mode

### 4. Git and code intelligence

- `C-c g` (`magit-status`): Git status for the current repository. Press `?` there to see the commands.
- When you open a file for a language whose tree-sitter grammar is missing, Emacs asks to download and compile it. This needs `git` and a C compiler. Grammars go to `~/.emacs.d/tree-sitter/`, which is not tracked. Emacs 31 does this itself. Older versions use the [treesit-auto](https://github.com/renzmann/treesit-auto) package.
- Eglot connects to a language server for completion, go to definition, diagnostics and renaming. It starts by itself in Go (`gopls`), Rust (`rust-analyzer`), PHP (`intelephense`) and TypeScript/TSX (`typescript-language-server`) files. For other languages, install the server and run `M-x eglot`.
- Installing the PHP and TypeScript servers (Node.js needed, no sudo):

  ```sh
  npm install -g --prefix ~/.local intelephense typescript@6 typescript-language-server
  ```

  TypeScript projects use their own `typescript` package; the global one is only a fallback for files outside a project. It must be version 6 or older: TypeScript 7 no longer ships the `tsserver.js` that typescript-language-server needs. The free intelephense can't rename symbols (`C-c l r`); everything else works.
- Emacs 30 and 31 share the grammars in `~/.emacs.d/tree-sitter/`. A grammar compiled for 31 can be too new for 30: the PHP one breaks highlighting in Emacs 30's PHP mode.
- In a buffer using Eglot: `C-c l r` renames, `C-c l a` shows code actions, `C-c l f` formats the buffer. `M-.` goes to a definition and `M-,` goes back.

### 5. Optional: run Emacs as a daemon

A daemon keeps Emacs (and its buffers) running in the background. You open and close windows with `emacsclient` without losing anything.

```sh
mkdir -p ~/.config/systemd/user/emacs.service.d
cp ~/.emacs.d/systemd/emacs.service.d/override.conf ~/.config/systemd/user/emacs.service.d/
systemctl --user daemon-reload
systemctl --user enable --now emacs
```

The override runs `/snap/bin/emacs`. If you use a distribution Emacs instead, skip the override: the stock `emacs.service` runs `/usr/bin/emacs`.

Open a window with:

```sh
emacsclient -c
```

Close windows with `C-x 5 0`; the daemon keeps running. Stop it with `systemctl --user stop emacs`.

If both `/usr/bin/emacs` and the snap are installed, plain `emacs` and `emacsclient` may resolve to `/usr/bin`. Starting a daemon by hand with `emacs --daemon` then runs the distribution Emacs, not the snap.

## Using Emacs inside a terminal

In `term`/`ansi-term` char mode almost every key goes to the program in the terminal. `C-c` reaches Emacs:

- `C-c M-x`: `M-x`
- `C-c` acts like `C-x`: `C-c o`, `C-c b`, `C-c C-f`
- `C-c C-j`: line mode (normal Emacs keys); `C-c C-k`: back to char mode
- `C-c C-c` sends an interrupt to the program in the terminal

## Reloading the config

```sh
emacsclient --eval '(load-file user-init-file)'
```

Changes to `early-init.el` only take full effect after a restart.
