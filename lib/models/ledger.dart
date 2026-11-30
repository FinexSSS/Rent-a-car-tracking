import 'package:hive/hive.dart';
import 'package:intl/intl.dart';

import 'car.dart';
import 'daily_log.dart';
import 'maintenance.dart';
import 'money.dart';
import 'profile.dart';

/// `2026-03` for any day in March 2026.
String monthKeyOf(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

DateTime monthStart(String key) =>
    DateTime(int.parse(key.substring(0, 4)), int.parse(key.substring(5, 7)));

/// Moves a month key by [delta] months, across years: `2026-01` - 1 -> `2025-12`.
String shiftMonth(String key, int delta) {
  final start = monthStart(key);
  return monthKeyOf(DateTime(start.year, start.month + delta));
}

/// `March 2026`.
String monthLabel(String key) => DateFormat.yMMMM().format(monthStart(key));

/// Totals for one car (or many) in one month. Net profit is earnings minus trip expenses
/// minus month-end maintenance.
class MonthTotals {
  final int days;
  final int earnings;
  final int expenses;
  final int maintenance;

  const MonthTotals({
    this.days = 0,
    this.earnings = 0,
    this.expenses = 0,
    this.maintenance = 0,
  });

  int get net => earnings - expenses - maintenance;

  MonthTotals operator +(MonthTotals other) => MonthTotals(
        days: days + other.days,
        earnings: earnings + other.earnings,
        expenses: expenses + other.expenses,
        maintenance: maintenance + other.maintenance,
      );
}

MonthTotals monthTotals(Iterable<DailyLog> logs, Iterable<Maintenance> maintenance) {
  var totals = const MonthTotals();
  for (final log in logs) {
    totals += MonthTotals(
      days: 1,
      earnings: log.totalEarningsMinor,
      expenses: log.totalExpensesMinor,
    );
  }
  for (final m in maintenance) {
    totals += MonthTotals(maintenance: m.totalMaintenanceMinor);
  }
  return totals;
}

/// The logs of one car in one month, oldest first.
List<DailyLog> logsFor(Iterable<DailyLog> logs, String carId, String month) =>
    logs.where((l) => l.carId == carId && monthKeyOf(l.date) == month).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

Iterable<Maintenance> maintenanceFor(Iterable<Maintenance> all, String carId, String month) =>
    all.where((m) => m.carId == carId && m.month == month);

String _csvField(String value) =>
    value.contains(RegExp('[",\n]')) ? '"${value.replaceAll('"', '""')}"' : value;

/// One CSV row per day and per maintenance record, for every car, in one month.
/// Amounts are plain decimals so spreadsheets can sum them.
String monthCsv({
  required String month,
  required Iterable<Car> cars,
  required Iterable<DailyLog> logs,
  required Iterable<Maintenance> maintenance,
}) {
  final rows = <List<String>>[
    ['Car', 'Number plate', 'Date', 'Route', 'Earnings', 'Expenses', 'Maintenance', 'Net'],
  ];
  String amount(int minor) => (minor / 100).toStringAsFixed(2);
  for (final car in cars) {
    for (final log in logsFor(logs, car.id, month)) {
      rows.add([
        car.name,
        car.numberPlate,
        DateFormat('yyyy-MM-dd').format(log.date),
        '${log.routeFrom} → ${log.routeTo}',
        amount(log.totalEarningsMinor),
        amount(log.totalExpensesMinor),
        amount(0),
        amount(log.net),
      ]);
    }
    for (final m in maintenanceFor(maintenance, car.id, month)) {
      if (m.items.isEmpty) continue;
      rows.add([
        car.name,
        car.numberPlate,
        month,
        'Maintenance: ${m.items.map((i) => i.label ?? i.category).join(', ')}',
        amount(0),
        amount(0),
        amount(m.totalMaintenanceMinor),
        amount(-m.totalMaintenanceMinor),
      ]);
    }
  }
  return rows.map((r) => r.map(_csvField).join(',')).join('\n');
}

/// The saved business profile, if setup has been completed.
Profile? currentProfile() => Hive.box<Profile>('profileBox').get('profile');

String currentCurrency() => currentProfile()?.currency ?? 'BDT';

/// Formats [minor] in the profile's currency.
String money(int minor) => formatMoney(minor, currency: currentCurrency());

String signedMoney(int minor) => formatSigned(minor, currency: currentCurrency());
