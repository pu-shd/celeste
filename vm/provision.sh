#!/bin/bash
# Runs INSIDE the disposable build VM (never on the operator's Mac), copied there by
# `cartes vm-provision`. Installs the native toolchain into the golden image.
#
#   provision.sh toolchain <Homebrew.pkg>   Command Line Tools, Homebrew, Free Pascal
#   provision.sh finish                     remove provisioning files and passwordless sudo
#
# Safe to re-run: each step checks whether it is already done.
set -euo pipefail

die() { printf 'FAILED: %s\n' "$*" >&2; exit 1; }
step() { printf '\n== %s\n' "$*"; }

BREW=/opt/homebrew/bin/brew
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_ENV_HINTS=1
export HOMEBREW_NO_INSTALL_CLEANUP=1

# Print the newest Command Line Tools label from `softwareupdate --list` output on stdin.
# Handles both "Command Line Tools for Xcode-16.3" and "Command Line Tools for Xcode 27.2-27.2".
select_clt_label() {
  local listing label
  listing="$(/bin/cat)"
  label="$(printf '%s\n' "$listing" \
    | /usr/bin/sed -n 's/^\* Label: \(Command Line Tools for Xcode.*-[0-9][0-9.]*\)$/\1/p' \
    | /usr/bin/awk -F- '{ print $NF "\t" $0 }' \
    | /usr/bin/sort -t . -k 1,1n -k 2,2n -k 3,3n \
    | /usr/bin/tail -n 1 | /usr/bin/cut -f 2-)"
  [ -n "$label" ] || die "softwareupdate does not offer the Command Line Tools; it listed: $(printf '%s' "$listing" | /usr/bin/grep 'Label:' | /usr/bin/tr '\n' ';')"
  printf '%s\n' "$label"
}

# Text processing only; safe anywhere (used by the test suite).
if [ "${1:-}" = "select-clt-label" ]; then
  select_clt_label
  exit 0
fi

[ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = "1" ] || die "refusing to run outside a VM"

install_clt() {
  step "Command Line Tools"
  if /usr/bin/xcode-select -p >/dev/null 2>&1; then
    echo "already installed at $(/usr/bin/xcode-select -p)"
    return 0
  fi
  # This marker makes softwareupdate list the Command Line Tools without a GUI prompt.
  local marker=/tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress label
  /usr/bin/touch "$marker"
  label="$(/usr/sbin/softwareupdate --list 2>&1 | select_clt_label)"
  echo "installing $label"
  /usr/bin/sudo -n /usr/sbin/softwareupdate --install "$label" --verbose
  /bin/rm -f "$marker"
  /usr/bin/xcode-select -p >/dev/null || die "Command Line Tools did not install"
}

install_homebrew() {
  local pkg="$1" sig
  step "Homebrew"
  if [ -x "$BREW" ]; then
    "$BREW" --version | /usr/bin/head -n 1
    return 0
  fi
  [ -f "$pkg" ] || die "missing $pkg"
  sig="$(/usr/sbin/pkgutil --check-signature "$pkg")"
  printf '%s\n' "$sig" | /usr/bin/grep -q 'signed by a developer certificate issued by Apple for distribution' \
    || die "Homebrew.pkg is not Developer ID signed"
  printf '%s\n' "$sig" | /usr/bin/grep -q 'Notarization: trusted by the Apple notary service' \
    || die "Homebrew.pkg is not notarized"
  # Non-interactive installs read the owning user from this file.
  /usr/bin/sudo -n /usr/bin/defaults write /var/tmp/.homebrew_pkg_user HOMEBREW_PKG_USER "$(/usr/bin/id -un)"
  /usr/bin/sudo -n /usr/sbin/installer -pkg "$pkg" -target /
  [ -x "$BREW" ] || die "Homebrew did not install"
  "$BREW" --version | /usr/bin/head -n 1
}

install_fpc() {
  step "Free Pascal"
  if ! "$BREW" list --formula fpc >/dev/null 2>&1; then
    "$BREW" install fpc
  fi
  /opt/homebrew/bin/fpc -iV
}

case "${1:-}" in
  toolchain)
    [ "$#" -eq 2 ] || die "usage: $0 toolchain <Homebrew.pkg>"
    install_clt
    install_homebrew "$2"
    install_fpc
    ;;
  finish)
    step "finish"
    /bin/rm -rf "$HOME/cartes-provision"
    # Last step: after this the build account has no passwordless sudo.
    /usr/bin/sudo -n /bin/rm -f /etc/sudoers.d/cartes
    if /usr/bin/sudo -n /usr/bin/true 2>/dev/null; then
      die "passwordless sudo is still available"
    fi
    echo "provisioning complete"
    ;;
  *)
    die "usage: $0 toolchain <Homebrew.pkg> | finish"
    ;;
esac
