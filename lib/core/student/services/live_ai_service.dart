import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'ai_service.dart';

/// Live, multi-provider AI Teacher backend.
///
/// Tries providers in order — Gemini -> OpenRouter -> Groq — so that if one
/// provider is out of credits/rate-limited/down, the next one is used
/// automatically. If every provider fails (or no keys are configured), it
/// falls back to the canned [AIService] so the chat never breaks.
///
/// SECURITY NOTE: API keys are loaded from a `.env` file (via
/// flutter_dotenv), kept out of Dart source and out of version control
/// (see .gitignore). This still means the keys ship inside the compiled
/// app/web bundle and can be extracted by anyone who inspects it — fine
/// for a demo/prototype, but a real deployment should proxy these calls
/// through your own backend so the keys never reach the client.
class LiveAIService {
  final AIService _fallback = AIService();

  String? get _geminiKey => dotenv.env['GEMINI_API_KEY'];
  String? get _openRouterKey => dotenv.env['OPENROUTER_API_KEY'];
  String? get _groqKey => dotenv.env['GROQ_API_KEY'];

  Future<String> getResponse(
    String message, {
    String? courseId,
    QuickAction? quickAction,
    List<String> attachmentNames = const [],
    Map<String, String> attachmentContents = const {},
    String languageCode = 'en',
  }) async {
    final prompt = _buildPrompt(
      message: message,
      quickAction: quickAction,
      attachmentNames: attachmentNames,
      attachmentContents: attachmentContents,
      languageCode: languageCode,
    );

    // 1) Gemini
    if (_geminiKey != null && _geminiKey!.isNotEmpty) {
      try {
        final reply = await _callGemini(prompt, _geminiKey!);
        if (reply != null) return _withCourseNote(reply, courseId);
      } catch (_) {
        // fall through to next provider
      }
    }

    // 2) OpenRouter
    if (_openRouterKey != null && _openRouterKey!.isNotEmpty) {
      try {
        final reply = await _callOpenRouter(prompt, _openRouterKey!);
        if (reply != null) return _withCourseNote(reply, courseId);
      } catch (_) {
        // fall through to next provider
      }
    }

    // 3) Groq
    if (_groqKey != null && _groqKey!.isNotEmpty) {
      try {
        final reply = await _callGroq(prompt, _groqKey!);
        if (reply != null) return _withCourseNote(reply, courseId);
      } catch (_) {
        // fall through to canned fallback
      }
    }

    // 4) All providers failed (or no keys configured) — never leave the
    // student without a reply.
    return _fallback.getResponse(
      message,
      courseId: courseId,
      quickAction: quickAction,
      attachmentNames: attachmentNames,
      attachmentContents: attachmentContents,
      languageCode: languageCode,
    );
  }

  String _buildPrompt({
    required String message,
    QuickAction? quickAction,
    List<String> attachmentNames = const [],
    Map<String, String> attachmentContents = const {},
    String languageCode = 'en',
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
      'You are CampusAI, a friendly, encouraging AI teaching assistant for '
      'university students. Keep answers clear, concise, and educational.',
    );
    if (languageCode != 'en') {
      buffer.writeln('Respond in language code "$languageCode".');
    }

    final unreadable =
        attachmentNames.where((n) => !attachmentContents.containsKey(n)).toList();
    if (attachmentContents.isNotEmpty) {
      buffer.writeln(
        '\nThe student attached the following file(s). Use their actual '
        'content below to answer — quote or reference specifics from it '
        'where relevant, don\'t just acknowledge the file exists.\n',
      );
      attachmentContents.forEach((name, content) {
        buffer.writeln('--- Content of "$name" ---');
        buffer.writeln(content);
        buffer.writeln('--- end of "$name" ---\n');
      });
    }
    if (unreadable.isNotEmpty) {
      buffer.writeln(
        'The student also attached ${unreadable.join(", ")}, but the text '
        'could not be read from ${unreadable.length == 1 ? "it" : "them"} — '
        'briefly mention this and ask them to paste the relevant text '
        'instead if they need help with it.',
      );
    }

    switch (quickAction) {
      case QuickAction.explainSimply:
        buffer.writeln('Explain the following as simply as possible:');
        break;
      case QuickAction.summarize:
        buffer.writeln('Summarize the following concisely:');
        break;
      case QuickAction.generateMcqs:
        buffer.writeln('Generate 3 multiple-choice practice questions about:');
        break;
      case QuickAction.shortNotes:
        buffer.writeln('Give short bullet-point study notes on:');
        break;
      case null:
        break;
    }
    buffer.writeln(message);
    return buffer.toString();
  }

  String _withCourseNote(String reply, String? courseId) {
    if (courseId == null) return reply;
    return '$reply\n\n(Answered in the context of your selected course.)';
  }

  Future<String?> _callGemini(String prompt, String apiKey) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey',
    );
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List?;
    if (parts == null || parts.isEmpty) return null;
    return (parts.first['text'] as String?)?.trim();
  }

  Future<String?> _callOpenRouter(String prompt, String apiKey) async {
    final uri = Uri.parse('https://openrouter.ai/api/v1/chat/completions');
    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': 'openrouter/auto',
            'messages': [
              {'role': 'user', 'content': prompt},
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) return null;
    final content = choices.first['message']?['content'] as String?;
    return content?.trim();
  }

  Future<String?> _callGroq(String prompt, String apiKey) async {
    final uri = Uri.parse('https://api.groq.com/openai/v1/chat/completions');
    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': 'llama-3.1-8b-instant',
            'messages': [
              {'role': 'user', 'content': prompt},
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) return null;
    final content = choices.first['message']?['content'] as String?;
    return content?.trim();
  }
}
