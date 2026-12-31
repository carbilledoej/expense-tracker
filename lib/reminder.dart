import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:timezone/timezone.dart' as tz;

import 'safe_file.dart';

/// Used when the reminder is switched on.
const defaultReminder = TimeOfDay(hour: 20, minute: 0);

const _id = 1;

// Also used by bill_reminder.dart.
final notifications = FlutterLocalNotificationsPlugin();
bool _ready = false;

/// Call before using [notifications].
Future<void> startNotifications() async {
  if (_ready) return;
  await notifications.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );
  _ready = true;
}

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'reminder.txt'));

/// The saved reminder time, or null when the reminder is off.
Future<TimeOfDay?> savedReminder() async {
  final file = await _file;
  if (!await file.exists()) return null;
  return parseTime(await file.readAsString());
}

/// Reads a saved time, such as 20:0. Null when it is not a time.
TimeOfDay? parseTime(String text) {
  final parts = text.split(':').map(int.tryParse).toList();
  if (parts.length != 2) return null;
  final hour = parts[0], minute = parts[1];
  if (hour == null || hour < 0 || hour > 23) return null;
  if (minute == null || minute < 0 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

/// The text that [parseTime] reads.
String timeText(TimeOfDay time) => '${time.hour}:${time.minute}';

/// The reminder for a backup. Null when it is off.
Future<String?> reminderForBackup() async {
  final time = await savedReminder();
  return time == null ? null : timeText(time);
}

/// Turns on the reminder of a backup, unless one was already set or turned
/// off on this phone.
Future<void> reminderFromBackup(String text) async {
  final time = parseTime(text);
  final file = await _file;
  if (time == null || await file.exists()) return;
  await setReminder(time);
}

/// Asks to show notifications, if the phone has not asked before.
Future<bool> notificationsAllowed() async {
  await startNotifications();
  final allowed = await notifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
  return allowed != false;
}

Future<void> _schedule(TimeOfDay time) async {
  await startNotifications();
  final now = DateTime.now();
  var next = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  if (!next.isAfter(now)) {
    next = DateTime(
        now.year, now.month, now.day + 1, time.hour, time.minute);
  }

  // Scheduled as a moment in UTC and repeated daily. The app reschedules
  // on every start, which corrects it after a time zone change.
  await notifications.zonedSchedule(
    id: _id,
    title: 'Any expenses today?',
    body: 'Take a moment to record them.',
    scheduledDate: tz.TZDateTime.from(next, tz.UTC),
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_reminder',
        'Daily reminder',
        channelDescription: 'Reminds you to record expenses',
        color: Color(0xFF00796B),
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    matchDateTimeComponents: DateTimeComponents.time,
  );
}

/// Call when the app starts.
Future<void> restoreReminder() async {
  try {
    final time = await savedReminder();
    if (time != null) await _schedule(time);
  } catch (error) {
    debugPrint('Reminder error: $error');
  }
}

/// Turns the reminder on. False when notifications are not allowed.
Future<bool> setReminder(TimeOfDay time) async {
  if (!await notificationsAllowed()) return false;
  await _schedule(time);
  await writeSafely(await _file, timeText(time));
  return true;
}

Future<void> turnOffReminder() async {
  await startNotifications();
  await notifications.cancel(id: _id);
  await writeSafely(await _file, '');
}
