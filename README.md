# HueKit

A modern Swift client for the **Philips Hue v2 (CLIP) API** — async/await, fully typed, no Objective-C bridges, no callbacks, no legacy v1 cruft.

> ⚠️ **Status: pre-release.** v1.0 milestone tracking [here](#roadmap).

```swift
import HueKit

// 1. Discover bridges on the local network
let bridges = try await HueDiscovery.findBridges()
guard let bridge = bridges.first else { fatalError("No bridge found") }

// 2. Pair (press the link button on the bridge first)
let credentials = try await bridge.pair(appName: "my-app", deviceName: "iPhone")

// 3. Connect and control
let client = HueClient(bridge: bridge, credentials: credentials)

let lights = try await client.lights.list()
try await client.lights.setOn(lights[0].id, on: true, brightness: 0.8)

// 4. Live updates over Server-Sent Events
for try await event in client.events.stream() {
    print("Update:", event)
}
```

## Why HueKit?

The Hue ecosystem has Swift SDKs, but they're all painful:

| Pain | HueKit |
|---|---|
| Callback-based APIs | `async/await` everywhere |
| Untyped JSON dictionaries | Strongly-typed `Codable` models |
| v1 API only (deprecated by Signify) | **CLIP v2** API — current, documented, future-proof |
| Push updates via polling | Native **SSE** event stream |
| Bridge discovery via cloud only | Local mDNS + cloud fallback |
| Unmaintained | Actively developed |

## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies → `https://github.com/ahmedayoub95/HueKit`**

Or `Package.swift`:

```swift
.package(url: "https://github.com/ahmedayoub95/HueKit", from: "1.0.0")
```

## Documentation

- [Getting Started](docs/getting-started.md) — discovery, pairing, first request
- [Lights & Groups](docs/lights.md) — controlling individual lights and rooms/zones
- [Scenes](docs/scenes.md) — recalling and creating scenes
- [Event Stream](docs/events.md) — subscribing to live state changes
- [Advanced: Effects & Animations](docs/effects.md) — color loops, dynamic scenes, gradient strips
- [Sample App](Examples/HueKitDemo/) — SwiftUI demo showing every feature

## Requirements

- iOS 15+ / macOS 12+ / tvOS 15+ / watchOS 8+
- Swift 5.9+
- A Philips Hue Bridge running firmware **1948086000 or newer** (when CLIP v2 shipped)

## Roadmap

### v1.0 (in progress)
- [x] Package skeleton
- [ ] Bridge discovery (mDNS + cloud)
- [ ] Pairing flow (button press → bearer token)
- [ ] Lights: list / get / set on / set brightness / set color (xy, CT, HSV)
- [ ] Groups (rooms/zones): list / get / set state
- [ ] Scenes: list / recall
- [ ] SSE event stream with auto-reconnect
- [ ] Tests against a mock CLIP v2 server
- [ ] DocC documentation
- [ ] Example SwiftUI app

### v1.1+
- [ ] Smart scenes (dynamic / cycling)
- [ ] Entertainment API (streaming, low-latency — for music/video sync)
- [ ] WLED bridge adapter (same API, different transport)
- [ ] Sensors (motion, daylight, contact)

## License

MIT — see [LICENSE](LICENSE).

## Acknowledgements

Built by [Ahmed Ayub](https://github.com/ahmedayoub95) — extracted and generalized from production work on [ZenImmersive](https://apps.apple.com/), a meditation app that syncs Philips Hue lighting to guided sessions.
