import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Notifiche di sistema per i timer (mensa, fumata).
/// Vengono programmate nel telefono, quindi arrivano anche con l'app
/// in sottofondo, chiusa o con lo schermo bloccato.
class Notifiche {
  Notifiche._();
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _pronto = false;

  static const NotificationDetails _dettagli = NotificationDetails(
    android: AndroidNotificationDetails(
      'pause',
      'Timer pause',
      channelDescription: 'Avvisi di fine mensa e fine fumata',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    ),
  );

  static Future<void> inizializza() async {
    if (_pronto || kIsWeb) return;
    tzdata.initializeTimeZones();
    const impostazioni = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        // I permessi li chiediamo quando si avvia il primo timer.
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: impostazioni);
    _pronto = true;
  }

  /// Chiede il permesso di mostrare notifiche (iOS e Android 13+).
  static Future<void> chiediPermessi() async {
    if (kIsWeb) return; // nel browser (prova su PC) le notifiche non ci sono
    await inizializza();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      await android.requestNotificationsPermission();
      final esatte = await android.canScheduleExactNotifications() ?? true;
      if (!esatte) await android.requestExactAlarmsPermission();
    }
  }

  /// Programma una notifica all'orario [quando] (se è nel futuro).
  static Future<void> programma(
      int id, DateTime quando, String titolo, String testo) async {
    if (kIsWeb) return;
    await inizializza();
    if (!quando.isAfter(DateTime.now())) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    var modo = AndroidScheduleMode.exactAllowWhileIdle;
    if (android != null &&
        (await android.canScheduleExactNotifications() ?? true) == false) {
      modo = AndroidScheduleMode.inexactAllowWhileIdle;
    }
    await _plugin.zonedSchedule(
      id: id,
      title: titolo,
      body: testo,
      scheduledDate: tz.TZDateTime.from(quando.toUtc(), tz.UTC),
      notificationDetails: _dettagli,
      androidScheduleMode: modo,
    );
  }

  /// Cancella notifiche programmate e toglie quelle già arrivate
  /// dal centro notifiche.
  static Future<void> annulla(List<int> ids) async {
    if (kIsWeb) return;
    await inizializza();
    for (final id in ids) {
      await _plugin.cancel(id: id);
    }
  }
}
