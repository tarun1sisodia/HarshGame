import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:harsh_game/main.dart';

void main() {
  testWidgets('game loads and shows start menu', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: GameSessionScreen(player: const {
        'id': 1,
        'name': 'Test',
        'best_score': 0,
      }),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('READY, TEST?'), findsOneWidget);
  });
}
