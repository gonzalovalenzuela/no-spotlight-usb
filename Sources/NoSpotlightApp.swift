// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import SwiftUI
import UserNotifications

struct NoSpotlightApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: delegate.model, showWindow: delegate.showWindow)
        } label: {
            Image(nsImage: .menuBarIcon).accessibilityLabel("No Spotlight USB")
        }
    }
}

// ES: La ventana se maneja con AppKit para poder iniciar sin mostrarla.
// EN: The window is handled with AppKit so the app can start without showing it.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    let model = AppModel()
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !CommandLine.arguments.contains(LaunchAgent.backgroundArgument) { showWindow() }
        UNUserNotificationCenter.current().delegate = self
        Task { await model.load() }
        Task { await model.watchForUpdates() }
    }

    // ES: Muestra los avisos también con la ventana al frente.
    // EN: Shows notifications also while the window is in front.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions { .banner }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindow()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // ES: La app solo está en el Dock mientras la ventana está abierta.
    // EN: The app is in the Dock only while the window is open.
    func showWindow() {
        let window = self.window ?? makeWindow()
        self.window = window
        NSApp.setActivationPolicy(.regular)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: ContentView(model: model)))
        window.title = "No Spotlight USB"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.setContentSize(NSSize(width: 520, height: 780))
        window.center()
        window.setFrameAutosaveName("main")
        return window
    }
}

private struct MenuContent: View {
    @ObservedObject var model: AppModel
    let showWindow: () -> Void

    var body: some View {
        if model.connected.isEmpty { Text("No hay otros USB conectados") }
        ForEach(model.connected) { volume in
            Menu(volume.name) {
                Text(model.state(of: volume))
                Button("Expulsar") { Task { await model.eject(volume) } }
                    .disabled(model.isBusy(volume))
                if model.canDeleteIndex(of: volume) {
                    Button("Borrar índice…") { Task { await model.deleteIndex(of: volume) } }
                        .disabled(model.isBusy(volume))
                }
            }
        }
        Divider()
        AgentToggle(model: model)
        Button("Abrir ventana…", action: showWindow)
        if let version = model.newVersion {
            Link("Versión \(version) disponible…", destination: UpdateChecker.pageURL)
        }
        Divider()
        Button("Salir") { NSApp.terminate(nil) }
    }
}

struct AgentToggle: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Toggle("Activar", isOn: Binding(get: { model.isAgentOn }, set: { on in Task { await model.setAgent(on) } }))
            .disabled(model.isChangingAgent)
    }
}

private extension NSImage {
    // ES: Pendrive con el ojo cerrado recortado; macOS le da el color de la barra.
    // EN: USB stick with the closed eye cut out; macOS gives it the bar color.
    static let menuBarIcon: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            NSBezierPath(roundedRect: NSRect(x: 6, y: 11.5, width: 6, height: 5.5), xRadius: 1, yRadius: 1).fill()
            NSBezierPath(roundedRect: NSRect(x: 3.5, y: 1, width: 11, height: 11), xRadius: 2.5, yRadius: 2.5).fill()

            let eye = NSBezierPath()
            eye.move(to: NSPoint(x: 5.6, y: 7.9))
            eye.curve(to: NSPoint(x: 12.4, y: 7.9), controlPoint1: NSPoint(x: 7.2, y: 5), controlPoint2: NSPoint(x: 10.8, y: 5))
            eye.move(to: NSPoint(x: 9, y: 5.7))
            eye.line(to: NSPoint(x: 9, y: 3.9))
            eye.lineWidth = 1.3
            eye.lineCapStyle = .round
            NSGraphicsContext.current?.compositingOperation = .destinationOut
            eye.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }()
}
