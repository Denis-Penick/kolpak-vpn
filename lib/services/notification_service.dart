import 'dart:math';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../utils/constants.dart';

/// Schedules the "you've been connected for a while" reminder notifications.
///
/// The first reminder fires 5 hours after connecting, then one more every
/// hour after that. Reminders are scheduled ahead of time (rather than
/// re-armed on a running timer) so they still fire while the app is in the
/// background, using Android's own alarm scheduling.
class NotificationService {
  static const int _reminderIdBase = 5000;
  static const int _maxScheduledReminders = 24;
  static const Duration _reminderStartDelay = Duration(hours: 5);
  static const Duration _reminderInterval = Duration(hours: 1);

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'connection_reminders',
    'Напоминания о подключении',
    channelDescription:
        'Уведомления о том, что VPN включён уже длительное время',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final Random _random = Random();

  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('UTC'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings: initSettings);

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> scheduleConnectionReminders(DateTime connectedAt) async {
    await cancelConnectionReminders();

    for (var i = 0; i < _maxScheduledReminders; i++) {
      final fireAt = connectedAt.add(
        _reminderStartDelay + (_reminderInterval * i),
      );
      final scheduledDate = tz.TZDateTime.from(fireAt, tz.local);
      if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) continue;

      final message = AppConstants
          .reminderMessages[_random.nextInt(AppConstants.reminderMessages.length)];

      await _plugin.zonedSchedule(
        id: _reminderIdBase + i,
        title: AppConstants.appName,
        body: message,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(android: _androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> cancelConnectionReminders() async {
    for (var i = 0; i < _maxScheduledReminders; i++) {
      await _plugin.cancel(id: _reminderIdBase + i);
    }
  }
}
