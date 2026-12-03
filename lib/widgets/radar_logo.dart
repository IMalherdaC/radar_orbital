import 'package:flutter/material.dart';

import '../main.dart';

/// Logo do app: um "radar" circular com brilho ciano.
class RadarLogo extends StatelessWidget {
  const RadarLogo({super.key, this.size = 88});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFF1C2A55), SpaceColors.night],
        ),
        border: Border.all(color: SpaceColors.cyan, width: 2),
        boxShadow: [
          BoxShadow(
            color: SpaceColors.cyan.withValues(alpha: 0.45),
            blurRadius: size * 0.35,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(Icons.radar, size: size * 0.62, color: SpaceColors.cyan),
    );
  }
}
