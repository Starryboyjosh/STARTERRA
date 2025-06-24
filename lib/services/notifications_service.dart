import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final notificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> initNotifications() async {
  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation(tz.local.name));
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  await notificationsPlugin.initialize(
    const InitializationSettings(android: androidSettings),
  );
}

Future<void> scheduleNotification({
  required int id,
  required String title,
  required String body,
  required DateTime scheduledTime,
}) async {
  final tzDate = tz.TZDateTime.from(scheduledTime, tz.local);
  await notificationsPlugin.zonedSchedule(
    id,
    title,
    body,
    tzDate,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'tasks_id',
        'Tareas',
        channelDescription: 'Recordatorios de tareas',
        importance: Importance.max,
        priority: Priority.high,
      ),
    ),
    androidAllowWhileIdle: true,
    uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
    matchDateTimeComponents: DateTimeComponents.dateAndTime,
  );
}

Future<void> cancelNotification(int id) async {
  await notificationsPlugin.cancel(id);
}
