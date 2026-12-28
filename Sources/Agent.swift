// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

// ES: Se ejecuta al iniciar sesión y en cada montaje: marca los volúmenes USB
//     que no están excluidos.
// EN: Runs at login and on every mount: marks the USB volumes that are not
//     excluded.
enum Agent {
    static func run() -> Int32 {
        var log: [String] = []
        defer { write(log) }

        let excluded: Set<String>
        do {
            excluded = Set(try ExclusionStore.load().map(\.uuid))
        } catch {
            log.append("No se pudo leer la lista de exclusión: \(error.localizedDescription)")
            return 1
        }
        // ES: Con la lista vacía no se toca ningún disco.
        // EN: With an empty list, no disk is touched.
        guard !excluded.isEmpty else {
            log.append("La lista de exclusión está vacía: no se marcó ningún disco.")
            return 0
        }

        var status: Int32 = 0
        for volume in Volume.mountedWritable() where volume.isUSB && !volume.isMarked {
            if let uuid = volume.uuid, excluded.contains(uuid) { continue }
            do {
                try Data().write(to: volume.markerURL, options: .withoutOverwriting)
                log.append("Marcado: \(volume.url.path)")
            } catch {
                log.append("No se pudo marcar \(volume.url.path): \(error.localizedDescription)")
                status = 1
            }
        }
        return status
    }

    // ES: El registro solo conserva la última ejecución.
    // EN: The log only keeps the last run.
    private static func write(_ lines: [String]) {
        let url = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Logs/no-spotlight-usb.log")
        try? lines.map { $0 + "\n" }.joined().write(to: url, atomically: true, encoding: .utf8)
    }
}
