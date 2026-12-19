#!/usr/bin/env bash
# Install (or dump) packages for this machine. One script for:
#   macOS (Homebrew) · Arch/Omarchy (pacman + yay/paru) · Fedora (dnf)
#   Debian/Ubuntu/Mint and WSL (apt)
#
#   ./packages.sh            install packages
#   ./packages.sh --dry-run  show what would be installed (no changes)
#   ./packages.sh --dump     refresh packages/Brewfile (macOS) or packages/linux.txt (Arch)
#   ./packages.sh --help

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

MODE="install"
case "${1:-}" in
  --dump|--update) MODE="dump" ;;
  --dry-run)       MODE="dry-run" ;;
  -h|--help)
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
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
  "tmux|tmux|tmux|tmux"
  "starship|starship|starship|"
  "zoxide|zoxide|zoxide|zoxide"
  "fzf|fzf|fzf|fzf"
  "ripgrep|ripgrep|ripgrep|ripgrep"
  "fd|fd|fd-find|fd-find"
  "bat|bat|bat|bat"
  "eza|eza|eza|eza"
  "jq|jq|jq|jq"
  "lazygit|lazygit|lazygit|"
  "mise|mise-bin|mise|"
  "node|nodejs|nodejs|nodejs"
  "npm|npm|npm|npm"
  "python|python|python3|python3"
  "go|go|golang|golang-go"
  "rustup|rustup|rustup|rustup"
  "tree-sitter|tree-sitter-cli|tree-sitter-cli|tree-sitter-cli"
  "zsh|zsh|zsh|zsh"
  "wget|wget|wget|wget"
  "prettier|prettier|prettier|prettier"
  "cmake|cmake|cmake|cmake"
  "make|make|make|make"
  "gcc|gcc|gcc|gcc"
  "g++|gcc|gcc-c++|g++"
  "clang|clang|clang|clang"
  "bison|bison|bison|bison"
  "boost|boost|boost-devel|libboost-all-dev"
  "bazelisk|bazelisk||"
  "gdbm|gdbm|gdbm-devel|libgdbm-dev"
  "libffi|libffi|libffi-devel|libffi-dev"
  "libyaml|libyaml|libyaml-devel|libyaml-dev"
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
  bison
  gdbm
  gnupg
  gnutls
  libffi
  nodejs
  npm
  python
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
    if [[ -n "$helper" ]]; then
      echo "==> $helper (AUR): installing ${#aur_pkgs[@]} packages"
      printf '%s\n' "${aur_pkgs[@]}" | "$helper" -S --needed --noconfirm -
    else
      echo "==> AUR packages skipped (no yay/paru). Install manually: ${aur_pkgs[*]}"
    fi
  fi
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

start_services() {
  if [[ "$MODE" == "dry-run" ]]; then
    echo "==> would enable/start docker service where available"
    return 0
  fi
  local sudo_cmd=""
  if [[ $EUID -ne 0 ]]; then sudo_cmd="sudo"; fi
  if command -v docker >/dev/null 2>&1; then
    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
      $sudo_cmd systemctl enable --now docker 2>/dev/null || echo "  docker service not started; enable it manually"
    elif command -v service >/dev/null 2>&1; then
      $sudo_cmd service docker start 2>/dev/null || true
    fi
  fi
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
    $sudo_cmd apt-get install -y "${pkgs[@]}"
  fi
}

# --- Main -------------------------------------------------------------------

if [[ "$(uname -s)" == "Darwin" ]]; then
  macos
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
  start_services
fi
