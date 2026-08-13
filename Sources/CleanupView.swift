import SwiftUI

// MARK: - Free Up Space (recommendations)

struct CleanupTarget: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let icon: String
    let url: URL
    var size: Int64 = 0
    var cleaning = false
    var done = false
}

final class CleanupModel: ObservableObject {
    @Published var targets: [CleanupTarget] = []
    @Published var diskFree: Int64 = 0
    @Published var diskTotal: Int64 = 0

    init() {
        let home = NSHomeDirectory()
        targets = [
            CleanupTarget(title: "User Caches", detail: "~/Library/Caches — safe to clear, apps rebuild them",
                          icon: "tray.full.fill", url: URL(fileURLWithPath: home + "/Library/Caches")),
            CleanupTarget(title: "User Logs", detail: "~/Library/Logs — old diagnostic logs",
                          icon: "doc.text.fill", url: URL(fileURLWithPath: home + "/Library/Logs")),
            CleanupTarget(title: "Trash", detail: "Empty the Trash permanently",
                          icon: "trash.fill", url: URL(fileURLWithPath: home + "/.Trash")),
            CleanupTarget(title: "Xcode Derived Data", detail: "Build products from past projects",
                          icon: "hammer.fill", url: URL(fileURLWithPath: home + "/Library/Developer/Xcode/DerivedData")),
            CleanupTarget(title: "iOS Device Backups", detail: "Old iPhone/iPad backups in iTunes/Finder",
                          icon: "iphone", url: URL(fileURLWithPath: home + "/Library/Application Support/MobileSync/Backup")),
            CleanupTarget(title: "Homebrew Cache", detail: "Downloaded bottles and build cache",
                          icon: "mug.fill", url: URL(fileURLWithPath: home + "/Library/Caches/Homebrew")),
        ]
    }

    func refresh() {
        if let v = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            diskFree = Int64(v.volumeAvailableCapacityForImportantUsage ?? 0)
            diskTotal = Int64(v.volumeTotalCapacity ?? 0)
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let sizes = self.targets.map { DiskScanner.size(of: $0.url) }
            DispatchQueue.main.async {
                for i in self.targets.indices { self.targets[i].size = sizes[i] }
            }
        }
    }

    var totalCleanable: Int64 { targets.reduce(0) { $0 + $1.size } }

    func clean(_ target: CleanupTarget) {
        guard let i = targets.firstIndex(where: { $0.id == target.id }) else { return }
        targets[i].cleaning = true
        DispatchQueue.global(qos: .userInitiated).async {
            // Trash the *contents* of the folder, not the folder itself.
            let contents = (try? FileManager.default.contentsOfDirectory(
                at: target.url, includingPropertiesForKeys: nil, options: [])) ?? []
            let bytes = contents.reduce(Int64(0)) { $0 + DiskScanner.size(of: $1) }
            NSWorkspace.shared.recycle(contents) { _, error in
                DispatchQueue.main.async {
                    guard let idx = self.targets.firstIndex(where: { $0.id == target.id }) else { return }
                    self.targets[idx].cleaning = false
                    if error == nil {
                        self.targets[idx].done = true
                        self.targets[idx].size = 0
                        Alerts.send("Cleanup finished", "\(target.title): \(formatBytes(bytes)) moved to Trash.")
                    } else {
                        Alerts.send("Cleanup failed", "\(target.title): \(error!.localizedDescription)")
                    }
                    self.refresh()
                }
            }
        }
    }
}

struct CleanupView: View {
    @StateObject private var model = CleanupModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Free Up Space", subtitle: "\(formatBytes(model.totalCleanable)) cleanable")

            // disk gauge
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Macintosh HD").font(.system(size: 13, weight: .semibold))
                        Spacer()
                        Text("\(formatBytes(model.diskFree)) free of \(formatBytes(model.diskTotal))")
                            .font(.system(size: 11)).foregroundColor(.secondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.08))
                            Capsule()
                                .fill(Theme.accentGradient)
                                .frame(width: model.diskTotal > 0
                                       ? geo.size.width * CGFloat(model.diskTotal - model.diskFree) / CGFloat(model.diskTotal)
                                       : 0)
                        }
                    }
                    .frame(height: 8)
                }
            }

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(model.targets) { t in
                        Card {
                            HStack(spacing: 12) {
                                Image(systemName: t.icon)
                                    .font(.system(size: 16))
                                    .foregroundStyle(Theme.accentGradient)
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t.title).font(.system(size: 13, weight: .semibold))
                                    Text(t.detail).font(.system(size: 10)).foregroundColor(.secondary).lineLimit(1)
                                }
                                Spacer()
                                Text(t.done ? "Cleaned" : formatBytes(t.size))
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .foregroundColor(t.done ? .green : .secondary)
                                if t.cleaning {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Button { model.clean(t) } label: {
                                        Text("Clean")
                                            .font(.system(size: 11, weight: .semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Capsule().fill(t.size > 0 ? Theme.accent1.opacity(0.35) : Color.white.opacity(0.06)))
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(t.size == 0)
                                }
                            }
                        }
                    }
                }
            }
        }
        .foregroundColor(.white)
        .onAppear { model.refresh() }
    }
}
