# BIG-IP iRule testing

Run iRules off-box with a Tcl simulation of the BIG-IP Traffic Management
Microkernel (TMM). Test event ordering, pool decisions, request and response
changes, data groups, and multi-TMM state using a local Tcl interpreter. The SessionDB model covers
table placement, expiry, mirroring, and TMM failure and recovery.

## Generate and run tests

Use `tclsh` from a checkout.

```sh
tclsh irule-test.tcl generate /path/to/rule.irul > rule_test.tcl
tclsh irule-test.tcl run rule_test.tcl
```

The generated script includes one smoke case per event. Add the expected
profiles, pools and request state in the fixture, then assert the iRule's
decisions. Use the [generate-irule-tests skill](.agents/skills/generate-irule-tests/SKILL.md)
with the tcl-lsp MCP tools `generate_irule_test` and `irule_cfg_paths` for
control-flow-aware scaffolding.

Try the included examples with `tclsh irule-test.tcl run tcl/example_test.tcl`
or `tcl/example_multi_tmm_test.tcl` as the test path.

Source `tcl/harness.tcl` at the start of your test script, adjusting the path
to your checkout. The following example assumes the test script is at the
repository root.

```tcl
source [file join [file dirname [info script]] tcl harness.tcl]

::orch::configure_tests -profiles {TCP HTTP} -irule {
    when HTTP_REQUEST {
        if {[HTTP::host] eq "api.example.com"} {
            pool api_pool
        }
    }
} -setup {
    ::orch::add_pool api_pool {10.0.0.10:8080}
}

::orch::test route-api "routes the API hostname" -body {
    ::orch::run_http_request -host api.example.com
    ::orch::assert_that pool_selected eq api_pool
}

::orch::run_and_exit
```

To drive the harness from another process, start `tclsh irule-test.tcl runner`. The
runner emits a readiness message and accepts one JSON command per line on
standard input. See [the runner](tcl/runner.tcl) for the protocol. Run trusted
scripts and iRules locally. The TMM command shim models command availability.

## SessionDB placement with XXH32

The harness loads the vendored pure Tcl XXH32 implementation. Opt a fixture
into XXH32 before adding entries and after any per-test reset.

```tcl
proc xxh32_placement {seed bytes} {
    ::xxhash::xxhash32 $bytes $seed
}
::orch::sessiondb_hash [list xxh32_placement 0]
```

Fixtures use FNV-1a by default. To replay appliance placement, use
the hash and seed captured for that fixture.

## Run iRules from Rust

`crates/tcl-irule-test` runs the same simulator inside a Rust process, on the
Tcl bytecode VM from tcl-lsp, so it needs no Tcl interpreter. `LiveSession`
loads an iRule, fires events and reads back the decisions. `simulate_irule`
wraps one request, and `topology` turns a parsed BIG-IP configuration into
simulator setup.

`crates/bigip-explain` describes a virtual server or pool, and traces the flows
of a packet capture through a configuration. It can run the matched iRules in
the simulator. `f5-query explain-flow` and the tcl-lsp MCP server use it.

```sh
bash scripts/dev/sync-dependencies.sh
cargo test --locked
```

The sync script reads the `.rev` files. It puts tcl-lsp in `.deps/` and the
BIG-IP configuration repositories beside this checkout. The driver needs VM
interfaces that no tcl-lsp tag has yet, so `tcl-lsp.rev` holds a commit. A
workspace that uses the driver must patch its tcl-lsp crates to one checkout,
as the root `Cargo.toml` does.

## Registry data and tcl-lsp integration

The simulator was extracted from [tcl-lsp] at [35d94bd] and runs directly in Tcl.
The SessionDB and `llookup` work comes from [tcl-lsp #2779].

The event order, fallback command mocks and expression precedence come from
the tcl-lsp registry. To refresh the standalone snapshots, run this from a
tcl-lsp checkout with its development dependencies installed.

```sh
cargo xtask gen-irule-test-data --harness-dir /path/to/bigip-irule-testing/tcl
```

`bash scripts/dev/check-registry-data.sh` compares the files with the registry
at the revision in `tcl-lsp.rev`.

Run `bash tests/smoke.sh` to check the examples and runner. The smoke script
uses Python 3 to verify the JSON replies. Set `TCLSH` to test another Tcl
interpreter.

## Licence

Imported files retain their upstream notices. The [MIT licence](LICENSE)
applies to files with an MIT notice. The Rust driver and other imported files retain the
[tcl-lsp GNU Affero General Public License](LICENSES/AGPL-3.0.txt).

[tcl-lsp]: https://github.com/bitwisecook/tcl-lsp
[35d94bd]: https://github.com/bitwisecook/tcl-lsp/tree/35d94bd546d12023b53b0e4f54fdda9d1dfef6e6/rust/tcl-irule-test

[tcl-lsp #2779]: https://github.com/bitwisecook/tcl-lsp/pull/2779
