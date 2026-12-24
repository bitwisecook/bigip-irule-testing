// Copyright (C) 2026 James Deucker (bitwisecook) <https://github.com/bitwisecook>
// SPDX-License-Identifier: MIT

use std::path::Path;

use bigip_conf::parser::parse_bigip_conf;
use bigip_explain::config::{ExplainKind, compute_explain, format_text, full_path_of};
use bigip_explain::flow::{ExplainFlowOptions, explain_flow, explain_flow_in};

const CONFIG: &str = r"
ltm pool /Common/web_pool {
    members {
        /Common/10.0.0.10:80 { address 10.0.0.10 }
    }
}
ltm virtual /Common/web {
    destination /Common/192.0.2.1:80
    pool /Common/web_pool
}
";

#[test]
fn a_short_name_resolves_to_the_virtual_server_and_its_pool() {
    let config = parse_bigip_conf(CONFIG, "Common");
    let report = compute_explain(&config, "web", Some(ExplainKind::Virtual));
    assert!(report.found);
    let path = full_path_of(&report, &config, Some(ExplainKind::Virtual));
    assert_eq!(path, "/Common/web");
    assert!(format_text(&report, &path).contains("/Common/web_pool"));
}

#[test]
fn an_unknown_name_is_reported_as_not_found() {
    let config = parse_bigip_conf(CONFIG, "Common");
    let report = compute_explain(&config, "absent", None);
    assert!(!report.found);
    assert_eq!(
        format_text(&report, ""),
        "no virtual or pool found for 'absent'"
    );
}

#[test]
fn a_missing_capture_is_an_error() {
    let missing = Path::new("missing.pcap");
    let error = explain_flow(missing, &ExplainFlowOptions::default())
        .err()
        .expect("error");
    assert_eq!(error, "not a file: missing.pcap");
}

#[test]
fn a_loaded_configuration_explains_a_capture() {
    let config = parse_bigip_conf(CONFIG, "Common");
    let options = ExplainFlowOptions::default();
    let missing = explain_flow_in(Path::new("missing.pcap"), &[config], &options);
    assert_eq!(missing.err().unwrap(), "not a file: missing.pcap");

    // One TCP SYN from 198.51.100.7:40000 to 192.0.2.1:80, Ethernet, in a
    // little-endian libpcap file.
    let mut packet = vec![0u8; 12];
    packet.extend([0x08, 0x00, 0x45, 0, 0, 40, 0, 0, 0, 0, 64, 6, 0, 0]);
    packet.extend([198, 51, 100, 7, 192, 0, 2, 1]);
    packet.extend([0x9c, 0x40, 0, 80, 0, 0, 0, 1, 0, 0, 0, 0, 0x50, 0x02]);
    packet.extend([0xff, 0xff, 0, 0, 0, 0]);
    let length = u32::try_from(packet.len()).unwrap();
    let words = [
        0xa1b2_c3d4,
        0x0004_0002,
        0,
        0,
        65535,
        1,
        0,
        0,
        length,
        length,
    ];
    let mut capture: Vec<u8> = words
        .iter()
        .flat_map(|word: &u32| word.to_le_bytes())
        .collect();
    capture.extend(packet);
    let path = std::env::temp_dir().join(format!("bigip-explain-{}.pcap", std::process::id()));
    std::fs::write(&path, capture).unwrap();
    let config = parse_bigip_conf(CONFIG, "Common");
    let report = explain_flow_in(&path, &[config], &options);
    std::fs::remove_file(&path).unwrap();
    let report = report.unwrap();
    assert_eq!(report.matched_count(), 1);
    assert!(report.to_text().contains("/Common/web"));
}

#[test]
fn a_field_that_a_device_gives_as_none_is_not_set() {
    let text = "ltm virtual /Common/web {\n    pool none\n    snatpool none\n}\n";
    let config = parse_bigip_conf(text, "Common");
    let report = compute_explain(&config, "web", Some(ExplainKind::Virtual));
    let shown = format_text(&report, "/Common/web");
    assert!(!shown.contains("(unresolved)"), "{shown}");
}
