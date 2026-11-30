import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';

import '../models/models.dart';

/// All data lives only on this phone, so this screen copies it out as text (to keep in
/// a note, email or chat) and restores it on a new phone.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  Snapshot _snapshot() => Snapshot(
        profile: currentProfile(),
        cars: Hive.box<Car>('cars').values.toList(),
        logs: Hive.box<DailyLog>('logs').values.toList(),
        maintenance: Hive.box<Maintenance>('maint').values.toList(),
      );

  Future<void> _copyBackup(BuildContext context) async {
    final s = _snapshot();
    await Clipboard.setData(ClipboardData(text: encodeBackup(s)));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Backup copied: ${s.cars.length} cars, ${s.logs.length} entries. '
          'Paste it somewhere safe, such as a note or an email to yourself.'),
    ));
  }

  Future<void> _restore(BuildContext context) async {
    final input = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore from backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Paste a backup. Everything currently in the app will be replaced.'),
            const SizedBox(height: 12),
            TextField(
              controller: input,
              maxLines: 6,
              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Paste here'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, input.text), child: const Text('Replace my data')),
        ],
      ),
    );
    input.dispose();
    if (text == null || text.trim().isEmpty || !context.mounted) return;

    final Snapshot snapshot;
    try {
      snapshot = decodeBackup(text);
    } on FormatException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }

    final profiles = Hive.box<Profile>('profileBox');
    final cars = Hive.box<Car>('cars');
    final logs = Hive.box<DailyLog>('logs');
    final maint = Hive.box<Maintenance>('maint');
    await Future.wait([profiles.clear(), cars.clear(), logs.clear(), maint.clear()]);
    if (snapshot.profile != null) await profiles.put('profile', snapshot.profile!);
    await cars.putAll({for (final c in snapshot.cars) c.id: c});
    await logs.putAll({for (final l in snapshot.logs) l.id: l});
    await maint.putAll({for (final m in snapshot.maintenance) m.id: m});
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Restored ${snapshot.cars.length} cars and ${snapshot.logs.length} entries.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup and restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'RoadLedger keeps your data only on this device, with no account or server. '
            'Copy a backup now and then, and keep it somewhere safe.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _copyBackup(context),
            icon: const Icon(Icons.copy),
            label: const Text('Copy backup'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _restore(context),
            icon: const Icon(Icons.restore),
            label: const Text('Restore from backup'),
          ),
        ],
      ),
    );
  }
}
