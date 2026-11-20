import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';

enum EventStatus { draft, active, completed, cancelled }

abstract class EventRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Event>> getActiveEvents({
    DateTime? startDate,
    DateTime? endDate,
    String? city,
    String? sport,
  }) {
    var query = _db.collection('events')
        .where('status', isEqualTo: EventStatus.active.name);

    if (startDate != null) {
      query = query.where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
    }
    if (endDate != null) {
      query = query.where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
    }
    if (city != null) {
      query = query.where('city', isEqualTo: city);
    }
    if (sport != null) {
      query = query.where('sport', isEqualTo: sport);
    }

    return query.orderBy('startTime').snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Event.fromFirestore(doc))
            .toList());
  }

  Future<void> createEvent(Event event) async {
    await _db.collection('events').add(event.toMap());
  }

  Future<Event?> getEvent(String eventId) async {
    final doc = await _db.collection('events').doc(eventId).get();
    return doc.exists ? Event.fromFirestore(doc) : null;
  }

  Future<void> updateEvent(String eventId, Map<String, dynamic> updates) async {
    await _db.collection('events').doc(eventId).update(updates);
  }

  Future<void> deleteEvent(String eventId) async {
    await _db.collection('events').doc(eventId).delete();
  }
}