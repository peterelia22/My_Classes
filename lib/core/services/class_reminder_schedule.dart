import 'dart:developer';

import 'package:my_classes/core/constants/app_constants.dart';
import 'package:my_classes/features/groups/domain/entities/group_entity.dart';

class ClassReminderEntry {
  const ClassReminderEntry({
    required this.weekday,
    required this.startMinutes,
    required this.groupName,
  });

  final int weekday;
  final int startMinutes;
  final String groupName;
}

abstract class ClassReminderSchedule {
  static const reminderLeadMinutes = 30;

  static const Map<String, int> _weekdayNumbers = {
    'السبت': DateTime.saturday,
    'الأحد': DateTime.sunday,
    'الاثنين': DateTime.monday,
    'الثلاثاء': DateTime.tuesday,
    'الأربعاء': DateTime.wednesday,
    'الخميس': DateTime.thursday,
    'الجمعة': DateTime.friday,
  };

  static List<ClassReminderEntry> firstClasses(List<GroupEntity> groups) {
    final firstClassesByDay = <int, ClassReminderEntry>{};

    for (final group in groups) {
      _considerSession(
        firstClassesByDay,
        groupName: group.name,
        day: group.day1,
        time: group.time1,
      );
      _considerSession(
        firstClassesByDay,
        groupName: group.name,
        day: group.day2,
        time: group.time2,
      );
    }

    return firstClassesByDay.values.toList()
      ..sort((a, b) => a.weekday.compareTo(b.weekday));
  }

  static int reminderMinutes(int classStartMinutes) =>
      classStartMinutes - reminderLeadMinutes;

  static void _considerSession(
    Map<int, ClassReminderEntry> firstClassesByDay, {
    required String groupName,
    required String day,
    required String time,
  }) {
    final weekday = _weekdayNumbers[day];
    final startMinutes = _timeToMinutes(time);
    if (weekday == null || startMinutes == null) {
      log('Skipping class reminder because its day or time is invalid');
      return;
    }

    final current = firstClassesByDay[weekday];
    if (current == null || startMinutes < current.startMinutes) {
      firstClassesByDay[weekday] = ClassReminderEntry(
        weekday: weekday,
        startMinutes: startMinutes,
        groupName: groupName,
      );
    }
  }

  static int? _timeToMinutes(String value) {
    final normalizedTime = AppConstants.normalizeLegacyTime(value);
    final match = RegExp(r'^(\d{1,2}):([0-5]\d)$').firstMatch(normalizedTime);
    if (match == null) return null;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour < 1 || hour > 22) return null;

    return hour * 60 + minute;
  }
}
