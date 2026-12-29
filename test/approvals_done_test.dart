// (3.239.0 – his words of 18-12-2026: "app madhe approvals madhe waiting diste but approved and rejected madhe je kel te disat nahi … adhi je approved kel
// asel tr approved madhe and reject kel asel tr tyat ghe") HR → Approvals → Approved / Rejected show what HE decided, against the test server (rcl-hr
// myDecided):
//   1. Approved: the leave he verified – his decision, when, as which step, where it stands now (approved / waits for the next person), its papers;
//      a salary of the Approval Workflow he approved;
//   2. Rejected: the leave he refused with his note – nothing of "Approved" there;
//   3. an HR server of before (no myDecided): the tabs as before – the punches from outside only, no error.
// Made-up people and days.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show HrAsk;
import 'package:rcl_mobile/screens/hr_office.dart' show ApprovalsScreen;
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, settle;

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

  String textOf(WidgetTester t, String key) => (t.widget(find.byKey(Key(key))) as Text).data ?? '';

  final decided = <Map<String, dynamic>>[
    {'kind': 'salary', 'what': 'Salary', 'ref': 7, 'code': 'E00032', 'name': 'Bala Kale', 'site': 'S1', 'text': 'A month\'s salary ₹ 21,000 from 01-10-2026', 'reason': '',
      'mine': {'decision': 'approved', 'at': '2026-10-14T04:40:00.000Z', 'note': '', 'as': 'Approval'}, 'now': 'approved', 'waits': ''},
    {'kind': 'leave', 'what': 'Leave', 'ref': 41, 'code': 'E00041', 'name': 'Rahul Jadhav', 'site': 'S1', 'text': '15-10-2026 · 1 day', 'reason': 'Fever', 'employee_id': 41, 'from': '2026-10-15', 'to': '2026-10-15', 'days': 1, 'part': 'full', 'files': 1,
      'mine': {'decision': 'approved', 'at': '2026-10-13T06:15:00.000Z', 'note': '', 'as': 'Verification'}, 'now': 'pending', 'waits': 'Approval – HO HR'},
    {'kind': 'leave', 'what': 'Leave', 'ref': 42, 'code': 'E00031', 'name': 'Amit Pawar', 'site': 'S1', 'text': '21-10-2026 to 22-10-2026 · 2 days', 'reason': 'Sister\'s wedding', 'employee_id': 31, 'files': 0,
      'mine': {'decision': 'refused', 'at': '2026-10-12T09:00:00.000Z', 'note': 'The site is short of people that week', 'as': 'Approval'}, 'now': 'refused', 'waits': ''},
  ];

  testWidgets('(3.239.0) Approvals → Approved / Rejected show what he decided – when, as which step, where it stands now', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) {
      srv.hrDecided = decided;
      srv.hrLeaveFiles[41] = [{'id': 601, 'name': 'doctor-note.pdf', 'mime': 'application/pdf', 'size': 51234, 'added_by': 'rahul@rcl.test', 'added_at': '2026-10-13T05:00:00.000Z', 'canRemove': true}];
    });
    await open(t, ApprovalsScreen(ask: ask));
    expect(find.byKey(const Key('done-leave:41')), findsNothing, reason: 'Waiting shows what waits – not what he decided');
    await tapKey(t, 'tab-approved');
    expect(srv.hrSent.where((x) => x['action'] == 'myDecided').last['tab'], 'approved');
    expect(find.byKey(const Key('done-leave:41')), findsOneWidget, reason: 'the leave he verified');
    expect(find.byKey(const Key('done-salary:7')), findsOneWidget, reason: 'the salary he approved');
    expect(find.byKey(const Key('done-leave:42')), findsNothing, reason: 'the refused one is not in Approved');
    expect(textOf(t, 'done-mine-leave:41'), contains('You approved • 13-10-2026 11:45'));
    expect(textOf(t, 'done-mine-leave:41'), contains('as Verification'));
    expect(textOf(t, 'done-waits-leave:41'), contains('Approval – HO HR'), reason: 'it waits for the next person now');
    expect(find.descendant(of: find.byKey(const Key('done-now-salary:7')), matching: find.text('Approved')), findsOneWidget);
    expect(find.byKey(const Key('done-papers-leave:41')), findsOneWidget, reason: 'its papers – to look');
    final top = t.getTopLeft(find.byKey(const Key('done-salary:7'))).dy, next = t.getTopLeft(find.byKey(const Key('done-leave:41'))).dy;
    expect(top < next, isTrue, reason: 'the newest of his decisions first');
    await tapKey(t, 'done-papers-leave:41');
    expect(srv.hrSent.where((x) => x['action'] == 'myLeaveFiles').last['request'], 41);
    expect(find.byKey(const Key('lf-601')), findsOneWidget);
    Navigator.of(t.element(find.byKey(const Key('lf-page')))).pop();
    await net(t);
    await tapKey(t, 'tab-rejected');
    expect(find.byKey(const Key('done-leave:42')), findsOneWidget, reason: 'the leave he refused');
    expect(find.byKey(const Key('done-leave:41')), findsNothing);
    expect(textOf(t, 'done-mine-leave:42'), contains('You rejected'));
    expect(find.text('“The site is short of people that week”'), findsOneWidget, reason: 'his note');
    expect(find.descendant(of: find.byKey(const Key('done-now-leave:42')), matching: find.text('Rejected')), findsOneWidget);
    expect(find.byKey(const Key('appr-none')), findsNothing);
  });

  testWidgets('(3.239.0) an HR server of before (no myDecided): Approved / Rejected as before – nothing of it, no error', (t) async {
    phone(t);
    final (_, ask) = await start(t, (srv) {});
    await open(t, ApprovalsScreen(ask: ask));
    await tapKey(t, 'tab-approved');
    expect(find.byKey(const Key('appr-err')), findsNothing);
    expect(find.byKey(const Key('appr-none')), findsOneWidget, reason: 'nothing here yet – as before');
  });
}
