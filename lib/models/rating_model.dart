import 'package:cloud_firestore/cloud_firestore.dart';

enum RatingType { organizerToPlayer, playerToOrganizer }

class Rating {
  final String id;
  final String eventId;
  final String fromUserId;
  final String toUserId;
  final RatingType type;
  final int score; // 1-5
  final String? comment;
  final DateTime createdAt;

  Rating({
    required this.id,
    required this.eventId,
    required this.fromUserId,
    required this.toUserId,
    required this.type,
    required this.score,
    this.comment,
    required this.createdAt,
  });

  factory Rating.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Rating(
      id: doc.id,
      eventId: data['eventId'] as String? ?? '',
      fromUserId: data['fromUserId'] as String? ?? '',
      toUserId: data['toUserId'] as String? ?? '',
      type: data['type'] == 'organizer_to_player'
          ? RatingType.organizerToPlayer
          : RatingType.playerToOrganizer,
      score: (data['score'] as num?)?.toInt() ?? 5,
      comment: data['comment'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'eventId': eventId,
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'type': type == RatingType.organizerToPlayer ? 'organizer_to_player' : 'player_to_organizer',
      'score': score,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}