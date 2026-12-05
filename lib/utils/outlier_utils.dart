import '../models/penguin_point.dart';
import 'math_utils.dart';

bool isOutlier(
  PenguinPoint point,
  List<PenguinPoint> points, {
  double zThreshold = 2.2,
}) {
  if (points.length < 3) return false;

  final xValues = points.map((point) => point.billLength).toList();
  final yValues = points.map((point) => point.billDepth).toList();

  final meanX = mean(xValues);
  final meanY = mean(yValues);
  final sdX = standardDeviation(xValues);
  final sdY = standardDeviation(yValues);

  final zX = sdX == 0
      ? 0.0
      : (point.billLength - meanX).abs() / sdX;

  final zY = sdY == 0
      ? 0.0
      : (point.billDepth - meanY).abs() / sdY;

  return zX > zThreshold || zY > zThreshold;
}
