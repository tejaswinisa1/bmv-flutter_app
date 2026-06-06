// Basic smoke test — verifies app theme and basic widget tree builds without Hive.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_memory_vault/theme/app_theme.dart';

void main() {
  testWidgets('App light theme loads without error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Center(child: Text('Bharat Memory Vault')),
        ),
      ),
    );
    expect(find.text('Bharat Memory Vault'), findsOneWidget);
  });

  testWidgets('App dark theme loads without error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Center(child: Text('Dark Mode')),
        ),
      ),
    );
    expect(find.text('Dark Mode'), findsOneWidget);
  });
}
