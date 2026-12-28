// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

struct ExcludedDisk: Codable, Identifiable, Equatable {
    let uuid: String
    let name: String
    var id: String { uuid }
}

// ES: Lista de discos excluidos, guardada en los datos de la app.
// EN: List of excluded disks, stored in the app's data folder.
enum ExclusionStore {
    static var fileURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("No Spotlight USB/excluidos.json")
    }

    // ES: Lista en texto de la versión 1.0.
    // EN: Text list from version 1.0.
    private static var legacyURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/no-spotlight-usb/excluidos.txt")
    }

    // ES: Sin archivo devuelve una lista vacía; si está dañado, lanza un error.
    // EN: Returns an empty list if there is no file; throws if it is damaged.
    static func load() throws -> [ExcludedDisk] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        return try JSONDecoder().decode([ExcludedDisk].self, from: Data(contentsOf: fileURL))
    }

    static func save(_ disks: [ExcludedDisk]) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(disks).write(to: fileURL, options: .atomic)
    }

    // ES: Los cambios parten siempre del archivo, porque la ventana y el agente
    //     pueden modificar la lista. Devuelven la lista resultante.
    // EN: Changes always start from the file, because both the window and the
    //     agent can modify the list. They return the resulting list.
    static func add(_ disk: ExcludedDisk) throws -> [ExcludedDisk] {
        try update { if !$0.contains(where: { $0.uuid == disk.uuid }) { $0.append(disk) } }
    }

    static func remove(_ ids: Set<ExcludedDisk.ID>) throws -> [ExcludedDisk] {
        try update { $0.removeAll { ids.contains($0.id) } }
    }

    private static func update(_ change: (inout [ExcludedDisk]) -> Void) throws -> [ExcludedDisk] {
        var disks = try load()
        change(&disks)
        try save(disks)
        return disks
    }

    // ES: Importa la lista de la 1.0 una sola vez, si aún no hay lista nueva.
    // EN: Imports the 1.0 list only once, if there is no new list yet.
    static func importLegacyIfNeeded() throws {
        let files = FileManager.default
        guard !files.fileExists(atPath: fileURL.path), files.fileExists(atPath: legacyURL.path) else { return }

        var disks: [ExcludedDisk] = []
        for line in try String(contentsOf: legacyURL, encoding: .utf8).split(whereSeparator: \.isNewline) {
            let parts = line.split(maxSplits: 1, whereSeparator: \.isWhitespace)
            guard let first = parts.first, let uuid = UUID(uuidString: String(first))?.uuidString,
                  !disks.contains(where: { $0.uuid == uuid })
            else { continue }
            disks.append(ExcludedDisk(uuid: uuid, name: parts.count > 1 ? String(parts[1]) : uuid))
        }
        try save(disks)
    }
}
