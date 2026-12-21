# SPDX-License-Identifier: MIT

set _harness_dir [file dirname [info script]]
# Source framework components in order
source [file join $_harness_dir compat84.tcl]
source [file join $_harness_dir xxhash.tcl]
source [file join $_harness_dir state_layers.tcl]
source [file join $_harness_dir tmm_shim.tcl]
source [file join $_harness_dir expr_ops.tcl]
source [file join $_harness_dir profiler.tcl]
source [file join $_harness_dir command_mocks.tcl]
if {[file exists [file join $_harness_dir _mock_stubs.tcl]]} {
    source [file join $_harness_dir _mock_stubs.tcl]
}
source [file join $_harness_dir itest_core.tcl]
source [file join $_harness_dir orchestrator.tcl]
unset _harness_dir
