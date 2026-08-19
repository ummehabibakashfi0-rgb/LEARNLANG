import 'package:flutter/foundation.dart';

import '../models/message_model.dart';
import '../services/firestore_service.dart';
import '../services/gemini_service.dart';
import 'chat_provider.dart';

class MessageProvider extends ChangeNotifier {
  MessageProvider({
    FirestoreService? firestoreService,
    GeminiService? geminiService,
  }) : _firestoreService = firestoreService ?? FirestoreService(),
       _geminiService = geminiService ?? GeminiService();

  final FirestoreService _firestoreService;
  final GeminiService _geminiService;

  List<MessageModel> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;
  String? _error;

  String? _lastFailedChatId;
  String? _lastFailedLanguage;
  String? _lastFailedText;

  List<MessageModel> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get error => _error;
  bool get canRetry => _lastFailedText != null;

  Future<void> loadMessages(String chatId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _messages = await _firestoreService.fetchMessages(chatId);
    } catch (e) {
      _error = 'Failed to load messages: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _messages = [];
    _isLoading = false;
    _isSending = false;
    _error = null;
    _lastFailedChatId = null;
    _lastFailedLanguage = null;
    _lastFailedText = null;
  }

  Future<void> retryLastMessage(ChatProvider? chatProvider) async {
    if (_lastFailedChatId == null ||
        _lastFailedLanguage == null ||
        _lastFailedText == null) {
      return;
    }
    await sendMessage(
      _lastFailedChatId!,
      _lastFailedText!,
      _lastFailedLanguage!,
      chatProvider: chatProvider,
      isRetry: true,
    );
  }

  Future<void> sendMessage(
    String chatId,
    String text,
    String language, {
    ChatProvider? chatProvider,
    bool isRetry = false,
  }) async {
    _error = null;
    final wasFirstExchange = _messages.isEmpty;

    if (!isRetry) {
      try {
        final userMessage = await _firestoreService.addMessage(
          chatId,
          sender: MessageSender.user,
          message: text,
        );
        _messages.add(userMessage);
        notifyListeners();
      } catch (e) {
        _error = 'Failed to send message: $e';
        _lastFailedChatId = chatId;
        _lastFailedLanguage = language;
        _lastFailedText = text;
        notifyListeners();
        return;
      }
    }

    _isSending = true;
    notifyListeners();

    try {
      final history = _messages.length > 1
          ? _messages.sublist(0, _messages.length - 1)
          : <MessageModel>[];
      final aiText = await _geminiService.sendMessage(
        language: language,
        history: history,
        newMessage: text,
      );

      final aiMessage = await _firestoreService.addMessage(
        chatId,
        sender: MessageSender.ai,
        message: aiText,
      );
      _messages.add(aiMessage);

      final now = DateTime.now();
      String? newTitle;
      if (wasFirstExchange) {
        newTitle = await _geminiService.generateTitle(
          language: language,
          firstMessage: text,
        );
      }
      await _firestoreService.updateChat(
        chatId,
        title: newTitle,
        lastMessage: aiText,
        updatedAt: now,
      );

      _lastFailedChatId = null;
      _lastFailedLanguage = null;
      _lastFailedText = null;

      final current = chatProvider?.chats.where((c) => c.id == chatId);
      if (chatProvider != null && current != null && current.isNotEmpty) {
        final updated = current.first.copyWith(
          title: newTitle,
          lastMessage: aiText,
          updatedAt: now,
        );
        chatProvider.updateChatLocally(updated);
      }
    } catch (e) {
      _error = 'The AI tutor is unavailable: $e';
      _lastFailedChatId = chatId;
      _lastFailedLanguage = language;
      _lastFailedText = text;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}
