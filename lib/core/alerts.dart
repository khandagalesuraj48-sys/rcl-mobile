/* NOTIFICATIONS ON THE PHONE (3.1.8, asked 15-10-2026: "jr revert zal tr mahesh la continue hard push notification jatil").
 * From Mechanical's Approvals list (the same one the web shows):
 *   – something new WAITS FOR HIM to approve → one notification for it;
 *   – an entry of his was SENT BACK to him with a question → a notification, and again every 30 minutes until he answers it or
 *     takes it back (Me → Approvals);
 *   – (3.1.11, Mechanical update-118) the sender of an entry that waits for him pressed "Remind" → a notification for each reminder.
 * Asked while the app is open (every live tick that brings "flow") and, with the app closed, by Android every 15 minutes
 * (an Android alarm – Android decides the exact moment; it may wait longer when the phone saves battery). What was told is kept on the
 * phone, so nothing is told twice too soon. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api.dart';
import 'iphone.dart';
import 'lang.dart' show tr;
import 'note_kit.dart' show kNoteChannels;
import 'push.dart' show PushNote;

/// What to tell now, from Mechanical's Approvals answer [d]. [seen]: what was told and when (ms) – changed in place.
List<(int, String, String)> alertsFrom(Map d, Map<String, int> seen, int now) {
  final out = <(int, String, String)>[];
  final live = <String>{};
  for (final r in (d['requests'] as List? ?? []).whereType<Map>()) {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) continue;
    final what = ((r['summary'] as List?)?.isNotEmpty ?? false) ? '${(r['summary'] as List).first}' : id;
    if (r['canDecide'] == true) {
      live.add('w$id');
      final first = !seen.containsKey('w$id');
      if (first) {
        seen['w$id'] = now;
        out.add((id.hashCode & 0x3fffffff, 'Waiting for your approval – ${r['task'] ?? ''} (${r['by'] ?? ''})', what));
      }
      // (3.1.11) a reminder of its sender: told once for each press (not again for one that came with the first notice)
      final rem = DateTime.tryParse('${r['remindedAt'] ?? ''}')?.millisecondsSinceEpoch;
      if (rem != null) {
        live.add('r$id');
        final last = seen['r$id'];
        if (!first && (last == null ? now - rem < 30 * 60000 : rem > last)) out.add(((id.hashCode ^ 0x2545f491) & 0x3fffffff, 'Reminder from ${r['by'] ?? ''} – ${r['task'] ?? ''} waits for your approval', '$id: $what'));
        seen['r$id'] = rem;
      }
    }
    if (r['canAnswer'] == true) {
      live.add('b$id');
      final last = seen['b$id'];
      if (last == null || now - last >= 30 * 60000) {
        seen['b$id'] = now;
        final rv = (r['reverted'] as Map?) ?? {};
        out.add(((id.hashCode ^ 0x5bd1e995) & 0x3fffffff, 'Sent back to you – answer it: $what', '${rv['by'] ?? ''}: ${rv['note'] ?? ''}'));
      }
    }
  }
  seen.removeWhere((k, _) => !live.contains(k));
  return out;
}

class Alerts {
  static final _n = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  /// (3.42.0) a notification pressed while the app runs (push.dart PushTap); and Decline of a ring with the app closed (main.dart)
  static void Function(NotificationResponse r)? onTap;
  static DidReceiveBackgroundNotificationResponseCallback? onBackgroundTap;

  /// [ask]: ask the person to allow notifications (Android 13 and later), once.
  static Future<void> init({bool ask = false}) async {
    try {
      if (!_ready) {
        await _n.initialize(const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
          // (3.19.0) the computer app: Windows' own notifications (while the app is open)
          windows: WindowsInitializationSettings(appName: 'Sketchline', appUserModelId: 'Rachana.RCLERP', guid: '50cd3324-31ea-41a6-8f01-f79497e4d3f0'),
        ), onDidReceiveNotificationResponse: (r) => onTap?.call(r), onDidReceiveBackgroundNotificationResponse: onBackgroundTap);
        _ready = true;
      }
      await noteChannels();
      if (ask) await _n.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    } catch (_) {/* no notifications on this phone (or in the tests) – the app works without them */}
  }

  /* (3.196.0, the Portal's step 24) THE SIX CHANNELS OF THE ONE ENGINE (core/note_kit.dart kNoteChannels): urgent and approvals come
   * high (sound, vibration, on top as a banner where the person allows it), reminders and updates normal, announcements quiet. On the
   * lock screen: "private" – Android shows the words only where the person allowed it; pay and bank say there only that something came
   * (the Portal sends them so). The person may change each one in Android's settings; the app never changes them back. */
  static Future<void> noteChannels() async {
    final a = _n.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a == null) return;
    const imp = {'sl_urgent': Importance.max, 'sl_approvals': Importance.high, 'sl_tasks': Importance.high, 'sl_reminders': Importance.defaultImportance, 'sl_general': Importance.defaultImportance, 'sl_announce': Importance.low};
    for (final c in kNoteChannels) {
      await a.createNotificationChannel(AndroidNotificationChannel(c.$1, c.$2, description: c.$3, importance: imp[c.$1] ?? Importance.defaultImportance, playSound: c.$1 != 'sl_announce', enableVibration: c.$1 != 'sl_announce', showBadge: true));
    }
  }

  /// (24-12-2026) an iPhone has no tags: a notification is known by its number – this one, made from its id the SAME way as the Portal
  /// makes the number Apple shows it by (rcl-portal lib/notify.js noteNum) – so it replaces itself and can be taken away, never two.
  static int noteNum(String nid) {
    var h = 0x811c9dc5;
    for (final c in utf8.encode(nid)) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h & 0x7fffffff;
  }

  static const _pri = {'urgent': 'sl_urgent', 'approval': 'sl_approvals', 'task': 'sl_tasks', 'reminder': 'sl_reminders', 'general': 'sl_general', 'announce': 'sl_announce'};

  /// (3.196.0) a notification of the one engine shown by the app (it is open): its tag is its id and its number 0 – the same as the
  /// one Android shows by itself from Firebase – so shown again it REPLACES itself; never two.
  static Future<void> noteShow({required String nid, required String title, required String body, String priority = 'general', String module = '', String payload = ''}) async {
    try {
      await init();
      final ch = _pri[priority] ?? 'sl_general', name = kNoteChannels.firstWhere((c) => c.$1 == ch).$2;
      await _n.show(onIphone() ? noteNum(nid) : 0, title, body,
          NotificationDetails(
              android: AndroidNotificationDetails(ch, name,
                  tag: 'n$nid', importance: priority == 'urgent' ? Importance.max : (priority == 'approval' || priority == 'task') ? Importance.high : Importance.defaultImportance,
                  priority: priority == 'urgent' ? Priority.max : (priority == 'approval' || priority == 'task') ? Priority.high : Priority.defaultPriority,
                  visibility: NotificationVisibility.private, groupKey: module.isEmpty ? null : 'sl.$module', styleInformation: BigTextStyleInformation(body), category: AndroidNotificationCategory.reminder),
              iOS: const DarwinNotificationDetails()),
          payload: payload);
    } catch (_) {/* see init */}
  }

  /// (3.196.0) its work is over / read on another device: the shown one goes from the shade (its history stays in the list)
  static Future<void> noteCancel(String nid) async {
    try {
      await init();
      await (onIphone() ? _n.cancel(noteNum(nid)) : _n.cancel(0, tag: 'n$nid'));
    } catch (_) {/* see init */}
  }

  static Future<void> show(int id, String title, String body) async {
    try {
      await init();
      await _n.show(id, title, body,
          const NotificationDetails(android: AndroidNotificationDetails('rcl_approvals', 'Approvals', channelDescription: 'Entries waiting for your approval, and entries sent back to you', importance: Importance.high, priority: Priority.high), iOS: DarwinNotificationDetails(), windows: WindowsNotificationDetails()));
    } catch (_) {/* see init */}
  }

  /* (3.42.0) the notifications that come through Firebase (push.dart): a call rings with the phone's ringtone until it is answered,
   * declined or it stops (60 s) – Answer opens the app, Decline is said to the caller; a missed call; approvals (the channel above –
   * told once: a notification with the same number is replaced, not shown again); a new version of the app. */
  static AndroidNotificationDetails _android(PushNote n) => switch (n.channel) {
        'rcl_calls' => AndroidNotificationDetails('rcl_calls', tr('Calls'), channelDescription: 'A call to you – also when the app is closed',
            importance: Importance.max, priority: Priority.max, category: AndroidNotificationCategory.call, fullScreenIntent: true, ongoing: true, autoCancel: false,
            timeoutAfter: 60000, sound: const UriAndroidNotificationSound('content://settings/system/ringtone'), audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
            additionalFlags: Int32List.fromList(<int>[4]), // FLAG_INSISTENT: the ringtone goes on until it is answered / stops
            actions: <AndroidNotificationAction>[
              AndroidNotificationAction('answer', tr('Answer'), showsUserInterface: true, cancelNotification: true),
              AndroidNotificationAction('decline', tr('Decline'), cancelNotification: true),
            ]),
        'rcl_calls_missed' => AndroidNotificationDetails('rcl_calls_missed', tr('Missed calls'), channelDescription: 'A call you did not answer', importance: Importance.high, priority: Priority.high),
        'rcl_updates' => AndroidNotificationDetails('rcl_updates', tr('App updates'), channelDescription: 'A new version of Sketchline is ready', importance: Importance.high, priority: Priority.high),
        _ => AndroidNotificationDetails('rcl_approvals', 'Approvals', channelDescription: 'Entries waiting for your approval, and entries sent back to you', importance: Importance.high, priority: Priority.high,
            onlyAlertOnce: true, styleInformation: BigTextStyleInformation(n.body)),
      };

  static Future<void> note(PushNote n) async {
    try {
      await init();
      if (n.cancel >= 0) await _n.cancel(n.cancel);
      if (n.id < 0) return;
      await _n.show(n.id, n.title, n.body, NotificationDetails(android: _android(n), iOS: const DarwinNotificationDetails()), payload: n.payload);
    } catch (_) {/* see init */}
  }

  /// (3.42.0) the notification the app was opened with (pressed while the app was closed)
  static Future<NotificationResponse?> launchedWith() async {
    try {
      await init();
      final d = await _n.getNotificationAppLaunchDetails();
      return d != null && d.didNotificationLaunchApp ? d.notificationResponse : null;
    } catch (_) {
      return null;
    }
  }
}

const kAlertsSeen = 'alerts_seen', kMechUrl = 'mech_url', kLiveAt = 'live_at'; // live_at: (update-155) the app was open and asking

/// Tells what is new from the Approvals answer [d] (kept on the phone in [keep]).
Future<void> tellAlerts(Map d, Keep keep) async {
  Map<String, int> seen = {};
  try {
    final j = jsonDecode(await keep.read(kAlertsSeen) ?? '{}');
    if (j is Map) seen = j.map((k, v) => MapEntry('$k', v is num ? v.toInt() : 0));
  } catch (_) {}
  final list = alertsFrom(d, seen, DateTime.now().millisecondsSinceEpoch);
  await keep.write(kAlertsSeen, jsonEncode(seen));
  // (3.196.0) the one engine of the Portal sends Mechanical's approvals to this phone (Notes.register: push) – the check only keeps count
  if (await keep.read('note_central') == '1') return;
  for (final a in list.take(5)) {
    await Alerts.show(a.$1, a.$2, a.$3);
  }
}

/// With the app closed (an Android alarm): the sign-in kept on the phone asks Mechanical's Approvals list once.
Future<void> backgroundAlerts(Api api) async {
  await api.load();
  api.mechUrl = await api.keep.read(kMechUrl) ?? '';
  if (api.mechUrl.isEmpty || (api.token ?? '').isEmpty) return;
  // (update-155) the app is open and asking by itself (its live sync – it tells what is new): the alarm does not ask as well
  final at = int.tryParse(await api.keep.read(kLiveAt) ?? '') ?? 0;
  if (DateTime.now().millisecondsSinceEpoch - at < 150000) return;
  final d = await api.call('getChangeRequests', [<String, dynamic>{}]);
  if (d is Map) await tellAlerts(d, api.keep);
}
