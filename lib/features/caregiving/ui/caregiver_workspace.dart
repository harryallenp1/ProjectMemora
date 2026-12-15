
import 'package:flutter/material.dart';

import '../../../theme/memora_theme.dart';

import 'caregiving_screen.dart';
import 'caregiving_view_model.dart';

import '../../wellbeing/ui/wellbeing_screen.dart';
import '../../wellbeing/ui/wellbeing_view_model.dart';

class CaregiverWorkspace extends StatefulWidget {
  final CaregivingViewModel caregivingViewModel;
  final WellbeingViewModel wellbeingViewModel;

  final String patientName;
  final String caregiverName;

  const CaregiverWorkspace({
    super.key,
    required this.caregivingViewModel,
    required this.wellbeingViewModel,
    required this.patientName,
    required this.caregiverName,
  });

  @override
  State<CaregiverWorkspace> createState() =>
      _CaregiverWorkspaceState();
}

class _CaregiverWorkspaceState
    extends State<CaregiverWorkspace> {

  int _selectedIndex = 0;

  static const List<String> _labels = [
    'Overview',
    'Care Circle',
    'Daily Routines',
    'Shift Handover',
    'Well-being',
    'Activity History',
    'Alerts',
  ];

  static const List<IconData> _icons = [
    Icons.dashboard_outlined,
    Icons.groups_outlined,
    Icons.calendar_today_outlined,
    Icons.description_outlined,
    Icons.favorite_border_rounded,
    Icons.timeline_rounded,
    Icons.notifications_none_rounded,
  ];

  static const List<String> _descriptions = [
    'Patient care overview',
    'Manage caregivers and assignments',
    'Plan and manage daily activities',
    'Share important caregiver updates',
    'Monitor recorded patient progress',
    'Review completed activities',
    'Review and acknowledge care alerts',
  ];

  void _openPage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // ==========================================
  // PAGE NAVIGATION
  // ==========================================

  Widget _currentPage() {
    if (_selectedIndex == 0) {
      return _buildOverview();
    }

    if (_selectedIndex <= 3) {
      return CaregivingScreen(
        key: ValueKey(_selectedIndex),
        viewModel: widget.caregivingViewModel,
        patientName: widget.patientName,
        sectionIndex: _selectedIndex - 1,
      );
    }

    return WellbeingScreen(
      key: ValueKey(_selectedIndex),
      viewModel: widget.wellbeingViewModel,
      sectionIndex: _selectedIndex - 4,
    );
  }

  // ==========================================
  // MAIN RESPONSIVE LAYOUT
  // ==========================================

  @override
  Widget build(BuildContext context) {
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
          IconButton(
            tooltip: 'Care alerts',
            icon: const Icon(
              Icons.notifications_none_rounded,
            ),
            onPressed: () => _openPage(6),
          ),

          const SizedBox(width: 12),
        ],
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final desktop =
                constraints.maxWidth >= 850;

            if (desktop) {
              return Row(
                children: [
                  SizedBox(
                    width: 245,
                    child: _buildSidebar(),
                  ),

                  const VerticalDivider(
                    width: 1,
                    color: MemoraTheme.border,
                  ),

                  Expanded(
                    child: _currentPage(),
                  ),
                ],
              );
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),

                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Care management',
                    ),

                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedIndex,
                        isExpanded: true,

                        items: List.generate(
                          _labels.length,
                          (index) =>
                              DropdownMenuItem<int>(
                            value: index,
                            child: Text(_labels[index]),
                          ),
                        ),

                        onChanged: (value) {
                          if (value != null) {
                            _openPage(value);
                          }
                        },
                      ),
                    ),
                  ),
                ),

                Expanded(
                  child: _currentPage(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ==========================================
  // DESKTOP SIDEBAR
  // ==========================================

  Widget _buildSidebar() {
    return ListView(
      padding: const EdgeInsets.all(16),

      children: [
        const SizedBox(height: 12),

        const Text(
          'CARE MANAGEMENT',
          style: TextStyle(
            color: MemoraTheme.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),

        const SizedBox(height: 20),

        for (int index = 0;
            index < _labels.length;
            index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),

            child: ListTile(
              selected: _selectedIndex == index,

              selectedTileColor:
                  MemoraTheme.softGreen,

              selectedColor:
                  MemoraTheme.primary,

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(14),
              ),

              leading: Icon(
                _icons[index],
                color: MemoraTheme.primary,
              ),

              title: Text(
                _labels[index],

                style: TextStyle(
                  color: MemoraTheme.textDark,

                  fontWeight: _selectedIndex == index
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),

              onTap: () => _openPage(index),
            ),
          ),

        const SizedBox(height: 24),

        const Divider(),

        ListTile(
          leading: const CircleAvatar(
            backgroundColor: MemoraTheme.softGreen,
            foregroundColor: MemoraTheme.primary,
            child: Icon(Icons.person_outline),
          ),

          title: Text(widget.patientName),

          subtitle: const Text(
            'Selected demo patient',
          ),
        ),

        const Padding(
          padding: EdgeInsets.all(12),

          child: Text(
            'Local development',
            style: TextStyle(
              color: MemoraTheme.textMuted,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // PATIENT OVERVIEW
  // ==========================================

  Widget _buildOverview() {
    final vm = widget.caregivingViewModel;

    return AnimatedBuilder(
      animation: vm,

      builder: (context, child) {
        return ListView(
          padding: const EdgeInsets.all(24),

          children: [
            _buildWelcomeBanner(),

            const SizedBox(height: 20),

            _buildPatientCard(),

            const SizedBox(height: 24),

            Text(
              'Patient overview',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge,
            ),

            const SizedBox(height: 14),

            LayoutBuilder(
              builder: (context, constraints) {
                final columns =
                    constraints.maxWidth >= 500
                        ? 2
                        : 1;

                const spacing = 12.0;

                final width =
                    (constraints.maxWidth -
                        (columns - 1) * spacing) /
                    columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,

                  children: [
                    SizedBox(
                      width: width,

                      child: _statCard(
                        icon: Icons.groups_outlined,
                        value: '${vm.caregivers.length}',
                        label: 'Caregivers',
                        onTap: () => _openPage(1),
                      ),
                    ),

                    SizedBox(
                      width: width,

                      child: _statCard(
                        icon: Icons.calendar_today,
                        value: '${vm.todayRoutines.length}',
                        label: "Today's routines",
                        onTap: () => _openPage(2),
                      ),
                    ),

                    SizedBox(
                      width: width,

                      child: _statCard(
                        icon: Icons.task_alt,
                        value: '${vm.completedCount}',
                        label: 'Completed routines',
                        onTap: () => _openPage(2),
                      ),
                    ),

                    SizedBox(
                      width: width,

                      child: _statCard(
                        icon: Icons.description_outlined,
                        value: '${vm.notes.length}',
                        label: 'Handover notes',
                        onTap: () => _openPage(3),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            _buildProgressCard(),

            const SizedBox(height: 28),

            Text(
              'Care management',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge,
            ),

            const SizedBox(height: 12),

            for (int index = 1;
                index < _labels.length;
                index++)
              _featureCard(index),

            const SizedBox(height: 24),

            const Text(
              'Development mode - sample patient records',
              textAlign: TextAlign.center,

              style: TextStyle(
                color: MemoraTheme.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        );
      },
    );
  }

  // ==========================================
  // WELCOME BANNER
  // ==========================================

  Widget _buildWelcomeBanner() {
    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: MemoraTheme.forest,
        borderRadius: BorderRadius.circular(24),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Text(
            'YOUR CAREGIVER WORKSPACE',

            style: TextStyle(
              color: MemoraTheme.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Care with confidence.',

            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Welcome, ${widget.caregiverName}. '
            'Support ${widget.patientName} '
            'with personalized everyday care.',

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
  // SELECTED PATIENT CARD
  // ==========================================

  Widget _buildPatientCard() {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(18),

        leading: const CircleAvatar(
          radius: 26,
          backgroundColor: MemoraTheme.softGreen,
          foregroundColor: MemoraTheme.primary,
          child: Icon(Icons.person_outline),
        ),

        title: Text(
          widget.patientName,

          style: const TextStyle(
            color: MemoraTheme.textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),

        subtitle: const Text(
          'Selected development patient',
        ),
      ),
    );
  }

  // ==========================================
  // STATISTICS CARD
  // ==========================================

  Widget _statCard({
    required IconData icon,
    required String value,
    required String label,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Container(
                width: 42,
                height: 42,

                decoration: BoxDecoration(
                  color: MemoraTheme.softGreen,

                  borderRadius:
                      BorderRadius.circular(12),
                ),

                child: Icon(
                  icon,
                  color: MemoraTheme.primary,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                value,

                style: const TextStyle(
                  color: MemoraTheme.textDark,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                label,

                style: const TextStyle(
                  color: MemoraTheme.textMuted,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // ROUTINE PROGRESS
  // ==========================================

  Widget _buildProgressCard() {
    final vm = widget.caregivingViewModel;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            const Text(
              "Today's routine progress",

              style: TextStyle(
                color: MemoraTheme.textDark,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              '${(vm.progress * 100).round()}%',

              style: const TextStyle(
                color: MemoraTheme.primary,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            LinearProgressIndicator(
              value: vm.progress,
              minHeight: 10,

              color: MemoraTheme.primary,

              backgroundColor:
                  MemoraTheme.softGreen,

              borderRadius:
                  BorderRadius.circular(10),
            ),

            const SizedBox(height: 14),

            Text(
              '${vm.completedCount} of '
              '${vm.todayRoutines.length} '
              'routines completed',
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: () => _openPage(2),

              icon: const Icon(
                Icons.calendar_today_outlined,
              ),

              label: const Text(
                'View daily routines',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // FEATURE NAVIGATION CARD
  // ==========================================

  Widget _featureCard(int index) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),

        leading: Container(
          width: 44,
          height: 44,

          decoration: BoxDecoration(
            color: MemoraTheme.softGreen,

            borderRadius:
                BorderRadius.circular(12),
          ),

          child: Icon(
            _icons[index],
            color: MemoraTheme.primary,
          ),
        ),

        title: Text(
          _labels[index],

          style: const TextStyle(
            color: MemoraTheme.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),

        subtitle: Text(
          _descriptions[index],
        ),

        trailing: const Icon(
          Icons.chevron_right_rounded,
        ),

        onTap: () => _openPage(index),
      ),
    );
  }
}
