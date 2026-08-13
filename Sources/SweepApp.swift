import SwiftUI
import UserNotifications

// MARK: - Alerts (system notifications)

enum Alerts {
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func send(_ title: String, _ body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
}

// MARK: - App shell

@main
struct SweepApp: App {
    @NSApplicationDelegateAdaptor(SweepDelegate.self) var delegate

    var body: some Scene {
        WindowGroup {
            RootView()
                .frame(minWidth: 860, minHeight: 560)
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unified)
    }
}

final class SweepDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Alerts.requestPermission()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

enum Page: String, CaseIterable, Identifiable {
    case uninstaller = "Uninstaller"
    case analyzer = "Disk Analyzer"
    case cleanup = "Free Up Space"
    case about = "About"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .uninstaller: return "trash.square.fill"
        case .analyzer: return "chart.pie.fill"
        case .cleanup: return "sparkles"
        case .about: return "person.crop.circle.fill"
        }
    }
}

struct RootView: View {
    @State private var page: Page = .uninstaller

    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Theme.accentGradient)
                            .frame(width: 34, height: 34)
                        Image(systemName: "wind")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Sweep").font(.system(size: 17, weight: .bold, design: .rounded))
                        Text("Ultra Cleaner").font(.system(size: 10)).foregroundColor(.secondary)
                    }
                }
                .padding(.bottom, 14)

                ForEach(Page.allCases) { p in
                    Button { page = p } label: {
                        HStack(spacing: 10) {
                            Image(systemName: p.icon)
                                .frame(width: 20)
                            Text(p.rawValue)
                            Spacer()
                        }
                        .font(.system(size: 13, weight: page == p ? .semibold : .regular))
                        .foregroundColor(page == p ? .white : .white.opacity(0.65))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(page == p ? Theme.accent1.opacity(0.35) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(14)
            .frame(minWidth: 200)
        } detail: {
            ZStack {
                Theme.background.ignoresSafeArea()
                Group {
                    switch page {
                    case .uninstaller: UninstallerView()
                    case .analyzer: AnalyzerView()
                    case .cleanup: CleanupView()
                    case .about: AboutView()
                    }
                }
                .padding(22)
            }
        }
        .preferredColorScheme(.dark)
    }
}
