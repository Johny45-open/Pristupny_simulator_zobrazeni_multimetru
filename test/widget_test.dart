import 'package:flutter_test/flutter_test.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/main.dart';

import 'package:flutter/material.dart';

void main() {
  testWidgets('App builds', (WidgetTester tester) async {
    await tester.pumpWidget(const MultimeterApp());
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
  });
}
