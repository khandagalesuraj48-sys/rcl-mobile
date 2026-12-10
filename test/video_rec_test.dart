// (09-12-2026, his words: "आपल्या Lion ERP च्या प्रत्यक्ष Screens वरून Professional Hindi Training Video … Actual Software Screen
// Recording … प्रत्येक Button आणि Feature चे Step-by-step Demonstration") THE APP ITSELF, RECORDED FRAME BY FRAME: the real app of
// this branch (3.204.0) runs on the test server's made-up data (Rahul Patil – a demo name, made-up numbers) and every frame the app
// draws is written to build/rec/fNNNNN.png at 30 frames a second, with where each press was (build/rec/log.json). Not a check of the
// app – a recorder (branch screens-win/video-shots, never merged). The only stand-in: the camera's picture in the selfie (a wall and
// a pale oval – no person), because a test has no camera.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendFix, AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/screens/attach_box.dart' show pickAttFiles;
import 'package:rcl_mobile/screens/attendance.dart' show attendPdfLogo, attendPdfOut, attendSelfieForTest;
import 'package:rcl_mobile/screens/leave.dart' show leaveUploadForTest;
import 'package:rcl_mobile/screens/notes_screens.dart' show kNoteSetupDone;
import 'package:rcl_mobile/screens/punch_look.dart' show SelfieFit, SelfieView;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'punch_look_test.dart' show photo, room;
import 'screens_test.dart' show loadFonts, pics;

const _ms = 33; // one frame (30 a second)
const _dpr = 2.75; // a phone of 1080 × 2340 at 2.75 – 393 × 851 dp (as most of the phones at the sites)

class Rec {
  Rec(this.t);
  final WidgetTester t;
  int n = 0;
  final log = <Map<String, Object?>>[];
  final dir = Directory('build/rec')..createSync(recursive: true);
  String chapter = '';

  void save() => File('${dir.path}/log.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert({'frames': n, 'ms': _ms, 'dpr': _dpr, 'top': 82, 'bottom': 44, 'log': log}));

  Future<void> grab() async {
    final el = find.byType(MaterialApp).evaluate().first;
    final fut = captureImage(el);
    final i = n++;
    await t.runAsync(() async {
      final im = await fut;
      final bd = await im.toByteData(format: ui.ImageByteFormat.png);
      File('${dir.path}/f${i.toString().padLeft(5, '0')}.png').writeAsBytesSync(bd!.buffer.asUint8List());
      im.dispose();
    });
  }

  /// one frame of the app's own time, its network answers let in first
  Future<void> tick() async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 4)));
    await t.pump(const Duration(milliseconds: _ms));
  }

  /// [ms] of the app, a frame each 33 ms; [until] ends it early (then [after] ms more)
  Future<void> play(int ms, {bool Function()? until, int after = 450}) async {
    for (var e = 0; e < ms; e += _ms) {
      await tick();
      await grab();
      if (until != null && until()) {
        await play(after);
        return;
      }
    }
  }

  /// until [f] was seen and is gone again (a dialog that closes by itself), at most [ms]
  Future<void> seenThenGone(Finder f, {int ms = 8000}) async {
    var seen = false;
    for (var e = 0; e < ms; e += _ms) {
      await tick();
      await grab();
      final now = f.evaluate().isNotEmpty;
      if (now) seen = true;
      if (seen && !now) break;
    }
    await play(400);
  }

  /// the one-press punch: its screens marked as they come – the place, the camera, marking, done
  Future<void> punchFlow(String k, bool Function(String) has) async {
    final seen = <String>{};
    for (var e = 0; e < 14000; e += _ms) {
      await tick();
      await grab();
      for (final (key, id) in [('att-auto-radar', '$k-radar'), ('att-auto-face', '$k-marking'), ('att-ok', '$k-marked')]) {
        if (!seen.contains(id) && has(key)) {
          seen.add(id);
          mark(id);
        }
      }
      if (!seen.contains('$k-camera') && find.byType(SelfieView).evaluate().isNotEmpty) {
        seen.add('$k-camera');
        mark('$k-camera');
      }
      if (seen.contains('$k-marked')) break;
    }
    await play(900);
  }

  void mark(String id, [Map<String, Object?> more = const {}]) {
    log.add({'k': 'mark', 'id': id, 'f': n - 1, 'ch': chapter, ...more});
    save();
  }

  Map<String, Object?> box(Finder f) {
    final r = t.getRect(f.first);
    return {'x': r.center.dx * _dpr, 'y': r.center.dy * _dpr, 'l': r.left * _dpr, 't': r.top * _dpr, 'w': r.width * _dpr, 'h': r.height * _dpr};
  }

  /// a part of the screen pointed at (no press): a box around it
  Future<void> point(String id, Finder f, {int ms = 200}) async {
    await bring(f);
    await grab();
    log.add({'k': 'point', 'id': id, 'f': n - 1, 'ch': chapter, ...box(f)});
    save();
    await play(ms);
  }

  /// [f] brought to the middle of its page when it is near an edge or under the bar – the scroll itself is recorded
  Future<void> bring(Finder f, {double dy = 300}) async {
    if (f.evaluate().isEmpty) await toTop();
    for (var k = 0; k < 12 && f.evaluate().isEmpty; k++) {
      final sc = find.byType(Scrollable).hitTestable();
      if (sc.evaluate().isEmpty) break;
      final g = await t.startGesture(t.getCenter(sc.first));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(Offset(0, -dy / 8));
        await tick();
        await grab();
      }
      await g.up();
      await play(300);
    }
    final r = t.getRect(f.first), h = t.view.physicalSize.height / _dpr;
    final bar = find.byKey(const Key('hr-nav')).hitTestable();
    final low = bar.evaluate().isEmpty || find.descendant(of: find.byKey(const Key('hr-nav')), matching: f).evaluate().isNotEmpty ? h - 30 : t.getRect(bar.first).top - 12;
    if (r.top < 70 || r.bottom > low) {
      final scroll = Scrollable.maybeOf(f.evaluate().first);
      if (scroll != null) {
        Scrollable.ensureVisible(f.evaluate().first, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut, alignment: .42);
        await play(600);
      }
    }
  }

  /// the page's list back to its top (recorded)
  Future<void> toTop() async {
    var moved = false;
    for (final e in find.byType(Scrollable).hitTestable().evaluate()) {
      final st = (e as StatefulElement).state as ScrollableState;
      if (st.position.axis == Axis.vertical && st.position.pixels > 0) {
        st.position.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
        moved = true;
        break;
      }
    }
    if (moved) await play(650);
  }

  /// a press: the frame before it, where it is, the finger down a moment (the ripple), up – then the app as it answers
  Future<void> tap(String id, Finder f, {int ms = 1400, bool Function()? until, int after = 450}) async {
    await bring(f);
    await grab();
    log.add({'k': 'tap', 'id': id, 'f': n - 1, 'ch': chapter, ...box(f)});
    save();
    final g = await t.startGesture(t.getCenter(f.first));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: _ms));
      await grab();
    }
    await g.up();
    await play(ms, until: until, after: after);
  }

  /// typed letter by letter into [f] (pressed first)
  Future<void> type(String id, Finder f, String text, {int frames = 3, bool press = true, int ms = 600, bool Function()? until}) async {
    if (press) await tap('$id-box', f, ms: 300);
    log.add({'k': 'type', 'id': id, 'f': n, 'ch': chapter, ...box(f)});
    for (var i = 1; i <= text.length; i++) {
      await t.enterText(f, text.substring(0, i));
      for (var k = 0; k < frames; k++) {
        await tick();
        await grab();
      }
    }
    log.add({'k': 'typed', 'id': id, 'f': n - 1, 'ch': chapter});
    save();
    await play(ms, until: until);
  }

  /// a wheel turned by [items] – more is later (01 → 02), less is earlier – its own snap recorded
  Future<void> turn(String id, Finder wheel, int items, {double extent = 44}) async {
    await grab();
    log.add({'k': 'turn', 'id': id, 'f': n - 1, 'ch': chapter, ...box(wheel)});
    final g = await t.startGesture(t.getCenter(wheel.first));
    final steps = (items.abs() * 2).clamp(8, 40);
    for (var i = 0; i < steps; i++) {
      await g.moveBy(Offset(0, -items * extent / steps));
      await t.pump(const Duration(milliseconds: _ms));
      await grab();
    }
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: _ms)); // held still: no fling when let go
      await grab();
    }
    await g.up();
    await play(900);
    save();
  }
}

/// A phone's GPS takes a moment to read the place (here 1.4 s of the app's own time) – the punch's "Checking your place…" is seen
/// as on a phone; the answer itself is the test kit's.
class _SlowGps extends FakeAttendKit {
  @override
  Future<AttendFix> where({double want = 0}) async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    return super.where(want: want);
  }
}

/// The network takes a moment for a punch (its photo and the punch itself: 1.2 s of the app's own time) – "Marking IN…" is
/// seen as on a phone; every answer is the test server's.
http.Client _slowPunch(http.Client inner) => MockClient((req) async {
      final put = req.method == 'PUT', b = put ? '' : utf8.decode(req.bodyBytes, allowMalformed: true);
      if (put || b.contains('"punch"')) await Future<void>.delayed(const Duration(milliseconds: 600));
      final r = await inner.send(http.Request(req.method, req.url)
        ..headers.addAll(req.headers)
        ..bodyBytes = req.bodyBytes);
      return http.Response.fromStream(r);
    });

/// The selfie: the app's own selfie screen (SelfieView) – the camera's picture a stand-in (a wall and a pale oval, no person):
/// the camera starts, the face fills the oval, "Hold still…", the ring fills and the photo is taken by itself.
class _Cam extends StatefulWidget {
  const _Cam(this.stamp);
  final String stamp;
  @override
  State<_Cam> createState() => _CamState();
}

class _CamState extends State<_Cam> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  @override
  void initState() {
    super.initState();
    a.forward().whenComplete(() {
      if (mounted) Navigator.of(context).pop(photo());
    });
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (_, __) {
          final v = a.value;
          return SelfieView(
            preview: v < .22 ? const ColoredBox(color: Colors.black) : room(),
            fit: v < .22 ? SelfieFit.waiting : SelfieFit.ok,
            hold: v < .3 ? 0 : ((v - .3) / .62).clamp(0, 1),
            stamp: widget.stamp,
            onTake: () {},
          );
        },
      );
}

void main() {
  setUpAll(() async {
    await loadFonts();
    // the time wheels (CupertinoPicker) ask for the phone's own font – a test has none: Rubik stands in (a phone: Roboto)
    for (final fam in ['CupertinoSystemText', 'CupertinoSystemDisplay', '.SF Pro Text', '.SF Pro Display']) {
      final l = FontLoader(fam);
      for (final w in ['400Regular', '500Medium', '600SemiBold', '700Bold']) {
        l.addFont(rootBundle.load('assets/fonts/Rubik_$w.ttf'));
      }
      await l.load();
    }
  });

  testWidgets('the users\' video: sign in, the papers (3.205.0), IN / OUT, leave, regularize a day, the month', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = _dpr;
    // a phone's status bar and its gesture bar: the app keeps clear of them (edge-to-edge) – the video draws them
    t.view.padding = const FakeViewPadding(top: 82, bottom: 44);
    t.view.viewPadding = const FakeViewPadding(top: 82, bottom: 44);
    addTearDown(t.view.reset);
    final kit = _SlowGps()..clock = DateTime.utc(2026, 10, 14, 2, 54).millisecondsSinceEpoch; // 08:24 in India
    AttendKit.kit = kit;
    var kind = 'IN';
    attendSelfieForTest = (c) => Navigator.of(c).push<Uint8List>(hrRoute<Uint8List>(_Cam('$kind · 14-10-2026 · Site office')));
    final pdfWas = attendPdfOut, logoWas = attendPdfLogo, pickWas = pickAttFiles;
    // the leave's paper: a plain made-up card picture (no person, no number) – the phone's gallery is not in a test
    final card = img.Image(width: 900, height: 1200);
    img.fill(card, color: img.ColorRgb8(250, 244, 232));
    img.fillRect(card, x1: 60, y1: 60, x2: 840, y2: 1140, color: img.ColorRgb8(236, 214, 170));
    var paperName = 'Invitation card.jpg';
    pickAttFiles = (how, room) async => [(name: paperName, bytes: Uint8List.fromList(img.encodeJpg(card, quality: 85)))];
    leaveUploadForTest = (url, bytes, type) async {};
    attendPdfOut = (b, n) async {
      File('build/rec/month.pdf').writeAsBytesSync(b); // the month's PDF the app made – kept to look at
    };
    attendPdfLogo = (_) async => null;
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
      attendPdfOut = pdfWas;
      attendPdfLogo = logoWas;
      pickAttFiles = pickWas;
      leaveUploadForTest = null;
      Lang.i.set('');
    });
    final srv = FakeServer()
      ..smsOn = true
      ..otpOn = true
      ..waOn = true
      ..net = {'rollout': 'all'} // as live (the Portal's app_settings "net": rollout all) – no network chip for an employee
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrShift = {'name': 'General', 'start': '08:30', 'end': '17:30'}
      ..hrComing = {'papers': [], 'birthday': false, 'work_years': 0}
      ..hrPaper = true // a leave goes with its paper (as the HR server asks)
      ..hrPunchTime = '08:24'
      ..hrNowMs = DateTime.utc(2026, 10, 14, 2, 54).millisecondsSinceEpoch
      // (3.205.0) the HR office gave 7 days to upload the papers (rcl-hr lib/paperstime.js): the sheet at the opening – his PAN is there
      // already (verified) and he has no driving licence ("not available"); Aadhaar, Bank and Education still to upload
      ..hrGate = true
      ..hrGateTime = {'last': '2026-10-21', 'left': 7, 'over': false, 'own': false};
    srv.hrDocs.add({'id': 'doc-pan', 'kind': 'pan', 'title': '', 'number': '', 'expires_on': null, 'mime': 'image/jpeg', 'created_at': '2026-10-12T05:00:00.000Z', 'status': 'verified', 'verified_at': '2026-10-12T05:01:00.000Z'});
    srv.hrDocNa['licence'] = 'I have no driving licence';
    var now = DateTime(2026, 10, 14, 8, 24);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: _slowPunch(srv.client)))
      ..companyCode = 'RCL'
      ..clock = () => now;
    await s.api.keep.write('ai_consent_ok', '1');
    await s.api.keep.write(Session.kCompany, 'RCL');
    await s.api.keep.write(Session.kLang, 'en');
    await s.api.keep.write(kNoteSetupDone, '1'); // the one-time notification set-up of a new phone is not part of this video
    final r = Rec(t);
    Finder k(String key) => find.byKey(Key(key));
    bool has(String key) => k(key).evaluate().isNotEmpty;

    // ── 1. Opening the app, sign in with the mobile number and the code ─────────────────────────────────────────────────────────────
    r.chapter = 'login';
    await t.pumpWidget(RclApp(session: s));
    await pics(t); // the start screen's lion drawn before its first frame (a test reads a picture only when asked)
    await t.pump();
    await r.grab();
    r.mark('open');
    final started = s.start();
    var done = false;
    started.whenComplete(() => done = true);
    for (var i = 0; i < 120 && !(done && has('login-wa-mobile')); i++) {
      await r.tick();
      await r.grab();
    }
    await r.play(900);
    r.mark('signin');
    await r.point('number-box', k('login-wa-mobile'), ms: 300);
    await r.type('number', k('login-wa-mobile'), '9876543210', frames: 3);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(300);
    await r.tap('send-otp', k('login-go'), ms: 2500, until: () => has('login-wa-code'));
    r.mark('code');
    await r.point('code-box', k('login-wa-code'), ms: 300);
    await r.type('code', k('login-wa-code'), '482913', frames: 5, press: false, ms: 6000, until: () => has('pt-sheet'));

    // ── 2. (3.205.0) THE PAPERS: mandatory, within 7 days – only what is still to upload; Upload now step by step; Later closes it ──────
    r.chapter = 'papers';
    await r.play(1500, until: () => has('pt-sheet'), after: 900);
    r.mark('papers-sheet');
    await r.point('papers-days', k('pt-count'), ms: 400);
    await r.point('papers-list', k('pt-todo-aadhaar'), ms: 400);
    srv.hrV198 = true; // My documents of the server of 06-12-2026: Verify = upload, Lion reads it first
    await r.tap('papers-upload', k('pt-upload'), ms: 3000, until: () => has('docs-page'));
    r.mark('my-docs');
    await r.point('docs-sum', k('docs-sum'), ms: 400);
    paperName = 'Aadhaar card.jpg';
    await r.tap('verify-aadhaar', k('doc-verify-aadhaar'), ms: 1500, until: () => has('doc-gallery'));
    r.mark('verify-sheet');
    await r.tap('verify-gallery', k('doc-gallery'), ms: 4000, until: () => has('lion-ok'), after: 1200);
    r.mark('lion-ok');
    await r.tap('lion-done', k('lion-done'), ms: 2000);
    r.mark('docs-after');
    await r.play(600);
    await r.tap('docs-back', find.byTooltip('Back').last, ms: 2500, until: () => has('pt-todo-bank_passbook') && !has('pt-todo-aadhaar'), after: 900);
    r.mark('papers-again');
    await r.point('papers-left', k('pt-todo-bank_passbook'), ms: 400);
    await r.tap('papers-later', k('pt-later'), ms: 1500, until: () => !has('pt-sheet'), after: 600);
    r.mark('papers-closed');
    srv.hrV198 = false;
    paperName = 'Invitation card.jpg';

    // ── 3. PUNCH IN and PUNCH OUT on Home ──────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'punch';
    if (has('gps-on')) await r.tap('gps-on', k('gps-on'), ms: 1500);
    await r.play(600);
    r.mark('home');
    if (has('hh-id')) await r.point('home-id', k('hh-id'), ms: 300);
    await r.play(300);
    r.mark('home-top');
    if (has('hh-place')) await r.point('place', k('hh-place'), ms: 300);
    await r.tap('punch-in', k('hh-slide'), ms: 0);
    await r.punchFlow('in', has);
    await r.tap('in-ok', k('att-ok'), ms: 2500);
    if (has('hh-slide')) await r.bring(k('hh-slide'));
    await r.play(600);
    r.mark('home-duty');
    if (has('hh-in')) await r.point('check-in', k('hh-in'), ms: 300);
    // the evening: OUT
    now = DateTime(2026, 10, 14, 18, 30);
    srv.hrPunchTime = '18:30';
    srv.hrNowMs = DateTime.utc(2026, 10, 14, 13, 0).millisecondsSinceEpoch; // 18:30 in India
    kit.clock = srv.hrNowMs;
    kind = 'OUT';
    await r.play(1100); // the dial's clock moves on to the evening
    r.mark('home-evening');
    await r.tap('punch-out', k('hh-slide'), ms: 1600, until: () => has('so-yes'));
    r.mark('out-ask');
    await r.tap('out-yes', k('so-yes'), ms: 0);
    await r.punchFlow('out', has);
    await r.tap('out-ok', k('att-ok'), ms: 2500);
    if (has('hh-slide')) await r.bring(k('hh-slide'));
    await r.play(600);
    r.mark('home-done');
    if (has('hh-out')) await r.point('check-out', k('hh-out'), ms: 300);

    // ── 3. Leave ──────────────────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'leave';
    await r.tap('nav-leave', k('nav-leave'), ms: 2500, until: () => has('leave-new'));
    r.mark('leave-page');
    await r.tap('leave-apply', k('leave-new'), ms: 2500, until: () => has('leave-send'));
    r.mark('leave-form');
    await r.tap('leave-from', k('leave-from'), ms: 1500, until: () => find.text('16').evaluate().isNotEmpty);
    r.mark('from-picker');
    await r.tap('from-16', find.text('16').last, ms: 700);
    await r.tap('from-ok', find.text('OK').last, ms: 1500, until: () => find.byType(Dialog).evaluate().isEmpty);
    await r.tap('leave-to', k('leave-to'), ms: 1500, until: () => find.text('17').evaluate().isNotEmpty);
    await r.tap('to-17', find.text('17').last, ms: 700);
    await r.tap('to-ok', find.text('OK').last, ms: 1500, until: () => find.byType(Dialog).evaluate().isEmpty);
    r.mark('dates-set');
    await r.point('full-day', find.text('Full day').first, ms: 300);
    await r.type('leave-why', k('leave-why'), 'Family function', frames: 2);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(500);
    // the paper – needed with every leave: "+ Attach a paper" → Choose a photo → it stands in the form
    await r.tap('paper-add', k('lp-add'), ms: 1200, until: () => has('lp-gallery'));
    r.mark('paper-sheet');
    await r.tap('paper-gallery', k('lp-gallery'), ms: 1500, until: () => has('lp-0'));
    r.mark('paper-added');
    await r.play(400);
    await r.tap('leave-send', k('leave-send'), ms: 4000, until: () => find.text('Leave request sent').evaluate().isNotEmpty, after: 300);
    r.mark('leave-sent');
    await r.seenThenGone(find.text('Leave request sent'));
    r.mark('leave-list');
    await r.tap('leave-open', k('lv-open-1'), ms: 2500);
    r.mark('leave-detail');
    await r.play(600);
    await r.tap('leave-back', find.byTooltip('Back').last, ms: 1200);

    // ── 4. Regularize a day ───────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'reg';
    await r.tap('nav-att', k('nav-att'), ms: 2500, until: () => has('att-d-2026-10-12'));
    r.mark('att-page');
    await r.tap('day-12', k('att-d-2026-10-12'), ms: 900);
    await r.bring(k('att-ask'));
    r.mark('day-absent');
    await r.tap('reg-open', k('att-ask'), ms: 2500, until: () => has('reg-send'));
    r.mark('reg-form');
    await r.tap('reg-in', k('reg-in'), ms: 1200, until: () => has('tm-done'));
    r.mark('time-sheet');
    await r.turn('in-hour', k('tm-h'), -1);
    await r.turn('in-minutes', k('tm-m'), 15);
    await r.tap('in-done', k('tm-done'), ms: 1200);
    await r.tap('reg-out', k('reg-out'), ms: 1200, until: () => has('tm-done'));
    await r.turn('out-minutes', k('tm-m'), 30);
    await r.tap('out-done', k('tm-done'), ms: 1200);
    r.mark('times-set');
    await r.type('reg-why', k('reg-why'), 'Phone battery was dead', frames: 2);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(500);
    // (video branch) the paper of a regularization – needed, as for a leave
    paperName = 'Proof of the day.jpg';
    await r.tap('rpaper-add', k('lp-add'), ms: 1200, until: () => has('lp-gallery'));
    r.mark('rpaper-sheet');
    await r.tap('rpaper-gallery', k('lp-gallery'), ms: 1500, until: () => has('lp-0'));
    r.mark('rpaper-added');
    await r.play(400);
    await r.tap('reg-send', k('reg-send'), ms: 4000, until: () => find.text('Request sent').evaluate().isNotEmpty, after: 300);
    r.mark('reg-sent');
    await r.seenThenGone(find.text('Request sent'));
    await r.bring(k('att-m-reqs'));
    await r.tap('reg-list', k('att-m-reqs'), ms: 2500);
    r.mark('reg-reqs');
    await r.play(600);
    await r.tap('reg-back', find.byTooltip('Back').last, ms: 1500);

    // ── 5. His month ──────────────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'month';
    await r.toTop();
    r.mark('month-top');
    if (has('att-hero')) await r.point('month-sum', k('att-hero'), ms: 300);
    await r.tap('day-13', k('att-d-2026-10-13'), ms: 900);
    await r.bring(k('att-day'));
    r.mark('day-13-card');
    await r.tap('day-14', k('att-d-2026-10-14'), ms: 900);
    await r.bring(k('att-day'));
    r.mark('day-14-card');
    await r.toTop();
    await r.tap('list', k('att-v-list'), ms: 1500);
    r.mark('day-list');
    await r.toTop();
    await r.tap('cal', k('att-v-cal'), ms: 1500);
    await r.bring(k('att-m-pdf'));
    await r.tap('pdf', k('att-m-pdf'), ms: 2500);
    r.mark('pdf');
    await r.tap('nav-home', k('nav-home'), ms: 2000);
    r.mark('end');
    r.save();
  }, tags: ['golden'], timeout: const Timeout(Duration(minutes: 40)));
}
