/// AI Teacher — live LLM calls live in [LiveAIService]; this canned service
/// is the fallback used only when no provider API key works (see
/// LiveAIService's docs). Real file text extraction happens client-side via
/// DocumentTextExtractor before either service is called, so `getResponse`
/// here just needs to know whether content was actually readable.
enum QuickAction { explainSimply, summarize, generateMcqs, shortNotes }

class AIService {
  int _callCount = 0;

  static const List<String> _cannedReplies = [
    "Here's how I'd approach that: break the problem into smaller steps, "
        "tackle the trickiest part first, and check your work against a "
        "simple example before scaling up.",
    "Good question — the short answer is it depends on the specifics, but "
        "generally you'll want to start from the fundamentals and build up "
        "from there. Want me to go deeper on any part?",
    "That's a common sticking point. Try re-reading the relevant lecture "
        "section first, then attempt a small example on your own before "
        "moving to the full problem.",
    "Here's a way to think about it: focus on *why* each step works, not "
        "just memorizing the steps themselves — that'll make it much easier "
        "to apply to new problems later.",
  ];

  static const Map<QuickAction, String> _quickActionReplies = {
    QuickAction.explainSimply:
        "In simple terms: think of it like a step-by-step recipe — each "
            "part builds on the one before it, so once you get step one, "
            "the rest follows naturally.",
    QuickAction.summarize:
        "Summary: the key idea covers the core concept, why it matters, and "
            "one common mistake to avoid — happy to expand on any of those.",
    QuickAction.generateMcqs:
        "Here are a few practice questions:\n"
            "1) What is the main concept being discussed? (A/B/C/D)\n"
            "2) Which step comes first in the process? (A/B/C/D)\n"
            "3) What's a common mistake to avoid here? (A/B/C/D)",
    QuickAction.shortNotes:
        "Quick notes:\n"
            "• Core idea — the main concept in one line\n"
            "• Why it matters — the practical use case\n"
            "• Watch out for — the most common mistake",
  };

  Future<String> getResponse(
    String message, {
    String? courseId,
    QuickAction? quickAction,
    List<String> attachmentNames = const [],
    Map<String, String> attachmentContents = const {},
    String languageCode = 'en',
  }) async {
    await Future.delayed(const Duration(milliseconds: 900));

    String reply;
    if (quickAction != null) {
      reply = _quickActionReplies[quickAction]!;
    } else {
      reply = _cannedReplies[_callCount % _cannedReplies.length];
      _callCount++;
    }

    final unreadable =
        attachmentNames.where((n) => !attachmentContents.containsKey(n)).toList();
    if (attachmentContents.isNotEmpty) {
      reply =
          "(No live AI provider is configured right now, so I can't fully "
          "read ${attachmentContents.keys.join(', ')} yet — once "
          "GEMINI_API_KEY/OPENROUTER_API_KEY/GROQ_API_KEY works, I'll answer "
          "using its actual content.) Here's a general answer for now:\n\n$reply";
    } else if (unreadable.isNotEmpty) {
      reply =
          "I couldn't read ${unreadable.join(', ')} — the format isn't "
          "supported or the file may be corrupted. Here's a general answer "
          "for now:\n\n$reply";
    }

    if (courseId != null) {
      reply += '\n\n(Answered in the context of your selected course.)';
    }

    if (languageCode != 'en') {
      reply += '\n\n[Note: full $languageCode responses need a real '
          'translation-capable backend — this demo reply stays in English.]';
    }

    return reply;
  }
}
