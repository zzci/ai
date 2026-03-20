#!/usr/bin/env bash
# Update agent-browser and lightpanda to latest versions
# Usage: ./update-browser-tools.sh [--dry-run]
set -euo pipefail

INSTALL_DIR="$(cd "$(dirname "$0")" && pwd)"
DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

# --- Colors ---
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# --- Detect platform ---
OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH="$(uname -m)"

case "$ARCH" in
  x86_64)  ARCH_NORMALIZED="x64" ;;
  aarch64|arm64) ARCH_NORMALIZED="arm64" ;;
  *) error "Unsupported architecture: $ARCH"; exit 1 ;;
esac

# --- Helper: compare versions ---
get_local_version() {
  local bin="$1"
  [[ -x "$bin" ]] || { echo "none"; return; }
  "$bin" --version 2>/dev/null | grep -oP '[\d]+\.[\d]+\.[\d]+' | head -1 || \
  "$bin" version 2>/dev/null | head -1 || \
  echo "unknown"
}

# --- Update agent-browser ---
update_agent_browser() {
  local repo="vercel-labs/agent-browser"
  local bin="$INSTALL_DIR/agent-browser"

  info "Checking agent-browser..."
  local latest
  latest="$(gh release view --repo "$repo" --json tagName --jq '.tagName')"
  local latest_ver="${latest#v}"

  local current_ver
  current_ver="$(get_local_version "$bin")"

  info "  Current: $current_ver"
  info "  Latest:  $latest_ver"

  if [[ "$current_ver" == "$latest_ver" ]]; then
    info "  Already up to date."
    return 0
  fi

  # Determine asset name
  local asset="agent-browser-${OS}-${ARCH_NORMALIZED}"
  # Check for musl (Alpine/container without glibc)
  if [[ "$OS" == "linux" ]] && ! ldd --version 2>&1 | grep -qi glibc; then
    local musl_asset="agent-browser-${OS}-musl-${ARCH_NORMALIZED}"
    # Prefer musl if available
    if gh release view "$latest" --repo "$repo" --json assets --jq '.assets[].name' | grep -qx "$musl_asset"; then
      asset="$musl_asset"
    fi
  fi

  info "  Downloading $asset ($latest)..."
  if $DRY_RUN; then
    warn "  [dry-run] Would download $asset -> $bin"
    return 0
  fi

  local tmp
  tmp="$(mktemp)"
  gh release download "$latest" --repo "$repo" --pattern "$asset" --output "$tmp" --clobber
  chmod +x "$tmp"
  mv -f "$tmp" "$bin"
  info "  Updated to $latest_ver"
}

# --- Update lightpanda ---
update_lightpanda() {
  local repo="lightpanda-io/browser"
  local bin="$INSTALL_DIR/lightpanda"

  info "Checking lightpanda..."
  # lightpanda has no "Latest" release flag, so grab the newest by list order
  local latest
  latest="$(gh release list --repo "$repo" --limit 1 --json tagName --jq '.[0].tagName')"
  local latest_ver="${latest#v}"

  local current_ver="unknown"
  if [[ -x "$bin" ]]; then
    current_ver="$("$bin" version 2>/dev/null | head -1 || echo "unknown")"
  fi

  info "  Current: $current_ver"
  info "  Latest:  $latest_ver ($latest)"

  local marker="$INSTALL_DIR/.lightpanda-version"
  if [[ -f "$marker" ]] && [[ "$(cat "$marker")" == "$latest" ]]; then
    info "  Already up to date."
    return 0
  fi

  # Determine asset name
  local lp_arch
  case "$ARCH" in
    x86_64)        lp_arch="x86_64" ;;
    aarch64|arm64) lp_arch="aarch64" ;;
  esac
  local asset="lightpanda-${lp_arch}-${OS}"

  info "  Downloading $asset ($latest)..."
  if $DRY_RUN; then
    warn "  [dry-run] Would download $asset -> $bin"
    return 0
  fi

  local tmp
  tmp="$(mktemp)"
  gh release download "$latest" --repo "$repo" --pattern "$asset" --output "$tmp" --clobber
  chmod +x "$tmp"
  mv -f "$tmp" "$bin"
  echo "$latest" > "$marker"
  info "  Updated to $latest_ver"
}

# --- Main ---
info "Install directory: $INSTALL_DIR"
echo

update_agent_browser
echo
update_lightpanda

echo
info "Done."
