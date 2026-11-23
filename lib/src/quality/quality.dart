/// Presets for background processing quality.
enum BackgroundQualityPreset {
  /// Optimized for lower-end devices: lower resolution segmentation (160px),
  /// no edge feathering (0.0), and target 15 fps.
  low,

  /// Balanced setting for typical devices: 256px segmentation,
  /// standard 0.5 edge smoothing, and 30 fps.
  balanced,

  /// High quality setting for powerful devices: 512px segmentation,
  /// full 1.0 edge smoothing, and 30 fps.
  high,
}

/// Configuration parameters for virtual background processing quality (FR-11).
class BackgroundQuality {
  /// Creates a [BackgroundQuality] configuration.
  ///
  /// Values are not checked here; `attach` and `setQuality` throw
  /// [ArgumentError] for out-of-range values.
  ///
  /// - [segmentationWidth]: Width in pixels for person segmentation input.
  ///   Must be positive. Default is 256.
  /// - [edgeSmoothing]: Edge feathering / anti-aliasing amount in range `[0.0, 1.0]`.
  ///   0.0 means hard edge, 1.0 means maximum soft feathering. Default is 0.5.
  /// - [targetFps]: Target frame rate for compositing.
  ///   Must be positive. Default is 30.
  /// - [maskTemporalSmoothing]: Temporal smoothing of the person mask between
  ///   segmentation runs, in range `[0.0, 1.0]`. Higher values steady the
  ///   silhouette but trail fast motion; 0.0 disables smoothing (v0.1
  ///   behavior). Default is 0.7.
  /// - [autoRecovery]: When true, the kit automatically restores a degraded
  ///   quality or a fallback-disabled effect once the frame rate stays
  ///   stable, emitting `FallbackAction.recovered` events (FR-21). Recovery
  ///   is one-shot per manual intervention so a device that cannot keep up
  ///   stops flapping. Default is false: only `resumeEffect()` re-enables.
  const BackgroundQuality({
    this.segmentationWidth = 256,
    this.edgeSmoothing = 0.5,
    this.targetFps = 30,
    this.maskTemporalSmoothing = 0.7,
    this.autoRecovery = false,
  });

  /// Low quality preset for lower-end devices.
  static const low = BackgroundQuality(
    segmentationWidth: 160,
    edgeSmoothing: 0.0,
    targetFps: 15,
  );

  /// Balanced preset for typical mobile devices.
  static const balanced = BackgroundQuality(
    segmentationWidth: 256,
    edgeSmoothing: 0.5,
    targetFps: 30,
  );

  /// High quality preset for powerful devices.
  static const high = BackgroundQuality(
    segmentationWidth: 512,
    edgeSmoothing: 1.0,
    targetFps: 30,
  );

  /// Creates a [BackgroundQuality] configuration from a [preset].
  factory BackgroundQuality.preset(BackgroundQualityPreset preset) {
    return switch (preset) {
      BackgroundQualityPreset.low => low,
      BackgroundQualityPreset.balanced => balanced,
      BackgroundQualityPreset.high => high,
    };
  }

  /// Width in pixels for person segmentation input.
  final int segmentationWidth;

  /// Edge smoothing factor between 0.0 (sharp/hard) and 1.0 (soft/feathered).
  final double edgeSmoothing;

  /// Target frame rate in frames per second.
  final int targetFps;

  /// Temporal smoothing of the person mask between segmentation runs (FR-20).
  ///
  /// In range `[0.0, 1.0]`; 0.0 disables smoothing (identical to v0.1).
  final double maskTemporalSmoothing;

  /// Automatic recovery from performance fallback (FR-21).
  ///
  /// When true, restores degraded quality and a disabled effect after the
  /// frame rate stays stable, emitting `FallbackAction.recovered`. Default
  /// false: recovery happens only through `resumeEffect()`.
  final bool autoRecovery;

  /// Serializes to a platform channel map.
  Map<String, Object?> toMap() => <String, Object?>{
        'segmentationWidth': segmentationWidth,
        'edgeSmoothing': edgeSmoothing,
        'targetFps': targetFps,
        'maskTemporalSmoothing': maskTemporalSmoothing,
        'autoRecovery': autoRecovery,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BackgroundQuality &&
          runtimeType == other.runtimeType &&
          segmentationWidth == other.segmentationWidth &&
          edgeSmoothing == other.edgeSmoothing &&
          targetFps == other.targetFps &&
          maskTemporalSmoothing == other.maskTemporalSmoothing &&
          autoRecovery == other.autoRecovery;

  @override
  int get hashCode => Object.hash(
        segmentationWidth,
        edgeSmoothing,
        targetFps,
        maskTemporalSmoothing,
        autoRecovery,
      );

  @override
  String toString() =>
      'BackgroundQuality(segmentationWidth: $segmentationWidth, edgeSmoothing: $edgeSmoothing, targetFps: $targetFps, maskTemporalSmoothing: $maskTemporalSmoothing, autoRecovery: $autoRecovery)';
}
