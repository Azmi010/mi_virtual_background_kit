import 'dart:typed_data';

import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'src/effects/effects.dart';
import 'src/fallback/fallback.dart';
import 'src/metrics/metrics.dart';
import 'src/platform/mi_virtual_background_kit_platform_interface.dart';
import 'src/quality/quality.dart';
import 'src/status/status.dart';

export 'src/effects/effects.dart';
export 'src/fallback/fallback.dart';
export 'src/metrics/metrics.dart';
export 'src/preview/preview.dart';
export 'src/quality/quality.dart';
export 'src/status/status.dart';

/// Real-time virtual background for local `flutter_webrtc` camera tracks.
///
/// Dart is control plane only: frames never cross into Dart. All processing
/// happens on-device in native code (GPU compositing + MediaPipe segmentation).
class MiVirtualBackgroundKit {
  /// Creates a kit instance. One instance per camera track.
  MiVirtualBackgroundKit();

  MiVirtualBackgroundKitPlatform get _platform =>
      MiVirtualBackgroundKitPlatform.instance;

  bool _attached = false;
  bool _disposed = false;
  VirtualBackgroundEffect? _lastEffect;
  BackgroundQuality? _lastQuality;

  /// Whether the current device supports background processing.
  Future<bool> isSupported() => _platform.isSupported();

  /// Processor status: idle, initializing, active, error.
  Stream<ProcessorStatus> get statusStream => _platform.statusStream;

  /// Stream of automatic performance fallback events (FR-12).
  ///
  /// Emits when the native engine automatically downgrades quality or disables
  /// effects due to sustained frame rate drops on low-end or constrained hardware.
  Stream<PerformanceFallbackEvent> get fallbackStream =>
      _platform.fallbackStream;

  /// Local processing metrics: output fps, last segmentation latency, and
  /// mask age, about once per second while an effect is active (FR-23).
  ///
  /// Reporting is driven by this stream's listeners: while nobody listens,
  /// the native side sends nothing, so an unused stream costs nothing.
  /// All data stays on-device; the kit never transmits it anywhere.
  Stream<BackgroundMetrics> get metricsStream => _platform.metricsStream;

  /// Attaches the processor to a local camera [track] with optional [quality] settings.
  ///
  /// When [quality] is omitted, the kit reuses the quality of the previous
  /// `attach`/`setQuality` call, so a camera switch keeps the configuration
  /// (including `autoRecovery`). The first attach falls back to
  /// [BackgroundQuality] defaults.
  ///
  /// Calling this again while attached replaces the native processor and
  /// re-applies the last effect, so a camera switch keeps the background.
  ///
  /// Throws [InvalidTrackException] if the track is null or has no id.
  /// Throws [ArgumentError] if [quality] values are out of range.
  /// Throws [UnsupportedPlatformException] if the platform rejects the track.
  /// Throws [StateError] if the kit was disposed.
  Future<void> attach(
    MediaStreamTrack track, {
    BackgroundQuality? quality,
  }) async {
    _ensureNotDisposed();
    final id = track.id;
    if (id == null || id.isEmpty) {
      throw const InvalidTrackException('track has no id');
    }
    final resolved = quality ?? _lastQuality ?? const BackgroundQuality();
    _validateQuality(resolved);
    await _platform.attach(id, quality: resolved.toMap());
    _lastQuality = resolved;
    _attached = true;
    // FR-09: native re-attach builds a fresh processor; re-apply last effect
    // so camera switch keeps the background without a second setEffect call.
    final effect = _lastEffect;
    if (effect != null) {
      await _platform.setEffect(effect.toMap());
    }
  }

  /// Updates the processing [quality] configuration at runtime (FR-11).
  ///
  /// Throws [ArgumentError] if a value is out of range.
  /// Throws [StateError] if the kit was disposed.
  Future<void> setQuality(BackgroundQuality quality) async {
    _ensureNotDisposed();
    _validateQuality(quality);
    await _platform.setQuality(quality.toMap());
    _lastQuality = quality;
  }

  /// Applies [effect] to subsequent frames. Idempotent; does not restart the
  /// camera track (FR-05).
  ///
  /// Throws [ArgumentError] if a blur radius is out of range.
  /// Throws [InvalidImageException] if an image source is empty.
  /// Throws [StateError] if the kit was disposed.
  Future<void> setEffect(VirtualBackgroundEffect effect) async {
    _ensureNotDisposed();
    _validateEffect(effect);
    await _platform.setEffect(effect.toMap());
    _lastEffect = effect;
  }

  /// Turns the last applied effect back on after a performance fallback
  /// disabled it (FR-21).
  ///
  /// Re-applies the last quality configuration (restoring a degraded
  /// segmentation resolution) and then the last effect. Native emits a
  /// `FallbackAction.recovered` event when the effect was actually disabled;
  /// otherwise the call is a silent no-op, so it is safe to call any time.
  ///
  /// Does nothing when the kit is detached, no effect was ever set, or the
  /// last effect is [NoEffect].
  ///
  /// Throws [StateError] if the kit was disposed.
  Future<void> resumeEffect() async {
    _ensureNotDisposed();
    if (!_attached) return;
    final effect = _lastEffect;
    if (effect == null || effect is NoEffect) return;
    final quality = _lastQuality;
    if (quality != null) {
      await _platform.setQuality(quality.toMap());
    }
    await _platform.setEffect(effect.toMap());
  }

  /// Detaches the processor. Idempotent: safe to call when not attached or
  /// when already detached.
  Future<void> detach() async {
    if (!_attached) return;
    await _platform.detach();
    _attached = false;
  }

  /// Releases all native resources. Idempotent.
  ///
  /// After dispose [attach], [setEffect], [setQuality], and [resumeEffect]
  /// throw [StateError]; [detach] is a no-op. [isSupported] and the streams
  /// still delegate to the platform, which has released native state.
  Future<void> dispose() async {
    if (_disposed) return;
    await detach();
    await _platform.dispose();
    _disposed = true;
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('MiVirtualBackgroundKit has been disposed');
    }
  }

  /// Validates [quality] configuration parameters (FR-11).
  void _validateQuality(BackgroundQuality quality) {
    if (quality.segmentationWidth <= 0) {
      throw ArgumentError.value(
        quality.segmentationWidth,
        'segmentationWidth',
        'must be positive',
      );
    }
    if (quality.edgeSmoothing.isNaN ||
        quality.edgeSmoothing < 0.0 ||
        quality.edgeSmoothing > 1.0) {
      throw ArgumentError.value(
        quality.edgeSmoothing,
        'edgeSmoothing',
        'must be between 0.0 and 1.0',
      );
    }
    if (quality.targetFps <= 0) {
      throw ArgumentError.value(
        quality.targetFps,
        'targetFps',
        'must be positive',
      );
    }
    if (quality.maskTemporalSmoothing.isNaN ||
        quality.maskTemporalSmoothing < 0.0 ||
        quality.maskTemporalSmoothing > 1.0) {
      throw ArgumentError.value(
        quality.maskTemporalSmoothing,
        'maskTemporalSmoothing',
        'must be between 0.0 and 1.0',
      );
    }
  }

  /// Validates [effect] before it reaches the platform channel.
  void _validateEffect(VirtualBackgroundEffect effect) {
    switch (effect) {
      case BlurEffect(:final radius):
        if (radius.isNaN || radius.isInfinite || radius <= 0 || radius > 100) {
          throw ArgumentError.value(
            radius,
            'radius',
            'blur radius must be in (0, 100]',
          );
        }
      case ImageEffect(:final sourceType, :final data):
        switch (sourceType) {
          case ImageSourceType.asset:
          case ImageSourceType.file:
            if ((data as String).trim().isEmpty) {
              throw const InvalidImageException('image path is empty');
            }
          case ImageSourceType.bytes:
            if ((data as Uint8List).isEmpty) {
              throw const InvalidImageException('image bytes are empty');
            }
        }
      case ColorEffect():
      case NoEffect():
        break;
    }
  }
}
