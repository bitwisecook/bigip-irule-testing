#!/usr/bin/env tclsh
# SPDX-License-Identifier: MIT

proc usage {channel} {
    puts $channel {Usage:
  tclsh irule-test.tcl generate <rule.irul>
  tclsh irule-test.tcl run <test.tcl>
  tclsh irule-test.tcl runner}
}

proc generate {lib_dir rule_path} {
    set channel [open $rule_path r]
    set rule [read $channel]
    close $channel

    source [file join $lib_dir harness.tcl]
    ::itest::load_irule $rule
    set events [lsort [::itest::registered_events]]
    if {[llength $events] == 0} {
        error "no iRule event handlers found in $rule_path"
    }

    puts {# Generated iRule smoke tests. Add setup and behavioural assertions for your rule.}
    puts [list set harness_dir $lib_dir]
    puts {if {[info exists env(IRULE_TEST_LIB)]} {
    set harness_dir $env(IRULE_TEST_LIB)
}
source [file join $harness_dir harness.tcl]
}
    puts [list set rule_source $rule]
    puts {::orch::configure_tests -irule $rule_source -setup {
    # Configure the pools, data groups and other state expected by the iRule.
}
}
    puts [list set irule_events $events]
    puts {foreach event $irule_events {
    ::orch::test "$event-smoke" "runs the $event handler" -body {
        array set dispatch [::itest::fire_event $event]
        ::orch::assert_equal $dispatch(fired) 1 "$event fired"
        if {$dispatch(fired)} {
            foreach entry $dispatch(handlers) {
                array unset handler
                array set handler $entry
                ::orch::assert_equal $handler(code) 0 [list $event handler $entry]
            }
        }
        array unset dispatch
        # Assert the expected decisions, logs or protocol values here.
    }
}
::orch::run_and_exit}
}

set lib_dir [file join [file dirname [file normalize [info script]]] tcl]
set command [lindex $argv 0]
if {$command eq "-h" || $command eq "--help" || $command eq "help"} {
    usage stdout
    exit 0
}

switch -- $command {
    generate {
        if {$argc != 2} {
            usage stderr
            exit 2
        }
        if {[catch {generate $lib_dir [lindex $argv 1]} message]} {
            puts stderr $message
            exit 1
        }
    }
    run {
        if {$argc != 2} {
            usage stderr
            exit 2
        }
        set test [lindex $argv 1]
        set env(IRULE_TEST_LIB) $lib_dir
        set argv0 $test
        set argv {}
        set argc 0
        source $test
    }
    runner {
        if {$argc != 1} {
            usage stderr
            exit 2
        }
        source [file join $lib_dir runner.tcl]
    }
    default {
        usage stderr
        exit 2
    }
}
