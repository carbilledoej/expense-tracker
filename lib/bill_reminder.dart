import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:timezone/timezone.dart' as tz;

import 'friend_page.dart';
import 'quick_add.dart';
import 'reminder.dart';
import 'safe_file.dart';

/// When to remind about monthly bills. One setting for all of them.
class BillReminder {
  const BillReminder({
    this.on = false,
    this.daysBefore = 2,
    this.time = const TimeOfDay(hour: 8, minute: 0),
  });

  final bool on;
  final int daysBefore;
  final TimeOfDay time;

  BillReminder turned({required bool on}) =>
      BillReminder(on: on, daysBefore: daysBefore, time: time);

  Map<String, Object> toMap() => {
        'on': on,
        'daysBefore': daysBefore,
        'time': timeText(time),
      };

  factory BillReminder.fromMap(Map<String, dynamic> map) {
    const normal = BillReminder();
    return BillReminder(
      on: map['on'] as bool,
      daysBefore: (map['daysBefore'] as int).clamp(0, 28),
      time: parseTime(map['time'] as String) ?? normal.time,
    );
  }
}

/// One reminder that is still to come.
typedef BillAlert = ({Template bill, DateTime due, DateTime at});

/// The coming reminders, soonest first. They reach some months ahead,
/// because they are only renewed when the app is opened.
List<BillAlert> billAlerts(
  List<Template> templates,
  BillReminder setting,
  DateTime now, {
  int months = 6,
}) {
  final alerts = <BillAlert>[];
  for (final bill in templates) {
    final day = bill.dueDay;
    if (day == null || bill.paused) continue;
    final handled = bill.handledUntil(now);

    for (var i = 0; i < months; i++) {
      // Day 31 falls on the last day of shorter months.
      final lastDay = DateTime(now.year, now.month + i + 1, 0).day;
      final due = DateTime(now.year, now.month + i, day.clamp(1, lastDay));
      // Already paid or skipped.
      if (!due.isAfter(handled)) continue;
      final at = DateTime(
        due.year,
        due.month,
        due.day - setting.daysBefore,
        setting.time.hour,
        setting.time.minute,
      );
      if (at.isAfter(now)) alerts.add((bill: bill, due: due, at: at));
    }
  }
  return alerts..sort((a, b) => a.at.compareTo(b.at));
}

/// The notification has no amount, because others may see the phone.
String billAlertTitle(String title, int daysBefore) => switch (daysBefore) {
      0 => '$title is due today',
      1 => '$title is due tomorrow',
      _ => '$title is due in $daysBefore days',
    };

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'bill_reminder.json'));

/// Null when it was never set on this phone.
Future<BillReminder?> loadBillReminder() async {
  final file = await _file;
  if (!await file.exists()) return null;
  return BillReminder.fromMap(
    jsonDecode(await file.readAsString()) as Map<String, dynamic>,
  );
}

/// Saves the setting and schedules the reminders. False when notifications
/// are not allowed, which changes nothing.
Future<bool> setBillReminder(BillReminder value) async {
  if (value.on && !await notificationsAllowed()) return false;
  await writeSafely(await _file, jsonEncode(value.toMap()));
  await syncBillReminders(await getTemplates());
  return true;
}

/// Uses the setting of a backup, unless this phone already has one.
Future<void> billReminderFromBackup(BillReminder value) async {
  if (await (await _file).exists()) return;
  await setBillReminder(value);
}

// The daily reminder has ID 1. Android allows a limited number of alarms.
const _firstId = 1000;
const _most = 60;

// Two changes shortly after each other must not mix.
Future<void> _last = Future.value();

/// Replaces the scheduled reminders. Call after any change to the bills.
Future<void> syncBillReminders(List<Template> templates) {
  return _last = _last.then((_) async {
    try {
      await _sync(templates);
    } catch (error) {
      debugPrint('Bill reminder error: $error');
    }
  });
}

Future<void> _sync(List<Template> templates) async {
  final setting = await loadBillReminder();
  if (setting == null) return;
  await startNotifications();

  for (final old in await notifications.pendingNotificationRequests()) {
    if (old.id >= _firstId) await notifications.cancel(id: old.id);
  }
  if (!setting.on) return;

  final now = DateTime.now();
  var id = _firstId;
  for (final alert in billAlerts(templates, setting, now).take(_most)) {
    await notifications.zonedSchedule(
      id: id++,
      title: billAlertTitle(alert.bill.title, setting.daysBefore),
      body: 'Due ${shortDate(alert.due, alert.at)}. '
          'Record it in AlkanSaya after you pay.',
      scheduledDate: tz.TZDateTime.from(alert.at, tz.UTC),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'bill_reminders',
          'Bill reminders',
          channelDescription: 'Reminds you before a monthly bill is due',
          color: Color(0xFF00796B),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
