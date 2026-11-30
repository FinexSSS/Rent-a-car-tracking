import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:road_ledger/main.dart';
import 'package:road_ledger/models/models.dart';

/// Drives the real app on a phone-sized screen: set up the business, add a car, log a
/// day and check the profit. Flutter fails the test on any layout overflow, so this
/// also guards the mobile layout.
void main() {
  // In-memory boxes: real file I/O inside a widget test's fake clock never completes.
  setUpAll(() async {
    Hive.registerAdapter(ProfileAdapter());
    Hive.registerAdapter(CarAdapter());
    Hive.registerAdapter(DailyLogAdapter());
    Hive.registerAdapter(LineItemAdapter());
    Hive.registerAdapter(MaintenanceItemAdapter());
    Hive.registerAdapter(MaintenanceAdapter());
    await Hive.openBox<Profile>('profileBox', bytes: Uint8List(0));
    await Hive.openBox<Car>('cars', bytes: Uint8List(0));
    await Hive.openBox<DailyLog>('logs', bytes: Uint8List(0));
    await Hive.openBox<Maintenance>('maint', bytes: Uint8List(0));
  });

  /// Taps a text, first scrolling the screen's list if the item has not been built yet.
  Future<void> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    }
    await tester.ensureVisible(finder.last);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  testWidgets('set up, add a car, log a day and see the profit', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 760 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const RoadLedgerApp());
    await tester.pumpAndSettle();

    // First run: business profile.
    expect(find.text('Set up your business'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Business Name'), 'Rahim Rent-a-Car');
    await tapText(tester, 'Save and continue');
    expect(find.text('Rahim Rent-a-Car'), findsOneWidget);

    // Add a car.
    await tapText(tester, 'Car');
    await tester.enterText(find.widgetWithText(TextFormField, 'Car Name'), 'Noah');
    await tester.enterText(find.widgetWithText(TextFormField, 'Car Type (Sedan, MPV...)'), 'MPV');
    await tester.enterText(find.widgetWithText(TextFormField, 'Number Plate'), 'DHA-GA-12');
    await tapText(tester, 'Save');
    expect(find.text('Noah · MPV'), findsOneWidget);

    // Log a day: earn 5,000 and spend 1,200.
    await tapText(tester, 'Noah · MPV');
    expect(find.text('Entries'), findsOneWidget);
    await tapText(tester, 'Entry');
    await tester.enterText(find.widgetWithText(TextField, 'From'), 'Uttara');
    await tester.enterText(find.widgetWithText(TextField, 'To'), 'Gazipur');
    final amounts = find.widgetWithText(TextField, 'Amount');
    expect(amounts, findsNWidgets(2)); // one earning, one expense
    await tester.enterText(amounts.at(0), '5000');
    await tester.enterText(amounts.at(1), '1200');
    await tester.pumpAndSettle();
    expect(find.text('+৳3,800.00'), findsOneWidget); // net shown live in the editor
    await tapText(tester, 'Save');

    // The entry list and the summary show the day's profit.
    expect(find.text('Uttara → Gazipur'), findsOneWidget);
    expect(find.text('+৳3,800.00'), findsOneWidget);
    await tapText(tester, 'Summary');
    expect(find.text('Net profit'), findsOneWidget);
    expect(find.text('+৳3,800.00'), findsWidgets);

    // Saved for real.
    expect(Hive.box<DailyLog>('logs').values.single.net, 380000);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
