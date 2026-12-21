# BIG-IP iRule testing

Run iRules off-box with a Tcl simulation of the BIG-IP Traffic Management
Microkernel (TMM). Test event ordering, pool decisions, request and response
changes, data groups, and multi-TMM state using a local Tcl interpreter. The SessionDB model covers
table placement, expiry, mirroring, and TMM failure and recovery.

## Run a test

Install `tclsh`, then run the examples from a checkout.

```sh
tclsh tcl/example_test.tcl
tclsh tcl/example_multi_tmm_test.tcl
tclsh tcl/binary_payload_test.tcl
```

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

::orch::done
```

To drive the harness from another process, start `tclsh tcl/runner.tcl`. The
runner emits a readiness message and accepts one JSON command per line on
standard input. See [the runner](tcl/runner.tcl) for the protocol. Run trusted
scripts and iRules locally. The TMM command shim models command availability.

## Registry data and tcl-lsp integration

The simulator was extracted from [tcl-lsp] at [35d94bd] and runs directly in Tcl.
The SessionDB and `llookup` work comes from [tcl-lsp #2779].
The Cargo crate exposes the same Tcl assets to the in-process simulator in
`f5-query explain-flow --simulate`.

The event order, fallback command mocks and expression precedence come from
the tcl-lsp registry. To refresh the standalone snapshots, run this from a
tcl-lsp checkout with its development dependencies installed.

```sh
cargo xtask gen-irule-test-data --harness-dir /path/to/bigip-irule-testing/tcl
```

Run `bash tests/smoke.sh` to check the examples and runner. The smoke script
uses Python 3 to verify the JSON replies. Set `TCLSH` to test another Tcl
interpreter.

## Licence

Imported files retain their upstream notices. The [MIT licence](LICENSE)
applies to files with an MIT notice. Other imported files retain the
[tcl-lsp GNU Affero General Public License](LICENSES/AGPL-3.0.txt).

[tcl-lsp]: https://github.com/bitwisecook/tcl-lsp
[35d94bd]: https://github.com/bitwisecook/tcl-lsp/tree/35d94bd546d12023b53b0e4f54fdda9d1dfef6e6/rust/tcl-irule-test

[tcl-lsp #2779]: https://github.com/bitwisecook/tcl-lsp/pull/2779
