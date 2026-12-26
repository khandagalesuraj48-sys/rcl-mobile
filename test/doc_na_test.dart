// (3.231.0 – rcl-hr of 17-12-2026; his words: "employee la document upload krtana not available ch option de jene kru ekhade kade nasel tr
// not available disel web and app war"; his answers: every paper but Aadhaar, Bank and the Photo – it counts at once, HR may ask him to upload
// it) My documents: under a paper to verify that the server allows (`allow_na`) "Not available" – asked first with his reason (myDocNa); it
// moves under "Verified · Not available" with his words and Undo; Aadhaar, the bank paper and the photo never have it; the HR office's own
// "Not applicable" has no Undo; an HR server of before (no allow_na): as before. (3.234.0) "Not available" also under "You can also add".
// Made-up data. Pictures: s231_docs_na, s231_docs_na_done, s234_docs_also_na.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, pics, settle;

void main() {
  setUpAll(loadFonts);

  Future<FakeServer> open(WidgetTester t, {void Function(FakeServer)? before}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true;
    before?.call(srv);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    if (find.byKey(const Key('gps-on')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('gps-on')));
      await net(t);
    }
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

  Future<void> docs(WidgetTester t) async {
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-docs');
    expect(find.byKey(const Key('docs-page')), findsOneWidget);
  }

  String text(WidgetTester t, String key) {
    final w = t.widget(find.byKey(Key(key)));
    return w is RichText ? w.text.toPlainText() : w is Text ? (w.data ?? w.textSpan?.toPlainText() ?? '') : '';
  }

  testWidgets('"Not available" under PAN (never Aadhaar, bank, photo) → asked with his reason → under "Verified · Not available" with his words; Undo brings it back', (t) async {
    final srv = await open(t);
    await docs(t);
    expect(find.byKey(const Key('doc-na-pan')), findsOneWidget, reason: 'PAN may be "Not available"');
    for (final k in ['aadhaar', 'bank_passbook', 'photo']) {
      expect(find.byKey(Key('doc-na-$k')), findsNothing, reason: '$k – never');
    }
    // asked first; Back sends nothing
    await tapKey(t, 'doc-na-pan');
    expect(find.text('You don\'t have this?'), findsOneWidget);
    expect(find.textContaining('PAN card will be marked "Not available". HR will see this'), findsOneWidget);
    await t.tap(find.byKey(const Key('doc-na-back')));
    await net(t);
    expect(srv.hrSent.where((x) => x['action'] == 'myDocNa'), isEmpty, reason: 'Back: nothing sent');
    await tapKey(t, 'doc-na-pan');
    await t.enterText(find.byKey(const Key('doc-na-reason')), 'I never had a PAN card');
    await t.tap(find.byKey(const Key('doc-na-ok')));
    await net(t);
    final sent = srv.hrSent.lastWhere((x) => x['action'] == 'myDocNa');
    expect([sent['kind'], sent['na'], sent['reason'], sent.containsKey('id')], ['pan', true, 'I never had a PAN card', false], reason: 'his reason; no employee id – the server knows who he is');
    // (3.253.0) PAN: the one month, taken away only by his OK
    await settle(t, 400);
    expect(find.byKey(const Key('pan-month')), findsOneWidget, reason: 'the month is said at once');
    expect(find.text('26-01-2027'), findsOneWidget);
    await t.tap(find.byKey(const Key('pan-month-ok')));
    await settle(t, 2500);
    expect(find.byKey(const Key('doc-na-pan')), findsNothing, reason: 'no longer to verify');
    expect(text(t, 'doc-ok-pan'), 'Not available');
    expect(text(t, 'doc-na-note-pan'), '“I never had a PAN card”');
    expect(find.descendant(of: find.byKey(const Key('doc-na-until-pan')), matching: find.text('Give it by 26-01-2027')), findsOneWidget, reason: 'the last day stands under it');
    expect(find.byKey(const Key('doc-na-undo-pan')), findsOneWidget);
    expect(find.text('Verified · Not available'), findsOneWidget, reason: 'the section says it');
    expect(t.widget<Text>(find.byKey(const Key('docs-todo-n'))).data, '3');
    expect(t.widget<Text>(find.byKey(const Key('docs-sum-title'))).data, '1 of 4 verified', reason: 'it counts as done');
    // Undo: to verify again
    await tapKey(t, 'doc-na-undo-pan');
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'myDocNa')['na'], false);
    expect(find.byKey(const Key('doc-na-pan')), findsOneWidget, reason: 'back to "To verify"');
    expect(find.byKey(const Key('doc-na-undo-pan')), findsNothing);
    expect(t.widget<Text>(find.byKey(const Key('docs-todo-n'))).data, '4');
  });

  testWidgets('the HR office\'s own "Not applicable": no Undo; a paper with a file has no "Not available"; an HR server of before: no button', (t) async {
    final srv = await open(t, before: (s) {
      s.hrDocNa['education'] = 'Not needed for his work';
      s.hrDocNaOffice.add('education');
      s.hrDocs.add({'id': 'd-photo', 'kind': 'photo', 'status': 'submitted', 'mime': 'image/jpeg', 'created_at': '2026-10-10T05:00:00Z'});
    });
    await docs(t);
    expect(text(t, 'doc-ok-education'), 'Not applicable', reason: 'the office\'s – as before');
    expect(find.byKey(const Key('doc-na-undo-education')), findsNothing, reason: 'not his to take back');
    expect(find.byKey(const Key('doc-na-note-education')), findsNothing);
    expect(find.text('Verified · Not available'), findsNothing, reason: 'nothing of his is "Not available"');
    expect(find.byKey(const Key('doc-na-pan')), findsOneWidget);
    await t.pageBack();
    await net(t);
    srv.hrNaOld = true;
    await tapKey(t, 'me-docs');
    expect(find.byKey(const Key('doc-na-pan')), findsNothing, reason: 'an HR server of before: as before');
    expect(find.byKey(const Key('doc-verify-pan')), findsOneWidget);
  });

  testWidgets('(3.234.0) "You can also add": "Not available" there too – marked, it stands under Verified with Undo', (t) async {
    final srv = await open(t);
    await docs(t);
    expect(find.byKey(const Key('doc-add-other')), findsOneWidget, reason: '"Other document" is under "You can also add"');
    await tapKey(t, 'doc-na-other');
    expect(find.byKey(const Key('doc-na-reason')), findsOneWidget, reason: 'asked first with his reason');
    await t.enterText(find.byKey(const Key('doc-na-reason')), 'I have no other paper');
    await t.tap(find.byKey(const Key('doc-na-ok')));
    await net(t);
    expect(srv.hrDocNa['other'], 'I have no other paper', reason: 'myDocNa sent with his reason');
    expect(find.byKey(const Key('doc-add-other')), findsNothing, reason: 'no longer under "You can also add"');
    if (find.byKey(const Key('doc-na-undo-other')).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(const Key('doc-na-undo-other')), 250, scrollable: find.byType(Scrollable).first);
    expect(text(t, 'doc-na-note-other'), '“I have no other paper”');
    await tapKey(t, 'doc-na-undo-other');
    expect(srv.hrDocNa.containsKey('other'), isFalse, reason: 'Undo');
    expect(find.byKey(const Key('doc-add-other')), findsOneWidget, reason: 'back under "You can also add"');
  });

  testWidgets('(picture, 3.234.0) "You can also add" with "Not available"', (t) async {
    await open(t);
    await docs(t);
    await t.scrollUntilVisible(find.byKey(const Key('doc-add-other')), 250, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s234_docs_also_na.png'));
  }, tags: ['golden']);

  testWidgets('(picture) To verify with "Not available"', (t) async {
    await open(t);
    await docs(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s231_docs_na.png'));
  }, tags: ['golden']);

  testWidgets('(picture) PAN "Not available" with his words and Undo', (t) async {
    await open(t, before: (s) => s.hrDocNa['pan'] = 'I never had a PAN card');
    await docs(t);
    await t.scrollUntilVisible(find.byKey(const Key('doc-na-undo-pan')), 250, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s231_docs_na_done.png'));
  }, tags: ['golden']);
}
