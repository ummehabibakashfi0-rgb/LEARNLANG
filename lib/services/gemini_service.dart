import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../models/language_model.dart';
import '../models/message_model.dart';

class GeminiServiceException implements Exception {
  GeminiServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GeminiService {
  GeminiService({String modelName = 'gemini-3.6-flash'})
    : _model = GenerativeModel(
        model: modelName,
        apiKey: dotenv.env['GEMINI_API_KEY'] ?? (throw StateError(
          'GEMINI_API_KEY is missing. Add it to your .env file.',
        )),
      );

  final GenerativeModel _model;

  static const int _historyLimit = 10;
  static const Duration _timeout = Duration(seconds: 30);

  Future<String> generateText(String prompt) async {
    final response = await _model.generateContent([Content.text(prompt)]);
    return response.text ?? '';
  }

  /// Sends [newMessage] to Gemini with a system-style instruction built from
  /// [language] and the recent conversation [history] (capped to the last
  /// [_historyLimit] messages) as context.
  Future<String> sendMessage({
    required String language,
    required List<MessageModel> history,
    required String newMessage,
  }) async {
    final languageModel = LanguageModel.byDisplayName(language);
    final tutorPrompt =
        languageModel?.tutorPrompt ??
        'Respond as a friendly $language tutor, correcting mistakes gently '
            'and replying primarily in $language with English hints when needed.';

    final recentHistory = history.length > _historyLimit
        ? history.sublist(history.length - _historyLimit)
        : history;

    final buffer = StringBuffer()
      ..writeln(tutorPrompt)
      ..writeln(
        'Keep replies conversational and concise, suitable for a chat app.',
      )
      ..writeln(
        'For every new $language word or phrase you introduce, include an '
        'English translation and a simple phonetic pronunciation guide in '
        'parentheses right after it, e.g. "Me llamo (meh YAH-mo) — My name is".',
      )
      ..writeln(
        'Do not use markdown formatting (no **, *, #, or bullet symbols) '
        'since replies are shown as plain text in the chat UI.',
      );

    if (recentHistory.isNotEmpty) {
      buffer.writeln('\nConversation so far:');
      for (final message in recentHistory) {
        final speaker = message.sender == MessageSender.user
            ? 'Student'
            : 'Tutor';
        buffer.writeln('$speaker: ${message.message}');
      }
    }

    buffer.writeln('\nStudent: $newMessage');
    buffer.writeln('Tutor:');

    try {
      final response = await _model
          .generateContent([Content.text(buffer.toString())])
          .timeout(_timeout);
      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw GeminiServiceException('The tutor had no response. Try again.');
      }
      return text.trim();
    } on GeminiServiceException {
      rethrow;
    } catch (e) {
      throw GeminiServiceException('Failed to reach the AI tutor: $e');
    }
  }

  /// Asks Gemini for a short (~3 word) title summarizing the first exchange.
  Future<String> generateTitle({
    required String language,
    required String firstMessage,
  }) async {
    try {
      final prompt =
          'Give a short, clean title (2-4 words, Title Case, no punctuation, '
          'no quotes, no emoji) that names the topic of a $language '
          'language-practice conversation starting with this student '
          'message: "$firstMessage". If the message has no clear topic '
          '(e.g. just a greeting), use "$language Practice" as the title.';
      final response = await _model
          .generateContent([Content.text(prompt)])
          .timeout(_timeout);
      final text = response.text?.trim();
      if (text == null || text.isEmpty) {
        return _fallbackTitle(firstMessage);
      }
      return text.replaceAll(RegExp(r'["*#]'), '').split('\n').first.trim();
    } catch (_) {
      return _fallbackTitle(firstMessage);
    }
  }

  String _fallbackTitle(String firstMessage) {
    final words = firstMessage.trim().split(RegExp(r'\s+'));
    return words.take(5).join(' ');
  }
}
