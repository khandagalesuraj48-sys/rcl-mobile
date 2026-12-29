/* HR – MY ATTENDANCE, the app's own screen (3.103.0, rcl-hr; asked 12-11-2026: "PURN HR MODUAL … WEB AND APP"): Home → HR.
 * A person marks his own attendance, today only:
 *   1. the phone is asked where it is – a fresh reading; outside his work places nothing happens ("GEOFENCE BAHER KAHICH NHI HONAR");
 *   2. a selfie – proof only, nothing reads it;
 *   3. the punch is written on the phone, then sent. No network: it stays on the phone exactly as taken and is sent later –
 *      the same punch, never a new one.
 * One phone a person: another phone is refused by the server until the HR Admin releases the old one. Developer Options ON or a
 * made-up location: no punch (only here – the rest of the app works). Its own sign-in: a ticket of the Portal for 'hr' (the HR
 * office's people) or 'hrme' ("My HR", an employee for himself) – api.hrOpen. The rules are in core/attend.dart; the server
 * (rcl-hr) checks every one of them again. */
import 'dart:async';
import 'dart:io' show File, Platform;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../core/api.dart' show ApiError;
import '../core/app_consent.dart';
import '../core/attend.dart';
import '../core/cheer.dart';
import '../core/attend_pdf.dart';
import '../core/attend_remind.dart';
import '../core/attend_send.dart';
import '../core/hr_cache.dart';
import '../core/my_work.dart' show WorkOut;
import '../core/iphone.dart' show phoneWords;
import '../core/net.dart' show NetMonitor;
import '../core/session.dart';
import '../ui/attend_look.dart';
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart';
import '../ui/net_chip.dart' show SavedLine, afterAnswer;
import '../ui/scope.dart';
import '../ui/sys_bars.dart';
import '../ui/t.dart';
import '../ui/design.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import '../ui/no_flow.dart';
import '../web/files.dart' show handOver;
import 'att_policy.dart' show uaNote;
import 'cheer_screens.dart' show GreetPage;
import 'attend_reqs.dart';
import 'consent_gate.dart' show showConsent;
import 'face_screens.dart';
import 'hr_office.dart' show OutsideProof, OutsideReasonScreen, sendOutsideProof;
import 'hr_places.dart' show PlacesMap;
import 'hr_me.dart' show MyDocsScreen;
import 'hr_shell.dart';
import 'leave.dart';
import 'lion_check.dart';
import 'policy_gate.dart' show openPolicyGate;
import 'punch_look.dart';
import 'why_stop.dart' show TellHr;
import 'record_fix.dart' show completeRecord, missingWords, recordMissing;
import '../core/cam_image.dart' show camInput;
import '../core/ml_ready.dart' show mlWaiting;

Future<void> openAttendance(BuildContext context) => openAttendanceOver(Navigator.of(context)); // (3.115.0) the attendance app itself

/// (3.257.0) HR's pages over whatever is open; the route is named – the reminder's "Mark Attendance" does not open them twice
const kHrHome = 'hr-home';
Future<void> openAttendanceOver(NavigatorState nav) => nav.push(hrRoute<void>(const HrShell(inErp: true), name: kHrHome));

/// (a test) the selfie without a camera; null = the real camera screen.
Future<Uint8List?> Function(BuildContext context)? attendSelfieForTest;

/// (3.141.0, asked 18-11-2026: "user HO cha aahe ani app madhe to VTR madhe aahe tyala HO la jaychi garaj naswi direct VTR madhun
/// pn mhanje other site madhun pn sign in kru shakel") HIS HR SITE: this site when he has HR here; else the site of his own HR –
/// "My HR" first (an HO employee working in VTR's ERP: Head Office), then the HR office's. His attendance is marked, his leave and
/// slips are seen from any of his sites, without changing site; the HR server decides as always (his record, his work places).
SiteChoice? hrSite(Session s) {
  bool has(SiteChoice x) => x.module('hr') != null || x.module('hrme') != null;
  final here = s.site;
  if (here != null && has(here)) return here;
  for (final key in const ['hrme', 'hr']) {
    for (final x in s.sites) {
      if (x.module(key) != null) return x;
    }
  }
  return null;
}

/// HR's module of his HR site: the HR office's ('hr') when he has it there, else "My HR" ('hrme'); null = none.
Module? hrModule(Session s) {
  final x = hrSite(s);
  return x?.module('hr') ?? x?.module('hrme');
}

/// (3.255.0) the one way a punch goes to HR for this person at his HR site – the attendance page and HR Home alike (core/attend_send.dart)
AttendSender? attendSender(Session s) {
  final h = hrSite(s), m = hrModule(s);
  if (h == null || m == null) return null;
  return AttendSender(
    ask: (b) => s.api.hr(h.code, m.url, m.key, b),
    face: (b) => s.api.hr(h.code, m.url, m.key, b, path: 'face'),
    put: s.api.hrPhoto,
    keep: s.api.keep,
    store: AttendStore('${s.email}|${h.code}'),
    outsideProof: (kept, sent) => sendOutsideProof((b) => s.api.hr(h.code, m.url, m.key, b), s.api.hrFile, OutsideProof.fromJson(kept), sent),
  );
}

String _or(Object? v) {
  final t = '${v ?? ''}';
  return t.isEmpty ? '–' : t;
}

/// (3.107.0, the clean screens he approved: "je required nahi te text kadhayche … app purn english") ONE language on these
/// screens: English while none is chosen, the app's own Marathi words when Marathi is (Me → Language).
String _t(String en, String mr) => Lang.i.pair(en, mr);

String _dmy(String ymd) => ymd.length >= 10 ? '${ymd.substring(8, 10)}-${ymd.substring(5, 7)}-${ymd.substring(0, 4)}' : ymd;

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, this.quick = false, this.embedded = false, this.auto = false, this.want = '', this.first});

  /// (3.255.0) his day as HR Home read it from HR a moment ago (at most 20 s): the one-press punch starts with it at once instead of asking the same again –
  /// HR checks everything itself when the punch comes. null = asked now, as always.
  final Map<String, dynamic>? first;

  /// (3.116.0, his word of 13-11-2026: "in out one click madhe pudhe janar jast click kraychi garaj nahiye") opened to mark at
  /// once: his place is read and the selfie opens by itself – no page to look at, nothing to slide. What stops a punch (outside
  /// his place, another phone, …) is said on this page as before, with the bar to try again.
  final bool auto;

  /// (3.174.0) [auto] from a button that said "Mark IN" / "Mark OUT" ('in' / 'out'): the punch starts by itself only when the server
  /// says the same – else (an entry made by the HR office meanwhile) this page is shown as it is and he marks it himself. '' – any.
  final String want;

  /// (3.114.0) a tab of the attendance app: no way back in its head and no bar to mark – the tab bar's middle button marks.
  final bool embedded;

  /// (3.105.0) opened by Home's strip: a punch the server took is said big, once – then back to Home by itself.
  final bool quick;
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> with WidgetsBindingObserver {
  bool _inHere = false; // (3.263.0) IN was marked on this very page: HR's answer to it does not say from when OUT can be marked – asked before OUT
  Map<String, dynamic>? me; // the server's answer (myAttend) – or the one kept on the phone when there is no network
  List<KeptPunch> kept = [];
  PlaceHit? hit; // where he was at the last look
  AttendFix? fix;
  String err = '', done = '';
  bool loading = true, started = false, busy = false, dev = false, looking = false;
  int teamWait = 0; // the requests of the people who report to him that wait for him (rcl-hr step 5)
  double slide = 0; // how far the punch bar's sun is pulled
  bool _autoDone = false, _autoOn = false; // (auto) tried once; going on now
  Uint8List? _shot; // (3.200.0) the face just taken – shown while the punch is marked
  bool _noPhoto = false; // (3.245.0) a punch without a camera is being marked
  Map? _leaveErr; // (3.147.0) the server refused IN: today is a day of his leave (the leave it named)
  /// (3.191.0, rcl-hr step 31) Lion: the server refused his IN / OUT – his papers (the words in three languages) …
  Map? _docsStop;
  /// … and where his papers stand (myDocCheck – null: none / a server of before)
  Map<String, dynamic>? _lion;
  AttendStore? store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sync.addListener(_synced);
  }

  /// (3.255.0) a punch that waited on the phone is settled (HR has it, or said no): his day is read again
  final AttendSync _sync = AttendSync.i;
  void _synced() {
    if (mounted && !busy && !loading && !_inLoad) _load(quiet: true);
  }

  bool _inLoad = false; // (a reading that sends what waited is going on: it reads the day again itself)

  @override
  void dispose() {
    _sync.removeListener(_synced);
    _again?.cancel();
    _backT?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// (3.200.0) outside his work place the slide is not shown – so the place is read again by itself, quietly, every 20 s (and when he
  /// comes back to the app or pulls the page down): inside again, the slide comes back. Only while the page is in front; nothing shown.
  Timer? _again;
  bool _rechecking = false;
  void _watchOutside() {
    final out = hit != null && !hit!.inside;
    if (out) {
      _again ??= Timer.periodic(const Duration(seconds: 20), (_) => _recheck());
    } else {
      _again?.cancel();
      _again = null;
    }
  }

  /// (24-12-2026 – his picture of the page left at "No network" with the OUT still to mark: "asa issue yetoy check kr and reason deun fix kr") NO
  /// NETWORK is shown: the page reads itself again as soon as this phone's internet is back – nothing to pull down, nothing marked by itself (an IN /
  /// OUT is still his own press). Every 5 s only the phone's own internet is looked at; our server is asked when it is there, and when it did not
  /// answer then, not again for 20 s (many phones must not knock together). Only while the page is in front.
  bool _offline = false;
  bool get offline => _offline;
  set offline(bool v) {
    _offline = v;
    if (v) {
      _backT ??= Timer.periodic(const Duration(seconds: 5), (_) => _netBack());
    } else {
      _backT?.cancel();
      _backT = null;
      _backSkip = 0;
    }
  }

  Timer? _backT;
  bool _backing = false;
  int _backSkip = 0;
  Future<void> _netBack() async {
    final st = WidgetsBinding.instance.lifecycleState;
    if (!mounted || !offline || busy || looking || loading || _backing || (st != null && st != AppLifecycleState.resumed)) return;
    if (_backSkip > 0) {
      _backSkip--;
      return;
    }
    _backing = true;
    try {
      await NetMonitor.i.checkInternet(every: const Duration(seconds: 5));
      if (!mounted || !offline || busy || NetMonitor.i.internetWorks == false) return;
      _backSkip = 4;
      await _load(quiet: true);
    } finally {
      _backing = false;
    }
  }

  Future<void> _recheck() async {
    final st = WidgetsBinding.instance.lifecycleState;
    if (!mounted || busy || looking || _rechecking || hit == null || hit!.inside || (st != null && st != AppLifecycleState.resumed)) return;
    _rechecking = true;
    try {
      await _where();
      if (mounted && hit != null && hit!.inside) {
        setState(() {
          outsideOffer = false;
          err = '';
        });
      }
    } catch (_) {
      // still outside, or the phone could not read it this time: as it was
    }
    _rechecking = false;
  }

  // back in the app (he may have switched Developer Options off, or the network is back): read again
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && !busy && !loading) {
      _load(quiet: true);
      if (hit != null && !hit!.inside) _recheck();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<Map<String, dynamic>> _hr(Map<String, dynamic> body) {
    final s = SessionScope.read(context), h = hrSite(s), m = hrModule(s);
    if (h == null || m == null) throw StateError('none');
    return s.api.hr(h.code, m.url, m.key, body);
  }

  /// (3.111.0, rcl-hr step 9) the face for attendance – its own endpoint of the HR server, the same sign-in.
  Future<Map<String, dynamic>> _face(Map<String, dynamic> body) {
    final s = SessionScope.read(context), h = hrSite(s), m = hrModule(s);
    if (h == null || m == null) throw StateError('none');
    return s.api.hr(h.code, m.url, m.key, body, path: 'face');
  }

  /// the site's rule: no attendance without the registered face (as the server said last – also while a reading is going on)
  Map<String, dynamic>? _seen;
  bool _faceIn = false;
  bool get _faceOn => (_seen ?? me)?['face'] == true;

  /// (3.245.0, rcl-hr lib/cameraoff.js – his words of 22-12-2026: "kahi user che camera kahich chalat nahye … jar off kel tr lagech tyana fkt location
  /// wrun houn jail") HIS CAMERA IS SWITCHED OFF BY HR for some days: the last day ('' = not) – his place decides, no selfie, no face.
  String get _camOff => (_seen ?? me)?['camera_off'] is Map ? '${((_seen ?? me)!['camera_off'] as Map)['to'] ?? ''}' : '';

  /// His face is registered – now, when it is not yet (once: he agrees, five pictures, the server takes them when they are all
  /// of one person). false = he went back, or it was refused (said in [err]).
  Future<bool> _faceReady() async {
    if (_faceIn) return true; // (the server said so already, this time the page is open)
    final st = await _face({'action': 'faceState'});
    if (st['enrolled'] == true) {
      _faceIn = true;
      return true;
    }
    if (!mounted) return false;
    /* (3.134.0, rcl-hr step 14) HIS CONSENT: the words come from the HR server (its version is written down with his "I agree");
     * an HR server of before has none – the screen's own words then, as before */
    Map<String, dynamic>? words;
    try {
      words = await _face({'action': 'faceConsentText'});
    } on ApiError catch (e) {
      if (e.code == 'net') rethrow;
      words = null;
    }
    if (!mounted) return false;
    final shots = await FaceKit.kit.enrol(context, words: words);
    if (shots == null || !mounted) return false;
    final s = SessionScope.read(context), u = await _face({'action': 'faceEnrolUrls'});
    for (final p in (u['pictures'] as List? ?? const []).whereType<Map>()) {
      final jpg = shots['${p['pose']}'];
      if (jpg == null) throw ApiError('A picture of the registration is missing – register again.', code: 'picture');
      await s.api.hrPhoto('${p['url']}', jpg);
    }
    final info = await AttendKit.kit.info();
    await _face({'action': 'faceEnrol', 'token': u['token'], 'device': {'id': info['id'], 'model': info['model']}, if (words != null && words['version'] != null) 'consent': {'version': words['version'], 'lang': consentLang()}});
    _faceIn = true;
    if (mounted) donePop(context, _t('Your face is registered', 'तुमचा चेहरा नोंदवला'));
    return true;
  }

  // (3.227.0) his record not complete: filled by himself (record_fix.dart), then his day is read again – the slide comes
  Future<void> _complete() async {
    final miss = recordMissing(me);
    if (miss == null) return;
    final ok = await completeRecord(context, ask: _hr, missing: miss);
    if (!ok || !mounted) return;
    donePop(context, _t('Saved', 'Save झाले'), detail: _t('You can mark your attendance now.', 'आता तुम्ही हजेरी लावू शकता.'));
    await _load(quiet: true);
  }

  bool _firstUsed = false;
  Future<void> _load({bool quiet = false}) async {
    final s = SessionScope.read(context), from = attendSender(s);
    store ??= AttendStore('${s.email}|${hrSite(s)?.code ?? ''}');
    if (!quiet) {
      setState(() {
        loading = true;
        err = '';
      });
    }
    final d = await AttendKit.kit.devOptions();
    var k = await store!.kept();
    try {
      final info = await AttendKit.kit.info();
      // (3.255.0) opened by one press on HR Home, which read his day a moment ago: that answer – not asked twice before he can mark
      final given = widget.first != null && !_firstUsed && k.isEmpty ? widget.first : null;
      _firstUsed = true;
      var j = given ?? await _hr({'action': 'myAttend', 'device_id': info['id'], if (info['hw'] != null) 'hw': info['hw']});
      _seen = j;
      unawaited(AttendRemind.set(j));
      if (given == null) await store!.keep(j, await AttendKit.kit.elapsed()); // (Home kept it already, with the phone's counter of that moment)
      if (k.isNotEmpty && from != null) {
        // the network is there: what was kept goes now, in the order it was taken – it leaves the phone only when HR has it or refused it
        _inLoad = true;
        try {
          await _sync.run(from, me: j, faceOn: j['face'] == true);
        } finally {
          _inLoad = false;
        }
        k = await store!.kept();
        j = await _hr({'action': 'myAttend', 'device_id': info['id'], if (info['hw'] != null) 'hw': info['hw']});
        _seen = j;
        unawaited(AttendRemind.set(j));
        await store!.keep(j, await AttendKit.kit.elapsed());
      } else {
        await _sync.readRefused(store!);
      }
      if (!mounted) return;
      setState(() {
        me = j;
        kept = k;
        dev = d;
        offline = false;
        loading = false;
        err = '';
      });
      // (3.255.0) one press: the punch first – what the page would show beside it is asked only when the page stays open (_auto)
      if (!widget.auto || _autoDone) {
        _team();
        _lionLoad();
      }
      _auto();
    } catch (e) {
      final last = e is ApiError && e.code == 'net' ? await store!.last() : null;
      if (!mounted) return;
      setState(() {
        dev = d;
        kept = k;
        loading = false;
        if (last != null) {
          me = last;
          offline = true;
          err = '';
          _autoDone = true; // (no network: the page as read last – he marks with the bar, it is kept on the phone)
        } else {
          offline = e is ApiError && e.code == 'net';
          err = e is StateError ? 'You have no HR on this site – the Super Admin gives it in the Portal.' : errText(e);
        }
      });
      if (k.isNotEmpty) unawaited(_sync.wait(from, store!)); // (3.262.1) his day could not be read (HR's fault, no network): what waits is sent by itself all the same
    }
  }

  /// (3.191.0, rcl-hr step 31) Lion's check of his papers – asked quietly: a server of before shows nothing
  Future<void> _lionLoad() async {
    try {
      final r = await _hr({'action': 'myDocCheck'});
      if (!mounted) return;
      setState(() {
        _lion = r['ready'] == true ? r : null;
        if (_lion?['held'] != true) _docsStop = null; // his papers are right now: IN / OUT is open again
      });
    } catch (_) {/* nothing to show */}
  }

  /// his IN / OUT waits for his papers: the server refused it, or Lion says so and he had his one warning already
  bool get _docsHeld => _docsStop != null || (_lion?['held'] == true && _lion?['warned'] == true);

  /// "Upload documents": My HR → My documents (a paper attached there is read by Lion at once); back – read again
  Future<void> _uploadDocs() async {
    await Navigator.of(context).push(hrRoute<void>(MyDocsScreen(ask: _hr)));
    if (!mounted) return;
    await _lionLoad();
  }

  // the requests of his team that wait for him – asked quietly: a server without them (before its step 5) simply shows nothing
  Future<void> _team() async {
    try {
      final t = await _hr({'action': 'teamRegs'});
      if (!mounted) return;
      setState(() => teamWait = (t['rows'] as List? ?? const []).length);
    } catch (_) {/* nothing to show */}
  }

  /// One punch to the server (core/attend_send.dart AttendSender.send) – what is being sent again is shown meanwhile.
  Future<Map<String, dynamic>> _send(KeptPunch p, {required bool live, bool photo = true, Future<Map<String, dynamic>>? early, void Function()? heard}) async {
    final from = attendSender(SessionScope.read(context));
    if (from == null) throw StateError('none');
    try {
      return await from.send(p, live: live, me: me, faceOn: _faceOn, photo: photo, early: early, heard: heard, again: (n, noAnswer) {
        if (mounted) {
          setState(() {
            sendingAgain = n;
            sendingNet = noAnswer;
          });
        }
      });
    } finally {
      if (mounted && sendingAgain != 0) setState(() => sendingAgain = 0);
    }
  }

  /// (3.238.0) the punch is being sent again (its try) – shown under the button while it is; (3.255.0) [sendingNet]: because no answer came (the internet)
  int sendingAgain = 0;
  bool sendingNet = false;

  List<WorkPlace> get _places => [for (final x in (me?['places'] as List? ?? const [])) WorkPlace.fromJson(x)].whereType<WorkPlace>().toList();
  double get _maxAcc => (me?['max_accuracy'] is num) ? (me!['max_accuracy'] as num).toDouble() : 100;
  String get _next => nextKind('${me?['next'] ?? 'in'}', kept);

  /// (3.110.0, rcl-hr step 8 – "user 1 day madhe fkt ekadach sign in and sign out") the site's rule "once a day": today has its
  /// IN (and its OUT, or it was closed by itself) – the server takes no punch any more today.
  /// (3.262.1) a punch that waits holds the next press – but not for ever: one HR cannot take for hours is still sent, beside the new one (AttendSync.setAside)
  bool get _held => kept.isNotEmpty && _sync.holds(kept);
  bool get _dayDone => kept.isEmpty && '${me?['next'] ?? ''}' == 'done';

  /// (3.160.0) he is outside his work place: the button "from here – with reason" is shown
  bool outsideOffer = false;

  /// the time today was closed by itself because OUT was not marked ('' = it was not)
  String get _closed => '${me?['closed'] ?? ''}';

  /// Where am I – a fresh reading against his places. Throws AttendProblem.
  Future<PlaceHit> _where([String kind = '', bool outsideOk = false]) async {
    if (await AttendKit.kit.devOptions()) {
      if (mounted) setState(() => dev = true);
      throw AttendProblem('Developer Options are ON in this phone: switch them off (Settings › Developer options) to mark attendance.', 'या phone मध्ये Developer Options चालू आहेत: हजेरीसाठी ते बंद करा (Settings › Developer options).', 'devoptions');
    }
    final places = _places;
    if (places.isEmpty) throw AttendProblem('No work place is set for you yet – ask the HR office.', 'तुमच्यासाठी अजून work place ठरवलेले नाही – HR office ला सांगा.', 'noplace');
    // (3.117.0) one press from the attendance app: its reading of a moment ago is used while it is young – else read now
    // (3.171.0 patch 1, "location fetching … khup fast hoyla haw") a reading still going on is waited for – no second one beside it;
    // a reading of a moment ago that is not exact enough or puts him outside is not the last word: the phone is read once more, now
    if (widget.auto) {
      if (AttendWhere.i.busy) await AttendWhere.i.read();
      final pre = AttendWhere.i.fresh();
      if (pre != null) {
        try {
          return _at(pre, kind, outsideOk, places, show: false);
        } on AttendProblem catch (e) {
          if (e.code != 'accuracy' && e.code != 'outside' && e.code != 'inout') rethrow;
        }
      }
    }
    // (3.171.0 patch 1) a reading less exact than the site asks is not refused at once: the phone is asked again, within its 25 s
    return _at(await AttendKit.kit.where(want: _maxAcc), kind, outsideOk, places);
  }

  /// The rules of a punch on one reading [f] (a made-up location, how exact, IN / OUT here, inside his work place). [show] false
  /// (the reading of a moment ago): a place outside is not shown – the new reading decides it.
  PlaceHit _at(AttendFix f, String kind, bool outsideOk, List<WorkPlace> places, {bool show = true}) {
    if (f.mocked) throw AttendProblem('This phone gives a made-up location: attendance cannot be marked.', 'हा phone खोटे location देत आहे: हजेरी लावता येणार नाही.', 'mock');
    if (!(f.acc >= 0) || f.acc > _maxAcc) {
      throw AttendProblem('Your location is not exact enough yet (${f.acc.round()} m): stand in the open for a moment and try again.', 'तुमचे location अजून नेमके नाही (${f.acc.round()} m): थोडा वेळ मोकळ्या जागेत उभे राहून पुन्हा करा.', 'accuracy');
    }
    // (3.135.0, rcl-hr step 15) only the places where he may mark THIS (IN or OUT) – the server checks the same
    final usable = kind.isEmpty ? places : places.where((p) => p.may(kind)).toList(), k = kind == 'out' ? 'OUT' : 'IN';
    if (usable.isEmpty) throw AttendProblem('You may not mark $k at any of your work places – ask the HR office.', 'तुमच्या कोणत्याही work place वर $k लावता येत नाही – HR office ला सांगा.', 'inout');
    final h = nearestPlace(usable, f.lat, f.lng)!, out = !h.inside && !outsideOk;
    if (show || !out) {
      fix = f;
      if (mounted) setState(() => hit = h);
      _watchOutside();
    }
    if (out) {
      final any = usable.length < places.length ? nearestPlace(places, f.lat, f.lng) : null;
      if (any != null && any.inside) {
        final where = usable.take(3).map((p) => p.name).join(', ');
        throw AttendProblem('At ${any.place.name} you may not mark $k – $k is marked at: $where.', '${any.place.name} येथे $k लावता येत नाही – $k येथे लागते: $where.', 'inout');
      }
      throw AttendProblem('You are outside your work place (${h.place.name} – ${h.distance} m away). Attendance is marked only inside.', 'तुम्ही work place च्या बाहेर आहात (${h.place.name} – ${h.distance} m). हजेरी फक्त आत लागते.', 'outside');
    }
    return h;
  }

  Future<void> _look() async {
    if (busy || looking) return;
    setState(() {
      looking = true;
      err = '';
      done = '';
    });
    try {
      await _where();
    } on AttendProblem catch (e) {
      if (mounted) setState(() => err = _t(e.en, e.mr));
    } catch (_) {
      if (mounted) setState(() => err = 'Your location could not be read – try again.');
    }
    if (mounted) setState(() => looking = false);
  }

  /// (3.147.0, rcl-hr of 19-11-2026: "5 tarkela aloy kamawar return … sign in krayla gelo tr app error deil ani suggestions deil ki
  /// leave madhe jaun date correct kr") today is a day of his leave – approved or waiting: no IN until he makes the leave shorter.
  Map? get _onLeave {
    if (_next != 'in') return null;
    final l = me?['leave'];
    return l is Map ? l : _leaveErr;
  }

  // Leave → this leave → Change days; saved: read again – IN is open now (one press from Home: it goes on to mark)
  Future<void> _changeLeave() async {
    final lv = _onLeave;
    if (lv == null || busy) return;
    try {
      final j = await _hr({'action': 'myLeave'});
      if (!mounted) return;
      final q = [for (final x in (j['requests'] as List? ?? const []).whereType<Map>()) x].where((x) => '${x['id']}' == '${lv['id']}').firstOrNull;
      if (q == null || (q['can'] is Map && (q['can'] as Map)['change'] != true)) {
        await Navigator.of(context).push(hrRoute<void>(LeaveScreen(ask: _hr)));
      } else {
        final r = await Navigator.of(context).push<Map<String, dynamic>>(hrRoute(LeaveChangeScreen(ask: _hr, request: q, today: '${j['today'] ?? me?['day'] ?? ''}', paper: j['paper'] == true)));
        if (r == null || !mounted) return;
      }
      _leaveErr = null;
      await _load(quiet: true);
      if (!mounted) return;
      if (_onLeave == null) {
        setState(() => done = _t('Your leave is changed – mark IN now.', 'रजा बदलली – आता IN लावा.'));
        if (widget.auto) unawaited(_punch());
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  /// (3.116.0) one press: the punch starts by itself, once, when nothing stops it.
  void _auto() {
    if (!widget.auto || _autoDone || me == null) return;
    _autoDone = true;
    if (_held || me?['may'] == false || dev || '${me?['phone'] ?? ''}' == 'other' || _places.isEmpty || _dayDone || _onLeave != null || _docsHeld || (widget.want.isNotEmpty && _next != widget.want)) {
      setState(() {});
      _team();
      _lionLoad();
      return;
    }
    setState(() => _autoOn = true);
    _punch().whenComplete(() {
      if (!mounted) return;
      setState(() => _autoOn = false);
      _team(); // (3.255.0) the page stays open: what it shows beside the punch
      _lionLoad();
    });
  }

  /// (3.160.0, rcl-hr step 21) OUTSIDE a work place: the reason (spoken or typed), his voice and a photo of the camera first – then
  /// the same punch goes with them and WAITS for his steps (it counts only when the last step approved it).
  Future<void> _punchOutside() async {
    final h = hit;
    if (busy || me == null || h == null) return;
    final proof = await Navigator.of(context).push<OutsideProof>(hrRoute(OutsideReasonScreen(kind: _next, place: h.place.name, distance: h.distance)));
    if (proof == null || !mounted) return;
    await _punch(proof: proof);
  }

  AttendProblem _noNet() => AttendProblem('No network: attendance is marked only with the network on. Switch on mobile data or Wi-Fi and mark again.', 'Network नाही: हजेरी फक्त network चालू असताना लागते. Mobile data किंवा Wi-Fi चालू करून पुन्हा mark करा.', 'net');

  /// (3.255.0) taken, not confirmed: it is on the phone, exactly as taken, and goes by itself – never said to be marked before HR said so
  AttendProblem _waits(KeptPunch p) {
    final k = p.kind == 'in' ? 'IN' : 'OUT', t = indiaTime(p.atDevice);
    return AttendProblem('$k $t is NOT marked yet: HR did not confirm it. It is safe on this phone and is sent by itself as soon as HR answers – keep the app open for a moment. No need to press again.',
        '$k $t अजून लागलेले नाही: HR कडून खात्री आलेली नाही. ते या phone मध्ये सुरक्षित आहे आणि HR चे उत्तर येताच आपोआप पाठवले जाईल – App थोडा वेळ उघडे ठेवा. पुन्हा press करायची गरज नाही.', 'kept');
  }

  Future<void> _punch({OutsideProof? proof}) async {
    // (3.255.0) one press at a time – this page's and HR Home's; and never a new one while a punch of his still waits for HR
    if (busy || me == null || _held) return;
    if (AttendSender.going.isNotEmpty) {
      setState(() => err = _t('Your last press is still being sent – wait a moment, then look at Today.', 'तुमचा मागचा press अजून पाठवला जात आहे – थोडे थांबा, मग Today बघा.'));
      return;
    }
    final kind = _next;
    if (_onLeave != null) return; // (3.147.0) a day of his leave: the card says what to do
    // (20-11-2026) attendance needs the app's terms / location notice to be allowed: shown here when it is not in force yet
    final s0 = SessionScope.read(context);
    if (!AppConsent.ok(s0)) {
      if (!await showConsent(context) || !mounted) return;
    }
    setState(() {
      busy = true;
      err = '';
      done = '';
      outsideOffer = false;
    });
    try {
      // (24-12-2026) "No network" is shown: our server is asked FIRST – still none: said at once, before a selfie is taken for nothing; there again:
      // his day as it is now, and the punch goes on
      if (offline) {
        await _load(quiet: true);
        if (!mounted) return;
        if (offline) throw _noNet();
        if (_next != kind || _dayDone || _onLeave != null || _docsHeld) return; // (his day changed meanwhile: the page shows it)
      }
      // (3.263.0, rcl-hr min_shift – "in kel ki 2 hours nantr out krta yeil") OUT too soon after IN: his day is read again (the time may have come) – still too soon: said before a selfie
      if (kind == 'out' && (_inHere || me?['out_locked'] == true)) {
        _inHere = false;
        await _load(quiet: true);
        if (!mounted) return;
        if (me?['out_locked'] == true) throw AttendProblem('OUT can be marked after ${me?['out_after'] ?? ''}.', '${me?['out_after'] ?? ''} नंतर OUT मारता येईल.', 'tooearly');
      }
      final h = await _where(kind, proof != null), f = fix!;
      if (!mounted) return;
      // (3.255.0) the photo's address is asked WHILE the selfie is taken – one wait less after it; answered = HR is there, his press began with the network
      final cid = newPunchId();
      var reached = false;
      (int, int, String)? seal; // (3.263.0) HR's sealed time of THIS moment (selfieUrl `now`, `anchor_sig`) with the phone's running clock – a punch cut on its way is judged by it, not by the page's older one
      // (3.262.1) asked with his camera off too – there only to know that HR was reached: without it a punch cut on its way was taken for "no network" and dropped
      final early = _hr({'action': 'selfieUrl', 'client_id': cid}).then((u) {
        reached = true;
        if (u['now'] is num && '${u['anchor_sig'] ?? ''}'.isNotEmpty) unawaited(AttendKit.kit.elapsed().then<void>((e) { if (e != null) seal = ((u['now'] as num).toInt(), e, '${u['anchor_sig']}'); }, onError: (_) {}));
        return u;
      });
      early.ignore();
      // (3.111.0) the face is needed: registered first (once); then the living face – straight, a blink – gives the proof photo
      final Uint8List? raw;
      final noCam = _camOff.isNotEmpty;
      if (noCam) {
        raw = null; // his place only (3.245.0)
      } else if (_faceOn) {
        if (!await _faceReady() || !mounted) return;
        raw = await FaceKit.kit.check(context, stamp: '${_dmy('${me?['day'] ?? ''}')} · ${h.place.name}');
      } else {
        raw = attendSelfieForTest != null ? await attendSelfieForTest!(context) : await Navigator.of(context).push<Uint8List>(hrRoute(SelfieScreen(stamp: '${kind == 'out' ? 'OUT' : 'IN'} · ${_dmy('${me?['day'] ?? ''}')} · ${h.place.name}')));
      }
      if (raw == null && !noCam) {
        if (_autoOn && mounted) Navigator.of(context).pop(); // (one press) he went back from the selfie: where he came from
        return; // he went back: nothing taken
      }
      final jpg = raw == null ? null : smallJpg(raw);
      if (jpg == null && !noCam) throw AttendProblem('The photo could not be read – take it again.', 'Photo वाचता आला नाही – पुन्हा काढा.', 'selfie');
      if (noCam && widget.auto) {
        await Future<void>.delayed(const Duration(milliseconds: 700)); // "Camera is off for you – no selfie" is read
        if (!mounted) return;
      }
      if (widget.auto && mounted) {
        setState(() {
          _shot = jpg;
          _noPhoto = noCam;
        });
      }
      final info = await AttendKit.kit.info(), last = await store!.last();
      final sl = seal;
      final p = KeptPunch(
        cid: cid,
        kind: kind,
        lat: f.lat,
        lng: f.lng,
        acc: f.acc,
        atDevice: DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now(), isUtc: true).toIso8601String(),
        place: h.place.name,
        elapsed: await AttendKit.kit.elapsed(),
        anchorServer: sl != null ? sl.$1 : last?['now'] is num ? (last!['now'] as num).toInt() : null,
        anchorElapsed: sl != null ? sl.$2 : last?['anchor_elapsed'] is num ? (last!['anchor_elapsed'] as num).toInt() : null,
        anchorSig: sl != null ? sl.$3 : '${last?['anchor_sig'] ?? ''}', // (3.134.0) the server's seal of that time
        deviceId: info['id'] ?? '',
        model: info['model'] ?? '',
        os: info['os'] ?? '',
      );
      await store!.add(p, jpg, outside: proof?.toJson()); // on the phone first – whatever the network does (3.255.0: from outside too, with its reason and proof)
      var okTime = '';
      Map? warn; // (3.191.0) taken with his ONE warning of Lion (his papers)
      try {
        // (3.262.1) an earlier one still waits (HR cannot take it for hours): HR would say "mark IN first" to this one – it goes as a kept one, with its own time
        final r = await _send(p, live: kept.isEmpty, photo: jpg != null, early: early, heard: () => reached = true);
        if (r['docs'] is Map && (r['docs'] as Map)['warn'] == true) warn = r['docs'] as Map;
        await store!.remove(p.cid);
        await store!.patch({'punches': r['punches'], 'next': r['next'], 'phone': 'this'});
        if (kind == 'out') WorkOut.marked.value++; // (3.262.0) only said – HR Home asks afterwards what is left of his work; the OUT is done and waits for nothing
        if (proof == null) unawaited(AttendRemind.set({...?me, 'punches': r['punches'], 'next': r['next']})); // (the reminder of what was just marked goes; OUT's is set after IN)
        if (!mounted) return;
        final t = '${(r['punch'] as Map?)?['time'] ?? ''}';
        if (proof == null) okTime = t.isEmpty ? indiaTime(p.atDevice) : t; // (from outside it waits for its approval: never "marked")
        setState(() {
          me = {...?me, 'punches': r['punches'], 'next': r['next'], 'phone': 'this'};
          _inHere = kind == 'in';
          offline = false;
          done = proof != null
              ? _t('${kind == 'in' ? 'IN' : 'OUT'} from outside is sent – pending. ${r['waits'] ?? ''}', 'बाहेरून ${kind == 'in' ? 'IN' : 'OUT'} पाठवले – Pending. ${r['waits'] ?? ''}')
              : kind == 'in' ? _t('IN marked at $t – ${h.place.name}', '$t ला IN लागले – ${h.place.name}') : _t('OUT marked at $t – ${h.place.name}', '$t ला OUT लागले – ${h.place.name}');
        });
      } on ApiError catch (e) {
        if (punchRefused(e, live: true)) {
          // the server said no: he reads it now; (3.262.1) the reason stays on the phone too
          await store!.refuse(p, e.message, e.code, told: true).catchError((_) => store!.remove(p.cid));
          rethrow;
        }
        // (3.255.0 – "Internet बंद झाल्यास … punch सुरक्षित ठेव … network आल्यावर automatically sync कर") his press BEGAN with the network and HR did not
        // confirm it (the internet went, HR busy after every try): the punch stays on the phone as taken and goes by itself with the same number.
        if (reached || e.code != 'net') {
          final from = attendSender(s0), k = from == null ? await store!.kept() : await _sync.look(from, me: me, faceOn: _faceOn);
          if (mounted) {
            setState(() {
              kept = k;
              if (e.code == 'net') offline = true;
            });
          }
          throw _waits(p);
        }
        // (3.164.0, his decision of 21-11-2026 after the security scan: "offline punch not allow") NO NETWORK when he pressed = NO PUNCH: nothing is
        // taken (the phone's own clock and place cannot be trusted as the server's). He marks again when the network is back.
        await store!.remove(p.cid);
        if (mounted) setState(() => offline = true);
        throw _noNet();
      }
      // (3.191.0, rcl-hr step 31) marked – with his ONE warning: his papers are not right; from the next IN / OUT it stops
      if (warn != null && mounted) {
        unawaited(_lionLoad());
        if (await lionWarnDialog(context, warn) && mounted) await _uploadDocs();
      }
      // (3.105.0) from Home's strip: the punch the server took is said big, once – then Home again (its strip has turned)
      if (okTime.isNotEmpty && widget.quick && mounted) {
        final greet = Cheer.i.pick(kind); // (3.265.0) the greeting this phone has already – nothing is asked here
        await Navigator.of(context).push(hrRoute<void>(greet == null ? AttendDone(kind: kind, time: okTime, place: h.place.name) : GreetPage(kind: kind, time: okTime, place: h.place.name, g: greet)));
        if (mounted) Navigator.of(context).pop();
      }
    } on AttendProblem catch (e) {
      if (mounted) {
        setState(() {
          _shot = null;
          _noPhoto = false;
          err = _t(e.en, e.mr);
          outsideOffer = e.code == 'outside' && hit != null; // (3.160.0) outside his work place: he may punch from here with a reason (3.236.0: where somebody decides it – outsideNoFlow)
        });
      }
    } on ApiError catch (e) {
      // (3.147.0) the server: today is a day of his leave – the card with "Change leave days" instead of the message
      if (mounted) {
        // (3.245.0) the camera's days are over / were ended meanwhile: his day is read again – the selfie opens at his next press
        final again = _camOff.isNotEmpty && (e.code == 'selfie' || e.code == 'face');
        if (again) await _load(quiet: true);
        if (!mounted) return;
        setState(() {
          _noPhoto = false;
          if (again) {
            err = _t('Your camera is ON again – the selfie is needed. Press again.', 'तुमचा camera परत चालू आहे – selfie लागेल. पुन्हा press करा.');
          } else if (e.code == 'onleave' && e.data['leave'] is Map) {
            _leaveErr = e.data['leave'] as Map;
          } else if (e.code == 'policy' && e.data['policy'] is Map) {
            // (3.252.0) a company policy waits for him: its words here, the three steps open over the page (below)
            err = lionWord(e.data['policy'] as Map);
          } else if (e.code == 'docs' && e.data['docs'] is Map) {
            _docsStop = e.data['docs'] as Map; // (3.191.0) Lion: his papers – the card says why, in three languages, with "Upload documents"
          } else {
            err = e.message;
          }
        });
        if (e.code == 'policy' && await openPolicyGate(context, _hr) && mounted) {
          setState(() => err = '');
          toast(context, _t('Accepted. Now press again to mark.', 'Accept झाली. आता पुन्हा press करा.'));
        }
      }
    } catch (_) {
      if (mounted) setState(() => err = 'Something went wrong – please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context), emp = (me?['employee'] as Map?) ?? const {};
    final punches = [for (final x in (me?['punches'] as List? ?? const []).whereType<Map>()) x];
    final next = _next, phone = '${me?['phone'] ?? ''}', may = me?['may'] != false;
    final blocked = me == null || !may || dev || phone == 'other' || _places.isEmpty || _onLeave != null || _docsHeld;
    // (3.105.0) the sky says where his day stands: dawn – not marked; day – on duty; dusk – done; grey – it cannot be marked here / now
    final sky = skyOf(any: punches.isNotEmpty || kept.isNotEmpty, next: next, stopped: blocked || (hit != null && !hit!.inside));
    // (3.116.0) one press: while his place is read and the selfie is taken – only what is going on. (3.200.0 – his word: "one moment
    // madhe animation and unique kahi tri as professional haway") the radar over his place and the steps as they are done
    if (widget.auto && (!_autoDone || _autoOn) && err.isEmpty) {
      final stage = me == null ? 0 : _shot != null || _noPhoto ? 3 : (hit?.inside ?? false) ? 2 : 1;
      return PunchWait(stage: stage, kind: next, place: hit?.place.name ?? '', face: _shot, again: sendingAgain, noAnswer: sendingNet, camOff: _camOff.length >= 10 ? _dmy(_camOff) : _camOff);
    }
    return Scaffold(
      appBar: _head(context, sky, me == null ? '' : '${emp['name'] ?? s.name} · ${emp['code'] ?? ''}', next, punches),
      // (3.200.0 – his picture of 06-12-2026: "user location pasun lamb aahe but khali te slide to mark in … nko aahe") outside his work place
      // the slide is not shown – "Punch in from here – with reason" (or going inside: the place is read again by itself – _recheck) is the way
      bottomNavigationBar: me == null || loading || widget.embedded || (hit != null && !hit!.inside) ? null : _punchBar(next, blocked || _dayDone || _held),
      body: loading
          ? const SkeletonList(tiles: 1, rows: 4)
          : RefreshIndicator(
              onRefresh: () async {
                await _load(quiet: true);
                if (hit != null && !hit!.inside) await _recheck();
              },
              child: ListView(key: const Key('att-page'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 40), children: [
                if (me != null) ...[
                  if (offline) InfoLine(_t('No network on this phone – shown as read last. Attendance is marked only with the network on. When it is back, this page refreshes by itself.', 'या phone वर network नाही – शेवटचे वाचलेले दाखवले आहे. हजेरी फक्त network चालू असताना लागते. Network आले की हे page आपोआप ताजे होईल.'), icon: Icons.cloud_off_rounded, bad: true, help: false, key: const Key('att-offline')),
                  // ---- what stops a punch on this phone
                  // (3.227.0 – his words of 16-12-2026: "tyanch ky pending aahe tyana te fill krun submit krta yaw") what is missing – filled by himself
                  if (!may && recordMissing(me) != null) ...[
                    InfoLine(_t('Your employee record is not complete – missing: ${missingWords(recordMissing(me)!)}. Fill it and you can mark attendance at once.', 'तुमची employee माहिती अपूर्ण आहे – बाकी: ${missingWords(recordMissing(me)!)}. ती भरा, लगेच हजेरी लावता येईल.'), bad: true, help: false, key: const Key('att-incomplete')),
                    const SizedBox(height: 8),
                    hrButton('Complete it now', 'आता पूर्ण करा', key: const Key('att-complete'), onTap: _complete),
                    const SizedBox(height: 10),
                  ] else if (!may)
                    InfoLine(_t('Your employee record is not complete (date of birth, e-mail, mobile) – ask the HR office.', 'तुमची employee माहिती अपूर्ण आहे (जन्मतारीख, e-mail, mobile) – HR office ला सांगा.'), bad: true, help: false, key: const Key('att-incomplete')),
                  if (dev) InfoLine(_t('Developer Options are ON in this phone. Switch them off (Settings › Developer options), then come back – attendance cannot be marked until then.', 'या phone मध्ये Developer Options चालू आहेत. ते बंद करा (Settings › Developer options) आणि परत या – तोपर्यंत हजेरी लावता येणार नाही.'), bad: true, help: false, key: const Key('att-dev')),
                  // (3.232.0 – his answer of 17-12-2026: "'HR ला कळवा' button – HR ला लगेच notification") what only the HR office puts right: Tell HR
                  if (phone == 'other') ...[
                    InfoLine(_t('Your attendance is tied to another phone (${me?['phone_model'] ?? ''}). Only the HR Admin can release it – then this phone will work.', 'तुमची हजेरी दुसऱ्या phone ला बांधलेली आहे (${me?['phone_model'] ?? ''}). फक्त HR Admin तो सोडू शकतो – मग हा phone चालेल.'), bad: true, help: false, key: const Key('att-other')),
                    Padding(padding: const EdgeInsets.only(top: 8, bottom: 10), child: TellHr(ask: _hr, kind: 'phone')),
                  ],
                  if (_places.isEmpty) ...[
                    InfoLine(_t('No work place is set for you yet – ask the HR office.', 'तुमच्यासाठी अजून work place ठरवलेले नाही – HR office ला सांगा.'), bad: true, help: false, key: const Key('att-noplace')),
                    Padding(padding: const EdgeInsets.only(top: 8, bottom: 10), child: TellHr(ask: _hr, kind: 'place')),
                  ],
                  if (_onLeave != null) _leaveCard(_onLeave!),
                  // (3.191.0, rcl-hr step 31) Lion: his papers – why IN / OUT stops (or his one warning), in three languages; "Upload documents"
                  if (_docsStop != null)
                    LionCard(words: _docsStop!, onUpload: _uploadDocs, key: const Key('att-docs'))
                  else if (_lion?['held'] == true && _lion?['words'] is Map)
                    LionCard(words: _lion!['words'] as Map, stop: _lion!['warned'] == true, onUpload: _uploadDocs, key: const Key('att-docs')),
                  // (3.110.0) once a day / closed by itself – said plainly, with what he can do
                  if (_closed.isNotEmpty)
                    InfoLine(_t('OUT was not marked: today was closed by itself at $_closed and counts as absent. Regularize the day (Regularization).', 'OUT लावले नाही: आजचा दिवस $_closed ला आपोआप बंद झाला आणि गैरहजर धरला आहे. दुरुस्तीसाठी विनंती करा (Requests).'), bad: true, help: false, key: const Key('att-closed'))
                  else if (_dayDone)
                    InfoLine(_t('Today\'s attendance is done – one IN and one OUT a day. A mistake: regularize the day (Regularization).', 'आजची हजेरी पूर्ण – दिवसात एकदाच IN आणि एकदाच OUT. चूक झाली असेल तर दुरुस्तीसाठी विनंती करा (Requests).'), icon: Icons.check_circle_rounded, help: false, key: const Key('att-once')),
                  const SizedBox(height: 4),
                  // ---- where I am and whose phone this is (3.107.0): two small chips. The place's chip is the "check" too – a tap
                  // looks where he stands; outside his place the drawing shows how far he is.
                  // (3.163.0, asked 21-11-2026 with his picture: "ethe pn google map yeyla hawa") the drawing is now THE MAP – Google's where
                  // the key is set (as Home's and the big map's): his work place with its ring and where he stands. It stays still here;
                  // the line under it still says how far he is.
                  if (hit != null && !hit!.inside) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(key: const Key('att-map'), height: 190, child: IgnorePointer(child: PlacesMap(places: [hit!.place], fix: fix, live: false))),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _chip(
                      key: const Key('att-where'),
                      tapKey: const Key('att-look'),
                      dot: hit == null ? C.slate : hit!.inside ? C.green : C.red,
                      text: looking
                          ? '…'
                          : hit == null
                              ? _places.map((p) => p.name).join(', ')
                              : hit!.inside
                                  ? '${hit!.place.name} · ${_t('inside', 'आत')}'
                                  : _t('Outside – ${hit!.distance} m from ${hit!.place.name}', 'बाहेर – ${hit!.place.name} पासून ${hit!.distance} m'),
                      onTap: blocked || busy || looking ? null : _look,
                    ),
                    if (phone == 'this') _chip(key: const Key('att-phone'), dot: C.green, text: _t('This phone', 'हा phone')),
                  ]),
                ],
                if (done.isNotEmpty) InfoLine(done, icon: Icons.check_circle_rounded, key: const Key('att-done')),
                if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('att-err')),
                // (3.263.0) OUT only so many hours after IN – from what time (rcl-hr lib/attpolicy.js min_shift; not there = no such rule)
                if (next == 'out' && me?['out_locked'] == true && !busy) InfoLine(_t('OUT can be marked after ${me?['out_after'] ?? ''}.', '${me?['out_after'] ?? ''} नंतर OUT मारता येईल.'), icon: Icons.schedule_rounded, help: false, key: const Key('att-out-after')),
                // (3.236.0, rcl-hr lib/wfroute.js – myAttend outside_ok) nobody is set to decide a punch from outside on his site: the words, no button
                if (outsideOffer && !busy && me?['outside_ok'] == false)
                  NoFlowCard(me?['outside_words'], key: const Key('att-outside-noflow'))
                else if (outsideOffer && !busy)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: FilledButton.icon(
                      key: const Key('att-outside'),
                      onPressed: _punchOutside,
                      icon: const Icon(Icons.near_me_outlined),
                      label: Text(_next == 'out' ? 'Punch out from here – with reason' : 'Punch in from here – with reason', mr: _next == 'out' ? 'इथून Punch out – कारणासह' : 'इथून Punch in – कारणासह'),
                    ),
                  ),
                for (final r in _sync.refused) InfoLine(_t('A punch kept on the phone was not taken: $r', 'Phone मध्ये ठेवलेली हजेरी घेतली गेली नाही: $r'), bad: true, help: false),
                if (me != null) ...[
                  // ---- kept on the phone
                  if (kept.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _card([
                      Text(_t('Not marked yet – waiting for HR (${kept.length})', 'अजून लागलेली नाही – HR ची वाट पाहत आहे (${kept.length})'), style: TextStyle(fontSize: 13, color: sk.muted, fontWeight: FontWeight.w700)),
                      if (_sync.why.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: m.Text(_sync.why, key: const Key('att-kept-why'), style: TextStyle(fontSize: 12.5, color: sk.muted))),
                      for (final k in kept) _row(k.kind, indiaTime(k.atDevice), k.place, _t('Kept', 'ठेवले'), C.amber, C.amberSoft, Key('att-kept-${k.kind}')),
                      Align(alignment: Alignment.centerLeft, child: TextButton.icon(key: const Key('att-send'), onPressed: busy ? null : () => _load(), icon: const Icon(Icons.cloud_upload_rounded), label: Text(_t('Send now', 'आता पाठवा')))),
                    ]),
                  ],
                  // ---- today's punches, in one card
                  const SizedBox(height: 14),
                  _card([
                    Text('Today', mr: 'आज', style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.classic ? null : sk.ink)),
                    if (punches.isEmpty) Padding(padding: const EdgeInsets.only(top: 8, bottom: 6), child: Text(_t('No punch yet.', 'अजून नोंद नाही.'), style: TextStyle(fontSize: 14, color: sk.faint))),
                    for (final p in punches)
                      _row('${p['kind']}', '${p['time'] ?? ''}', _placeName('${p['place_id'] ?? ''}'), p['status'] == 'review' ? _t('To be checked', 'तपासणी') : p['offline'] == true ? _t('Sent later', 'नंतर पाठवले') : '',
                          p['status'] == 'review' ? C.amber : C.slate, p['status'] == 'review' ? C.amberSoft : C.slateSoft, Key('att-p-${p['id']}')),
                  ]),
                  // ---- his month, his leave, his requests (3.108.0: what waits for him of his team is inside "Requests")
                  const SizedBox(height: 14),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: _tile(const Key('att-month'), '${_monthDays('${me?['day'] ?? ''}')}', C.blue, C.blueSoft, 'This month', 'हा महिना', () => Navigator.of(context).push(hrRoute<void>(AttendMonthScreen(ask: _hr, who: '${emp['name'] ?? s.name} · ${emp['code'] ?? ''}'))))),
                    const SizedBox(width: 10),
                    Expanded(child: _tile(const Key('att-leave'), 'L', kPurple, const Color(0xFFE8F0F6), 'Leave', 'रजा', () => Navigator.of(context).push(hrRoute<void>(LeaveScreen(ask: _hr))))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _tile(const Key('att-reqs'), 'R', const Color(0xFF8A5A00), const Color(0xFFFFF3D1), 'Regularization', 'Regularization', () async {
                      await Navigator.of(context).push(hrRoute<void>(AttendRegsScreen(ask: _hr)));
                      _team();
                    }, badge: teamWait)),
                  ]),
                ],
              ]),
            ),
    );
  }

  // (3.147.0) today is a day of his leave: what it is, and the way to work today
  Widget _leaveCard(Map lv) {
    final from = '${lv['from'] ?? ''}', to = '${lv['to'] ?? from}', wait = '${lv['status']}' == 'pending';
    final span = '${_dmy(from)}${to != from ? ' – ${_dmy(to)}' : ''}';
    return Container(
      key: const Key('att-onleave'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(color: C.amberSoft, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.amber.withValues(alpha: .5))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Icon(Icons.beach_access_rounded, size: 20, color: Color(0xFF8A5A00)),
          const SizedBox(width: 8),
          Expanded(child: m.Text(_t('You are on leave today', 'आज तुमची रजा आहे'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Color(0xFF5B4A14)))),
        ]),
        const SizedBox(height: 4),
        m.Text(_t('Leave $span${wait ? ' (waiting for approval)' : ''}. To work today, make your leave shorter – then mark IN.', 'रजा $span${wait ? ' (मंजुरीसाठी प्रलंबित)' : ''}. आज कामावर हजेरीसाठी रजेचे दिवस कमी करा – मग IN लावा.'),
            style: const TextStyle(fontSize: 13.5, color: Color(0xFF5B4A14), height: 1.35)),
        const SizedBox(height: 10),
        hrButton('Change leave days', 'रजेचे दिवस बदला', key: const Key('att-leave-change'), onTap: busy ? null : _changeLeave),
      ]),
    );
  }

  Widget _card(List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        decoration: sk.box(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children),
      );

  Widget _chip({required Key key, Key? tapKey, required Color dot, required String text, VoidCallback? onTap}) => GestureDetector(
        key: tapKey,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          key: key,
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: sk.box(radius: 16),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 9, height: 9, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Flexible(child: m.Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.25))),
          ]),
        ),
      );

  // the days of the month of [ymd] – the sign of "This month" (30)
  int _monthDays(String ymd) {
    final d = DateTime.tryParse('${ymd}T00:00:00Z') ?? DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now(), isUtc: true);
    return DateTime.utc(d.year, d.month + 1, 0).day;
  }

  Widget _tile(Key key, String sign, Color c0, Color soft0, String en, String mr, VoidCallback onTap, {int badge = 0}) {
    final (Color c, Color soft) = sk.tint(c0, soft0);
    return Press(
        key: key,
        onTap: onTap,
        radius: 18,
        color: sk.card,
        border: sk.cardLine,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(13)), child: m.Text(sign, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: c))),
            if (badge > 0) Positioned(right: -10, top: -6, child: Pill('$badge', color: Colors.white, bg: C.red)),
          ]),
          const SizedBox(height: 7),
          Text(en, mr: mr, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.classic ? null : sk.ink)),
        ]),
      );
  }

  /// (3.105.0) The page's head: the sky of his day, his name and code, where today stands – and the sun (IN / OUT), the moon
  /// when today is done. Taller than the letters it holds; with very big letters the lowest line is cut, nothing overflows.
  PreferredSizeWidget _head(BuildContext context, Sky sky, String who, String next, List<Map> punches) {
    final lastP = punches.isEmpty ? null : punches.last;
    var tin = '';
    for (final p in punches.reversed) {
      if (p['kind'] == 'in') {
        tin = '${p['time'] ?? ''}';
        break;
      }
    }
    final since = sky == Sky.day && kept.isEmpty ? tin : ''; // (3.265.0) from when – never how many hours
    if (!sk.classic) return _lookHead(context, sky, who, next, lastP, since);
    return PreferredSize(
      preferredSize: const Size.fromHeight(176),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: skyDown(sky), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28))),
        child: SafeArea(
          bottom: false,
          child: Stack(children: [
            Positioned(right: 20, bottom: 18, child: SunDisc(size: 88, label: next == 'in' ? 'IN' : 'OUT', moon: sky == Sky.dusk, dim: sky == Sky.grey)),
            Positioned.fill(
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  maxHeight: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 52, 0),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        IconButton(tooltip: MaterialLocalizations.of(context).backButtonTooltip, onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
                        const Expanded(child: Text('My attendance', mr: 'माझी हजेरी', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white))),
                      ]),
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 76, top: 2),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (who.isNotEmpty) Text(who, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: .9))),
                          const SizedBox(height: 8),
                          if (lastP == null && kept.isEmpty)
                            const Text('Not marked yet', mr: 'अजून लावलेली नाही', key: Key('att-state'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Colors.white))
                          else
                            Text(
                                kept.isNotEmpty
                                    ? '${kept.last.kind == 'in' ? 'IN' : 'OUT'} ${indiaTime(kept.last.atDevice)}'
                                    : '${lastP!['kind'] == 'in' ? 'IN' : 'OUT'} ${lastP['time'] ?? ''}',
                                key: const Key('att-state'),
                                maxLines: 1,
                                style: const TextStyle(fontFamily: 'Montserrat', fontSize: 27, fontWeight: FontWeight.w800, color: Colors.white)),
                          if (since.isNotEmpty) Text('On duty since $since', mr: '$since पासून कामावर', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: .95))),
                          if (sky == Sky.dusk) Text('Today\'s attendance is done', mr: 'आजची हजेरी पूर्ण', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: .95))),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
            Positioned(top: 2, right: 4, child: IconButton(tooltip: tr('Refresh'), onPressed: busy ? null : () => _load(), icon: const Icon(Icons.refresh_rounded, color: Colors.white))),
          ]),
        ),
      ),
    );
  }

  /// (3.114.0) The head in the attendance app: no sky – the title, who he is, and a card that says where today stands with its
  /// round sign (gold IN, red OUT, silver when today is done, pale when it cannot be marked).
  PreferredSizeWidget _lookHead(BuildContext context, Sky sky, String who, String next, Map? lastP, String since) {
    final state = lastP == null && kept.isEmpty
        ? _t('Not marked yet', 'अजून लावलेली नाही')
        : kept.isNotEmpty
            ? '${kept.last.kind == 'in' ? 'IN' : 'OUT'} ${indiaTime(kept.last.atDevice)}'
            : '${lastP!['kind'] == 'in' ? 'IN' : 'OUT'} ${lastP['time'] ?? ''}';
    final under = since.isNotEmpty ? _t('On duty since $since', '$since पासून कामावर') : sky == Sky.dusk ? _t('Today\'s attendance is done', 'आजची हजेरी पूर्ण') : who;
    return PreferredSize(
      preferredSize: const Size.fromHeight(160),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SysBars.on(darkTop: sk.dark, darkBottom: sk.dark),
        child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [sk.bgTop, sk.bg])),
        child: SafeArea(
          bottom: false,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxHeight: double.infinity,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (widget.embedded) const SizedBox(width: 18, height: 48) else Padding(padding: const EdgeInsets.fromLTRB(16, 4, 12, 4), child: hrIconBox(Icons.arrow_back_ios_new_rounded, size: 40, icon: 17, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: () => Navigator.of(context).maybePop())),
                  Expanded(child: Text('My attendance', mr: 'माझी हजेरी', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 21, fontWeight: FontWeight.w800, color: sk.ink))),
                  Padding(padding: const EdgeInsets.only(right: 16), child: hrIconBox(Icons.refresh_rounded, size: 40, icon: 20, tooltip: tr('Refresh'), onTap: busy ? null : () => _load())),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                    decoration: sk.box(radius: 22),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          if (who.isNotEmpty && under != who) m.Text(who, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted)),
                          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(state, key: const Key('att-state'), maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: 25, fontWeight: FontWeight.w800, color: sk.ink, height: 1.2))),
                          if (under.isNotEmpty) m.Text(under, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
                        ]),
                      ),
                      const SizedBox(width: 10),
                      MarkDisc(size: 64, label: next == 'in' ? 'IN' : 'OUT', out: next != 'in', done: sky == Sky.dusk, dim: sky == Sky.grey),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      )),
    );
  }

  /// (24-12-2026) what the bar says while an IN / OUT is being marked
  String get _waitWords => offline
      ? _t('No network – trying…', 'Network नाही – प्रयत्न सुरू…')
      : sendingAgain > 0
          ? _t('${sendingNet ? 'Internet is slow' : 'HR is busy'} – sending again (${sendingAgain + 1} of ${kPunchTries + 1})…', '${sendingNet ? 'Internet slow आहे' : 'HR व्यस्त आहे'} – पुन्हा पाठवत आहे (${sendingAgain + 1} / ${kPunchTries + 1})…')
          : _t('Please wait…', 'थोडे थांबा…');

  /// (3.105.0) The one button, always at the thumb: the selfie and the punch. Off (pale) when attendance cannot be marked.
  /// (3.108.0, his screens) a dark bar with the sun on its left – "Slide to mark IN / OUT": the sun is pulled to the right (past
  /// the middle), or the bar is touched; both do the same – his place is read, the selfie, the punch.
  Widget _punchBar(String next, bool blocked) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: LayoutBuilder(builder: (context, box) {
            final room = (box.maxWidth - 58).clamp(0.0, 2000.0), off = blocked || busy;
            return GestureDetector(
              onHorizontalDragUpdate: off ? null : (d) => setState(() => slide = (slide + d.delta.dx).clamp(0.0, room)),
              onHorizontalDragEnd: off
                  ? null
                  : (_) {
                      final go = slide > room * .5;
                      setState(() => slide = 0);
                      if (go) _punch();
                    },
              onHorizontalDragCancel: () {
                if (slide != 0) setState(() => slide = 0);
              },
              child: SizedBox(
                height: 58,
                child: FilledButton(
                  key: const Key('att-punch'),
                  style: FilledButton.styleFrom(shape: const StadiumBorder(), backgroundColor: sk.classic ? sk.accent : (sk.dark ? const Color(0xFF222226) : const Color(0xFF0F1F3D)), disabledBackgroundColor: sk.classic ? C.slateSoft : sk.blank, padding: const EdgeInsets.all(6)),
                  onPressed: off ? null : _punch,
                  // (24-12-2026) what is going on, in words – the ring was white on the pale bar: nobody saw that it was working
                  child: busy
                      ? Row(key: const Key('att-wait'), mainAxisAlignment: MainAxisAlignment.center, children: [
                          SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: sk.accent, strokeWidth: 3)),
                          const SizedBox(width: 12),
                          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(_waitWords, maxLines: 1, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)))),
                        ])
                      : Stack(alignment: Alignment.centerLeft, children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 62, right: 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(_held ? _t('Your punch waits – sent by itself', 'तुमची हजेरी वाट पाहत आहे – आपोआप जाईल') : _dayDone ? _t('Today\'s attendance is done', 'आजची हजेरी पूर्ण') : next == 'in' ? _t('Slide to mark IN', 'IN लावण्यासाठी सरकवा') : _t('Slide to mark OUT', 'OUT लावण्यासाठी सरकवा'), maxLines: 1, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: blocked ? sk.faint : Colors.white)),
                              ),
                            ),
                          ),
                          Transform.translate(offset: Offset(slide, 0), child: sk.classic ? SunDisc(size: 46, label: next == 'in' ? 'IN' : 'OUT', dim: blocked) : MarkDisc(size: 46, label: next == 'in' ? 'IN' : 'OUT', out: next != 'in', dim: blocked)),
                        ]),
                ),
              ),
            );
          }),
        ),
      );

  String _placeName(String id) {
    for (final p in _places) {
      if (p.id == id) return p.name;
    }
    return '';
  }

  Widget _row(String kind, String time, String place, String note, Color c0, Color soft0, Key key) {
    final (Color c, Color soft) = sk.tint(c0, soft0);
    final io = kind == 'in' ? sk.tint(C.greenDark, C.greenSoft) : sk.tint(C.orange, C.orangeSoft);
    return Padding(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Pill(kind == 'in' ? 'IN' : 'OUT', color: io.$1, bg: io.$2),
          const SizedBox(width: 12),
          Text(time, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: sk.classic ? null : sk.ink)),
          const SizedBox(width: 12),
          Expanded(child: Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: sk.muted))),
          // (a short note – at most 130 wide; the place's name takes the rest and is cut first)
          if (note.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxWidth: 130),
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(30)),
              child: Text(note, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c)),
            ),
        ]),
      );
  }
}

/// The selfie of a punch: the front camera. Proof only – nothing says WHO it is. (3.200.0 – his word: "proper face ch yeyla hawa …
/// mala fkt face haway") only a face that fills the oval is taken (punch_look.dart – ML Kit on the phone: a face, its size, where,
/// its turn), by itself after a moment or with the button; the photo kept is the face with a little around it. Gives that photo, or
/// nothing when he goes back. The face finder not there on a phone: the button takes the photo as before.
class SelfieScreen extends StatefulWidget {
  const SelfieScreen({super.key, this.stamp = ''});

  /// (3.105.0) shown under the picture: the day and the work place of this punch (on the screen only – the punch itself carries
  /// its time and place; nothing is written into the photo).
  final String stamp;
  @override
  State<SelfieScreen> createState() => _SelfieScreenState();
}

class _SelfieScreenState extends State<SelfieScreen> {
  CameraController? cam;
  CameraDescription? lens;
  FaceDetector? det;
  String err = '', note = '';
  bool taking = false, stop = false, free = false, _busy = false;
  SelfieFit fit = SelfieFit.waiting;
  DateTime? _okSince;
  double hold = 0;
  int faults = 0;

  /// (3.200.0) how long a face must stay right before it is taken by itself
  static const holdFor = Duration(milliseconds: 900);

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final all = await availableCameras();
      if (all.isEmpty) throw StateError('none');
      final l = all.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => all.first);
      lens = l;
      // (3.200.0) the camera's own frames are read on the phone – is a face filling the oval (ML Kit: a face, its size, where, its turn)
      final c = CameraController(l, ResolutionPreset.medium, enableAudio: false, imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      det = FaceDetector(options: FaceDetectorOptions(performanceMode: FaceDetectorMode.fast, minFaceSize: .15));
      setState(() => cam = c);
      await c.startImageStream(_frame);
    } catch (_) {
      if (mounted) setState(() => err = phoneWords(bi('The camera could not be opened – allow the camera for the app (Settings › Apps › Sketchline › Permissions).', 'Camera उघडला नाही – app ला camera ची परवानगी द्या (Settings › Apps › Sketchline › Permissions).', '\n')));
    }
  }

  @override
  void dispose() {
    stop = true;
    cam?.dispose();
    det?.close();
    super.dispose();
  }

  /// One frame of the camera: the faces in it, as the rules read them. Frames that come while one is being read are let go.
  Future<void> _frame(CameraImage im) async {
    if (_busy || stop || taking || free || !mounted) return;
    _busy = true;
    try {
      final turn = lens?.sensorOrientation ?? 270, input = camInput(im, turn), d = det;
      if (input != null && d != null) {
        final faces = await d.processImage(input);
        final up = turn == 90 || turn == 270, w = (up ? im.height : im.width).toDouble(), h = (up ? im.width : im.height).toDouble();
        final big = faces.isEmpty ? null : ([...faces]..sort((a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(a.boundingBox.width * a.boundingBox.height))).first;
        final f = selfieFit(faces: [for (final x in faces) x.boundingBox], w: w, h: h, yaw: big?.headEulerAngleY ?? 0, pitch: big?.headEulerAngleX ?? 0);
        faults = 0;
        final now = DateTime.now();
        _okSince = f == SelfieFit.ok ? (_okSince ?? now) : null;
        final hd = _okSince == null ? 0.0 : (now.difference(_okSince!).inMilliseconds / holdFor.inMilliseconds).clamp(0.0, 1.0);
        if (mounted && (f != fit || hd != hold)) {
          setState(() {
            fit = f;
            hold = hd;
            if (f == SelfieFit.ok) note = '';
          });
        }
        if (f == SelfieFit.ok && hd >= 1) {
          _busy = false;
          await _take();
          return;
        }
      }
    } catch (e) {
      // the face finder comes from Google Play services: not there yet / not working on this phone – the photo with the button, as before
      if (mlWaiting(e) || ++faults >= 25) {
        if (mounted) {
          setState(() {
            free = true;
            note = bi('The face finder is not ready on this phone – take the photo with the button.', 'या phone वर चेहरा ओळखणारे अजून तयार नाही – बटणाने photo घ्या.', '\n');
          });
        }
      }
    }
    _busy = false;
  }

  Future<void> _take() async {
    final c = cam;
    if (c == null || taking) return;
    setState(() => taking = true);
    try {
      try {
        await c.stopImageStream();
      } catch (_) {/* not streaming */}
      final x = await c.takePicture(), b = await x.readAsBytes();
      Uint8List? out = b;
      if (!free && det != null) {
        // the photo itself is read again: only a face that fills the oval is taken – and only the face is kept
        final faces = await det!.processImage(InputImage.fromFilePath(x.path));
        final big = faces.isEmpty ? null : ([...faces]..sort((a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(a.boundingBox.width * a.boundingBox.height))).first;
        final (f, face) = selfieFromPhoto(b, [for (final y in faces) y.boundingBox], yaw: big?.headEulerAngleY ?? 0, pitch: big?.headEulerAngleX ?? 0);
        out = face;
        if (face == null && mounted) {
          final w = selfieWords(f);
          setState(() {
            taking = false;
            fit = f;
            hold = 0;
            _okSince = null;
            note = bi('Not taken: ${w.$1.toLowerCase()} in the photo – try again.', 'घेतला नाही: photo मध्ये – ${w.$2}. पुन्हा करा.', '\n');
          });
        }
      }
      try {
        await File(x.path).delete();
      } catch (_) {/* the phone clears its own cache */}
      if (out != null) {
        if (mounted) Navigator.of(context).pop(out);
        return;
      }
      if (mounted && !stop) await c.startImageStream(_frame);
    } catch (_) {
      if (mounted) {
        setState(() {
          taking = false;
          note = bi('The photo could not be taken – try again.', 'Photo काढता आला नाही – पुन्हा करा.', '\n');
        });
        try {
          if (!stop) await c.startImageStream(_frame);
        } catch (_) {/* the button is there */}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = cam;
    if (c == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text(bi('Selfie – only your face', 'Selfie – फक्त चेहरा'), style: const TextStyle(color: Colors.white, fontSize: 17))),
        body: Center(child: err.isEmpty ? const CircularProgressIndicator(color: Colors.white) : Padding(padding: const EdgeInsets.all(24), child: Text(err, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4)))),
      );
    }
    return SelfieView(
      preview: FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: c.value.previewSize?.height ?? 480, height: c.value.previewSize?.width ?? 640, child: CameraPreview(c))),
      fit: fit,
      hold: hold,
      stamp: widget.stamp,
      note: note,
      busy: taking,
      free: free,
      onTake: _take,
    );
  }
}

/// His month: each day with what it counts as, its first IN and last OUT, as the server has them.
/// (3.117.0) The month's PDF given to the person (the phone's share sheet: save it, send it) – replaceable in a test.
Future<void> Function(Uint8List bytes, String name) attendPdfOut = (bytes, name) async {
  // (3.153.0) Android: straight into the phone's Downloads, with a notification that opens it; else the share sheet as before
  if (await AttendKit.kit.saveDownload(bytes, name, 'application/pdf', Lang.i.pair('Downloaded – touch to open', 'Download झाले – उघडण्यासाठी touch करा'))) return;
  await handOver(bytes, name, 'application/pdf');
};

/// (3.118.0) The logo of the PDF's head (the app's own picture, read and made a JPEG) – replaceable in a test.
Future<PdfLogo?> Function(String company) attendPdfLogo = pdfLogo;

class AttendMonthScreen extends StatefulWidget {
  const AttendMonthScreen({super.key, required this.ask, this.who = '', this.embedded = false});

  /// (3.116.0, "ek feture ekach thikani asaw") the Attendance page of the attendance app's bar: the month and nothing else –
  /// no way back in its head, and the way to his requests (to set a day right) under the calendar.
  final bool embedded;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> body) ask;

  /// his name and code, said in the head
  final String who;
  @override
  State<AttendMonthScreen> createState() => _AttendMonthScreenState();
}

class _AttendMonthScreenState extends State<AttendMonthScreen> {
  String month = '', err = '', today = '', sel = ''; // sel: the day opened under the calendar
  List<String> rules = []; // (3.118.0) the site's rules in words, as the HR server says them – the PDF's note
  List<Map> days = [], every = []; // (every: each day of the month as the server said it – the PDF's rows)
  Map total = const {};
  int regDays = 0;
  Map reg = const {}; // (3.204.0, rcl-hr of 09-12-2026) this month closed for a request – his salary of it paid / the HO HR approved it
  bool loading = true, making = false;

  @override
  void initState() {
    super.initState();
    month = indiaDay(AttendKit.kit.now()).substring(0, 7);
    _load();
  }

  /// The server's answer for a month, put on the page.
  void _take(Map<String, dynamic> j) {
    // (rcl-hr step 5) every day of the month with what it counts as; before it: only the days with a punch
    final all = [for (final x in (j['all'] as List? ?? const []).whereType<Map>()) x];
    today = '${j['today'] ?? indiaDay(AttendKit.kit.now())}';
    every = all.isNotEmpty ? all : [for (final x in (j['days'] as List? ?? const []).whereType<Map>()) x];
    rules = [for (final x in (j['rules'] as List? ?? const [])) '$x'];
    days = all.isNotEmpty ? [for (final d in all) if ('${d['code'] ?? ''}'.isNotEmpty || (d['punches'] is num && (d['punches'] as num) > 0)) d] : [for (final x in (j['days'] as List? ?? const []).whereType<Map>()) x];
    total = (j['total'] as Map?) ?? const {};
    regDays = j['reg_days'] is num ? (j['reg_days'] as num).toInt() : 0;
    reg = j['reg'] is Map ? j['reg'] as Map : const {};
    loading = false;
  }

  /// (3.154.0, asked 21-11-2026: "attendance tab nehmi server kadhun data ghetoy … cache data dakhwel … new lagech disel") the
  /// month as it was read the last time is shown at once; the server is asked in the same moment and its answer takes its place.
  /// (3.232.0 – his words of 17-12-2026: "SALARY CHE APAN ATTENDACE MADEH SHOW KEL AAHE TYALA TITHE NAKO TITHE AS IT IS ATTENDACCE SARKEH ADHI JAS
  /// HOT TAS RAHUDE") no salary on the attendance page or its PDF any more – it is on HR Home → Salary (hr_me.dart SalarySlipsScreen)
  Future<void> _load() async {
    final asked = month, key = 'myMonth:$asked', kept = HrCache.now(key);
    setState(() {
      err = '';
      _src = kept != null ? 'saved' : ''; // (3.171.0 patch 4 – SNI picture 5)
      if (kept != null) {
        _take(kept);
      } else {
        loading = true;
      }
    });
    if (kept == null) {
      final k = await HrCache.read(key);
      if (!mounted) return;
      if (k != null && loading && month == asked) {
        setState(() {
          _take(k);
          _src = 'saved';
        });
      }
    }
    try {
      final j = await widget.ask({'action': 'myMonth', 'month': asked});
      HrCache.put(key, j);
      if (!mounted || month != asked) return; // (he went on to another month meanwhile)
      setState(() {
        _take(j);
        _src = afterAnswer(_src);
      });
    } catch (e) {
      if (mounted && month == asked) {
        setState(() {
          loading = false;
          // (3.157.0) the month is on the page (what was read before) and only the network did not answer: nothing red
          err = e is ApiError && e.code == 'net' && every.isNotEmpty ? '' : errText(e);
          if (e is ApiError && e.code == 'net' && every.isNotEmpty) _src = 'stale';
        });
      }
    }
  }

  /// (3.171.0 patch 4 – SNI picture 5) 'saved' / 'live' / 'stale' / '' – the line under the header.
  String _src = '';

  void _move(int by) {
    if (loading) return;
    final y = int.parse(month.substring(0, 4)), m = int.parse(month.substring(5, 7)), d = DateTime.utc(y, m + by, 1);
    if (by > 0 && '${d.year}-${d.month.toString().padLeft(2, '0')}'.compareTo(indiaDay(AttendKit.kit.now()).substring(0, 7)) > 0) return; // not a month to come
    month = '${d.year}-${d.month.toString().padLeft(2, '0')}';
    sel = '';
    _load();
  }

  // a day gone that can still be asked for (the server's days back)
  bool _canAsk(String day) {
    if (reg['closed'] == true || regDays <= 0 || today.isEmpty || day.compareTo(today) >= 0) return false;
    final t = DateTime.tryParse('${today}T00:00:00Z'), d = DateTime.tryParse('${day}T00:00:00Z');
    return t != null && d != null && t.difference(d).inDays <= regDays;
  }

  Future<void> _ask(Map d) async {
    if (isNoFlow(reg['flow'])) return showNoFlow(context, (reg['flow'] as Map)['words']);      // (3.236.0, rcl-hr lib/wfroute.js) nobody set to decide it: the words
    final ok = await askRegularize(context, widget.ask, '${d['day']}', inNow: '${d['in'] ?? ''}', outNow: '${d['out'] ?? ''}', code: '${d['code'] ?? ''}');
    if (!ok || !mounted) return;
    donePop(context, _t('Request sent', 'विनंती पाठवली'), detail: _t('It counts when it is approved.', 'मंजूर झाल्यावर धरले जाईल.'));
  }

  /// (3.117.0, "user application madhun attednnce pdf download kru shakel … kontya hi month chi") the month shown, as a PDF:
  /// the company and the site, the month and its period, every day in a row, the month's count under it.
  Future<void> _pdf() async {
    if (making || loading) return;
    setState(() => making = true);
    try {
      final s = SessionScope.read(context), who = widget.who.split(' · ');
      final name = who.first.trim().isEmpty ? s.name : who.first.trim(), code = who.length > 1 ? who.last.trim() : '';
      final hs = hrSite(s) ?? s.site, company = (hs?.company ?? '').isNotEmpty ? hs!.company : (s.company.isNotEmpty ? s.company : 'Attendance');
      final now = DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now() + 19800000, isUtc: true).toIso8601String();
      final bytes = await attendancePdf(company: company, site: hs?.name ?? s.siteName, name: name, code: code, month: month, days: every, total: total, rules: rules, logo: await attendPdfLogo(company), made: '${now.substring(8, 10)}/${now.substring(5, 7)}/${now.substring(0, 4)} ${now.substring(11, 16)}');
      await attendPdfOut(bytes, 'Attendance_${code.isEmpty ? name : code}_$month.pdf');
    } catch (_) {
      if (mounted) toast(context, _t('The PDF could not be made – try again.', 'PDF बनली नाही – पुन्हा करा.'));
    }
    if (mounted) setState(() => making = false);
  }

  static const _names = {'P': 'Present', 'HD': 'Half day', 'A': 'Absent', 'L': 'Leave', 'WO': 'Weekly off', 'H': 'Holiday', 'WOP': 'Worked on off', 'HP': 'Worked on holiday', 'IN': 'At work', 'MIS': 'No OUT'};
  static const _green = (kPresent, kPresentSoft), _yellow = (Color(0xFF8A5A00), Color(0xFFFFF3D1)), _red = (Color(0xFFC22A1B), Color(0xFFFFE6E3)), _leave = (kPurple, Color(0xFFE8F0F6)), _off = (Color(0xFF7B839C), Color(0xFFE4E7F0));
  (Color, Color) _look(String c) {
    final p = switch (c) {
      'P' || 'WOP' || 'HP' || 'IN' => _green,
      'HD' => _yellow,
      'A' || 'MIS' => _red,
      'L' => _leave,
      _ => _off,
    };
    return sk.tint(p.$1, p.$2); // (3.114.0) on the dark look: the same colour, lighter, on a thin tile of itself
  }

  /// (3.107.0, asked 12-11-2026: "employee monthly bghu shakel day wise nahi month wise") THE MONTH AS A CALENDAR: a box a day in
  /// the colour of what it counts as; the counts above; a day is opened below by a touch – with "Ask to set right" for a day
  /// gone. A day to come (and a day with nothing) is an empty box that cannot be touched.
  /// (3.108.0, his screens) the head is the sky with his days for pay "9.5 days · of 11 working days so far" and the month in
  /// its pill (‹ ›); Present · Half day · Absent · Leave; the colours' names under the calendar.
  /// 0 the calendar, 1 the list of days; the list's filter ('' all, a code, 'late')
  int view = 0;
  String filt = '';

  static int? _hm(Object? v) {
    final t = '${v ?? ''}', i = t.indexOf(':');
    if (i < 1) return null;
    final h = int.tryParse(t.substring(0, i)), mi = int.tryParse(t.substring(i + 1, (i + 3).clamp(0, t.length)));
    return h == null || mi == null ? null : h * 60 + mi;
  }



  /// (3.156.0, his choice of 21-11-2026 from the pictures: "ok he attendance che design approved ahe") THE MONTH: a navy card –
  /// how much of the month he was there (a gold ring), his days for pay "13.5 days · of 17 working days so far", Present · Half
  /// day · Absent · Leave; three small tiles – late days, his average IN, the hours worked (counted here from the days the server
  /// gave: nothing new is asked of it); the calendar (round days in the colour of what they count as, today in a gold ring, a
  /// dot on a late day) or the same days as a list with a filter; a day opened by a touch: check in, check out, total hours, how
  /// late, where it was marked – and "Regularize" for a day gone. A day to come cannot be touched.
  @override
  Widget build(BuildContext context) {
    final y = int.parse(month.substring(0, 4)), mo = int.parse(month.substring(5, 7));
    final first = DateTime.utc(y, mo, 1).weekday - 1, count = DateTime.utc(y, mo + 1, 0).day; // Monday first
    final byDay = <String, Map>{for (final d in days) '${d['day']}': d};
    final now = today.isEmpty ? indiaDay(AttendKit.kit.now()) : today;
    // the days that were to be worked, up to today: not a weekly off, not a holiday, not a day to come
    final work = [for (final d in days) if ('${d['code'] ?? ''}'.isNotEmpty && d['code'] != 'WO' && d['code'] != 'H' && '${d['day']}'.compareTo(now) <= 0) d].length;
    final paid = total['paid'] is num ? total['paid'] as num : null;
    final pct = paid == null || work <= 0 ? null : (paid / work).clamp(0.0, 1.0).toDouble();
    bool late(Map d) => d['late_min'] is num && (d['late_min'] as num) > 0;
    final lates = days.where(late).length, ins = [for (final d in days) if (_hm(d['in']) != null) _hm(d['in'])!];
    final avgIn = ins.isEmpty ? null : (ins.reduce((x, z) => x + z) / ins.length).round();
    const gold = Color(0xFFDDAD40);

    Widget stat(String key, String en, String mr, Object? v, Color c) => Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${v ?? 0}', key: Key('att-t-$key'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: c, height: 1.15)),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EE)))),
          ]),
        );
    Widget bar() => Container(width: 1, height: 30, color: const Color(0x33FFFFFF));
    Widget tile(String key, IconData icon, String v, String en, String mr) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            decoration: sk.box(radius: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 17, color: sk.link),
              const SizedBox(height: 5),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(v, key: Key('att-i-$key'), maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink))),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: sk.muted))),
            ]),
          ),
        );
    Widget seg(int i, String key, IconData icon, String en, String mr) => Expanded(
          child: GestureDetector(
            key: Key('att-v-$key'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => view = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: view == i ? sk.blank : Colors.transparent, borderRadius: BorderRadius.circular(99), border: Border.all(color: view == i ? gold.withValues(alpha: .75) : Colors.transparent, width: 1.2)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 16, color: view == i ? sk.ink : sk.faint),
                const SizedBox(width: 7),
                Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: view == i ? sk.ink : sk.faint)),
              ]),
            ),
          ),
        );
    // a day of the calendar: round, in the colour of what it counts as; today in a gold ring; the day opened: navy
    Widget cell(int n) {
      final day = '$month-${n.toString().padLeft(2, '0')}', d = byDay[day];
      if (d == null) {
        return SizedBox(height: 40, child: Center(child: m.Text('$n', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: sk.blankInk))));
      }
      final code = '${d['code'] ?? ''}', lk = _look(code), on = sel == day, off = code == 'WO' || code == 'H' || code.isEmpty;
      return GestureDetector(
        key: Key('att-d-$day'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => sel = day),
        child: SizedBox(
          height: 40,
          child: Center(
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: on ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF24408A), Color(0xFF0B1733)]) : null,
                  color: on || off ? null : lk.$2,
                  border: day == now ? Border.all(color: gold, width: 2) : null,
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  m.Text('$n', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.1, color: on ? const Color(0xFFF7DE8E) : off ? sk.faint : lk.$1)),
                  if (code.isNotEmpty) Container(width: 5, height: 5, margin: const EdgeInsets.only(top: 2), decoration: BoxDecoration(color: on ? const Color(0xFFF7DE8E) : code == 'H' ? const Color(0xFF3D7BE0) : lk.$1, shape: BoxShape.circle)),
                ]),
              ),
              if (late(d)) Positioned(right: -1, top: -1, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: const Color(0xFFE6A417), shape: BoxShape.circle, border: Border.all(color: sk.card, width: 2)))),
            ]),
          ),
        ),
      );
    }

    // (3.122.0) the days turn in, a row after a row (again when another month is opened)
    final cells = <Widget>[for (var i = 0; i < first; i++) const SizedBox(height: 40), for (var n = 1; n <= count; n++) Rise(key: ValueKey('turn-$month-$n'), order: (first + n - 1) ~/ 4, flip: true, child: cell(n))];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox(height: 40));
    }
    Widget leg(Color c, String en, String mr) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 7, height: 7, margin: const EdgeInsets.only(right: 5), decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          Text(en, mr: mr, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: sk.muted)),
        ]);
    Widget arrow(String key, IconData icon, int by) => GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: () => _move(by),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5), child: Builder(builder: (c) => Icon(icon, size: 18, color: headInk(c)))),
        );
    Widget dateTile(String day) {
      final d = DateTime.tryParse('${day}T00:00:00Z');
      const wd = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
      return Container(
        width: 46,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withValues(alpha: .45))),
        child: d == null
            ? null
            : Column(mainAxisSize: MainAxisSize.min, children: [
                m.Text('${d.day}', style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink, height: 1)),
                const SizedBox(height: 2),
                m.Text(wd[d.weekday - 1], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: .5, color: sk.link, height: 1)),
              ]),
      );
    }

    Widget chip(String text, Color fg, Color bg) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)), child: m.Text(text, maxLines: 1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)));
    Widget three(IconData icon, String v, String en, String mr) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 9, 6, 9),
            decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(15)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 16, color: sk.link),
              const SizedBox(height: 4),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(v, maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink))),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: sk.muted))),
            ]),
          ),
        );

    final open = sel.isEmpty ? null : byDay[sel];
    // THE DAY OPENED: everything the server says of it
    Widget dayCard(Map open) {
      final oc = '${open['code'] ?? ''}', oin = '${open['in'] ?? ''}', oout = '${open['out'] ?? ''}', place = '${open['place'] ?? ''}', shift = open['shift'] is String ? '${open['shift']}' : '';
      final d = DateTime.tryParse('${sel}T00:00:00Z'), lk = _look(oc);
      const amber = Color(0xFFE6A417);
      return Container(
        key: const Key('att-day'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: gold.withValues(alpha: .6), width: 1.3), boxShadow: sk.shadow),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            dateTile(sel),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(d == null ? sel : '${_t(_weekFull[d.weekday - 1], _weekFull[d.weekday - 1])}, ${dayName(sel)}', key: const Key('att-day-name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink)),
                if (shift.isNotEmpty) m.Text(shift, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted)),
              ]),
            ),
            if (late(open))
              chip(_t('Late ${open['late_min']} min', 'उशीर ${open['late_min']} मि'), sk.dark ? const Color(0xFFD9BE7E) : const Color(0xFF9A6B00), amber.withValues(alpha: .18))
            else if (oc.isNotEmpty)
              chip(tr(_names[oc] ?? oc), lk.$1, lk.$2),
          ]),
          const SizedBox(height: 12),
          if (oin.isEmpty && oout.isEmpty)
            Text(oc == 'A' || oc.isEmpty ? _t('No punch on this day', 'या दिवशी हजेरी नाही') : tr(_names[oc] ?? oc), key: const Key('att-day-none'), style: TextStyle(fontSize: 14, color: sk.ink))
          else ...[
            Row(children: [
              three(Icons.login_rounded, _or(open['in']), 'Check in', 'Check in'),
              const SizedBox(width: 8),
              three(Icons.logout_rounded, _or(open['out']), 'Check out', 'Check out'),      // (3.184.0: no total hours – his word of 02-12-2026)
            ]),
            if (place.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(color: const Color(0xFF152655).withValues(alpha: sk.dark ? .16 : .09), borderRadius: BorderRadius.circular(13)),
                child: Row(children: [
                  Icon(Icons.location_on_outlined, size: 16, color: sk.dark ? const Color(0xFF9DB4F5) : const Color(0xFF152655)),
                  const SizedBox(width: 7),
                  Expanded(child: m.Text(place, key: const Key('att-day-place'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.dark ? const Color(0xFF9DB4F5) : const Color(0xFF152655)))),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            for (final (i, x) in [if (oin.isNotEmpty) (_t('Punched in', 'Punch in केले'), oin), if (oout.isNotEmpty) (_t('Punched out', 'Punch out केले'), '$oout${open['next_day'] == true ? ' (+1)' : ''}')].indexed)
              Padding(
                padding: EdgeInsets.only(left: 4, top: i == 0 ? 0 : 9),
                child: Row(children: [
                  Container(width: 11, height: 11, decoration: const BoxDecoration(color: gold, shape: BoxShape.circle)),
                  const SizedBox(width: 12),
                  m.Text(x.$1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.ink)),
                  const SizedBox(width: 8),
                  m.Text(x.$2, style: TextStyle(fontSize: 12.5, color: sk.muted)),
                ]),
              ),
          ],
          if ((open['review'] is num) && (open['review'] as num) > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [const Icon(Icons.hourglass_top_rounded, size: 16, color: C.amber), const SizedBox(width: 6), Expanded(child: Text('A punch of this day waits for the HR office.', mr: 'या दिवसाची एक हजेरी HR office कडे थांबली आहे.', style: TextStyle(fontSize: 12.5, color: sk.muted)))])),
          // (3.110.0) why the day counts so: closed by itself (OUT forgotten), or a half day by the late rule
          if (open['auto'] == true) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_t('OUT was not marked – the day was closed by itself: absent.', 'OUT लावले नाही – दिवस आपोआप बंद झाला: गैरहजर.'), style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35))),
          if (open['late_half'] == true) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_t('Late – counted as a half day (the late rule of your site).', 'उशीर – अर्धा दिवस धरला (तुमच्या site चा उशिराचा नियम).'), style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35))),
          // (3.185.0, HR's step 23 – his words of 02-12-2026: "forcely absent lagli tr … leave pn use krta yenar nahi"; "employee la reason pn
          // disaw") ABSENT BY ORDER of the management: who ordered it and why; this day is not set right by a request
          if (open['order'] is Map)
            Container(
              key: const Key('att-day-order'),
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: const Color(0xFFD2001A).withValues(alpha: sk.dark ? .18 : .08), borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFD2001A).withValues(alpha: .35))),
              child: Text(
                _t('Absent – by order of the management (${(open['order'] as Map)['by'] ?? ''}). Reason: ${(open['order'] as Map)['reason'] ?? ''}. This day is not paid, and leave cannot be used for it.',
                    'गैरहजर – व्यवस्थापनाच्या आदेशाने (${(open['order'] as Map)['by'] ?? ''}). कारण: ${(open['order'] as Map)['reason'] ?? ''}. या दिवसाचा पगार नाही आणि या दिवसासाठी रजा वापरता येत नाही.'),
                style: TextStyle(fontSize: 12.5, height: 1.35, color: sk.dark ? const Color(0xFFFF9AA5) : const Color(0xFFA80015)),
              ),
            ),
          // (3.204.0) a day of a month that is closed for a request: why, in the web's words – no "Regularize"
          if (reg['closed'] == true && today.isNotEmpty && sel.compareTo(today) < 0 && open['order'] is! Map)
            Padding(padding: const EdgeInsets.only(top: 10), child: Text(regClosedWords(reg), key: const Key('att-closed'), style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35))),
          // (3.251.0, rcl-hr lib/attpolicy.js) a day without an approval: what is recorded; till when it can be set right – after it, only with proof
          if (uaNote(open['ua']) case final Widget note) note,
          if (_canAsk(sel) && open['order'] is! Map && open['reg_open'] == false) Padding(padding: const EdgeInsets.only(top: 10), child: regEnded(context, widget.ask, sel, '${open['reg_until']}')),
          if (_canAsk(sel) && open['order'] is! Map && open['reg_open'] != false) ...[
            if (open['reg_until'] != null) Padding(padding: const EdgeInsets.only(top: 10), child: m.Text(_t('Regularize before ${open['reg_until']}', '${open['reg_until']} पूर्वी Regularize करा'), key: const Key('att-until'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted))),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('att-ask'),
              onPressed: () => _ask(open),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), foregroundColor: sk.ink, side: BorderSide(color: gold.withValues(alpha: .8), width: 1.3), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Regularize', mr: 'Regularize', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ],
        ]),
      );
    }

    // the list of days: the newest first; what he chose to see
    final listed = [for (final d in days.reversed) if (filt.isEmpty || (filt == 'late' ? late(d) : filt == 'P' ? const ['P', 'WOP', 'HP', 'IN'].contains('${d['code']}') : filt == 'A' ? const ['A', 'MIS'].contains('${d['code']}') : '${d['code']}' == filt)) d];
    Widget pick(String v, String en, String mr) => GestureDetector(
          key: Key('att-f-${v.isEmpty ? 'all' : v}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => filt = v),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: filt == v ? sk.blank : sk.card, borderRadius: BorderRadius.circular(99), border: Border.all(color: filt == v ? gold.withValues(alpha: .8) : (sk.cardLine ?? sk.line))),
            child: Text(en, mr: mr, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: filt == v ? sk.ink : sk.muted)),
          ),
        );
    Widget row(Map d, bool last) {
      final day = '${d['day']}', code = '${d['code'] ?? ''}', lk = _look(code), has = '${d['in'] ?? ''}'.isNotEmpty || '${d['out'] ?? ''}'.isNotEmpty;
      return GestureDetector(
        key: Key('att-r-$day'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => sel = sel == day ? '' : day),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
          child: Row(children: [
            dateTile(day),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(has ? '${_or(d['in'])} – ${_or(d['out'])}' : tr(_names[code] ?? code), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink)),
                m.Text([if (late(d)) _t('late ${d['late_min']} min', 'उशीर ${d['late_min']} मि'), if ('${d['place'] ?? ''}'.isNotEmpty) '${d['place']}'].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: sk.muted)),
              ]),
            ),
            if (code.isNotEmpty) chip(tr(_names[code] ?? code), lk.$1, lk.$2),
          ]),
        ),
      );
    }

    return Scaffold(
      appBar: hrHead(context,
          sky: kDaySky,
          title: widget.embedded ? 'Attendance' : 'This month',
          mr: widget.embedded ? 'हजेरी' : 'हा महिना',
          back: !widget.embedded,
          height: 64,
          pill: Builder(
            builder: (context) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: headGlassBox(context),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              arrow('att-m-prev', Icons.chevron_left_rounded, -1),
              m.Text(monthName(month), key: const Key('att-m-name'), maxLines: 1, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: headInk(context))),
              arrow('att-m-next', Icons.chevron_right_rounded, 1),
            ]),
          ))),
      body: Column(children: [
        SavedLine(kind: _src, at: HrCache.savedAt('myMonth:$month')), // (3.171.0 patch 4 – SNI picture 5)
        Expanded(child: ListView(key: const Key('att-month-page'), padding: EdgeInsets.fromLTRB(16, 6, 16, 40 + MediaQuery.paddingOf(context).bottom), children: [ // (3.154.0: its end stands clear of the bar that floats over the page)
        if (loading) const SkeletonList(tiles: 1, rows: 5),      // (3.203.0) the month's shape while a month without a kept copy comes
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
        if (!loading && err.isEmpty) ...[
          leaveHero(
            key: const Key('att-hero'),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                if (pct != null) ...[
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: Stack(alignment: Alignment.center, children: [
                      SizedBox(width: 84, height: 84, child: CircularProgressIndicator(value: pct, strokeWidth: 8, strokeCap: StrokeCap.round, backgroundColor: const Color(0x24FFFFFF), color: const Color(0xFFF2CC62))),
                      m.Text('${(pct * 100).round()}%', key: const Key('att-m-pct'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                    ]),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    if (widget.who.isNotEmpty) m.Text(widget.who, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EE))),
                    Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBEBB5), Color(0xFFE6B94E), Color(0xFFB8860B)], stops: <double>[0, .6, 1]).createShader(r),
                        child: m.Text(paid == null ? '${days.length}' : (paid == paid.roundToDouble() ? '${paid.round()}' : '$paid'), key: const Key('att-m-paid'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 40, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1)),
                      ),
                      const SizedBox(width: 7),
                      const Text('days', mr: 'दिवस', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EE))),
                    ]),
                    if (total.isNotEmpty)
                      Text(month == now.substring(0, 7) ? _t('of $work working days so far', 'आतापर्यंतच्या $work कामाच्या दिवसांपैकी') : _t('of $work working days', '$work कामाच्या दिवसांपैकी'),
                          key: const Key('att-m-work'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFF3D889)))
                    else
                      Text(_t('Days with a punch: ${days.length}', 'हजेरीचे दिवस: ${days.length}'), key: const Key('att-m-count'), maxLines: 1, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFF3D889))),
                  ]),
                ),
              ]),
              if (total.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  key: const Key('att-m-total'),
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                  decoration: BoxDecoration(color: const Color(0x17FFFFFF), borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0x29FFFFFF))),
                  child: Row(children: [
                    stat('P', 'Present', 'हजर', total['P'], kPresentOnBlue),
                    bar(),
                    stat('HD', 'Half day', 'अर्धा दिवस', total['HD'], const Color(0xFFF7DE8E)),
                    bar(),
                    stat('A', 'Absent', 'गैरहजर', total['A'], const Color(0xFFFF9A92)),
                    bar(),
                    stat('L', 'Leave', 'रजा', total['L'], const Color(0xFFC5DDF0)),
                  ]),
                ),
              ],
            ]),
          ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(children: [
              tile('late', Icons.timer_outlined, '$lates', 'Late days', 'उशिराचे दिवस'),
              const SizedBox(width: 10),
              tile('in', Icons.login_rounded, avgIn == null ? '–' : '${(avgIn ~/ 60).toString().padLeft(2, '0')}:${(avgIn % 60).toString().padLeft(2, '0')}', 'Average in', 'सरासरी IN'),
            ]),
          ],
          Container(
            margin: const EdgeInsets.only(top: 14, bottom: 12),
            padding: const EdgeInsets.all(5),
            decoration: sk.box(radius: 99),
            child: Row(children: [seg(0, 'cal', Icons.calendar_month_outlined, 'Calendar', 'Calendar'), seg(1, 'list', Icons.format_list_bulleted_rounded, 'Day list', 'दिवसांची यादी')]),
          ),
          if (view == 0) ...[
            hrCard(padding: const EdgeInsets.fromLTRB(8, 14, 8, 12), [
              Row(children: [for (final w in const ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Expanded(child: Center(child: m.Text(w, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: sk.faint))))]),
              const SizedBox(height: 6),
              for (var r = 0; r < cells.length; r += 7) Padding(padding: const EdgeInsets.only(bottom: 4), child: Row(children: [for (var c = r; c < r + 7; c++) Expanded(child: cells[c])])),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Wrap(spacing: 12, runSpacing: 5, children: [
                  for (final (c, en, mr) in const [('P', 'Present', 'हजर'), ('HD', 'Half day', 'अर्धा दिवस'), ('A', 'Absent', 'गैरहजर'), ('L', 'Leave', 'रजा'), ('WO', 'Week off', 'साप्ताहिक सुट्टी')]) leg(_look(c).$1, en, mr),
                  leg(const Color(0xFF3D7BE0), 'Holiday', 'Holiday'),
                  leg(const Color(0xFFE6A417), 'Late', 'उशीर'),
                ]),
              ),
            ]),
            if (days.isEmpty) Padding(padding: const EdgeInsets.only(top: 16), child: Center(child: Text(_t('No punch in this month.', 'या महिन्यात हजेरी नाही.'), style: TextStyle(color: sk.faint)))),
            if (open != null) ...[const SizedBox(height: 12), dayCard(open)] else if (days.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(6, 10, 6, 0), child: Text(_t('Touch a day to open it.', 'दिवसावर touch करा.'), style: TextStyle(fontSize: 12.5, color: sk.muted))),
          ] else ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [pick('', 'All', 'सर्व'), pick('P', 'Present', 'हजर'), pick('A', 'Absent', 'गैरहजर'), pick('HD', 'Half day', 'अर्धा दिवस'), pick('L', 'Leave', 'रजा'), pick('late', 'Late', 'उशीर')]),
            ),
            const SizedBox(height: 12),
            if (open != null) ...[dayCard(open), const SizedBox(height: 12)],
            hrCard(key: const Key('att-list'), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2), [
              if (listed.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(days.isEmpty ? _t('No punch in this month.', 'या महिन्यात हजेरी नाही.') : _t('No such day in this month.', 'या महिन्यात असा दिवस नाही.'), style: TextStyle(fontSize: 13.5, color: sk.faint))),
              for (final (i, d) in listed.indexed) row(d, i == listed.length - 1),
            ]),
          ],
          if (every.isNotEmpty) ...[
            const SizedBox(height: 14),
            hrButton('Download PDF – ${monthName(month)}', 'PDF घ्या – ${monthName(month)}', key: const Key('att-m-pdf'), busy: making, onTap: _pdf),
          ],
          if (widget.embedded) ...[
            const SizedBox(height: 12),
            GestureDetector(
              key: const Key('att-m-reqs'),
              behavior: HitTestBehavior.opaque,
              onTap: () async {
                await Navigator.of(context).push(hrRoute<void>(AttendRegsScreen(ask: widget.ask)));
                if (mounted) _load();
              },
              child: hrCard(padding: const EdgeInsets.fromLTRB(16, 12, 10, 12), [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text('Regularization', mr: 'Regularization', style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
                      Text('Forgot IN or OUT – what I asked and what waits for me', mr: 'IN किंवा OUT राहिले – मी मागितलेले आणि माझ्याकडे आलेले', style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.3)),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 22, color: sk.blankInk),
                ]),
              ]),
            ),
          ],
        ],
      ])),
      ]),
    );
  }

  static const _weekFull = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
}

/// (3.105.0) MARKED JUST NOW – said big, once (after a punch from Home's strip): the sun with a tick and the time for IN, the
/// moon for OUT. It closes by itself after a moment, or with OK.
class AttendDone extends StatefulWidget {
  const AttendDone({super.key, required this.kind, required this.time, required this.place});
  final String kind, time, place;
  @override
  State<AttendDone> createState() => _AttendDoneState();
}

class _AttendDoneState extends State<AttendDone> {
  Timer? _back;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _back = Timer(const Duration(milliseconds: 2600), _close);
    unawaited(LionSound.play(widget.kind == 'in' ? 'in' : 'out')); // (3.265.0) the app's own sound
  }

  void _close() {
    if (_gone || !mounted) return;
    _gone = true;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _back?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inn = widget.kind == 'in', sky = inn ? Sky.day : Sky.dusk;
    // (3.114.0) in the attendance app: the page of the look, the gold disc for IN and the red one for OUT
    final old = sk.classic, on = old ? Colors.white : sk.ink;
    return Scaffold(
      body: Container(
        key: const Key('att-ok-page'),
        width: double.infinity,
        decoration: BoxDecoration(gradient: old ? skyDown(sky) : sk.pageFill),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              old ? SunDisc(size: 168, tick: true, moon: !inn) : MarkDisc(size: 168, tick: true, out: !inn),
              const SizedBox(height: 30),
              Text(inn ? bi('IN marked', 'हजेरी लागली') : bi('OUT marked', 'OUT लागले'), textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: on)),
              const SizedBox(height: 4),
              Text(widget.time, key: const Key('att-ok-time'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 54, fontWeight: FontWeight.w800, color: on, height: 1.1)),
              if (widget.place.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(widget.place, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, color: old ? Colors.white.withValues(alpha: .92) : sk.muted))),
              const SizedBox(height: 34),
              FilledButton(
                key: const Key('att-ok'),
                style: FilledButton.styleFrom(backgroundColor: old ? Colors.white : sk.accent, foregroundColor: old ? skyInk(sky) : sk.onAccent, minimumSize: const Size(160, 52), shape: const StadiumBorder()),
                onPressed: _close,
                child: Text('OK', mr: 'ठीक आहे', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: old ? skyInk(sky) : sk.onAccent)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
