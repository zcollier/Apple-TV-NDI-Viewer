import SwiftUI

struct SettingsView: View {
    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Play Audio", isOn: $audioEnabled)
                } header: {
                    Text("Playback")
                } footer: {
                    Text("When off, video plays without sound. While watching, press Play/Pause on the remote to switch audio on or off.")
                }

                Section("About") {
                    LabeledContent("NDI Version", value: NDILibrary.version)
                    Text("NDI® is a registered trademark of Vizrt NV. Learn more at ndi.video.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}
