import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

class AdminDashboardStats {
  final int studentCount;
  /// Total teacher profiles, including disabled accounts.
  final int teacherCount;
  /// Teacher profiles explicitly marked with accountDisabled == true.
  final int disabledTeacherCount;

  const AdminDashboardStats({
    required this.studentCount,
    required this.teacherCount,
    this.disabledTeacherCount = 0,
  });

  /// Older teacher profiles without accountDisabled are treated as active.
  int get activeTeacherCount =>
      (teacherCount - disabledTeacherCount).clamp(0, teacherCount).toInt();
}

/// Small seam keeps dashboard state and error handling testable without Firebase.
abstract class AdminDashboardStatsSource {
  Future<AdminDashboardStats> load();
}

class FirestoreAdminDashboardStatsSource implements AdminDashboardStatsSource {
  final FirebaseFirestore firestore;

  FirestoreAdminDashboardStatsSource({FirebaseFirestore? firestore})
      : firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<AdminDashboardStats> load() async {
    final teacherQuery = firestore
        .collection('users')
        .where('role', isEqualTo: 'teacher');
    final results = await Future.wait([
      firestore.collection('students').count().get(),
      teacherQuery.count().get(),
      teacherQuery.where('accountDisabled', isEqualTo: true).count().get(),
    ]);

    return AdminDashboardStats(
      studentCount: results[0].count ?? 0,
      teacherCount: results[1].count ?? 0,
      disabledTeacherCount: results[2].count ?? 0,
    );
  }
}

class AdminDashboardOverview extends StatefulWidget {
  final AdminDashboardStatsSource? source;
  final ValueListenable<int>? refreshSignal;

  const AdminDashboardOverview({super.key, this.source, this.refreshSignal});

  @override
  State<AdminDashboardOverview> createState() => _AdminDashboardOverviewState();
}

class _AdminDashboardOverviewState extends State<AdminDashboardOverview> {
  late AdminDashboardStatsSource _source;
  late Future<AdminDashboardStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _source = widget.source ?? FirestoreAdminDashboardStatsSource();
    _statsFuture = _source.load();
    widget.refreshSignal?.addListener(_handleDashboardRefresh);
  }

  @override
  void didUpdateWidget(covariant AdminDashboardOverview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_handleDashboardRefresh);
      widget.refreshSignal?.addListener(_handleDashboardRefresh);
    }
    if (oldWidget.source != widget.source && widget.source != null) {
      _source = widget.source!;
      _refresh();
    }
  }

  void _handleDashboardRefresh() {
    if (mounted) _refresh();
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_handleDashboardRefresh);
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _statsFuture = _source.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'School overview',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh school overview',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<AdminDashboardStats>(
          future: _statsFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _OverviewMessage(
                icon: Icons.cloud_off_outlined,
                message: 'Overview data could not be loaded.',
                actionLabel: 'Retry',
                onAction: _refresh,
                isError: true,
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Row(
                children: [
                  Expanded(child: _OverviewLoadingCard()),
                  SizedBox(width: 12),
                  Expanded(child: _OverviewLoadingCard()),
                ],
              );
            }

            final stats = snapshot.data;
            if (stats == null) {
              return _OverviewMessage(
                icon: Icons.info_outline,
                message: 'Overview data is not available.',
                actionLabel: 'Retry',
                onAction: _refresh,
              );
            }

            return Row(
              children: [
                Expanded(
                  child: _OverviewMetricCard(
                    label: 'Students',
                    count: stats.studentCount,
                    icon: Icons.school_outlined,
                    color: const Color(0xFF2878D0),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _OverviewMetricCard(
                    label: 'Teachers',
                    count: stats.teacherCount,
                    detail:
                        '${stats.activeTeacherCount} active · ${stats.disabledTeacherCount} disabled',
                    icon: Icons.people_alt_outlined,
                    color: const Color(0xFF16866A),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _OverviewMetricCard extends StatelessWidget {
  final String label;
  final int count;
  final String? detail;
  final IconData icon;
  final Color color;

  const _OverviewMetricCard({
    required this.label,
    required this.count,
    this.detail,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.dividerColor.withOpacity(.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withOpacity(.12),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(height: 14),
            Text(
              count.toString(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [],
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: theme.textTheme.bodySmall),
            if (detail != null) ...[
              const SizedBox(height: 4),
              Text(
                detail!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(.7),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OverviewLoadingCard extends StatelessWidget {
  const _OverviewLoadingCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: SizedBox(
        height: 126,
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _OverviewMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  const _OverviewMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(.35)),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isError ? theme.colorScheme.error : theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
