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

class OpeningHours {
  final String open;
  final String close;

  OpeningHours({required this.open, required this.close});

  factory OpeningHours.fromMap(Map<String, dynamic> map) {
    return OpeningHours(
      open: map['open'] as String? ?? '08:00',
      close: map['close'] as String? ?? '22:00',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'open': open,
      'close': close,
    };
  }
}

class Venue {
  final String id;
  final String name;
  final VenueType type;
  final List<String> sport;
  final String address;
  final String city;
  final LocationPoint location;
  final int capacity;
  final double pricePerHour;
  final String contactPhone;
  final Map<String, OpeningHours>? openingHours;
  final List<String> amenities;
  final List<String> photos;
  final String createdBy;
  final DateTime createdAt;
  final bool verified;
  final double rating;
  final int reviewCount;

  Venue({
    required this.id,
    required this.name,
    required this.type,
    required this.sport,
    required this.address,
    required this.city,
    required this.location,
    required this.capacity,
    required this.pricePerHour,
    required this.contactPhone,
    this.openingHours,
    required this.amenities,
    required this.photos,
    required this.createdBy,
    required this.createdAt,
    required this.verified,
    required this.rating,
    required this.reviewCount,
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
      sport: List<String>.from(data['sport'] ?? []),
      address: data['address'] as String? ?? '',
      city: data['city'] as String? ?? 'Kraków',
      location: LocationPoint.fromMap(data['location'] as Map<String, dynamic>? ?? {'latitude': 50.0647, 'longitude': 19.9450}),
      capacity: (data['capacity'] as num?)?.toInt() ?? 10,
      pricePerHour: (data['pricePerHour'] as num?)?.toDouble() ?? 0.0,
      contactPhone: data['contactPhone'] as String? ?? '',
      amenities: List<String>.from(data['amenities'] ?? []),
      photos: List<String>.from(data['photos'] ?? []),
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      verified: data['verified'] as bool? ?? false,
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type.name,
      'sport': sport,
      'address': address,
      'city': city,
      'location': location.toMap(),
      'capacity': capacity,
      'pricePerHour': pricePerHour,
      'contactPhone': contactPhone,
      'amenities': amenities,
      'photos': photos,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'verified': verified,
      'rating': rating,
      'reviewCount': reviewCount,
    };
  }
}