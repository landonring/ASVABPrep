import SwiftUI

enum Theme {
    static let background = Color(red: 0.043, green: 0.055, blue: 0.086)
    static let panel = Color(red: 0.075, green: 0.094, blue: 0.137)
    static let panelRaised = Color(red: 0.102, green: 0.129, blue: 0.184)
    static let stroke = Color.white.opacity(0.07)
    static let text = Color(red: 0.906, green: 0.929, blue: 0.969)
    static let secondary = Color(red: 0.588, green: 0.647, blue: 0.737)
    /// The app wears the colour of the branch in the profile. It is set once at
    /// launch and again whenever the branch changes, before the views rebuild.
    nonisolated(unsafe) static var accent = Branch.navy.accent
    static var accentSoft: Color { accent.opacity(0.16) }
    static let success = Color(red: 0.247, green: 0.725, blue: 0.314)
    static let warning = Color(red: 0.824, green: 0.6, blue: 0.133)
    static let danger = Color(red: 0.973, green: 0.318, blue: 0.286)
    static let gold = Color(red: 0.949, green: 0.702, blue: 0.286)

    static let fast = Animation.easeOut(duration: 0.18)
}

/// Service colours, bright enough to read on the dark surface and far enough
/// apart that a glance tells you which branch the app is set to.
extension Branch {
    /// Kept as components so `--self-check` can prove the palette is distinct
    /// and readable without a running window.
    var accentRGB: (r: Double, g: Double, b: Double) {
        switch self {
        case .army: return (0.62, 0.78, 0.38)
        case .armyGuard: return (0.50, 0.70, 0.42)
        case .navy: return (0.345, 0.651, 1.0)
        case .airForce: return (0.42, 0.80, 0.98)
        case .airGuard: return (0.30, 0.78, 0.78)
        case .marines: return (0.95, 0.45, 0.30)
        case .coastGuard: return (0.99, 0.70, 0.22)
        case .spaceForce: return (0.62, 0.58, 0.99)
        }
    }

    var accent: Color {
        let c = accentRGB
        return Color(red: c.r, green: c.g, blue: c.b)
    }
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
