# HueKit — Next Steps for Ahmed

Private notes (gitignored or moved before publishing). Roadmap for getting v1.0 shipped on GitHub.

## Weekend 1 — Discovery + Pairing (the v0.1 milestone)

**Goal: `HueDiscovery.findBridges()` and `bridge.pair(...)` work end-to-end against a real Hue bridge.**

1. **Bridge discovery**
   - mDNS via `NWBrowser` (Network.framework) — service type `_hue._tcp`
   - Fallback: hit `https://discovery.meethue.com` — returns JSON list of bridges on your network
   - Return `[HueBridge]` deduped by id

2. **Bridge metadata**
   - Once you have an IP, GET `https://<ip>/api/config` — returns model, swversion, mac, etc.
   - Validate firmware ≥ 1948086000 (CLIP v2 cutoff). Throw `.unsupportedBridgeFirmware` if older.

3. **Pairing flow**
   - User presses link button on bridge
   - POST `https://<ip>/api` with body `{"devicetype": "appName#deviceName", "generateclientkey": true}`
   - Response: `[{"success": {"username": "...", "clientkey": "..."}}]` OR `[{"error": {"type": 101, "description": "link button not pressed"}}]`
   - Return `HueCredentials` on success, throw `.linkButtonNotPressed` on error 101

4. **Tests**
   - Mock `URLProtocol` that returns canned responses
   - Unit-test the pair() success and error cases

5. **Polish**
   - Decent README quickstart
   - Tag `v0.1.0`, push to GitHub
   - **Tweet about it** — start building visibility while you keep building

## Weekend 2 — Lights & Groups (the v0.2 milestone)

- Implement `LightsAPI`: list, get, setOn, setBrightness, setColorXY, setColorTemperature
- Implement `GroupsAPI`: same surface for rooms and zones
- All against `/clip/v2/resource/light` and `/clip/v2/resource/grouped_light`
- Strongly-typed models for `Light`, `Group`, `Color`, `Dimming`, `ColorTemperature`
- Tests against more mocked responses (download real CLIP v2 response samples from your ZenImmersive logs)

## Weekend 3 — SSE Event Stream (the v0.3 milestone)

This is the differentiator. None of the existing Swift SDKs do this.

- GET `https://<ip>/eventstream/clip/v2` with header `Accept: text/event-stream` and `hue-application-key: <key>`
- Use `URLSession` with `URLSessionDataDelegate.urlSession(_:dataTask:didReceive:)` to stream the chunked response
- Parse SSE format (`data: <json>\n\n`), decode events
- Expose as `AsyncThrowingStream<HueEvent, Error>`
- Auto-reconnect on disconnect with exponential backoff
- Tests: feed mock SSE chunks through a fake `URLProtocol`

## Polish (1-2 evenings before public launch)

- DocC catalog for every public symbol
- GitHub Actions: `swift test` on every push, on macOS-14
- README badges: Swift Package Index, license, swift versions
- Submit to https://swiftpackageindex.com
- Create a small SwiftUI sample app in `Examples/HueKitDemo` that uses every feature
- **Post on /r/swift and Hacker News** when v1.0 ships. Frame as "modern, async/await, CLIP v2 — finally."

## Promotion (the part most devs forget)

A flagship repo only works if people see it. After v1.0:

1. **Twitter/X thread** with code snippets + the killer feature (SSE events). Tag @PhilipsHue.
2. **r/swift post** — "Released HueKit, a modern Swift package for Philips Hue."
3. **Hacker News Show HN** — only post if you're proud of the README and have a demo GIF.
4. **iOS Dev Weekly** submission (Dave Verwer).
5. **Pin it on your GitHub profile** — replace the current forks.
6. **Add it to your LinkedIn Featured section** — recruiter eyeball magnet.
7. **Update your resume:** "Open-source maintainer: HueKit (Swift package for Philips Hue v2 API)."

By the time you've done this, your GitHub no longer contradicts your resume.

## Cron reminder

Worth scheduling a weekly nudge to keep momentum on this. Want me to set one up?
