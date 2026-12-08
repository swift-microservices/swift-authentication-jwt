// Copyright (c) 2026 Zaid Rahhawi
// SPDX-License-Identifier: MIT
// See LICENSE for license information.

#if Configuration

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// Returns the contents of the PEM file at `path`.
///
/// - Parameter path: The path of the file to read.
/// - Throws: An error if the file can't be read as UTF-8 text.
func readPEMFile(atPath path: String) throws -> String {
    try String(contentsOfFile: path, encoding: .utf8)
}

#endif
