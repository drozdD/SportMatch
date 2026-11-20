import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/venue_model.dart';

abstract class VenueRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Venue>> getVenuesInCity(String city) {
    return _db.collection('venues')
        .where('city', isEqualTo: city)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Venue.fromFirestore(doc))
            .toList());
  }

  Future<void> createVenue(Venue venue) async {
    await _db.collection('venues').add(venue.toMap());
  }

  Future<void> updateVenue(String venueId, Map<String, dynamic> updates) async {
    await _db.collection('venues').doc(venueId).update(updates);
  }

  Future<void> deleteVenue(String venueId) async {
    await _db.collection('venues').doc(venueId).delete();
  }
}