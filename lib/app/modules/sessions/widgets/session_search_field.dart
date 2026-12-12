// Same deprecation as core/material.dart: GetX 4 still needs Flutter's types.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoSearchTextField;
import 'package:get/get.dart';

import '../../../core/material.dart';
import '../controllers/sessions_controller.dart';

class SessionSearchField extends StatefulWidget {
  const SessionSearchField({super.key});
  @override
  State<SessionSearchField> createState() => _SessionSearchFieldState();
}

class _SessionSearchFieldState extends State<SessionSearchField> {
  final _controller = Get.find<SessionsController>();
  late final _text = TextEditingController(text: _controller.query.value);
  late final Worker _cleared;

  @override
  void initState() {
    super.initState();
    // "Clear filters" resets the query from outside the field.
    _cleared = ever(_controller.query, (value) {
      if (value != _text.text) _text.text = value;
    });
  }

  @override
  void dispose() {
    _cleared.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CupertinoSearchTextField(
    controller: _text,
    placeholder: 'Name, payer or receipt code',
    onChanged: (value) => _controller.query.value = value,
  );
}
