import 'dart:math' as math;
import 'package:flutter/material.dart';

// App Palette
const kColorDarkBrown = Color(0xFF241C10);
const kColorCard = Color(0xFFD69E26);

class FluidHeadphoneLoader extends StatefulWidget {
  const FluidHeadphoneLoader({super.key});

  @override
  State<FluidHeadphoneLoader> createState() => _FluidHeadphoneLoaderState();
}

class _FluidHeadphoneLoaderState extends State<FluidHeadphoneLoader>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  int _currentIndex = 0;

  // Removed Icons.mic as requested
  final List<IconData> _icons = [
    Icons.headphones,
    Icons.album,
    Icons.music_note,
  ];

  @override
  void initState() {
    super.initState();
    // Faster wave animation (was 4s, now 2s)
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _startIconCycle();
  }

  void _startIconCycle() async {
    while (mounted) {
      // Faster cycle (was 1200ms, now 500ms for snappy feel)
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        setState(() {
          _currentIndex = (_currentIndex + 1) % _icons.length;
        });
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        // Decreased size (was 140, now 100) -> Now 60
        width: 60,
        height: 60,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Liquid Wave Background
            CustomPaint(
              size: const Size(60, 60),
              painter: _LiquidWavePainter(animation: _waveController),
            ),

            // Floating Icons Sequence
            AnimatedSwitcher(
              // Faster transition (was 600ms, now 300ms)
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (Widget child, Animation<double> animation) {
                final offsetAnimation = Tween<Offset>(
                  begin: const Offset(0.0, 0.5),
                  end: Offset.zero,
                ).animate(animation);

                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: offsetAnimation,
                    child: child,
                  ),
                );
              },
              child: Icon(
                _icons[_currentIndex],
                key: ValueKey<int>(_currentIndex),
                // Decreased icon size (was 48, now 36) -> Now 24
                size: 24,
                color: kColorDarkBrown,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  final Animation<double> animation;

  _LiquidWavePainter({required this.animation}) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // OPTIMIZATION: Reuse Paint objects
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final Paint blobPaint = Paint()
      ..color = kColorDarkBrown.withOpacity(0.05)
      ..style = PaintingStyle.fill;

    // Draw "Neon" like rings
    for (int i = 0; i < 3; i++) {
      final t = (animation.value + (i * 0.33)) % 1.0;
      final radius = (w * 0.3) + (t * (w * 0.2));
      final opacity = (1.0 - t).clamp(0.0, 1.0);

      paint.color = kColorDarkBrown.withOpacity(opacity * 0.6);
      paint.strokeWidth = 2 + (t * 4);

      // Draw distorted circles (waves)
      final path = Path();
      // ... (rest of path logic is fine)
      final points = 8;
      final angleStep = (2 * math.pi) / points;

      for (double a = 0; a <= 2 * math.pi; a += angleStep) {
        final waveOffset =
            math.sin(a * 3 + (animation.value * 2 * math.pi)) * 5;
        final r = radius + waveOffset;
        final x = center.dx + r * math.cos(a + (animation.value * math.pi));
        final y = center.dy + r * math.sin(a + (animation.value * math.pi));

        if (a == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();

      canvas.drawCircle(center, radius, paint..style = PaintingStyle.stroke);

      // Reuse blobPaint
      canvas.drawCircle(center, radius * 0.8, blobPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) {
    return true;
  }
}
