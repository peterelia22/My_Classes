import 'package:flutter_test/flutter_test.dart';
import 'package:my_classes/core/constants/app_constants.dart';
import 'package:my_classes/core/services/class_reminder_schedule.dart';
import 'package:my_classes/features/groups/domain/entities/group_entity.dart';

void main() {
  group('ClassReminderSchedule', () {
    test('offers 12-hour labels and places reminders 30 minutes early', () {
      expect(AppConstants.timeSlots.first, '7:00 ص');
      expect(AppConstants.timeSlots.last, '10:30 م');
      expect(AppConstants.timeSlots, hasLength(32));
      expect(
        AppConstants.timeSlotToStorage(AppConstants.timeSlots.first),
        '07:00',
      );
      expect(
        AppConstants.timeSlotToStorage(AppConstants.timeSlots.last),
        '22:30',
      );
      expect(ClassReminderSchedule.reminderMinutes(8 * 60 + 30), 8 * 60);
    });

    test('selects the earliest class for each weekday', () {
      final entries = ClassReminderSchedule.firstClasses([
        _group(name: 'أولى', day1: 'الأحد', time1: '09:00'),
        _group(name: 'متأخرة', day1: 'الأحد', time1: '10:30'),
        _group(name: 'مبكرة', day1: 'الأحد', time1: '08:30'),
        _group(name: 'السبت', day1: 'السبت', time1: '07:30'),
      ]);

      expect(entries.map((entry) => entry.weekday), [
        DateTime.saturday,
        DateTime.sunday,
      ]);
      expect(entries[1].groupName, 'مبكرة');
      expect(entries[1].startMinutes, 8 * 60 + 30);
    });

    test('converts legacy afternoon hours below seven', () {
      final entries = ClassReminderSchedule.firstClasses([
        _group(name: 'مساء', day1: 'الجمعة', time1: '06:30'),
      ]);

      expect(entries.single.startMinutes, 18 * 60 + 30);
    });

    test('ignores malformed schedules', () {
      final entries = ClassReminderSchedule.firstClasses([
        _group(name: 'غير صالح', day1: 'يوم غير معروف', time1: '08:00'),
        _group(name: 'وقت غير صالح', day1: 'الاثنين', time1: '25:30'),
      ]);

      expect(entries, isEmpty);
    });
  });
}

GroupEntity _group({
  required String name,
  required String day1,
  required String time1,
}) => GroupEntity(
  id: name,
  name: name,
  academicYear: '2025/2026',
  gradeLevel: 'أولى إعدادي',
  day1: day1,
  time1: time1,
  day2: 'غير محدد',
  time2: '08:00',
  sessionDuration: 60,
);
