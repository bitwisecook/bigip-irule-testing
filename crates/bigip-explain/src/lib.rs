// Copyright (C) 2026 James Deucker (bitwisecook) <https://github.com/bitwisecook>
// SPDX-License-Identifier: MIT

//! Explain what a BIG-IP configuration does with traffic.
//!
//! [`config`] describes a virtual server or pool. [`flow`] traces the flows of
//! a packet capture through a configuration and can run the matched iRules in
//! the simulator. The `f5-query` CLI and the tcl-lsp MCP server share it.

pub mod config;
pub mod flow;
