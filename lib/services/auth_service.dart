import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  static String normalizeUsername(String username) {
    return username.trim().toLowerCase();
  }

  static bool isValidUsername(String username) {
    return RegExp(r'^[a-z0-9][a-z0-9_-]{2,31}$')
        .hasMatch(normalizeUsername(username));
  }

  // Convert username to an internal Firebase email.
  String _emailFor(String username) {
    if (!isValidUsername(username)) {
      throw const AuthFlowException(
        'Use 3-32 letters, numbers, underscores or hyphens.',
      );
    }

    return '${normalizeUsername(username)}@memora.example.com';
  }

  // Register a new account.
  Future<void> register({
    required String username,
    required String password,
  }) async {
    await _auth.createUserWithEmailAndPassword(
      email: _emailFor(username),
      password: password,
    );

    // Require the user to sign in after registration.
    await _auth.signOut();
  }

  // Login to an existing account.
  Future<User> login({
    required String username,
    required String password,
  }) async {
    final credential =
        await _auth.signInWithEmailAndPassword(
      email: _emailFor(username),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      await _auth.signOut();

      throw const AuthFlowException(
        'Unable to sign in. Please try again.',
      );
    }

    return user;
  }

  // Logout.
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Firebase authentication error messages.
  static String getErrorMessage(
    FirebaseAuthException error,
  ) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'Account already exists. Please sign in.';

      case 'weak-password':
        return 'Choose a stronger password.';

      case 'invalid-email':
        return 'Invalid username.';

      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'user-not-found':
      case 'wrong-password':
        return 'Invalid username or password. '
            'New users can register.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'network-request-failed':
        return 'Check your internet connection.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'operation-not-allowed':
        return 'Enable Email/Password authentication '
            'in Firebase Console.';

      default:
        return 'Authentication failed. Please try again.';
    }
  }
}

class AuthFlowException implements Exception {
  final String message;

  const AuthFlowException(this.message);
}