# Contributing to HueKit

Thanks for your interest. HueKit is a pre-1.0 library being actively developed — early contributions are very welcome.

## Quick start

```bash
git clone https://github.com/ahmedayoub95/HueKit
cd HueKit
swift build
swift test
```

## What needs doing

See the [v1.0 roadmap in README.md](README.md#roadmap). Pick anything unchecked.

## Code style

- Swift API Design Guidelines.
- Public APIs must be `Sendable` and `async`-first (no completion handlers).
- Models are `Codable`. Use `CodingKeys` for snake_case → camelCase mapping.
- No third-party dependencies in the core library.
- Public symbols get DocC comments.

## Tests

Every PR should include tests. Network code is tested against a mock `URLProtocol` that returns canned CLIP v2 responses — see `Tests/HueKitTests/Mocks/`.

## Discussions

Open an issue first for anything bigger than a typo or a small bugfix, so we don't duplicate effort.
