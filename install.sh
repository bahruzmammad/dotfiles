#!/usr/bin/env bash
# Install packages and link tracked configs from this repo into $HOME.
# Idempotent; anything it replaces is backed up under ~/.dotfiles_backup/<timestamp>/.
# Works on macOS, Linux and WSL (no GNU-only flags, bash 3.2 compatible).
#
#   ./install.sh                install packages, then link configs
#   ./install.sh --no-packages  link configs only
#   ./install.sh --packages     same as default (kept for compatibility)

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles_backup/$(date +%Y%m%d-%H%M%S)"

# Pick up tools installed by packages.sh (mise shims, cargo/local bins, keg-only
# Homebrew LLVM for clang-tidy) before deciding which configs to link.
for extra_path in \
  "$HOME/.local/share/mise/shims" \
  "$HOME/.local/bin" \
  /opt/homebrew/opt/llvm/bin \
  /usr/local/opt/llvm/bin; do
  if [[ -d "$extra_path" ]]; then
    PATH="$PATH:$extra_path"
  fi
done
export PATH

# OS-specific config dirs
case "$(uname -s)" in
  Darwin)
    VSCODE_USER="$HOME/Library/Application Support/Code/User"
    SUBLIME_DIR="$HOME/Library/Application Support/Sublime Text"
    ;;
  *)
    VSCODE_USER="$HOME/.config/Code/User"
    SUBLIME_DIR="$HOME/.config/sublime-text"
    ;;
esac

# "source:target" — source relative to this repo, target relative to $HOME.
# __vscode__ / __sublime__ expand to the OS-specific directories above.
# Keep this list in sync with uninstall.sh.
MANIFEST=(
  "shell/bashrc:.bashrc"
  "shell/bash_profile:.bash_profile"
  "shell/inputrc:.inputrc"
  "shell/profile:.profile"
  "shell/starship.toml:.config/starship.toml"
  "shell/zshenv:.zshenv"
  "shell/zshrc:.zshrc"
  "git/gitconfig:.gitconfig"
  "git/gitignore_global:.gitignore_global"
  "git/gh/config.yml:.config/gh/config.yml"
  "editor/nvim:.config/nvim"
  "editor/vim/vimrc:.vimrc"
  "editor/vscode/settings.json:__vscode__/settings.json"
  "editor/vscode/keybindings.json:__vscode__/keybindings.json"
  "editor/sublime/Packages/User/Preferences.sublime-settings:__sublime__/Packages/User/Preferences.sublime-settings"
  "editor/sublime/Packages/User/Package Control.sublime-settings:__sublime__/Packages/User/Package Control.sublime-settings"
  "editor/sublime/Packages/User/prettierd_format.sublime-settings:__sublime__/Packages/User/prettierd_format.sublime-settings"
  "editor/sublime/Packages/User/Terminus/Terminus.hidden-color-scheme:__sublime__/Packages/User/Terminus/Terminus.hidden-color-scheme"
  "editor/zed/settings.json:.config/zed/settings.json"
  "editor/zed/keymap.json:.config/zed/keymap.json"
  "editor/zed/themes/omazed.json:.config/zed/themes/omazed.json"
  "editor/editorconfig/editorconfig:.editorconfig"
  "shell/prettier/prettierrc.json:.prettierrc"
  "shell/prettier/prettierignore:.prettierignore"
  "lang/npm/npmrc:.npmrc"
  "lang/pip/pip.conf:.config/pip/pip.conf"
  "lang/clang/clang-format:.clang-format"
  "lang/clang/clang-tidy:.clang-tidy"
  "lang/gradle/gradle.properties:.gradle/gradle.properties"
  "lang/maven/settings.xml:.m2/settings.xml"
  "docker/config.json:.docker/config.json"
  "db/mariadb/my.cnf:.my.cnf"
  "db/postgresql/psqlrc:.psqlrc"
  "terminal/tmux.conf:.config/tmux/tmux.conf"
  "terminal/ghostty.config:.config/ghostty/config"
  "git/lazygit/config.yml:.config/lazygit/config.yml"
  "shell/mise/config.toml:.config/mise/config.toml"
)

# App commands that must exist before their config is linked. Multiple names
# mean "any one of these" (e.g. zed on macOS, zeditor on Arch). Configs without
# an entry are shell/editor-agnostic and always linked.
config_requires() {
  case "$1" in
    shell/starship.toml)            echo "starship" ;;
    shell/mise/config.toml)         echo "mise" ;;
    shell/prettier/*)               echo "prettier" ;;
    git/gh/config.yml)              echo "gh" ;;
    git/lazygit/config.yml)         echo "lazygit" ;;
    editor/nvim)                    echo "nvim" ;;
    editor/vim/vimrc)               echo "vim" ;;
    editor/vscode/*)                echo "code" ;;
    editor/sublime/*)               echo "subl" ;;
    editor/zed/*)                   echo "zed zeditor" ;;
    terminal/tmux.conf)             echo "tmux" ;;
    terminal/ghostty.config)        echo "ghostty" ;;
    lang/npm/npmrc)                 echo "npm" ;;
    lang/pip/pip.conf)              echo "pip pip3" ;;
    lang/clang/clang-format)        echo "clang-format" ;;
    lang/clang/clang-tidy)          echo "clang-tidy" ;;
    lang/gradle/gradle.properties)  echo "gradle" ;;
    lang/maven/settings.xml)        echo "mvn" ;;
    docker/config.json)             echo "docker" ;;
    db/mariadb/my.cnf)              echo "mariadb mysql" ;;
    db/postgresql/psqlrc)           echo "psql" ;;
    *)                              echo "" ;;
  esac
}

has_any_command() {
  local name
  for name in $1; do
    if command -v "$name" >/dev/null 2>&1; then
      return 0
    fi
  done
  return 1
}

resolve_target() {
  case "$1" in
    __vscode__/*)  printf '%s/%s\n' "$VSCODE_USER" "${1#__vscode__/}" ;;
    __sublime__/*) printf '%s/%s\n' "$SUBLIME_DIR" "${1#__sublime__/}" ;;
    *)             printf '%s/%s\n' "$HOME" "$1" ;;
  esac
}

# Preserve the [user] block of an existing ~/.gitconfig in ~/.gitconfig.local
# before the tracked gitconfig (which has no [user]) replaces it.
migrate_git_identity() {
  local cfg="$HOME/.gitconfig" local_cfg="$HOME/.gitconfig.local"
  [[ -f "$cfg" && ! -L "$cfg" ]] || return 0
  [[ -e "$local_cfg" ]] && return 0

  local name email signingkey
  name="$(git config --file "$cfg" --get user.name 2>/dev/null || true)"
  email="$(git config --file "$cfg" --get user.email 2>/dev/null || true)"
  signingkey="$(git config --file "$cfg" --get user.signingkey 2>/dev/null || true)"
  if [[ -z "$name" && -z "$email" && -z "$signingkey" ]]; then
    return 0
  fi

  {
    echo "# Machine-local Git identity. Created by install.sh; never commit."
    echo "[user]"
    if [[ -n "$name" ]]; then printf '\tname = %s\n' "$name"; fi
    if [[ -n "$email" ]]; then printf '\temail = %s\n' "$email"; fi
    if [[ -n "$signingkey" ]]; then printf '\tsigningkey = %s\n' "$signingkey"; fi
  } > "$local_cfg"
  chmod 600 "$local_cfg"
  printf 'MIGRATED  ~/.gitconfig [user] -> ~/.gitconfig.local\n'
}

# Create ~/.gitconfig.local on a fresh machine so Git works without manual
# setup. Override the defaults with DOTFILES_GIT_NAME / DOTFILES_GIT_EMAIL.
create_default_git_identity() {
  local cfg="$HOME/.gitconfig.local"
  [[ -e "$cfg" ]] && return 0
  local name="${DOTFILES_GIT_NAME:-Bahruz Mammadov}"
  local email="${DOTFILES_GIT_EMAIL:-bahruzmammadov.dev@gmail.com}"
  {
    echo "# Machine-local Git identity. Created by install.sh; never commit."
    echo "# Override with DOTFILES_GIT_NAME / DOTFILES_GIT_EMAIL before running install.sh."
    echo "[user]"
    printf '\tname = %s\n' "$name"
    printf '\temail = %s\n' "$email"
    echo
    echo "# GitHub CLI as the credential helper (run: gh auth login)"
    echo '[credential "https://github.com"]'
    printf '\thelper =\n'
    printf '\thelper = !gh auth git-credential\n'
    echo
    echo '[credential "https://gist.github.com"]'
    printf '\thelper =\n'
    printf '\thelper = !gh auth git-credential\n'
  } > "$cfg"
  chmod 600 "$cfg"
  printf 'CREATED   ~/.gitconfig.local (default identity)\n'
}

LINKED_N=0
OK_N=0
SKIP_N=0

link_one() {
  local src="$REPO/$1" target requires
  target="$(resolve_target "$2")"

  if [[ ! -e "$src" ]]; then
    printf 'SKIP      %s (missing in repo)\n' "$1"
    SKIP_N=$((SKIP_N + 1))
    return 0
  fi

  requires="$(config_requires "$1")"
  if [[ -n "$requires" ]] && ! has_any_command "$requires"; then
    printf 'SKIP      %s (requires %s)\n' "$1" "${requires// / or }"
    SKIP_N=$((SKIP_N + 1))
    return 0
  fi

  if [[ -L "$target" && "$(readlink "$target")" == "$src" ]]; then
    printf 'OK        %s\n' "${target#"$HOME"/}"
    OK_N=$((OK_N + 1))
    return 0
  fi

  mkdir -p "$(dirname "$target")"

  if [[ -e "$target" || -L "$target" ]]; then
    local rel="${target#"$HOME"/}"
    local dest="$BACKUP/$rel"
    mkdir -p "$(dirname "$dest")"
    mv "$target" "$dest"
    printf 'BACKUP    %s -> %s\n' "$rel" "${dest#"$HOME"/}"
  fi

  ln -s "$src" "$target"
  printf 'LINKED    %s -> %s\n' "${target#"$HOME"/}" "$src"
  LINKED_N=$((LINKED_N + 1))
}

# --- Main -------------------------------------------------------------------

DO_PACKAGES=1
case "${1:-}" in
  --packages) DO_PACKAGES=1 ;;
  --no-packages|--links-only) DO_PACKAGES=0 ;;
  -h|--help)
    sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  "")
    ;;
  *)
    echo "Unknown option: $1 (try --help)" >&2
    exit 1
    ;;
esac

if [[ "$DO_PACKAGES" -eq 1 ]]; then
  echo "==> Installing packages first (use --no-packages to skip)"
  "$REPO/packages.sh"
  echo
fi

migrate_git_identity
create_default_git_identity

for entry in "${MANIFEST[@]}"; do
  link_one "${entry%%:*}" "${entry#*:}"
done

if [[ "$DO_PACKAGES" -eq 1 ]]; then
  "$REPO/packages.sh" --sync-neovim
fi

echo
echo "==> Summary"
echo "  Configs: $LINKED_N linked, $OK_N already linked, $SKIP_N skipped"
if [[ "$DO_PACKAGES" -eq 1 ]]; then
  echo "  Packages/defaults: installed/configured by packages.sh (summary above)"
else
  echo "  Packages/defaults: skipped (--no-packages)"
fi
echo "  Default apps: browser=Google Chrome, editor=nvim/VS Code, terminal=Ghostty"
echo
echo "Done. Restart your shell or run: source ~/.bashrc"
