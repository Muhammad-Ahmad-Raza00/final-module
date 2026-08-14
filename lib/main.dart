import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Teacher track
import 'core/teacher/services/auth_service.dart' as teacher_core;
import 'core/teacher/services/firestore_service.dart' as teacher_core;
import 'core/teacher/services/in_memory_firestore_service.dart' as teacher_core;
import 'core/teacher/theme/theme_controller.dart' as teacher_core;
import 'core/teacher/theme/app_theme.dart' as teacher_core;

// Student track
import 'core/student/services/auth_service.dart' as student_core;
import 'core/student/services/firestore_service.dart' as student_core;
import 'core/student/services/fake_firestore_service.dart' as student_core;
import 'core/student/services/file_conversion_service.dart' as student_core;
import 'core/student/theme/theme_notifier.dart' as student_core;

import 'features/shared/auth/app_login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Loads GEMINI_API_KEY / OPENROUTER_API_KEY / GROQ_API_KEY from .env for
  // the Student track's LiveAIService. If .env is missing, dotenv.env is
  // just empty and the AI Teacher falls back to canned replies — the app
  // still runs either way.
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // No .env present — fine, LiveAIService will fall back to AIService.
  }
  // Free Community License for syncfusion_flutter_pdf (used by
  // DocumentTextExtractor to read attached PDFs in the AI Teacher chat).
  // Register at syncfusion.com, then uncomment:
  // SyncfusionLicense.registerLicense('YOUR_KEY_HERE');
  runApp(const CampusAiApp());
}

/// Merged CampusAI app — Teacher and Student tracks were built in separate
/// sessions against a shared Firestore-collection spec, each with its own
/// in-memory fake `FirestoreService`. This shell wires both trees into one
/// installable app with a single login screen that routes into whichever
/// track matches the demo account used.
///
/// The two fake backends are NOT yet unified (different demo uids, and the
/// Teacher track models use enums where the Student track uses raw
/// Firestore-shaped strings) — that reconciliation only makes sense once a
/// real Firebase project replaces both fakes, per the Shared Foundation's
/// original plan. Until then each track's screens keep talking to their
/// own `FirestoreService`.
class CampusAiApp extends StatelessWidget {
  const CampusAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Teacher track
        ChangeNotifierProvider<teacher_core.AuthService>(
          create: (_) => teacher_core.AuthService(),
        ),
        ChangeNotifierProvider<teacher_core.ThemeController>(
          create: (_) => teacher_core.ThemeController(),
        ),
        Provider<teacher_core.FirestoreService>(
          create: (_) => teacher_core.InMemoryFirestoreService(),
        ),

        // Student track
        ChangeNotifierProvider<student_core.AuthService>(
          create: (_) => student_core.AuthService()..restoreSession(),
        ),
        ChangeNotifierProvider<student_core.ThemeNotifier>(
          create: (_) => student_core.ThemeNotifier(),
        ),
        ChangeNotifierProvider<student_core.FirestoreService>(
          create: (_) => student_core.FakeFirestoreService(),
        ),
        Provider<student_core.FileConversionService>(
          create: (_) => student_core.FakeFileConversionService(),
        ),
      ],
      child: Consumer2<teacher_core.ThemeController, student_core.ThemeNotifier>(
        builder: (context, teacherTheme, studentTheme, _) {
          // Only one track is ever active per session, so either toggle
          // flipping to dark is enough to switch the whole app.
          final isDark = teacherTheme.isDark || studentTheme.isDark;
          return MaterialApp(
            title: 'CampusAI',
            debugShowCheckedModeBanner: false,
            theme: teacher_core.AppTheme.light(),
            darkTheme: teacher_core.AppTheme.dark(),
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: const AppLoginScreen(),
          );
        },
      ),
    );
  }
}
