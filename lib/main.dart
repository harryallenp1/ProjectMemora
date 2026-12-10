
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'features/memory/memory_module.dart'; // UC-03 memories

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enable SQLite database support for Chrome.
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;

    debugPrint('SQLite Web initialized successfully');
  }

  // Connect to Rosemol's existing Firebase project.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Firebase connected to: '
    '${Firebase.app().options.projectId}',
  );

  // Enable App Check debug mode for local Chrome testing.
  if (kIsWeb && kDebugMode) {
    await FirebaseAppCheck.instance.activate(
      providerWeb: WebDebugProvider(),
    );

    debugPrint(
      'Firebase App Check Web Debug Provider activated',
    );
  }

  // UC-03: wire the memory service (Firestore, text-to-speech, ML API).
  await MemoryModule.init();

  // Launch Memora without deleting existing data.
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Project Memora',
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}
