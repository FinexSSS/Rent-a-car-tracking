import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';

/// Earnings, expenses, maintenance and net profit for one car in one month.
class MonthlySummaryScreen extends StatelessWidget {
  final Car car;
  final String month;

  const MonthlySummaryScreen({super.key, required this.car, required this.month});

  @override
  Widget build(BuildContext context) {
    final logs = logsFor(Hive.box<DailyLog>('logs').values, car.id, month);
    final totals = monthTotals(
      logs,
      maintenanceFor(Hive.box<Maintenance>('maint').values, car.id, month),
    );
    final theme = Theme.of(context);
    final netColor = totals.net >= 0 ? Colors.green.shade700 : theme.colorScheme.error;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Net profit', style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  signedMoney(totals.net),
                  style: theme.textTheme.headlineMedium?.copyWith(color: netColor, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text('${totals.days} day${totals.days == 1 ? '' : 's'} logged',
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        _row('Earnings', money(totals.earnings)),
        _row('Trip expenses', money(-totals.expenses)),
        _row('Maintenance', money(-totals.maintenance)),
        const Divider(height: 24),
        Text('Day by day', style: theme.textTheme.titleMedium),
        if (logs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No entries this month.'),
          ),
        for (final log in logs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(DateFormat('EEE, d MMM').format(log.date)),
            subtitle: Text('${log.routeFrom} → ${log.routeTo}'),
            trailing: Text(
              signedMoney(log.net),
              style: TextStyle(color: log.net >= 0 ? Colors.green.shade700 : theme.colorScheme.error),
            ),
          ),
      ],
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
