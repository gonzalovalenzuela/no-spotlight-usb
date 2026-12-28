// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import AppKit

enum Ejector {
    private static let diskutil = "/usr/sbin/diskutil"

    struct Busy: Error {
        // ES: Programa que bloquea el disco, si macOS lo informa.
        // EN: Program blocking the disk, if macOS reports it.
        let process: String?
    }

    static func eject(_ volume: Volume) async throws {
        do {
            try await FileManager.default.unmountVolume(
                at: volume.url, options: [.allPartitionsAndEjectDisk, .withoutUI])
        } catch {
            let pid = (error as NSError).userInfo[NSFileManagerUnmountDissentingProcessIdentifierErrorKey] as? Int32
            throw Busy(process: pid.map(describe))
        }
    }

    static func forceEject(_ volume: Volume) async throws {
        guard let disk = volume.wholeDisk else { throw CocoaError(.fileNoSuchFile) }
        try await Shell.run(diskutil, "unmountDisk", "force", disk)
        try await Shell.run(diskutil, "eject", disk)
    }

    private static func describe(_ pid: Int32) -> String {
        var path = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        let name = NSRunningApplication(processIdentifier: pid)?.localizedName
            ?? (proc_pidpath(pid, &path, UInt32(path.count)) > 0
                ? URL(fileURLWithPath: String(cString: path)).lastPathComponent : nil)
        return [name, "(PID \(pid))"].compactMap { $0 }.joined(separator: " ")
    }
}
