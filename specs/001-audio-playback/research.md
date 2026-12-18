# Feature 001 audio source research

## Scope

The [project vision](../../README.md#vision) describes a personal music player that stores music on the device and plays while the app is backgrounded or the device is locked.
[Feature 001](spec.md) requires a prepackaged local sample and offline playback, and puts music import, storage, background playback, and playback persistence outside the initial scope.
iOS and Android are comparison targets for this research.
The initial operating systems, minimum versions, audio format, and technology stack still require developer confirmation.
Platform behavior below is verified against official documentation. Complexity ratings and the proposed test approach are assessments based on the feature scope. No device or build testing was performed.

## Available approaches

| Audio source | Offline availability and advantages | Complexity, permissions, and dependencies | Platform compatibility and limitations |
| --- | --- | --- | --- |
| **Bundled sample file** included in the installed app | Available on a fresh installation in airplane mode. The same known file makes playback and error cases repeatable across builds. | **Low.** Package the file and load it through the platform or framework's resource API. Reading the app's own asset requires no user file or media-library permission, network, backend, or runtime copy when the player can open the packaged resource directly. | iOS can resolve a bundle resource for a local-file player. Android documents playing from `res/raw`. The sample adds to package size, and changing the shipped file requires a new build. [Apple Bundle][apple-bundle] · [Apple AVAudioPlayer][apple-player] · [Android local resources][android-player] |
| **App-private file** copied, downloaded, or supplied through test tooling | Plays offline once it is present. Files can change independently of the installed package and use the same storage location as future imported files. | **Low to moderate.** App-private storage needs no broad storage permission, but the file has to arrive somehow. Copying a bundled sample adds a write and error handling. Test tooling adds device setup. Downloading adds a network dependency and storage handling. | Both platforms provide private writable directories. A manually seeded file requires setup on each installation. A bundled sample copied on first use still meets offline provisioning, but the copy is useful only if the selected player needs it. [Apple file system][apple-storage] · [Android app-specific storage][android-storage] |
| **User-selected file** through a system document picker | Plays offline when the selected file is locally available. A user can choose a track without granting access to their whole library. | **Moderate.** Requires a selection flow, cancellation and provider error handling, plus per-file access management if the app opens the file in place. A cloud-backed provider may need connectivity to supply the bytes. | iOS uses security-scoped URLs for open-in-place access outside the sandbox. Android's Storage Access Framework grants access to the selected URI and supports persisting eligible grants. Provider content and access can change over time. [Apple document picker][apple-picker] · [Android Storage Access Framework][android-picker] |
| **Device media library** queried by the app | Exposes music the user already has. Offline playback depends on the chosen item being locally playable. | **Moderate to high.** Requires library access, a way to query or select tracks, and handling for denied permission or an empty library. | iOS MediaPlayer has an authorization flow and a media-library usage description. Android MediaStore access to audio created by other apps is subject to OS and target SDK rules, including `READ_MEDIA_AUDIO` for apps targeting Android 13 or later. The libraries and access models differ. [Apple authorization][apple-library] · [Apple usage description][apple-privacy] · [Android shared media][android-library] |
| **Remote audio** from a hosted file or stream, with optional download | The sample can change independently of the installed package. A downloaded copy can play offline after a successful transfer. | **Moderate for direct playback, higher for offline downloads.** Needs a reachable host and network access. Offline download adds transfer failures, storage, and file availability handling. | Both platforms support remote playback, subject to the chosen player and format. Android requires the Internet permission for streaming. A stream or first-run download alone fails the fresh-install offline requirement. [Apple AVPlayer][apple-remote] · [Android streaming][android-player] |

## Recommendation for developer review

Package one short, redistribution-cleared audio file with the build and open it directly through the app's resource mechanism where the selected player supports it.
This is the simplest fit for the explicit prepackaging requirement and provides a repeatable test source with no external setup.
Keep the fixture in the installed build so a first launch in airplane mode exercises the same path as ordinary playback.
MP3 is a candidate for the fixture because Apple lists local MP3 playback via AVPlayer and Android lists MP3 decoding.
Final format selection depends on the supported OS versions and the chosen playback API or framework. [Apple AVPlayer][apple-remote] · [Android supported media formats][android-formats]

A proposed verification run would use a fresh installed build in airplane mode to confirm that playback starts only after a tap, pauses and resumes at the same position, resets and stays paused at the end, and handles rapid taps without overlapping audio.
Use separate test builds or a test-only fixture substitution to exercise empty, corrupted, and unsupported inputs and verify the specified error behavior.
The known-good sample can stay the default for ordinary builds.

## Limitations and future implications

- **Fixture coverage.** One bundled file validates its own encoding and resource loading path. Device-library authorization, provider URIs, cloud availability, and other encoding combinations need separate coverage when those sources enter scope.
- **Future music import.** A bundled fixture leaves import open. Keep the bundle lookup at the point where the playback source is chosen, so the playback control can later receive a source resolved from a private file or provider URI. That only requires a small separation now. Future import can decide whether to copy a file into app storage or retain access to the original, based on the desired offline and retention behavior. [Apple document picker][apple-picker] · [Android Storage Access Framework][android-picker]
- **Future background playback.** Background operation depends on player ownership and platform lifecycle configuration. Apple documents playback audio-session configuration and a background audio capability for continuing while locked or backgrounded. Google's Media3 guidance puts the player and media session in a service and declares the applicable foreground service permissions. A bundled source can remain the test input when that work begins. A foreground implementation tied to the screen's lifetime may need its player ownership moved for that feature. [Apple media playback configuration][apple-background] · [Android Media3 background playback][android-background]

## Outstanding questions for the developer

1. Which operating systems and minimum OS versions are in scope for the initial implementation?
2. Which audio format must Feature 001 support, and is MP3 acceptable for the sample?
3. Is there an approved sample with redistribution rights, or should the implementation use an original short recording?

## References

- Apple Developer Documentation on [Bundle][apple-bundle], [AVAudioPlayer][apple-player], and [AVPlayer][apple-remote].
- Apple Developer Documentation on [using the file system][apple-storage], the [document picker][apple-picker], [media-library authorization][apple-library], the [media-library usage description][apple-privacy], and [media playback configuration][apple-background].
- Android Developers on [MediaPlayer and audio sources][android-player], [supported media formats][android-formats], [app-specific storage][android-storage], the [Storage Access Framework][android-picker], [shared media][android-library], and [Media3 background playback][android-background].

[apple-bundle]: https://developer.apple.com/documentation/foundation/bundle
[apple-player]: https://developer.apple.com/documentation/avfaudio/avaudioplayer
[apple-remote]: https://developer.apple.com/documentation/avfoundation/avplayer
[apple-storage]: https://developer.apple.com/documentation/foundation/using-the-file-system-effectively
[apple-picker]: https://developer.apple.com/documentation/uikit/uidocumentpickerviewcontroller
[apple-library]: https://developer.apple.com/documentation/mediaplayer/mpmedialibrary/requestauthorization(_:)
[apple-privacy]: https://developer.apple.com/documentation/bundleresources/information-property-list/nsapplemusicusagedescription
[apple-background]: https://developer.apple.com/documentation/avfoundation/configuring-your-app-for-media-playback
[android-player]: https://developer.android.com/media/platform/mediaplayer/basics
[android-formats]: https://developer.android.com/media/platform/supported-formats
[android-storage]: https://developer.android.com/training/data-storage/app-specific
[android-picker]: https://developer.android.com/training/data-storage/shared/documents-files
[android-library]: https://developer.android.com/training/data-storage/shared/media
[android-background]: https://developer.android.com/media/media3/session/background-playback
