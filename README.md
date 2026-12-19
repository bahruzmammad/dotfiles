# dotfiles

Personal config files for my home directory.

## Install

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh          # link configs into $HOME (backs up existing files first)
./packages.sh         # optional: install packages
```

`install.sh` is idempotent — re-run it to update links. Replaced files are saved to `~/.dotfiles_backup/<timestamp>/`. Git identity lives in `~/.gitconfig.local` (created from an existing `~/.gitconfig`, or copy `git/gitconfig.local.example`). Machine-only shell tweaks go in `~/.extra`.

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
shell/       bash, zsh, profile, starship, mise
git/         git, gh, lazygit
editor/      nvim, vim, atom, vscode, sublime, zed
terminal/    tmux, ghostty
config/      clang, docker, editorconfig, gradle, maven, npm, pip, prettier
packages/    Brewfile, linux.txt
install.sh · uninstall.sh · packages.sh
```

## Add / remove a config

1. Move the file into the matching folder.
2. Add `"source:target"` to `MANIFEST` in **both** `install.sh` and `uninstall.sh` (`__vscode__/` and `__sublime__/` expand to OS-specific editor dirs).
3. Run `./install.sh`, then commit. To remove: delete the line in both manifests and the file, run `./uninstall.sh`, commit.

## Not tracked

SSH/GPG keys, passwords, tokens, `.env`, `~/.gitconfig.local`, `gh/hosts.yml`, browser profiles, shell history, Neovim runtime/plugins, Omarchy/Hyprland themes, language toolchains.
