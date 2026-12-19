# dotfiles

Personal config files for my home directory.

## Install

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh --packages   # link configs + install packages
```

Or bootstrap a fresh machine with one command:

```sh
curl -fsSL https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw | bash
```

`install.sh` is idempotent; re-run it any time to update links. Replaced files are saved to `~/.dotfiles_backup/<timestamp>/`. Git identity lives in `~/.gitconfig.local` (created automatically, or copied from an existing `~/.gitconfig`). Machine-only overrides go in `~/.extra`.

The bootstrap also prepares the machine: starts Docker and database services, adds you to the docker group, sets zsh as login shell, runs `mise install` for the pinned toolchain, and syncs Neovim plugins. GitHub sign-in (`gh auth login`) is the only step that needs your own account approval.

Full setup details, the manual checklist (GitHub login, one-time re-login for the docker group, database users, WSL systemd) and troubleshooting are in [`docs/README.md`](docs/README.md).

## Uninstall

```sh
./uninstall.sh        # remove links, restore latest backup
```

## Packages

`packages.sh` detects the platform and installs from `packages/Brewfile` (Homebrew) or `packages/linux.txt` (Arch). Other Linux distributions and WSL use the mapped core tool list.

```sh
./packages.sh            # install
./packages.sh --dry-run  # show what would be installed
./packages.sh --dump     # refresh Brewfile or linux.txt
```

## Layout

```
shell/       bash, zsh, profile, starship, mise, prettier
git/         git, gh, lazygit
editor/      nvim, vim, atom, vscode, sublime, zed, editorconfig
terminal/    tmux, ghostty
lang/        clang, gradle, maven, npm, pip
db/          mariadb, postgresql
docker/      config.json, daemon.json.example
packages/    Brewfile, linux.txt
docs/        layout and secrets notes
install.sh · uninstall.sh · packages.sh
```

## Add / remove a config

1. Move the file into the matching folder.
2. Add `"source:target"` to `MANIFEST` in **both** `install.sh` and `uninstall.sh` (`__vscode__/` and `__sublime__/` expand to OS-specific editor dirs).
3. Run `./install.sh`, then commit. To remove: delete the line in both manifests and the file, run `./uninstall.sh`, commit.

## Not tracked

SSH/GPG keys, passwords, tokens, `.env`, `~/.gitconfig.local`, `gh/hosts.yml`, browser profiles, shell history, Neovim runtime/plugins, Omarchy/Hyprland themes, language toolchains.
