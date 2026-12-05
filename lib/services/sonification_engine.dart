import '../models/penguin_point.dart';
import 'audio_engine.dart';

class SonificationState {
  final PenguinPoint point;

  /// Number of points inside the sliding window.
  final int density;

  final bool outlier;

  const SonificationState({
    required this.point,
    required this.density,
    required this.outlier,
  });
}

class SonificationEngine {
  final AudioEngine _audioEngine = AudioEngine();

  static const double _pointVolume = 0.32;
  static const double _pointDurationMs = 110.0;
  bool _running = false;
  PenguinPoint? _lastPoint;
  int _lastDensity = 0;

  double _frequency(String species) {
    switch (species) {
      case 'Adelie': return 900.0;
      case 'Chinstrap': return 1200.0;
      case 'Gentoo': return 1500.0;
      default: return 900.0;
    }
  }

  void preview(String species) {
    if (species == 'All') return;
    _audioEngine.preview(_frequency(species));
  }

  bool get isRunning => _running;

  void start(
    SonificationState state,
    List<PenguinPoint> data,
  ) {
    if (data.isEmpty) {
      return;
    }

    _running = true;

    update(
      state,
      data,
    );
  }

  void stop() {
    _running = false;
    _lastPoint = null;
    _lastDensity = 0;
    _audioEngine.stop();
  }

  void update(
    SonificationState state,
    List<PenguinPoint> data,
  ) {
    if (!_running || data.isEmpty) {
      return;
    }

    if (state.density <= 0) {
      _audioEngine.silence();
      _lastDensity = 0;
      _lastPoint = null;
      return;
    }
    final encounter = _lastDensity == 0 || !identical(_lastPoint, state.point);
    _audioEngine.update(
      frequency: _frequency(state.point.species),
      pan: 0.0,
      durationMs: _pointDurationMs,
      volume: _pointVolume,
      outlier: false,
      gapMs: _gapForDensity(state.density),
    );
    _audioEngine.start();
    if (encounter) _audioEngine.encounter();
    _lastPoint = state.point;
    _lastDensity = state.density;
  }

  int _gapForDensity(int count) {
    if (count == 1) return 520;
    if (count <= 3) return 340;
    if (count <= 5) return 220;
    if (count <= 7) return 130;
    if (count <= 9) return 70;
    return 40;
  }

  void dispose() {
    _audioEngine.dispose();
  }
}
