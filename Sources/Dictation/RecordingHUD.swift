import AppKit
import SwiftUI

enum HUDPhase {
    case recording
    case transcribing
}

@MainActor
final class HUDModel: ObservableObject {
    static let barCount = 24

    @Published var phase = HUDPhase.recording
    @Published var levels = [Float](repeating: 0, count: HUDModel.barCount)
    @Published var elapsedSeconds = 0

    func reset() {
        phase = .recording
        levels = [Float](repeating: 0, count: Self.barCount)
        elapsedSeconds = 0
    }

    func push(level: Float) {
        levels = Array(levels.dropFirst()) + [level]
    }
}

/// Shows that the app is listening, even when the menu bar icon is hidden.
@MainActor
final class RecordingHUD {
    private static let refreshInterval: TimeInterval = 0.05

    var onCancel: (() -> Void)?
    var level: (() -> Float)?

    private let model = HUDModel()
    private var panel: NSPanel?
    private var timer: Timer?
    private var startDate = Date()

    func update(for state: DictationState) {
        switch state {
        case .recording: show()
        case .transcribing:
            stopTimer()
            model.phase = .transcribing
        case .loading, .idle, .microphoneDenied: hide()
        }
    }

    private func show() {
        hide()
        model.reset()
        startDate = Date()
        let newPanel = FloatingPanel.make(content: RecordingHUDView(model: model) { [weak self] in self?.onCancel?() })
        newPanel.orderFrontRegardless()
        panel = newPanel
        let newTimer = Timer(timeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // .common keeps the meter moving while a menu is open.
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func hide() {
        stopTimer()
        panel?.orderOut(nil)
        panel = nil
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        model.push(level: level?() ?? 0)
        let elapsed = Int(Date().timeIntervalSince(startDate))
        if elapsed != model.elapsedSeconds { model.elapsedSeconds = elapsed }
    }
}

struct RecordingHUDView: View {
    static let size = CGSize(width: 300, height: 52)
    private static let maximumBarHeight: CGFloat = 26
    private static let minimumBarHeight: CGFloat = 3

    @ObservedObject var model: HUDModel
    let onCancel: () -> Void

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: ToastMetrics.cornerRadius, style: .continuous)
    }

    var body: some View {
        HStack(spacing: 12) {
            switch model.phase {
            case .recording:
                Circle().fill(.red).frame(width: 9, height: 9)
                meter
                Text(Duration.seconds(model.elapsedSeconds), format: .time(pattern: .minuteSecond))
                    .monospacedDigit()
            case .transcribing:
                ProgressView().controlSize(.small)
                Text(L10n.transcribing)
                Spacer(minLength: 0)
            }
            CloseButton(help: L10n.cancelWithEscape, action: onCancel)
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(.white)
        .padding(.horizontal, ToastMetrics.padding)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(shape.fill(Color.black.opacity(ToastMetrics.tintOpacity)))
        .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(model.phase == .recording ? L10n.listening : L10n.transcribing)
    }

    private var meter: some View {
        HStack(spacing: 3) {
            ForEach(Array(model.levels.enumerated()), id: \.offset) { _, level in
                Capsule()
                    .fill(.white.opacity(0.85))
                    .frame(height: max(Self.minimumBarHeight, CGFloat(level) * Self.maximumBarHeight))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: Self.maximumBarHeight)
    }
}
