enum SlidingWindowSize {
  small,
  medium,
  large,
}

extension SlidingWindowSizeExtension on SlidingWindowSize {
  String get label {
    switch (this) {
      case SlidingWindowSize.small:
        return 'Small';

      case SlidingWindowSize.medium:
        return 'Medium';

      case SlidingWindowSize.large:
        return 'Large';
    }
  }

  double get width {
    switch (this) {
      case SlidingWindowSize.small:
        return 40;

      case SlidingWindowSize.medium:
        return 120;

      case SlidingWindowSize.large:
        return 180;
    }
  }

  double get height {
    switch (this) {
      case SlidingWindowSize.small:
        return 30;

      case SlidingWindowSize.medium:
        return 90;

      case SlidingWindowSize.large:
        return 130;
    }
  }
}
