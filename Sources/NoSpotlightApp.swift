// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import ServiceManagement
import SwiftUI

struct NoSpotlightApp: App {
    var body: some Scene {
        Window("No Spotlight USB", id: "main") { ContentView() }
            .defaultSize(width: 440, height: 380)
    }
}

struct ContentView: View {
    @StateObject private var model = AppModel()
    @State private var selection = Set<ExcludedDisk.ID>()
    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Activar", isOn: Binding(get: { model.isAgentOn }, set: model.setAgent))
                .toggleStyle(.switch)
            if model.agentStatus == .requiresApproval {
                HStack {
                    Text("Falta autorizarlo en Ajustes del Sistema.").foregroundStyle(.secondary)
                    Button("Abrir Ajustes", action: SMAppService.openSystemSettingsLoginItems)
                }
            }

            Text("Discos excluidos").font(.headline)
            diskList
            HStack {
                Text(model.disks.isEmpty
                     ? "Con la lista vacía no se marca ningún disco."
                     : "Los demás discos USB se marcan para que Spotlight no los indexe.")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Quitar", action: removeSelection).disabled(selection.isEmpty)
            }
        }
        .padding()
        .frame(minWidth: 400, minHeight: 300)
        .onAppear(perform: model.load)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshAgent()
        }
    }

    private var diskList: some View {
        List(model.disks, selection: $selection) { disk in
            VStack(alignment: .leading) {
                Text(disk.name)
                Text(disk.uuid).font(.caption).foregroundStyle(.secondary)
            }
        }
        .onDeleteCommand(perform: removeSelection)
        .overlay {
            if model.disks.isEmpty {
                Text("Arrastra aquí los discos que Spotlight sí debe indexar")
                    .foregroundStyle(.secondary).allowsHitTesting(false)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 6)
                .stroke(isTargeted ? Color.accentColor : Color(nsColor: .separatorColor), lineWidth: isTargeted ? 3 : 1)
                .allowsHitTesting(false)
        }
        .dropDestination(for: URL.self) { urls, _ in
            // ES: Se difiere para que los diálogos no bloqueen el arrastre.
            // EN: Deferred so that dialogs do not block the drag session.
            Task { model.add(urls) }
            return true
        } isTargeted: { isTargeted = $0 }
    }

    private func removeSelection() {
        model.remove(selection)
        selection.removeAll()
    }
}
