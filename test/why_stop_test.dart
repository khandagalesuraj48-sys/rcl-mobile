// (3.232.0 – his words of 17-12-2026: "ATTENDANCE SIGN IN OUT LA KAY PROBLEM AAHE KONTE DETAIL MISSING AAHE TE EMPLOYEE SWATAA FILL KREL LAGECH APP SIGN
// IN OUT CHALU"; his answer: "'HR ला कळवा' button – HR ला लगेच notification") HR Home's grey circle pressed: every reason, each with what he can do –
// his record (Fill now), another phone / no work place (Tell HR – rcl-hr myAskHr, once a day a kind). The Attendance page: Tell HR under its red lines.
// Made-up people and phones. Pictures: s232_* (tag golden).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show AttendanceScreen;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, pics, settle;

void main() {
  setUpAll(loadFonts);

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<FakeServer> start(WidgetTester t, {List<String>? missing, bool other = false, bool noPlace = false}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrMay = missing == null
      ..hrMissing = missing == null ? null : List.of(missing)
      ..hrBound = other ? 'and-old-phone-9' : '';
    if (noPlace) srv.hrPlaces = [];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return srv;
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await net(t);
  }

  testWidgets('(3.232.0) Home: the grey circle pressed – every reason with what to do; Tell HR once a day; Fill now opens his record', (t) async {
    phone(t);
    final srv = await start(t, missing: ['dob'], other: true, noPlace: true);
    expect(find.text('Cannot be marked'), findsOneWidget);
    expect(find.text('Tap – see why'), findsOneWidget, reason: 'more than his record: the circle says why');
    await tapKey(t, 'hh-slide');
    expect(find.byKey(const Key('ws-sheet')), findsOneWidget);
    expect(find.text('3 things stop it – here is what to do for each.'), findsOneWidget);
    for (final k in ['ws-record', 'ws-phone', 'ws-place']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.text('Missing: Date of birth. Fill it yourself – you can punch in at once.'), findsOneWidget);
    expect(find.textContaining('tied to another phone (Old Phone)'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s232_why_stop.png'));
    // Tell HR – the phone: the server is asked with this phone's id; the answer said
    await t.tap(find.byKey(const Key('tell-hr-phone')));
    await net(t);
    expect(srv.hrAskHr.single, {'action': 'myAskHr', 'kind': 'phone', 'device_id': 'and-test-phone-1'});
    expect(find.byKey(const Key('tell-hr-done-phone')), findsOneWidget);
    expect(find.text('HR has been told – they will put it right.'), findsOneWidget);
    // the work place: told too
    await t.ensureVisible(find.byKey(const Key('tell-hr-place')));
    await t.tap(find.byKey(const Key('tell-hr-place')));
    await net(t);
    expect(srv.hrAskHr.last['kind'], 'place');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s232_why_told.png'));
    // Fill now: the sheet closes, his record's sheet opens
    await t.ensureVisible(find.byKey(const Key('ws-fill')));
    await t.tap(find.byKey(const Key('ws-fill')));
    await settle(t, 800);
    expect(find.byKey(const Key('ws-sheet')), findsNothing);
    expect(find.byKey(const Key('rf-sheet')), findsOneWidget);
    await t.tap(find.byKey(const Key('rf-cancel')));
    await settle(t, 800);
    // pressed again the same day: HR was told already – when
    await tapKey(t, 'hh-slide');
    await t.tap(find.byKey(const Key('tell-hr-phone')));
    await net(t);
    expect(find.text('HR was told today at 10:42 AM – they will put it right.'), findsOneWidget);
    // Open Attendance
    await t.tap(find.byKey(const Key('ws-att')));
    await net(t);
    expect(find.byKey(const Key('att-month-page')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.232.0) only his record missing: the circle opens his record at once (3.227.0); nothing stops: no sheet', (t) async {
    phone(t);
    await start(t, missing: ['dob']);
    expect(find.text('Tap – fill details'), findsOneWidget);
    await tapKey(t, 'hh-slide');
    expect(find.byKey(const Key('ws-sheet')), findsNothing);
    expect(find.byKey(const Key('rf-sheet')), findsOneWidget);
  });

  testWidgets('(3.232.0) only another phone: the sheet with Tell HR; HR released it meanwhile – the server says so, nothing told', (t) async {
    phone(t);
    final srv = await start(t, other: true);
    expect(find.text('Tap – see why'), findsOneWidget);
    await tapKey(t, 'hh-slide');
    expect(find.text('One thing stops it – here is what to do.'), findsOneWidget);
    expect(find.byKey(const Key('ws-record')), findsNothing);
    expect(find.byKey(const Key('ws-place')), findsNothing);
    srv.hrBound = ''; // (released meanwhile by the HR office)
    await t.tap(find.byKey(const Key('tell-hr-phone')));
    await net(t);
    expect(find.byKey(const Key('tell-hr-err-phone')), findsOneWidget);
    expect(find.textContaining('This phone is your attendance phone now'), findsOneWidget);
    expect(srv.hrAskHr, isEmpty);
  });

  testWidgets('(3.232.0) the Attendance page: Tell HR under "tied to another phone" and "no work place"', (t) async {
    phone(t);
    final srv = await start(t, other: true, noPlace: true);
    // the marking page (opened from Home's circle while it can mark, or from the strip of a person with other modules)
    unawaited(Navigator.of(t.element(find.byKey(const Key('hh-hero')))).push(MaterialPageRoute<void>(builder: (_) => const AttendanceScreen())));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('att-other')), findsOneWidget);
    expect(find.byKey(const Key('att-noplace')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('tell-hr-place')));
    await t.tap(find.byKey(const Key('tell-hr-place')));
    await net(t);
    expect(srv.hrAskHr.single['kind'], 'place');
    expect(find.byKey(const Key('tell-hr-done-place')), findsOneWidget);
    expect(find.byKey(const Key('tell-hr-phone')), findsOneWidget, reason: 'the other one not told yet');
  });
}
