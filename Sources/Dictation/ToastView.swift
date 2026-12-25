import SwiftUI

enum ToastMetrics {
    static let width: CGFloat = 480
    static let cornerRadius: CGFloat = 24
    static let padding: CGFloat = 16
    static let maxLines = 5
    static let bottomMargin: CGFloat = 72
    static let tintOpacity: Double = 0.55
}

/// Android-style toast: dark translucent pill with light text, same in light and dark mode.
/// The blur behind it is provided by the host (NSVisualEffectView in ToastPresenter).
struct ToastView: View {
    let title: String
    let message: String
    var onClose: (() -> Void)?

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: ToastMetrics.cornerRadius, style: .continuous)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.65))
                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .lineLimit(ToastMetrics.maxLines)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            CloseButton(help: L10n.toastClose) { onClose?() }
        }
        .padding(ToastMetrics.padding)
        .frame(width: ToastMetrics.width, alignment: .leading)
        .background(shape.fill(Color.black.opacity(ToastMetrics.tintOpacity)))
        .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        .environment(\.colorScheme, .dark)
    }
}

struct CloseButton: View {
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.75))
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.white.opacity(0.14)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}
