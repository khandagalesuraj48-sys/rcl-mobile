// (3.262.1 – his order of 28-12-2026 "PRIORITY 0 — Attendance Hotfix": "Never delete a pending punch due to temporary server, network, photo or upload errors …
// Test 10 consecutive HTTP 500 errors, app restart, camera-off network interruption and lost response after HR commit. Recovery must produce exactly one HR record
// with the original time.") THE WHOLE APP, from his press to HR's record: nobody presses a second time. (core/attend_send.dart's own rules: attend_send_test.dart;
// the same against HR's real server code: rcl-hr test/rig/punch_recovery.js.)
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/attend_send.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show attendSelfieForTest;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show attPage, clearOfBar, loadFonts, net, ready, settle;

void main() {
  setUpAll(loadFonts);

  late FakeAttendKit kit;
  var selfies = 0;

  Future<void> open(WidgetTester t, FakeServer srv) async {
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await attPage(t);
  }

  Future<FakeServer> start(WidgetTester t, void Function(FakeServer) set) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    kit = FakeAttendKit();
    AttendKit.kit = kit;
    selfies = 0;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async {
      selfies++;
      return jpg;
    };
    addTearDown(() {
      t.view.reset();
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()..hrSite = true;
    set(srv);
    await open(t, srv);
    return srv;
  }

  Future<void> press(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('att-punch')));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(const Key('att-punch')));
    await t.tap(find.byKey(const Key('att-punch')));
    await t.pump();
  }

  /// the app is closed (everything it remembered is gone) and opened again; the phone's files stay; his clock went on
  Future<void> reopen(WidgetTester t, FakeServer srv, {int minutes = 3}) async {
    await t.pumpWidget(const SizedBox());
    await t.pump();
    AttendSender.going.clear();
    AttendSync.i = AttendSync();
    kit.clock += minutes * 60000;
    kit.counter = kit.counter! + minutes * 60000;
    await open(t, srv);
  }

  Future<void> until(WidgetTester t, bool Function() ok, {int max = 80, int step = 8000}) async {
    for (var i = 0; i < max && !ok(); i++) {
      await net(t, step);
    }
    if (step > 2000) await net(t);
  }

  List<Map> sent(FakeServer srv) => [for (final x in srv.hrSent) if (x['action'] == 'punch') x];
  Iterable<String> onPhone() => kit.files.keys.where((k) => k.contains('_q_'));
  final pressed = DateTime.fromMillisecondsSinceEpoch(FakeAttendKit().clock, isUtc: true).toIso8601String();

  /// exactly one record of HR, with the number and the moment of his ONE press; nothing left on the phone; nothing said to be refused
  void once(FakeServer srv, {String? at}) {
    expect(srv.hrPunches.length, 1);
    expect({for (final x in sent(srv)) x['client_id']}, {srv.hrPunches.single['client_id']}, reason: 'the SAME punch every time');
    expect({for (final x in sent(srv)) x['at_device']}, {pressed}, reason: 'the time of his press');
    if (at != null) expect(srv.hrPunches.single['at'], at);
    expect(onPhone(), isEmpty);
    expect(find.textContaining('was not taken'), findsNothing);
  }

  testWidgets('HR answers HTTP 500 ten times, the app is closed and opened again in between: then HR has it once, with the time of his press', (t) async {
    final srv = await start(t, (s) => s.hrPunch500 = 10);
    await press(t);
    await until(t, () => srv.hrPunch500 <= 7);
    expect(find.byKey(const Key('att-kept-in')), findsOneWidget);
    expect(find.textContaining('IN marked at'), findsNothing);
    expect(onPhone().length, 2, reason: 'the punch and its photo');
    await reopen(t, srv);
    await until(t, () => srv.hrPunch500 <= 3);
    expect([srv.hrPunches.length, onPhone().length], [0, 2]);
    await reopen(t, srv);
    await until(t, () => srv.hrPunches.isNotEmpty);
    expect(srv.hrPunch500, 0);
    expect(sent(srv).length, 11);
    once(srv, at: pressed);
    expect(selfies, 1, reason: 'he pressed once');
  });

  testWidgets('the photo\'s place fails again and again: the punch and its photo stay – then both go', (t) async {
    final srv = await start(t, (s) => s.hrPhoto500 = 40);
    await press(t);
    await until(t, () => srv.hrPhoto500 <= 20);
    await reopen(t, srv);
    expect(onPhone().length, 2);
    await until(t, () => srv.hrPunches.isNotEmpty);
    once(srv, at: pressed);
    expect(srv.hrPhotos.length, 1);
  });

  testWidgets('HR does not answer at all when the app is opened again (his day cannot be read): the punch is shown as waiting and goes by itself', (t) async {
    final srv = await start(t, (s) => s.hrPunch500 = 1);
    await press(t);
    await until(t, () => onPhone().isNotEmpty && srv.hrPunch500 == 0, max: 3);
    srv.hrDown = true;
    await reopen(t, srv);
    await net(t, 90000);
    expect([srv.hrPunches.length, onPhone().length], [0, 2]);
    srv.hrDown = false;
    await until(t, () => srv.hrPunches.isNotEmpty);
    once(srv, at: pressed);
  });

  testWidgets('a gateway\'s 404 in place of HR: not taken for a refusal', (t) async {
    final srv = await start(t, (s) => s.hrPunch500 = 1);
    await press(t);
    await until(t, () => onPhone().isNotEmpty && srv.hrPunch500 == 0, max: 3);
    srv.hrPage = 404;
    await net(t, 90000);
    await net(t, 90000);
    expect(onPhone().length, 2);
    srv.hrPage = 0;
    await until(t, () => srv.hrPunches.isNotEmpty);
    once(srv, at: pressed);
  });

  testWidgets('his camera is switched off and the network is cut on the way: kept, the app opened again – HR has it once, no photo asked of him', (t) async {
    final srv = await start(t, (s) => s
      ..hrCamOff = {'from': '2026-10-14', 'to': '2026-10-20'}
      ..hrPunchCut = 4);
    await press(t);
    await until(t, () => find.textContaining('NOT marked yet').evaluate().isNotEmpty, max: 30, step: 600);
    expect(find.textContaining('NOT marked yet'), findsOneWidget);
    expect(onPhone().length, 1, reason: 'the punch – it has no photo');
    srv.hrNet = false;
    await reopen(t, srv);
    await net(t, 60000);
    expect(onPhone().length, 1);
    srv.hrNet = true;
    await until(t, () => srv.hrPunches.isNotEmpty);
    once(srv, at: pressed);
    expect([selfies, srv.hrPhotos.length], [0, 0]);
  });

  for (final cam in [true, false]) {
    testWidgets('HR saved it and its answer was lost${cam ? '' : ' (camera off)'}: sent again with the same number – one record, never a second', (t) async {
      final srv = await start(t, (s) {
        s.hrPunchLost = 4;
        if (!cam) s.hrCamOff = {'from': '2026-10-14', 'to': '2026-10-20'};
      });
      await press(t);
      await until(t, () => find.textContaining('NOT marked yet').evaluate().isNotEmpty, max: 30, step: 600);
      expect(onPhone(), isNotEmpty, reason: 'HR did not confirm it: it stays');
      await reopen(t, srv);
      await until(t, () => onPhone().isEmpty);
      once(srv);
      expect(srv.hrPunches.single['offline'], false, reason: 'the first one, with HR\'s own clock');
      expect(find.byKey(const Key('att-kept-in')), findsNothing);
    });
  }

  testWidgets('a rule of HR refuses what waited: it leaves, and why is on the page also after the app was opened again', (t) async {
    final srv = await start(t, (s) => s.hrPunch500 = 1);
    await press(t);
    await until(t, () => onPhone().isNotEmpty && srv.hrPunch500 == 0, max: 3);
    srv.hrBound = 'another-phone';
    await until(t, () => onPhone().isEmpty);
    expect(srv.hrPunches, isEmpty);
    await reopen(t, srv);
    expect(find.textContaining('tied to another phone', skipOffstage: false), findsWidgets);
    expect(find.textContaining('A punch kept on the phone was not taken: IN 10:30', skipOffstage: false), findsOneWidget);
  });
}
