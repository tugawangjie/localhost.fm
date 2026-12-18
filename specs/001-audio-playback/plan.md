# Feature 001 — Basic Audio Playback: Implementation Plan

**Status:** Ready for implementation planning and execution following specification alignment.

## 1. Overview

Implement the foundational audio playback functionality for localhost.fm, a personal, offline-first iOS music player.

The application will allow a user to play, pause, and resume a bundled MP3 recording without an internet connection. The implementation will establish a minimal, maintainable foundation for future music import, persistent storage, and background playback.

This plan defines how the requirements established in `spec.md` will be implemented. The specification remains the source of truth for feature behavior.

## 2. Technical Context

| Category | Decision |
|---|---|
| Target platform | iOS |
| Minimum deployment target | iOS 17.0 |
| Programming language | Swift |
| UI framework | SwiftUI |
| Development environment | Xcode |
| Audio framework | AVFoundation |
| Audio player | AVAudioPlayer |
| Audio format | MP3 |
| Audio source | Bundled original audio recording |
| Audio session | AVAudioSession `.playback` category |
| Error handling | Runtime error detection and handling |
| Network dependency | None |
| Database | None |
| Backend | None |
| Third-party dependencies | None |
| Testing | Automated tests, iOS Simulator, physical iPhone |

## 3. Architectural Decisions

### 3.1 Native iOS Development

Use Swift and SwiftUI to provide direct access to Apple's native frameworks and minimize external dependencies.

Prioritize platform integration, maintainability, and implementation simplicity over cross-platform portability.

### 3.2 Audio Playback

Use AVFoundation's `AVAudioPlayer` to implement local audio playback.

AVAudioPlayer provides the required playback controls, playback position management, completion notifications, and decoding error callbacks without introducing unnecessary streaming functionality.

### 3.3 Audio Source

Package one original MP3 recording as an application bundle resource.

Resolve the resource URL during application setup and provide it to the playback controller.

The playback controller must not depend on a hardcoded bundle resource location. This allows future features to provide audio from imported files or app-private storage without unnecessarily modifying playback logic.

### 3.4 Error Handling

Use runtime error handling rather than full-file validation before playback.

Reject files that cannot be located, opened, or started. If a decoding error is reported during playback, stop playback, update the application state, and display an error.

The application is not required to detect every possible form of audio corruption.

### 3.5 Audio Session

Configure `AVAudioSession` with the `.playback` category so intentionally initiated audio remains audible while the device is in Silent mode.

Background playback capabilities and lock-screen controls remain outside the scope of this feature.

## 4. System Architecture

Use a minimal architecture consisting of three application responsibilities:

- Application setup and audio source resolution.
- User interface and presentation.
- Audio playback and state management.

The application setup resolves the bundled audio resource and initializes a long-lived playback controller.

The SwiftUI view observes the controller's state and forwards user interactions to it.

The playback controller owns and manages a single AVAudioPlayer instance.

### Component Responsibilities

| Component | Responsibility |
|---|---|
| Application entry point | Initialize and retain the playback controller; resolve the bundled audio resource. |
| Playback view | Display the playback control and error messages; forward user interactions. |
| Playback controller | Manage playback state, player lifetime, user actions, completion, and errors. |
| AVAudioPlayer | Decode and play the audio file. |
| Bundled MP3 | Provide a deterministic, offline audio source. |

Do not introduce additional architectural layers, player abstractions, dependency injection frameworks, or source-management frameworks unless required to satisfy the specification.

## 5. Proposed Project Structure

```text
localhost.fm/
├── README.md
├── specs/
│   └── 001-audio-playback/
│       ├── spec.md
│       ├── research.md
│       ├── plan.md
│       └── tasks.md
├── localhost.fm.xcodeproj/
├── localhost.fm/
│   ├── App/
│   │   └── LocalhostFMApp.swift
│   ├── Views/
│   │   └── PlaybackView.swift
│   ├── Playback/
│   │   ├── PlaybackController.swift
│   │   └── PlaybackState.swift
│   └── Resources/
│       └── sample.mp3
├── localhost.fmTests/
└── localhost.fmUITests/
```

The structure is proposed rather than mandatory. Adapt naming and organization to Xcode conventions and existing repository contents while preserving component responsibilities.

## 6. Playback State Management

Represent playback using four logical states:

| State | Description |
|---|---|
| Ready | Audio is available and positioned at the beginning. |
| Playing | Audio playback is active. |
| Paused | Audio playback is stopped temporarily at its retained position. |
| Error | Audio cannot be played or a playback failure has occurred. |

### State Transitions

| Current state | Event | Resulting state |
|---|---|---|
| Ready | User presses Play successfully | Playing |
| Playing | User presses Pause | Paused |
| Paused | User presses Play successfully | Playing |
| Playing | Audio finishes successfully | Ready |
| Ready or Paused | Playback fails to start | Error |
| Playing | Decoding error is reported | Error |
| Initialization | Audio resource cannot be loaded | Error |

On successful completion, reset the playback position to zero and leave the application in a non-playing state.

An error state must never be presented as active playback.

Recovery and retry behavior must follow the specification. If unspecified, do not introduce automatic retries.

### State Consistency

- Maintain one authoritative playback state.
- Update the interface only after playback actions succeed or fail.
- Process user interactions and player callbacks on the main actor.
- Ensure rapid interactions do not create multiple simultaneous players.
- Prevent the displayed playback state from becoming inconsistent with the actual player state.

## 7. User Interface

Implement one SwiftUI playback screen containing:

- A single playback control that displays Play or Pause according to the current state.
- An error message when playback cannot be performed.

The application must not automatically begin playback when launched.

The interface must reflect changes in playback state, including successful completion and runtime errors.

Visual customization beyond the specification is outside the scope of Feature 001.

## 8. Error Handling

Handle the following conditions:

| Failure | Expected behavior |
|---|---|
| Missing audio resource | Remain non-playing and display an error. |
| Empty audio file | Remain non-playing and display an error if opening or playback fails. |
| Unsupported audio file | Remain non-playing and display an error if rejected by the player. |
| Player initialization failure | Remain non-playing and display an error. |
| Playback startup failure | Remain non-playing and display an error. |
| Reported decoding failure | Stop playback, enter the error state, and display an error. |
| Unsuccessful playback completion | Enter the error state and display an error. |

The application must not crash because of these failures.

Full-file decoding before playback, automatic file repair, and detection of unreported audio corruption are outside the scope of this feature.

## 9. Concurrency and Player Lifetime

Retain a single playback controller for the lifetime of the application.

The controller must own no more than one active audio player.

Use main-actor isolation for playback state mutations and user interface updates. Ensure delegate callbacks are handled consistently with this isolation.

Avoid introducing unnecessary background threads, custom synchronization mechanisms, or concurrent playback operations.

Keep player ownership independent of an individual SwiftUI view's lifetime to reduce future refactoring when background playback is introduced.

## 10. Testing Strategy

### 10.1 Automated Testing

Verify:

- The application starts in a non-playing state.
- The playback control displays the correct label.
- Playback state transitions follow successful user actions.
- Pausing retains the playback position.
- Successful completion resets the playback position.
- Failed initialization and startup produce an error state.
- Reported decoding failures produce an error state.
- Rapid interactions do not create overlapping playback.

Use actual audio fixtures where appropriate. Test state transitions independently where practical without introducing unnecessary production abstractions solely for testing.

### 10.2 Audio Fixtures

Use the following test inputs:

| Fixture | Purpose |
|---|---|
| Valid original MP3 | Verify normal playback behavior. |
| Missing file URL | Verify missing resource handling. |
| Zero-byte file | Verify empty file handling. |
| Unsupported file | Verify unsupported input handling. |
| Damaged MP3 | Verify reported decoding error handling. |

Invalid fixtures must remain test-only resources.

A damaged MP3 that triggers a mid-playback decoding error must be verified against the actual playback API. Do not assume that every damaged file will trigger an error.

### 10.3 Simulator Testing

Test the application on:

- An available iOS 17 simulator runtime.
- An available iOS 26 simulator runtime.

Record the exact operating system versions tested.

If iOS 17.0 is unavailable, document the remaining compatibility verification gap.

### 10.4 Physical Device Testing

Verify on the developer's iPhone:

- Audio begins only after user interaction.
- Playback starts from the beginning.
- Pause stops audio and retains the playback position.
- Resume continues from the retained position.
- Successful completion resets playback.
- Rapid interactions do not cause overlapping audio.
- Audio remains audible in Silent mode.
- A fresh installation plays audio in airplane mode with Wi-Fi disabled.

Use a short original recording with distinguishable audible cues to make playback position and continuity easier to verify.

## 11. Implementation Sequence

### Phase 1 — Project Foundation

Initialize the native iOS project, configure the deployment target, establish the project structure, and prepare the bundled audio resource.

### Phase 2 — Playback Controller

Implement resource initialization, audio session configuration, player ownership, playback state, play/pause operations, completion handling, and runtime error handling.

### Phase 3 — User Interface

Implement the SwiftUI playback screen and connect it to the playback controller.

### Phase 4 — Automated Testing

Implement tests for playback state transitions, invalid audio inputs, completion behavior, and rapid interactions.

### Phase 5 — Device Verification

Build and run the application on available simulators and the physical iPhone. Verify offline playback, Silent mode behavior, and all remaining acceptance criteria.

### Phase 6 — Documentation

Record implementation decisions, test results, known limitations, and any unresolved verification gaps.

## 12. Out of Scope

The following functionality must not be implemented as part of Feature 001:

- Background playback.
- Lock-screen media controls.
- Music import.
- Persistent music storage.
- Music libraries and playlists.
- Playback persistence across application launches.
- Remote streaming and downloads.
- Authentication.
- Backend services.
- Database integration.
- Android support.
- Full-file audio validation before playback.

## 13. Future Extensibility

The implementation must preserve a minimal separation between audio source resolution, playback logic, and presentation.

Future music import may provide a different file URL to the playback controller.

Future background playback may extend player lifetime management and audio session configuration.

Do not implement speculative infrastructure for these features during Feature 001.

## 14. Definition of Done

Feature 001 is complete when:

- All requirements and acceptance criteria in `spec.md` are satisfied.
- The application builds successfully with an iOS 17.0 deployment target.
- The bundled MP3 plays without an internet connection.
- Play, pause, resume, and successful completion behave as specified.
- Detected audio failures are handled without crashing.
- Rapid interactions do not produce overlapping audio.
- Silent mode behavior matches the approved technical decision.
- Automated tests pass.
- Required physical device checks are completed.
- Compatibility and testing gaps are explicitly documented.
- No out-of-scope functionality has been introduced.

## 15. Remaining Setup and Verification

- Confirm available simulator runtimes.
- Configure physical device pairing and code signing.
- Create and package the original MP3 recording.
- Verify the actual project builds and runs.
- Align the specification's corrupted-file requirements with the approved runtime error-handling decision.
- Confirm that the specification reflects the approved Silent mode behavior.

These items must be addressed during implementation and verification. No additional broad technology research is required.
