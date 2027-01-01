import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:isar/isar.dart';
import 'package:my_classes/core/constants/app_constants.dart';
import 'package:my_classes/core/services/class_reminder_schedule.dart';
import 'package:my_classes/core/services/isar_service.dart';
import 'package:my_classes/features/groups/data/models/group_isar_model.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class ClassReminderService {
  ClassReminderService({required IsarService isarService})
    : _isarService = isarService;

  static const _notificationIdBase = 4100;
  static const _channelId = 'class_reminders';

  final IsarService _isarService;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<void>? _groupsSubscription;
  Future<void> _rescheduleQueue = Future<void>.value();
  bool _started = false;

  Future<void> start() async {
    if (_started) return;

    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));

    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    await _requestPermissions();

    _groupsSubscription = _isarService.isar.groupIsarModels
        .watchLazy(fireImmediately: true)
        .listen(
          (_) => _queueReschedule(),
          onError: (Object error, StackTrace stackTrace) {
            log(
              'Watching local groups for reminders failed',
              error: error,
              stackTrace: stackTrace,
            );
          },
        );
    _started = true;
  }

  Future<void> stop() async {
    await _groupsSubscription?.cancel();
    _groupsSubscription = null;
    _started = false;
  }

  Future<void> showTestNotification() async {
    await _notifications.show(
      id: _notificationIdBase + 100,
      title: 'اختبار الإشعارات',
      body: 'الإشعارات المحلية تعمل على هذا الجهاز.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'تذكيرات الحصص',
          channelDescription: 'تذكير قبل موعد أول حصة في اليوم',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(presentSound: true),
      ),
    );
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb) return;

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final notificationsAllowed = await android
          .requestNotificationsPermission();
      if (notificationsAllowed == false) {
        log('Notification permission was not granted');
      }
      final canScheduleExact = await android.canScheduleExactNotifications();
      if (canScheduleExact != true) {
        final exactAlarmsAllowed = await android.requestExactAlarmsPermission();
        if (exactAlarmsAllowed != true) {
          log('Exact alarms unavailable; using inexact reminder scheduling');
        }
      }
      return;
    }

    final ios = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final notificationsAllowed = await ios?.requestPermissions(
      alert: true,
      sound: true,
      badge: false,
    );
    if (notificationsAllowed == false) {
      log('Notification permission was not granted');
    }
  }

  Future<void> _queueReschedule() {
    _rescheduleQueue = _rescheduleQueue.then((_) => _reschedule()).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      log(
        'Rescheduling class reminders failed',
        error: error,
        stackTrace: stackTrace,
      );
    });
    return _rescheduleQueue;
  }

  Future<void> _reschedule() async {
    final groups = await _isarService.isar.groupIsarModels.where().findAll();
    final entries = ClassReminderSchedule.firstClasses(
      groups.map((group) => group.toEntity()).toList(),
    );
    final entriesByWeekday = {
      for (final entry in entries) entry.weekday: entry,
    };

    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      final notificationId = _notificationIdBase + weekday;
      await _notifications.cancel(id: notificationId);

      final entry = entriesByWeekday[weekday];
      if (entry == null) continue;

      final scheduledDate = _nextReminderDate(entry);
      final scheduleMode = await _androidScheduleMode();
      await _notifications.zonedSchedule(
        id: notificationId,
        title: 'تذكير بالحصة',
        body:
            'أول حصة اليوم لمجموعة ${entry.groupName} الساعة '
            '${_formatTime(entry.startMinutes)}',
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'تذكيرات الحصص',
            channelDescription: 'تذكير قبل موعد أول حصة في اليوم',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(presentSound: true),
        ),
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  Future<AndroidScheduleMode> _androidScheduleMode() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null ||
        await android.canScheduleExactNotifications() == true) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  timezone.TZDateTime _nextReminderDate(ClassReminderEntry entry) {
    final now = timezone.TZDateTime.now(timezone.local);
    final daysUntilClass = (entry.weekday - now.weekday + 7) % 7;
    final reminderMinutes = ClassReminderSchedule.reminderMinutes(
      entry.startMinutes,
    );
    var reminderDate = timezone.TZDateTime(
      timezone.local,
      now.year,
      now.month,
      now.day + daysUntilClass,
      reminderMinutes ~/ 60,
      reminderMinutes % 60,
    );

    if (!reminderDate.isAfter(now)) {
      reminderDate = reminderDate.add(const Duration(days: 7));
    }
    return reminderDate;
  }

  String _formatTime(int minutes) => AppConstants.formatTimeForDisplay(
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}',
  );
}
