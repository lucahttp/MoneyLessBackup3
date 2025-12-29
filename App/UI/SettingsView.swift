import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @AppStorage("cloudProvider") private var cloudProvider = "Mock"
    @AppStorage("oneDriveClientID") private var oneDriveClientID =
        "61399449-75d8-4df6-9828-caea636b0f72"
    @AppStorage("autoBackup") private var autoBackup = false

    // Using the shared proxy's oneDriveService to ensure we configure the same instance used by BackupManager
    var oneDriveService: OneDriveService? = (ImageGalleryApp.cloudService as? CloudServiceProxy)?
        .oneDriveService

    let providers = ["Mock", "OneDrive"]

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Cloud Provider")) {
                    Picker("Provider", selection: $cloudProvider) {
                        ForEach(providers, id: \.self) {
                            Text($0)
                        }
                    }
                }

                if cloudProvider == "OneDrive" {
                    Section(header: Text("OneDrive Configuration")) {
                        TextField("Client ID (Azure App Registration)", text: $oneDriveClientID)

                        if let service = oneDriveService, service.isAuthenticated {
                            Label("Authenticated", systemImage: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Button("Login to OneDrive") {
                                Task {
                                    if let service = oneDriveService {
                                        service.configure(clientID: oneDriveClientID)
                                        try? await service.login()
                                    }
                                }
                            }
                            .disabled(oneDriveClientID.isEmpty)
                        }

                        Text(
                            "Register an app in Azure Portal. Redirect URI must be: msauth.pelucasistemas.testgallery://auth"
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }

                Section(header: Text("Backup Settings")) {
                    Toggle("Auto-Backup New Photos", isOn: $autoBackup)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }
}
