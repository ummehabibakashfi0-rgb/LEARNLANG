import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  GeminiService({String modelName = 'gemini-1.5-flash'})
    : _model = GenerativeModel(
        model: modelName,
        apiKey: dotenv.env['GEMINI_API_KEY'] ?? (throw StateError(
          'GEMINI_API_KEY is missing. Add it to your .env file.',
        )),
      );

  final GenerativeModel _model;

  Future<String> generateText(String prompt) async {
    final response = await _model.generateContent([Content.text(prompt)]);
    return response.text ?? '';
  }
}
