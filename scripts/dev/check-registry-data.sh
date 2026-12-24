#!/usr/bin/env bash
# Copyright (C) 2026 James Deucker (bitwisecook) <https://github.com/bitwisecook>
# SPDX-License-Identifier: MIT

# Compare the generated files in tcl/ with the registry at the pinned tcl-lsp revision.

set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
bash "$root/.deps/tcl-lsp/scripts/dev/sync-bigip-control-rs.sh"
cd "$root/.deps/tcl-lsp"
cargo run --quiet --locked -p xtask -- gen-irule-test-data --check --harness-dir "$root/tcl"
