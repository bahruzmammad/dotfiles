#!/usr/bin/env bash
# Install (or dump) packages for this machine. One script for:
#   macOS (Homebrew) · Arch/Omarchy (pacman + yay/paru) · Fedora (dnf)
#   Debian/Ubuntu/Mint and WSL (apt)
#
#   ./packages.sh              install packages
#   ./packages.sh --dry-run    show what would be installed (no changes)
#   ./packages.sh --dump       refresh packages/Brewfile (macOS) or packages/linux.txt (Arch)
#   ./packages.sh --defaults   apply default app handlers (xdg-settings/xdg-mime) only
#   ./packages.sh --sync-neovim  sync Neovim LazyVim plugins only
#   ./packages.sh --help

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

MODE="install"
case "${1:-}" in
  --dump|--update) MODE="dump" ;;
  --dry-run)       MODE="dry-run" ;;
  --defaults)      MODE="defaults" ;;
  --sync-neovim)   MODE="sync" ;;
  -h|--help)
    sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  "") ;;
  *)
    echo "Unknown option: $1 (try --help)" >&2
    exit 1
    ;;
esac

# Cross-distro core tools: "name|arch|fedora|debian" (empty = skip).
CORE_TOOLS=(
  "git|git|git|git"
  "gh|github-cli|gh|gh"
  "neovim|neovim|neovim|neovim"
  "xdg-utils|xdg-utils|xdg-utils|xdg-utils"
  "tmux|tmux|tmux|tmux"
  "starship|starship|starship|"
  "zoxide|zoxide|zoxide|zoxide"
  "fzf|fzf|fzf|fzf"
  "ripgrep|ripgrep|ripgrep|ripgrep"
  "fd|fd|fd-find|fd-find"
  "bat|bat|bat|bat"
  "eza|eza|eza|eza"
  "jq|jq|jq|jq"
  "lazygit|lazygit|lazygit|lazygit"
  "mise|mise-bin|mise|"
  "node|nodejs|nodejs|nodejs"
  "npm|npm|npm|npm"
  "typescript|typescript||node-typescript"
  "vim|vim|vim|vim"
  "python|python|python3|python3"
  "pip|python-pip|python3-pip|python3-pip"
  "go|go|golang|golang-go"
  "rustup|rustup|rustup|rustup"
  "tree-sitter|tree-sitter-cli|tree-sitter-cli|tree-sitter-cli"
  "zsh|zsh|zsh|zsh"
  "wget|wget|wget|wget"
  "prettier|prettier|prettier|prettier"
  "cmake|cmake|cmake|cmake"
  "make|make|make|make"
  "automake|automake|automake|automake"
  "gcc|gcc|gcc|gcc"
  "g++|gcc|gcc-c++|g++"
  "clang|clang|clang|clang"
  "clang-format|clang|clang-tools-extra|clang-format"
  "clang-tidy|clang|clang-tools-extra|clang-tidy"
  "bison|bison|bison|bison"
  "boost|boost|boost-devel|libboost-all-dev"
  "bazelisk|bazelisk||"
  "gdbm|gdbm|gdbm-devel|libgdbm-dev"
  "libffi|libffi|libffi-devel|libffi-dev"
  "libyaml|libyaml|libyaml-devel|libyaml-dev"
  "xz|xz|xz|xz-utils"
  "openssl|openssl|openssl-devel|libssl-dev"
  "ruby|ruby|ruby|ruby"
  "chruby|chruby||chruby"
  "ruby-install|ruby-install||"
  "unbound|unbound|unbound|unbound"
  "gnutls|gnutls|gnutls-devel|libgnutls28-dev"
  "gnupg|gnupg|gnupg2|gnupg"
  "mariadb|mariadb|mariadb-server|mariadb-server"
  "postgresql|postgresql|postgresql-server|postgresql"
  "docker|docker|docker|docker.io"
  "docker-compose|docker-compose|docker-compose|docker-compose-v2"
  "docker-buildx|docker-buildx|docker-buildx|docker-buildx"
  "jdk|jdk-openjdk|java-21-openjdk-devel|openjdk-21-jdk"
  "maven|maven|maven|maven"
  "gradle|gradle|gradle|gradle"
)

# --- macOS ------------------------------------------------------------------

macos() {
  if ! command -v brew >/dev/null 2>&1; then
    if [[ "$MODE" == "dry-run" ]]; then
      echo "==> macOS: Homebrew missing; would install Homebrew then packages"
      return 0
    fi
    echo "==> macOS: Homebrew not found, installing it first"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    if [[ -x /opt/homebrew/bin/brew ]]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x /usr/local/bin/brew ]]; then
      eval "$(/usr/local/bin/brew shellenv)"
    fi
    if ! command -v brew >/dev/null 2>&1; then
      echo "Homebrew install failed. See https://brew.sh" >&2
      exit 1
    fi
  fi
  # Newer Homebrew requires third-party taps to be trusted before loading.
  if [[ "$MODE" != "dry-run" ]]; then
    local tap
    while IFS= read -r tap; do
      [[ -n "$tap" ]] || continue
      brew tap "$tap" >/dev/null 2>&1 || true
      if brew trust --help >/dev/null 2>&1; then
        brew trust "$tap" >/dev/null 2>&1 || true
      fi
    done < <(sed -n 's/^tap "\([^"]*\)".*/\1/p' "$REPO/packages/Brewfile")
  fi
  if [[ "$MODE" == "dump" ]]; then
    brew bundle dump --file="$REPO/packages/Brewfile" --force
  elif [[ "$MODE" == "dry-run" ]]; then
    echo "==> macOS: brew bundle would install:"
    brew bundle list --file="$REPO/packages/Brewfile" --brews | sed 's/^/  brew /'
    brew bundle list --file="$REPO/packages/Brewfile" --casks | sed 's/^/  cask /'
  else
    echo "==> macOS: brew bundle"
    brew bundle --file="$REPO/packages/Brewfile"
  fi
}

# --- Arch / Omarchy ---------------------------------------------------------

# Packages that may be installed as dependencies but are required explicitly
# on a fresh machine (CPython/Ruby builds, Node tooling, GnuPG).
ARCH_DUMP_EXTRAS=(
  automake
  bison
  gcc
  gdbm
  gnupg
  gnutls
  libffi
  make
  nodejs
  npm
  openssl
  python
  python-pip
  typescript
  vim
  xdg-utils
  xz
)

arch_dump() {
  local foreign
  foreign="$(mktemp)"
  trap "rm -f '$foreign'" EXIT
  pacman -Qqm | LC_ALL=C sort > "$foreign"
  {
    echo "# Linux packages for Arch/Omarchy: official repos (pacman) + AUR (yay/paru)."
    echo "# Regenerate: ./packages.sh --dump"
    echo "# Install:    ./packages.sh"
    echo
    echo "# --- pacman ---"
    {
      LC_ALL=C comm -23 <(pacman -Qqe | LC_ALL=C sort) "$foreign"
      printf '%s\n' "${ARCH_DUMP_EXTRAS[@]}"
    } | LC_ALL=C sort -u
    echo
    echo "# --- aur ---"
    cat "$foreign"
  } > "$REPO/packages/linux.txt"
  echo "Wrote packages/linux.txt ($(grep -vc '^#\|^$' "$REPO/packages/linux.txt") packages)"
}

arch_install() {
  local list="$REPO/packages/linux.txt"
  if [[ ! -f "$list" ]]; then
    echo "Missing $list" >&2
    exit 1
  fi

  local section="" line helper="" sudo_cmd=""
  local repo_pkgs=() aur_pkgs=()
  while IFS= read -r line; do
    case "$line" in
      "# --- pacman ---"*) section="pacman"; continue ;;
      "# --- aur ---"*)    section="aur"; continue ;;
      "#"*|"")              continue ;;
    esac
    if [[ "$section" == "pacman" ]]; then repo_pkgs+=("$line"); fi
    if [[ "$section" == "aur" ]]; then aur_pkgs+=("$line"); fi
  done < "$list"

  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> pacman: would install ${#repo_pkgs[@]} official packages"
    echo "==> AUR: would install ${#aur_pkgs[@]} packages"
    return 0
  fi

  if [[ $EUID -ne 0 ]]; then sudo_cmd="sudo"; fi

  if [[ ${#repo_pkgs[@]} -gt 0 ]]; then
    echo "==> pacman: installing ${#repo_pkgs[@]} official packages"
    printf '%s\n' "${repo_pkgs[@]}" | $sudo_cmd pacman -S --needed --noconfirm -
  fi

  if [[ ${#aur_pkgs[@]} -gt 0 ]]; then
    for h in yay paru; do
      if command -v "$h" >/dev/null 2>&1; then helper="$h"; break; fi
    done
    if [[ -z "$helper" ]]; then ensure_aur_helper; fi
    for h in yay paru; do
      if command -v "$h" >/dev/null 2>&1; then helper="$h"; break; fi
    done
    if [[ -n "$helper" ]]; then
      echo "==> $helper (AUR): installing ${#aur_pkgs[@]} packages"
      printf '%s\n' "${aur_pkgs[@]}" | "$helper" -S --needed --noconfirm -
    else
      echo "==> AUR packages skipped (no yay/paru). Install manually: ${aur_pkgs[*]}"
    fi
  fi
}

ensure_aur_helper() {
  if command -v yay >/dev/null 2>&1 || command -v paru >/dev/null 2>&1; then return 0; fi
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> AUR: would install yay-bin helper"
    return 0
  fi
  if ! command -v git >/dev/null 2>&1 || ! command -v makepkg >/dev/null 2>&1; then
    echo "  AUR helper install skipped (git or makepkg missing)"
    return 0
  fi
  local tmp
  tmp="$(mktemp -d)"
  echo "==> installing yay-bin AUR helper"
  if git clone --depth=1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" >/dev/null 2>&1 \
    && (cd "$tmp/yay-bin" && makepkg -si --noconfirm >/dev/null 2>&1); then
    echo "==> yay installed"
  else
    echo "  yay-bin install failed; AUR packages will be skipped"
  fi
  rm -rf "$tmp"
}

install_bazelisk_binary() {
  if command -v bazelisk >/dev/null 2>&1; then return 0; fi
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> bazelisk: would download latest Linux binary"
    return 0
  fi
  local asset tmp sudo_cmd=""
  case "$(uname -m)" in
    x86_64|amd64)  asset="bazelisk-linux-amd64" ;;
    aarch64|arm64) asset="bazelisk-linux-arm64" ;;
    *) echo "  bazelisk: unsupported arch $(uname -m), skipping"; return 0 ;;
  esac
  tmp="$(mktemp)"
  if command -v curl >/dev/null 2>&1; then
    if ! curl -fsSL "https://github.com/bazelbuild/bazelisk/releases/latest/download/$asset" -o "$tmp"; then
      rm -f "$tmp"; echo "  bazelisk: download failed, skipping"; return 0
    fi
  elif command -v wget >/dev/null 2>&1; then
    if ! wget -qO "$tmp" "https://github.com/bazelbuild/bazelisk/releases/latest/download/$asset"; then
      rm -f "$tmp"; echo "  bazelisk: download failed, skipping"; return 0
    fi
  else
    rm -f "$tmp"; echo "  bazelisk: curl/wget not found, skipping"; return 0
  fi
  chmod +x "$tmp"
  if [[ $EUID -ne 0 ]]; then sudo_cmd="sudo"; fi
  if $sudo_cmd install -m 755 "$tmp" /usr/local/bin/bazelisk 2>/dev/null; then
    echo "==> bazelisk installed to /usr/local/bin"
  else
    echo "  bazelisk: install to /usr/local/bin failed, skipping"
  fi
  rm -f "$tmp"
}

install_prettier_npm() {
  if command -v prettier >/dev/null 2>&1; then return 0; fi
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> prettier: would install via npm if no system package"
    return 0
  fi
  if command -v npm >/dev/null 2>&1; then
    if npm install -g prettier >/dev/null 2>&1; then
      echo "==> prettier installed via npm"
    else
      echo "  prettier: npm install failed, skipping"
    fi
  fi
}

install_mise_binary() {
  if command -v mise >/dev/null 2>&1 || [[ -x "$HOME/.local/bin/mise" ]]; then return 0; fi
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> mise: would install via https://mise.run"
    return 0
  fi
  echo "==> installing mise"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL https://mise.run | sh >/dev/null 2>&1 || echo "  mise install failed"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO- https://mise.run | sh >/dev/null 2>&1 || echo "  mise install failed"
  fi
}

install_mise_tools() {
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> would run mise install (node + prettier)"
    return 0
  fi
  local m=""
  m="$(command -v mise 2>/dev/null || true)"
  if [[ -z "$m" && -x "$HOME/.local/bin/mise" ]]; then m="$HOME/.local/bin/mise"; fi
  if [[ -z "$m" ]]; then
    echo "  mise not found, skipping toolchain install"
    return 0
  fi
  local cfg="$REPO/shell/mise/config.toml"
  if [[ -f "$HOME/.config/mise/config.toml" || ! -f "$cfg" ]]; then
    if "$m" install >/dev/null 2>&1; then echo "==> mise tools installed"; else echo "  mise install failed"; fi
  else
    if MISE_CONFIG_FILE="$cfg" "$m" install >/dev/null 2>&1; then echo "==> mise tools installed"; else echo "  mise install failed"; fi
  fi
}

ensure_zsh_shell() {
  local zsh_path sudo_cmd=""
  zsh_path="$(command -v zsh 2>/dev/null || true)"
  [[ -n "$zsh_path" ]] || return 0
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> would set login shell to zsh ($zsh_path)"
    return 0
  fi
  if [[ "${SHELL:-}" == */zsh ]]; then return 0; fi
  if [[ $EUID -ne 0 ]]; then sudo_cmd="sudo"; fi
  if [[ -r /etc/shells ]] && ! grep -qx "$zsh_path" /etc/shells; then
    printf '%s\n' "$zsh_path" | $sudo_cmd tee -a /etc/shells >/dev/null 2>&1 || true
  fi
  if command -v chsh >/dev/null 2>&1; then
    if $sudo_cmd chsh -s "$zsh_path" "$USER" >/dev/null 2>&1; then
      echo "==> login shell set to $zsh_path"
    else
      echo "  could not change login shell; run: chsh -s $zsh_path"
    fi
  fi
}

sync_neovim_plugins() {
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> would sync Neovim LazyVim plugins"
    return 0
  fi
  if [[ -f "$HOME/.config/nvim/init.lua" ]] && command -v nvim >/dev/null 2>&1; then
    echo "==> syncing Neovim plugins (first run may take a minute)"
    nvim --headless "+Lazy! sync" +qa >/dev/null 2>&1 || true
  fi
}

enable_service() {
  local svc="$1" sudo_cmd=""
  if [[ $EUID -ne 0 ]]; then sudo_cmd="sudo"; fi
  if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
    if systemctl list-unit-files --type=service 2>/dev/null | grep -q "^${svc}\.service"; then
      $sudo_cmd systemctl enable --now "$svc" >/dev/null 2>&1 || echo "  $svc service not started"
    fi
  elif command -v service >/dev/null 2>&1; then
    $sudo_cmd service "$svc" start >/dev/null 2>&1 || true
  fi
}

setup_linux_runtime() {
  local sudo_cmd=""
  if [[ $EUID -ne 0 ]]; then sudo_cmd="sudo"; fi

  # Docker: enable service + add current user to the docker group
  if command -v docker >/dev/null 2>&1; then
    enable_service docker
    if command -v usermod >/dev/null 2>&1; then
      if ! id -nG "$USER" 2>/dev/null | tr ' ' '\n' | grep -qx docker; then
        $sudo_cmd groupadd -f docker >/dev/null 2>&1 || true
        $sudo_cmd usermod -aG docker "$USER" >/dev/null 2>&1 || true
        echo "==> added $USER to docker group (active in new shells)"
      fi
    fi
  fi

  # MariaDB / MySQL: initialise data dir when missing, then start
  if command -v mariadbd >/dev/null 2>&1 || command -v mysqld >/dev/null 2>&1; then
    if ! $sudo_cmd test -d /var/lib/mysql/mysql 2>/dev/null; then
      if command -v mariadb-install-db >/dev/null 2>&1; then
        $sudo_cmd mariadb-install-db --user=mysql --datadir=/var/lib/mysql >/dev/null 2>&1 || true
      fi
    fi
    enable_service mariadb
    enable_service mysql
  fi

  # PostgreSQL: initialise cluster when missing, then start
  if command -v psql >/dev/null 2>&1 || command -v postgres >/dev/null 2>&1; then
    if [[ -d /var/lib/postgres || -d /var/lib/pgsql ]]; then
      local pgdata="/var/lib/postgres/data"
      if [[ ! -d /var/lib/postgres && -d /var/lib/pgsql ]]; then pgdata="/var/lib/pgsql/data"; fi
      if ! $sudo_cmd test -f "$pgdata/PG_VERSION" 2>/dev/null; then
        if command -v postgresql-setup >/dev/null 2>&1; then
          $sudo_cmd postgresql-setup --initdb >/dev/null 2>&1 || true
        elif command -v initdb >/dev/null 2>&1; then
          $sudo_cmd install -d -o postgres -g postgres "$pgdata" >/dev/null 2>&1 || true
          $sudo_cmd -u postgres initdb -D "$pgdata" >/dev/null 2>&1 || true
        fi
      fi
    fi
    enable_service postgresql
  fi

  # MongoDB: start service when installed (macOS uses brew services)
  if command -v mongod >/dev/null 2>&1; then
    enable_service mongodb
    enable_service mongod
  fi
}

setup_macos_runtime() {
  if command -v brew >/dev/null 2>&1; then
    brew services start mysql >/dev/null 2>&1 || true
    brew services start postgresql@14 >/dev/null 2>&1 || true
    brew services start mongodb/brew/mongodb-community >/dev/null 2>&1 || true
  fi
  if command -v colima >/dev/null 2>&1; then
    if ! colima status >/dev/null 2>&1; then
      echo "==> starting colima (Docker runtime)"
      colima start >/dev/null 2>&1 || echo "  colima start failed; run 'colima start' manually"
    fi
  fi
}

default_desktop_file() {
  local id dir
  for id in "$@"; do
    for dir in /usr/share/applications /usr/local/share/applications "$HOME/.local/share/applications"; do
      if [[ -e "$dir/$id" ]]; then
        printf '%s\n' "$id"
        return 0
      fi
    done
  done
  return 1
}

setup_default_apps() {
  local browser="" terminal="" editor="" file_manager="" media_player=""
  if [[ "$(uname -s)" == "Darwin" ]]; then
    echo "==> default apps: shell exports BROWSER/EDITOR/TERMINAL; set GUI defaults in System Settings"
    return 0
  fi

  if command -v xdg-mime >/dev/null 2>&1 || command -v xdg-settings >/dev/null 2>&1; then
    browser="$(default_desktop_file com.google.Chrome.desktop google-chrome.desktop || true)"
    terminal="$(default_desktop_file com.mitchellh.ghostty.desktop ghostty.desktop xdg-terminal-exec.desktop || true)"
    editor="$(default_desktop_file com.microsoft.VSCode.desktop code.desktop sublime_text.desktop dev.zed.Zed.desktop || true)"
    file_manager="$(default_desktop_file folio.desktop org.gnome.Nautilus.desktop org.gnome.nautilus.desktop thunar.desktop org.kde.dolphin.desktop || true)"
    media_player="$(default_desktop_file mpv.desktop vlc.desktop org.gnome.Totem.desktop || true)"
  fi

  if { [[ -z "$browser" && -z "$terminal" && -z "$editor" && -z "$file_manager" && -z "$media_player" ]]; } \
    || ! command -v xdg-mime >/dev/null 2>&1; then
    echo "  xdg-utils not available; skipped default application handlers"
    return 0
  fi

  if command -v omarchy >/dev/null 2>&1; then
    if [[ -n "$browser" ]] && command -v google-chrome >/dev/null 2>&1; then
      omarchy default browser chrome >/dev/null 2>&1 || true
    fi
    if [[ -n "$terminal" ]] && command -v ghostty >/dev/null 2>&1; then
      omarchy default terminal ghostty >/dev/null 2>&1 || true
    fi
    local current_editor=""
    current_editor="$(omarchy default editor 2>/dev/null | tail -n 1 || true)"
    if [[ -n "$editor" ]] && command -v code >/dev/null 2>&1 \
      && { [[ -z "$current_editor" ]] || [[ "$current_editor" == "plain" ]]; }; then
      omarchy default editor code >/dev/null 2>&1 || true
    fi
  fi

  if [[ -n "$browser" ]]; then
    if command -v xdg-settings >/dev/null 2>&1; then
      xdg-settings set default-web-browser "$browser" >/dev/null 2>&1 || true
    fi
    xdg-mime default "$browser" x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml >/dev/null 2>&1 || true
    echo "==> default browser: $browser"
  fi
  if [[ -n "$terminal" ]]; then
    xdg-mime default "$terminal" x-scheme-handler/terminal >/dev/null 2>&1 || true
    echo "==> default terminal: $terminal"
  fi
  if [[ -n "$editor" ]]; then
    xdg-mime default "$editor" text/plain text/markdown application/json >/dev/null 2>&1 || true
    echo "==> default editor: $editor"
  fi
  if [[ -n "$file_manager" ]]; then
    xdg-mime default "$file_manager" inode/directory >/dev/null 2>&1 || true
    echo "==> default file manager: $file_manager"
  fi
  if [[ -n "$media_player" ]]; then
    xdg-mime default "$media_player" video/mp4 video/webm video/x-matroska audio/mpeg audio/flac audio/ogg >/dev/null 2>&1 || true
    echo "==> default media player: $media_player"
  fi
}

print_summary() {
  local pm="unknown"
  if [[ "$(uname -s)" == "Darwin" ]]; then
    pm="Homebrew (packages/Brewfile)"
  elif command -v pacman >/dev/null 2>&1; then
    pm="pacman + yay/paru (packages/linux.txt)"
  elif command -v dnf >/dev/null 2>&1 || command -v dnf5 >/dev/null 2>&1; then
    pm="dnf (CORE_TOOLS + bazelisk/prettier fallbacks)"
  elif command -v apt-get >/dev/null 2>&1; then
    pm="apt (CORE_TOOLS + bazelisk/prettier fallbacks)"
  fi
  echo
  echo "==> Summary"
  echo "  Package manager: $pm"
  echo "  Default apps: browser=Google Chrome, terminal=Ghostty, editor=VS Code/Sublime/Zed"
  echo "  Shell defaults: BROWSER=google-chrome, EDITOR=nvim, VISUAL=nvim, TERMINAL=ghostty/xdg-terminal-exec"
  echo "  Config apps covered: nvim, vim, VS Code, Sublime Text, Zed, Ghostty, tmux, lazygit, gh,"
  echo "    starship, mise, prettier, npm, pip, clang-format, clang-tidy, gradle, maven, docker, MariaDB, PostgreSQL"
  if [[ "$MODE" == "dry-run" ]]; then
    echo "  Dry-run: no changes were made"
  else
    echo "  Configs are linked by install.sh only when their app command is present"
  fi
}

setup_machine() {
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> would configure shell, mise tools, Neovim plugins and services"
    if [[ "$(uname -s)" == "Darwin" ]]; then
      echo "==> would start brew services (mysql, postgresql@14, mongodb-community) and colima"
    else
      echo "==> would add user to docker group and start docker/mariadb/postgresql/mongodb"
    fi
    echo "==> would set default apps: browser=Google Chrome, terminal=Ghostty, editor=VS Code/Sublime/Zed, media player=mpv/VLC"
    return 0
  fi

  if [[ "$(uname -s)" == "Darwin" ]]; then
    setup_macos_runtime
  else
    setup_linux_runtime
  fi
  ensure_zsh_shell
  install_mise_binary
  install_mise_tools
  sync_neovim_plugins
  setup_default_apps
}

# --- dnf / apt (Fedora, Debian, Ubuntu, Mint, WSL...) -----------------------

mapped_install() {
  local pm="$1" sudo_cmd=""
  if [[ $EUID -ne 0 ]]; then sudo_cmd="sudo"; fi

  local entry name fedora_pkg debian_pkg pkg
  local pkgs=()
  for entry in "${CORE_TOOLS[@]}"; do
    IFS='|' read -r name _ fedora_pkg debian_pkg <<< "$entry"
    if [[ "$pm" == "dnf" ]]; then pkg="$fedora_pkg"; else pkg="$debian_pkg"; fi
    [[ -z "$pkg" ]] && continue
    if [[ "$MODE" != "dry-run" && "$pm" == "apt" ]] && ! apt-cache show "$pkg" >/dev/null 2>&1; then
      echo "  skip $name ($pkg not in apt repos)"
      continue
    fi
    pkgs+=("$pkg")
  done

  if [[ ${#pkgs[@]} -eq 0 ]]; then
    echo "No packages to install."
    return 0
  fi

  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> $pm: would install ${#pkgs[@]} core tools: ${pkgs[*]}"
    return 0
  fi

  if [[ "$pm" == "dnf" ]]; then
    echo "==> dnf: installing core tools (${#pkgs[@]})"
    $sudo_cmd dnf install -y --skip-broken "${pkgs[@]}"
  else
    echo "==> apt: installing core tools (${#pkgs[@]})"
    $sudo_cmd apt-get update
    $sudo_cmd env DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
  fi
}

# --- Main -------------------------------------------------------------------

if [[ "$MODE" == "sync" ]]; then
  sync_neovim_plugins
  exit 0
fi

if [[ "$MODE" == "defaults" ]]; then
  setup_default_apps
  exit 0
fi

if [[ "$(uname -s)" == "Darwin" ]]; then
  macos
  if [[ "$MODE" != "dump" ]]; then
    setup_machine
    print_summary
  fi
  exit 0
fi

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "Unsupported OS: $(uname -s). See packages/Brewfile or packages/linux.txt." >&2
  exit 1
fi

# OS / distro / WSL detection
distro="unknown"
if [[ -r /etc/os-release ]]; then
  distro="$(. /etc/os-release; printf '%s' "${ID:-unknown}")"
fi
if [[ -n "${WSL_DISTRO_NAME:-}" ]] || grep -qi microsoft /proc/version 2>/dev/null; then
  echo "==> Linux detected: $distro (WSL: ${WSL_DISTRO_NAME:-unknown})"
else
  echo "==> Linux detected: $distro"
fi

if command -v pacman >/dev/null 2>&1; then
  if [[ "$MODE" == "dump" ]]; then arch_dump; else arch_install; fi
elif command -v dnf >/dev/null 2>&1 || command -v dnf5 >/dev/null 2>&1; then
  [[ "$MODE" == "dump" ]] && { echo "dump is only supported for Homebrew and Arch." >&2; exit 0; }
  mapped_install dnf
  install_bazelisk_binary
  install_prettier_npm
elif command -v apt-get >/dev/null 2>&1; then
  [[ "$MODE" == "dump" ]] && { echo "dump is only supported for Homebrew and Arch." >&2; exit 0; }
  mapped_install apt
  install_bazelisk_binary
  install_prettier_npm
else
  echo "No supported package manager found (pacman/dnf/apt)." >&2
  echo "Use packages/Brewfile or packages/linux.txt manually." >&2
  exit 1
fi

if [[ "$MODE" != "dump" ]]; then
  setup_machine
  print_summary
fi
