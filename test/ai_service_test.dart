import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_app/models/chat_message_model.dart';
import 'package:my_app/services/ai_service.dart';

void main() {
  test('returns setup guidance without making a request when no key is set',
      () async {
    var requested = false;
    final client = MockClient((_) async {
      requested = true;
      return http.Response('', 500);
    });
    addTearDown(client.close);

    final ai = AiService(apiKey: '', httpClient: client);
    final reply = await ai.ask('What is the CSE ASPI?');

    expect(reply, contains('provide a valid Gemini API key'));
    expect(requested, isFalse);
  });

  test('parses a successful Gemini response through the injected client',
      () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      final requestBody = jsonDecode(request.body) as Map<String, dynamic>;
      final systemInstruction = ((requestBody['systemInstruction']
              as Map<String, dynamic>)['parts'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .first['text'] as String;
      expect(systemInstruction, contains('Financial Explainable AI (XAI)'));
      expect(systemInstruction, contains('Evidence used'));
      expect(systemInstruction, contains('Answer the latest user message first'));
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'The ASPI tracks listed CSE shares.'}
                ]
              }
            }
          ]
        }),
        200,
      );
    });
    addTearDown(client.close);

    final ai = AiService(apiKey: 'test-key', httpClient: client);
    final reply = await ai.ask('What is the CSE ASPI?');

    expect(reply, 'The ASPI tracks listed CSE shares.');
  });

  test('isolates a casual greeting from prior conversation and account context',
      () async {
    final client = MockClient((request) async {
      final requestBody = jsonDecode(request.body) as Map<String, dynamic>;
      final contents = requestBody['contents'] as List<dynamic>;
      expect(contents, hasLength(1));
      expect(
        (contents.last as Map<String, dynamic>)['parts'],
        [
          {'text': 'hello'}
        ],
      );
      expect(
        contents.where((entry) {
          final parts = (entry as Map<String, dynamic>)['parts'] as List<dynamic>;
          return (parts.first as Map<String, dynamic>)['text'] == 'hello';
        }),
        hasLength(1),
      );
      final systemInstruction =
          ((requestBody['systemInstruction'] as Map<String, dynamic>)['parts']
                  as List<dynamic>)
              .cast<Map<String, dynamic>>()
              .first['text'] as String;
      expect(systemInstruction, contains('reply naturally and briefly'));
      expect(systemInstruction, isNot(contains('Private previous account context')));
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Hi! What would you like help understanding today?'}
                ]
              }
            }
          ]
        }),
        200,
      );
    });
    addTearDown(client.close);

    final ai = AiService(
      apiKey: 'test-key',
      httpClient: client,
      financialContext: 'Private previous account context.',
    );
    final reply = await ai.ask(
      'hello',
      history: [
        ChatMessageModel(role: ChatRole.bot, content: 'Welcome to Financial XAI.'),
        ChatMessageModel(role: ChatRole.user, content: 'Compare savings options.'),
        ChatMessageModel(role: ChatRole.bot, content: 'Previous comparison response.'),
        ChatMessageModel(role: ChatRole.user, content: 'hello'),
      ],
    );

    expect(reply, 'Hi! What would you like help understanding today?');
  });
}
