import 'package:flutter/foundation.dart';

@immutable
class EqualizerState {
  final bool isEnabled;
  final List<int> bandLevels;
  final double minDb;
  final double maxDb;
  final List<int> centerFrequencies;

  // New 5-Knob Pro Mastering Controls
  final double deep; // Band 0
  final double punch; // Band 1
  final double body; // Band 2
  final double clarity; // Band 3
  final double sparkle; // Band 4

  const EqualizerState({
    required this.isEnabled,
    required this.bandLevels,
    required this.minDb,
    required this.maxDb,
    required this.centerFrequencies,
    required this.deep,
    required this.punch,
    required this.body,
    required this.clarity,
    required this.sparkle,
  });

  factory EqualizerState.initial() {
    return const EqualizerState(
      isEnabled: false,
      bandLevels: [0, 0, 0, 0, 0],
      minDb: -1500,
      maxDb: 1500,
      centerFrequencies: [],
      deep: 0.0,
      punch: 0.0,
      body: 0.0,
      clarity: 0.0,
      sparkle: 0.0,
    );
  }

  EqualizerState copyWith({
    bool? isEnabled,
    List<int>? bandLevels,
    double? minDb,
    double? maxDb,
    List<int>? centerFrequencies,
    double? deep,
    double? punch,
    double? body,
    double? clarity,
    double? sparkle,
  }) {
    return EqualizerState(
      isEnabled: isEnabled ?? this.isEnabled,
      bandLevels: bandLevels ?? this.bandLevels,
      minDb: minDb ?? this.minDb,
      maxDb: maxDb ?? this.maxDb,
      centerFrequencies: centerFrequencies ?? this.centerFrequencies,
      deep: deep ?? this.deep,
      punch: punch ?? this.punch,
      body: body ?? this.body,
      clarity: clarity ?? this.clarity,
      sparkle: sparkle ?? this.sparkle,
    );
  }
}
