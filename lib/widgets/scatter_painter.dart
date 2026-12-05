import 'package:flutter/material.dart';

import '../models/data_bounds.dart';
import '../models/penguin_point.dart';
import '../utils/math_utils.dart';

class ScatterPainter extends CustomPainter {
  final List<PenguinPoint> points;
  final PenguinPoint? selectedPoint;
  final Rect? slidingWindow;
  final int windowPointCount;

  const ScatterPainter({
    required this.points,
    required this.selectedPoint,
    required this.slidingWindow,
    required this.windowPointCount,
  });

  static const double leftMargin = 72;
  static const double topMargin = 38;
  static const double bottomMargin = 62;

  static Rect plotRectFor(Size size) {
    final landscape = size.width > size.height;
    if (landscape) {
      return Rect.fromLTRB(4, 4, size.width - 4, size.height - 4);
    }
    final rightMargin =
        size.width >= 700 ? 145.0 : 28.0;

    return Rect.fromLTRB(
      leftMargin,
      topMargin,
      size.width - rightMargin,
      size.height - bottomMargin,
    );
  }

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    if (size.width < 220 ||
        size.height < 220) {
      _drawMessage(
        canvas,
        size,
        'Increase the window size to display the chart.',
      );

      return;
    }

    final plotRect = plotRectFor(size);
    final labelsInside = size.width > size.height;

    if (plotRect.width <= 80 ||
        plotRect.height <= 80) {
      _drawMessage(
        canvas,
        size,
        'Not enough space to display the scatterplot.',
      );

      return;
    }

    _drawPlotBackground(
      canvas,
      plotRect,
    );

    if (points.isEmpty) {
      _drawMessage(
        canvas,
        size,
        'No data points available.',
      );

      return;
    }

    final bounds = calculateBounds(points);

    _drawGrid(
      canvas,
      plotRect,
      bounds,
      labelsInside: labelsInside,
    );

    canvas.save();
    canvas.clipRect(plotRect);

    _drawPoints(
      canvas,
      plotRect,
      bounds,
    );

    if (slidingWindow != null) {
      _drawSlidingWindow(
        canvas,
        slidingWindow!,
        windowPointCount,
      );
    }

    canvas.restore();

    _drawAxisTitles(
      canvas,
      size,
      plotRect,
      labelsInside: labelsInside,
    );

    if (labelsInside) {
      _drawInternalLegend(canvas, plotRect);
    } else if (size.width >= 700) {
      _drawExternalLegend(
        canvas,
        size,
      );
    } else {
      _drawInternalLegend(
        canvas,
        plotRect,
      );
    }
  }

  void _drawPlotBackground(
    Canvas canvas,
    Rect plotRect,
  ) {
    canvas.drawRect(
      plotRect,
      Paint()
        ..color = const Color(
          0xFFFAFAFC,
        ),
    );

    canvas.drawRect(
      plotRect,
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawGrid(
    Canvas canvas,
    Rect plotRect,
    DataBounds bounds,
    {required bool labelsInside}
  ) {
    final gridPaint = Paint()
      ..color = const Color(
        0xFFE0E1E8,
      )
      ..strokeWidth = 1;

    const divisions = 5;

    for (int index = 0;
        index <= divisions;
        index++) {
      final ratio = index / divisions;

      final x = plotRect.left +
          plotRect.width * ratio;

      final y = plotRect.bottom -
          plotRect.height * ratio;

      canvas.drawLine(
        Offset(x, plotRect.top),
        Offset(x, plotRect.bottom),
        gridPaint,
      );

      canvas.drawLine(
        Offset(plotRect.left, y),
        Offset(plotRect.right, y),
        gridPaint,
      );

      final xValue = bounds.minX +
          (bounds.maxX - bounds.minX) *
              ratio;

      final yValue = bounds.minY +
          (bounds.maxY - bounds.minY) *
              ratio;

      _drawText(
        canvas,
        xValue.toStringAsFixed(1),
        Offset(
          x,
          labelsInside ? plotRect.bottom - 18 : plotRect.bottom + 8,
        ),
        fontSize: 11,
        horizontalAlignment:
            _HorizontalAlignment.center,
      );

      _drawText(
        canvas,
        yValue.toStringAsFixed(1),
        Offset(
          labelsInside ? plotRect.left + 5 : plotRect.left - 9,
          y,
        ),
        fontSize: 11,
        horizontalAlignment:
            labelsInside ? _HorizontalAlignment.left : _HorizontalAlignment.right,
        verticalAlignment:
            _VerticalAlignment.center,
      );
    }
  }

  void _drawPoints(
    Canvas canvas,
    Rect plotRect,
    DataBounds bounds,
  ) {
    for (final point in points) {
      final position = pointToScreen(
        point: point,
        plotRect: plotRect,
        bounds: bounds,
      );

      final isSelected = identical(
        point,
        selectedPoint,
      );

      if (isSelected) {
        canvas.drawCircle(
          position,
          13,
          Paint()
            ..color =
                Colors.black.withOpacity(0.12),
        );
      }

      canvas.drawCircle(
        position,
        isSelected ? 7.5 : 4.5,
        Paint()
          ..color = speciesColor(
            point.species,
          ).withOpacity(
            isSelected ? 1 : 0.72,
          ),
      );

      canvas.drawCircle(
        position,
        isSelected ? 10 : 5.5,
        Paint()
          ..color = isSelected
              ? Colors.black87
              : Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth =
              isSelected ? 2 : 0.8,
      );
    }
  }

  void _drawSlidingWindow(
    Canvas canvas,
    Rect window,
    int pointCount,
  ) {
    final fillPaint = Paint()
      ..color =
          Colors.indigo.withOpacity(0.12)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = Colors.indigo
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        window,
        const Radius.circular(5),
      ),
      fillPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        window,
        const Radius.circular(5),
      ),
      borderPaint,
    );

    final label = pointCount == 1
        ? '1 point'
        : '$pointCount points';

    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.indigo,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final labelBackground = Rect.fromLTWH(
      window.left + 4,
      window.top + 4,
      textPainter.width + 12,
      textPainter.height + 6,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        labelBackground,
        const Radius.circular(4),
      ),
      Paint()
        ..color =
            Colors.white.withOpacity(0.88),
    );

    textPainter.paint(
      canvas,
      Offset(
        labelBackground.left + 6,
        labelBackground.top + 3,
      ),
    );
  }

  void _drawAxisTitles(
    Canvas canvas,
    Size size,
    Rect plotRect,
    {required bool labelsInside}
  ) {
    _drawText(
      canvas,
      'Bill length (mm)',
      Offset(
        plotRect.center.dx,
        labelsInside ? plotRect.bottom - 38 : size.height - 20,
      ),
      fontSize: 13,
      fontWeight: FontWeight.w600,
      horizontalAlignment:
          _HorizontalAlignment.center,
      verticalAlignment:
          _VerticalAlignment.center,
    );

    canvas.save();

    canvas.translate(
      labelsInside ? plotRect.left + 38 : 19,
      plotRect.center.dy,
    );

    canvas.rotate(-1.5708);

    _drawText(
      canvas,
      'Bill depth (mm)',
      Offset.zero,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      horizontalAlignment:
          _HorizontalAlignment.center,
      verticalAlignment:
          _VerticalAlignment.center,
    );

    canvas.restore();
  }

  void _drawExternalLegend(
    Canvas canvas,
    Size size,
  ) {
    final left = size.width - 125;

    _drawText(
      canvas,
      'Species',
      Offset(left, 40),
      fontSize: 13,
      fontWeight: FontWeight.bold,
    );

    final entries = <String>[
      'Adelie',
      'Gentoo',
      'Chinstrap',
    ];

    double y = 70;

    for (final species in entries) {
      canvas.drawCircle(
        Offset(
          left + 6,
          y + 7,
        ),
        6,
        Paint()
          ..color =
              speciesColor(species),
      );

      _drawText(
        canvas,
        species,
        Offset(
          left + 19,
          y,
        ),
        fontSize: 12,
      );

      y += 27;
    }
  }

  void _drawInternalLegend(
    Canvas canvas,
    Rect plotRect,
  ) {
    final legendRect = Rect.fromLTWH(
      plotRect.right - 118,
      plotRect.top + 8,
      110,
      78,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        legendRect,
        const Radius.circular(8),
      ),
      Paint()
        ..color =
            Colors.white.withOpacity(0.9),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        legendRect,
        const Radius.circular(8),
      ),
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke,
    );

    final entries = <String>[
      'Adelie',
      'Gentoo',
      'Chinstrap',
    ];

    double y = legendRect.top + 8;

    for (final species in entries) {
      canvas.drawCircle(
        Offset(
          legendRect.left + 12,
          y + 7,
        ),
        5,
        Paint()
          ..color =
              speciesColor(species),
      );

      _drawText(
        canvas,
        species,
        Offset(
          legendRect.left + 24,
          y,
        ),
        fontSize: 10.5,
      );

      y += 22;
    }
  }

  static Offset pointToScreen({
    required PenguinPoint point,
    required Rect plotRect,
    required DataBounds bounds,
  }) {
    const pointPadding = 10.0;

    final innerRect = Rect.fromLTRB(
      plotRect.left + pointPadding,
      plotRect.top + pointPadding,
      plotRect.right - pointPadding,
      plotRect.bottom - pointPadding,
    );

    final x = mapValue(
      point.billLength,
      bounds.minX,
      bounds.maxX,
      innerRect.left,
      innerRect.right,
    );

    final y = mapValue(
      point.billDepth,
      bounds.minY,
      bounds.maxY,
      innerRect.bottom,
      innerRect.top,
    );

    return Offset(x, y);
  }

  static Color speciesColor(
    String species,
  ) {
    final normalized =
        species.toLowerCase();

    if (normalized.contains('adelie')) {
      return Colors.blue;
    }

    if (normalized.contains('gentoo')) {
      return Colors.green;
    }

    if (normalized.contains('chinstrap')) {
      return Colors.orange;
    }

    return Colors.purple;
  }

  void _drawMessage(
    Canvas canvas,
    Size size,
    String message,
  ) {
    _drawText(
      canvas,
      message,
      size.center(Offset.zero),
      fontSize: 14,
      color: Colors.black54,
      horizontalAlignment:
          _HorizontalAlignment.center,
      verticalAlignment:
          _VerticalAlignment.center,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset anchor, {
    required double fontSize,
    Color color = Colors.black87,
    FontWeight fontWeight =
        FontWeight.normal,
    _HorizontalAlignment
        horizontalAlignment =
        _HorizontalAlignment.left,
    _VerticalAlignment verticalAlignment =
        _VerticalAlignment.top,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    painter.layout();

    double x = anchor.dx;
    double y = anchor.dy;

    switch (horizontalAlignment) {
      case _HorizontalAlignment.left:
        break;

      case _HorizontalAlignment.center:
        x -= painter.width / 2;
        break;

      case _HorizontalAlignment.right:
        x -= painter.width;
        break;
    }

    switch (verticalAlignment) {
      case _VerticalAlignment.top:
        break;

      case _VerticalAlignment.center:
        y -= painter.height / 2;
        break;

      case _VerticalAlignment.bottom:
        y -= painter.height;
        break;
    }

    painter.paint(
      canvas,
      Offset(x, y),
    );
  }

  @override
  bool shouldRepaint(
    covariant ScatterPainter oldDelegate,
  ) {
    return oldDelegate.points != points ||
        oldDelegate.selectedPoint !=
            selectedPoint ||
        oldDelegate.slidingWindow !=
            slidingWindow ||
        oldDelegate.windowPointCount !=
            windowPointCount;
  }
}

enum _HorizontalAlignment {
  left,
  center,
  right,
}

enum _VerticalAlignment {
  top,
  center,
  bottom,
}
