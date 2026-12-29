#!/usr/bin/env bash
# Checks that need no desktop: maths, search, sums, scripts and config syntax.
set -eu
cd "$(dirname "$0")/.."
node tests/logic.js
if command -v shellcheck >/dev/null; then shellcheck -x bin/* install.sh uninstall.sh login/*.sh tests/run.sh tests/files.sh tests/usb.sh tests/install.sh tools/*.sh; echo "shell scripts ok"; fi
for lua in luac luac5.4 luac5.5; do if command -v $lua >/dev/null; then $lua -p hypr/buba.lua; echo "lua syntax ok"; break; fi; done
tests/files.sh
tests/installer.sh
tests/restore.sh
