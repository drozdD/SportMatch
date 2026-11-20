import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  final String id;
  final String eventId;
  final String senderId;
  final String senderName;
  final String senderPhoto;
  final String content;
  final String type; // 'text'
  final DateTime createdAt;

  Message({
    required this.id,
    required this.eventId,
    required this.senderId,
    required this.senderName,
    required this.senderPhoto,
    required this.content,
    this.type = 'text',
    required this.createdAt,
  });

  factory Message.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Message(
      id: doc.id,
      eventId: data['eventId'] as String? ?? '',
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? '',
      senderPhoto: data['senderPhoto'] as String? ?? '',
      content: data['content'] as String? ?? '',
      type: data['type'] as String? ?? 'text',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'eventId': eventId,
      'senderId': senderId,
      'senderName': senderName,
      'senderPhoto': senderPhoto,
      'content': content,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}