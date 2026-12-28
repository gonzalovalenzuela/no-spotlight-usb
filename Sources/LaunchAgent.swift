// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation
import ServiceManagement

// ES: Instala el agente en ~/Library/LaunchAgents. No se usa SMAppService para
//     registrarlo porque macOS lo ata a la firma exacta de la app: con firma
//     local, cada actualización haría fallar el agente.
// EN: Installs the agent in ~/Library/LaunchAgents. SMAppService is not used to
//     register it because macOS ties it to the exact app signature: with local
//     signing, every update would make the agent fail.
enum LaunchAgent {
    private static let label = "local.no-spotlight-usb"
    private static let launchctl = "/bin/launchctl"
    private static var domain: String { "gui/\(getuid())" }

    static let backgroundArgument = "--background"

    private static let folder = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    private static let plistURL = folder.appendingPathComponent("\(label).plist")
    private static let loginLabel = "\(label).login"
    private static let loginURL = folder.appendingPathComponent("\(loginLabel).plist")

    // ES: Agente que registraba la versión 1.1.0.
    // EN: Agent registered by version 1.1.0.
    private static let previous = SMAppService.agent(plistName: "local.no-spotlight-usb.agent.plist")

    private static func arguments(_ option: String) -> [String] { [Bundle.main.executablePath ?? "", option] }

    // ES: Falso si el archivo no existe o apunta a otra copia de la app.
    // EN: False if the file does not exist or points to another copy of the app.
    private static func isInstalled(_ url: URL, option: String) -> Bool {
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else { return false }
        return plist["ProgramArguments"] as? [String] == arguments(option)
    }

    private static func write(_ plist: [String: Any], to url: URL) throws {
        try checkLocation()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            .write(to: url, options: .atomic)
    }

    // ES: macOS ejecuta la app desde una ruta temporal si sigue en cuarentena.
    // EN: macOS runs the app from a temporary path while it is quarantined.
    private static func checkLocation() throws {
        guard Bundle.main.bundlePath.contains("/AppTranslocation/") else { return }
        throw NSError(domain: label, code: 1, userInfo: [
            NSLocalizedDescriptionKey: String(localized: "Mueve la app a Aplicaciones, quita el bloqueo de macOS y ábrela de nuevo."),
        ])
    }

    // MARK: - Abrir al iniciar sesión / Open at login

    static var opensAtLogin: Bool { isInstalled(loginURL, option: backgroundArgument) }

    // ES: Solo se escribe el archivo: launchd lo lee en el próximo inicio de
    //     sesión. Cargarlo ahora abriría una segunda copia de la app.
    // EN: Only writes the file: launchd reads it at the next login. Loading it
    //     now would open a second copy of the app.
    static func setOpensAtLogin(_ on: Bool) throws {
        guard on else { return try FileManager.default.removeItem(at: loginURL) }
        try write(["Label": loginLabel, "ProgramArguments": arguments(backgroundArgument),
                   "RunAtLoad": true, "LimitLoadToSessionType": "Aqua"], to: loginURL)
    }

    // MARK: - Agente / Agent

    // ES: Un agente de la 1.0, o de una copia movida de lugar, cuenta como apagado.
    // EN: An agent from 1.0, or from a copy that was moved, counts as turned off.
    static var status: SMAppService.Status {
        guard isInstalled(plistURL, option: "--agent") else { return .notRegistered }
        return SMAppService.statusForLegacyPlist(at: plistURL)
    }

    static func migrateIfNeeded() async throws {
        if previous.status == .enabled || previous.status == .requiresApproval { try await install() }
    }

    static func install() async throws {
        try checkLocation()
        try? await previous.unregister()
        try await stop()
        try write(["Label": label, "ProgramArguments": arguments("--agent"),
                   "RunAtLoad": true, "StartOnMount": true], to: plistURL)
        do {
            try await Shell.run(launchctl, "bootstrap", domain, plistURL.path)
        } catch {
            try? FileManager.default.removeItem(at: plistURL)
            throw error
        }
    }

    static func uninstall() async throws {
        try await stop()
        try FileManager.default.removeItem(at: plistURL)
    }

    // ES: launchctl puede volver antes de que el agente termine: se espera hasta 5 s.
    // EN: launchctl may return before the agent ends: waits up to 5 s.
    private static func stop() async throws {
        try? await Shell.run(launchctl, "bootout", "\(domain)/\(label)")
        for _ in 0..<25 {
            do { try await Shell.run(launchctl, "print", "\(domain)/\(label)") } catch { return }
            try await Task.sleep(nanoseconds: 200_000_000)
        }
    }
}
