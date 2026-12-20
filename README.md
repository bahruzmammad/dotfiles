# dotfiles

Personal config


## Install

macOS / Linux / WSL (bash):

```sh
curl -fsSL https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.sh | bash
```

Windows (PowerShell, runs inside WSL):

```powershell
irm https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw/dotfiles-bootstrap.ps1 | iex
```

Or manually:

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh
```

- `./install.sh` installs packages for this machine first, links 37 config
  entries into `$HOME` and syncs Neovim plugins; replaced files are backed up
  to `~/.dotfiles_backup/<timestamp>/`. Re-running is safe.
- App configs are linked only when the matching command exists (e.g. `nvim`,
  `code`, `subl`, `zed`/`zeditor`, `ghostty`, `vim`); everything else is
  skipped with a `SKIP ... (requires ...)` line. `packages.sh` installs the
  matching apps on Arch/Omarchy (via `linux.txt`), macOS (via `Brewfile`),
  Fedora and Debian/Ubuntu/WSL (via mapped core tools).
- Default apps are configured automatically on Linux: Google Chrome as browser
  (`xdg-settings` + `xdg-mime`, or `omarchy default browser chrome` on
  Omarchy), Ghostty as terminal, VS Code/installed editor for text files,
  folio/Nautilus/Thunar/Dolphin as file manager and mpv/VLC as media player.
  Shell profiles export `BROWSER=google-chrome`, `EDITOR=nvim`, `VISUAL=nvim`
  and `TERMINAL=ghostty` (or `xdg-terminal-exec`).
- `./install.sh --no-packages` skips package installation and only links
  configs for apps already present; `./packages.sh` installs packages without
  touching configs. Both print a short summary at the end.
- `~/.gitconfig.local` is migrated from an existing `~/.gitconfig` or created
  with the default identity (override with `DOTFILES_GIT_NAME`,
  `DOTFILES_GIT_EMAIL`).
- Do not run as root; `sudo` is requested when needed.

## What's inside

| Folder | Contents |
| --- | --- |
| `shell/` | bash, zsh, profile, inputrc, starship, mise, prettier |
| `git/` | git, gh, lazygit |
| `editor/` | nvim, vim, vscode, sublime, zed, editorconfig |
| `terminal/` | tmux, ghostty |
| `lang/` | clang, gradle, maven, npm, pip |
| `db/` | MariaDB `my.cnf`, PostgreSQL `psqlrc` |
| `docker/` | Docker CLI config, `daemon.json.example` |
| `packages/` | `Brewfile` (macOS), `linux.txt` (Arch) — includes every app used on this machine |
| `archive/` | disabled configs kept as backup (`atom/`; Atom is discontinued and not linked) |

## What the bootstrap does

- **macOS:** installs Homebrew if missing, adds the `mongodb/brew` tap, runs
  `brew bundle` (CLI tools, build tools, databases, Chrome, Steam, Ghostty,
  VS Code, Sublime Text, Zed, …), starts MySQL, PostgreSQL 14, MongoDB (via
  built-in `brew services`) and Colima, installs mise tools, syncs Neovim
  plugins and sets shell defaults.
- **Arch/Omarchy:** installs pacman + AUR packages from `linux.txt` (bootstraps
  `yay-bin` if needed), enables and initialises Docker, MariaDB, PostgreSQL
  and MongoDB, installs mise tools, syncs Neovim plugins and sets default apps
  with `xdg-settings`/`xdg-mime`.
- **Fedora:** installs mapped core tools with `dnf`, bazelisk and Prettier;
  enables Docker, MariaDB, PostgreSQL, adds the user to `docker` and sets
  default apps where available.
- **Debian/Ubuntu/WSL:** same as Fedora using `apt-get`; services use systemd
  or `service`.

## Manual steps (once)

1. **GitHub CLI:** `gh auth login` (also configures Git credentials).
2. **Re-login (Linux/WSL):** log out/in or reboot to apply the zsh login shell
   and `docker` group. Verify: `echo $SHELL`, `id -nG`, `docker ps`.
   WSL: enable systemd in `/etc/wsl.conf` (`[boot]` / `systemd=true`), then
   `wsl --shutdown` and reopen.
3. **Databases:** create users/databases as needed.
   - MariaDB: `sudo mariadb -u root` (Arch) or `sudo mariadb`, then
     `CREATE USER 'app'@'localhost' IDENTIFIED BY 'change-me';`
     `CREATE DATABASE app; GRANT ALL ON app.* TO 'app'@'localhost';`
   - PostgreSQL: `sudo -u postgres psql`, then
     `CREATE ROLE app LOGIN PASSWORD 'change-me';`
     `CREATE DATABASE app OWNER app;`
     Fedora if needed: `sudo postgresql-setup --initdb`, then
     `sudo systemctl restart postgresql`.
   - macOS MySQL: `mysql -u root`, then `mysql_secure_installation`.
   - macOS PostgreSQL: `psql postgres`.
   - MongoDB: `mongosh`; on Fedora/Debian install from the official MongoDB
     repository if needed (Homebrew tap and Arch AUR `mongodb-bin` are included).
4. **Verify:** `mise ls`, `prettier --version`, `tsc --version`,
   `nvim --headless +qa`, `vim --version`, `clang-format --version`,
   `clang-tidy --version`, `java -version && mvn -v && gradle -v`,
   `xdg-mime query default text/html` (Chrome), `omarchy default browser`
   (Omarchy) and `echo "$BROWSER $EDITOR $TERMINAL"`.
   Untrusted mise config: `mise trust ~/.config/mise/config.toml`.
   Missing Neovim plugins: run `:Lazy sync` in nvim.

## Update

```sh
cd ~/Projects/dotfiles
git pull --ff-only
./install.sh               # install packages + refresh symlinks
./install.sh --no-packages # refresh symlinks only
./packages.sh              # install packages only
```

When adding a config, add its `"source:target"` entry to both `install.sh` and
`uninstall.sh` manifests (CI checks they match). Refresh package lists:
`./packages.sh --dump` (macOS/Arch); preview: `./packages.sh --dry-run`.

## Uninstall

`./uninstall.sh` removes managed symlinks and restores the latest backup.

## Secrets

Never commit tokens, keys, `.env` or passwords. Machine-local files stay
untracked: `~/.gitconfig.local`, `~/.extra`, `~/.ssh/`, `gh/hosts.yml`.
`~/.docker/config.json` holds only non-secret CLI config.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `permission denied ... docker.sock` | Re-login or `newgrp docker`. |
| `gh: command not found` / push asks password | `gh auth login`; re-run `./install.sh`. |
| macOS `brew: command not found` | Open a new terminal. |
| Arch AUR packages skipped | Install `yay`/`paru` or rerun `./packages.sh`. |
| `mise` untrusted config | `mise trust ~/.config/mise/config.toml`. |
| Services inactive on WSL | Enable systemd, `wsl --shutdown`, reopen. |
| Broken symlink | Re-run `./install.sh`. |
| `SKIP ... (requires ...)` for a config | App not installed: run `./packages.sh` (or `./install.sh`), or install that app manually. |
| Default browser/terminal not applied | Re-run `./packages.sh` in a graphical session, or set with `xdg-settings`/`xdg-mime`; check `~/.config/mimeapps.list`. |

## CI

GitHub Actions validates shell (`bash -n`, `zsh -n`, shellcheck), Lua, JSON,
XML and manifest sync, then tests install/uninstall/idempotency and package
dry-runs on Linux, macOS and WSL (Ubuntu 24.04).
