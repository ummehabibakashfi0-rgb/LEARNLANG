import 'package:flutter/foundation.dart';

import '../models/chat_model.dart';
import '../services/firestore_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  final FirestoreService _firestoreService;

  List<ChatModel> _chats = [];
  bool _isLoading = false;
  String? _error;
  ChatModel? _selectedChat;

  List<ChatModel> get chats => _chats;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ChatModel? get selectedChat => _selectedChat;

  Future<void> loadChats() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _chats = await _firestoreService.fetchChats();
    } catch (e) {
      _error = 'Failed to load conversations: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ChatModel> createChat(String language) async {
    final chat = await _firestoreService.createChat(
      language: language,
      title: 'New Chat',
    );
    _chats.insert(0, chat);
    notifyListeners();
    return chat;
  }

  Future<void> renameChat(String chatId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    try {
      await _firestoreService.updateChat(chatId, title: trimmed);
      final index = _chats.indexWhere((c) => c.id == chatId);
      if (index != -1) {
        _chats[index] = _chats[index].copyWith(title: trimmed);
      }
      if (_selectedChat?.id == chatId) {
        _selectedChat = _selectedChat!.copyWith(title: trimmed);
      }
      notifyListeners();
    } catch (e) {
      _error = 'Failed to rename conversation: $e';
      notifyListeners();
    }
  }

  Future<void> deleteChat(String chatId) async {
    try {
      await _firestoreService.deleteChat(chatId);
      _chats.removeWhere((chat) => chat.id == chatId);
      if (_selectedChat?.id == chatId) {
        _selectedChat = null;
      }
      notifyListeners();
    } catch (e) {
      _error = 'Failed to delete conversation: $e';
      notifyListeners();
    }
  }

  void selectChat(ChatModel chat) {
    _selectedChat = chat;
    notifyListeners();
  }

  void updateChatLocally(ChatModel chat) {
    final index = _chats.indexWhere((c) => c.id == chat.id);
    if (index != -1) {
      _chats[index] = chat;
    } else {
      _chats.insert(0, chat);
    }
    if (_selectedChat?.id == chat.id) {
      _selectedChat = chat;
    }
    _chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
  }
}
