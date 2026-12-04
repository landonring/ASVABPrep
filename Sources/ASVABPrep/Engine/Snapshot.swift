import AppKit
import SwiftUI

/// Renders the real interface offscreen to PNG files for the documentation.
/// Used by `ASVABPrep --snapshot [dir]`; it is not part of normal use.
///
/// An NSHostingView is laid out and cached in a bitmap, so scroll views and
/// lazy grids render exactly as they do in the window.
@MainActor
enum SnapshotRenderer {
    static func run(directory: String) -> Int32 {
        let screens: [(String, NavItem)] = [
            ("dashboard", .dashboard),
            ("study", .study),
            ("practice", .practice),
            ("jobs", .jobs),
            ("results", .results),
            ("profile", .profile)
        ]
        let folder = URL(fileURLWithPath: directory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let size = CGSize(width: 1180, height: 800)
        NSApp.appearance = NSAppearance(named: .darkAqua)

        for (name, screen) in screens {
            let root = RootView(initialScreen: screen)
                .frame(width: size.width, height: size.height)
                .environment(\.colorScheme, .dark)
            let host = NSHostingView(rootView: root)
            host.frame = CGRect(origin: .zero, size: size)
            host.appearance = NSAppearance(named: .darkAqua)

            let window = NSWindow(contentRect: host.bounds, styleMask: [.borderless],
                                  backing: .buffered, defer: false)
            window.contentView = host
            window.appearance = NSAppearance(named: .darkAqua)
            window.layoutIfNeeded()
            host.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.35))
            host.layoutSubtreeIfNeeded()

            guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
                print("snapshot failed: \(name) (no bitmap)")
                return 1
            }
            host.cacheDisplay(in: host.bounds, to: rep)
            guard let png = rep.representation(using: .png, properties: [:]) else {
                print("snapshot failed: \(name) (no png)")
                return 1
            }
            do {
                try png.write(to: folder.appendingPathComponent("\(name).png"))
                print("snapshot: \(name).png (\(rep.pixelsWide)x\(rep.pixelsHigh))")
            } catch {
                print("snapshot write failed: \(name): \(error)")
                return 1
            }
            window.contentView = nil
        }

        // A lesson page, to check the plain-English panel and diagram in place.
        let store = Store()
        if let lesson = ContentStore.shared.lessons["mk-2"] {
            let reader = LessonReader(lesson: lesson, store: store, content: ContentStore.shared, onClose: {})
                .frame(width: 1180, height: 800)
                .environment(\.colorScheme, .dark)
            render(AnyView(reader), name: "lesson", size: CGSize(width: 1180, height: 800), in: folder)
        }

        // Every diagram kind, side by side, so none can silently render blank.
        let gallery = ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(Array(DiagramGallery.specs.enumerated()), id: \.offset) { _, spec in
                    LessonDiagram(spec: spec)
                }
            }
            .padding(18)
        }
        .frame(width: 1180, height: 900)
        .background(Theme.background)
        .environment(\.colorScheme, .dark)
        render(AnyView(gallery), name: "diagrams", size: CGSize(width: 1180, height: 900), in: folder)

        return 0
    }

    private static func render(_ view: AnyView, name: String, size: CGSize, in folder: URL) {
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: size)
        host.appearance = NSAppearance(named: .darkAqua)
        let window = NSWindow(contentRect: host.bounds, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        window.appearance = NSAppearance(named: .darkAqua)
        window.layoutIfNeeded()
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
            print("snapshot failed: \(name) (no bitmap)")
            return
        }
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            print("snapshot failed: \(name) (no png)")
            return
        }
        do {
            try png.write(to: folder.appendingPathComponent("\(name).png"))
            print("snapshot: \(name).png (\(rep.pixelsWide)x\(rep.pixelsHigh))")
        } catch {
            print("snapshot write failed: \(name): \(error)")
        }
        window.contentView = nil
    }
}

/// Sample specs used only by `--snapshot` to exercise every diagram kind.
enum DiagramGallery {
    static let specs: [VisualSpec] = [
        VisualSpec(kind: "fraction", title: "fraction", values: [3, 5], labels: ["3 shaded", "5 parts"]),
        VisualSpec(kind: "percentBar", title: "percentBar", values: [25], labels: ["25% of $80"]),
        VisualSpec(kind: "numberLine", title: "numberLine", values: [-5, 5, 2.5], labels: ["-5", "-2.5", "0", "2.5", "5"]),
        VisualSpec(kind: "rightTriangle", title: "rightTriangle", values: [6, 8], labels: ["6", "8", "c = 10"]),
        VisualSpec(kind: "circle", title: "circle", values: [6], labels: ["r = 6"]),
        VisualSpec(kind: "lever", title: "lever", values: [2, 8], labels: ["load 200 lb", "effort 50 lb"]),
        VisualSpec(kind: "pulley", title: "pulley", values: [3], labels: ["3 supporting ropes"]),
        VisualSpec(kind: "gear", title: "gear", values: [12, 36], labels: ["12 teeth", "36 teeth"]),
        VisualSpec(kind: "circuit", title: "circuit (parallel)", values: [], labels: ["parallel"]),
        VisualSpec(kind: "incline", title: "incline", values: [30], labels: ["30°"]),
        VisualSpec(kind: "hydraulic", title: "hydraulic", values: [2, 10], labels: ["2 in²", "10 in²"]),
        VisualSpec(kind: "wave", title: "wave", values: [], labels: ["wavelength", "amplitude"]),
        VisualSpec(kind: "atom", title: "atom", values: [6, 6], labels: ["carbon", "4 outer electrons"]),
        VisualSpec(kind: "cell", title: "cell", values: [], labels: ["nucleus", "membrane"]),
        VisualSpec(kind: "scale", title: "scale", values: [1, 25], labels: ["1 in = 25 mi"]),
        VisualSpec(kind: "areaGrid", title: "areaGrid", values: [3, 4], labels: ["3 × 4 = 12"]),
        VisualSpec(kind: "angles", title: "angles", values: [120], labels: ["120°"]),
        VisualSpec(kind: "balance", title: "balance", values: [5, 12], labels: ["5x + 2", "3x + 12"])
    ]
}
