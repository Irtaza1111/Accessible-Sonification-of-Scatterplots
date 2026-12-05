import 'package:csv/csv.dart';
import 'package:flutter/services.dart';

import '../models/penguin_point.dart';

class DataLoader {
  static Future<List<PenguinPoint>> loadPenguins() async {
    final raw = await rootBundle.loadString('assets/penguins.csv');
    final rows = const CsvToListConverter(eol: '\n').convert(raw);

    if (rows.isEmpty) {
      throw const FormatException('The CSV file is empty.');
    }

    final header =
        rows.first.map((value) => value.toString().trim()).toList();

    final speciesIndex = header.indexOf('species');
    final islandIndex = header.indexOf('island');
    final billLengthIndex = header.indexOf('bill_length_mm');
    final billDepthIndex = header.indexOf('bill_depth_mm');
    final flipperIndex = header.indexOf('flipper_length_mm');
    final massIndex = header.indexOf('body_mass_g');
    final sexIndex = header.indexOf('sex');
    final yearIndex = header.indexOf('year');

    final indexes = [
      speciesIndex,
      islandIndex,
      billLengthIndex,
      billDepthIndex,
      flipperIndex,
      massIndex,
      sexIndex,
      yearIndex,
    ];

    if (indexes.any((index) => index < 0)) {
      throw const FormatException('Required CSV columns are missing.');
    }

    final maxRequiredIndex = indexes.reduce((a, b) => a > b ? a : b);
    final points = <PenguinPoint>[];

    for (int rowIndex = 1; rowIndex < rows.length; rowIndex++) {
      final row = rows[rowIndex];

      if (row.length <= maxRequiredIndex) {
        continue;
      }

      final billLength =
          double.tryParse(row[billLengthIndex].toString());
      final billDepth =
          double.tryParse(row[billDepthIndex].toString());
      final flipperLength =
          double.tryParse(row[flipperIndex].toString());
      final bodyMass =
          double.tryParse(row[massIndex].toString());

      if (billLength == null ||
          billDepth == null ||
          flipperLength == null ||
          bodyMass == null) {
        continue;
      }

      points.add(
        PenguinPoint(
          species: _textValue(
            row[speciesIndex],
            fallback: 'Unknown species',
          ),
          island: _textValue(
            row[islandIndex],
            fallback: 'Not recorded',
          ),
          billLength: billLength,
          billDepth: billDepth,
          flipperLength: flipperLength,
          bodyMass: bodyMass,
          sex: _textValue(
            row[sexIndex],
            fallback: 'Not recorded',
          ),
          year: _textValue(
            row[yearIndex],
            fallback: 'Not recorded',
          ),
        ),
      );
    }

    return points;
  }

  static String _textValue(
    Object? value, {
    required String fallback,
  }) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}
