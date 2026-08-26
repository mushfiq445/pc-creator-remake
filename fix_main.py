import sys

content = """import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'providers/app_state.dart';
import 'screens/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load secrets (GEMINI_API_KEY, etc.) from .env BEFORE anything else
  // touches them. .env is git-ignored - see README for setup.
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Continue if .env is missing
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Enable offline persistence
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()),
      ],
      child: const NazahApp(),
    ),
  );
}

class NazahApp extends StatelessWidget {
  const NazahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NAZAH',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'NotoSansBengali',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF50C878), // Emerald Green
          primary: const Color(0xFF50C878),
          surface: const Color(0xFFFFFFFF),
          background: const Color(0xFFF5F5F5),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5), // Very light grey
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF50C878),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFFFF),
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE2E8F0),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

/// Watches Firebase Auth state and shows Login or the Core Shell
/// automatically, so a signed-in user reopening the app skips the
/// login screen entirely.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasData) {
          return const AppShell();
        }
        return const LoginScreen();
      },
    );
  }
}
"""

with open('/app/lib/main.dart', 'w') as f:
    f.write(content)
