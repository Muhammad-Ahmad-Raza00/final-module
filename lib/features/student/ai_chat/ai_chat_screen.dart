import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/student/services/ai_service.dart';
import '../../../core/student/services/live_ai_service.dart';
import '../../../core/student/services/speech_service.dart';
import '../../../core/student/services/document_text_extractor.dart';
import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/course_model.dart';
import '../../../core/student/models/chat_models.dart';
import '../../../core/student/theme/app_theme.dart';

/// S8 (upgraded) — ChatGPT-style AI Teacher.
///
/// Real, working client-side features: multi-session chat + sidebar,
/// export/share transcript, quick-action chips, file attach (image/PDF/
/// Excel/PPT/Doc — validated + shown, not parsed), voice input
/// (speech_to_text) and read-aloud (flutter_tts), copy/quote message
/// actions, and a language selector.
///
/// The actual "understanding" — real LLM replies, reading attached files,
/// true translation — stays on [AIService], which is intentionally canned
/// pending a real backend (see Shared Foundation: LLM/RAG deferred).
class AiChatScreen extends StatefulWidget {
  final bool embedded;
  const AiChatScreen({super.key, required this.embedded});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _aiService = LiveAIService();
  final _speechService = SpeechService();
  final _uuid = const Uuid();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  final List<ChatSession> _sessions = [];
  late String _currentSessionId;

  final List<ChatAttachment> _pendingAttachments = [];
  bool _loading = false;
  bool _isListening = false;

  static const Map<String, String> _languages = {
    'en': 'EN',
    'ur': 'UR',
    'es': 'ES',
    'fr': 'FR',
  };
  String _languageCode = 'en';

  List<Course> _enrolledCourses = [];
  Course? _selectedCourseContext;

  static const _allowedAttachmentExtensions = [
    'png', 'jpg', 'jpeg', // image
    'pdf', // pdf
    'xlsx', 'xls', // excel
    'pptx', 'ppt', // powerpoint
    'docx', 'doc', // word
  ];

  ChatSession get _currentSession =>
      _sessions.firstWhere((s) => s.id == _currentSessionId);

  @override
  void initState() {
    super.initState();
    _startNewSession(greet: true);
    _loadEnrolledCourses();
  }

  void _startNewSession({bool greet = false}) {
    final session = ChatSession(
      id: _uuid.v4(),
      title: 'New chat',
      createdAt: DateTime.now(),
    );
    if (greet) {
      session.messages.add(ChatMessage(
        id: _uuid.v4(),
        text: "Hi! I'm your AI Teacher. Ask me anything about your courses, "
            "or attach your slides/notes and I'll help you understand them.",
        fromUser: false,
        timestamp: DateTime.now(),
      ));
    }
    setState(() {
      _sessions.insert(0, session);
      _currentSessionId = session.id;
      _pendingAttachments.clear();
    });
  }

  void _switchSession(String id) {
    setState(() {
      _currentSessionId = id;
      _pendingAttachments.clear();
    });
    Navigator.of(context).maybePop(); // close drawer if open
  }

  Future<void> _loadEnrolledCourses() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final enrollments = await firestore.getEnrollmentsForStudent(auth.uid!);
    final courses = <Course>[];
    for (final e in enrollments) {
      final c = await firestore.getCourse(e.courseId);
      if (c != null) courses.add(c);
    }
    if (!mounted) return;
    setState(() => _enrolledCourses = courses);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send({QuickAction? quickAction}) async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _pendingAttachments.isEmpty && quickAction == null) return;

    final attachments = List<ChatAttachment>.from(_pendingAttachments);
    final userText = text.isEmpty && quickAction != null
        ? _quickActionLabel(quickAction)
        : text;

    setState(() {
      final session = _currentSession;
      session.messages.add(ChatMessage(
        id: _uuid.v4(),
        text: userText,
        fromUser: true,
        timestamp: DateTime.now(),
        attachments: attachments,
      ));
      if (session.title == 'New chat' && userText.isNotEmpty) {
        session.title = userText.length > 32 ? '${userText.substring(0, 32)}...' : userText;
      }
      _loading = true;
      _messageController.clear();
      _pendingAttachments.clear();
    });
    _scrollToBottom();

    final attachmentContents = <String, String>{
      for (final a in attachments)
        if (a.extractedText != null) a.fileName: a.extractedText!
    };

    final reply = await _aiService.getResponse(
      userText,
      courseId: _selectedCourseContext?.id,
      quickAction: quickAction,
      attachmentNames: attachments.map((a) => a.fileName).toList(),
      attachmentContents: attachmentContents,
      languageCode: _languageCode,
    );

    if (!mounted) return;
    setState(() {
      _currentSession.messages.add(ChatMessage(
        id: _uuid.v4(),
        text: reply,
        fromUser: false,
        timestamp: DateTime.now(),
      ));
      _loading = false;
    });
    _scrollToBottom();
  }

  String _quickActionLabel(QuickAction action) {
    switch (action) {
      case QuickAction.explainSimply:
        return 'Explain this simply';
      case QuickAction.summarize:
        return 'Summarize this';
      case QuickAction.generateMcqs:
        return 'Generate MCQs';
      case QuickAction.shortNotes:
        return 'Give me short notes';
    }
  }

  bool _extractingAttachments = false;

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowedAttachmentExtensions,
      allowMultiple: true,
      withData: true, // guarantee bytes on every platform, not just web
    );
    if (result == null || result.files.isEmpty) return;

    setState(() => _extractingAttachments = true);

    final added = <ChatAttachment>[];
    for (final f in result.files) {
      // PlatformFile.path throws on Flutter Web (paths aren't exposed by
      // the browser) instead of just returning null like on other
      // platforms — accessing it directly here silently aborted the whole
      // setState callback, so the attachment never made it into the list.
      String? path;
      if (!kIsWeb) {
        try {
          path = f.path;
        } catch (_) {
          path = null;
        }
      }

      String? extractedText;
      String? extractionNote;
      final bytes = f.bytes;
      if (bytes != null) {
        final extracted = await DocumentTextExtractor.extract(
          fileName: f.name,
          bytes: bytes,
        );
        extractedText = extracted.text;
        extractionNote = extracted.reason;
      } else {
        extractionNote = 'Couldn\'t read this file\'s content.';
      }

      added.add(ChatAttachment(
        fileName: f.name,
        fileType: _typeFor(f.extension ?? ''),
        localPath: path ?? f.name,
        extractedText: extractedText,
        extractionNote: extractionNote,
      ));
    }

    if (!mounted) return;
    setState(() {
      _pendingAttachments.addAll(added);
      _extractingAttachments = false;
    });

    final readCount = added.where((a) => a.extractedText != null).length;
    final message = readCount == added.length
        ? '${added.length} file${added.length == 1 ? '' : 's'} attached and read'
        : '${added.length} file${added.length == 1 ? '' : 's'} attached ($readCount readable)';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _typeFor(String ext) {
    final e = ext.toLowerCase();
    if (['png', 'jpg', 'jpeg'].contains(e)) return 'image';
    if (e == 'pdf') return 'pdf';
    if (['xlsx', 'xls'].contains(e)) return 'excel';
    if (['pptx', 'ppt'].contains(e)) return 'ppt';
    if (['docx', 'doc'].contains(e)) return 'doc';
    return 'other';
  }

  IconData _iconForAttachment(String type) {
    switch (type) {
      case 'image':
        return Icons.image_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'excel':
        return Icons.table_chart_outlined;
      case 'ppt':
        return Icons.slideshow_outlined;
      case 'doc':
        return Icons.description_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _speechService.stopListening();
      setState(() => _isListening = false);
      return;
    }
    setState(() => _isListening = true);
    await _speechService.startListening(
      onResult: (text, isFinal) {
        if (!mounted) return;
        setState(() {
          _messageController.text = text;
          _messageController.selection =
              TextSelection.collapsed(offset: _messageController.text.length);
          if (isFinal) _isListening = false;
        });
      },
    );
  }

  Future<void> _speak(String text) async {
    await _speechService.speak(text, languageCode: _languageCode == 'en' ? 'en-US' : _languageCode);
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  void _quoteMessage(String text) {
    final quoted = '> $text\n\n';
    _messageController.text = quoted + _messageController.text;
    _messageController.selection = TextSelection.collapsed(offset: _messageController.text.length);
  }

  Future<void> _exportTranscript() async {
    final session = _currentSession;
    final buffer = StringBuffer('CampusAI — AI Teacher Chat\n${session.title}\n\n');
    for (final m in session.messages) {
      buffer.writeln('${m.fromUser ? "You" : "AI Teacher"}: ${m.text}');
      if (m.attachments.isNotEmpty) {
        buffer.writeln('  Attachments: ${m.attachments.map((a) => a.fileName).join(', ')}');
      }
      buffer.writeln();
    }
    await Share.share(buffer.toString(), subject: 'CampusAI Chat — ${session.title}');
  }

  @override
  Widget build(BuildContext context) {
    final session = _currentSession;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_open_outlined),
            tooltip: 'Chat history',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text('AI Teacher'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_outlined),
            tooltip: 'New chat',
            onPressed: () => _startNewSession(greet: true),
          ),
          IconButton(
            icon: const Icon(Icons.ios_share_outlined),
            tooltip: 'Export chat',
            onPressed: _exportTranscript,
          ),
          PopupMenuButton<String>(
            initialValue: _languageCode,
            onSelected: (v) => setState(() => _languageCode = v),
            itemBuilder: (context) => _languages.entries
                .map((e) => PopupMenuItem(value: e.key, child: Text(e.value)))
                .toList(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Text(_languages[_languageCode]!, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: _ChatSidebar(
          sessions: _sessions,
          currentSessionId: _currentSessionId,
          onSelect: _switchSession,
          onNewChat: () {
            _startNewSession(greet: true);
            Navigator.of(context).maybePop();
          },
        ),
      ),
      body: Column(
        children: [
          if (_enrolledCourses.isNotEmpty)
            _CourseContextBar(
              courses: _enrolledCourses,
              selected: _selectedCourseContext,
              onSelect: (c) => setState(() => _selectedCourseContext = c),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: session.messages.length + (_loading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= session.messages.length) {
                  return const _TypingBubble();
                }
                final message = session.messages[index];
                return _MessageBubble(
                  message: message,
                  onCopy: () => _copyToClipboard(message.text),
                  onQuote: () => _quoteMessage(message.text),
                  onSpeak: message.fromUser ? null : () => _speak(message.text),
                );
              },
            ),
          ),
          _QuickActionsBar(onSelect: (a) => _send(quickAction: a)),
          if (_pendingAttachments.isNotEmpty) _AttachmentPreviewBar(
            attachments: _pendingAttachments,
            iconFor: _iconForAttachment,
            onRemove: (a) => setState(() => _pendingAttachments.remove(a)),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _extractingAttachments ? null : _pickAttachment,
                    icon: _extractingAttachments
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.attach_file_outlined),
                    tooltip: 'Attach image, PDF, Excel, or PPT',
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask your AI teacher... (Shift+Enter for new line)',
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: _toggleMic,
                    icon: Icon(_isListening ? Icons.mic : Icons.mic_none_outlined),
                    tooltip: _isListening ? 'Stop listening' : 'Voice input',
                    color: _isListening ? Colors.red : null,
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    onPressed: _loading ? null : () => _send(),
                    icon: const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatSidebar extends StatelessWidget {
  final List<ChatSession> sessions;
  final String currentSessionId;
  final void Function(String) onSelect;
  final VoidCallback onNewChat;

  const _ChatSidebar({
    required this.sessions,
    required this.currentSessionId,
    required this.onSelect,
    required this.onNewChat,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: onNewChat,
              icon: const Icon(Icons.add),
              label: const Text('New chat'),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: sessions.length,
              itemBuilder: (context, index) {
                final s = sessions[index];
                final isActive = s.id == currentSessionId;
                return ListTile(
                  selected: isActive,
                  selectedTileColor: AppColors.secondary,
                  leading: const Icon(Icons.chat_bubble_outline, size: 18),
                  title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => onSelect(s.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseContextBar extends StatelessWidget {
  final List<Course> courses;
  final Course? selected;
  final void Function(Course?) onSelect;

  const _CourseContextBar({required this.courses, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: courses.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return ChoiceChip(
              label: const Text('General'),
              selected: selected == null,
              onSelected: (_) => onSelect(null),
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(color: selected == null ? Colors.white : Colors.black87),
            );
          }
          final course = courses[index - 1];
          final isSelected = selected?.id == course.id;
          return ChoiceChip(
            label: Text(course.name),
            selected: isSelected,
            onSelected: (_) => onSelect(course),
            selectedColor: AppColors.primary,
            labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
          );
        },
      ),
    );
  }
}

class _QuickActionsBar extends StatelessWidget {
  final void Function(QuickAction) onSelect;
  const _QuickActionsBar({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final actions = [
      (QuickAction.explainSimply, 'Explain Simply'),
      (QuickAction.summarize, 'Summarize'),
      (QuickAction.generateMcqs, 'Generate MCQs'),
      (QuickAction.shortNotes, 'Short Notes'),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: actions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (action, label) = actions[index];
          return OutlinedButton(
            onPressed: () => onSelect(action),
            child: Text(label, style: const TextStyle(fontSize: 12)),
          );
        },
      ),
    );
  }
}

class _AttachmentPreviewBar extends StatelessWidget {
  final List<ChatAttachment> attachments;
  final IconData Function(String) iconFor;
  final void Function(ChatAttachment) onRemove;

  const _AttachmentPreviewBar({required this.attachments, required this.iconFor, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: attachments.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final a = attachments[index];
          final wasRead = a.extractedText != null;
          return Tooltip(
            message: wasRead ? 'Content read \u2014 AI can see this' : (a.extractionNote ?? 'Content not read'),
            child: Chip(
              avatar: Icon(iconFor(a.fileType), size: 16),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(a.fileName, style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 4),
                  Icon(
                    wasRead ? Icons.check_circle : Icons.error_outline,
                    size: 13,
                    color: wasRead ? Colors.green : Colors.orange,
                  ),
                ],
              ),
              onDeleted: () => onRemove(a),
              backgroundColor: AppColors.surfaceVariant,
            ),
          );
        },
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback onCopy;
  final VoidCallback onQuote;
  final VoidCallback? onSpeak;

  const _MessageBubble({required this.message, required this.onCopy, required this.onQuote, this.onSpeak});

  @override
  Widget build(BuildContext context) {
    final isUser = message.fromUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              color: isUser ? AppColors.primary : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(18).copyWith(
                bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(18),
                bottomLeft: isUser ? const Radius.circular(18) : const Radius.circular(4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.attachments.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: message.attachments
                        .map((a) => Chip(
                              label: Text(a.fileName, style: const TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: isUser ? Colors.white24 : AppColors.secondary,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  message.text,
                  style: TextStyle(color: isUser ? Colors.white : Colors.black87, height: 1.4),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ActionIcon(icon: Icons.copy_outlined, onTap: onCopy),
              _ActionIcon(icon: Icons.reply_outlined, onTap: onQuote),
              if (onSpeak != null) _ActionIcon(icon: Icons.volume_up_outlined, onTap: onSpeak!),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ActionIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 16),
      color: Colors.black45,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(),
      onPressed: onTap,
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(18)),
        child: const SizedBox(
          width: 32,
          height: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Dot(),
              _Dot(),
              _Dot(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
    );
  }
}
