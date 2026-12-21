#if os(macOS)
import SwiftUI

// The Help window for VRHS Auditorium Monitors on the Mac: Help › VRHS
// Auditorium Monitors Help (⌘?). Topics are listed in the sidebar.

struct HelpTopic: Identifiable, Hashable {
    let id: String
    let title: String
    let systemImage: String
    let blocks: [HelpBlock]

    static func == (lhs: HelpTopic, rhs: HelpTopic) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum HelpBlock {
    /// A paragraph. Supports **bold** and *italic*.
    case text(String)
    case heading(String)
    /// Numbered steps.
    case steps([String])
    case bullets([String])
    /// A status line as it appears on a device card, and what it means.
    case status(color: Color, label: String, meaning: String)
    /// A highlighted tip or caution.
    case note(String)
}

enum HelpContent {
    static let topics: [HelpTopic] = [
        HelpTopic(id: "overview", title: "Welcome", systemImage: "hand.wave", blocks: [
            .text("**VRHS Auditorium Monitors** lets you choose what every screen in the auditorium shows, from one place."),
            .text("Each screen is an Apple TV, Mac, iPhone or iPad running the **VRHS Cameras** app. VRHS Cameras plays NDI® video: live camera feeds and other video sent over the network, for example from a computer running OBS."),
            .text("This app finds every screen running VRHS Cameras on the network and shows a card for each one. From a card you can see what the screen is showing, pick a different camera for it, or stop it."),
            .heading("Getting started"),
            .steps([
                "Make sure each screen is on the same network as this Mac, and open **VRHS Cameras** on it.",
                "Open **VRHS Auditorium Monitors**. A card appears for each screen within a few seconds.",
                "On a card, click a camera to show it on that screen.",
            ]),
            .note("The first time you open this app, macOS asks whether it may find devices on your local network. Choose **Allow**. Without it, no screens appear."),
        ]),

        HelpTopic(id: "cards", title: "The Screen Cards", systemImage: "rectangle.grid.2x2", blocks: [
            .text("There's one card for each screen running VRHS Cameras. Cards are sorted by name and appear and disappear on their own as screens open or quit VRHS Cameras."),
            .heading("What's on a card"),
            .bullets([
                "**Icon and name:** the type of device (Apple TV, Mac, iPhone or iPad) and its name. To change the name, see *Naming Screens*.",
                "**Status:** what the screen is doing right now, with a colored dot. See *Status Colors*.",
                "**Live preview:** a small, silent picture of the camera the screen is playing. See *Live Previews*.",
                "**Cameras:** the NDI sources this screen can see. Each shows the camera's name, with the computer sending it underneath. The one playing is highlighted with a ▶︎ symbol.",
                "**Stop:** returns the screen to its list of cameras. It's dimmed when nothing is playing.",
            ]),
            .note("Each card lists the cameras *that screen* can see, so two screens can have different lists. Usually they're the same."),
        ]),

        HelpTopic(id: "status", title: "Status Colors", systemImage: "checklist", blocks: [
            .text("The line under each screen's name tells you what it's doing:"),
            .status(color: .green, label: "Playing “Wide Shot”",
                    meaning: "The screen is showing that camera."),
            .status(color: .orange, label: "Starting “Wide Shot”…",
                    meaning: "The screen is connecting to that camera. It normally takes a second or two."),
            .status(color: .orange, label: "“Wide Shot”: signal lost",
                    meaning: "The camera stopped sending video, for example because its computer went to sleep or OBS stopped its NDI output. The screen keeps trying and picks it up again as soon as it's back."),
            .status(color: .gray, label: "Not playing",
                    meaning: "The screen is on its list of cameras, ready for you to pick one."),
            .status(color: .gray, label: "Connecting…",
                    meaning: "This app is connecting to the screen. It normally takes a moment after the card appears."),
            .status(color: .red, label: "Not responding",
                    meaning: "The screen was found but isn't answering. VRHS Cameras was probably closed or put in the background, or the device went to sleep. This app keeps trying every few seconds. See *Troubleshooting*."),
            .text("Status updates live. If someone changes the camera on the screen itself, for example with the Apple TV remote, the card shows it within a moment."),
        ]),

        HelpTopic(id: "show", title: "Showing a Camera", systemImage: "play.rectangle", blocks: [
            .heading("Show a camera on a screen"),
            .steps([
                "Find the card for the screen.",
                "Click the camera you want. The screen switches to it full screen, and the card shows “Starting…” and then “Playing”.",
            ]),
            .text("To switch cameras, just click a different one. You don't need to stop first."),
            .heading("Check a camera before showing it"),
            .steps([
                "On any card, hover over a camera and click the **eye** button. You can also right-click the camera and choose **Preview on This Mac**, or double-click a card's live preview.",
                "The **Camera Preview** window shows that camera at full quality, so you can check focus and framing. No screen changes.",
                "To hear the camera, click the **speaker** button in the window's toolbar. Sound starts off each time.",
                "When the shot looks right, choose **Show On** in the toolbar and pick a screen, or **All Screens**. A checkmark marks screens already showing it.",
            ]),
            .text("The window shows one camera at a time: previewing another camera replaces it. Closing the window stops the preview. A full-quality preview uses as much network as a screen does, so close it when you're done on a slow connection."),
            .heading("Stop a screen"),
            .text("Click **Stop** on the card. The screen goes back to its list of cameras and the card shows “Not playing”."),
            .heading("Sound"),
            .text("Whether a screen plays the camera's audio is set on the screen itself, in VRHS Cameras' Settings. On an Apple TV, you can also press Play/Pause on the remote while watching to turn audio on or off."),
        ]),

        HelpTopic(id: "previews", title: "Live Previews", systemImage: "play.rectangle.on.rectangle", blocks: [
            .text("Each card shows a live picture of the camera that screen is playing, so the window works as a monitor wall for the whole auditorium."),
            .bullets([
                "Previews are **silent** and use each camera's small, low-bandwidth NDI preview stream, so many of them together use about as much network as one full-quality picture.",
                "A preview shows the **camera itself**, received directly by this Mac, not a copy of what's on the screen. If a screen has a problem of its own, its status line tells you, not the preview.",
                "**Not playing** means the screen isn't showing a camera. **No signal** means the camera stopped sending video; the preview comes back when it does.",
                "A spinning indicator means the preview is connecting. It normally takes a second or two.",
            ]),
            .heading("Turning previews off"),
            .text("Choose **View › Show Live Previews** (⌥⌘P) to hide or show them. Turn them off to save network bandwidth, or when this Mac is on a slow connection. The setting is remembered."),
            .text("To see a camera bigger and at full quality, double-click its preview. See *Showing a Camera*."),
            .note("Watching previews here never changes what the screens show, and this Mac never appears as one of the screens."),
        ]),

        HelpTopic(id: "naming", title: "Naming Screens", systemImage: "character.cursor.ibeam", blocks: [
            .text("A card uses the name the device itself has, such as “Living Room” for an Apple TV or “Zach’s Mac Studio” for a Mac. Give each screen a clear name such as “Lobby” or “Stage Left” so you can tell them apart at a glance."),
            .text("You set the name on the screen, in VRHS Cameras:"),
            .bullets([
                "**Apple TV:** Settings tab › Remote Control › Name, then confirm.",
                "**Mac:** VRHS Cameras › Settings (⌘,) › Remote Control › Name, then press Return.",
                "**iPhone or iPad:** the gear button › Remote Control › Name, then tap Done.",
            ]),
            .text("The card here updates with the new name within a few seconds. Leave the name blank to go back to the device's own name."),
            .note("If two screens have the same name, the second one gets a number added, such as “Apple TV (2)”. Give them different names to avoid confusion."),
        ]),

        HelpTopic(id: "trouble", title: "Troubleshooting", systemImage: "wrench.and.screwdriver", blocks: [
            .heading("No screens appear"),
            .bullets([
                "Make sure **VRHS Cameras** is open on each screen. A screen only appears while the app is open.",
                "Check that this Mac and the screens are on the **same network**. Screens on a different Wi-Fi network, a guest network or a separate VLAN can't be found.",
                "Check that this app may use the local network: **System Settings › Privacy & Security › Local Network**, and turn on **VRHS Auditorium Monitors**.",
            ]),
            .heading("A screen says “Not responding”"),
            .bullets([
                "Make sure VRHS Cameras is still open and in front on that screen. Apple TVs, iPhones and iPads pause apps that are in the background.",
                "Wake the device if it's asleep. For Apple TVs that should always be available, set **Settings › General › Sleep After** to **Never**.",
                "The card reconnects by itself as soon as the screen answers again.",
            ]),
            .heading("A screen has no cameras listed"),
            .bullets([
                "Make sure the camera sources are running and sending NDI, for example that OBS's NDI output is turned on.",
                "Check that the screen is on the same network as the cameras.",
                "On an Apple TV, iPhone or iPad, check that VRHS Cameras was allowed to use the local network. If you chose Don't Allow, turn it on in that device's Settings app, under Privacy & Security › Local Network.",
            ]),
            .heading("A preview stays black or keeps spinning"),
            .bullets([
                "Make sure this Mac is on the same network as the cameras.",
                "Check that this app may use the local network: **System Settings › Privacy & Security › Local Network**.",
                "If the status line says “Playing” but the preview doesn't show a picture, the screen is fine. The problem is only between this Mac and the camera.",
            ]),
            .heading("A card says “signal lost”"),
            .text("The camera stopped sending video. Check that its computer is awake and still sending NDI. The screen resumes on its own when the video comes back."),
        ]),

        HelpTopic(id: "security", title: "Network and Security", systemImage: "lock.shield", blocks: [
            .text("Screens and this app find each other automatically on the local network, using Bonjour, the same technology AirPlay and printers use. Nothing goes over the internet."),
            .note("There's no password: anyone on the same network who has VRHS Auditorium Monitors can control the screens. Only use it on a network you trust, such as a staff or production network."),
        ]),

        HelpTopic(id: "about", title: "About", systemImage: "info.circle", blocks: [
            .text("**VRHS Auditorium Monitors** works together with **VRHS Cameras** on Apple TV, Mac, iPhone and iPad."),
            .text(AppInfo.copyright),
            .text("NDI® is a registered trademark of Vizrt NV. Learn more at ndi.video."),
        ]),
    ]
}

struct HelpWindow: View {
    @State private var selection: HelpTopic? = HelpContent.topics.first

    var body: some View {
        NavigationSplitView {
            List(HelpContent.topics, selection: $selection) { topic in
                Label(topic.title, systemImage: topic.systemImage)
                    .tag(topic)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
        } detail: {
            if let topic = selection {
                HelpTopicView(topic: topic)
                    .id(topic.id)
            } else {
                Text("Choose a topic.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("VRHS Auditorium Monitors Help")
        .frame(minWidth: 640, minHeight: 440)
    }
}

struct HelpTopicView: View {
    let topic: HelpTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Label(topic.title, systemImage: topic.systemImage)
                    .font(.largeTitle.weight(.semibold))
                    .padding(.bottom, 4)
                ForEach(Array(topic.blocks.enumerated()), id: \.offset) { _, block in
                    HelpBlockView(block: block)
                }
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding(32)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        }
    }
}

private struct HelpBlockView: View {
    let block: HelpBlock

    var body: some View {
        switch block {
        case .text(let string):
            Text(LocalizedStringKey(string))
                .fixedSize(horizontal: false, vertical: true)

        case .heading(let string):
            Text(string)
                .font(.title3.weight(.semibold))
                .padding(.top, 8)

        case .steps(let items):
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(index + 1).")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 20, alignment: .trailing)
                        Text(LocalizedStringKey(item))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

        case .bullets(let items):
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("•")
                            .foregroundStyle(.secondary)
                            .frame(width: 20, alignment: .trailing)
                        Text(LocalizedStringKey(item))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

        case .status(let color, let label, let meaning):
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Circle()
                    .fill(color)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 3) {
                    Text(label)
                        .fontWeight(.semibold)
                    Text(LocalizedStringKey(meaning))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 2)

        case .note(let string):
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: "lightbulb")
                    .foregroundStyle(.yellow)
                Text(LocalizedStringKey(string))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

/// Help menu item that opens the Help window.
struct HelpMenuButton: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("VRHS Auditorium Monitors Help") {
            openWindow(id: "help")
        }
        .keyboardShortcut("?", modifiers: .command)
    }
}
#endif
