import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_classes/core/constants/app_constants.dart';
import 'package:my_classes/core/theme/app_colors.dart';
import 'package:my_classes/core/theme/app_text_styles.dart';
import 'package:my_classes/core/widgets/time_range_label.dart';
import 'package:my_classes/features/groups/domain/entities/group_entity.dart';
import 'package:my_classes/features/home/presentation/views/widgets/weekly_calendar/calendar_utils.dart';
import 'package:my_classes/features/home/presentation/views/widgets/weekly_calendar/session_item.dart';

class TodayScheduleWidget extends StatefulWidget {
  const TodayScheduleWidget({super.key, required this.groups});

  final List<GroupEntity> groups;

  @override
  State<TodayScheduleWidget> createState() => _TodayScheduleWidgetState();
}

class _TodayScheduleWidgetState extends State<TodayScheduleWidget> {
  late DateTime _now;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final day = CalendarUtils.dayName(_now);
    final sessions = CalendarUtils.getSessionsForDay(widget.groups, day);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        border: Border.all(color: AppColors.borderColor, width: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'حصص النهارده',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: AppColors.textPrimaryColor,
                      ),
                    ),
                    Text(
                      day,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 16,
                      color: AppColors.primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppConstants.formatTimeOfDay(_now.hour, _now.minute),
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.primaryColor,
                      ),
                      textDirection: TextDirection.rtl,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (sessions.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.dividerColor),
            const SizedBox(height: 10),
            ...sessions.map(
              (session) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _TodaySessionRow(session: session, now: _now),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.dividerColor),
            const SizedBox(height: 10),
            Text(
              'مفيش حصص مجدولة النهارده',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodaySessionRow extends StatelessWidget {
  const _TodaySessionRow({required this.session, required this.now});

  final SessionItem session;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final isInProgress = CalendarUtils.isSessionInProgress(session, now);
    final isUpcoming = CalendarUtils.isSessionUpcoming(session, now);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: session.bgColor,
        borderRadius: BorderRadius.circular(8),
        border: isInProgress
            ? Border.all(color: AppColors.successColor, width: 1)
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.groupName,
                  style: AppTextStyles.titleSmall.copyWith(
                    color: session.textColor,
                  ),
                ),
                const SizedBox(height: 2),
                TimeRangeLabel(
                  startTime: session.time,
                  endTime: CalendarUtils.endTime(
                    session.time,
                    session.duration,
                  ),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: session.subTextColor,
                  ),
                ),
              ],
            ),
          ),
          if (isInProgress)
            _SessionStatus(label: 'شغالة الآن', color: AppColors.successColor)
          else if (isUpcoming)
            _SessionStatus(label: 'قادمة', color: AppColors.primaryColor)
          else
            Text(
              'انتهت',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondaryColor,
              ),
            ),
        ],
      ),
    );
  }
}

class _SessionStatus extends StatelessWidget {
  const _SessionStatus({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
