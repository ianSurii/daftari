import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:daftari/app/data/models/tracking_session.dart';
import 'package:daftari/app/data/repositories/hive_session_repository.dart';
import 'package:daftari/app/data/services/transaction_period.dart';

void main() {
  final start = DateTime(2026, 12, 12, 20, 31);
  final end = DateTime(2026, 12, 12, 21, 10);

  test('an unnamed session is labelled by its time range', () {
    final running = TrackingSession(id: 's1', start: start);
    expect(running.isRunning, isTrue);
    expect(running.label, 'Since 8:31 PM');
    expect(running.finish(end).label, '8:31 PM – 9:10 PM');
    expect(running.finish(end, name: '   ').name, isNull);
    expect(running.finish(end, name: ' Market day ').label, 'Market day');
  });

  test('a session spanning days shows the dates in its label', () {
    final ended = TrackingSession(
      id: 's1',
      start: start,
    ).finish(DateTime(2026, 12, 13, 9, 5));
    expect(ended.label, '12 Dec, 8:31 PM – 13 Dec, 9:05 AM');
  });

  test('an ended session resolves to its fixed window and survives JSON', () {
    final ended = TrackingSession(
      id: 's1',
      start: start,
    ).finish(end, name: 'Stall');
    final period = TransactionPeriod.fromJson(ended.period.toJson());
    expect(period.preset, PeriodPreset.session);
    expect(period.label, 'Stall');
    final window = period.resolve(DateTime(2027));
    expect(window.start, start);
    expect(window.end, end);
    expect(
      TrackingSession(id: 's2', start: start).period.preset,
      PeriodPreset.sinceNow,
    );
  });

  test('hive keeps sessions encrypted and lists the newest first', () async {
    final directory = await Directory.systemTemp.createTemp('daftari-sessions-');
    Hive.init(directory.path);
    final box = await Hive.openBox<String>(
      'sessions',
      encryptionCipher: HiveAesCipher(List<int>.filled(32, 3)),
    );
    addTearDown(() async {
      await box.close();
      await directory.delete(recursive: true);
    });
    final repository = HiveSessionRepository(box);
    final older = TrackingSession(id: 'a', start: start).finish(end);
    final newer = TrackingSession(id: 'b', start: end);
    await repository.save(older);
    await repository.save(newer);
    await repository.save(
      newer.finish(DateTime(2026, 12, 12, 22), name: 'Late'),
    );
    final all = await repository.all();
    expect(all.map((s) => s.id), ['b', 'a']);
    expect(all.first.name, 'Late');
    expect(all.last.end, end);
  });
}
