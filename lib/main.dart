
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'features/memory/memory_module.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // SQLite support for Chrome
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;

    debugPrint('SQLite Web initialized successfully');
  }

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Firebase connected to: '
    '${Firebase.app().options.projectId}',
  );

  // Firebase App Check
  if (kIsWeb && kDebugMode) {
    await FirebaseAppCheck.instance.activate(
      providerWeb: WebDebugProvider(),
    );

    debugPrint(
      'Firebase App Check Web Debug Provider activated',
    );
  }

  // Initialize UC-03 Memory Module
  await MemoryModule.init();

  // Launch Project Memora
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Project Memora',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF32665B),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8F4),
      ),

      // Launch the new professional login screen
      home: const LoginScreen(),
    );
  }
}
