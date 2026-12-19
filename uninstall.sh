#!/usr/bin/env bash
# Remove symlinks owned by this repo and restore the most recent backup.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="$HOME/.dotfiles_backup"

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

# Keep this list in sync with install.sh.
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
  "editor/atom/config.cson:.atom/config.cson"
  "editor/atom/keymap.cson:.atom/keymap.cson"
  "editor/atom/styles.less:.atom/styles.less"
  "editor/atom/snippets.cson:.atom/snippets.cson"
  "db/mariadb/my.cnf:.my.cnf"
  "db/postgresql/psqlrc:.psqlrc"
  "terminal/tmux.conf:.config/tmux/tmux.conf"
  "terminal/ghostty.config:.config/ghostty/config"
  "git/lazygit/config.yml:.config/lazygit/config.yml"
  "shell/mise/config.toml:.config/mise/config.toml"
)

resolve_target() {
  case "$1" in
    __vscode__/*)  printf '%s/%s\n' "$VSCODE_USER" "${1#__vscode__/}" ;;
    __sublime__/*) printf '%s/%s\n' "$SUBLIME_DIR" "${1#__sublime__/}" ;;
    *)             printf '%s/%s\n' "$HOME" "$1" ;;
  esac
}

LATEST_BACKUP=""
if [[ -d "$BACKUP_ROOT" ]]; then
  LATEST_BACKUP="$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1)"
fi

for entry in "${MANIFEST[@]}"; do
  src="$REPO/${entry%%:*}"
  target="$(resolve_target "${entry#*:}")"
  rel="${target#"$HOME"/}"

  if [[ -L "$target" && "$(readlink "$target")" == "$src" ]]; then
    rm "$target"
    printf 'REMOVED   %s\n' "$rel"
  else
    printf 'SKIP      %s (not a symlink into this repo)\n' "$rel"
  fi

  if [[ -n "$LATEST_BACKUP" && -e "$LATEST_BACKUP/$rel" ]]; then
    mkdir -p "$(dirname "$target")"
    mv "$LATEST_BACKUP/$rel" "$target"
    printf 'RESTORED  %s (from %s)\n' "$rel" "${LATEST_BACKUP#"$HOME"/}"
  fi
done

echo
echo "Uninstalled. Open a new shell to pick up the restored files."
