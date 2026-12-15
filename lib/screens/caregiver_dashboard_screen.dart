
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../services/database_service.dart';
import '../models/item.dart';
import '../models/user.dart';

import '../features/memory/ui/add_memory_screen.dart';
import '../features/memory/ui/caregiver_insights_screen.dart';

import '../theme/memora_theme.dart';
import '../caregiver_workspace_page.dart';

class CaregiverDashboardScreen extends StatefulWidget {
  const CaregiverDashboardScreen({super.key});

  @override
  State<CaregiverDashboardScreen> createState() =>
      _CaregiverDashboardScreenState();
}

class _CaregiverDashboardScreenState
    extends State<CaregiverDashboardScreen> {
  final db = DatabaseService();

  List<User> _users = [];
  List<Item> _items = [];

  User? _selectedUser;

  static const String _demoPatientId =
      'patient_demo_001';

  bool _demoPatientSelected = false;
  bool _loadingUsers = true;
  bool _loadingItems = false;

  int _selectionVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadAllUsers();
  }

  // ==========================================
  // LOAD EXISTING PATIENTS
  // ==========================================

  Future<void> _loadAllUsers() async {
    try {
      final users = await db.getAllUsers();

      if (!mounted) return;

      setState(() {
        _users = users;
      });
    } catch (error) {
      debugPrint('Unable to load patients: $error');
    } finally {
      if (mounted) {
        setState(() {
          _loadingUsers = false;
        });
      }
    }
  }

  // ==========================================
  // LOAD PATIENT BELONGINGS
  // ==========================================

  Future<void> _loadItemsForUser(User user) async {
    final version = ++_selectionVersion;

    setState(() {
      _demoPatientSelected = false;
      _selectedUser = user;
      _items = [];
      _loadingItems = true;
    });

    try {
      final items =
          await db.getItemsByUserId(user.id!);

      if (!mounted ||
          version != _selectionVersion) {
        return;
      }

      setState(() {
        _items = items;
        _loadingItems = false;
      });
    } catch (error) {
      debugPrint('Unable to load items: $error');

      if (!mounted ||
          version != _selectionVersion) {
        return;
      }

      setState(() {
        _loadingItems = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to load the selected patient.',
          ),
        ),
      );
    }
  }

  // ==========================================
  // DEVELOPMENT PATIENT
  // ==========================================

  void _selectDemoPatient() {
    if (!kDebugMode) return;

    _selectionVersion++;

    setState(() {
      _demoPatientSelected = true;
      _selectedUser = null;
      _items = [];
      _loadingItems = false;
    });

    _openCaregiverWorkspace();
  }

  void _openCaregiverWorkspace() {
    if (!kDebugMode || !_demoPatientSelected) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CaregiverPreviewPage(
          patientId: 'patient_demo_001',
          patientName: 'Patient A',
          caregiverName: 'Caregiver',
        ),
      ),
    );
  }

  // ==========================================
  // REGISTERED PATIENT WORKSPACE
  // ==========================================

  void _openRegisteredPatientWorkspace(User patient) {
    final patientId = patient.firebaseUid;

    // Only approved dummy patients can access
    // our local Firebase workspace for now.
    if (!CaregiverPreviewPage.isTestPatient(patientId)) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CaregiverPreviewPage(
          patientId: patientId!,
          patientName: patient.username,
          caregiverName: 'Caregiver',
        ),
      ),
    );
  }

  // ==========================================
  // PATIENT SELECTION
  // ==========================================

  Future<void> _selectRegisteredPatient(
    User patient,
  ) async {
    debugPrint('Selected patient: ${patient.username}');
debugPrint('Patient Firebase UID: ${patient.firebaseUid}');
debugPrint(
  'Configured test UIDs: '
  '${const String.fromEnvironment('MEMORA_TEST_PATIENT_UIDS')}',
);
debugPrint(
  'Workspace allowed: '
  '${CaregiverPreviewPage.isTestPatient(patient.firebaseUid)}',
);
    final loading = _loadItemsForUser(patient);
    final version = _selectionVersion;

    await loading;

    if (!mounted ||
        version != _selectionVersion ||
        _selectedUser != patient) {
      return;
    }

    // Open the workspace belonging to this patient.
    if (CaregiverPreviewPage.isTestPatient(
      patient.firebaseUid,
    )) {
      _openRegisteredPatientWorkspace(patient);
    }
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final selectedUser = _selectedUser;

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
                borderRadius: BorderRadius.circular(12),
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
          if (selectedUser != null)
            IconButton(
              icon: const Icon(Icons.insights_outlined),
              tooltip: 'Patient insights',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CaregiverInsightsScreen(
                    patientId: selectedUser.id.toString(),
                    patientName: selectedUser.username,
                  ),
                ),
              ),
            ),

          const SizedBox(width: 12),
        ],
      ),

      // Preserve existing Add Memory functionality.
      floatingActionButton: selectedUser == null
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
                    patientId: selectedUser.id.toString(),
                    caregiverName: 'Caregiver',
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

                if (_demoPatientSelected)
                  _buildSelectedDemoPatient()
                else if (selectedUser != null) ...[
                  _buildSelectedRegisteredPatient(
                    selectedUser,
                  ),

                  const SizedBox(height: 24),

                  _buildBelongings(),
                ] else
                  _buildWelcomeCard(),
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

      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.volunteer_activism_outlined,
            color: MemoraTheme.gold,
            size: 34,
          ),

          SizedBox(height: 18),

          Text(
            'YOUR CAREGIVER PORTAL',
            style: TextStyle(
              color: MemoraTheme.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),

          SizedBox(height: 12),

          Text(
            'Care with confidence.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 12),

          Text(
            'Select a patient to access their '
            'personalized care workspace.',
            style: TextStyle(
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
  // PATIENT SELECTOR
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
          const Text(
            'Patient',
            style: TextStyle(
              color: MemoraTheme.textDark,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 12),

          InputDecorator(
            decoration: const InputDecoration(
              prefixIcon: Icon(
                Icons.person_outline_rounded,
              ),
            ),

            child: DropdownButtonHideUnderline(
              child: DropdownButton<Object>(
                isExpanded: true,

                dropdownColor: MemoraTheme.surface,

                iconEnabledColor: MemoraTheme.primary,

                style: const TextStyle(
                  color: MemoraTheme.textDark,
                  fontSize: 16,
                ),

                hint: const Text(
                  'Choose a patient',
                  style: TextStyle(
                    color: MemoraTheme.textMuted,
                  ),
                ),

                value: _demoPatientSelected
                    ? _demoPatientId
                    : _selectedUser,

                items: [
                  if (kDebugMode)
                    const DropdownMenuItem<Object>(
                      value: _demoPatientId,
                      child: Text('Patient A (Demo)'),
                    ),

                  ..._users.map((user) {
                    return DropdownMenuItem<Object>(
                      value: user,
                      child: Text(
                        user.username,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                ],

                onChanged: (value) async {
                  if (value == _demoPatientId) {
                    _selectDemoPatient();

                  } else if (value is User) {
                    await _selectRegisteredPatient(
                      value,
                    );
                  }
                },
              ),
            ),
          ),

          if (_loadingUsers) ...[
            const SizedBox(height: 12),

            const LinearProgressIndicator(
              color: MemoraTheme.primary,
            ),
          ],

          const SizedBox(height: 16),

          const Text(
            'Choose the patient whose care you '
            'would like to manage.',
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
  // INITIAL WELCOME CARD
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
                  'Support your patients and stay '
                  'informed about their daily progress.',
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
  // SELECTED DEVELOPMENT PATIENT
  // ==========================================

  Widget _buildSelectedDemoPatient() {
    return _buildPatientCard(
      name: 'Patient A',
      subtitle: 'Development patient',
      description:
          'Access the care team, daily routines, '
          'shift handover, well-being and alerts.',
      onOpen: _openCaregiverWorkspace,
    );
  }

  // ==========================================
  // SELECTED REGISTERED PATIENT
  // ==========================================

  Widget _buildSelectedRegisteredPatient(
    User patient,
  ) {
    final canOpenWorkspace =
        CaregiverPreviewPage.isTestPatient(
      patient.firebaseUid,
    );

    return _buildPatientCard(
      name: patient.username,

      subtitle: canOpenWorkspace
          ? 'Registered test patient'
          : 'Registered patient',

      description: canOpenWorkspace
          ? 'Manage ${patient.username}\'s care team, '
              'daily routines, shift handover, '
              'well-being and alerts.'
          : 'Care workspace access is not enabled '
              'for this patient. Existing belongings '
              'and memory features remain available.',

      onOpen: canOpenWorkspace
          ? () => _openRegisteredPatientWorkspace(
                patient,
              )
          : null,
    );
  }

  // ==========================================
  // REUSABLE PATIENT PROFILE CARD
  // ==========================================

  Widget _buildPatientCard({
    required String name,
    required String subtitle,
    required String description,
    VoidCallback? onOpen,
  }) {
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
                      name,
                      style: const TextStyle(
                        color: MemoraTheme.textDark,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: MemoraTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Text(
            description,
            style: const TextStyle(
              color: MemoraTheme.textMuted,
              height: 1.5,
            ),
          ),

          if (onOpen != null) ...[
            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: onOpen,

              icon: const Icon(
                Icons.arrow_forward_rounded,
              ),

              label: const Text(
                'Open care workspace',
              ),
            ),
          ],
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

        if (_items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),

            decoration: BoxDecoration(
              color: MemoraTheme.surface,
              borderRadius: BorderRadius.circular(18),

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
              borderRadius: BorderRadius.circular(18),

              side: const BorderSide(
                color: MemoraTheme.border,
              ),
            ),

            child: ListTile(
              contentPadding: const EdgeInsets.all(16),

              leading: const CircleAvatar(
                backgroundColor: MemoraTheme.softGreen,
                foregroundColor: MemoraTheme.primary,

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
