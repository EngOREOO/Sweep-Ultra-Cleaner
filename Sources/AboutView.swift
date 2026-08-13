import SwiftUI

// MARK: - About (author accounts)

struct AboutView: View {
    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Theme.accentGradient)
                    .frame(width: 88, height: 88)
                    .shadow(color: Theme.accent1.opacity(0.5), radius: 20)
                Image(systemName: "wind")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
            }
            Text("Sweep").font(.system(size: 28, weight: .bold, design: .rounded))
            Text("Ultra Cleaner for macOS — v1.0")
                .foregroundColor(.secondary)

            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ahmed Hany (EngOREOO)")
                        .font(.system(size: 15, weight: .semibold))
                    link("GitHub", "github.com/EngOREOO", "chevron.left.forwardslash.chevron.right", "https://github.com/EngOREOO")
                    link("LinkedIn", "linkedin.com/in/codebyoreoo", "briefcase.fill", "https://www.linkedin.com/in/codebyoreoo/")
                    link("Facebook", "facebook.com/hanyohnana", "person.2.fill", "https://web.facebook.com/hanyohnana")
                    link("Email", "ahmed.hany.off@gmail.com", "envelope.fill", "mailto:ahmed.hany.off@gmail.com")
                }
            }
            .frame(maxWidth: 420)
            Spacer()
            Text("Everything Sweep deletes goes to the Trash first — nothing is gone until you empty it.")
                .font(.system(size: 10))
                .foregroundColor(.secondary)
            Spacer().frame(height: 8)
        }
        .frame(maxWidth: .infinity)
        .foregroundColor(.white)
    }

    private func link(_ label: String, _ value: String, _ icon: String, _ url: String) -> some View {
        Button {
            if let u = URL(string: url) { NSWorkspace.shared.open(u) }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon).frame(width: 20).foregroundStyle(Theme.accentGradient)
                Text(label).font(.system(size: 12, weight: .medium))
                Spacer()
                Text(value).font(.system(size: 11)).foregroundColor(.secondary)
                Image(systemName: "arrow.up.right").font(.system(size: 9)).foregroundColor(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
