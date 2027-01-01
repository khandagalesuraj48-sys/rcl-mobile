// (3.274.0 – his words of 01-01-2027: "Can't see the message and ask question back to the person") ASK on every request, against the test server (rcl-hr step 56): a bank change on a workflow – the bank of its IFSC in
// red, Ask → wfDecide back; My Requests – the question about his bank change answered; Approvals – a question about a new employee answered; an HR server of before – nothing of it. Made-up people.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show HrAsk;
import 'package:rcl_mobile/screens/hr_office.dart' show ApprovalsScreen;
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk;
import 'package:rcl_mobile/screens/my_requests.dart' show MyRequestsScreen;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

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

  Future<(FakeServer, HrAsk)> start(WidgetTester t, void Function(FakeServer) set) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrTeam = 1;
    set(srv);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    // the screens' own HR door, as the app gives it to them
    final HrAsk ask = (body) => hrAsk(s, body);
    return (srv, ask);
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await net(t);
  }

  Future<void> open(WidgetTester t, Widget page) async {
    Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(page)).ignore();
    await net(t);
    await net(t);
  }

  Map<String, dynamic> q(String kind, String title, String text) => {'kind': kind, 'id': '7', 'title': title, 'text': text, 'ask': {'name': 'Sujit Mule', 'note': 'Is the passbook his?', 'at': '2026-10-14T05:00:00.000Z'},
        'talk': [{'who': 'asked', 'name': 'Sujit Mule', 'note': 'Is the passbook his?', 'at': '2026-10-14T05:00:00.000Z'}]};

  testWidgets('(3.274.0) Approvals: a bank change – the IFSC of another bank in red, Ask; a question about a new employee answered on top', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv
      ..hrAsks = [q('new_employee', 'New employee', 'Asha Jadhav'), q('bank', 'Bank change', 'account XXXX5678')]
      ..hrWfRows = [{'kind': 'bank', 'ref': '7', 'what': 'Bank change', 'name': 'Amit Pawar', 'code': 'E00031', 'text': 'ICICI Bank · account XXXX5678', 'step': 0, 'of': 1, 'chain': [{'name': 'Sujit Mule', 'here': true}], 'back': true, 'bank_right': 'Bank of Baroda'}]);
    await open(t, ApprovalsScreen(ask: ask));
    expect(find.byKey(const Key('asks-for-me')), findsOneWidget);
    expect(find.textContaining('Asha Jadhav'), findsOneWidget);
    expect(find.textContaining('account XXXX5678'), findsOneWidget, reason: 'his own bank question is in My Requests, not here');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s274_ask_approvals.png'));
    await t.enterText(find.byKey(const Key('answer-box')), 'Yes, seen today.');
    await tapKey(t, 'answer-send');
    expect(srv.hrAnswers.single, {'kind': 'new_employee', 'id': '7', 'text': 'Yes, seen today.'});
    expect(find.byKey(const Key('asks-for-me')), findsNothing);
    expect(find.byKey(const Key('wf-ifsc-bank:7')), findsOneWidget);
    expect(find.byKey(const Key('wf-back-bank:7')), findsOneWidget, reason: 'Ask');
    await t.pump(const Duration(seconds: 5));
  }, tags: 'golden');

  testWidgets('(3.274.0) My Requests: the question about his bank change – answered; an HR server of before: nothing', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrAsks = [q('bank', 'Bank change', 'account XXXX5678'), q('new_employee', 'New employee', 'Asha Jadhav')]);
    await open(t, MyRequestsScreen(ask: ask));
    expect(find.textContaining('account XXXX5678'), findsOneWidget);
    expect(find.textContaining('Asha Jadhav'), findsNothing);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s274_ask_requests.png'));
    await t.enterText(find.byKey(const Key('answer-box')), 'Yes, it is mine.');
    await tapKey(t, 'answer-send');
    expect(srv.hrAnswers.single['text'], 'Yes, it is mine.');
    expect(find.byKey(const Key('asks-for-me')), findsNothing);
    await t.pump(const Duration(seconds: 5));
  }, tags: 'golden');
}
