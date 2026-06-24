import SwiftUI

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()
    var onDismiss: (() -> Void)?

    var body: some View {
        NavigationStack {
            Form {
                Section("API Keys") {
                    SecureField("TMDB API Key", text: $viewModel.tmdbApiKey)
                    SecureField("Real-Debrid API Key", text: $viewModel.realDebridApiKey)
                }
                Section {
                    Button("Save") { viewModel.saveKeys() }
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                if let onDismiss {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { onDismiss() }
                    }
                }
            }
        }
    }
}
