// (3.235.0 – his words of 17-12-2026: "leave … apply krtat n tewa je attchment jodtat tya weli te attchment kadhi kadhi je verification and
// approval krnar aahet tyanann nahi disat te pn fix krayla lagel") a leave's papers on every card of the people who decide it, against the test
// server (rcl-hr myLeaveFiles – its PR #251 lets the people of its steps, the person he reports to and the HR office LOOK):
//   1. HR → Approvals: his team's leave – "Papers 2" → the papers, to look only (no "+ Attach", no "Remove"), Open asks for its own link;
//   2. a step of an Approval Workflow – its `ref` is the request; "Papers 1";
//   3. a leave without a paper (or an HR server of before): no chip.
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

  testWidgets('(3.235.0) Approvals: his team\'s leave and a workflow step show "Papers n" – opened to look; none without a paper', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) {
      srv.hrLeaves
        ..add({'id': 21, 'employee_id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'from': '2026-10-21', 'to': '2026-10-22', 'part': 'full', 'days': 2, 'reason': 'Sister\'s wedding', 'status': 'pending', 'level': 1, 'steps': [], 'note': '', 'files': 2})
        ..add({'id': 22, 'employee_id': 32, 'code': 'E00032', 'name': 'Bala Kale', 'from': '2026-10-24', 'to': '2026-10-24', 'part': 'full', 'days': 1, 'reason': 'Bank work', 'status': 'pending', 'level': 1, 'steps': [], 'note': '', 'files': 0});
      srv.hrLeaveFiles[21] = [
        {'id': 501, 'name': 'wedding-card.pdf', 'mime': 'application/pdf', 'size': 81234, 'added_by': 'amit@rcl.test', 'added_at': '2026-10-14T05:00:00.000Z', 'canRemove': true},
        {'id': 502, 'name': 'ticket.jpg', 'mime': 'image/jpeg', 'size': 41234, 'added_by': 'amit@rcl.test', 'added_at': '2026-10-14T05:01:00.000Z', 'canRemove': true},
      ];
      srv.hrLeaveFiles[41] = [{'id': 601, 'name': 'doctor-note.pdf', 'mime': 'application/pdf', 'size': 51234, 'added_by': 'rahul@rcl.test', 'added_at': '2026-10-13T05:00:00.000Z', 'canRemove': true}];
      srv.hrWfRows = [
        {'kind': 'leave', 'what': 'Leave', 'ref': 41, 'code': 'E00041', 'name': 'Rahul Jadhav', 'site': 'S1', 'text': '15-10-2026 · 1 day', 'reason': 'Fever', 'since': '2026-10-13T05:00:00.000Z', 'employee_id': 41, 'from': '2026-10-15', 'to': '2026-10-15', 'days': 1, 'part': 'full', 'files': 1, 'step': 0, 'of': 2,
          'chain': [{'name': 'Sujit Mule', 'what': 'Approval', 'done': false, 'here': true}, {'name': 'HO HR', 'what': 'Approval', 'done': false, 'here': false}]},
      ];
    });
    await open(t, ApprovalsScreen(ask: ask));
    // his team's leave: Papers 2
    expect(find.byKey(const Key('team-papers-tl:21')), findsOneWidget, reason: 'the leave with its 2 papers');
    expect(find.text('Attachments 2'), findsOneWidget);
    expect(find.byKey(const Key('team-papers-tl:22')), findsNothing, reason: 'no paper – no chip');
    await tapKey(t, 'team-papers-tl:21');
    expect(srv.hrSent.where((x) => x['action'] == 'myLeaveFiles').last['request'], 21);
    expect(find.byKey(const Key('lf-501')), findsOneWidget);
    expect(find.byKey(const Key('lf-502')), findsOneWidget);
    expect(find.byKey(const Key('lf-add')), findsNothing, reason: 'to look – nothing to attach');
    expect(find.byKey(const Key('lf-rm-501')), findsNothing, reason: 'to look – nothing to remove');
    expect(find.byKey(const Key('lf-open-501')), findsOneWidget);
    Navigator.of(t.element(find.byKey(const Key('lf-page')))).pop();
    await net(t);
    // a step of the Approval Workflow: its ref is the request
    await tapKey(t, 'wf-papers-leave:41');
    expect(srv.hrSent.where((x) => x['action'] == 'myLeaveFiles').last['request'], 41);
    expect(find.byKey(const Key('lf-601')), findsOneWidget, reason: 'the papers of the step\'s leave');
    expect(find.byKey(const Key('lf-add')), findsNothing);
  });
}
