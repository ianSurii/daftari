import '../../../core/material.dart' show DateTimeRange;
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';

import '../../../data/models/mpesa_transaction.dart';
import '../../../data/models/tracking_session.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/transaction_analytics.dart';
import '../../../routes/app_pages.dart';

enum SessionRange { all, today, thisWeek, thisMonth, custom }

enum SessionSort { newest, oldest, highestTotal, mostPayments }

class SessionEntry {
  const SessionEntry(this.session, this.summary, this.duration, this.payments);
  final TrackingSession session;
  final TransactionSummary summary;
  final Duration duration;
  final List<MpesaTransaction> payments;

  bool matches(String query) {
    if (query.isEmpty) return true;
    bool has(String? text) => text?.toLowerCase().contains(query) ?? false;
    return has(session.label) || payments.any((p) =>
        has(p.senderName) || has(p.senderPhone) || has(p.receiptId));
  }
}

class SessionGroup {
  const SessionGroup(this.title, this.entries);
  final String title;
  final List<SessionEntry> entries;
  int get totalMinor => entries.fold(0, (sum, e) => sum + e.summary.totalMinor);
}

typedef SessionOverview = ({int sessions, int payments, int totalMinor});

class SessionsController extends GetxController {
  SessionsController({
    required this._sessions,
    required this._transactions,
    required this._analytics,
  });

  final SessionRepository _sessions;
  final TransactionRepository _transactions;
  final TransactionAnalytics _analytics;

  final entries = <SessionEntry>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();
  final query = ''.obs;
  final range = SessionRange.all.obs;
  final customRange = Rxn<DateTimeRange>();
  final sort = SessionSort.newest.obs;
  DateTime _now = DateTime.now();

  SessionEntry? get running => entries.firstWhereOrNull((e) => e.session.isRunning);

  bool get isFiltering => query.value.trim().isNotEmpty || range.value != SessionRange.all;

  /// Ended sessions that pass the search and date filter, in the chosen order.
  List<SessionEntry> get visible {
    final text = query.value.trim().toLowerCase();
    final window = _window();
    final list = entries.where((e) => !e.session.isRunning && e.matches(text) &&
        (window == null || (!e.session.start.isBefore(window.start) &&
            e.session.start.isBefore(window.end)))).toList();
    int byStart(SessionEntry a, SessionEntry b) => b.session.start.compareTo(a.session.start);
    list.sort(switch (sort.value) {
      SessionSort.newest => byStart,
      SessionSort.oldest => (a, b) => byStart(b, a),
      SessionSort.highestTotal => (a, b) =>
          b.summary.totalMinor.compareTo(a.summary.totalMinor),
      SessionSort.mostPayments => (a, b) => b.summary.count.compareTo(a.summary.count),
    });
    return list;
  }

  /// Date orders are grouped by month; amount orders read as one ranking.
  List<SessionGroup> get groups {
    final list = visible;
    if (sort.value == SessionSort.highestTotal || sort.value == SessionSort.mostPayments) {
      return list.isEmpty ? [] : [SessionGroup('Ranked', list)];
    }
    final month = DateFormat('MMMM y');
    final groups = <String, List<SessionEntry>>{};
    for (final entry in list) {
      groups.putIfAbsent(month.format(entry.session.start), () => []).add(entry);
    }
    return [for (final MapEntry(:key, :value) in groups.entries) SessionGroup(key, value)];
  }

  SessionOverview get overview {
    final list = visible;
    return (
      sessions: list.length,
      payments: list.fold(0, (sum, e) => sum + e.summary.count),
      totalMinor: list.fold(0, (sum, e) => sum + e.summary.totalMinor),
    );
  }

  DateTimeRange? _window() {
    final today = DateTime(_now.year, _now.month, _now.day);
    final tomorrow = today.add(const Duration(days: 1));
    return switch (range.value) {
      SessionRange.all => null,
      SessionRange.today => DateTimeRange(start: today, end: tomorrow),
      SessionRange.thisWeek => DateTimeRange(
          start: today.subtract(Duration(days: today.weekday - 1)), end: tomorrow),
      SessionRange.thisMonth =>
          DateTimeRange(start: DateTime(_now.year, _now.month), end: tomorrow),
      SessionRange.custom => switch (customRange.value) {
          null => null,
          final picked => DateTimeRange(start: picked.start,
              end: DateTime(picked.end.year, picked.end.month, picked.end.day + 1)),
        },
    };
  }

  /// Keeps sessions that started on any day from [dates].start to [dates].end.
  void pickDates(DateTimeRange dates) {
    customRange.value = dates;
    range.value = SessionRange.custom;
  }

  void clearFilters() {
    query.value = '';
    range.value = SessionRange.all;
    customRange.value = null;
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({DateTime? now}) async {
    _now = now ?? DateTime.now();
    isLoading.value = true;
    try {
      final payments = await _transactions.all();
      entries.assignAll([
        for (final session in await _sessions.all())
          SessionEntry(
            session,
            _analytics.summarize(payments, start: session.start,
                end: session.end ?? _now, useCaptureTime: true),
            (session.end ?? _now).difference(session.start),
            session.captured(payments, _now),
          ),
      ]);
      errorMessage.value = null;
    } on HiveError {
      errorMessage.value = 'Your sessions could not be opened.';
    } on FormatException {
      errorMessage.value = 'Some saved sessions could not be read.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> rename(TrackingSession session, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || session.isRunning) return;
    await _guard(() => _sessions.save(session.rename(trimmed)));
  }

  Future<void> delete(TrackingSession session) async {
    if (session.isRunning) return;
    await _guard(() => _sessions.delete(session.id));
  }

  Future<void> _guard(Future<void> Function() change) async {
    try {
      await change();
      await load(now: _now);
    } on HiveError {
      errorMessage.value = 'This session could not be changed. Try again.';
    }
  }

  /// The running session is managed on the dashboard, so it leads back there.
  Future<void> open(SessionEntry entry) async {
    if (entry.session.isRunning) {
      Get.back<void>();
      return;
    }
    await Get.toNamed<void>(Routes.SESSION_DETAILS, arguments: entry.session);
    await load();
  }
}
