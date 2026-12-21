---
name: generate-irule-tests
description: Generate and run off-box Tcl tests for a BIG-IP iRule, using its event handlers and expected routing, response, or persistence decisions.
---

# Generate iRule tests

Use a checkout of [bigip-irule-testing](https://github.com/bitwisecook/bigip-irule-testing) and a local Tcl interpreter.

1. Read the iRule and identify its events and the expected decisions. Use supplied BIG-IP configuration or fixtures for profiles, pools and data groups.
2. If tcl-lsp MCP is available, call `irule_cfg_paths` and `generate_irule_test` with the iRule source to find control-flow paths and scaffold assertions. Save the returned `test_script` as a Tcl file. Otherwise use `tclsh /path/to/irule-test.tcl generate /path/to/rule.irul > rule_test.tcl` for one event smoke case per handler group.
3. Set up the state each case needs. Use the orchestrator's HTTP lifecycle commands when a case depends on earlier events or an established connection. Add an assertion for the expected pool, response, log, or state change. Cover both outcomes of a meaningful branch.
4. Run `tclsh /path/to/irule-test.tcl run rule_test.tcl`. Inspect the failing event and decision log before adjusting fixtures or assertions. If an expected decision is unspecified, flag it for the user.

See the harness checkout's `tcl/example_test.tcl` for HTTP routing assertions and `tcl/example_multi_tmm_test.tcl` for per-TMM and shared-table examples.
