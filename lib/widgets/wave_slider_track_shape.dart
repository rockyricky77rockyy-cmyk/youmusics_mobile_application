import 'package:flutter/material.dart';
import 'dart:math' as math;

class WaveSliderTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  final LinearGradient gradient;
  final bool darkenInactive;
  final double waveHeight;
  final double frequency;

  const WaveSliderTrackShape({
    this.gradient = const LinearGradient(colors: [Colors.blue, Colors.purple]),
    this.darkenInactive = true,
    this.waveHeight = 12.0, // Height of the wave peaks
    this.frequency = 0.10, // Reduced frequency for fewer curves
  });

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    assert(sliderTheme.disabledActiveTrackColor != null);
    assert(sliderTheme.disabledInactiveTrackColor != null);
    assert(sliderTheme.activeTrackColor != null);
    assert(sliderTheme.inactiveTrackColor != null);
    assert(sliderTheme.thumbShape != null);
    assert(sliderTheme.trackHeight != null);

    final Rect trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    // Create the paints
    final Paint activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth =
          6.0 // Thicker active line
      ..shader = gradient.createShader(trackRect);

    final Paint inactivePaint = Paint()
      ..color = sliderTheme.inactiveTrackColor!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0; // Thicker inactive line

    // Build the wave path
    final Path wavePath = Path();
    final double width = trackRect.width;
    final double height = trackRect.height;
    final double midY = trackRect.top + height / 2;

    wavePath.moveTo(trackRect.left, midY);

    // OPTIMIZATION: Step by 2 pixels instead of 1 to halve the calculations
    // The visual difference is negligible for a slider track.
    for (double x = 0; x <= width; x += 2) {
      // Sine wave formula: y = A * sin(B * x) + C
      // Adjusting frequency based on width to get consistent look
      final double normalizedX = x / width;
      // Vary amplitude slightly for a more "organic" sound wave look
      final double currentAmp =
          waveHeight * (0.8 + 0.2 * math.sin(normalizedX * math.pi * 4));

      final double y = midY + currentAmp * math.sin(x * frequency);
      wavePath.lineTo(trackRect.left + x, y);
    }

    // Split path at thumb position
    // Note: PathMetrics could be used for precise splitting but creates overhead.
    // For visual simplicity, we'll redraw or rect clip.
    // Rect clipping is faster and easier for simple separation.

    context.canvas.save();
    // Clip to the LEFT of the thumb (Active)
    context.canvas.clipRect(
      Rect.fromLTRB(
        trackRect.left - waveHeight, // Extra padding for wave peaks
        trackRect.top - waveHeight,
        thumbCenter.dx,
        trackRect.bottom + waveHeight,
      ),
    );
    context.canvas.drawPath(wavePath, activePaint);
    context.canvas.restore();

    context.canvas.save();
    // Clip to the RIGHT of the thumb (Inactive)
    context.canvas.clipRect(
      Rect.fromLTRB(
        thumbCenter.dx,
        trackRect.top - waveHeight,
        trackRect.right + waveHeight,
        trackRect.bottom + waveHeight,
      ),
    );
    context.canvas.drawPath(wavePath, inactivePaint);
    context.canvas.restore();
  }
}
