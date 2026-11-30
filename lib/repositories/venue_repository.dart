import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/venue_model.dart';

/// Venues are curated by the owner (Firebase console) and read-only for clients; see firestore.rules.
class VenueRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// All venues sorted by name client-side (shortcut: no city filter/index, fine for one city; add `where city` when expanding).
  Stream<List<Venue>> watchVenues() {
    return _db.collection('venues').snapshots().map((s) {
      final list = s.docs.map(Venue.fromFirestore).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }
}
