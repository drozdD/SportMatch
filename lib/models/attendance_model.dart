import 'package:cloud_firestore/cloud_firestore.dart';

enum AttendanceStatus { registered, attended, noShow, cancelled }

class Attendance {
  final String id;
  final String eventId;
  final String userId;
  final AttendanceStatus status;
  final DateTime joinedAt;
  final DateTime? attendedAt;
  final bool ratingGiven;

  Attendance({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.status,
    required this.joinedAt,
    this.attendedAt,
    this.ratingGiven = false,
  });

  factory Attendance.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Attendance(
      id: doc.id,
      eventId: data['eventId'] as String? ?? '',
      userId: data['userId'] as String? ?? '',
      status: AttendanceStatus.values.firstWhere(
        (e) => e.name == data['status'] || _statusFromString(data['status'] as String?) == e,
        orElse: () => AttendanceStatus.registered,
      ),
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      attendedAt: (data['attendedAt'] as Timestamp?)?.toDate(),
      ratingGiven: data['ratingGiven'] as bool? ?? false,
    );
  }

  static AttendanceStatus _statusFromString(String? statusStr) {
    switch (statusStr) {
      case 'no_show':
        return AttendanceStatus.noShow;
      case 'attended':
        return AttendanceStatus.attended;
      case 'cancelled':
        return AttendanceStatus.cancelled;
      default:
        return AttendanceStatus.registered;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'eventId': eventId,
      'userId': userId,
      'status': status == AttendanceStatus.noShow ? 'no_show' : status.name,
      'joinedAt': Timestamp.fromDate(joinedAt),
      if (attendedAt != null) 'attendedAt': Timestamp.fromDate(attendedAt!),
      'ratingGiven': ratingGiven,
    };
  }
}