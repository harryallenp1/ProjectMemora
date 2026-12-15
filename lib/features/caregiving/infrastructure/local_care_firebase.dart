import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

class LocalCareFirebase {
  static const bool useCloud = bool.fromEnvironment(
    'MEMORA_USE_CLOUD',
    defaultValue: false,
  );

  static String get environmentName =>
      useCloud ? 'Firebase Cloud' : 'Local Firebase';

  static String get expectedProjectId =>
      useCloud ? 'memora-rosemol-dev' : 'demo-memora';

  static Future<FirebaseFirestore>? _connection;
  static Future<FirebaseFirestore>? _configuration;

  static FirebaseAuth? _auth;

  static String? get caregiverUid => _auth?.currentUser?.uid;

  static bool get isConnected => _connection != null && caregiverUid != null;

  // Connect caregiver.
  static Future<FirebaseFirestore> connect({
    String? email,
    String? password,
  }) async {
    if (!kDebugMode) {
      throw StateError(
        'Caregiver integration is for development testing only.',
      );
    }

    if (useCloud && !kIsWeb) {
      throw StateError(
        'Cloud caregiver testing currently supports Chrome only.',
      );
    }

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

  // Configure Firebase environment.
  static Future<FirebaseFirestore> _configure() async {
    late final FirebaseApp app;

    if (useCloud) {
      final defaultApp = Firebase.app();

      if (defaultApp.options.projectId != expectedProjectId) {
        throw StateError(
          'Incorrect Firebase Cloud project.',
        );
      }

      app = await Firebase.initializeApp(
        name: 'memora-care-cloud',
        options: defaultApp.options,
      );

      await FirebaseAppCheck.instanceFor(
        app: app,
      ).activate(
        providerWeb: WebDebugProvider(),
      );
    } else {
      app = await Firebase.initializeApp(
        name: 'memora-local',
        demoProjectId: 'demo-memora',
      );
    }

    if (app.options.projectId != expectedProjectId) {
      throw StateError(
        'Incorrect Firebase environment.',
      );
    }

    final auth = FirebaseAuth.instanceFor(
      app: app,
    );

    final firestore = FirebaseFirestore.instanceFor(
      app: app,
    );

    firestore.settings = const Settings(
      persistenceEnabled: false,
    );

    if (!useCloud) {
      await auth.useAuthEmulator(
        '127.0.0.1',
        9099,
      );

      firestore.useFirestoreEmulator(
        '127.0.0.1',
        8080,
      );
    }

    if (kIsWeb) {
      await auth.setPersistence(
        Persistence.NONE,
      );
    }

    _auth = auth;

    debugPrint(
      'Firebase environment: $environmentName',
    );

    debugPrint(
      'Firebase project: ${app.options.projectId}',
    );

    return firestore;
  }

  // Authenticate caregiver.
  static Future<FirebaseFirestore> _initialize(
    String email,
    String password,
  ) async {
    final firestore = await (_configuration ??= _configure());

    await _auth!.signOut();

    final credential = await _auth!.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final caregiver = credential.user;

    if (caregiver == null) {
      throw StateError(
        'Caregiver authentication failed.',
      );
    }

    if (useCloud) {
      try {
        final caregiverProfile =
            await firestore.collection('caregivers').doc(caregiver.uid).get(
                  const GetOptions(
                    source: Source.server,
                  ),
                );

        if (!caregiverProfile.exists) {
          throw StateError(
            'This account is not registered as a cloud caregiver.',
          );
        }
      } catch (_) {
        await _auth!.signOut();
        rethrow;
      }
    }

    debugPrint(
      'Caregiver authenticated successfully.',
    );

    debugPrint(
      'Authenticated caregiver UID: ${caregiver.uid}',
    );

    return firestore;
  }

  // Sign out caregiver.
  static Future<void> signOut() async {
    _connection = null;

    if (_auth != null) {
      await _auth!.signOut();
    }
  }
}
