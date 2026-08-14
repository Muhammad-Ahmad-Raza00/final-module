/// Stub only. Real LLM/RAG/multi-provider fallback is DEFERRED.
/// Not needed on the Teacher side — kept here so this file doesn't
/// conflict with the Student session's `AIService` on merge.
class AIService {
  Future<String> generateContent(String prompt) async {
    throw UnimplementedError('AIService is not used in the Teacher track.');
  }
}
