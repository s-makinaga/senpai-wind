import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// 風速に応じて強さが変わる風のアニメーション。
///
/// 風速(m/s)が上がるほど、流れる線（風）の本数・速度・傾きが増し、
/// 葉っぱのパーティクルも激しく舞う。
class WindAnimation extends StatefulWidget {
  const WindAnimation({
    super.key,
    required this.windSpeed,
    required this.color,
  });

  /// 風速(m/s)。
  final double windSpeed;

  /// 風の色（段階に対応）。
  final Color color;

  @override
  State<WindAnimation> createState() => _WindAnimationState();
}

class _WindAnimationState extends State<WindAnimation>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_Streak> _streaks = [];
  final List<_Leaf> _leaves = [];
  final math.Random _random = math.Random();
  Duration _lastElapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 80; i++) {
      _streaks.add(_Streak.random(_random));
    }
    for (var i = 0; i < 18; i++) {
      _leaves.add(_Leaf.random(_random));
    }
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    var dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    // 初回や巻き戻り時の異常値をガード。
    if (dt <= 0 || dt > 0.1) dt = 1 / 60;

    final ms = elapsed.inMilliseconds.toDouble();
    // 風速を 0〜1 の強度に正規化（45 m/s で最大）。
    final intensity = (widget.windSpeed / 45.0).clamp(0.0, 1.0);
    // 画面幅に対する 1 秒あたりの移動量（正規化座標）。
    final streakSpeed = 0.15 + intensity * 1.6;
    final leafSpeed = 0.08 + intensity * 0.9;
    // 突風感を出す揺らぎ。
    final gust = 1.0 + 0.3 * math.sin(ms / 220.0) * intensity;

    for (final s in _streaks) {
      s.x += streakSpeed * gust * s.speedFactor * dt;
      if (s.x > 1.2) {
        s.reset(_random);
        s.x = -0.2 - _random.nextDouble() * 0.2;
      }
    }
    for (final l in _leaves) {
      l.x += leafSpeed * gust * l.speedFactor * dt;
      l.y += math.sin(ms / 300.0 + l.phase) * 0.08 * (0.3 + intensity) * dt;
      l.angle += dt * (1 + intensity * 6) * l.spin;
      if (l.x > 1.15) {
        l.reset(_random);
        l.x = -0.15;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final intensity = (widget.windSpeed / 45.0).clamp(0.0, 1.0);
    return CustomPaint(
      painter: _WindPainter(
        streaks: _streaks,
        leaves: _leaves,
        color: widget.color,
        intensity: intensity,
      ),
      size: Size.infinite,
    );
  }
}

class _Streak {
  _Streak(this.x, this.y, this.length, this.thickness, this.speedFactor,
      this.opacity);

  double x; // 0..1 の正規化座標
  double y;
  double length;
  double thickness;
  double speedFactor;
  double opacity;

  factory _Streak.random(math.Random r) {
    final s = _Streak(0, 0, 0, 0, 0, 0);
    s.reset(r);
    s.x = r.nextDouble();
    return s;
  }

  void reset(math.Random r) {
    y = r.nextDouble();
    length = 0.04 + r.nextDouble() * 0.18;
    thickness = 0.6 + r.nextDouble() * 2.2;
    speedFactor = 0.5 + r.nextDouble() * 1.2;
    opacity = 0.15 + r.nextDouble() * 0.5;
  }
}

class _Leaf {
  _Leaf(this.x, this.y, this.size, this.speedFactor, this.angle, this.spin,
      this.phase);

  double x;
  double y;
  double size;
  double speedFactor;
  double angle;
  double spin;
  double phase;

  factory _Leaf.random(math.Random r) {
    final l = _Leaf(0, 0, 0, 0, 0, 0, 0);
    l.reset(r);
    l.x = r.nextDouble();
    return l;
  }

  void reset(math.Random r) {
    y = r.nextDouble();
    size = 6 + r.nextDouble() * 12;
    speedFactor = 0.6 + r.nextDouble() * 1.0;
    angle = r.nextDouble() * math.pi * 2;
    spin = (r.nextBool() ? 1 : -1) * (0.5 + r.nextDouble());
    phase = r.nextDouble() * math.pi * 2;
  }
}

class _WindPainter extends CustomPainter {
  _WindPainter({
    required this.streaks,
    required this.leaves,
    required this.color,
    required this.intensity,
  });

  final List<_Streak> streaks;
  final List<_Leaf> leaves;
  final Color color;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    // 強度が上がるほど線が斜めに流れる（吹き上げ感）。
    final slope = -0.04 - intensity * 0.12;

    final streakPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // 強度に応じて表示する線の本数を増やす。
    final visibleCount = (streaks.length * (0.25 + 0.75 * intensity)).round();

    for (var i = 0; i < visibleCount; i++) {
      final s = streaks[i];
      final x = s.x * size.width;
      final y = s.y * size.height;
      final endX = x + s.length * size.width;
      final endY = y + s.length * size.width * slope;
      streakPaint
        ..color = color.withValues(alpha: s.opacity * (0.4 + 0.6 * intensity))
        ..strokeWidth = s.thickness * (0.6 + intensity);
      canvas.drawLine(Offset(x, y), Offset(endX, endY), streakPaint);
    }

    // 葉っぱ（強風以上で目立つ）。
    if (intensity > 0.15) {
      final leafPaint = Paint()..color = const Color(0xFF7CB342);
      final visibleLeaves =
          (leaves.length * ((intensity - 0.15) / 0.85)).clamp(0, leaves.length)
              .round();
      for (var i = 0; i < visibleLeaves; i++) {
        final l = leaves[i];
        canvas.save();
        canvas.translate(l.x * size.width, l.y * size.height);
        canvas.rotate(l.angle);
        _drawLeaf(canvas, l.size, leafPaint);
        canvas.restore();
      }
    }
  }

  void _drawLeaf(Canvas canvas, double leafSize, Paint paint) {
    final path = Path()
      ..moveTo(0, -leafSize / 2)
      ..quadraticBezierTo(leafSize / 2, 0, 0, leafSize / 2)
      ..quadraticBezierTo(-leafSize / 2, 0, 0, -leafSize / 2)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WindPainter oldDelegate) => true;
}
