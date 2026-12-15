
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/database_service.dart';
import '../models/item.dart';
import '../models/user.dart';

import '../features/memory/ui/add_memory_screen.dart';
import '../features/memory/ui/caregiver_insights_screen.dart';

import '../features/caregiving/infrastructure/local_care_firebase.dart';

import '../theme/memora_theme.dart';
import '../caregiver_workspace_page.dart';

// ============================================
// ASSIGNED PATIENT MODEL
// ============================================

class _AssignedPatient {
  final String id;
  final String name;
  final User? localUser;

  const _AssignedPatient({
    required this.id,
    required this.name,
    this.localUser,
  });
}

// ============================================
// CAREGIVER DASHBOARD
// ============================================

class CaregiverDashboardScreen extends StatefulWidget {
  const CaregiverDashboardScreen({super.key});

  @override
  State<CaregiverDashboardScreen> createState() =>
      _CaregiverDashboardScreenState();
}

class _CaregiverDashboardScreenState
    extends State<CaregiverDashboardScreen> {
  final db = DatabaseService();

  List<_AssignedPatient> _patients = [];
  List<Item> _items = [];

  String? _selectedPatientId;
  String _caregiverName = 'Caregiver';

  bool _loadingPatients = true;
  bool _loadingItems = false;

  String? _errorMessage;
  String? _itemsError;

  int _selectionVersion = 0;

  _AssignedPatient? get _selectedPatient {
    for (final patient in _patients) {
      if (patient.id == _selectedPatientId) {
        return patient;
      }
    }

    return null;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadAssignedPatients();
      }
    });
  }

  // ==========================================
  // REUSE AUTHENTICATED CAREGIVER SESSION
  // ==========================================

  Future<FirebaseFirestore> _connectCaregiver() async {
    if (!LocalCareFirebase.isConnected) {
      throw StateError(
        'Please return to the caregiver login screen '
        'and sign in.',
      );
    }

    return LocalCareFirebase.connect();
  }

  // ==========================================
  // LOAD ASSIGNED PATIENTS FROM FIREBASE
  // ==========================================

  Future<void> _loadAssignedPatients() async {
    final version = ++_selectionVersion;

    setState(() {
      _loadingPatients = true;
      _loadingItems = false;
      _errorMessage = null;
      _itemsError = null;
      _selectedPatientId = null;
      _patients = [];
      _items = [];
    });

    try {
      if (!kDebugMode) {
        throw StateError(
          'Caregiver access is currently '
          'available for local testing only.',
        );
      }

      // Reuse the authenticated caregiver session.
      final firestore = await _connectCaregiver();

      final caregiverUid =
          LocalCareFirebase.caregiverUid;

      if (caregiverUid == null) {
        throw StateError(
          'Caregiver authentication is required.',
        );
      }

      // Retrieve the authenticated caregiver.
      final caregiverReference = firestore
          .collection('caregivers')
          .doc(caregiverUid);

      final caregiver = await caregiverReference.get(
        const GetOptions(source: Source.server),
      );

      final caregiverName =
          caregiver.data()?['name'];

      // Retrieve only this caregiver's assignments.
      final assignments = await caregiverReference
          .collection('assignedPatients')
          .get(
            const GetOptions(source: Source.server),
          );

      final assignedIds = assignments.docs
          .map((document) => document.id)
          .toSet();

      // Match assigned patients with existing
      // SQLite profiles for legacy functionality.
      final localUsers = <String, User>{};

      try {
        final users = await db.getAllUsers();

        for (final user in users) {
          final uid = user.firebaseUid;

          if (uid != null &&
              assignedIds.contains(uid)) {
            localUsers[uid] = user;
          }
        }
      } catch (error) {
        debugPrint(
          'Local patient profiles unavailable.',
        );
      }

      final patients = <_AssignedPatient>[];

      for (final document in assignments.docs) {
        final patientId = document.id;

        final profile = await firestore
            .collection('patients')
            .doc(patientId)
            .get(
              const GetOptions(source: Source.server),
            );

        // Assignments must reference existing patients.
        if (!profile.exists) {
          continue;
        }

        final profileName = profile.data()?['name'];

        final assignmentName =
            document.data()['patientName'];

        final name = profileName is String &&
                profileName.trim().isNotEmpty
            ? profileName
            : assignmentName is String &&
                    assignmentName.trim().isNotEmpty
                ? assignmentName
                : 'Patient';

        patients.add(
          _AssignedPatient(
            id: patientId,
            name: name,
            localUser: localUsers[patientId],
          ),
        );
      }

      patients.sort(
        (a, b) => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
      );

      if (!mounted ||
          version != _selectionVersion) {
        return;
      }

      setState(() {
        _patients = patients;

        _caregiverName =
            caregiverName is String &&
                    caregiverName.trim().isNotEmpty
                ? caregiverName
                : 'Caregiver';

        _loadingPatients = false;
      });

      debugPrint(
        'Assigned patient profiles loaded: '
        '${patients.length}',
      );

    } catch (error) {
      if (!mounted ||
          version != _selectionVersion) {
        return;
      }

      setState(() {
        _errorMessage = error.toString();
        _loadingPatients = false;
      });
    }
  }

  // ==========================================
  // PATIENT SELECTION
  // ==========================================

  Future<void> _selectPatient(
    String patientId,
  ) async {
    final version = ++_selectionVersion;

    setState(() {
      _selectedPatientId = patientId;
      _items = [];
      _itemsError = null;
      _loadingItems = false;
    });

    final patient = _selectedPatient;

    if (patient == null) return;

    await _loadBelongings(patient, version);

    if (!mounted ||
        version != _selectionVersion) {
      return;
    }

    _openWorkspace(patient);
  }

  // ==========================================
  // LOAD EXISTING LOCAL BELONGINGS
  // ==========================================

  Future<void> _loadBelongings(
    _AssignedPatient patient,
    int version,
  ) async {
    final localId = patient.localUser?.id;

    if (localId == null) return;

    setState(() {
      _loadingItems = true;
    });

    try {
      final items =
          await db.getItemsByUserId(localId);

      if (!mounted ||
          version != _selectionVersion) {
        return;
      }

      setState(() {
        _items = items;
        _loadingItems = false;
      });

    } catch (error) {
      if (!mounted ||
          version != _selectionVersion) {
        return;
      }

      setState(() {
        _loadingItems = false;
        _itemsError =
            'Unable to load local patient belongings.';
      });
    }
  }

  // ==========================================
  // OPEN PATIENT-SPECIFIC WORKSPACE
  // ==========================================

  void _openWorkspace(_AssignedPatient patient) {
    if (!LocalCareFirebase.isConnected) {
      return;
    }

    if (!_patients.any(
      (item) => item.id == patient.id,
    )) {
      return;
    }

    Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) => CaregiverPreviewPage(
          patientId: patient.id,
          patientName: patient.name,
          caregiverName: _caregiverName,
        ),
      ),
    );
  }

  // ==========================================
  // MAIN DASHBOARD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final selectedPatient = _selectedPatient;
    final localUser = selectedPatient?.localUser;
    final localId = localUser?.id;

    return Scaffold(
      backgroundColor: MemoraTheme.background,

      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,

          children: [
            Container(
              width: 38,
              height: 38,

              decoration: BoxDecoration(
                color: MemoraTheme.primary,
                borderRadius:
                    BorderRadius.circular(12),
              ),

              child: const Icon(
                Icons.auto_awesome_rounded,
                color: MemoraTheme.gold,
                size: 22,
              ),
            ),

            const SizedBox(width: 10),

            const Text(
              'memora',

              style: TextStyle(
                color: MemoraTheme.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh assigned patients',

            onPressed: _loadingPatients
                ? null
                : _loadAssignedPatients,

            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),

          // Preserve existing insights functionality.
          if (localUser != null && localId != null)
            IconButton(
              tooltip: 'Patient insights',

              icon: const Icon(
                Icons.insights_outlined,
              ),

              onPressed: () => Navigator.push(
                context,

                MaterialPageRoute(
                  builder: (_) =>
                      CaregiverInsightsScreen(
                    patientId: localId.toString(),
                    patientName: localUser.username,
                  ),
                ),
              ),
            ),

          const SizedBox(width: 12),
        ],
      ),

      // Preserve existing Add Memory functionality.
      floatingActionButton:
          localUser == null || localId == null
              ? null
              : FloatingActionButton.extended(
                  icon: const Icon(
                    Icons.add_a_photo_outlined,
                  ),

                  label: const Text('Add Memory'),

                  onPressed: () => Navigator.push(
                    context,

                    MaterialPageRoute(
                      builder: (_) => AddMemoryScreen(
                        patientId: localId.toString(),
                        caregiverName: _caregiverName,
                      ),
                    ),
                  ),
                ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 1000,
            ),

            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                24, 24, 24, 100,
              ),

              children: [
                _buildWelcomeBanner(),

                const SizedBox(height: 28),

                Text(
                  'Select your patient',

                  style: Theme.of(context)
                      .textTheme
                      .titleLarge,
                ),

                const SizedBox(height: 14),

                _buildPatientSelector(),

                const SizedBox(height: 24),

                if (selectedPatient != null) ...[
                  _buildPatientCard(selectedPatient),

                  const SizedBox(height: 24),

                  if (localId != null)
                    _buildBelongings(),

                ] else if (!_loadingPatients &&
                    _errorMessage == null)
                  _buildWelcomeCard(),

                const SizedBox(height: 20),

                const Text(
                  'Local development environment',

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
      ),
    );
  }

  // ==========================================
  // WELCOME BANNER
  // ==========================================

  Widget _buildWelcomeBanner() {
    return Container(
      padding: const EdgeInsets.all(28),

      decoration: BoxDecoration(
        color: MemoraTheme.forest,
        borderRadius: BorderRadius.circular(24),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.volunteer_activism_outlined,
            color: MemoraTheme.gold,
            size: 34,
          ),

          const SizedBox(height: 18),

          const Text(
            'YOUR CAREGIVER PORTAL',

            style: TextStyle(
              color: MemoraTheme.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Care with confidence.',

            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            'Welcome, $_caregiverName. '
            'Select an assigned patient to manage '
            'their personalized care.',

            style: const TextStyle(
              color: MemoraTheme.softGreen,
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // AUTOMATIC PATIENT DROPDOWN
  // ==========================================

  Widget _buildPatientSelector() {
    return Container(
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: MemoraTheme.surface,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: MemoraTheme.border,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            'Assigned patients (${_patients.length})',

            style: const TextStyle(
              color: MemoraTheme.textDark,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 14),

          if (_loadingPatients) ...[
            const LinearProgressIndicator(
              color: MemoraTheme.primary,
            ),

            const SizedBox(height: 12),

            const Text(
              'Loading assigned patients...',

              style: TextStyle(
                color: MemoraTheme.textMuted,
              ),
            ),

          ] else if (_errorMessage != null) ...[
            Text(
              _errorMessage!,

              style: TextStyle(
                color: Theme.of(context)
                    .colorScheme
                    .error,
              ),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _loadAssignedPatients,

              icon: const Icon(Icons.refresh),

              label: const Text('Try again'),
            ),

          ] else if (_patients.isEmpty)
            const Text(
              'No patient profiles are currently '
              'assigned to this caregiver.',

              style: TextStyle(
                color: MemoraTheme.textMuted,
              ),
            )

          else
            InputDecorator(
              decoration: const InputDecoration(
                prefixIcon: Icon(
                  Icons.person_outline_rounded,
                ),
              ),

              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,

                  dropdownColor: MemoraTheme.surface,

                  iconEnabledColor:
                      MemoraTheme.primary,

                  value: _selectedPatientId,

                  hint: const Text(
                    'Choose a patient',
                  ),

                  items: _patients.map((patient) {
                    return DropdownMenuItem<String>(
                      value: patient.id,

                      child: Text(
                        patient.name,
                        overflow:
                            TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),

                  onChanged: (value) async {
                    if (value != null) {
                      await _selectPatient(value);
                    }
                  },
                ),
              ),
            ),

          const SizedBox(height: 16),

          const Text(
            'Only patients assigned to your '
            'caregiver account appear here.',

            style: TextStyle(
              color: MemoraTheme.textMuted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WELCOME CARD
  // ==========================================

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: MemoraTheme.softGreen,
        borderRadius: BorderRadius.circular(18),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.favorite_border_rounded,
            color: MemoraTheme.primary,
            size: 32,
          ),

          SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'Personalized everyday care',

                  style: TextStyle(
                    color: MemoraTheme.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                SizedBox(height: 8),

                Text(
                  'Select an assigned patient to view '
                  'their routines, care team, '
                  'well-being and alerts.',

                  style: TextStyle(
                    color: MemoraTheme.textMuted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SELECTED PATIENT CARD
  // ==========================================

  Widget _buildPatientCard(
    _AssignedPatient patient,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: MemoraTheme.surface,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: MemoraTheme.border,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: MemoraTheme.softGreen,
                foregroundColor: MemoraTheme.primary,

                child: Icon(
                  Icons.person_outline_rounded,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      patient.name,

                      style: const TextStyle(
                        color: MemoraTheme.textDark,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'Assigned patient',

                      style: TextStyle(
                        color: MemoraTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.verified_user_outlined,
                color: MemoraTheme.primary,
              ),
            ],
          ),

          const SizedBox(height: 20),

          Text(
            'Manage ${patient.name}\'s care team, '
            'daily routines, shift handover, '
            'well-being and alerts.',

            style: const TextStyle(
              color: MemoraTheme.textMuted,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 20),

          FilledButton.icon(
            onPressed: () => _openWorkspace(patient),

            icon: const Icon(
              Icons.arrow_forward_rounded,
            ),

            label: const Text(
              'Open care workspace',
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // EXISTING BELONGINGS FUNCTIONALITY
  // ==========================================

  Widget _buildBelongings() {
    if (_loadingItems) {
      return const Center(
        child: CircularProgressIndicator(
          color: MemoraTheme.primary,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          'Patient belongings',

          style: Theme.of(context)
              .textTheme
              .titleLarge,
        ),

        const SizedBox(height: 14),

        if (_itemsError != null)
          Text(
            _itemsError!,

            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .error,
            ),
          )

        else if (_items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),

            decoration: BoxDecoration(
              color: MemoraTheme.surface,

              borderRadius:
                  BorderRadius.circular(18),

              border: Border.all(
                color: MemoraTheme.border,
              ),
            ),

            child: const Column(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  color: MemoraTheme.primary,
                  size: 36,
                ),

                SizedBox(height: 12),

                Text(
                  'No belongings recorded yet.',

                  style: TextStyle(
                    color: MemoraTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),

        ..._items.map(
          (item) => Card(
            color: MemoraTheme.surface,
            elevation: 0,

            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(18),

              side: const BorderSide(
                color: MemoraTheme.border,
              ),
            ),

            child: ListTile(
              contentPadding:
                  const EdgeInsets.all(16),

              leading: const CircleAvatar(
                backgroundColor:
                    MemoraTheme.softGreen,

                foregroundColor:
                    MemoraTheme.primary,

                child: Icon(
                  Icons.inventory_2_outlined,
                ),
              ),

              title: Text(item.name),

              subtitle: Text(
                'At: ${item.location}',
              ),
            ),
          ),
        ),
      ],
    );
  }
}
