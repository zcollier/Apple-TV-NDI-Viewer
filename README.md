# Apple TV NDI Viewer

A tvOS app that finds NDI® video sources on your local network, lists them, and plays the one you pick full screen.

## Features

- **Sources** tab: a live list of NDI sources, updated as they appear and disappear.
- Select a source to watch it full screen. Press **Menu/Back** on the remote to return to the list.
- **Settings** tab: turn audio on or off. While watching, **Play/Pause** on the remote also turns audio on or off.
- Shows a "Reconnecting…" overlay if the source drops out, and resumes automatically when it comes back.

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
3. Open `NDIViewer.xcodeproj`. Under **Signing & Capabilities**, choose your team and change the bundle identifier from `com.example.NDIViewer` to your own.
4. Pair your Apple TV with Xcode (**Window › Devices and Simulators**), then build and run on it.

The first time the app launches, tvOS asks for permission to access the local network. Choose **Allow**, or no sources will appear.

## Project layout

| Path | Purpose |
| --- | --- |
| `NDIViewer/NDI/NDIDiscovery.swift` | Runs the NDI finder on a background task and publishes the list of sources |
| `NDIViewer/NDI/NDIReceiver.swift` | Connects to one source and captures video and audio frames on its own thread |
| `NDIViewer/Playback/VideoRenderer.swift` | Copies BGRA frames into pixel buffers and shows them with `AVSampleBufferDisplayLayer` |
| `NDIViewer/Playback/AudioPlayer.swift` | Plays planar float audio through `AVAudioEngine`, keeping the buffer short so sound stays in sync with the picture |
| `NDIViewer/Views/` | SwiftUI screens: source list, full-screen player, settings |
| `Support/` | Info.plist (local network keys), bridging header, NDI build settings |

## Troubleshooting

- **No sources appear:** Make sure the Apple TV and the sources are on the same subnet, and that local network access is allowed (**Settings › Privacy & Security › Local Network** on the Apple TV). NDI discovery uses mDNS, which doesn't cross subnets or VLANs without an NDI Discovery Server.
- **Simulator link errors:** The NDI tvOS library may include only device architectures. Build and run on a real Apple TV.
- **Discovery works on other devices but not the Apple TV:** Some tvOS versions require the multicast networking entitlement (`com.apple.developer.networking.multicast`) for raw mDNS. You can request it from Apple.

NDI® is a registered trademark of Vizrt NV.
