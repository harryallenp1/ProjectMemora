
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LocalCareFirebase {

  static Future<FirebaseFirestore>? _connection;

  static Future<FirebaseFirestore> connect() {

    if (!kDebugMode) {
      throw StateError(
        'Local Firebase is for development only.',
      );
    }

    return _connection ??= _initialize();
  }

  static Future<FirebaseFirestore> _initialize() async {

    // Separate Firebase app for local testing.
    final app = await Firebase.initializeApp(
      name: 'memora-local',
      demoProjectId: 'demo-memora',
    );

    // Configure local authentication.
    final auth = FirebaseAuth.instanceFor(
      app: app,
    );

    await auth.useAuthEmulator(
      '127.0.0.1',
      9099,
    );

    // Configure local Firestore.
    final firestore = FirebaseFirestore.instanceFor(
      app: app,
    );

    firestore.settings = const Settings(
      persistenceEnabled: false,
    );

    firestore.useFirestoreEmulator(
      '127.0.0.1',
      8080,
    );

    // Temporary anonymous test identity.
    await auth.signInAnonymously();

    debugPrint(
      'Connected to local Firebase: '
      '${app.options.projectId}',
    );

    debugPrint(
      'Local Firestore: 127.0.0.1:8080',
    );

    return firestore;
  }
}
