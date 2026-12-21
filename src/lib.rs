// SPDX-License-Identifier: MIT

//! Shared Tcl sources for hosts embedding the simulator.

/// Handwritten command mocks used to generate the registry fallback table.
pub const COMMAND_MOCKS: &str = include_str!("../tcl/command_mocks.tcl");

/// The standalone BIG-IP configuration loader.
pub const SCF_LOADER: &str = include_str!("../tcl/scf_loader.tcl");

/// Regression scenario shared with the host VM tests.
pub const SESSIONDB_SCENARIO: &str = include_str!("../tests/sessiondb.tcl");

/// Simulator sources and their filenames. The host supplies the generated
/// registry tables and sources the bootstrap scripts in dependency order.
pub const SIMULATOR_FILES: &[(&str, &str)] = &[
    ("compat84.tcl", include_str!("../tcl/compat84.tcl")),
    ("state_layers.tcl", include_str!("../tcl/state_layers.tcl")),
    ("sessiondb.tcl", include_str!("../tcl/sessiondb.tcl")),
    ("tmm_shim.tcl", include_str!("../tcl/tmm_shim.tcl")),
    ("regex_compat.tcl", include_str!("../tcl/regex_compat.tcl")),
    ("timer_replay.tcl", include_str!("../tcl/timer_replay.tcl")),
    ("expr_ops.tcl", include_str!("../tcl/expr_ops.tcl")),
    ("profiler.tcl", include_str!("../tcl/profiler.tcl")),
    ("command_mocks.tcl", COMMAND_MOCKS),
    ("itest_core.tcl", include_str!("../tcl/itest_core.tcl")),
    ("orchestrator.tcl", include_str!("../tcl/orchestrator.tcl")),
    (
        "_registry_data.tcl",
        include_str!("../tcl/_registry_data.tcl"),
    ),
    ("scf_loader.tcl", SCF_LOADER),
];
