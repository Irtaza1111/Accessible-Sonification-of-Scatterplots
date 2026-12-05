class AudioEngine {
  void start() {}

  void stop() {}

  void update({
    required double frequency,
    required double pan,
    required double durationMs,
    required double volume,
    required bool outlier,
    required int gapMs,
  }) {}

  void silence() {}
  void encounter() {}
  void preview(double frequency) {}
  void dispose() {}
}
