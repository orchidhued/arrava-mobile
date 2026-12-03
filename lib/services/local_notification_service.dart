import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void>? _initialization;

  static Future<void> _initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _notificationsPlugin.initialize(settings: settings);
  }

  static Future<void> init() => requestPermission();

  static Future<void> requestPermission() async {
    try {
      await (_initialization ??= _initialize());
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } catch (error) {
      debugPrint('Gagal menyiapkan izin notifikasi: $error');
    }
  }

  /// 2. Fungsi untuk memunculkan notifikasi "TING!" di bilah atas HP
  static Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'arrava_reminder_channel',
          'Pengingat Arrava',
          channelDescription: 'Saluran pengingat belajar dan kuis Arrava',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    try {
      await (_initialization ??= _initialize());
      await _notificationsPlugin.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
      );
    } catch (error) {
      debugPrint('Gagal menampilkan notifikasi: $error');
    }
  }
}
