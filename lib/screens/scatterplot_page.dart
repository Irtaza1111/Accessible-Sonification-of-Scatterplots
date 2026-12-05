import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../models/penguin_point.dart';
import '../models/sliding_window_size.dart';
import '../services/data_loader.dart';
import '../services/sonification_engine.dart';
import '../utils/outlier_utils.dart';
import '../widgets/control_panel.dart';
import '../widgets/scatter_plot.dart';

class ScatterplotPage extends StatefulWidget {
  const ScatterplotPage({super.key});

  @override
  State<ScatterplotPage> createState() =>
      _ScatterplotPageState();
}

class _ScatterplotPageState
    extends State<ScatterplotPage>
    with WidgetsBindingObserver {
  final SonificationEngine
      _sonificationEngine =
      SonificationEngine();

  List<PenguinPoint> _allPoints = [];

  PenguinPoint? _activePoint;

  String _selectedSpecies = 'All';

  SlidingWindowSize _windowSize =
      SlidingWindowSize.small;

  String _message =
      'Loading penguins.csv...';

  int _windowPointCount = 0;

  bool _outlier = false;
  bool _emptyRegion = true;
  bool _running = false;

  bool _interactionUpdateScheduled =
      false;

  ScatterInteractionState?
      _pendingInteractionState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _sonificationEngine.dispose();

    super.dispose();
  }

  void _setLandscapeUi(bool landscape) {
    SystemChrome.setEnabledSystemUIMode(
      landscape ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  Future<void> _loadData() async {
    try {
      final points =
          await DataLoader.loadPenguins();

      if (!mounted) {
        return;
      }

      setState(() {
        _allPoints = points;

        _activePoint = points.isEmpty
            ? null
            : points.first;

        _outlier = _activePoint == null
            ? false
            : isOutlier(
                _activePoint!,
                points,
              );

        _windowPointCount = 0;
        _emptyRegion = true;

        _message =
            'Loaded ${points.length} penguin data points.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _message =
            'Unable to load dataset: $error';
      });
    }
  }

  List<PenguinPoint> get _visiblePoints {
    if (_selectedSpecies == 'All') {
      return _allPoints;
    }

    return _allPoints
        .where(
          (point) =>
              point.species ==
              _selectedSpecies,
        )
        .toList();
  }

  List<String> get _speciesList {
    final species = _allPoints
        .map(
          (point) => point.species,
        )
        .toSet()
        .toList()
      ..sort();

    return [
      'All',
      ...species,
    ];
  }

  void _toggleSonification() {
    if (_running) {
      _sonificationEngine.stop();

      setState(() {
        _running = false;
        _message =
            'Sonification stopped.';
      });

      return;
    }

    final visiblePoints =
        _visiblePoints;

    final point = _activePoint ??
        (visiblePoints.isEmpty
            ? null
            : visiblePoints.first);

    if (point == null ||
        visiblePoints.isEmpty) {
      setState(() {
        _message =
            'No data point is available for sonification.';
      });

      return;
    }

    _activePoint = point;

    _sonificationEngine.start(
      SonificationState(
        point: point,
        density: _windowPointCount,
        outlier: _outlier,
      ),
      visiblePoints,
    );

    setState(() {
      _running = true;

      _message =
          'Sonification running. Move the sliding window across the chart.';
    });
  }

  void _changeSpecies(
    String species,
  ) {
    final wasRunning = _running;

    if (wasRunning) {
      _sonificationEngine.stop();
    }

    setState(() {
      _selectedSpecies = species;

      final visiblePoints =
          _visiblePoints;

      _activePoint =
          visiblePoints.isEmpty
              ? null
              : visiblePoints.first;

      _windowPointCount = 0;
      _emptyRegion = true;

      _outlier = _activePoint == null
          ? false
          : isOutlier(
              _activePoint!,
              visiblePoints,
            );

      _running = false;

      _message = species == 'All'
          ? 'Showing all species.'
          : 'Showing $species penguins.';
    });

    if (wasRunning &&
        _activePoint != null &&
        _visiblePoints.isNotEmpty) {
      _sonificationEngine.start(
        SonificationState(
          point: _activePoint!,
          density: _windowPointCount,
          outlier: _outlier,
        ),
        _visiblePoints,
      );

      setState(() {
        _running = true;
      });
    }
    _sonificationEngine.preview(species);
  }

  void _changeWindowSize(
    SlidingWindowSize size,
  ) {
    setState(() {
      _windowSize = size;
      _windowPointCount = 0;
      _emptyRegion = true;

      _message =
          '${size.label} sliding window selected. '
          'Move the pointer over the chart.';
    });
  }

  void _handleInteraction(
    ScatterInteractionState state,
  ) {
    _pendingInteractionState = state;

    if (_interactionUpdateScheduled) {
      return;
    }

    _interactionUpdateScheduled = true;

    SchedulerBinding.instance
        .addPostFrameCallback((_) {
      _interactionUpdateScheduled = false;

      if (!mounted) {
        return;
      }

      final pendingState =
          _pendingInteractionState;

      _pendingInteractionState = null;

      if (pendingState == null) {
        return;
      }

      _applyInteractionState(
        pendingState,
      );
    });
  }

  void _applyInteractionState(
    ScatterInteractionState state,
  ) {
    if (!mounted) {
      return;
    }

    final nextMessage =
        _messageForInteraction(state);

    final nothingChanged =
        identical(
          _activePoint,
          state.activePoint,
        ) &&
        _windowPointCount ==
            state.density &&
        _outlier == state.outlier &&
        _emptyRegion ==
            state.emptyRegion &&
        _message == nextMessage;

    if (nothingChanged) {
      return;
    }

    setState(() {
      _activePoint =
          state.activePoint;

      _windowPointCount =
          state.density;

      _outlier = state.outlier;
      _emptyRegion =
          state.emptyRegion;

      _message = nextMessage;
    });
  }

  String _messageForInteraction(
    ScatterInteractionState state,
  ) {
    if (state.slidingWindow == null) {
      return 'Move the pointer over the chart to activate the sliding window.';
    }

    if (state.density == 0) {
      return 'The sliding window contains no points.';
    }

    if (state.density == 1) {
      return '${state.density} point'
          ' inside the window: tick, long pause, tick.';
    }

    return '${state.density} points inside the window: '
        'faster repeated ticks.';
  }

  @override
  Widget build(BuildContext context) {
    final points = _visiblePoints;
    final landscape =
        MediaQuery.orientationOf(context) ==
            Orientation.landscape;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setLandscapeUi(landscape);
    });

    if (landscape) {
      return Scaffold(
        body: ScatterPlot(
            points: points,
            windowSize:
                SlidingWindowSize.small,
            sonificationEngine:
                _sonificationEngine,
            onStateChanged:
                _handleInteraction,
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.all(14),
          child: Column(
            children: [
              ControlPanel(
                species: _speciesList,
                selectedSpecies:
                    _selectedSpecies,
                selectedWindowSize:
                    _windowSize,
                running: _running,
                onSpeciesChanged:
                    _changeSpecies,
                onWindowSizeChanged:
                    _changeWindowSize,
                onToggleSonification:
                    _toggleSonification,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Card(
                  clipBehavior:
                      Clip.antiAlias,
                  elevation: 2,
                  child: Padding(
                    padding:
                        const EdgeInsets.all(
                      8,
                    ),
                    child: ScatterPlot(
                      points: points,
                      windowSize:
                          _windowSize,
                      sonificationEngine:
                          _sonificationEngine,
                      onStateChanged:
                          _handleInteraction,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
