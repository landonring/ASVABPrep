import SwiftUI

enum Theme {
    static let background = Color(red: 0.043, green: 0.055, blue: 0.086)
    static let panel = Color(red: 0.075, green: 0.094, blue: 0.137)
    static let panelRaised = Color(red: 0.102, green: 0.129, blue: 0.184)
    static let stroke = Color.white.opacity(0.07)
    static let text = Color(red: 0.906, green: 0.929, blue: 0.969)
    static let secondary = Color(red: 0.588, green: 0.647, blue: 0.737)
    static let accent = Color(red: 0.345, green: 0.651, blue: 1.0)
    static let accentSoft = Color(red: 0.345, green: 0.651, blue: 1.0).opacity(0.16)
    static let success = Color(red: 0.247, green: 0.725, blue: 0.314)
    static let warning = Color(red: 0.824, green: 0.6, blue: 0.133)
    static let danger = Color(red: 0.973, green: 0.318, blue: 0.286)
    static let gold = Color(red: 0.949, green: 0.702, blue: 0.286)

    static let fast = Animation.easeOut(duration: 0.18)
}

extension View {
    func panel(padding: CGFloat = 18, radius: CGFloat = 14) -> some View {
        self
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Theme.panel)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 1)
            )
    }

    func cardHover() -> some View {
        modifier(HoverHighlight())
    }
}

private struct HoverHighlight: ViewModifier {
    @State private var hovering = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(hovering ? Theme.panelRaised : Theme.panel)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(hovering ? Theme.accent.opacity(0.35) : Theme.stroke, lineWidth: 1)
            )
            .onHover { hovering = $0 }
            .animation(Theme.fast, value: hovering)
    }
}

struct SectionHeading: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.text)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
            }
        }
    }
}

struct Tag: View {
    let text: String
    var color: Color = Theme.accent

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.4)
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(color.opacity(0.14))
            )
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.black.opacity(0.85))
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(tint.opacity(configuration.isPressed ? 0.75 : 1))
            )
            .contentShape(Rectangle())
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Theme.panelRaised.opacity(configuration.isPressed ? 0.7 : 1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 1)
            )
            .contentShape(Rectangle())
    }
}
