// (3.245.0, rcl-hr lib/cameraoff.js – his words of 22-12-2026: "kahi user che camera kahich chalat nahye so tyancha photo click hotch nahi … jar off kel
// tr lagech tyana fkt location wrun houn jail ha but kiti days sathi") a punch without a camera: HR switched it off – his place only, no selfie, no
// photo sent; over – the selfie as always; ended meanwhile – said, and his day is read again. And the company's own categories.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/hr_cats.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show attendSelfieForTest;
import 'package:rcl_mobile/screens/punch_look.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show attPage, clearOfBar, loadFonts, net, ready, settle;

void main() {
  setUpAll(loadFonts);
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  var selfies = 0;
  Future<FakeServer> attendance(WidgetTester t, void Function(FakeServer) set) async {
    AttendKit.kit = FakeAttendKit();
    selfies = 0;
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async {
      selfies++;
      return selfie;
    };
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
    for (var i = 0; i < 6; i++) {
      await net(t, 800);
    }
  }

  testWidgets('(3.245.0) the camera switched off by HR: marked by his place only – no selfie opened, no photo sent', (t) async {
    phone(t);
    final srv = await attendance(t, (s) => s..hrCamOff = {'from': '2026-10-14', 'to': '2026-10-20'});
    await punchIn(t);
    expect(find.textContaining('IN marked at'), findsOneWidget);
    expect(selfies, 0, reason: 'no camera');
    expect(srv.hrPhotos, isEmpty);
    expect(srv.hrSent.where((x) => x['action'] == 'selfieUrl').length, 1, reason: '(3.262.1) asked once, only to know that HR is reached – no photo goes there');
    final p = srv.hrSent.where((x) => x['action'] == 'punch').toList();
    expect(p.length, 1);
    expect(p.single['lat'], isNotNull);
  });

  testWidgets('(3.245.0) not switched off: the selfie as always', (t) async {
    phone(t);
    final srv = await attendance(t, (_) {});
    await punchIn(t);
    expect([selfies, srv.hrPhotos.length], [1, 1]);
    expect(find.textContaining('IN marked at'), findsOneWidget);
  });

  testWidgets('(3.245.0) ended by HR meanwhile: nothing marked, said, his day read again – the next press takes the selfie', (t) async {
    phone(t);
    final srv = await attendance(t, (s) => s
      ..hrCamOff = {'from': '2026-10-14', 'to': '2026-10-20'}
      ..hrCamEnded = true);
    await punchIn(t);
    expect(srv.hrPunches, isEmpty);
    expect(find.textContaining('Selfie is required again'), findsOneWidget);
    await punchIn(t);
    expect(selfies, 1);
    expect(srv.hrPunches.length, 1);
  });

  testWidgets('(3.245.0) the waiting of a one-press punch without a camera (his pictures 7 and 8)', (t) async {
    phone(t);
    for (final st in [2, 3]) {
      await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Poppins'), home: PunchWait(stage: st, kind: 'in', place: 'Site office', camOff: '25-12-2026')));
      await t.pump(const Duration(milliseconds: 900));
      expect(find.text('No selfie – camera off'), findsOneWidget);
      expect(find.text(st == 2 ? 'Selfie is not required for you' : 'Attendance is marked by location only. No photo is needed.'), findsOneWidget);
      expect(find.text(st == 2 ? 'Camera off by HR until 25-12-2026' : 'Location only · until 25-12-2026'), findsOneWidget);
      expect(t.takeException(), isNull);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s245_camoff_$st.png'));
    }
    await t.pumpWidget(const SizedBox());
  }, tags: ['golden']);

  test('(3.245.0) the categories: the four until HR says; its own list after; a switched-off one stays in a form that has it', () {
    addTearDown(HrCats.reset);
    expect(HrCats.choice().map((x) => x.$1), ['staff', 'operator', 'driver', 'labour']);
    expect([HrCats.name('gang_leader'), HrCats.name(''), HrCats.name('null')], ['Gang leader', '', ''], reason: 'a key not known: as a word');
    HrCats.take([{'key': 'staff', 'name': 'Office staff', 'on': true}, {'key': 'driver', 'name': 'Driver', 'on': false}, {'key': 'supervisor', 'name': 'Supervisor', 'on': true}]);
    expect([HrCats.name('staff'), HrCats.name('supervisor')], ['Office staff', 'Supervisor']);
    expect(HrCats.choice().map((x) => x.$1), ['staff', 'supervisor']);
    expect(HrCats.choice('driver').last, ('driver', 'Driver'));
    HrCats.take(null);
    HrCats.take(const []);
    expect(HrCats.name('supervisor'), 'Supervisor', reason: 'an answer without the list changes nothing');
  });
}
