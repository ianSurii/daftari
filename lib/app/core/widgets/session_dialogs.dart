// Same deprecation as core/material.dart: GetX 4 still needs Flutter's types.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoAlertDialog,
    CupertinoDialogAction, CupertinoTextField, showCupertinoDialog;

import '../material.dart';

/// Rename and delete confirmations shared by the session screens.
abstract final class SessionDialogs {
  static Future<String?> rename(BuildContext context, String current) =>
      showCupertinoDialog<String>(context: context, barrierDismissible: true,
          builder: (_) => _RenameDialog(current: current));

  static Future<bool> confirmDelete(BuildContext context, String label) async =>
      await showCupertinoDialog<bool>(
        context: context, barrierDismissible: true,
        builder: (context) => CupertinoAlertDialog(
          title: Text('Delete “$label”?'),
          content: const Text('The session is removed. Its payments stay in Daftari.'),
          actions: [
            CupertinoDialogAction(onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            CupertinoDialogAction(isDestructiveAction: true,
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete')),
          ],
        ),
      ) ?? false;
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.current});
  final String current;
  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.current)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.current.length,
    );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _name.text);

  @override
  Widget build(BuildContext context) => CupertinoAlertDialog(
    title: const Text('Rename session'),
    content: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: CupertinoTextField(controller: _name, autofocus: true, maxLength: 40,
          textCapitalization: TextCapitalization.sentences, onSubmitted: (_) => _save()),
    ),
    actions: [
      CupertinoDialogAction(onPressed: () => Navigator.pop(context),
          child: const Text('Cancel')),
      CupertinoDialogAction(isDefaultAction: true, onPressed: _save,
          child: const Text('Save')),
    ],
  );
}
