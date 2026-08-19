class LanguageModel {
  const LanguageModel({
    required this.code,
    required this.displayName,
    required this.flagEmoji,
    required this.tutorPrompt,
  });

  final String code;
  final String displayName;
  final String flagEmoji;
  final String tutorPrompt;

  static const List<LanguageModel> all = [
    LanguageModel(
      code: 'es',
      displayName: 'Spanish',
      flagEmoji: '🇪🇸',
      tutorPrompt:
          'Respond as a friendly Spanish tutor, correcting mistakes gently '
          'and replying primarily in Spanish with English hints when needed.',
    ),
    LanguageModel(
      code: 'fr',
      displayName: 'French',
      flagEmoji: '🇫🇷',
      tutorPrompt:
          'Respond as a friendly French tutor, correcting mistakes gently '
          'and replying primarily in French with English hints when needed.',
    ),
    LanguageModel(
      code: 'de',
      displayName: 'German',
      flagEmoji: '🇩🇪',
      tutorPrompt:
          'Respond as a friendly German tutor, correcting mistakes gently '
          'and replying primarily in German with English hints when needed.',
    ),
    LanguageModel(
      code: 'ja',
      displayName: 'Japanese',
      flagEmoji: '🇯🇵',
      tutorPrompt:
          'Respond as a friendly Japanese tutor, correcting mistakes gently '
          'and replying primarily in Japanese with English hints when needed.',
    ),
    LanguageModel(
      code: 'ko',
      displayName: 'Korean',
      flagEmoji: '🇰🇷',
      tutorPrompt:
          'Respond as a friendly Korean tutor, correcting mistakes gently '
          'and replying primarily in Korean with English hints when needed.',
    ),
    LanguageModel(
      code: 'it',
      displayName: 'Italian',
      flagEmoji: '🇮🇹',
      tutorPrompt:
          'Respond as a friendly Italian tutor, correcting mistakes gently '
          'and replying primarily in Italian with English hints when needed.',
    ),
    LanguageModel(
      code: 'pt',
      displayName: 'Portuguese',
      flagEmoji: '🇵🇹',
      tutorPrompt:
          'Respond as a friendly Portuguese tutor, correcting mistakes gently '
          'and replying primarily in Portuguese with English hints when needed.',
    ),
    LanguageModel(
      code: 'zh',
      displayName: 'Mandarin Chinese',
      flagEmoji: '🇨🇳',
      tutorPrompt:
          'Respond as a friendly Mandarin Chinese tutor, correcting mistakes '
          'gently and replying primarily in Mandarin Chinese with English '
          'hints when needed.',
    ),
    LanguageModel(
      code: 'bn',
      displayName: 'Bengali',
      flagEmoji: '🇧🇩',
      tutorPrompt:
          'Respond as a friendly Bengali tutor, correcting mistakes gently '
          'and replying primarily in Bengali with English hints when needed.',
    ),
    LanguageModel(
      code: 'ar',
      displayName: 'Arabic',
      flagEmoji: '🇸🇦',
      tutorPrompt:
          'Respond as a friendly Arabic tutor, correcting mistakes gently '
          'and replying primarily in Arabic with English hints when needed.',
    ),
  ];

  static LanguageModel? byDisplayName(String displayName) {
    for (final language in all) {
      if (language.displayName == displayName) return language;
    }
    return null;
  }
}
