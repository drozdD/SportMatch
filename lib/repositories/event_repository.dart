import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';

/// Joining is a request the organizer accepts: pendingParticipants -> currentParticipants.
/// Every membership change runs in a transaction so participantCount always equals currentParticipants.length.
class EventRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String id) => _db.collection('events').doc(id);

  /// Active events only; past ones are filtered by the caller (no orderBy, so no composite index is needed).
  Stream<List<Event>> watchActiveEvents() {
    return _db
        .collection('events')
        .where('status', isEqualTo: EventStatus.active.name)
        .snapshots()
        .map((s) => s.docs.map(Event.fromFirestore).toList());
  }

  Stream<Event?> watchEvent(String id) => _doc(id).snapshots().map((s) => s.exists ? Event.fromFirestore(s) : null);

  Future<String> createEvent(Event event) async => (await _db.collection('events').add(event.toMap())).id;

  Future<void> deleteEvent(String id) => _doc(id).delete();

  Future<void> updateTexts(String id, {required String title, required String description}) =>
      _doc(id).update({'title': title, 'description': description, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> requestJoin(String id, String uid) => _change(id, (e, cur, pend) {
        if (!cur.contains(uid) && !pend.contains(uid)) pend.add(uid);
      });
  Future<void> cancelRequest(String id, String uid) => _change(id, (e, cur, pend) => pend.remove(uid));
  Future<void> reject(String id, String uid) => cancelRequest(id, uid);
  Future<void> leave(String id, String uid) => _change(id, (e, cur, pend) => cur.remove(uid));
  Future<void> removePlayer(String id, String uid) => leave(id, uid);

  /// Throws [StateError] when the event is full.
  Future<void> accept(String id, String uid) => _change(id, (e, cur, pend) {
        if (e.isFull) throw StateError('Brak wolnych miejsc');
        pend.remove(uid);
        if (!cur.contains(uid)) cur.add(uid);
      });

  Future<void> _change(String id, void Function(Event e, List<String> cur, List<String> pend) mutate) {
    return _db.runTransaction((tx) async {
      final snap = await tx.get(_doc(id));
      if (!snap.exists) throw StateError('Wydarzenie nie istnieje');
      final e = Event.fromFirestore(snap);
      final cur = [...e.currentParticipants];
      final pend = [...e.pendingParticipants];
      mutate(e, cur, pend);
      tx.update(snap.reference, {
        'currentParticipants': cur,
        'pendingParticipants': pend,
        'participantCount': cur.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
