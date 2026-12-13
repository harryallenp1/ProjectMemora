import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import '../services/database_service.dart';

import 'dashboard_screen.dart';
import 'caregiver_login_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onLogin,
    this.onRegister,
    this.onCaregiverLogin,
  });

  final Future<void> Function(
    String username,
    String password,
  )? onLogin;

  final Future<void> Function(
    String username,
    String password,
  )? onRegister;

  final VoidCallback? onCaregiverLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _ink = Color(0xFF233C38);
  static const _green = Color(0xFF32665B);
  static const _muted = Color(0xFF52645F);
  static const _line = Color(0xFFD5DEDA);
  static const _paper = Color(0xFFF7F8F4);

  final _form = GlobalKey<FormState>();

  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  final AuthService _auth = AuthService();

  bool _register = false;
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _busy = false;

  String? _error;
  String? _success;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirmation.dispose();

    super.dispose();
  }

  // Switch between Login and Register.
  void _switchMode(bool register) {
    if (_busy || _register == register) return;

    final username = _username.text;

    _form.currentState?.reset();

    _username.text = username;
    _password.clear();
    _confirmation.clear();

    setState(() {
      _register = register;
      _hidePassword = true;
      _hideConfirmation = true;
      _error = null;
      _success = null;
    });
  }

  // Return to Login after registration.
  void _returnToLogin(
    String username, {
    String? success,
    String? error,
  }) {
    _form.currentState?.reset();

    _username.text = username;
    _password.clear();
    _confirmation.clear();

    setState(() {
      _register = false;
      _hidePassword = true;
      _hideConfirmation = true;
      _success = success;
      _error = error;
    });
  }

  // Firebase Authentication.
  Future<void> _submit() async {
    if (_busy ||
        !(_form.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final username = _username.text.trim();
    final password = _password.text;
    final registering = _register;

    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });

    try {
      final callback = registering
          ? widget.onRegister
          : widget.onLogin;

      // Support existing callbacks if provided.
      if (callback != null) {
        await callback(username, password);

        if (mounted && registering) {
          _returnToLogin(
            username,
            success:
                'Account created successfully. '
                'Please sign in.',
          );
        }

        return;
      }

      // ---------------- REGISTER ----------------

      if (registering) {
        await _auth.register(
          username: username,
          password: password,
        );

        if (!mounted) return;

        _returnToLogin(
          username,
          success:
              'Account created successfully. '
              'Please sign in.',
        );

        return;
      }

      // ---------------- LOGIN ----------------

      final firebaseUser = await _auth.login(
        username: username,
        password: password,
      );

      // Create or retrieve the local SQLite profile
      // using the authenticated Firebase UID.
      final localUser = await (() async {
        try {
          return await DatabaseService()
              .getOrCreateFirebaseUser(
            firebaseUid: firebaseUser.uid,
            username:
                AuthService.normalizeUsername(username),
          );
        } catch (e) {
          debugPrint(
            'Local database error: ${e.runtimeType}',
          );

          await _auth.logout();

          throw const AuthFlowException(
            'Firebase login succeeded, but the '
            'local database could not be opened.',
          );
        }
      })();

      if (!mounted) return;

      _password.clear();
      _confirmation.clear();

      // Navigate to the dashboard.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => DashboardScreen(
            user: localUser,
            firebaseUid: firebaseUser.uid,
          ),
        ),
        (route) => false,
      );
    }

    // Firebase Authentication errors.
    on FirebaseAuthException catch (e) {
      if (!mounted) return;

      debugPrint('Firebase Auth error: ${e.code}');

      final message = AuthService.getErrorMessage(e);

      // Existing account detected.
      if (registering &&
          e.code == 'email-already-in-use') {
        _returnToLogin(
          username,
          error:
              'Account already exists. Please sign in.',
        );
      } else {
        setState(() {
          _error = message;
        });
      }
    }

    on AuthFlowException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.message;
      });
    }

    catch (e) {
      debugPrint(
        'Authentication error: ${e.runtimeType}',
      );

      if (!mounted) return;

      setState(() {
        _error = registering
            ? 'We could not create your account. '
                'Please try again.'
            : 'We could not sign you in. '
                'Please try again.';
      });
    }

    finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,

      colorScheme: ColorScheme.fromSeed(
        seedColor: _green,
        brightness: Brightness.light,
      ),

      scaffoldBackgroundColor: _paper,

      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: _ink,
        displayColor: _ink,
      ),
    );

    return Theme(
      data: theme,

      child: Builder(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide =
                    constraints.maxWidth >= 960;

                final compact =
                    constraints.maxWidth < 520;

                final padding =
                    compact ? 20.0 : 36.0;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 1440,
                    ),

                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        padding,
                        compact ? 12 : 22,
                        padding,
                        compact ? 16 : 22,
                      ),

                      child: Column(
                        children: [
                          _header(compact),

                          SizedBox(
                            height: compact ? 20 : 26,
                          ),

                          Expanded(
                            child: wide
                                ? Row(
                                    children: [
                                      const Expanded(
                                        flex: 11,
                                        child: _MemoryPanel(),
                                      ),

                                      const SizedBox(
                                        width: 24,
                                      ),

                                      Expanded(
                                        flex: 10,
                                        child: _formPanel(),
                                      ),
                                    ],
                                  )
                                : _formPanel(),
                          ),

                          const SizedBox(height: 12),

                          const Text(
                            'Memora  •  Built for meaningful '
                            'everyday moments',

                            textAlign: TextAlign.center,

                            style: TextStyle(
                              fontSize: 12,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- HEADER ----------------

  Widget _header(bool compact) => Row(
    children: [
      const _MemoraMark(),

      const SizedBox(width: 9),

      const Expanded(
        child: Text(
          'memora',

          maxLines: 1,
          overflow: TextOverflow.ellipsis,

          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: _ink,
          ),
        ),
      ),

      const SizedBox(width: 12),

      OutlinedButton.icon(
        onPressed: _busy
            ? null
            : () {
                FocusScope.of(context).unfocus();
                final callback = widget.onCaregiverLogin;

                if (callback != null) {
                  callback();
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CaregiverLoginScreen(),
                    ),
                  );
                }
              },

        icon: const Icon(
          Icons.favorite_outline_rounded,
          size: 19,
        ),

        label: const Text('Caregiver Login'),

        style: OutlinedButton.styleFrom(
          foregroundColor: _green,

          side: const BorderSide(color: _line),

          minimumSize: const Size(0, 48),

          padding: EdgeInsets.symmetric(
            horizontal: compact ? 11 : 20,
            vertical: 12,
          ),

          textStyle: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: compact ? 13 : 15,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    ],
  );

  // ---------------- LOGIN FORM ----------------

  Widget _formPanel() => Container(
    decoration: BoxDecoration(
      color: Colors.white,

      borderRadius: BorderRadius.circular(28),

      border: Border.all(
        color: const Color(0xFFE4E9E5),
      ),

      boxShadow: const [
        BoxShadow(
          color: Color(0x09233C38),
          blurRadius: 32,
          offset: Offset(0, 12),
        ),
      ],
    ),

    child: LayoutBuilder(
      builder: (context, bounds) {
        final p = bounds.maxWidth < 420
            ? 20.0
            : 36.0;

        return SingleChildScrollView(
          keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,

          padding: EdgeInsets.all(p),

          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (bounds.maxHeight - p * 2)
                  .clamp(0.0, double.infinity)
                  .toDouble(),
            ),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 430,
                ),

                child: AutofillGroup(
                  child: Form(
                    key: _form,

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,

                      children: [
                        Align(
                          alignment: Alignment.centerLeft,

                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),

                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFE8F0EB,
                              ),

                              borderRadius:
                                  BorderRadius.circular(30),
                            ),

                            child: const Text(
                              'YOUR PERSONAL MEMORY SPACE',

                              style: TextStyle(
                                color: _green,
                                fontSize: 10,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 19),

                        Text(
                          _register
                              ? 'Make yourself at home.'
                              : 'Welcome back!',

                          style: const TextStyle(
                            fontSize: 34,
                            height: 1.12,
                            letterSpacing: -1.1,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          _register
                              ? 'Create an account to begin '
                                  'saving the moments that matter.'
                              : 'Sign in to revisit your memories '
                                  'and find what matters most.',

                          style: const TextStyle(
                            color: _muted,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 26),

                        // Login and Register tabs.
                        Container(
                          padding: const EdgeInsets.all(4),

                          decoration: BoxDecoration(
                            color: _paper,

                            borderRadius:
                                BorderRadius.circular(15),
                          ),

                          child: Row(
                            children: [
                              Expanded(
                                child: _modeButton(
                                  'Login',
                                  false,
                                ),
                              ),

                              Expanded(
                                child: _modeButton(
                                  'Register',
                                  true,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ---------------- USERNAME ----------------

                        _label('Username'),

                        TextFormField(
                          controller: _username,

                          enabled: !_busy,

                          autofillHints: const [
                            AutofillHints.username,
                          ],

                          textInputAction:
                              TextInputAction.next,

                          autocorrect: false,

                          style: const TextStyle(
                            fontSize: 16,
                            color: _ink,
                          ),

                          decoration: _decoration(
                            'Enter your username',
                            Icons.person_outline_rounded,
                          ),

                          validator: (value) {
                            if ((value ?? '')
                                .trim()
                                .isEmpty) {
                              return 'Please enter your username.';
                            }

                            if (!AuthService.isValidUsername(
                              value!,
                            )) {
                              return 'Use 3-32 letters, numbers, '
                                  'underscores or hyphens.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 17),

                        // ---------------- PASSWORD ----------------

                        _label('Password'),

                        TextFormField(
                          controller: _password,

                          enabled: !_busy,

                          obscureText: _hidePassword,

                          enableSuggestions: false,

                          autocorrect: false,

                          autofillHints: [
                            _register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],

                          textInputAction: _register
                              ? TextInputAction.next
                              : TextInputAction.done,

                          onFieldSubmitted: (_) {
                            if (!_register) _submit();
                          },

                          style: const TextStyle(
                            fontSize: 16,
                            color: _ink,
                          ),

                          decoration: _decoration(
                            'Enter your password',
                            Icons.lock_outline_rounded,

                            suffix: _visibility(
                              _hidePassword,
                              () => setState(() {
                                _hidePassword =
                                    !_hidePassword;
                              }),
                            ),
                          ),

                          validator: (value) {
                            if ((value ?? '').isEmpty) {
                              return 'Please enter your password.';
                            }

                            if (_register &&
                                value!.length < 6) {
                              return 'Password must contain '
                                  'at least 6 characters.';
                            }

                            return null;
                          },
                        ),

                        // ---------------- CONFIRM PASSWORD ----------------

                        if (_register) ...[
                          const SizedBox(height: 17),

                          _label('Confirm password'),

                          TextFormField(
                            controller: _confirmation,

                            enabled: !_busy,

                            obscureText: _hideConfirmation,

                            enableSuggestions: false,

                            autocorrect: false,

                            autofillHints: const [
                              AutofillHints.newPassword,
                            ],

                            textInputAction:
                                TextInputAction.done,

                            onFieldSubmitted: (_) {
                              _submit();
                            },

                            style: const TextStyle(
                              fontSize: 16,
                              color: _ink,
                            ),

                            decoration: _decoration(
                              'Re-enter your password',
                              Icons.lock_outline_rounded,

                              suffix: _visibility(
                                _hideConfirmation,
                                () => setState(() {
                                  _hideConfirmation =
                                      !_hideConfirmation;
                                }),
                              ),
                            ),

                            validator: (value) {
                              if (value != _password.text) {
                                return 'Passwords do not match.';
                              }

                              return null;
                            },
                          ),
                        ],

                        // ---------------- SUCCESS MESSAGE ----------------

                        if (_success != null) ...[
                          const SizedBox(height: 14),

                          Container(
                            padding:
                                const EdgeInsets.all(14),

                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F0EB),

                              borderRadius:
                                  BorderRadius.circular(12),
                            ),

                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  color: _green,
                                  size: 21,
                                ),

                                const SizedBox(width: 10),

                                Expanded(
                                  child: Semantics(
                                    liveRegion: true,

                                    child: Text(
                                      _success!,

                                      style: const TextStyle(
                                        color: _green,
                                        height: 1.4,

                                        fontWeight:
                                            FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // ---------------- ERROR MESSAGE ----------------

                        if (_error != null) ...[
                          const SizedBox(height: 14),

                          Container(
                            padding:
                                const EdgeInsets.all(14),

                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEEEE),

                              borderRadius:
                                  BorderRadius.circular(12),
                            ),

                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Color(0xFFAE302B),
                                  size: 21,
                                ),

                                const SizedBox(width: 10),

                                Expanded(
                                  child: Semantics(
                                    liveRegion: true,

                                    child: Text(
                                      _error!,

                                      style: const TextStyle(
                                        color: Color(
                                          0xFFAE302B,
                                        ),

                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        // ---------------- SUBMIT BUTTON ----------------

                        FilledButton(
                          onPressed:
                              _busy ? null : _submit,

                          style: FilledButton.styleFrom(
                            backgroundColor: _green,
                            foregroundColor: Colors.white,

                            minimumSize:
                                const Size.fromHeight(58),

                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(15),
                            ),
                          ),

                          child: _busy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,

                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )

                              : Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,

                                  children: [
                                    Text(
                                      _register
                                          ? 'Create account'
                                          : 'Sign in to Memora',

                                      style: const TextStyle(
                                        fontSize: 16,

                                        fontWeight:
                                            FontWeight.w700,
                                      ),
                                    ),

                                    const SizedBox(width: 10),

                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 20,
                                    ),
                                  ],
                                ),
                        ),

                        const SizedBox(height: 16),

                        // Switch between Login and Register.
                        Wrap(
                          alignment: WrapAlignment.center,

                          crossAxisAlignment:
                              WrapCrossAlignment.center,

                          children: [
                            Text(
                              _register
                                  ? 'Already have an account?'
                                  : 'New to Memora?',

                              style: const TextStyle(
                                color: _muted,
                                fontSize: 14,
                              ),
                            ),

                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () =>
                                      _switchMode(!_register),

                              child: Text(
                                _register
                                    ? 'Log in'
                                    : 'Create an account',

                                style: const TextStyle(
                                  color: _green,

                                  fontWeight:
                                      FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  // ---------------- MODE BUTTON ----------------

  Widget _modeButton(String title, bool register) {
    final selected = _register == register;

    return Semantics(
      selected: selected,

      child: TextButton(
        onPressed: _busy
            ? null
            : () => _switchMode(register),

        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),

          foregroundColor:
              selected ? _ink : _muted,

          backgroundColor:
              selected ? Colors.white : Colors.transparent,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),

        child: Text(
          title,

          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),

    child: Text(
      text,

      style: const TextStyle(
        color: _ink,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _visibility(
    bool hidden,
    VoidCallback toggle,
  ) => IconButton(
    onPressed: _busy ? null : toggle,

    tooltip:
        hidden ? 'Show password' : 'Hide password',

    icon: Icon(
      hidden
          ? Icons.visibility_outlined
          : Icons.visibility_off_outlined,

      size: 22,
      color: _muted,
    ),
  );

  InputDecoration _decoration(
    String hint,
    IconData icon, {
    Widget? suffix,
  }) {
    OutlineInputBorder border(
      Color color, [
      double width = 1,
    ]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),

      borderSide: BorderSide(
        color: color,
        width: width,
      ),
    );

    return InputDecoration(
      hintText: hint,

      hintStyle: const TextStyle(
        color: _muted,
        fontSize: 15,
      ),

      filled: true,

      fillColor: const Color(0xFFFBFCFA),

      prefixIcon: Icon(
        icon,
        color: _green,
        size: 21,
      ),

      suffixIcon: suffix,

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 19,
      ),

      border: border(_line),

      enabledBorder: border(_line),

      focusedBorder: border(_green, 2),

      disabledBorder: border(_line),

      errorBorder:
          border(const Color(0xFFAE302B)),

      focusedErrorBorder:
          border(const Color(0xFFAE302B), 2),
    );
  }
}

// ---------------- MEMORA LOGO ----------------

class _MemoraMark extends StatelessWidget {
  const _MemoraMark();

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,

    decoration: BoxDecoration(
      color: const Color(0xFF32665B),

      borderRadius: BorderRadius.circular(14),
    ),

    child: const Icon(
      Icons.auto_awesome_rounded,
      color: Color(0xFFF1E5B7),
      size: 24,
    ),
  );
}

// ---------------- LEFT MEMORY PANEL ----------------

class _MemoryPanel extends StatelessWidget {
  const _MemoryPanel();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),

    child: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,

          colors: [
            Color(0xFF183C36),
            Color(0xFF29594F),
            Color(0xFF427467),
          ],
        ),
      ),

      child: Stack(
        children: [
          const Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _MemoryArtwork(),
              ),
            ),
          ),

          LayoutBuilder(
            builder: (context, box) {
              final p =
                  box.maxWidth < 500 ? 30.0 : 44.0;

              return Padding(
                padding: EdgeInsets.all(p),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.wb_sunny_outlined,
                          size: 20,
                          color: Color(0xFFF0DEAE),
                        ),

                        SizedBox(width: 9),

                        Flexible(
                          child: Text(
                            'A LITTLE MORE PEACE OF MIND',

                            style: TextStyle(
                              color: Color(0xFFF0DEAE),
                              fontSize: 11,
                              letterSpacing: 1.8,

                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    Flexible(
                      flex: 5,

                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            Text(
                              'Every memory\nmatters.',

                              style: TextStyle(
                                color: Colors.white,

                                fontSize:
                                    box.maxWidth < 500
                                        ? 44
                                        : 57,

                                height: 1.06,
                                letterSpacing: -2.1,

                                fontWeight:
                                    FontWeight.w800,
                              ),
                            ),

                            const SizedBox(height: 18),

                            const Text(
                              'Remember the little things.\n'
                              'Rediscover familiar moments.\n'
                              'Feel more connected, every day.',

                              style: TextStyle(
                                color: Color(0xFFE0EDE5),
                                fontSize: 19,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Spacer(flex: 4),

                    Wrap(
                      spacing: 10,
                      runSpacing: 10,

                      children: const [
                        _FeatureChip(
                          icon: Icons.photo_library_outlined,
                          text: 'Visual memories',
                        ),

                        _FeatureChip(
                          icon: Icons.auto_awesome_outlined,
                          text: 'AI assistance',
                        ),

                        _FeatureChip(
                          icon: Icons.favorite_border_rounded,
                          text: 'Caregiver support',
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

// ---------------- FEATURE CHIPS ----------------

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 13,
      vertical: 10,
    ),

    decoration: BoxDecoration(
      color: const Color(0x18FFFFFF),

      border: Border.all(
        color: const Color(0x36FFFFFF),
      ),

      borderRadius: BorderRadius.circular(30),
    ),

    child: Row(
      mainAxisSize: MainAxisSize.min,

      children: [
        Icon(
          icon,
          size: 17,
          color: const Color(0xFFF0DEAE),
        ),

        const SizedBox(width: 7),

        Text(
          text,

          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );
}

// ---------------- MEMORY ARTWORK ----------------

class _MemoryArtwork extends CustomPainter {
  const _MemoryArtwork();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide;

    final center = Offset(
      size.width * .82,
      size.height * .65,
    );

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x28E4F0DE);

    for (final radius in [.19, .32, .45, .58]) {
      canvas.drawCircle(
        center,
        unit * radius,
        ring,
      );
    }

    canvas.drawCircle(
      center,
      unit * .24,

      Paint()..color = const Color(0x166FE1BA),
    );

    final dots = Paint()
      ..color = const Color(0x88F0DEAE);

    for (final offset in [
      const Offset(-.31, .07),
      const Offset(.09, -.33),
      const Offset(-.13, .27),
      const Offset(-.35, -.29),
    ]) {
      canvas.drawCircle(
        center + offset * unit,
        3.5,
        dots,
      );
    }

    final w = unit * .28;
    final h = w * .83;

    void photo(
      Offset position,
      double angle,
      Color background,
    ) {
      canvas.save();

      canvas.translate(
        position.dx,
        position.dy,
      );

      canvas.rotate(angle);

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: w,
          height: h,
        ),

        const Radius.circular(13),
      );

      canvas.drawRRect(
        rect,

        Paint()..color = background,
      );

      canvas.drawRRect(
        rect,

        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0x77E2EDCE),
      );

      final inner = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          -w * .41,
          -h * .37,
          w * .82,
          h * .58,
        ),

        const Radius.circular(8),
      );

      canvas.save();
      canvas.clipRRect(inner);

      canvas.drawRRect(
        inner,

        Paint()..color = const Color(0x506FC1A5),
      );

      canvas.drawCircle(
        Offset(w * .18, -h * .18),
        w * .09,

        Paint()..color = const Color(0xA8F5D99E),
      );

      final hills = Path()
        ..moveTo(-w * .5, h * .21)
        ..lineTo(-w * .16, -h * .17)
        ..lineTo(w * .04, h * .05)
        ..lineTo(w * .23, -h * .05)
        ..lineTo(w * .5, h * .21)
        ..close();

      canvas.drawPath(
        hills,

        Paint()..color = const Color(0xB58DC5A6),
      );

      canvas.restore();

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            -w * .4,
            h * .28,
            w * .45, 
            3,
          ),

          const Radius.circular(2),
        ),

        Paint()..color = const Color(0x88E2EDCE),
      );

      canvas.restore();
    }

    photo(
      center + Offset(-w * .34, -h * .32),
      -.18,
      const Color(0x60477E6D),
    );

    photo(
      center + Offset(w * .22, w * 0 + h * .32),
      .15,
      const Color(0xA3568C79),
    );
  }

  @override
  bool shouldRepaint(
    covariant _MemoryArtwork oldDelegate,
  ) => false;
}