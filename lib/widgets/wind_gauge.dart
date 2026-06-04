import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/wind_level.dart';

/// 風速を半円ゲージで表示するウィジェット。
class WindGauge extends StatelessWidget {
  const WindGauge({
    super.key,
    required this.windSpeed,
    required this.level,
  });

  final double windSpeed;
  final WindLevel level;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.6,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: windSpeed),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, animatedSpeed, _) {
          return CustomPaint(
            painter: _GaugePainter(speed: animatedSpeed, color: level.color),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 24),
                  Text(
                    animatedSpeed.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w800,
                      color: level.color,
                      height: 1.0,
                    ),
                  ),
                  const Text(
                    'm/s',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.speed, required this.color});

  final double speed;
  final Color color;

  static const double _startAngle = math.pi * 0.85;
  static const double _sweepAngle = math.pi * 1.3;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.82);
    final radius = math.min(size.width, size.height * 1.2) / 2 - 16;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, _startAngle, _sweepAngle, false, bgPaint);

    final fraction = (speed / WindLevel.maxSpeed).clamp(0.0, 1.0);
    final valuePaint = Paint()
      ..shader = SweepGradient(
        startAngle: _startAngle,
        endAngle: _startAngle + _sweepAngle,
        colors: [color.withValues(alpha: 0.4), color],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, _startAngle, _sweepAngle * fraction, false, valuePaint);

    // 段階の境目に目盛りを打つ。
    final tickPaint = Paint()
      ..color = Colors.white38
      ..strokeWidth = 2;
    for (final lvl in WindLevel.values) {
      final f = (lvl.minSpeed / WindLevel.maxSpeed).clamp(0.0, 1.0);
      final angle = _startAngle + _sweepAngle * f;
      final outer = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius + 8);
      final inner = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius - 8);
      canvas.drawLine(inner, outer, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.speed != speed || oldDelegate.color != color;
}
