/* (3.196.0, his brief "SKETCHLINE LION – FINAL PRODUCTION UPGRADE" §2–§10) THE APP'S SIDE OF THE ONE NOTIFICATION ENGINE (the Portal's
 * step 24 – rcl-portal lib/notify.js, api/notify.js).
 *   · this phone is registered with the Portal when he is signed in (its install id, the Firebase address, the app and its version
 *     code, where it was installed from, what Android lets the app read of its notification settings); signing out forgets it there;
 *     several phones a person; one phone = one person
 *   · a notification of the engine arrives by Firebase with its own shown part (Android shows it by itself when the app is closed,
 *     the phone locked or restarted – no app code has to run) and its tag = its id: shown again (a reminder, the live channel while
 *     the app is open) it REPLACES itself – never two. While the app is open it is shown by the app the same way.
 *   · the live channel (Supabase Realtime – only "something changed" comes on it) while the app is open: the counts and the list are
 *     read again from the Portal with his own sign-in; it never carries a title
 *   · his list (Notification Centre), the counts (the badge), what waits for him (Pending Action Centre), read / unread / archive /
 *     clear – kept the same on the web, the app and every phone of his (the Portal keeps them)
 *   · "read" only after the place it opens has opened (opened), never because it was pressed or cleared from the phone's shade
 *   · the last list is kept on the phone: without network it is shown, said as "saved copy"
 * Nothing of this stops the app: no Portal step 24 yet, no network, no Firebase – the app works as before. */
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, WebSocket;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'api.dart';
import 'lang.dart' show Lang;
import 'module_here.dart';
import 'note_kit.dart';
import 'remind_kit.dart';

const kNoteInstall = 'note_install', kNoteCache = 'note_cache', kNoteCentral = 'note_central', kNoteShown = 'note_shown';

/// One notification of his list.
class NoteItem {
  NoteItem(this.j);
  final Map<String, dynamic> j;
  String get id => '${j['id'] ?? ''}';
  String get module => '${j['module'] ?? ''}';
  String get event => '${j['event'] ?? ''}';
  String get priority => '${j['priority'] ?? 'general'}';
  String get title => '${j['title'] ?? ''}';
  String get body => '${j['body'] ?? ''}';
  String get site => '${j['site'] ?? ''}';
  String get action => '${j['action'] ?? ''}';
  bool get pending => action == 'pending';
  bool get unread => j['read_at'] == null && j['archived_at'] == null;
  bool get archived => j['archived_at'] != null;
  /// (3.232.0) cleared from his list – it is in History (the Portal keeps it, never deleted)
  DateTime? get cleared => DateTime.tryParse('${j['cleared_at'] ?? ''}')?.toLocal();
  Map<String, dynamic> get route => (j['route'] is Map) ? (j['route'] as Map).cast<String, dynamic>() : const {};
  DateTime get at => DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal() ?? DateTime.now();
  /// urgent and approvals first in "what waits"
  int get rank => const ['urgent', 'approval', 'task', 'reminder', 'general', 'announce'].indexOf(priority).clamp(0, 5);
}

/// The module's name as people say it.
String noteModule(String m) => const {'hr': 'HR', 'mechanical': 'Vehicle', 'store': 'Store', 'purchase': 'Purchase', 'engineering': 'Engineering', 'portal': 'Sketchline', 'app': 'App', 'falcon': 'FALCON'}[m] ?? m;

class Notes extends ChangeNotifier {
  Notes._();
  static final Notes i = Notes._();
  /// (3.196.0) the Portal began / stopped sending to this phone – Mechanical is told again (core/push_fcm.dart sets it)
  static void Function()? onCentral;

  Api? api;
  String email = '';
  /// unread · pending · urgent (the Portal's counts)
  Map<String, int> counts = const {'unread': 0, 'pending': 0, 'urgent': 0};
  /// the Portal answered: notifications go to this phone (Firebase is set there and this phone has its address)
  bool push = false;
  /// the Portal's step 24 is there (false: an older Portal – nothing of this is shown)
  bool there = false;
  /// (3.198.0 patch – his brief Part B) the last registration carried THIS phone's Firebase address: a test can reach this phone
  bool tokenSent = false;
  /// ready for a test: the Portal has this install with its Firebase address
  bool get testReady => there && tokenSent && lastRegister != null;
  NoteHealth? health;
  DateTime? lastSync, lastRegister;

  /// (3.197.0) a notification of the one engine REACHED this phone (core/push_fcm.dart note – its id): the set-up's test watches it –
  /// the one thing of delivery the app can verify itself
  final arrived = ValueNotifier<String>('');
  /// the version rule of this app (core/app_rule.dart): update offered / required, maintenance, the move to Google Play
  Map<String, dynamic> config = const {};
  String installId = '';
  String source = 'unknown';

  /// the phone's Firebase address (core/push_fcm.dart sets it; null in a build without Firebase and in the tests)
  Future<String?> Function() token = () async => null;
  /// what Android lets the app read (a test puts its own)
  NoteKit kit = NoteKit.kit;

  /* (3.277.0, 02-01-2027 – his words: "ek modual madhle gkati dusre modual madhe nko") ONLY THE OPEN MODULE'S: with a module open (core/module_here.dart) everything here – the counts, the list, what waits, Mark all read, Clear –
   * leaves the OTHER modules' notifications out; what belongs to no module (the app, Sketchline) is shown in every one. On the site home (no module chosen) every module's. Nothing is lost: the phone's own notification of another
   * module still comes and opens its page, and it stands in its own module's list. The Portal counts module by module (`by`); a Portal of before: one count, the list still sorted here. */
  static const _mods = {'hr', 'mechanical', 'store', 'purchase', 'engineering', 'falcon'}, _all = {'app', 'portal'};
  Map<String, Map<String, int>>? _by;

  /// is a notification of module [m] shown where he is now
  bool shown(String m) {
    final h = ModuleHere.now;
    return h.isEmpty || m == h || _all.contains(m);
  }

  List<String> get _skip => [for (final m in {..._mods, ...?_by?.keys}) if (!shown(m)) m];

  int _n(String k) {
    final b = _by;
    return b == null || ModuleHere.now.isEmpty ? counts[k] ?? 0 : b.entries.fold(0, (n, e) => shown(e.key) ? n + (e.value[k] ?? 0) : n);
  }

  int get unread => _n('unread');
  int get pending => _n('pending');

  /// another module is open now: the counts on the pages are drawn again
  void moved() => notifyListeners();

  static String _rid() {
    final r = Random.secure();
    return base64Url.encode(List<int>.generate(18, (_) => r.nextInt(256))).replaceAll('=', '');
  }

  Future<String> _install(Keep keep) async {
    if (installId.isNotEmpty) return installId;
    var v = await keep.read(kNoteInstall) ?? '';
    if (!RegExp(r'^[A-Za-z0-9_-]{16,80}$').hasMatch(v)) {
      v = _rid();
      await keep.write(kNoteInstall, v);
    }
    return installId = v;
  }

  void _counts(Object? c) {
    if (c is! Map) return;
    counts = {for (final k in const ['unread', 'pending', 'urgent']) k: (c[k] as num?)?.toInt() ?? 0};
    final b = c['by'];
    _by = b is! Map ? null : {for (final e in b.entries) if (e.value is Map) '${e.key}': {for (final k in const ['unread', 'pending', 'urgent']) k: ((e.value as Map)[k] as num?)?.toInt() ?? 0}};
    notifyListeners();
  }

  /// Signed in: this phone is his at the Portal ([force]: again even if done in the last 6 hours – a new Firebase address).
  Future<void> register(Api a, String who, {bool force = false}) async {
    api = a;
    if (who.isEmpty) return;
    final now = DateTime.now();
    if (!force && email == who && lastRegister != null && now.difference(lastRegister!) < const Duration(hours: 6)) return;
    email = who;
    try {
      final iid = await _install(a.keep);
      final h = health = await kit.health();
      source = Platform.isAndroid ? h.source : (Platform.isIOS ? 'other' : 'unknown');
      String ver = '', code = '0', pkg = '';
      try {
        final p = await PackageInfo.fromPlatform();
        ver = p.version;
        code = p.buildNumber;
        pkg = p.packageName;
      } catch (_) {/* (the tests) */}
      final t = await token();
      tokenSent = t != null && t.isNotEmpty;
      final r = await a.notify({
        'action': 'register', 'by': 1, 'install_id': iid, if (t != null && t.isNotEmpty) 'token': t, 'platform': Platform.isIOS ? 'ios' : 'android', 'app': 'lion', 'package': pkg,
        'version': ver, 'version_code': int.tryParse(code) ?? 0, 'source': source, 'installer': h.installer, 'os': Platform.isAndroid ? 'Android ${h.raw['release'] ?? ''}' : Platform.operatingSystem,
        'model': h.model, 'lang': Lang.i.code, 'health': {...h.forServer, ...(await RemindKit.kit.health()).forServer},
      });
      there = true;
      push = r['push'] == true;
      lastRegister = now;
      final was = await a.keep.read(kNoteCentral) == '1';
      await a.keep.write(kNoteCentral, push ? '1' : null); // the 15-minute check of before stays quiet when the engine sends (alerts.dart)
      if (was != push) onCentral?.call(); // Mechanical told again whether to send its own (core/push.dart PushPhone.give)
      _counts(r['counts']);
      _liveInfo = r['live'] is Map ? (r['live'] as Map).cast<String, dynamic>() : null;
      liveStart();
      await rule(a, int.tryParse(code) ?? 0);
    } on ApiError catch (e) {
      if (e.code == 'step24' || e.status == 404) there = false; // an older Portal: nothing of this
    } catch (_) {/* no network: the next time */}
  }

  /// The version rule of this app (the Portal's app_config) – read with the counts; never in the way when it cannot be read.
  Future<void> rule(Api a, int code) async {
    try {
      config = await a.notify({'action': 'config', 'app': 'lion', 'version_code': code, 'source': source});
      notifyListeners();
    } catch (_) {/* as before: nothing required */}
  }

  /// Signing out (while the sign-in still works): this phone gets nothing more of his.
  Future<void> signOut() async {
    final a = api;
    liveStop();
    if (a != null && installId.isNotEmpty) {
      try {
        await a.notify({'action': 'unregister', 'install_id': installId}).timeout(const Duration(seconds: 3));
      } catch (_) {/* signing out never waits for it */}
    }
    email = '';
    counts = const {'unread': 0, 'pending': 0, 'urgent': 0};
    _by = null;
    lastRegister = null;
    config = const {};
    notifyListeners();
  }

  Future<void> refresh() async {
    final a = api;
    if (a == null || email.isEmpty) return;
    try {
      _counts(await a.notify({'action': 'counts', 'by': 1}));
      there = true;
    } catch (_) {}
  }

  /// His list – [filter] all · unread · read · important · action · archived · history (3.232.0 – what he cleared); [before]: the next page. Without network: the
  /// copy kept on the phone (saved: true).
  Future<({List<NoteItem> rows, bool more, String? next, bool saved})> list({String filter = 'all', String module = '', String q = '', String? before}) async {
    final a = api;
    if (a == null) return (rows: <NoteItem>[], more: false, next: null, saved: false);
    final skip = _skip, here = ModuleHere.now, cache = here.isEmpty ? kNoteCache : '${kNoteCache}_$here'; // (the copy kept on the phone: each module its own)
    bool mine(NoteItem n) => module.isNotEmpty || here.isEmpty || n.module == here || _all.contains(n.module);
    try {
      final r = await a.notify({'action': 'list', 'filter': filter, if (module.isNotEmpty) 'module': module, if (q.isNotEmpty) 'q': q, if (before != null) 'before': before, 'limit': 30, 'install_id': installId, 'by': 1, if (module.isEmpty && skip.isNotEmpty) 'skip': skip});
      there = true;
      _counts(r['counts']);
      lastSync = DateTime.now();
      final rows = [for (final x in (r['rows'] as List? ?? []).whereType<Map>()) NoteItem(x.cast<String, dynamic>())].where(mine).toList();
      if (filter == 'all' && module.isEmpty && q.isEmpty && before == null) unawaited(a.keep.write(cache, jsonEncode([for (final x in rows) x.j])));
      return (rows: rows, more: r['more'] == true, next: r['next']?.toString(), saved: false);
    } on ApiError catch (e) {
      if (e.code != 'net') rethrow;
    }
    try {
      final j = jsonDecode(await a.keep.read(cache) ?? '[]');
      return (rows: [for (final x in (j as List).whereType<Map>()) NoteItem(x.cast<String, dynamic>())].where(mine).toList(), more: false, next: null, saved: true);
    } catch (_) {
      return (rows: <NoteItem>[], more: false, next: null, saved: true);
    }
  }

  /// What waits for him (urgent first) and how many per module.
  Future<({List<NoteItem> rows, Map<String, int> by})> waiting() async {
    final a = api;
    if (a == null || email.isEmpty) return (rows: <NoteItem>[], by: <String, int>{});
    final skip = _skip, r = await a.notify({'action': 'pending', 'by': 1, if (skip.isNotEmpty) 'skip': skip});
    there = true;
    _counts(r['counts']);
    final by = <String, int>{};
    (r['by'] as Map? ?? {}).forEach((k, v) => shown('$k') ? by['$k'] = (v as num?)?.toInt() ?? 0 : 0);
    final rows = [for (final x in (r['rows'] as List? ?? []).whereType<Map>()) NoteItem(x.cast<String, dynamic>())].where((n) => shown(n.module)).toList()..sort((a, b) => a.rank != b.rank ? a.rank - b.rank : b.at.compareTo(a.at)); // urgent first
    return (rows: rows, by: by);
  }

  /// read · unread · archive · unarchive · clear (of [ids]) · readAll · clearRead · clearAll (3.232.0 – every one but the work that waits for him;
  /// cleared ones go to History)
  Future<void> act(String action, [List<String> ids = const []]) async {
    final a = api;
    if (a == null) return;
    final skip = ids.isEmpty ? _skip : const <String>[]; // (Mark all read, Clear all: only the open module's)
    final r = await a.notify({'action': action, 'by': 1, if (ids.isNotEmpty) 'ids': ids, if (skip.isNotEmpty) 'skip': skip});
    _counts(r['counts']);
  }

  /// Its place opened (only after it opened): opened and read.
  Future<void> opened(String id) async {
    final a = api;
    if (a == null || id.isEmpty) return;
    try {
      final r = await a.notify({'action': 'opened', 'by': 1, 'id': id, 'install_id': installId});
      _counts(r['counts']);
    } catch (_) {/* read later from the list */}
  }

  /// The phone received these (the Portal's "arrived").
  Future<void> ack(List<String> ids) async {
    final a = api;
    if (a == null || ids.isEmpty) return;
    try {
      await a.notify({'action': 'ack', 'ids': ids, 'install_id': installId});
    } catch (_) {}
  }

  /// (3.198.0 patch) registered again now (a fresh install: Firebase gives its address a moment later)
  Future<void> registerAgain() async {
    final a = api;
    if (a == null || email.isEmpty) return;
    await register(a, email, force: true);
  }

  /// "Send test notification" – what the Portal and Google answered.
  Future<Map<String, dynamic>> test() async {
    final a = api;
    if (a == null) return const {'ok': false};
    return a.notify({'action': 'test', 'install_id': installId});
  }

  /// The Health Centre: what Android says now, sent to the Portal; what the Portal knows of this phone (last arrived, last read).
  Future<Map<String, dynamic>> check() async {
    final h = health = await kit.health();
    notifyListeners();
    final a = api;
    if (a == null || installId.isEmpty) return const {};
    try {
      return await a.notify({'action': 'health', 'install_id': installId, 'health': {...h.forServer, ...(await RemindKit.kit.health()).forServer}});
    } catch (_) {
      return const {};
    }
  }

  /* ---------------- the live channel (Supabase Realtime – Phoenix on a WebSocket) – only while the app is open ---------------- */
  Map<String, dynamic>? _liveInfo;
  WebSocket? _ws;
  Timer? _beat, _again;
  int _ref = 0, _tries = 0;
  bool _liveWanted = false;
  /// the live channel is connected now (the Health Centre says so)
  bool get liveOn => _ws != null;

  void liveStart() {
    _liveWanted = true;
    final li = _liveInfo;
    if (li == null || _ws != null || kIsWeb) return;
    final url = '${li['url']}'.replaceFirst(RegExp(r'^http'), 'ws'), key = '${li['key']}', topic = '${li['topic']}';
    if (!url.startsWith('ws') || key.isEmpty || topic.isEmpty) return;
    WebSocket.connect('$url/realtime/v1/websocket?apikey=${Uri.encodeComponent(key)}&vsn=1.0.0').timeout(const Duration(seconds: 10)).then((ws) {
      if (!_liveWanted) {
        ws.close();
        return;
      }
      _ws = ws;
      _tries = 0;
      void sendMsg(String t, String ev, Map p) => ws.add(jsonEncode({'topic': t, 'event': ev, 'payload': p, 'ref': '${++_ref}'}));
      sendMsg('realtime:$topic', 'phx_join', {
        'config': {'broadcast': {'self': false}, 'presence': {'key': ''}, 'private': false}
      });
      _beat?.cancel();
      _beat = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          sendMsg('phoenix', 'heartbeat', {});
        } catch (_) {}
      });
      ws.listen((d) {
        try {
          final m = jsonDecode('$d');
          if (m is Map && m['event'] == 'broadcast') {
            unawaited(refresh());
            changed.value++;
          }
        } catch (_) {}
      }, onDone: _lost, onError: (Object _) => _lost(), cancelOnError: true);
    }).catchError((Object _) => _lost());
  }

  void _lost() {
    _beat?.cancel();
    _ws = null;
    if (!_liveWanted) return;
    _again?.cancel();
    _again = Timer(Duration(seconds: min(60, 5 * (1 << min(_tries++, 3)))), liveStart); // 5, 10, 20, 40 … 60 s
  }

  void liveStop() {
    _liveWanted = false;
    _beat?.cancel();
    _again?.cancel();
    final w = _ws;
    _ws = null;
    try {
      w?.close();
    } catch (_) {}
  }

  /// "something changed" (the live channel, a notification while the app is open): the open lists read again
  final changed = ValueNotifier<int>(0);

  /* ---------------- never shown twice on this phone ---------------- */
  final _shown = <String>{};
  bool firstTime(String id) {
    if (id.isEmpty || _shown.contains(id)) return false;
    _shown.add(id);
    if (_shown.length > 300) _shown.remove(_shown.first);
    return true;
  }

  @visibleForTesting
  void reset() {
    liveStop();
    api = null;
    email = '';
    counts = const {'unread': 0, 'pending': 0, 'urgent': 0};
    _by = null;
    push = false;
    there = false;
    health = null;
    lastSync = lastRegister = null;
    config = const {};
    installId = '';
    _shown.clear();
    _liveInfo = null;
  }
}
