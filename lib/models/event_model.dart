import 'package:cloud_firestore/cloud_firestore.dart';
import 'venue_model.dart';

enum EventStatus { draft, active, completed, cancelled }
enum RecurrenceType { weekly, monthly }
enum CostStatus { unpaid, partial, paid }

class CostSharing {
  final double totalCost;
  final double perPerson;
  final Map<String, double> paidBy;
  final CostStatus status;

  CostSharing({
    required this.totalCost,
    required this.perPerson,
    required this.paidBy,
    required this.status,
  });

  factory CostSharing.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return CostSharing(totalCost: 0, perPerson: 0, paidBy: {}, status: CostStatus.unpaid);
    }
    final paidByRaw = map['paidBy'] as Map<String, dynamic>? ?? {};
    return CostSharing(
      totalCost: (map['totalCost'] as num?)?.toDouble() ?? 0.0,
      perPerson: (map['perPerson'] as num?)?.toDouble() ?? 0.0,
      paidBy: paidByRaw.map((k, v) => MapEntry(k, (v as num).toDouble())),
      status: CostStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => CostStatus.unpaid,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalCost': totalCost,
      'perPerson': perPerson,
      'paidBy': paidBy,
      'status': status.name,
    };
  }
}

class RecurrencePattern {
  final RecurrenceType type;
  final int interval;
  final List<int> daysOfWeek;
  final DateTime? endDate;

  RecurrencePattern({
    required this.type,
    this.interval = 1,
    required this.daysOfWeek,
    this.endDate,
  });

  factory RecurrencePattern.fromMap(Map<String, dynamic> map) {
    return RecurrencePattern(
      type: RecurrenceType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => RecurrenceType.weekly,
      ),
      interval: (map['interval'] as num?)?.toInt() ?? 1,
      daysOfWeek: List<int>.from(map['daysOfWeek'] ?? []),
      endDate: (map['endDate'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'interval': interval,
      'daysOfWeek': daysOfWeek,
      if (endDate != null) 'endDate': Timestamp.fromDate(endDate!),
    };
  }
}

class Event {
  final String id;
  final String title;
  final String description;
  final String sport;
  final String organizerId;
  final String organizerName;
  final String? organizerPhoto;
  final String? venueId;
  final String venueName;
  final LocationPoint venueLocation;
  final DateTime startTime;
  final DateTime endTime;
  final int maxParticipants;
  final int minParticipants;
  final int level; // advancement 1-3 (amateur, semi-advanced, advanced); 0 = not set
  final List<String> currentParticipants; // accepted players, organizer included
  final List<String> pendingParticipants; // join requests waiting for the organizer
  final int participantCount;
  final CostSharing costSharing;
  final bool isRecurring;
  final RecurrencePattern? recurrencePattern;
  final EventStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.sport,
    required this.organizerId,
    required this.organizerName,
    this.organizerPhoto,
    this.venueId,
    required this.venueName,
    required this.venueLocation,
    required this.startTime,
    required this.endTime,
    required this.maxParticipants,
    this.minParticipants = 2,
    this.level = 0,
    required this.currentParticipants,
    this.pendingParticipants = const [],
    required this.participantCount,
    required this.costSharing,
    required this.isRecurring,
    this.recurrencePattern,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  static const levelLabels = ['', 'Amator', 'Średniozaawansowany', 'Zaawansowany'];

  bool get isFull => maxParticipants > 0 && participantCount >= maxParticipants;
  bool get hasStarted => !startTime.isAfter(DateTime.now());

  factory Event.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Event(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      sport: data['sport'] as String? ?? '',
      organizerId: data['organizerId'] as String? ?? '',
      organizerName: data['organizerName'] as String? ?? '',
      organizerPhoto: data['organizerPhoto'] as String?,
      venueId: data['venueId'] as String?,
      venueName: data['venueName'] as String? ?? '',
      venueLocation: LocationPoint.fromMap(data['venueLocation'] as Map<String, dynamic>? ?? {'latitude': 50.0647, 'longitude': 19.9450}),
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: (data['endTime'] as Timestamp).toDate(),
      maxParticipants: (data['maxParticipants'] as num?)?.toInt() ?? 10,
      minParticipants: (data['minParticipants'] as num?)?.toInt() ?? 2,
      level: (data['level'] as num?)?.toInt() ?? 0,
      currentParticipants: List<String>.from(data['currentParticipants'] ?? []),
      pendingParticipants: List<String>.from(data['pendingParticipants'] ?? []),
      participantCount: (data['participantCount'] as num?)?.toInt() ?? 0,
      costSharing: CostSharing.fromMap(data['costSharing'] as Map<String, dynamic>?),
      isRecurring: data['isRecurring'] as bool? ?? false,
      recurrencePattern: data['recurrencePattern'] != null
          ? RecurrencePattern.fromMap(data['recurrencePattern'] as Map<String, dynamic>)
          : null,
      status: EventStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => EventStatus.active,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'sport': sport,
      'organizerId': organizerId,
      'organizerName': organizerName,
      'organizerPhoto': organizerPhoto,
      'venueId': venueId,
      'venueName': venueName,
      'venueLocation': venueLocation.toMap(),
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'maxParticipants': maxParticipants,
      'minParticipants': minParticipants,
      'level': level,
      'currentParticipants': currentParticipants,
      'pendingParticipants': pendingParticipants,
      'participantCount': participantCount,
      'costSharing': costSharing.toMap(),
      'isRecurring': isRecurring,
      if (recurrencePattern != null) 'recurrencePattern': recurrencePattern!.toMap(),
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}