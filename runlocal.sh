#!/bin/zsh
# Builds a debug bundle and opens it.
set -euo pipefail
cd "${0:A:h}"
scripts/build_app.sh debug
open .build/Filebrowser.app
