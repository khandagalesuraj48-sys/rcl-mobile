// (3.238.0 – the morning's 504s of 18-12-2026; his order "Permanent Performance & Reliability Hardening": "Network किंवा Server Error आल्यास Attendance
// सुरक्षितपणे Retry होण्याची व्यवस्था कर. चुकीची किंवा Duplicate Entry तयार होऊ नये")
//   – a punch answered by the gateway's 504 (HR too busy) is sent again by itself with the SAME punch number: marked once, never twice;
//   – a refusal of the server is never sent again;
//   – HR Home asks its parts in ONE request (rcl-hr myHome); an HR server of before: one request a part, as before.
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/api.dart' show ApiError;
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show attendSelfieForTest;
import 'package:rcl_mobile/screens/hr_shell.dart' show hrNoHome;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show attPage, clearOfBar, loadFonts, net, ready, settle;

void main() {
  setUpAll(loadFonts);

  test('which answers send the same punch again – and how long it waits', () {
    expect(punchAgain(ApiError('HR did not answer properly (504).', status: 504)), true, reason: 'the gateway gave up');
    expect(punchAgain(ApiError('HR did not answer properly (502).', status: 502)), true);
    expect(punchAgain(ApiError('HR is very busy right now – please try again in a moment.', status: 503, code: 'busy')), true);
    expect(punchAgain(ApiError('No answer.', code: 'net')), true, reason: 'no answer: the same number is safe to send again');
    expect(punchAgain(ApiError('You are outside your work place.', status: 403, code: 'outside')), false, reason: 'a refusal is final');
    expect(punchAgain(ApiError('You are already IN since 09:30.', status: 409, code: 'already')), false);
    expect(punchAgain(ApiError('Not marked: your face was not checked.', status: 403, code: 'face')), false);
    final r = math.Random(7);
    for (var n = 0; n < kPunchTries; n++) {
      final w = punchWait(n, r).inMilliseconds, base = 1500 * (1 << n);
      expect(w >= base && w <= base + base ~/ 4, true, reason: 'try ${n + 2}: $w ms (from $base, a little chance on top)');
    }
    expect(kPunchTries, 3);
  });

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<FakeServer> attendance(WidgetTester t, void Function(FakeServer) set) async {
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => selfie;
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()..hrSite = true;
    set(srv);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await attPage(t);
    return srv;
  }

  Future<void> punchIn(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('att-punch')));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(const Key('att-punch')));
    await t.tap(find.byKey(const Key('att-punch')));
    for (var i = 0; i < 12; i++) {
      await net(t, 1500); // (the waits between the tries: 1.5 s, 3 s – fake time moves on)
      if (find.textContaining('IN marked at').evaluate().isNotEmpty || find.textContaining('NOT marked yet').evaluate().isNotEmpty) break;
    }
  }

  testWidgets('(3.238.0) the gateway\'s 504 twice – the punch WAS kept the first time: sent again with the same number, marked ONCE', (t) async {
    phone(t);
    final srv = await attendance(t, (s) => s
      ..hrPunch504 = 2
      ..hrPunchKept = true);
    await punchIn(t);
    final sent = srv.hrSent.where((x) => x['action'] == 'punch').toList();
    expect(sent.length, 3, reason: 'the first try and two more');
    expect({for (final x in sent) x['client_id']}.length, 1, reason: 'the SAME punch number every time');
    expect(srv.hrPunches.length, 1, reason: 'marked once – never twice');
    expect(find.textContaining('IN marked at'), findsOneWidget);
  });

  testWidgets('(3.238.0) the gateway\'s 504 – nothing was kept: sent again, marked once', (t) async {
    phone(t);
    final srv = await attendance(t, (s) => s..hrPunch504 = 1);
    await punchIn(t);
    final sent = srv.hrSent.where((x) => x['action'] == 'punch').toList();
    expect([sent.length, {for (final x in sent) x['client_id']}.length, srv.hrPunches.length], [2, 1, 1]);
    expect(find.textContaining('IN marked at'), findsOneWidget);
  });

  testWidgets('(3.238.0, 3.255.0) HR busy longer than the tries: said plainly – not marked, safe on the phone; then sent by itself, marked ONCE', (t) async {
    phone(t);
    final srv = await attendance(t, (s) => s..hrPunch504 = 6);
    await punchIn(t);
    final sent = srv.hrSent.where((x) => x['action'] == 'punch').toList();
    expect(sent.length, greaterThanOrEqualTo(kPunchTries + 1));
    expect(srv.hrPunches, isEmpty);
    expect(find.textContaining('IN marked at'), findsNothing);
    expect(find.byKey(const Key('att-kept-in')), findsOneWidget, reason: 'before 3.255.0 it was thrown away here');
    for (var i = 0; i < 40 && srv.hrPunches.isEmpty; i++) {
      await net(t, 3000);
    }
    expect(srv.hrPunches.length, 1);
    expect({for (final x in srv.hrSent.where((x) => x['action'] == 'punch')) x['client_id']}.length, 1, reason: 'the SAME punch number every time');
  });

  testWidgets('(3.238.0) a refusal is not sent again', (t) async {
    phone(t);
    // (a refusal the app cannot know before it sends: Lion's papers stop IN / OUT – 403 "docs")
    final srv = await attendance(t, (s) => s..hrDocStop = {'stop': true, 'en': 'IN / OUT is stopped: upload your Aadhaar.', 'mr': 'IN / OUT थांबले आहे: तुमचे आधार upload करा.', 'hi': 'IN / OUT रुका है: अपना आधार upload करें।', 'papers': ['Aadhaar']});
    await punchIn(t);
    expect(srv.hrSent.where((x) => x['action'] == 'punch').length, 1, reason: 'refused – not sent again');
    expect(srv.hrPunches, isEmpty);
  });

  // (24-12-2026 – his picture of the page left at "No network" with OUT still to mark: "asa issue yetoy check kr and reason deun fix kr")
  testWidgets('(24-12-2026) no network: said plainly, nothing marked; the network back – the page reads itself again, then one press marks it, once', (t) async {
    phone(t);
    final srv = await attendance(t, (_) {});
    // the network goes while he is on the page; he presses
    srv.hrNet = false;
    await t.tap(find.byKey(const Key('att-punch')));
    for (var i = 0; i < 24 && find.byKey(const Key('att-offline')).evaluate().isEmpty; i++) {
      await net(t, 1500);
    }
    for (var i = 0; i < 24 && find.byKey(const Key('att-wait')).evaluate().isNotEmpty; i++) {
      await net(t, 1500);
    }
    expect(find.byKey(const Key('att-offline')), findsOneWidget);
    expect(find.textContaining('No network on this phone'), findsOneWidget);
    expect(srv.hrPunches, isEmpty, reason: 'no network = no punch');
    // back: nothing pressed, nothing pulled down
    srv.hrNet = true;
    for (var i = 0; i < 20 && find.byKey(const Key('att-offline')).evaluate().isNotEmpty; i++) {
      await net(t, 3000);
    }
    expect(find.byKey(const Key('att-offline')), findsNothing, reason: 'the page read itself again');
    expect(srv.hrPunches, isEmpty, reason: 'never marked by itself – his own press');
    await punchIn(t);
    expect(srv.hrPunches.length, 1);
    expect(find.textContaining('IN marked at'), findsOneWidget);
  });

  testWidgets('(24-12-2026) pressed again while there is still no network: said before any selfie is taken; the bar says what is going on', (t) async {
    phone(t);
    final srv = await attendance(t, (_) {});
    var selfies = 0;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async {
      selfies++;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return jpg;
    };
    Future<void> press({bool waits = false}) async {
      await t.ensureVisible(find.byKey(const Key('att-punch')));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(const Key('att-punch')));
      await t.tap(find.byKey(const Key('att-punch')));
      await t.pump();
      if (waits) {
        await t.pump(const Duration(milliseconds: 100));
        expect(find.byKey(const Key('att-wait')), findsOneWidget, reason: 'what is going on is said on the bar');
      }
      for (var i = 0; i < 24 && find.byKey(const Key('att-wait')).evaluate().isNotEmpty; i++) {
        await net(t, 1500);
      }
    }

    srv.hrNet = false;
    await press(waits: true);
    expect(selfies, 1, reason: 'the first press did not know it yet');
    await press();
    expect(selfies, 1, reason: 'known: no selfie for nothing');
    expect(find.textContaining('Switch on mobile data or Wi-Fi'), findsWidgets);
    // back, and he presses at once: his day is read, the selfie, the punch – marked once
    srv.hrNet = true;
    await punchIn(t);
    expect([selfies, srv.hrPunches.length], [2, 1]);
  });

  Future<FakeServer> home(WidgetTester t, {required bool knows}) async {
    hrNoHome = false;
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrHome = knows;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return srv;
  }

  testWidgets('(3.238.0) HR Home: its parts in ONE request (myHome) – no request a part', (t) async {
    phone(t);
    final srv = await home(t, knows: true);
    final h = srv.hrSent.where((x) => x['action'] == 'myHome').toList();
    expect(h.length, greaterThanOrEqualTo(1));
    expect([for (final c in h.first['calls'] as List) '${(c as Map)['action']}'], ['myMonth', 'myLeave', 'myRegs', 'myHr', 'teamRegs', 'myQuick', 'myDocState']);
    for (final a in ['myMonth', 'myLeave', 'myRegs', 'myHr', 'myDocState']) {
      expect(srv.hrSent.where((x) => x['action'] == a).length, 0, reason: '$a: not asked by itself');
    }
  });

  testWidgets('(3.238.0) an HR server of before: myHome refused once, then one request a part – as before', (t) async {
    phone(t);
    final srv = await home(t, knows: false);
    expect(srv.hrSent.where((x) => x['action'] == 'myHome').length, 1, reason: 'asked once – then not again');
    for (final a in ['myMonth', 'myLeave', 'myRegs', 'myHr']) {
      expect(srv.hrSent.where((x) => x['action'] == a).length, greaterThanOrEqualTo(1), reason: a);
    }
    expect(hrNoHome, true);
  });

  // his words of 23-12-2026: "app chalu kel kel quick actions ani salry slip as adkun mg yete qick lagech optiuion disat nahit yar te pn fix kr"
  testWidgets('(3.246.0) opened again: the Quick actions stand at once, without old counts, while the server is still asked; his salary and Home are asked beside his day', (t) async {
    phone(t);
    hrNoHome = false;
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrHome = true
      ..hrQuick = {'approvals': {'ok': true, 'may': true, 'count': 5}, 'onboarding': {'ok': true, 'may': false, 'count': 0}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 0}};
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(key: const Key('first'), session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('hq-appr'), skipOffstage: false), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('hq-appr-n'), skipOffstage: false)).data, '5');
    // opened again; the server does not answer yet – and Approvals was taken away from him meanwhile
    srv.hrQuick = {...srv.hrQuick!, 'approvals': {'ok': true, 'may': false, 'count': 0}};
    final hold = Completer<void>();
    srv.hrHold = ({'myAttend', 'myHome'}, hold);
    srv.hrSent.clear();
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(RclApp(key: const Key('second'), session: s));
    await net(t);
    expect(find.byKey(const Key('hq-appr'), skipOffstage: false), findsOneWidget, reason: 'at once – not after the server');
    expect(find.byKey(const Key('hq-req'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('hh-slip'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('hq-appr-n'), skipOffstage: false), findsNothing, reason: 'an old count is never shown');
    expect(srv.hrSent.any((x) => x['action'] == 'myHome'), true, reason: 'asked beside his day, which has not answered');
    hold.complete();
    await net(t);
    await net(t);
    expect(find.byKey(const Key('hq-appr'), skipOffstage: false), findsNothing, reason: 'taken away: hidden at the server\'s word');
    expect(t.widget<Text>(find.byKey(const Key('hq-req-n'), skipOffstage: false)).data, '1');
  });
}
