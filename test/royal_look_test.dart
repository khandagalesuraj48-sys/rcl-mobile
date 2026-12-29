// (3.267.0, 29-12-2026 – his approved pictures Final_1 … Final_11) THE NEW LOOK OF HR: the bar with Chat, the bell pill, the pop-up cards, the Notifications page, Attendance › Apply leave, Approvals in one place, the work chat with its subjects –
// against the test server; made-up people. The pictures (tag golden) are drawn at 412 × 868, dark, मराठी, 360 × 640 and 280.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/chat_seal.dart';
import 'package:rcl_mobile/core/hr_vault.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/notes.dart';
import 'package:rcl_mobile/core/pop_hold.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_attend.dart';
import 'fake_chat.dart';
import 'fake_server.dart';
import 'home_one_test.dart' show openChat5, openPeople, tapKey;
import 'my_team_home_test.dart' show person;
import 'screens_test.dart' show loadFonts, net, pics;

Map<String, dynamic> note(String id, String event, String title, String body, {String p = '', String rid = '', bool wait = false, String at = '', String mod = 'hr', bool read = false}) => {
      'id': id, 'module': mod, 'event': event, 'priority': wait ? 'approval' : 'general', 'title': title, 'body': body, 'site': 'S1', 'action': wait ? 'pending' : '', 'route': {'m': mod, 'p': p, 'id': rid, 'site': 'S1'},
      'created_at': at.isEmpty ? DateTime.now().toUtc().subtract(const Duration(hours: 1)).toIso8601String() : at, 'read_at': read ? '2026-10-14T03:00:00Z' : null, 'archived_at': null, 'cleared_at': null, //
    };

void main() {
  var box = Chat();
  setUp(() async {
    box = Chat();
    ChatSeal.here = true;
    ChatSeal.i.forget();
    HrVault.keep = MemoryKeep();
    await box.peer.open('ganesh');
  });
  setUpAll(loadFonts);
  Finder k(String x) => find.byKey(Key(x));

  void phone(WidgetTester t, {double w = 412, double h = 868, bool dark = false, double text = 1}) {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = Size(w * 2, h * 2);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// what waits for his decision
  List<Map<String, dynamic>> steps() => [
        {'run': 91, 'kind': 'regularize', 'what': 'Set a day right', 'ref': 31, 'code': 'E00032', 'name': 'Vikas Kadam', 'site': 'S1', 'text': '13 Oct – OUT 18:10', 'reason': 'Phone battery was dead', 'day': '2026-10-13', 'in_time': '', 'out_time': '18:10', 'employee_id': 'v', 'back': true, 'step': 0, 'of': 1, 'chain': [{'name': 'Amit Patil', 'here': true}], 'papers': [{'k': 'photo', 'n': 'Phone.jpg', 't': 'x.p'}]},
        {'run': 92, 'kind': 'leave', 'what': 'Leave', 'ref': 7, 'code': 'E00031', 'name': 'Ganesh Pawar', 'site': 'S1', 'text': '20 – 21 Oct, 2 days', 'reason': 'Family function', 'from': '2026-10-20', 'to': '2026-10-21', 'days': 2, 'part': 'full', 'employee_id': 'g', 'back': true, 'step': 0, 'of': 2, 'files': 0, 'chain': [{'name': 'Amit Patil', 'here': true}, {'name': 'Rohan Shah'}]},
      ];

  Future<(Session, FakeServer)> home(WidgetTester t, {List<Map<String, dynamic>>? notes, bool settle = true, Map<String, dynamic>? own, bool official = false}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrV198 = true
      ..hrTeamToday = '2026-10-14'
      ..hrOwnSite = own
      ..hrWfRows = [for (final x in steps()) {...x, if (official && x['kind'] == 'regularize') ...{'type': 'official', 'official': {'place': 'PWD office, Nagpur', 'work': 'Bill submission'}}}]
      ..notes = notes
      ..hrChat = box.call
      ..hrQuick = {
        'approvals': {'ok': true, 'may': true, 'count': 3},
        'onboarding': {'ok': true, 'may': true, 'count': 1},
        'requests': {'ok': true, 'may': true, 'pending': 1},
      }
      ..hrTeamPeople = [for (var i = 0; i < 12; i++) person(i, i < 9 ? 'in' : 'not', inAt: i < 9 ? '08:52' : '', photo: false)];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    Notes.i
      ..api = s.api
      ..email = 'sujit@rcl.test'
      ..counts = const {'unread': 0, 'pending': 0, 'urgent': 0};
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
      await s.chooseSite('S1');
      await Notes.i.refresh();
    });
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapKey(t, 'mods-hr');
    for (var i = 0; i < (settle ? 5 : 1); i++) {
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
    return (s, srv);
  }

  Future<void> peerSays(String text, {String quote = ''}) async {
    box.peer.learn(box.keys);
    box.pops = [
      {'id': 5, 'who': box.who('g', 'Ganesh Pawar', 'E00031'), 'kid': box.peer.kid, 'at': '2026-10-14T04:11:00Z', 'n': 1, 'write': true, 'topic': box.t, 'msgs': [{'id': 9, 'mine': false, 'text': '', 'kind': 'text', 'enc': await box.peer.seal({'t': text}, box.myKid), 'at': '2026-10-14T04:11:00Z', 'files': []}], 'quote': null},
    ];
  }

  final waiting = [
    note('1', 'wf_regularize', 'Regularization request', 'Vikas Kadam, 13 October. Phone battery was dead.', p: 'approvals', rid: '91', wait: true),
    note('2', 'req_leave', 'Leave approved', 'Your leave for 2 and 3 November is approved by Rohan Shah.', p: 'requests', rid: '4'),
    note('3', 'work_task', 'New task from Rohan Shah', 'Bar bending schedule for pier P4. Due today.', p: 'work', rid: '12'),
  ];
  List<Map<String, dynamic>> fresh() => [for (final x in waiting) {...x}];

  testWidgets('what comes in opens as cards: one behind another, each opened ONCE; Approve on the card decides the request itself; information is closed = read; View later leaves the rest', (t) async {
    phone(t);
    final (_, srv) = await home(t, notes: fresh());
    expect(k('pop-card'), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('Vikas Kadam'), findsOneWidget);
    expect(find.text('Phone battery was dead'), findsOneWidget);
    await t.tap(k('pop-yes'));
    for (var i = 0; i < 3; i++) {
      await net(t);
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(srv.hrWfRows!.where((x) => x['kind'] == 'regularize'), isEmpty, reason: 'approved on the card');
    expect(srv.notes!.first['read_at'], isNotNull);
    expect(find.text('1 of 2'), findsOneWidget);
    // a swipe brings the next one
    final was = t.widget<Text>(k('pop-title')).data;
    await t.drag(k('pop-card'), const Offset(-260, 0));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.widget<Text>(k('pop-title')).data, isNot(was));
    expect(find.text('2 of 2'), findsOneWidget);
    if (k('pop-close').evaluate().isEmpty) {
      await t.drag(k('pop-card'), const Offset(-260, 0));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.tap(k('pop-close'));
    for (var i = 0; i < 3; i++) {
      await net(t);
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(srv.notes![1]['read_at'], isNotNull, reason: 'closed = read');
    expect(k('pop-n'), findsNothing, reason: 'one is left');
    await t.tap(k('pop-later'));
    await net(t);
    await t.pump(const Duration(seconds: 1));
    expect(k('pop-card'), findsNothing);
    expect(srv.notes![2]['read_at'], isNull, reason: 'later = still unread');
    // it does not come again by itself
    Notes.i.changed.value++;
    for (var i = 0; i < 4; i++) {
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
    expect(k('pop-card'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a message while the app is open: who, the subject, the message; the reply goes out sealed with one number; the leave approved right there', (t) async {
    phone(t);
    final (_, srv) = await home(t, notes: []);
    expect(k('pop-card'), findsNothing);
    await openPeople(t);
    await openChat5(t);
    for (var i = 0; i < 3; i++) {
      await tapKey(t, 'hr-back');
    }
    await t.runAsync(() => peerSays('Yes sir, I will join on 22nd.'));
    Notes.i.changed.value++;
    for (var i = 0; i < 4; i++) {
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.text('Yes sir, I will join on 22nd.'), findsOneWidget);
    expect(k('topic-card'), findsOneWidget);
    expect(find.text('Approve leave'), findsOneWidget);
    box.cut = true;
    await t.enterText(k('pop-reply'), 'Good, thank you');
    await t.pump();
    await t.tap(k('pop-send'));
    await net(t);
    await net(t);
    expect(k('pop-err'), findsOneWidget, reason: 'the fault is said, the words stay');
    await t.tap(k('pop-send'));
    for (var i = 0; i < 3; i++) {
      await net(t);
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(k('pop-card'), findsNothing);
    expect(box.sent.length, 2);
    expect({for (final x in box.sent) x['client_id']}.length, 1, reason: 'never twice');
    expect('${box.sent.last}'.contains('Good, thank you'), isFalse);
    // his next message: the leave is approved on the card
    await t.runAsync(() => peerSays('Please approve.'));
    box.pops!.first['at'] = '2026-10-14T04:20:00Z';
    Notes.i.changed.value++;
    for (var i = 0; i < 4; i++) {
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
    await t.tap(k('pop-yes'));
    for (var i = 0; i < 3; i++) {
      await net(t);
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(srv.hrWfRows!.where((x) => x['kind'] == 'leave'), isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.268.0) the card comes over ANY page, not over what he types; another site opened is said, his own site stands; the approver sets Official / Personal', (t) async {
    phone(t);
    final (_, srv) = await home(t, notes: []);
    await openPeople(t);
    await t.showKeyboard(find.descendant(of: k('mt-q'), matching: find.byType(EditableText)).evaluate().isEmpty ? k('mt-q') : find.descendant(of: k('mt-q'), matching: find.byType(EditableText)));
    await t.enterText(k('mt-q'), 'Gan');
    srv.notes = [note('2', 'req_leave', 'Leave approved', 'Your leave is approved.', p: 'requests', rid: '4')];
    Notes.i.changed.value++;
    await t.pump(const Duration(milliseconds: 1600));
    await net(t);
    await t.enterText(k('mt-q'), 'Gane');
    await t.pump(const Duration(milliseconds: 1400));
    await net(t);
    expect(k('pop-card'), findsNothing, reason: 'he is typing');
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(seconds: 1));
      await net(t);
    }
    expect(k('pop-card'), findsOneWidget, reason: 'over the chat page');
    expect(find.text('Leave approved'), findsWidgets);
    expect(find.text('Gane', skipOffstage: false), findsWidgets, reason: 'his words stay');
    await tapKey(t, 'pop-later');
    expect(k('pop-card'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.268.0) nothing opens while IN / OUT is being marked', (t) async {
    phone(t);
    final (_, srv) = await home(t, notes: []);
    PopHold.held++;
    addTearDown(() => PopHold.held = 0);
    srv.notes = [note('2', 'req_leave', 'Leave approved', 'Your leave is approved.', p: 'requests', rid: '4')];
    Notes.i.changed.value++;
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(seconds: 1));
      await net(t);
    }
    expect(k('pop-card'), findsNothing);
    PopHold.held = 0;
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(seconds: 1));
      await net(t);
    }
    expect(k('pop-card'), findsOneWidget);
    await tapKey(t, 'pop-later');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.268.0) Home: his own site; another one opened is said; the approver sees and sets the type', (t) async {
    phone(t);
    final (_, srv) = await home(t, notes: [], own: {'code': 'HO', 'name': 'Head Office'}, official: true);
    expect(t.widget<Text>(k('hh-site-name')).data, 'Head Office');
    expect(k('hh-away'), findsOneWidget);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s268_home_away.png'));
    await tapKey(t, 'hq-appr');
    expect(find.text('PWD office, Nagpur'), findsOneWidget);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s268_approve_type.png'));
    await tapKey(t, 'rt-31-personal');
    expect(srv.hrSent.last['action'] == 'regType' || srv.hrSent.any((x) => x['action'] == 'regType' && x['type'] == 'personal' && x['id'] == 31), isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('the work chat: Pending on top, Completed under it; a new chat needs its subject; marked as completed = it can only be read', (t) async {
    phone(t);
    await home(t, notes: []);
    expect(t.widget<Text>(k('hh-work-badge')).data, '3');
    await openPeople(t);
    expect(t.getTopLeft(k('mate-E00031')).dy, lessThan(t.getTopLeft(k('mate-E00032')).dy), reason: 'the latest on top');
    await tapKey(t, 'mt-s-given');
    await tapKey(t, 'mate-E00003');
    expect(k('mate-done-n'), findsOneWidget);
    await tapKey(t, 'mate-done');
    expect(find.text('Culvert 12/400 marking'), findsOneWidget);
    await tapKey(t, 'hr-back');
    await tapKey(t, 'mt-new');
    await tapKey(t, 'new-chat');
    await tapKey(t, 'who-E00031');
    expect(k('topic-page'), findsOneWidget);
    await t.tap(k('topic-start'));
    await net(t);
    expect(k('topic-page'), findsOneWidget, reason: 'no subject, no chat');
    await tapKey(t, 'topic-leave');
    await tapKey(t, 'topic-which');
    await tapKey(t, 'topic-ref-7');
    await tapKey(t, 'topic-start');
    final opened = box.asked.lastWhere((b) => b['action'] == 'chatOpen' && b['topic'] != null);
    expect(opened['topic'], {'kind': 'leave', 'ref': '7'});
    expect(opened['v'], 2);
    expect(k('chat-box'), findsOneWidget);
    await tapKey(t, 'chat-close');
    await tapKey(t, 'ask-yes');
    expect(k('chat-over'), findsOneWidget);
    expect(k('chat-box'), findsNothing);
    expect(k('chat-closed'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Attendance: today under the calendar; a missed day has Regularize; Apply leave stands in it; no Leave in the bar', (t) async {
    phone(t);
    await home(t, notes: []);
    expect(k('nav-leave'), findsNothing);
    await tapKey(t, 'hh-att');
    expect(k('att-hero'), findsOneWidget);
    await tapKey(t, 'att-d-2026-10-12');
    expect(find.text('Monday, 12 October'), findsOneWidget);
    expect(k('att-ask'), findsOneWidget);
    await tapKey(t, 'att-v-leave');
    expect(k('leave-page'), findsOneWidget);
    expect(k('leave-bal'), findsOneWidget);
    await tapKey(t, 'att-v-cal');
    expect(k('att-month-page'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Notifications: what is new, Review and Later on the card, Clear all asked, History', (t) async {
    phone(t);
    final (_, srv) = await home(t, notes: [for (final x in fresh()) {...x, 'created_at': '2026-10-01T04:00:00Z'}]);
    expect(k('pop-card'), findsNothing, reason: 'older than three days: not a card');
    expect(t.widget<Text>(k('hh-bell-n')).data, '3');
    await tapKey(t, 'hh-bell');
    // (3.269.0 – his approved picture 17) three parts: the work that waits with its own buttons, the new ones, the read ones
    expect(find.text('1 needs your action, 3 new'), findsOneWidget);
    double y(String x) => t.getTopLeft(k(x)).dy;
    expect(y('notes-act') < y('note-1') && y('note-1') < y('notes-new') && y('notes-new') < y('note-2'), isTrue);
    expect(k('notes-read'), findsNothing);
    expect(k('note-yes-1'), findsOneWidget);
    expect(k('note-ask-1'), findsOneWidget);
    expect(k('note-no-1'), findsOneWidget);
    await tapKey(t, 'notes-k-leave');
    expect(k('note-2'), findsOneWidget);
    expect(k('note-1'), findsNothing);
    await tapKey(t, 'notes-k-all');
    await tapKey(t, 'notes-new-do');
    expect(srv.notes!.where((n) => n['read_at'] == null), isEmpty);
    expect(k('notes-new'), findsNothing);
    expect(k('notes-read'), findsOneWidget);
    expect(k('note-yes-1'), findsOneWidget, reason: 'the work still waits');
    await tapKey(t, 'notes-read-do');
    expect(srv.notes!.where((n) => n['cleared_at'] != null).map((n) => n['id']), ['2', '3'], reason: 'never the work that waits');
    await tapKey(t, 'note-yes-1');
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'wfDecide'), containsPair('ok', true));
    await tapKey(t, 'notes-history');
    expect(k('note-2'), findsOneWidget);
    await tapKey(t, 'hr-back');
    expect(k('notes-k-all'), findsWidgets, reason: 'Back: one step – the list again');
    expect(t.takeException(), isNull);
  });

  testWidgets('pictures', (t) async {
    Future<void> shot(String n) async {
      await pics(t);
      await t.pump(const Duration(milliseconds: 100));
      expect(t.takeException(), isNull, reason: n);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s267_$n.png'));
    }

    for (final (name, lang, w, h, dark, text) in [('en', 'en', 412.0, 868.0, false, 1.0), ('dark', 'en', 412.0, 868.0, true, 1.0), ('mr', 'mr', 360.0, 740.0, false, 1.0), ('small', 'en', 360.0, 640.0, false, 1.3), ('fold', 'en', 280.0, 653.0, false, 1.0), ('wide', 'en', 760.0, 820.0, false, 1.0)]) {
      await t.runAsync(() => Lang.i.set(lang));
      box = Chat();
      await t.runAsync(() => box.peer.open('ganesh'));
      phone(t, w: w, h: h, dark: dark, text: text);
      final (_, srv) = await home(t, notes: fresh());
      await shot('pop_$name');
      await t.drag(k('pop-card'), Offset(-w * .7, 0));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      await shot('pop2_$name');
      await t.tap(k('pop-later'));
      await net(t);
      await t.pump(const Duration(seconds: 1));
      await shot('home_$name');
      await tapKey(t, 'hh-bell');
      await shot('notes_$name');
      await tapKey(t, 'notes-new-do');
      await shot('notes_read_$name');
      await tapKey(t, 'notes-read-do');
      await t.pump(const Duration(seconds: 5));
      await tapKey(t, 'notes-history');
      await shot('history_$name');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'hh-att');
      await tapKey(t, 'att-d-2026-10-12');
      await shot('att_$name');
      await tapKey(t, 'att-v-leave');
      await shot('leave_$name');
      await tapKey(t, 'leave-new');
      await shot('apply_$name');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'hr-back');
      await openPeople(t);
      await shot('chats_$name');
      await tapKey(t, 'mate-E00031');
      await shot('mate_$name');
      await tapKey(t, 'work-5');
      await shot('chat_$name');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'mt-new');
      await shot('new_$name');
      await tapKey(t, 'new-chat');
      await tapKey(t, 'who-E00031');
      await tapKey(t, 'topic-task');
      await shot('topic_$name');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'hr-back');
      await t.runAsync(() => peerSays('Yes sir, I will join on 22nd.'));
      Notes.i.changed.value++;
      for (var i = 0; i < 4; i++) {
        await net(t);
        await t.pump(const Duration(seconds: 1));
      }
      await shot('popchat_$name');
      await tapKey(t, 'pop-later');
      await tapKey(t, 'hq-appr');
      await shot('approvals_$name');
      await tapKey(t, 'hr-back');
      expect(srv.hrWfRows, isNotEmpty);
    }
    await t.runAsync(() => Lang.i.set('en'));
  }, tags: 'golden');
}
