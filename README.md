# Apple TV NDI Viewer

A tvOS app that finds NDI® video sources on your local network, lists them, and plays the one you pick full screen.

## Features

- **Sources** tab: a live list of NDI sources, updated as they appear and disappear.
- Select a source to watch it full screen. Press **Menu/Back** on the remote to return to the list.
- **Settings** tab: turn audio on or off. While watching, **Play/Pause** on the remote also turns audio on or off.
- Shows a "Reconnecting…" overlay if the source drops out, and resumes automatically when it comes back.

## VRHS Cameras for Mac

The `MacViewer` target is the same viewer for the Mac:

- **Cameras** in the sidebar. Click one to play it.
- **Toolbar:** audio on/off, Stop, and Full Screen. You can also double-click the video to go full screen, and press Esc to leave.
- **Settings** (⌘,): the audio setting, plus a name for remote control.
- **Display:** the Mac doesn't go to sleep while a camera is showing.
- **Remote control:** VRHS Auditorium Monitors can control it just like an Apple TV.

The build copies the NDI runtime (`libndi.dylib`) and NDI's license notices from the SDK into the app, using `Scripts/embed-ndi-dylib.sh`.

## VRHS Cameras for iPhone and iPad

The `iOSViewer` target is one app for both iPhone and iPad:

- **Cameras:** tap a camera in the list to play it full screen, in any orientation.
- **Player:** tap the video to show the controls: close, and audio on/off. The controls hide after a few seconds.
- **Settings:** the gear button has the audio setting and a name for remote control.
- **Remote control:** while the app is open, VRHS Auditorium Monitors can control it like the other viewers.

To run it, choose the **iOSViewer** scheme and your iPhone or iPad in Xcode, then press ⌘R. It runs only on a real device: the NDI SDK's iOS simulator code is Intel-only. The first time it launches, iOS asks for permission to access the local network. Choose **Allow**.

## VRHS Auditorium Monitors (Mac, iPhone and iPad)

The `MonitorsControl` target runs on Mac, iPhone and iPad, and controls every device running the viewer (Apple TV, Mac, iPhone or iPad) from one place. It finds them on the network automatically and shows a card for each one with:

- **Status:** "Playing “Camera 1”", "Starting…", "Signal lost", "Not playing" or "Not responding".
- **Sources:** the NDI sources that Apple TV can see. Click one to show it on that Apple TV.
- **Stop:** returns that Apple TV to its source list.

On the Mac, each card also shows a live, silent preview of the camera that screen is playing, using NDI's low-bandwidth preview stream. **View › Show Live Previews** (⌥⌘P) turns them on and off. The controller only watches; it never appears as a screen. To check a camera before sending it to a screen, hover over it on a card and click the eye button (or double-click a live preview): the **Camera Preview** window shows it at full quality, with optional sound and a **Show On** menu to send it to one screen or all of them.

On the Mac, **Help › VRHS Auditorium Monitors Help** (⌘?) explains the app: what each status means, naming screens, and troubleshooting. The text is in `CameraControl/HelpContent.swift`.

To build it, choose the **MonitorsControl** scheme in Xcode, pick **My Mac** or your iPhone or iPad as the destination, and press ⌘R. On iPhone and iPad it works while the app is open, and reconnects when you return to it. The first time it runs, macOS asks for permission to access the local network. Choose **Allow**.

On each Apple TV, you can give the device a clearer name, such as "Lobby", under **Settings › Remote Control** in the viewer app. Otherwise the Apple TV's own name is used.

**The viewer app must be open on the Apple TV.** tvOS suspends apps in the background, and a sleeping Apple TV can't be reached. Leave the app open, and consider setting the Apple TV's **Sleep After** to **Never**.

**Anyone on the network can control the Apple TVs.** The connection has no password, so only use this on a network you trust.

How it works: the Apple TV app advertises the Bonjour service `_ndiviewer._tcp` and accepts TCP connections. Each side sends one line of JSON per message (see `Shared/RemoteProtocol.swift`). The Apple TV sends its status whenever it changes, and the Mac sends `play` and `stop` commands.

## Releasing the Mac apps

`Scripts/release-mac.sh` builds both Mac apps, signs them with your Developer ID, has Apple notarize them, and packages them in one disk image: `build/release/VRHS-Auditorium-Mac-<version>.dmg`. The disk image opens on any Mac without security warnings. Drag the apps to Applications.

One-time setup: create an app-specific password at account.apple.com (**Sign-In and Security › App-Specific Passwords**), then save it for the script:

```
xcrun notarytool store-credentials vrhs-notary --apple-id YOUR_APPLE_ID --team-id HG49EVX2B4
```

To test signing without notarizing, run `Scripts/release-mac.sh --no-notarize`. For each new release, raise the version (`MARKETING_VERSION`) or build number (`CURRENT_PROJECT_VERSION`) in Xcode first.

## Requirements

- Xcode 16 or later (the project uses folder-synchronized groups)
- Apple TV with tvOS 17 or later
- [NDI SDK for Apple](https://ndi.video/for-developers/ndi-sdk/) (free download; you accept NDI's license during download)

## Setup

1. Download and run the NDI SDK for Apple installer. It installs to `/Library/NDI SDK for Apple`.
2. Make sure the SDK contains `include/Processing.NDI.Lib.h` and `lib/tvOS/libndi_tvos.a`. If your SDK version uses different folder or library names, edit `Support/NDI.xcconfig`. To point at an SDK somewhere else without editing that file, create `Support/NDI.local.xcconfig` containing:
   ```
   NDI_SDK_DIR = /path/to/NDI SDK for Apple
   ```
3. Open `NDIViewer.xcodeproj` and choose the **tvOSViewer** scheme. Under **Signing & Capabilities**, choose your team.
4. Pair your Apple TV with Xcode (**Window › Devices and Simulators**), then build and run on it.

The first time the app launches, tvOS asks for permission to access the local network. Choose **Allow**, or no sources will appear.

## Project layout

| Path | Purpose |
| --- | --- |
| `ViewerCore/` | Code shared by the Apple TV and Mac viewers: NDI discovery and receiving, video and audio playback, remote control |
| `ViewerCore/NDI/NDIReceiver.swift` | Connects to one source and captures video and audio frames on its own thread |
| `ViewerCore/Playback/VideoRenderer.swift` | Copies BGRA frames into pixel buffers and shows them with `AVSampleBufferDisplayLayer` |
| `ViewerCore/Playback/AudioPlayer.swift` | Plays planar float audio through `AVAudioEngine`, keeping the buffer short so sound stays in sync with the picture |
| `NDIViewer/` | Apple TV screens (the `tvOSViewer` target): source list, full-screen player, settings |
| `MacViewer/` | Mac viewer window and settings |
| `iOSViewer/` | iPhone and iPad screens: camera list, full-screen player, settings |
| `CameraControl/` | VRHS Auditorium Monitors (the `MonitorsControl` target) |
| `Shared/RemoteProtocol.swift` | Messages between the controller and the viewers |
| `Scripts/` | Icon generator and the Mac NDI library embed script |
| `Support/` | Info.plists, entitlements, bridging header, NDI build settings |

## Troubleshooting

- **No sources appear:** Make sure the Apple TV and the sources are on the same subnet, and that local network access is allowed (**Settings › Privacy & Security › Local Network** on the Apple TV). NDI discovery uses mDNS, which doesn't cross subnets or VLANs without an NDI Discovery Server.
- **Simulator link errors:** The NDI tvOS library may include only device architectures. Build and run on a real Apple TV.
- **Discovery works on other devices but not the Apple TV:** Some tvOS versions require the multicast networking entitlement (`com.apple.developer.networking.multicast`) for raw mDNS. You can request it from Apple.

Copyright © 2026 Texas Theatre Technologies. All rights reserved.

NDI® is a registered trademark of Vizrt NV.
