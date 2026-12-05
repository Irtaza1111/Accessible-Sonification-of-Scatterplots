import 'package:flutter/material.dart';

import '../models/sliding_window_size.dart';

class ControlPanel extends StatelessWidget {
  final List<String> species;
  final String selectedSpecies;
  final SlidingWindowSize selectedWindowSize;
  final bool running;

  final ValueChanged<String> onSpeciesChanged;

  final ValueChanged<SlidingWindowSize>
      onWindowSizeChanged;

  final VoidCallback onToggleSonification;

  const ControlPanel({
    super.key,
    required this.species,
    required this.selectedSpecies,
    required this.selectedWindowSize,
    required this.running,
    required this.onSpeciesChanged,
    required this.onWindowSizeChanged,
    required this.onToggleSonification,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 170,
          child: DropdownButtonFormField<String>(
            value: selectedSpecies,
            decoration: const InputDecoration(
              labelText: 'Species',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: species
                .map(
                  (speciesName) =>
                      DropdownMenuItem<String>(
                    value: speciesName,
                    child: Text(speciesName),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                onSpeciesChanged(value);
              }
            },
          ),
        ),
        SizedBox(
          width: 170,
          child:
              DropdownButtonFormField<SlidingWindowSize>(
            value: selectedWindowSize,
            decoration: const InputDecoration(
              labelText: 'Window size',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: SlidingWindowSize.values
                .map(
                  (windowSize) =>
                      DropdownMenuItem<
                          SlidingWindowSize>(
                    value: windowSize,
                    child: Text(
                      windowSize.label,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                onWindowSizeChanged(value);
              }
            },
          ),
        ),
        FilledButton.icon(
          onPressed: onToggleSonification,
          icon: Icon(
            running
                ? Icons.stop_circle_outlined
                : Icons.volume_up_outlined,
          ),
          label: Text(
            running
                ? 'Stop sonification'
                : 'Start sonification',
          ),
        ),
      ],
    );
  }
}