import 'package:hive/hive.dart';

import '../models/tracking_session.dart';
import 'session_repository.dart';

class HiveSessionRepository implements SessionRepository {
  HiveSessionRepository(this._box);

  final Box<String> _box;

  @override
  Future<List<TrackingSession>> all() async {
    final sessions = _box.values.map(TrackingSession.decode).toList();
    sessions.sort((a, b) => b.start.compareTo(a.start));
    return sessions;
  }

  @override
  Future<void> save(TrackingSession session) =>
      _box.put(session.id, session.encode());

  @override
  Future<void> delete(String id) => _box.delete(id);
}
