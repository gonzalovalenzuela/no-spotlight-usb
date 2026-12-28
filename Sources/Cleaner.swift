// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

// ES: Borra los archivos que macOS deja en discos FAT, exFAT y similares.
// EN: Deletes the files macOS leaves on FAT, exFAT and similar disks.
enum Cleaner {
    private static let systemFolders: Set = [".Spotlight-V100", ".Trashes", ".fseventsd", ".TemporaryItems"]
    private static let appleDoubleMagic = Data([0x00, 0x05, 0x16, 0x07])

    // ES: Devuelve cuántos elementos no se pudieron leer o borrar. Usa fts porque
    //     FileManager omite los «._*». No sigue enlaces ni sale del volumen.
    // EN: Returns how many items could not be read or deleted. Uses fts because
    //     FileManager skips "._*" files. Does not follow links or leave the volume.
    static func clean(_ volume: Volume) -> Int {
        guard volume.isWritable, !volume.isAppleFileSystem, let root = strdup(volume.url.path) else { return 0 }
        defer { free(root) }
        var paths: [UnsafeMutablePointer<CChar>?] = [root, nil]
        guard let tree = fts_open(&paths, FTS_PHYSICAL | FTS_XDEV | FTS_NOCHDIR, nil) else { return 1 }
        defer { fts_close(tree) }

        var failures = 0
        while let entry = fts_read(tree) {
            let path = String(cString: entry.pointee.fts_path)
            let name = (path as NSString).lastPathComponent
            switch Int32(entry.pointee.fts_info) {
            case FTS_D where systemFolders.contains(name):
                fts_set(tree, entry, FTS_SKIP)
            case FTS_F where isMacFile(path, name: name):
                if unlink(path) != 0 { failures += 1 }
            case FTS_DNR, FTS_ERR, FTS_NS:
                failures += 1
            default:
                break
            }
        }
        return failures
    }

    // ES: Un «._*» solo cuenta si su contenido es AppleDouble, no por el nombre.
    // EN: A "._*" file only counts if its content is AppleDouble, not by name.
    private static func isMacFile(_ path: String, name: String) -> Bool {
        if name == ".DS_Store" { return true }
        guard name.hasPrefix("._"), let handle = FileHandle(forReadingAtPath: path) else { return false }
        defer { try? handle.close() }
        return (try? handle.read(upToCount: 4)) == appleDoubleMagic
    }
}
