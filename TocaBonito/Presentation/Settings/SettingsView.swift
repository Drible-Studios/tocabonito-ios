import SwiftUI
import LocalAuthentication
import UIKit

struct SettingsView: View {
    @Environment(ThemeProvider.self) private var theme
    @State private var viewModel = SettingsViewModel()
    var onDismiss: (() -> Void)?
    var dataPortabilityService: (any DataPortabilityService)?

    @State private var showResetConfirmation = false
    @State private var revealedKeys: Set<String> = []
    @State private var showImportPicker = false
    @State private var exportedFileURL: URL?
    @State private var showExportShare = false

    var body: some View {
        Form {
            appearanceSection
            accountSection
            playbackSection
            downloadsSection
            streamPreferencesSection
            apiKeysSection
            appSection
            cloudDataSection
        }
        .scrollContentBackground(.hidden)
        .background(
            ZStack {
                theme.colors.background
                SilhouetteBackground(color: theme.colors.silhouetteColor)
            }
            .ignoresSafeArea()
        )
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if let onDismiss {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                }
            }
        }
        .onAppear {
            Task { await viewModel.loadAccount() }
            viewModel.calculateCacheSize()
        }
    }

    // MARK: - Appearance Section

    @ViewBuilder
    private var appearanceSection: some View {
        Section("Appearance") {
            HStack(spacing: TocaBonitoTheme.Spacing.lg) {
                ForEach(ThemeProvider.AppTheme.allCases) { appTheme in
                    Button {
                        theme.selected = appTheme
                    } label: {
                        VStack(spacing: TocaBonitoTheme.Spacing.xs) {
                            RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium)
                                .fill(appTheme.palette.background)
                                .frame(height: 60)
                                .overlay(
                                    RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small)
                                        .fill(appTheme.palette.cardBackground)
                                        .frame(width: 30, height: 30)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium)
                                        .stroke(
                                            theme.selected == appTheme
                                                ? appTheme.palette.accent
                                                : Color.clear,
                                            lineWidth: 3
                                        )
                                )

                            Text(appTheme.displayName)
                                .font(TocaBonitoTheme.Fonts.caption)
                                .foregroundStyle(theme.colors.textPrimary)

                            if theme.selected == appTheme {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(theme.colors.accent)
                                    .font(.caption)
                            } else {
                                Image(systemName: "circle")
                                    .foregroundStyle(theme.colors.textTertiary)
                                    .font(.caption)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, TocaBonitoTheme.Spacing.sm)
        }
    }

    // MARK: - Account Section

    @ViewBuilder
    private var accountSection: some View {
        Section("Account") {
            if viewModel.isLoadingAccount {
                HStack {
                    ProgressView()
                    Text("Loading account...")
                        .foregroundStyle(theme.colors.textSecondary)
                }
            } else if let error = viewModel.accountError {
                VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.xs) {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(TocaBonitoTheme.Fonts.caption)
                    Button("Retry") {
                        Task { await viewModel.loadAccount() }
                    }
                }
            } else {
                if let username = viewModel.accountUsername {
                    LabeledContent("Username") {
                        Text(username)
                            .foregroundStyle(theme.colors.textPrimary)
                    }
                }
                if let email = viewModel.accountEmail {
                    LabeledContent("Email") {
                        Text(email)
                            .foregroundStyle(theme.colors.textPrimary)
                    }
                }
                if let accountType = viewModel.accountType {
                    LabeledContent("Plan") {
                        HStack(spacing: TocaBonitoTheme.Spacing.xs) {
                            Circle()
                                .fill(accountType.lowercased() == "premium" ? Color.green : Color.red)
                                .frame(width: 8, height: 8)
                            Text(accountType.capitalized)
                                .foregroundStyle(theme.colors.textPrimary)
                        }
                    }
                }
                if let expiration = viewModel.accountExpiration {
                    LabeledContent("Expires") {
                        Text(formattedExpiration(expiration))
                            .foregroundStyle(theme.colors.textPrimary)
                    }
                }
            }
        }
    }

    // MARK: - Playback Section

    @ViewBuilder
    private var playbackSection: some View {
        Section("Playback") {
            Picker("Audio Language", selection: $viewModel.preferredAudioLanguage) {
                Text("Auto").tag(String?.none)
                ForEach(SettingsViewModel.audioLanguages, id: \.code) { lang in
                    Text(lang.name).tag(String?.some(lang.code))
                }
            }
            .onChange(of: viewModel.preferredAudioLanguage) { _, _ in
                viewModel.savePreferences()
            }

            Picker("Subtitle Language", selection: $viewModel.preferredSubtitleLanguage) {
                Text("Off").tag(String?.none)
                ForEach(SettingsViewModel.subtitleLanguages, id: \.code) { lang in
                    Text(lang.name).tag(String?.some(lang.code))
                }
            }
            .onChange(of: viewModel.preferredSubtitleLanguage) { _, _ in
                viewModel.savePreferences()
            }

            Toggle("Auto-Play Next Episode", isOn: $viewModel.autoPlayNextEpisode)
                .tint(theme.colors.accent)
                .onChange(of: viewModel.autoPlayNextEpisode) { _, _ in
                    viewModel.savePreferences()
                }
        }
    }

    // MARK: - Downloads Section

    @ViewBuilder
    private var downloadsSection: some View {
        Section("Downloads") {
            Picker("Preferred Quality", selection: $viewModel.downloadPreferredQuality) {
                ForEach(SettingsViewModel.qualityOptions, id: \.self) { quality in
                    Text(quality).tag(quality)
                }
            }
            .onChange(of: viewModel.downloadPreferredQuality) { _, _ in
                viewModel.savePreferences()
            }

            Toggle("Allow Cellular Downloads", isOn: $viewModel.allowCellularDownloads)
                .tint(theme.colors.accent)
                .onChange(of: viewModel.allowCellularDownloads) { _, _ in
                    viewModel.savePreferences()
                }

            Picker("Large Download Warning", selection: $viewModel.largeDownloadWarningBytes) {
                ForEach(SettingsViewModel.sizeWarningOptions, id: \.bytes) { option in
                    Text(option.label).tag(option.bytes)
                }
            }
            .onChange(of: viewModel.largeDownloadWarningBytes) { _, _ in
                viewModel.savePreferences()
            }
        }
    }

    // MARK: - Stream Preferences Section

    @ViewBuilder
    private var streamPreferencesSection: some View {
        Section("Stream Preferences") {
            Picker("Preferred Codec", selection: $viewModel.preferredCodec) {
                Text("Any").tag(String?.none)
                ForEach(SettingsViewModel.codecOptions, id: \.self) { codec in
                    Text(codec).tag(String?.some(codec))
                }
            }
            .onChange(of: viewModel.preferredCodec) { _, _ in
                viewModel.savePreferences()
            }

            Picker("Preferred Source", selection: $viewModel.preferredSource) {
                Text("Any").tag(String?.none)
                ForEach(SettingsViewModel.sourceOptions, id: \.self) { source in
                    Text(source).tag(String?.some(source))
                }
            }
            .onChange(of: viewModel.preferredSource) { _, _ in
                viewModel.savePreferences()
            }

            Toggle("Boost Portuguese Audio", isOn: $viewModel.boostPortugueseAudio)
                .tint(theme.colors.accent)
                .onChange(of: viewModel.boostPortugueseAudio) { _, _ in
                    viewModel.savePreferences()
                }
        }
    }

    // MARK: - API Keys Section

    @ViewBuilder
    private var apiKeysSection: some View {
        Section(
            header: Text("API Keys"),
            footer: Text("Keys are stored locally on this device.")
        ) {
            maskedKeyRow(label: "TMDB API Key", key: "tmdb", value: $viewModel.tmdbApiKey)
            maskedKeyRow(label: "Real-Debrid API Key", key: "rd", value: $viewModel.realDebridApiKey)

            HStack {
                Button {
                    Task { await viewModel.validateRealDebridKey() }
                } label: {
                    HStack {
                        if viewModel.isValidating {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text("Validate & Save")
                    }
                }
                .disabled(viewModel.isValidating)

                Spacer()

                if let result = viewModel.validationResult {
                    switch result {
                    case .success(let msg):
                        Label(msg, systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(TocaBonitoTheme.Fonts.caption)
                    case .failure(let msg):
                        Label(msg, systemImage: "xmark.circle.fill")
                            .foregroundStyle(.red)
                            .font(TocaBonitoTheme.Fonts.caption)
                    }
                }
            }

            DisclosureGroup("OpenSubtitles (Optional)") {
                maskedKeyRow(label: "API Key", key: "osub_key", value: $viewModel.openSubtitlesApiKey)
                maskedKeyRow(label: "Username", key: "osub_user", value: $viewModel.openSubtitlesUsername)
                maskedKeyRow(label: "Password", key: "osub_pass", value: $viewModel.openSubtitlesPassword)
            }

            Button("Save Keys") { viewModel.saveKeys() }
        }
    }

    @ViewBuilder
    private func maskedKeyRow(label: String, key: String, value: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.xs) {
            Text(label)
                .font(TocaBonitoTheme.Fonts.caption)
                .foregroundStyle(theme.colors.textSecondary)

            if revealedKeys.contains(key) {
                HStack {
                    TextField(label, text: value)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        revealedKeys.remove(key)
                    } label: {
                        Image(systemName: "eye.slash")
                            .foregroundStyle(theme.colors.textSecondary)
                    }
                }
            } else {
                HStack {
                    Text(maskedValue(value.wrappedValue))
                        .foregroundStyle(theme.colors.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        authenticateToReveal(key: key)
                    } label: {
                        Image(systemName: "eye")
                            .foregroundStyle(theme.colors.textSecondary)
                    }
                }
            }
        }
    }

    private func maskedValue(_ value: String) -> String {
        guard !value.isEmpty else { return "Not set" }
        if value.count <= 8 {
            return String(repeating: "\u{2022}", count: value.count)
        }
        let prefix = String(value.prefix(4))
        let suffix = String(value.suffix(4))
        return "\(prefix)\u{2022}\u{2022}\u{2022}\u{2022}\(suffix)"
    }

    private func authenticateToReveal(key: String) {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            revealedKeys.insert(key)
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Reveal API key") { success, _ in
            if success {
                DispatchQueue.main.async {
                    revealedKeys.insert(key)
                }
            }
        }
    }

    // MARK: - App Section

    @ViewBuilder
    private var appSection: some View {
        Section("App") {
            LabeledContent("Cache Size") {
                Text(viewModel.cacheSize)
                    .foregroundStyle(theme.colors.textSecondary)
            }

            Button("Clear Cache") {
                viewModel.clearCache()
            }

            LabeledContent("Version") {
                Text(appVersion)
                    .foregroundStyle(theme.colors.textSecondary)
            }

            Button("Reset All Settings", role: .destructive) {
                showResetConfirmation = true
            }
            .confirmationDialog(
                "Reset All Settings",
                isPresented: $showResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset", role: .destructive) {
                    viewModel.resetAllSettings()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will reset all preferences to their defaults. API keys will not be affected.")
            }
        }
    }

    // MARK: - Cloud & Data Section

    @ViewBuilder
    private var cloudDataSection: some View {
        Section(header: Text("Cloud & Data")) {
            Toggle("Cloud Sync", isOn: Binding(
                get: { viewModel.cloudSyncEnabled },
                set: { _ in viewModel.toggleCloudSync() }
            ))
            .tint(theme.colors.accent)
            .accessibilityIdentifier("settings.cloudSync.toggle")

            if viewModel.cloudSyncEnabled {
                HStack {
                    Image(systemName: "checkmark.icloud")
                        .foregroundStyle(.green)
                    Text("Syncing via Firebase")
                        .font(TocaBonitoTheme.Fonts.caption)
                }
                .accessibilityIdentifier("settings.cloudSync.status")
            }

            Button("Export Data") {
                Task { await exportData() }
            }
            .disabled(viewModel.isExporting)
            .accessibilityIdentifier("settings.exportData")

            Button("Import Data") {
                showImportPicker = true
            }
            .disabled(viewModel.isImporting)
            .accessibilityIdentifier("settings.importData")

            if let result = viewModel.importResult {
                Text(result)
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(theme.colors.textSecondary)
                    .accessibilityIdentifier("settings.importResult")
            }
        }
        .fileImporter(
            isPresented: $showImportPicker,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            Task { await importData(result: result) }
        }
        .sheet(isPresented: $showExportShare) {
            if let url = exportedFileURL {
                ShareSheet(activityItems: [url])
            }
        }
    }

    private func exportData() async {
        guard let service = dataPortabilityService else {
            viewModel.importResult = "Export not available"
            return
        }
        viewModel.isExporting = true
        do {
            let backup = try await service.exportAll()
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(backup)
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("tocabonito-backup-\(Int(Date.now.timeIntervalSince1970)).json")
            try data.write(to: url)
            exportedFileURL = url
            showExportShare = true
        } catch {
            viewModel.importResult = "Export failed: \(error.localizedDescription)"
        }
        viewModel.isExporting = false
    }

    private func importData(result: Result<[URL], any Error>) async {
        guard let service = dataPortabilityService else {
            viewModel.importResult = "Import not available"
            return
        }
        viewModel.isImporting = true
        do {
            let urls = try result.get()
            guard let url = urls.first else {
                viewModel.importResult = "No file selected"
                viewModel.isImporting = false
                return
            }
            _ = url.startAccessingSecurityScopedResource()
            defer { url.stopAccessingSecurityScopedResource() }
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let backup = try decoder.decode(PortableBackup.self, from: data)
            let importResult = try await service.importAll(backup)
            viewModel.importResult = "Imported \(importResult.favoritesImported) favorites, \(importResult.progressRecordsImported) progress records, \(importResult.settingsImported) settings"
        } catch {
            viewModel.importResult = "Import failed: \(error.localizedDescription)"
        }
        viewModel.isImporting = false
    }

    // MARK: - Helpers

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }

    private func formattedExpiration(_ iso: String) -> String {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = isoFormatter.date(from: iso)
        if date == nil {
            isoFormatter.formatOptions = [.withInternetDateTime]
            date = isoFormatter.date(from: iso)
        }
        if date == nil {
            isoFormatter.formatOptions = [.withFullDate]
            date = isoFormatter.date(from: iso)
        }
        guard let date else { return iso }
        let display = DateFormatter()
        display.dateStyle = .medium
        return display.string(from: date)
    }
}

// MARK: - ShareSheet

private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
