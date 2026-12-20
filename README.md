# dotfiles

Personal configuration for macOS, Linux, Arch/Omarchy and WSL.

## Install

Run the bootstrap on macOS, Linux or WSL with bash:

```sh
curl -fsSL https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.sh | bash
```

On Windows, run the PowerShell bootstrap in a normal PowerShell session. It installs the essential Windows tools, configures default Windows applications and WSL, and then runs the Unix bootstrap inside WSL.

```powershell
irm https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.ps1 | iex
```

Or clone the repository and run the installer directly:

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh
```

## What install does

The installer installs packages for the current system, links the 37 config entries whose applications are present, syncs Neovim plugins and configures default applications. Existing files are backed up under `~/.dotfiles_backup/<timestamp>/`. Every run is safe to repeat.

Run `./install.sh --no-packages` to refresh symlinks only, or `./packages.sh` to install packages without touching configs. Both print a short summary when they finish.

Configs are linked only when their command exists, such as nvim, vim, code, subl, zed or zeditor, ghostty, tmux, lazygit, gh, starship, mise, prettier, npm, pip, clang-format, clang-tidy, gradle, mvn, docker, mariadb or mysql, and psql. Missing applications produce a `SKIP ... (requires ...)` line.

Package installation uses `packages/linux.txt` on Arch/Omarchy, `packages/Brewfile` on macOS, and mapped core tools on Fedora and Debian/Ubuntu/WSL. Linux default applications are configured with `xdg-settings` and `xdg-mime`, and with `omarchy default` on Omarchy. Shell profiles export `BROWSER`, `EDITOR`, `VISUAL` and `TERMINAL`.

Git identity is migrated from an existing `~/.gitconfig` into `~/.gitconfig.local`, or created from `DOTFILES_GIT_NAME` and `DOTFILES_GIT_EMAIL` when set. Do not run the installer as root because it requests `sudo` only when needed.

## Contents

`shell/` holds bash, zsh, profile, inputrc, starship, mise and prettier settings. `git/` holds Git, GitHub CLI and lazygit configuration. `editor/` holds Neovim, Vim, VS Code, Sublime Text, Zed and EditorConfig configuration. `terminal/` holds tmux and Ghostty configuration. `lang/` holds clang, Gradle, Maven, npm and pip configuration. `db/` holds MariaDB and PostgreSQL client defaults. `docker/` holds Docker CLI settings and a daemon example. `packages/` holds the macOS and Arch package lists. `archive/` keeps disabled configs as backups; Atom lives there because it is discontinued and is not linked.

## Bootstrap details

On macOS the bootstrap installs Homebrew when missing, trusts the required taps, runs `brew bundle`, starts MySQL, PostgreSQL and MongoDB through `brew services`, starts Colima, installs mise tools, syncs Neovim plugins and sets shell defaults.

On Arch/Omarchy it installs pacman and AUR packages from `linux.txt`, bootstraps `yay-bin` when no AUR helper exists, initialises Docker, MariaDB, PostgreSQL and MongoDB, installs mise tools, syncs Neovim plugins and applies default applications.

On Fedora and Debian/Ubuntu/WSL it installs mapped core tools, bazelisk and Prettier, enables services where available, adds the user to the docker group and applies default applications.

The Windows PowerShell bootstrap installs Git, Chrome, VS Code, Windows Terminal, PowerShell 7, 7-Zip and Ghostty through winget when available. It configures Windows Terminal as the default console, opens the Windows default applications settings for Chrome, configures WSL 2 with systemd, and runs the Unix bootstrap inside the WSL distribution.

## Manual steps

Sign in to GitHub once with `gh auth login`; this also configures Git credentials. On Linux and WSL, log out and back in or reboot so the zsh login shell and docker group take effect. Enable systemd in WSL when needed by adding `[boot]` and `systemd=true` to `/etc/wsl.conf`, then run `wsl --shutdown` and reopen the distribution.

Create database users as needed with `sudo mariadb` or `sudo mariadb -u root` for MariaDB, `sudo -u postgres psql` for PostgreSQL, and `mongosh` for MongoDB. On Fedora run `sudo postgresql-setup --initdb` first when the cluster is missing. On macOS use `mysql_secure_installation` and `psql postgres`.

Verify the setup with `mise ls`, `prettier --version`, `tsc --version`, `nvim --headless +qa`, `vim --version`, `clang-format --version`, `clang-tidy --version`, `java -version`, `mvn -v`, `gradle -v`, `xdg-mime query default text/html` and `omarchy default browser` where applicable. Run `mise trust ~/.config/mise/config.toml` if mise reports untrusted config, and `:Lazy sync` in Neovim if plugins are missing.

## Update and uninstall

Update with `git pull --ff-only`, then run `./install.sh` to install packages and refresh symlinks or `./install.sh --no-packages` to refresh symlinks only. Run `./packages.sh` to install packages without touching configs. When adding a config, add its `source:target` entry to both `install.sh` and `uninstall.sh`; CI checks that the manifests match. Refresh package lists with `./packages.sh --dump` and preview changes with `./packages.sh --dry-run`.

Run `./uninstall.sh` to remove managed symlinks and restore the latest backup.

## Secrets

Never commit tokens, keys, environment files or passwords. Machine-local files stay untracked, including `~/.gitconfig.local`, `~/.extra`, `~/.ssh/` and `gh/hosts.yml`. The file `~/.docker/config.json` contains only non-secret CLI settings.

## Troubleshooting

If Docker reports permission denied on `docker.sock`, log out and back in or run `newgrp docker`. If `gh` is missing or Git asks for a password, run `gh auth login` and rerun `./install.sh`. On macOS open a new terminal when `brew` is not found. If Arch AUR packages were skipped, install `yay` or `paru` and rerun `./packages.sh`. If WSL services are inactive, enable systemd, run `wsl --shutdown` and reopen the distribution. A broken symlink or a skipped config usually resolves by rerunning `./install.sh` after installing the missing application. If default applications were not applied, rerun `./packages.sh --defaults` in a graphical session and check `~/.config/mimeapps.list`.

## CI

GitHub Actions validates shell syntax with `bash -n`, `zsh -n` and shellcheck, checks Lua, JSON and XML syntax, verifies manifest sync, and tests install, uninstall, idempotency and package dry-runs on Linux, macOS and WSL.
