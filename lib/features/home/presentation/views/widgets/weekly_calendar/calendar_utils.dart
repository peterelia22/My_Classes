import 'package:my_classes/core/constants/app_constants.dart';
import 'package:my_classes/core/theme/app_colors.dart';
import 'package:my_classes/features/groups/domain/entities/group_entity.dart';

import 'session_item.dart';

abstract class CalendarUtils {
  static String dayName(DateTime date) =>
      AppConstants.days[(date.weekday + 1) % AppConstants.days.length];

  static String endTime(String start, int durationMinutes) {
    final startMinutes = AppConstants.timeToMinutes(start);
    if (startMinutes == null) return start;

    final total = (startMinutes + durationMinutes) % (24 * 60);
    return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
  }

  static List<SessionItem> getSessionsForDay(
    List<GroupEntity> groups,
    String day,
  ) {
    final sessions = <SessionItem>[];

    for (int i = 0; i < groups.length; i++) {
      final g = groups[i];
      final ci = i % AppColors.sessionBgColors.length;

      if (g.day1 == day) {
        sessions.add(
          SessionItem(
            groupName: g.name,
            time: AppConstants.timeSlotToStorage(g.time1),
            duration: g.sessionDuration,
            bgColor: AppColors.sessionBgColors[ci],
            textColor: AppColors.sessionTextColors[ci],
            subTextColor: AppColors.sessionSubTextColors[ci],
          ),
        );
      }

      if (g.day2 == day) {
        sessions.add(
          SessionItem(
            groupName: g.name,
            time: AppConstants.timeSlotToStorage(g.time2),
            duration: g.sessionDuration,
            bgColor: AppColors.sessionBgColors[ci],
            textColor: AppColors.sessionTextColors[ci],
            subTextColor: AppColors.sessionSubTextColors[ci],
          ),
        );
      }
    }

    sessions.sort((a, b) {
      final aMinutes = AppConstants.timeToMinutes(a.time) ?? 24 * 60;
      final bMinutes = AppConstants.timeToMinutes(b.time) ?? 24 * 60;
      return aMinutes.compareTo(bMinutes);
    });
    return sessions;
  }

  static bool isSessionInProgress(SessionItem session, DateTime now) {
    final startMinutes = AppConstants.timeToMinutes(session.time);
    if (startMinutes == null) return false;

    final currentMinutes = now.hour * 60 + now.minute;
    return currentMinutes >= startMinutes &&
        currentMinutes < startMinutes + session.duration;
  }

  static bool isSessionUpcoming(SessionItem session, DateTime now) {
    final startMinutes = AppConstants.timeToMinutes(session.time);
    return startMinutes != null && now.hour * 60 + now.minute < startMinutes;
  }
}
