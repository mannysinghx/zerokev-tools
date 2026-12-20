#!/bin/sh
# ZeroKEV ZeroShield v2.0.0 installer for Linux and macOS.
#
#   curl -fsSL https://zerokev.com/zeroshield/install.sh | sh
#
# Installs pre-compiled static `zeroshield` and `zeroshield-sensor` binaries
# (Linux x86_64/arm64 static musl, macOS arm64/x86_64) in ~2 seconds with no
# Go or Rust compiler required, verifying SHA-256 checksums against
# https://zerokev.com/zeroshield/SHA256SUMS.txt BEFORE extracting anything.
# Set ZEROSHIELD_FROM_SOURCE=1 to download and compile from the Apache-2.0
# source bundle instead.
#
# This script never runs sudo and never uses eval. Everything executes inside
# main(), invoked on the final line, so a truncated download never runs.

set -eu

ZEROSHIELD_VERSION="2.0.0"
ZEROSHIELD_PAGE="https://zerokev.com/platform/zeroshield"
ZEROSHIELD_BASE="https://zerokev.com/zeroshield"
ZEROSHIELD_BIN_BASE="https://zerokev.com/download/zeroshield"
ZEROSHIELD_SOURCE_TARBALL="zeroshield-v2.0.0.tar.gz"

TMP_DIR=""
BOLD=""
DIM=""
RED=""
GREEN=""
RESET=""

setup_colour() {
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != "dumb" ]; then
    BOLD=$(printf '\033[1m')
    DIM=$(printf '\033[2m')
    RED=$(printf '\033[31m')
    GREEN=$(printf '\033[32m')
    RESET=$(printf '\033[0m')
  fi
}

say() {
  printf '%s\n' "$*"
}

step() {
  printf '%s%s%s\n' "$DIM" "$*" "$RESET"
}

fail() {
  printf '%sError:%s %s\n' "$RED" "$RESET" "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
}

detect_os() {
  os_name=$(uname -s 2>/dev/null || echo unknown)
  case "$os_name" in
    Darwin) echo darwin ;;
    Linux) echo linux ;;
    *)
      fail "this installer supports Linux and macOS (found: $os_name). See $ZEROSHIELD_PAGE"
      ;;
  esac
}

detect_arch() {
  machine=$(uname -m 2>/dev/null || echo unknown)
  case "$machine" in
    x86_64 | amd64) arch=amd64 ;;
    arm64 | aarch64) arch=arm64 ;;
    *)
      fail "unsupported processor ($machine). ZeroShield supports x86_64 and arm64; see $ZEROSHIELD_PAGE"
      ;;
  esac
  if [ "$1" = darwin ] && [ "$arch" = amd64 ]; then
    if [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = 1 ]; then
      arch=arm64
    fi
  fi
  echo "$arch"
}

try_download() {
  case "$1" in
    https://*) ;;
    *) fail "refusing to download over a non-https address: $1" ;;
  esac
  if command -v curl >/dev/null 2>&1; then
    curl --proto '=https' --proto-redir '=https' --tlsv1.2 -fsSL --retry 2 -o "$2" "$1" 2>/dev/null
  elif command -v wget >/dev/null 2>&1; then
    if wget --help 2>&1 | grep -q -- '--https-only'; then
      wget -q --https-only -O "$2" "$1" 2>/dev/null
    else
      wget -q -O "$2" "$1" 2>/dev/null
    fi
  else
    fail "neither curl nor wget was found. Install one of them, or download from $ZEROSHIELD_PAGE"
  fi
}

download() {
  try_download "$1" "$2" || fail "download failed: $1"
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    return 1
  fi
}

lookup_checksum() {
  awk -v name="$1" '{ f = $2; sub(/^\*/, "", f); if (f == name) { print $1; exit } }' "$2" |
    tr 'ABCDEF' 'abcdef'
}

choose_install_dir() {
  if [ -n "${ZEROSHIELD_INSTALL_DIR:-}" ]; then
    mkdir -p "$ZEROSHIELD_INSTALL_DIR" 2>/dev/null ||
      fail "cannot create ZEROSHIELD_INSTALL_DIR ($ZEROSHIELD_INSTALL_DIR)."
    [ -w "$ZEROSHIELD_INSTALL_DIR" ] ||
      fail "cannot write to ZEROSHIELD_INSTALL_DIR ($ZEROSHIELD_INSTALL_DIR)."
    echo "$ZEROSHIELD_INSTALL_DIR"
  elif [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then
    echo /usr/local/bin
  else
    [ -n "${HOME:-}" ] ||
      fail "HOME is not set and /usr/local/bin is not writable. Set ZEROSHIELD_INSTALL_DIR."
    mkdir -p "$HOME/.local/bin" ||
      fail "cannot create $HOME/.local/bin. Set ZEROSHIELD_INSTALL_DIR."
    echo "$HOME/.local/bin"
  fi
}

choose_home_dir() {
  if [ -n "${ZEROSHIELD_HOME:-}" ]; then
    mkdir -p "$ZEROSHIELD_HOME" 2>/dev/null ||
      fail "cannot create ZEROSHIELD_HOME ($ZEROSHIELD_HOME)."
    echo "$ZEROSHIELD_HOME"
  else
    [ -n "${HOME:-}" ] ||
      fail "HOME is not set. Set ZEROSHIELD_HOME to a writable directory."
    mkdir -p "$HOME/.local/share/zeroshield" ||
      fail "cannot create $HOME/.local/share/zeroshield."
    echo "$HOME/.local/share/zeroshield"
  fi
}

main() {
  setup_colour
  trap cleanup EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  os=$(detect_os)
  arch=$(detect_arch "$os")

  say "${BOLD}ZeroKEV ZeroShield v${ZEROSHIELD_VERSION} installer${RESET}"
  step "Platform: $os-$arch (Apache-2.0, zero third-party runtime dependencies)"

  TMP_DIR=$(mktemp -d 2>/dev/null || mktemp -d -t zeroshield)
  [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ] || fail "could not create a temporary folder."

  install_dir=$(choose_install_dir)
  home_dir=$(choose_home_dir)

  step "Downloading SHA256SUMS.txt"
  download "$ZEROSHIELD_BASE/SHA256SUMS.txt" "$TMP_DIR/SHA256SUMS.txt"

  bin_tarball="zeroshield-v${ZEROSHIELD_VERSION}-${os}-${arch}.tar.gz"
  bin_expected=$(lookup_checksum "$bin_tarball" "$TMP_DIR/SHA256SUMS.txt")

  selected_tarball=""
  expected=""

  if [ "${ZEROSHIELD_FROM_SOURCE:-0}" != "1" ] && [ "${#bin_expected}" -eq 64 ]; then
    step "Downloading pre-compiled static bundle $bin_tarball"
    if try_download "$ZEROSHIELD_BIN_BASE/$bin_tarball" "$TMP_DIR/$bin_tarball" && [ -s "$TMP_DIR/$bin_tarball" ]; then
      selected_tarball="$bin_tarball"
      expected="$bin_expected"
    else
      step "Pre-compiled mirror busy; falling back to verified source bundle"
    fi
  fi

  if [ -z "$selected_tarball" ]; then
    selected_tarball="$ZEROSHIELD_SOURCE_TARBALL"
    expected=$(lookup_checksum "$selected_tarball" "$TMP_DIR/SHA256SUMS.txt")
    step "Downloading $selected_tarball"
    download "$ZEROSHIELD_BASE/$selected_tarball" "$TMP_DIR/$selected_tarball"
  fi

  case "$expected" in
    "" | *[!0-9a-f]*)
      fail "SHA256SUMS.txt has no valid entry for $selected_tarball. Nothing was installed."
      ;;
    *) ;;
  esac
  [ "${#expected}" -eq 64 ] || fail "the checksum entry for $selected_tarball is malformed. Nothing was installed."
  [ -s "$TMP_DIR/$selected_tarball" ] || fail "the download was empty. Nothing was installed."

  step "Verifying SHA-256"
  actual=$(sha256_of "$TMP_DIR/$selected_tarball") ||
    fail "no SHA-256 tool found (need sha256sum or shasum), so the download cannot be verified. Nothing was installed."
  actual=$(printf '%s' "$actual" | tr 'ABCDEF' 'abcdef')
  [ -n "$actual" ] || fail "could not compute SHA-256 of download. Nothing was installed."
  if [ "$actual" != "$expected" ]; then
    printf '%sError:%s checksum mismatch for %s. Nothing was installed.\n' "$RED" "$RESET" "$selected_tarball" >&2
    printf '  expected %s\n  got      %s\n' "$expected" "$actual" >&2
    exit 1
  fi

  step "Extracting verified ZeroShield bundle to $home_dir"
  rm -rf "$home_dir/zeroshield"
  mkdir -p "$home_dir"
  tar -xzf "$TMP_DIR/$selected_tarball" -C "$home_dir"

  src_root="$home_dir/zeroshield"
  [ -d "$src_root" ] || fail "extracted archive did not contain zeroshield/."

  built_any=0
  if [ -f "$src_root/bin/zeroshield" ] && [ -f "$src_root/bin/zeroshield-sensor" ]; then
    step "Installing static pre-compiled binaries to $install_dir"
    cp "$src_root/bin/zeroshield" "$install_dir/zeroshield"
    cp "$src_root/bin/zeroshield-sensor" "$install_dir/zeroshield-sensor"
    chmod 755 "$install_dir/zeroshield" "$install_dir/zeroshield-sensor"
    built_any=1
  else
    [ -d "$src_root/control" ] || fail "extracted archive did not contain zeroshield/control."
    if command -v go >/dev/null 2>&1; then
      step "Building zeroshield control plane (pure Go stdlib)"
      (cd "$src_root/control" && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o "$TMP_DIR/zeroshield" ./cmd/zeroshield)
      cp "$TMP_DIR/zeroshield" "$install_dir/zeroshield"
      chmod 755 "$install_dir/zeroshield"
      built_any=1
    fi
    if command -v cargo >/dev/null 2>&1; then
      step "Building zeroshield-sensor (pure Rust stdlib)"
      (cd "$src_root/sensor" && cargo build --release --quiet)
      cp "$src_root/sensor/target/release/zeroshield-sensor" "$install_dir/zeroshield-sensor"
      chmod 755 "$install_dir/zeroshield-sensor"
      built_any=1
    fi
  fi

  say ""
  say "${GREEN}Verified & installed ZeroShield v${ZEROSHIELD_VERSION}${RESET}"
  say "  Bundle: $src_root"
  if [ "$built_any" -eq 1 ]; then
    say "  Binaries: $install_dir/zeroshield & $install_dir/zeroshield-sensor"
  else
    say "  Note: Install Go 1.24+ / Rust 1.85+ or use docker in $src_root/deploy"
  fi
  say ""
  say "Quick start:"
  say "  zeroshield --verify-self-test"
  say "  zeroshield --benchmark-ai-defense"
  say "  zeroshield --addr 127.0.0.1:8787 --auto-contain reflex --demo autonomous-pentest-swarm"
  say "Docs & ZeroKEV fleet tokens: $ZEROSHIELD_PAGE"
}

main "$@"
