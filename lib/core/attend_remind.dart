/* THE REMINDERS OF ATTENDANCE (3.113.0 – asked 12-11-2026: "sign in and out ch notification ardha tas adhi user la den he ek mast
 * idea aahe"). Made on the phone itself, from what the HR server said last (his shift, where his day stands, the free days):
 *   IN  – half an hour before his shift starts: today (when IN is not marked yet) and the coming six days – not on a weekly off
 *         or a holiday;
 *   OUT – only while his IN of today is open: half an hour before the day is closed by itself (the shift's "closed by itself
 *         at" – without OUT it counts as absent); a shift without that time: half an hour before the shift ends.
 * Every time the app reads his day the reminders are set again (the old ones are taken away first), so a marked IN or OUT takes
 * its reminder away. Nothing is sent anywhere; no shift = no reminder. He switches them off in Me. The phone gives them at about
 * that time (Android may hold one back a few minutes when it saves battery). */
import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'alerts.dart';
import 'attend.dart' show AttendKit;
import 'lang.dart';
import 'remind_kit.dart';

const _ist = Duration(hours: 5, minutes: 30);
const kRemindBefore = Duration(minutes: 30);
const _file = 'remind.off', _base = 7100, _days = 7;

class Remind {
  const Remind(this.id, this.at, this.kind, this.en, this.mr);
  final int id;

  /// the moment (UTC)
  final DateTime at;

  /// 'in' | 'out'
  final String kind;
  final String en, mr;
}

int? _min(Object? hm) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch('${hm ?? ''}');
  if (m == null) return null;
  final h = int.parse(m.group(1)!), n = int.parse(m.group(2)!);
  return h < 24 && n < 60 ? h * 60 + n : null;
}

/// What to remind and when, from the server's answer [day] (myAttend) at the moment [now] (UTC). Plain numbers – tested without a phone.
List<Remind> remindPlan(Map? day, DateTime now) {
  final shift = day?['shift'];
  if (day == null || shift is! Map) return const [];
  final start = _min(shift['start']), end = _min(shift['end']), auto = _min(shift['auto_out']), today = DateTime.tryParse('${day['day'] ?? ''}T00:00:00Z');
  if (start == null || today == null) return const [];
  final name = '${shift['name'] ?? ''}', hm = (int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  final off = {for (final w in (day['week_off'] as List? ?? const [])) (w is num ? w.toInt() : int.tryParse('$w') ?? -1)}, hol = {for (final h in (day['days_off'] as List? ?? const [])) '$h'};
  // an India time of a day (minutes from its midnight; more than a day = the next morning) as the moment in UTC
  DateTime at(DateTime d, int minutes) => d.add(Duration(minutes: minutes)).subtract(_ist);
  final next = '${day['next'] ?? ''}', out = <Remind>[];
  for (var i = 0; i < _days; i++) {
    final d = today.add(Duration(days: i)), ymd = d.toIso8601String().substring(0, 10);
    if (off.contains(d.weekday % 7) || hol.contains(ymd)) continue; // (0 = Sunday … 6 = Saturday, as the rules keep them)
    if (i == 0 && next != 'in') continue; // today's IN is marked (or the day is done)
    final t = at(d, start).subtract(kRemindBefore);
    if (t.isAfter(now)) out.add(Remind(_base + i * 2, t, 'in', 'Mark IN – your shift${name.isEmpty ? '' : ' ($name)'} starts at ${hm(start)}', 'IN लावा – तुमची shift${name.isEmpty ? '' : ' ($name)'} ${hm(start)} ला सुरू होते'));
  }
  if (next == 'out') {
    // the open IN: today's – or yesterday evening's of a night shift (then its closing times are today's morning)
    final ins = (day['punches'] as List? ?? const []).whereType<Map>().where((p) => '${p['kind']}' == 'in').toList(), inAt = ins.isEmpty ? null : DateTime.tryParse('${ins.last['at'] ?? ''}')?.toUtc().add(_ist);
    final inDay = inAt == null ? today : DateTime.utc(inAt.year, inAt.month, inAt.day);
    DateTime? t;
    String en = '', mr = '';
    if (auto != null) {
      t = at(inDay, auto <= start ? auto + 1440 : auto).subtract(kRemindBefore);
      en = 'Mark OUT – at ${hm(auto)} today is closed by itself and counts as absent';
      mr = 'OUT लावा – ${hm(auto)} ला आजचा दिवस आपोआप बंद होऊन गैरहजर धरला जाईल';
    } else if (end != null) {
      t = at(inDay, end <= start ? end + 1440 : end).subtract(kRemindBefore);
      en = 'Mark OUT – your shift ends at ${hm(end)}';
      mr = 'OUT लावा – तुमची shift ${hm(end)} ला संपते';
    }
    if (t != null && t.isAfter(now)) out.add(Remind(_base + 1, t, 'out', en, mr));
  }
  return out;
}

/// 08:00 AM – from the minutes of a day (more than a day = the next morning)
String hm12(int m) {
  final h = (m ~/ 60) % 24, n = m % 60;
  return '${((h + 11) % 12 + 1).toString().padLeft(2, '0')}:${n.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
}

/// (3.256.0) which of the two reminders HR switched ON for his site (rcl-hr `myAttend` `remind`; an HR server of before / OFF: none)
bool alertOn(Map? day, String kind) => day?['remind'] is Map && (day!['remind'] as Map)[kind] == true;

/* (3.256.0 – his order of 26-12-2026 and his pictures) THE REMINDER WITH ITS SCREEN, SOUND AND VIBRATION – when HR switched it ON (IN and OUT apart): its whole plan for the phone (RemindKit.kt), in his language.
 *   IN  – from 30 minutes before his shift, every 10 minutes, until the late time ends (`grace`): today while IN is not marked, and the coming six days – not on a weekly off, a holiday or a day of his
 *         approved leave.
 *   OUT – only while he is IN: from 30 minutes before the day closes by itself, every 10 minutes, until then; a shift that never closes by itself – from its end, for half an hour.
 *   [waits]: a punch of his ('in' / 'out') is kept on this phone and goes by itself – he is not asked to press again.
 * null = nothing planned. Plain numbers – tested without a phone. */
Map<String, dynamic>? alertPlan(Map? day, DateTime now, {String waits = ''}) {
  final shift = day?['shift'], r = day?['remind'];
  if (day == null || shift is! Map || r is! Map) return null;
  final start = _min(shift['start']), end = _min(shift['end']), auto = _min(shift['auto_out']), today = DateTime.tryParse('${day['day'] ?? ''}T00:00:00Z');
  if (start == null || today == null) return null;
  int n(Object? v, int d) => v is num ? v.toInt() : d;
  final before = n(r['before'], 30).clamp(5, 120), every = n(r['every'], 10).clamp(5, 60), grace = n(r['grace'], 0).clamp(0, 240);
  final free = {for (final w in (day['week_off'] as List? ?? const [])) n(w, -1)}, off = {for (final h in [...(day['days_off'] as List? ?? const []), ...(r['leave'] as List? ?? const [])]) '$h'};
  final next = '${day['next'] ?? ''}', p = Lang.i.pair, out = <Map<String, dynamic>>[];
  int at(DateTime d, int minutes) => d.add(Duration(minutes: minutes)).subtract(_ist).millisecondsSinceEpoch;
  final now0 = now.millisecondsSinceEpoch;
  void add(String kind, DateTime d, int from, int last, int goal, int until, String title, String sub, String short, String boxt, String box) {
    final t = [for (var x = from; x <= last; x += every) at(d, x)].where((x) => x > now0).toList();
    if (t.isNotEmpty) out.add({'kind': kind, 't': t, 'goal': at(d, goal), 'end': at(d, until), 'title': title, 'sub': sub, 'short': short, 'boxt': boxt, 'box': box});
  }

  if (r['in'] == true) {
    final names = [for (final x in (day['places'] as List? ?? const []).whereType<Map>()) if (x['can_in'] != false && '${x['name'] ?? ''}'.isNotEmpty) '${x['name']}'], any = day['anywhere'] == true;
    final box = any || names.isEmpty ? '' : names.length > 2 ? '${names.take(2).join(', ')} +${names.length - 2}' : names.join(', ');
    for (var i = 0; i < _days; i++) {
      final d = today.add(Duration(days: i)), ymd = d.toIso8601String().substring(0, 10);
      if (free.contains(d.weekday % 7) || off.contains(ymd)) continue;
      if (i == 0 && (next != 'in' || waits == 'in')) continue; // today's IN is marked (or waits on this phone)
      add('in', d, start - before, start + grace, start, start + grace, p('Mark your IN', 'IN लावा'), p('Shift starts at ${hm12(start)}', 'Shift ${hm12(start)} ला सुरू होते'), 'Shift ${hm12(start)}',
          box.isEmpty ? '' : p('Your work place', 'तुमचे कामाचे ठिकाण'), box);
    }
  }
  if (r['out'] == true && next == 'out' && waits != 'out') {
    final ins = (day['punches'] as List? ?? const []).whereType<Map>().where((x) => '${x['kind']}' == 'in').toList(), inAt = ins.isEmpty ? null : DateTime.tryParse('${ins.last['at'] ?? ''}')?.toUtc().add(_ist);
    final d = inAt == null ? today : DateTime.utc(inAt.year, inAt.month, inAt.day), since = inAt == null ? '' : hm12(inAt.hour * 60 + inAt.minute);
    final boxt = since.isEmpty ? '' : p('You are IN since', 'IN लावले');
    if (auto != null) {
      final c = auto <= start ? auto + 1440 : auto;
      add('out', d, c - before, c - 1, c, c, p('Mark your OUT', 'OUT लावा'), p('Today is closed at ${hm12(c)}.\nWithout OUT it counts as absent.', 'आजचा दिवस ${hm12(c)} ला बंद होतो.\nOUT नसेल तर गैरहजर धरला जातो.'),
          p('Closes ${hm12(c)}', '${hm12(c)} ला बंद'), boxt, since);
    } else if (end != null) {
      final c = end <= start ? end + 1440 : end;
      add('out', d, c, c + 30, c + 30, c + 30, p('Mark your OUT', 'OUT लावा'), p('Your shift ended at ${hm12(c)}.', 'तुमची shift ${hm12(c)} ला संपली.'), p('Shift ended ${hm12(c)}', 'Shift संपली ${hm12(c)}'), boxt, since);
    }
  }
  return out.isEmpty ? null : {'s': out, 'w': alertWords()};
}

/// the words of its buttons and its ring, in his language
Map<String, String> alertWords() {
  final p = Lang.i.pair;
  return {
    'head': p('Attendance reminder', 'हजेरीची आठवण'), 'left': p('minutes left', 'मिनिटे बाकी'), 'late': p('minutes, then late', 'मिनिटांनी late'), 'mins': p('{n} min left', '{n} मिनिटे बाकी'), 'mark': p('Mark Attendance', 'हजेरी लावा'),
    'ignore': p('Ignore', 'आत्ता नको'), 'nextt': p('Next reminder at', 'पुढची आठवण'), 'testw': p('TEST · no attendance is marked', 'TEST · हजेरी लागत नाही'),
  };
}

class AttendRemind {
  /// his day as it was given last, and the kind of a punch of his that waits on this phone
  static Map? _last;
  static String _waits = '';

  /// (3.256.0) is the reminder with its screen ON for him on a phone that makes it (the menu's row, the check of the phone's settings)?
  static bool get alerts => RemindKit.kit.there && (alertOn(_last, 'in') || alertOn(_last, 'out'));

  /// the same, said when it changes (note_layer.dart asks about the phone's settings then)
  static final ValueNotifier<bool> on = ValueNotifier(false);

  /// IN / OUT was marked (or tried) from the reminder's own button: Home reads his day again – never an old "Mark IN" left standing
  static final ValueNotifier<int> marked = ValueNotifier(0);

  /// (3.257.0 – his words of 26-12-2026: "pop up ala, mark attendace kel ki … home page war yeyla haway, in out jithun kel jat tithe") the reminder's button: HR's Home comes to its first page, the circle of IN / OUT
  static final ValueNotifier<int> home = ValueNotifier(0);

  /// when he came by that button last: nothing is asked of him then – he came to mark
  static DateTime? came;

  /// A punch of his is kept on this phone ('in' / 'out'; '' none): he is not asked for the same again.
  static Future<void> kept(String kind) async {
    if (kind == _waits) return;
    _waits = kind;
    if (_last != null) await _alerts(_last);
  }

  /// Signed out: nothing of his reminder stays on this phone.
  static Future<void> none() async {
    _last = null;
    _waits = '';
    on.value = false;
    await RemindKit.kit.set('');
    await _clear();
  }

  static Future<void> _alerts(Map? day) async {
    final plan = alertPlan(day, DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now(), isUtc: true), waits: _waits);
    if (RemindKit.kit.there) await RemindKit.kit.set(plan == null ? '' : jsonEncode(plan));
    on.value = alerts;
  }

  static final _n = FlutterLocalNotificationsPlugin();

  /// Has he switched the reminders off (Me)?
  static Future<bool> isOff() async => ((await AttendKit.kit.readText(_file)) ?? '').trim() == '1';

  static Future<void> setOff(bool off) async {
    await AttendKit.kit.writeText(_file, off ? '1' : '0');
    if (off) await _clear();
  }

  static Future<void> _clear() async {
    try {
      for (var i = 0; i < _days * 2; i++) {
        await _n.cancel(_base + i);
      }
    } catch (_) {/* no notifications on this phone (or in the tests) */}
  }

  /// Set the reminders again from the server's answer [day] – called every time his day is read or changes.
  /// (3.256.0) What HR switched ON comes with its own screen, sound and vibration (Android – RemindKit.kt); the rest – the one quiet notification of before.
  static Future<void> set(Map? day) async {
    _last = day;
    try {
      await _alerts(day);
    } catch (_) {/* IN / OUT work without it */}
    try {
      if (await isOff()) return;
      await Alerts.init(ask: true);
      await _clear();
      for (final r in remindPlan(day, DateTime.now().toUtc())) {
        if (RemindKit.kit.there && alertOn(day, r.kind)) continue; // (its own screen comes instead)
        await _n.zonedSchedule(
          r.id,
          Lang.i.pair('Attendance', 'हजेरी'),
          Lang.i.pair(r.en, r.mr),
          tz.TZDateTime.from(r.at, tz.UTC),
          NotificationDetails(
            android: AndroidNotificationDetails('rcl_attendance', Lang.i.pair('Attendance reminders', 'हजेरीची आठवण'), channelDescription: 'Half an hour before your shift starts, and before your day is closed', importance: Importance.high, priority: Priority.high),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {/* the app works without reminders */}
  }
}

/// (3.255.0 – his order of 26-12-2026: "app बंद, phone restart, battery saver … Punch हरवता कामा नये") A PUNCH THAT WAITS ON THE PHONE goes by itself while the app is
/// open; closed, Android lets nothing of it run. So the phone says it: 5, 20 and 60 minutes after it began to wait – "not marked yet, open the app" – and stops the
/// moment nothing waits. Made on the phone, no server; also after the phone was started again (the plugin's own boot receiver). Never in the way of the punch.
class KeptAlert {
  static const ids = [7090, 7091, 7092], after = [Duration(minutes: 5), Duration(minutes: 20), Duration(minutes: 60)];
  static String? _for; // null: the app has just been opened – what an earlier opening planned is not known

  /// [cid], [kind], [time] of the first punch that waits; '' = none waits.
  static Future<void> set(String cid, String kind, String time) async {
    if (cid == _for) return;
    _for = cid;
    try {
      await AttendRemind.kept(cid.isEmpty ? '' : (kind == 'out' ? 'out' : 'in'));
    } catch (_) {/* only the reminder */}
    try {
      final n = FlutterLocalNotificationsPlugin();
      if (cid.isEmpty) {
        for (final i in ids) {
          await n.cancel(i);
        }
        return;
      }
      await Alerts.init(ask: false);
      final k = kind == 'out' ? 'OUT' : 'IN', now = DateTime.now().toUtc();
      for (var i = 0; i < ids.length; i++) {
        await n.zonedSchedule(
          ids[i],
          Lang.i.pair('$k $time is NOT marked yet', '$k $time अजून लागलेले नाही'),
          Lang.i.pair('It is safe on this phone. Open the app with the internet on – it is sent by itself.', 'ते या phone मध्ये सुरक्षित आहे. Internet चालू करून app उघडा – ते आपोआप पाठवले जाईल.'),
          tz.TZDateTime.from(now.add(after[i]), tz.UTC),
          NotificationDetails(
            android: AndroidNotificationDetails('rcl_attendance', Lang.i.pair('Attendance reminders', 'हजेरीची आठवण'), importance: Importance.high, priority: Priority.high),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {/* the punch waits and goes as it does without it */}
  }
}
