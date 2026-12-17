# Emacs config

Setup guide for this Emacs configuration.

## Requirements

- Emacs 31 (the snap: `sudo snap install emacs --classic`)
- `git` and a C compiler, for tree-sitter grammars
- Node.js and npm, for Claude Code and the language servers

## 1. Clone the config

```sh
git clone git@github.com:Kaurikallaste/emacs-config.git ~/.emacs.d
```

Remove `~/.emacs` and `~/.emacs.el` if they exist; Emacs ignores `~/.emacs.d` when either is present.

## 2. Install Claude Code and the agent-shell adapter

```sh
# Claude Code CLI: run once and log in; agent-shell reuses this login
claude

# ACP adapter for agent-shell, installed into ~/.local (no sudo)
npm install -g --prefix ~/.local @agentclientprotocol/claude-agent-acp

# Optional: renders ```mermaid blocks in agent-shell replies as images
# (downloads a headless Chromium, about 150 MB)
npm install -g --prefix ~/.local @mermaid-js/mermaid-cli
```

## 3. Install language servers

```sh
# PHP and TypeScript (keep typescript at 6: version 7 has no tsserver.js)
npm install -g --prefix ~/.local intelephense typescript@6 typescript-language-server

# Go and Rust
go install golang.org/x/tools/gopls@latest
rustup component add rust-analyzer
```

Install only the ones you need.

## 4. Run Emacs as a daemon

```sh
mkdir -p ~/.config/systemd/user/emacs.service.d
cp ~/.emacs.d/systemd/emacs.service.d/override.conf ~/.config/systemd/user/emacs.service.d/
systemctl --user daemon-reload
systemctl --user enable --now emacs
```

The override makes the service run the snap Emacs. If a distribution Emacs is also installed, don't start the daemon with plain `emacs --daemon`: that may be the older `/usr/bin/emacs`.

The first start downloads and installs the packages, which takes a minute. Follow it with `journalctl --user -u emacs -f`.

## 5. Open Emacs

```sh
emacsclient -c
```

Tree-sitter grammars are downloaded and compiled the first time you open a file that needs one; Emacs asks first.

## Updating

```sh
git -C ~/.emacs.d pull
emacsclient --eval '(load-file user-init-file)'
```

Changes to `early-init.el` need a restart: `systemctl --user restart emacs`.
