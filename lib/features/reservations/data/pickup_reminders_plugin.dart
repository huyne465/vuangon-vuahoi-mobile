import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/entities/reservation.dart';
import '../domain/pickup_reminders.dart';

/// The only code that touches `flutter_local_notifications`. Times are UTC instants, so no
/// device-timezone plugin is needed; scheduling is inexact (no exact-alarm permission), a few minutes of drift is fine.
class PluginPickupReminders implements PickupReminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'pickup_reminders',
      'Nhắc giờ nhận túi',
      channelDescription: 'Nhắc trước khi tới giờ nhận túi',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<void> init(void Function(String reservationId) onOpen) => _ready ??= _init(onOpen);

  Future<void> _init(void Function(String) onOpen) async {
    tzdata.initializeTimeZones();
    // Permission is asked after the first booking, not here.
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        if (r.payload case final id? when id.isNotEmpty) onOpen(id);
      },
    );
    // The app was closed and the reminder started it.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      if (launch!.notificationResponse?.payload case final id? when id.isNotEmpty) onOpen(id);
    }
  }

  Future<void> get _initialized => _ready ?? Future.value();

  @override
  Future<void> requestPermission() async {
    await _initialized;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      case TargetPlatform.iOS:
        await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true);
      default:
    }
  }

  Future<void> _schedule(ReminderPlan p) => _plugin.zonedSchedule(
        id: p.id,
        scheduledDate: tz.TZDateTime.from(p.at, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: p.title,
        body: p.body,
        payload: p.reservationId,
      );

  @override
  Future<void> schedule(Reservation reservation) async {
    await _initialized;
    final plan = planReminder(reservation, DateTime.now());
    if (plan == null) return _plugin.cancel(id: reminderId(reservation.id));
    await _schedule(plan);
  }

  @override
  Future<void> cancel(String reservationId) async {
    await _initialized;
    await _plugin.cancel(id: reminderId(reservationId));
  }

  @override
  Future<void> sync(List<Reservation> mine) async {
    await _initialized;
    final plans = planReminders(mine, DateTime.now());
    final pending = await _plugin.pendingNotificationRequests();
    for (final id in staleReminderIds(pending.map((n) => n.id), plans)) {
      await _plugin.cancel(id: id);
    }
    for (final p in plans) {
      await _schedule(p);
    }
  }

  @override
  Future<void> cancelAll() async {
    await _initialized;
    await _plugin.cancelAll();
  }
}
