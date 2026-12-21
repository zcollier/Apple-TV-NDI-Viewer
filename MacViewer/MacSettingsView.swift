import SwiftUI

struct MacSettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true
    @AppStorage(SettingsKey.remoteName) private var remoteName = ""

    var body: some View {
        Form {
            Section {
                Toggle("Play audio", isOn: $audioEnabled)
            } header: {
                Text("Playback")
            } footer: {
                Text("When off, video plays without sound. The speaker button in the toolbar does the same.")
                    .foregroundStyle(.secondary)
            }

            Section {
                TextField("Name", text: $remoteName, prompt: Text("Use this Mac's name"))
                    .onSubmit { model.setRemoteName(remoteName) }
            } header: {
                Text("Remote Control")
            } footer: {
                Group {
                    if let name = model.advertisedName {
                        Text("VRHS Auditorium Monitors shows this Mac as “\(name)”. Press Return to apply a new name.")
                    } else {
                        Text("Starting remote control…")
                    }
                }
                .foregroundStyle(.secondary)
            }

            Section("About") {
                LabeledContent("NDI version", value: NDILibrary.version)
                Text(AppInfo.copyright)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("NDI® is a registered trademark of Vizrt NV. Learn more at ndi.video.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}
