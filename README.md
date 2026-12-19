# dotfiles

Minimal personal dotfiles for **bash + zsh, git/gh, tmux, Ghostty, Neovim (LazyVim), Vim, Atom, VS Code, Sublime Text and Zed**, plus shared configs for Prettier, Docker and C/C++, Python, Node and Java projects. Works on macOS, Linux and WSL.

## Install

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh          # symlink configs into $HOME (backs up existing files first)
./packages.sh         # optional: install packages for this OS/distro
```

`install.sh` is idempotent — re-run it any time to update links. Anything it replaces is saved to `~/.dotfiles_backup/<timestamp>/`. Git identity lives in `~/.gitconfig.local` (created from an existing `~/.gitconfig`, or copy `git/gitconfig.local.example`). Put machine-only shell tweaks in `~/.extra`.

## Uninstall

```sh
./uninstall.sh        # remove symlinks, restore latest backup
```

## Packages

`packages.sh` auto-detects the platform and installs everything from `packages/Brewfile` (macOS: brews + casks) or `packages/linux.txt` (Arch: pacman + AUR via yay/paru). Fedora (`dnf`), Debian/Ubuntu/WSL (`apt`) get the mapped core tools: CLI utilities, C/C++ build tools (bison, boost, cmake, clang), Python, Node/npm, Java (OpenJDK, Maven, Gradle), Ruby (chruby/ruby-install), Docker, Prettier, GnuPG, MariaDB and PostgreSQL.

```sh
./packages.sh            # install
./packages.sh --dry-run  # show what would be installed
./packages.sh --dump     # refresh Brewfile (macOS) or linux.txt (Arch)
```

## Layout

```
shell/       bashrc, bash_profile, profile, inputrc, zshrc, zshenv, starship.toml, mise/
git/         gitconfig, gitignore_global, gitconfig.local.example, gh/, lazygit/
editor/      nvim/, vim/, atom/, vscode/, sublime/, zed/ (incl. theme)
terminal/    tmux.conf, ghostty.config
config/      prettier/, docker/, editorconfig/, node/, python/, cpp/, java/ (see config/README.md)
packages/    Brewfile, linux.txt
install.sh · uninstall.sh · packages.sh
```

## Add / remove a config

1. Move the file into the matching folder.
2. Add `"source:target"` to `MANIFEST` in **both** `install.sh` and `uninstall.sh` (`__vscode__/` and `__sublime__/` expand to OS-specific editor dirs).
3. `./install.sh` then commit. To remove: delete the line in both manifests and the file, run `./uninstall.sh`, commit.

## Not tracked

SSH/GPG keys, passwords, tokens, `.env`, `~/.gitconfig.local`, `gh/hosts.yml`, browser profiles, shell history, Neovim runtime/plugins, Omarchy/Hyprland themes, language toolchains.
