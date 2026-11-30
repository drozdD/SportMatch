import 'package:cloud_firestore/cloud_firestore.dart';

class UserRating {
  final double asOrganizer;
  final double asPlayer;
  final int totalRatings;

  const UserRating({this.asOrganizer = 0, this.asPlayer = 0, this.totalRatings = 0});

  factory UserRating.fromMap(Map<String, dynamic> map) {
    return UserRating(
      asOrganizer: (map['asOrganizer'] as num?)?.toDouble() ?? 0,
      asPlayer: (map['asPlayer'] as num?)?.toDouble() ?? 0,
      totalRatings: (map['totalRatings'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'asOrganizer': asOrganizer,
        'asPlayer': asPlayer,
        'totalRatings': totalRatings,
      };
}

class UserStats {
  final int eventsOrganized;
  final int eventsJoined;
  final int noShows;
  final double joinRate;

  const UserStats({this.eventsOrganized = 0, this.eventsJoined = 0, this.noShows = 0, this.joinRate = 0});

  factory UserStats.fromMap(Map<String, dynamic> map) {
    return UserStats(
      eventsOrganized: (map['eventsOrganized'] as num?)?.toInt() ?? 0,
      eventsJoined: (map['eventsJoined'] as num?)?.toInt() ?? 0,
      noShows: (map['noShows'] as num?)?.toInt() ?? 0,
      joinRate: (map['joinRate'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'eventsOrganized': eventsOrganized,
        'eventsJoined': eventsJoined,
        'noShows': noShows,
        'joinRate': joinRate,
      };
}

/// Named AppUser to avoid clashing with firebase_auth's User.
/// Everyone is both player and organizer, so there is no role field.
class AppUser {
  final String uid;
  final String displayName;
  final String email;
  final String photoURL;
  final String gender; // 'male' | 'female' | 'other'
  final int age;
  final List<String> sports; // predefined ids (AppConstants.sports) or free text
  final DateTime createdAt;
  final DateTime lastActive;
  final UserRating rating;
  final UserStats stats;
  /// Mirrors Firebase Auth emailVerified (Google accounts are always verified); only verified users may add venues/events.
  final bool verified;
  /// Ids of events the user bookmarked ("interested"); read by the future "my events" screen.
  final List<String> interestedEvents;

  AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoURL = '',
    this.gender = 'other',
    this.age = 0,
    this.sports = const [],
    required this.createdAt,
    required this.lastActive,
    this.rating = const UserRating(),
    this.stats = const UserStats(),
    this.verified = false,
    this.interestedEvents = const [],
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      displayName: data['displayName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      photoURL: data['photoURL'] as String? ?? '',
      gender: data['gender'] as String? ?? 'other',
      age: (data['age'] as num?)?.toInt() ?? 0,
      sports: List<String>.from(data['sports'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastActive: (data['lastActive'] as Timestamp?)?.toDate() ?? DateTime.now(),
      rating: UserRating.fromMap(data['rating'] as Map<String, dynamic>? ?? {}),
      stats: UserStats.fromMap(data['stats'] as Map<String, dynamic>? ?? {}),
      verified: data['verified'] as bool? ?? false,
      interestedEvents: List<String>.from(data['interestedEvents'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'photoURL': photoURL,
      'gender': gender,
      'age': age,
      'sports': sports,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastActive': Timestamp.fromDate(lastActive),
      'rating': rating.toMap(),
      'stats': stats.toMap(),
      'verified': verified,
      'interestedEvents': interestedEvents,
    };
  }
}
