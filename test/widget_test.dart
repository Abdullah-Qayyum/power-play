import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:power_play/main.dart';

void main() {
  testWidgets('Power Play app builds successfully', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const MyApp());
      await Future<void>.delayed(const Duration(seconds: 4));
    });

    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.title, 'Power Play');
  });
}
