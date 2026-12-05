import 'dart:math';

import '../models/data_bounds.dart';
import '../models/penguin_point.dart';

double normalize(
  double value,
  double minimum,
  double maximum,
) {
  if (maximum == minimum) return 0.5;

  return ((value - minimum) / (maximum - minimum))
      .clamp(0.0, 1.0);
}

double mapValue(
  double value,
  double inputMinimum,
  double inputMaximum,
  double outputMinimum,
  double outputMaximum,
) {
  if (inputMaximum == inputMinimum) {
    return outputMinimum;
  }

  return outputMinimum +
      ((value - inputMinimum) /
              (inputMaximum - inputMinimum)) *
          (outputMaximum - outputMinimum);
}

DataBounds calculateBounds(List<PenguinPoint> points) {
  return DataBounds(
    minX: points.map((point) => point.billLength).reduce(min),
    maxX: points.map((point) => point.billLength).reduce(max),
    minY: points.map((point) => point.billDepth).reduce(min),
    maxY: points.map((point) => point.billDepth).reduce(max),
  );
}

double mean(List<double> values) {
  return values.reduce((a, b) => a + b) / values.length;
}

double standardDeviation(List<double> values) {
  final average = mean(values);

  final variance = values
          .map((value) => pow(value - average, 2).toDouble())
          .reduce((a, b) => a + b) /
      values.length;

  return sqrt(variance);
}
