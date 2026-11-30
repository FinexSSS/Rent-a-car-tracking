import 'package:flutter/material.dart';

import '../models/ledger.dart';

/// "‹ March 2026 ›". Months after the current one are not reachable.
class MonthSwitcher extends StatelessWidget {
  final String month;
  final ValueChanged<String> onChanged;

  const MonthSwitcher({super.key, required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isCurrent = month.compareTo(monthKeyOf(DateTime.now())) >= 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous month',
          onPressed: () => onChanged(shiftMonth(month, -1)),
          icon: const Icon(Icons.chevron_left),
        ),
        SizedBox(
          width: 160,
          child: Text(
            monthLabel(month),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          onPressed: isCurrent ? null : () => onChanged(shiftMonth(month, 1)),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
