#!/bin/sh
# ZeroKEV Pulse installer for macOS and Linux.
#
#   curl -fsSL https://zerokev.com/pulse/install.sh | sh
#
# Downloads the current Pulse release for this computer, checks its SHA-256
# against the published checksum list (and refuses to install if it does not
# match), and installs it as `pulse`.
#
# Where it goes:
#   $PULSE_INSTALL_DIR          if set
#   /usr/local/bin              if you can write to it
#   $HOME/.local/bin            otherwise (created if needed)
#
# This script never runs sudo. To install into a system folder, run it with
# sudo yourself, or set PULSE_INSTALL_DIR to a folder you can write to.
#
# Everything runs inside main(), called on the last line, so a download that
# stops part-way through never runs half a script.

set -eu

PULSE_PAGE="https://zerokev.com/free-tools/pulse"
PULSE_BASE="https://zerokev.com/download/pulse"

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
      fail "this installer supports macOS and Linux (found: $os_name). On Windows, run this in PowerShell: irm https://zerokev.com/pulse/install.ps1 | iex. All downloads: $PULSE_PAGE"
      ;;
  esac
}

detect_arch() {
  machine=$(uname -m 2>/dev/null || echo unknown)
  case "$machine" in
    x86_64 | amd64) arch=amd64 ;;
    arm64 | aarch64) arch=arm64 ;;
    *)
      fail "no Pulse build for this processor ($machine). Builds exist for x86_64 and arm64; see $PULSE_PAGE"
      ;;
  esac
  # An Intel shell on Apple silicon (Rosetta) reports x86_64; the native build is better.
  if [ "$1" = darwin ] && [ "$arch" = amd64 ]; then
    if [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = 1 ]; then
      arch=arm64
    fi
  fi
  echo "$arch"
}

# download URL FILE: https only, fails on any HTTP error.
download() {
  case "$1" in
    https://*) ;;
    *) fail "refusing to download over a non-https address: $1" ;;
  esac
  if command -v curl >/dev/null 2>&1; then
    curl --proto '=https' --proto-redir '=https' --tlsv1.2 -fsSL --retry 2 -o "$2" "$1" ||
      fail "download failed: $1"
  elif command -v wget >/dev/null 2>&1; then
    if wget --help 2>&1 | grep -q -- '--https-only'; then
      wget -q --https-only -O "$2" "$1" || fail "download failed: $1"
    else
      # BusyBox wget: no --https-only flag; the address itself is https.
      wget -q -O "$2" "$1" || fail "download failed: $1"
    fi
  else
    fail "neither curl nor wget was found. Install one of them, or download Pulse from $PULSE_PAGE"
  fi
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

choose_install_dir() {
  if [ -n "${PULSE_INSTALL_DIR:-}" ]; then
    mkdir -p "$PULSE_INSTALL_DIR" 2>/dev/null ||
      fail "cannot create PULSE_INSTALL_DIR ($PULSE_INSTALL_DIR)."
    [ -w "$PULSE_INSTALL_DIR" ] ||
      fail "cannot write to PULSE_INSTALL_DIR ($PULSE_INSTALL_DIR). Choose another folder, or run this script with sudo."
    echo "$PULSE_INSTALL_DIR"
  elif [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then
    echo /usr/local/bin
  else
    [ -n "${HOME:-}" ] ||
      fail "HOME is not set and /usr/local/bin is not writable. Set PULSE_INSTALL_DIR to a folder you can write to."
    mkdir -p "$HOME/.local/bin" ||
      fail "cannot create $HOME/.local/bin. Set PULSE_INSTALL_DIR to a folder you can write to."
    echo "$HOME/.local/bin"
  fi
}

profile_hint() {
  shell_name=$(basename "${SHELL:-sh}")
  case "$shell_name" in
    zsh) echo "$HOME/.zshrc" ;;
    bash)
      if [ "$1" = darwin ]; then echo "$HOME/.bash_profile"; else echo "$HOME/.bashrc"; fi
      ;;
    *) echo "$HOME/.profile" ;;
  esac
}

main() {
  setup_colour
  trap cleanup EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  os=$(detect_os)
  arch=$(detect_arch "$os")
  target="$os-$arch"
  asset="pulse-$target"

  say "${BOLD}ZeroKEV Pulse installer${RESET}"
  step "Platform: $target"

  TMP_DIR=$(mktemp -d 2>/dev/null || mktemp -d -t pulse)
  [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ] || fail "could not create a temporary folder."

  install_dir=$(choose_install_dir)

  step "Downloading checksum list"
  download "$PULSE_BASE/checksums" "$TMP_DIR/checksums"

  expected=$(awk -v name="$asset" '{ f = $2; sub(/^\*/, "", f); if (f == name) { print $1; exit } }' "$TMP_DIR/checksums" |
    tr 'ABCDEF' 'abcdef')
  case "$expected" in
    "" | *[!0-9a-f]*)
      fail "the checksum list has no valid entry for $asset. Nothing was installed."
      ;;
    *) ;;
  esac
  [ "${#expected}" -eq 64 ] || fail "the checksum entry for $asset is malformed. Nothing was installed."

  step "Downloading $asset"
  download "$PULSE_BASE/$target" "$TMP_DIR/pulse"
  [ -s "$TMP_DIR/pulse" ] || fail "the download was empty. Nothing was installed."

  step "Verifying SHA-256"
  actual=$(sha256_of "$TMP_DIR/pulse") ||
    fail "no SHA-256 tool found (need sha256sum or shasum), so the download cannot be verified. Nothing was installed."
  actual=$(printf '%s' "$actual" | tr 'ABCDEF' 'abcdef')
  [ -n "$actual" ] || fail "could not compute the SHA-256 of the download. Nothing was installed."
  if [ "$actual" != "$expected" ]; then
    printf '%sError:%s checksum mismatch for %s. Nothing was installed.\n' "$RED" "$RESET" "$asset" >&2
    printf '  expected %s\n  got      %s\n' "$expected" "$actual" >&2
    printf 'Try again in a few minutes; if it keeps happening, download it from %s\n' "$PULSE_PAGE" >&2
    exit 1
  fi

  dest="$install_dir/pulse"
  staged="$install_dir/.pulse.install.$$"
  cp "$TMP_DIR/pulse" "$staged" || fail "cannot write to $install_dir."
  chmod 755 "$staged"
  if [ "$os" = darwin ] && command -v xattr >/dev/null 2>&1; then
    xattr -d com.apple.quarantine "$staged" >/dev/null 2>&1 || true
  fi
  mv -f "$staged" "$dest" || {
    rm -f "$staged"
    fail "cannot replace $dest."
  }

  version_line=$("$dest" version 2>&1) ||
    fail "Pulse was installed at $dest but did not run: $version_line"

  say ""
  say "${GREEN}Installed${RESET} $version_line"
  say "  at $dest"

  run_name="pulse"
  case ":${PATH:-}:" in
    *":$install_dir:"*)
      found=$(command -v pulse 2>/dev/null || true)
      if [ -n "$found" ] && [ "$found" != "$dest" ]; then
        say ""
        say "Note: another pulse at $found comes first on your PATH."
        say "  Remove it, or run $dest directly."
        run_name="$dest"
      fi
      ;;
    *)
      say ""
      say "$install_dir is not on your PATH. Add it with this line in $(profile_hint "$os"):"
      # shellcheck disable=SC2016 # $PATH is meant literally here
      printf '  export PATH="%s:$PATH"\n' "$install_dir"
      say "Then open a new terminal. Until then, run $dest"
      run_name="$dest"
      ;;
  esac

  say ""
  say "Next: get a free token at $PULSE_PAGE and run:"
  say "  $run_name login <token>"
  say "Then try:"
  say "  $run_name scan ."
  say "  $run_name triage report.json"
}

main "$@"
