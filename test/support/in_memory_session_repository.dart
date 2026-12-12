import 'package:daftari/app/data/models/tracking_session.dart';
import 'package:daftari/app/data/repositories/session_repository.dart';

class InMemorySessionRepository implements SessionRepository {
  final records = <String, TrackingSession>{};
  @override
  Future<List<TrackingSession>> all() async =>
      records.values.toList()..sort((a, b) => b.start.compareTo(a.start));
  @override
  Future<void> save(TrackingSession session) async =>
      records[session.id] = session;
  @override
  Future<void> delete(String id) async => records.remove(id);
}
