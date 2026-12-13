#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
/bin/bash "$SCRIPT_DIR/install-helper.sh"
echo ""
read -r -p "Press Return to close this setup window..."
