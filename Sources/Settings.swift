// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

// ES: Opciones compartidas por la ventana y el agente. Apagadas por defecto.
// EN: Options shared by the window and the agent. Off by default.
enum Settings {
    static let askKey = "askForNewDisks"
    static let notifyKey = "notifyWhenMarked"
    static let notifyEjectKey = "notifyWhenEjected"
    static let cleanKey = "cleanOnEject"
    static let updatesKey = "checkForUpdates"

    static func isOn(_ key: String) -> Bool { UserDefaults.standard.bool(forKey: key) }
}
