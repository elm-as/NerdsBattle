import 'package:flutter/material.dart';

/// Matière scolaire du système éducatif.
class Subject {
  const Subject({
    required this.id,
    required this.name,
    required this.shortName,
    required this.flatColor,
    required this.icon,
    this.seriesAvailability,
  });

  final String id;
  final String name;
  final String shortName;
  final Color flatColor;
  final IconData icon;
  final List<String>? seriesAvailability;

  bool isAvailableForSeries(String? series) {
    if (seriesAvailability == null) return true;
    if (series == null) return true;
    return seriesAvailability!.contains(series);
  }
}
