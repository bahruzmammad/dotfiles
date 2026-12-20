# dotfiles

Personal dotfiles and environment configuration.

## Layout
Top-level folders hold shell, git, editor, terminal, language, database, Docker, package and archive configuration. Tracked configs are listed in the `manifest` arrays in `install.sh` and `uninstall.sh`, which map each repository path to its destination.

## Bootstrap on a new machine
```sh
curl -fsSL https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.sh | bash
```

The shell bootstrap clones the repository to `~/Projects/dotfiles` and runs the installer. To do the same manually, run:

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles && cd ~/Projects/dotfiles && ./install.sh
```

On Windows PowerShell, the bootstrap installs the desktop tools, configures WSL and runs the same shell bootstrap:

```powershell
irm https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.ps1 | iex
```

## Usage
Run `./install.sh` to install packages and link configurations, `./install.sh --no-packages` to refresh links only, and `./packages.sh` to install packages only.

## Machine-specific git identity
Git identity and GitHub credential helpers live in `~/.gitconfig.local`, which is never tracked and is created on first install. Edit it to set your name, email or signing key. `DOTFILES_GIT_NAME` and `DOTFILES_GIT_EMAIL` override the defaults when the file is first created, and `git/gitconfig.local.example` shows the expected format.

## Adding a new config
Place the file in the matching top-level folder, add a `source:target` entry to the `manifest` array in both `install.sh` and `uninstall.sh`, then run `./install.sh --no-packages`. The installer backs up any existing target and links the file only when its required command is available.

## Removing a single tracked config
Run `./uninstall.sh <path>` with either the repository path, such as `editor/vim/vimrc`, or the installed path, such as `.vimrc`. The script removes only that symlink and restores its latest backup.

## Uninstalling everything
Run `./uninstall.sh` to remove all managed symlinks and restore their latest backups. Files that are not linked from this repository are left untouched.

## Manual steps
Run `gh auth login` once to authenticate and enable the Git credential helper, then sign out and back in to apply the zsh login shell and docker group; if the shell did not change, run `chsh -s "$(command -v zsh)"`.

Create database users, databases and passwords for MariaDB/MySQL, PostgreSQL and MongoDB yourself, because the scripts only initialize and start the services. On WSL, keep systemd enabled in `/etc/wsl.conf` if services do not start.

If mise reports an untrusted configuration, run `mise trust ~/.config/mise/config.toml`. Open Neovim and run `:Lazy sync` if plugins did not finish syncing during setup.

On macOS, accept interactive Homebrew and Xcode Command Line Tools prompts, then choose GUI default applications in System Settings.

On Windows, approve the administrator prompt, keep App Installer available for winget, reboot if WSL requests it, finish the Ubuntu user creation, and select Google Chrome in Default Apps because Windows cannot script that choice.

Package coverage is partial outside Arch and macOS: unmapped desktop applications from the full package lists are skipped, and AUR packages are skipped unless `yay` or `paru` is available. Run `./packages.sh --dry-run` to review what will be installed.
