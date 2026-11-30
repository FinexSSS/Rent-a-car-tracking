import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../widgets/line_items_editor.dart';

const maintenancePresets = ['Service', 'Oil', 'Tyre', 'Battery', 'Suspension', 'Brakes', 'AC', 'Other'];

/// A car's month-end maintenance costs for one month. Give it a key per month so the
/// form is rebuilt when the month changes.
class MaintenanceScreen extends StatefulWidget {
  final Car car;
  final String month;

  const MaintenanceScreen({super.key, required this.car, required this.month});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  Maintenance? _record;
  late final List<Line> _lines;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final records = maintenanceFor(Hive.box<Maintenance>('maint').values, widget.car.id, widget.month);
    _record = records.isEmpty ? null : records.first;
    _lines = [
      for (final i in _record?.items ?? <MaintenanceItem>[])
        Line(category: i.category, label: i.label, amountMinor: i.amountMinor),
    ];
  }

  int get _total => _lines.fold(0, (sum, l) => sum + l.amountMinor);

  void _save() {
    final items = [
      for (final l in _lines)
        if (l.amountMinor != 0 || l.label != null)
          MaintenanceItem(category: l.category, label: l.label, amountMinor: l.amountMinor),
    ];
    final box = Hive.box<Maintenance>('maint');
    final record = _record;
    if (record == null) {
      final created = Maintenance(id: const Uuid().v4(), carId: widget.car.id, month: widget.month, items: items);
      box.put(created.id, created);
      _record = created;
    } else {
      record.items = items;
      record.save();
    }
    setState(() => _dirty = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maintenance saved')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Month-end maintenance', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Costs here are taken out of this month\'s net profit.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        LineItemsEditor(
          lines: _lines,
          presets: maintenancePresets,
          addLabel: 'Add maintenance item',
          onChanged: () => setState(() => _dirty = true),
        ),
        const Divider(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(child: Text('Total')),
            Text(money(_total), style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _dirty ? _save : null,
          child: Text(_dirty ? 'Save' : 'Saved'),
        ),
      ],
    );
  }
}
