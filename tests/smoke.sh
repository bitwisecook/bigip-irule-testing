#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

cd "$(dirname "$0")/.."
tclsh=${TCLSH:-tclsh}

for script in example_test example_multi_tmm_test binary_payload_test; do
    "$tclsh" "tcl/$script.tcl"
done
"$tclsh" tests/sessiondb_smoke.tcl

"$tclsh" tcl/runner.tcl <<'REQUESTS' | python3 -c '
import json
import sys

ready, initialise, pool, load, fire, decisions = map(json.loads, sys.stdin)
assert ready["status"] == "ready", ready
assert all(reply["status"] == "ok" for reply in (initialise, pool, load, fire, decisions))
assert initialise["result"] == "initialised", initialise
assert load["result"] == "HTTP_REQUEST", load
assert fire["result"]["fired"] == 1, fire
assert decisions["result"] == "{lb pool_select web_pool}", decisions
'
{"cmd":"init","tmos_version":"16.1"}
{"cmd":"add_pool","name":"web_pool","members":["10.0.0.1:80"]}
{"cmd":"load_irule","source":"when HTTP_REQUEST { pool web_pool }"}
{"cmd":"fire_event","event":"HTTP_REQUEST"}
{"cmd":"get_decisions"}
{"cmd":"quit"}
REQUESTS
