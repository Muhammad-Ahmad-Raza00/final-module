/// A single attached file on a chat message — image, PDF, Excel, Word, or
/// PowerPoint. For text-bearing formats (.pptx/.docx/.xlsx/.pdf/.txt),
/// `extractedText` holds the real content pulled out client-side via
/// `DocumentTextExtractor` at attach time, so the AI Teacher can actually
/// read it — same idea as ChatGPT's file upload. When extraction isn't
/// possible (images, legacy .ppt/.doc/.xls, corrupt files), `extractedText`
/// is null and `extractionNote` explains why.
class ChatAttachment {
  final String fileName;
  final String
      fileType; // 'image' | 'pdf' | 'excel' | 'ppt' | 'doc' | 'other'
  final String localPath;
  final String? extractedText;
  final String? extractionNote;

  const ChatAttachment({
    required this.fileName,
    required this.fileType,
    required this.localPath,
    this.extractedText,
    this.extractionNote,
  });
}

class ChatMessage {
  final String id;
  final String text;
  final bool fromUser;
  final DateTime timestamp;
  final List<ChatAttachment> attachments;

  ChatMessage({
    required this.id,
    required this.text,
    required this.fromUser,
    required this.timestamp,
    this.attachments = const [],
  });
}

/// A single chat conversation — lets the AI Teacher support multiple
/// threads (ChatGPT-style "New chat" + sidebar history).
class ChatSession {
  final String id;
  String title;
  final List<ChatMessage> messages;
  final DateTime createdAt;

  ChatSession({
    required this.id,
    required this.title,
    List<ChatMessage>? messages,
    required this.createdAt,
  }) : messages = messages ?? [];
}
