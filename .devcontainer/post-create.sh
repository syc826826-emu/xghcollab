#!/usr/bin/env bash
set -euo pipefail
# No `corepack enable` here. The node image installs node under root-owned
# /usr/local with no shims baked in, so the unprivileged `node` user this
# script runs as cannot write them - `corepack enable` fails with EACCES and
# aborts the script before the install, leaving the codespace with no
# dependencies and a red post-create log. The image ships a pnpm shim already.
pnpm install --frozen-lockfile
echo "orders-api ready. Run: pnpm verify"
