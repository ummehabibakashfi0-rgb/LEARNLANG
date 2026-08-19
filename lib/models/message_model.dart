import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageSender { user, ai }

MessageSender messageSenderFromString(String value) {
  return value == 'ai' ? MessageSender.ai : MessageSender.user;
}

String messageSenderToString(MessageSender sender) {
  return sender == MessageSender.ai ? 'ai' : 'user';
}

class MessageModel {
  MessageModel({
    required this.id,
    required this.sender,
    required this.message,
    required this.timestamp,
  });

  final String id;
  final MessageSender sender;
  final String message;
  final DateTime timestamp;

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MessageModel(
      id: doc.id,
      sender: messageSenderFromString(data['sender'] as String? ?? 'user'),
      message: data['message'] as String? ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sender': messageSenderToString(sender),
      'message': message,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
