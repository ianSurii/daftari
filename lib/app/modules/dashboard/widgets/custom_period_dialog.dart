import '../../../core/material.dart';

import '../../../data/services/transaction_period.dart';

class CustomPeriodDialog {
  static Future<void> show(
    BuildContext context, ValueChanged<TransactionPeriod> onSelected,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context, showDragHandle: true,
      builder: (context) => SafeArea(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Rolling duration'),
            subtitle: const Text('For example, the last 1 hour 30 minutes'),
            onTap: () => Navigator.pop(context, 'duration'),
          ),
          ListTile(
            leading: const Icon(Icons.date_range_outlined),
            title: const Text('Start and end date'),
            subtitle: const Text('Choose exact dates and times'),
            onTap: () => Navigator.pop(context, 'dates'),
          ),
        ],
      )),
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'duration') {
      final period = await showDialog<TransactionPeriod>(
        context: context, builder: (_) => const _DurationDialog(),
      );
      if (period != null) onSelected(period);
    } else {
      final start = await _pickDateTime(context, 'Start date');
      if (!context.mounted || start == null) return;
      final end = await _pickDateTime(context, 'End date', initial: start);
      if (!context.mounted || end == null) return;
      if (end.isBefore(start)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End must be after the start.')),
        );
        return;
      }
      onSelected(TransactionPeriod.customDates(start, end));
    }
  }

  static Future<DateTime?> _pickDateTime(
    BuildContext context, String label, {DateTime? initial}
  ) async {
    final date = await showDatePicker(
      context: context, helpText: label,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2007), lastDate: DateTime.now(),
    );
    if (!context.mounted || date == null) return null;
    final time = await showTimePicker(
      context: context, initialTime: TimeOfDay.fromDateTime(initial ?? DateTime.now()),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }
}

class _DurationDialog extends StatefulWidget {
  const _DurationDialog();
  @override
  State<_DurationDialog> createState() => _DurationDialogState();
}

class _DurationDialogState extends State<_DurationDialog> {
  final _hours = TextEditingController(text: '1');
  final _minutes = TextEditingController(text: '30');
  String? _error;

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rolling duration'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: _hours, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Hours')),
      const SizedBox(height: 12),
      TextField(controller: _minutes, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Minutes')),
      if (_error != null) Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: _apply, child: const Text('Apply')),
    ],
  );

  void _apply() {
    final hours = int.tryParse(_hours.text);
    final minutes = int.tryParse(_minutes.text);
    if (hours == null || minutes == null || hours < 0 || minutes < 0 ||
        minutes > 59 || hours > 876000 || (hours == 0 && minutes == 0)) {
      setState(() => _error = 'Enter positive hours and 0–59 minutes (up to 100 years).');
      return;
    }
    Navigator.pop(context, TransactionPeriod.customDuration(
      Duration(hours: hours, minutes: minutes),
    ));
  }
}
