// (3.262.0 – his words of 28-12-2026: "my sir requested leave for 11 days. That is not possible. So I should have the right to change the number of days to
// give the leaves … I should be able to give the leave from 1st till 6th. That option should be available with the manager"; his approved picture 2)
// APPROVE A LEAVE WITH OTHER DAYS in the app's own screens, against the test server (rcl-hr lib/leavegive.js):
//   1. HR → Approvals, a step of the leave's Approval Workflow: "Change days & approve" only where the server says `give`; the days asked on the
//      calendar; the first and the last day pressed; what is given / not given / back to work / the balance; no "why" = not sent; sent as his Approve;
//   2. his team's leave (reporting manager) and the page of the person's history: the same;
//   3. the employee: My Requests and My leave say "Given – 6 of 11 days" with what was not given, the day back and what was written;
//   4. all the days chosen: not sent from here; a refusal of the server is shown on the page, the choice stays; a small phone, the keyboard open.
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
import 'package:rcl_mobile/screens/leave.dart' show LeaveDetailScreen;
import 'package:rcl_mobile/screens/my_requests.dart' show MyRequestsScreen;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, pics, settle;

void main() {
  setUpAll(loadFonts);

  void phone(WidgetTester t, [Size s = const Size(360, 780)]) {
    t.view.physicalSize = s * 3;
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
    if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).last);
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

  String txt(WidgetTester t, String key) => t.widget<Text>(find.byKey(Key(key))).data ?? '';

  // eleven days over the end of a month, as his own case
  Map<String, dynamic> step({bool give = true}) => {
        'kind': 'leave', 'what': 'Leave', 'ref': 48, 'employee_id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'site': 'S1', 'from': '2026-10-28', 'to': '2026-11-07', 'days': 11, //
        'text': '28-10-2026 – 07-11-2026 · 11 days', 'reason': 'Going to my village', 'step': 0, 'of': 1, 'back': true, if (give) 'give': true, //
        'chain': [{'name': 'Mahesh Kale', 'what': 'Approval', 'here': true}],
      };
  Map<String, dynamic> team() => {'id': 21, 'employee_id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'from': '2026-10-28', 'to': '2026-11-07', 'part': 'full', 'days': 11, 'reason': 'Going to my village', 'status': 'pending', 'level': 1, 'steps': [], 'note': '', 'give': true};

  testWidgets('(3.262.0) a workflow step: 11 days asked, 6 given – the calendar, the count, why needed, sent as his Approve', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrWfRows = [
          step(),
          {...step(give: false), 'ref': 49, 'name': 'Ravi Shinde', 'code': 'E00032'},
        ]);
    await open(t, ApprovalsScreen(ask: ask));
    expect(find.byKey(const Key('wf-give-leave:48')), findsOneWidget);
    await tapKey(t, 'wf-no-leave:49');
    await t.tap(find.text('Cancel').last);
    await settle(t, 400);
    expect(find.byKey(const Key('wf-give-leave:49')), findsNothing, reason: 'the server did not say its days may be changed');
    await t.scrollUntilVisible(find.byKey(const Key('wf-give-leave:48')), -250, scrollable: find.byType(Scrollable).last);
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_give_card.png'));
    await tapKey(t, 'wf-give-leave:48');
    await net(t);
    expect(find.byKey(const Key('lg-hint')), findsOneWidget, reason: 'it says what to press');
    expect([txt(t, 'lg-asked'), txt(t, 'lg-span')], ['11', '28-10-2026 – 07-11-2026']);
    await t.tap(find.byKey(const Key('lg-go')));
    await settle(t, 300);
    expect(srv.hrSent.where((x) => x['action'] == 'wfDecide'), isEmpty, reason: 'no day chosen: nothing is approved');
    await tapKey(t, 'lg-2026-10-28');
    await settle(t, 300);
    await tapKey(t, 'lg-2026-11-02');
    await settle(t, 300);
    await net(t);
    expect([txt(t, 'lg-given'), txt(t, 'lg-span')], ['6', '28-10-2026 – 02-11-2026']);
    expect(txt(t, 'lg-not'), '03-11-2026 – 07-11-2026');
    expect(txt(t, 'lg-work'), 'Tue 03-11-2026');
    expect(txt(t, 'lg-bal'), '8 → 2');
    expect(find.text('Approve 6 days'), findsOneWidget);
    await t.drag(find.byKey(const Key('lg-page')), const Offset(0, 900));
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_give_days.png'));
    await t.tap(find.byKey(const Key('lg-go')));
    await settle(t, 300);
    expect(srv.hrSent.where((x) => x['action'] == 'wfDecide'), isEmpty, reason: 'why is needed – he reads it');
    expect(txt(t, 'lg-err'), contains('Write why'));
    await t.scrollUntilVisible(find.byKey(const Key('lg-why')), 250, scrollable: find.byType(Scrollable).last);
    await t.enterText(find.byKey(const Key('lg-why')), '11 days are not possible, work is on');
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_give_why.png'));
    await t.tap(find.byKey(const Key('lg-go')));
    await net(t);
    await net(t);
    final sent = srv.hrSent.lastWhere((x) => x['action'] == 'wfDecide');
    expect([sent['ok'], sent['kind'], '${sent['ref']}', sent['from'], sent['to'], sent['note']], [true, 'leave', '48', '2026-10-28', '2026-11-02', '11 days are not possible, work is on']);
    expect(find.byKey(const Key('lg-page')), findsNothing, reason: 'back at Approvals');
    expect(find.byKey(const Key('wf-leave:48')), findsNothing, reason: 'it does not wait for him any more');
    await settle(t, 4000);
  }, tags: ['golden']);

  testWidgets('(3.262.0) his team\'s leave: not enough balance is said; all the days = go back and press Approve; a refusal of the server stays on the page', (t) async {
    phone(t, const Size(320, 640));
    final (srv, ask) = await start(t, (srv) {
      srv.hrLeaves.add(team());
      srv.hrGiveFree = 2;
    });
    await open(t, ApprovalsScreen(ask: ask));
    await tapKey(t, 'team-give-tl:21');
    await net(t);
    await tapKey(t, 'lg-2026-10-28');
    await settle(t, 250);
    await tapKey(t, 'lg-2026-11-07');
    await settle(t, 250);
    await net(t);
    expect(find.textContaining('These are all the days he asked'), findsOneWidget);
    await t.tap(find.byKey(const Key('lg-go')));
    await settle(t, 300);
    expect(srv.hrSent.where((x) => x['action'] == 'teamLeaveDecide'), isEmpty);
    // a new choice begins at the next press
    await tapKey(t, 'lg-2026-10-30');
    await settle(t, 250);
    await tapKey(t, 'lg-2026-11-01');
    await settle(t, 250);
    await net(t);
    expect([txt(t, 'lg-given'), txt(t, 'lg-span')], ['3', '30-10-2026 – 01-11-2026']);
    expect(txt(t, 'lg-not'), '28-10-2026 – 29-10-2026, 02-11-2026 – 07-11-2026', reason: 'before and after');
    expect(txt(t, 'lg-bal'), '2 – 1 day without balance');
    await t.scrollUntilVisible(find.byKey(const Key('lg-why')), 200, scrollable: find.byType(Scrollable).last);
    await t.enterText(find.byKey(const Key('lg-why')), 'Only these three days');
    t.view.viewInsets = const FakeViewPadding(bottom: 260 * 3);
    await settle(t, 400);
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('lg-go')).hitTestable(), findsOneWidget, reason: 'the button stays above the keyboard');
    t.view.resetViewInsets();
    await settle(t, 300);
    await t.tap(find.byKey(const Key('lg-go')));
    await net(t);
    await net(t);
    final sent = srv.hrSent.lastWhere((x) => x['action'] == 'teamLeaveDecide');
    expect([sent['decision'], sent['id'], sent['from'], sent['to'], sent['note']], ['approved', 21, '2026-10-30', '2026-11-01', 'Only these three days']);
    expect(find.byKey(const Key('team-tl:21')), findsNothing);
    await settle(t, 4000);
  });

  testWidgets('(3.262.0) from the page of his history: the same button; refused by the server = said there, the choice stays', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) {
      srv.hrWfRows = [
        {...step(), 'h3': {'days': 61, 'present': 50, 'absent': 2, 'leave': 1, 'late': 3}}
      ];
      srv.hrGiveNo = 'The month is closed – this leave cannot be decided any more.';
    });
    await open(t, ApprovalsScreen(ask: ask));
    await tapKey(t, 'wf-hist-leave:48');
    await net(t);
    expect(find.byKey(const Key('th-give')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_give_history.png'));
    await t.tap(find.byKey(const Key('th-give')));
    await net(t);
    await net(t);
    await tapKey(t, 'lg-2026-10-28');
    await settle(t, 250);
    await tapKey(t, 'lg-2026-10-30');
    await settle(t, 250);
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('lg-why')), 200, scrollable: find.byType(Scrollable).last);
    await t.enterText(find.byKey(const Key('lg-why')), 'Three days');
    await t.tap(find.byKey(const Key('lg-go')));
    await net(t);
    await net(t);
    expect(txt(t, 'lg-err'), contains('The month is closed'));
    expect(find.text('Approve 3 days'), findsOneWidget, reason: 'his choice stays');
    srv.hrGiveNo = '';
    await t.tap(find.byKey(const Key('lg-go')));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('th-page')), findsNothing, reason: 'decided: both pages closed');
    expect(find.byKey(const Key('wf-leave:48')), findsNothing);
    await settle(t, 4000);
  }, tags: ['golden']);

  testWidgets('(3.262.0) the employee: My Requests and My leave say what was given, what not, the day back and what was written', (t) async {
    phone(t);
    final mine = {
      'id': 41, 'mine': true, 'code': 'E00012', 'name': 'Sujit Mule', 'from': '2026-10-28', 'to': '2026-11-02', 'part': 'full', 'days': 6, 'reason': 'Going to my village', 'status': 'approved', 'level': 2, 'steps': [], 'note': '', 'asked_at': '2026-10-12T04:54:00.000Z', //
      'given': {'asked': {'from': '2026-10-28', 'to': '2026-11-07', 'days': 11}, 'days': 6, 'not': [{'from': '2026-11-03', 'to': '2026-11-07'}], 'by': 'Mahesh Kale', 'at': '2026-10-13T06:00:00.000Z', 'note': '11 days are not possible, work is on', 'back': '2026-11-03'}, //
      'history': [
        {'kind': 'asked', 'by': 'Sujit Mule', 'self': true, 'at': '2026-10-12T04:54:00.000Z', 'from': '2026-10-28', 'to': '2026-11-07', 'days': 11},
        {'kind': 'edited', 'give': true, 'by': 'Mahesh Kale', 'at': '2026-10-13T06:00:00.000Z', 'was': {'from': '2026-10-28', 'to': '2026-11-07', 'days': 11}, 'from': '2026-10-28', 'to': '2026-11-02', 'days': 6, 'note': '11 days are not possible, work is on'},
        {'kind': 'approved', 'by': 'Mahesh Kale', 'at': '2026-10-13T06:00:00.000Z'},
      ],
    };
    final (_, ask) = await start(t, (srv) => srv.hrLeaves.add(mine));
    await open(t, MyRequestsScreen(ask: ask));
    expect(txt(t, 'myreq-given-41'), 'Given – 6 of 11 days');
    await tapKey(t, 'myreq-leave-41');
    expect(find.byKey(const Key('myreq-given')), findsOneWidget);
    expect(txt(t, 'lg-c-asked'), '28-10-2026 – 07-11-2026');
    expect(txt(t, 'lg-c-not'), '03-11-2026 – 07-11-2026');
    expect(txt(t, 'lg-c-back'), 'Tue 03-11-2026');
    expect(txt(t, 'lg-c-note'), 'Mahesh Kale wrote: “11 days are not possible, work is on”');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_given_mine.png'));
    await open(t, LeaveDetailScreen(ask: ask, request: mine, today: '2026-10-14'));
    expect(find.byKey(const Key('lvd-given')), findsOneWidget);
    await t.scrollUntilVisible(find.text('Days changed during approval'), 250, scrollable: find.byType(Scrollable).last);
    await settle(t, 400);
  }, tags: ['golden']);
}
