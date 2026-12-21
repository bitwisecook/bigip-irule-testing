# SPDX-License-Identifier: MIT

source [file join [file dirname [info script]] .. tcl harness.tcl]
::orch::init

# Reference outputs from libxxhash XXH32. Exercise the short-input path,
# complete 16-byte stripes, and binary bytes with the high bit set.
foreach {input seed expected} {
    {} 0 0x02cc5d05
    616263 0 0x32d153ff
    616263 0x12345678 0x11364062
    ff 0 0x96bcd8cc
    0080 0xffffffff 0x8b3fb388
    0080ff 123 0x7ce152a3
    000102030405060708090a0b0c0d0e0f 0 0xb72837f4
    000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e 0xabcdef01 0x3b4b3af2
} {
    set actual [::xxhash::xxhash32 [binary format H* $input] $seed]
    if {$actual != $expected} {
        error [format "XXH32(%s, %08x) returned %08x, expected %08x" $input $seed $actual $expected]
    }
}

proc xxh32_placement {seed bytes} {
    ::xxhash::xxhash32 $bytes $seed
}

::orch::configure_tests -tmm_count 4
::orch::sessiondb_hash [list xxh32_placement 0x12345678]
if {[::orch::sessiondb_owner abc] != 2} {
    error "Seeded XXH32 did not place abc on TMM 2"
}
