#!/bin/bash
set -euo pipefail

REPO_TARBALL="https://github.com/Power7T/BatteryGuard/archive/refs/heads/main.tar.gz"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "⬇️  Downloading BatteryGuard helper package..."
curl -fsSL "$REPO_TARBALL" | tar -xz -C "$TMP_DIR"

HELPER_DIR="$(find "$TMP_DIR" -maxdepth 2 -type d -name helper | head -n 1)"
if [ -z "$HELPER_DIR" ] || [ ! -f "$HELPER_DIR/install-helper.sh" ]; then
  echo "❌ Could not locate helper installer in repository archive."
  exit 1
fi

chmod +x "$HELPER_DIR/install-helper.sh" "$HELPER_DIR/bin/battery" "$HELPER_DIR/bin/smc" "$HELPER_DIR/scripts/"*.sh
/bin/bash "$HELPER_DIR/install-helper.sh"
