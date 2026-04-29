import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import 'package:technova/main.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: HealthApp(firebaseReady: false)),
    );

    // Check if MaterialApp loads
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
