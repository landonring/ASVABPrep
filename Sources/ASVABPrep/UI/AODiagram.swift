import SwiftUI

/// A piece placed on the canvas in normalized 0...1 coordinates.
struct PlacedPiece {
    var shape: String
    var rect: CGRect
    var rotation: Double
    var mirrored: Bool
}

/// Builds the four answer pictures for an Assembling Objects item: the correct
/// join plus three near misses (mirror, rotated piece, and a gap).
enum AOVariants {
    /// The four answer pictures in display order, with the correct assembly
    /// rotated into the position named by the question's answer index.
    static func choices(for question: Question, spec: FigureSpec) -> [[PlacedPiece]] {
        let variants = options(for: spec)
        var rest = Array(variants.dropFirst())
        rest.insert(variants[0], at: min(max(question.answer, 0), 3))
        return rest
    }

    static func options(for spec: FigureSpec) -> [[PlacedPiece]] {
        let base = layout(spec)
        var variants: [[PlacedPiece]] = [base]
        var seen: Set<String> = [signature(base)]

        func add(_ pieces: [PlacedPiece]) {
            let key = signature(pieces)
            guard !seen.contains(key) else { return }
            seen.insert(key)
            variants.append(pieces)
        }

        // Mirroring a square, circle, rhombus, triangle, half circle or arc
        // changes nothing, and a quarter turn leaves a square, circle or
        // rhombus unchanged. Only apply a transform that visibly changes the
        // piece, or two answer choices would show the same picture and one of
        // them would be marked wrong.
        if base.contains(where: { canMirror($0.shape) }) {
            add(mirroredAll(base))
        }
        for index in base.indices {
            if canRotate(base[index].shape) {
                add(rotated(base, index: index))
            }
            if canMirror(base[index].shape) {
                add(mirroredPiece(base, index: index))
            }
            add(shiftedPiece(base, index: index, by: 0.16))
            add(shiftedPiece(base, index: index, by: -0.16))
        }

        var offset = 0.10
        while variants.count < 4 && offset < 0.5 {
            add(shiftedAll(base, by: offset))
            add(shiftedAll(base, by: -offset))
            offset += 0.10
        }
        return Array(variants.prefix(4))
    }

    /// Shapes whose mirror image is the same drawing.
    private static let mirrorSymmetric: Set<String> = [
        "square", "circle", "rhombus", "triangle", "halfCircle", "arc"
    ]
    /// Shapes that look the same after a quarter turn.
    private static let quarterTurnSymmetric: Set<String> = ["square", "circle", "rhombus"]

    private static func canMirror(_ shape: String) -> Bool { !mirrorSymmetric.contains(shape) }
    private static func canRotate(_ shape: String) -> Bool { !quarterTurnSymmetric.contains(shape) }

    /// Stable description of what is actually drawn. Rotation is reduced by the
    /// shape's own symmetry and a mirror is ignored on symmetric shapes, so two
    /// variants that render the same picture cannot be kept as different answers.
    static func signature(_ pieces: [PlacedPiece]) -> String {
        pieces.map { piece -> String in
            var rotation = ((piece.rotation.truncatingRemainder(dividingBy: 360)) + 360)
                .truncatingRemainder(dividingBy: 360)
            if piece.shape == "circle" { rotation = 0 }
            if quarterTurnSymmetric.contains(piece.shape) {
                rotation = rotation.truncatingRemainder(dividingBy: 90)
            }
            let rect = String(format: "%.3f,%.3f,%.3f,%.3f",
                              piece.rect.minX, piece.rect.minY,
                              piece.rect.width, piece.rect.height)
            let angle = Int(rotation.rounded())
            let mirrored = piece.mirrored && !mirrorSymmetric.contains(piece.shape)
            return "\(piece.shape)|\(rect)|\(angle)|\(mirrored ? 1 : 0)"
        }.joined(separator: ";")
    }

    private static func mirroredAll(_ pieces: [PlacedPiece]) -> [PlacedPiece] {
        pieces.map { piece in
            var copy = piece
            copy.mirrored.toggle()
            copy.rect.origin.x = 1 - copy.rect.maxX
            return copy
        }
    }

    private static func mirroredPiece(_ pieces: [PlacedPiece], index: Int) -> [PlacedPiece] {
        guard pieces.indices.contains(index) else { return pieces }
        var copy = pieces
        copy[index].mirrored.toggle()
        copy[index].rect.origin.x = 1 - copy[index].rect.maxX
        return copy
    }

    private static func rotated(_ pieces: [PlacedPiece], index: Int) -> [PlacedPiece] {
        guard pieces.indices.contains(index) else { return pieces }
        var copy = pieces
        copy[index].rotation += 90
        return copy
    }

    private static func shiftedPiece(_ pieces: [PlacedPiece], index: Int, by dx: Double) -> [PlacedPiece] {
        guard pieces.indices.contains(index) else { return pieces }
        var copy = pieces
        copy[index].rect.origin.x += dx
        if copy[index].rect.maxX > 1 { copy[index].rect.origin.x -= 2 * dx }
        if copy[index].rect.minX < 0 { copy[index].rect.origin.x += 2 * dx }
        return copy
    }

    private static func shiftedAll(_ pieces: [PlacedPiece], by dx: Double) -> [PlacedPiece] {
        pieces.map { piece in
            var copy = piece
            copy.rect.origin.x += dx
            if copy.rect.maxX > 1 { copy.rect.origin.x -= 2 * dx }
            if copy.rect.minX < 0 { copy.rect.origin.x += 2 * dx }
            return copy
        }
    }

    private static func layout(_ spec: FigureSpec) -> [PlacedPiece] {
        let pieces = spec.pieces.prefix(2)
        let total = pieces.reduce(0) { $0 + $1.size }
        let scale = min(0.86 / max(total, 0.1), 0.7)
        var result: [PlacedPiece] = []

        for (index, piece) in pieces.enumerated() {
            let side = piece.size * scale
            var origin = CGPoint(x: 0.5 - side / 2, y: 0.5 - side / 2)
            switch spec.layout {
            case "stacked":
                if pieces.count == 2 {
                    origin.y = index == 0 ? 0.5 - side - 0.01 : 0.5 + 0.01
                }
            case "offset":
                origin = index == 0
                    ? CGPoint(x: 0.5 - side, y: 0.5 - side * 0.55)
                    : CGPoint(x: 0.5 + side * 0.04, y: 0.5 - side * 0.45)
            default:
                if pieces.count == 2 {
                    origin.x = index == 0 ? 0.5 - side - 0.01 : 0.5 + 0.01
                }
            }
            result.append(PlacedPiece(
                shape: piece.shape,
                rect: CGRect(origin: origin, size: CGSize(width: side, height: side)),
                rotation: piece.rotation ?? 0,
                mirrored: piece.mirrored ?? false
            ))
        }
        return result
    }
}

struct AOFigure: View {
    let pieces: [PlacedPiece]
    var tint: Color = Theme.accent

    var body: some View {
        Canvas { context, size in
            for piece in pieces {
                let rect = CGRect(
                    x: piece.rect.minX * size.width,
                    y: piece.rect.minY * size.height,
                    width: piece.rect.width * size.width,
                    height: piece.rect.height * size.height
                )
                var path = shapePath(piece.shape, in: rect)
                var transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
                transform = transform.rotated(by: CGFloat(piece.rotation) * .pi / 180)
                if piece.mirrored { transform = transform.scaledBy(x: -1, y: 1) }
                transform = transform.translatedBy(x: -rect.midX, y: -rect.midY)
                path = path.applying(transform)

                context.fill(path, with: .color(tint.opacity(0.18)))
                context.stroke(path, with: .color(tint), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
            }
        }
    }

    private func shapePath(_ shape: String, in rect: CGRect) -> Path {
        var path = Path()
        switch shape {
        case "triangle":
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        case "wedge":
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.closeSubpath()
        case "circle":
            path.addEllipse(in: rect)
        case "halfCircle":
            path.addArc(center: CGPoint(x: rect.midX, y: rect.maxY),
                        radius: rect.width / 2,
                        startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            path.closeSubpath()
        case "notchedSquare":
            let notch = rect.width * 0.28
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - notch))
            path.addLine(to: CGPoint(x: rect.maxX - notch, y: rect.maxY - notch))
            path.addLine(to: CGPoint(x: rect.maxX - notch, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        case "lShape":
            let leg = rect.width * 0.42
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX + leg, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX + leg, y: rect.maxY - leg))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - leg))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        case "rhombus":
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
        case "arc":
            path.addArc(center: CGPoint(x: rect.midX, y: rect.maxY),
                        radius: rect.width / 2,
                        startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        default:
            path.addRect(rect)
        }
        return path
    }
}

struct AOChoice: View {
    let index: Int
    let pieces: [PlacedPiece]
    let selected: Bool
    var revealed: Bool = false
    var correct: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                AOFigure(pieces: pieces)
                    .frame(height: 86)
                Text(["A", "B", "C", "D"][min(index, 3)])
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(selected ? Theme.accent : Theme.secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? Theme.accentSoft : Theme.panelRaised.opacity(0.5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(revealed && correct ? Theme.success : (selected ? Theme.accent : Theme.stroke),
                            lineWidth: selected || (revealed && correct) ? 1.6 : 1)
            )
            .overlay(alignment: .topTrailing) {
                if revealed && correct {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.success)
                        .padding(6)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(revealed ? 0.95 : 1)
    }
}
