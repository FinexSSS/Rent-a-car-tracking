import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../models/profile.dart';
import 'car_list_screen.dart';

/// First-run business profile; with [existing], edits it instead.
class ProfileSetupScreen extends StatefulWidget {
  final Profile? existing;

  const ProfileSetupScreen({super.key, this.existing});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _business = TextEditingController(text: widget.existing?.businessName ?? '');
  late final _owner = TextEditingController(text: widget.existing?.ownerName ?? '');
  late String _currency = widget.existing?.currency ?? 'BDT';

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Set up your business' : 'Business profile')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _business,
                decoration: const InputDecoration(labelText: 'Business Name'),
                validator: (v) => (v==null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _owner,
                decoration: const InputDecoration(labelText: 'Owner Name (optional)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: const InputDecoration(labelText: 'Currency'),
                items: const [
                  DropdownMenuItem(value: 'BDT', child: Text('BDT (৳)')),
                  DropdownMenuItem(value: 'USD', child: Text('USD (\$)')),
                  DropdownMenuItem(value: 'EUR', child: Text('EUR (€)')),
                ],
                onChanged: (v) => setState(() => _currency = v ?? 'BDT'),
              ),
              const Spacer(),
              FilledButton.tonal(
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  final owner = _owner.text.trim().isEmpty ? null : _owner.text.trim();
                  final existing = widget.existing;
                  if (existing != null) {
                    existing
                      ..businessName = _business.text.trim()
                      ..ownerName = owner
                      ..currency = _currency
                      ..save();
                    Navigator.of(context).pop();
                    return;
                  }
                  Hive.box<Profile>('profileBox').put('profile', Profile(
                    businessName: _business.text.trim(),
                    ownerName: owner,
                    currency: _currency,
                  ));
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const CarListScreen())
                  );
                },
                child: Text(widget.existing == null ? 'Save and continue' : 'Save'),
              )
            ],
          ),
        ),
      ),
    );
  }
}
