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
)

# --- macOS ------------------------------------------------------------------

macos() {
  if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew not found. Install it first: https://brew.sh" >&2
    exit 1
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

arch_dump() {
  local foreign
  foreign="$(mktemp)"
  trap "rm -f '$foreign'" EXIT
  pacman -Qqm | sort > "$foreign"
  {
    echo "# Linux packages for Arch/Omarchy: official repos (pacman) + AUR (yay/paru)."
    echo "# Regenerate: ./packages.sh --dump"
    echo "# Install:    ./packages.sh"
    echo
    echo "# --- pacman ---"
    comm -23 <(pacman -Qqe | sort) "$foreign"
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
    printf '%s\n' "${repo_pkgs[@]}" | $sudo_cmd pacman -S --needed -
  fi

  if [[ ${#aur_pkgs[@]} -gt 0 ]]; then
    for h in yay paru; do
      if command -v "$h" >/dev/null 2>&1; then helper="$h"; break; fi
    done
    if [[ -n "$helper" ]]; then
      echo "==> $helper (AUR): installing ${#aur_pkgs[@]} packages"
      printf '%s\n' "${aur_pkgs[@]}" | "$helper" -S --needed -
    else
      echo "==> AUR packages skipped (no yay/paru). Install manually: ${aur_pkgs[*]}"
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
elif command -v apt-get >/dev/null 2>&1; then
  [[ "$MODE" == "dump" ]] && { echo "dump is only supported for Homebrew and Arch." >&2; exit 0; }
  mapped_install apt
else
  echo "No supported package manager found (pacman/dnf/apt)." >&2
  echo "Use packages/Brewfile or packages/linux.txt manually." >&2
  exit 1
fi
