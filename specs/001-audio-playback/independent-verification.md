# Feature 001 independent verification

**Overall status: FAIL.** The app bundles `audio.mp3` but looks for `Something Special.mp3`.
On the iOS 26.4.1 simulator, ordinary playback failed to start on tap and Play remained visible.
The prior [verification report](verification.md) reflects different resource names and earlier builds.

## Requirements and acceptance results

Statuses apply to the audited working tree.
Where the missing resource prevents exercising a downstream behavior, the criterion is BLOCKED.
Playback initiation and offline playback are FAIL because a normal tap in the shipped configuration cannot start audio.

| Requirement | Status | Evidence |
| --- | --- | --- |
| iOS 17.0 and later | BLOCKED | Release deployment target is 17.0 and iOS 26.4.1 ran the tests. The iOS 17 runtime is absent. |
| MP3 and original recording | FAIL | Release bundles an MP3 under an unused filename. The local MP3 is stereo at 44.1 kHz and runs approximately 3 minutes and 58 seconds. The previously tracked original is locally deleted. Provenance and approval of the local replacement are unverified. |
| AC1 Prepackaged sample | FAIL | App bundle contains `audio.mp3`; lookup returns nil. Git ignores the local MP3, making the asset unavailable from the audited patch alone. |
| AC2 Launch silence | BLOCKED | UI launches with Play. The broken asset prevents distinguishing Ready from missing-file Paused in the current build. |
| AC3 Single playback control | PASS | Both UI tests reached the initial single-control assertions without a failure there. |
| AC4 Start from beginning | FAIL | Normal UI tap failed the Pause assertion. Hosted start test failed resolving the sample URL. |
| AC5 Pause and retain offset | BLOCKED | Hosted pause test needs a resolvable asset and active playback. |
| AC6 Resume after pause / retry from zero after failure | BLOCKED | Hosted pause and failure-retry tests need a resolvable asset. Missing-audio UI kept Play enabled. |
| AC7 Control indicates state | BLOCKED | Play was visible in the non-playing state. Playing could not be reached in the audited build. |
| AC8 Offline playback | FAIL | Normal playback cannot start with the bundled resource layout. Source uses a bundle URL and has no network dependency. |
| AC9 Audible in Silent mode | BLOCKED | Controller sets the playback audio session category. Device speaker verification is pending. |
| AC10 Natural completion and restart | BLOCKED | Hosted and UI scenarios require successful startup. |
| AC11 Rapid taps and no overlap | BLOCKED | Hosted one-player test requires successful startup. Rapid physical interactions and callback-boundary behavior remain unverified. |
| Missing, empty, invalid, or unsupported audio | BLOCKED | Missing-audio UI passed. Hosted malformed-input test failed during fixture setup, before iterating cases. |
| Failure logs, cleanup, and manual retry | BLOCKED | Missing-audio UI stayed responsive. Inspect per-tap logging and see the controlled run below for cleanup and retry evidence. |
| Reported unsuccessful completion and decode error | BLOCKED | Hosted tests inject callbacks. A native iOS mid-playback decoder failure has yet to be reproduced. |
| OS interruption retains offset and waits for a tap | BLOCKED | Hosted test posts synthetic notifications and requires active playback. Physical interruption remains pending. |

## Execution

- Xcode 26.4.1, iPhone 17 Pro simulator, iOS 26.4.1 (23E254a).
- Unsigned generic iOS Release and signed generic iOS Debug builds succeeded. The app includes `audio.mp3` and declares iOS 17.0 as minimum.
- Unmodified application and original suite on the audited tree, 1 passed and 7 failed. All 6 hosted failures were missing bundle URL assertions. The missing-audio UI case passed and the normal UI case failed on its two Pause assertions.
- The historical sample from commit `aab1120` was supplied under the expected name in a scratch copy for follow-up testing. This leaves both the audited app and the original recording untouched.
- The first scratch run passed all seven hosted tests and the missing-audio UI test.
  The other UI test runner exited during app launch.
  A full retry passed all nine tests, including both UI tests.
  The scratch result isolates playback behavior from the packaging defect.
- The new hosted rejection test replaces the Objective-C implementation of `AVAudioPlayer.play` only around one synchronous controller tap. It restores the method before yielding and verifies that the retry uses a different player beginning near zero. Run with parallel testing disabled. This simulates the return value and does not provoke a native audio failure.

## Defects and coverage gaps

- The Release filename mismatch is a functional defect. The broad MP3 ignore rule also prevents checkout-only reproduction. Resolve the approved asset and its packaging together.
- The completion UI test treats any return to Play as successful completion. A late decode failure could satisfy it. Its timeout assumes a particular track duration and it never replays.
- Missing-audio UI assertions cannot establish that a tap made a new attempt or logged it. Audio session activation errors, per-failure logging, off-main delegate delivery and stale identity reuse remain untested.
- The interruption test reads position only after the notification; it could miss a jump to a different nonzero offset. It also does not check subsequent playhead advancement.
- Direct rapid controller toggles verify one player identity and active state in steady state. A tap between the player stopping and callback delivery may be dropped while Pause is still shown. That boundary is unverified.
- The eight-byte MP3 fixture tests opening failure. It never reaches the streaming decoder. Polling assertions are nonfatal on timeout and can lead to secondary failures.

## Decoder fixture investigation

A standalone AVAudioPlayer probe ran on macOS 26.5.1 with clean audio, EOF truncation, a zeroed middle third, seeded noise in the middle third, and a removed middle third.
All five started and reported successful completion without a decode callback.
The fixtures did not meet the success condition of advancing after start and subsequently observing a native error callback.
The result applies to these inputs on macOS.
The iOS test invokes the delegate explicitly.
A real iOS runtime decode error remains BLOCKED.
ADR 002 allows corruption to go unreported.

From the repository root, with ffmpeg and Python 3 installed:

```sh
probe_dir=$(mktemp -d)
cp specs/001-audio-playback/decoder-probe/{generate.sh,probe.swift} "$probe_dir"
(
  cd "$probe_dir"
  sh generate.sh
  xcrun swift probe.swift clean.mp3 truncated.mp3 zeros.mp3 noise.mp3 missing-middle.mp3
)
```

## Reproduction

Use fresh derived-data and result-bundle paths for repeat runs.
To reproduce the audited app result, use the audited working tree and its local `audio.mp3`.

```sh
qa_dir=$(mktemp -d)
xcrun simctl list runtimes
xcrun simctl list devices available
sim_id=D14790DB-F306-43D5-AEF7-6CC9BA9B4A32
xcodebuild -project localhost.fm.xcodeproj -scheme LocalhostFM \
  -destination "platform=iOS Simulator,id=$sim_id" -parallel-testing-enabled NO \
  -derivedDataPath "$qa_dir/sim" -resultBundlePath "$qa_dir/current.xcresult" test
xcrun xcresulttool get test-results summary --path "$qa_dir/current.xcresult"
xcodebuild -project localhost.fm.xcodeproj -scheme LocalhostFM \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$qa_dir/ios" CODE_SIGNING_ALLOWED=NO build
app="$qa_dir/ios/Build/Products/Release-iphoneos/LocalhostFM.app"
find "$app" -maxdepth 1 -name '*.mp3'
plutil -extract MinimumOSVersion raw "$app/Info.plist"
mkdir "$qa_dir/fixture"
cp -R localhost.fm.xcodeproj localhost.fm localhost.fmTests localhost.fmUITests "$qa_dir/fixture/"
git show aab1120:localhost.fm/Resources/sample.mp3 \
  > "$qa_dir/fixture/localhost.fm/Resources/Something Special.mp3"
xcodebuild -project "$qa_dir/fixture/localhost.fm.xcodeproj" -scheme LocalhostFM \
  -destination "platform=iOS Simulator,id=$sim_id" -parallel-testing-enabled NO \
  -derivedDataPath "$qa_dir/fixture-build" -resultBundlePath "$qa_dir/fixture.xcresult" test
```

To isolate the rejection scenario, append `-only-testing:LocalhostFMTests/PlaybackStartRejectionTests` to the scratch test command and supply a new result path.
If an iOS 17 runtime becomes available, repeat the test command with its simulator UDID and a fresh result path.

## Environment and device verification

The only installed simulator runtime was iOS 26.4.1.
A paired iPhone 15 was available and signing succeeded in this run.
Physical acceptance remains pending because it requires audible observations, device controls, and a second phone.

## Physical iPhone checklist

Run playback acceptance after the bundled resource lookup is corrected.
Record iPhone model, iOS build, app commit, output route, and result for each check.

```sh
phone_build=$(mktemp -d)
xcrun devicectl list devices
phone_id='<paired iPhone identifier from the device listing>'
xcodebuild -project localhost.fm.xcodeproj -scheme LocalhostFM \
  -configuration Debug -destination "platform=iOS,id=$phone_id" \
  -allowProvisioningUpdates -derivedDataPath "$phone_build" build
xcrun devicectl device install app --device "$phone_id" \
  "$phone_build/Build/Products/Debug-iphoneos/LocalhostFM.app"
```

- [ ] Force-quit the app if already open. Turn on Airplane Mode and turn off Wi-Fi in Settings. Open from the Home Screen without a debugger. Expect silence and exactly one enabled Play control.
- [ ] Tap Play while still offline. Expect the opening cue through the speaker and the Pause label.
- [ ] Tap Pause partway through a recognizable phrase. Expect silence and Play. Wait five seconds, then tap Play. Expect continuation at that phrase and Pause.
- [ ] Let the clip finish. Expect Play and silence for at least five seconds. Tap Play again and expect the opening cue.
- [ ] Tap rapidly ten times and compare the final label to the speaker. Expect one stream at most and Pause only while audible.
- [ ] Confirm speaker volume with Ring mode playback. Pause, enable Silent mode, and tap Play. Expect audible playback through the speaker and Pause.
- [ ] Disable Airplane Mode and confirm call service. Start the track, then answer an incoming call from a second phone. End it, return to the app, and wait five seconds. Expect Play and silence until tapped, then continuation near the interrupted phrase.
- [ ] Force-quit and launch the Debug missing-audio scenario below. Start a device log stream in macOS Console with subsystem `fm.localhost` and category `Playback`. Tap twice. Expect silence, enabled Play after each tap, and a playback failure log for each tap. Ignore the separate initial lookup failure log.

```sh
xcrun devicectl device process launch --device "$phone_id" \
  --terminate-existing fm.localhost.app -- -missing-audio
```
