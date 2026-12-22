#!/usr/bin/env bash
set -euo pipefail

repositoryDirectory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat <<'USAGE'
Install or dump packages for this machine on macOS, Arch/Omarchy, Fedora, Debian/Ubuntu, Mint and WSL.

  ./packages.sh                install packages
  ./packages.sh --dry-run      show what would be installed without making changes
  ./packages.sh --dump         refresh packages/Brewfile on macOS or packages/linux.txt on Arch
  ./packages.sh --defaults     apply default application handlers only
  ./packages.sh --sync-neovim  sync Neovim LazyVim plugins only
  ./packages.sh --help

Windows: use packages/windows/winget.json (winget import) or the PowerShell bootstrap in README.
USAGE
}

mode="install"
case "${1:-}" in
  --dump|--update) mode="dump" ;;
  --dry-run)       mode="dry-run" ;;
  --defaults)      mode="defaults" ;;
  --sync-neovim)   mode="sync" ;;
  -h|--help)
    usage
    exit 0
    ;;
  "")
    ;;
  *)
    echo "Unknown option: $1 (try --help)" >&2
    exit 1
    ;;
esac

coreTools=(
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

installMacOSPackages() {
  local brewfile="$repositoryDirectory/packages/Brewfile"
  if ! command -v brew >/dev/null 2>&1; then
    if [[ "$mode" == "dry-run" ]]; then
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
  # Third-party Homebrew taps must be trusted before loading on newer versions.
  if [[ "$mode" != "dry-run" ]]; then
    local tapName
    while IFS= read -r tapName; do
      [[ -n "$tapName" ]] || continue
      brew tap "$tapName" >/dev/null 2>&1 || true
      if brew trust --help >/dev/null 2>&1; then
        brew trust "$tapName" >/dev/null 2>&1 || true
      fi
    done < <(sed -n 's/^tap "\([^"]*\)".*/\1/p' "$brewfile")
  fi
  if [[ "$mode" == "dump" ]]; then
    brew bundle dump --file="$brewfile" --force
  elif [[ "$mode" == "dry-run" ]]; then
    echo "==> macOS: brew bundle would install:"
    brew bundle list --file="$brewfile" --brews | sed 's/^/  brew /'
    brew bundle list --file="$brewfile" --casks | sed 's/^/  cask /'
  else
    echo "==> macOS: brew bundle"
    brew bundle --file="$brewfile"
  fi
}

archDumpExtras=(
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

archDump() {
  local foreignPackagesFile
  foreignPackagesFile="$(mktemp)"
  trap "rm -f '$foreignPackagesFile'" EXIT
  pacman -Qqm | LC_ALL=C sort > "$foreignPackagesFile"
  {
    echo "@pacman"
    {
      LC_ALL=C comm -23 <(pacman -Qqe | LC_ALL=C sort) "$foreignPackagesFile"
      printf '%s\n' "${archDumpExtras[@]}"
    } | LC_ALL=C sort -u
    echo "@aur"
    cat "$foreignPackagesFile"
  } > "$repositoryDirectory/packages/linux.txt"
  echo "Wrote packages/linux.txt ($(grep -vc '^@\|^$' "$repositoryDirectory/packages/linux.txt") packages)"
}

archInstall() {
  local packageList="$repositoryDirectory/packages/linux.txt"
  if [[ ! -f "$packageList" ]]; then
    echo "Missing $packageList" >&2
    exit 1
  fi

  local section="" line aurHelper="" sudoCommand=""
  local repositoryPackages=() aurPackages=()
  while IFS= read -r line; do
    case "$line" in
      "@pacman") section="pacman"; continue ;;
      "@aur")    section="aur"; continue ;;
      "#"*|"")    continue ;;
    esac
    if [[ "$section" == "pacman" ]]; then repositoryPackages+=("$line"); fi
    if [[ "$section" == "aur" ]]; then aurPackages+=("$line"); fi
  done < "$packageList"

  if [[ "$mode" == "dry-run" ]]; then
    echo "==> pacman: would install ${#repositoryPackages[@]} official packages"
    echo "==> AUR: would install ${#aurPackages[@]} packages"
    return 0
  fi

  if [[ $EUID -ne 0 ]]; then sudoCommand="sudo"; fi

  if [[ ${#repositoryPackages[@]} -gt 0 ]]; then
    echo "==> pacman: installing ${#repositoryPackages[@]} official packages"
    printf '%s\n' "${repositoryPackages[@]}" | $sudoCommand pacman -S --needed --noconfirm -
  fi

  if [[ ${#aurPackages[@]} -gt 0 ]]; then
    for candidate in yay paru; do
      if command -v "$candidate" >/dev/null 2>&1; then aurHelper="$candidate"; break; fi
    done
    if [[ -z "$aurHelper" ]]; then ensureAurHelper; fi
    for candidate in yay paru; do
      if command -v "$candidate" >/dev/null 2>&1; then aurHelper="$candidate"; break; fi
    done
    if [[ -n "$aurHelper" ]]; then
      echo "==> $aurHelper (AUR): installing ${#aurPackages[@]} packages"
      printf '%s\n' "${aurPackages[@]}" | "$aurHelper" -S --needed --noconfirm -
    else
      echo "==> AUR packages skipped (no yay/paru). Install manually: ${aurPackages[*]}"
    fi
  fi
}

ensureAurHelper() {
  if command -v yay >/dev/null 2>&1 || command -v paru >/dev/null 2>&1; then return 0; fi
  if [[ "$mode" == "dry-run" ]]; then
    echo "==> AUR: would install yay-bin helper"
    return 0
  fi
  if ! command -v git >/dev/null 2>&1 || ! command -v makepkg >/dev/null 2>&1; then
    echo "  AUR helper install skipped (git or makepkg missing)"
    return 0
  fi
  local temporaryDirectory
  temporaryDirectory="$(mktemp -d)"
  echo "==> installing yay-bin AUR helper"
  if git clone --depth=1 https://aur.archlinux.org/yay-bin.git "$temporaryDirectory/yay-bin" >/dev/null 2>&1 \
    && (cd "$temporaryDirectory/yay-bin" && makepkg -si --noconfirm >/dev/null 2>&1); then
    echo "==> yay installed"
  else
    echo "  yay-bin install failed; AUR packages will be skipped"
  fi
  rm -rf "$temporaryDirectory"
}

installBazeliskBinary() {
  if command -v bazelisk >/dev/null 2>&1; then return 0; fi
  if [[ "$mode" == "dry-run" ]]; then
    echo "==> bazelisk: would download latest Linux binary"
    return 0
  fi
  local binaryAsset temporaryFile sudoCommand=""
  case "$(uname -m)" in
    x86_64|amd64)  binaryAsset="bazelisk-linux-amd64" ;;
    aarch64|arm64) binaryAsset="bazelisk-linux-arm64" ;;
    *) echo "  bazelisk: unsupported architecture $(uname -m), skipping"; return 0 ;;
  esac
  temporaryFile="$(mktemp)"
  trap 'rm -f "$temporaryFile"' RETURN
  if command -v curl >/dev/null 2>&1; then
    if ! curl -fsSL "https://github.com/bazelbuild/bazelisk/releases/latest/download/$binaryAsset" -o "$temporaryFile"; then
      echo "  bazelisk: download failed, skipping"; return 0
    fi
  elif command -v wget >/dev/null 2>&1; then
    if ! wget -qO "$temporaryFile" "https://github.com/bazelbuild/bazelisk/releases/latest/download/$binaryAsset"; then
      echo "  bazelisk: download failed, skipping"; return 0
    fi
  else
    echo "  bazelisk: curl and wget not found, skipping"; return 0
  fi
  chmod +x "$temporaryFile"
  if [[ $EUID -ne 0 ]]; then sudoCommand="sudo"; fi
  if $sudoCommand install -m 755 "$temporaryFile" /usr/local/bin/bazelisk 2>/dev/null; then
    echo "==> bazelisk installed to /usr/local/bin"
  else
    echo "  bazelisk: install to /usr/local/bin failed, skipping"
  fi
}

installPrettierWithNpm() {
  if command -v prettier >/dev/null 2>&1; then return 0; fi
  if [[ "$mode" == "dry-run" ]]; then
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

installMiseBinary() {
  if command -v mise >/dev/null 2>&1 || [[ -x "$HOME/.local/bin/mise" ]]; then return 0; fi
  if [[ "$mode" == "dry-run" ]]; then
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

installMiseTools() {
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
  if [[ "$mode" == "dry-run" ]]; then
    echo "==> would run mise install (node + prettier)"
    return 0
  fi
  local miseExecutable=""
  miseExecutable="$(command -v mise 2>/dev/null || true)"
  if [[ -z "$miseExecutable" && -x "$HOME/.local/bin/mise" ]]; then miseExecutable="$HOME/.local/bin/mise"; fi
  if [[ -z "$miseExecutable" ]]; then
    echo "  mise not found, skipping toolchain install"
    return 0
  fi
  local miseConfigPath="$repositoryDirectory/shell/mise/config.toml"
  if [[ -f "$HOME/.config/mise/config.toml" || ! -f "$miseConfigPath" ]]; then
    if "$miseExecutable" install >/dev/null 2>&1; then echo "==> mise tools installed"; else echo "  mise install failed"; fi
  else
    if MISE_CONFIG_FILE="$miseConfigPath" "$miseExecutable" install >/dev/null 2>&1; then echo "==> mise tools installed"; else echo "  mise install failed"; fi
  fi
}

ensureZshShell() {
  local zshExecutable sudoCommand=""
  zshExecutable="$(command -v zsh 2>/dev/null || true)"
  [[ -n "$zshExecutable" ]] || return 0
  if [[ "$mode" == "dry-run" ]]; then
    echo "==> would set login shell to zsh ($zshExecutable)"
    return 0
  fi
  if [[ "${SHELL:-}" == */zsh ]]; then return 0; fi
  if [[ $EUID -ne 0 ]]; then sudoCommand="sudo"; fi
  if [[ -r /etc/shells ]] && ! grep -qx "$zshExecutable" /etc/shells; then
    printf '%s\n' "$zshExecutable" | $sudoCommand tee -a /etc/shells >/dev/null 2>&1 || true
  fi
  if command -v chsh >/dev/null 2>&1; then
    if $sudoCommand chsh -s "$zshExecutable" "$USER" >/dev/null 2>&1; then
      echo "==> login shell set to $zshExecutable"
    else
      echo "  could not change login shell; run: chsh -s $zshExecutable"
    fi
  fi
}

syncNeovimPlugins() {
  if [[ "$mode" == "dry-run" ]]; then
    echo "==> would sync Neovim LazyVim plugins"
    return 0
  fi
  if [[ -f "$HOME/.config/nvim/init.lua" ]] && command -v nvim >/dev/null 2>&1; then
    echo "==> syncing Neovim plugins (first run may take a minute)"
    nvim --headless "+Lazy! sync" +qa >/dev/null 2>&1 || true
  fi
}

enableService() {
  local serviceName="$1" sudoCommand=""
  if [[ $EUID -ne 0 ]]; then sudoCommand="sudo"; fi
  if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
    if systemctl list-unit-files --type=service 2>/dev/null | grep -q "^${serviceName}\.service"; then
      $sudoCommand systemctl enable --now "$serviceName" >/dev/null 2>&1 || echo "  $serviceName service not started"
    fi
  elif command -v service >/dev/null 2>&1; then
    $sudoCommand service "$serviceName" start >/dev/null 2>&1 || true
  fi
}

setupLinuxRuntime() {
  local sudoCommand=""
  if [[ $EUID -ne 0 ]]; then sudoCommand="sudo"; fi

  if command -v docker >/dev/null 2>&1; then
    enableService docker
    if command -v usermod >/dev/null 2>&1; then
      if ! id -nG "$USER" 2>/dev/null | tr ' ' '\n' | grep -qx docker; then
        $sudoCommand groupadd -f docker >/dev/null 2>&1 || true
        $sudoCommand usermod -aG docker "$USER" >/dev/null 2>&1 || true
        echo "==> added $USER to docker group (active in new shells)"
      fi
    fi
  fi

  if command -v mariadbd >/dev/null 2>&1 || command -v mysqld >/dev/null 2>&1; then
    if ! $sudoCommand test -d /var/lib/mysql/mysql 2>/dev/null; then
      if command -v mariadb-install-db >/dev/null 2>&1; then
        $sudoCommand mariadb-install-db --user=mysql --datadir=/var/lib/mysql >/dev/null 2>&1 || true
      fi
    fi
    enableService mariadb
    enableService mysql
  fi

  if command -v psql >/dev/null 2>&1 || command -v postgres >/dev/null 2>&1; then
    if [[ -d /var/lib/postgres || -d /var/lib/pgsql ]]; then
      local postgresDataDirectory="/var/lib/postgres/data"
      if [[ ! -d /var/lib/postgres && -d /var/lib/pgsql ]]; then postgresDataDirectory="/var/lib/pgsql/data"; fi
      if ! $sudoCommand test -f "$postgresDataDirectory/PG_VERSION" 2>/dev/null; then
        if command -v postgresql-setup >/dev/null 2>&1; then
          $sudoCommand postgresql-setup --initdb >/dev/null 2>&1 || true
        elif command -v initdb >/dev/null 2>&1; then
          $sudoCommand install -d -o postgres -g postgres "$postgresDataDirectory" >/dev/null 2>&1 || true
          $sudoCommand -u postgres initdb -D "$postgresDataDirectory" >/dev/null 2>&1 || true
        fi
      fi
    fi
    enableService postgresql
  fi

  if command -v mongod >/dev/null 2>&1; then
    enableService mongodb
    enableService mongod
  fi
}

setupMacOSRuntime() {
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

findDesktopEntry() {
  local desktopFileId applicationDirectory
  for desktopFileId in "$@"; do
    for applicationDirectory in \
      /usr/share/applications \
      /usr/local/share/applications \
      "$HOME/.local/share/applications"; do
      if [[ -e "$applicationDirectory/$desktopFileId" ]]; then
        printf '%s\n' "$desktopFileId"
        return 0
      fi
    done
  done
  return 1
}

setupDefaultApps() {
  local browserId="" terminalId="" editorId="" fileManagerId="" mediaPlayerId=""
  if [[ "$(uname -s)" == "Darwin" ]]; then
    echo "==> default apps: shell exports BROWSER/EDITOR/TERMINAL; set GUI defaults in System Settings"
    return 0
  fi

  if command -v xdg-mime >/dev/null 2>&1 || command -v xdg-settings >/dev/null 2>&1; then
    browserId="$(findDesktopEntry com.google.Chrome.desktop google-chrome.desktop || true)"
    terminalId="$(findDesktopEntry com.mitchellh.ghostty.desktop ghostty.desktop xdg-terminal-exec.desktop || true)"
    editorId="$(findDesktopEntry com.microsoft.VSCode.desktop code.desktop sublime_text.desktop dev.zed.Zed.desktop || true)"
    fileManagerId="$(findDesktopEntry folio.desktop org.gnome.Nautilus.desktop org.gnome.nautilus.desktop thunar.desktop org.kde.dolphin.desktop || true)"
    mediaPlayerId="$(findDesktopEntry mpv.desktop vlc.desktop org.gnome.Totem.desktop || true)"
  fi

  if { [[ -z "$browserId" && -z "$terminalId" && -z "$editorId" && -z "$fileManagerId" && -z "$mediaPlayerId" ]]; } \
    || ! command -v xdg-mime >/dev/null 2>&1; then
    echo "  xdg-utils not available; skipped default application handlers"
    return 0
  fi

  if command -v omarchy >/dev/null 2>&1; then
    if [[ -n "$browserId" ]] && command -v google-chrome >/dev/null 2>&1; then
      omarchy default browser chrome >/dev/null 2>&1 || true
    fi
    if [[ -n "$terminalId" ]] && command -v ghostty >/dev/null 2>&1; then
      omarchy default terminal ghostty >/dev/null 2>&1 || true
    fi
    local currentEditor=""
    currentEditor="$(omarchy default editor 2>/dev/null | tail -n 1 || true)"
    if [[ -n "$editorId" ]] && command -v code >/dev/null 2>&1 \
      && { [[ -z "$currentEditor" ]] || [[ "$currentEditor" == "plain" ]]; }; then
      omarchy default editor code >/dev/null 2>&1 || true
    fi
  fi

  if [[ -n "$browserId" ]]; then
    if command -v xdg-settings >/dev/null 2>&1; then
      xdg-settings set default-web-browser "$browserId" >/dev/null 2>&1 || true
    fi
    xdg-mime default "$browserId" x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml >/dev/null 2>&1 || true
    echo "==> default browser: $browserId"
  fi
  if [[ -n "$terminalId" ]]; then
    xdg-mime default "$terminalId" x-scheme-handler/terminal >/dev/null 2>&1 || true
    echo "==> default terminal: $terminalId"
  fi
  if [[ -n "$editorId" ]]; then
    xdg-mime default "$editorId" text/plain text/markdown application/json >/dev/null 2>&1 || true
    echo "==> default editor: $editorId"
  fi
  if [[ -n "$fileManagerId" ]]; then
    xdg-mime default "$fileManagerId" inode/directory >/dev/null 2>&1 || true
    echo "==> default file manager: $fileManagerId"
  fi
  if [[ -n "$mediaPlayerId" ]]; then
    xdg-mime default "$mediaPlayerId" video/mp4 video/webm video/x-matroska audio/mpeg audio/flac audio/ogg >/dev/null 2>&1 || true
    echo "==> default media player: $mediaPlayerId"
  fi
}

printSummary() {
  local packageManager="unknown"
  if [[ "$(uname -s)" == "Darwin" ]]; then
    packageManager="Homebrew (packages/Brewfile)"
  elif command -v pacman >/dev/null 2>&1; then
    packageManager="pacman + yay/paru (packages/linux.txt)"
  elif command -v dnf >/dev/null 2>&1 || command -v dnf5 >/dev/null 2>&1; then
    packageManager="dnf (coreTools + bazelisk/prettier fallbacks)"
  elif command -v apt-get >/dev/null 2>&1; then
    packageManager="apt (coreTools + bazelisk/prettier fallbacks)"
  fi
  echo
  echo "==> Summary"
  echo "  Package manager: $packageManager"
  echo "  Default apps: browser=Google Chrome, terminal=Ghostty, editor=VS Code/Sublime/Zed"
  echo "  Shell defaults: BROWSER=google-chrome, EDITOR=nvim, VISUAL=nvim, TERMINAL=ghostty/xdg-terminal-exec"
  echo "  Config apps covered: nvim, vim, VS Code, Sublime Text, Zed, Ghostty, tmux, lazygit, gh,"
  echo "    starship, mise, prettier, npm, pip, clang-format, clang-tidy, gradle, maven, docker, MariaDB, PostgreSQL"
  if [[ "$mode" == "dry-run" ]]; then
    echo "  Dry-run: no changes were made"
  else
    echo "  Configs are linked by install.sh only when their app command is present"
  fi
}

setupMachine() {
  if [[ "$mode" == "dry-run" ]]; then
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
    setupMacOSRuntime
  else
    setupLinuxRuntime
  fi
  ensureZshShell
  installMiseBinary
  installMiseTools
  syncNeovimPlugins
  setupDefaultApps
}

installMappedPackages() {
  local packageManager="$1" sudoCommand=""
  if [[ $EUID -ne 0 ]]; then sudoCommand="sudo"; fi

  local toolEntry toolName fedoraPackage debianPackage packageName
  local packagesToInstall=()
  for toolEntry in "${coreTools[@]}"; do
    IFS='|' read -r toolName _ fedoraPackage debianPackage <<< "$toolEntry"
    if [[ "$packageManager" == "dnf" ]]; then packageName="$fedoraPackage"; else packageName="$debianPackage"; fi
    [[ -z "$packageName" ]] && continue
    if [[ "$mode" != "dry-run" && "$packageManager" == "apt" ]] && ! apt-cache show "$packageName" >/dev/null 2>&1; then
      echo "  skip $toolName ($packageName not in apt repositories)"
      continue
    fi
    packagesToInstall+=("$packageName")
  done

  if [[ ${#packagesToInstall[@]} -eq 0 ]]; then
    echo "No packages to install."
    return 0
  fi

  if [[ "$mode" == "dry-run" ]]; then
    echo "==> $packageManager: would install ${#packagesToInstall[@]} core tools: ${packagesToInstall[*]}"
    return 0
  fi

  if [[ "$packageManager" == "dnf" ]]; then
    echo "==> dnf: installing core tools (${#packagesToInstall[@]})"
    $sudoCommand dnf install -y --skip-broken "${packagesToInstall[@]}"
  else
    echo "==> apt: installing core tools (${#packagesToInstall[@]})"
    $sudoCommand apt-get update
    $sudoCommand env DEBIAN_FRONTEND=noninteractive apt-get install -y "${packagesToInstall[@]}"
  fi
}

if [[ "$mode" == "sync" ]]; then
  syncNeovimPlugins
  exit 0
fi

if [[ "$mode" == "defaults" ]]; then
  setupDefaultApps
  exit 0
fi

if [[ "$(uname -s)" == "Darwin" ]]; then
  installMacOSPackages
  if [[ "$mode" != "dump" ]]; then
    setupMachine
    printSummary
  fi
  exit 0
fi

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    echo "Windows detected. Use the PowerShell bootstrap from README or install from packages/windows/winget.json:" >&2
    echo "  winget import --import-file packages/windows/winget.json --accept-package-agreements --accept-source-agreements" >&2
    exit 0
    ;;
esac

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "Unsupported OS: $(uname -s). See packages/Brewfile, packages/linux.txt, or packages/windows/winget.json." >&2
  exit 1
fi

distribution="unknown"
if [[ -r /etc/os-release ]]; then
  distribution="$(. /etc/os-release; printf '%s' "${ID:-unknown}")"
fi
if [[ -n "${WSL_DISTRO_NAME:-}" ]] || grep -qi microsoft /proc/version 2>/dev/null; then
  echo "==> Linux detected: $distribution (WSL: ${WSL_DISTRO_NAME:-unknown})"
else
  echo "==> Linux detected: $distribution"
fi

if command -v pacman >/dev/null 2>&1; then
  if [[ "$mode" == "dump" ]]; then archDump; else archInstall; fi
elif command -v dnf >/dev/null 2>&1 || command -v dnf5 >/dev/null 2>&1; then
  [[ "$mode" == "dump" ]] && { echo "dump is only supported for Homebrew and Arch." >&2; exit 0; }
  installMappedPackages dnf
  installBazeliskBinary
  installPrettierWithNpm
elif command -v apt-get >/dev/null 2>&1; then
  [[ "$mode" == "dump" ]] && { echo "dump is only supported for Homebrew and Arch." >&2; exit 0; }
  installMappedPackages apt
  installBazeliskBinary
  installPrettierWithNpm
else
  echo "No supported package manager found (pacman/dnf/apt)." >&2
  echo "Use packages/Brewfile or packages/linux.txt manually." >&2
  exit 1
fi

if [[ "$mode" != "dump" ]]; then
  setupMachine
  printSummary
fi
