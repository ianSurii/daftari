import '../models/tracking_session.dart';

abstract class SessionRepository {
  /// Newest first.
  Future<List<TrackingSession>> all();
  Future<void> save(TrackingSession session);
  Future<void> delete(String id);
}
