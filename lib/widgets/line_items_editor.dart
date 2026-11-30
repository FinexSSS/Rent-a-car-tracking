import 'package:flutter/material.dart';

import '../models/money.dart';

/// One editable money line (an expense, an earning or a maintenance item).
class Line {
  String category;
  String? label;
  int amountMinor;

  Line({required this.category, this.label, this.amountMinor = 0});
}

/// Rows of category + amount (+ optional note) that keep their text controllers for
/// the life of the screen, so typing is never reset. Fits narrow phone screens.
class LineItemsEditor extends StatefulWidget {
  final List<Line> lines;
  final List<String> presets;
  final String addLabel;
  final VoidCallback onChanged;

  const LineItemsEditor({
    super.key,
    required this.lines,
    required this.presets,
    required this.addLabel,
    required this.onChanged,
  });

  @override
  State<LineItemsEditor> createState() => _LineItemsEditorState();
}

class _Controllers {
  final TextEditingController category;
  final TextEditingController label;
  final TextEditingController amount;

  _Controllers(Line line)
      : category = TextEditingController(text: line.category),
        label = TextEditingController(text: line.label ?? ''),
        amount = TextEditingController(text: editableMoney(line.amountMinor));

  void dispose() {
    category.dispose();
    label.dispose();
    amount.dispose();
  }
}

class _LineItemsEditorState extends State<LineItemsEditor> {
  late final List<_Controllers> _controllers = [for (final l in widget.lines) _Controllers(l)];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _add() {
    final line = Line(category: widget.presets.first);
    setState(() {
      widget.lines.add(line);
      _controllers.add(_Controllers(line));
    });
    widget.onChanged();
  }

  void _remove(int index) {
    setState(() {
      widget.lines.removeAt(index);
      _controllers.removeAt(index).dispose();
    });
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.lines.length; i++) _row(i),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: Text(widget.addLabel),
          ),
        ),
      ],
    );
  }

  Widget _row(int index) {
    final line = widget.lines[index];
    final c = _controllers[index];
    return Padding(
      key: ObjectKey(line),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: c.category,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    isDense: true,
                    suffixIcon: PopupMenuButton<String>(
                      tooltip: 'Choose a category',
                      icon: const Icon(Icons.arrow_drop_down),
                      onSelected: (v) {
                        c.category.text = v;
                        line.category = v;
                        widget.onChanged();
                      },
                      itemBuilder: (_) => [
                        for (final p in widget.presets) PopupMenuItem(value: p, child: Text(p)),
                      ],
                    ),
                  ),
                  onChanged: (v) => line.category = v.trim().isEmpty ? 'Other' : v.trim(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: c.amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.end,
                  decoration: const InputDecoration(labelText: 'Amount', isDense: true),
                  onChanged: (v) {
                    line.amountMinor = parseMoney(v);
                    widget.onChanged();
                  },
                ),
              ),
              IconButton(
                tooltip: 'Remove',
                onPressed: () => _remove(index),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          TextField(
            controller: c.label,
            decoration: const InputDecoration(labelText: 'Note (optional)', isDense: true),
            onChanged: (v) => line.label = v.trim().isEmpty ? null : v.trim(),
          ),
        ],
      ),
    );
  }
}
