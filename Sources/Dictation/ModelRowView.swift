import DictationKit
import SwiftUI

struct ModelRowView: View {
    private static let percentScale = 100.0

    let model: WhisperModel
    @ObservedObject var manager: ModelManager
    @State private var isConfirmingDelete = false

    private var state: ModelRowState { manager.rowState(for: model) }

    private var isActive: Bool { state == .active }

    private var isDownloaded: Bool {
        switch state {
        case .active, .installed: return true
        default: return false
        }
    }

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
        .padding(SettingsMetrics.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: SettingsMetrics.cardRadius)
                .fill(cardFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SettingsMetrics.cardRadius)
                .strokeBorder(cardBorder, lineWidth: isActive ? 2 : (isDownloaded ? 1.5 : 1))
        )
        .confirmationDialog(
            L10n.deleteModelTitle(model.title.text),
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button(L10n.delete, role: .destructive) { Task { await manager.delete(model) } }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(deleteMessage)
        }
    }

    private var cardFill: Color {
        if isActive { return Color.green.opacity(0.10) }
        if isDownloaded { return Color.accentColor.opacity(0.06) }
        return Color.clear
    }

    private var cardBorder: Color {
        if isActive { return Color.green }
        if isDownloaded { return Color.accentColor.opacity(0.6) }
        return Color.secondary.opacity(0.25)
    }

    private var deleteMessage: String {
        let base = L10n.deleteModelMessage(size: ByteFormat.string(ModelStore.installedBytes(model)))
        return isActive ? base + "\n" + L10n.deleteActiveModelWarning : base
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
        switch state {
        case .active:
            HStack(spacing: 8) {
                Label(L10n.active, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .fontWeight(.semibold)
                deleteButton
            }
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
            HStack(spacing: 8) {
                failureView(message: message, retryTitle: L10n.retry) { Task { await manager.activate(model) } }
                deleteButton
            }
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
        Button(role: .destructive) { isConfirmingDelete = true } label: {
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
