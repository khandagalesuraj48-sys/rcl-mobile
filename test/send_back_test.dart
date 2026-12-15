// (3.218.0 – his words of 15-12-2026: "approval jyache kadhe yet te return pn pathau shakte karan vicharu shakte chatting kel sarke nantr
// approval and refuse kru shakte") SEND BACK WITH A QUESTION in the app's own screens, against the test server (rcl-hr lib/sendback.js):
//   1. HR → Approvals: his team's leave – "Send back with a question" asks first; no question = not sent; sent as the decision "back";
//      the card shows the question and that it waits for his answer; Approve / Refuse still there;
//   2. a step of an Approval Workflow: only where the server says it may be sent back (back: true) – wfDecide back: true;
//   3. Attendance → Regularization → To approve: the same for a day to set right;
//   4. My Requests (the employee): the card says a question waits; opened – the conversation and his answer box; sent – myReqAnswer, the
//      question closed, "You answered" in the chat.
// Made-up people and days.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show AttendRegsScreen, HrAsk;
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

  testWidgets('(3.218.0) Approvals: his team\'s leave sent back with a question – asked first, then the question on the card', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrLeaves.add({'id': 21, 'employee_id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'from': '2026-10-21', 'to': '2026-10-22', 'part': 'full', 'days': 2, 'reason': 'Sister\'s wedding', 'status': 'pending', 'level': 1, 'steps': [], 'note': ''}));
    await open(t, ApprovalsScreen(ask: ask));
    expect(find.byKey(const Key('team-back-tl:21')), findsOneWidget, reason: 'Refuse · Approve · and Send back with a question');
    await tapKey(t, 'team-back-tl:21');
    expect(find.text('Send back to Amit Pawar with a question?'), findsOneWidget, reason: 'asked first');
    expect(find.textContaining('It keeps waiting with you'), findsOneWidget, reason: 'what happens after it');
    await t.tap(find.byKey(const Key('back-yes')));
    await net(t);
    expect(srv.hrSent.where((x) => x['decision'] == 'back'), isEmpty, reason: 'no question: nothing sent');
    await tapKey(t, 'team-back-tl:21');
    await t.enterText(find.byKey(const Key('back-box')), 'Who looks after your work those days?');
    await t.tap(find.byKey(const Key('back-yes')));
    await net(t);
    final sent = srv.hrSent.lastWhere((x) => x['action'] == 'teamLeaveDecide');
    expect([sent['decision'], sent['note'], sent['id']], ['back', 'Who looks after your work those days?', 21], reason: 'the same action, the decision "back"');
    expect(find.byKey(const Key('team-talk-tl:21')), findsOneWidget, reason: 'the card shows the question');
    expect(find.text('Who looks after your work those days?'), findsOneWidget);
    expect(find.byKey(const Key('talk-wait')), findsOneWidget, reason: 'it waits for his answer');
    expect(find.byKey(const Key('team-yes-tl:21')), findsOneWidget, reason: 'still waiting with him: Approve / Refuse are there');
    await settle(t, 4000);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s218_back_card.png'));
  }, tags: ['golden']);

  testWidgets('(3.218.0) Approvals: a step of an Approval Workflow – Send back only where the server allows it (wfDecide back: true)', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrWfRows = [
          {'kind': 'regularize', 'what': 'Set a day right', 'ref': 9, 'employee_id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'site': 'S1', 'text': '10-10-2026 · IN – · OUT 18:30', 'reason': 'Forgot OUT', 'step': 0, 'of': 2, 'back': true,
            'chain': [{'name': 'Sujit Mule', 'what': 'Verification', 'here': true}, {'name': 'HO HR', 'what': 'Approval'}]},
          {'kind': 'overtime', 'what': 'Overtime', 'ref': 4, 'code': 'E00032', 'name': 'Ravi Shinde', 'site': 'S1', 'text': '2 hours', 'reason': '', 'step': 0, 'of': 1, 'chain': [{'name': 'Sujit Mule', 'what': 'Approval', 'here': true}]},
        ]);
    await open(t, ApprovalsScreen(ask: ask));
    expect(find.byKey(const Key('wf-back-regularize:9')), findsOneWidget);
    expect(find.byKey(const Key('wf-back-overtime:4')), findsNothing, reason: 'overtime: approve / refuse only');
    await tapKey(t, 'wf-back-regularize:9');
    await t.enterText(find.byKey(const Key('back-box')), 'Where were you at 18:30?');
    await t.tap(find.byKey(const Key('back-yes')));
    await net(t);
    final sent = srv.hrSent.lastWhere((x) => x['action'] == 'wfDecide');
    expect([sent['back'], sent['kind'], '${sent['ref']}', sent['note']], [true, 'regularize', '9', 'Where were you at 18:30?']);
    expect(find.byKey(const Key('wf-talk-regularize:9')), findsOneWidget, reason: 'still his step – the question on its card');
    await settle(t, 4000);
  });

  testWidgets('(3.218.0) Attendance → Regularization → To approve: a day sent back with a question', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrRegs.add({'id': 11, 'employee_id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'day': '2026-10-10', 'in_time': '', 'out_time': '18:30', 'out_next_day': false, 'reason': 'Forgot OUT – phone was switched off', 'status': 'pending', 'level': 1, 'steps': []}));
    await open(t, AttendRegsScreen(ask: ask));
    await tapKey(t, 'regs-t-team');
    await tapKey(t, 'team-back-11');
    await t.enterText(find.byKey(const Key('back-box')), 'Was the gate register signed?');
    await t.tap(find.byKey(const Key('back-yes')));
    await net(t);
    final sent = srv.hrSent.lastWhere((x) => x['action'] == 'teamRegDecide');
    expect([sent['decision'], sent['note']], ['back', 'Was the gate register signed?']);
    expect(find.byKey(const Key('team-talk-11')), findsOneWidget);
    await settle(t, 4000);
  });

  testWidgets('(3.218.0) My Requests: a question waits – the card says so; opened, the conversation and his answer; sent – closed', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrLeaves.add({'id': 31, 'mine': true, 'code': 'E00012', 'name': 'Sujit Mule', 'from': '2026-10-20', 'to': '2026-10-21', 'part': 'full', 'days': 2, 'reason': 'Sister\'s wedding', 'status': 'pending', 'level': 2, 'steps': [], 'note': '', 'asked_at': '2026-10-12T04:54:00.000Z',
          'history': [{'kind': 'asked', 'by': 'Sujit Mule', 'at': '2026-10-12T04:54:00.000Z', 'from': '2026-10-20', 'to': '2026-10-21', 'days': 2}],
          'ask': {'name': 'Mahesh Kale', 'note': 'Who covers your site those days?', 'at': '2026-10-13T06:00:00.000Z'},
          'talk': [{'who': 'asked', 'name': 'Mahesh Kale', 'note': 'Who covers your site those days?', 'at': '2026-10-13T06:00:00.000Z'}]}));
    await open(t, MyRequestsScreen(ask: ask));
    expect(find.byKey(const Key('myreq-ask-leave-31')), findsOneWidget, reason: 'the card: a question waits for his answer');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s218_myreq_list.png'));
    await tapKey(t, 'myreq-leave-31');
    expect(find.byKey(const Key('myreq-talk')), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('answer-send')), 200, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s218_myreq_answer.png'));
    expect(find.text('Who covers your site those days?'), findsOneWidget);
    expect(find.text('This waits for your answer.'), findsOneWidget);
    await tapKey(t, 'answer-send');
    expect(srv.hrAnswers, isEmpty, reason: 'nothing written: not sent');
    expect(find.text('Write your answer first.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('answer-box')), 'Ravi covers it.');
    await tapKey(t, 'answer-send');
    expect(srv.hrAnswers.single, {'kind': 'leave', 'id': 31, 'text': 'Ravi covers it.'});
    expect(find.text('You answered · 14-10 10:40'), findsOneWidget, reason: 'his answer in the chat');
    expect(find.byKey(const Key('answer-box')), findsNothing, reason: 'nothing waits for his answer now');
    await settle(t, 4000);
  }, tags: ['golden']);
}
