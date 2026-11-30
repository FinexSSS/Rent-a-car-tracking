import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../widgets/line_items_editor.dart';

const expensePresets = ['Gas', 'Toll', 'Driver', 'Parking', 'Food', 'Wash', 'Other'];
const earningPresets = ['Base fare', 'Extra hours', 'Night charge', 'Waiting', 'Other'];

/// Adds or edits one car's entry for one day. Works on copies, so leaving without
/// saving changes nothing.
class DailyLogEditor extends StatefulWidget {
  final Car car;
  final DailyLog? existing;
  final DateTime? initialDate;

  const DailyLogEditor({super.key, required this.car, this.existing, this.initialDate});

  @override
  State<DailyLogEditor> createState() => _DailyLogEditorState();
}

class _DailyLogEditorState extends State<DailyLogEditor> {
  late DateTime _date;
  late final TextEditingController _from;
  late final TextEditingController _to;
  late final List<Line> _expenses;
  late final List<Line> _earnings;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _date = e?.date ?? widget.initialDate ?? DateTime.now();
    _from = TextEditingController(text: e?.routeFrom ?? '');
    _to = TextEditingController(text: e?.routeTo ?? '');
    Line copy(LineItem i) => Line(category: i.category, label: i.label, amountMinor: i.amountMinor);
    _expenses = e == null ? [Line(category: 'Gas')] : e.expenses.map(copy).toList();
    _earnings = e == null ? [Line(category: 'Base fare')] : e.earnings.map(copy).toList();
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  int _sum(List<Line> lines) => lines.fold(0, (total, l) => total + l.amountMinor);

  @override
  Widget build(BuildContext context) {
    final totalExpenses = _sum(_expenses);
    final totalEarnings = _sum(_earnings);
    final net = totalEarnings - totalExpenses;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'New entry' : 'Edit entry'),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: 'Delete this entry',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(widget.car.name, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text(DateFormat('EEE, d MMM yyyy').format(_date)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _from,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'From', prefixIcon: Icon(Icons.trip_origin)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _to,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'To', prefixIcon: Icon(Icons.place_outlined)),
            ),
            const SizedBox(height: 24),
            _sectionTitle('Earnings', money(totalEarnings)),
            LineItemsEditor(
              lines: _earnings,
              presets: earningPresets,
              addLabel: 'Add earning',
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 16),
            _sectionTitle('Expenses', money(totalExpenses)),
            LineItemsEditor(
              lines: _expenses,
              presets: expensePresets,
              addLabel: 'Add expense',
              onChanged: () => setState(() {}),
            ),
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text('Net for the day',
                      style: theme.textTheme.titleMedium, overflow: TextOverflow.ellipsis),
                ),
                Text(
                  signedMoney(net),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: net >= 0 ? Colors.green.shade700 : theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String total) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.titleMedium, overflow: TextOverflow.ellipsis),
            ),
            Text(total, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: _date,
    );
    if (picked != null) setState(() => _date = picked);
  }

  List<LineItem> _toItems(List<Line> lines) => [
        for (final l in lines)
          if (l.amountMinor != 0 || l.label != null)
            LineItem(category: l.category, label: l.label, amountMinor: l.amountMinor),
      ];

  void _save() {
    final messenger = ScaffoldMessenger.of(context);
    if (_from.text.trim().isEmpty || _to.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Enter where the trip started and ended.')));
      return;
    }
    final logs = Hive.box<DailyLog>('logs');
    final duplicate = logs.values.any((l) =>
        l.carId == widget.car.id &&
        DateUtils.isSameDay(l.date, _date) &&
        (widget.existing == null || l.key != widget.existing!.key));
    if (duplicate) {
      messenger.showSnackBar(const SnackBar(content: Text('This car already has an entry for that day.')));
      return;
    }
    final expenses = _toItems(_expenses);
    final earnings = _toItems(_earnings);
    final existing = widget.existing;
    if (existing == null) {
      final log = DailyLog(
        id: const Uuid().v4(),
        carId: widget.car.id,
        date: DateUtils.dateOnly(_date),
        routeFrom: _from.text.trim(),
        routeTo: _to.text.trim(),
        expenses: expenses,
        earnings: earnings,
      );
      logs.put(log.id, log);
    } else {
      existing
        ..date = DateUtils.dateOnly(_date)
        ..routeFrom = _from.text.trim()
        ..routeTo = _to.text.trim()
        ..expenses = expenses
        ..earnings = earnings
        ..save();
    }
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: Text('The ${DateFormat('d MMM').format(_date)} entry for ${widget.car.name} will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.existing!.delete();
    if (mounted) Navigator.pop(context);
  }
}
