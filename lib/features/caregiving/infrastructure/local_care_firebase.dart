
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LocalCareFirebase {
  static Future<FirebaseFirestore>? _connection;
  static Future<FirebaseFirestore>? _configuration;

  static FirebaseAuth? _auth;

  static String? get caregiverUid =>
      _auth?.currentUser?.uid;

  static bool get isConnected =>
      _connection != null && caregiverUid != null;

  static Future<FirebaseFirestore> connect({
    String? email,
    String? password,
  }) async {
    if (!kDebugMode) {
      throw StateError(
        'Local Firebase is for development only.',
      );
    }

    // Reuse the authenticated session when
    // opening a patient workspace.
    if (email == null && password == null) {
      if (isConnected) {
        return await _connection!;
      }

      throw StateError(
        'Caregiver sign-in is required.',
      );
    }

    if (email == null ||
        email.trim().isEmpty ||
        password == null ||
        password.isEmpty) {
      throw StateError(
        'Enter your email and password.',
      );
    }

    final connection = _initialize(
      email.trim(),
      password,
    );

    _connection = connection;

    try {
      return await connection;
    } catch (_) {
      _connection = null;
      rethrow;
    }
  }

  static Future<FirebaseFirestore> _configure() async {
    final app = await Firebase.initializeApp(
      name: 'memora-local',
      demoProjectId: 'demo-memora',
    );

    if (app.options.projectId != 'demo-memora') {
      throw StateError(
        'Incorrect Firebase development project.',
      );
    }

    final auth = FirebaseAuth.instanceFor(
      app: app,
    );

    await auth.useAuthEmulator(
      '127.0.0.1',
      9099,
    );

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

    _auth = auth;

    return firestore;
  }

  static Future<FirebaseFirestore> _initialize(
    String email,
    String password,
  ) async {
    final firestore = await (
      _configuration ??= _configure()
    );

    // Authenticate the account entered on
    // the caregiver login screen.
    await _auth!.signOut();

    final credential =
        await _auth!.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (credential.user == null) {
      throw StateError(
        'Caregiver authentication failed.',
      );
    }

    debugPrint(
      'Authenticated local caregiver: '
      '${credential.user!.uid}',
    );

    return firestore;
  }

  static Future<void> signOut() async {
    _connection = null;

    if (_auth != null) {
      await _auth!.signOut();
    }
  }
}
