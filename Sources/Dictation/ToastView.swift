import SwiftUI

enum ToastMetrics {
    static let width: CGFloat = 480
    static let cornerRadius: CGFloat = 16
    static let padding: CGFloat = 16
    static let maxLines = 5
    static let bottomMargin: CGFloat = 72
}

struct ToastView: View {
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(.primary)
                    .lineLimit(ToastMetrics.maxLines)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(ToastMetrics.padding)
        .frame(width: ToastMetrics.width, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: ToastMetrics.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ToastMetrics.cornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
        )
    }
}
