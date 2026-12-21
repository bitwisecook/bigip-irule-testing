# SPDX-License-Identifier: MIT

set test_dir [file dirname [info script]]
source [file join $test_dir .. tcl harness.tcl]
set scenario [file join $test_dir sessiondb.tcl]
::orch::init
::tmm::_orig_source $scenario
