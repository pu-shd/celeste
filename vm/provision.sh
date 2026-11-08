#!/bin/bash
# Runs INSIDE the disposable build VM (never on the operator's Mac), copied there by
# `cartes vm-provision`. Installs the native toolchain into the golden image.
#
#   provision.sh toolchain <Homebrew.pkg>   Command Line Tools, Homebrew, Free Pascal
#   provision.sh finish                     remove provisioning files and passwordless sudo,
#                                           then shut down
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

# Right after first boot the update catalog can be empty; retry before giving up.
# CARTES_SOFTWAREUPDATE exists only so the test suite can substitute a fake.
wait_clt_label() {
  local attempts="$1" delay="$2" i out label
  for i in $(/usr/bin/seq 1 "$attempts"); do
    out="$("${CARTES_SOFTWAREUPDATE:-/usr/sbin/softwareupdate}" --list 2>&1 || true)"
    if label="$(printf '%s\n' "$out" | select_clt_label 2>/dev/null)"; then
      printf '%s\n' "$label"
      return 0
    fi
    [ "$i" -lt "$attempts" ] && /bin/sleep "$delay"
  done
  die "softwareupdate does not offer the Command Line Tools after $attempts attempts; last output: $(printf '%s' "$out" | /usr/bin/tail -n 5 | /usr/bin/tr '\n' ' ')"
}

# Text processing and the retry loop only; safe anywhere (used by the test suite).
case "${1:-}" in
  select-clt-label) select_clt_label; exit 0 ;;
  wait-clt-label) wait_clt_label "$2" "$3"; exit 0 ;;
esac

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
  label="$(wait_clt_label 20 30)"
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
    echo "provisioning complete; shutting down"
    /bin/sync
    # One root command removes passwordless sudo, flushes the disk, and powers off. The
    # host waits for the VM to stop by itself: cutting power (tart stop after a timeout)
    # can drop these last writes. Every clone's boundary check then proves sudo is gone.
    exec /usr/bin/sudo -n /bin/sh -c \
      '/bin/rm -f /etc/sudoers.d/cartes && /bin/sync && exec /sbin/shutdown -h now'
    ;;
  *)
    die "usage: $0 toolchain <Homebrew.pkg> | finish"
    ;;
esac
