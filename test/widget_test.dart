import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sport_match/app.dart';

void main() {
  testWidgets('SportMatch app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SportMatchApp());

    expect(find.text('SportMatch'), findsOneWidget);
  });
}