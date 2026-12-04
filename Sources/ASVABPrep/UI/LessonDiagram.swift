import SwiftUI

/// Draws the diagram attached to a lesson. Every kind is generated from the
/// numbers in the lesson, so a diagram never disagrees with its example.
struct LessonDiagram: View {
    let spec: VisualSpec
    var tint: Color = Theme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title = spec.title, !title.isEmpty {
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.secondary)
            }
            Canvas { context, size in
                draw(&context, size)
            }
            .frame(height: 128)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.panelRaised.opacity(0.35))
            )
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.stroke, lineWidth: 1)
        )
    }

    // MARK: - Drawing helpers

    private func draw(_ context: inout GraphicsContext, _ size: CGSize) {
        let w = size.width
        let h = size.height
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * h) }
        func stroke(_ path: Path, _ color: Color = Theme.stroke, _ width: CGFloat = 1.2) {
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineJoin: .round))
        }
        func fill(_ path: Path, _ color: Color) {
            context.fill(path, with: .color(color))
        }
        func label(_ text: String, _ x: Double, _ y: Double, _ color: Color = Theme.secondary, _ fontSize: CGFloat = 9.5) {
            context.draw(Text(text).font(.system(size: fontSize)).foregroundStyle(color), at: pt(x, y), anchor: .center)
        }
        func circle(_ center: CGPoint, _ radius: CGFloat, _ color: Color, fillIt: Bool = false, width: CGFloat = 1.4) {
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            let path = Path(ellipseIn: rect)
            if fillIt { fill(path, color.opacity(0.18)) }
            stroke(path, color, width)
        }

        switch spec.kind {
        case "fraction":
            let num = max(spec.value(0, default: 1), 0)
            let den = max(spec.value(1, default: 2), 1)
            let left = 0.08, right = 0.92, top = 0.34, height = 0.22
            for index in 0..<Int(den) {
                let segW = (right - left) / den
                let rect = CGRect(x: (left + segW * Double(index)) * w, y: top * h,
                                  width: segW * w, height: height * h)
                let path = Path(rect)
                if Double(index) < num { fill(path, tint.opacity(0.35)) }
                stroke(path, Theme.stroke)
            }
            let outer = Path(CGRect(x: left * w, y: top * h, width: (right - left) * w, height: height * h))
            stroke(outer, Theme.text.opacity(0.5), 1.4)
            label(spec.label(0) ?? "\(Int(num)) shaded", 0.5, 0.24, Theme.text)
            label(spec.label(1) ?? "\(Int(den)) equal parts", 0.5, 0.66, Theme.secondary)

        case "percentBar":
            let percent = min(max(spec.value(0, default: 50), 0), 100)
            let left = 0.08, right = 0.92, top = 0.38, height = 0.2
            let track = Path(CGRect(x: left * w, y: top * h, width: (right - left) * w, height: height * h))
            fill(track, Theme.stroke.opacity(0.5))
            let filledWidth = (right - left) * percent / 100
            if filledWidth > 0 {
                fill(Path(CGRect(x: left * w, y: top * h, width: filledWidth * w, height: height * h)),
                     tint.opacity(0.4))
            }
            stroke(track, Theme.text.opacity(0.35), 1.2)
            label("0", left, top + 0.16)
            label("50", 0.5, top + 0.16)
            label("100", right, top + 0.16)
            label(spec.label(0) ?? "\(Int(percent))%", left + filledWidth / 2, top - 0.1, Theme.text, 11)

        case "numberLine":
            let low = spec.value(0, default: 0)
            let high = spec.value(1, default: 10)
            let step = max(spec.value(2, default: 1), 0.0001)
            let y = 0.55
            var line = Path()
            line.move(to: pt(0.08, y))
            line.addLine(to: pt(0.92, y))
            stroke(line, Theme.text.opacity(0.45), 1.4)
            var value = low
            var index = 0
            while value <= high + 0.0001 && index < 12 {
                let x = 0.08 + (0.84 * (value - low) / max(high - low, 0.0001))
                var tick = Path()
                tick.move(to: pt(x, y - 0.06))
                tick.addLine(to: pt(x, y + 0.06))
                stroke(tick, Theme.secondary, 1.2)
                label(spec.label(index) ?? String(format: "%g", value), x, y + 0.15)
                value += step
                index += 1
            }

        case "rightTriangle":
            let a = spec.value(0, default: 3)
            let b = spec.value(1, default: 4)
            let hyp = (a * a + b * b).squareRoot()
            let origin = pt(0.14, 0.82)
            let corner = pt(0.14, 0.24)
            let far = pt(0.82, 0.82)
            var triangle = Path()
            triangle.move(to: origin)
            triangle.addLine(to: corner)
            triangle.addLine(to: far)
            triangle.closeSubpath()
            fill(triangle, tint.opacity(0.14))
            stroke(triangle, tint, 1.8)
            var rightAngle = Path()
            rightAngle.move(to: pt(0.14, 0.72))
            rightAngle.addLine(to: pt(0.24, 0.72))
            rightAngle.addLine(to: pt(0.24, 0.82))
            stroke(rightAngle, Theme.secondary, 1.1)
            label(spec.label(0) ?? String(format: "%g", a), 0.10, 0.53)
            label(spec.label(1) ?? String(format: "%g", b), 0.48, 0.90)
            label(spec.label(2) ?? String(format: "c = %g", hyp), 0.54, 0.44, Theme.text)

        case "circle":
            let radius = spec.value(0, default: 6)
            let center = pt(0.5, 0.52)
            let r = min(w, h) * 0.30
            circle(center, r, tint, fillIt: true, width: 1.8)
            var radiusLine = Path()
            radiusLine.move(to: center)
            radiusLine.addLine(to: CGPoint(x: center.x + r, y: center.y))
            stroke(radiusLine, Theme.text.opacity(0.6), 1.2)
            label(spec.label(0) ?? "r = \(Int(radius))", 0.68, 0.40, Theme.text)
            label("area = πr²", 0.5, 0.88)

        case "lever":
            let loadArm = max(spec.value(0, default: 2), 0.1)
            let effortArm = max(spec.value(1, default: 8), 0.1)
            let total = loadArm + effortArm
            let fulcrumX = 0.10 + 0.80 * (effortArm / total)
            let beamY = 0.62
            var beam = Path()
            beam.move(to: pt(0.08, beamY))
            beam.addLine(to: pt(0.92, beamY))
            stroke(beam, Theme.text.opacity(0.6), 2.2)
            var triangle = Path()
            triangle.move(to: pt(fulcrumX, beamY + 0.02))
            triangle.addLine(to: pt(fulcrumX - 0.055, beamY + 0.20))
            triangle.addLine(to: pt(fulcrumX + 0.055, beamY + 0.20))
            triangle.closeSubpath()
            fill(triangle, Theme.secondary.opacity(0.5))
            label("fulcrum", fulcrumX, beamY + 0.28)
            var loadArrow = Path()
            loadArrow.move(to: pt(0.10, beamY - 0.18))
            loadArrow.addLine(to: pt(0.10, beamY - 0.01))
            stroke(loadArrow, Theme.danger, 1.8)
            label(spec.label(0) ?? "load", 0.10, beamY - 0.28, Theme.danger)
            var effortArrow = Path()
            effortArrow.move(to: pt(0.90, beamY + 0.20))
            effortArrow.addLine(to: pt(0.90, beamY + 0.01))
            stroke(effortArrow, Theme.success, 1.8)
            label(spec.label(1) ?? "effort", 0.90, beamY + 0.30, Theme.success)
            label("load arm \(Int(loadArm)) ft · effort arm \(Int(effortArm)) ft", 0.5, 0.16)

        case "pulley":
            let ropes = max(spec.value(0, default: 2), 1)
            var ceiling = Path()
            ceiling.move(to: pt(0.15, 0.16))
            ceiling.addLine(to: pt(0.85, 0.16))
            stroke(ceiling, Theme.text.opacity(0.5), 2)
            let count = Int(ropes)
            for index in 0..<count {
                let x = 0.5 + (Double(index) - Double(count - 1) / 2) * 0.16
                circle(pt(x, 0.36), min(w, h) * 0.055, tint, fillIt: true)
                var rope = Path()
                rope.move(to: pt(x, 0.16))
                rope.addLine(to: pt(x, 0.42))
                stroke(rope, Theme.stroke, 1.1)
            }
            var loadLine = Path()
            loadLine.move(to: pt(0.5, 0.42))
            loadLine.addLine(to: pt(0.5, 0.74))
            stroke(loadLine, Theme.text.opacity(0.45), 1.2)
            fill(Path(CGRect(x: 0.40 * w, y: 0.74 * h, width: 0.20 * w, height: 0.13 * h)), Theme.warning.opacity(0.35))
            stroke(Path(CGRect(x: 0.40 * w, y: 0.74 * h, width: 0.20 * w, height: 0.13 * h)), Theme.warning, 1.2)
            label(spec.label(0) ?? "\(count) supporting ropes", 0.5, 0.93)

        case "gear":
            let teethA = max(spec.value(0, default: 12), 1)
            let teethB = max(spec.value(1, default: 36), 1)
            let rA = min(w, h) * 0.14
            let rB = min(w, h) * 0.26
            let centerA = CGPoint(x: w * 0.30, y: h * 0.55)
            let centerB = CGPoint(x: w * 0.68, y: h * 0.55)
            drawGear(&context, center: centerA, radius: rA, teeth: Int(teethA / 3) + 6, tint: tint)
            drawGear(&context, center: centerB, radius: rB, teeth: Int(teethB / 3) + 8, tint: Theme.gold)
            label(spec.label(0) ?? "\(Int(teethA)) teeth", 0.24, 0.90, Theme.accent)
            label(spec.label(1) ?? "\(Int(teethB)) teeth", 0.74, 0.90, Theme.gold)

        case "circuit":
            let parallel = (spec.label(0) ?? "series").lowercased().contains("parallel")
            var loop = Path()
            loop.move(to: pt(0.20, 0.30))
            loop.addLine(to: pt(0.80, 0.30))
            loop.addLine(to: pt(0.80, 0.74))
            loop.addLine(to: pt(0.20, 0.74))
            loop.closeSubpath()
            stroke(loop, Theme.text.opacity(0.55), 1.6)
            // Battery on the left leg
            var cell = Path()
            cell.move(to: pt(0.20, 0.46))
            cell.addLine(to: pt(0.15, 0.46))
            cell.move(to: pt(0.20, 0.56))
            cell.addLine(to: pt(0.15, 0.56))
            stroke(cell, Theme.accent, 2.2)
            label("source", 0.12, 0.68, Theme.secondary, 8.5)
            if parallel {
                var branch = Path()
                branch.move(to: pt(0.50, 0.30))
                branch.addLine(to: pt(0.50, 0.74))
                stroke(branch, Theme.text.opacity(0.55), 1.6)
                fill(Path(CGRect(x: 0.36 * w, y: 0.28 * h, width: 0.10 * w, height: 0.06 * h)), Theme.warning.opacity(0.5))
                fill(Path(CGRect(x: 0.56 * w, y: 0.28 * h, width: 0.10 * w, height: 0.06 * h)), Theme.warning.opacity(0.5))
                label("each branch sees the full voltage", 0.5, 0.90)
            } else {
                fill(Path(CGRect(x: 0.42 * w, y: 0.27 * h, width: 0.16 * w, height: 0.06 * h)), Theme.warning.opacity(0.5))
                label("one path, same current everywhere", 0.5, 0.90)
            }

        case "incline":
            let angle = spec.value(0, default: 30)
            var ramp = Path()
            ramp.move(to: pt(0.10, 0.80))
            ramp.addLine(to: pt(0.86, 0.80))
            ramp.addLine(to: pt(0.86, 0.26))
            ramp.closeSubpath()
            fill(ramp, tint.opacity(0.12))
            stroke(ramp, tint, 1.6)
            var arc = Path()
            arc.addArc(center: pt(0.10, 0.80), radius: min(w, h) * 0.20,
                       startAngle: .degrees(0), endAngle: .degrees(-angle), clockwise: true)
            stroke(arc, Theme.gold, 1.4)
            label(spec.label(0) ?? "\(Int(angle))°", 0.24, 0.70, Theme.gold)
            label("height", 0.88, 0.53)
            label("run", 0.48, 0.86)

        case "hydraulic":
            let small = max(spec.value(0, default: 2), 0.1)
            let large = max(spec.value(1, default: 10), 0.1)
            let ratio = min(small / large, 1)
            fill(Path(CGRect(x: 0.12 * w, y: 0.42 * h, width: 0.12 * w, height: (0.34 * ratio + 0.06) * h)),
                 tint.opacity(0.30))
            stroke(Path(CGRect(x: 0.12 * w, y: 0.42 * h, width: 0.12 * w, height: (0.34 * ratio + 0.06) * h)),
                   tint, 1.3)
            fill(Path(CGRect(x: 0.66 * w, y: 0.30 * h, width: 0.20 * w, height: 0.24 * h)),
                 tint.opacity(0.30))
            stroke(Path(CGRect(x: 0.66 * w, y: 0.30 * h, width: 0.20 * w, height: 0.24 * h)), tint, 1.3)
            var fluid = Path()
            fluid.move(to: pt(0.24, 0.68))
            fluid.addLine(to: pt(0.76, 0.54))
            stroke(fluid, Theme.accent.opacity(0.6), 2)
            label(spec.label(0) ?? "\(Int(small)) in²", 0.18, 0.86)
            label(spec.label(1) ?? "\(Int(large)) in²", 0.76, 0.22)
            label("force multiplies by \(String(format: "%.1f", large / small))", 0.5, 0.92, Theme.text)

        case "wave":
            var sine = Path()
            let steps = 80
            for index in 0...steps {
                let t = Double(index) / Double(steps)
                let x = 0.08 + 0.84 * t
                let y = 0.55 - sin(t * .pi * 4) * 0.18
                if index == 0 { sine.move(to: pt(x, y)) } else { sine.addLine(to: pt(x, y)) }
            }
            stroke(sine, tint, 2)
            var axis = Path()
            axis.move(to: pt(0.06, 0.55))
            axis.addLine(to: pt(0.94, 0.55))
            stroke(axis, Theme.stroke, 1)
            label(spec.label(0) ?? "wavelength", 0.30, 0.86)
            label(spec.label(1) ?? "amplitude", 0.86, 0.30)

        case "atom":
            let protons = max(spec.value(0, default: 6), 1)
            let neutrons = max(spec.value(1, default: 6), 0)
            circle(pt(0.5, 0.52), min(w, h) * 0.13, Theme.gold, fillIt: true, width: 1.6)
            label("p⁺ \(Int(protons)) · n⁰ \(Int(neutrons))", 0.5, 0.76, Theme.text, 8.5)
            for angle in stride(from: 0.0, to: 360.0, by: 120.0) {
                let radians = angle * .pi / 180
                let center = CGPoint(x: w * 0.5 + CGFloat(cos(radians)) * min(w, h) * 0.30,
                                     y: h * 0.52 + CGFloat(sin(radians)) * min(w, h) * 0.30)
                circle(center, 3.4, Theme.accent, fillIt: true, width: 0)
            }
            label(spec.label(1) ?? "electrons on the outer shell", 0.5, 0.90)

        case "cell":
            let blob = Path(roundedRect: CGRect(x: 0.16 * w, y: 0.20 * h, width: 0.68 * w, height: 0.58 * h),
                            cornerRadius: 26)
            fill(blob, tint.opacity(0.10))
            stroke(blob, tint, 1.6)
            circle(pt(0.44, 0.48), min(w, h) * 0.10, Theme.gold, fillIt: true)
            label("nucleus", 0.44, 0.62, Theme.secondary, 8.5)
            circle(pt(0.68, 0.58), 4, Theme.accent, fillIt: true, width: 0)
            label(spec.label(1) ?? "membrane", 0.50, 0.83)

        case "scale":
            let inches = spec.value(0, default: 1)
            let miles = spec.value(1, default: 25)
            var bar = Path()
            bar.move(to: pt(0.12, 0.52))
            bar.addLine(to: pt(0.88, 0.52))
            stroke(bar, Theme.text.opacity(0.5), 2)
            for index in 0...4 {
                let x = 0.12 + 0.19 * Double(index)
                var tick = Path()
                tick.move(to: pt(x, 0.46))
                tick.addLine(to: pt(x, 0.58))
                stroke(tick, Theme.secondary, 1.1)
                label("\(Int(Double(index) * miles))", x, 0.68)
            }
            label(spec.label(0) ?? "\(Int(inches)) in = \(Int(miles)) mi", 0.5, 0.30, Theme.text)
            label("miles", 0.5, 0.86, Theme.secondary, 8.5)

        case "areaGrid":
            let rows = max(Int(spec.value(0, default: 3)), 1)
            let cols = max(Int(spec.value(1, default: 4)), 1)
            let unit = min(0.66 * w / Double(cols), 0.52 * h / Double(rows))
            let originX = w * 0.5 - unit * Double(cols) / 2
            let originY = h * 0.52 - unit * Double(rows) / 2
            for row in 0..<rows {
                for col in 0..<cols {
                    let rect = CGRect(x: originX + Double(col) * unit, y: originY + Double(row) * unit,
                                      width: unit, height: unit)
                    fill(Path(rect), tint.opacity(0.16))
                    stroke(Path(rect), tint.opacity(0.8), 1)
                }
            }
            label(spec.label(0) ?? "\(rows) × \(cols) = \(rows * cols)", 0.5, 0.90, Theme.text)

        case "angles":
            let degrees = min(max(spec.value(0, default: 90), 1), 179)
            let vertex = pt(0.18, 0.76)
            var base = Path()
            base.move(to: vertex)
            base.addLine(to: pt(0.88, 0.76))
            stroke(base, Theme.text.opacity(0.6), 1.8)
            let radians = -degrees * .pi / 180
            let length = min(w, h) * 0.62
            let end = CGPoint(x: vertex.x + CGFloat(cos(radians)) * length,
                              y: vertex.y + CGFloat(sin(radians)) * length)
            var ray = Path()
            ray.move(to: vertex)
            ray.addLine(to: end)
            stroke(ray, tint, 1.8)
            var arc = Path()
            arc.addArc(center: vertex, radius: min(w, h) * 0.22,
                       startAngle: .degrees(0), endAngle: .degrees(-degrees), clockwise: true)
            stroke(arc, Theme.gold, 1.5)
            label(spec.label(0) ?? "\(Int(degrees))°", 0.38, 0.60, Theme.gold)

        case "balance":
            let left = spec.value(0, default: 5)
            let right = spec.value(1, default: 12)
            let tilt = min(max((right - left) * 1.2, -8), 8)
            let beamY = 0.46
            var beam = Path()
            beam.move(to: pt(0.18, beamY - tilt / 100))
            beam.addLine(to: pt(0.82, beamY + tilt / 100))
            stroke(beam, Theme.text.opacity(0.65), 2.2)
            var stand = Path()
            stand.move(to: pt(0.5, beamY + 0.02))
            stand.addLine(to: pt(0.5, 0.80))
            stand.move(to: pt(0.38, 0.80))
            stand.addLine(to: pt(0.62, 0.80))
            stroke(stand, Theme.secondary, 1.4)
            fill(Path(CGRect(x: 0.10 * w, y: 0.58 * h, width: 0.16 * w, height: 0.12 * h)), Theme.accent.opacity(0.28))
            stroke(Path(CGRect(x: 0.10 * w, y: 0.58 * h, width: 0.16 * w, height: 0.12 * h)), Theme.accent, 1.2)
            fill(Path(CGRect(x: 0.74 * w, y: 0.58 * h, width: 0.16 * w, height: 0.12 * h)), Theme.gold.opacity(0.28))
            stroke(Path(CGRect(x: 0.74 * w, y: 0.58 * h, width: 0.16 * w, height: 0.12 * h)), Theme.gold, 1.2)
            label(spec.label(0) ?? "left", 0.18, 0.78, Theme.accent)
            label(spec.label(1) ?? "right", 0.82, 0.78, Theme.gold)
            label("same amount on both sides", 0.5, 0.93)

        default:
            label("Diagram unavailable", 0.5, 0.5, Theme.secondary)
        }
    }

    private func drawGear(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat, teeth: Int, tint: Color) {
        let body = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                          width: radius * 2, height: radius * 2))
        context.fill(body, with: .color(tint.opacity(0.14)))
        context.stroke(body, with: .color(tint), lineWidth: 1.6)
        let hub = Path(ellipseIn: CGRect(x: center.x - radius * 0.22, y: center.y - radius * 0.22,
                                         width: radius * 0.44, height: radius * 0.44))
        context.stroke(hub, with: .color(tint.opacity(0.8)), lineWidth: 1.2)
        for index in 0..<max(teeth, 6) {
            let angle = Double(index) / Double(max(teeth, 6)) * 2 * .pi
            var tooth = Path()
            tooth.move(to: CGPoint(x: center.x + CGFloat(cos(angle)) * radius,
                                   y: center.y + CGFloat(sin(angle)) * radius))
            tooth.addLine(to: CGPoint(x: center.x + CGFloat(cos(angle)) * (radius + 4),
                                      y: center.y + CGFloat(sin(angle)) * (radius + 4)))
            context.stroke(tooth, with: .color(tint), lineWidth: 1.6)
        }
    }
}
