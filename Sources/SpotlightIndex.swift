// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

// ES: Índice que Spotlight creó en una unidad antes de que se marcara. macOS no
//     deja que las apps lo borren: lo hace mdutil, con permisos de administrador.
// EN: Index Spotlight created on a drive before it was marked. macOS does not let
//     apps delete it: mdutil does it, with administrator permission.
enum SpotlightIndex {
    // ES: La ruta llega como argumento y «quoted form» la protege: el nombre de
    //     un USB nunca se interpreta como comando.
    // EN: The path is passed as an argument and "quoted form" protects it: the
    //     name of a USB drive is never interpreted as a command.
    private static let script = """
        on run {volumePath, reason}
            do shell script "/usr/bin/mdutil -X " & quoted form of volumePath with prompt reason with administrator privileges
        end run
        """
    private static let cancelled = "(-128)"

    static func exists(on volume: Volume) -> Bool {
        var info = stat()
        return lstat(volume.url.appendingPathComponent(".Spotlight-V100").path, &info) == 0
    }

    static func delete(on volume: Volume) async throws {
        do {
            try await Shell.run(
                "/usr/bin/osascript", "-e", script, volume.url.path,
                String(localized: "No Spotlight USB borrará el índice de Spotlight de «\(volume.name)»."))
        } catch where error.localizedDescription.contains(cancelled) {
            return
        }
        // ES: mdutil puede terminar sin error aunque no lo haya borrado.
        // EN: mdutil may finish without an error even if it did not delete it.
        guard !exists(on: volume) else {
            throw NSError(domain: "mdutil", code: 1, userInfo: [
                NSLocalizedDescriptionKey: String(localized: "macOS no borró el índice. Reconecta la unidad e inténtalo de nuevo."),
            ])
        }
    }
}
