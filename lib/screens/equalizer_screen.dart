import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/models/equalizer_state.dart';

import 'package:youmusics/services/equalizer_provider.dart';
import 'package:youmusics/theme/app_theme.dart';

class EqualizerScreen extends ConsumerWidget {
  final bool isEmbedded;

  const EqualizerScreen({super.key, this.isEmbedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final EqualizerState equalizerState = ref.watch(equalizerProvider);
    final equalizerController = ref.read(equalizerProvider.notifier);
    final bool isEnabled = equalizerState.isEnabled;

    // Use AppTheme colors
    final backgroundColor = AppColors.mustardBackground;
    final contentColor = AppColors.darkBrown;
    final cardColor =
        AppColors.mustardCard; // Slightly different shade for containers

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: isEmbedded
          ? null
          : AppBar(
              title: const Text('Audio Settings'),
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: IconThemeData(color: contentColor),
              titleTextStyle: Theme.of(context).textTheme.displayMedium,
            ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isEmbedded) ...[
                Text(
                  'Audio Settings',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 24),
              ],

              // STREAMING QUALITY SECTION
              Text(
                'STREAMING QUALITY',
                style: TextStyle(
                  color: contentColor.withOpacity(0.6),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                decoration: BoxDecoration(
                  color: cardColor.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildQualityOption('128k', false, contentColor),
                    _buildQualityOption('320k', false, contentColor),
                    _buildQualityOption(
                      'FLAC',
                      true,
                      contentColor,
                    ), // Defaulting FLAC as selected for UI match
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // EQUALIZER HEADER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'EQUALIZER',
                    style: TextStyle(
                      color: contentColor.withOpacity(0.6),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      fontSize: 12,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        'On',
                        style: TextStyle(
                          color: contentColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch(
                        value: isEnabled,
                        onChanged: (value) =>
                            equalizerController.toggleBypass(value),
                        activeColor: Colors.white,
                        activeTrackColor: contentColor,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: contentColor.withOpacity(0.3),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // LOADING / EMPTY STATE
              if (equalizerState.centerFrequencies.isEmpty)
                Container(
                  height: 200,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cardColor.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    'Play music to enable',
                    style: TextStyle(color: contentColor.withOpacity(0.6)),
                  ),
                )
              else
                // EQUALIZER SLIDERS CONTAINER
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: cardColor.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildVerticalSlider(
                        label: 'DEEP',
                        subLabel: '60Hz', // Mock freq for display match
                        value: equalizerState.deep,
                        onChanged: isEnabled
                            ? (val) => equalizerController.setDeep(val)
                            : null,
                        activeColor: contentColor,
                      ),
                      _buildVerticalSlider(
                        label: 'PUNCH',
                        subLabel: '230',
                        value: equalizerState.punch,
                        onChanged: isEnabled
                            ? (val) => equalizerController.setPunch(val)
                            : null,
                        activeColor: contentColor,
                      ),
                      _buildVerticalSlider(
                        label: 'BODY',
                        subLabel: '910',
                        value: equalizerState.body,
                        onChanged: isEnabled
                            ? (val) => equalizerController.setBody(val)
                            : null,
                        activeColor: contentColor,
                      ),
                      _buildVerticalSlider(
                        label: 'VOCAL', // Shortened for space
                        subLabel: '4k',
                        value: equalizerState.clarity,
                        onChanged: isEnabled
                            ? (val) => equalizerController.setClarity(val)
                            : null,
                        activeColor: contentColor,
                      ),
                      _buildVerticalSlider(
                        label: 'AIR',
                        subLabel: '14k',
                        value: equalizerState.sparkle,
                        onChanged: isEnabled
                            ? (val) => equalizerController.setSparkle(val)
                            : null,
                        activeColor: contentColor,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQualityOption(
    String label,
    bool isSelected,
    Color contentColor,
  ) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? contentColor : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? AppColors.mustardBackground
                : contentColor.withOpacity(0.7),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalSlider({
    required String label,
    required String subLabel,
    required double value,
    required ValueChanged<double>? onChanged,
    required Color activeColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Slider
        SizedBox(
          height: 180, // Height of the slider track
          child: RotatedBox(
            quarterTurns: 3, // -90 degrees, makes it vertical bottom-to-top
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 10,
                  elevation: 4,
                ),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                activeTrackColor: activeColor,
                inactiveTrackColor: activeColor.withOpacity(0.2),
                thumbColor: Colors.white,
                overlayColor: activeColor.withOpacity(0.1),
              ),
              child: Slider(
                value: value.clamp(-1.0, 1.0),
                min: -1.0,
                max: 1.0,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Label
        // Text(
        //   label,
        //   style: TextStyle(
        //     color: activeColor,
        //     fontWeight: FontWeight.bold,
        //     fontSize: 10,
        //   ),
        // ),
        // const SizedBox(height: 4),
        Text(
          subLabel,
          style: TextStyle(
            color: activeColor.withOpacity(0.7),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
