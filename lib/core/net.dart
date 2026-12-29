/* (3.171.0 patch 4 – SNI, his approval of 25-11-2026: "he sagle tu dilel screen pn ok aahet asch banaw … wifi ki mobile data as nko
 * olkhayla fkt mobile data") THE NETWORK, AS MEASURED – one monitor for the whole app (the SNI audit's finding 1).
 *   – Fed ONLY by the app's own requests (Api's client, [NetClient]): how long each answer took and how it ended. Nothing is guessed,
 *     nothing random; no test traffic while the app is used. Before the first answer: "Checking".
 *   – Each server apart (the Portal, Mechanical, HR, Store, Engineering, Purchase); the indicator shows the worst one used in the last
 *     2 minutes, the sheet each one.
 *   – Internet or our server: only when a request found no connection or got no answer, ONE request to Android's own check address
 *     (connectivitycheck.gstatic.com/generate_204 – nothing of the person is sent): it answers → SERVER DOWN; it fails too → OFFLINE.
 *   – Idle in front (nothing measured for 30 s): one small request to the Portal ([probe] – its public keys); in the background: nothing.
 *   – The rules (the doc's "The rules", the numbers to be tuned after measuring phones at the sites): the last 10 answers of the last
 *     2 minutes – middle time under 800 ms = GOOD; 800 ms or more, or one answer over 5 s = WEAK; 2 failures or more = UNSTABLE; the
 *     last request found no connection and the check is on its way = RECONNECTING. A change shows after it held 3 s (no flicker);
 *     RECONNECTING, SERVER DOWN and OFFLINE show at once.
 * No Wi-Fi / mobile data reading (his word: everybody is on mobile data) – no new plugin: the whole of it reaches the phones as a
 * Shorebird patch.
 * (3.174.1, his audit brief of 28-11-2026: "Do not falsely blame the internet when backend performance is the actual problem … clear
 * distinction between Internet Offline / Internet Weak / Backend Slow / Backend Unavailable / Good") what the audit found and changed:
 *   – SLOW IS NOT WEAK. An answer's time is the server's work + the network; the old rule called a slow answer "Weak" – the network was
 *     blamed for a server's 3.8 s. Now a server whose middle time is 800 ms or more (or one answer over 5 s) is [NetState.slow] ("Server
 *     slow") while the phone's own internet check is quick, and [NetState.weak] ("Internet weak") only when that check itself took
 *     [weakLinkMs] or more, or did not answer. The check for it: ONE request to Android's address, at most once in 2 minutes, only
 *     while a server is slow – nothing while everything is quick.
 *   – THE INTERNET ROW NEVER CONTRADICTS THE SERVERS: an answer of one of our servers after the last check is the proof that the
 *     internet works ([internetWorks]) – "no answer" beside servers that all answer (a check that failed once and was never asked
 *     again) is gone. The check itself asks a second address before it says "no answer".
 *   – LIGHTER: the idle request to the Portal every 30 s becomes 30 s → 60 s → 2 minutes while nothing is used and all is good (any
 *     real request starts it at 30 s again); "Check now" and the rhythm share one request on its way (no second one beside it).
 * (3.174.2, 27-11-2026, his words: "slow network issue sarkhe dakhwat aahe wifi la connect aahe … kharach network problem asel tr as error
 * dakhaw vinakaran nko realtime haw") THE "SLOW NETWORK" LINE ONLY FOR A SLOW NETWORK: a request on its way for 5 s asks Android's
 * check address AT THAT MOMENT ([watch]'s timer → [checkInternet]); the line shows only when that check is slow (1.5 s or more) or
 * fails ([netSlow]) – the phone's internet is really slow. The check fast = our server is late, not the network: no line (the page's
 * own waiting shows). The check's result counts for 15 s; it is asked at most once in 10 s.
 * (06-12-2026, his decisions after the network analysis – the Portal's step 25, core/net_cfg.dart) WITH THE NEW BEHAVIOUR ON
 * ([NetCfg.on]): nobody but the Super Admins and the people named sees the chip, its sheet or a technical line; a person is told only
 * when the internet is really gone and it held [NetCfg.offlineHoldS] ([quietOffline]) – checked again every [NetCfg.offlineCheckS] s
 * until it is back. What happened in the background is not counted for what is shown in front. No small request to the Portal for
 * anybody but who sees the diagnostics ([NetCfg.probeS]). "Slow" is the Portal's threshold per server ([slowFor]). Every failure, slow
 * answer and recovery is written down with its KIND ([NetErr] – no address, refused, unreachable, the connection timed out, TLS,
 * closed, reset, no answer in time, a server error) in [log] – no person, no address, no data – for the diagnostics. With it off:
 * everything exactly as before. */
import 'dart:async';
import 'dart:io' show HandshakeException, SocketException, TlsException;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'caps.dart';
import 'lang.dart';
import 'live_chan.dart';
import 'net_cfg.dart';
import 'site_show.dart';      // (3.189.0) the site's short name (VTR) in the server's name, not its code (S1)

enum NetEnd { ok, serverError, timeout, noConnection }

/// (06-12-2026) What kind of failure – the diagnostics, and whether the request can have reached the server at all.
enum NetErr { none, dns, refused, unreachable, connectTimeout, tls, closed, reset, timeout, server, other }

/// The request never left the phone: no server has it – it may be sent again whatever it is.
bool neverSent(NetErr e) => e == NetErr.dns || e == NetErr.refused || e == NetErr.unreachable || e == NetErr.connectTimeout || e == NetErr.tls;

/// The kind of [e] – a thrown error of a request (never its words to a person).
NetErr netErrOf(Object e) {
  if (e is TimeoutException) return NetErr.timeout;
  if (e is HandshakeException || e is TlsException) return NetErr.tls;
  final s = e.toString().toLowerCase();
  if (s.contains('failed host lookup') || s.contains('no address associated') || s.contains('nodename nor servname')) return NetErr.dns;
  if (s.contains('connection refused')) return NetErr.refused;
  if (s.contains('network is unreachable') || s.contains('no route to host') || s.contains('connection failed')) return NetErr.unreachable;
  if (s.contains('http connection timed out') || (e is SocketException && s.contains('timed out'))) return NetErr.connectTimeout;
  if (s.contains('handshake') || s.contains('certificate')) return NetErr.tls;
  if (s.contains('connection reset') || s.contains('broken pipe')) return NetErr.reset;
  if (s.contains('connection closed') || s.contains('connection terminated') || s.contains('closed before')) return NetErr.closed;
  return NetErr.other;
}

String netErrName(NetErr e) => switch (e) {
      NetErr.none => 'ok',
      NetErr.dns => 'no address (DNS)',
      NetErr.refused => 'refused',
      NetErr.unreachable => 'network unreachable',
      NetErr.connectTimeout => 'connection timed out',
      NetErr.tls => 'TLS / certificate',
      NetErr.closed => 'connection closed',
      NetErr.reset => 'connection reset',
      NetErr.timeout => 'no answer in time',
      NetErr.server => 'server error',
      NetErr.other => 'other',
    };

/// (06-12-2026) One line of the diagnostics: when, which server and which of its doors (the path's last part – no address, no data),
/// how long, what happened, in front or in the background, and – for a recovery – after how many failures.
class NetEvent {
  NetEvent(this.at, this.server, this.door, this.ms, this.what, this.err, this.front, {this.after = 0});
  final DateTime at;
  final String server, door, what; // what: 'fail' · 'slow' · 'back' (answered again after failures) · 'retry' · 'fresh' · 'offline' · 'online'
  final int ms, after;
  final NetErr err;
  final bool front;
  String get line => '${at.toIso8601String().substring(11, 19)} ${front ? 'F' : 'B'} $server${door.isEmpty ? '' : '/$door'} $what'
      '${err == NetErr.none ? '' : ' · ${netErrName(err)}'}${ms > 0 ? ' · ${msText(ms)}' : ''}${after > 0 ? ' · after $after' : ''}';
}

/// From the best to the worst (the indicator shows the worst server); [checking] = nothing measured yet.
/// [slow] = our SERVER answers slowly while the internet is quick (the server's work); [weak] = the INTERNET itself is slow.
enum NetState { checking, good, slow, weak, unstable, reconnecting, serverDown, offline }

int _bad(NetState s) => const {NetState.checking: -1, NetState.good: 0, NetState.slow: 1, NetState.weak: 2, NetState.unstable: 3, NetState.reconnecting: 4, NetState.serverDown: 5, NetState.offline: 6}[s]!;

class NetMark {
  NetMark(this.at, this.ms, this.end, {this.probe = false});
  final DateTime at;
  final int ms;
  final NetEnd end;

  /// The monitor's own small request to the Portal (not the person's work).
  final bool probe;
  bool get ok => end == NetEnd.ok;
}

/// Words in the app's language (new words come with the patch – the language files are not changed by it).
String w3(String en, String mr, String hi) => Lang.i.code == 'mr' ? mr : Lang.i.code == 'hi' ? hi : Caps.of(en);

/// "240 ms", "1.8 s".
String msText(int ms) => ms < 1000 ? '$ms ms' : '${(ms / 1000).toStringAsFixed(1)} s';

class NetMonitor extends ChangeNotifier {
  NetMonitor();
  static NetMonitor i = NetMonitor();

  /// Off in the tests (and in the background alarm): nothing is recorded, nothing is asked. main.dart switches it on.
  bool on = false;
  DateTime Function() now = DateTime.now;

  /// Android's own check: its time in ms, or null = no internet. A test puts its own.
  Future<int?> Function() internetCheck = _gstatic;

  /// One small request to the Portal (set by the app: Api.probe).
  Future<void> Function()? probe;

  static const window = Duration(minutes: 2), keepLast = 10, hold = Duration(seconds: 3), idle = Duration(seconds: 30), slowAfter = Duration(seconds: 5);

  /// A server's middle time from which it is "slow"; the internet check's own time from which the INTERNET is "weak" (a new
  /// connection each time: the name, the handshake and one answer – numbers to be tuned after measuring phones at the sites).
  static const slowMidMs = 800, weakLinkMs = 1200;

  /// (3.174.2) Android's check this slow (ms) or failing = the phone's internet is really slow; its result counts for [checkFresh].
  static const slowNetMs = 1500, checkFresh = Duration(seconds: 15);

  final Map<String, List<NetMark>> _marks = {};

  /// (06-12-2026) the diagnostics: the last [NetCfg.logMax] events (memory only)
  final List<NetEvent> log = [];
  final Map<String, int> _failsIn = {}; // failures in a row per server (for "back after n")

  /// (06-12-2026) the app is in front (NetHost says so); with the new behaviour what happens in the background is only written down.
  bool foreground = true;

  /// (06-12-2026) new connections (Api.freshConnections – set by the app): after a long time in the background or a dead connection.
  void Function()? fresh;
  DateTime? _offSince; // the internet really gone since (for [quietOffline])

  void note(NetEvent e) {
    if (!on) return;
    log.add(e);
    final max = NetCfg.i.logMax;
    if (log.length > max) log.removeRange(0, log.length - max);
  }
  final Map<int, (String, DateTime)> _going = {};
  int _seq = 0;

  bool? internet;
  DateTime? internetAt;
  int? internetMs;
  Future<void>? _checkF;
  DateTime? _checkedAt;
  Future<void>? _probeF;
  bool _probeOn = false;
  int _idleN = 0; // idle requests to the Portal in a row with no real request between them

  NetState _shown = NetState.checking;
  Timer? _holdT;

  /// When the indicator last changed, and from what (the sheet: "Last change").
  DateTime? changedAt;
  NetState? changedFrom;

  NetState get state => _shown;

  /// The servers measured in the last 2 minutes.
  List<String> get servers => [for (final e in _marks.entries) if (recent(e.key).isNotEmpty) e.key];

  /// The last 10 answers of [server] in the last 2 minutes (oldest first).
  List<NetMark> recent(String server) {
    final t = now().subtract(window);
    final l = (_marks[server] ?? const <NetMark>[]).where((m) => m.at.isAfter(t)).toList();
    return l.length > keepLast ? l.sublist(l.length - keepLast) : l;
  }

  DateTime? get lastAt {
    DateTime? a;
    for (final l in _marks.values) {
      if (l.isNotEmpty && (a == null || l.last.at.isAfter(a))) a = l.last.at;
    }
    return a;
  }

  static int? _middle(List<int> xs) {
    if (xs.isEmpty) return null;
    final s = [...xs]..sort();
    return s.length.isOdd ? s[s.length ~/ 2] : ((s[s.length ~/ 2 - 1] + s[s.length ~/ 2]) / 2).round();
  }

  /// The middle time of [server]'s answers (null: none in the last 2 minutes).
  int? middleMs(String server) => _middle([for (final m in recent(server)) if (m.ok) m.ms]);

  /// The middle time of every answer of the last 2 minutes.
  int? get middleAll => _middle([for (final s in servers) for (final m in recent(s)) if (m.ok) m.ms]);

  /// The state of one server by the rules (above).
  NetState stateOf(String server) {
    final m = recent(server);
    if (m.isEmpty) return NetState.checking;
    final last = m.last;
    if (!last.ok) {
      if (last.end == NetEnd.timeout || last.end == NetEnd.noConnection) {
        final at = internetAt;
        final checked = at != null && (!at.isBefore(last.at) || now().difference(at) < const Duration(seconds: 15));
        if (!checked) return NetState.reconnecting;
        return internet == true ? NetState.serverDown : NetState.offline;
      }
      var trail = 0;
      for (final x in m.reversed) {
        if (x.ok) break;
        trail++;
      }
      if (trail >= 2) return NetState.serverDown;
    }
    if (m.where((x) => !x.ok).length >= 2) return NetState.unstable;
    final oks = [for (final x in m) if (x.ok) x.ms];
    if (oks.isEmpty) return NetState.unstable;
    // (3.174.1) slow answers: the server's work unless the phone's own internet check says the internet is slow
    if (_slowOks(oks, server)) return linkWeak ? NetState.weak : NetState.slow;
    return NetState.good;
  }

  static bool _slowOks(List<int> oks, [String server = '']) => oks.isNotEmpty && (_middle(oks)! >= slowFor(server) || oks.any((x) => x > 5000));

  /// (06-12-2026) from which middle time a server is "slow": as before (800 ms) with the new behaviour off; with it on the Portal's
  /// numbers – Mechanical's heavy pages have their own.
  static int slowFor(String server) => !NetCfg.i.on ? slowMidMs : (server == 'mech' ? NetCfg.i.slowMsMech : NetCfg.i.slowMs);

  /// The last answer of any of our servers (the proof that the internet works).
  DateTime? get lastOkAt {
    DateTime? a;
    for (final l in _marks.values) {
      for (final x in l.reversed) {
        if (x.ok) {
          if (a == null || x.at.isAfter(a)) a = x.at;
          break;
        }
      }
    }
    return a;
  }

  /// Does the internet work – by the newest proof: an answer of one of our servers after the last check = yes, whatever that check
  /// said; else the check's own result (null: never checked and nothing answered).
  bool? get internetWorks {
    final ok = lastOkAt, at = internetAt;
    if (ok != null && (at == null || ok.isAfter(at))) return true;
    return internet;
  }

  bool get _linkFresh => internetAt != null && now().difference(internetAt!) <= window;

  /// The internet itself measured slow in the last 2 minutes (its check took [weakLinkMs] or more, or did not answer).
  bool get linkWeak => _linkFresh && (internet == false || (internetMs ?? 0) >= weakLinkMs);

  /// A slow server whose cause is not known yet (no internet check in the last 2 minutes).
  bool get _slowUnknown => NetCfg.i.tech && !_linkFresh && servers.any((s) => _slowOks([for (final x in recent(s)) if (x.ok) x.ms], s));

  /// The worst server of the last 2 minutes (and which one).
  (NetState, String) get worst {
    var w = NetState.checking;
    var who = '';
    for (final s in servers) {
      final x = stateOf(s);
      if (_bad(x) > _bad(w)) {
        w = x;
        who = s;
      }
    }
    return (w, who);
  }

  /// (3.174.2) Is the phone's internet really slow, by a fresh check (15 s)? true: slow (1.5 s or more) or none; false: fine – a late
  /// answer is our server's; null: not checked yet (no line until it is known).
  bool? get netSlow {
    final at = internetAt;
    if (at == null || now().difference(at) > checkFresh) return null;
    if (internet != true) return true;
    final ms = internetMs;
    return ms != null && ms >= slowNetMs;
  }

  /// A request on its way for longer than 5 s (the "slow network" line, when [netSlow]): its age, or null.
  Duration? get slowest {
    Duration? d;
    final t = now();
    for (final g in _going.values) {
      final a = t.difference(g.$2);
      if (a >= slowAfter && (d == null || a > d)) d = a;
    }
    return d;
  }

  /// One answer of [server]: [ms] long, ended as [end] ([err]: its kind; [door]: the path's last part – for the diagnostics only).
  void record(String server, int ms, NetEnd end, {NetErr err = NetErr.none, String door = ''}) {
    if (!on || server.isEmpty) return;
    // (06-12-2026) the diagnostics: a failure, a slow answer, the first answer after failures
    if (NetCfg.i.on) {
      final fails = _failsIn[server] ?? 0, t = now();
      if (end != NetEnd.ok) {
        _failsIn[server] = fails + 1;
        note(NetEvent(t, server, door, ms, 'fail', err == NetErr.none ? (end == NetEnd.timeout ? NetErr.timeout : end == NetEnd.serverError ? NetErr.server : NetErr.other) : err, foreground));
      } else {
        if (fails > 0) note(NetEvent(t, server, door, ms, 'back', NetErr.none, foreground, after: fails));
        if (ms >= slowFor(server)) note(NetEvent(t, server, door, ms, 'slow', NetErr.none, foreground));
        _failsIn[server] = 0;
      }
      // what happens in the background (the attendance's places every few minutes) is not what he sees in front
      if (!foreground) return;
    }
    final l = _marks.putIfAbsent(server, () => <NetMark>[]);
    final own = _probeOn && server == 'portal';
    l.add(NetMark(now(), ms, end, probe: own));
    if (l.length > 40) l.removeRange(0, l.length - 40);
    if (!own) _idleN = 0; // the app is used: the idle rhythm starts at 30 s again
    if (end == NetEnd.timeout || end == NetEnd.noConnection) unawaited(checkInternet());
    update();
  }

  /// Watches one request of [server] (Api's client): its time to the answer; a timeout after [limit] (a later answer is not counted).
  Future<T> watch<T>(String server, Future<T> f, Duration limit, {int Function(T r)? status, String door = ''}) {
    if (!on || server.isEmpty) return f;
    final id = ++_seq;
    final t0 = now();
    _going[id] = (server, t0);
    var done = false;
    final timer = Timer(limit, () {
      if (done) return;
      done = true;
      _going.remove(id);
      record(server, limit.inMilliseconds, NetEnd.timeout, err: NetErr.timeout, door: door);
    });
    // (3.174.2) 5 s on its way: Android's check at that moment – is it the network or our server? ([netSlow] decides the line)
    final slowT = Timer(slowAfter, () {
      if (done) return;
      if (!NetCfg.i.tech) return; // (06-12-2026) the "slow network" line is nobody's but who sees the diagnostics
      unawaited(checkInternet());
      update();
    });
    void end(NetEnd e, [NetErr err = NetErr.none]) {
      if (done) return;
      done = true;
      timer.cancel();
      slowT.cancel();
      _going.remove(id);
      record(server, now().difference(t0).inMilliseconds, e, err: err, door: door);
    }

    Future<T> run() async {
      try {
        final r = await f;
        final st = status == null ? 200 : status(r);
        end(st >= 500 ? NetEnd.serverError : NetEnd.ok, st >= 500 ? NetErr.server : NetErr.none);
        return r;
      } catch (e) {
        end(NetEnd.noConnection, netErrOf(e));
        rethrow;
      }
    }

    return run();
  }

  /// Android's check (at most once in [every]; "Check now" asks it at once). One on its way is shared – never two side by side.
  Future<void> checkInternet({bool now0 = false, Duration every = const Duration(seconds: 10)}) {
    if (!on) return Future<void>.value();
    final f = _checkF;
    if (f != null) return f;
    final c = _checkedAt;
    if (!now0 && c != null && now().difference(c) < every) return Future<void>.value();
    return _checkF = () async {
      try {
        final ms = await internetCheck();
        final was = internet;
        internet = ms != null;
        internetMs = ms;
        internetAt = now();
        _checkedAt = internetAt;
        if (NetCfg.i.on && was != internet && was != null) note(NetEvent(internetAt!, 'internet', '', ms ?? 0, internet == true ? 'online' : 'offline', NetErr.none, foreground));
      } finally {
        _checkF = null;
        update();
      }
    }();
  }

  /// The small request to the Portal – one on its way is shared (the rhythm and "Check now" never ask twice).
  Future<void> _probe() {
    final p = probe;
    if (p == null) return Future<void>.value();
    final f = _probeF;
    if (f != null) return f;
    _probeOn = true; // (before it starts: its answer is marked as the monitor's own, not the person's work)
    return _probeF = p().catchError((Object _) {}).whenComplete(() {
      _probeF = null;
      _probeOn = false;
    });
  }

  /// How long nothing must have been measured before the next idle request: 30 s, then 60 s, then 2 minutes while all is good and
  /// nothing is used (a real request, or a state that is not good, brings it back to 30 s).
  Duration get idleGap => _shown == NetState.good ? idle * (1 << (_idleN > 2 ? 2 : _idleN)) : idle;

  /// (06-12-2026) with the new behaviour: the small request only for who sees the diagnostics, every [NetCfg.probeS] (0 = never).
  bool get _probes => !NetCfg.i.on || (NetCfg.i.diagMe && NetCfg.i.probeS > 0);
  Duration get _gap => NetCfg.i.on ? Duration(seconds: NetCfg.i.probeS) : idleGap;

  /// (06-12-2026) THE ONE LINE A PERSON SEES with the new behaviour: the internet really gone (a request found no connection and the
  /// phone's own check failed too) and it held [NetCfg.offlineHoldS]. Gone at the first answer of any of our servers or a check that
  /// answers.
  bool get quietOffline {
    if (!NetCfg.i.on || state != NetState.offline || internetWorks != false) {
      _offSince = null;
      return false;
    }
    final t = now(), since = _offSince ??= t;
    return t.difference(since).inSeconds >= NetCfg.i.offlineHoldS;
  }

  /// Every 5 s while the app is in front (NetHost): the 2 minutes move on; idle → one small request to the Portal.
  void tick() {
    if (!on) return;
    if (slowest != null && NetCfg.i.tech) unawaited(checkInternet()); // (3.174.2) still waiting: the check again (at most once in 10 s)
    // (06-12-2026) the internet gone: Android's check again every few seconds – the line goes by itself when it is back
    if (NetCfg.i.on && state == NetState.offline) unawaited(checkInternet(every: Duration(seconds: NetCfg.i.offlineCheckS)));
    update();
    if (!_probes) return;
    final a = lastAt;
    if (_probeF != null || probe == null || (a != null && now().difference(a) < _gap)) return;
    _idleN++;
    unawaited(_probe());
  }

  /// "Check now" (the sheet): the Portal and Android's check, at once.
  Future<void> checkNow() async {
    if (!on) return;
    await Future.wait([_probe(), checkInternet(now0: true)]);
  }

  /// The state shown: worse at once; better / weak / unstable after it held 3 s.
  void update() {
    // (3.174.1) a slow server and no internet check in the last 2 minutes: one check tells the server's work from a weak internet
    if (on && _slowUnknown) unawaited(checkInternet(every: const Duration(seconds: 60)));
    final c = worst.$1;
    if (c == _shown) {
      _holdT?.cancel();
      _holdT = null;
      notifyListeners();
      return;
    }
    final atOnce = _shown == NetState.checking || c == NetState.reconnecting || c == NetState.serverDown || c == NetState.offline;
    if (atOnce) {
      _show(c);
      return;
    }
    _holdT ??= Timer(hold, () {
      _holdT = null;
      final again = worst.$1;
      if (again != _shown) _show(again);
    });
    notifyListeners();
  }

  void _show(NetState s) {
    _holdT?.cancel();
    _holdT = null;
    changedFrom = _shown;
    changedAt = now();
    _shown = s;
    notifyListeners();
  }

  /// For the tests: everything forgotten.
  @visibleForTesting
  void reset() {
    _marks.clear();
    _going.clear();
    log.clear();
    _failsIn.clear();
    _offSince = null;
    foreground = true;
    internet = null;
    internetAt = null;
    internetMs = null;
    _checkedAt = null;
    _checkF = null;
    _probeF = null;
    _probeOn = false;
    _idleN = 0;
    _holdT?.cancel();
    _holdT = null;
    _shown = NetState.checking;
    changedAt = null;
    changedFrom = null;
  }
}

/// Android's own check address (generate_204): its time, or null when neither it nor Google's second check address answers with
/// 204 within 6 s each (3.174.1: one address that fails alone – blocked, its name not found – is not "no internet").
Future<int?> _gstatic() async {
  for (final u in const ['https://connectivitycheck.gstatic.com/generate_204', 'https://www.google.com/generate_204']) {
    final c = http.Client();
    final sw = Stopwatch()..start();
    try {
      final r = await c.get(Uri.parse(u)).timeout(const Duration(seconds: 6));
      if (r.statusCode == 204) return sw.elapsedMilliseconds;
    } catch (_) {
      // the next address
    } finally {
      c.close();
    }
  }
  return null;
}

/// Api's client: each request of one of our servers is measured ([serverOf] names it – '' = not ours: not measured).
class NetClient extends http.BaseClient {
  NetClient(this._inner, this.serverOf, this.limit, {this.limitOf});
  http.Client _inner;
  final String Function(Uri u) serverOf;
  final Duration limit;

  /// (3.174.1) a request the app itself waits less for (the monitor's own to the Portal: 15 s) – counted as "no answer" then, not
  /// held as "still waiting" until the long limit.
  final Duration? Function(Uri u)? limitOf;

  /// (06-12-2026) requests on their way through this client
  int busy = 0;

  /// (06-12-2026) new connections from now on (Api.freshConnections): the old client finishes what it has on its way, then closes.
  void swap(http.Client c) {
    final old = _inner;
    _inner = c;
    Future<void>.delayed(const Duration(seconds: 90), old.close);
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final key = serverOf(request.url);
    if (key.isNotEmpty) {
      request.headers['X-Live-From'] = LiveChan.id; // (3.222.0, LION LIVE) this app's word: its own save comes back with it and is left alone
      LiveChan.i.saw(key); // the screen on top asked this module – a save of it is read again there (core/live_chan.dart)
    }
    busy++;
    final f = _inner.send(request).whenComplete(() => busy--);
    if (key.isEmpty) return f;
    final segs = request.url.pathSegments, door = segs.isEmpty ? '' : segs.last;
    final lim = limitOf?.call(request.url) ?? (NetCfg.i.on ? Duration(seconds: NetCfg.i.timeoutS) : limit);
    return NetMonitor.i.watch<http.StreamedResponse>(key, f, lim, status: (r) => r.statusCode, door: door.length > 24 ? door.substring(0, 24) : door);
  }

  @override
  void close() => _inner.close();
}

/// The name of a server in the sheet.
String serverName(String key, String site) => switch (key) {
      'portal' => w3('Portal (sign-in)', 'Portal (साइन-इन)', 'Portal (साइन-इन)'),
      'mech' => site.isEmpty ? 'Mechanical' : '${siteShow(site)} – Mechanical',
      'hr' => 'HR',
      'store' => 'Store',
      'eng' => 'Engineering',
      'pur' => 'Purchase',
      _ => key,
    };
