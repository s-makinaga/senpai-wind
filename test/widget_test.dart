import 'package:flutter_test/flutter_test.dart';

import 'package:senpai_wind/main.dart';

void main() {
  testWidgets('起動時に無風状態で主要UIが表示される', (WidgetTester tester) async {
    await tester.pumpWidget(const SenpaiWindApp());
    await tester.pump();

    // タイトルと初期段階（無風）、計測ボタンが表示される。
    expect(find.text('先輩風メーター'), findsOneWidget);
    expect(find.textContaining('無風'), findsWidgets);
    expect(find.text('先輩風を計測する'), findsOneWidget);
  });
}
