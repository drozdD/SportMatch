import 'package:cloud_firestore/cloud_firestore.dart';

enum VenueType { indoor, outdoor, flexible }

extension VenueTypeLabel on VenueType {
  String get label => switch (this) {
        VenueType.indoor => 'Hala / wnętrze',
        VenueType.outdoor => 'Na zewnątrz',
        VenueType.flexible => 'Dowolne miejsce',
      };
}

class LocationPoint {
  final double latitude;
  final double longitude;

  LocationPoint({required this.latitude, required this.longitude});

  factory LocationPoint.fromMap(Map<String, dynamic> map) {
    return LocationPoint(
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

/// A curated, read-only location (loaded by the owner via the Firebase console).
/// Only used to pick an event location; there is no venue detail screen.
class Venue {
  final String id;
  final String name;
  final VenueType type;
  final String address;
  final String city;
  final LocationPoint location;
  final List<String> photos;

  Venue({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.city,
    required this.location,
    required this.photos,
  });

  factory Venue.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Venue(
      id: doc.id,
      name: data['name'] as String? ?? '',
      type: VenueType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => VenueType.flexible,
      ),
      address: data['address'] as String? ?? '',
      city: data['city'] as String? ?? 'Kraków',
      location: LocationPoint.fromMap(data['location'] as Map<String, dynamic>? ?? {'latitude': 50.0647, 'longitude': 19.9450}),
      photos: List<String>.from(data['photos'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type.name,
      'address': address,
      'city': city,
      'location': location.toMap(),
      'photos': photos,
    };
  }
}
