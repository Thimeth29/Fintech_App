class OpenAiConfig {
  // Legacy placeholder; the current XAI implementation uses GeminiConfig.
  static const String apiKey = String.fromEnvironment(
    'OPENAI_API_KEY',
    defaultValue: '',
  );

  static const String model = 'gpt-4o-mini';
  static const String chatCompletionsUrl =
      'https://api.openai.com/v1/chat/completions';

  static bool get isConfigured => apiKey.isNotEmpty;
}
