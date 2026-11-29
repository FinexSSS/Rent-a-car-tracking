import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../widgets/month_switcher.dart';
import 'daily_log_editor.dart';
import 'maintenance_screen.dart';
import 'monthly_summary_screen.dart';

/// One car: its daily entries, monthly summary and maintenance, month by month.
class CarScreen extends StatefulWidget {
  final Car car;
  final String? initialMonth;

  const CarScreen({super.key, required this.car, this.initialMonth});

  @override
  State<CarScreen> createState() => _CarScreenState();
}

class _CarScreenState extends State<CarScreen> with SingleTickerProviderStateMixin {
  late String _month = widget.initialMonth ?? monthKeyOf(DateTime.now());
  late final TabController _tab = TabController(length: 3, vsync: this)
    ..addListener(() => setState(() {})); // show the add button on the first tab only

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  /// Today when looking at the current month, otherwise the 1st of the month shown.
  DateTime get _newEntryDate =>
      _month == monthKeyOf(DateTime.now()) ? DateTime.now() : monthStart(_month);

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(car.name),
            Text(car.numberPlate, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: Column(
            children: [
              MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
              TabBar(
                controller: _tab,
                tabs: const [Tab(text: 'Entries'), Tab(text: 'Summary'), Tab(text: 'Maintenance')],
              ),
            ],
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          Hive.box<DailyLog>('logs').listenable(),
          Hive.box<Maintenance>('maint').listenable(),
        ]),
        builder: (context, _) => TabBarView(
          controller: _tab,
          children: [
            _EntriesTab(car: car, month: _month),
            MonthlySummaryScreen(car: car, month: _month),
            MaintenanceScreen(key: ValueKey('${car.id}-$_month'), car: car, month: _month),
          ],
        ),
      ),
      floatingActionButton: _tab.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => DailyLogEditor(car: car, initialDate: _newEntryDate),
              )),
              icon: const Icon(Icons.add),
              label: const Text('Entry'),
            )
          : null,
    );
  }
}

class _EntriesTab extends StatelessWidget {
  final Car car;
  final String month;

  const _EntriesTab({required this.car, required this.month});

  @override
  Widget build(BuildContext context) {
    final logs = logsFor(Hive.box<DailyLog>('logs').values, car.id, month);
    final theme = Theme.of(context);
    if (logs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_car_outlined, size: 48, color: theme.colorScheme.outline),
              const SizedBox(height: 12),
              Text('No entries in ${monthLabel(month)}', textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text('Tap "Entry" to log a day\'s trip.',
                  style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: logs.length,
      separatorBuilder: (_, __) => const Divider(height: 0),
      itemBuilder: (context, i) {
        final log = logs[i];
        return ListTile(
          title: Text('${log.routeFrom} → ${log.routeTo}'),
          subtitle: Text(DateFormat('EEE, d MMM').format(log.date)),
          trailing: Text(
            signedMoney(log.net),
            style: TextStyle(
              color: log.net >= 0 ? Colors.green.shade700 : theme.colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => DailyLogEditor(car: car, existing: log),
          )),
        );
      },
    );
  }
}
