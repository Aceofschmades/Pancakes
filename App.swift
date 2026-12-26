import SwiftUI

@main struct JBApp: App {
    var body: some Scene { WindowGroup { RootView().preferredColorScheme(.dark) } }
}

extension Color {
    static let ink = Color(red: 0.07, green: 0.09, blue: 0.20)
    static let slab = Color(red: 0.12, green: 0.15, blue: 0.31)
    static let volt = Color(red: 1.00, green: 0.76, blue: 0.20)
    static let mist = Color(red: 0.62, green: 0.67, blue: 0.86)
}

struct Tweak: Identifiable {
    let id = UUID()
    let name: String, icon: String, version: String
    var on: Bool
}

enum Phase: Equatable { case idle, running, done }

@MainActor final class Store: ObservableObject {
    @Published var phase = Phase.idle
    @Published var progress = 0.0
    @Published var log: [String] = ["Ready."]
    @Published var tweaks = [
        Tweak(name: "Status Tint", icon: "paintpalette.fill", version: "1.2", on: true),
        Tweak(name: "Dock Shape", icon: "dock.rectangle", version: "0.9", on: false),
        Tweak(name: "Quick Lock", icon: "lock.fill", version: "2.0", on: true),
        Tweak(name: "Haptic Keys", icon: "keyboard.fill", version: "1.0", on: false),
    ]
    @Published var needsRespring = false

    // Simulated run. Call your real backend from here.
    func start() {
        guard phase == .idle else { return }
        phase = .running
        Task {
            let steps = ["Checking device", "Preparing environment", "Loading tweaks", "Finishing"]
            for (i, step) in steps.enumerated() {
                log.append(step + " (simulated)")
                try? await Task.sleep(for: .seconds(0.8))
                withAnimation { progress = Double(i + 1) / Double(steps.count) }
            }
            phase = .done
            log.append("Demo run complete.")
        }
    }
}

enum Page: String, CaseIterable {
    case core = "Core", board = "Tweaks", console = "Log"
    var icon: String {
        switch self {
        case .core: "bolt.circle.fill"
        case .board: "square.grid.2x2.fill"
        case .console: "text.alignleft"
        }
    }
}

struct RootView: View {
    @StateObject private var store = Store()
    @State private var page = Page.core

    var body: some View {
        ZStack {
            Color.ink.ignoresSafeArea()
            switch page {
            case .core: CoreView(store: store)
            case .board: BoardView(store: store)
            case .console: LogView(lines: store.log)
            }
        }
        .foregroundStyle(.white)
        .fontDesign(.rounded)
        .safeAreaInset(edge: .bottom) { dock }
    }

    private var dock: some View {
        HStack(spacing: 6) {
            ForEach(Page.allCases, id: \.self) { p in
                Button { withAnimation(.snappy) { page = p } } label: {
                    Label(p.rawValue, systemImage: p.icon)
                        .font(.subheadline.bold())
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .background(page == p ? Color.volt : .clear, in: Capsule())
                        .foregroundStyle(page == p ? Color.ink : Color.mist)
                }
            }
        }
        .padding(6)
        .background(Color.slab, in: Capsule())
        .padding(.bottom, 8)
    }
}

struct CoreView: View {
    @ObservedObject var store: Store
    @State private var holding = false

    private var title: String {
        switch store.phase {
        case .idle: "Hold to jailbreak"
        case .running: "Working"
        case .done: "Demo complete"
        }
    }

    var body: some View {
        VStack(spacing: 40) {
            ZStack {
                ForEach(0..<48, id: \.self) { i in
                    Capsule()
                        .fill(Double(i) / 48 < store.progress ? Color.volt : Color.slab)
                        .frame(width: 5, height: 22)
                        .offset(y: -135)
                        .rotationEffect(.degrees(Double(i) * 7.5))
                }
                Circle()
                    .fill(store.phase == .done ? Color.volt : Color.slab)
                    .frame(width: 210, height: 210)
                    .scaleEffect(holding ? 0.9 : 1)
                Image(systemName: store.phase == .done ? "checkmark" : "bolt.fill")
                    .font(.system(size: 76, weight: .black))
                    .foregroundStyle(store.phase == .done ? Color.ink : Color.volt)
            }
            .frame(width: 300, height: 300)
            .contentShape(Circle())
            .onLongPressGesture(minimumDuration: 1) { store.start() }
            onPressingChanged: { p in withAnimation(.easeInOut(duration: p ? 1 : 0.2)) { holding = p } }
            .accessibilityLabel(title)
            .accessibilityAction { store.start() }
            .sensoryFeedback(.success, trigger: store.phase == .done)

            VStack(spacing: 6) {
                Text(title).font(.title.bold())
                Text(store.log.last ?? "").foregroundStyle(Color.mist)
            }
        }
    }
}

struct BoardView: View {
    @ObservedObject var store: Store

    var body: some View {
        ScrollView {
            Text("Tweaks").font(.largeTitle.bold())
                .frame(maxWidth: .infinity, alignment: .leading)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach($store.tweaks) { $t in
                    Button {
                        withAnimation(.bouncy) { t.on.toggle(); store.needsRespring = true }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: t.icon).font(.title)
                            Spacer()
                            Text(t.name).font(.headline)
                            Text("\(t.on ? "On" : "Off"), v\(t.version)").font(.caption)
                        }
                        .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading)
                        .padding(16)
                        .background(t.on ? Color.volt : Color.slab, in: RoundedRectangle(cornerRadius: 24))
                        .foregroundStyle(t.on ? Color.ink : .white)
                    }
                }
            }
            if store.needsRespring {
                Button("Apply changes") {
                    store.log.append("Respring requested (simulated).")
                    store.needsRespring = false
                }
                .buttonStyle(.borderedProminent).tint(.volt)
                .foregroundStyle(Color.ink).controlSize(.large).padding(.top)
            }
        }
        .padding(.horizontal)
    }
}

struct LogView: View {
    let lines: [String]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(lines.enumerated()), id: \.offset) { Text($0.element) }
            }
            .font(.system(.footnote, design: .monospaced))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .defaultScrollAnchor(.bottom)
    }
}
