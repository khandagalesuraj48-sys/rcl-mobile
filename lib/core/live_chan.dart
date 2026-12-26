/* (3.222.0) LION LIVE IN THE APP – his words (15-12-2026): "HO APP AMDEH PN SAME MHANJE APP WARUN JR KONI UPDET KEL TR LAGECH WEB WAR ANI WEB WARUN
 * KEL KI LAGECH APP MADEH REFRESH KRAYCHI WELCH ALI NAHI PAHIJE"; and before it: "NANTR MODUAL MOTHE HOT GELE TRI HE AUTO HOYLA HAW PRATEK WELI CODE
 * TYPE NAHI KRAYCH".
 *   – THE PORTAL'S CHANNEL (the web's public/lion-live.js): a save of any module at one of his sites – on the web, on another phone – is heard here at
 *     once: the Portal gives the topics of HIS sites (api/notify action "live"); one WebSocket (Supabase Realtime, Phoenix) while the app is in front.
 *     Only the module, the site and the time come – never a name, a number or an entry.
 *   – THE SCREEN ON TOP READS AGAIN BY ITSELF – every screen, also a NEW one: the lists it shows are read again as his own pull-to-refresh does
 *     (its RefreshIndicator's onRefresh – the screen's own reading; what is shown stays until the new answer comes). Only when that screen asked
 *     the module that saved (each request of our servers is counted for the screen on top – core/net.dart NetClient), at most once in 4 s.
 *     He types in a box: when he has left it. A window / a sheet over it, or a screen with no list: when the screen on top changes.
 *   – Mechanical: its heartbeat asks at once too (Home, Entries … – Session.liveTick).
 *   – Its own save: every request carries this app's word (X-Live-From); the Portal's word of it comes back with it (f) and is left alone.
 *   – The app's own background questions (the heartbeat, the location of HR) are not counted for a screen ([quietly]).
 * Nothing is saved, nothing is asked of the person; with no channel (an older Portal, no network) the screens are as before. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The name of a module on the channel, by the server a request went to (core/api.dart serverOf).
const kLiveMod = {'mech': 'mechanical', 'hr': 'hr', 'store': 'store', 'eng': 'engineering', 'pur': 'purchase', 'portal': 'portal'};

String _word() {
  final r = Random.secure();
  const a = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(14, (_) => a[r.nextInt(a.length)]).join();
}

class LiveChan {
  LiveChan._();
  static final i = LiveChan._();

  /// this app's word – sent with every request of our servers (X-Live-From): its own save comes back with it and is left alone
  static final String id = _word();

  /// the app's own questions in the background (the heartbeat, HR's location): not counted for the screen on top
  static Future<T> quietly<T>(Future<T> Function() fn) => runZoned(fn, zoneValues: {#liveQuiet: true});

  /// at most once in this time a screen reads again
  static const pace = Duration(seconds: 4);

  /* ---------------- the screen on top and what it asked ---------------- */
  final _used = Expando<Set<String>>('liveUsed');
  Route<dynamic>? _top;
  Route<dynamic>? get top => _top;

  /// a request of our server [serverKey] ('mech', 'hr', 'store', 'eng', 'pur', 'portal') – counted for the screen on top
  void saw(String serverKey) {
    if (Zone.current[#liveQuiet] == true) return;
    final r = _top, m = kLiveMod[serverKey];
    if (r == null || m == null) return;
    (_used[r] ??= <String>{}).add(m);
  }

  /// the modules the screen [r] asked
  Set<String> usedBy(Route<dynamic>? r) => r == null ? const {} : (_used[r] ?? const {});

  void topIs(Route<dynamic>? r) {
    _top = r;
    if (_wait.isNotEmpty) _soon(); // what came while a window was over it / a form was on top
  }

  /* ---------------- what was heard ---------------- */
  /// the site of the app now (its code); empty = every site of his
  String Function()? siteOf;

  /// Mechanical saved: its heartbeat asks at once (Session.liveTick)
  void Function()? onMech;

  /// the navigator (main.dart appNav)
  GlobalKey<NavigatorState>? nav;

  final _wait = <String>{};
  DateTime _waitSince = DateTime.now();
  Timer? _t;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  /// (3.256.0) true while the screens' own readings are being called because of a word heard – HR Home then does not read everything at each word of the site
  bool telling = false;

  /// how many times a screen was read again (the tests)
  int reads = 0;

  /// One word of the channel: {m, s, at, f}.
  void hear(Map p) {
    final m = '${p['m'] ?? ''}', s = '${p['s'] ?? ''}'.toUpperCase(), f = '${p['f'] ?? ''}';
    if (m.isEmpty || (f.isNotEmpty && f == id)) return; // its own save: it has its answer
    final here = (siteOf?.call() ?? '').toUpperCase();
    if (here.isNotEmpty && s.isNotEmpty && s != '*' && s != here) return; // another site of his
    if (m == 'mechanical' || m == '*') onMech?.call();
    if (_wait.isEmpty) _waitSince = DateTime.now();
    _wait.add(m);
    _soon();
  }

  void _soon() {
    _t?.cancel();
    final gone = DateTime.now().difference(_last);
    final wait = gone >= pace ? const Duration(milliseconds: 300) : pace - gone;
    _t = Timer(wait < const Duration(milliseconds: 300) ? const Duration(milliseconds: 300) : wait, _run);
  }

  /// a box being typed in (the keyboard is his)
  static bool typing() {
    final c = FocusManager.instance.primaryFocus?.context;
    if (c == null) return false;
    try {
      return c.widget is EditableText || c.findAncestorWidgetOfExactType<EditableText>() != null;
    } catch (_) {
      return false;
    }
  }

  void _run() {
    final r = _top;
    if (r == null || _wait.isEmpty) return;
    if (DateTime.now().difference(_waitSince) > const Duration(minutes: 10)) {
      _wait.clear(); // long gone: the screen opened again reads by itself
      return;
    }
    if (r is PopupRoute) return; // a window / a sheet over the screen: when it is closed ([topIs])
    final fns = refreshersOf(r);
    if (fns.isEmpty) return; // a form, a screen with no list: kept until the screen on top changes ([topIs])
    final used = usedBy(r);
    if (!_wait.contains('*') && !_wait.any(used.contains)) {
      _wait.clear(); // nothing of the screen he looks at
      return;
    }
    if (typing()) {
      _t?.cancel();
      _t = Timer(const Duration(seconds: 2), _run); // when he has left the box
      return;
    }
    _wait.clear();
    _last = DateTime.now();
    reads++;
    telling = true;
    for (final f in fns) {
      unawaited(Future.sync(f).catchError((Object _) {})); // the screen's own reading shows its own error, as a pull would
    }
    telling = false;
  }

  /// The readings of the lists shown on the screen [r]: its RefreshIndicators that are on the screen (not a tab kept under another).
  @visibleForTesting
  static List<RefreshCallback> refreshersOf(Route<dynamic> r) {
    final ctx = r is ModalRoute ? r.subtreeContext : null;
    if (ctx == null || ctx is! Element) return const [];
    final out = <RefreshCallback>[];
    final hidden = Set<Widget>.identity(); // the children an IndexedStack keeps but does not show (a tab kept under another)
    void walk(Element e) {
      final w = e.widget;
      if (hidden.contains(w)) return;
      if (w is Offstage && w.offstage) return;
      if (w is TickerMode && !w.enabled) return;
      if (w is Visibility && !w.visible) return;
      if (w is IndexedStack) {
        for (var k = 0; k < w.children.length; k++) {
          if (k != w.index) hidden.add(w.children[k]);
        }
      }
      if (w is RefreshIndicator) out.add(w.onRefresh);
      e.visitChildElements(walk);
    }

    walk(ctx);
    return out;
  }

  /* ---------------- the channel (Supabase Realtime – Phoenix on a WebSocket) ---------------- */
  Future<Map<String, dynamic>> Function()? _ask;
  WebSocket? _ws;
  Timer? _beat, _again;
  int _ref = 0, _tries = 0;
  bool _wanted = false, _opening = false, _everOn = false;
  DateTime? _pausedAt;

  /// connected now
  bool get on => _ws != null;

  /// Start (signed in, the app in front): [ask] = the Portal's api/notify {action: live}.
  void start(Future<Map<String, dynamic>> Function() ask) {
    _ask = ask;
    _wanted = true;
    final away = _pausedAt;
    _pausedAt = null;
    if (away != null && DateTime.now().difference(away) > const Duration(seconds: 30)) hear(const {'m': '*', 's': '*'}); // what came while it was in the background
    unawaited(_open());
  }

  Future<void> _open() async {
    if (!_wanted || _ws != null || _opening || kIsWeb) return;
    final ask = _ask;
    if (ask == null) return;
    _opening = true;
    try {
      final j = await quietly(ask);
      final li = j['live'];
      if (li is! Map) return; // an older Portal / the channel not set: asked again at the next opening (nothing waits on the phone)
      final url = '${li['url'] ?? ''}'.replaceFirst(RegExp(r'^http'), 'ws'), key = '${li['key'] ?? ''}';
      final topics = ((li['topics'] as List?) ?? const []).whereType<Map>().map((t) => '${t['topic'] ?? ''}').where((t) => t.isNotEmpty).toList();
      if (!url.startsWith('ws') || key.isEmpty || topics.isEmpty) return;
      final ws = await WebSocket.connect('$url/realtime/v1/websocket?apikey=${Uri.encodeComponent(key)}&vsn=1.0.0').timeout(const Duration(seconds: 10));
      if (!_wanted) {
        await ws.close();
        return;
      }
      _ws = ws;
      _tries = 0;
      _everOn = true;
      void send(String t, String ev, Map p) {
        try {
          ws.add(jsonEncode({'topic': t, 'event': ev, 'payload': p, 'ref': '${++_ref}'}));
        } catch (_) {/* closed */}
      }

      for (final t in topics) {
        send('realtime:$t', 'phx_join', {
          'config': {'broadcast': {'self': false}, 'presence': {'key': ''}, 'private': false}
        });
      }
      _beat?.cancel();
      _beat = Timer.periodic(const Duration(seconds: 25), (_) => send('phoenix', 'heartbeat', {}));
      ws.listen((d) {
        try {
          final m = jsonDecode('$d');
          if (m is Map && m['event'] == 'broadcast' && m['payload'] is Map && (m['payload'] as Map)['event'] == 'live' && (m['payload'] as Map)['payload'] is Map) {
            hear((m['payload'] as Map)['payload'] as Map);
          }
        } catch (_) {/* not a word of ours */}
      }, onDone: _lost, onError: (Object _) => _lost(), cancelOnError: true);
    } catch (_) {
      _lost();
    } finally {
      _opening = false;
    }
  }

  void _later(Duration d) {
    _again?.cancel();
    if (_wanted) _again = Timer(d, () => unawaited(_open()));
  }

  void _lost() {
    _beat?.cancel();
    _ws = null;
    if (!_wanted || !_everOn) return; // never connected (no network at the opening): the next opening tries again
    _later(Duration(seconds: min(60, 5 * (1 << min(_tries++, 3))))); // 5, 10, 20, 40 … 60 s
  }

  /// Stop (signed out, the app in the background): nothing open.
  void stop() {
    if (_wanted) _pausedAt = DateTime.now();
    _wanted = false;
    _beat?.cancel();
    _again?.cancel();
    final w = _ws;
    _ws = null;
    try {
      w?.close();
    } catch (_) {}
  }

  /// (the tests) the 4 seconds as if they had gone
  @visibleForTesting
  void paceFree() => _last = DateTime.fromMillisecondsSinceEpoch(0);

  @visibleForTesting
  void reset() {
    stop();
    _t?.cancel();
    _wait.clear();
    _top = null;
    _last = DateTime.fromMillisecondsSinceEpoch(0);
    reads = 0;
    _pausedAt = null;
    siteOf = null;
    onMech = null;
  }
}

/// Which screen is on top – the ONE observer (MaterialApp.navigatorObservers, main.dart).
final liveNav = LiveNav();

class LiveNav extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => LiveChan.i.topIs(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => LiveChan.i.topIs(previousRoute);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (LiveChan.i.top == route) LiveChan.i.topIs(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (LiveChan.i.top == oldRoute) LiveChan.i.topIs(newRoute);
  }
}
