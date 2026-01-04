import 'package:flutter/material.dart';

void showFallingHeart(
  BuildContext context,
  Offset position, {
  bool isReverse = false,
}) {
  OverlayEntry? entry;
  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: FallingHeartOverlay(
              startPosition: position,
              isReverse: isReverse,
              onComplete: () {
                entry?.remove();
              },
            ),
          ),
        ),
      ],
    ),
  );
  Overlay.of(context).insert(entry);
}

class FallingHeartOverlay extends StatefulWidget {
  final Offset startPosition;
  final bool isReverse;
  final VoidCallback onComplete;

  const FallingHeartOverlay({
    super.key,
    required this.startPosition,
    required this.onComplete,
    this.isReverse = false,
  });

  @override
  State<FallingHeartOverlay> createState() => _FallingHeartOverlayState();
}

class _FallingHeartOverlayState extends State<FallingHeartOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screenHeight = MediaQuery.of(context).size.height;

    if (widget.isReverse) {
      // Reverse: Fly UP from bottom to the button
      _positionAnimation =
          Tween<double>(
            begin: screenHeight + 50, // Start below screen
            end: widget.startPosition.dy, // End at button
          ).animate(
            CurvedAnimation(
              parent: _controller,
              curve: Curves.easeOutQuad, // Decelerate as it reaches top
            ),
          );
    } else {
      // Normal: Fall DOWN (Gravity)
      _positionAnimation = Tween<double>(
        begin: widget.startPosition.dy,
        end: screenHeight + 100,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInQuad));
    }

    _rotationAnimation = Tween<double>(
      begin: 0,
      end: widget.isReverse ? -0.5 : 0.5,
    ).animate(_controller);

    // Pop effect
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.2), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 70),
    ]).animate(_controller);

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.8, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              left: widget.startPosition.dx - 14,
              top: _positionAnimation.value,
              child: Opacity(
                opacity: _opacityAnimation.value,
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Transform.rotate(
                    angle: _rotationAnimation.value,
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: const Icon(Icons.favorite_rounded, color: Colors.pink, size: 28),
    );
  }
}
