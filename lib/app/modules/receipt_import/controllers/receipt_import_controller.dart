import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../data/models/mpesa_transaction.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/mpesa_receipt_parser.dart';
import '../../dashboard/controllers/dashboard_controller.dart';

enum ClipboardState { checking, empty, noReceipts, allSaved, ready }

typedef ClipboardReader = Future<String?> Function();

class ReceiptImportController extends GetxController with WidgetsBindingObserver {
  ReceiptImportController({
    required this._repository,
    required this._parser,
    ClipboardReader? readClipboard,
  }) : _readClipboard = readClipboard ?? _systemClipboard;

  final TransactionRepository _repository;
  final MpesaReceiptParser _parser;
  final ClipboardReader _readClipboard;
  final receipts = <MpesaTransaction>[].obs;
  final clipboardState = ClipboardState.checking.obs;
  final alreadySaved = 0.obs;
  final errorMessage = RxnString();
  final resultMessage = RxnString();
  final saving = false.obs;

  static Future<String?> _systemClipboard() async =>
      (await Clipboard.getData(Clipboard.kTextPlain))?.text;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    unawaited(detectClipboard());
  }

  /// Reads the clipboard and keeps only incoming receipts that are not
  /// already stored, so re-copying old messages never lists them twice.
  Future<void> detectClipboard() async {
    clipboardState.value = ClipboardState.checking;
    errorMessage.value = null;
    try {
      final text = await _readClipboard();
      if (text == null || text.trim().isEmpty) {
        _show(ClipboardState.empty, const [], 0);
        return;
      }
      final parsed = _parser.parseMany(
        text, sourcePackage: 'manual-paste', receivedAt: DateTime.now(),
      );
      final saved = (await _repository.all()).map((r) => r.id).toSet();
      final fresh = parsed.where((r) => !saved.contains(r.id)).toList();
      final known = parsed.length - fresh.length;
      _show(
        parsed.isEmpty ? ClipboardState.noReceipts
            : fresh.isEmpty ? ClipboardState.allSaved : ClipboardState.ready,
        fresh, known,
      );
    } on FormatException {
      _show(ClipboardState.noReceipts, const [], 0);
      errorMessage.value = 'The copied receipt has an invalid date or time.';
    } on PlatformException {
      _show(ClipboardState.empty, const [], 0);
      errorMessage.value = 'The clipboard could not be read.';
    } on HiveError {
      _show(ClipboardState.empty, const [], 0);
      errorMessage.value = 'Saved receipts could not be checked for duplicates.';
    }
  }

  void _show(ClipboardState next, List<MpesaTransaction> fresh, int known) {
    receipts.assignAll(fresh);
    alreadySaved.value = known;
    clipboardState.value = next;
  }

  Future<void> save() async {
    if (saving.value || receipts.isEmpty) return;
    saving.value = true;
    errorMessage.value = null;
    resultMessage.value = null;
    var added = 0;
    try {
      for (final receipt in receipts) {
        if (await _repository.addIfAbsent(receipt)) added++;
      }
      resultMessage.value = '$added ${added == 1 ? 'payment' : 'payments'} added.';
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().reload();
      }
      await detectClipboard();
    } on HiveError {
      errorMessage.value = 'Storage failed after saving $added receipts. '
          'Retry safely; saved receipts will not be duplicated.';
    } on FormatException {
      errorMessage.value = 'Saved history could not be read. Try refreshing.';
    } finally {
      saving.value = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(detectClipboard());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
