import AppKit
import DictationKit
import SwiftUI

@MainActor
enum SettingsSnapshot {
    private static let settleSeconds = 0.6
    private static let tallHeight: CGFloat = 1100
    private static let generalHeight: CGFloat = 1080

    static func render(to directory: String) {
        _ = NSApplication.shared
        try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        let settings = SettingsStore(shortcut: .standard)
        settings.applyAppearance()
        let manager = ModelManager.preview()
        let general = GeneralSettingsView(settings: settings)
        write(view: general, height: generalHeight, to: "\(directory)/general.png")
        write(view: VocabularySettingsView(settings: settings), height: 640, to: "\(directory)/vocabulary.png")
        let hud = HUDModel()
        (0..<HUDModel.barCount).forEach { hud.push(level: 0.2 + 0.6 * abs(sin(Float($0) * 0.7))) }
        hud.elapsedSeconds = 7
        let hudView = RecordingHUDView(model: hud) {}
        write(view: hudView.padding(24), width: RecordingHUDView.size.width + 48, height: 100, to: "\(directory)/hud.png")
        let models = ModelsSettingsView(modelManager: manager)
        write(view: models, height: tallHeight, to: "\(directory)/models.png")
        let toast = ToastView(title: L10n.toastCopied, message: AppLanguage.pick(
            "Çıkacağımız zaman deploy yapmamız lazım. Önce pull request'i merge edelim, sonra Jira ticket'ını güncelleriz.",
            "We need to deploy before we ship. Let's merge the pull request first, then update the Jira ticket."
        ))
        write(view: toast.padding(24), width: ToastMetrics.width + 48, height: 140, to: "\(directory)/toast.png")
    }

    private static func write<Content: View>(view: Content, width: CGFloat = SettingsMetrics.windowWidth, height: CGFloat, to path: String) {
        let backed = view.background(Color(nsColor: .windowBackgroundColor))
        let hosting = NSHostingView(rootView: backed)
        let size = NSSize(width: width, height: height)
        hosting.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: hosting.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderBack(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(settleSeconds))
        hosting.layoutSubtreeIfNeeded()
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { return }
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: URL(fileURLWithPath: path))
        print("yazıldı: \(path)")
    }
}
