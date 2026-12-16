import DictationKit
import SwiftUI

struct ModelRowView: View {
    private static let percentScale = 100.0

    let model: WhisperModel
    @ObservedObject var manager: ModelManager

    var body: some View {
        HStack(spacing: SettingsMetrics.rowSpacing) {
            VStack(alignment: .leading, spacing: 3) {
                titleLine
                Text(model.summary.text)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(ByteFormat.string(model.sizeBytes))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: SettingsMetrics.rowSpacing)
            trailing
        }
        .padding(.vertical, 6)
    }

    private var titleLine: some View {
        HStack(spacing: 6) {
            Text(model.title.text).font(.headline)
            if model.isRecommended {
                Badge(text: L10n.recommended, color: .blue)
            }
        }
    }

    @ViewBuilder
    private var trailing: some View {
        switch manager.rowState(for: model) {
        case .active:
            Label(L10n.active, systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .loading:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L10n.preparing).foregroundStyle(.secondary)
            }
        case .downloading(let progress):
            HStack(spacing: 8) {
                ProgressView(value: progress).frame(width: SettingsMetrics.progressWidth)
                Text(percentText(progress)).monospacedDigit().foregroundStyle(.secondary)
                Button(L10n.cancel) { manager.cancelDownload(model) }
            }
        case .downloadFailed(let message):
            failureView(message: message, retryTitle: L10n.retry) { manager.download(model) }
        case .loadFailed(let message):
            failureView(message: message, retryTitle: L10n.retry) { Task { await manager.activate(model) } }
        case .installed:
            HStack(spacing: 8) {
                Button(L10n.use) { Task { await manager.activate(model) } }
                    .disabled(manager.isBusyLoading)
                deleteButton
            }
        case .partial:
            HStack(spacing: 8) {
                Button(L10n.resume) { manager.download(model) }
                deleteButton
            }
        case .notInstalled:
            Button(L10n.download) { manager.download(model) }
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) { manager.delete(model) } label: {
            Image(systemName: "trash")
        }
        .help(L10n.deleteModelHelp)
    }

    private func failureView(message: String, retryTitle: String, retry: @escaping () -> Void) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
                .lineLimit(2)
                .multilineTextAlignment(.trailing)
            Button(retryTitle, action: retry)
        }
        .frame(maxWidth: SettingsMetrics.progressWidth * 2)
    }

    private func percentText(_ fraction: Double) -> String {
        L10n.percent(fraction * Self.percentScale)
    }
}

struct Badge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.15)))
            .foregroundStyle(color)
    }
}
