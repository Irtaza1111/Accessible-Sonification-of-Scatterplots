# ChartA11y Sonification V2

This version separates the prototype into:

- data model
- CSV loading
- scatterplot rendering
- cursor interaction
- sonification state mapping
- browser Web Audio engine

## Required asset

Copy your existing file to:

assets/penguins.csv

## Run

```bash
flutter pub get
flutter run -d chrome
```

Click **Start sonification** once.

## Audio mappings

- Y value -> pitch
- X value -> stereo pan
- local density -> tick repetition rate
- outlier -> square-wave alert
- empty space -> last active point continues every 700 ms

## Android future work

The code already calls `HapticFeedback.selectionClick()` when a new point is reached.
Chrome may ignore it, while Android can produce tactile feedback.
