/* (3.42.0) Firebase on the phone – the parts that need its plugins (core/push.dart says what is shown, and is tested without them).
 *   start     the app starts: Firebase with the settings the build put in (none: no notifications of Firebase – the app as before),
 *             every phone listens for a new version (the topic), the address of the phone is read
 *   listen    the app is open: a message is shown (or, for the open site's ring, the app's own ring screen asks now)
 *   tapped    a notification pressed – what it opens waits in ScanLink (the same way as a QR code: sign-in, fingerprint, site)
 *   show      also with the app closed (main.dart pushInBackground): shown in the app's language; approvals marked for the 15-minute
 *             check (alerts.dart) so the same thing is not told again */
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'alerts.dart';
import 'api.dart';
import 'iphone.dart';
import 'notes.dart';
import 'push.dart';
import 'scan_link.dart';
import 'session.dart';
import 'update.dart' show appBuild;

/// (24-12-2026) THE IPHONE'S FIREBASE – put in at the build from the GitHub secret GOOGLE_SERVICE_INFO_PLIST (appstore.yml); without it the
/// iPhone app has no push (its lists, counts and the live channel work) – nothing of it in this public repository.
const _iosAppId = String.fromEnvironment('FB_IOS_APP_ID'),
    _iosKey = String.fromEnvironment('FB_IOS_API_KEY'),
    _iosSender = String.fromEnvironment('FB_IOS_SENDER'),
    _iosProject = String.fromEnvironment('FB_IOS_PROJECT');
const kIosPush = _iosAppId != '' && _iosKey != '' && _iosSender != '' && _iosProject != '';

class Fcm {
  static bool on = false;
  static final phone = PushPhone(token);

  static Future<String?> token() async {
    if (!on) return null;
    try {
      // an iPhone: Apple's own address of the phone comes first (a moment after he allowed notifications) – Firebase needs it
      if (onIphone()) {
        for (var i = 0; i < 10 && await FirebaseMessaging.instance.getAPNSToken() == null; i++) {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        if (await FirebaseMessaging.instance.getAPNSToken() == null) return null; // (not allowed yet: onTokenRefresh brings it later)
      }
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  /// The app starts (Android; an iPhone whose build has its Firebase settings): true = Firebase is there. [background]: main.dart's pushInBackground (the app closed).
  static Future<bool> start(Future<void> Function(RemoteMessage m) background) async {
    final ios = onIphone();
    if (!Platform.isAndroid && !(ios && kIosPush)) return false;
    try {
      await Firebase.initializeApp(
          options: ios ? const FirebaseOptions(apiKey: _iosKey, appId: _iosAppId, messagingSenderId: _iosSender, projectId: _iosProject, iosBundleId: 'si.sketchline.lion') : null);
      FirebaseMessaging.onBackgroundMessage(background);
      on = true;
    } catch (e) {
      debugPrint('Firebase: $e'); // (a build without its settings: as before)
      return false;
    }
    if (ios) return true; // (the topic tells of a new version of the app given by its file – not an iPhone's)
    unawaited(FirebaseMessaging.instance.subscribeToTopic(kPushTopic).catchError((Object _) {}));
    return true;
  }

  /// The session's two moments (session.dart onReady / onSignOut) and the messages while the app is open.
  static void listen(Session s) {
    Notes.i.token = token; // (3.196.0) the one engine: this phone's Firebase address goes to the Portal with the phone
    // (24-12-2026) an iPhone gets everything from the ONE engine (the Portal): Mechanical's own messages are made for Android phones only –
    // the iPhone's address is never given to it, and it listens to no topic
    final ip = onIphone();
    Notes.onCentral = () {
      if (!ip && s.stage == Stage.ready) unawaited(phone.give(s.api, s.email)); // Mechanical: skip its own only while the Portal sends
    };
    Session.onReady = (x) async {
      if (ip) return;
      unawaited(channel(x.tester)); // (02-11-2026) the beta versions told only to a tester's phone
      await phone.give(x.api, x.email);
    };
    Session.onSignOut = (x) async {
      if (!ip) await phone.takeOff(x.api);
      await Notes.i.signOut(); // (3.196.0) nothing more of his to this phone (while the sign-in still works)
    };
    if (!ip && s.stage == Stage.ready) unawaited(phone.give(s.api, s.email)); // (the site opened before Firebase was there)
    FirebaseMessaging.onMessage.listen((m) => '${m.data['t'] ?? ''}' == 'n' || '${m.data['t'] ?? ''}' == 'n-off' ? note(s, m) : foreground(s, m.data));
    FirebaseMessaging.instance.onTokenRefresh.listen((_) {
      if (!ip && s.stage == Stage.ready) unawaited(phone.give(s.api, s.email));
      if (s.email.isNotEmpty) unawaited(Notes.i.register(s.api, s.email, force: true)); // (3.196.0) the new address to the Portal
    });
    // (3.196.0) a notification of the one engine pressed in Android's shade (Android showed it – the app was in the background or closed)
    FirebaseMessaging.onMessageOpenedApp.listen((m) => tapped(s, PushTap.ofData(m.data)));
    FirebaseMessaging.instance.getInitialMessage().then((m) {
      if (m != null) tapped(s, PushTap.ofData(m.data));
    }).catchError((Object _) {});
  }

  /// (3.196.0) a notification of the one engine while the app is open: shown by the app itself (its tag = its id – once), the counts
  /// and the open lists read again, "arrived" told to the Portal. 'n-off': its work is over – taken from the shade.
  static Future<void> note(Session s, RemoteMessage m) async {
    final d = m.data, nid = '${d['nid'] ?? ''}';
    if ('${d['t']}' == 'n-off') {
      await Alerts.noteCancel(nid);
      Notes.i.changed.value++;
      unawaited(Notes.i.refresh());
      return;
    }
    if (Notes.i.firstTime(nid)) {
      await Alerts.noteShow(nid: nid, title: m.notification?.title ?? '', body: m.notification?.body ?? '', priority: '${d['pr'] ?? 'general'}', module: '${d['m'] ?? ''}', payload: PushTap.payloadOf(d));
    }
    Notes.i.changed.value++;
    Notes.i.arrived.value = nid; // (3.197.0) the set-up's test: it reached this phone
    unawaited(Notes.i.refresh());
    unawaited(Notes.i.ack([nid]));
    if ('${d['m'] ?? ''}' == 'mechanical' && s.stage == Stage.ready) unawaited(s.liveTick()); // (Approvals' lists – fresh)
  }

  /// (02-11-2026) a tester's phone listens to the beta versions too; not a tester (any more): taken off
  static Future<void> channel(bool tester) async {
    try {
      final m = FirebaseMessaging.instance;
      await (tester ? m.subscribeToTopic(kPushTopicBeta) : m.unsubscribeFromTopic(kPushTopicBeta));
    } catch (_) {/* (no Firebase: as before) */}
  }

  static Future<void> foreground(Session s, Map<String, dynamic> d) async {
    final t = '${d['t'] ?? ''}', site = '${d['site'] ?? ''}';
    final here = s.stage == Stage.ready && (site.isEmpty || s.site?.code == site || pushAnySite(d)); // (3.92.0) a call of any site comes here
    // (3.216.0) LION MEET with the app open: the live channel has brought it – asked again only in case it was down
    if (t == 'meet' && s.meet != null && '${d['a'] ?? ''}' == 'ring') {
      unawaited(s.meet!.recover());
      return;
    }
    if ((t == 'ring' || t == 'missed') && here) {
      unawaited(s.liveTick()); // the app's own ring screen / its "missed" – asked now, not at the next beat
      return;
    }
    if (t == 'att') return; // (3.256.0) HR's test of the attendance reminder: the phone's own side shows it (RemindKit.kt)
    if (t == 'upd') {
      pushUpdateTick.value++; // Home asks for the update now (its own Update)
      return;
    }
    if (t == 'cr' && here) unawaited(s.liveTick()); // (the lists of Approvals – fresh)
    if (t == 'vl' && here) unawaited(s.liveTick()); // (3.132.0) a vehicle handed to him: Home reads again
    await show(d, s.api.keep);
  }

  /// Shown – the same with the app closed (main.dart).
  static Future<void> show(Map<String, dynamic> d, Keep keep) async {
    int b = 0;
    try {
      b = await appBuild();
    } catch (_) {}
    final n = pushNoteOf(d, myBuild: b);
    if (n == null) return;
    if (n.seen.isNotEmpty) {
      try {
        final j = jsonDecode(await keep.read(kAlertsSeen) ?? '{}');
        final seen = j is Map ? j.map((k, v) => MapEntry('$k', v)) : <String, dynamic>{};
        seen[n.seen] = DateTime.now().millisecondsSinceEpoch;
        await keep.write(kAlertsSeen, jsonEncode(seen));
      } catch (_) {}
    }
    await Alerts.note(n);
  }

  /// A notification pressed (or its Answer / Decline) while the app runs, or the one it was opened with.
  static void tapped(Session s, PushTap? t) {
    if (t == null) return;
    // (3.216.0) LION MEET: Decline – said to the Portal; pressed / Answer – the app is open: the call that rings is picked up (its screen opens)
    if (t.ev == 'meet' || t.ev == 'meetinvite') {
      final m = s.meet;
      if (t.decline && t.call.isNotEmpty) {
        unawaited(s.api.meet('act', {'call': t.call, 'step': 'decline', 'device': m?.dev ?? 'a-open'}).catchError((Object _) => <String, dynamic>{}));
      } else {
        unawaited(m?.recover());
      }
      return;
    }
    if (t.t == 'upd') {
      pushUpdateTick.value++;
      return;
    }
    if (t.decline) {
      if (t.call.isNotEmpty && t.from.isNotEmpty) unawaited(decline(s.api, t));
      return;
    }
    ScanLink.i.open(t);
  }

  /// Decline of a ring – said to the one who calls (at the site the phone is signed in at; another site's: the ring only stops).
  static Future<void> decline(Api api, PushTap t) async {
    try {
      if ((t.site.isNotEmpty && (api.site ?? '') != t.site) || (api.token ?? '').isEmpty || api.mechUrl.isEmpty) return;
      await api.call('rtcSend', [
        {'t': 'decline', 'to': [t.from], 'call': t.call, 'd': {'todev': '', 'reply': 0, 'ep': '', 'dev': 'push'}}
      ]);
    } catch (_) {/* the caller sees it as not answered */}
  }
}
