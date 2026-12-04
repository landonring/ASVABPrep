import SwiftUI

/// Builds a Word Knowledge prompt with the word under test underlined, so the
/// reader never has to guess which word the question is about.
enum QuestionText {
    static func stem(_ question: Question) -> AttributedString {
        let source = question.prompt as NSString
        guard let target = question.target, !target.isEmpty else { return AttributedString(question.prompt) }
        let found = source.range(of: target, options: .caseInsensitive)
        guard found.location != NSNotFound else { return AttributedString(question.prompt) }

        var result = AttributedString(source.substring(to: found.location))
        var word = AttributedString(source.substring(with: found))
        word.underlineStyle = .single
        word.foregroundColor = Theme.accent
        result += word
        result += AttributedString(source.substring(from: found.location + found.length))
        return result
    }
}

struct StatTile: View {
    let label: String
    let value: String
    var note: String?
    var tint: Color = Theme.text

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(Theme.secondary)
            Text(value)
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let note {
                Text(note)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.panel)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.stroke, lineWidth: 1)
        )
    }
}

struct ProgressRing: View {
    let value: Double
    var size: CGFloat = 132
    var lineWidth: CGFloat = 11
    var tint: Color = Theme.accent
    var caption: String?

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.07), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(value, 0), 1))
                .stroke(
                    AngularGradient(colors: [tint.opacity(0.65), tint], center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: value)
            VStack(spacing: 2) {
                Text("\(Int((min(max(value, 0), 1)) * 100))%")
                    .font(.system(size: size * 0.24, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)
                if let caption {
                    Text(caption)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.secondary)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

struct SubtestChip: View {
    let info: SubtestInfo
    var tint: Color = Theme.accent

    var body: some View {
        Text(info.abbr)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundStyle(tint)
            .frame(width: 28, height: 20)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(tint.opacity(0.16))
            )
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var tint: Color = Theme.text

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Theme.secondary)
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(tint)
        }
    }
}

struct BulletList: View {
    let items: [String]
    var tint: Color = Theme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Circle()
                        .fill(tint)
                        .frame(width: 5, height: 5)
                        .padding(.top, 6)
                    Text(item)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.text.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct EmptyHint: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(Theme.secondary)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.text)
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(Theme.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
    }
}

struct SourceNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10.5))
            .foregroundStyle(Theme.secondary.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
    }
}

func clockString(_ seconds: Int) -> String {
    let s = max(seconds, 0)
    return String(format: "%d:%02d", s / 60, s % 60)
}
