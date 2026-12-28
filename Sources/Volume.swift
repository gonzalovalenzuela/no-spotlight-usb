// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import DiskArbitration
import Foundation

struct Volume {
    static let markerName = ".metadata_never_index"

    let url: URL
    let name: String
    let uuid: String?
    let isUSB: Bool

    var markerURL: URL { url.appendingPathComponent(Self.markerName) }
    var isMarked: Bool { FileManager.default.fileExists(atPath: markerURL.path) }

    // ES: nil si la ruta no es la raíz de un volumen local.
    // EN: nil if the path is not the root of a local volume.
    init?(root: URL) {
        let root = root.resolvingSymlinksInPath()
        guard let session = DASessionCreate(kCFAllocatorDefault),
              let disk = DADiskCreateFromVolumePath(kCFAllocatorDefault, session, root as CFURL),
              let info = DADiskCopyDescription(disk) as? [CFString: Any],
              let mountPoint = info[kDADiskDescriptionVolumePathKey] as? URL,
              mountPoint.resolvingSymlinksInPath().path == root.path
        else { return nil }

        url = root
        name = info[kDADiskDescriptionVolumeNameKey] as? String ?? root.lastPathComponent
        isUSB = info[kDADiskDescriptionDeviceProtocolKey] as? String == "USB"
        if let value = info[kDADiskDescriptionVolumeUUIDKey] {
            uuid = CFUUIDCreateString(kCFAllocatorDefault, (value as! CFUUID)) as String
        } else {
            uuid = nil
        }
    }

    // ES: Volúmenes con escritura en /Volumes. Solo dispositivos /dev/disk*:
    //     así no se consultan los volúmenes de red.
    // EN: Writable volumes in /Volumes. Only /dev/disk* devices, so network
    //     volumes are never queried.
    static func mountedWritable() -> [Volume] {
        var list: UnsafeMutablePointer<statfs>?
        let count = getmntinfo_r_np(&list, MNT_NOWAIT)
        guard count > 0, let list else { return [] }
        defer { free(list) }

        return UnsafeBufferPointer(start: list, count: Int(count)).compactMap { entry in
            let path = string(entry.f_mntonname)
            guard string(entry.f_mntfromname).hasPrefix("/dev/disk"),
                  path.hasPrefix("/Volumes/"),
                  entry.f_flags & UInt32(MNT_RDONLY) == 0
            else { return nil }
            return Volume(root: URL(fileURLWithPath: path, isDirectory: true))
        }
    }

    // ES: Convierte un arreglo C de caracteres en String.
    // EN: Converts a C character array into a String.
    private static func string<T>(_ characters: T) -> String {
        withUnsafeBytes(of: characters) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
}
