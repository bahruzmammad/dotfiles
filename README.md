# dotfiles

Personal dotfiles and environment configuration.

## Install
```sh
curl -fsSL https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.sh | bash
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles && cd ~/Projects/dotfiles && ./install.sh
```

```powershell
irm https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.ps1 | iex
```

## Usage
Run `./install.sh` to install packages and link configurations, use `./install.sh --no-packages` to refresh links only, `./packages.sh` to install packages only, and `./uninstall.sh` to remove managed links and restore backups.

## Manual steps
Run `gh auth login` once to authenticate and enable the Git credential helper, then sign out and back in to apply the zsh login shell and docker group; if the shell did not change, run `chsh -s "$(command -v zsh)"`.

Create database users, databases and passwords for MariaDB/MySQL, PostgreSQL and MongoDB yourself, because the scripts only initialize and start the services. On WSL, keep systemd enabled in `/etc/wsl.conf` if services do not start.

If mise reports an untrusted configuration, run `mise trust ~/.config/mise/config.toml`. Open Neovim and run `:Lazy sync` if plugins did not finish syncing during setup.

On macOS, accept interactive Homebrew and Xcode Command Line Tools prompts, then choose GUI default applications in System Settings.

On Windows, approve the administrator prompt, keep App Installer available for winget, reboot if WSL requests it, finish the Ubuntu user creation, and select Google Chrome in Default Apps because Windows cannot script that choice.

Package coverage is partial outside Arch and macOS: unmapped desktop applications from the full package lists are skipped, and AUR packages are skipped unless `yay` or `paru` is available. Run `./packages.sh --dry-run` to review what will be installed.

## Structure
Top-level folders hold shell, git, editor, terminal, language, database, Docker, package and archive configuration.
