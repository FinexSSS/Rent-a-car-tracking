import 'dart:convert';

import 'car.dart';
import 'daily_log.dart';
import 'maintenance.dart';
import 'profile.dart';

/// Everything the app stores, as plain data, for backup and restore.
class Snapshot {
  final Profile? profile;
  final List<Car> cars;
  final List<DailyLog> logs;
  final List<Maintenance> maintenance;

  const Snapshot({
    required this.profile,
    required this.cars,
    required this.logs,
    required this.maintenance,
  });
}

const backupFormat = 'roadledger-backup';

String encodeBackup(Snapshot s) {
  Map<String, Object?> item(String category, String? label, int amount) =>
      {'category': category, 'label': label, 'amount': amount};
  return const JsonEncoder.withIndent(' ').convert({
    'format': backupFormat,
    'version': 1,
    'profile': s.profile == null
        ? null
        : {
            'businessName': s.profile!.businessName,
            'ownerName': s.profile!.ownerName,
            'currency': s.profile!.currency,
            'createdAt': s.profile!.createdAt.toIso8601String(),
          },
    'cars': [
      for (final c in s.cars)
        {
          'id': c.id,
          'name': c.name,
          'type': c.type,
          'numberPlate': c.numberPlate,
          'notes': c.notes,
          'archived': c.archived,
          'createdAt': c.createdAt.toIso8601String(),
        },
    ],
    'logs': [
      for (final l in s.logs)
        {
          'id': l.id,
          'carId': l.carId,
          'date': l.date.toIso8601String(),
          'routeFrom': l.routeFrom,
          'routeTo': l.routeTo,
          'expenses': [for (final e in l.expenses) item(e.category, e.label, e.amountMinor)],
          'earnings': [for (final e in l.earnings) item(e.category, e.label, e.amountMinor)],
        },
    ],
    'maintenance': [
      for (final m in s.maintenance)
        {
          'id': m.id,
          'carId': m.carId,
          'month': m.month,
          'items': [for (final i in m.items) item(i.category, i.label, i.amountMinor)],
        },
    ],
  });
}

/// Parses a backup made by [encodeBackup]. Throws [FormatException] for anything else.
Snapshot decodeBackup(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    throw const FormatException('This is not a RoadLedger backup.');
  }
  if (decoded is! Map<String, dynamic> || decoded['format'] != backupFormat) {
    throw const FormatException('This is not a RoadLedger backup.');
  }
  List<Map<String, dynamic>> list(String key) =>
      (decoded as Map<String, dynamic>)[key] is List
          ? List<Map<String, dynamic>>.from(decoded[key] as List)
          : <Map<String, dynamic>>[];
  LineItem line(Map<String, dynamic> j) => LineItem(
        category: j['category'] as String,
        label: j['label'] as String?,
        amountMinor: j['amount'] as int,
      );
  final p = decoded['profile'] as Map<String, dynamic>?;
  return Snapshot(
    profile: p == null
        ? null
        : Profile(
            businessName: p['businessName'] as String,
            ownerName: p['ownerName'] as String?,
            currency: p['currency'] as String,
            createdAt: DateTime.parse(p['createdAt'] as String),
          ),
    cars: [
      for (final c in list('cars'))
        Car(
          id: c['id'] as String,
          name: c['name'] as String,
          type: c['type'] as String,
          numberPlate: c['numberPlate'] as String,
          notes: c['notes'] as String?,
          archived: c['archived'] as bool,
          createdAt: DateTime.parse(c['createdAt'] as String),
        ),
    ],
    logs: [
      for (final l in list('logs'))
        DailyLog(
          id: l['id'] as String,
          carId: l['carId'] as String,
          date: DateTime.parse(l['date'] as String),
          routeFrom: l['routeFrom'] as String,
          routeTo: l['routeTo'] as String,
          expenses: [for (final e in l['expenses'] as List) line(e as Map<String, dynamic>)],
          earnings: [for (final e in l['earnings'] as List) line(e as Map<String, dynamic>)],
        ),
    ],
    maintenance: [
      for (final m in list('maintenance'))
        Maintenance(
          id: m['id'] as String,
          carId: m['carId'] as String,
          month: m['month'] as String,
          items: [
            for (final i in m['items'] as List)
              () {
                final j = i as Map<String, dynamic>;
                return MaintenanceItem(
                  category: j['category'] as String,
                  label: j['label'] as String?,
                  amountMinor: j['amount'] as int,
                );
              }(),
          ],
        ),
    ],
  );
}
