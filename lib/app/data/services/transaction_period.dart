enum PeriodPreset {
  last30Minutes,
  lastHour,
  last6Hours,
  last24Hours,
  last7Days,
  last30Days,
  today,
  thisWeek,
  thisMonth,
  allTime,
  customDuration,
  customDates,
  sinceNow,
  session,
}

class TransactionPeriod {
  const TransactionPeriod._({
    required this.preset,
    this.duration,
    this.customStart,
    this.customEnd,
    this.name,
  });

  factory TransactionPeriod.preset(PeriodPreset preset) {
    if (preset == PeriodPreset.customDuration ||
        preset == PeriodPreset.customDates ||
        preset == PeriodPreset.sinceNow ||
        preset == PeriodPreset.session) {
      throw ArgumentError.value(preset, 'preset', 'Requires custom values.');
    }
    return TransactionPeriod._(preset: preset);
  }

  factory TransactionPeriod.customDuration(Duration duration) {
    if (duration <= Duration.zero) {
      throw ArgumentError.value(duration, 'duration', 'Must be positive.');
    }
    return TransactionPeriod._(
      preset: PeriodPreset.customDuration,
      duration: duration,
    );
  }

  factory TransactionPeriod.customDates(DateTime start, DateTime end) {
    if (end.isBefore(start)) {
      throw ArgumentError('The end date must not be before the start date.');
    }

    return TransactionPeriod._(
      preset: PeriodPreset.customDates,
      customStart: start,
      customEnd: end,
    );
  }

  factory TransactionPeriod.since(DateTime start) => TransactionPeriod._(
    preset: PeriodPreset.sinceNow,
    customStart: start,
  );

  /// A finished "From now" session, counted by capture time like [since].
  factory TransactionPeriod.session(DateTime start, DateTime end, String name) {
    if (end.isBefore(start)) {
      throw ArgumentError('A session cannot end before it starts.');
    }
    return TransactionPeriod._(
      preset: PeriodPreset.session,
      customStart: start,
      customEnd: end,
      name: name,
    );
  }

  /// Restores a period saved by [toJson]; throws [FormatException] if invalid.
  factory TransactionPeriod.fromJson(Map<Object?, Object?> json) {
    final preset = PeriodPreset.values.where((p) => p.name == json['preset']).firstOrNull;
    DateTime? time(String key) => switch (json[key]) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    };
    final start = time('startMs');
    final end = time('endMs');
    final durationMs = json['durationMs'];
    try {
      return switch (preset) {
        null => throw const FormatException('Unknown tracking period.'),
        PeriodPreset.sinceNow when start != null => TransactionPeriod.since(start),
        PeriodPreset.customDates when start != null && end != null =>
          TransactionPeriod.customDates(start, end),
        PeriodPreset.session when start != null && end != null =>
          TransactionPeriod.session(start, end, json['label'] as String? ?? 'Session'),
        PeriodPreset.customDuration when durationMs is int =>
          TransactionPeriod.customDuration(Duration(milliseconds: durationMs)),
        PeriodPreset.sinceNow || PeriodPreset.customDates ||
        PeriodPreset.customDuration || PeriodPreset.session =>
          throw const FormatException('Incomplete tracking period.'),
        _ => TransactionPeriod.preset(preset),
      };
    } on ArgumentError {
      throw const FormatException('Invalid tracking period.');
    }
  }

  final PeriodPreset preset;
  final Duration? duration;
  final DateTime? customStart;
  final DateTime? customEnd;
  final String? name;

  /// Session periods count payments by when Daftari captured them.
  bool get usesCaptureTime =>
      preset == PeriodPreset.sinceNow || preset == PeriodPreset.session;

  /// Rolling periods carry their length so Android can resolve them alone.
  Duration? get _rollingLength => switch (preset) {
    PeriodPreset.last30Minutes => const Duration(minutes: 30),
    PeriodPreset.lastHour => const Duration(hours: 1),
    PeriodPreset.last6Hours => const Duration(hours: 6),
    PeriodPreset.last24Hours => const Duration(hours: 24),
    PeriodPreset.last7Days => const Duration(days: 7),
    PeriodPreset.last30Days => const Duration(days: 30),
    PeriodPreset.customDuration => duration,
    _ => null,
  };

  Map<String, Object> toJson() => {
    'preset': preset.name,
    'label': label,
    if (_rollingLength case final length?) 'durationMs': length.inMilliseconds,
    if (customStart case final start?) 'startMs': start.millisecondsSinceEpoch,
    if (customEnd case final end?) 'endMs': end.millisecondsSinceEpoch,
  };

  String get label => switch (preset) {
    PeriodPreset.last30Minutes => '30 min',
    PeriodPreset.lastHour => '1 hour',
    PeriodPreset.last6Hours => '6 hours',
    PeriodPreset.last24Hours => '24 hours',
    PeriodPreset.last7Days => '7 days',
    PeriodPreset.last30Days => '30 days',
    PeriodPreset.today => 'Today',
    PeriodPreset.thisWeek => 'This week',
    PeriodPreset.thisMonth => 'This month',
    PeriodPreset.allTime => 'All time',
    PeriodPreset.customDuration =>
      '${duration!.inHours}h ${duration!.inMinutes.remainder(60)}m',
    PeriodPreset.customDates => 'Date range',
    PeriodPreset.sinceNow => 'From now',
    PeriodPreset.session => name!,
  };

  PeriodWindow resolve(DateTime now) {
    if (preset == PeriodPreset.sinceNow) {
      return PeriodWindow(start: customStart!, end: now);
    }
    if (preset == PeriodPreset.customDates || preset == PeriodPreset.session) {
      return PeriodWindow(start: customStart!, end: customEnd!);
    }

    if (_rollingLength case final length?) {
      return PeriodWindow(start: now.subtract(length), end: now);
    }

    final start = switch (preset) {
      PeriodPreset.today => DateTime(now.year, now.month, now.day),
      PeriodPreset.thisWeek => DateTime(
        now.year,
        now.month,
        now.day - (now.weekday - 1),
      ),
      PeriodPreset.thisMonth => DateTime(now.year, now.month),
      PeriodPreset.allTime => DateTime.fromMillisecondsSinceEpoch(0),
      _ => throw StateError('Custom period requires explicit values.'),
    };
    return PeriodWindow(start: start, end: now);
  }
}

class PeriodWindow {
  const PeriodWindow({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}
