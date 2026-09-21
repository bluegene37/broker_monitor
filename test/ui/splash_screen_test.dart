import 'dart:async';

import 'package:broker_monitor/src/ui/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SplashScreen renders title, subtitle and triggers onInitialized', (tester) async {
    var initialized = false;
    final completer = Completer<void>();

    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          onInitialized: () => initialized = true,
          initializationFuture: completer.future,
          minDuration: const Duration(milliseconds: 300),
        ),
      ),
    );

    // Initial render
    expect(find.text('Broker Monitor'), findsOneWidget);
    expect(find.text('Continuous broker & client endpoint health'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(initialized, isFalse);

    // Complete the task, but minDuration hasn't elapsed
    completer.complete();
    await tester.pump(const Duration(milliseconds: 100));
    expect(initialized, isFalse);

    // Advance past minDuration
    await tester.pump(const Duration(milliseconds: 250));
    expect(initialized, isTrue);

    // Clean up animation ticker
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('SplashScreen handles null initializationFuture', (tester) async {
    var initialized = false;

    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          onInitialized: () => initialized = true,
          minDuration: const Duration(milliseconds: 200),
        ),
      ),
    );

    expect(initialized, isFalse);
    await tester.pump(const Duration(milliseconds: 250));
    expect(initialized, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
