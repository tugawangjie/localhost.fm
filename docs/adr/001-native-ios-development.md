# ADR 001 — Native iOS Development

## Context

localhost.fm is an offline-first personal music player initially targeting iOS. Its core requirements include local audio playback, background playback, music import, local file storage, and system media controls.

## Alternatives Considered

- Native development using Swift and SwiftUI
- Cross-platform development using React Native
- Cross-platform development using Flutter

## Decision

Use Swift and SwiftUI for native iOS development, with AVFoundation for audio playback.

## Rationale

- Direct access to native iOS audio and file management APIs.
- Reduced reliance on third-party libraries.
- Fewer abstraction layers between application logic and platform functionality.
- Simplified integration with future background playback and lock-screen controls.
- Cross-platform support is not an initial project requirement.

## Trade-offs

- Android support would require substantial additional development.
- Developers must learn and maintain platform-specific knowledge.
- The application is dependent on Apple's development ecosystem.

## Consequences

The initial implementation will prioritize native platform integration, simplicity, and maintainability over cross-platform portability.

The decision should be reevaluated if Android support becomes a significant project requirement.

## Validation

Confirm compatibility with the selected minimum iOS deployment target and verify audio playback through simulator and physical device testing.
