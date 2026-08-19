import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_model.dart';
import '../models/message_model.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection('chats');

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _chats.doc(chatId).collection('messages');

  Future<List<ChatModel>> fetchChats() async {
    final snapshot = await _chats.orderBy('updatedAt', descending: true).get();
    return snapshot.docs.map(ChatModel.fromFirestore).toList();
  }

  Future<ChatModel> createChat({
    required String language,
    required String title,
  }) async {
    final now = DateTime.now();
    final docRef = await _chats.add({
      'language': language,
      'title': title,
      'lastMessage': '',
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });
    final doc = await docRef.get();
    return ChatModel.fromFirestore(doc);
  }

  Future<void> deleteChat(String chatId) async {
    final messagesSnapshot = await _messages(chatId).get();
    final batch = _firestore.batch();
    for (final doc in messagesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_chats.doc(chatId));
    await batch.commit();
  }

  Future<void> updateChat(
    String chatId, {
    String? title,
    String? lastMessage,
    DateTime? updatedAt,
  }) async {
    final data = <String, dynamic>{};
    if (title != null) data['title'] = title;
    if (lastMessage != null) data['lastMessage'] = lastMessage;
    if (updatedAt != null) data['updatedAt'] = Timestamp.fromDate(updatedAt);
    if (data.isEmpty) return;
    await _chats.doc(chatId).update(data);
  }

  Future<List<MessageModel>> fetchMessages(String chatId) async {
    final snapshot = await _messages(
      chatId,
    ).orderBy('timestamp', descending: false).get();
    return snapshot.docs.map(MessageModel.fromFirestore).toList();
  }

  Future<MessageModel> addMessage(
    String chatId, {
    required MessageSender sender,
    required String message,
  }) async {
    final now = DateTime.now();
    final docRef = await _messages(chatId).add({
      'sender': messageSenderToString(sender),
      'message': message,
      'timestamp': Timestamp.fromDate(now),
    });
    final doc = await docRef.get();
    return MessageModel.fromFirestore(doc);
  }
}
