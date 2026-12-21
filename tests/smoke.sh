#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

cd "$(dirname "$0")/.."
tclsh=${TCLSH:-tclsh}

for script in example_test example_multi_tmm_test binary_payload_test; do
    "$tclsh" irule-test.tcl run "tcl/$script.tcl"
done
"$tclsh" tests/sessiondb_smoke.tcl
"$tclsh" tests/xxhash_smoke.tcl

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cat > "$scratch/route test.irul" <<'IRULE'
when RULE_INIT { set static::greeting {hello world} }
when HTTP_REQUEST { log local0. "request seen" }
IRULE
"$tclsh" irule-test.tcl generate "$scratch/route test.irul" > "$scratch/generated test.tcl"
"$tclsh" irule-test.tcl run "$scratch/generated test.tcl" > "$scratch/result"
grep -Eq '^Total[[:space:]]+2[[:space:]]+Passed[[:space:]]+2[[:space:]]+Skipped[[:space:]]+0[[:space:]]+Failed[[:space:]]+0$' "$scratch/result"

printf '%s\n' 'when HTTP_REQUEST { error "test handler failure" }' > "$scratch/failure.irul"
"$tclsh" irule-test.tcl generate "$scratch/failure.irul" > "$scratch/failure.tcl"
if "$tclsh" irule-test.tcl run "$scratch/failure.tcl" > "$scratch/failure.log" 2>&1; then
    echo "Expected the failing handler to return a nonzero exit code" >&2
    exit 1
else
    test "$?" -eq 1
fi
grep -Fq 'test handler failure' "$scratch/failure.log"

"$tclsh" irule-test.tcl runner <<'REQUESTS' | python3 -c '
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
