// (3.227.0 – his words of 16-12-2026 with a picture of HR Home's "Cannot be marked": "jya jya user la sign in sathi punch in out option nahiye jewa he
// press krtil tyanch ky pending aahe tyana te fill krun submit krta yaw jene krun swatach punch in out te chalu swata karu shaktil … urgent fix haway")
// his record not complete: Home's grey circle pressed (and the Attendance page's "Complete it now") asks what is missing – his date of birth; a missing
// mobile / e-mail is his sign-in's, nothing typed – Submit, and the circle says PUNCH IN. A server of before: as before. Pictures: t227_* (tag golden).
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

  Future<FakeServer> start(WidgetTester t, {List<String>? missing = const ['dob']}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrMay = false
      ..hrMissing = missing == null ? null : List.of(missing);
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

  // the calendar opens on the years: a year, the 15th, OK
  Future<String> chooseBirth(WidgetTester t) async {
    final y = DateTime.now().year - 25;
    await t.tap(find.byKey(const Key('rf-dob')));
    await settle(t, 600);
    Finder inPicker(String x) => find.descendant(of: find.byType(DatePickerDialog), matching: find.text(x));
    await t.tap(inPicker('$y'));
    await settle(t, 600);
    await t.tap(inPicker('15'));
    await settle(t, 300);
    await t.tap(inPicker('OK'));
    await settle(t, 600);
    return '$y-01-15';
  }

  testWidgets('(3.227.0) Home: "Cannot be marked" pressed – what is missing, his date of birth, Submit – the circle says PUNCH IN', (t) async {
    phone(t);
    final srv = await start(t);
    expect(find.text('Attendance not allowed'), findsOneWidget);
    expect(find.text('Tap to fill details'), findsOneWidget, reason: 'the circle says it can be pressed');
    await tapKey(t, 'hh-slide');
    expect(find.byKey(const Key('rf-sheet')), findsOneWidget, reason: 'the circle opens the sheet – not the Attendance page');
    expect(find.text('Missing: Date of birth'), findsOneWidget);
    expect(find.byKey(const Key('rf-contact')), findsNothing, reason: 'his mobile / e-mail are there');
    await t.tap(find.byKey(const Key('rf-save')));
    await settle(t, 300);
    expect(find.text('Please select your date of birth.'), findsOneWidget);
    expect(srv.hrRecordSaved, isEmpty, reason: 'nothing sent without the date');
    final dob = await chooseBirth(t);
    expect(find.text('${dob.substring(8)}-${dob.substring(5, 7)}-${dob.substring(0, 4)}'), findsOneWidget, reason: 'the date chosen, as DD-MM-YYYY');
    await t.tap(find.byKey(const Key('rf-save')));
    await net(t);
    expect(srv.hrRecordSaved.single['dob'], dob);
    expect(find.byKey(const Key('rf-sheet')), findsNothing, reason: 'the sheet closed');
    expect(find.text('Saved'), findsOneWidget);
    await settle(t, 3000);
    await net(t);
    expect(find.text('Attendance not allowed'), findsNothing);
    expect(find.text('Not marked yet'), findsOneWidget, reason: 'his day read again – he may punch in');
    expect(find.text('PUNCH IN'), findsOneWidget);
  });

  // the marking page (opened from Home's circle while it can mark, or from the strip of a person with other modules)
  Future<void> markingPage(WidgetTester t) async {
    unawaited(Navigator.of(t.element(find.byKey(const Key('hh-hero')))).push(MaterialPageRoute<void>(builder: (_) => const AttendanceScreen())));
    await net(t);
    await net(t);
  }

  testWidgets('(3.227.0) the marking page: the red line says what is missing, "Complete it now"; Cancel sends nothing', (t) async {
    phone(t);
    final srv = await start(t);
    await markingPage(t);
    expect(find.textContaining('missing: Date of birth'), findsOneWidget);
    await tapKey(t, 'att-complete');
    expect(find.byKey(const Key('rf-sheet')), findsOneWidget);
    await t.tap(find.byKey(const Key('rf-cancel')));
    await settle(t, 600);
    expect(find.byKey(const Key('rf-sheet')), findsNothing);
    expect(srv.hrRecordSaved, isEmpty);
    await tapKey(t, 'att-complete');
    await chooseBirth(t);
    await t.tap(find.byKey(const Key('rf-save')));
    await net(t);
    await settle(t, 3000);
    await net(t);
    expect(srv.hrRecordSaved, hasLength(1));
    expect(find.byKey(const Key('att-complete')), findsNothing, reason: 'his record is complete – the red line is gone');
    expect(find.byKey(const Key('att-incomplete')), findsNothing);
  });

  testWidgets('(3.227.0) only the contact missing: nothing to type – his sign-in\'s is added', (t) async {
    phone(t);
    final srv = await start(t, missing: const ['contact']);
    await tapKey(t, 'hh-slide');
    expect(find.text('Missing: Mobile number or e-mail'), findsOneWidget);
    expect(find.byKey(const Key('rf-dob')), findsNothing, reason: 'his date of birth is there');
    expect(find.byKey(const Key('rf-contact')), findsOneWidget);
    await t.tap(find.byKey(const Key('rf-save')));
    await net(t);
    expect(srv.hrRecordSaved.single.containsKey('dob'), isFalse);
    await settle(t, 3000);
    await net(t);
    expect(find.text('PUNCH IN'), findsOneWidget);
  });

  testWidgets('(3.227.0) a server of before (no "missing"): the circle opens Attendance; the marking page says "ask the HR office" – as before', (t) async {
    phone(t);
    final srv = await start(t, missing: null);
    expect(find.text('Open Attendance'), findsOneWidget);
    await markingPage(t);
    expect(find.textContaining('Please contact HR'), findsOneWidget);
    expect(find.byKey(const Key('att-complete')), findsNothing);
    Navigator.of(t.element(find.byKey(const Key('att-page')))).pop();
    await net(t);
    await tapKey(t, 'hh-slide');
    expect(find.byKey(const Key('rf-sheet')), findsNothing);
    expect(srv.hrRecordSaved, isEmpty);
  });

  testWidgets('(3.227.0) pictures: Home, the sheet, the Attendance page', (t) async {
    phone(t);
    await start(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t227_home_grey.png'));
    await tapKey(t, 'hh-slide');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t227_sheet.png'));
    await chooseBirth(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t227_sheet_dob.png'));
    await t.tap(find.byKey(const Key('rf-cancel')));
    await settle(t, 600);
    await markingPage(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t227_marking_page.png'));
  }, tags: ['golden']);

  testWidgets('(3.227.0) picture: only the contact missing', (t) async {
    phone(t);
    await start(t, missing: const ['contact', 'dob']);
    await tapKey(t, 'hh-slide');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t227_sheet_both.png'));
  }, tags: ['golden']);
}
