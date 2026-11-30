import 'package:flutter_test/flutter_test.dart';
import 'package:road_ledger/models/models.dart';

DailyLog log(String carId, DateTime date, {int earn = 0, int spend = 0}) => DailyLog(
      id: '$carId-$date',
      carId: carId,
      date: date,
      routeFrom: 'Dhaka',
      routeTo: 'Gazipur',
      earnings: [LineItem(category: 'Fare', amountMinor: earn)],
      expenses: [LineItem(category: 'Gas', amountMinor: spend)],
    );

void main() {
  test('month keys and shifting across years', () {
    expect(monthKeyOf(DateTime(2026, 3, 31)), '2026-03');
    expect(shiftMonth('2026-01', -1), '2025-12');
    expect(shiftMonth('2025-12', 1), '2026-01');
    expect(shiftMonth('2026-05', 0), '2026-05');
  });

  test('net profit subtracts trip expenses and maintenance', () {
    final logs = [
      log('a', DateTime(2026, 3, 1), earn: 500000, spend: 120000),
      log('a', DateTime(2026, 3, 2), earn: 300000, spend: 50000),
    ];
    final maintenance = [
      Maintenance(id: 'm', carId: 'a', month: '2026-03', items: [
        MaintenanceItem(category: 'Oil', amountMinor: 80000),
      ]),
    ];
    final totals = monthTotals(logs, maintenance);
    expect(totals.days, 2);
    expect(totals.earnings, 800000);
    expect(totals.expenses, 170000);
    expect(totals.maintenance, 80000);
    expect(totals.net, 550000);
  });

  test('logsFor keeps one car and one month, oldest first', () {
    final logs = [
      log('a', DateTime(2026, 3, 9)),
      log('b', DateTime(2026, 3, 5)),
      log('a', DateTime(2026, 4, 1)),
      log('a', DateTime(2026, 3, 2)),
    ];
    final picked = logsFor(logs, 'a', '2026-03');
    expect(picked.map((l) => l.date.day), [2, 9]);
  });

  test('CSV has a header, quotes awkward fields and includes maintenance', () {
    final car = Car(id: 'a', name: 'Axio, white', type: 'Sedan', numberPlate: 'DHA-11');
    final csv = monthCsv(
      month: '2026-03',
      cars: [car],
      logs: [log('a', DateTime(2026, 3, 1), earn: 500000, spend: 100000)],
      maintenance: [
        Maintenance(id: 'm', carId: 'a', month: '2026-03', items: [
          MaintenanceItem(category: 'Tyre', amountMinor: 20000),
        ]),
      ],
    );
    final lines = csv.split('\n');
    expect(lines.first, 'Car,Number plate,Date,Route,Earnings,Expenses,Maintenance,Net');
    expect(lines[1], '"Axio, white",DHA-11,2026-03-01,Dhaka → Gazipur,5000.00,1000.00,0.00,4000.00');
    expect(lines[2], '"Axio, white",DHA-11,2026-03,Maintenance: Tyre,0.00,0.00,200.00,-200.00');
  });
}
