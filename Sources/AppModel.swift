// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import AppKit
import ServiceManagement

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var disks: [ExcludedDisk] = []
    @Published private(set) var agentStatus = SMAppService.Status.notRegistered

    private let agent = SMAppService.agent(plistName: "local.no-spotlight-usb.agent.plist")
    // ES: Si la lista no se pudo leer, no se permite sobrescribirla.
    // EN: If the list could not be read, it must not be overwritten.
    private var isLoaded = false

    func load() {
        do {
            try ExclusionStore.importLegacyIfNeeded()
            disks = try ExclusionStore.load()
            isLoaded = true
        } catch {
            showError("No se pudo leer la lista de discos excluidos", error.localizedDescription)
        }
        refreshAgent()
    }

    // MARK: - Lista / List

    func add(_ urls: [URL]) {
        for url in urls {
            guard let volume = Volume(root: url) else {
                showError("«\(url.lastPathComponent)» no es un disco", "Arrastra el disco completo, no una carpeta ni un archivo.")
                continue
            }
            guard let uuid = volume.uuid else {
                showError("No se puede excluir «\(volume.name)»", "El disco no tiene un UUID que permita reconocerlo.")
                continue
            }
            if !disks.contains(where: { $0.uuid == uuid }) {
                guard save(disks + [ExcludedDisk(uuid: uuid, name: volume.name)]) else { return }
            }
            if volume.isMarked { offerToUnmark(volume) }
        }
    }

    // ES: Solo cambia la lista; el agente marca el disco en el próximo montaje.
    // EN: Only changes the list; the agent marks the disk on the next mount.
    func remove(_ ids: Set<ExcludedDisk.ID>) {
        _ = save(disks.filter { !ids.contains($0.id) })
    }

    private func save(_ newDisks: [ExcludedDisk]) -> Bool {
        guard isLoaded else {
            showError("No se guardó el cambio", "La lista actual no se pudo leer y no se sobrescribirá:\n\(ExclusionStore.fileURL.path)")
            return false
        }
        do {
            try ExclusionStore.save(newDisks)
            disks = newDisks
            return true
        } catch {
            showError("No se guardó el cambio", error.localizedDescription)
            return false
        }
    }

    private func offerToUnmark(_ volume: Volume) {
        let alert = NSAlert()
        alert.messageText = "«\(volume.name)» está marcado para no indexarse"
        alert.informativeText = "¿Borrar el archivo \(Volume.markerName) del disco? Spotlight podrá indexarlo cuando lo reconectes."
        alert.addButton(withTitle: "Borrar")
        alert.addButton(withTitle: "Conservar")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try FileManager.default.removeItem(at: volume.markerURL)
        } catch {
            showError("No se pudo borrar el archivo", error.localizedDescription)
        }
    }

    // MARK: - Agente / Agent

    // ES: Pendiente de autorización también cuenta como activado por el usuario.
    // EN: Pending approval also counts as turned on by the user.
    var isAgentOn: Bool { agentStatus == .enabled || agentStatus == .requiresApproval }

    func refreshAgent() { agentStatus = agent.status }

    func setAgent(_ on: Bool) {
        do {
            if on { try agent.register() } else { try agent.unregister() }
        } catch where agent.status != .requiresApproval {
            showError(on ? "No se pudo activar" : "No se pudo desactivar", error.localizedDescription)
        } catch {}
        refreshAgent()
    }

    private func showError(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}
