// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import ServiceManagement
import SwiftUI

struct ContentView: View {
    @ObservedObject var model: AppModel
    @State private var selection = Set<ExcludedDisk.ID>()
    @State private var isTargeted = false
    @AppStorage(Settings.askKey) private var asksForNewDisks = false
    @AppStorage(Settings.notifyKey) private var notifies = false
    @AppStorage(Settings.notifyEjectKey) private var notifiesEject = false
    @AppStorage(Settings.updatesKey) private var checksForUpdates = false
    @AppStorage(Settings.cleanKey) private var cleansOnEject = false

    var body: some View {
        VStack(spacing: 0) {
            header
            content
        }
        .frame(minWidth: 440, minHeight: 700)
        .tint(.brand)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 72, height: 72)
                .accessibilityHidden(true)
            Text(verbatim: "No Spotlight USB").font(.title2.bold())
            Spacer()
            AgentToggle(model: model).toggleStyle(.switch).tint(.green)
        }
        .foregroundStyle(.white)
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(LinearGradient(colors: [.brand, .brandDark], startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.agentStatus == .requiresApproval {
                HStack {
                    Text("Falta autorizarlo en Ajustes del Sistema.").foregroundStyle(.secondary)
                    Button("Abrir Ajustes", action: SMAppService.openSystemSettingsLoginItems)
                }
            }

            Text("Discos excluidos").font(.headline)
            excludedList
            HStack {
                Text(model.disks.isEmpty
                     ? "Con la lista vacía no se marca ningún disco."
                     : "Los demás discos USB se marcan para que Spotlight no los indexe.")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Quitar", action: removeSelection).disabled(selection.isEmpty)
            }

            Text("USB conectados").font(.headline)
            connectedList

            Toggle("Abrir al iniciar sesión", isOn: Binding(get: { model.opensAtLogin }, set: model.setOpensAtLogin))
            Toggle("Preguntar con discos nuevos", isOn: $asksForNewDisks)
            Toggle("Avisar al marcar un disco", isOn: notificationBinding($notifies))
            Toggle("Avisar al expulsar", isOn: notificationBinding($notifiesEject))
            Toggle("Limpiar archivos de macOS al expulsar", isOn: $cleansOnEject)
                .help("Borra los archivos «._*» y «.DS_Store». No actúa en discos APFS ni HFS+.")
            HStack {
                Toggle("Buscar versiones nuevas", isOn: $checksForUpdates)
                    .help("Consulta GitHub una vez al día mientras la app está abierta. No descarga nada.")
                    .onChange(of: checksForUpdates) { _ in Task { await model.checkForUpdates() } }
                Spacer()
                if let version = model.newVersion {
                    Link("Versión \(version) disponible…", destination: UpdateChecker.pageURL)
                }
            }
        }
        .padding()
    }

    private var excludedList: some View {
        List(model.disks, selection: $selection) { disk in
            VStack(alignment: .leading) {
                Text(disk.name)
                Text(verbatim: "UID: \(disk.uuid)").font(.caption).foregroundStyle(.secondary)
            }
        }
        .onDeleteCommand(perform: removeSelection)
        .overlay {
            if model.disks.isEmpty { placeholder("Arrastra aquí los discos que Spotlight sí debe indexar") }
        }
        .overlay { border(isHighlighted: isTargeted) }
        .dropDestination(for: URL.self) { urls, _ in
            // ES: Se difiere para que los diálogos no bloqueen el arrastre.
            // EN: Deferred so that dialogs do not block the drag session.
            Task { model.add(urls) }
            return true
        } isTargeted: { isTargeted = $0 }
    }

    private var connectedList: some View {
        List(model.connected) { volume in
            HStack {
                VStack(alignment: .leading) {
                    Text(volume.name)
                    Text(model.state(of: volume)).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Group {
                    if model.canDeleteIndex(of: volume) {
                        Button("Borrar índice…") { Task { await model.deleteIndex(of: volume) } }
                            .help("Borra el índice que Spotlight dejó en la unidad. macOS pide permisos de administrador.")
                    }
                    Button("Expulsar") { Task { await model.eject(volume) } }
                }
                .disabled(model.isBusy(volume))
            }
        }
        .frame(height: 130)
        .overlay {
            if model.connected.isEmpty { placeholder("No hay otros USB conectados") }
        }
        .overlay { border(isHighlighted: false) }
    }

    private func placeholder(_ text: LocalizedStringKey) -> some View {
        Text(text).foregroundStyle(.secondary).allowsHitTesting(false)
    }

    private func border(isHighlighted: Bool) -> some View {
        RoundedRectangle(cornerRadius: 6)
            .stroke(isHighlighted ? Color.brand : Color(nsColor: .separatorColor), lineWidth: isHighlighted ? 3 : 1)
            .allowsHitTesting(false)
    }

    private func removeSelection() {
        model.remove(selection)
        selection.removeAll()
    }

    // ES: macOS pide el permiso solo al encender la opción.
    // EN: macOS asks for permission only when the option is turned on.
    private func notificationBinding(_ option: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { option.wrappedValue }, set: { on in
            guard on else { return option.wrappedValue = false }
            Task { option.wrappedValue = await model.requestNotifications() }
        })
    }
}

private extension Color {
    // ES: Los mismos violetas del ícono.
    // EN: The same purples as the icon.
    static let brand = Color(red: 0.53, green: 0.36, blue: 0.96)
    static let brandDark = Color(red: 0.28, green: 0.16, blue: 0.71)
}
