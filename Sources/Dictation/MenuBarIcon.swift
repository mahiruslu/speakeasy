import AppKit

enum MenuBarIcon {
    private static let canvas = NSSize(width: 18, height: 18)
    private static let barWidth: CGFloat = 2
    private static let barGap: CGFloat = 1.5
    private static let barHeights: [CGFloat] = [5, 9, 14, 9, 5]

    static func image(for state: DictationState) -> NSImage? {
        switch state {
        case .idle: return waveform(color: .black, isTemplate: true)
        case .recording: return waveform(color: .systemRed, isTemplate: false)
        case .loading: return symbol("arrow.down.circle")
        case .transcribing: return symbol("ellipsis.circle")
        case .microphoneDenied: return symbol("mic.slash")
        }
    }

    private static func symbol(_ name: String) -> NSImage? {
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
        image?.isTemplate = true
        return image
    }

    private static func waveform(color: NSColor, isTemplate: Bool) -> NSImage {
        let image = NSImage(size: canvas, flipped: false) { rect in
            color.setFill()
            let count = CGFloat(barHeights.count)
            let totalWidth = count * barWidth + (count - 1) * barGap
            var originX = (rect.width - totalWidth) / 2
            for height in barHeights {
                let bar = NSRect(x: originX, y: (rect.height - height) / 2, width: barWidth, height: height)
                NSBezierPath(roundedRect: bar, xRadius: barWidth / 2, yRadius: barWidth / 2).fill()
                originX += barWidth + barGap
            }
            return true
        }
        image.isTemplate = isTemplate
        return image
    }
}
