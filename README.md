# Accessible Sonification of Scatterplots – ChartA11y V2

## Project Overview

ChartA11y is an interactive research prototype developed using Flutter, Dart, and Kotlin to investigate accessible scatterplot visualization through audio sonification, sliding brush interaction, and haptic feedback.

The project aims to support blind and visually impaired individuals in exploring statistical data, identifying categorical information, and understanding data distribution through non-visual interaction.

The application combines visual, auditory, and tactile interaction within a cross-platform environment.

## Research Objectives

- Improve the accessibility of statistical data visualizations.
- Investigate sonification as an alternative to visual data representation.
- Differentiate categorical data using distinct sound frequencies and textures.
- Communicate local data density through auditory repetition rates.
- Enable interactive data exploration through a sliding brush.
- Investigate multimodal interaction using sound, touch, and visual feedback.

## Dataset

The application uses the Palmer Penguins dataset, which contains three penguin species:

- Adelie
- Chinstrap
- Gentoo

The data model supports eight attributes:

| Attribute | Description |
|---|---|
| Species | Penguin category |
| Island | Geographical location |
| Bill length | Millimeters |
| Bill depth | Millimeters |
| Flipper length | Millimeters |
| Body mass | Grams |
| Sex | Recorded sex |
| Year | Observation year |

The current scatterplot represents bill length on the X-axis and bill depth on the Y-axis.

## Implemented Features

### 1. Interactive Scatterplot

The application provides an interactive scatterplot developed using Flutter's CustomPainter functionality.

Users can explore data points and spatial relationships through touchscreen interaction or mouse movement.

### 2. Sliding Brush Interaction

A rectangular sliding brush follows the user's interaction position across the scatterplot.

The sliding brush algorithm performs the following operations:

- Identifies data points within the exploration window.
- Calculates the local number of data points.
- Determines the nearest data point.
- Updates the corresponding sonification parameters.
- Checks intermediate positions during rapid movement to reduce missed data encounters.
- Requests silence when no data points are present.

### 3. Adjustable Sliding Window

The application provides three predefined window sizes.

| Window size | Width | Height |
|---|---:|---:|
| Small | 40 | 30 |
| Medium | 120 | 90 |
| Large | 180 | 130 |

Dimensions are defined in Flutter logical pixels.

Smaller windows enable localized exploration, while larger windows provide information about broader regions of the scatterplot.

### 4. Species-Based Sound Design

The native Android audio engine assigns a unique base frequency and sound texture to each penguin species.

| Species | Base frequency | Sound texture |
|---|---:|---|
| Adelie | 900 Hz | Wave-like modulated sound |
| Chinstrap | 1200 Hz | Rising bubble-like sound |
| Gentoo | 1500 Hz | Harmonic sound |

**Adelie:** A sine wave with sinusoidal frequency modulation and amplitude shaping.

**Chinstrap:** A sine wave with a progressively increasing frequency, producing a rising sound texture.

**Gentoo:** A combination of the fundamental sine wave and its second harmonic, producing a richer tonal texture.

The combination of frequency and waveform differentiation aims to improve auditory recognition of categorical information.

### 5. Species Selection and Audio Preview

Users can explore all penguin species simultaneously or select an individual species.

Available categories:

- All
- Adelie
- Chinstrap
- Gentoo

Selecting an individual species requests an audio preview of its corresponding sound.

The Android audio preview has a duration of 160 milliseconds.

### 6. Density-Based Sonification

Local data density is represented through the repetition of auditory signals.

The repetition gap is determined by the number of data points within the sliding window.

| Number of data points | Configured repetition gap |
|---|---:|
| 0 | Silence |
| 1 | 520 ms |
| 2–3 | 340 ms |
| 4–5 | 220 ms |
| 6–7 | 130 ms |
| 8–9 | 70 ms |
| 10 or more | 40 ms |

Sparse regions produce slower auditory repetition, while dense regions request faster repetition.

These values represent configured scheduling gaps rather than measured end-to-end playback intervals.

### 7. Empty-Space Detection

When the sliding brush contains no data points, continuous sonification is deactivated.

This creates an auditory distinction between populated and empty regions of the scatterplot.

### 8. Haptic Feedback

The application uses Flutter's `HapticFeedback.selectionClick()` method to request tactile feedback when a different nearest data point is encountered.

Haptic feedback complements auditory exploration and depends on the capabilities of the target device.

### 9. Statistical Outlier Detection

The application implements Z-score-based statistical outlier detection.

A data point is classified as an outlier when the absolute Z-score of its bill length or bill depth exceeds 2.2.

Dedicated auditory outlier alerts are currently disabled.

### 10. Portrait and Landscape Interaction

The application supports two mobile interaction layouts.

**Portrait mode:**

- Species selection.
- Sliding window size selection.
- Start and stop sonification.
- Interactive scatterplot.

**Landscape mode:**

- Immersive scatterplot visualization.
- Expanded exploration area.
- Hidden system interface.
- Fixed small sliding window.
- Touch-based data exploration.

## Native Android Audio Architecture

The Android implementation uses a custom audio engine developed in Kotlin.

Sound is synthesized mathematically in real time using Android's AudioTrack API, without requiring prerecorded audio files or third-party audio playback libraries.

### Audio Specifications

| Parameter | Value |
|---|---|
| Sampling rate | 44,100 Hz |
| Encoding | 16-bit PCM |
| Output | Dual mono |
| Standard tone duration | 110 ms |
| Preview duration | 160 ms |
| Volume parameter | 0.32 |
| Attack duration | 6 ms |
| Playback mode | Streaming |
| Audio processing | Background worker thread |
| Sound synthesis | Sine waves, frequency modulation and harmonics |

The audio engine uses amplitude envelopes to provide gradual sound onset and decay.

Identical audio samples are sent to both output channels. Spatial stereo panning is not enabled in the current implementation.

### Flutter and Android Communication

Flutter communicates with the native Kotlin audio engine through the following MethodChannel:

`chart_a11y/audio`

Supported operations include:

- start
- stop
- update
- silence
- encounter
- preview
- dispose

The native audio engine maintains a background worker thread and a bounded queue for pending auditory events.

## Sonification Mapping Summary

| Data property | Representation |
|---|---|
| Penguin species | Frequency and sound texture |
| Local point count | Auditory repetition gap |
| Empty region | Continuous sonification deactivation |
| New nearest data point | Encounter sound and haptic feedback request |
| Species selection | Audio preview |

## System Architecture

The project follows a modular architecture separating data processing, visualization, interaction, and audio generation.

### Data Models

- `data_bounds.dart` – Scatterplot coordinate boundaries.
- `penguin_point.dart` – Penguin data structure.
- `sliding_window_size.dart` – Sliding brush dimensions.

### Services

- `data_loader.dart` – CSV loading and validation.
- `sonification_engine.dart` – Species frequency and density mapping.
- `audio_engine.dart` – Platform-specific audio engine selection.
- `audio_engine_native.dart` – Native audio communication.
- `audio_engine_web.dart` – Browser-based audio synthesis.
- `audio_engine_stub.dart` – Fallback audio implementation.

### Visualization and Interaction

- `scatterplot_page.dart` – Main application interface and state management.
- `scatter_plot.dart` – Sliding brush and interaction logic.
- `scatter_painter.dart` – Custom scatterplot rendering.
- `control_panel.dart` – Application controls.

### Utilities

- `math_utils.dart` – Mathematical calculations.
- `outlier_utils.dart` – Statistical outlier detection.

### Native Android

- `MainActivity.kt` – MethodChannel communication and native audio synthesis.

## Technologies Used

- Flutter
- Dart
- Kotlin
- Android AudioTrack API
- Web Audio API
- Flutter MethodChannel
- Flutter CustomPainter
- CSV data processing
- Digital sound synthesis
- Statistical Z-score analysis
- Haptic feedback
- Git and GitHub

## Project Configuration

| Configuration | Value |
|---|---|
| Project name | chart_a11y_v2 |
| Version | 1.0.0+1 |
| Dart SDK | ^3.12.0 |
| CSV package | ^6.0.0 |
| Cupertino Icons | ^1.0.8 |
| Flutter Lints | ^6.0.0 |
| Dataset | assets/penguins.csv |

## Supported Platforms

### Android

The application has been demonstrated on a physical Android smartphone.

The Android implementation supports native sound synthesis, species-specific sound textures, audio previews, touchscreen interaction, and haptic feedback requests.

### Web

The browser implementation uses the Web Audio API for sound generation.

Some Android-specific audio features, including species-selection previews and encounter sounds, are not currently implemented in the browser audio engine.

## Installation and Execution

### Prerequisites

- Flutter SDK with a compatible Dart SDK
- Git
- Visual Studio Code or Android Studio
- Android SDK for Android development
- Google Chrome for browser execution

### Clone the Repository

```bash
git clone https://github.com/Irtaza1111/Accessible-Sonification-of-Scatterplots.git
cd Accessible-Sonification-of-Scatterplots
```

### Install Dependencies

```bash
flutter pub get
```

### Dataset Configuration

Ensure the Palmer Penguins dataset is available at:

`assets/penguins.csv`

### Run on Android

Connect an Android smartphone with USB debugging enabled or start an Android emulator.

```bash
flutter run
```

### Run in Chrome

```bash
flutter run -d chrome
```

### Build Android APK

```bash
flutter build apk --release
```

The generated APK can be found at:

`build/app/outputs/flutter-apk/app-release.apk`

## How to Use the Application

1. Launch the application.
2. Select a penguin species or choose All.
3. Listen to the species-specific audio preview on Android.
4. Select the desired sliding window size.
5. Press Start sonification.
6. Move your finger or mouse across the scatterplot.
7. Explore the different sound textures and repetition rates.
8. Identify populated and empty regions.
9. Rotate the smartphone to landscape mode for immersive exploration.
10. Return to portrait mode to access the application controls.

## Application Demonstration

The current prototype has been demonstrated on a physical Android smartphone.

The demonstration includes interactive scatterplot exploration, sliding brush movement, species selection, sonification controls, and portrait and landscape layouts.

## Research Significance

Traditional scatterplots rely primarily on visual perception, creating accessibility challenges for blind and visually impaired individuals.

This project investigates an alternative approach through the integration of sliding brush interaction, categorical sound synthesis, density-based auditory feedback, and tactile interaction.

The prototype provides an experimental framework relevant to:

- Human-Computer Interaction (HCI)
- Accessible Data Visualization
- Assistive Technologies
- Auditory Displays
- Multimodal Interaction
- Information Visualization
- Inclusive Computing

## Current Limitations

- Accessibility effectiveness has not yet been established through formal user studies.
- Spatial stereo panning is currently disabled.
- Dedicated auditory outlier alerts are disabled.
- Audio functionality differs between Android and web platforms.
- Actual sound repetition timing may differ from configured scheduling gaps.
- Haptic feedback depends on device capabilities.
- The current visualization uses predefined dataset attributes.

## Future Work

- Evaluate the distinguishability of species-specific sound textures.
- Optimize auditory frequency and repetition parameters.
- Improve audio scheduling and playback responsiveness.
- Introduce customizable sound settings.
- Improve screen reader and keyboard accessibility.
- Investigate spatial audio techniques.
- Implement dedicated auditory outlier feedback.
- Support additional datasets and configurable scatterplot axes.
- Conduct usability studies with blind and visually impaired participants.
- Evaluate cognitive workload, data interpretation accuracy, and user satisfaction.

## Project Status

Working experimental research prototype with native Android sound synthesis, interactive sliding brush exploration, species-specific audio textures, and density-based sonification.

The project remains under active development and requires further technical testing and accessibility evaluation.

## Acknowledgements

This project uses the Palmer Penguins dataset and explores concepts from accessible data visualization, sonification, assistive technologies, and human-computer interaction.

Dataset reference: https://allisonhorst.github.io/palmerpenguins/
