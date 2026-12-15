
import 'package:flutter/material.dart';

import '../../../theme/memora_theme.dart';
import '../domain/care_alert.dart';
import 'wellbeing_view_model.dart';

class WellbeingScreen extends StatefulWidget {
  final WellbeingViewModel viewModel;
  final int? sectionIndex;

  const WellbeingScreen({
    super.key,
    required this.viewModel,
    this.sectionIndex,
  });

  @override
  State<WellbeingScreen> createState() =>
      _WellbeingScreenState();
}

class _WellbeingScreenState
    extends State<WellbeingScreen> {

  WellbeingViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        vm.refresh();
      }
    });
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    const titles = [
      'Well-being',
      'Activity History',
      'Alerts',
    ];

    final selectedIndex = widget.sectionIndex;

    return DefaultTabController(
      length: 3,

      child: AnimatedBuilder(
        animation: vm,

        builder: (context, child) {
          final pages = [
            _buildOverview(),
            _buildActivity(),
            _buildAlerts(),
          ];

          return Scaffold(
            backgroundColor: MemoraTheme.background,

            appBar: AppBar(
              title: Text(
                selectedIndex == null
                    ? 'Well-being'
                    : titles[selectedIndex],
              ),

              automaticallyImplyLeading:
                  selectedIndex == null,

              actions: [
                IconButton(
                  tooltip: 'Refresh monitoring',
                  onPressed: vm.isLoading
                      ? null
                      : () => vm.refresh(),

                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: MemoraTheme.primary,
                  ),
                ),

                const SizedBox(width: 12),
              ],

              bottom: selectedIndex == null
                  ? const TabBar(
                      tabs: [
                        Tab(
                          icon: Icon(
                            Icons.favorite_outline,
                          ),
                          text: 'Overview',
                        ),

                        Tab(
                          icon: Icon(Icons.timeline),
                          text: 'Activity',
                        ),

                        Tab(
                          icon: Icon(
                            Icons.notifications_outlined,
                          ),
                          text: 'Alerts',
                        ),
                      ],
                    )
                  : null,
            ),

            body: Column(
              children: [
                if (vm.isLoading)
                  const LinearProgressIndicator(
                    color: MemoraTheme.primary,
                  ),

                if (vm.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      vm.errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .error,
                      ),
                    ),
                  ),

                Expanded(
                  child: selectedIndex == null
                      ? TabBarView(children: pages)
                      : pages[selectedIndex],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // REUSABLE PAGE HEADER
  // ==========================================

  Widget _pageHeader({
    required String label,
    required String title,
    required String description,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: MemoraTheme.forest,
        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: MemoraTheme.gold,
            size: 30,
          ),

          const SizedBox(height: 14),

          Text(
            label,
            style: const TextStyle(
              color: MemoraTheme.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            description,
            style: const TextStyle(
              color: MemoraTheme.softGreen,
              fontSize: 15,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WELL-BEING OVERVIEW
  // ==========================================

  Widget _buildOverview() {
    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        _pageHeader(
          label: 'PATIENT WELL-BEING',
          title: 'Every day matters.',
          description:
              'Review daily routines, recorded activities '
              'and important care updates.',
          icon: Icons.favorite_border_rounded,
        ),

        const SizedBox(height: 24),

        Text(
          "Today's overview",
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 14),

        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                constraints.maxWidth >= 900
                    ? 4
                    : constraints.maxWidth >= 420
                        ? 2
                        : 1;

            const spacing = 12.0;

            final cardWidth =
                (constraints.maxWidth -
                    (columns - 1) * spacing) /
                columns;

            final cards = [
              _statCard(
                'Completed routines',
                '${vm.completedRoutines}/${vm.totalRoutines}',
                Icons.task_alt,
              ),

              _statCard(
                'Completion rate',
                '${(vm.completionRate * 100).toStringAsFixed(0)}%',
                Icons.pie_chart_outline,
              ),

              _statCard(
                'Missed routines',
                '${vm.missedRoutines}',
                Icons.schedule,
              ),

              _statCard(
                'Pending alerts',
                '${vm.pendingAlerts}',
                Icons.notifications_outlined,
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,

              children: cards.map((card) {
                return SizedBox(
                  width: cardWidth,
                  child: card,
                );
              }).toList(),
            );
          },
        ),

        const SizedBox(height: 24),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const Text(
                  'Daily routine progress',
                  style: TextStyle(
                    color: MemoraTheme.textDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  '${(vm.completionRate * 100).round()}%',
                  style: const TextStyle(
                    color: MemoraTheme.primary,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 14),

                LinearProgressIndicator(
                  value: vm.completionRate,
                  minHeight: 10,
                  color: MemoraTheme.primary,
                  backgroundColor: MemoraTheme.softGreen,
                  borderRadius: BorderRadius.circular(10),
                ),

                const SizedBox(height: 12),

                Text(
                  '${vm.completedRoutines} of '
                  '${vm.totalRoutines} routines completed',
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        Text(
          'Weekly recorded activity',
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 12),

        _buildWeeklyChart(),

        const SizedBox(height: 24),

        Text(
          'Recent alerts',
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 12),

        if (vm.alerts.isEmpty)
          _emptyState(
            icon: Icons.check_circle_outline,
            title: 'No alerts recorded',
            description:
                'New care alerts will appear here.',
          ),

        ...vm.alerts.take(3).map(_alertCard),

        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            color: MemoraTheme.softGreen,
            borderRadius: BorderRadius.circular(16),
          ),

          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Icon(
                Icons.info_outline,
                color: MemoraTheme.primary,
              ),

              SizedBox(width: 12),

              Expanded(
                child: Text(
                  'This dashboard reflects recorded '
                  'activities in Memora, not continuous '
                  'physical or medical monitoring.',
                  style: TextStyle(
                    color: MemoraTheme.textMuted,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  // ==========================================
  // STATISTICS CARD
  // ==========================================

  Widget _statCard(
    String label,
    String value,
    IconData icon,
  ) {
    return Card(
      margin: EdgeInsets.zero,

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              width: 42,
              height: 42,

              decoration: BoxDecoration(
                color: MemoraTheme.softGreen,
                borderRadius: BorderRadius.circular(12),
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
    );
  }

  // ==========================================
  // WEEKLY ACTIVITY CHART
  // ==========================================

  Widget _buildWeeklyChart() {
    final counts = vm.weeklyActivity;
    final days = vm.lastSevenDays;

    final maxCount = counts.fold<int>(
      1,
      (highest, value) =>
          value > highest ? value : highest,
    );

    const weekdayNames = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Last 7 days',
              style: TextStyle(
                color: MemoraTheme.textDark,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Number of recorded completed activities',
              style: TextStyle(
                color: MemoraTheme.textMuted,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 180,

              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.end,

                children: List.generate(7, (index) {
                  final count = counts[index];

                  return Expanded(
                    child: Column(
                      mainAxisAlignment:
                          MainAxisAlignment.end,

                      children: [
                        Text(
                          '$count',
                          style: const TextStyle(
                            color: MemoraTheme.textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 6),

                        FractionallySizedBox(
                          widthFactor: 0.55,

                          child: Container(
                            height: count == 0
                                ? 3
                                : (count / maxCount) * 115,

                            decoration: BoxDecoration(
                              color: count == 0
                                  ? MemoraTheme.border
                                  : MemoraTheme.primary,

                              borderRadius:
                                  BorderRadius.circular(7),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          weekdayNames[
                              days[index].weekday - 1],

                          style: const TextStyle(
                            color: MemoraTheme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // ACTIVITY HISTORY
  // ==========================================

  Widget _buildActivity() {
    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        _pageHeader(
          label: 'ACTIVITY HISTORY',
          title: 'Every little achievement.',
          description:
              'Review the activities and daily routines '
              'recorded as completed.',
          icon: Icons.timeline_rounded,
        ),

        const SizedBox(height: 24),

        Text(
          'Recorded activities',
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 12),

        if (vm.activityLogs.isEmpty)
          _emptyState(
            icon: Icons.event_note_outlined,
            title: 'No recorded activities yet',
            description:
                'Completed routines will appear here '
                'after monitoring is refreshed.',
          ),

        ...vm.activityLogs.map(
          (log) => Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),

              leading: Container(
                width: 44,
                height: 44,

                decoration: BoxDecoration(
                  color: MemoraTheme.softGreen,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.check_circle_outline,
                  color: MemoraTheme.primary,
                ),
              ),

              title: Text(
                log.title,
                style: const TextStyle(
                  color: MemoraTheme.textDark,
                  fontWeight: FontWeight.w600,
                ),
              ),

              subtitle: Text(
                _formatDateTime(log.recordedAt),
              ),

              trailing: const Icon(
                Icons.check_rounded,
                color: MemoraTheme.primary,
                semanticLabel: 'Completed',
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // ALERTS PAGE
  // ==========================================

  Widget _buildAlerts() {
    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        _pageHeader(
          label: 'CARE NOTIFICATIONS',
          title: 'Stay informed.',
          description:
              'Review missed routines and recorded '
              'inactivity alerts that require attention.',
          icon: Icons.notifications_none_rounded,
        ),

        const SizedBox(height: 24),

        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(18),

            leading: const Icon(
              Icons.notifications_active_outlined,
              color: MemoraTheme.primary,
              size: 30,
            ),

            title: Text(
              '${vm.pendingAlerts} alerts awaiting review',
              style: const TextStyle(
                color: MemoraTheme.textDark,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            ),

            subtitle: const Text(
              'Review and acknowledge care alerts.',
            ),
          ),
        ),

        const SizedBox(height: 18),

        Text(
          'Alert history',
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 12),

        if (vm.alerts.isEmpty)
          _emptyState(
            icon: Icons.notifications_off_outlined,
            title: 'No alerts recorded',
            description:
                'Generated care alerts will appear here.',
          ),

        ...vm.alerts.map(_alertCard),
      ],
    );
  }

  // ==========================================
  // ALERT CARD
  // ==========================================

  Widget _alertCard(CareAlert alert) {
    Color severityColor;

    switch (alert.severity) {
      case AlertSeverity.low:
        severityColor = MemoraTheme.primary;
        break;

      case AlertSeverity.medium:
        severityColor = Colors.orange.shade800;
        break;

      case AlertSeverity.high:
        severityColor = Colors.red.shade700;
        break;
    }

    final statusColor = alert.acknowledged
        ? MemoraTheme.primary
        : severityColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Container(
                  width: 44,
                  height: 44,

                  decoration: BoxDecoration(
                    color: statusColor.withValues(
                      alpha: 0.10,
                    ),

                    borderRadius:
                        BorderRadius.circular(12),
                  ),

                  child: Icon(
                    alert.acknowledged
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_rounded,

                    color: statusColor,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        alert.title,
                        style: const TextStyle(
                          color: MemoraTheme.textDark,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        _formatDateTime(alert.createdAt),
                        style: const TextStyle(
                          color: MemoraTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Text(
              alert.message,
              style: const TextStyle(
                color: MemoraTheme.textDark,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 7,
              ),

              decoration: BoxDecoration(
                color: severityColor.withValues(
                  alpha: 0.10,
                ),

                borderRadius: BorderRadius.circular(20),
              ),

              child: Text(
                'Priority: ${alert.severity.name}',
                style: TextStyle(
                  color: severityColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Divider(),

            const SizedBox(height: 12),

            if (alert.acknowledged)
              const Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: MemoraTheme.primary,
                    size: 20,
                  ),

                  SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      'Acknowledged by caregiver',
                      style: TextStyle(
                        color: MemoraTheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              )
            else
              FilledButton.icon(
                onPressed: vm.isLoading
                    ? null
                    : () => vm.acknowledgeAlert(
                          alert.id,
                        ),

                icon: const Icon(Icons.check),

                label: const Text(
                  'Acknowledge alert',
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // REUSABLE EMPTY STATE
  // ==========================================

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(30),

        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,

              decoration: BoxDecoration(
                color: MemoraTheme.softGreen,
                borderRadius: BorderRadius.circular(20),
              ),

              child: Icon(
                icon,
                color: MemoraTheme.primary,
                size: 32,
              ),
            ),

            const SizedBox(height: 18),

            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MemoraTheme.textDark,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MemoraTheme.textMuted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // DATE AND TIME FORMATTING
  // ==========================================

  String _formatDateTime(DateTime value) {
    final date = value.toLocal();

    final month =
        date.month.toString().padLeft(2, '0');

    final day =
        date.day.toString().padLeft(2, '0');

    final hour =
        date.hour.toString().padLeft(2, '0');

    final minute =
        date.minute.toString().padLeft(2, '0');

    return '${date.year}-$month-$day $hour:$minute';
  }
}
