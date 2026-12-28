// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import AppKit
import Combine
import ServiceManagement
import SwiftUI
import UserNotifications

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var disks: [ExcludedDisk] = []
    @Published private(set) var connected: [Volume] = []
    @Published private(set) var ejecting = Set<Volume.ID>()
    @Published private(set) var agentStatus = SMAppService.Status.notRegistered

    @Published private(set) var isChangingAgent = false
    @Published private(set) var opensAtLogin = false
    @Published private(set) var newVersion: String?
    @Published private(set) var deletingIndex = Set<Volume.ID>()

    private var observers = Set<AnyCancellable>()

    init() {
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.publisher(for: NSWorkspace.didMountNotification)
            .sink { [weak self] _ in Task { await self?.refreshAfterMount() } }
            .store(in: &observers)
        // ES: También al abrir el menú, porque el agente puede marcar más tarde.
        // EN: Also when the menu opens, because the agent may mark later.
        workspace.publisher(for: NSWorkspace.didUnmountNotification)
            .merge(with: NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification),
                   NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification))
            .sink { [weak self] _ in Task { self?.refresh() } }
            .store(in: &observers)
    }

    func load() async {
        do {
            try ExclusionStore.importLegacyIfNeeded()
            disks = try ExclusionStore.load()
        } catch {
            showError(String(localized: "No se pudo leer la lista de discos excluidos"), error)
        }
        refresh()
        do {
            try await LaunchAgent.migrateIfNeeded()
        } catch {
            showError(String(localized: "No se pudo activar"), error)
        }
        refresh()
    }

    func refresh() {
        agentStatus = LaunchAgent.status
        opensAtLogin = LaunchAgent.opensAtLogin
        newVersion = UpdateChecker.available
        if let current = try? ExclusionStore.load() { disks = current }
        let excluded = Set(disks.map(\.uuid))
        connected = Volume.connected().filter { !($0.uuid.map(excluded.contains) ?? false) }
    }

    // ES: Al montar un disco, el agente tarda un momento en marcarlo.
    // EN: When a disk is mounted, the agent takes a moment to mark it.
    func refreshAfterMount() async {
        refresh()
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        refresh()
    }

    func state(of volume: Volume) -> String {
        if ejecting.contains(volume.id) { return String(localized: "Expulsando…") }
        let state = volume.isMarked ? String(localized: "Marcado")
            : volume.isWritable ? String(localized: "Sin marcar") : String(localized: "Solo lectura")
        let free = ByteCountFormatter.string(fromByteCount: volume.freeBytes, countStyle: .file)
        let total = ByteCountFormatter.string(fromByteCount: volume.totalBytes, countStyle: .file)
        return state + " · " + String(localized: "\(free) libres de \(total)")
    }

    // MARK: - Índice / Index

    func canDeleteIndex(of volume: Volume) -> Bool {
        volume.isMarked && volume.isWritable && SpotlightIndex.exists(on: volume)
    }

    func isBusy(_ volume: Volume) -> Bool { ejecting.contains(volume.id) || deletingIndex.contains(volume.id) }

    func deleteIndex(of volume: Volume) async {
        guard !isBusy(volume) else { return }
        deletingIndex.insert(volume.id)
        do {
            try await SpotlightIndex.delete(on: volume)
        } catch {
            showError(String(localized: "No se pudo borrar el índice de «\(volume.name)»"), error)
        }
        deletingIndex.remove(volume.id)
        refresh()
    }

    // MARK: - Versión nueva / New version

    // ES: Revisa cada hora si ya pasó un día desde la última consulta.
    // EN: Every hour, looks at whether a day has passed since the last check.
    func watchForUpdates() async {
        while !Task.isCancelled {
            await checkForUpdates()
            try? await Task.sleep(nanoseconds: 3_600_000_000_000)
        }
    }

    func checkForUpdates() async {
        await UpdateChecker.checkIfDue()
        newVersion = UpdateChecker.available
    }

    // MARK: - Lista / List

    func add(_ urls: [URL]) {
        for url in urls {
            guard let volume = Volume(root: url) else {
                showError(String(localized: "«\(url.lastPathComponent)» no es un disco"),
                          String(localized: "Arrastra el disco completo, no una carpeta ni un archivo."))
                continue
            }
            guard let uuid = volume.uuid else {
                showError(String(localized: "No se puede excluir «\(volume.name)»"),
                          String(localized: "El disco no tiene un UUID que permita reconocerlo."))
                continue
            }
            guard change({ try ExclusionStore.add(ExcludedDisk(uuid: uuid, name: volume.name)) }) else { return }
            if volume.isMarked { offerToUnmark(volume) }
        }
    }

    // ES: Solo cambia la lista; el agente marca el disco en el próximo montaje.
    // EN: Only changes the list; the agent marks the disk on the next mount.
    func remove(_ ids: Set<ExcludedDisk.ID>) {
        _ = change { try ExclusionStore.remove(ids) }
    }

    // ES: Una lista dañada no se sobrescribe: leerla falla antes de guardar.
    // EN: A damaged list is not overwritten: reading it fails before saving.
    private func change(_ operation: () throws -> [ExcludedDisk]) -> Bool {
        do {
            disks = try operation()
            refresh()
            return true
        } catch {
            showError(String(localized: "No se guardó el cambio"), error)
            return false
        }
    }

    private func offerToUnmark(_ volume: Volume) {
        let alert = NSAlert()
        alert.messageText = String(localized: "«\(volume.name)» está marcado para no indexarse")
        alert.informativeText = String(localized: "¿Borrar el archivo \(Volume.markerName) del disco? Spotlight podrá indexarlo cuando lo reconectes.")
        alert.addButton(withTitle: String(localized: "Borrar"))
        alert.addButton(withTitle: String(localized: "Conservar"))
        guard show(alert) == .alertFirstButtonReturn else { return }
        do {
            try FileManager.default.removeItem(at: volume.markerURL)
        } catch {
            showError(String(localized: "No se pudo borrar el archivo"), error)
        }
    }

    // MARK: - Expulsión / Eject

    func eject(_ volume: Volume) async {
        guard !isBusy(volume) else { return }
        ejecting.insert(volume.id)
        defer {
            ejecting.remove(volume.id)
            refresh()
        }

        if Settings.isOn(Settings.cleanKey) {
            let failures = await Task.detached { Cleaner.clean(volume) }.value
            if failures > 0 {
                showError(String(localized: "La limpieza de «\(volume.name)» quedó incompleta"),
                          String(localized: "Elementos que no se pudieron leer o borrar: \(failures)."))
            }
        }
        do {
            try await Ejector.eject(volume)
        } catch {
            guard confirmForce(volume, blockedBy: (error as? Ejector.Busy)?.process) else { return }
            do {
                try await Ejector.forceEject(volume)
            } catch {
                showError(String(localized: "No se pudo expulsar «\(volume.name)»"), error)
                return
            }
        }
        if Settings.isOn(Settings.notifyEjectKey) {
            Notifier.send(String(localized: "«\(volume.name)» expulsado"), String(localized: "Ya puedes retirarlo."))
        }
    }

    private func confirmForce(_ volume: Volume, blockedBy process: String?) -> Bool {
        let reason = process.map { String(localized: "Lo está usando: \($0).") }
            ?? String(localized: "macOS no informó qué programa lo está usando.")
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "«\(volume.name)» está ocupado")
        alert.informativeText = reason + "\n\n"
            + String(localized: "Si fuerzas la expulsión, un archivo a medio copiar puede dañarse.")
        alert.addButton(withTitle: String(localized: "Cancelar"))
        alert.addButton(withTitle: String(localized: "Forzar"))
        return show(alert) == .alertSecondButtonReturn
    }

    // MARK: - Agente y opciones / Agent and options

    // ES: Pendiente de autorización también cuenta como activado por el usuario.
    // EN: Pending approval also counts as turned on by the user.
    var isAgentOn: Bool { agentStatus == .enabled || agentStatus == .requiresApproval }

    func setAgent(_ on: Bool) async {
        guard !isChangingAgent else { return }
        isChangingAgent = true
        do {
            if on { try await LaunchAgent.install() } else { try await LaunchAgent.uninstall() }
        } catch {
            showError(on ? String(localized: "No se pudo activar") : String(localized: "No se pudo desactivar"), error)
        }
        isChangingAgent = false
        await refreshAfterMount()
    }

    func setOpensAtLogin(_ on: Bool) {
        do {
            try LaunchAgent.setOpensAtLogin(on)
        } catch {
            showError(String(localized: "No se guardó el cambio"), error)
        }
        refresh()
    }

    // ES: Devuelve si macOS permite las notificaciones.
    // EN: Returns whether macOS allows notifications.
    func requestNotifications() async -> Bool {
        let allowed = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])) ?? false
        if !allowed {
            showError(String(localized: "macOS no permite las notificaciones"),
                      String(localized: "Autoriza No Spotlight USB en Ajustes del Sistema → Notificaciones."))
        }
        return allowed
    }

    private func showError(_ title: String, _ error: Error) { showError(title, error.localizedDescription) }

    private func showError(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = detail
        _ = show(alert)
    }

    // ES: Sin ventana la app no está activa y el diálogo quedaría detrás.
    // EN: Without a window the app is not active and the dialog would be behind.
    private func show(_ alert: NSAlert) -> NSApplication.ModalResponse {
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal()
    }
}
