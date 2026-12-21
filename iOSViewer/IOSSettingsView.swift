import SwiftUI

struct IOSSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true
    @AppStorage(SettingsKey.remoteName) private var remoteName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Play Audio", isOn: $audioEnabled)
                } header: {
                    Text("Playback")
                } footer: {
                    Text("When off, video plays without sound. The speaker button in the player does the same.")
                }

                Section {
                    TextField("Name", text: $remoteName, prompt: Text("Use this device's name"))
                        .submitLabel(.done)
                        .onSubmit { model.setRemoteName(remoteName) }
                } header: {
                    Text("Remote Control")
                } footer: {
                    if let name = model.advertisedName {
                        Text("VRHS Auditorium Monitors on a Mac shows this device as “\(name)” while this app is open.")
                    } else {
                        Text("Starting remote control…")
                    }
                }

                Section("About") {
                    LabeledContent("NDI Version", value: NDILibrary.version)
                    Text(AppInfo.copyright)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("NDI® is a registered trademark of Vizrt NV. Learn more at ndi.video.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        model.setRemoteName(remoteName)
                        dismiss()
                    }
                }
            }
        }
    }
}
