// Copyright (C) 2026 James Deucker (bitwisecook) <https://github.com/bitwisecook>
// SPDX-License-Identifier: MIT

use std::path::Path;

use bigip_conf::parser::parse_bigip_conf;
use bigip_explain::config::{ExplainKind, compute_explain, format_text, full_path_of};
use bigip_explain::flow::{ExplainFlowOptions, explain_flow};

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
