import 'package:flutter_test/flutter_test.dart';
import 'package:road_ledger/models/models.dart';

void main() {
  test('a backup restores to the same data', () {
    final snapshot = Snapshot(
      profile: Profile(businessName: 'Rahim Rent-a-Car', ownerName: 'Rahim', currency: 'BDT'),
      cars: [Car(id: 'c1', name: 'Noah', type: 'MPV', numberPlate: 'DHA-GA-12', archived: true)],
      logs: [
        DailyLog(
          id: 'l1',
          carId: 'c1',
          date: DateTime(2026, 3, 4),
          routeFrom: 'Uttara',
          routeTo: 'Cox\'s Bazar',
          earnings: [LineItem(category: 'Fare', label: 'Family trip', amountMinor: 1500000)],
          expenses: [LineItem(category: 'Gas', amountMinor: 450000)],
        ),
      ],
      maintenance: [
        Maintenance(id: 'm1', carId: 'c1', month: '2026-03', items: [
          MaintenanceItem(category: 'Service', amountMinor: 300000),
        ]),
      ],
    );

    final restored = decodeBackup(encodeBackup(snapshot));

    expect(restored.profile!.businessName, 'Rahim Rent-a-Car');
    expect(restored.profile!.currency, 'BDT');
    expect(restored.cars.single.archived, isTrue);
    expect(restored.cars.single.numberPlate, 'DHA-GA-12');
    final log = restored.logs.single;
    expect(log.routeTo, 'Cox\'s Bazar');
    expect(log.date, DateTime(2026, 3, 4));
    expect(log.earnings.single.label, 'Family trip');
    expect(log.net, 1050000);
    expect(restored.maintenance.single.totalMaintenanceMinor, 300000);
  });

  test('rejects text that is not a backup', () {
    expect(() => decodeBackup('hello'), throwsFormatException);
    expect(() => decodeBackup('{"format": "other"}'), throwsFormatException);
  });
}
