import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/models.dart';
import '../widgets/month_switcher.dart';
import 'car_screen.dart';

/// The whole business in one month: totals and each car's net profit.
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  String _month = monthKeyOf(DateTime.now());

  Future<void> _copyCsv() async {
    final csv = monthCsv(
      month: _month,
      cars: Hive.box<Car>('cars').values,
      logs: Hive.box<DailyLog>('logs').values,
      maintenance: Hive.box<Maintenance>('maint').values,
    );
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${monthLabel(_month)} copied as CSV. Paste it into a spreadsheet or message.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Business overview'),
        actions: [
          IconButton(tooltip: 'Copy month as CSV', onPressed: _copyCsv, icon: const Icon(Icons.table_view)),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          Hive.box<Car>('cars').listenable(),
          Hive.box<DailyLog>('logs').listenable(),
          Hive.box<Maintenance>('maint').listenable(),
        ]),
        builder: (context, _) {
          final logs = Hive.box<DailyLog>('logs').values;
          final maintenance = Hive.box<Maintenance>('maint').values;
          final rows = <(Car, MonthTotals)>[];
          for (final car in Hive.box<Car>('cars').values) {
            final totals = monthTotals(
              logsFor(logs, car.id, _month),
              maintenanceFor(maintenance, car.id, _month),
            );
            // Archived cars only appear in months where they have data.
            if (!car.archived || totals.days > 0 || totals.maintenance > 0) rows.add((car, totals));
          }
          rows.sort((a, b) => b.$2.net.compareTo(a.$2.net));
          final all = rows.fold(const MonthTotals(), (sum, r) => sum + r.$2);
          final netColor = all.net >= 0 ? Colors.green.shade700 : theme.colorScheme.error;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Net profit, all cars', style: theme.textTheme.labelLarge),
                      const SizedBox(height: 4),
                      Text(
                        signedMoney(all.net),
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(color: netColor, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 24,
                        runSpacing: 8,
                        children: [
                          _stat(context, 'Earnings', money(all.earnings)),
                          _stat(context, 'Trip expenses', money(all.expenses)),
                          _stat(context, 'Maintenance', money(all.maintenance)),
                          _stat(context, 'Days logged', '${all.days}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('By car', style: theme.textTheme.titleMedium),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No cars yet.'),
                ),
              for (final (car, totals) in rows)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(car.archived ? '${car.name} (archived)' : car.name),
                  subtitle: Text('${car.numberPlate} · ${totals.days} days'),
                  trailing: Text(
                    signedMoney(totals.net),
                    style: TextStyle(
                      color: totals.net >= 0 ? Colors.green.shade700 : theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => CarScreen(car: car, initialMonth: _month),
                  )),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      );
}
