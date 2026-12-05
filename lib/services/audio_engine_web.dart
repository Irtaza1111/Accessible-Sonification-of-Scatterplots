import 'dart:js' as js;

class AudioEngine {
  AudioEngine() {
    _installEngine();
  }

  void _installEngine() {
    const script = r'''
      window.chartAudioContext = window.chartAudioContext || null;
      window.chartTickTimer = window.chartTickTimer || null;

      window.chartSoundState = window.chartSoundState || {
        frequency: 700,
        pan: 0,
        durationMs: 55,
        volume: 0.18,
        outlier: false,
        gapMs: 700,
        running: false
      };

      window.chartCreateTick = function() {
        const state = window.chartSoundState;
        const context = window.chartAudioContext;

        if (!context || !state.running) return;

        const oscillator = context.createOscillator();
        const gainNode = context.createGain();

        oscillator.type = "sine";
        oscillator.connect(gainNode);

        gainNode.connect(context.destination);

        const start = context.currentTime;
        const end = start + state.durationMs / 1000;

        oscillator.frequency.setValueAtTime(state.frequency, start);
        oscillator.frequency.exponentialRampToValueAtTime(
          state.frequency * 0.72,
          end
        );

        gainNode.gain.setValueAtTime(0.0001, start);
        gainNode.gain.exponentialRampToValueAtTime(
          state.volume,
          start + 0.008
        );
        gainNode.gain.exponentialRampToValueAtTime(
          0.0001,
          end
        );

        oscillator.start(start);
        oscillator.stop(end);
      };

      window.chartScheduleNextTick = function() {
        const state = window.chartSoundState;

        if (!state.running) return;

        window.chartCreateTick();

        window.chartTickTimer = setTimeout(
          window.chartScheduleNextTick,
          state.gapMs
        );
      };

      window.chartStartAudio = function() {
        if (!window.chartAudioContext) {
          window.chartAudioContext =
            new (window.AudioContext || window.webkitAudioContext)();
        }

        if (window.chartAudioContext.state === "suspended") {
          window.chartAudioContext.resume();
        }

        window.chartSoundState.running = true;

        if (window.chartTickTimer) {
          clearTimeout(window.chartTickTimer);
        }

        window.chartScheduleNextTick();
      };

      window.chartStopAudio = function() {
        window.chartSoundState.running = false;

        if (window.chartTickTimer) {
          clearTimeout(window.chartTickTimer);
          window.chartTickTimer = null;
        }
      };

      window.chartUpdateAudio = function(
        frequency,
        pan,
        durationMs,
        volume,
        outlier,
        gapMs
      ) {
        window.chartSoundState.frequency = frequency;
        window.chartSoundState.pan = pan;
        window.chartSoundState.durationMs = durationMs;
        window.chartSoundState.volume = volume;
        window.chartSoundState.outlier = outlier;
        window.chartSoundState.gapMs = gapMs;
      };
    ''';

    js.context.callMethod('eval', [script]);
  }

  void start() {
    js.context.callMethod('chartStartAudio');
  }

  void stop() {
    js.context.callMethod('chartStopAudio');
  }

  void update({
    required double frequency,
    required double pan,
    required double durationMs,
    required double volume,
    required bool outlier,
    required int gapMs,
  }) {
    js.context.callMethod(
      'chartUpdateAudio',
      [
        frequency,
        pan,
        durationMs,
        volume,
        outlier,
        gapMs,
      ],
    );
  }

  void silence() { stop(); }
  void encounter() {}
  void preview(double frequency) {}
  void dispose() {
    stop();
  }
}
