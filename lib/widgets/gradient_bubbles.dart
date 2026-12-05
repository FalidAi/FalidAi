import 'package:flutter/material.dart';

/// Декоративные размытые «градиентные пузыри» на фоне.
/// Дают премиальный неоновый вид (фиолетовый + циан).
class GradientBubbles extends StatelessWidget {
  const GradientBubbles({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: const [
          Positioned(
            top: -90,
            right: -70,
            child: _Blob(
              size: 260,
              color: Color(0xFF9D4EDD),
              opacity: 0.30,
            ),
          ),
          Positioned(
            bottom: -110,
            left: -80,
            child: _Blob(
              size: 300,
              color: Color(0xFF7C4DFF),
              opacity: 0.22,
            ),
          ),
          Positioned(
            top: 220,
            left: -60,
            child: _Blob(
              size: 180,
              color: Color(0xFFC77DFF),
              opacity: 0.12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;

  const _Blob({
    required this.size,
    required this.color,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(opacity), Colors.transparent],
        ),
      ),
    );
  }
}
