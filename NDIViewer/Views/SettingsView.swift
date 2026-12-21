import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true
    @AppStorage(SettingsKey.remoteName) private var remoteName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $remoteName, prompt: Text("Use this Apple TV's name"))
                        .onSubmit { model.setRemoteName(remoteName) }
                } header: {
                    Text("Remote Control")
                } footer: {
                    if let name = model.advertisedName {
                        Text("VRHS Auditorium Monitors on your Mac shows this Apple TV as “\(name)”. Leave the name blank to use the Apple TV's own name.")
                    } else {
                        Text("Starting remote control…")
                    }
                }

                Section {
                    Toggle("Play Audio", isOn: $audioEnabled)
                } header: {
                    Text("Playback")
                } footer: {
                    Text("When off, video plays without sound. While watching, press Play/Pause on the remote to switch audio on or off.")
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
        }
    }
}
