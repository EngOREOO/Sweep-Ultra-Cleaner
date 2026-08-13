import SwiftUI

// MARK: - Uninstaller

final class UninstallerModel: ObservableObject {
    @Published var apps: [AppItem] = []
    @Published var loading = true
    @Published var expanded: UUID?
    @Published var working = false

    func load() {
        loading = true
        DispatchQueue.global(qos: .userInitiated).async {
            var apps = AppScanner.installedApps()
            for i in apps.indices {
                apps[i].size = DiskScanner.size(of: apps[i].url)
            }
            apps.sort { $0.size > $1.size }
            DispatchQueue.main.async {
                self.apps = apps
                self.loading = false
            }
        }
    }

    func loadRelated(for app: AppItem) {
        guard let idx = apps.firstIndex(where: { $0.id == app.id }), apps[idx].related.isEmpty else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            var items = AppScanner.leftovers(for: app)
            for i in items.indices {
                items[i].size = DiskScanner.size(of: items[i].url)
            }
            DispatchQueue.main.async {
                guard let i = self.apps.firstIndex(where: { $0.id == app.id }) else { return }
                self.apps[i].related = items.sorted { $0.size > $1.size }
            }
        }
    }

    func uninstall(_ app: AppItem) {
        working = true
        let selected = app.related.filter(\.selected).map(\.url)
        let urls = [app.url] + selected
        Trash.trash(urls) { bytes in
            self.working = false
            self.apps.removeAll { $0.id == app.id }
            Alerts.send("App uninstalled", "\(app.name) and its leftovers were moved to Trash — \(formatBytes(bytes)) freed.")
        }
    }
}

struct UninstallerView: View {
    @StateObject private var model = UninstallerModel()
    @State private var search = ""
    @State private var confirmApp: AppItem?

    var filtered: [AppItem] {
        search.isEmpty ? model.apps : model.apps.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Uninstaller", subtitle: "\(model.apps.count) apps")
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                TextField("Search apps…", text: $search)
                    .textFieldStyle(.plain)
            }
            .padding(9)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))

            if model.loading {
                Spacer()
                HStack { Spacer(); ProgressView("Scanning applications…"); Spacer() }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filtered) { app in
                            appRow(app)
                        }
                    }
                }
            }
        }
        .onAppear { model.load() }
        .alert("Uninstall \(confirmApp?.name ?? "")?", isPresented: .constant(confirmApp != nil)) {
            Button("Cancel", role: .cancel) { confirmApp = nil }
            Button("Move to Trash", role: .destructive) {
                if let app = confirmApp { model.uninstall(app) }
                confirmApp = nil
            }
        } message: {
            if let app = confirmApp {
                Text("The app and \(app.related.filter(\.selected).count) leftover items (\(formatBytes(app.totalSize))) will be moved to the Trash.")
            }
        }
    }

    private func appRow(_ app: AppItem) -> some View {
        let isOpen = model.expanded == app.id
        return Card {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(nsImage: app.icon)
                        .resizable()
                        .frame(width: 34, height: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.name).font(.system(size: 13, weight: .semibold))
                        Text(app.bundleID).font(.system(size: 10)).foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(formatBytes(app.size))
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary)
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            model.expanded = isOpen ? nil : app.id
                            if !isOpen { model.loadRelated(for: app) }
                        }
                    } label: {
                        Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    Button(role: .destructive) { confirmApp = app } label: {
                        Label("Uninstall", systemImage: "trash")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Theme.danger.opacity(0.2)))
                            .foregroundColor(Theme.danger)
                    }
                    .buttonStyle(.plain)
                    .disabled(model.working)
                }
                if isOpen {
                    Divider().padding(.vertical, 10)
                    if app.related.isEmpty {
                        Text("Scanning leftovers… / none found")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    } else {
                        VStack(spacing: 6) {
                            ForEach(Array(app.related.enumerated()), id: \.element.id) { i, item in
                                HStack(spacing: 8) {
                                    Toggle("", isOn: binding(for: app, item: i))
                                        .toggleStyle(.checkbox)
                                        .labelsHidden()
                                    Image(systemName: item.url.hasDirectoryPath ? "folder" : "doc")
                                        .foregroundColor(.secondary)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.name).font(.system(size: 11, weight: .medium)).lineLimit(1)
                                        Text(item.location).font(.system(size: 9)).foregroundColor(.secondary).lineLimit(1)
                                    }
                                    Spacer()
                                    Text(formatBytes(item.size))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func binding(for app: AppItem, item i: Int) -> Binding<Bool> {
        Binding(
            get: { model.apps.first { $0.id == app.id }?.related[i].selected ?? false },
            set: { new in
                if let ai = model.apps.firstIndex(where: { $0.id == app.id }) {
                    model.apps[ai].related[i].selected = new
                }
            }
        )
    }
}
