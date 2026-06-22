import SwiftUI

@Observable @MainActor
final class SettingsViewModel {
    static let tmdbApiKeyKey = "debridflix_tmdb_api_key"
    static let realDebridApiKeyKey = "debridflix_realdebrid_api_key"
    static let openSubtitlesApiKeyKey = "debridflix_opensubtitles_api_key"
    static let openSubtitlesUsernameKey = "debridflix_opensubtitles_username"
    static let openSubtitlesPasswordKey = "debridflix_opensubtitles_password"

    var tmdbApiKey: String
    var realDebridApiKey: String
    var openSubtitlesApiKey: String
    var openSubtitlesUsername: String
    var openSubtitlesPassword: String
    var isValidating = false
    var validationResult: ValidationResult?

    enum ValidationResult: Equatable {
        case success(String)
        case failure(String)
    }

    init() {
        self.tmdbApiKey = UserDefaults.standard.string(forKey: Self.tmdbApiKeyKey) ?? ""
        self.realDebridApiKey = UserDefaults.standard.string(forKey: Self.realDebridApiKeyKey) ?? ""
        self.openSubtitlesApiKey = UserDefaults.standard.string(forKey: Self.openSubtitlesApiKeyKey) ?? ""
        self.openSubtitlesUsername = UserDefaults.standard.string(forKey: Self.openSubtitlesUsernameKey) ?? ""
        self.openSubtitlesPassword = UserDefaults.standard.string(forKey: Self.openSubtitlesPasswordKey) ?? ""
    }

    func saveKeys() {
        UserDefaults.standard.set(tmdbApiKey, forKey: Self.tmdbApiKeyKey)
        UserDefaults.standard.set(realDebridApiKey, forKey: Self.realDebridApiKeyKey)
        UserDefaults.standard.set(openSubtitlesApiKey, forKey: Self.openSubtitlesApiKeyKey)
        UserDefaults.standard.set(openSubtitlesUsername, forKey: Self.openSubtitlesUsernameKey)
        UserDefaults.standard.set(openSubtitlesPassword, forKey: Self.openSubtitlesPasswordKey)
    }

    func validateRealDebridKey() async {
        guard !realDebridApiKey.isEmpty else {
            validationResult = .failure("API key is empty")
            return
        }

        isValidating = true
        let client = RealDebridClient(apiKey: realDebridApiKey)
        do {
            let user = try await client.validateUser()
            validationResult = .success("Valid - \(user.username)")
            saveKeys()
        } catch {
            validationResult = .failure("Invalid key: \(error.localizedDescription)")
        }
        isValidating = false
    }

    static var keysAreConfigured: Bool {
        let tmdb = UserDefaults.standard.string(forKey: tmdbApiKeyKey) ?? ""
        let rd = UserDefaults.standard.string(forKey: realDebridApiKeyKey) ?? ""
        return !tmdb.isEmpty && !rd.isEmpty
    }
}

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()
    var onDismiss: (() -> Void)?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
                        Text("TMDB API Key")
                            .font(DebridflixTheme.Fonts.caption)
                            .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                        SecureField("Enter TMDB API key", text: $viewModel.tmdbApiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
                        Text("Real-Debrid API Key")
                            .font(DebridflixTheme.Fonts.caption)
                            .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                        SecureField("Enter Real-Debrid API key", text: $viewModel.realDebridApiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                } header: {
                    Text("API Keys")
                }

                Section("OpenSubtitles (Optional)") {
                    TextField("API Key", text: $viewModel.openSubtitlesApiKey)
                        .textContentType(.none)
                        .autocapitalization(.none)
                    TextField("Username", text: $viewModel.openSubtitlesUsername)
                        .textContentType(.username)
                        .autocapitalization(.none)
                    SecureField("Password", text: $viewModel.openSubtitlesPassword)
                        .textContentType(.password)
                }

                Section {
                    Button {
                        Task { await viewModel.validateRealDebridKey() }
                    } label: {
                        HStack {
                            Text("Validate & Save")
                            Spacer()
                            if viewModel.isValidating {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(viewModel.isValidating)

                    if let result = viewModel.validationResult {
                        switch result {
                        case .success(let message):
                            Label(message, systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        case .failure(let message):
                            Label(message, systemImage: "xmark.circle.fill")
                                .foregroundStyle(DebridflixTheme.Colors.accent)
                        }
                    }
                }

                Section {
                    Button("Save Keys") {
                        viewModel.saveKeys()
                    }
                } footer: {
                    Text("Keys are stored locally on this device.")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        onDismiss?()
                    }
                }
            }
        }
    }
}
