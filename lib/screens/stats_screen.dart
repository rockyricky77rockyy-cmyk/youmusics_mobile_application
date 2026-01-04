import 'package:flutter/material.dart';
import 'package:youmusics/screens/equalizer_screen.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The user requested: "the equalizer_screen should also appear to the stat screen"
    // So we basically embed the EqualizerScreen here.
    return const EqualizerScreen(isEmbedded: true);
  }
}
