import 'package:flutter/material.dart';
import '../core/theme/solar_theme.dart';

class GlowingOrb extends StatefulWidget {
  final VoidCallback onTap;
  final IconData icon;
  final Color? color;

  const GlowingOrb({
    super.key,
    required this.onTap,
    this.icon = Icons.search,
    this.color,
  });

  @override
  State<GlowingOrb> createState() => _GlowingOrbState();
}

class _GlowingOrbState extends State<GlowingOrb>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.0, end: 12.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.color ?? SolarTheme.primaryColor;
    final secondaryColor = widget.color != null 
        ? widget.color!.withOpacity(0.7) 
        : SolarTheme.secondaryColor;

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: baseColor.withOpacity(0.4),
                  blurRadius: 15 + _pulseAnimation.value,
                  spreadRadius: 2 + _pulseAnimation.value * 0.3,
                ),
                BoxShadow(
                  color: secondaryColor.withOpacity(0.3),
                  blurRadius: 25 + _pulseAnimation.value * 1.5,
                  spreadRadius: _pulseAnimation.value * 0.1,
                ),
              ],
              gradient: LinearGradient(
                colors: [
                  baseColor,
                  baseColor.withOpacity(0.8),
                  secondaryColor,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(
              widget.icon,
              color: Colors.white,
              size: 22,
            ),
          );
        },
      ),
    );
  }
}
