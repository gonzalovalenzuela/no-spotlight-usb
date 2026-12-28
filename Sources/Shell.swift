// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

enum Shell {
    // ES: Ejecuta una herramienta del sistema; si falla, el error lleva su mensaje.
    // EN: Runs a system tool; if it fails, the error carries its message.
    static func run(_ tool: String, _ arguments: String...) async throws {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let text = String(decoding: try output.fileHandleForReading.readToEnd() ?? Data(), as: UTF8.self)
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw NSError(domain: tool, code: Int(process.terminationStatus), userInfo: [
                NSLocalizedDescriptionKey: text.trimmingCharacters(in: .whitespacesAndNewlines),
            ])
        }
    }
}
