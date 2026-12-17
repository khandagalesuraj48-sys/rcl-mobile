// (15-12-2026, his words: "ok ata purn hr modual app cha vedio de in detail youtube war takaycha aahe sagla detail madhe de") THE WHOLE
// HR MODULE OF THE APP, RECORDED FRAME BY FRAME for the YouTube training video: the real app of this branch (3.218.0) runs on the test
// server's made-up data (Rahul Patil and his team – demo names, made-up numbers) and every frame it draws is written to
// build/rec/<part>/fNNNNN.png at 30 frames a second, with where each press was (log.json). Not a check of the app – a recorder (branch
// screens-win/hr-video2, never merged). Four parts, each its own app: A his day (sign in, papers, Home, IN / OUT, the month, regularize –
// the month's limit of 3, leave), B his own pages (My Requests – his answer to a question, salary slip, My details, policies, the menu), C as a
// manager and the HR office (My team and a person's history, Approvals – Send back with a question, then Approve, Smart Onboarding), D a
// punch from outside his work place (the reason, a proof photo, waiting for approval). (His words of 15-12-2026: "OUTSIDE LOCATION ASEL TR
// SIGN IN KRTA YET HE MENTION NAHI … REGULARIZE 3 AAHET HE SANGITLE NAHI … RETURN PN PATHAU SAHKTE … 17:30 AS TIME DISTE TITHE 18:30 KR".) Stand-ins: the camera's picture in the selfie (a wall and a pale oval – no person);
// the phone's own symbol font (● ○ → ✓ …, which the app's fonts do not have) – build/vfonts/NotoDevaSym_*.ttf, made from DejaVu Sans.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendFix, AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/photo.dart' as ph show cameraShot, Spot, TakenPhoto;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attach_box.dart' show pickAttFiles;
import 'package:rcl_mobile/screens/attendance.dart' show attendPdfLogo, attendPdfOut, attendSelfieForTest;
import 'package:rcl_mobile/screens/leave.dart' show leaveUploadForTest;
import 'package:rcl_mobile/screens/notes_screens.dart' show kNoteSetupDone;
import 'package:rcl_mobile/screens/punch_look.dart' show SelfieFit, SelfieView;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'punch_look_test.dart' show photo, room;
import 'screens_test.dart' show pics;

const _ms = 33; // one frame (30 a second)
const _dpr = 2.75; // a phone of 1080 × 2340 at 2.75 – 393 × 851 dp (as most of the phones at the sites)

/// the app's fonts, with the phone's own symbols (● ○ → ✓ ☰ ✕ …) in the Devanagari fallback – as a phone's system font gives them
Future<void> loadFontsWithSymbols() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest) {
    final loader = FontLoader(f['family'] as String);
    for (final a in f['fonts'] as List) {
      final asset = a['asset'] as String, m = RegExp(r'NotoSansDevanagari_(\w+)\.ttf$').firstMatch(asset);
      final sym = m == null ? null : File('build/vfonts/NotoDevaSym_${m[1]}.ttf');
      loader.addFont(sym != null && sym.existsSync() ? Future.value(ByteData.view(sym.readAsBytesSync().buffer)) : rootBundle.load(asset));
    }
    await loader.load();
  }
  // the time wheels (CupertinoPicker) ask for the phone's own font – a test has none: Rubik stands in (a phone: Roboto)
  for (final fam in ['CupertinoSystemText', 'CupertinoSystemDisplay', '.SF Pro Text', '.SF Pro Display']) {
    final l = FontLoader(fam);
    for (final w in ['400Regular', '500Medium', '600SemiBold', '700Bold']) {
      l.addFont(rootBundle.load('assets/fonts/Rubik_$w.ttf'));
    }
    await l.load();
  }
}

class Rec {
  Rec(this.t, String part) : dir = Directory('build/rec/$part')..createSync(recursive: true);
  final WidgetTester t;
  final Directory dir;
  int n = 0;
  final log = <Map<String, Object?>>[];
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

  /// until [f] was seen and is gone again (a sign that closes by itself), at most [ms]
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
      if (seen.contains('$k-marked')) {
        await tick();
        await grab();
        mark('$k-marked-ok'); // the frame the result is drawn (the frame before it is the app switching kinds for 1/30 s)
        break;
      }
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
    for (var k = 0; k < 14 && f.evaluate().isEmpty; k++) {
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
  Future<void> tap(String id, Finder f, {int ms = 1400, bool Function()? until, int after = 450, bool bringIt = true}) async {
    if (bringIt) await bring(f);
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

  /// a list moved by the finger by [dy] (up = negative) – recorded as a person scrolls
  Future<void> swipe(double dy, {int steps = 14, Finder? on}) async {
    final sc = on ?? find.byType(Scrollable).hitTestable().first;
    final g = await t.startGesture(t.getCenter(sc));
    for (var i = 0; i < steps; i++) {
      await g.moveBy(Offset(0, dy / steps));
      await tick();
      await grab();
    }
    for (var i = 0; i < 3; i++) {
      await tick();
      await grab();
    }
    await g.up();
    await play(500);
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

/// The network takes a moment for a punch (its photo and the punch itself) – "Marking IN…" is seen as on a phone; the requests the
/// test server does not know (My details, Smart Onboarding, the Portal's welcome) answered by [extra]; every other answer is the
/// test server's.
http.Client _phoneNet(http.Client inner, {Map<String, dynamic>? Function(String path, Map<String, dynamic> body)? extra}) => MockClient((req) async {
      final put = req.method == 'PUT', b = put ? '' : utf8.decode(req.bodyBytes, allowMalformed: true);
      if (put || b.contains('"punch"')) await Future<void>.delayed(const Duration(milliseconds: 600));
      if (extra != null && req.method == 'POST' && b.startsWith('{')) {
        final body = (jsonDecode(b) as Map).cast<String, dynamic>();
        final x = extra(req.url.path, body);
        if (x != null) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          return http.Response(jsonEncode(x), 200, headers: {'content-type': 'application/json; charset=utf-8'});
        }
      }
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

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = _dpr;
  // a phone's status bar and its gesture bar: the app keeps clear of them (edge-to-edge) – the video draws them
  t.view.padding = const FakeViewPadding(top: 82, bottom: 44);
  t.view.viewPadding = const FakeViewPadding(top: 82, bottom: 44);
  addTearDown(t.view.reset);
}

// ── made-up data ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────
/// his own requests (part B): a leave waiting at step 2 of 3 (with a paper), a leave rejected, a day regularized
void _myRequests(FakeServer srv) {
  srv.hrLeaves.addAll([
    {'id': 31, 'mine': true, 'code': 'E00012', 'name': 'Rahul Patil', 'from': '2026-10-20', 'to': '2026-10-21', 'part': 'full', 'days': 2, 'reason': 'Sister\'s wedding', 'status': 'pending', 'level': 2, 'steps': [], 'note': '', 'files': 1, 'asked_at': '2026-10-12T04:54:00.000Z',
      'history': [{'kind': 'asked', 'by': 'Rahul Patil', 'at': '2026-10-12T04:54:00.000Z', 'from': '2026-10-20', 'to': '2026-10-21', 'days': 2, 'note': 'Sister\'s wedding'}, {'kind': 'verified', 'by': 'Amit Patil', 'at': '2026-10-12T12:35:00.000Z', 'note': 'Hand over the site file first.'}],
      'flow': {'step': 1, 'of': 3, 'status': 'pending', 'waits': 'Verification – Kavita More', 'chain': [{'name': 'Amit Patil', 'what': 'Approval', 'done': true, 'here': false}, {'name': 'Kavita More', 'what': 'Verification', 'done': false, 'here': true}, {'name': 'Vikram Shinde', 'what': 'Head Office', 'done': false, 'here': false}]},
      // (3.218.0) Kavita More sent it back with a question – it still waits with her; he answers in My Requests
      'talk': [{'who': 'asked', 'name': 'Kavita More', 'note': 'Who will look after the site file on 20 and 21 Oct?', 'at': '2026-10-13T11:20:00.000Z'}],
      'ask': {'name': 'Kavita More', 'note': 'Who will look after the site file on 20 and 21 Oct?', 'at': '2026-10-13T11:20:00.000Z'}},
    {'id': 27, 'mine': true, 'code': 'E00012', 'name': 'Rahul Patil', 'from': '2026-10-02', 'to': '2026-10-02', 'part': 'full', 'days': 1, 'reason': 'Personal work', 'status': 'refused', 'level': 2, 'steps': [], 'note': 'Audit week', 'asked_at': '2026-09-28T05:00:00.000Z',
      'history': [{'kind': 'asked', 'by': 'Rahul Patil', 'at': '2026-09-28T05:00:00.000Z', 'from': '2026-10-02', 'to': '2026-10-02', 'days': 1}, {'kind': 'refused', 'by': 'Amit Patil', 'at': '2026-09-29T06:00:00.000Z', 'note': 'Audit week'}]},
  ]);
  srv.hrLeaveFiles[31] = [{'id': 5, 'name': 'Invitation.jpg', 'mime': 'image/jpeg', 'size': 1200, 'added_by': 'rahul', 'added_at': '2026-10-12T04:54:00.000Z', 'canRemove': true}];
  srv.hrRegs.add({'id': 8, 'mine': true, 'code': 'E00012', 'name': 'Rahul Patil', 'day': '2026-10-09', 'in_time': '', 'out_time': '18:30', 'out_next_day': false, 'reason': 'Phone battery was dead', 'status': 'approved', 'level': 2, 'asked_at': '2026-10-10T03:40:00.000Z',
    'steps': [{'level': 1, 'by': 'amit', 'name': 'Amit Patil', 'decision': 'approved', 'note': '', 'at': '2026-10-10T06:10:00.000Z'}, {'level': 2, 'by': 'hr', 'name': 'Kavita More', 'decision': 'approved', 'note': 'Checked with the log book.', 'at': '2026-10-10T10:45:00.000Z'}]});
}

const _slips = [
  {'month': '2026-09', 'net': 38150, 'pay_type': 'monthly', 'rate': 42000, 'month_days': 30, 'pay_days': 29, 'extra_days': 0, 'gross': 40600, 'total_deductions': 2450,
    'earnings': [{'label': 'Earned pay', 'amount': 40600}],
    'deductions': [{'label': 'PF', 'amount': 1800}, {'label': 'Profession Tax', 'amount': 200}, {'label': 'Advance', 'amount': 450}],
    'components': [{'label': 'Basic', 'amount': 20300}, {'label': 'HRA', 'amount': 8120}, {'label': 'Special allowance', 'amount': 12180}], 'employer': [{'label': 'PF (EPF)', 'amount': 550}, {'label': 'Pension (EPS)', 'amount': 1250}], 'ctc': 42400},
  {'month': '2026-08', 'net': 39550, 'pay_type': 'monthly', 'rate': 42000, 'month_days': 31, 'pay_days': 31, 'extra_days': 0, 'gross': 42000, 'total_deductions': 2450,
    'earnings': [{'label': 'Earned pay', 'amount': 42000}], 'deductions': [{'label': 'PF', 'amount': 1800}, {'label': 'Profession Tax', 'amount': 200}, {'label': 'Advance', 'amount': 450}]},
];

const _policies = [
  {'policy': 1, 'title': 'Code of conduct', 'category': 'Conduct', 'mandatory': true, 'version': 2, 'version_id': 7, 'effective_from': '2026-10-01',
    'body': 'Be on time.\nWear the helmet and the safety shoes on the site.\nNo phone near a running machine.\nTell your reporting manager before you leave the site.', 'has_file': false, 'accepted_at': null, 'via': ''},
  {'policy': 2, 'title': 'Use of the company phone', 'category': 'IT', 'mandatory': false, 'version': 1, 'version_id': 8, 'effective_from': '2026-09-01', 'body': 'For work only.', 'has_file': false, 'accepted_at': '2026-10-02T05:00:00.000Z', 'via': 'app'},
];

Map<String, dynamic> _f(String key, String label, String type, {String value = '', String shown = '', bool needed = false, bool dk = false, bool na = true, String? list, bool bank = false}) =>
    {'key': key, 'label': label, 'type': type, 'value': value, 'shown': shown, 'needed': needed, 'dk': dk, 'na': na, 'list': list, 'bank': bank};

/// My details (rcl-hr myProfile) – his parts and the office's
Map<String, dynamic> _profile({bool saved = false}) => {
      'ok': true,
      'groups': [
        {
          'key': 'profile',
          'name': 'My profile',
          'fields': [
            _f('prefix', 'Prefix', 'list', list: 'prefix', na: false, value: saved ? 'p1' : '', shown: saved ? 'Mr.' : '', needed: !saved),
            _f('father_name', 'Father\'s / husband\'s name', 'text', value: saved ? 'Suresh Patil' : '', shown: saved ? 'Suresh Patil' : '', needed: !saved),
            _f('blood', 'Blood group', 'list', list: 'blood', na: false, dk: saved, value: '', shown: ''),
            _f('name_aadhaar', 'Name as on Aadhaar', 'text', value: saved ? 'Rahul Suresh Patil' : '', shown: saved ? 'Rahul Suresh Patil' : '', needed: !saved),
            _f('emergency_mobile', 'Emergency contact – mobile', 'mobile', value: '9000000045', shown: '9000000045'),
          ],
        },
        {
          'key': 'secret',
          'name': 'PF, ESIC & bank',
          'fields': [
            _f('uan', 'UAN number', 'digits', needed: true),
            _f('bank_name', 'Bank', 'text', na: false, bank: true, value: 'Demo Bank', shown: 'Demo Bank'),
            _f('bank_account', 'Bank account number', 'digits', na: false, bank: true, value: 'XXXX9012', shown: 'XXXX9012'),
          ],
        },
      ],
      'hr': [
        {'label': 'Employee type', 'value': 'Permanent', 'group': 'Job'},
        {'label': 'Current project', 'value': '', 'pending': true, 'group': 'Job'},
        {'label': 'PF number', 'value': '', 'pending': true, 'group': 'Statutory & bank'},
      ],
      'rows': {
        'family': saved ? [{'id': 'r1', 'data': {'name': 'Priya Patil', 'relation': 'w', 'nominee': true}, 'mine': true}] : [],
        'education': [{'id': 'r2', 'data': {'qualification': 'q1', 'year': 2019}, 'mine': false}],
        'experience': [],
        'skill': [],
      },
      'rowDefs': [
        {'key': 'family', 'name': 'Family', 'one': 'family member', 'fields': [{'key': 'name', 'label': 'Name', 'type': 'text', 'need': true}, {'key': 'relation', 'label': 'Relation', 'type': 'list', 'list': 'relation'}, {'key': 'nominee', 'label': 'Nominee', 'type': 'yesno'}]},
        {'key': 'education', 'name': 'Education', 'one': 'qualification', 'fields': [{'key': 'qualification', 'label': 'Qualification', 'type': 'list', 'list': 'qualification', 'need': true}, {'key': 'year', 'label': 'Year of passing', 'type': 'int'}]},
      ],
      'lists': {
        'prefix': [{'id': 'p1', 'name': 'Mr.'}, {'id': 'p2', 'name': 'Mrs.'}, {'id': 'p3', 'name': 'Ms.'}],
        'blood': [{'id': 'b1', 'name': 'A+'}, {'id': 'b2', 'name': 'B+'}, {'id': 'b3', 'name': 'O+'}],
        'relation': [{'id': 'w', 'name': 'Wife'}],
        'qualification': [{'id': 'q1', 'name': 'B.E. Civil'}],
      },
      'complete': {'pct': saved ? 82 : 64, 'mine': saved ? ['UAN number'] : ['Prefix', 'Father\'s / husband\'s name', 'Name as on Aadhaar', 'UAN number'], 'hr': ['Current project', 'PF number']},
    };

// part C: today 14 Oct 2026 – his team and their days
const _today = '2026-10-14';

(DateTime, DateTime, String) _span(Map<String, dynamic> b) {
  final to = DateTime.utc(2026, 10, 14), p = '${b['period'] ?? '3'}';
  if (p == 'this') return (DateTime.utc(2026, 10, 1), to, p);
  if (p == 'last') return (DateTime.utc(2026, 9, 1), DateTime.utc(2026, 9, 30), p);
  if (p == 'custom') return (DateTime.parse('${b['from']}T00:00:00Z'), DateTime.parse('${b['to']}T00:00:00Z'), p);
  final n = int.tryParse(p) ?? 3;
  return (DateTime.utc(2026, 10 - n, 15), to, p);
}

Map<String, dynamic> _person(Map<String, dynamic> b, {required Set<String> lv, required Set<String> ab, required Set<String> half, required Map<String, int> late}) {
  final (from, to, p) = _span(b);
  String k(DateTime d) => d.toIso8601String().substring(0, 10);
  const hol = {'2026-08-15', '2026-09-07', '2026-10-02'};
  final cal = <String, Map<String, dynamic>>{}, tot = <String, num>{'present': 0, 'absent': 0, 'half': 0, 'late': 0, 'leave': 0, 'leave_unpaid': 0};
  for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
    final day = k(d), code = d.weekday == DateTime.sunday ? 'WO' : hol.contains(day) ? 'H' : lv.contains(day) ? 'L' : ab.contains(day) ? 'A' : half.contains(day) ? 'HD' : 'P';
    final lm = code == 'P' ? (late[day] ?? 0) : 0, mo = day.substring(0, 7);
    final m = cal.putIfAbsent(mo, () => {'month': mo, 'days': <Map<String, dynamic>>[], 'totals': <String, num>{'present': 0, 'absent': 0, 'leave': 0, 'late': 0}});
    (m['days'] as List).add({'day': day, 'code': code, 'late_min': lm});
    final mt = m['totals'] as Map<String, num>;
    void add(String key, num v) {
      tot[key] = tot[key]! + v;
      if (mt.containsKey(key)) mt[key] = mt[key]! + v;
    }

    if (code == 'P') add('present', 1);
    if (code == 'HD') {
      add('half', 1);
      add('present', .5);
    }
    if (code == 'A') add('absent', 1);
    if (code == 'L') add('leave', 1);
    if (lm > 0) add('late', 1);
  }
  return {'ok': true, 'period': p, 'from': k(from), 'to': k(to), 'today': _today, 'reg_limit': 3, 'totals': tot, 'cal': cal.values.toList()};
}

Map<String, dynamic> _amit(Map<String, dynamic> b) {
  final h = _person(b,
      lv: {'2026-08-24', '2026-08-25', '2026-09-28'},
      ab: {'2026-08-11', '2026-09-16', '2026-10-08'},
      half: {'2026-09-21'},
      late: {'2026-07-22': 18, '2026-08-05': 25, '2026-08-13': 15, '2026-08-28': 32, '2026-09-03': 20, '2026-09-17': 16, '2026-09-24': 41, '2026-10-05': 22, '2026-10-09': 17, '2026-10-14': 22});
  final f = '${h['from']}', t = '${h['to']}';
  bool inWin(String d) => d.compareTo(f) >= 0 && d.compareTo(t) <= 0;
  return h
    ..['emp'] = {'id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'designation': 'Site Engineer', 'site': 'S1', 'site_name': 'Demo Site'}
    ..['leave'] = [
      {'id': 41, 'from': '2026-09-28', 'to': '2026-09-28', 'days': 1, 'part': 'full', 'reason': 'Fever – doctor visit', 'status': 'approved'},
      {'id': 40, 'from': '2026-09-12', 'to': '2026-09-12', 'days': 1, 'part': 'full', 'reason': 'Personal work', 'status': 'refused'},
      {'id': 39, 'from': '2026-08-24', 'to': '2026-08-25', 'days': 2, 'part': 'full', 'reason': 'Family function in the village', 'status': 'approved'},
    ].where((x) => inWin('${x['to']}')).toList()
    ..['regs'] = [
      {'id': 63, 'day': '2026-10-06', 'in_time': '08:58', 'out_time': '', 'reason': 'Network issue at site', 'status': 'refused'},
      {'id': 62, 'day': '2026-09-18', 'in_time': '', 'out_time': '18:15', 'reason': 'Phone battery died', 'status': 'approved'},
      {'id': 61, 'day': '2026-08-27', 'in_time': '09:00', 'out_time': '', 'reason': 'Forgot IN – meeting at the batching plant', 'status': 'approved'},
    ].where((x) => inWin('${x['day']}')).toList()
    ..['balance'] = {'paid': 6.5, 'comp_off': 1};
}

Map<String, dynamic> _ravi(Map<String, dynamic> b) {
  final h = _person(b, lv: {'2026-09-02'}, ab: {'2026-08-21', '2026-10-01'}, half: {}, late: {'2026-08-07': 12, '2026-08-29': 19, '2026-09-11': 24, '2026-09-19': 15, '2026-10-03': 30, '2026-10-12': 14});
  final f = '${h['from']}', t = '${h['to']}';
  bool inWin(String d) => d.compareTo(f) >= 0 && d.compareTo(t) <= 0;
  return h
    ..['emp'] = {'id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'designation': 'Surveyor', 'site': 'S1', 'site_name': 'Demo Site'}
    ..['leave'] = [
      {'id': 44, 'from': '2026-09-02', 'to': '2026-09-02', 'days': 1, 'part': 'full', 'reason': 'Bank work', 'status': 'approved'},
    ].where((x) => inWin('${x['to']}')).toList()
    ..['regs'] = [
      {'id': 11, 'day': '2026-10-10', 'in_time': '', 'out_time': '18:30', 'reason': 'Forgot OUT – phone was switched off', 'status': 'pending'},
      {'id': 71, 'day': '2026-10-03', 'in_time': '09:05', 'out_time': '', 'reason': 'Gate register – came with the survey team', 'status': 'approved'},
      {'id': 70, 'day': '2026-09-07', 'in_time': '', 'out_time': '18:40', 'reason': 'Forgot OUT', 'status': 'approved'},
    ].where((x) => inWin('${x['day']}')).toList()
    ..['balance'] = {'paid': 4, 'comp_off': 0};
}

Map<String, dynamic> _h3(Map<String, dynamic> h) {
  final t = h['totals'] as Map, regs = h['regs'] as List;
  return {'present': t['present'], 'absent': t['absent'], 'late': t['late'], 'leave': t['leave'], 'regs': regs.length, 'regs_no': regs.where((x) => '${(x as Map)['status']}' == 'refused').length};
}

final _team = [
  {'id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'designation': 'Site Engineer', 'now': 'late', 'in': '09:22', 'out': '', 'late_min': 22, 'place': 'Km 42 camp office', 'month': {'present': 9, 'absent': 1, 'leave': 0, 'late': 3}, 'papers_missing': 0},
  {'id': 38, 'code': 'E00038', 'name': 'Mahesh Gaikwad', 'designation': 'Foreman', 'now': 'in', 'in': '08:41', 'out': '', 'late_min': 0, 'place': 'Batching plant', 'month': {'present': 11, 'absent': 0, 'leave': 1, 'late': 0}, 'papers_missing': 0},
  {'id': 36, 'code': 'E00036', 'name': 'Pooja Jadhav', 'designation': 'Store Keeper', 'now': 'leave', 'in': '', 'out': '', 'late_min': 0, 'why': 'Leave · 13 – 15 Oct', 'month': {'present': 9, 'absent': 0, 'leave': 3, 'late': 1}, 'papers_missing': 0},
  {'id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'designation': 'Surveyor', 'now': 'not', 'in': '', 'out': '', 'late_min': 0, 'month': {'present': 10, 'absent': 1, 'leave': 0, 'late': 2}, 'papers_missing': 1},
  {'id': 35, 'code': 'E00035', 'name': 'Sneha Kulkarni', 'designation': 'Lab Technician', 'now': 'in', 'in': '08:52', 'out': '', 'late_min': 0, 'place': 'QC lab – Km 40', 'month': {'present': 12, 'absent': 0, 'leave': 0, 'late': 0}, 'papers_missing': 0},
  {'id': 41, 'code': 'E00041', 'name': 'Vijay Bhosale', 'designation': 'Operator', 'now': 'late', 'in': '09:48', 'out': '', 'late_min': 48, 'place': 'Outside every work place – 2.1 km from Km 42 camp office', 'outside': true, 'month': {'present': 10, 'absent': 2, 'leave': 0, 'late': 5}, 'papers_missing': 0},
];

/// yesterday (13 Oct): everybody's day done – IN and OUT
final _teamYesterday = [
  {'id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'designation': 'Site Engineer', 'now': 'present', 'in': '08:55', 'out': '18:20', 'late_min': 0, 'place': 'Km 42 camp office', 'month': {'present': 9, 'absent': 1, 'leave': 0, 'late': 2}, 'papers_missing': 0},
  {'id': 38, 'code': 'E00038', 'name': 'Mahesh Gaikwad', 'designation': 'Foreman', 'now': 'present', 'in': '08:40', 'out': '18:05', 'late_min': 0, 'place': 'Batching plant', 'month': {'present': 10, 'absent': 0, 'leave': 1, 'late': 0}, 'papers_missing': 0},
  {'id': 36, 'code': 'E00036', 'name': 'Pooja Jadhav', 'designation': 'Store Keeper', 'now': 'leave', 'in': '', 'out': '', 'late_min': 0, 'why': 'Leave · 13 – 15 Oct', 'month': {'present': 9, 'absent': 0, 'leave': 2, 'late': 1}, 'papers_missing': 0},
  {'id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'designation': 'Surveyor', 'now': 'late', 'in': '09:14', 'out': '18:30', 'late_min': 14, 'place': 'Km 42 camp office', 'month': {'present': 10, 'absent': 1, 'leave': 0, 'late': 2}, 'papers_missing': 1},
  {'id': 35, 'code': 'E00035', 'name': 'Sneha Kulkarni', 'designation': 'Lab Technician', 'now': 'present', 'in': '08:50', 'out': '17:45', 'late_min': 0, 'place': 'QC lab – Km 40', 'month': {'present': 11, 'absent': 0, 'leave': 0, 'late': 0}, 'papers_missing': 0},
  {'id': 41, 'code': 'E00041', 'name': 'Vijay Bhosale', 'designation': 'Operator', 'now': 'absent', 'in': '', 'out': '', 'late_min': 0, 'month': {'present': 10, 'absent': 2, 'leave': 0, 'late': 4}, 'papers_missing': 0},
];

/// Smart Onboarding (rcl-hr onb*) and the Portal's welcome – for part C
Map<String, dynamic>? _smart(String path, Map<String, dynamic> b, List<Map<String, dynamic>> rows) {
  if (path.endsWith('/api/hrlogin')) return {'ok': true, 'state': 'made', 'mailed': true};
  if (!path.endsWith('/hr/api/hr')) return null;
  switch ('${b['action']}') {
    case 'onbSetup':
      return {'ok': true, 'v': 2, 'site': 'S1', 'sites': [{'code': 'S1', 'name': 'Demo Site'}], 'departments': [{'id': 'd1', 'name': 'Highway'}, {'id': 'd2', 'name': 'Quality'}, {'id': 'd3', 'name': 'Store'}],
        'designations': [{'id': 'g1', 'name': 'Surveyor', 'category': 'staff'}, {'id': 'g2', 'name': 'Site Engineer', 'category': 'staff'}, {'id': 'g3', 'name': 'Operator', 'category': 'operator'}], 'may': {'start': true, 'check': true, 'verify': true}};
    case 'onbList':
      final tab = '${b['tab']}';
      final list = tab == 'mine' ? rows.where((r) => r['mine'] == true).toList() : tab == 'check' ? rows.where((r) => r['here'] == true).toList() : rows;
      return {'ok': true, 'rows': list, 'board': {'mine': rows.where((r) => r['here'] == true).length, 'verification': 1, 'correction': 0, 'approval': 1, 'employee': 2, 'activated': 3}};
    case 'onbStart':
      rows.insert(0, {'id': 'o9', 'name': '${b['name']}', 'state': 'not_started', 'state_text': 'Invited', 'stage': 'invited', 'designation': 'Surveyor', 'department': 'Highway', 'invited_at': '2026-10-14T05:00:00.000Z', 'mine': true, 'here': false});
      return {'ok': true, 'id': 'o9', 'email': b['email'], 'portal': {'site': 'S1', 'smart': {'name': b['name'], 'email': b['email'], 'mobile': b['mobile']}}};
    case 'onbSignin':
      return {'ok': true, 'closed': false};
  }
  return null;
}

void main() {
  setUpAll(loadFontsWithSymbols);

  // ═══ PART A – HIS DAY: sign in, the papers, Home, IN / OUT, the month, regularize a day, leave ═══════════════════════════════════
  testWidgets('A – sign in, the papers, Home, IN / OUT, the month, regularize, leave', (t) async {
    _phone(t);
    final kit = _SlowGps()..clock = DateTime.utc(2026, 10, 14, 2, 54).millisecondsSinceEpoch; // 08:24 in India
    AttendKit.kit = kit;
    var kind = 'IN';
    attendSelfieForTest = (c) => Navigator.of(c).push<Uint8List>(hrRoute<Uint8List>(_Cam('$kind · 14-10-2026 · Site office')));
    final pdfWas = attendPdfOut, logoWas = attendPdfLogo, pickWas = pickAttFiles;
    final card = img.Image(width: 900, height: 1200);
    img.fill(card, color: img.ColorRgb8(250, 244, 232));
    img.fillRect(card, x1: 60, y1: 60, x2: 840, y2: 1140, color: img.ColorRgb8(236, 214, 170));
    var paperName = 'Invitation card.jpg';
    pickAttFiles = (how, room) async => [(name: paperName, bytes: Uint8List.fromList(img.encodeJpg(card, quality: 85)))];
    leaveUploadForTest = (url, bytes, type) async {};
    attendPdfOut = (b, n) async => File('build/rec/a/month.pdf').writeAsBytesSync(b);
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
      ..net = {'rollout': 'all'}
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrQuick = {'approvals': {'ok': true, 'may': true, 'count': 2}, 'onboarding': {'ok': true, 'may': true, 'count': 1}, 'requests': {'ok': true, 'may': true, 'pending': 0, 'decided_month': 0}}
      ..hrShift = {'name': 'General', 'start': '08:30', 'end': '18:30'}
      ..hrComing = {'papers': [], 'birthday': false, 'work_years': 0}
      ..hrPaper = true
      ..hrPunchTime = '08:24'
      ..hrNowMs = DateTime.utc(2026, 10, 14, 2, 54).millisecondsSinceEpoch
      ..hrGate = true
      ..hrGateTime = {'last': '2026-10-21', 'left': 7, 'over': false, 'own': false};
    srv.hrDocs.add({'id': 'doc-pan', 'kind': 'pan', 'title': '', 'number': '', 'expires_on': null, 'mime': 'image/jpeg', 'created_at': '2026-10-12T05:00:00.000Z', 'status': 'verified', 'verified_at': '2026-10-12T05:01:00.000Z'});
    srv.hrDocNa['licence'] = 'I have no driving licence';
    // (his words: "REGULARIZE 3 AAHET HE SANGITLE NAHI") two days of October set right already – the one of today is his 3rd of the month;
    // the month's limit is 3 (rcl-hr lib/reglimit.js – myMonth `reg`): a 4th goes straight to the Head Office HR, said before Send
    srv.hrRegs.addAll([
      {'id': 6, 'mine': true, 'code': 'E00012', 'name': 'Rahul Patil', 'day': '2026-10-07', 'in_time': '', 'out_time': '18:40', 'out_next_day': false, 'reason': 'Phone switched off in the evening', 'status': 'approved', 'level': 2, 'asked_at': '2026-10-08T04:10:00.000Z',
        'steps': [{'level': 1, 'by': 'amit', 'name': 'Amit Patil', 'decision': 'approved', 'note': '', 'at': '2026-10-08T06:00:00.000Z'}, {'level': 2, 'by': 'hr', 'name': 'Kavita More', 'decision': 'approved', 'note': '', 'at': '2026-10-08T09:30:00.000Z'}]},
      {'id': 5, 'mine': true, 'code': 'E00012', 'name': 'Rahul Patil', 'day': '2026-10-03', 'in_time': '09:05', 'out_time': '', 'out_next_day': false, 'reason': 'Came with the survey team – gate register', 'status': 'approved', 'level': 2, 'asked_at': '2026-10-04T04:00:00.000Z',
        'steps': [{'level': 1, 'by': 'amit', 'name': 'Amit Patil', 'decision': 'approved', 'note': '', 'at': '2026-10-04T06:00:00.000Z'}, {'level': 2, 'by': 'hr', 'name': 'Kavita More', 'decision': 'approved', 'note': '', 'at': '2026-10-04T09:30:00.000Z'}]},
    ]);
    srv.hrReg = {'closed': false, 'why': '', 'count': 2, 'limit': 3, 'to_name': 'Vikram Shinde', 'next_to': ''};
    var now = DateTime(2026, 10, 14, 8, 24);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: _phoneNet(srv.client)))
      ..companyCode = 'RCL'
      ..clock = () => now;
    await s.api.keep.write('ai_consent_ok', '1');
    await s.api.keep.write(Session.kCompany, 'RCL');
    await s.api.keep.write(Session.kLang, 'en');
    await s.api.keep.write(kNoteSetupDone, '1');
    final r = Rec(t, 'a');
    Finder k(String key) => find.byKey(Key(key));
    bool has(String key) => k(key).evaluate().isNotEmpty;

    // ── 1. sign in with the mobile number and the code ────────────────────────────────────────────────────────────────────────────
    r.chapter = 'login';
    await t.pumpWidget(RclApp(session: s));
    await pics(t);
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
    await r.type('code', k('login-wa-code'), '482913', frames: 5, press: false, ms: 0);
    for (var e = 0; e < 6000 && find.textContaining('signing you in').evaluate().isEmpty && !has('pt-sheet'); e += _ms) {
      await r.tick();
      await r.grab();
    }
    r.mark('login-done');
    await r.play(6000, until: () => has('pt-sheet'));

    // ── 2. the papers: only what is still to upload; Upload now (Lion verifies); Later ────────────────────────────────────────────────
    r.chapter = 'papers';
    await r.play(1500, until: () => has('pt-sheet'), after: 900);
    r.mark('papers-sheet');
    await r.point('papers-days', k('pt-count'), ms: 400);
    await r.point('papers-list', k('pt-todo-aadhaar'), ms: 400);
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
    paperName = 'Invitation card.jpg';

    // ── 3. HR Home at a glance ────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'home';
    if (has('gps-on')) await r.tap('gps-on', k('gps-on'), ms: 1500);
    await r.play(600);
    r.mark('home');
    await r.point('home-name', k('hh-name'), ms: 300);
    if (has('hh-id')) await r.point('home-id', k('hh-id'), ms: 300);
    if (has('hh-place')) await r.point('home-place', k('hh-place'), ms: 300);
    await r.point('home-dial', k('hh-slide'), ms: 300);
    if (has('hh-in')) await r.point('home-checks', k('hh-in'), ms: 300);
    await r.point('home-locs', k('hh-locs'), ms: 400);
    await r.point('home-week', k('hh-week'), ms: 400);
    await r.point('home-quick', k('hh-quick'), ms: 400);
    if (has('hh-for')) await r.point('home-for', k('hh-for'), ms: 400);
    await r.point('home-bar', k('hr-nav'), ms: 300);
    await r.point('home-menu', k('nav-me'), ms: 300);
    await r.toTop();
    r.mark('home-top');

    // ── 4. PUNCH IN and PUNCH OUT on Home ─────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'punch';
    await r.tap('punch-in', k('hh-slide'), ms: 0);
    await r.punchFlow('in', has);
    await r.tap('in-ok', k('att-ok'), ms: 2500);
    if (has('hh-slide')) await r.bring(k('hh-slide'));
    await r.play(600);
    r.mark('home-duty');
    if (has('hh-in')) await r.point('check-in', k('hh-in'), ms: 300);
    now = DateTime(2026, 10, 14, 18, 30);
    srv.hrPunchTime = '18:30';
    srv.hrNowMs = DateTime.utc(2026, 10, 14, 13, 0).millisecondsSinceEpoch; // 18:30 in India
    kit.clock = srv.hrNowMs;
    kind = 'OUT';
    await r.play(1100);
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
    r.mark('punch-end');

    // ── 5. his month: the calendar, a day, the day list, the PDF ──────────────────────────────────────────────────────────────────
    r.chapter = 'month';
    await r.tap('nav-att', k('nav-att'), ms: 2500, until: () => has('att-d-2026-10-12'));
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

    // ── 6. regularize a day (12 Oct has no punch) ─────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'reg';
    await r.toTop();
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
    await r.tap('reg-send', k('reg-send'), ms: 4000, until: () => find.text('Request sent').evaluate().isNotEmpty, after: 300);
    r.mark('reg-sent');
    await r.seenThenGone(find.text('Request sent'));
    srv.hrReg = {'closed': false, 'why': '', 'count': 3, 'limit': 3, 'to_name': 'Vikram Shinde', 'next_to': 'Vikram Shinde'};
    await r.bring(k('att-m-reqs'));
    await r.tap('reg-list', k('att-m-reqs'), ms: 2500);
    r.mark('reg-reqs');
    await r.play(600);
    // a 4th request this month: the form says before Send where it goes
    await r.tap('reg-new', k('regs-new'), ms: 2500, until: () => has('reg-day'));
    r.mark('reg-new-form');
    await r.tap('reg-day', k('reg-day'), ms: 1500, until: () => find.text('9').evaluate().isNotEmpty);
    await r.tap('reg-day-9', find.text('9').last, ms: 700);
    await r.tap('reg-day-ok', find.text('OK').last, ms: 2500, until: () => has('reg-over'), after: 600);
    r.mark('reg-limit');
    await r.point('reg-over', k('reg-over'), ms: 600);
    await r.tap('reg-new-back', find.byTooltip('Back').last, ms: 1500, until: () => !has('reg-day'));
    await r.tap('reg-back', find.byTooltip('Back').last, ms: 1500);

    // ── 7. apply for leave ────────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'leave';
    await r.tap('nav-leave', k('nav-leave'), ms: 2500, until: () => has('leave-new'));
    r.mark('leave-page');
    if (has('leave-bal')) await r.point('leave-bal', k('leave-bal'), ms: 300);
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
    await r.tap('nav-home', k('nav-home'), ms: 2000);
    r.mark('end');
    r.save();
  }, tags: ['golden'], timeout: const Timeout(Duration(minutes: 60)));

  // ═══ PART B – HIS OWN PAGES: My Requests, salary slip, My details, policies, the menu ════════════════════════════════════════════
  testWidgets('B – My Requests, salary slip, the menu, My details, policies, settings', (t) async {
    _phone(t);
    AttendKit.kit = FakeAttendKit()..clock = DateTime.utc(2026, 10, 14, 5).millisecondsSinceEpoch;
    final pdfWas = attendPdfOut, logoWas = attendPdfLogo;
    attendPdfOut = (b, n) async => File('build/rec/b/slip.pdf').writeAsBytesSync(b);
    attendPdfLogo = (_) async => null;
    addTearDown(() {
      AttendKit.kit = AttendKit();
      attendPdfOut = pdfWas;
      attendPdfLogo = logoWas;
      Lang.i.set('');
    });
    var saved = false;
    final srv = FakeServer()
      ..net = {'rollout': 'all'}
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrQuick = {'approvals': {'ok': true, 'may': false, 'count': 0}, 'onboarding': {'ok': true, 'may': false, 'count': 0}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 2}}
      ..hrShift = {'name': 'General', 'start': '08:30', 'end': '18:30'}
      ..hrComing = {'papers': [], 'birthday': false, 'work_years': 0}
      ..hrPunchTime = '10:30'
      ..hrNowMs = DateTime.utc(2026, 10, 14, 5).millisecondsSinceEpoch
      ..hrSlips = [for (final x in _slips) Map<String, dynamic>.from(x)];
    srv.hrPolicies.addAll([for (final x in _policies) Map<String, dynamic>.from(x)]);
    _myRequests(srv);
    srv.hrDocs.add({'id': 'doc-pan', 'kind': 'pan', 'title': '', 'number': '', 'expires_on': null, 'mime': 'image/jpeg', 'created_at': '2026-10-12T05:00:00.000Z', 'status': 'verified', 'verified_at': '2026-10-12T05:01:00.000Z'});
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: _phoneNet(srv.client, extra: (path, b) {
      if (!path.endsWith('/hr/api/hr')) return null;
      if (b['action'] == 'myProfile') return _profile(saved: saved);
      if (b['action'] == 'myReqAnswer') {
        final q = srv.hrLeaves.firstWhere((x) => '${x['id']}' == '${b['id']}' && x['mine'] == true);
        q['talk'] = [...(q['talk'] as List), {'who': 'answered', 'name': 'Rahul Patil', 'note': '${b['text']}'.trim(), 'at': '2026-10-14T05:00:00.000Z'}];
        q['ask'] = null;
        return {'ok': true, 'answered': true, 'today': '2026-10-14', 'leave': true, 'regs': true, 'answer': true,
          'leaves': [for (final q in srv.hrLeaves.where((q) => q['mine'] == true)) {'asked_at': '2026-10-13T04:30:00.000Z', ...q}],
          'regularize': [for (final q in srv.hrRegs.where((q) => q['mine'] == true)) {'asked_at': '2026-10-13T04:40:00.000Z', ...q}]};
      }
      if (b['action'] == 'myProfileSave') {
        saved = true;
        return {..._profile(saved: true), 'bank': {'waiting': 0}};
      }
      return null;
    })))
      ..clock = () => DateTime(2026, 10, 14, 10, 30);
    await s.api.keep.write('ai_consent_ok', '1');
    await s.api.keep.write(Session.kLang, 'en');
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    final r = Rec(t, 'b');
    Finder k(String key) => find.byKey(Key(key));
    bool has(String key) => k(key).evaluate().isNotEmpty;
    await t.pumpWidget(RclApp(session: s));
    await pics(t);
    await r.play(2500, until: () => has('hr-home') && !has('gps-ask'), after: 600);
    if (has('gps-on')) await r.tap('gps-on', k('gps-on'), ms: 1500);

    // ── 8. My Requests ────────────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'myreq';
    r.mark('b-home');
    await r.point('quick-req', k('hq-req'), ms: 300);
    await r.tap('open-req', k('hq-req'), ms: 2500, until: () => has('myreq-page'));
    r.mark('myreq-page');
    await r.point('myreq-counts', k('myreq-hero'), ms: 400);
    await r.tap('myreq-rejected', k('myreq-chip-rejected'), ms: 1500);
    r.mark('myreq-only-rejected');
    await r.tap('myreq-all', k('myreq-chip-all'), ms: 1500);
    // (3.218.0) a question about his leave: Kavita More sent it back – he answers it
    await r.point('myreq-question', k('myreq-ask-leave-31'), ms: 500);
    await r.tap('myreq-open', k('myreq-ask-leave-31'), ms: 2500, until: () => has('myreq-one'));
    r.mark('myreq-one');
    await r.point('myreq-where', k('myreq-one-big'), ms: 400);
    await r.point('myreq-asked', k('myreq-talk'), ms: 500);
    await r.type('myreq-answer', k('answer-box'), 'Amit Pawar will look after it – I gave him the file today.', frames: 1);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(500);
    await r.tap('myreq-send', k('answer-send'), ms: 2500, until: () => find.text('Your answer is sent.').evaluate().isNotEmpty, after: 300);
    r.mark('myreq-answered');
    await r.seenThenGone(find.text('Your answer is sent.'), ms: 9000);
    await r.point('myreq-talk-done', k('myreq-talk'), ms: 600);
    if (has('myreq-history')) await r.point('myreq-steps', k('myreq-history'), ms: 500);
    await r.tap('myreq-back', find.byTooltip('Back').last, ms: 1500);
    await r.tap('myreq-back2', find.byTooltip('Back').last, ms: 2000, until: () => has('hr-home'));

    // ── 9. salary slip ────────────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'slip';
    r.mark('slip-start');
    await r.tap('open-slip', k('hh-slip'), ms: 2500, until: () => has('slips-page'));
    r.mark('slips-page');
    await r.point('slip-net', k('slip-net-0'), ms: 400);
    await r.swipe(-500);
    r.mark('slip-parts');
    await r.bring(k('slip-pdf-0'));
    await r.tap('slip-pdf', k('slip-pdf-0'), ms: 2500);
    r.mark('slip-pdf-done');
    await r.tap('slip-back', find.byTooltip('Back').last, ms: 2000, until: () => has('hr-home'));

    // ── 10. the menu and My details ───────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'details';
    await r.toTop();
    r.mark('menu-start');
    await r.tap('open-menu', k('nav-me'), ms: 1800, until: () => has('me-page'));
    r.mark('menu');
    await r.point('menu-head', k('me-card'), ms: 400);
    await r.tap('open-details', k('me-details'), ms: 2500, until: () => has('det-page'));
    r.mark('det-page');
    await r.play(1500);
    if (has('det-progress')) await r.point('det-progress', k('det-progress'), ms: 400);
    await r.tap('det-fill', k('det-fill'), ms: 2000, until: () => has('pf-page'));
    r.mark('pf-page');
    await r.tap('pf-prefix', k('pf-prefix'), ms: 1200, until: () => has('pick-p1'));
    r.mark('pick-sheet');
    await r.tap('pick-mr', k('pick-p1'), ms: 900);
    await r.type('pf-father', k('pf-father_name'), 'Suresh Patil', frames: 2);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(400);
    await r.type('pf-aadhaar-name', k('pf-name_aadhaar'), 'Rahul Suresh Patil', frames: 2);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(400);
    if (has('pf-dk-blood')) await r.tap('pf-dk', k('pf-dk-blood'), ms: 900);
    r.mark('pf-filled');
    await r.tap('pf-save', k('pf-save'), ms: 2500, until: () => !has('pf-page'));
    r.mark('det-saved');
    // the "Saved." message goes by itself – nothing is pressed before it has gone (a page changed under it starts it again)
    await r.seenThenGone(find.textContaining('Saved'), ms: 9000);
    await r.tap('det-back', find.byTooltip('Back').last, ms: 1500, until: () => has('me-page'));

    // ── 11. company policies ──────────────────────────────────────────────────────────────────────────────────────────────────────
    r.chapter = 'policies';
    r.mark('pol-start');
    await r.tap('open-pol', k('me-policies'), ms: 2500, until: () => has('pol-page'));
    r.mark('pol-page');
    await r.tap('pol-open', k('pol-1'), ms: 2000, until: () => has('pol-body'));
    r.mark('pol-read');
    await r.point('pol-body', k('pol-body'), ms: 500);
    await r.tap('pol-tick', k('pol-tick'), ms: 700);
    await r.tap('pol-accept', k('pol-accept'), ms: 600);
    r.mark('pol-accepted');
    // the "Accepted" sign goes by itself – nothing is pressed before it has gone (a page changed under it starts it again)
    await r.seenThenGone(find.text('Accepted'), ms: 9000);
    r.mark('pol-list');
    await r.tap('pol-back', find.byTooltip('Back').last, ms: 1500, until: () => has('me-page'));

    // ── 12. the rest of the menu: Our team, language, app update, sign out ────────────────────────────────────────────────────────
    r.chapter = 'menu';
    r.mark('menu-rest');
    if (has('me-ourteam')) {
      await r.tap('open-team', k('me-ourteam'), ms: 2500);
      r.mark('ourteam');
      await r.play(800);
      await r.tap('team-back', find.byTooltip('Back').last, ms: 1500, until: () => has('me-page'));
    }
    await r.tap('open-lang', k('me-lang'), ms: 2000, until: () => has('lang-page'));
    r.mark('lang-page');
    await r.point('lang-mr', k('lang-mr'), ms: 400);
    await r.tap('lang-back', find.byTooltip('Back').last, ms: 1500, until: () => has('me-page'));
    await r.point('menu-update', k('me-update'), ms: 400);
    final out = has('me-hr-out') ? 'me-hr-out' : 'me-out';
    await r.point('menu-out', k(out), ms: 400);
    await r.toTop();
    await r.tap('menu-close', k('me-close'), ms: 1500);
    r.mark('end');
    r.save();
  }, tags: ['golden'], timeout: const Timeout(Duration(minutes: 60)));

  // ═══ PART C – A MANAGER AND THE HR OFFICE: My team, Approvals, Smart Onboarding ═══════════════════════════════════════════════════
  testWidgets('C – My team and a person\'s history, Approvals, Smart Onboarding', (t) async {
    _phone(t);
    AttendKit.kit = FakeAttendKit()..clock = DateTime.utc(2026, 10, 14, 5).millisecondsSinceEpoch;
    addTearDown(() {
      AttendKit.kit = AttendKit();
      Lang.i.set('');
    });
    final onb = <Map<String, dynamic>>[
      {'id': 'o1', 'name': 'Sachin More', 'state': 'with_hr', 'state_text': 'Verification', 'stage': 'verification', 'designation': 'Operator', 'department': 'Highway', 'waits': 'Waiting for you', 'here': true},
      {'id': 'o2', 'name': 'Kiran Deshmukh', 'state': 'in_progress', 'state_text': 'Papers', 'stage': 'documents', 'designation': 'Surveyor', 'department': 'Highway', 'papers': '3 of 7', 'mine': true},
      {'id': 'o3', 'name': 'Nitin Jagtap', 'state': 'approved', 'state_text': 'Approved', 'stage': 'done', 'designation': 'Store Keeper', 'department': 'Store', 'code': 'E00052', 'mine': true},
    ];
    final srv = FakeServer()
      ..net = {'rollout': 'all'}
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrQuick = {'approvals': {'ok': true, 'may': true, 'count': 2}, 'onboarding': {'ok': true, 'may': true, 'count': 1}, 'requests': {'ok': true, 'may': true, 'pending': 0, 'decided_month': 0}}
      ..hrShift = {'name': 'General', 'start': '08:30', 'end': '18:30'}
      ..hrComing = {'papers': [], 'birthday': false, 'work_years': 0}
      ..hrPunchTime = '10:30'
      ..hrNowMs = DateTime.utc(2026, 10, 14, 5).millisecondsSinceEpoch
      ..hrTeamToday = _today
      ..hrTeamPeople = [for (final p in _team) Map<String, dynamic>.from(p)]
      ..hrTeamDays = {'2026-10-13': [for (final p in _teamYesterday) Map<String, dynamic>.from(p)]}
      ..hrHistory = ((b) => '${b['id']}' == '32' ? _ravi(b) : _amit(b))
      ..hrTeam = 2
      ..hrWfRows = [
        {'kind': 'leave', 'what': 'Leave', 'ref': 21, 'employee_id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'site': 'S1', 'text': '20-10-2026 to 21-10-2026 · 2 days', 'reason': 'Sister\'s wedding',
          'from': '2026-10-20', 'to': '2026-10-21', 'days': 2, 'part': 'full', 'step': 0, 'of': 3, 'h3': _h3(_amit({'period': '3'})), 'back': true,
          'chain': [{'name': 'Rahul Patil', 'what': 'Approval', 'here': true}, {'name': 'Site HR – Neha Deshmukh', 'what': 'Verification'}, {'name': 'HO HR', 'what': 'Approval'}]},
      ];
    srv.hrRegs.add({'id': 11, 'employee_id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'day': '2026-10-10', 'in_time': '', 'out_time': '18:30', 'out_next_day': false, 'reason': 'Forgot OUT – phone was switched off', 'status': 'pending', 'level': 1, 'steps': [], 'h3': _h3(_ravi({'period': '3'}))});
    // the step approved goes on to the next one (Site HR) – as the HR server answers a step that is not the last;
    // (3.218.0) sent back with a question: it stays with him (rcl-hr lib/sendback.js – the row's `talk` and `ask`)
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: _phoneNet(srv.client, extra: (path, b) {
      if (path.endsWith('/hr/api/hr') && b['action'] == 'wfDecide' && b['back'] == true) {
        final q = srv.hrWfRows!.firstWhere((x) => x['kind'] == b['kind'] && '${x['ref']}' == '${b['ref']}');
        final t = {'who': 'asked', 'name': 'Rahul Patil', 'note': '${b['note']}'.trim(), 'at': '2026-10-14T05:00:00.000Z'};
        q['talk'] = [...(q['talk'] as List? ?? const []), t];
        q['ask'] = {'name': 'Rahul Patil', 'note': t['note'], 'at': t['at']};
        return {'done': true, 'back': true, 'ready': true, 'on': true, 'rows': srv.hrWfRows};
      }
      if (path.endsWith('/hr/api/hr') && b['action'] == 'wfDecide') {
        srv.hrWfRows!.removeWhere((x) => x['kind'] == b['kind'] && '${x['ref']}' == '${b['ref']}');
        return {'done': true, 'final': false, 'moved': true, 'ready': true, 'on': true, 'rows': srv.hrWfRows};
      }
      return _smart(path, b, onb);
    })))
      ..clock = () => DateTime(2026, 10, 14, 10, 30);
    await s.api.keep.write('ai_consent_ok', '1');
    await s.api.keep.write(Session.kLang, 'en');
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    final r = Rec(t, 'c');
    Finder k(String key) => find.byKey(Key(key));
    bool has(String key) => k(key).evaluate().isNotEmpty;
    await t.pumpWidget(RclApp(session: s));
    await pics(t);
    await r.play(2500, until: () => has('hr-home') && !has('gps-ask'), after: 600);
    if (has('gps-on')) await r.tap('gps-on', k('gps-on'), ms: 1500);

    // ── 13. My team on a day; a person's attendance of a period ───────────────────────────────────────────────────────────────────
    r.chapter = 'team';
    r.mark('c-home');
    await r.tap('open-menu', k('nav-me'), ms: 1800, until: () => has('me-page'));
    r.mark('c-menu');
    await r.tap('open-team', k('me-team'), ms: 1500, until: () => has('me-team-mine'));
    r.mark('team-which');
    await r.tap('team-mine', k('me-team-mine'), ms: 2500, until: () => has('team-daybar'));
    r.mark('team-page');
    await r.point('team-day', k('team-daybar'), ms: 400);
    await r.point('team-counts', k('team-count-in'), ms: 400);
    await r.point('team-amit', k('team-E00031'), ms: 400);
    await r.point('team-vijay', k('team-E00041'), ms: 400);
    await r.toTop();
    await r.tap('team-late', k('team-count-late'), ms: 1500);
    r.mark('team-only-late');
    await r.tap('team-all', k('team-only-x'), ms: 1200);
    await r.tap('team-prev', k('team-day-prev'), ms: 2000);
    r.mark('team-yesterday');
    await r.play(600);
    await r.tap('team-today', k('team-day-today'), ms: 2000);
    await r.tap('team-open-amit', k('team-E00031'), ms: 2500, until: () => has('th-periods'));
    r.mark('hist-3m');
    await r.point('hist-periods', k('th-periods'), ms: 400);
    if (has('th-span')) await r.point('hist-span', k('th-span'), ms: 300);
    await r.swipe(-700);
    r.mark('hist-cal');
    await r.swipe(-900);
    r.mark('hist-lists');
    await r.toTop();
    await r.tap('hist-this', k('th-p-this'), ms: 2000);
    r.mark('hist-this-done');
    await r.tap('hist-last', k('th-p-last'), ms: 2000);
    r.mark('hist-last-done');
    await r.tap('hist-1', k('th-p-1'), ms: 2000);
    await r.tap('hist-choose', k('th-p-custom'), ms: 2000, until: () => find.byType(DateRangePickerDialog).evaluate().isNotEmpty, after: 900);
    r.mark('hist-picker');
    await r.tap('pick-start', find.text('7').hitTestable().first, ms: 700, bringIt: false);
    await r.tap('pick-end', find.text('26').hitTestable().first, ms: 700, bringIt: false);
    final saveBtn = find.descendant(of: find.byType(DateRangePickerDialog), matching: find.byType(TextButton)).last;
    await r.tap('pick-save', saveBtn, ms: 2500, until: () => find.byType(DateRangePickerDialog).evaluate().isEmpty, bringIt: false);
    r.mark('hist-custom');
    await r.play(800);
    await r.tap('hist-back', find.byTooltip('Back').last, ms: 1500, until: () => has('team-daybar'));
    await r.tap('team-back', find.byTooltip('Back').last, ms: 1500);
    if (has('me-close')) await r.tap('menu-close', k('me-close'), ms: 1500, until: () => has('hr-home'));

    // ── 14. Approvals: a request with his history – Approve ───────────────────────────────────────────────────────────────────────
    r.chapter = 'approvals';
    await r.toTop();
    r.mark('ap-start');
    await r.tap('open-approvals', k('hq-appr'), ms: 2500, until: () => has('wf-hist-leave:21'));
    r.mark('ap-page');
    await r.point('ap-card', k('wf-leave:21'), ms: 400);
    await r.point('ap-strip', k('wf-hist-leave:21'), ms: 400);
    await r.tap('ap-open', k('wf-hist-leave:21'), ms: 2500, until: () => has('th-asks'));
    r.mark('ap-hist');
    await r.point('ap-asks', k('th-asks'), ms: 500);
    await r.swipe(-600);
    r.mark('ap-hist-more');
    await r.toTop();
    // (3.218.0) not sure yet? Send back with a question – it keeps waiting with him; Amit answers in his My Requests
    await r.bring(k('th-back'));
    await r.tap('ap-back-q', k('th-back'), ms: 1500, until: () => has('back-box'));
    r.mark('ap-ask');
    await r.type('ap-question', k('back-box'), 'Who will look after the site file on 20 and 21 Oct?', frames: 1, press: false);
    await r.tap('ap-send-back', k('back-yes'), ms: 3000, until: () => !has('th-page') && find.textContaining('Sent back with your question').evaluate().isNotEmpty, after: 300);
    r.mark('ap-sent-back');
    await r.seenThenGone(find.textContaining('Sent back with your question'), ms: 9000);
    await r.point('ap-waits', k('wf-talk-leave:21'), ms: 600);
    await r.tap('ap-home', find.byTooltip('Back').last, ms: 2000, until: () => has('hr-home'));
    // his answer comes back (as the HR server keeps it – the row's talk; nothing waits for him any more)
    final row = srv.hrWfRows!.firstWhere((x) => x['ref'] == 21);
    row['talk'] = [...(row['talk'] as List), {'who': 'answered', 'name': 'Amit Pawar', 'note': 'Mahesh Gaikwad will look after it – I gave him the file today.', 'at': '2026-10-14T05:00:00.000Z'}];
    row['ask'] = null;
    r.mark('ap-later');
    await r.tap('ap-again', k('hq-appr'), ms: 2500, until: () => has('wf-talk-leave:21'));
    r.mark('ap-answered');
    await r.point('ap-answer', k('wf-talk-leave:21'), ms: 600);
    await r.bring(k('wf-yes-leave:21'));
    await r.tap('ap-yes', k('wf-yes-leave:21'), ms: 3000, until: () => find.textContaining('next step').evaluate().isNotEmpty, after: 300);
    r.mark('ap-done');
    await r.seenThenGone(find.textContaining('next step'), ms: 9000);
    r.mark('ap-after');
    if (has('team-hist-11')) {
      await r.tap('ap-reg', k('team-hist-11'), ms: 2500, until: () => has('th-asks'));
      r.mark('ap-reg-hist');
      await r.point('ap-reg-asks', k('th-asks'), ms: 500);
      await r.tap('ap-reg-back', find.byTooltip('Back').last, ms: 1500);
    }
    await r.tap('ap-back', find.byTooltip('Back').last, ms: 2000, until: () => has('hr-home'));

    // ── 15. Smart Onboarding: the counts; onboard a new employee ──────────────────────────────────────────────────────────────────
    r.chapter = 'smart';
    await r.toTop();
    r.mark('so-start');
    await r.tap('open-smart', k('hq-onb'), ms: 4000, until: () => has('so-count-mine'), after: 900);
    r.mark('so-page');
    if (has('so-count-mine')) await r.point('so-counts', k('so-count-mine'), ms: 400);
    await r.tap('so-new', k('so-new'), ms: 2000, until: () => has('so-start'));
    r.mark('so-form');
    await r.type('so-name', k('so-name'), 'Kunal Shinde', frames: 2);
    await r.type('so-mobile', k('so-mobile'), '9000000071', frames: 2);
    await r.type('so-email', k('so-email'), 'kunal.shinde@example.com', frames: 1);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(400);
    await r.tap('so-dep', k('so-dep'), ms: 1200);
    await r.tap('so-dep-pick', find.text('Highway').last, ms: 1000);
    await r.tap('so-des', k('so-des'), ms: 1200);
    await r.tap('so-des-pick', find.text('Surveyor').last, ms: 1000);
    await r.type('so-ctc', k('so-ctc'), '28000', frames: 3);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(500);
    r.mark('so-filled');
    await r.tap('so-send', k('so-send-welcome'), ms: 4000, until: () => find.textContaining('Welcome sent').evaluate().isNotEmpty, after: 300);
    r.mark('so-sent');
    await r.seenThenGone(find.textContaining('Welcome sent'), ms: 9000);
    r.mark('so-list');
    if (has('so-row-o9')) await r.point('so-mine', k('so-row-o9'), ms: 600);
    await r.tap('so-back', find.byTooltip('Back').last, ms: 2000, until: () => has('hr-home'));
    r.mark('end');
    r.save();
  }, tags: ['golden'], timeout: const Timeout(Duration(minutes: 60)));

  // ═══ PART D – A PUNCH FROM OUTSIDE HIS WORK PLACE: the reason, a proof photo, it waits for approval ═══════════════════════════════
  // (his words of 15-12-2026: "OUTSIDE LOCATION ASEL TR SIGN IN KRTA YET HE MENTION NAHI") – its own app, another morning: he is 2 km from
  // his work place; the slide is not offered – "Punch in from here – with reason" is (rcl-hr step 21: it counts only when approved)
  testWidgets('D – a punch from outside the work place', (t) async {
    _phone(t);
    final kit = _SlowGps()
      ..clock = DateTime.utc(2026, 10, 14, 3, 40).millisecondsSinceEpoch // 09:10 in India
      ..lat = 18.5385
      ..lng = 73.8712;
    AttendKit.kit = kit;
    attendSelfieForTest = (c) => Navigator.of(c).push<Uint8List>(hrRoute<Uint8List>(const _Cam('IN · 14-10-2026 · Outside')));
    // the proof photo of the camera (a stand-in picture: a quarry yard – no person); the time and the place come with it
    final yard = img.Image(width: 960, height: 1280);
    img.fill(yard, color: img.ColorRgb8(176, 208, 232));
    img.fillRect(yard, x1: 0, y1: 520, x2: 960, y2: 1280, color: img.ColorRgb8(181, 151, 112));
    img.fillRect(yard, x1: 120, y1: 380, x2: 520, y2: 640, color: img.ColorRgb8(140, 126, 110));
    img.fillRect(yard, x1: 600, y1: 450, x2: 860, y2: 660, color: img.ColorRgb8(226, 168, 52));
    img.fillRect(yard, x1: 0, y1: 1040, x2: 960, y2: 1280, color: img.ColorRgb8(150, 122, 88));
    final camWas = ph.cameraShot;
    ph.cameraShot = (label, id) async {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      return ph.TakenPhoto(Uint8List.fromList(img.encodeJpg(yard, quality: 85)), DateTime(2026, 10, 14, 9, 11), ph.Spot(18.5385, 73.8712, 12));
    };
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
      ph.cameraShot = camWas;
      Lang.i.set('');
    });
    final srv = FakeServer()
      ..net = {'rollout': 'all'}
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrQuick = {'approvals': {'ok': true, 'may': false, 'count': 0}, 'onboarding': {'ok': true, 'may': false, 'count': 0}, 'requests': {'ok': true, 'may': true, 'pending': 0, 'decided_month': 2}}
      ..hrShift = {'name': 'General', 'start': '08:30', 'end': '18:30'}
      ..hrComing = {'papers': [], 'birthday': false, 'work_years': 0}
      ..hrPunchTime = '09:10'
      ..hrNowMs = DateTime.utc(2026, 10, 14, 3, 40).millisecondsSinceEpoch;
    srv.hrDocs.add({'id': 'doc-pan', 'kind': 'pan', 'title': '', 'number': '', 'expires_on': null, 'mime': 'image/jpeg', 'created_at': '2026-10-12T05:00:00.000Z', 'status': 'verified', 'verified_at': '2026-10-12T05:01:00.000Z'});
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: _phoneNet(srv.client)))..clock = () => DateTime(2026, 10, 14, 9, 10);
    await s.api.keep.write('ai_consent_ok', '1');
    await s.api.keep.write(Session.kLang, 'en');
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    final r = Rec(t, 'd');
    Finder k(String key) => find.byKey(Key(key));
    bool has(String key) => k(key).evaluate().isNotEmpty;
    await t.pumpWidget(RclApp(session: s));
    await pics(t);
    await r.play(3500, until: () => has('hr-home') && !has('gps-ask') && find.textContaining('away').evaluate().isNotEmpty, after: 600);
    if (has('gps-on')) await r.tap('gps-on', k('gps-on'), ms: 1500);

    r.chapter = 'outside';
    r.mark('o-home');
    await r.point('o-place', k('hh-place'), ms: 500);
    await r.tap('o-punch', k('hh-slide'), ms: 6000, until: () => has('att-outside'), after: 900);
    r.mark('o-outside');
    if (has('att-err')) await r.point('o-why', k('att-err'), ms: 500);
    await r.tap('o-from-here', k('att-outside'), ms: 2500, until: () => has('outside-page'));
    r.mark('o-form');
    await r.point('o-far', k('outside-far'), ms: 500);
    await r.point('o-mic', k('outside-mic'), ms: 500);
    await r.type('o-words', k('outside-words'), 'Went to the quarry with the site engineer to check the material', frames: 1);
    FocusManager.instance.primaryFocus?.unfocus();
    await r.play(500);
    await r.tap('o-camera', k('outside-camera'), ms: 2500, until: () => has('outside-photo-0'), after: 600);
    r.mark('o-photo');
    await r.tap('o-send', k('outside-send'), ms: 0);
    var selfie = false;
    for (var e = 0; e < 16000 && find.textContaining('from outside is sent').evaluate().isEmpty; e += _ms) {
      await r.tick();
      await r.grab();
      if (!selfie && find.byType(SelfieView).evaluate().isNotEmpty) {
        selfie = true;
        r.mark('o-selfie');
      }
    }
    await r.play(600);
    r.mark('o-sent');
    if (has('att-done')) await r.point('o-done', k('att-done'), ms: 700);
    if (has('att-p-pn1')) await r.point('o-today', k('att-p-pn1'), ms: 500);
    r.mark('o-end');
    await r.play(300);
    r.save();
  }, tags: ['golden'], timeout: const Timeout(Duration(minutes: 60)));
}
