
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'theme/memora_theme.dart';

import 'features/caregiving/caregiving_module.dart';
import 'features/caregiving/ui/caregiving_view_model.dart';
import 'features/caregiving/ui/caregiver_workspace.dart';
import 'features/caregiving/infrastructure/firestore_caregiving_repository.dart';
import 'features/caregiving/infrastructure/local_care_firebase.dart';

import 'features/wellbeing/wellbeing_module.dart';
import 'features/wellbeing/ui/wellbeing_view_model.dart';
import 'features/wellbeing/infrastructure/firestore_wellbeing_repository.dart';

class CaregiverPreviewPage extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String caregiverName;

  const CaregiverPreviewPage({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.caregiverName,
  });

  @override
  State<CaregiverPreviewPage> createState() =>
      _CaregiverPreviewPageState();
}

class _CaregiverPreviewPageState
    extends State<CaregiverPreviewPage> {

  CaregivingViewModel? _caregiving;
  WellbeingViewModel? _wellbeing;

  late final Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _initialize();
  }

  // ==========================================
  // VERIFY CAREGIVER ASSIGNMENT
  // ==========================================

  Future<void> _initialize() async {
    if (!kDebugMode) {
      throw StateError(
        'This workspace is currently for local testing.',
      );
    }

    final firestore =
        await LocalCareFirebase.connect();

    final caregiverUid =
        LocalCareFirebase.caregiverUid;

    if (caregiverUid == null) {
      throw StateError(
        'Caregiver is not authenticated.',
      );
    }

    final patientId = widget.patientId;

    // Verify the caregiver-patient relationship.
    final assignment = await firestore
        .collection('caregivers')
        .doc(caregiverUid)
        .collection('assignedPatients')
        .doc(patientId)
        .get(const GetOptions(source: Source.server));

    if (!assignment.exists) {
      throw StateError(
        'You are not assigned to this patient.',
      );
    }

    // Verify the existing patient profile.
    final patient = await firestore
        .collection('patients')
        .doc(patientId)
        .get(const GetOptions(source: Source.server));

    if (!patient.exists) {
      throw StateError(
        'The assigned patient profile does not exist.',
      );
    }

    if (!mounted) return;

    // Initialize patient-specific repositories.
    final caregivingRepository =
        FirestoreCaregivingRepository(firestore);

    final wellbeingRepository =
        FirestoreWellbeingRepository(firestore);

    // Initialize UC-02.
    final caregiving =
        await CaregivingModule.createViewModel(
      patientId: patientId,
      repository: caregivingRepository,
    );

    if (!mounted) {
      caregiving.dispose();
      return;
    }

    try {
      // Initialize UC-04.
      final wellbeing = WellbeingModule.create(
        patientId: patientId,
        repository: wellbeingRepository,

        loadRoutines: () {
          return caregiving.service.getRoutines(
            patientId,
          );
        },
      );

      _caregiving = caregiving;
      _wellbeing = wellbeing;

    } catch (_) {
      caregiving.dispose();
      rethrow;
    }
  }

  @override
  void dispose() {
    _wellbeing?.dispose();
    _caregiving?.dispose();
    super.dispose();
  }

  // ==========================================
  // MEMORA DESIGN SYSTEM
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: MemoraTheme.lightTheme.copyWith(
        cardTheme: CardThemeData(
          color: MemoraTheme.surface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,

          margin: const EdgeInsets.symmetric(
            vertical: 6,
            horizontal: 4,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),

            side: const BorderSide(
              color: MemoraTheme.border,
            ),
          ),
        ),
      ),

      child: FutureBuilder<void>(
        future: _initialization,

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorScreen(
              snapshot.error.toString(),
            );
          }

          if (snapshot.connectionState !=
              ConnectionState.done) {
            return _buildLoadingScreen();
          }

          return CaregiverWorkspace(
            caregivingViewModel: _caregiving!,
            wellbeingViewModel: _wellbeing!,
            patientName: widget.patientName,
            caregiverName: widget.caregiverName,
          );
        },
      ),
    );
  }

  // ==========================================
  // LOADING SCREEN
  // ==========================================

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: MemoraTheme.background,

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            const CircularProgressIndicator(
              color: MemoraTheme.primary,
            ),

            const SizedBox(height: 24),

            Text(
              'Preparing ${widget.patientName}\'s workspace...',

              style: const TextStyle(
                color: MemoraTheme.textDark,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Verifying caregiver access',

              style: TextStyle(
                color: MemoraTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // ERROR SCREEN
  // ==========================================

  Widget _buildErrorScreen(String error) {
    return Scaffold(
      backgroundColor: MemoraTheme.background,

      appBar: AppBar(
        title: const Text('Workspace unavailable'),
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 500,
            ),

            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(30),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: MemoraTheme.primary,
                      size: 48,
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'Unable to open workspace',

                      style: TextStyle(
                        color: MemoraTheme.textDark,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Check your patient assignment '
                      'and Firebase connection.',

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        color: MemoraTheme.textMuted,
                      ),
                    ),

                    const SizedBox(height: 20),

                    SelectableText(
                      error,
                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        color: MemoraTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 24),

                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).maybePop();
                      },

                      icon: const Icon(
                        Icons.arrow_back_rounded,
                      ),

                      label: const Text(
                        'Return to dashboard',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
