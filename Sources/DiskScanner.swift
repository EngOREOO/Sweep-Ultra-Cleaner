import AppKit

// MARK: - Disk scanning engine

enum DiskScanner {
    /// Recursive on-disk (allocated) size of a file, folder, or .app bundle.
    static func size(of url: URL) -> Int64 {
        let keys: [URLResourceKey] = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        guard let enumerator = FileManager.default.enumerator(
            at: url, includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles], errorHandler: { _, _ in true }
        ) else {
            return (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize.map(Int64.init) ?? 0
        }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            guard let v = try? file.resourceValues(forKeys: Set(keys)) else { continue }
            if v.isRegularFile == true {
                total += Int64(v.totalFileAllocatedSize ?? v.fileAllocatedSize ?? 0)
            }
        }
        return total
    }

    /// Immediate children of a folder with their sizes, biggest first.
    static func childrenSizes(of folder: URL) -> [(url: URL, size: Int64)] {
        guard let children = try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
        ) else { return [] }
        return children
            .map { (url: $0, size: size(of: $0)) }
            .sorted { $0.size > $1.size }
    }
}

// MARK: - Installed apps + leftovers

struct RelatedItem: Identifiable {
    let id = UUID()
    let url: URL
    var size: Int64 = 0
    var selected = true

    var name: String { url.lastPathComponent }
    var location: String { url.deletingLastPathComponent().path.replacingOccurrences(of: NSHomeDirectory(), with: "~") }
}

struct AppItem: Identifiable {
    let id = UUID()
    let url: URL
    let name: String
    let bundleID: String
    let icon: NSImage
    var size: Int64 = 0
    var related: [RelatedItem] = []

    var totalSize: Int64 { size + related.filter(\.selected).reduce(0) { $0 + $1.size } }
}

enum AppScanner {
    static func installedApps() -> [AppItem] {
        let dirs = [URL(fileURLWithPath: "/Applications"),
                    URL(fileURLWithPath: NSHomeDirectory() + "/Applications")]
        var apps: [AppItem] = []
        for dir in dirs {
            guard let items = try? FileManager.default.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
            ) else { continue }
            for url in items where url.pathExtension == "app" {
                let bundle = Bundle(url: url)
                let name = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent
                apps.append(AppItem(
                    url: url,
                    name: name,
                    bundleID: bundle?.bundleIdentifier ?? "",
                    icon: NSWorkspace.shared.icon(forFile: url.path)
                ))
            }
        }
        return apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Standard leftover locations for an app, matched by bundle id and app name.
    static func leftovers(for app: AppItem) -> [RelatedItem] {
        let home = NSHomeDirectory()
        let L = home + "/Library"
        let name = app.name
        let id = app.bundleID

        var candidates: [URL] = [
            URL(fileURLWithPath: "\(L)/Application Support/\(name)"),
            URL(fileURLWithPath: "\(L)/Application Support/\(id)"),
            URL(fileURLWithPath: "\(L)/Caches/\(id)"),
            URL(fileURLWithPath: "\(L)/Caches/\(name)"),
            URL(fileURLWithPath: "\(L)/Containers/\(id)"),
            URL(fileURLWithPath: "\(L)/HTTPStorages/\(id)"),
            URL(fileURLWithPath: "\(L)/WebKit/\(id)"),
            URL(fileURLWithPath: "\(L)/Saved Application State/\(id).savedState"),
            URL(fileURLWithPath: "\(L)/Logs/\(name)"),
            URL(fileURLWithPath: "\(L)/Logs/DiagnosticReports", isDirectory: true), // filtered below
            URL(fileURLWithPath: "/Library/Application Support/\(name)"),
        ]
        // Preference plist + LaunchAgents + preference panes fragments
        candidates.append(URL(fileURLWithPath: "\(L)/Preferences/\(id).plist"))

        var found: [URL] = []
        let fm = FileManager.default
        for c in candidates {
            if !id.isEmpty || !c.lastPathComponent.hasSuffix(".plist") {
                if fm.fileExists(atPath: c.path) { found.append(c) }
            }
        }
        // Glob-style matches: LaunchAgents, Group Containers, crash reports
        found += globMatches(in: "\(L)/LaunchAgents", matching: id)
        found += globMatches(in: "\(L)/Group Containers", matching: id)
        found += globMatches(in: "\(L)/Logs/DiagnosticReports", matching: name)

        var seen = Set<String>()
        return found.filter { seen.insert($0.path).inserted }.map { RelatedItem(url: $0) }
    }

    private static func globMatches(in dir: String, matching token: String) -> [URL] {
        guard !token.isEmpty,
              let items = try? FileManager.default.contentsOfDirectory(atPath: dir) else { return [] }
        return items
            .filter { $0.localizedCaseInsensitiveContains(token) }
            .map { URL(fileURLWithPath: dir + "/" + $0) }
    }
}

// MARK: - Trash

enum Trash {
    /// Moves items to the Trash (recoverable). Returns bytes freed.
    static func trash(_ urls: [URL], completion: @escaping (Int64) -> Void) {
        let bytes = urls.reduce(0) { $0 + DiskScanner.size(of: $1) }
        NSWorkspace.shared.recycle(urls) { _, error in
            DispatchQueue.main.async {
                completion(error == nil ? bytes : 0)
            }
        }
    }
}
