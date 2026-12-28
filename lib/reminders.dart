import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;
import 'store.dart';

typedef Reminder = ({int id, DateTime at, String title, String body});
List<Reminder> schedule(List<Row> lots, DateTime now, int days) {
  final result = <Reminder>[];
  for (final r in lots) {
    final end = limit(r);
    if (end == null || r['qty'] == 0 || !end.isAfter(now)) continue;
    final int id = r['id'] * 2;
    final last = end.subtract(const Duration(microseconds: 1));
    final warning = DateTime(last.year, last.month, last.day - days, 9);
    final at = warning.isBefore(end)
        ? warning
        : end.subtract(const Duration(hours: 1));
    final name = '${r['name']} · ${r['place']}';
    final text = end.hour == 0 && end.minute == 0
        ? 'Годно по ${readable(last)} включительно'
        : 'Срок до ${readable(end, time: true)}';
    if (at.isAfter(now)) result.add((id: id, at: at, title: name, body: text));
    result.add((
      id: id + 1,
      at: end,
      title: name,
      body: 'Срок истёк. Проверьте продукт.',
    ));
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}

class Reminders {
  final plugin = FlutterLocalNotificationsPlugin();
  bool ready = false;
  Future<void> init() async {
    if (ready) return;
    zones.initializeTimeZones();
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_cold'),
      ),
    );
    ready = true;
  }

  Future<bool> allowed({bool request = false}) async {
    await init();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()!;
    if (request) await android.requestNotificationsPermission();
    return await android.areNotificationsEnabled() ?? false;
  }

  Future<void> queue = Future.value();
  Future<void> sync(Store store) {
    if (!Platform.isAndroid) return Future.value();
    final next = queue.then((_) => _sync(store));
    queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _sync(Store store) async {
    final days = await store.lead();
    await init();
    final pending = await plugin.pendingNotificationRequests();
    if (days == null || !await allowed()) {
      for (final p in pending) {
        await plugin.cancel(p.id);
      }
      return;
    }
    final zone = (await FlutterTimezone.getLocalTimezone()).identifier;
    tz.Location location;
    try {
      location = tz.getLocation(zone);
    } catch (_) {
      location = tz.UTC;
    }
    final wanted = schedule(
      await store.db.query('lots', where: 'qty>0'),
      store.now(),
      days,
    );
    final ids = wanted.map((e) => e.id).toSet();
    for (final p in pending) {
      if (!ids.contains(p.id)) await plugin.cancel(p.id);
    }
    for (final event in wanted) {
      final payload =
          '${event.at.millisecondsSinceEpoch}|${event.title}|${event.body}|$zone';
      if (pending.any((p) => p.id == event.id && p.payload == payload)) {
        continue;
      }
      if (!event.at.isAfter(store.now())) continue;
      await plugin.zonedSchedule(
        event.id,
        event.title,
        event.body,
        tz.TZDateTime.from(event.at, location),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'expiry_v1',
            'Сроки годности',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }
}
