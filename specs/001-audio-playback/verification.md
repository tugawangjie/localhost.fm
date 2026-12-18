# Feature 001 verification

## Requirements traceability

| Requirement | Automated or build verification | Physical verification |
| --- | --- | --- |
| iOS 17.0+, MP3, original packaged recording, AC1 | Verify deployment settings and bundled MP3; hosted tests resolve the application bundle resource and play it | Install and play the original sample |
| AC2. Launch silence | Controller starts in Ready with inactive playback; UI launches with Play | Listen without touching the control |
| AC3. One control | UI verifies one button at startup and after repeated failures | Inspect the screen |
| AC4. Start at zero | Hosted test checks initial playhead within 250 ms of zero and observes advancement | Listen for the opening cue |
| AC5. Pause and retain position | Hosted test verifies the player stops and position stays within 20 ms of the paused offset | Pause mid-recording and listen for silence |
| AC6. Resume | Hosted test verifies the same player resumes at the retained offset and advances; UI verifies label changes | Listen for continuity |
| AC7. Reflect playback | UI verifies Play and Pause labels for start, pause, completion, and a missing resource | Compare label to audible output |
| AC8. Offline playback | Verify bundled resource loading and absence of networking in playback | Fresh launch in airplane mode with Wi-Fi off |
| AC9. Silent mode | Inspect use of the playback audio session category | Listen through the iPhone speaker in Silent mode |
| AC10. Natural completion and restart | Hosted test lets the final portion finish naturally, checks zero and no autoplay, and plays again; UI waits for the entire remaining recording to finish | Listen for end, silence, and opening cue on replay |
| AC11. Rapid interactions | Hosted test checks one player identity, playback state, and actual activity across 32 toggles | Tap rapidly and check for audio overlap or label drift |
| Missing, empty, unsupported, damaged files | Hosted tests exercise malformed inputs and repeated taps; UI verifies enabled Play when the resource is missing | Use a Debug build with the missing-audio launch option if needed |
| Reported decode error or unsuccessful completion | Hosted tests invoke the actual delegate entry points, check the failed player stops and is discarded, verify restart near zero, and check stale callbacks are ignored | Verify a real decoder callback only if a qualifying fixture is available |
| Manual retry and logging | Hosted tests use a missing file that becomes available and verify restart; playback failure logs can be inspected in the test run | Confirm each failed tap logs an error and the screen stays responsive |
| OS interruption | Hosted test posts interruption notifications and verifies pause, retained position, and no automatic resume | Interrupt with a phone call and verify tap-to-resume |
| Feature scope | Inspect target settings and source for background audio capabilities, persistence, and dependencies | Check the foreground experience |

The truncated MP3 fixture exercises malformed input rejection.
The deterministic decode test invokes the AVAudioPlayer delegate entry point after real playback begins.
A fixture that causes the decoder itself to report an error mid-playback remains unverified.

## Physical iPhone checklist

Record the iPhone model, iOS version, app build, audio route, and result of each step.
Install the build without launching it and run without the debugger attached.

- [ ] Enable airplane mode and turn Wi-Fi off before first launch.
- [ ] Launch the app, confirm silence and exactly one enabled Play control, then tap Play and listen for the opening cue.
- [ ] Pause mid-recording and confirm audio stops and the control reads Play.
- [ ] Tap Play and confirm the recording continues from the retained position and the control reads Pause.
- [ ] Let the recording finish and confirm the control returns to Play and audio stays silent until the next tap.
- [ ] Tap Play again and confirm the opening cue plays.
- [ ] Tap repeatedly in quick succession and confirm audio never overlaps and the control matches the final audible state.
- [ ] Enable Silent mode and start playback in the foreground through the speaker.
- [ ] While audio is playing, trigger an OS interruption such as an incoming phone call, end the interruption, and confirm playback remains paused until tapped.
- [ ] If available, run the Debug missing-audio scenario and confirm each tap leaves a responsive, enabled Play control and logs a failure.
