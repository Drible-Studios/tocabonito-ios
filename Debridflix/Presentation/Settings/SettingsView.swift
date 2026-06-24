import SwiftUI
import LocalAuthentication

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()
    var onDismiss: (() -> Void)?

    @State private var showResetConfirmation = false
    @State private var revealedKeys: Set<String> = []

    var body: some View {
        Form {
            accountSection
            playbackSection
            downloadsSection
            streamPreferencesSection
            apiKeysSection
            appSection
        }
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

    // MARK: - Account Section

    @ViewBuilder
    private var accountSection: some View {
        Section("Account") {
            if viewModel.isLoadingAccount {
                HStack {
                    ProgressView()
                    Text("Loading account...")
                        .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                }
            } else if let error = viewModel.accountError {
                VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(DebridflixTheme.Fonts.caption)
                    Button("Retry") {
                        Task { await viewModel.loadAccount() }
                    }
                }
            } else {
                if let username = viewModel.accountUsername {
                    LabeledContent("Username") {
                        Text(username)
                            .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                    }
                }
                if let email = viewModel.accountEmail {
                    LabeledContent("Email") {
                        Text(email)
                            .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                    }
                }
                if let accountType = viewModel.accountType {
                    LabeledContent("Plan") {
                        HStack(spacing: DebridflixTheme.Spacing.xs) {
                            Circle()
                                .fill(accountType.lowercased() == "premium" ? Color.green : Color.red)
                                .frame(width: 8, height: 8)
                            Text(accountType.capitalized)
                                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                        }
                    }
                }
                if let expiration = viewModel.accountExpiration {
                    LabeledContent("Expires") {
                        Text(formattedExpiration(expiration))
                            .foregroundStyle(DebridflixTheme.Colors.textPrimary)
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
                .tint(DebridflixTheme.Colors.accent)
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
                .tint(DebridflixTheme.Colors.accent)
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
                .tint(DebridflixTheme.Colors.accent)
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
                            .font(DebridflixTheme.Fonts.caption)
                    case .failure(let msg):
                        Label(msg, systemImage: "xmark.circle.fill")
                            .foregroundStyle(.red)
                            .font(DebridflixTheme.Fonts.caption)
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
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
            Text(label)
                .font(DebridflixTheme.Fonts.caption)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)

            if revealedKeys.contains(key) {
                HStack {
                    TextField(label, text: value)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        revealedKeys.remove(key)
                    } label: {
                        Image(systemName: "eye.slash")
                            .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                    }
                }
            } else {
                HStack {
                    Text(maskedValue(value.wrappedValue))
                        .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        authenticateToReveal(key: key)
                    } label: {
                        Image(systemName: "eye")
                            .foregroundStyle(DebridflixTheme.Colors.textSecondary)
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
                    .foregroundStyle(DebridflixTheme.Colors.textSecondary)
            }

            Button("Clear Cache") {
                viewModel.clearCache()
            }

            LabeledContent("Version") {
                Text(appVersion)
                    .foregroundStyle(DebridflixTheme.Colors.textSecondary)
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
