
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'caregiver_dashboard_screen.dart';
import '../theme/memora_theme.dart';
import '../features/caregiving/infrastructure/local_care_firebase.dart';

class CaregiverLoginScreen extends StatefulWidget {
  const CaregiverLoginScreen({super.key});

  @override
  State<CaregiverLoginScreen> createState() =>
      _CaregiverLoginScreenState();
}

class _CaregiverLoginScreenState
    extends State<CaregiverLoginScreen> {
  final TextEditingController emailController =
      TextEditingController(
    text: 'caregiver_test@memora.example.com',
  );

  final TextEditingController passwordController =
      TextEditingController();

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  bool _busy = false;
  bool _hidePassword = true;

  String? _errorMessage;

  // ==========================================
  // CAREGIVER FIREBASE LOGIN
  // ==========================================

  Future<void> _login() async {
    if (_busy ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      await LocalCareFirebase.connect(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (!mounted) {
        await LocalCareFirebase.signOut();
        return;
      }

      passwordController.clear();

      // Open the dashboard only after successful
      // Firebase caregiver authentication.
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              const CaregiverDashboardScreen(),
        ),
      );

      // End the caregiver session when returning
      // from the caregiver dashboard.
      await LocalCareFirebase.signOut();

    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      String message;

      switch (error.code) {
        case 'invalid-email':
          message = 'Enter a valid email address.';
          break;

        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          message = 'Invalid email or password.';
          break;

        case 'network-request-failed':
          message =
              'Check that the Firebase emulator is running.';
          break;

        case 'user-disabled':
          message = 'This caregiver account is disabled.';
          break;

        case 'too-many-requests':
          message =
              'Too many attempts. Please try again later.';
          break;

        default:
          message =
              'Unable to sign in. Check your credentials.';
      }

      setState(() {
        _errorMessage = message;
      });

    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Unable to connect to the caregiver service. '
            'Check that the Firebase emulators are running.';
      });

    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _returnToPatientLogin() {
    if (_busy) return;

    Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MemoraTheme.background,

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 960;

            final compact =
                constraints.maxWidth < 520;

            final padding =
                compact ? 16.0 : 36.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1440,
                ),

                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    padding,
                    20,
                    padding,
                    20,
                  ),

                  child: Column(
                    children: [
                      _buildHeader(compact),

                      const SizedBox(height: 24),

                      Expanded(
                        child: wide
                            ? Row(
                                children: [
                                  Expanded(
                                    flex: 11,
                                    child: _buildCarePanel(),
                                  ),

                                  const SizedBox(width: 24),

                                  Expanded(
                                    flex: 10,
                                    child: _buildLoginPanel(),
                                  ),
                                ],
                              )
                            : _buildLoginPanel(),
                      ),

                      const SizedBox(height: 16),

                      const Text(
                        'Memora • Recall. Organize. Thrive.',

                        textAlign: TextAlign.center,

                        style: TextStyle(
                          color: MemoraTheme.textMuted,
                          fontSize: 12,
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
    );
  }

  // ==========================================
  // MEMORA HEADER
  // ==========================================

  Widget _buildHeader(bool compact) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,

          decoration: BoxDecoration(
            color: MemoraTheme.primary,

            borderRadius:
                BorderRadius.circular(14),
          ),

          child: const Icon(
            Icons.auto_awesome_rounded,
            color: MemoraTheme.gold,
            size: 25,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Text(
            'memora',

            maxLines: 1,
            overflow: TextOverflow.ellipsis,

            style: TextStyle(
              color: MemoraTheme.textDark,
              fontSize: compact ? 23 : 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
            ),
          ),
        ),

        OutlinedButton.icon(
          onPressed:
              _busy ? null : _returnToPatientLogin,

          icon: const Icon(
            Icons.arrow_back_rounded,
            size: 18,
          ),

          label: const Text('Patient Login'),

          style: OutlinedButton.styleFrom(
            foregroundColor: MemoraTheme.primary,

            minimumSize: const Size(0, 48),

            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 20,
              vertical: 12,
            ),

            side: const BorderSide(
              color: MemoraTheme.border,
            ),

            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // LEFT CAREGIVER PANEL
  // ==========================================

  Widget _buildCarePanel() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,

          colors: [
            Color(0xFF183C36),
            MemoraTheme.forest,
            Color(0xFF427467),
          ],
        ),

        borderRadius: BorderRadius.circular(28),
      ),

      clipBehavior: Clip.antiAlias,

      child: Stack(
        children: [
          const Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _CaregiverArtwork(),
              ),
            ),
          ),

          LayoutBuilder(
            builder: (context, constraints) {
              final padding =
                  constraints.maxWidth < 500
                      ? 30.0
                      : 44.0;

              return SingleChildScrollView(
                padding: EdgeInsets.all(padding),

                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        (constraints.maxHeight -
                                padding * 2)
                            .clamp(0.0, double.infinity)
                            .toDouble(),
                  ),

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,

                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.favorite_border_rounded,
                            color: MemoraTheme.gold,
                            size: 23,
                          ),

                          SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              'CARE WITH CONFIDENCE',

                              style: TextStyle(
                                color: MemoraTheme.gold,
                                fontSize: 12,
                                letterSpacing: 1.7,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      Padding(
                        padding:
                            const EdgeInsets.symmetric(
                          vertical: 55,
                        ),

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            Text(
                              'Together,\nevery memory\nmatters.',

                              style: TextStyle(
                                color: Colors.white,

                                fontSize:
                                    constraints.maxWidth <
                                            500
                                        ? 40
                                        : 54,

                                fontWeight:
                                    FontWeight.w800,

                                letterSpacing: -1.8,
                                height: 1.1,
                              ),
                            ),

                            const SizedBox(height: 22),

                            const Text(
                              'Support your loved ones.\n'
                              'Stay connected.\n'
                              'Make every day more meaningful.',

                              style: TextStyle(
                                color: Color(0xFFE0EDE5),
                                fontSize: 19,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Wrap(
                        spacing: 10,
                        runSpacing: 12,

                        children: [
                          _CareFeature(
                            icon:
                                Icons.photo_library_outlined,
                            label: 'Personal memories',
                          ),

                          _CareFeature(
                            icon:
                                Icons.volunteer_activism_outlined,
                            label: 'Personalized care',
                          ),

                          _CareFeature(
                            icon:
                                Icons.favorite_border_rounded,
                            label: 'Emotional well-being',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ==========================================
  // RIGHT LOGIN PANEL
  // ==========================================

  Widget _buildLoginPanel() {
    return Container(
      decoration: BoxDecoration(
        color: MemoraTheme.surface,

        borderRadius: BorderRadius.circular(28),

        border: Border.all(
          color: MemoraTheme.border,
        ),

        boxShadow: const [
          BoxShadow(
            color: Color(0x09233C38),
            blurRadius: 30,
            offset: Offset(0, 12),
          ),
        ],
      ),

      child: LayoutBuilder(
        builder: (context, constraints) {
          final padding =
              constraints.maxWidth < 420
                  ? 22.0
                  : 36.0;

          return SingleChildScrollView(
            padding: EdgeInsets.all(padding),

            keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,

            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    (constraints.maxHeight -
                            padding * 2)
                        .clamp(0.0, double.infinity)
                        .toDouble(),
              ),

              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 430,
                  ),

                  child: Form(
                    key: _formKey,

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,

                      children: [
                        Align(
                          alignment: Alignment.centerLeft,

                          child: Container(
                            width: 70,
                            height: 70,

                            decoration: BoxDecoration(
                              color: MemoraTheme.softGreen,

                              borderRadius:
                                  BorderRadius.circular(21),
                            ),

                            child: const Icon(
                              Icons.volunteer_activism_outlined,
                              color: MemoraTheme.primary,
                              size: 36,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        Align(
                          alignment: Alignment.centerLeft,

                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 9,
                            ),

                            decoration: BoxDecoration(
                              color: MemoraTheme.softGreen,

                              borderRadius:
                                  BorderRadius.circular(30),
                            ),

                            child: const Text(
                              'YOUR CAREGIVER PORTAL',

                              style: TextStyle(
                                color: MemoraTheme.primary,
                                fontSize: 10,
                                letterSpacing: 1.3,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        const Text(
                          'Welcome, caregiver.',

                          style: TextStyle(
                            color: MemoraTheme.textDark,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                            height: 1.15,
                          ),
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Support the people who matter '
                          'most, one memory at a time.',

                          style: TextStyle(
                            color: MemoraTheme.textMuted,
                            fontSize: 16,
                            height: 1.6,
                          ),
                        ),

                        const SizedBox(height: 30),

                        // ==================================
                        // CAREGIVER EMAIL
                        // ==================================

                        const Text(
                          'Caregiver email',

                          style: TextStyle(
                            color: MemoraTheme.textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),

                        const SizedBox(height: 10),

                        TextFormField(
                          controller: emailController,

                          enabled: !_busy,

                          keyboardType:
                              TextInputType.emailAddress,

                          textInputAction:
                              TextInputAction.next,

                          autocorrect: false,

                          decoration: _inputDecoration(
                            hintText: 'Enter your email',
                            icon: Icons.email_outlined,
                          ),

                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Enter your email.';
                            }

                            if (!RegExp(
                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                            ).hasMatch(value.trim())) {
                              return 'Enter a valid email.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 20),

                        // ==================================
                        // CAREGIVER PASSWORD
                        // ==================================

                        const Text(
                          'Password',

                          style: TextStyle(
                            color: MemoraTheme.textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),

                        const SizedBox(height: 10),

                        TextFormField(
                          controller: passwordController,

                          enabled: !_busy,

                          obscureText: _hidePassword,

                          autocorrect: false,
                          enableSuggestions: false,

                          textInputAction:
                              TextInputAction.done,

                          onFieldSubmitted: (_) {
                            _login();
                          },

                          decoration: _inputDecoration(
                            hintText: 'Enter your password',
                            icon: Icons.lock_outline,

                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Show password'
                                  : 'Hide password',

                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,

                                color: MemoraTheme.primary,
                              ),

                              onPressed: _busy
                                  ? null
                                  : () {
                                      setState(() {
                                        _hidePassword =
                                            !_hidePassword;
                                      });
                                    },
                            ),
                          ),

                          validator: (value) {
                            if (value == null ||
                                value.isEmpty) {
                              return 'Enter your password.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Local development account. '
                          'Use emulator credentials only.',

                          style: TextStyle(
                            color: MemoraTheme.textMuted,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),

                        // ==================================
                        // AUTHENTICATION ERROR
                        // ==================================

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),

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
                                  color: Colors.red,
                                  size: 21,
                                ),

                                const SizedBox(width: 10),

                                Expanded(
                                  child: Text(
                                    _errorMessage!,

                                    style: const TextStyle(
                                      color: Color(0xFFB42318),
                                      fontSize: 13,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 26),

                        // ==================================
                        // LOGIN BUTTON
                        // ==================================

                        FilledButton(
                          onPressed: _busy ? null : _login,

                          style: FilledButton.styleFrom(
                            backgroundColor:
                                MemoraTheme.primary,

                            foregroundColor: Colors.white,

                            minimumSize:
                                const Size.fromHeight(58),

                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(15),
                            ),
                          ),

                          child: _busy
                              ? const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,

                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,

                                      child:
                                          CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    ),

                                    SizedBox(width: 12),

                                    Text('Signing in...'),
                                  ],
                                )
                              : const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,

                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Login as caregiver',

                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight:
                                              FontWeight.w700,
                                        ),
                                      ),
                                    ),

                                    SizedBox(width: 12),

                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 21,
                                    ),
                                  ],
                                ),
                        ),

                        const SizedBox(height: 26),

                        const Divider(
                          color: MemoraTheme.border,
                        ),

                        const SizedBox(height: 12),

                        TextButton.icon(
                          onPressed: _busy
                              ? null
                              : _returnToPatientLogin,

                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            size: 18,
                          ),

                          label: const Text(
                            'Return to patient login',
                          ),

                          style: TextButton.styleFrom(
                            foregroundColor:
                                MemoraTheme.primary,

                            minimumSize:
                                const Size(0, 48),

                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        Container(
                          padding:
                              const EdgeInsets.all(17),

                          decoration: BoxDecoration(
                            color: MemoraTheme.softGreen,

                            borderRadius:
                                BorderRadius.circular(15),
                          ),

                          child: const Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,

                            children: [
                              Icon(
                                Icons.favorite_border_rounded,
                                color: MemoraTheme.primary,
                                size: 24,
                              ),

                              SizedBox(width: 12),

                              Expanded(
                                child: Text(
                                  'A little care can make '
                                  'a meaningful difference '
                                  'every day.',

                                  style: TextStyle(
                                    color: MemoraTheme.textMuted,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // REUSABLE INPUT DECORATION
  // ==========================================

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,

      hintStyle: const TextStyle(
        color: MemoraTheme.textMuted,
        fontSize: 15,
      ),

      prefixIcon: Icon(
        icon,
        color: MemoraTheme.primary,
      ),

      suffixIcon: suffixIcon,

      filled: true,
      fillColor: const Color(0xFFFBFCFA),

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 20,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: const BorderSide(
          color: MemoraTheme.border,
        ),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: const BorderSide(
          color: MemoraTheme.border,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: const BorderSide(
          color: MemoraTheme.primary,
          width: 2,
        ),
      ),
    );
  }
}

// ==========================================
// CAREGIVER FEATURE CHIPS
// ==========================================

class _CareFeature extends StatelessWidget {
  final IconData icon;
  final String label;

  const _CareFeature({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 11,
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
            color: MemoraTheme.gold,
            size: 17,
          ),

          const SizedBox(width: 8),

          Text(
            label,

            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// CUSTOM CAREGIVER ARTWORK
// ==========================================

class _CaregiverArtwork extends CustomPainter {
  const _CaregiverArtwork();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide;

    final center = Offset(
      size.width * 0.80,
      size.height * 0.72,
    );

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x30E4F0DE);

    for (final radius in [
      0.18,
      0.30,
      0.43,
      0.57,
    ]) {
      canvas.drawCircle(
        center,
        unit * radius,
        ringPaint,
      );
    }

    canvas.drawCircle(
      center,
      unit * 0.25,

      Paint()
        ..color = const Color(0x226FE1BA),
    );

    final heartSize = unit * 0.20;

    canvas.save();

    canvas.translate(
      center.dx,
      center.dy,
    );

    final heart = Path()
      ..moveTo(0, heartSize * 0.80)

      ..cubicTo(
        -heartSize * 1.6,
        -heartSize * 0.2,
        -heartSize * 0.8,
        -heartSize * 1.3,
        0,
        -heartSize * 0.5,
      )

      ..cubicTo(
        heartSize * 0.8,
        -heartSize * 1.3,
        heartSize * 1.6,
        -heartSize * 0.2,
        0,
        heartSize * 0.80,
      )

      ..close();

    canvas.drawPath(
      heart,

      Paint()
        ..color = const Color(0x5594C5AC),
    );

    canvas.drawPath(
      heart,

      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x99F0DEAE),
    );

    final pulse = Path()
      ..moveTo(-heartSize * 0.65, 0)
      ..lineTo(-heartSize * 0.30, 0)
      ..lineTo(-heartSize * 0.12, -heartSize * 0.30)
      ..lineTo(heartSize * 0.12, heartSize * 0.30)
      ..lineTo(heartSize * 0.30, 0)
      ..lineTo(heartSize * 0.65, 0);

    canvas.drawPath(
      pulse,

      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = MemoraTheme.gold,
    );

    canvas.restore();

    final dotPaint = Paint()
      ..color = const Color(0x99F0DEAE);

    for (final offset in [
      const Offset(-0.30, -0.20),
      const Offset(0.12, -0.35),
      const Offset(-0.35, 0.10),
      const Offset(0.05, 0.30),
    ]) {
      canvas.drawCircle(
        center + offset * unit,
        3.5,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant _CaregiverArtwork oldDelegate,
  ) => false;
}
