import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Çiko'nun "X gün sonra hatırlat" önerisi için yerel, planlı bildirim.
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    await _plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: (r) {
        if (r.payload == 'takvim') _takvimAc();
      },
    );
    _ready = true;
  }

  /// Hemen gösterilen bildirim (akıllı uyarılar).
  static Future<void> showNow({required String title, required String body}) async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (!(await android?.areNotificationsEnabled() ?? true)) return;
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails('akilli_uyarilar', 'Akıllı uyarılar', channelDescription: 'Sensör verisinden çıkan bakım uyarıları', importance: Importance.high),
      ),
    );
  }

  /// [days] gün sonra saat 09:00'da hatırlatır. İzin verilmezse false döner.
  static Future<bool> schedule({required int days, required String title, required String body}) async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission() ?? true;
    if (!granted) return false;
    final now = tz.TZDateTime.now(tz.local);
    final when = tz.TZDateTime(tz.local, now.year, now.month, now.day, 9).add(Duration(days: days));
    await _plugin.zonedSchedule(
      when.millisecondsSinceEpoch ~/ 1000 % 100000000,
      title,
      body,
      when,
      const NotificationDetails(
        android: AndroidNotificationDetails('filiz_hatirlatici', 'Çiko hatırlatıcıları', channelDescription: 'Bakım ve tedavi takibi hatırlatmaları', importance: Importance.defaultImportance),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
    return true;
  }
  static const _aksamId = 20001;

  /// Akşam bildirimine dokununca çağrılır (HomeShell takvimi açar).
  static VoidCallback? onTakvim;
  static bool _acilisBekliyor = false;

  static void _takvimAc() {
    final f = onTakvim;
    if (f == null) {
      _acilisBekliyor = true;
    } else {
      f();
    }
  }

  /// Uygulama açılınca çağrılır: bildirime dokunarak açıldıysa takvime gider.
  static Future<void> baslat() async {
    await _init();
    final d = await _plugin.getNotificationAppLaunchDetails();
    if ((d?.didNotificationLaunchApp ?? false) && d?.notificationResponse?.payload == 'takvim') _acilisBekliyor = true;
    if (_acilisBekliyor && onTakvim != null) {
      _acilisBekliyor = false;
      onTakvim!();
    }
  }
  static String? _aksamSon;

  /// Bugün yapılmamış görev varsa saat 20:00'ye tek bir akşam hatırlatması kurar, yoksa kaldırır.
  /// Ana sayfa her açıldığında çağrılır; içerik değişmediyse yeniden kurmaz.
  static Future<void> aksamHatirlat({required int gorev, required String govde}) async {
    final now = DateTime.now();
    final anahtar = '${now.year}-${now.month}-${now.day}|$gorev|$govde';
    if (anahtar == _aksamSon) return;
    _aksamSon = anahtar;
    await _init();
    await _plugin.cancel(_aksamId);
    if (gorev == 0 || now.hour >= 20) return;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (!(await android?.requestNotificationsPermission() ?? true)) return;
    final t = tz.TZDateTime.now(tz.local);
    await _plugin.zonedSchedule(
      _aksamId,
      gorev == 1 ? 'Bugünün görevi bekliyor' : 'Bugün $gorev görev bekliyor',
      govde,
      tz.TZDateTime(tz.local, t.year, t.month, t.day, 20),
      const NotificationDetails(
        android: AndroidNotificationDetails('aksam_hatirlatici', 'Akşam hatırlatıcısı', channelDescription: 'Gün bitmeden yapılmamış bakım görevlerini hatırlatır', importance: Importance.defaultImportance),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'takvim',
    );
  }
}
