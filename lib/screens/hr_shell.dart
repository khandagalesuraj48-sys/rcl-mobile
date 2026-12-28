/* THE APP OF A PERSON WITH HR ONLY (3.108.0 – asked 12-11-2026: "home screen new deesign kr non erp user sathi … me madhe
 * employee details astil document upload astil salary slips", and the eight screens he sent back: "mala same as it is screen
 * hawe aahet"). Nobody gave him Mechanical at this site: the app is his attendance –
 *   Home        – good morning, his day in the sky (on duty since …) with "Slide to mark IN / OUT", this week, four tiles
 *                 (Leave, Requests, Documents, Salary slip) and "For you": what waits for him or of him
 *   Attendance  – My attendance (screens/attendance.dart – the same page as everybody's)
 *   Leave       – screens/leave.dart
 *   Me          – who he is, how complete his profile is; my details, my documents, salary slips, my phone; the language,
 *                 e-mail and password, sign out (screens/hr_me.dart)
 * The bar at the bottom: Home · Attendance · Leave · Me (Attendance and Leave open as pages with their own way back).
 * Everything is asked of the HR server (rcl-hr) with his "My HR" sign-in; nothing of Mechanical is asked here.
 * (3.114.0 – the two looks he approved on 12-11-2026: "ok he final 2 ni thew user je haw te switch kru shakel") "Pearl" and
 * "Midnight Gold" (ui/hr_skin.dart; chosen in Me → Look):
 *   Home – THE DIAL: his shift as a ring from its start to its end, a dot where "now" stands, red from his IN once he is at
 *          work; the disc in its middle marks (gold IN, red OUT – a touch or a hold opens the same marking page as before:
 *          his place, the selfie, the punch); IN · OUT · Hours; this week; the four tiles; "For you" – also his papers that
 *          run out within 30 days, his birthday and his years at work (rcl-hr "coming")
 *   the bar – floats, on all four pages: Home · Attendance · (the marking button, raised in its middle) · Leave · Me.
 *          Attendance and Leave are pages of the bar now (no way back needed); the pages behind them open as before.
 * Nothing of what may be done changes – only how it looks. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/live_chan.dart' show LiveChan;
import '../core/api.dart' show ApiError;
import '../core/cheer.dart';
import '../core/hr_cats.dart';
import '../core/app_consent.dart';
import '../core/attend.dart';
import '../core/attend_remind.dart';
import '../core/attend_send.dart';
import '../core/hr_cache.dart';
import '../core/hr_track.dart';
import '../core/notes.dart' show Notes;
import '../core/session.dart';
import '../core/update.dart' show checkUpdate, offerUpdate, updateOfferAgain, movePlay, offerMove;
import '../core/whats_new.dart' show offerNews;
import '../ui/attend_look.dart';
import '../ui/done_pop.dart';
import '../ui/hill_bar.dart';
import '../ui/hr_look.dart';
import '../ui/mod_switch.dart' show canSwitch, showModuleSwitch;
import '../ui/one_screen.dart';
import '../ui/punch_dial.dart';
import '../ui/hr_skin.dart';
import '../ui/mess_card.dart';
import '../ui/motion.dart';
import '../ui/net_chip.dart' show SavedLine, afterAnswer;
import '../core/ds.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart';
import 'attendance.dart';

import 'cheer_screens.dart' show BdaysScreen, cheerPops;
import 'hr_me.dart';
import 'hr_more.dart' show HrSignIn, kHrOut;
import 'hr_places.dart';
import 'leave.dart';
import 'hr_office.dart' show ApprovalsScreen;
import 'my_docs.dart' show docsToVerify;
import 'my_work.dart' show MyWorkScreen, askWorkAfterOut, workOn; // (3.262.0)
import '../core/my_work.dart' show WorkOut;
import 'messages.dart' show MessagesScreen;
import 'my_requests.dart';
import 'notes_screens.dart' show NotesScreen;
import 'record_fix.dart' show completeRecord, recordMissing;
import 'smart_onboard.dart' show SmartOfficeScreen;
import 'why_stop.dart' show stopReasons, whyStop;
import '../ui/skeleton.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// "Do you really want to sign out?" – No (stays on duty) is the big button; true only on "Yes, sign out". (3.174.0) the same sheet
/// for HR Home's dial and the site home's attendance card: [punches] today's, [shift] his shift of today, [nowMs] the time now.
Future<bool> askPunchOut(BuildContext context, {required List<Map> punches, Map shift = const {}, required int nowMs}) async {
  var lastIn = '';
  for (final p in punches) {
    if (p['kind'] == 'in') lastIn = '${p['time'] ?? ''}';
  }
  final end = '${shift['end'] ?? ''}';
  final (Color red, Color redSoft) = sk.tint(const Color(0xFFC22A1B), const Color(0xFFFFE9E5));
  final yes = await showSheet<bool>(
    context: context,
    backgroundColor: sk.card,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        key: const Key('so-ask'),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 60, height: 60, alignment: Alignment.center, decoration: BoxDecoration(color: redSoft, borderRadius: BorderRadius.circular(20)), child: Icon(Icons.logout_rounded, size: 28, color: red)),
          const SizedBox(height: 14),
          Text('Do you really want to punch out?', mr: 'खरंच punch out करायचं आहे का?', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(height: 8),
          m.Text([if (lastIn.isNotEmpty) _t('You are on duty since $lastIn.', 'तुम्ही $lastIn पासून कामावर आहात.'), if (end.isNotEmpty) _t('Your shift ends at $end.', 'तुमची shift $end ला संपते.')].join(' '), key: const Key('so-text'), textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, height: 1.45, color: sk.muted)),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, height: 54, child: FilledButton(key: const Key('so-no'), style: FilledButton.styleFrom(backgroundColor: sk.accent, foregroundColor: sk.onAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))), onPressed: () => Navigator.of(c).pop(false), child: Text('No, stay on duty', mr: 'नाही, कामावर आहे', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.onAccent)))),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, height: 54, child: OutlinedButton(key: const Key('so-yes'), style: OutlinedButton.styleFrom(foregroundColor: red, side: BorderSide(color: red, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))), onPressed: () => Navigator.of(c).pop(true), child: Text('Yes, punch out', mr: 'हो, punch out करा', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: red)))),
        ]),
      ),
    ),
  );
  return yes == true;
}

/// His HR sign-in of his HR site (this site, or – 3.141.0 – the site of his own HR: Head Office for an HO employee in VTR's ERP),
/// for the pages opened from here.
Future<Map<String, dynamic>> hrCall(BuildContext context, Map<String, dynamic> body) => hrAsk(SessionScope.read(context), body);

/// (3.149.0) the same with the session itself – for what goes on after the page is closed (his location for HR while on duty).
Future<Map<String, dynamic>> hrAsk(Session s, Map<String, dynamic> body) {
  final h = hrSite(s), mod = hrModule(s);
  if (h == null || mod == null) throw StateError('none');
  return s.api.hr(h.code, mod.url, mod.key, body);
}

/// The first letters of a name ("Babu Demo" → BD).
String initials(String name) {
  final w = name.trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
  if (w.isEmpty) return '?';
  return (w.first.substring(0, 1) + (w.length > 1 ? w[1].substring(0, 1) : '')).toUpperCase();
}


/// (3.238.0) this HR server does not know `myHome` (an HR server of before): HR Home asks its parts one request each, as before. A test sets it back.
bool hrNoHome = false;
class HrShell extends StatefulWidget {
  const HrShell({super.key, this.inErp = false});

  /// (3.115.0, his word of 13-11-2026: a person with the ERP and attendance sees "same view as it is … jasa normal attendace
  /// user cha ahe") opened from the full app's Home: the same four pages over the ERP, with the way back to it; the look's
  /// theme is around this page only (hrRoute) and what belongs to the whole app (e-mail and password, update, site, sign
  /// out) stays in the ERP's own Me.
  final bool inErp;
  @override
  State<HrShell> createState() => _HrShellState();
}

/// One line of "For you".
class _Note {
  const _Note(this.key, this.icon, this.c, this.soft, this.title, this.sub, this.go, this.onTap);
  final String key, title, sub, go;
  final IconData icon;
  final Color c, soft;
  final VoidCallback? onTap;
}

int? _hm(Object? v) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch('${v ?? ''}');
  if (m == null) return null;
  final h = int.parse(m.group(1)!), n = int.parse(m.group(2)!);
  return h < 24 && n < 60 ? h * 60 + n : null;
}


class _HrShellState extends State<HrShell> with WidgetsBindingObserver {
  /// (3.171.0 patch 4 – SNI picture 5) Home shown from what the phone read last: 'saved' / 'live' / 'stale' / ''.
  String _src = '';
  /// (3.161.0) he signed out of HR on this phone – [HrSignIn] is shown instead of the pages
  bool _hrOut = false;

  int tab = 0; // 0 Home · 1 Attendance · 2 Leave · 3 Me
  int gen = 0; // (the Attendance and Leave pages of the bar are read again after a punch)
  Map<String, dynamic>? day, month, leave, mine; // myAttend, myMonth, myLeave, myHr
  List<Map> regs = [];
  int teamWait = 0;

  /// (3.198.0 – his brief "… DYNAMIC ACCESS CONTROL AND MY REQUESTS") what HR Home's Quick actions may show HIM now (rcl-hr `myQuick`):
  /// asked at every reading of Home – opening, coming back to the front, after every page – and when a notification comes.
  /// (3.246.0 – his words of 23-12-2026: "app chalu kel kel quick actions ani salry slip as adkun mg yete qick lagech optiuion disat nahit")
  /// the last answer is kept on the phone (sealed, as the other parts of Home): the same signs stand at once – WITHOUT counts – until the
  /// server's word of now comes a moment later; a power taken away hides its sign then, and its page is refused by the server as before.
  Map<String, dynamic> quick = const {};

  /// (3.262.0) MY WORK (rcl-hr `myWork` { brief }): asked by itself AFTER Home is read – never with it, never while his place is read or a punch is made;
  /// a fault, HR busy, an HR server of before: nothing is shown and nothing waits
  Map? work;
  int _workAt = 0;
  Timer? _workLater;

  /// (3.198.0) where his papers stand (rcl-hr `myDocState`): the Documents tile's "2 to verify" and the paper in "For you"
  Map<String, dynamic>? docState;

  String err = '';
  bool loading = true, started = false, opening = false;
  Timer? minute, gps;
  bool _gpsAsked = false; // (the box "Location is off" is shown once; the place's chip asks again)

  // (3.153.0, "ek live watch asel digital je server la connect asel timing sathi") THE SERVER'S CLOCK: its time at the last
  // reading (myAttend's `now`), kept going by the phone since then. Home's clock, the ring's "now" and the hours at work use it –
  // a phone whose own clock is wrong still shows the right time. (No reading yet: the phone's clock.)
  int? _srv;
  int _srvAt = 0;
  int _nowMs() => _srv == null ? AttendKit.kit.now() : _srv! + (AttendKit.kit.now() - _srvAt);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // (3.114.0) the attendance app has its own look – the one he chose on this phone
    HrSkin.i.addListener(_skin);
    unawaited(widget.inErp ? HrSkin.i.load() : HrSkin.i.enter());
    // (3.161.0) he signed out of HR (Me › Sign out of HR): the pages open again only after his password / a code
    if (widget.inErp) {
      SessionScope.read(context).api.keep.read(kHrOut).then((v) {
        if (mounted && v == '1') setState(() => _hrOut = true);
      }).catchError((_) {});
    }
    // (3.122.0) the attendance app by itself asks for the newest version too – (3.145.0) offered: "Update to …?" (Update / Close)
    // once in every opening, never a screen that stops the work (core/update.dart offerUpdate)
    if (!widget.inErp) {
      void offer() {
        if (!mounted) return;
        if (movePlay()) {
          unawaited(offerMove(context)); // (27-11-2026) the app given by its file: the Play Store's app instead
          return;
        }
        final s = SessionScope.read(context);
        // (3.185.0) first what came with the update he already has (once, information only) – then a newer one is offered as before
        offerNews(context, s.api.keep).whenComplete(() {
          if (!mounted) return;
          checkUpdate(s.api, beta: s.tester).then((u) {
            if (mounted) unawaited(offerUpdate(context, u));
          });
        });
      }

      WidgetsBinding.instance.addPostFrameCallback((_) => offer());
      updateOfferAgain = offer;
    }
    // (3.117.0, "app chalu kel kel lagech app fetch krel user location") his place is read at once and kept young while Home
    // is on the screen – IN / OUT need not wait for it; the phone's location off: asked to switch it on, here
    unawaited(Cheer.i.warm());
    Cheer.wake.addListener(_cheerSoon);
    AttendWhere.i.addListener(_skin);
    AttendRemind.marked.addListener(_synced); // (3.256.0) marked from the reminder's own button
    AttendRemind.home.addListener(_toHome); // (3.257.0) "Mark Attendance" of the reminder
    WorkOut.marked.addListener(_outMarked); // (3.262.0) an OUT was marked: what is left of his work is asked afterwards
    _sync.addListener(_synced); // (3.255.0) a punch that waited on the phone is settled: his day is read again
    _open++;
    unawaited(Future.microtask(_place)); // (3.257.0) after this frame: HR's Home may be opened over another one of it – that one hears the reading too
    gps = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && tab == 0 && !opening && AttendWhere.i.problem != 'off') AttendWhere.i.read();
    });
    Notes.i.changed.addListener(_quickAgain); // (3.198.0) a notification came: the Quick actions' counts are asked again
    // on duty: the hours since IN and the dial's dot move on by themselves
    minute = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _skin() {
    if (mounted) setState(() {});
  }

  /// (3.255.0 – "network आल्यावर automatically sync कर") what waits on the phone goes from Home too – not only from the attendance page
  final AttendSync _sync = AttendSync.i;
  void _synced() {
    if (mounted && !opening) _load(light: true);
  }

  /// (3.262.0) his work of today, asked quietly – at most once in 5 minutes (30 where nothing is asked of him)
  void _workSoon({bool now = false}) {
    final t = AttendKit.kit.now();
    // before his IN nothing is asked of him – and nothing more is asked of HR in the attendance hours
    if (!now && _punches.isEmpty && DateTime.fromMillisecondsSinceEpoch(_nowMs() + 19800000, isUtc: true).hour < 11) return;
    final gap = work == null || workOn(work) || (work!['may'] is Map && (work!['may'] as Map)['work'] == true) ? 300000 : 1800000;
    if (!now && _workAt > 0 && t - _workAt < gap) return;
    _workAt = t;
    _workLater?.cancel();
    _workLater = Timer(const Duration(milliseconds: 1500), () async {
      if (!mounted || opening) return;
      Map? j;
      try {
        j = await _hr({'action': 'myWork', 'brief': true});
      } catch (e) {
        if (e is ApiError && e.status == 400) j = const {'ready': false}; // an HR server of before
      }
      if (j != null && mounted) setState(() => Cheer.i.work = work = j);
    });
  }

  /// (3.265.0) greetings, birthdays, a message to everybody (core/cheer.dart): one quiet question, long after Home – and what comes by itself only while Home is on top, never beside a punch
  Timer? _cheerLater;
  void _cheerSoon() {
    _cheerLater?.cancel();
    _cheerLater = Timer(const Duration(milliseconds: 3400), () async {
      if (!mounted || opening) return;
      await Cheer.i.load(_hr);
      if (!mounted) return;
      setState(() {});
      await cheerPops(context, _hr, free: () => mounted && tab == 0 && !opening && ModalRoute.of(context)?.isCurrent == true && WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused);
    });
  }

  /// (3.265.0) MESSAGES (rcl-hr `chatHome`): how many he has not read – asked quietly after Home, never with a punch; at most once in a minute; an HR server of before / its table not there: no sign, asked again after 30 minutes
  Map _chat = const {};
  int _chatAt = 0;
  Timer? _chatLater;
  void _chatSoon({bool now = false}) {
    final t = AttendKit.kit.now();
    if (!now && _chatAt > 0 && t - _chatAt < (_chat['on'] == true ? 60000 : 1800000)) return;
    _chatAt = t;
    _chatLater?.cancel();
    _chatLater = Timer(Duration(milliseconds: now ? 200 : 2200), () async {
      if (!mounted || opening) return;
      try {
        final j = await _hr({'action': 'chatHome'});
        if (mounted) setState(() => _chat = j);
      } catch (_) {/* what was shown stays */}
    });
  }

  Future<void> _messages() async {
    await Navigator.of(context).push(hrRoute<void>(MessagesScreen(ask: _hr)));
    if (mounted) _chatSoon(now: true);
  }

  Future<void> _workOpen() async {
    await Navigator.of(context).push(hrRoute<void>(MyWorkScreen(ask: _hr)));
    if (mounted) _workSoon(now: true);
  }

  /// (3.262.0 – his words: "linked to sign-out: 2 items pending, submit now … the OUT is still saved") the OUT is marked and its page is closed: only then
  /// what is left is asked. Another page on top, nothing left, HR busy: nothing is shown.
  void _outMarked() {
    if (!mounted || work?['ready'] == false) return;
    unawaited(() async {
      for (var i = 0; i < 20 && mounted; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (mounted && !opening && ModalRoute.of(context)?.isCurrent == true) {
          await askWorkAfterOut(context, _hr);
          if (mounted) _workSoon(now: true);
          return;
        }
      }
    }());
  }

  void _toHome() {
    if (!mounted || opening || ModalRoute.of(context)?.isCurrent == false) return;
    if (tab != 0) _go(0);
    if (day != null) _load(light: true); // (just opened: its first reading is on its way)
  }

  Future<void> _keptGo(Map<String, dynamic> d) async {
    final from = attendSender(SessionScope.read(context));
    if (from == null) return;
    final was = _sync.waiting.length, k = await _sync.look(from, me: d, faceOn: d['face'] == true);
    if (mounted && k.length != was) setState(() {});
    if (k.isNotEmpty && mounted && !opening) await _sync.run(from, me: d, faceOn: d['face'] == true);
    if (mounted && k.isNotEmpty) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HrSkin.i.removeListener(_skin);
    if (!widget.inErp) HrSkin.i.leave();
    AttendWhere.i.removeListener(_skin);
    WorkOut.marked.removeListener(_outMarked);
    _workLater?.cancel();
    _chatLater?.cancel();
    _cheerLater?.cancel();
    Cheer.wake.removeListener(_cheerSoon);
    _sync.removeListener(_synced);
    AttendRemind.marked.removeListener(_synced);
    AttendRemind.home.removeListener(_toHome);
    Notes.i.changed.removeListener(_quickAgain);
    if (--_open <= 0) AttendWhere.i.clear(); // (3.257.0) the Home under this one goes on with the same reading
    gps?.cancel();
    minute?.cancel();
    _later?.cancel();
    _word?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) unawaited(_place()); // (back from the phone's settings: read again)
    if (state == AppLifecycleState.resumed && mounted && !loading) unawaited(_fresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<Map<String, dynamic>> _hr(Map<String, dynamic> body) => hrCall(context, body);

  /// His place, read now; the phone's location switched off: he is asked – once – to switch it on.
  static int _open = 0;
  Future<void> _place() async {
    if (!mounted) return;
    await AttendWhere.i.read();
    if (!mounted || AttendWhere.i.problem != 'off' || _gpsAsked) return;
    _gpsAsked = true;
    await _gpsAsk();
  }

  // (3.149.0, rcl-hr step 20 – his decision of 20-11-2026: "user la samjle nahi pahije ki tyachi location track keli jatey … app
  // madhe he samjnarach nahi … fkt ho hr and super admin la web warun disel") NOTHING of the location is shown in the app: no box,
  // no card on any page. The employee does not learn it from the app or from his "My HR" on the web. Only the HO HR / the Super
  // Admin see it, on the web. (The phone's own foreground notification / iOS indicator cannot be removed – the system shows it –
  // so its words are made plain "Attendance", with no mention of HR or sharing: lib/core/hr_track.dart.)

  /// "Location is off": one press switches it on in the app (Android's own box); else the phone's settings open.
  Future<void> _gpsAsk() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        key: const Key('gps-ask'),
        icon: Icon(Icons.location_off_rounded, size: 34, color: sk.tint(const Color(0xFFC22A1B), const Color(0xFFFFE6E3)).$1),
        title: Text('Location is off', mr: 'Location बंद आहे', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: sk.ink)),
        content: Text('Attendance is marked only inside your work place – the location of the phone must be on.', mr: 'हजेरी फक्त तुमच्या work place च्या आत लागते – phone चे location चालू हवे.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, height: 1.4, color: sk.muted)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(key: const Key('gps-later'), onPressed: () => Navigator.of(c).pop(false), child: Text('Not now', mr: 'आत्ता नाही', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.muted))),
          FilledButton(key: const Key('gps-on'), style: FilledButton.styleFrom(minimumSize: const Size(170, 48), backgroundColor: sk.accent, foregroundColor: sk.onAccent), onPressed: () => Navigator.of(c).pop(true), child: Text('Turn on location', mr: 'Location चालू करा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.onAccent))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await AttendKit.kit.gpsTurnOn();
    await AttendWhere.i.read();
  }

  /// (3.117.0, "jyala ji site ahe te name … location fetch zal ki te name green … match nahi zali tr te red") WHERE HE STANDS,
  /// on Home: his work place in green when the phone is inside it; in red with the metres when it is outside, when the
  /// location is off or could not be read. A press reads again (location off: asks to switch it on).
  Widget _placeChip() {
    final w = AttendWhere.i, places = [for (final x in (day?['places'] as List? ?? const [])) WorkPlace.fromJson(x)].whereType<WorkPlace>().toList();
    final f = w.fix, hit = f == null || places.isEmpty ? null : nearestPlace(places, f.lat, f.lng);
    final (String text, bool? ok) = w.problem == 'off'
        ? (_t('Location is off – turn on', 'Location बंद – चालू करा'), false)
        : places.isEmpty
            ? (_t('No work place for you', 'तुमच्यासाठी work place नाही'), false)
            : hit != null
                ? (hit.inside ? hit.place.name : _t('${hit.place.name} · ${hit.distance} m away', '${hit.place.name} · ${hit.distance} m दूर'), hit.inside)
                : w.busy || w.problem.isEmpty
                    ? (_t('Finding your place…', 'जागा शोधत आहे…'), null)
                    : (_t('Location not found – tap', 'Location मिळाले नाही – दाबा'), false);
    final (Color ink, Color bg) = ok == null ? (sk.muted, sk.blank) : ok ? sk.tint(const Color(0xFF142450), const Color(0xFFDDE3F3)) : sk.tint(const Color(0xFFC22A1B), const Color(0xFFFFE6E3));
    return GestureDetector(
      key: const Key('hh-place'),
      behavior: HitTestBehavior.opaque,
      onTap: () => w.problem == 'off' ? _gpsAsk() : w.read(),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 190),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ok == null ? Icons.my_location_rounded : ok ? Icons.location_on_rounded : Icons.location_off_rounded, size: 14, color: ink),
          const SizedBox(width: 4),
          Flexible(child: m.Text(text, key: const Key('hh-place-text'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ink))),
        ]),
      ),
    );
  }

  // each part by itself: a part the server does not have yet (a step not run) is simply not shown
  Future<Map<String, dynamic>?> _quiet(Map<String, dynamic> body) async {
    try {
      return await _hr(body);
    } catch (e) {
      if (!(e is ApiError && _ruled(e.status))) _whole = false;
      return null;
    }
  }

  /// (3.256.0) a part refused by a RULE (not his, not on this server) is answered – asking again would say the same; busy, no answer: not read, asked again
  static bool _ruled(Object? st) => st is int && st >= 400 && st < 500 && st != 401 && st != 408 && st != 429;
  bool _whole = true;

  /// (3.238.0 – the morning's 504s of 18-12-2026; his order "Permanent Performance & Reliability Hardening") THE PARTS OF HR HOME IN ONE REQUEST:
  /// rcl-hr `myHome` runs them side by side inside one request (one sign-in, one employee, one reading of the site – each checked as before) –
  /// seven requests became one. Each part answers by itself; a part that could not be read is null (it stays as it was shown). An HR server of
  /// before (400 – it does not know myHome): one request a part, as before, from then on.
  Future<List<Map<String, dynamic>?>> _homeParts(List<Map<String, dynamic>> calls) async {
    if (!hrNoHome) {
      try {
        final j = await _hr({'action': 'myHome', 'calls': calls});
        final res = j['results'];
        if (res is List && res.length == calls.length) {
          for (final x in res) {
            if (!(x is Map && (x['ok'] == true || _ruled(x['status'])))) _whole = false;
          }
          return [for (final x in res) x is Map && x['ok'] == true ? Map<String, dynamic>.from(x) : null];
        }
      } on ApiError catch (e) {
        if (e.status == 400) {
          hrNoHome = true;
        } else if (e.status != 403) {
          _whole = false;
          return List<Map<String, dynamic>?>.filled(calls.length, null);
        }
      } catch (_) {
        _whole = false;
        return List<Map<String, dynamic>?>.filled(calls.length, null);
      }
    }
    return Future.wait([for (final c in calls) _quiet(c)]);
  }

  /// The five parts of Home under his day, put on the page (an answer of the server, or what was kept of it).
  void _parts(List<Map<String, dynamic>?> got) {
    month = got[0] ?? month;
    leave = got[1] ?? leave;
    if (got[2] != null) regs = [for (final x in (got[2]!['rows'] as List? ?? const []).whereType<Map>()) x];
    mine = got[3] ?? mine;
    if (got[4] != null) teamWait = (got[4]!['rows'] as List? ?? const []).length;
  }

  static const _kept = ['myMonth', 'myLeave', 'myRegs', 'myHr', 'teamRegs'];

  /// (3.157.0, asked 21-11-2026 with his picture of Home under "The server did not answer in time": "as sarkhe hote, he nahi aale
  /// pahije") ONE reading at a time: Home is read when it opens, when the app comes back, after every page and every tab – on a
  /// slow network these piled up, each waiting its own 40 seconds. A reading asked for while one is on its way waits for that
  /// one and is then done once more (so what was just changed is read).
  Future<void>? _reading;
  bool _again = false;
  int _tries = 0;
  bool _byHand = false;
  Timer? _later;
  /// [light] (3.238.0): after a punch only his day and his month are read again – nothing else of Home changes by a punch (a save elsewhere
  /// comes by the live channel as before)
  /// [only] (3.256.0): his day alone
  Future<void> _load({bool light = false, bool only = false}) {
    if (_reading != null) {
      _again = true;
      return _reading!;
    }
    return _reading = () async {
      try {
        var l = light, o = only;
        do {
          _again = false;
          await _loadNow(light: l, only: o);
          l = o = false;
        } while (_again && mounted);
      } finally {
        _reading = null;
      }
    }();
  }

  /* (3.256.0 – his order of 26-12-2026: "unnecessary refresh आणि duplicate API calls टाळ", "बदल झाल्यावरच संबंधित माहिती update कर", "माहिती कमी करू नको") HOME IS READ AGAIN
   * WHEN SOMETHING MAY HAVE CHANGED – not at every return: the live log of 25-12-2026 had Home read in full 2,281 times by 188 people (a third of all of HR's load).
   *   everything – nothing read yet, another day, something of HR saved / decided / refused from this phone (Api.hrWrites), 5 minutes gone, the last reading failed;
   *   his day alone – more than a minute gone (his IN / OUT and what comes next are always HR's answer of now, never an old one: the marking page and a punch as before);
   *   nothing – he only looked at a page for a moment.
   * Pulled down by hand, a notification, a punch: as before. A word that somebody of his site saved something (Lion Live): at most one full reading in a minute. */
  static const _homeFor = Duration(minutes: 5), _dayFor = Duration(seconds: 60);
  int _fullAt = 0, _seen = -1, _asks = -1, _seenDay = 0;
  Timer? _word;
  Future<void> _fresh() async {
    if (!mounted) return;
    final api = SessionScope.read(context).api, now = AttendKit.kit.now();
    if (_reading != null) return api.hrWrites == _asks ? _reading! : _load();
    if (day == null || err.isNotEmpty || _src == 'saved' || _src == 'stale' || '${day!['day'] ?? ''}' != indiaDay(now) || api.hrWrites != _seen || now - _fullAt > _homeFor.inMilliseconds) return _load();
    if (api.hrDays != _seenDay) return _load(light: true); // (a punch from another page: his day and his month)
    if (now - _srvAt > _dayFor.inMilliseconds) return _load(only: true);
  }

  Future<void> _heard() async {
    final left = _dayFor.inMilliseconds - (AttendKit.kit.now() - _fullAt);
    if (left <= 0) return _load();
    _word ??= Timer(Duration(milliseconds: left), () {
      _word = null;
      if (mounted) _load();
    });
  }

  Future<void> _loadNow({bool light = false, bool only = false}) async {
    final s = SessionScope.read(context), writes = _asks = s.api.hrWrites, days = s.api.hrDays;
    // (3.154.0, asked 21-11-2026: "cache data dakhwel … new lagech disel") the first time: what was read the last time is shown
    // at once – his day only when it is TODAY's (never yesterday's IN / OUT as today's) – while the server is asked
    // (3.187.0 – security audit M-02) the person, the COMPANY and the site: an answer kept for another company's site is never his
    HrCache.who = '${s.email}|${hrSite(s)?.companyId ?? ''}|${hrSite(s)?.code ?? ''}';
    unawaited(HrCache.sweep()); // once an opening: what is older than 30 days goes
    if (day == null) {
      final now = indiaDay(AttendKit.kit.now());
      final q = await HrCache.read('myQuick');
      if (mounted && quick.isEmpty && q != null) setState(() => quick = _quickKept(q)); // (3.246.0) his signs at once
      final k = await HrCache.read('myAttend'), parts = [await HrCache.read('myMonth:${now.substring(0, 7)}'), for (final a in _kept.skip(1)) await HrCache.read(a)];
      if (!mounted) return;
      if (day == null && k != null && '${k['day'] ?? ''}' == now) {
        setState(() {
          day = k;
          loading = false;
          _parts(parts);
          _src = 'saved'; // (3.171.0 patch 4 – SNI picture 5)
        });
      }
    }
    // (3.246.0) the parts of Home and his salary are asked BESIDE his day – before, only after it answered (two waits one after the other)
    if (!light && !only) _whole = true;
    final asked = indiaDay(AttendKit.kit.now());
    final calls = <Map<String, dynamic>>[{'action': 'myMonth', 'month': asked.substring(0, 7)}, {'action': 'myLeave'}, {'action': 'myRegs'}, {'action': 'myHr'}, {'action': 'teamRegs'}, {'action': 'myQuick'}, {'action': 'myDocState'}];
    final home = only ? Future.value(<Map<String, dynamic>?>[null]) : light ? _homeParts(calls.sublist(0, 1)) : _homeParts(calls);      // (3.256.0) his salary is asked on the Salary page only
    try {
      final info = await AttendKit.kit.info();
      final d = await _hr({'action': 'myAttend', 'device_id': info['id'], if (info['hw'] != null) 'hw': info['hw']});
      HrCache.put('myAttend', d);
      await AttendStore('${s.email}|${hrSite(s)?.code ?? ''}').keep(d, await AttendKit.kit.elapsed());
      unawaited(AttendRemind.set(d)); // (3.113.0) the IN / OUT reminders, from his shift and where his day stands
      if (!mounted) return;
      _seenDay = days;
      setState(() {
        day = d;
        _srv = d['now'] is num ? (d['now'] as num).toInt() : null;
        _srvAt = AttendKit.kit.now();
        loading = false;
        err = '';
        _src = afterAnswer(_src);
      });
      _tries = 0;
      _byHand = false;
      unawaited(_keptGo(d));
      // (3.149.0, rcl-hr step 20) his place shared with HR while on duty (IN → OUT) – HR's server says when; after every IN / OUT
      // and whenever Home is opened. Nothing is shown in the app (his decision of 20-11-2026): the start is silent.
      if (AppConsent.ok(s)) {
        unawaited(HrTrack.i.sync((b) => hrAsk(s, b), who: '${s.email}|${hrSite(s)?.code ?? ''}'));      // (20-11-2026) only with the app's location notice allowed
      } else if (HrTrack.i.on) {
        unawaited(HrTrack.i.stop()); // (3.197.0) the notice not allowed (any more): never shared – Android's mark goes
      }
    } catch (e) {
      if (!mounted) return;
      // (3.157.0) his day is on the page (what was read before) and only the network did not answer: nothing red is shown – it
      // is tried again by itself, quietly, a few times; pulling the page down reads at once. Anything else the server says
      // (and a page with nothing to show) is said as before.
      final net = e is ApiError && e.code == 'net' && day != null && !_byHand;
      _byHand = false;
      setState(() {
        loading = false;
        if (e is ApiError && e.code == 'net' && day != null) _src = 'stale'; // (3.171.0 patch 4 – SNI picture 5)
        err = net ? '' : e is StateError ? 'You have no HR on this site – the Super Admin gives it in the Portal.' : errText(e);
      });
      if (net && _tries < 3) {
        _tries++;
        _later?.cancel();
        _later = Timer(const Duration(seconds: 8), () {
          if (mounted) _load();
        });
      }
      unawaited(_sync.wait(attendSender(s), AttendStore('${s.email}|${hrSite(s)?.code ?? ''}')).then((_) {
        if (mounted && _sync.waiting.isNotEmpty) setState(() {});
      })); // (3.262.1) a punch that waits is said and sent by itself also now
      return;
    }
    final today = '${day?['day'] ?? asked}';
    final got = light || only ? [...await home, ...List<Map<String, dynamic>?>.filled(calls.length - 1, null)] : [...await home];
    // (the server's day is of another month than the phone's clock said: his month is asked again)
    if (today.substring(0, 7) != asked.substring(0, 7)) got[0] = await _quiet({'action': 'myMonth', 'month': today.substring(0, 7)});
    // (what the server said is kept for the next opening; a part it could not say stays as it was shown)
    if (got[0] != null) HrCache.put('myMonth:${today.substring(0, 7)}', got[0]!);
    for (var i = 1; i < _kept.length; i++) {
      if (got[i] != null) HrCache.put(_kept[i], got[i]!);
    }
    if (got[5] != null) HrCache.put('myQuick', got[5]!);
    if (!light && !only && _whole) {
      _fullAt = AttendKit.kit.now();
      _seen = writes;
      _word?.cancel();
      _word = null;
    }
    if (!mounted) return;
    setState(() {
      // (a part that could not be read stays as it was shown – nothing blinks away)
      month = got[0] ?? month;
      leave = got[1] ?? leave;
      if (got[2] != null) regs = [for (final x in (got[2]!['rows'] as List? ?? const []).whereType<Map>()) x];
      mine = got[3] ?? mine;
      if (got[4] != null) teamWait = (got[4]!['rows'] as List? ?? const []).length;
      if (got[5] != null) quick = _quickOf(got[5]!);
      if (got[6] != null) {
        docState = got[6];
        HrCache.put('myDocState', got[6]!);
      }
    });
    if (!only) _workSoon(); // (3.262.0) after everything of Home – and only then
    _chatSoon();
    _cheerSoon();
  }

  /// the server's word of now for each part; a part it could not say ("ok": false) keeps what was shown
  Map<String, dynamic> _quickOf(Map<String, dynamic> j) => {
        for (final k in const ['approvals', 'onboarding', 'requests', 'small']) // small (3.258.0): the menu's "Small mobile"
          if (j[k] is Map && (j[k] as Map)['ok'] != false) k: j[k] else if (quick[k] != null) k: quick[k],
      };

  /// (3.246.0) the last answer as it is shown before the server's: which signs, never an old count
  Map<String, dynamic> _quickKept(Map<String, dynamic> j) => {
        for (final k in const ['approvals', 'onboarding', 'requests'])
          if (j[k] is Map && (j[k] as Map)['ok'] != false) k: {'may': (j[k] as Map)['may']},
        if (j['small'] is Map && (j['small'] as Map)['ok'] != false) 'small': j['small'],
      };

  /// how many report to him – 0: no "My team" on Home
  int get _teamN => mine?['team'] is num ? (mine!['team'] as num).toInt() : 0;

  /// (3.264.0) the HR office: how many sites My team shows him – also when nobody reports to him
  int get _teamOffice => mine?['team_office'] is num ? (mine!['team_office'] as num).toInt() : 0;
  Future<void> _team() async {
    await Navigator.of(context).push(hrRoute<void>(MyTeamScreen(ask: _hr)));
    if (mounted) unawaited(_fresh());
  }

  /// (3.198.0) only the Quick actions, asked again (a notification came; back from one of their pages)
  bool _qAsking = false;
  Future<void> _quickAgain() async {
    if (mounted) _chatSoon(now: _chat['on'] == true && AttendKit.kit.now() - _chatAt > 5000);
    if (_qAsking || !mounted || day == null) return;
    _qAsking = true;
    try {
      final j = await _quiet({'action': 'myQuick'});
      if (j != null) HrCache.put('myQuick', j);
      if (j != null && mounted) setState(() => quick = _quickOf(j));
    } finally {
      _qAsking = false;
    }
  }

  /// A page of the Quick actions; back from it, Home is read again (a decision changes the counts – a power taken away hides it)
  Future<void> _quickOpen(Widget page) async {
    await Navigator.of(context).push(hrRoute<void>(page));
    await _fresh(); // (a decision there counts as a change: everything is read again)
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context).push(hrRoute<void>(page));
    unawaited(_fresh());
  }

  /// A page of the bar. Home and Me are read again (a leave asked for, a paper attached on another page).
  void _go(int t) {
    if (t == tab) return;
    setState(() => tab = t);
    if (t == 0 || t == 3) unawaited(_fresh());
  }

  /// (3.255.0) his day on the page is HR's own answer of the last 20 s (never a kept copy) – the marking page starts with it at once
  bool get _justRead => day != null && _srv != null && _src != 'saved' && _src != 'stale' && AttendKit.kit.now() - _srvAt < 20000;

  /// The marking page – from the dial and from the bar's middle button: his place, the selfie, the punch (as it always was).
  Future<void> _mark() async {
    if (opening) return;
    opening = true;
    // (3.153.0, asked 20-11-2026: "sign out krtana confirmation gheil kharach sign out kraych aahe ka karan kahi lokanche chukun
    // sign out hot") before OUT he is asked once; IN goes straight on
    if (day != null && _punches.isNotEmpty && _next == 'out' && !await _askOut()) {
      opening = false;
      return;
    }
    if (!mounted) {
      opening = false;
      return;
    }
    await Navigator.of(context).push(hrRoute<void>(AttendanceScreen(quick: true, auto: true, want: day == null ? '' : _next, first: _justRead ? day : null)));
    opening = false;
    if (!mounted) return;
    setState(() => gen++);
    _load(light: true); // (3.238.0) after the marking page: his day and his month only
  }

  String get _who => '${(day?['employee'] as Map?)?['name'] ?? SessionScope.read(context).name} · ${(day?['employee'] as Map?)?['code'] ?? ''}';
  void _requests() => _push(AttendRegsScreen(ask: _hr));
  // (3.232.0 – his words of 17-12-2026: "NOTIFICATION MADHE … CLEAR CHA OPTON DE ANI HA NOTIFICATIION HISTRY HE EK TAB BANW BELL ICON APP MADHUN …
  // NOTIFICATION WAR CLICK KEL KI TE KAY KASHYA RELATED AAHE TE OEPN HOYLA HAW") the bell: the ONE Notifications page (the Portal's engine –
  // HR's notifications are in it since 05-12-2026): Notifications · History, Clear / Clear all, a notification pressed opens its place
  void _notices() => _push(const NotesScreen());
  void _places() => _push(MyPlacesScreen(ask: _hr));
  void _docs() => _push(MyDocsScreen(ask: _hr));
  void _slips() => _push(SalarySlipsScreen(ask: _hr));
  Future<bool> _photo() async {
    final ok = await setMyPhoto(context, _hr);
    if (ok && mounted) await _load();
    return ok;
  }

  Future<bool> _askOut() => askPunchOut(context, punches: _punches, shift: day?['shift'] is Map ? day!['shift'] as Map : const {}, nowMs: _nowMs());

  List<Map> get _punches => [for (final x in (day?['punches'] as List? ?? const []).whereType<Map>()) x];

  /// 'in' or 'out' – what the next punch is (the colour of the marking button).
  String get _next => _punches.isEmpty ? 'in' : ('${day?['next'] ?? 'in'}' == 'out' ? 'out' : 'in');

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    LangScope.of(context); // the words here follow the language chosen in Me
    // (3.161.0) signed out of HR: nothing of HR is shown until he signs in to it again
    if (_hrOut) {
      return Scaffold(
        backgroundColor: sk.bg,
        appBar: hrHead(context, sky: kMeSky, title: 'HR', mr: 'HR', height: 64),
        body: HrSignIn(onDone: () {
          setState(() => _hrOut = false);
          unawaited(_load());
        }),
      );
    }
    return PopScope(
      // (3.214.0) the phone's Back closes the menu first, back to the page he was on
      canPop: tab != 3,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && tab == 3) _closeMenu();
      },
      child: Scaffold(
      backgroundColor: sk.bg,
      // (3.154.0, asked 21-11-2026: "pill shape tr aahech but tyache bajun square box zalay tr tas nay zal pahije") the page goes on
      // UNDER the bar – only the pill itself is there, nothing square round it; every page's list ends clear of it
      extendBody: true,
      bottomNavigationBar: _nav(),
      body: Builder(builder: (context) {
        final under = MediaQuery.paddingOf(context).bottom; // (the bar's own height: a list's last line stands above it)
        return TabSlide(
        index: tab, // (3.122.0) the page of the tab chosen slides in from that tab's side
        child: switch (tab) {
        // (3.116.0, "ek feture ekach thikani asaw") Attendance = the month; today and marking are Home's
        1 => AttendMonthScreen(key: ValueKey('tab-att-$gen'), ask: _hr, who: _who, embedded: true),
        2 => LeaveScreen(key: ValueKey('tab-leave-$gen'), ask: _hr, embedded: true),
        3 => HrMeTab(key: const Key('hr-me'), mine: mine, day: day, ask: _hr, onDocs: _docs, onPhoto: _photo, reload: _load, inErp: widget.inErp, docsLine: _docsLine, docsGood: _docsGood, small: quick['small'] is Map ? quick['small'] as Map : const {}, work: work ?? const {}, onClose: _closeMenu),
        _ => Container(
            decoration: BoxDecoration(gradient: sk.pageFill),
            child: SafeArea(
              bottom: false,
              // (3.154.0, asked 21-11-2026: "home screen khali scroll krtana warche te name notification bell as nigun jatey te jau
              // naye") his name and the bell STAY at the top; the page moves under them
              // (3.265.0) one screen: nothing scrolls – ui/one_screen.dart makes it fit; the letters of the phone at most a little bigger here
              child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: Column(children: [
                Padding(padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s2), child: _top(s)),
                SavedLine(kind: _src, at: HrCache.savedAt('myAttend')), // (3.171.0 patch 4 – SNI picture 5)
                Expanded(
                  child: LayoutBuilder(builder: (context, box) {
                    return RefreshIndicator(
                      // (pulled down by hand: what the network says is told)
                      onRefresh: () {
                        if (LiveChan.i.telling) return _heard(); // (3.256.0) a word of the site – not his hand
                        _byHand = true;
                        return _load();
                      },
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false, overscroll: false),
                        child: ListView(key: const Key('hr-home'), physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()), padding: EdgeInsets.zero, children: [
                          SizedBox(height: box.maxHeight, child: Padding(padding: EdgeInsets.fromLTRB(DS.s4, DS.s1, DS.s4, under + DS.s1), child: _page(s, box.maxWidth, box.maxHeight - under))),
                        ]),
                      ),
                    );
                  }),
                ),
              ])),
            ),
          ),
      },
      );
      }),
      ),
    );
  }

  // ---- ONE SCREEN (3.265.0 – his approved pictures of 28-12-2026): who he is · the attendance · My team | My task · Quick actions · his work locations · For you. An unfolded phone / a tablet: two columns.
  Widget _page(Session s, double w, double h) {
    final wide = w >= 600;
    final say = <Widget>[
      if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('hh-err')),
      // (3.255.0) taken but not confirmed by HR: said plainly – never as marked
      for (final k in _sync.waiting)
        InfoLine(_t('${k.kind == 'in' ? 'IN' : 'OUT'} ${indiaTime(k.atDevice)} is not marked yet – it is safe on this phone and is sent by itself.', '${k.kind == 'in' ? 'IN' : 'OUT'} ${indiaTime(k.atDevice)} अजून लागलेले नाही – ते या phone मध्ये सुरक्षित आहे आणि आपोआप पाठवले जाईल.'), help: false, key: Key('hh-kept-${k.kind}')),
    ];
    Widget col(List<Widget> l) => OneScreen(
          child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < l.length; i++) Padding(padding: EdgeInsets.only(bottom: i == l.length - 1 ? DS.s2 : DS.s3), child: l[i]),
          ]),
        );
    if (day == null) {
      return col([
        ...say,
        if (loading && quick.isNotEmpty) _quick(), // (3.246.0) the first opening of a day: his signs do not wait for his day
        if (loading) Skeleton.dashboard(tiles: 2), // (3.203.0) HR Home's shape until his day comes – a kept copy shows at once instead
        // (3.170.0) the Super Admin (no day of his own here) sees the Mess card – or why there is none – on HR Home too
        if (!loading && s.superAdmin && !s.siteHome) const MessCard(key: Key('hh-mess-super')),
        if (!loading && canSwitch(s)) Align(child: _switchButton(s)),
      ]);
    }
    final team = _teamTask(), locs = _placesLine(), you = _forYouLine();
    // a phone held sideways: very wide and very low – three columns
    if (wide && h < 330) {
      Widget three(List<Widget?> l) => Expanded(child: col([for (final x in l) if (x != null) x]));
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [three([...say, _idCard(s), team]), const SizedBox(width: DS.s3), three([_hero(s), locs]), const SizedBox(width: DS.s3), three([_quick(), you])]);
    }
    final a = [Rise(order: 0, child: _idCard(s)), Rise(order: 1, child: _hero(s)), if (team != null) Rise(order: 2, child: team)];
    // (23-11-2026, picture N6) FALCON's Mess – nothing when FALCON is not connected or has no mess for his site; (3.174.0) with a site home it is there
    final b = [Rise(order: 3, child: _quick()), if (locs != null) Rise(order: 4, child: locs), if (!s.siteHome) const MessCard(), if (you != null) Rise(order: 5, child: you)];
    return wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: col([...say, ...a])), const SizedBox(width: DS.s4), Expanded(child: col(b))])
        : col([...say, ...a, ...b]);
  }

  // ---- the greeting and the date; Messages and the bell with what waits
  Widget _top(Session s) {
    final t = DateTime.fromMillisecondsSinceEpoch(_nowMs() + 19800000, isUtc: true), h = t.hour;
    final un = (mine?['notices'] as Map?)?['unread'], old = un is num ? un.toInt() : 0;
    Widget sign(String key, IconData icon, int n, String tip, VoidCallback go) => Stack(clipBehavior: Clip.none, children: [
          hrIconBox(icon, key: Key(key), size: 44, icon: 21, tooltip: tip, onTap: go),
          if (n > 0) Positioned(right: -5, top: -5, child: IgnorePointer(child: countBadge(n, key: Key('$key-n')))),
        ]);
    return Row(children: [
      if (widget.inErp) Padding(padding: const EdgeInsets.only(right: 10), child: hrIconBox(Icons.arrow_back_ios_new_rounded, key: const Key('hh-back'), size: 44, icon: 17, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: () => Navigator.of(context).maybePop())),
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening', mr: h < 12 ? 'शुभ सकाळ' : h < 17 ? 'शुभ दुपार' : 'शुभ संध्याकाळ', key: const Key('hh-hello'), maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.w800, color: sk.ink, height: 1.2)),
            m.Text(longDay(t), key: const Key('hh-date'), maxLines: 1, style: TextStyle(fontSize: 13.5, color: sk.muted, height: 1.3)),
          ]),
        ),
      ),
      const SizedBox(width: DS.s2),
      if (_chat['on'] == true) ...[sign('hh-chat', Icons.chat_bubble_outline_rounded, _chat['unread'] is num ? (_chat['unread'] as num).toInt() : 0, _t('Messages', 'Messages'), _messages), const SizedBox(width: DS.s2 + 2)],
      // (3.232.0) the bell opens the ONE Notification Centre: its count is that list's unread (the Portal's); a Portal of before: HR's own
      ListenableBuilder(listenable: Notes.i, builder: (_, __) => sign('hh-bell', Icons.notifications_none_rounded, Notes.i.there ? Notes.i.unread : old, _t('Notifications', 'Notifications'), _notices)),
    ]);
  }

  // ---- THE BLUE CARD – as Attendance and Leave have theirs: his photo, name, designation, site; his code · department · reporting manager; "Change module" (the same in every module – ui/mod_switch.dart)
  Widget _switchButton(Session s, {bool small = false}) => Semantics(
        button: true,
        label: _t('Change module', 'Module बदला'),
        child: GestureDetector(
          key: const Key('hh-switch'),
          behavior: HitTestBehavior.opaque,
          onTap: () => showModuleSwitch(context, here: 'hr'),
          child: Bounce(
            to: .92,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              padding: EdgeInsets.symmetric(horizontal: small ? 0 : DS.s3),
              alignment: small ? Alignment.center : null,
              width: small ? 44 : null,
              decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(small ? 14 : 22), boxShadow: const [BoxShadow(color: Color(0x59DDAD40), blurRadius: 14, offset: Offset(0, 5))]),
              child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.grid_view_rounded, size: 18, color: Sk.goldInk),
                if (!small) ...[const SizedBox(width: 7), Text('Change\nmodule', mr: 'Module\nबदला', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Sk.goldInk, height: 1.15))],
              ]),
            ),
          ),
        ),
      );

  Widget _idCard(Session s) {
    final e = (mine?['employee'] as Map?) ?? (day?['employee'] as Map?) ?? const {}, name = '${(day?['employee'] as Map?)?['name'] ?? s.name}';
    final des = '${e['designation'] ?? ''}'.isNotEmpty ? '${e['designation']}' : HrCats.name('${e['category'] ?? ''}');
    Widget cell(String key, String en, String mr, String v, int flex) => Expanded(
          flex: flex,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(en, mr: mr, maxLines: 1, style: const TextStyle(fontSize: 11, color: Color(0xFFB4C0E4)))),
            const SizedBox(height: 2),
            // (a long name is made a little smaller rather than cut)
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(v.isEmpty ? '–' : v, key: Key(key), maxLines: 1, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white))),
          ]),
        );
    return leaveHero(
      key: const Key('hh-id'),
      padding: const EdgeInsets.all(DS.s3 + 2),
      child: LayoutBuilder(builder: (_, box) {
        final tight = box.maxWidth < 270;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: sk.fill),
              child: hrFace(name, '${mine?['photo'] ?? ''}', size: tight ? 46 : 58, radius: 30, bg: const Color(0xFF14224A), ink: const Color(0xFFF3D889), letters: tight ? 17 : 21),
            ),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(name, key: const Key('hh-name'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: tight ? 14.5 : name.length > 20 ? 15 : 17, fontWeight: FontWeight.w800, color: Colors.white, height: 1.18)),
                if (des.isNotEmpty) m.Text(des, key: const Key('hh-desig'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: Color(0xFFF1D27A), height: 1.4)),
                Row(children: [
                  const Icon(Icons.location_on_rounded, size: 13, color: Color(0xFFF1D27A)),
                  const SizedBox(width: 3),
                  Flexible(child: m.Text(hrSite(s)?.name ?? s.siteName, key: const Key('hh-site-name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFFC9D3EE), height: 1.4))),
                ]),
              ]),
            ),
            if (canSwitch(s)) ...[const SizedBox(width: DS.s2), _switchButton(s, small: tight)],
          ]),
          const SizedBox(height: DS.s3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2),
            decoration: BoxDecoration(color: const Color(0x17FFFFFF), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x29FFFFFF))),
            child: Row(children: [
              cell('hh-code', 'Emp. code', 'Emp. code', '${e['code'] ?? ''}', 9),
              const SizedBox(width: DS.s2),
              cell('hh-dept', 'Department', 'Department', '${e['department'] ?? ''}', 11),
              const SizedBox(width: DS.s2),
              cell('hh-boss', 'Reporting manager', 'Reporting manager', '${e['manager'] ?? ''}', 13),
            ]),
          ),
        ]);
      }),
    );
  }

  // ---- THE DIAL: his shift as a ring with the hours on it, the disc that marks (the server's live clock, SIGN IN / SIGN OUT);
  //      Check in · Check out
  Widget _hero(Session s) {
    final punches = _punches, next = _next;
    // ('done' – the site's rule "once a day": nothing more today – reads as the day done)
    final stopped = day?['may'] == false || '${day?['phone'] ?? ''}' == 'other' || (day?['places'] as List? ?? const []).isEmpty;
    final sky = skyOf(any: punches.isNotEmpty, next: next, stopped: stopped);
    var tin = '', tout = '', lastIn = '';
    for (final p in punches) {
      if (p['kind'] == 'in' && tin.isEmpty) tin = '${p['time'] ?? ''}';
      if (p['kind'] == 'in') lastIn = '${p['time'] ?? ''}';
      if (p['kind'] == 'out') tout = '${p['time'] ?? ''}';
    }
    final nowMs = _nowMs(), india = DateTime.fromMillisecondsSinceEpoch(nowMs + 19800000, isUtc: true);
    final shift = day?['shift'] is Map ? day!['shift'] as Map : const {};
    final a = _hm(shift['start']), b0 = _hm(shift['end']);
    // where a time of the day stands on the ring (a night shift ends on the next day)
    double? at(int? t) {
      if (a == null || b0 == null || t == null) return null;
      final b = b0 > a ? b0 : b0 + 1440, x = t < a && b > 1440 ? t + 1440 : t;
      return ((x - a) / (b - a)).clamp(0.0, 1.0).toDouble();
    }

    final closed = '${day?['closed'] ?? ''}'.isNotEmpty;
    // (3.227.0 – his words of 16-12-2026: "jewa he press krtil tyanch ky pending aahe tyana te fill krun submit krta yaw") his record not complete:
    // the circle pressed asks what is missing (record_fix.dart) – a server of before (no `missing`): Attendance as before
    // (3.232.0) the sheet only when one of its reasons has something to do ('office' alone – a server of before – opens Attendance as before)
    final miss = recordMissing(day), why0 = sky == Sky.grey ? stopReasons(day) : const <String>[], why = why0.any((r) => r != 'office') ? why0 : const <String>[];
    final (String state, String big, String under) = switch (sky) {
      Sky.day => (_t('On duty since $lastIn', '$lastIn पासून कामावर'), 'PUNCH OUT', _t('Tap to mark', 'दाबा')), // (3.159.0, asked 21-11-2026: "sign in and sign out diste – tyache jagi punch in and punch out as banaw")
      Sky.dusk => closed
          ? (_t('Closed by itself – absent', 'आपोआप बंद – गैरहजर'), _t('ABSENT', 'गैरहजर'), _t('Regularize the day', 'Regularize करा'))
          : (_t('Today is done', 'आजची हजेरी पूर्ण'), _t('DONE', 'पूर्ण'), _t('See your month', 'महिना पहा')),
      // (3.232.0 – his words of 17-12-2026: "KAY PROBLEM AAHE KONTE DETAIL MISSING AAHE TE EMPLOYEE SWATAA FILL KREL") pressed: why, with what to do
      Sky.grey => (
          _t('Cannot be marked', 'लावता येत नाही'),
          '–',
          why.length == 1 && miss != null ? _t('Tap – fill details', 'दाबा – माहिती भरा') : why.isNotEmpty ? _t('Tap – see why', 'दाबा – कारण पहा') : _t('Open Attendance', 'Attendance उघडा')
        ),
      _ => (_t('Not marked yet', 'अजून लावलेली नाही'), 'PUNCH IN', _t('Tap to mark', 'दाबा')),
    };
    // the day done or stopped: the Attendance page says it all; else the marking page
    // (3.232.0) only his record to fill: straight to it (3.227.0); anything else that stops it: the sheet that says why (why_stop.dart)
    final VoidCallback go = why.length == 1 && miss != null
        ? _complete
        : why.isNotEmpty
            ? _whyStop
            : miss != null
                ? _complete
                : sky == Sky.dusk || sky == Sky.grey
                    ? () => _go(1)
                    : _mark;
    Widget stat(String key, String v, String en) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: DS.s2 + 2),
            decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(DS.s3)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(en, maxLines: 1, style: TextStyle(fontSize: 11.5, color: sk.muted)),
              FittedBox(fit: BoxFit.scaleDown, child: m.Text(v.isEmpty ? '– –:– –' : v, key: Key(key), maxLines: 1, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: v.isEmpty ? sk.faint : sk.ink))),
            ]),
          ),
        );
    // (3.265.0 – his words of 28-12-2026: "attendance card small kr jyat punch in out aahe") the circle on the left, his day beside it – what a touch does is as before
    return Container(
      key: const Key('hh-hero'),
      padding: const EdgeInsets.all(DS.s3),
      decoration: sk.box(radius: 24),
      child: Row(children: [
        Semantics(
          button: true,
          child: GestureDetector(
            key: const Key('hh-slide'),
            behavior: HitTestBehavior.opaque,
            onTap: go,
            onLongPress: go,
            child: Bounce(to: .94, child: PunchDial(size: 106, now: at(india.hour * 60 + india.minute), big: big, under: under, dim: sky == Sky.grey || sky == Sky.dusk, tone: sky == Sky.day ? 'out' : sky == Sky.dusk || sky == Sky.grey ? null : 'in')),
          ),
        ),
        const SizedBox(width: DS.s3 + 2),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(state, key: const Key('hh-big'), maxLines: 1, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink))),
            const SizedBox(height: 6),
            _placeChip(),
            const SizedBox(height: DS.s2 + 2),
            Row(children: [stat('hh-in', tin, 'IN'), const SizedBox(width: DS.s2), stat('hh-out', tout, 'OUT')]),
          ]),
        ),
      ]),
    );
  }

  // (3.227.0) his record not complete: he fills what is missing, then Home reads his day again – the circle says PUNCH IN
  Future<void> _complete() async {
    final miss = recordMissing(day);
    if (miss == null) return;
    final ok = await completeRecord(context, ask: _hr, missing: miss);
    if (!ok || !mounted) return;
    donePop(context, _t('Saved', 'Save झाले'), detail: _t('You can mark your attendance now.', 'आता तुम्ही हजेरी लावू शकता.'));
    await _load();
  }

  // (3.232.0) the grey circle: every reason, each with what he can do (fill his record, tell HR); the Attendance page from it too
  Future<void> _whyStop() async {
    final d = day;
    if (d == null) return;
    final r = await whyStop(context, ask: _hr, day: d);
    if (!mounted) return;
    if (r == 'fill') await _complete();
    if (r == 'open') _go(1);
  }

  // ---- MY WORK LOCATIONS: one line – where he stands of the nearest; pressed: his places and the map
  Widget? _placesLine() {
    final places = shownPlaces([for (final x in (day?['places'] as List? ?? const [])) WorkPlace.fromJson(x)].whereType<WorkPlace>());
    if (places.isEmpty) return null;
    final f = AttendWhere.i.fix, hit = f == null ? null : nearestPlace(places, f.lat, f.lng), ok = hit?.inside == true;
    final (Color c, Color soft) = sk.tint(const Color(0xFF152655), const Color(0xFFDFE5F4));
    return _wideRow(
      key: 'hh-places',
      sign: Icons.location_on_rounded,
      c: c,
      soft: soft,
      title: _t('My work locations', 'माझी कामाची ठिकाणं'),
      sub: hit == null ? places.first.name : ok ? _t('${hit.place.name} – you are here', '${hit.place.name} – तुम्ही इथे आहात') : _t('${hit.place.name} – ${hit.distance} m away', '${hit.place.name} – ${hit.distance} m दूर'),
      tail: places.length > 1 ? m.Text('${places.length}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.muted)) : null,
      onTap: _places,
    );
  }

  /// One line of Home over its whole width.
  Widget _wideRow({required String key, required IconData sign, required Color c, required Color soft, required String title, required String sub, Widget? tail, required VoidCallback onTap}) => Semantics(
        button: true,
        child: GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Bounce(
            to: .98,
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2),
              decoration: sk.box(radius: 18),
              child: Row(children: [
                Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(13)), child: Icon(sign, size: 21, color: c)),
                const SizedBox(width: DS.s3),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    m.Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)),
                    m.Text(sub, key: Key('$key-sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted)),
                  ]),
                ),
                if (tail != null) ...[const SizedBox(width: DS.s2), tail],
                Icon(Icons.chevron_right_rounded, size: 21, color: sk.muted),
              ]),
            ),
          ),
        ),
      );

  // ---- (3.198.0 – his brief "… HR HOME, DYNAMIC ACCESS CONTROL AND MY REQUESTS"; pictures 01–03 and his pick "2") QUICK ACTIONS: only
  //      what he may do NOW (the server's word – rcl-hr myQuick): Approvals (something can wait for his decision), Smart Onboarding (he
  //      may start / verify / approve it), My Requests (an employee). Never a card shown greyed out; the cards close up when one goes.
  //      The counts: what waits for HIM (never another's).
  //      (3.214.0 – his words of 14-12-2026: "quick action tab sagle tab card chi size ek sarkhi"; "etke mothe nkot"; "slide nkoy small kr";
  //      "card names small kr ek size thew") with Leave · Regularize · Documents · Salary slip in ONE line, every one the same size, every
  //      name the same size (the biggest that lets every name stand whole), what waits as a red count on its sign; nothing slides
  //      (3.216.0 – his words of 15-12-2026: "quick action madhun leave and document he 2 option remove kr fkt approvals smart onbording my
  //      request regulariz salari slip ethkech thew mhanje he proper distil text nit distil") Leave (the bar's own) and Documents (the ☰
  //      menu's "My documents", For you) are not in it: Approvals · Smart Onboarding · My Requests (as the server says) · Regularize ·
  //      Salary slip – fewer signs, so the names stand bigger (up to 12.5)
  Widget _quick() {
    final short = MediaQuery.sizeOf(context).width < 340; // a folded phone: the names of one word
    Map? part(String k) => quick[k] is Map && (quick[k] as Map)['may'] == true ? quick[k] as Map : null;
    int n(Map? p, String k) => p?[k] is num ? (p![k] as num).toInt() : 0;
    final ap = part('approvals'), on = part('onboarding'), rq = part('requests');
    final waiting = regs.where((q) => q['status'] == 'pending').length + teamWait;
    const red = Color(0xFFD93025);
    final items = <(String, IconData, Color, Color, String, int, Color, VoidCallback)>[
      if (ap != null) ('hq-appr', Icons.fact_check_outlined, const Color(0xFF1F55C4), const Color(0xFFE3EBFB), _t('Approvals', 'Approvals'), n(ap, 'count'), red, () => _quickOpen(ApprovalsScreen(ask: _hr))),
      if (on != null) ('hq-onb', Icons.how_to_reg_outlined, const Color(0xFF8A5A00), const Color(0xFFFFF3D1), short ? 'Onboarding' : 'Smart Onboarding', n(on, 'count'), red, () => _quickOpen(SmartOfficeScreen(ask: _hr))),
      if (rq != null) ('hq-req', Icons.assignment_outlined, const Color(0xFF1F5FBF), const Color(0xFFE6EEFB), short ? _t('Requests', 'विनंत्या') : _t('My Requests', 'माझ्या विनंत्या'), n(rq, 'pending'), sk.dark ? const Color(0xFF5A5A62) : const Color(0xFF13203F), () => _quickOpen(MyRequestsScreen(ask: _hr))),
      ('hh-reqs', Icons.edit_calendar_outlined, const Color(0xFF8A5A00), const Color(0xFFFFF3D1), 'Regularize', waiting, red, _requests),
      // (3.232.0 – his words of 17-12-2026: "SALARY SLIP CH NAME FKT SALARY DE") – this month so far on top, then the slips
      ('hh-slip', Icons.payments_outlined, const Color(0xFF0B5FA5), const Color(0xFFE3EEFB), _t('Salary', 'पगार'), 0, red, _slips),
    ];
    Widget badge(String key, int v, Color c) => Container(
          constraints: const BoxConstraints(minWidth: 18),
          height: 18,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(9), border: Border.all(color: sk.card, width: 1.5)),
          child: m.Text(v > 99 ? '99+' : '$v', key: Key('$key-n'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
        );
    final body = LayoutBuilder(builder: (context, box) {
      final cell = (box.maxWidth - 8) / items.length, room = cell - 2, scale = MediaQuery.textScalerOf(context);
      // ONE size for every name: the biggest (11 down to 7) at which each name stands whole in two lines – no word cut (seven signs:
      // "Smart Onboarding" was cut at 7.5 on a 360 phone – the build's picture of 14-12-2026)
      bool fits(String t, double f) {
        final st = TextStyle(fontFamily: 'Rubik', fontSize: f, fontWeight: FontWeight.w500, height: 1.15, letterSpacing: 0);
        final all = TextPainter(text: TextSpan(text: t, style: st), textDirection: TextDirection.ltr, textScaler: scale, maxLines: 2, textAlign: TextAlign.center)..layout(maxWidth: room);
        return !all.didExceedMaxLines && t.split(RegExp(r'\s+')).every((w) => (TextPainter(text: TextSpan(text: w, style: st), textDirection: TextDirection.ltr, textScaler: scale, maxLines: 1)..layout()).width <= room);
      }
      var f = 12.5;
      while (f > 7 && !items.every((x) => fits(x.$5, f))) {
        f -= .25;
      }
      return Container(
        padding: const EdgeInsets.fromLTRB(4, 11, 4, 10),
        decoration: sk.box(radius: 20),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final x in items)
            Expanded(
              child: GestureDetector(
                key: Key(x.$1),
                behavior: HitTestBehavior.opaque,
                onTap: x.$8,
                child: Bounce(
                  to: .92,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Stack(clipBehavior: Clip.none, children: [
                      () {
                        final (Color c, Color soft) = sk.tint(x.$3, x.$4);
                        return Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12)), child: Icon(x.$2, size: 19, color: c));
                      }(),
                      if (x.$6 > 0) Positioned(right: -8, top: -7, child: badge(x.$1, x.$6, x.$7)),
                    ]),
                    const SizedBox(height: 6),
                    m.Text(x.$5, key: Key('${x.$1}-name'), textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontFamily: 'Rubik', fontSize: f, fontWeight: FontWeight.w500, color: sk.ink, height: 1.15, letterSpacing: 0)),
                  ]),
                ),
              ),
            ),
        ]),
      );
    });
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(DS.s1, 0, DS.s1, 6),
        child: Text('Quick actions', mr: 'झटपट कामे', style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
      ),
      KeyedSubtree(key: const Key('hh-quick'), child: body),
    ]);
  }

  // ---- MY TEAM | MY TASK, side by side (3.265.0 – his words: "My team je aahe te 2 yat split, my team and my task as asel"). My team: who has a team (or the HR office's sites); My task: his work of today (rcl-hr `myWork`: how many of it are done – asked only once he is IN) –
  //      without a team it takes the whole width.
  Widget? _teamTask() {
    final may = work?['may'] is Map ? work!['may'] as Map : const {}, has = work?['ready'] != false; // (an HR server of before: no My Work)
    final n = work?['n'] is Map ? work!['n'] as Map : const {}, all = n['all'] is num ? (n['all'] as num).toInt() : 0, done = n['done'] is num ? (n['done'] as num).toInt() : 0;
    final team = _teamN > 0 || _teamOffice > 0;
    if (!team && !has) return null;
    final said = workOn(work) && all > 0;
    Widget card(String key, IconData sign, Gradient g, Color ink, String title, String sub, VoidCallback go, {double? part}) => Expanded(
          child: Semantics(
            button: true,
            child: GestureDetector(
              key: Key(key),
              behavior: HitTestBehavior.opaque,
              onTap: go,
              child: Bounce(
                to: .96,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2 + 2),
                  decoration: sk.box(radius: 20),
                  child: Row(children: [
                    Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(gradient: g, borderRadius: BorderRadius.circular(14)), child: Icon(sign, size: 23, color: ink)),
                    const SizedBox(width: DS.s2 + 2),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(title, maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15.5, fontWeight: FontWeight.w800, color: sk.ink))),
                        if (sub.isNotEmpty) FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(sub, key: Key('$key-n'), maxLines: 1, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35))),
                        if (part != null) Padding(padding: const EdgeInsets.only(top: 5), child: ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: part, minHeight: 4, color: const Color(0xFFDDAD40), backgroundColor: sk.blank))),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (team)
          card('hh-team', Icons.groups_rounded, const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A4DB5), Color(0xFF14275C)]), Colors.white, _t('My team', 'माझी टीम'),
              _teamN > 0 ? (_teamN == 1 ? _t('1 person', '1 जण') : _t('$_teamN people', '$_teamN जण')) : (_teamOffice == 1 ? '1 site' : '$_teamOffice sites'), _team),
        if (team && has) const SizedBox(width: DS.s3),
        if (has)
          card('hh-work', Icons.assignment_rounded, sk.fill, Sk.goldInk, _t('My task', 'माझे काम'), said ? _t('$done of $all done', '$all पैकी $done झाले') : work == null ? _t('Today', 'आज') : may['work'] == true || may['summary'] == true ? _t('My team\'s work', 'टीमचे काम') : _t('Nothing for today', 'आज काही नाही'), _workOpen, part: said ? done / all : null),
      ]),
    );
  }

  /// What waits: his leave not decided yet, a day gone that counts as absent and can still be asked for, his team's requests –
  /// and (3.114.0, rcl-hr "coming") a paper of his that runs out within 30 days, his birthday, his years at work today.
  List<_Note> _notes() {
    const blue = Color(0xFF0B5FA5), blueSoft = Color(0xFFE3EEFB), red = Color(0xFFC22A1B), redSoft = Color(0xFFFFE6E3), amber = Color(0xFF8A5A00), amberSoft = Color(0xFFFFF3D1);
    final out = <_Note>[];
    // (3.136.0, rcl-hr step 16) the seven-day rule: his papers due – held until they are there (first, in red)
    final dr = mine?['doc_rule'];
    if (dr is Map && (dr['missing'] as List? ?? const []).isNotEmpty) {
      final miss = (dr['missing'] as List).map((x) => tr('$x')).join(', '), due = dayName('${dr['due'] ?? ''}');
      out.add(_Note('hh-n-seven', Icons.assignment_late_outlined, red, redSoft,
          dr['blocked'] == true ? _t('Attach your papers – the app is held', 'तुमची कागदपत्रे जोडा – app थांबवलं आहे') : dr['late'] == true ? _t('Your papers were due by $due', 'तुमची कागदपत्रे $due पर्यंत हवी होती') : _t('Your papers are due by $due', 'तुमची कागदपत्रे $due पर्यंत द्यायची आहेत'),
          miss, _t('Attach', 'जोडा'), _docs));
    }
    for (final q in (leave?['requests'] as List? ?? const []).whereType<Map>()) {
      if (q['status'] == 'pending') out.add(_Note('hh-n-leave-${q['id']}', Icons.event_available_rounded, blue, blueSoft, _t('Leave on ${dayName('${q['from']}')}', '${dayName('${q['from']}')} ची रजा'), q['waits'] is Map ? leaveWaits(q) : _t('Waiting for approval', 'मंजुरीची वाट'),      // (3.147.0) who it waits for
           _t('See', 'पहा'), () => _go(2)));
    }
    final today = '${month?['today'] ?? ''}', back = month?['reg_days'] is num ? (month!['reg_days'] as num).toInt() : 0, t = DateTime.tryParse('${today}T00:00:00Z');
    final asked = {for (final q in regs) if (q['status'] == 'pending') '${q['day']}'};
    if (t != null && back > 0 && (month?['reg'] is! Map || (month!['reg'] as Map)['closed'] != true)) { // (3.204.0) not a month closed for a request
      for (final d in (month?['all'] as List? ?? const []).whereType<Map>().toList().reversed) {
        final dd = DateTime.tryParse('${d['day']}T00:00:00Z');
        if (d['code'] != 'A' || dd == null || !dd.isBefore(t) || t.difference(dd).inDays > back || d['reg_open'] == false || asked.contains('${d['day']}')) continue;
        out.add(_Note('hh-n-day-${d['day']}', Icons.error_outline_rounded, red, redSoft, _t('${dayName('${d['day']}')} has no punch', '${dayName('${d['day']}')} ला हजेरी नाही'), _t('Regularize it', 'Regularize करा'), _t('Regularize', 'Regularize'), () async {
          final ok = await askRegularize(context, _hr, '${d['day']}', code: 'A');
          if (!mounted) return;
          if (ok) donePop(context, _t('Request sent', 'विनंती पाठवली'), detail: _t('It counts when it is approved.', 'मंजूर झाल्यावर धरले जाईल.'));
          _load();
        }));
        break; // the newest such day; the others are in "This month"
      }
    }
    // (3.198.0) a paper of his still to verify: the first one, with "Verify"
    final tv = docState == null ? const <Map>[] : docsToVerify(docState);
    if (tv.isNotEmpty) {
      final k = tv.first, st = '${k['state']}';
      out.add(_Note('hh-n-verify', Icons.description_outlined, amber, amberSoft, tr('${k['name']}'),
          st == 'again' ? _t('Upload again – Lion could not verify it', 'पुन्हा upload करा – Lion ला verify करता आले नाही') : st == 'not_verified' ? _t('Not verified – upload it again', 'Verified नाही – पुन्हा upload करा') : _t('Not uploaded', 'Upload केलेले नाही'),
          _t('Verify', 'Verify'), _docs));
    }
    if (Cheer.i.today.isNotEmpty) {
      final l = [for (final x in Cheer.i.today) if (x['wished'] != true) x];
      if (l.isNotEmpty) out.add(_Note('hh-n-bday', Icons.cake_outlined, amber, amberSoft, l.length == 1 ? _t('${l.first['name']} – birthday today', '${l.first['name']} – आज वाढदिवस') : _t('${l.length} birthdays today', 'आज ${l.length} वाढदिवस'), _t('Send a wish', 'शुभेच्छा द्या'), _t('Wish', 'शुभेच्छा'), () => Navigator.of(context).push(hrRoute<void>(BdaysScreen(ask: _hr))).then((_) {
            if (mounted) setState(() {});
          })));
    }
    if (teamWait > 0) out.add(_Note('hh-n-team', Icons.groups_2_outlined, amber, amberSoft, _t('$teamWait of your team wait for you', 'तुमच्या टीमच्या $teamWait विनंत्या'), _t('Approve or refuse', 'मंजूर करा किंवा नाकारा'), _t('Open', 'उघडा'), _requests));
    final coming = (mine?['coming'] as Map?) ?? const {};
    for (final p in (coming['papers'] as List? ?? const []).whereType<Map>()) {
      final l = p['left'] is num ? (p['left'] as num).toInt() : 0;
      out.add(_Note('hh-n-paper-${out.length}', Icons.description_outlined, red, redSoft, tr('${p['paper'] ?? ''}'),
          l < 0 ? _t('ran out on ${dayName('${p['expires_on']}')}', '${dayName('${p['expires_on']}')} ला मुदत संपली') : l == 0 ? _t('runs out today', 'आज मुदत संपते') : _t('runs out in $l days', '$l दिवसांत मुदत संपते'), _t('Renew', 'नवीन जोडा'), _docs));
    }
    if (coming['birthday'] == true) out.add(_Note('hh-n-bday', Icons.cake_outlined, kPurple, const Color(0xFFE8F0F6), _t('Happy birthday!', 'वाढदिवसाच्या शुभेच्छा!'), _t('From all of us at work', 'आम्हा सर्वांकडून'), '', null));
    final yrs = coming['work_years'] is num ? (coming['work_years'] as num).toInt() : 0;
    if (yrs > 0) out.add(_Note('hh-n-years', Icons.workspace_premium_outlined, amber, amberSoft, _t('$yrs ${yrs == 1 ? 'year' : 'years'} with us today', 'आज आमच्यासोबत $yrs वर्षे'), _t('Thank you for your work', 'तुमच्या कामाबद्दल धन्यवाद'), '', null));
    return out;
  }

  // (3.214.0 – his words: "khali for you section premium"; his picture approved) a thin gold line on top, the star, "n to do", and each thing
  // that waits in its own tinted strip with its colour on the left, its sign, two lines of title, its sub and its button
  /// (3.265.0) one line on Home: the first thing and how many; pressed: the whole list
  Widget? _forYouLine() {
    final notes = _notes();
    if (notes.isEmpty) return null;
    final n = notes.first, todo = notes.where((x) => x.onTap != null).length;
    final (Color c, Color soft) = sk.tint(n.c, n.soft);
    return _wideRow(
      key: 'hh-for',
      sign: n.icon,
      c: c,
      soft: soft,
      title: _t('For you', 'तुमच्यासाठी'),
      sub: n.title,
      tail: todo < 1
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: sk.dark ? const Color(0x29E5484D) : const Color(0xFFFFE6E3), borderRadius: BorderRadius.circular(99)),
              child: m.Text(_t('$todo to do', '$todo बाकी'), key: const Key('hh-for-n'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFC22A1B)))),
      onTap: _openForYou,
    );
  }

  Future<void> _openForYou() async {
    final go = await showSheet<VoidCallback>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sk.bg,
      showDragHandle: true,
      builder: (c) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .8),
        child: SingleChildScrollView(key: const Key('hh-for-list'), padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s4), child: _forYou((f) => Navigator.of(c).pop(f))),
      ),
    );
    if (mounted) go?.call();
  }

  Widget _forYou(void Function(VoidCallback) go) {
    final notes = _notes();
    final todo = notes.where((n) => n.onTap != null).length, dark = sk.dark;
    final gold = dark ? const Color(0xFFC8A664) : const Color(0xFFC9960A);
    return Container(
        key: const Key('hh-for-card'),
        clipBehavior: Clip.antiAlias,
        decoration: sk.box(radius: 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(height: dark ? 2 : 3, decoration: BoxDecoration(gradient: LinearGradient(colors: [gold.withValues(alpha: dark ? .15 : 1), Color.lerp(gold, Colors.white, .6)!.withValues(alpha: dark ? .55 : 1), gold.withValues(alpha: dark ? .15 : 1)]))),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 2),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(gradient: dark ? null : Sk.goldFill, color: dark ? sk.blank : null, borderRadius: BorderRadius.circular(12), border: dark ? Border.all(color: const Color(0x66C8A664)) : null),
                child: Icon(Icons.star_rounded, size: 19, color: dark ? gold : Sk.goldInk),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('For you', mr: 'तुमच्यासाठी', style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
                  Text('What waits for you today', mr: 'आज तुमच्यासाठी काय बाकी आहे', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: sk.muted)),
                ]),
              ),
              if (todo > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: dark ? const Color(0x29E5484D) : const Color(0xFFFFE6E3), borderRadius: BorderRadius.circular(99)),
                  child: m.Text(_t('$todo to do', '$todo बाकी'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: dark ? const Color(0xFFFF8A80) : const Color(0xFFC22A1B))),
                ),
            ]),
          ),
          for (final n in notes)
            () {
              final (Color c, Color soft) = sk.tint(n.c, n.soft);
              return GestureDetector(
                key: Key(n.key),
                behavior: HitTestBehavior.opaque,
                onTap: n.onTap == null ? null : () => go(n.onTap!),
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [c.withValues(alpha: dark ? .12 : .07), c.withValues(alpha: dark ? .04 : .02)]),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.withValues(alpha: dark ? .3 : .22)),
                  ),
                  child: IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Container(width: 4, color: c),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 11, 10, 11),
                          child: Row(children: [
                            Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: sk.card, shape: BoxShape.circle, border: Border.all(color: c.withValues(alpha: .45), width: 1.5)), child: Icon(n.icon, size: 19, color: c)),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                m.Text(n.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25)),
                                const SizedBox(height: 2),
                                m.Text(n.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: sk.muted, height: 1.25)),
                              ]),
                            ),
                            if (n.go.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.fromLTRB(11, 8, 8, 8),
                                decoration: BoxDecoration(color: dark ? const Color(0xFF2E2E33) : const Color(0xFF0F1F3D), borderRadius: BorderRadius.circular(12), border: dark ? Border.all(color: const Color(0x73C8A664)) : null),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  m.Text(n.go, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: dark ? const Color(0xFFE9D7A8) : Colors.white)),
                                  Icon(Icons.chevron_right_rounded, size: 16, color: dark ? const Color(0xFFE9D7A8) : Colors.white),
                                ]),
                              ),
                            ],
                          ]),
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            }(),
          const SizedBox(height: 12),
        ]),
      );
  }

  // ---- THE BAR – "the hill" (ui/hill_bar.dart; 3.265.0, his pick "4"): Home · Attendance · Leave · ☰ (✕ while the menu is open, a red dot when something in it waits)
  Widget _nav() => HillBar(
        key: const Key('hr-nav'),
        at: tab,
        items: [
          const HillItem('nav-home', Icons.home_rounded, 'Home'),
          HillItem('nav-att', Icons.event_available_rounded, _t('Attendance', 'हजेरी')),
          HillItem('nav-leave', Icons.description_rounded, _t('Leave', 'रजा')),
          tab == 3 ? HillItem('nav-me', Icons.close_rounded, _t('Close', 'बंद')) : HillItem('nav-me', Icons.menu_rounded, 'Menu', dot: _menuWaits, dotKey: 'nav-me-dot'),
        ],
        onTap: (i) => i == 3 ? (tab == 3 ? _closeMenu() : _openMenu()) : _go(i),
      );

  /// (3.214.0) Something in the menu waits for him: a paper missing or to verify, a policy to accept.
  bool get _menuWaits {
    final miss = ((mine?['docs'] as Map?)?['missing'] as List? ?? const []).length, pend = (mine?['policies'] as Map?)?['pending'];
    final tv = docState == null ? 0 : docsToVerify(docState).length;
    return miss > 0 || (pend is num && pend > 0) || tv > 0;
  }

  /// (3.214.0) The menu (what was Me) opens over the page he was on, and closes back to it.
  int _before = 0;
  void _openMenu() {
    if (tab == 3) return;
    _before = tab;
    _go(3);
  }

  void _closeMenu() => _go(_before == 3 ? 0 : _before);

  /// (3.214.0) His papers are all well: none to verify, none missing.
  bool get _docsGood {
    final miss = ((mine?['docs'] as Map?)?['missing'] as List? ?? const []).length, toVerify = docState == null ? 0 : docsToVerify(docState).length;
    return miss == 0 && toVerify == 0;
  }

  /// (3.214.0) How Me's "My documents" card says where his papers stand – Home's own words.
  String get _docsLine {
    final miss = ((mine?['docs'] as Map?)?['missing'] as List? ?? const []).length, toVerify = docState == null ? -1 : docsToVerify(docState).length;
    if (toVerify >= 0) return toVerify > 0 ? _t('$toVerify to verify', '$toVerify verify करायचे') : _t('All verified', 'सर्व verified');
    if (mine == null) return '';
    return miss > 0 ? _t('$miss missing', '$miss बाकी') : _t('All there', 'सर्व आहेत');
  }
}
