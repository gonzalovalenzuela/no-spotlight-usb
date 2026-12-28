// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

// ES: Se ejecuta al iniciar sesión y en cada montaje: marca las unidades USB y
//     SD que no están excluidas.
// EN: Runs at login and on every mount: marks the USB and SD drives that are
//     not excluded.
enum Agent {
    private static let answerTimeout: CFTimeInterval = 120

    static func run() -> Int32 {
        var log: [String] = []
        var status: Int32 = 0
        var handled = Set<Volume.ID>()
        defer { write(log) }

        // ES: Se repite por si se montó otra unidad mientras había una pregunta
        //     en pantalla: launchd no inicia un segundo agente.
        // EN: Repeats in case another drive was mounted while a question was on
        //     screen: launchd does not start a second agent.
        while true {
            let excluded: Set<String>
            do {
                excluded = Set(try ExclusionStore.load().map(\.uuid))
            } catch {
                log.append(String(localized: "No se pudo leer la lista de exclusión: \(error.localizedDescription)"))
                return 1
            }
            // ES: Con la lista vacía no se toca ningún disco.
            // EN: With an empty list, no disk is touched.
            guard !excluded.isEmpty else {
                log.append(String(localized: "La lista de exclusión está vacía: no se marcó ningún disco."))
                return status
            }

            let next = Volume.connected().first { volume in
                volume.isWritable && !volume.isMarked && !handled.contains(volume.id)
                    && !(volume.uuid.map(excluded.contains) ?? false)
            }
            guard let volume = next else { return status }
            handled.insert(volume.id)

            do {
                switch Settings.isOn(Settings.askKey) ? ask(volume) : .mark {
                case .mark:
                    try volume.mark()
                    log.append(String(localized: "Marcado: \(volume.url.path)"))
                    if Settings.isOn(Settings.notifyKey) { notify(volume) }
                case .exclude(let uuid):
                    _ = try ExclusionStore.add(ExcludedDisk(uuid: uuid, name: volume.name))
                    log.append(String(localized: "Excluido: \(volume.url.path)"))
                case .nothing:
                    log.append(String(localized: "Sin respuesta, no se tocó: \(volume.url.path)"))
                }
            } catch {
                log.append(String(localized: "No se pudo procesar \(volume.url.path): \(error.localizedDescription)"))
                status = 1
            }
        }
    }

    private enum Answer {
        case mark, exclude(uuid: String), nothing
    }

    private static func ask(_ volume: Volume) -> Answer {
        // ES: Sin UUID no se puede excluir, solo marcar o dejarlo como está.
        // EN: Without a UUID it cannot be excluded, only marked or left as is.
        let alternate = volume.uuid == nil ? String(localized: "Ahora no") : String(localized: "Excluir")
        var response: CFOptionFlags = 0
        let error = CFUserNotificationDisplayAlert(
            answerTimeout, kCFUserNotificationPlainAlertLevel, nil, nil, nil,
            String(localized: "Disco nuevo: «\(volume.name)»") as CFString,
            String(localized: "Marcar: Spotlight no lo indexará. Excluir: Spotlight podrá indexarlo.") as CFString,
            String(localized: "Marcar") as CFString, alternate as CFString, nil, &response)
        guard error == 0 else { return .nothing }

        switch response & 0x3 {
        case kCFUserNotificationDefaultResponse: return .mark
        case kCFUserNotificationAlternateResponse: return volume.uuid.map(Answer.exclude) ?? .nothing
        default: return .nothing
        }
    }

    // ES: Se espera el envío porque el proceso termina enseguida.
    // EN: Waits for delivery because the process ends right after.
    private static func notify(_ volume: Volume) {
        let sent = DispatchSemaphore(value: 0)
        Notifier.send(String(localized: "«\(volume.name)» marcado"), String(localized: "Spotlight no lo indexará.")) {
            sent.signal()
        }
        _ = sent.wait(timeout: .now() + 5)
    }

    // ES: El registro solo conserva la última ejecución.
    // EN: The log only keeps the last run.
    private static func write(_ lines: [String]) {
        let url = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Logs/no-spotlight-usb.log")
        try? lines.map { $0 + "\n" }.joined().write(to: url, atomically: true, encoding: .utf8)
    }
}
