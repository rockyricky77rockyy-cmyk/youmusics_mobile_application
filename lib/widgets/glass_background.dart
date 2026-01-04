import 'dart:ui';
import 'package:flutter/material.dart';

class GlassBackground extends StatelessWidget {
  final String? imageUrl;
  final Widget child;

  const GlassBackground({
    super.key,
    required this.imageUrl,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Background Image
        if (imageUrl != null && imageUrl!.isNotEmpty)
          Positioned.fill(
            child: Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: const Color(0xFF241C10));
              },
            ),
          )
        else
          Container(color: const Color(0xFF241C10)),

        // 2. Blur Effect (Glassmorphism)
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
            child: Container(
              color: const Color(
                0xFF241C10,
              ).withOpacity(0.7), // Dark overlay for readability
            ),
          ),
        ),

        // 3. Child Content
        SafeArea(child: child),
      ],
    );
  }
}
