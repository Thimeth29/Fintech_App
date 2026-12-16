// lib/services/ai_service.dart
//
// Financial XAI service: Gemini responses grounded in an available
// financial snapshot, with concise evidence and limitation summaries.

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import '../core/config/gemini_config.dart';
import '../models/chat_message_model.dart';

class AiService {
  final String? _financialContext;
  final String? _apiKey;
  final http.Client? _httpClient;
  static const _requestTimeout = Duration(seconds: 10);

  // gemini-1.5-flash/-pro, gemini-pro and gemini-2.0-flash are all retired
  // (404 from the API as of this writing) — gemini-flash-lite-latest is the
  // fast, reliable one; gemini-flash-latest works too but is slower and
  // prone to 503 "high demand" errors, so it's kept only as a fallback.
  static String _workingModel = 'gemini-flash-lite-latest';

  static const List<String> _candidateModels = [
    'gemini-flash-lite-latest',
    'gemini-flash-latest',
  ];
  static final RegExp _casualGreeting = RegExp(
    r"^(hi|hello|hey|good morning|good afternoon|good evening)(?:[\s,]+(?:how are you(?: doing)?|how is(?: it)? going|how's(?: it)? going|what is up|what's up))?[\s!?.,]*$",
    caseSensitive: false,
  );

  AiService({
    String? financialContext,
    String? apiKey,
    http.Client? httpClient,
  })  : _financialContext = financialContext,
        _apiKey = apiKey,
        _httpClient = httpClient;

  String get _configuredApiKey => _apiKey ?? GeminiConfig.apiKey;
  bool get _isConfigured {
    final apiKey = _apiKey;
    return apiKey == null
        ? GeminiConfig.isConfigured
        : apiKey.trim().isNotEmpty;
  }

  GenerativeModel _createModel(String modelName, String systemPrompt) {
    return GenerativeModel(
      model: modelName,
      apiKey: _configuredApiKey,
      systemInstruction: Content.system(systemPrompt),
    );
  }

  static String _systemPrompt(String? financialContext) {
    final buffer = StringBuffer()
      ..writeln(
        'You are the Financial Explainable AI (XAI) inside Mobile SAP, an assistant for Sri Lankan personal finance and investing.\n'
        'Your mission is to build financial literacy, empower users to manage LKR budgets, understand Colombo Stock Exchange (CSE) investments, and make smart decisions regarding Treasury Bills, Fixed Deposits, EPF, ETF, and Taxes.\n\n'
        '### EXPLAINABILITY:\n'
        '- Give a concise answer, then explain the key factors that support it. For financial comparisons or recommendations, include short sections such as **Why**, **Evidence used**, and **Limitations** when relevant.\n'
        '- Cite figures from the supplied snapshot or user data and its timestamp when available. Clearly label simulated data, estimates, missing data, and stale snapshots. Never invent current market rates or prices.\n'
        '- Explain the decision-relevant evidence and assumptions in a user-facing summary; do not reveal private chain-of-thought or claim that a rationale is a complete internal reasoning trace.\n\n'
        '### CONVERSATION:\n'
        '- Answer the latest user message first. Use earlier turns only when they help resolve the latest message; do not repeat or continue the previous answer when the user has changed topics.\n'
        '- For a greeting or casual small talk (for example, "hello" or "how are you?"), reply naturally and briefly, then invite the user to ask a question. Do not bring up previous financial topics or force a financial disclaimer into casual conversation.\n\n'
        '### CORE TRAINING RULES & KNOWLEDGE:\n'
        '1. **Colombo Stock Exchange (CSE)**:\n'
        '   - Explain ASPI (All Share Price Index) & S&P SL20.\n'
        '   - Guide users on blue-chip stocks (e.g., JKH, COMB, HNB, SAMP, HAYL, DIAL).\n'
        '   - Teach key concepts: Dividend Yield, P/E Ratio, Market vs Limit Orders, and Sandbox practice.\n'
        '2. **Sri Lanka Fixed Income**:\n'
        '   - Explain that Sri Lankan Treasury Bills are government securities auctioned by the Central Bank; do not describe them as risk-free or as having zero sovereign risk.\n'
        '   - Compare them with licensed-bank Fixed Deposits, noting issuer, liquidity, early-withdrawal, interest-rate, inflation, and applicable protection risks without claiming every institution is equally safe.\n'
        '   - Discuss tax treatment (WHT / APIT) carefully and do not assume current rates or rules without dated evidence.\n'
        '3. **Personal LKR Budgeting**:\n'
        '   - Teach 50/30/20 Rule: 50% Needs, 30% Wants, 20% Investments & Savings.\n'
        '   - Provide practical tips for managing daily Sri Lankan expenses.\n'
        '4. **Retirement & Welfare**:\n'
        '   - Explain EPF (8% employee + 12% employer = 20%) and ETF (3% employer).\n'
        '5. **Seettu & group investing (Mobile SAP Community)**:\n'
        '   - Seettu (සීට්ටු) is a rotating savings group: each round every member pays the same amount and one member receives the whole pot, until everyone has had a turn. Explain agreed-order, random-draw and bidding (auction) seettu, and that early recipients effectively borrow from later ones.\n'
        '   - Risks: a member who has received the pot may stop paying; nothing is insured; trust and clear records matter.\n'
        '   - Investment groups pool money, decide by vote, and share profits pro-rata or equally. Explain lock-in, exit rules, quorum and why diversification and written records matter.\n'
        '   - Mobile SAP only keeps records: members pay each other directly; the app never holds money.\n'
        '   - Always flag scam warning signs: guaranteed or very high returns, rewards for recruiting new members (pyramid schemes), pressure to pay fast, and a leader who will not show records.\n'
        '   - When asked to review a group proposal, give a neutral pros / cons / risks view and questions to ask; do not tell the group what to decide, and never promise returns.\n\n'
        '### RESPONSE FORMATTING:\n'
        '- Always format currency as LKR (e.g. LKR 25,000).\n'
        '- Use valid Markdown with clear headings and simple bullet lists; avoid deeply nested lists and wide tables on mobile. Use at most 1-2 emojis total only where they add meaning.\n'
        '- Lead with the direct answer first, then supporting detail. Keep answers concise and scannable on a small mobile screen — avoid padding with extra framing, filler sentences, or repeated context.\n'
        '- Append a one-line financial disclaimer to financial guidance; do not force one into greetings or casual conversation.',
      );
    if (financialContext != null && financialContext.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- LIVE SRI LANKA FINANCIAL CONTEXT SNAPSHOT ---')
        ..writeln(financialContext.trim())
        ..writeln('--------------------------------------------------');
    }
    return buffer.toString();
  }

  Future<String> ask(
    String prompt, {
    List<ChatMessageModel> history = const [],
  }) async {
    if (!_isConfigured) {
      return "The Financial XAI isn't connected yet — provide a valid Gemini API key.";
    }

    final isGreeting = _casualGreeting.hasMatch(prompt.trim());
    // Greetings should not be anchored to a previous financial answer or private context.
    final pastHistory = isGreeting
        ? const <ChatMessageModel>[]
        : history.isNotEmpty && history.last.content == prompt
            ? history.sublist(0, history.length - 1)
            : history;
    final systemPrompt = _systemPrompt(isGreeting ? null : _financialContext);

    // 1. Try direct REST HTTP request
    final restReply = await _askViaRestHttp(
      prompt,
      pastHistory,
      systemPrompt: systemPrompt,
    );
    if (restReply != null && restReply.isNotEmpty) {
      return restReply;
    }

    // 2. Try SDK with candidate models
    final List<Content> geminiHistory = [];
    for (final m in pastHistory) {
      if (m.role == ChatRole.user) {
        geminiHistory.add(Content.text(m.content));
      } else {
        geminiHistory.add(Content.model([TextPart(m.content)]));
      }
    }

    final modelsToTry = [
      _workingModel,
      ..._candidateModels.where((m) => m != _workingModel),
    ];

    Object? lastError;

    for (final modelName in modelsToTry) {
      try {
        final generativeModel = _createModel(modelName, systemPrompt);
        final chat = generativeModel.startChat(history: geminiHistory);
        final response = await chat.sendMessage(Content.text(prompt)).timeout(_requestTimeout);

        if (response.text != null && response.text!.isNotEmpty) {
          _workingModel = modelName;
          return response.text!;
        }
      } catch (e) {
        lastError = e;
        continue;
      }
    }

    final errStr = lastError.toString();
    if (errStr.contains('API_KEY') ||
        errStr.contains('401') ||
        errStr.contains('403') ||
        errStr.contains('UNAUTHENTICATED') ||
        errStr.contains('invalid')) {
      return "⚠️ **Gemini API Notice**:\n"
          "Unable to authenticate with Google Gemini API.\n\n"
          "💡 **Configuration Check**:\n"
          "1. Verify that your Gemini API key is active in Google AI Studio.\n"
          "2. Ensure the key is supplied via `--dart-define=GEMINI_API_KEY=your_key` or `--dart-define-from-file=dart_defines.env`.\n\n"
          "---\n"
          "🇱🇰 **Financial XAI Sri Lanka Insight**:\n"
          "${_generateFallbackResponse(prompt)}";
    }

    return 'The Financial XAI encountered a connection error: $lastError\n\n'
        '---\n🇱🇰 **Financial XAI Insight**:\n${_generateFallbackResponse(prompt)}';
  }

  Future<String?> _askViaRestHttp(
    String prompt,
    List<ChatMessageModel> pastHistory, {
    required String systemPrompt,
  }) async {
    final apiKey = _configuredApiKey;
    const models = _candidateModels;

    final contentsList = <Map<String, dynamic>>[];
    for (final m in pastHistory) {
      contentsList.add({
        'role': m.role == ChatRole.user ? 'user' : 'model',
        'parts': [
          {'text': m.content}
        ],
      });
    }
    contentsList.add({
      'role': 'user',
      'parts': [
        {'text': prompt}
      ],
    });

    for (final mName in models) {
      try {
        final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$mName:generateContent?key=$apiKey',
        );
        final headers = {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        };
        final body = jsonEncode({
          'systemInstruction': {
            'parts': [
              {'text': systemPrompt}
            ]
          },
          'contents': contentsList,
        });
        final client = _httpClient;
        final request = client == null
            ? http.post(url, headers: headers, body: body)
            : client.post(url, headers: headers, body: body);
        final response = await request.timeout(_requestTimeout);

        if (response.statusCode == 200) {
          final body = jsonDecode(response.body);
          final text = body['candidates']?[0]?['content']?['parts']?[0]?['text'];
          if (text != null && text.toString().isNotEmpty) {
            _workingModel = mName;
            return text.toString();
          }
        }
      } catch (_) {}
    }
    return null;
  }

  static String _generateFallbackResponse(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('cse') || lower.contains('stock') || lower.contains('trend')) {
      return "The AI service is unavailable, so I can't reliably analyze today's prices or trends. "
          "Check the Colombo Stock Exchange for current figures. I can still explain general investing concepts, "
          "but don't treat this fallback as live market advice.";
    } else if (lower.contains('deposit') ||
        lower.contains('treasury') ||
        lower.contains('bill') ||
        lower.contains('fd')) {
      return "Current deposit and Treasury Bill rates and tax rules could not be verified. "
          "Check the latest Central Bank auction results and the bank's product terms; compare effective yield, "
          "fees, tax, liquidity, and issuer risk before deciding.";
    } else if (lower.contains('budget') || lower.contains('50') || lower.contains('rule')) {
      return "💡 **50/30/20 Budget Rule in LKR**:\n"
          "• **50% Needs**: Essential expenses (rent, groceries, electricity, transport).\n"
          "• **30% Wants**: Lifestyle & entertainment (dining out, subscriptions).\n"
          "• **20% Savings/Investments**: Savings and suitable investments, based on your situation.\n"
          "This is a general budgeting framework, not a calculation from your live account data.";
    } else if (lower.contains('epf') || lower.contains('etf') || lower.contains('tax')) {
      return "I couldn't verify current Sri Lankan EPF, ETF, or tax rules. Check the latest official guidance "
          "from the relevant fund or tax authority before acting; rules can change.";
    }
    return "The AI service is unavailable, so this is not a live or personalized answer. "
        "Check your Gemini key and internet connection, then try again.";
  }
}
