import SwiftUI

struct DownloadsView: View {
    @State private var viewModel: DownloadsViewModel

    init(viewModel: DownloadsViewModel) {
        self._viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Group {
            if viewModel.downloads.isEmpty {
                emptyState
            } else {
                downloadList
            }
        }
        .background(DebridflixTheme.Colors.background)
        .navigationTitle("Downloads")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { viewModel.startPolling() }
        .onDisappear { viewModel.stopPolling() }
        .alert("Cancel Download", isPresented: $viewModel.showCancelConfirmation) {
            Button("Cancel Download", role: .destructive) { Task { await viewModel.confirmCancel() } }
            Button("Keep", role: .cancel) { viewModel.pendingCancelId = nil }
        } message: {
            Text("Are you sure you want to cancel this download? Progress will be lost.")
        }
    }

    private var emptyState: some View {
        VStack(spacing: DebridflixTheme.Spacing.lg) {
            Image(systemName: "arrow.down.circle")
                .font(.system(size: 60))
                .foregroundStyle(DebridflixTheme.Colors.textTertiary)
            Text("No Downloads")
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
            Text("Tap the download button on any stream to save it for offline viewing.")
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var downloadList: some View {
        ScrollView {
            LazyVStack(spacing: DebridflixTheme.Spacing.sm) {
                ForEach(viewModel.downloads) { item in
                    downloadRow(item)
                        .padding(.horizontal, DebridflixTheme.Spacing.lg)
                }
            }
            .padding(.top, DebridflixTheme.Spacing.md)
        }
    }

    private func downloadRow(_ item: DownloadItem) -> some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
            HStack(spacing: DebridflixTheme.Spacing.sm) {
                posterImage(item)

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(DebridflixTheme.Fonts.body)
                        .fontWeight(.medium)
                        .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: DebridflixTheme.Spacing.xs) {
                        Text(item.quality)
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(DebridflixTheme.Colors.textTertiary.opacity(0.3))
                            .clipShape(RoundedRectangle(cornerRadius: 4))

                        Text(item.source)
                            .font(.caption2)
                            .foregroundStyle(DebridflixTheme.Colors.textSecondary)

                        Spacer()

                        Text(item.formattedSize)
                            .font(.caption2)
                            .foregroundStyle(DebridflixTheme.Colors.textTertiary)
                    }
                    .foregroundStyle(DebridflixTheme.Colors.textSecondary)

                    stateRow(item)
                }
            }

            if item.state == .downloading || item.state == .resolving {
                ProgressView(value: item.progress, total: 1.0)
                    .tint(DebridflixTheme.Colors.accent)
            }
        }
        .padding(DebridflixTheme.Spacing.md)
        .background(DebridflixTheme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium))
    }

    private func posterImage(_ item: DownloadItem) -> some View {
        Group {
            if let path = item.posterPath, let url = URL(string: "https://image.tmdb.org/t/p/w92\(path)") {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        Rectangle().fill(DebridflixTheme.Colors.cardBackground)
                    }
                }
            } else {
                Rectangle().fill(DebridflixTheme.Colors.cardBackground)
            }
        }
        .frame(width: 50, height: 75)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func stateRow(_ item: DownloadItem) -> some View {
        HStack(spacing: DebridflixTheme.Spacing.sm) {
            stateLabel(item)
            Spacer()
            actionButtons(item)
        }
    }

    @ViewBuilder
    private func stateLabel(_ item: DownloadItem) -> some View {
        switch item.state {
        case .queued:
            Label("Queued", systemImage: "clock")
                .font(.caption)
                .foregroundStyle(DebridflixTheme.Colors.textTertiary)
        case .resolving:
            Label("Resolving...", systemImage: "arrow.triangle.2.circlepath")
                .font(.caption)
                .foregroundStyle(.yellow)
        case .downloading:
            Label(progressText(item), systemImage: "arrow.down")
                .font(.caption)
                .foregroundStyle(DebridflixTheme.Colors.accent)
        case .paused:
            Label("Paused", systemImage: "pause.circle")
                .font(.caption)
                .foregroundStyle(.orange)
        case .verifying:
            Label("Verifying...", systemImage: "checkmark.shield")
                .font(.caption)
                .foregroundStyle(.blue)
        case .completed:
            Label("Downloaded", systemImage: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(.green)
        case .failed:
            Label(item.lastError ?? "Failed", systemImage: "exclamationmark.triangle")
                .font(.caption)
                .foregroundStyle(.red)
                .lineLimit(1)
        case .cancelled:
            Label("Cancelled", systemImage: "xmark.circle")
                .font(.caption)
                .foregroundStyle(DebridflixTheme.Colors.textTertiary)
        }
    }

    @ViewBuilder
    private func actionButtons(_ item: DownloadItem) -> some View {
        HStack(spacing: DebridflixTheme.Spacing.md) {
            switch item.state {
            case .downloading, .resolving:
                Button { Task { await viewModel.pause(downloadId: item.id) } } label: {
                    Image(systemName: "pause.fill")
                        .font(.caption)
                        .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                }
                Button { viewModel.requestCancel(downloadId: item.id) } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            case .paused, .queued:
                Button { Task { await viewModel.resume(downloadId: item.id) } } label: {
                    Image(systemName: "play.fill")
                        .font(.caption)
                        .foregroundStyle(DebridflixTheme.Colors.accent)
                }
                Button { viewModel.requestCancel(downloadId: item.id) } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            case .failed:
                Button { Task { await viewModel.retry(downloadId: item.id) } } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                        .foregroundStyle(DebridflixTheme.Colors.accent)
                }
                Button { Task { await viewModel.remove(downloadId: item.id) } } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            case .completed:
                Button { Task { await viewModel.remove(downloadId: item.id) } } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            default:
                EmptyView()
            }
        }
        .buttonStyle(.plain)
    }

    private func progressText(_ item: DownloadItem) -> String {
        let pct = Int(item.progress * 100)
        if item.totalBytes > 0 {
            let written = ByteCountFormatter.string(fromByteCount: item.bytesWritten, countStyle: .file)
            let total = ByteCountFormatter.string(fromByteCount: item.totalBytes, countStyle: .file)
            return "\(pct)% — \(written)/\(total)"
        }
        return "\(pct)%"
    }
}
