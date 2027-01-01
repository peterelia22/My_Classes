import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_classes/core/constants/app_constants.dart';
import 'package:my_classes/features/groups/domain/entities/group_entity.dart';
import 'package:my_classes/features/home/presentation/views/widgets/weekly_calendar/calendar_utils.dart';
import 'package:my_classes/features/home/presentation/views/widgets/weekly_calendar/session_item.dart';
import 'package:my_classes/features/home/presentation/views/widgets/today_schedule_widget.dart';
import 'package:my_classes/features/home/presentation/views/widgets/weekly_calendar/weekly_calendar_widget.dart';

void main() {
  group('AppConstants time formatting', () {
    test('shows 24-hour stored values in 12-hour Arabic format', () {
      expect(AppConstants.formatTimeForDisplay('17:00'), '5:00 م');
      expect(AppConstants.formatTimeForDisplay('09:30'), '9:30 ص');
      expect(AppConstants.formatTimeForDisplay('12:00'), '12:00 م');
      expect(AppConstants.formatTimeForDisplay('00:30'), '12:30 ص');
      expect(AppConstants.formatTimeOfDay(11, 28), '11:28 ص');
      expect(AppConstants.formatTimeOfDay(23, 28), '11:28 م');
    });

    test('converts displayed time slots to 24-hour storage values', () {
      expect(AppConstants.timeSlotToStorage('5:00 م'), '17:00');
      expect(AppConstants.timeSlotToStorage('5:30 ص'), '05:30');
      expect(AppConstants.timeSlotToStorage('12:00 ص'), '00:00');
      expect(AppConstants.timeSlotToStorage('12:30 م'), '12:30');
    });
  });

  group('CalendarUtils.dayName', () {
    test('maps DateTime weekdays to the app Saturday-first order', () {
      expect(CalendarUtils.dayName(DateTime(2026, 1, 3)), 'السبت');
      expect(CalendarUtils.dayName(DateTime(2026, 1, 4)), 'الأحد');
      expect(CalendarUtils.dayName(DateTime(2026, 1, 5)), 'الاثنين');
    });
  });

  group('CalendarUtils session status', () {
    const session = SessionItem(
      groupName: 'مجموعة اختبار',
      time: '10:00',
      duration: 60,
      bgColor: Color(0xFFFFFFFF),
      textColor: Color(0xFF000000),
      subTextColor: Color(0xFF000000),
    );

    test('marks a session active from its start until its end', () {
      expect(
        CalendarUtils.isSessionInProgress(session, DateTime(2026, 1, 5, 10)),
        isTrue,
      );
      expect(
        CalendarUtils.isSessionInProgress(
          session,
          DateTime(2026, 1, 5, 10, 59),
        ),
        isTrue,
      );
      expect(
        CalendarUtils.isSessionInProgress(session, DateTime(2026, 1, 5, 11)),
        isFalse,
      );
    });

    test('marks a session upcoming only before its start', () {
      expect(
        CalendarUtils.isSessionUpcoming(session, DateTime(2026, 1, 5, 9, 59)),
        isTrue,
      );
      expect(
        CalendarUtils.isSessionUpcoming(session, DateTime(2026, 1, 5, 10)),
        isFalse,
      );
    });

    test('parses Arabic 12-hour values and sorts morning before evening', () {
      final groups = [
        _group(name: 'مساء', time: '5:00 م'),
        _group(name: 'صباح', time: '8:00 ص'),
      ];
      final sessions = CalendarUtils.getSessionsForDay(groups, 'الجمعة');

      expect(sessions.map((session) => session.time), ['08:00', '17:00']);
      expect(
        CalendarUtils.isSessionUpcoming(
          sessions.last,
          DateTime(2027, 1, 1, 11, 28),
        ),
        isTrue,
      );
    });
  });

  testWidgets('home schedule scrolls without weekly calendar overflow', (
    tester,
  ) async {
    final groups = List.generate(
      5,
      (index) => _group(
        name: 'مجموعة طويلة الاسم للاختبار $index',
        day: 'الاثنين',
        time: '${(8 + index).toString().padLeft(2, '0')}:00',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                TodayScheduleWidget(groups: groups),
                WeeklyCalendarWidget(groups: groups),
              ],
            ),
          ),
        ),
      ),
    );

    final longName = 'مجموعة طويلة الاسم للاختبار 0';
    final nameText = tester.widgetList<Text>(find.text(longName)).first;
    expect(nameText.maxLines, isNull);
    expect(nameText.overflow, isNull);
    expect(tester.takeException(), isNull);
  });
}

GroupEntity _group({
  required String name,
  required String time,
  String day = 'الجمعة',
}) => GroupEntity(
  id: name,
  name: name,
  academicYear: '2026/2027',
  gradeLevel: 'أولى إعدادي',
  day1: day,
  time1: time,
  day2: 'غير محدد',
  time2: '08:00',
  sessionDuration: 60,
);
