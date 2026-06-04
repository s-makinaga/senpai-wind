import 'package:flutter_test/flutter_test.dart';
import 'package:senpai_wind/models/wind_level.dart';
import 'package:senpai_wind/services/senpai_detector.dart';

void main() {
  final detector = SenpaiDetector();

  group('SenpaiDetector', () {
    test('先輩風がない発言は風速0・無風', () {
      final result = detector.analyze('今日はいい天気ですね');
      expect(result.windSpeed, 0);
      expect(result.hasSenpaiWind, isFalse);
      expect(WindLevel.fromSpeed(result.windSpeed), WindLevel.calm);
    });

    test('空文字は空の解析結果', () {
      final result = detector.analyze('   ');
      expect(result, same(SenpaiAnalysis.empty));
    });

    test('軽い先輩風フレーズは微風レベル', () {
      final result = detector.analyze('ていうか、ちなみにそれ知ってる？');
      expect(result.hasSenpaiWind, isTrue);
      expect(result.windSpeed, greaterThan(0));
      expect(WindLevel.fromSpeed(result.windSpeed), WindLevel.breeze);
    });

    test('強烈なマウント発言は暴風以上', () {
      final result = detector.analyze(
        '俺の若い頃はもっと大変だった。そんなことも知らないの？常識でしょ。',
      );
      expect(result.windSpeed, greaterThanOrEqualTo(20));
      final level = WindLevel.fromSpeed(result.windSpeed);
      expect(
        level == WindLevel.storm || level == WindLevel.typhoon,
        isTrue,
      );
    });

    test('表記ゆれ（句読点・空白）を吸収する', () {
      final a = detector.analyze('常識でしょ');
      final b = detector.analyze('常 識 で しょ、、');
      expect(b.windSpeed, a.windSpeed);
    });

    test('同じフレーズの連発は逓減して加算される', () {
      final single = detector.analyze('普通は');
      final triple = detector.analyze('普通は普通は普通は');
      expect(triple.windSpeed, greaterThan(single.windSpeed));
      // 単純な3倍未満（逓減）。
      expect(triple.windSpeed, lessThan(single.windSpeed * 3));
    });

    test('風速は上限45でクランプされる', () {
      final result = detector.analyze(
        '俺の若い頃は俺の若い頃は俺の若い頃は俺の若い頃は'
        'そんなことも知らないそんなことも知らない常識でしょ常識でしょ'
        '自分で考えろ社会人として今の若い昔はもっと',
      );
      expect(result.windSpeed, lessThanOrEqualTo(45));
    });
  });

  group('WindLevel', () {
    test('閾値ごとに正しい段階を返す', () {
      expect(WindLevel.fromSpeed(0), WindLevel.calm);
      expect(WindLevel.fromSpeed(3), WindLevel.breeze);
      expect(WindLevel.fromSpeed(10), WindLevel.strong);
      expect(WindLevel.fromSpeed(20), WindLevel.storm);
      expect(WindLevel.fromSpeed(40), WindLevel.typhoon);
    });
  });
}
