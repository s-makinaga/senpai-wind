import 'package:flutter/material.dart';

/// 風速(m/s)に応じた「先輩風」の強さの段階。
///
/// 風速の閾値はおおむね気象庁の風の強さの目安を参考にしつつ、
/// 先輩風アプリ向けにデフォルメしている。
enum WindLevel {
  /// 無風: 先輩風なし。
  calm(
    label: '無風',
    description: '穏やかです。先輩風は吹いていません。',
    minSpeed: 0.0,
    color: Color(0xFF4FC3F7),
    emoji: '😌',
  ),

  /// 微風（そよ風）: 軽い先輩風。
  breeze(
    label: '微風',
    description: 'そよ風程度の先輩風。まだ可愛いものです。',
    minSpeed: 3.0,
    color: Color(0xFF4DD0E1),
    emoji: '🍃',
  ),

  /// 強風: それなりの先輩風。
  strong(
    label: '強風',
    description: 'なかなかの先輩風。後輩は少し身構えています。',
    minSpeed: 10.0,
    color: Color(0xFFFFB74D),
    emoji: '🌬️',
  ),

  /// 暴風: かなり強い先輩風。
  storm(
    label: '暴風',
    description: '暴風レベルの先輩風！周囲が吹き飛ばされそうです。',
    minSpeed: 20.0,
    color: Color(0xFFFF7043),
    emoji: '🌪️',
  ),

  /// 超暴風（台風級）: 災害級の先輩風。
  typhoon(
    label: '超暴風',
    description: '台風級の先輩風！もはや天災です。避難してください。',
    minSpeed: 32.0,
    color: Color(0xFFE53935),
    emoji: '⛈️',
  );

  const WindLevel({
    required this.label,
    required this.description,
    required this.minSpeed,
    required this.color,
    required this.emoji,
  });

  /// この段階の表示名（例: 微風）。
  final String label;

  /// 補足説明。
  final String description;

  /// この段階に入る最小風速(m/s)。
  final double minSpeed;

  /// 段階を象徴する色。
  final Color color;

  /// 段階を象徴する絵文字。
  final String emoji;

  /// 与えられた風速(m/s)から該当する段階を求める。
  static WindLevel fromSpeed(double speed) {
    WindLevel result = WindLevel.calm;
    for (final level in WindLevel.values) {
      if (speed >= level.minSpeed) {
        result = level;
      }
    }
    return result;
  }

  /// 風速の上限の目安（UIのゲージ最大値）。
  static const double maxSpeed = 45.0;
}
