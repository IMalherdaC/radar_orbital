import 'dart:math';

import 'package:flutter/material.dart';

import '../main.dart';

/// Fundo de "céu estrelado" usado nas telas principais.
///
/// - Degradê azul-noite -> roxo profundo (lembra uma nebulosa);
/// - ~140 estrelas em posições fixas (semente aleatória constante);
/// - Cintilação suave: cada estrela tem sua própria fase de brilho.
/// O desenho fica num RepaintBoundary, então só ele é redesenhado a cada
/// quadro da animação — o conteúdo da tela por cima não é afetado.
class StarfieldBackground extends StatefulWidget {
  const StarfieldBackground({
    super.key,
    required this.child,
    this.animate = true,
  });

  final Widget child;
  final bool animate;

  @override
  State<StarfieldBackground> createState() => _StarfieldBackgroundState();
}

class _StarfieldBackgroundState extends State<StarfieldBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _StarPainter(_controller))),
        widget.child,
      ],
    );
  }
}

class _Star {
  _Star(this.x, this.y, this.radius, this.phase, this.tint);
  final double x; // 0..1 (proporção da largura)
  final double y; // 0..1 (proporção da altura)
  final double radius;
  final double phase;
  final Color tint;
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  // Semente fixa: as estrelas ficam sempre no mesmo lugar.
  static final List<_Star> _stars = () {
    final rnd = Random(42);
    const tints = [Colors.white, Color(0xFFBFEFFF), Color(0xFFFFE9B0)];
    return List.generate(140, (_) {
      return _Star(
        rnd.nextDouble(),
        rnd.nextDouble(),
        rnd.nextDouble() * 1.3 + 0.3,
        rnd.nextDouble() * 2 * pi,
        tints[rnd.nextInt(tints.length)],
      );
    });
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1) Céu: degradê vertical.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [SpaceColors.night, Color(0xFF111A3A), Color(0xFF1A1240)],
          stops: [0.0, 0.6, 1.0],
        ).createShader(rect),
    );

    // 2) Brilho de "nebulosa" no canto.
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.12),
      size.width * 0.6,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                SpaceColors.cyan.withValues(alpha: 0.10),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.85, size.height * 0.12),
                radius: size.width * 0.6,
              ),
            ),
    );

    // 3) Estrelas cintilando.
    final t = animation.value * 2 * pi;
    final paint = Paint();
    for (final s in _stars) {
      final brilho = 0.35 + 0.65 * (0.5 + 0.5 * sin(t + s.phase));
      paint.color = s.tint.withValues(alpha: brilho * 0.9);
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height),
        s.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter oldDelegate) => false;
}
