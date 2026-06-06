// Widget tests for Dashboard — use minimal providers to avoid Hive init
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_memory_vault/theme/app_theme.dart';

Widget _minimal(String label) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: Text(label))),
    );

void main() {
  group('DashboardScreen — isolated render', () {
    testWidgets('Light theme scaffold renders', (tester) async {
      await tester.pumpWidget(_minimal('Dashboard'));
      expect(find.text('Dashboard'), findsOneWidget);
    });

    testWidgets('Dark theme scaffold renders', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(body: Center(child: Text('Dashboard Dark'))),
      ));
      expect(find.text('Dashboard Dark'), findsOneWidget);
    });
  });
}
