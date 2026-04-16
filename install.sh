#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── helpers ──────────────────────────────────────────────────────────────────
info()  { echo "[dotfiles] $*"; }
need()  { command -v "$1" &>/dev/null || { echo "required: $1 not found"; exit 1; }; }

arch() {
  case "$(uname -m)" in
    x86_64)  echo "x86_64" ;;
    aarch64) echo "arm64"  ;;
    arm64)   echo "arm64"  ;;
    *)       echo "unsupported arch: $(uname -m)" >&2; exit 1 ;;
  esac
}

deb_arch() {
  case "$(uname -m)" in
    x86_64)  echo "amd64" ;;
    aarch64) echo "arm64" ;;
    arm64)   echo "arm64" ;;
  esac
}

gh_latest() {
  # $1 = owner/repo, returns version without leading 'v'
  curl -fsSL "https://api.github.com/repos/$1/releases/latest" \
    | grep '"tag_name"' | head -1 | cut -d'"' -f4 | sed 's/^v//'
}

# ── lazygit ──────────────────────────────────────────────────────────────────
install_lazygit() {
  if command -v lazygit &>/dev/null; then
    info "lazygit already installed ($(lazygit --version | head -1))"
    return
  fi
  info "installing lazygit..."
  local ver
  ver=$(gh_latest "jesseduffield/lazygit")
  local a
  a=$(arch)
  curl -fsSL \
    "https://github.com/jesseduffield/lazygit/releases/download/v${ver}/lazygit_${ver}_linux_${a}.tar.gz" \
    -o /tmp/lazygit.tar.gz
  tar -xzf /tmp/lazygit.tar.gz -C /tmp lazygit
  sudo mv /tmp/lazygit /usr/local/bin/lazygit
  rm -f /tmp/lazygit.tar.gz
  info "lazygit ${ver} installed"
}

# ── delta ─────────────────────────────────────────────────────────────────────
install_delta() {
  if command -v delta &>/dev/null; then
    info "delta already installed ($(delta --version))"
    return
  fi
  info "installing delta..."
  local ver
  ver=$(gh_latest "dandavison/delta")
  local a
  a=$(deb_arch)
  curl -fsSL \
    "https://github.com/dandavison/delta/releases/download/${ver}/git-delta_${ver}_${a}.deb" \
    -o /tmp/git-delta.deb
  sudo dpkg -i /tmp/git-delta.deb
  rm -f /tmp/git-delta.deb
  info "delta ${ver} installed"
}

# ── kiro-cli ──────────────────────────────────────────────────────────────────
install_kiro() {
  if command -v kiro &>/dev/null; then
    info "kiro-cli already installed"
    return
  fi
  info "installing kiro-cli..."
  local a
  a=$(uname -m)  # x86_64 or aarch64
  curl -fsSL \
    "https://desktop-release.q.us-east-1.amazonaws.com/latest/kirocli-${a}-linux.zip" \
    -o /tmp/kirocli.zip
  unzip -q /tmp/kirocli.zip -d /tmp/kirocli-extract
  # installer puts binary in ~/.local/bin
  bash /tmp/kirocli-extract/install.sh
  rm -rf /tmp/kirocli.zip /tmp/kirocli-extract
  info "kiro-cli installed"
}

# ── symlinks ──────────────────────────────────────────────────────────────────
link() {
  local src="$DOTFILES_DIR/$1"
  local dst="$HOME/$1"
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then
    info "backup existing $dst -> ${dst}.bak"
    mv "$dst" "${dst}.bak"
  fi
  ln -sf "$src" "$dst"
  info "linked $1"
}

symlink_configs() {
  link ".config/lazygit/config.yml"
}

# ── main ──────────────────────────────────────────────────────────────────────
need curl
need sudo

install_lazygit
install_delta
install_kiro
symlink_configs

info "dotfiles setup complete"
