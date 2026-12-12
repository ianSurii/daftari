// Same deprecation as core/material.dart: GetX 4 still needs Flutter's types.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoAlertDialog,
    CupertinoDialogAction, CupertinoTextField, showCupertinoDialog;

import '../../../core/material.dart';
import '../../../core/utils/display_format.dart';
import '../../../data/services/transaction_period.dart';
import '../controllers/dashboard_controller.dart';

/// Confirms ending a running session, showing what it caught so far and
/// letting the user name it before it is saved. Afterwards the dashboard
/// moves to [then], or to its default period.
class EndSessionDialog extends StatefulWidget {
  const EndSessionDialog({super.key, required this.summary});
  final String summary;

  static Future<void> show(BuildContext context, DashboardController controller,
      {TransactionPeriod? then}) async {
    final figures = controller.summary;
    final window = controller.selectedWindow;
    final payments = figures.count == 1 ? '1 payment' : '${figures.count} payments';
    final name = await showCupertinoDialog<String>(
      context: context,
      builder: (_) => EndSessionDialog(summary:
          '${DisplayFormat.money(figures.totalMinor)} from $payments over '
          '${DisplayFormat.duration(window.end.difference(window.start)).toLowerCase()}.'),
    );
    if (name != null) await controller.endSession(name: name, then: then);
  }

  @override
  State<EndSessionDialog> createState() => _EndSessionDialogState();
}

class _EndSessionDialogState extends State<EndSessionDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CupertinoAlertDialog(
    title: const Text('End this session?'),
    content: Column(children: [
      const SizedBox(height: 6),
      Text(widget.summary),
      const SizedBox(height: 12),
      CupertinoTextField(
        controller: _name,
        placeholder: 'Name (optional)',
        textCapitalization: TextCapitalization.sentences,
        maxLength: 40,
        onSubmitted: (_) => Navigator.pop(context, _name.text),
      ),
    ]),
    actions: [
      CupertinoDialogAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('Keep recording'),
      ),
      CupertinoDialogAction(
        isDestructiveAction: true,
        onPressed: () => Navigator.pop(context, _name.text),
        child: const Text('End session'),
      ),
    ],
  );
}
