// (3.205.0 – rcl-hr lib/paperstime.js, 10-12-2026; his words: "mi to on krel but to saktiicha nasel to pop up close krta yeil … ji mi set krel
// mg te all aso ki specifici user sathi"; "je document nhiye tech show krel uploaded and verified documnet upload list mdhe nasel") where the
// HR office set a time to upload the papers, the app opens with a sheet that can be closed ("Later"): ONLY what is still to upload, the days
// left, "Upload now"; the app behind it is open (never the gate). After the last date it says IN / OUT is stopped – it still closes. Without a
// time: the gate of before. Made-up data. Pictures: s205_papers_time, s205_papers_over (tag golden).
// (3.253.0 – 26-12-2026) "Not available" in the sheet for the papers the server allows.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, net, pics, settle;

void main() {
  setUpAll(loadFonts);

  Future<FakeServer> open(WidgetTester t, Map<String, dynamic>? time, {bool old = false}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrGate = true
      ..hrNaOld = old
      ..hrGateTime = time;
    // his Aadhaar is uploaded and his licence "not available" – they are not listed
    srv.hrDocs.add({'id': 'd-aadhaar', 'kind': 'aadhaar', 'status': 'submitted', 'mime': 'image/jpeg', 'created_at': '2026-10-10T05:00:00Z'});
    srv.hrDocNa['licence'] = 'I have no licence';
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return srv;
  }

  testWidgets('inside the time: the sheet over the open app – only what is still to upload, 5 days left; "Later" closes it', (t) async {
    await open(t, {'last': '2026-10-19', 'left': 5, 'over': false, 'own': false});
    expect(find.byKey(const Key('pt-sheet')), findsOneWidget);
    expect(find.byKey(const Key('dg-submit')), findsNothing, reason: 'the gate of before never holds the app when a time is set');
    for (final k in ['pan', 'bank_passbook', 'education']) {
      expect(find.byKey(Key('pt-todo-$k')), findsOneWidget, reason: '$k is still to upload');
    }
    for (final k in ['aadhaar', 'licence']) {
      expect(find.byKey(Key('pt-todo-$k')), findsNothing, reason: '$k is uploaded / "not available" – not listed');
    }
    expect(find.text('Still to upload (3)'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pt-count')), matching: find.text('5')), findsOneWidget);
    expect(find.text('Upload by 19-10-2026. After that your IN / OUT stops until they are uploaded.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pt-sheet')), matching: find.text('Later')), findsOneWidget);
    await t.tap(find.byKey(const Key('pt-later')));
    await settle(t, 600);
    expect(find.byKey(const Key('pt-sheet')), findsNothing, reason: '"Later" closes it');
    expect(find.byKey(const Key('hr-home')), findsOneWidget, reason: 'the app is open behind it');
  });

  testWidgets('after the last date: "IN / OUT is stopped" – the sheet still closes ("Close")', (t) async {
    await open(t, {'last': '2026-10-12', 'left': 0, 'over': true, 'own': true});
    expect(find.byKey(const Key('pt-sheet')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pt-sheet')), matching: find.text('IN / OUT is stopped')), findsOneWidget);
    expect(find.text('The last date was 12-10-2026.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pt-sheet')), matching: find.text('Close')), findsOneWidget);
    await t.tap(find.byKey(const Key('pt-later')));
    await settle(t, 600);
    expect(find.byKey(const Key('pt-sheet')), findsNothing);
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
  });

  testWidgets('(3.253.0) "Not available" in the sheet: the ones the server allows – with his reason, marked at once; never the bank paper; nothing left = the sheet closes', (t) async {
    final srv = await open(t, {'last': '2026-10-12', 'left': 0, 'over': true, 'own': false});
    expect(find.byKey(const Key('pt-na-pan')), findsOneWidget);
    expect(find.byKey(const Key('pt-na-education')), findsOneWidget);
    expect(find.byKey(const Key('pt-na-bank_passbook')), findsNothing, reason: 'the bank paper is never "Not available"');
    // Back: nothing is sent
    await t.tap(find.byKey(const Key('pt-na-pan')));
    await settle(t, 400);
    await t.tap(find.byKey(const Key('doc-na-back')));
    await settle(t, 400);
    expect(srv.hrDocNa.containsKey('pan'), isFalse);
    // marked with his reason: it leaves the list, the sheet stays for the others
    await t.tap(find.byKey(const Key('pt-na-pan')));
    await settle(t, 400);
    await t.enterText(find.byKey(const Key('doc-na-reason')), 'applied for');
    await t.tap(find.byKey(const Key('doc-na-ok')));
    await settle(t, 400);
    await net(t);
    await settle(t, 400);
    expect(srv.hrDocNa['pan'], 'applied for');
    // PAN: the pop-up – one month, the last day; only his OK takes it away
    expect(find.byKey(const Key('pan-month')), findsOneWidget);
    expect(find.text('26-01-2027'), findsOneWidget);
    expect(find.textContaining('is not offered again and your IN / OUT stops'), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await settle(t, 400);
    expect(find.byKey(const Key('pan-month')), findsOneWidget, reason: 'a touch outside does not close it');
    await t.tap(find.byKey(const Key('pan-month-ok')));
    await settle(t, 400);
    await net(t);
    await settle(t, 400);
    expect(find.byKey(const Key('pan-month')), findsNothing);
    expect(find.byKey(const Key('pt-todo-pan')), findsNothing);
    expect(find.text('Still to upload (2)'), findsOneWidget);
    // his bank paper is there meanwhile; the last one marked – nothing left: the sheet closes and the app is open
    srv.hrDocs.add({'id': 'd-bank', 'kind': 'bank_passbook', 'status': 'submitted', 'mime': 'image/jpeg', 'created_at': '2026-10-10T05:00:00Z'});
    await t.tap(find.byKey(const Key('pt-na-education')));
    await settle(t, 400);
    await t.tap(find.byKey(const Key('doc-na-ok')));
    await settle(t, 400);
    await net(t);
    await settle(t, 700);
    expect(find.byKey(const Key('pan-month')), findsNothing, reason: 'only PAN has a month');
    expect(srv.hrDocNa.containsKey('education'), isTrue);
    expect(find.byKey(const Key('pt-sheet')), findsNothing);
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
  });

  testWidgets('(3.253.0) an HR server of before (no allow_na): the sheet as before – no "Not available"', (t) async {
    await open(t, {'last': '2026-10-19', 'left': 5, 'over': false, 'own': false}, old: true);
    expect(find.byKey(const Key('pt-todo-pan')), findsOneWidget);
    expect(find.byKey(const Key('pt-na-pan')), findsNothing);
  });

  testWidgets('(picture) inside the time', (t) async {
    await open(t, {'last': '2026-10-19', 'left': 5, 'over': false, 'own': false});
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s205_papers_time.png'));
  }, tags: ['golden']);

  testWidgets('(picture, 3.253.0) PAN marked "Not available": the one month', (t) async {
    await open(t, {'last': '2026-10-12', 'left': 0, 'over': true, 'own': false});
    await t.tap(find.byKey(const Key('pt-na-pan')));
    await settle(t, 400);
    await t.tap(find.byKey(const Key('doc-na-ok')));
    await settle(t, 400);
    await net(t);
    await pics(t);
    await settle(t, 400);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s253_pan_month.png'));
  }, tags: ['golden']);

  testWidgets('(picture) after the last date', (t) async {
    await open(t, {'last': '2026-10-12', 'left': 0, 'over': true, 'own': true});
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s205_papers_over.png'));
  }, tags: ['golden']);

  testWidgets('no time set: the gate of before holds the app (as before)', (t) async {
    await open(t, null);
    expect(find.byKey(const Key('pt-sheet')), findsNothing);
    expect(find.byKey(const Key('dg-submit')), findsOneWidget);
  });
}
