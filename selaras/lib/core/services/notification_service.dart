import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification clicked: ${response.payload}');
      },
    );

    _isInitialized = true;
  }

  /// Request permissions for notifications (Android 13+ & iOS)
  Future<bool> requestPermissions() async {
    final androidImplementation =
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      final granted = await androidImplementation.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  /// Jadwal pengingat vitamin harian berulang
  Future<void> scheduleDailyVitaminReminder({
    required int id,
    required String supplementName,
    required String dosage,
    required TimeOfDay time,
  }) async {
    try {
      await init();
      await requestPermissions();

      final now = DateTime.now();
      var scheduledDate = DateTime(
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      final tzScheduled = tz.TZDateTime.from(scheduledDate, tz.local);

      const androidDetails = AndroidNotificationDetails(
        'vitamin_reminders',
        'Pengingat Vitamin & Suplemen',
        channelDescription: 'Notifikasi harian pengingat minum vitamin',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _notifications.zonedSchedule(
        id,
        '⏰ Waktunya Minum $supplementName!',
        'Dosis: $dosage. Jaga kesehatan fisikmu hari ini.',
        tzScheduled,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Error scheduling vitamin notification: $e');
    }
  }

  /// Jadwal pengingat tagihan 1x sesuai tanggal jatuh tempo
  Future<void> scheduleBillReminder({
    required int id,
    required String billTitle,
    required double amount,
    required DateTime dueDate,
  }) async {
    try {
      await init();
      await requestPermissions();

      if (dueDate.isBefore(DateTime.now())) return;

      final tzScheduled = tz.TZDateTime.from(dueDate, tz.local);

      const androidDetails = AndroidNotificationDetails(
        'bill_reminders',
        'Pengingat Tagihan Rutin',
        channelDescription: 'Notifikasi pengingat pembayaran tagihan',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _notifications.zonedSchedule(
        id,
        '💸 Pengingat Tagihan: $billTitle',
        'Jatuh tempo hari ini! Nominal: Rp ${amount.toStringAsFixed(0)}. Jangan sampai terlambat.',
        tzScheduled,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling bill notification: $e');
    }
  }

  /// Batalkan notifikasi spesifik berdasarkan ID
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  /// Batalkan seluruh notifikasi
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }
}
