import SwiftUI

// MARK: - Theme

enum Theme {
    static let bgTop = Color(red: 0.07, green: 0.07, blue: 0.12)
    static let bgBottom = Color(red: 0.04, green: 0.05, blue: 0.10)
    static let card = Color.white.opacity(0.06)
    static let cardBorder = Color.white.opacity(0.09)
    static let accent1 = Color(red: 0.45, green: 0.35, blue: 1.00) // violet
    static let accent2 = Color(red: 0.20, green: 0.80, blue: 1.00) // cyan
    static let danger = Color(red: 1.00, green: 0.35, blue: 0.40)

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accent1, accent2], startPoint: .leading, endPoint: .trailing)
    }

    static var background: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1))
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String = ""
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
            Spacer()
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
        }
        .foregroundColor(.white)
    }
}

func formatBytes(_ bytes: Int64) -> String {
    if bytes <= 0 { return "0 KB" }
    let units = ["B", "KB", "MB", "GB", "TB"]
    let i = min(Int(log2(Double(bytes)) / 10), units.count - 1)
    let v = Double(bytes) / pow(1024.0, Double(i))
    return String(format: v >= 100 ? "%.0f %@" : "%.1f %@", v, units[i])
}
