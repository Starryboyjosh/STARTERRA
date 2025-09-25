import 'dart:io' show Platform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_native_timezone/flutter_native_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationsService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tz.initializeTimeZones();

    String timeZoneName;

    if (Platform.isAndroid || Platform.isIOS) {
      try {
        timeZoneName = await FlutterNativeTimezone.getLocalTimezone();
      } catch (e) {
        timeZoneName = 'UTC';
      }
    } else {
      // Para Windows y otras plataformas sin soporte, usar UTC por defecto
      timeZoneName = 'UTC';
    }

    tz.setLocalLocation(tz.getLocation(timeZoneName));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // NOTA: Para iOS/macOS, el plugin actual NO requiere ya la configuración
    // explícita de 'uiLocalNotificationDateInterpretation' aquí.

    final InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(initializationSettings);
  }

  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
  }) async {
    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      // Convierte el DateTime a un TZDateTime en la zona horaria local configurada
      tz.TZDateTime.from(scheduledDateTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'starrterra_channel_id',
          'Starrterra Notifications',
          channelDescription: 'Canal para notificaciones de tareas',
          importance: Importance.max,
          priority: Priority.high,
        ),
        // Si necesitas configuración iOS/macOS, se haría aquí dentro de NotificationDetails
      ),

      // PARÁMETROS REQUERIDOS PARA LA NUEVA API

      // 1. androidScheduleMode (Nuevo parámetro obligatorio)
      // Usamos exactAllowWhileIdle para alta precisión (el comportamiento de 'androidAllowWhileIdle: true' anterior)
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,

      // 2. matchDateTimeComponents (Para notificaciones repetitivas. Usamos null para una sola vez)
      matchDateTimeComponents: null,

      // 3. payload (Parámetro opcional. Lo incluimos para un manejo de datos completo)
      payload: 'item_id_$id',

      // PARÁMETROS ELIMINADOS (que causaron tus errores):
      // - uiLocalNotificationDateInterpretation: ...
      // - scheduledNotificationDateTime: ...
    );
  }

  static Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  static Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }
}
