import 'dart:async';
import 'package:flutter/material.dart';
import 'package:youmusics/screens/main_screen.dart';
import 'package:youmusics/theme/app_theme.dart';
import 'package:youmusics/widgets/fluid_headphone_loader.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // Fade in for text
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );

    // Slide up for text
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.5, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();

    // Navigate after 3 seconds
    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mustardBackground,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Option A: Fluid Identity (Scaled Up)
            Transform.scale(
              scale: 3.0, // Increased size as requested
              child: const FluidHeadphoneLoader(),
            ),

            // Spacing to account for the scaled loader taking more visual space
            const SizedBox(height: 80),

            // Option C: Typography Focus
            FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // "You" part
                    Text(
                      "You",
                      style: Theme.of(context).textTheme.displayMedium
                          ?.copyWith(
                            color: AppColors.darkBrown,
                            fontSize: 48,
                            fontWeight: FontWeight.w300, // Light
                            letterSpacing: -1.0,
                          ),
                    ),
                    // "Musics" part
                    Text(
                      "Musics",
                      style: Theme.of(context).textTheme.displayMedium
                          ?.copyWith(
                            color: AppColors.darkBrown,
                            fontSize: 48,
                            fontWeight: FontWeight.w900, // Bold
                            letterSpacing: -1.0,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
