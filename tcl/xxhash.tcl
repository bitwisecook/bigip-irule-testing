# XXH32 0.3.0 by D. Bohdan.
# Copyright (c) 2017, 2026 D. Bohdan.
# SPDX-License-Identifier: MIT
# Source: https://wiki.tcl-lang.org/page/xxHash
# Licence: ../LICENSES/xxhash-MIT.txt
#
# The pure Tcl implementation, with signed byte scans and explicit unsigned
# byte masks for Tcl 8.4 compatibility.

namespace eval ::xxhash {}

proc ::xxhash::xxhash32 {data seed} {
    set len [string length $data]
    if {$len < 4} {
        # A fast path for the shortest inputs.
        # The initial hash value (seed + P5 + len)
        # is folded into the first byte's mix.
        if {$len == 1} {
            binary scan $data c b0
            set t [expr {$seed + 374761394 + ($b0 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
        } elseif {$len == 2} {
            binary scan $data {c c} b0 b1
            set t [expr {$seed + 374761395 + ($b0 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
            set t [expr {$hash + ($b1 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
        } elseif {$len == 3} {
            binary scan $data {c c c} b0 b1 b2
            set t [expr {$seed + 374761396 + ($b0 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
            set t [expr {$hash + ($b1 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
            set t [expr {$hash + ($b2 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
        } else {
            set hash [expr {$seed + 0x165667b1 & 0xffffffff}]
        }
        set hash [expr {($hash ^ ($hash >> 15)) * -2048144777 & 0xffffffff}]
        set hash [expr {($hash ^ ($hash >> 13)) * -1028477379 & 0xffffffff}]
        return [expr {$hash ^ ($hash >> 16)}]
    }

    if {$len >= 16} {
        set v1 [expr {$seed + 0x9e3779b1 + 0x85ebca77}]
        set v2 [expr {$seed + 0x85ebca77}]
        set v3 $seed
        set v4 [expr {$seed - 0x9e3779b1}]

        # The words are scanned 4 KiB (256 blocks) at a time
        # to limit the size of the scanned list.
        # Scanning them as *signed* integers is deliberate:
        # it pairs with the negative constants above
        # to keep the products small, which makes the loop faster.
        set remaining [expr {$len >> 4}]
        set ptr 0
        while {$remaining > 0} {
            set n [expr {$remaining > 256 ? 256 : $remaining}]
            binary scan $data "@$ptr i[expr {$n << 2}]" words
            set ptr [expr {$ptr + ($n << 4)}]
            incr remaining -$n

            # One 16-byte block per iteration, one lane per accumulator:
            #     v = rol(v + x * P2, 13) * P1
            # v stays a product of a 32-bit value and P1, so it fits in 64 bits.
            foreach {x1 x2 x3 x4} $words {
                set t [expr {$v1 + $x1 * -2048144777 & 0xffffffff}]
                set v1 [expr {((($t << 13) | ($t >> 19)) & 0xffffffff) * -1640531535}]
                set t [expr {$v2 + $x2 * -2048144777 & 0xffffffff}]
                set v2 [expr {((($t << 13) | ($t >> 19)) & 0xffffffff) * -1640531535}]
                set t [expr {$v3 + $x3 * -2048144777 & 0xffffffff}]
                set v3 [expr {((($t << 13) | ($t >> 19)) & 0xffffffff) * -1640531535}]
                set t [expr {$v4 + $x4 * -2048144777 & 0xffffffff}]
                set v4 [expr {((($t << 13) | ($t >> 19)) & 0xffffffff) * -1640531535}]
            }
        }

        set hash [expr {
            ((($v1 & 0xffffffff) << 1) | (($v1 & 0xffffffff) >> 31)) +
            ((($v2 & 0xffffffff) << 7) | (($v2 & 0xffffffff) >> 25)) +
            ((($v3 & 0xffffffff) << 12) | (($v3 & 0xffffffff) >> 20)) +
            ((($v4 & 0xffffffff) << 18) | (($v4 & 0xffffffff) >> 14)) +
            $len & 0xffffffff
        }]
    } else {
        # For inputs shorter than 16 bytes the accumulators are not used
        # and the hash starts out at seed + P5 instead.
        set hash [expr {$seed + 0x165667b1 + $len & 0xffffffff}]
    }

    # At most three complete words did not make up a block.
    # [expr {$len & 8}] and [expr {$len & 4}] give the word count.
    if {($len & 15) >= 4} {
        set wordPtr [expr {($len >> 4) << 4}]
        if {$len & 8} {
            if {$len & 4} {
                binary scan $data "@$wordPtr i i i" w1 w2 w3
                set t [expr {$hash + $w1 * -1028477379 & 0xffffffff}]
                set hash [expr {((($t << 17) | ($t >> 15)) * 668265263) & 0xffffffff}]
                set t [expr {$hash + $w2 * -1028477379 & 0xffffffff}]
                set hash [expr {((($t << 17) | ($t >> 15)) * 668265263) & 0xffffffff}]
                set t [expr {$hash + $w3 * -1028477379 & 0xffffffff}]
                set hash [expr {((($t << 17) | ($t >> 15)) * 668265263) & 0xffffffff}]
            } else {
                binary scan $data "@$wordPtr i i" w1 w2
                set t [expr {$hash + $w1 * -1028477379 & 0xffffffff}]
                set hash [expr {((($t << 17) | ($t >> 15)) * 668265263) & 0xffffffff}]
                set t [expr {$hash + $w2 * -1028477379 & 0xffffffff}]
                set hash [expr {((($t << 17) | ($t >> 15)) * 668265263) & 0xffffffff}]
            }
        } else {
            binary scan $data "@$wordPtr i" w1
            set t [expr {$hash + $w1 * -1028477379 & 0xffffffff}]
            set hash [expr {((($t << 17) | ($t >> 15)) * 668265263) & 0xffffffff}]
        }
    }

    # At most three trailing bytes.
    if {$len & 3} {
        set bytePtr [expr {($len >> 2) << 2}]
        if {($len & 3) == 1} {
            binary scan $data "@$bytePtr c" b0
            set t [expr {$hash + ($b0 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
        } elseif {($len & 3) == 2} {
            binary scan $data "@$bytePtr c c" b0 b1
            set t [expr {$hash + ($b0 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
            set t [expr {$hash + ($b1 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
        } else {
            binary scan $data "@$bytePtr c c c" b0 b1 b2
            set t [expr {$hash + ($b0 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
            set t [expr {$hash + ($b1 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
            set t [expr {$hash + ($b2 & 255) * 374761393 & 0xffffffff}]
            set hash [expr {((($t << 11) | ($t >> 21)) * -1640531535) & 0xffffffff}]
        }
    }

    # Avalanche.
    set hash [expr {($hash ^ ($hash >> 15)) * -2048144777 & 0xffffffff}]
    set hash [expr {($hash ^ ($hash >> 13)) * -1028477379 & 0xffffffff}]
    return [expr {$hash ^ ($hash >> 16)}]
}
