// test/widget_test.dart
//import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rubiks_race_web/main.dart';

void main() {
  testWidgets('App renders main screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RubiksRaceApp());

    // UI 요소 중 '루빅스 레이스'라는 텍스트가 있는지 확인
    expect(find.text('루빅스 레이스'), findsOneWidget);
  });
}
