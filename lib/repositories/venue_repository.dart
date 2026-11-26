import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/venue_model.dart';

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

  Future<void> createVenue(Venue venue) async {
    await _db.collection('venues').add(venue.toMap());
  }

  Future<void> updateVenue(String venueId, Map<String, dynamic> updates) async {
    await _db.collection('venues').doc(venueId).update(updates);
  }

  Future<void> deleteVenue(String venueId) async {
    await _db.collection('venues').doc(venueId).delete();
  }

  /// Debug helper: writes sample Kraków venues when the collection is empty.
  Future<void> seedIfEmpty() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final existing = await _db.collection('venues').limit(1).get();
    if (existing.docs.isNotEmpty) return;
    Venue v(String name, VenueType type, List<String> sport, String address, double lat, double lng,
            int capacity, double price, List<String> amenities) =>
        Venue(
          id: '',
          name: name,
          type: type,
          sport: sport,
          address: address,
          city: 'Kraków',
          location: LocationPoint(latitude: lat, longitude: lng),
          capacity: capacity,
          pricePerHour: price,
          contactPhone: '',
          amenities: amenities,
          photos: const [],
          createdBy: uid,
          createdAt: DateTime.now(),
          verified: false,
          rating: 0,
          reviewCount: 0,
        );
    final venues = [
      v('Hala Orlik', VenueType.indoor, ['basketball', 'volleyball'], 'ul. Kalinowszczyzna 10, Kraków', 50.0617, 19.9372, 10, 150, ['parking', 'szatnia']),
      v('Boisko Orlinka', VenueType.outdoor, ['football'], 'ul. Kopernika 35, Kraków', 50.0593, 19.9521, 22, 100, ['prysznic']),
      v('Park Jordana - trasa biegowa', VenueType.flexible, ['running'], 'Park Jordana, Kraków', 50.0547, 19.9456, 50, 0, []),
      v('Błonia Krakowskie', VenueType.outdoor, ['running', 'football', 'cycling'], 'Błonia, Kraków', 50.0614, 19.9112, 100, 0, []),
      v('Bulwary Wiślane', VenueType.outdoor, ['running', 'cycling'], 'Bulwar Czerwieński, Kraków', 50.0540, 19.9305, 100, 0, []),
      v('Kraków Arena', VenueType.indoor, ['basketball', 'volleyball'], 'ul. Stanisława Lema 7, Kraków', 50.0675, 20.0276, 20, 400, ['parking', 'szatnia']),
      v('Zakrzówek', VenueType.outdoor, ['climbing', 'running'], 'ul. Zakrzówek, Kraków', 50.0417, 19.9265, 30, 0, []),
      v('Korty Cracovii', VenueType.outdoor, ['tennis'], 'ul. Kałuży 1, Kraków', 50.0634, 19.9245, 4, 60, ['szatnia']),
    ];
    final batch = _db.batch();
    for (final venue in venues) {
      batch.set(_db.collection('venues').doc(), venue.toMap());
    }
    await batch.commit();
  }
}
