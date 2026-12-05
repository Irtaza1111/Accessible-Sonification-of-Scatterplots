import 'package:flutter/services.dart';

class AudioEngine {
  static const MethodChannel _channel =
      MethodChannel('chart_a11y/audio');

  void start() {
    _channel.invokeMethod<void>('start');
  }

  void stop() {
    _channel.invokeMethod<void>('stop');
  }

  void update({
    required double frequency,
    required double pan,
    required double durationMs,
    required double volume,
    required bool outlier,
    required int gapMs,
  }) {
    _channel.invokeMethod<void>(
      'update',
      <String, Object>{
        'frequency': frequency,
        'pan': pan,
        'durationMs': durationMs,
        'volume': volume,
        'outlier': outlier,
        'gapMs': gapMs,
      },
    );
  }

  void silence() { _channel.invokeMethod<void>('silence'); }
  void encounter() { _channel.invokeMethod<void>('encounter'); }
  void preview(double frequency) { _channel.invokeMethod<void>('preview', {'frequency': frequency}); }
  void dispose() {
    _channel.invokeMethod<void>('dispose');
  }
}
