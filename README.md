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

## Structure
Top-level folders hold shell, git, editor, terminal, language, database, Docker, package and archive configuration.
