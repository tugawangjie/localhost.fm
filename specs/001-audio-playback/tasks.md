# Feature 001 - Basic Audio Playback Tasks

## Readiness review

**Readiness: pending specification alignment and the Error-state decision below.**
The approved stack and project structure are sufficient to plan the work.
The specification requires outstanding behavior questions to be resolved before implementation.

Reviewed the [project vision](../../README.md), [feature specification](spec.md), [audio-source research](research.md), [native iOS ADR](../../docs/adr/001-native-ios-development.md), [audio error ADR](../../docs/adr/002-audio-error-handling), and the approved plan supplied in the review conversation.
The approved plan has no checked-in `plan.md` in this checkout, and a separate technical validation report was unavailable for review.
Apple API references cited below supplement the review of the material supplied.

- The checkout contains documentation and ADRs.
  The proposed Xcode project, application target, test targets, and bundled asset are all new work.
  Keep the plan's application setup, SwiftUI presentation, and playback-controller responsibilities using Xcode conventions.
- The approved plan resolves the specification's platform and format questions and supersedes the audio-source research's provisional options.
  Use Swift, SwiftUI, AVFoundation and one `AVAudioPlayer` on iOS 17.0 or later, with an original bundled MP3 and no network or third-party dependencies.
  Creating the recording and arranging signing are setup work covered by the plan.
- The README's background and locked-device playback goals are future work.
  The approved `.playback` audio session adds foreground Silent mode audibility, which is absent from the numbered criteria and should be recorded in the specification as directed by the plan.
  Keep the background audio capability and lock-screen controls outside Feature 001. [Apple playback category](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/playback)
- “Remain paused” on failure and “keep it paused” at natural completion describe the observable result.
  The plan uses **Error** for a failure, **Ready** for a completed track at position zero, and **Paused** for a user pause with a retained position.
  Record this mapping in the specification to prevent tests from expecting the same internal state for all three outcomes.
- The specification and accepted ADR agree on runtime failure handling and crash-free behavior for malformed inputs.
  An error message is verifiable when lookup, open, or playback fails or when an unsuccessful completion or decoding error is reported.
  An assertion that every damaged MP3 raises a decoder error is unsupported.
  A fixture that fails at initialization covers the open failure only. [Apple decode delegate](https://developer.apple.com/documentation/avfaudio/avaudioplayerdelegate/audioplayerdecodeerrordidoccur(_:error:))
- The controller needs to check the result of `play()`, use `pause()` for a resumable pause, and explicitly rewind on successful completion.
  Stopping alone leaves the current offset unchanged. [Apple play](https://developer.apple.com/documentation/avfaudio/avaudioplayer/play()) · [Apple pause](https://developer.apple.com/documentation/avfaudio/avaudioplayer/pause()) · [Apple stop](https://developer.apple.com/documentation/avfaudio/avaudioplayer/stop())
- “From the beginning,” “retained position,” and “rapidly” need concrete test observations.
  Compare the player position before and after a pause and at the start of replay, use a bounded wait for progress or completion, and document any timing tolerance.
  Use a repeatable burst of taps and compare state with actual player activity and player count.
  Confirm audible behavior separately on the iPhone.
- The plan has no state transition for a tap in **Error**, and the prohibition on automatic retries does not determine manual retry behavior.
  The plan also calls for display and playback state to agree, but specifies no foreground interruption behavior.
  Apple documents that the normal completion callback is not called for an interruption.
  Verify state consistency under an interruption and obtain a developer decision if that requires defining new recovery behavior. [Apple completion delegate](https://developer.apple.com/documentation/avfaudio/avaudioplayerdelegate/audioplayerdidfinishplaying(_:successfully:))

## Tasks

The prerequisites in each row are direct dependencies.
The review host has Xcode 26.4.1 and lists the iOS 26.4 simulator runtime (26.4.1, build 23E254a).
No iOS 17 runtime was listed.
T02 still needs to confirm the device setup and recheck runtimes before verification.
**AC1-AC8** follow the numbered criteria in [spec.md](spec.md).
**E1** covers lookup, open, and startup failures; **E2** covers reported decode errors; **E3** covers crash-free malformed inputs; **E4** excludes full-file validation; **E5** covers completion and reset; **E6** covers rapid taps.
**P1** covers Silent mode and **P2** covers unsuccessful completion, both from the approved plan.

| ID | Action and completion check | Prerequisites | Coverage |
| --- | --- | --- | --- |
| T01 | Align the specification with approved iOS 17.0+, bundled original MP3, foreground Silent mode, the Ready/Paused/Error mapping, and runtime error semantics. Record the developer's decision on whether the sole control remains visible but disabled in Error or permits a user-initiated retry. If retry is approved, specify its start position and when the message clears. Keep automatic retries out. | None | AC1, AC3, AC7, E1-E5, P1-P2 |
| T02 | Record Xcode and available iOS 17 and iOS 26 runtimes. Identify the developer iPhone and confirm pairing, signing team, and an available install path for the device run. Record a missing runtime or device prerequisite. | None | Verification setup |
| T03 | Create one short original MP3 with audible cues at the start and later positions. Record its provenance and cue times for the physical checks. | T01 | AC1, AC4-AC6, E5 |
| T04 | Create the native iOS app project and app, unit-test, and UI-test targets. Set deployment target to iOS 17.0, configure a shared scheme for automated builds and tests, and verify the initial project builds on an available simulator. | T01 | Build foundation |
| T05 | Implement the four approved states in a main-actor controller that accepts a file URL and owns at most one player. Handle opening failure without crashing. Retain the player and delegate relationship for the required lifetime. | T04 | AC2, E1, E3, E4, E6 |
| T06 | Add the original MP3 to the application target's bundle resources. Resolve its optional URL at app setup and pass it to one app-lifetime playback controller. Route missing resources to Error and verify setup creates no active playback. | T03, T04, T05 | AC1, AC2, AC8, E1 |
| T07 | Configure the audio session for foreground `.playback`. Activate on intentional playback when needed, handle session configuration/activation failures through the non-playing error path, and leave background audio capabilities out of the target. | T05 | AC2, E1, P1 |
| T08 | Implement the toggle. Start Ready at zero, publish Playing only after a successful `play()`, use `pause()` to retain position, and resume the existing player. Handle `play() == false` for start or resume. Serialize taps with callbacks on the main actor. | T05, T07 | AC4-AC7, E1, E6 |
| T09 | Handle successful completion by resetting position to zero and returning to Ready. Handle reported decoder failures and unsuccessful completion by entering a non-playing Error state, stopping playback when needed, and preserving the error through duplicate or stale events. | T08 | AC7, E2, E5, E6, P2 |
| T10 | Bind one SwiftUI Play/Pause control and an error message to controller state. Use Play for Ready and Paused and Pause for Playing. Apply the approved Error-state behavior, with no additional playback controls. | T06, T09 | AC2-AC7, E1-E2, E5, P2 |
| T11 | Prepare test-only missing-resource and missing-URL cases, a zero-byte file, an unsupported file, and one or more damaged MP3 candidates. Characterize each using `AVAudioPlayer` and record where it fails or whether it completes. Identify a mid-playback fixture only when playback starts and the actual delegate reports a decode error. | T03, T04 | E1-E4 |
| T12 | Add controller tests using the valid MP3 for initial state, playback from zero, advancement, retained pause position, resumed advancement, natural completion, and replay from zero. Exercise a rapid burst and taps near completion, and assert one player and state consistent with playback. Use bounded waits and record the timing tolerance. | T06, T09 | AC2, AC4-AC7, E5-E6 |
| T13 | Add automated tests for lookup failure, open failure, a start/resume rejection, reported decoding failure, and unsuccessful completion. Test the existing controller callback/error paths deterministically when platform failures cannot be induced reliably, with no new production player abstraction solely for tests. Use malformed fixtures for crash-free coverage and a verified mid-playback fixture for actual decoder integration coverage. | T06, T09, T11 | AC7, E1-E4, P2 |
| T14 | Add UI tests for a fresh launch with one Play control, tap to Pause and back to Play, completion back to Play, and visible errors with the approved control behavior. Use test-only fixture substitution for error presentation and verify the app remains responsive. | T10, T11 | AC2-AC7, E1-E3, E5, P2 |
| T15 | Verify the full app builds with the iOS 17.0 deployment target for simulator and generic iOS device. Inspect build settings and the app bundle for the original MP3, test-only fixture exclusion, and absence of background audio mode. Record the shared scheme and reproducible build commands. | T10, T11 | AC1, AC8, E4, P1, build verification |
| T16 | Run `xcodebuild test` with the shared scheme on available iOS 17 and iOS 26 simulator destinations. Record exact OS/runtime versions and test results. If iOS 17.0 or another required runtime is unavailable, record the specific compatibility gap. Include a foreground interruption smoke check for stale visual state and document any behavior decision still needed. | T02, T12-T15 | AC2-AC7, E1-E6, P2 |
| T17 | Sign and deploy the normal app build to the developer iPhone without the debugger attached. In the foreground, check launch silence, one control and correct label, starting cue, pause silence, resume continuity, natural completion and replay, and rapid taps with no audible overlap. Repeat playback in Silent mode through the phone speaker. Record the model, iOS version, build, and outcomes. | T02, T15 | AC2-AC7, E5-E6, P1 |
| T18 | On the physical iPhone, install a fresh copy without launching, then enable airplane mode and explicitly disable Wi-Fi before first launch. Confirm launch silence and audible playback on tap from the packaged sample. Where a test build and verified fixture are available, repeat the in-playback decode failure check on-device and record what the API reports. | T17, T11 | AC1-AC2, AC4, AC8, E2-E3 |
| T19 | Record build, automation, and physical outcomes against the coverage map. Review the implementation for runtime-only validation and feature scope. Keep missing simulator or decoder integration evidence explicit and seek approval before accepting a verification waiver. | T16, T18 | All |

## Parallel work

- T01 and T02 are independent.
  After T01, the original recording (T03) and project setup (T04) can proceed independently.
- Fixture characterization (T11) can proceed alongside playback and UI work after its prerequisites.
  Use distinct test-only asset locations and app resource paths.
- Controller success tests (T12), controller failure tests (T13), and UI tests (T14) can proceed independently once their own prerequisites are met.
  T15 can start while those tests are being written.
- Simulator execution (T16) and physical verification (T17-T18) can run independently after the required build and setup.

## Acceptance coverage

| Specification criterion | Implementation | Verification and pass condition |
| --- | --- | --- |
| AC1. Use a prepackaged sample | T03, T06 | T15, T18. The app bundle contains the original MP3 and a fresh offline install plays it. |
| AC2. No autoplay at launch | T06-T07, T10 | T12, T14, T16-T18. The initial state is non-playing, the control shows Play, and the phone is silent until the first tap. |
| AC3. One playback control | T10 | T14, T16-T17. The screen exposes one playback control, including the agreed Error presentation. |
| AC4. Start at the beginning | T08, T10 | T12, T14, T16-T18. A first tap starts from position zero and the first audible cue plays. |
| AC5. Pause and retain position | T08, T10 | T12, T14, T16-T17. Playback stops advancing while paused, and audio becomes silent. |
| AC6. Resume from retained position | T08, T10 | T12, T14, T16-T17. The same player advances from the saved offset and the audio continues at the corresponding cue. |
| AC7. Reflect playback state | T08-T10 | T12-T14, T16-T17. The control shows Pause only while playing and shows the applicable non-playing presentation on pause, completion, and failure. |
| AC8. Play offline | T03, T06 | T15, T18. The first launch and tap-to-play succeed with airplane mode on and Wi-Fi off. |

## Remaining approval and verification

- **Developer approval required** for the Error-state tap behavior and for any interruption or retry behavior that would add to the approved scope.
  T01 records specification alignment for decisions already approved in the plan.
- **Developer approval required only if a waiver is needed.**
  If the damaged fixtures never produce a real mid-playback callback, direct callback tests can verify the response to a reported error.
  Record the missing real-decoder evidence and request approval before treating that test coverage as sufficient for completion.
- Simulator availability, signing and pairing, the original recording, and all actual build and test results are implementation or verification work.
  The exact iOS 17.0 run remains a compatibility gap if that runtime is unavailable even when a later iOS 17.x run passes.

## Current pre-implementation review

The developer approved foreground Silent mode, a transition to Ready after successful completion, and failure handling that logs the error, enters Paused with Play enabled, and retries from zero on the next tap.
Apply the updated specification and ADR 002 to T05–T10 and T13–T14, including verification of logging and manual retry.
The checked-in plan is available and its technical architecture is unchanged.
Its error display and four-state descriptions are superseded by the updated specification.
T01 remains open pending the state decision for operating-system interruptions.

T02 is partially complete.
Xcode 26.4.1 lists an available iOS 26.4 simulator and no iOS 17 runtime.
CoreDevice lists a paired iPhone 15.
Signing, installation, and physical verification are pending.

### Ownership and shared interface

| Owner | Files | Contract and handoff |
| --- | --- | --- |
| Foundation | Xcode project, shared scheme, app entry point, app audio resource | The app owns one controller for its lifetime and passes the bundled MP3 URL to its initializer. |
| Playback | Playback controller and state | A main-actor observable controller exposes `init(audioURL: URL?)`, read-only state, and `togglePlayback()`. State is Ready, Playing, or Paused. |
| UI | Playback SwiftUI view | The view consumes controller state and calls `togglePlayback()` from one accessible Play or Pause button. |
| Testing | Unit and UI test sources, test-only fixtures, verification matrix | Tests exercise the public controller contract, actual AVAudioPlayer playback, and deterministic failure paths. |
| Lead | Task tracking, integration, and final verification | Review target membership and interfaces, integrate changes, and record actual build, test, and device outcomes. |

After T01, foundation can configure the project while playback, UI, and testing work on their own files against the shared interface.
The lead will integrate foundation first, then playback and UI, and run the complete test suite after adding test sources and fixtures.
