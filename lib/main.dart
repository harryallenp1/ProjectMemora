
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'features/memory/memory_module.dart';
import 'theme/memora_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // SQLite support for Chrome.
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;

    debugPrint(
      'SQLite Web initialized successfully',
    );
  }

  // Initialize Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Firebase connected to: '
    '${Firebase.app().options.projectId}',
  );

  // Firebase App Check.
  if (kIsWeb && kDebugMode) {
    await FirebaseAppCheck.instance.activate(
      providerWeb: WebDebugProvider(),
    );

    debugPrint(
      'Firebase App Check Web Debug Provider activated',
    );
  }

  // Require explicit login when opening the application.
  await FirebaseAuth.instance.signOut();

  // Initialize UC-03 Memory Module.
  await MemoryModule.init();

  // Launch Project Memora.
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Project Memora',
      debugShowCheckedModeBanner: false,

      // Memora Design System (MDS v1.0)
      theme: MemoraTheme.lightTheme,
      themeMode: ThemeMode.light,

      // Launch the login screen.
      home: const LoginScreen(),
    );
  }
}
