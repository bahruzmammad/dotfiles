# dotfiles

Personal config files for my home directory — macOS, Arch/Omarchy, Fedora,
Debian/Ubuntu and WSL.

One bootstrap links every tracked config into `$HOME`, installs the package set
for the current OS, and prepares services (Docker, MariaDB, PostgreSQL) and the
toolchain (mise, Neovim LazyVim).

## Install

```sh
curl -fsSL https://gist.githubusercontent.com/bahruzmammad/a3f3f6fc0a6e75d8dbe24bb482d94e60/raw | bash
```

Or clone and run it yourself:

```sh
git clone https://github.com/bahruzmammad/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh --packages
```

`./install.sh` without `--packages` only refreshes the symlinks. Existing files
are backed up to `~/.dotfiles_backup/<timestamp>/`; re-running is safe.

After the bootstrap:

- `gh auth login` — GitHub CLI and Git push/pull credentials.
- Log out and back in (Linux/WSL, one time) for the `docker` group and the zsh
  login shell.
- Create database users when you need them — commands are in the docs.

## What's inside

| Folder | Contents |
| --- | --- |
| `shell/` | bash, zsh, profile, inputrc, starship, mise, prettier |
| `git/` | git, gh, lazygit |
| `editor/` | nvim, vim, atom, vscode, sublime, zed, editorconfig |
| `terminal/` | tmux, ghostty |
| `lang/` | clang, gradle, maven, npm, pip |
| `db/` | MariaDB `my.cnf`, PostgreSQL `psqlrc` |
| `docker/` | Docker CLI config and `daemon.json.example` |
| `packages/` | `Brewfile` (macOS) and `linux.txt` (Arch) |
| `docs/` | full setup, manual steps and troubleshooting |

## Update

```sh
cd ~/Projects/dotfiles
git pull --ff-only
./install.sh
```

Full setup details, manual checklist and troubleshooting:
[`docs/README.md`](docs/README.md).
