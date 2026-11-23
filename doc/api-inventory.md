# Public API inventory — 1.0.0 candidate

Audit for T24.1 (23 November 2026). Generated from the dartdoc symbol index of
the current `main` branch, then compared against PRD §8 (`doc/dev/PRD.md` and
`doc/dev/PRD-v0.2-v0.3.md`) and the API policy in ADR 0002 §9.

- Core: `mi_virtual_background_kit 0.2.2`
- Adapter: `mi_virtual_background_kit_livekit 0.2.1`
- Command: `dart pub global run dartdoc` (dartdoc 9.0.11) in the repo root and
  in `livekit/`; symbol list read from the generated `doc/api/index.json`.
- Result of both runs: `Found 0 warnings and 0 errors`.

Only the exported libraries are documented, so the index is already the
consumer-visible surface. No `lib/src/` implementation type appears in it.

## 1. Core — 22 public symbols

| Symbol | Kind | Public members | Baseline |
|---|---|---|---|
| `MiVirtualBackgroundKit` | class | `attach`, `setEffect`, `setQuality`, `resumeEffect`, `detach`, `dispose`, `isSupported`, `statusStream`, `fallbackStream`, `metricsStream` | PRD §8 (v0.1), PRD §8.3 |
| `VirtualBackgroundEffect` | sealed class | `toMap` | PRD §8 |
| `BlurEffect` | class | constructor, `radius`, `toMap` | PRD §8, FR-01 |
| `ImageEffect` | class | `ImageEffect.asset`, `.file`, `.bytes`, `sourceType`, `data`, `fit`, `toMap` | PRD §8, FR-02 |
| `ColorEffect` | class | `color`, `toMap` | PRD §8, FR-03 |
| `NoEffect` | class | `toMap` | PRD §8, FR-04 |
| `BackgroundFit` | enum | `cover`, `contain` | PRD §8 |
| `ImageSourceType` | enum | `asset`, `file`, `bytes` | PRD §8 (implied by sources) |
| `BackgroundQuality` | class | constructor, `preset`, `low`, `balanced`, `high`, 5 fields, `toMap`, `==`, `hashCode`, `toString` | PRD §8, PRD §8.3 |
| `BackgroundQualityPreset` | enum | `low`, `balanced`, `high` | PRD §8 |
| `ProcessorStatus` | enum | `idle`, `initializing`, `active`, `error` | FR-07 |
| `BackgroundException` | sealed class | `message`, `code`, `toString` | FR-08 |
| `UnsupportedPlatformException` | class | `code` | FR-08 |
| `ModelLoadFailedException` | class | `code` | FR-08 |
| `InvalidTrackException` | class | `code` | FR-08 |
| `InvalidImageException` | class | `code` | FR-08 |
| `FallbackAction` | enum | `qualityDegraded`, `disabled`, `recovered` | FR-12, FR-21 |
| `PerformanceFallbackEvent` | class | constructor, `fromMap`, `toMap`, 4 fields, `==`, `hashCode`, `toString` | FR-12 |
| `BackgroundMetrics` | class | constructor, `fromMap`, `toMap`, 4 fields, `==`, `hashCode`, `toString` | FR-23, PRD §8.3 |
| `PreviewHandoff` | class | `stream`, `track`, `kit` | PRD §8.2 (implied) |
| `VirtualBackgroundPreviewController` | class | constructor, `start`, `stop`, `setEffect`, `switchCamera`, `releaseToCaller`, `dispose`, `kit`, `stream`, `isStarted` | PRD §8.2, FR-17, FR-18 |
| `VirtualBackgroundPreview` | widget | `controller`, `mirror`, `fit` | PRD §8.2 |

Error codes reachable by consumers: `unsupportedPlatform`, `modelLoadFailed`,
`invalidTrack`, `invalidImage`. No code from the 2.0 list (`invalidVideo`) exists.

## 2. Adapter — 1 public symbol

| Symbol | Kind | Public members | Baseline |
|---|---|---|---|
| `LiveKitVirtualBackground` | class | constructor (`room`), `attach`, `setEffect`, `detach`, `dispose` | PRD §8.1, FR-14, FR-16 |

The adapter exports nothing else; `livekit_client` types stay in method
signatures only, exactly as PRD §8.1 shows.

## 3. Differences from PRD §8, explained

Nothing was removed. Six differences remain, all additive and all already
documented in `CHANGELOG.md`.

1. `MiVirtualBackgroundKit.setQuality` — PRD §8 only shows quality as an
   `attach` argument. Runtime quality change is FR-11 and shipped in 0.1.0
   (CHANGELOG 0.1.0). Additive; no consumer code forced to change.
2. `BackgroundQuality.low` / `.balanced` / `.high` — PRD §8 names only the
   `BackgroundQualityPreset` enum. The static constants are the same presets
   exposed as values (CHANGELOG 0.1.0). Additive.
3. `BackgroundMetrics.processorLatencyMs` — not in the PRD §8.3 field list or
   in FR-23 text; added by T17.3 to publish end-to-end processor latency.
   Nullable, documented in CHANGELOG 0.2.0, does not change existing code.
4. `PreviewHandoff` — PRD §8.2 shows `handoff.track` without naming the type.
   The class exists so `releaseToCaller()` can return stream, track, and kit
   together (FR-18). Additive; the T16.1 acceptance list already covers it.
5. `VirtualBackgroundPreviewController.stop`, `switchCamera`, `kit`, `stream`,
   `isStarted` — PRD §8.2 lists `start`, `setEffect`, and `releaseToCaller`
   only. The extra members are the controller contract agreed in T16.1
   (stop and switch camera, plus read access for status streams and manual
   recovery). Additive; CHANGELOG 0.2.0 lists them.
6. `FallbackAction.recovered` — new enum value in 0.2.0, already labeled
   **Breaking:** in CHANGELOG per ADR 0002 §9 (exhaustive `switch` needs a new
   branch). This is the only change on this list that touches consumer code.

## 4. ADR 0002 §9 compliance

- No new subclass of `VirtualBackgroundEffect` since 0.2.0. `VideoEffect` stays
  in 2.0.0 as decided on 23 November 2026.
- No new error code. The four FR-08 codes are unchanged.
- New `BackgroundQuality` fields (`maskTemporalSmoothing`, `autoRecovery`) have
  defaults that preserve 0.1 behavior, so they are not labeled Breaking.
- All changes that force consumer edits before 1.0.0 are limited to
  `FallbackAction.recovered` (0.2.0) and the Dart 3.6 / Flutter 3.27 floor
  (0.2.0). Nothing new is pending for 1.0.0.

## 5. Checks

- No platform channel class, platform interface, or method-channel implementation
  appears in either index. The only exported entry points are
  `lib/mi_virtual_background_kit.dart` and
  `livekit/lib/mi_virtual_background_kit_livekit.dart`, and both export only the
  symbols listed above.
- Adapter symbol count is 1; core is 22. Core has no dependency on
  `livekit_client` (verified in T17.9; T24.6 re-checks it).
- Every symbol in this list has a dartdoc page with a description (T26.1).

## 6. Open items handed to later tasks

- T24.2: check signatures and behavior per method (defaults, `const`, error
  types, idempotence) rather than presence.
- Adapter scope: `LiveKitVirtualBackground` does not forward `statusStream`,
  `fallbackStream`, `metricsStream`, `resumeEffect`, or `isSupported`, and the
  inner kit is private. This matches PRD §8.1 (four calls only), so it is not a
  T24.1 defect, but T24.4 must decide whether that stays a documented
  limitation through 1.x or becomes an additive change before the freeze.

## 7. Signature and behavior audit (T24.2)

Audited 23 November 2026 against the source, the Dart interface, and the test
suite. "Idempotent" here means: calling again with the same input leaves the
same end state and does not throw. Errors are listed in the order the code
checks them.

### 7.1 `MiVirtualBackgroundKit`

| Member | Signature and defaults | `const` | Errors thrown | Idempotence |
|---|---|---|---|---|
| constructor | `MiVirtualBackgroundKit()` | no (holds state) | none | n/a |
| `isSupported` | `Future<bool>` | n/a | mapped platform errors; unmapped `PlatformException` | read-only |
| `attach` | `(MediaStreamTrack track, {BackgroundQuality? quality})`; `quality` null means last quality, then `const BackgroundQuality()` | n/a | `InvalidTrackException` (empty id), `ArgumentError` (quality range), `InvalidTrackException` / `UnsupportedPlatformException` / `ModelLoadFailedException` from native, unmapped `PlatformException`, `StateError` after dispose | repeat call replaces the native processor and re-applies the last effect; same end state |
| `setQuality` | `(BackgroundQuality quality)` | n/a | `ArgumentError`, `StateError` after dispose | same value leaves same state |
| `setEffect` | `(VirtualBackgroundEffect effect)` | n/a | `ArgumentError` (blur radius outside `(0, 100]`), `InvalidImageException` (empty path/bytes), `StateError` after dispose | documented idempotent; no track restart (FR-05) |
| `resumeEffect` | `()` | n/a | `StateError` after dispose | no-op when detached, no last effect, or last effect is `NoEffect`; native emits `recovered` only when it actually restored something |
| `detach` | `()` | n/a | none | idempotent; skips the platform call when the kit believes it is detached |
| `dispose` | `Future<void>` | n/a | none | idempotent; detaches first when attached |
| `statusStream` / `fallbackStream` / `metricsStream` | getters | n/a | EventChannel errors surface as stream errors | each access returns a new mapped view of one shared broadcast stream |

### 7.2 Value types

| Symbol | Signature and defaults | `const` | Notes |
|---|---|---|---|
| `VirtualBackgroundEffect.toMap` | `Map<String, Object?>` | n/a | abstract; every subclass implements it |
| `BlurEffect` | `({required double radius})` | yes | range checked by the kit, not the constructor |
| `ColorEffect` | `(Color color)` | yes | none |
| `ImageEffect.asset` / `.file` | `(String path, {BackgroundFit fit = cover})` | yes | empty path rejected by the kit |
| `ImageEffect.bytes` | `(Uint8List bytes, {BackgroundFit fit = cover})` | no (keeps caller bytes) | empty bytes rejected by the kit |
| `NoEffect` | `()` | yes | bypass |
| `BackgroundQuality` | `{segmentationWidth = 256, edgeSmoothing = 0.5, targetFps = 30, maskTemporalSmoothing = 0.7, autoRecovery = false}` | yes | validated by the kit, not the constructor |
| `BackgroundQuality.low` / `.balanced` / `.high` | `160/0.0/15`, `256/0.5/30`, `512/1.0/30` | yes | all three keep `maskTemporalSmoothing = 0.7` and `autoRecovery = false` |
| `BackgroundQuality.preset` | `(BackgroundQualityPreset)` | no | exhaustive switch, no error path |
| `PerformanceFallbackEvent` | `({required action, required reason, segmentationWidth, targetFps})` | yes | `fromMap` falls back to `disabled` for unknown actions |
| `BackgroundMetrics` | `({required outputFps, segmentationLatencyMs, maskAgeMs, processorLatencyMs})` | yes | optional fields stay null until measured |
| `PreviewHandoff` | `({required stream, required track, required kit})` | yes | plain record for the handoff |
| exceptions | `([String? message])` | yes | `code` getter, no `==` override |

### 7.3 Preview

| Member | Signature and defaults | Errors thrown | Idempotence |
|---|---|---|---|
| controller constructor | `({BackgroundQuality? quality, MiVirtualBackgroundKit? kit, Future<MediaStream> Function()? openCamera})` | none | n/a |
| `start` | `Future<void>` | `StateError` after dispose; `InvalidTrackException` for a stream without video; core errors rethrown after the camera is released | no-op while started or after handoff |
| `stop` | `Future<void>` | none | idempotent; no-op after handoff or dispose |
| `setEffect` | `(VirtualBackgroundEffect)` | `StateError` after handoff or dispose; core errors | delegates |
| `switchCamera` | `Future<void>` | errors from `Helper.switchCamera` and `attach` | no-op when not started or after handoff |
| `releaseToCaller` | `Future<PreviewHandoff>` | `StateError` when not started or after dispose | repeated calls return the same handoff |
| `dispose` | `Future<void>` (overrides `ChangeNotifier.dispose`) | none | idempotent; after handoff only marks itself disposed |
| widget `VirtualBackgroundPreview` | `{required controller, mirror = true, fit = cover}` | none (start failures become widget state) | widget never stops the camera |

### 7.4 Adapter

| Member | Signature and defaults | Errors thrown | Idempotence |
|---|---|---|---|
| constructor | `({Room? room})` | none | adds room listeners once |
| `attach` | `(LocalVideoTrack track, {BackgroundQuality? quality})` | `StateError` after dispose; core errors propagate | re-attach rewires the track listener; same track re-attaches the processor |
| `setEffect` | `(VirtualBackgroundEffect)` | `StateError` after dispose; core errors | delegates to core idempotent call |
| `detach` | `Future<void>` | none | idempotent; no-op after dispose; room listeners stay |
| `dispose` | `Future<void>` | none | idempotent; cancels all listeners |

### 7.5 Deviations found, and the decision

Fixed in this task (documentation only, no behavior change):

1. `attach` did not list `ArgumentError` for bad quality, nor say that a repeat
   call replaces the processor and re-applies the last effect.
2. `setQuality` did not list `ArgumentError` or `StateError`.
3. `resumeEffect` did not say that a last effect of `NoEffect` is also a no-op.
4. `dispose` said "the kit is unusable", but only `attach`, `setEffect`,
   `setQuality`, and `resumeEffect` throw; `detach` is a no-op and
   `isSupported` plus the streams keep working. The doc now states the matrix.
5. `BlurEffect.radius` did not state the `(0, 100]` range enforced by the kit.
6. `BackgroundQuality` did not say the constructor skips validation.
7. Preview `setEffect` and `dispose`, and the widget's camera ownership, were
   undocumented edge behavior. Adapter `attach`, `setEffect`, and `detach`
   post-dispose behavior is now documented too.

Recorded and deliberately kept (no code change before the freeze):

8. Post-dispose behavior is inconsistent by design: processing calls throw
   `StateError`, `detach` is a no-op, and `isSupported`/streams still delegate
   to the platform. Changing it would break working callers; the doc states the
   matrix instead.
9. `detach` trusts a Dart-side `_attached` flag. If `platform.attach` throws
   after the native side partially attached, the flag stays false and `detach`
   skips the platform call; the next successful `attach` replaces the processor,
   so the stale state is bounded.
10. Unmapped native errors escape as `PlatformException`; only the four FR-08
    codes are typed. Consumers must catch `PlatformException` for the rest.
11. Effects have no `==`/`hashCode`, while `BackgroundQuality`,
    `PerformanceFallbackEvent`, and `BackgroundMetrics` do. Compare effect
    fields instead; adding equality would be a behavior change during the
    freeze window.
12. `PerformanceFallbackEvent.toMap` returns `Map<String, dynamic>`;
    `BackgroundMetrics.toMap` returns `Map<String, Object?>`. Source
    compatible either way. Candidate for T24.3, not a 1.0 blocker.
13. `VirtualBackgroundPreviewController` exposes the `kit` and `openCamera`
    constructor parameters as test seams. They stay public for 1.x because the
    test suite injects them and removing them would be breaking; the source
    docs call them seams for tests.
14. `VirtualBackgroundPreviewController.dispose` is an async override of
    `ChangeNotifier.dispose`. Callers must await it on the concrete type;
    calling it through a `ChangeNotifier` reference drops the future. Recorded
    as a frozen limitation because changing the signature is breaking.
15. The adapter does not check that an attached track is a camera track; it
    only filters room events by `TrackSource.camera`. Matches the README
    statement that screen-share sources are unsupported.

## 8. Deprecation audit (T24.3)

Audited 23 November 2026 with `grep -rn "@Deprecated\|@deprecated"` over
`lib/`, `livekit/lib/`, and `example/lib/`, plus `flutter analyze` in all three
packages (deprecation hits are reported as `deprecated_member_use` infos).

Result: the public API contains **no `@Deprecated` member today**, and 1.0.0
adds none. The plan is that the 1.x line carries the 0.2.x surface unchanged;
deprecations start only when a replacement exists, which for these types means
2.0.0.

### 8.1 Deprecation inside the plugin's own code

`lib/src/preview/preview_widget.dart` imports `package:flutter/material.dart`.
Flutter 3.50 reports that import as deprecated in favor of
`package:material_ui/material_ui.dart` ("deprecated after v3.47.0-0.0.pre"),
so the import carries `// ignore: deprecated_member_use`. The migration cannot
happen yet: the core floor is Flutter 3.27 and the adapter floor is 3.38, and
`material_ui` requires the newer SDK. Revisit when both floors rise past 3.47;
this is not a public API change, because the widget's own public surface
(`controller`, `mirror`, `fit`) is unaffected.

No other deprecated member is used in core, adapter, or example; the analyzer
reports 0 issues in all three packages.

### 8.2 Doubtful API, decided

| API | Why it is doubtful | Decision for 1.x | Future |
|---|---|---|---|
| `VirtualBackgroundEffect.toMap` | channel serialization detail on a sealed class consumers cannot subclass | keep; used by tests and harmless to call | removal only if 2.0.0 reworks effect serialization for `VideoEffect` |
| `BackgroundQuality.toMap` | same | keep | none planned |
| `PerformanceFallbackEvent.fromMap` / `.toMap` | transport helpers; no public API consumes an event | keep; useful for logging and tests | none planned |
| `BackgroundMetrics.fromMap` / `.toMap` | same | keep | none planned |
| `ImageEffect.sourceType` + `data` (`Object`) + `ImageSourceType` | leaky shape: consumers need a cast to read `data` | keep | the one candidate for reshaping in 2.0.0 (typed accessors or subclasses); no deprecation in 1.x because the replacement lands in the same major |
| `PreviewHandoff.kit` | hands out the kit | keep; needed for recovery and metrics after handoff | none planned |
| `VirtualBackgroundPreviewController.kit` | same | keep | none planned |
| `VirtualBackgroundPreviewController({kit, openCamera})` | test seams in a public constructor | keep; removing is breaking and the tests inject them | revisit only if the controller is reshaped in a major release |
| `VirtualBackgroundPreviewController.dispose` (`Future<void>`) | async override of `ChangeNotifier.dispose` (T24.2 item 14) | keep; documented | replace with a sync `dispose` plus async `stop` only in 2.0.0 |
| `BackgroundQuality.low` / `.balanced` / `.high` | duplicate `preset(BackgroundQualityPreset.x)` | keep; a test already asserts both forms stay equal | none planned |
| `MiVirtualBackgroundKit.detach` early return | trusts the Dart `_attached` flag (T24.2 item 9) | keep; bounded by the next attach | none planned |

No member is scheduled for removal during 1.x, so the "deprecate one minor
before removal" rule in T24.5 has nothing to apply to yet.

## 9. Breaking diff against 0.2.x (T24.4)

Compared 23 November 2026. Released baseline: tag `v0.2.2` (commit `e5947c8`,
core `0.2.2`, adapter `0.2.1`; tags `v0.2.2` and `livekit-v0.2.1` point to the
same commit). Candidate: current working tree.

Method:

1. `git worktree add --detach <tmp> v0.2.2`, then `flutter pub get` and
   `dart pub global run dartdoc` in that worktree, for core and for `livekit/`.
2. Diff the generated `index.json` symbol sets against the candidate index.
3. Diff source and build files against the tag to catch behavior changes that
   dartdoc cannot show.

Result:

- Symbol sets are identical. Core: 119 index entries at both ends, 0 added,
  0 removed (22 top-level symbols). Adapter: 7 entries at both ends, 0 added,
  0 removed (1 top-level symbol).
- `git diff v0.2.2 -- lib livekit/lib android ios` touches only doc comments.
  The four removed lines are all `///` lines; no signature, default value,
  `const`, error type, or native code changed. No pubspec, podspec, Gradle, or
  `Package.swift` change either.
- The only other tracked change since the tag is the ADR 0002 policy amendment
  (`c4fb9d0`), which documents the freeze and does not alter code.

Behavior deltas:

- No behavior change in the candidate. Every behavior difference against 0.1.x
  was already released in 0.2.0 and is listed in `CHANGELOG.md` under 0.2.0
  (Breaking: `FallbackAction.recovered`, Dart 3.6 / Flutter 3.27 floor).
  0.2.1 and 0.2.2 are marked non-breaking.
- Consequences of the T24.2/T24.3 findings: every doubtful member is kept, so
  nothing on those lists becomes a removal or a signature change in 1.0.0.

Conclusion: **zero changes that force consumers to change code.** Nothing needs
to be fixed before the freeze and nothing needs to be deferred to 2.0.0.

Caveat for T27.1: this diff is valid for the current tree. Fase 25 (quality,
dependency, benchmark work) can still change behavior before the release tag,
including mask quality defaults. Re-run this section's method on the final
release candidate, and document any behavior change in the 1.0.0 CHANGELOG.

## 10. Adapter parity (T24.6)

Audited 23 November 2026 with `dart pub deps --style=compact` at the workspace
root, the pubspecs, and the generated adapter index.

- Core dependency tree: `flutter`, `flutter_webrtc 1.6.3`,
  `plugin_platform_interface 2.1.8` (dev: `flutter_lints`, `flutter_test`). No
  `livekit_client`, `livekit_ffi`, or any LiveKit package appears. `grep -rn
  livekit lib/` returns nothing, so the dependency is not hidden behind an
  import either.
- Adapter dependency tree: `mi_virtual_background_kit 0.2.2` (workspace),
  `livekit_client 2.13.2`, plus LiveKit's own transitive packages. The adapter
  imports core through a `show` list of three symbols (`BackgroundQuality`,
  `MiVirtualBackgroundKit`, `VirtualBackgroundEffect`), which keeps the adapter
  thin as ADR 0002 §5 requires.
- Adapter public surface: one declaration (`class LiveKitVirtualBackground`), no
  `export` directives, and no core re-export. Its dartdoc index has 7 entries:
  the library, the class, the constructor, and `attach`, `setEffect`, `detach`,
  `dispose`. Consumers still import core separately for effects and quality.
- Environment direction is correct: adapter requires Dart `^3.10.0` / Flutter
  `>=3.38.0`, stricter than core's `^3.6.0` / `>=3.27.0`. T25.1 re-checks the
  floors against the actual highest requirement.
- Adapter dev dependencies (`flutter_webrtc`, `plugin_platform_interface`) exist
  only for the test fakes and are not exported or required by consumers.

Finding for the release (not fixed now): `livekit/pubspec.yaml` declares
`mi_virtual_background_kit: ^0.2.0`, which is correct for the released 0.2.x
line but cannot resolve core 1.0.0. The release step must raise it to the 1.0.0
range and bump the adapter version in the same commit; setting `^1.0.0` earlier
is impossible because pub workspace resolution compares the constraint with the
local core version (still 0.2.2). Tracked in T26.4 and T27.2. The adapter
version number for that release (0.3.0 versus 1.0.0) is a T26.4 decision; the
policy in ADR 0005 only requires that the adapter follow the same semver rules.

No fix is needed for the audit itself: today's constraints, dependency graph,
and public surface are consistent.




