import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:timezone/timezone.dart' as tz;

import 'safe_file.dart';

const _id = 1;
final _plugin = FlutterLocalNotificationsPlugin();
bool _ready = false;

Future<void> _init() async {
  if (_ready) return;
  await _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );
  _ready = true;
}

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'reminder.txt'));

/// The saved reminder time, or null when the reminder is off.
Future<TimeOfDay?> _savedTime() async {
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

String _timeText(TimeOfDay time) => '${time.hour}:${time.minute}';

/// The reminder for a backup. Null when it is off.
Future<String?> reminderForBackup() async {
  final time = await _savedTime();
  return time == null ? null : _timeText(time);
}

/// Turns on the reminder of a backup, unless one was already set or turned
/// off on this phone.
Future<void> reminderFromBackup(String text) async {
  final time = parseTime(text);
  final file = await _file;
  if (time == null || await file.exists()) return;
  if (!await _allowed()) return;
  await _schedule(time);
  await writeSafely(file, _timeText(time));
}

/// Asks to show notifications, if the phone has not asked before.
Future<bool> _allowed() async {
  await _init();
  final allowed = await _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
  return allowed != false;
}

Future<void> _schedule(TimeOfDay time) async {
  await _init();
  final now = DateTime.now();
  var next = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  if (!next.isAfter(now)) {
    next = DateTime(
        now.year, now.month, now.day + 1, time.hour, time.minute);
  }

  // Scheduled as a moment in UTC and repeated daily. The app reschedules
  // on every start, which corrects it after a time zone change.
  await _plugin.zonedSchedule(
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
    final time = await _savedTime();
    if (time != null) await _schedule(time);
  } catch (error) {
    debugPrint('Reminder error: $error');
  }
}

/// Lets the user turn the reminder on or off. Returns a message to show.
Future<String?> chooseReminder(BuildContext context) async {
  final current = await _savedTime();
  if (!context.mounted) return null;

  if (current != null) {
    final action = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Daily Reminder'),
        content: Text('On at ${current.format(context)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, 'off'),
            child: const Text('Turn off'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, 'change'),
            child: const Text('Change time'),
          ),
        ],
      ),
    );
    if (action == null) return null;
    if (action == 'off') {
      await _init();
      await _plugin.cancel(id: _id);
      await writeSafely(await _file, '');
      return 'Reminder turned off.';
    }
    if (!context.mounted) return null;
  }

  final time = await showTimePicker(
    context: context,
    initialTime: current ?? const TimeOfDay(hour: 20, minute: 0),
  );
  if (time == null || !context.mounted) return null;

  if (!await _allowed()) return 'Allow notifications in your phone settings.';

  await _schedule(time);
  await writeSafely(await _file, _timeText(time));
  if (!context.mounted) return null;
  return 'Reminder set for ${time.format(context)}.';
}
