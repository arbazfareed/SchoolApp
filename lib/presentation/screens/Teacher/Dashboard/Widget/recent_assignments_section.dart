import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

typedef TeacherAssessmentsStreamFactory = Stream<List<Map<String, dynamic>>> Function(
  String teacherId,
);

class RecentAssignmentsSection extends StatefulWidget {
  final bool isLoading;
  final String? teacherId;
  final TeacherAssessmentsStreamFactory? assessmentsStreamFactory;
  final int refreshRevision;

  const RecentAssignmentsSection({
    super.key,
    this.isLoading = false,
    this.teacherId,
    this.assessmentsStreamFactory,
    this.refreshRevision = 0,
  });

  @override
  State<RecentAssignmentsSection> createState() =>
      _RecentAssignmentsSectionState();
}

class _RecentAssignmentsSectionState extends State<RecentAssignmentsSection> {
  Stream<List<Map<String, dynamic>>>? _assessmentsStream;
  int _streamRevision = 0;

  @override
  void initState() {
    super.initState();
    _bindAssessmentsStream();
  }

  @override
  void didUpdateWidget(covariant RecentAssignmentsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherId != widget.teacherId ||
        oldWidget.assessmentsStreamFactory != widget.assessmentsStreamFactory ||
        oldWidget.refreshRevision != widget.refreshRevision) {
      _bindAssessmentsStream();
    }
  }

  void _bindAssessmentsStream() {
    _streamRevision++;
    final teacherId = widget.teacherId?.trim();
    if (teacherId == null || teacherId.isEmpty) {
      _assessmentsStream = null;
      return;
    }
    final streamFactory = widget.assessmentsStreamFactory;
    _assessmentsStream = streamFactory != null
        ? streamFactory(teacherId)
        : MarksRepository().watchRecentTeacherAssessments(teacherId);
  }

  void _retry() {
    setState(_bindAssessmentsStream);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Assessments',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (widget.isLoading)
          _buildShimmerAssignmentCard(theme)
        else if (_assessmentsStream == null)
          _buildMessageCard(
            theme,
            'Teacher account information is not available.',
          )
        else
          StreamBuilder<List<Map<String, dynamic>>>(
            key: ValueKey(_streamRevision),
            stream: _assessmentsStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildErrorCard(theme);
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return _buildShimmerAssignmentCard(theme);
              }
              final assessments = snapshot.data ?? const [];
              if (assessments.isEmpty) {
                return _buildMessageCard(
                  theme,
                  'No assessments have been recorded yet.',
                );
              }
              return Column(
                children: assessments
                    .map((assessment) =>
                        _buildAssessmentCard(theme, assessment))
                    .toList(growable: false),
              );
            },
          ),
      ],
    );
  }

  Widget _buildShimmerAssignmentCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerLoader(width: 80, height: 12),
                SizedBox(height: 8),
                ShimmerLoader(width: 180, height: 16),
                SizedBox(height: 4),
                ShimmerLoader(width: 120, height: 14),
              ],
            ),
          ),
          SizedBox(width: 16),
          ShimmerLoader(
            width: 48,
            height: 48,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ],
      ),
    );
  }

  Widget _buildAssessmentCard(
    ThemeData theme,
    Map<String, dynamic> assessment,
  ) {
    final createdAt = assessment['createdAt'] as DateTime;
    final className = assessment['class'] as String;
    final section = assessment['section'] as String;
    final type = assessment['type'] as String;
    final count = assessment['studentRecordCount'] as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.assignment_outlined,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (assessment['title'] as String).trim(),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  '$type • $className $section',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '$count student record(s) • Added ${_formatDate(createdAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard(ThemeData theme, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Text(message, style: theme.textTheme.bodyMedium),
    );
  }

  Widget _buildErrorCard(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.error.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Could not load recent assessments.'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }
}