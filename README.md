# HueKit

A modern Swift client for **Philips Hue (CLIP v2)** and **WLED** — async/await, fully typed, single `import HueKit`.

![CI](https://github.com/ahmedayoub95/HueKit/actions/workflows/swift.yml/badge.svg)

## Quick start

### Philips Hue only

```swift
import HueKit

// 1. Discover bridges via Signify's cloud endpoint
let bridges = try await HueDiscovery.discoverViaCloud()
// or use a known IP directly:
// let bridge = HueBridge(id: "ecb5fa...", ipAddress: "192.168.1.10")

guard let bridge = bridges.first else { fatalError("No bridge found") }

// 2. Pair (press the link button on the bridge first)
let credentials = try await bridge.pair(appName: "MyApp", deviceName: "iPhone")

// 3. Control lights
let client = HueClient(bridge: bridge, credentials: credentials)
try await client.apply(.init(isOn: true, brightness: 0.8, color: .rgb(red: 255, green: 128, blue: 0)))

// Target a specific light
try await client.apply(.init(isOn: true, brightness: 1.0), to: .hueLight(id: "abc-123"))

// 4. Live updates via Server-Sent Events
for try await eventData in client.eventStream() {
    print("Hue event:", String(data: eventData, encoding: .utf8) ?? "")
}
```

### WLED only

```swift
import HueKit

let device = WLEDDevice(ipAddress: "192.168.1.50")
let client = WLEDClient(device: device)

// Apply to the whole device
try await client.apply(.init(isOn: true, brightness: 0.6, color: .rgb(red: 0, green: 200, blue: 255)))

// Target a specific WLED segment
try await client.apply(.init(isOn: true, brightness: 1.0), to: .wledSegment(id: 0))

let info = try await client.info()
print("Device name:", info.name ?? "—")
```

### Hue + WLED together

```swift
import HueKit

let hueClient = HueClient(bridge: bridge, credentials: credentials)
let wledClient = WLEDClient(device: WLEDDevice(ipAddress: "192.168.1.50"))

let unified = UnifiedLightController(controllers: [hueClient, wledClient])

// Fans out concurrently; collects all failures into UnifiedApplyError
try await unified.apply(.init(isOn: true, brightness: 0.5, color: .kelvin(3000)))
```

## Color

```swift
LightColor.rgb(red: 255, green: 128, blue: 0)   // warm orange
LightColor.xy(x: 0.4, y: 0.35)                  // CIE xy chromaticity
LightColor.mirek(250)                            // 4000 K colour temperature
LightColor.kelvin(2700)                          // warm white (→ mirek)
```

> **Note:** WLED has no native colour-temperature support — `.mirek` throws `WLEDError.unsupportedColorRepresentation`. Use `.rgb` or `.xy` instead.

## TLS / self-signed certificates

Hue bridges use self-signed TLS certificates. `HueClient` ships a `URLSessionTaskDelegate` (Darwin only, guarded by `#if canImport(Security)`) that accepts the bridge cert when the CN matches the bridge ID. Disable it by passing your own `URLSession` to `HueClient(bridge:credentials:urlSession:)`.

## Installation

### Swift Package Manager

```swift
.package(url: "https://github.com/ahmedayoub95/HueKit", from: "1.0.0")
```

## Requirements

| Platform | Minimum |
|---|---|
| iOS | 15.0 |
| macOS | 12.0 |
| tvOS | 15.0 |
| watchOS | 8.0 |

Swift 5.9+

## Roadmap

### v1.0
- [x] Package skeleton
- [x] `LightColor` — RGB ↔ xy, mirek, kelvin helpers
- [x] `LightState` / `LightController` protocol
- [x] `HueClient` — CLIP v2 lights list, set, event stream (SSE)
- [x] Bridge pairing (link-button flow)
- [x] Cloud bridge discovery
- [x] `WLEDClient` — JSON state API
- [x] `UnifiedLightController` — concurrent fan-out across vendors
- [x] URLProtocol-based test suite
- [x] GitHub Actions CI
- [ ] Groups (rooms / zones)
- [ ] Scenes: list / recall
- [ ] DocC documentation
- [ ] Example SwiftUI app

### v1.1+
- [ ] Local mDNS / Bonjour discovery
- [ ] SSE auto-reconnect with exponential back-off
- [ ] Entertainment API (low-latency streaming)
- [ ] Sensors (motion, daylight, contact)

## License

MIT — see [LICENSE](LICENSE).

## Acknowledgements

Built by [Ahmed Ayub](https://github.com/ahmedayoub95) — extracted and generalized from production work on [ZenImmersive](https://apps.apple.com/), a meditation app that syncs Philips Hue and WLED lighting to guided sessions.
