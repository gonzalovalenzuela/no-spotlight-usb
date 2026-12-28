// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import DiskArbitration
import Foundation

struct Volume: Identifiable, Sendable {
    static let markerName = ".metadata_never_index"

    let url: URL
    let name: String
    let uuid: String?
    let isWritable: Bool
    let freeBytes: Int64
    let totalBytes: Int64
    // ES: USB o lector SD integrado.
    // EN: USB or built-in SD reader.
    let isExternalMedia: Bool
    // ES: APFS y HFS+ guardan los metadatos de macOS sin archivos «._*».
    // EN: APFS and HFS+ store macOS metadata without "._*" files.
    let isAppleFileSystem: Bool
    // ES: Disco completo que contiene el volumen, por ejemplo «disk8».
    // EN: Whole disk that contains the volume, for example "disk8".
    let wholeDisk: String?

    var id: String { url.path }
    var markerURL: URL { url.appendingPathComponent(Self.markerName) }
    var isMarked: Bool { FileManager.default.fileExists(atPath: markerURL.path) }

    func mark() throws { try Data().write(to: markerURL, options: .withoutOverwriting) }

    // ES: nil si la ruta no es la raíz de un volumen local.
    // EN: nil if the path is not the root of a local volume.
    init?(root: URL) {
        let root = root.resolvingSymlinksInPath()
        var stats = statfs()
        guard let session = DASessionCreate(kCFAllocatorDefault),
              let disk = DADiskCreateFromVolumePath(kCFAllocatorDefault, session, root as CFURL),
              let info = DADiskCopyDescription(disk) as? [CFString: Any],
              let mountPoint = info[kDADiskDescriptionVolumePathKey] as? URL,
              mountPoint.resolvingSymlinksInPath().path == root.path,
              statfs(root.path, &stats) == 0
        else { return nil }

        url = root
        name = info[kDADiskDescriptionVolumeNameKey] as? String ?? root.lastPathComponent
        isWritable = stats.f_flags & UInt32(MNT_RDONLY) == 0
        freeBytes = Int64(stats.f_bavail) * Int64(stats.f_bsize)
        totalBytes = Int64(stats.f_blocks) * Int64(stats.f_bsize)
        isAppleFileSystem = ["apfs", "hfs"].contains(Self.string(stats.f_fstypename))
        isExternalMedia = ["USB", "Secure Digital"]
            .contains(info[kDADiskDescriptionDeviceProtocolKey] as? String)
        wholeDisk = DADiskCopyWholeDisk(disk).flatMap(DADiskCopyDescription)
            .flatMap { ($0 as? [CFString: Any])?[kDADiskDescriptionMediaBSDNameKey] as? String }
        if let value = info[kDADiskDescriptionVolumeUUIDKey] {
            uuid = CFUUIDCreateString(kCFAllocatorDefault, (value as! CFUUID)) as String
        } else {
            uuid = nil
        }
    }

    // ES: Unidades USB y SD montadas en /Volumes. Solo dispositivos /dev/disk*:
    //     así no se consultan los volúmenes de red.
    // EN: USB and SD drives mounted in /Volumes. Only /dev/disk* devices, so
    //     network volumes are never queried.
    static func connected() -> [Volume] {
        var list: UnsafeMutablePointer<statfs>?
        let count = getmntinfo_r_np(&list, MNT_NOWAIT)
        guard count > 0, let list else { return [] }
        defer { free(list) }

        return UnsafeBufferPointer(start: list, count: Int(count)).compactMap { entry in
            let path = string(entry.f_mntonname)
            guard string(entry.f_mntfromname).hasPrefix("/dev/disk"), path.hasPrefix("/Volumes/"),
                  let volume = Volume(root: URL(fileURLWithPath: path, isDirectory: true)),
                  volume.isExternalMedia
            else { return nil }
            return volume
        }
    }

    // ES: Convierte un arreglo C de caracteres en String.
    // EN: Converts a C character array into a String.
    private static func string<T>(_ characters: T) -> String {
        withUnsafeBytes(of: characters) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
}
