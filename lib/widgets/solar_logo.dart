import 'package:flutter/material.dart';

class SolarLogo extends StatelessWidget {
  final double size;

  const SolarLogo({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(0.0, 0.0),
          radius: 0.55,
          colors: [
            Color(0xFF0F172A),
            Color(0xFF0F172A),
            Color(0xFFFF8C00),
            Color(0xFFFFB347),
          ],
          stops: [0.0, 0.55, 0.75, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF8C00).withOpacity(0.5),
            blurRadius: size * 0.4,
            spreadRadius: size * 0.05,
          ),
        ],
      ),
    );
  }
}
