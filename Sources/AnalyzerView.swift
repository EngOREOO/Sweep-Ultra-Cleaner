import SwiftUI

// MARK: - Disk Analyzer

final class AnalyzerModel: ObservableObject {
    @Published var path: [URL] = [URL(fileURLWithPath: NSHomeDirectory())]
    @Published var items: [(url: URL, size: Int64)] = []
    @Published var loading = false

    var current: URL { path.last! }
    var total: Int64 { items.reduce(0) { $0 + $1.size } }

    func scan() {
        let folder = current
        loading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = DiskScanner.childrenSizes(of: folder)
            DispatchQueue.main.async {
                self.items = Array(result.prefix(40))
                self.loading = false
            }
        }
    }

    func enter(_ url: URL) {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else { return }
        // .app bundles are files for our purposes
        if url.pathExtension == "app" { return }
        path.append(url)
        scan()
    }

    func jump(to index: Int) {
        path = Array(path.prefix(index + 1))
        scan()
    }
}

struct AnalyzerView: View {
    @StateObject private var model = AnalyzerModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Disk Analyzer", subtitle: formatBytes(model.total))

            // breadcrumb
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Array(model.path.enumerated()), id: \.offset) { i, url in
                        Button { model.jump(to: i) } label: {
                            Text(i == 0 ? "Home" : url.lastPathComponent)
                                .font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Theme.card))
                        }
                        .buttonStyle(.plain)
                        if i < model.path.count - 1 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

            HStack {
                Button("Choose folder…") { pickFolder() }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(Theme.accent1.opacity(0.3)))
                Spacer()
            }

            if model.loading {
                Spacer(); HStack { Spacer(); ProgressView("Analyzing…"); Spacer() }; Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(Array(model.items.enumerated()), id: \.offset) { i, item in
                            barRow(item, rank: i)
                        }
                    }
                }
            }
        }
        .onAppear { model.scan() }
    }

    private let barColors: [Color] = [.purple, .cyan, .blue, .pink, .mint, .orange, .indigo, .teal]

    private func barRow(_ item: (url: URL, size: Int64), rank: Int) -> some View {
        let fraction = model.total > 0 ? Double(item.size) / Double(model.total) : 0
        return Button { model.enter(item.url) } label: {
            HStack(spacing: 10) {
                Image(systemName: item.url.pathExtension == "app" ? "app.fill" : (item.url.hasDirectoryPath ? "folder.fill" : "doc.fill"))
                    .foregroundColor(barColors[rank % barColors.count])
                    .frame(width: 18)
                Text(item.url.lastPathComponent)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                Spacer()
                Text(formatBytes(item.size))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.card)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(barColors[rank % barColors.count].opacity(0.25))
                            .frame(width: geo.size.width * fraction)
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .foregroundColor(.white)
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            model.path = [url]
            model.scan()
        }
    }
}
