# docs

Detailed setup, maintenance and troubleshooting notes for these dotfiles.

The goal: on a fresh macOS, Linux or WSL machine, run the bootstrap once and get
the same linked configs, packages, services and toolchain. Everything that can
be automated is automated by `install.sh` + `packages.sh`; the short manual
checklist below lists only what needs your own account, password or a one-time
re-login.

## Layout

- `shell/` — bash, zsh, profile, inputrc, starship, mise, `prettier/` (`~/.prettierrc`, `~/.prettierignore`)
- `git/` — git, gh, lazygit
- `editor/` — nvim, vim, atom, vscode, sublime, zed, `editorconfig/` (`~/.editorconfig`)
- `terminal/` — tmux, ghostty
- `lang/` — per-tool configs: `clang/`, `gradle/`, `maven/`, `npm/`, `pip/`
- `db/` — client defaults: `mariadb/my.cnf` (`~/.my.cnf`), `postgresql/psqlrc` (`~/.psqlrc`)
- `docker/` — CLI config (`~/.docker/config.json`) and `daemon.json.example` for `/etc/docker/daemon.json`
- `packages/` — `Brewfile` (Homebrew) and `linux.txt` (Arch: pacman + AUR)
- `docs/` — this document

## Quick start on a new machine

Requirements: a normal user account with `sudo`/admin rights and an internet
connection. Do **not** run the script as `root`.

One command (macOS, Arch/Omarchy, Fedora, Debian/Ubuntu, WSL):

```sh
curl -fsSL https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw | bash
```

Or clone and run manually:

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh --packages
```

You will be asked for your `sudo` password (and macOS may show password/CLT
prompts). The bootstrap is idempotent — safe to re-run at any time.

After it finishes, complete the short [manual checklist](#manual-checklist-after-bootstrap)
below.

## What the bootstrap automates

`install.sh --packages` does two passes:

1. `install.sh` links all 41 config entries from `MANIFEST` into `$HOME`.
   - Existing non-link files are backed up to `~/.dotfiles_backup/<timestamp>/`.
   - `~/.gitconfig.local` is migrated from an existing `~/.gitconfig`, or created
     with the default identity `Bahruz Mammadov <bahruzmammadov.dev@gmail.com>`
     (override with `DOTFILES_GIT_NAME` and `DOTFILES_GIT_EMAIL` before running).
2. `packages.sh` installs packages and prepares the runtime.

### macOS

- Installs Homebrew automatically if missing (`/opt/homebrew` on Apple Silicon,
  `/usr/local` on Intel).
- Runs `brew bundle --file=packages/Brewfile` (CLI tools, casks, databases,
  Docker CLI, Colima, mise, fonts, apps).
- Starts `mysql` and `postgresql@14` with `brew services`.
- Starts `colima` (the Docker runtime) if it is not already running.
- Sets zsh as the login shell.
- Runs `mise install` and syncs Neovim LazyVim plugins.

### Arch / Omarchy

- Installs official packages from `packages/linux.txt` with `pacman`.
- Bootstraps `yay-bin` from the AUR if no AUR helper is present, then installs
  the AUR packages from `linux.txt`.
- Enables and starts `docker`, `mariadb` and `postgresql`.
- Adds the current user to the `docker` group.
- Initialises `/var/lib/mysql` (`mariadb-install-db`) and
  `/var/lib/postgres/data` (`initdb`) when they are missing.
- Sets zsh as the login shell, runs `mise install`, syncs Neovim plugins.

### Fedora

- Installs mapped core tools with `dnf`.
- Installs `bazelisk` to `/usr/local/bin` and Prettier via npm if missing.
- Enables Docker, MariaDB and PostgreSQL; adds the user to `docker`.
- Sets zsh as login shell, runs `mise install`, syncs Neovim plugins.

### Debian / Ubuntu / WSL

- Installs mapped core tools with `apt-get` (non-interactive).
- Installs `bazelisk` to `/usr/local/bin` and Prettier via npm if missing.
- Enables services (`docker`, `mariadb`/`mysql`, `postgresql`) when systemd is
  available; adds the user to `docker`.
- Sets zsh as login shell, runs `mise install`, syncs Neovim plugins.

## Manual checklist after bootstrap

These steps need your account, a password or a fresh login session, so they are
intentionally not scripted.

1. **Sign in to GitHub CLI.**
   ```sh
   gh auth login          # GitHub.com -> HTTPS -> Login with a web browser
   gh auth status
   ```
   `~/.gitconfig.local` already configures `gh auth git-credential` for
   `github.com` and `gist.github.com`, so Git push/pull will use this login.
   Never put tokens in tracked files.

2. **Reboot or log out and back in (Linux/WSL, one time).**
   The `docker` group and the new zsh login shell only apply to new sessions.
   Rebooting is the simplest way to apply both; save your open work first.
   After the reboot verify:
   ```sh
   echo "$SHELL"                    # should end in /zsh
   id -nG | tr ' ' '\n' | grep docker
   docker ps                        # should work without sudo
   ```
   To test without logging out: `newgrp docker` (or `sg docker -c 'docker ps'`).
   If zsh is not active yet: `exec zsh`; if `chsh` was skipped: `chsh -s "$(command -v zsh)"`.

3. **Initialise database users (first run only).**
   The data directories are created and services are running, but no
   application users or passwords exist yet. Defaults:
   - **Arch MariaDB:** root uses unix socket auth.
     ```sh
     sudo mariadb -u root
     CREATE USER 'app'@'localhost' IDENTIFIED BY 'change-me';
     CREATE DATABASE app; GRANT ALL ON app.* TO 'app'@'localhost';
     FLUSH PRIVILEGES;
     ```
     Optional hardening: `sudo mariadb-secure-installation`.
   - **Arch/Fedora PostgreSQL:** admin role is `postgres`.
     ```sh
     sudo -u postgres psql
     CREATE ROLE app LOGIN PASSWORD 'change-me';
     CREATE DATABASE app OWNER app;
     ```
     On Fedora, if initdb was skipped: `sudo postgresql-setup --initdb`, then
     `sudo systemctl restart postgresql`.
   - **Debian/Ubuntu/WSL:** packages create the cluster automatically.
     `sudo -u postgres psql`; start with `sudo service postgresql start` if
     systemd is off. MariaDB: `sudo mariadb -u root`.
   - **macOS MySQL:** `mysql -u root` (Homebrew starts with no root password);
     then run `mysql_secure_installation`.
   - **macOS PostgreSQL 14:** `psql postgres` (add
     `$(brew --prefix postgresql@14)/bin` to `PATH` if `psql` is not found);
     create a role/database as needed.

4. **macOS Docker runtime.**
   `colima` is installed and started by the bootstrap. First start downloads a
   Linux VM and can take a few minutes; verify with `colima status` and
   `docker info`. If it failed: run `colima start`. Docker Desktop/OrbStack are
   compatible alternatives if you prefer them, but are not installed.

5. **WSL: enable systemd (if services are not running).**
   On Windows 11 / recent WSL2, create `/etc/wsl.conf` inside the distro:
   ```ini
   [boot]
   systemd=true
   ```
   Then run `wsl --shutdown` in Windows PowerShell and reopen the distro.
   Without systemd, start services manually:
   `sudo service docker start`, `sudo service mariadb start`,
   `sudo service postgresql start`.
   WSL1 is not supported. Use WSL2.

6. **Editors and applications.**
   Config files for VS Code, Sublime Text, Zed, Atom, Neovim and Vim are
   linked automatically. Editor extensions/plugins (other than Neovim's
   LazyVim sync) and GUI apps are not installed by `install.sh`; install them
   from each editor/marketplace for your OS. On macOS, Brewfile casks are
   installed by `brew bundle`.

7. **Verify the toolchain.**
   ```sh
   mise ls                          # node + npm:prettier pinned versions
   prettier --version               # via mise
   nvim --headless +qa              # exits 0, plugins already synced
   clang-format --version
   java -version && mvn -v && gradle -v
   ```
   If mise says the config is untrusted: `mise trust ~/.config/mise/config.toml`.
   If Neovim plugins failed to download during bootstrap, open `nvim` and run
   `:Lazy sync`.

8. **Optional: machine-local overrides.**
   Put shell tweaks in untracked `~/.extra`. Never commit SSH keys, `.env`,
   tokens, `gh/hosts.yml` or database passwords. `~/.gitconfig.local` is
   untracked and mode `600`.

## Updating an existing machine

```sh
cd ~/Projects/dotfiles
git pull --ff-only
./install.sh              # refresh symlinks
./packages.sh             # only if package lists changed
```

After adding/removing a config:

1. Move the file into the matching folder.
2. Add/remove the `"source:target"` entry in **both** `install.sh` and
   `uninstall.sh` (`__vscode__/` and `__sublime__/` expand per OS).
3. Run `./install.sh` (and `./uninstall.sh` when removing), then commit.

Refreshing package lists (only Homebrew and Arch support dump):

```sh
./packages.sh --dump      # macOS -> Brewfile, Arch -> linux.txt
./packages.sh --dry-run   # preview package + runtime actions
```

## Backup and uninstall

- Every replaced file is saved under `~/.dotfiles_backup/<timestamp>/`.
- `./uninstall.sh` removes the managed symlinks and restores the latest backup.
- Symlinks are resolved by manifest target; files you did not have before are
  simply removed.

## Password and secrets

This repository never stores passwords, tokens or keys. Any password shared in
chat is **not** written into these files — change it on the machine with
`passwd` (or the system settings UI). The intended local username is
`bahruzmammad`, but no OS account or default password is created by the
scripts. `install.sh` and `packages.sh` may ask for `sudo`; enter your own
password interactively.

Machine-local files stay untracked: `~/.gitconfig.local`, `~/.extra`,
`~/.ssh/`. `~/.docker/config.json` is only the non-secret CLI config;
credentials go to the OS keyring/credential store.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `permission denied ... /var/run/docker.sock` | Log out/in to apply the `docker` group, or run `newgrp docker`. |
| `gh: command not found` / push asks for password | Run `gh auth login`; ensure `~/.gitconfig.local` includes the `gh auth git-credential` helper (created by `install.sh`). |
| macOS: `brew: command not found` | Open a new terminal or run `eval "$(/opt/homebrew/bin/brew shellenv)"`; bootstrap installs Homebrew if missing. |
| Arch: AUR packages skipped | No `yay`/`paru` and `yay-bin` bootstrap failed; install `yay` or `paru`, rerun `./packages.sh`. |
| `git config --global --get user.email` prints nothing | The identity is in `~/.gitconfig.local` included by `~/.gitconfig`; use `git config --global --includes --get user.email` or plain `git config --get user.email`. |
| `mise` asks to trust config | `mise trust ~/.config/mise/config.toml`. |
| zsh `can't change option: zle` in non-tty scripts | Harmless warning from zsh plugins when zsh is forced interactive without a terminal (`zsh -ic`); normal terminals are unaffected. |
| Broken or stale symlink | Re-run `./install.sh`; remove broken backup links under `~/.dotfiles_backup` if needed. |
| Services inactive on WSL | Enable systemd in `/etc/wsl.conf`, `wsl --shutdown`, reopen; or start with `sudo service <name> start`. |

## CI

GitHub Actions runs on every push:

- `ci`: shell (`bash -n`, `zsh -n`, `shellcheck -S error`), Lua, JSON and XML
  syntax validation, plus a check that the `MANIFEST` lists in `install.sh`
  and `uninstall.sh` stay in sync.
- `test`: install/uninstall/idempotency checks and package dry-runs on Linux,
  macOS and WSL (Ubuntu 24.04).
