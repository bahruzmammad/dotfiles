# docs

Notes for maintaining these dotfiles. `install.sh` symlinks everything into `$HOME`; `uninstall.sh` removes the links and restores the latest backup.

## Layout

- `shell/` — bash, zsh, profile, inputrc, starship, mise, `prettier/` (`~/.prettierrc`, `~/.prettierignore`)
- `git/` — git, gh, lazygit
- `editor/` — nvim, vim, atom, vscode, sublime, zed, `editorconfig/` (`~/.editorconfig`)
- `terminal/` — tmux, ghostty
- `lang/` — per-tool configs: `clang/`, `gradle/`, `maven/`, `npm/`, `pip/`
- `db/` — client defaults: `mariadb/my.cnf` (`~/.my.cnf`), `postgresql/psqlrc` (`~/.psqlrc`)
- `docker/` — CLI config (`~/.docker/config.json`) and `daemon.json.example` for `/etc/docker/daemon.json`
- `packages/` — `Brewfile` (Homebrew) and `linux.txt` (Arch: pacman + AUR)

## Automatic setup

`./install.sh --packages` (also used by the gist bootstrap) links every config and then runs `packages.sh`:

- macOS: installs Homebrew if missing, `brew bundle`, starts `mysql`, `postgresql@14` and `colima`
- Arch: installs pacman packages, bootstraps `yay-bin` if needed, installs AUR packages, enables Docker/MariaDB/PostgreSQL
- Fedora/Debian/Ubuntu/WSL: installs mapped tools, adds the `bazelisk` and `mise` fallbacks, enables services
- Linux/WSL: adds the user to the `docker` group
- All platforms: initialises missing MariaDB/PostgreSQL data dirs, creates `~/.gitconfig.local`, sets login shell to zsh, runs `mise install`, syncs Neovim plugins

Only `gh auth login` (GitHub account approval/token) cannot be automated without storing credentials.

## Password and secrets

This repository never stores passwords, tokens or keys. Any password shared in chat is **not** written into these files — change it on the machine with `passwd` (or the system settings UI). The intended local username is `bahruzmammad`, but no OS account or default password is created by the scripts. `install.sh` and `packages.sh` may ask for `sudo`; enter your own password interactively.

Machine-local files stay untracked: `~/.gitconfig.local`, `~/.extra`, `~/.ssh/`. `~/.docker/config.json` is only the non-secret CLI config; credentials go to the OS keyring/credential store. Add machine-only shell tweaks to `~/.extra`.
