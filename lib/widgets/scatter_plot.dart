import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/data_bounds.dart';
import '../models/penguin_point.dart';
import '../models/sliding_window_size.dart';
import '../services/sonification_engine.dart';
import '../utils/math_utils.dart';
import '../utils/outlier_utils.dart';
import 'scatter_painter.dart';

class ScatterInteractionState {
  final PenguinPoint? activePoint;

  /// Number of points inside the sliding window.
  final int density;

  final bool outlier;
  final bool emptyRegion;
  final Rect? slidingWindow;

  const ScatterInteractionState({
    required this.activePoint,
    required this.density,
    required this.outlier,
    required this.emptyRegion,
    required this.slidingWindow,
  });
}

class ScatterPlot extends StatefulWidget {
  final List<PenguinPoint> points;
  final SonificationEngine sonificationEngine;
  final SlidingWindowSize windowSize;

  final ValueChanged<ScatterInteractionState>
      onStateChanged;

  const ScatterPlot({
    super.key,
    required this.points,
    required this.sonificationEngine,
    required this.windowSize,
    required this.onStateChanged,
  });

  @override
  State<ScatterPlot> createState() =>
      _ScatterPlotState();
}

class _ScatterPlotState
    extends State<ScatterPlot> {
  PenguinPoint? _activePoint;

  Offset? _pointerPosition;
  Rect? _slidingWindow;

  int _windowPointCount = 0;

  bool _outlier = false;
  bool _emptyRegion = true;

  bool _notificationScheduled = false;

  @override
  void initState() {
    super.initState();

    _resetInternalState();
  }

  @override
  void dispose() {
    if (_activePoint != null &&
        widget.sonificationEngine.isRunning) {
      widget.sonificationEngine.update(
        SonificationState(
          point: _activePoint!,
          density: 0,
          outlier: false,
        ),
        widget.points,
      );
    }

    super.dispose();
  }

  @override
  void didUpdateWidget(
    covariant ScatterPlot oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    final dataChanged = !listEquals(
      oldWidget.points,
      widget.points,
    );

    final windowSizeChanged =
        oldWidget.windowSize !=
            widget.windowSize;

    if (dataChanged) {
      _resetInternalState();
      _updateAudio();
      return;
    }

    if (windowSizeChanged &&
        _pointerPosition != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }

        setState(() {
          _slidingWindow = null;
          _windowPointCount = 0;
          _emptyRegion = true;
        });
      });
    }
  }

  void _resetInternalState() {
    _activePoint = widget.points.isEmpty
        ? null
        : widget.points.first;

    _pointerPosition = null;
    _slidingWindow = null;
    _windowPointCount = 0;
    _emptyRegion = true;

    _outlier = _activePoint == null
        ? false
        : isOutlier(
            _activePoint!,
            widget.points,
          );
  }

  void _handlePosition(
    Offset cursor,
    Size size,
  ) {
    if (widget.points.isEmpty) {
      return;
    }

    final plotRect =
        ScatterPainter.plotRectFor(size);

    if (!plotRect.contains(cursor)) {
      final changed =
          !_emptyRegion ||
          _windowPointCount != 0 ||
          _slidingWindow != null;

      _pointerPosition = null;
      _slidingWindow = null;
      _windowPointCount = 0;
      _emptyRegion = true;

      _updateAudio();
      _scheduleParentNotification();

      if (changed && mounted) {
        setState(() {});
      }

      return;
    }

    final previousPoint = _activePoint;
    final previousCount =
        _windowPointCount;
    final previousWindow =
        _slidingWindow;
    final previousOutlier = _outlier;
    final previousEmptyRegion =
        _emptyRegion;

    final prior = _pointerPosition;
    if (prior != null && widget.sonificationEngine.isRunning) {
      final steps = ((cursor - prior).distance / 8).ceil().clamp(1, 200).toInt();
      for (var i = 1; i < steps; i++) {
        final intermediate = Offset.lerp(prior, cursor, i / steps)!;
        final hits = _pointsInsideWindow(window: _createSlidingWindow(pointer: intermediate, plotRect: plotRect), size: size);
        if (hits.isNotEmpty) {
          widget.sonificationEngine.update(SonificationState(point: _nearestPointInsideWindow(pointsInsideWindow: hits, cursor: intermediate, size: size)!, density: hits.length, outlier: false), widget.points);
        } else {
          widget.sonificationEngine.update(SonificationState(point: _activePoint!, density: 0, outlier: false), widget.points);
        }
      }
    }
    _pointerPosition = cursor;

    _slidingWindow = _createSlidingWindow(
      pointer: cursor,
      plotRect: plotRect,
    );

    final pointsInsideWindow =
        _pointsInsideWindow(
      window: _slidingWindow!,
      size: size,
    );

    _windowPointCount =
        pointsInsideWindow.length;

    _emptyRegion =
        pointsInsideWindow.isEmpty;

    final nearestPoint =
        _nearestPointInsideWindow(
      pointsInsideWindow: pointsInsideWindow,
      cursor: cursor,
      size: size,
    );

    if (nearestPoint != null) {
      final pointChanged = !identical(
        nearestPoint,
        _activePoint,
      );

      _activePoint = nearestPoint;

      if (pointChanged) {
        HapticFeedback.selectionClick();
      }
    }

    // If the window is empty, preserve the
    // previous active point and continue its sound.

    _outlier = _activePoint == null
        ? false
        : isOutlier(
            _activePoint!,
            widget.points,
          );

    _updateAudio();
    _scheduleParentNotification();

    final changed =
        !identical(
          previousPoint,
          _activePoint,
        ) ||
        previousCount !=
            _windowPointCount ||
        previousWindow !=
            _slidingWindow ||
        previousOutlier != _outlier ||
        previousEmptyRegion !=
            _emptyRegion;

    if (changed && mounted) {
      setState(() {});
    }
  }

  Rect _createSlidingWindow({
    required Offset pointer,
    required Rect plotRect,
  }) {
    final requestedWidth =
        widget.windowSize.width;

    final requestedHeight =
        widget.windowSize.height;

    final width = requestedWidth.clamp(
      20.0,
      plotRect.width,
    );

    final height = requestedHeight.clamp(
      20.0,
      plotRect.height,
    );

    final minimumLeft = plotRect.left;
    final maximumLeft =
        plotRect.right - width;

    final minimumTop = plotRect.top;
    final maximumTop =
        plotRect.bottom - height;

    final left = (pointer.dx - width / 2)
        .clamp(
          minimumLeft,
          maximumLeft,
        )
        .toDouble();

    final top = (pointer.dy - height / 2)
        .clamp(
          minimumTop,
          maximumTop,
        )
        .toDouble();

    return Rect.fromLTWH(
      left,
      top,
      width.toDouble(),
      height.toDouble(),
    );
  }

  List<PenguinPoint> _pointsInsideWindow({
    required Rect window,
    required Size size,
  }) {
    final bounds =
        calculateBounds(widget.points);

    final plotRect =
        ScatterPainter.plotRectFor(size);

    final pointsInside =
        <PenguinPoint>[];

    for (final point in widget.points) {
      final screenPosition =
          ScatterPainter.pointToScreen(
        point: point,
        plotRect: plotRect,
        bounds: bounds,
      );

      if (window.contains(
        screenPosition,
      )) {
        pointsInside.add(point);
      }
    }

    return pointsInside;
  }

  PenguinPoint? _nearestPointInsideWindow({
    required List<PenguinPoint>
        pointsInsideWindow,
    required Offset cursor,
    required Size size,
  }) {
    if (pointsInsideWindow.isEmpty) {
      return null;
    }

    final bounds =
        calculateBounds(widget.points);

    final plotRect =
        ScatterPainter.plotRectFor(size);

    PenguinPoint? nearestPoint;
    double nearestDistance =
        double.infinity;

    for (final point
        in pointsInsideWindow) {
      final screenPosition =
          ScatterPainter.pointToScreen(
        point: point,
        plotRect: plotRect,
        bounds: bounds,
      );

      final distance =
          (screenPosition - cursor).distance;

      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestPoint = point;
      }
    }

    return nearestPoint;
  }

  void _updateAudio() {
    if (_activePoint == null ||
        widget.points.isEmpty ||
        !widget.sonificationEngine.isRunning) {
      return;
    }

    widget.sonificationEngine.update(
      SonificationState(
        point: _activePoint!,
        density: _windowPointCount,
        outlier: _outlier,
      ),
      widget.points,
    );
  }

  void _scheduleParentNotification() {
    if (_notificationScheduled) {
      return;
    }

    _notificationScheduled = true;

    WidgetsBinding.instance
        .addPostFrameCallback((_) {
      _notificationScheduled = false;

      if (!mounted) {
        return;
      }

      widget.onStateChanged(
        ScatterInteractionState(
          activePoint: _activePoint,
          density: _windowPointCount,
          outlier: _outlier,
          emptyRegion: _emptyRegion,
          slidingWindow: _slidingWindow,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final width =
            constraints.maxWidth;

        final height =
            constraints.maxHeight;

        if (width <= 0 || height <= 0) {
          return const SizedBox.shrink();
        }

        final size = Size(
          width,
          height,
        );

        return ClipRect(
          child: MouseRegion(
            opaque: true,
            cursor:
                SystemMouseCursors.precise,
            onEnter: (event) {
              _handlePosition(
                event.localPosition,
                size,
              );
            },
            onHover: (event) {
              _handlePosition(
                event.localPosition,
                size,
              );
            },
            onExit: (_) {
              if (!mounted) {
                return;
              }

              setState(() {
                _pointerPosition = null;
                _slidingWindow = null;
                _windowPointCount = 0;
                _emptyRegion = true;
              });

              _updateAudio();
              _scheduleParentNotification();
            },
            child: GestureDetector(
              behavior:
                  HitTestBehavior.opaque,
              onTapDown: (details) {
                _handlePosition(
                  details.localPosition,
                  size,
                );
              },
              onPanStart: (details) {
                _handlePosition(
                  details.localPosition,
                  size,
                );
              },
              onPanUpdate: (details) {
                _handlePosition(
                  details.localPosition,
                  size,
                );
              },
              child: RepaintBoundary(
                child: CustomPaint(
                  size: size,
                  painter: ScatterPainter(
                    points: widget.points,
                    selectedPoint:
                        _activePoint,
                    slidingWindow:
                        _slidingWindow,
                    windowPointCount:
                        _windowPointCount,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
