// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility that Flutter provides. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:shop/main.dart';
import 'package:shop/services/local_database.dart';
import 'package:shop/services/marketplace_state.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('Arabic marketplace opens on onboarding',
      (WidgetTester tester) async {
    await tester.pumpWidget(MarketplaceScope(
      notifier: MarketplaceState(),
      child: const MyApp(),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(find.text('تخطي'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('تخطي')));
    expect(
      theme.textTheme.bodyMedium?.fontFamilyFallback,
      contains('Noto Sans Arabic'),
    );
    expect(
      theme.appBarTheme.titleTextStyle?.fontFamilyFallback,
      contains('Noto Sans Arabic'),
    );
  });

  test('Local demo user and admin accounts are created', () async {
    await LocalDatabase.instance.ensureDemoAccounts();

    expect(await LocalDatabase.instance.hasAdminAccount, isTrue);
    expect(
      await LocalDatabase.instance
          .verifyAdminPassword(LocalDatabase.demoAdminPassword),
      isTrue,
    );
    expect(
      await LocalDatabase.instance.authenticateLocalUser(
        LocalDatabase.demoUserEmail,
        LocalDatabase.demoUserPassword,
      ),
      isTrue,
    );
  });
}
