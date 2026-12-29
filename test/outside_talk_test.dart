// (3.240.0 – his words of 18-12-2026: "outside punch out madeh user jewa punch out krto ani te approval kona akde pending aahe te user la disaw …
// chat pn krta yawa") A PUNCH FROM OUTSIDE sent back with a question, in the app's own screens, against the test server (rcl-hr #278):
//   1. HR → Approvals → a punch from outside opened: "Send back with a question" asks first; no question = not sent; sent – flowDecide back:
//      true; the question is shown on the screen; Verify / Reject still there;
//   2. My Requests (the employee): his punch from outside says a question waits; opened – the conversation and his answer box; sent –
//      myReqAnswer kind outside_punch, the question closed, "You answered" in the chat.
// Made-up people and days.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show HrAsk;
import 'package:rcl_mobile/screens/hr_office.dart' show ApprovalOpenScreen;
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk;
import 'package:rcl_mobile/screens/my_requests.dart' show MyRequestsScreen;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, settle;

Map<String, dynamic> _punch({Map<String, dynamic>? ask, List<Map<String, dynamic>> talk = const []}) => {
      'id': '7f6e5d4c-0000-4000-8000-00000000a001', 'kind': 'outside_punch', 'what': 'Punch from outside', 'site': 'S1', 'day': '2026-10-14', 'status': 'pending',
      'asked_at': '2026-10-14T12:40:00.000Z', 'employee_id': 'p12', 'code': 'E00012', 'name': 'Sujit Mule', 'punch': 'out', 'at': '2026-10-14T12:40:00.000Z',
      'reason': 'The truck broke down at Km 61, I stayed with it.', 'place': 'Km 42 camp office', 'distance': '2.4 km', 'distance_m': 2400, 'photos': 1, 'voice': true,
      'step': 0, 'of': 2, 'waits': 'Verify: Mahesh Kale', 'stage': 'verify', 'can': true, 'back': true,
      'chain': [{'stage': 'verify', 'name': 'Mahesh Kale', 'done': false, 'here': true}, {'stage': 'approve', 'name': 'Ravi Patil', 'done': false, 'here': false}],
      'steps': <Map<String, dynamic>>[], 'note': '', 'ask': ask, 'talk': talk,
    };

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

  testWidgets('(3.240.0) Approvals: a punch from outside sent back with a question – asked first, then the question on the screen', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrFlows = [_punch()]);
    await open(t, ApprovalOpenScreen(ask: ask, id: '7f6e5d4c-0000-4000-8000-00000000a001'));
    expect(find.byKey(const Key('appr-back')), findsOneWidget, reason: 'Reject · Verify · and Send back with a question');
    await tapKey(t, 'appr-back');
    expect(find.text('Send back to Sujit Mule with a question?'), findsOneWidget, reason: 'asked first');
    await t.tap(find.byKey(const Key('back-yes')));
    await net(t);
    expect(srv.hrSent.where((x) => x['back'] == true), isEmpty, reason: 'no question: nothing sent');
    if (find.byKey(const Key('back-box')).evaluate().isEmpty) await tapKey(t, 'appr-back');
    await t.enterText(find.byKey(const Key('back-box')), 'Which truck – its number?');
    await t.tap(find.byKey(const Key('back-yes')));
    await net(t);
    final sent = srv.hrSent.lastWhere((x) => x['action'] == 'flowDecide');
    expect([sent['back'], sent['note']], [true, 'Which truck – its number?'], reason: 'flowDecide – back: true with his question');
    expect(find.byKey(const Key('appr-talk')), findsOneWidget, reason: 'the question on the screen');
    expect(find.text('Which truck – its number?'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('appr-yes')), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('appr-yes')), findsOneWidget, reason: 'Verify still there – nothing decided by it');
    await settle(t, 4000);
  });

  testWidgets('(3.240.0) My Requests: a question about his punch from outside – the conversation and his answer; sent – closed', (t) async {
    phone(t);
    final (srv, ask) = await start(t, (srv) => srv.hrMyFlows = [
          _punch(ask: {'name': 'Mahesh Kale', 'note': 'Which truck – its number?', 'at': '2026-10-14T05:00:00.000Z'},
              talk: [{'who': 'asked', 'name': 'Mahesh Kale', 'note': 'Which truck – its number?', 'at': '2026-10-14T05:00:00.000Z'}])
        ]);
    const id = '7f6e5d4c-0000-4000-8000-00000000a001';
    await open(t, MyRequestsScreen(ask: ask));
    expect(find.byKey(const Key('myreq-ask-outside-$id')), findsOneWidget, reason: 'the card: a question waits for his answer');
    await tapKey(t, 'myreq-outside-$id');
    expect(find.byKey(const Key('myreq-talk')), findsOneWidget);
    expect(find.text('Which truck – its number?'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('answer-send')), 200, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    await t.enterText(find.byKey(const Key('answer-box')), 'MH 09 AB 1234.');
    await settle(t, 300);
    t.widget<FilledButton>(find.byKey(const Key('answer-send'))).onPressed!();      // (its place under the bar on this test screen – pressed as a finger would)
    await net(t);
    expect(srv.hrAnswers.single, {'kind': 'outside_punch', 'id': id, 'text': 'MH 09 AB 1234.'});
    expect(find.byKey(const Key('answer-box')), findsNothing, reason: 'nothing waits for his answer now');
    expect(find.textContaining('You answered'), findsOneWidget, reason: 'his answer in the chat');
    await settle(t, 4000);
  });
}
