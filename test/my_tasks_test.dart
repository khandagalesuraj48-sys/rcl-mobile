// (3.270.0, 29-12-2026 – his approved pictures 25 – 27) MY TASKS: the people, their tasks, a task's ONE chat, several people, hand over, all sites – against the test server; made-up people. The pictures: tag golden.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/chat_seal.dart';
import 'package:rcl_mobile/core/hr_vault.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/core/hr_track.dart' show HrAsk;
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk;
import 'package:rcl_mobile/screens/my_tasks.dart';
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_chat.dart';
import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, net, pics;

const _today = '2026-10-14';
Map<String, dynamic> man(String id, String name, String code, [String job = 'Site Engineer']) => {'id': id, 'name': name, 'code': code, 'designation': job, 'photo': ''};
final ravi = man('r', 'Ravi Mane', 'E00031', 'Project Manager'), neha = man('n', 'Neha Shinde', 'E00032', 'Planning Engineer'), vikas = man('v', 'Vikas Kadam', 'E00033'), sunil = man('s', 'Sunil More', 'E00034', 'Supervisor'), amit = man('a', 'Amit Patil', 'E00035');
Map<String, dynamic> row(int id, String what, Map who, {String due = _today, bool over = false, String status = 'open', String at = '2026-10-14T03:00:00Z', String grp = '', List<Map> people = const [], String details = '', String opened = '2026-10-13T06:00:00Z', String by = ''}) => {
      'id': id, 'what': what, 'details': details, 'due': due, 'over': over, 'status': status, 'at': at, 'grp': grp, 'people': people, 'who': who, 'by': by, 'time': '', 'papers': 0, 'photo': false, 'opened': opened, 'back': null, 'reminded': '', 'closed_at': status == 'accepted' ? at : '',
      'done': status == 'open' ? null : {'at': at, 'note': '', 'files': 0}, 'road': [{'k': 'given', 'at': '2026-10-13T05:00:00Z', 'name': by.isEmpty ? 'Babu Demo' : by, 'note': ''}],
    };

class Tasks {
  late List<Map<String, dynamic>> mine = [
    row(41, 'Pier P4 bar bending schedule', ravi, by: 'Ravi Mane', at: '2026-10-14T03:59:00Z', grp: 'g41', people: [{...man('e1', 'Babu Demo', 'E1'), 'task': 41, 'status': 'open'}, {...neha, 'task': 42, 'status': 'open'}, {...vikas, 'task': 43, 'status': 'open'}]),
    row(44, 'Concrete quantity of August', ravi, by: 'Ravi Mane', due: '2026-10-13', over: true, at: '2026-10-13T05:00:00Z', details: 'Only PQC and DLC'),
    row(45, 'Level sheet km 12 to 14', ravi, by: 'Ravi Mane', due: '2026-10-30', at: '2026-10-12T05:00:00Z'),
    row(46, 'Site photos of km 14', ravi, by: 'Ravi Mane', status: 'accepted', due: '2026-10-08', at: '2026-10-08T05:00:00Z'),
  ];
  late List<Map<String, dynamic>> given = [
    row(51, 'Shuttering check at pier P3', vikas, status: 'done', at: '2026-10-14T03:40:00Z'),
    row(52, 'Culvert 12/400 marking', vikas, due: '2026-10-16', at: '2026-10-13T03:40:00Z'),
    row(53, 'Safety board at the gate', sunil, over: true, due: '2026-10-12', at: '2026-10-12T03:40:00Z'),
    for (final (i, p, s) in [(54, vikas, 'accepted'), (55, sunil, 'open'), (56, amit, 'open')]) row(i, 'Diwali cleaning of the site office', p, status: s, grp: 'g54', due: '2026-10-18', at: '2026-10-14T02:0${i - 54}:00Z', people: [{...vikas, 'task': 54}, {...sunil, 'task': 55}, {...amit, 'task': 56}]),
  ];
  final asked = <Map>[];
  Map<String, dynamic> call(Map b) {
    asked.add(b);
    switch ('${b['action']}') {
      case 'myWork':
        return {'ok': true, 'ready': true, 'on': true, 'day': _today, 'today': _today, 'off': '', 'in': true, 'over': false, 'n': {'all': 4, 'done': 2, 'left': 2}, 'may': {'team': true, 'summary': false}, 'items': [for (var i = 0; i < 4; i++) {'id': i + 1, 'name': 'Duty ${i + 1}', 'names': {}, 'photos': 0, 'unit': '', 'rep': i < 2 ? {'done': true, 'at': '2026-10-14T04:00:00Z'} : null}], 'tasks': [], 'back': [], 'by': '2026-10-14T12:30:00+00:00', 'me': man('e1', 'Babu Demo', 'E1')};
      case 'workTasks':
        final l = b['side'] == 'given' ? given : mine;
        return {'ok': true, 'side': b['side'], 'given': given.length, 'today': _today, 'n': {'pending': 0, 'overdue': 0, 'review': 0, 'completed': 0}, 'may': {'give': true, 'all': true}, 'rows': l};
      case 'workPeople':
        return {'ok': true, 'total': 3, 'team': true, 'people': [for (final p in [amit, sunil, neha]) {...p, 'site_name': 'NH 45 Site'}]};
      case 'workAll':
        final p = [ravi, neha, vikas, sunil, amit];
        return {
          'ok': true, 'today': _today, 'people': p, 'givers': [ravi],
          'sites': [
            {'code': 'S1', 'name': 'NH 45 Site', 'people': 9, 'running': 21, 'late': 3, 'review': 2, 'completed': 40},
            {'code': 'R1', 'name': 'RMC Plant Khubawali', 'people': 4, 'running': 5, 'late': 0, 'review': 0, 'completed': 12},
            {'code': 'H1', 'name': 'Head Office', 'people': 2, 'running': 0, 'late': 0, 'review': 0, 'completed': 2},
          ],
          'rows': [
            for (final (i, what, to, site, due, st, at) in [
              (61, 'RMC pump inspection', 'v', 'R1', '2026-10-15', 'open', '2026-10-14T04:05:00Z'),
              (62, 'Pier P4 bar bending', 's', 'S1', '2026-10-13', 'open', '2026-10-14T03:05:00Z'),
              (63, 'Safety audit report', 'n', 'S1', _today, 'done', '2026-10-13T03:05:00Z'),
            ])
              {'id': i, 'what': what, 'due': due, 'status': st, 'over': due.compareTo(_today) < 0, 'to': to, 'site': site, 'by': 'Ravi Mane', 'by_id': 'r', 'time': '', 'grp': '', 'at': at, 'files': i == 63 ? 2 : 0, 'opened': '2026-10-13T04:00:00Z', 'given_at': '2026-10-12T04:00:00Z', 'done_at': st == 'done' ? at : ''},
          ],
        };
      case 'workFiles':
        return {'ok': true, 'files': []};
      case 'workTaskMove':
        final t = given.firstWhere((x) => x['id'] == b['id']);
        t['who'] = [amit, sunil, neha].firstWhere((p) => p['id'] == b['to']);
        return {'ok': true, 'task': t};
      case 'workTaskGive':
        return {'ok': true, 'task': {'id': 90}};
    }
    return {'ok': true};
  }
}

/// the chats of tasks: a chat of two under one task
class TaskChat extends Chat {
  int next = 20;
  final said = <Map<String, dynamic>>[
    {'id': 11, 'mine': false, 'text': 'Neha, send the bar schedule first.', 'kind': 'text', 'at': '2026-10-14T03:30:00Z', 'files': [], 'chat': 71, 'by': 'r', 'g': 'g1'},
    {'id': 12, 'mine': true, 'text': 'I will finish P4 by noon.', 'kind': 'text', 'at': '2026-10-14T03:40:00Z', 'files': [], 'chat': 71, 'by': 'e1', 'g': 'g2'},
    {'id': 13, 'mine': true, 'text': 'I will finish P4 by noon.', 'kind': 'text', 'at': '2026-10-14T03:40:00Z', 'files': [], 'chat': 72, 'by': 'e1', 'g': 'g2'},
    {'id': 14, 'mine': false, 'text': 'Sheet is ready', 'kind': 'text', 'at': '2026-10-14T03:59:00Z', 'files': [], 'chat': 71, 'by': 'r', 'g': 'g3'},
  ];
  Map<String, dynamic> of(int ref, String title, String emp) => {'kind': 'task', 'ref': '$ref', 'title': title, 'info': {'emp': emp, 'due': _today}, 'closed': null};
  String to = 'v'; // who has task 52 now
  @override
  Map<String, dynamic> call(Map b) {
    if (b['action'] == 'chatList') {
      asked.add(b);
      Map<String, dynamic> w(Map m) => {...m, 'left': false};
      return {
        'ok': true, 'me': 'e1', 'unread': 3, 'my_kid': myKid, 'keys': {peer.kid: peer.pub}, 'reqs': [],
        'rows': [
          {'id': 71, 'who': w(ravi), 'last': 'Sheet is ready', 'at': '2026-10-14T03:59:00Z', 'mine': false, 'n': 2, 'topic': of(41, 'Pier P4 bar bending schedule', 'e1')},
          {'id': 73, 'who': w(sunil), 'last': 'Board is painted', 'at': '2026-10-14T01:10:00Z', 'mine': false, 'n': 1, 'topic': of(53, 'Safety board at the gate', 's')},
          {'id': 74, 'who': w(neha), 'last': 'Thank you sir', 'at': '2026-10-13T10:00:00Z', 'mine': true, 'seen': true, 'got': true, 'n': 0, 'topic': {'kind': 'quick', 'ref': '', 'title': '', 'info': {}, 'closed': null}},
        ],
      };
    }
    if (b['action'] == 'chatTask') {
      asked.add(b);
      final group = b['task'] == 41;
      Map<String, dynamic> p(Map m, int ref, {bool giver = false, int chat = 0}) => {...m, 'giver': giver, 'status': 'open', 'topic': {'kind': 'task', 'ref': '$ref'}, 'chat': chat, 'kid': peer.kid, 'online': m['id'] == 'r', 'write': true};
      return {
        'ok': true, 'task': b['task'], 'open': true, 'more': false, 'my_kid': myKid, 'keys': {...keys, peer.kid: peer.pub},
        'people': group ? [p(ravi, 41, giver: true, chat: 71), p(neha, 42, chat: 72), p(vikas, 43)] : [p(b['task'] == 52 && to == 'a' ? amit : vikas, 52, chat: to == 'a' ? 0 : 75)],
        'msgs': group ? said : [for (final (i, x) in ['Mark both sides, 2 m from the edge.', 'Done one side, sir.'].indexed) {'id': 15 + i, 'mine': i == 0, 'text': x, 'kind': 'text', 'at': '2026-10-13T0${4 + i}:00:00Z', 'files': [], 'chat': 75, 'by': i == 0 ? 'e1' : 'v', 'g': 'h$i'}],
      };
    }
    if (b['action'] == 'chatTaskSend') {
      sent.add(b);
      return {'ok': true, 'sent': [for (final x in b['to'] as List) {'with': x['with'], 'ok': true, 'chat': 71 + sent.length, 'msg': {'id': ++next, 'mine': true, 'text': '', 'kind': b['kind'], 'enc': x['enc'], 'at': '2026-10-14T04:12:00Z', 'files': []}}]};
    }
    return super.call(b);
  }
}

void main() {
  var chat = TaskChat(), work = Tasks();
  setUp(() async {
    chat = TaskChat();
    work = Tasks();
    ChatSeal.here = true;
    ChatSeal.i.forget();
    HrVault.keep = MemoryKeep();
    await chat.peer.open('ravi');
  });
  tearDown(() => Lang.i.set('en'));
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

  Future<HrAsk> start(WidgetTester t) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrWork = work.call
      ..hrChat = chat.call;
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 9, 41);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return (Map<String, dynamic> body) => hrAsk(s, body);
  }

  Future<void> open(WidgetTester t, Widget page) async {
    Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(page)).ignore();
    for (var i = 0; i < 3; i++) {
      await net(t);
    }
  }

  Future<void> tap(WidgetTester t, String key) async {
    if (k(key).evaluate().isEmpty) await t.scrollUntilVisible(k(key), 220, scrollable: find.byType(Scrollable).last);
    await t.ensureVisible(k(key).last);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(k(key).last);
    for (var i = 0; i < 3; i++) {
      await net(t);
    }
  }

  testWidgets('For Me: the people, the latest on top; a person\'s tasks; a task is its own chat of everybody in it – ONE message, sealed for each', (t) async {
    phone(t);
    final ask = await start(t);
    await open(t, MyTasksScreen(ask: ask));
    expect(t.widget<Text>(k('mt-s-mine-n')).data, '2');
    expect(t.widget<Text>(k('mt-s-given-n')).data, '2', reason: 'one to check, one message');
    expect(t.getTopLeft(k('mate-E00031')).dy, lessThan(t.getTopLeft(k('mate-E00032')).dy));
    expect(k('mate-E00034'), findsNothing, reason: 'his task by me: By me');
    await tap(t, 'mate-E00031');
    double y(int i) => t.getTopLeft(k('mt-t-$i')).dy;
    expect(y(41) < y(44) && y(44) < y(45), isTrue);
    expect(find.text('Ravi: Sheet is ready'), findsOneWidget);
    expect(find.text('1 day late'), findsOneWidget);
    expect(k('mt-t-46'), findsNothing);
    await tap(t, 'mate-done');
    expect(k('mt-t-46'), findsOneWidget);
    await tap(t, 'mt-t-41');
    expect(find.text('I will finish P4 by noon.'), findsOneWidget, reason: 'sent to two, shown once');
    await t.enterText(k('chat-box'), 'Drawing sent');
    await t.pump();
    await tap(t, 'chat-send');
    expect(chat.sent.length, 1);
    expect([for (final x in chat.sent.single['to'] as List) x['with']], ['r', 'n', 'v']);
    expect('${chat.sent.single}'.contains('Drawing sent'), isFalse, reason: 'sealed');
    expect(find.text('Drawing sent'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('By Me: a task of several people is a line of its own; hand over – the old chat goes to the new person, sealed again', (t) async {
    phone(t);
    final ask = await start(t);
    await open(t, MyTasksScreen(ask: ask, given: true));
    expect(find.text('1 of 3 done'), findsOneWidget);
    expect(find.text('1 to check'), findsOneWidget);
    expect(find.text('1 late'), findsOneWidget);
    await tap(t, 'mate-E00033');
    await tap(t, 'mt-t-52');
    expect(find.text('Done one side, sir.'), findsOneWidget);
    await tap(t, 'chat-menu');
    await tap(t, 'tm-move');
    expect(k('ho-page'), findsOneWidget);
    await tap(t, 'ho-to');
    await tap(t, 'ww-E00035');
    expect(find.text('Hand Over To Amit'), findsOneWidget);
    chat.to = 'a';
    await tap(t, 'ho-go');
    for (var i = 0; i < 4; i++) {
      await net(t);
    }
    final m = work.asked.lastWhere((b) => b['action'] == 'workTaskMove');
    expect([m['id'], m['to']], [52, 'a']);
    expect([for (final x in chat.sent) x['old']], [true, true]);
    expect('${chat.sent}'.contains('Mark both sides'), isFalse, reason: 'sealed');
    expect(k('ho-page'), findsNothing);
    await t.pump(const Duration(seconds: 5));
    expect(t.takeException(), isNull);
  });

  testWidgets('All Sites: the latest site on top, totals, one site, its filter, one task – never its chat', (t) async {
    phone(t);
    final ask = await start(t);
    await open(t, MyTasksScreen(ask: ask, tab: 'all'));
    expect([t.widget<Text>(k('al-run')).data, t.widget<Text>(k('al-late')).data, t.widget<Text>(k('al-done')).data], ['28', '3', '54']);
    expect(t.getTopLeft(k('al-R1')).dy, lessThan(t.getTopLeft(k('al-S1')).dy));
    expect(k('al-H1'), findsNothing, reason: 'nothing runs there');
    await tap(t, 'al-S1');
    expect(find.text('Ravi assigned to Sunil'), findsOneWidget);
    await tap(t, 'al-filter');
    await tap(t, 'al-f-check');
    expect(k('al-t-62'), findsNothing);
    await tap(t, 'al-t-63');
    expect(k('at-page'), findsOneWidget);
    expect(find.text('Chat is seen only by the people of this task.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('pictures', (t) async {
    for (final (name, lang, w, h, dark, text) in [('en', 'en', 412.0, 868.0, false, 1.0), ('dark', 'en', 412.0, 868.0, true, 1.0), ('mr', 'mr', 360.0, 740.0, false, 1.0), ('fold', 'en', 280.0, 653.0, false, 1.3), ('wide', 'en', 760.0, 820.0, false, 1.0)]) {
      Future<void> shot(String n) async {
        await pics(t);
        await t.pump(const Duration(milliseconds: 100));
        expect(t.takeException(), isNull, reason: '$n $name');
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s270_${n}_$name.png'));
      }

      chat = TaskChat();
      work = Tasks();
      await t.runAsync(() => chat.peer.open('ravi'));
      await t.runAsync(() => Lang.i.set(lang));
      phone(t, w: w, h: h, dark: dark, text: text);
      final ask = await start(t);
      await open(t, MyTasksScreen(ask: ask));
      await shot('mine');
      await tap(t, 'mate-E00031');
      await shot('person');
      await tap(t, 'mt-t-41');
      await shot('chat');
      await tap(t, 'hr-back');
      await tap(t, 'hr-back');
      await t.drag(k('mt-page').last, const Offset(0, 3000)); // (UI V3) the parts stand at the top of the page
      for (var i = 0; i < 6; i++) { await t.pump(const Duration(milliseconds: 400)); await net(t); } // (the page settles first)
      await tap(t, 'mt-s-given');
      await shot('given');
      await tap(t, 'mate-E00033');
      await tap(t, 'mt-t-52');
      await shot('chat_given');
      await tap(t, 'chat-menu');
      await shot('menu');
      await tap(t, 'tm-move');
      await tap(t, 'ho-to');
      await shot('pick');
      await tap(t, 'ww-E00035');
      await shot('hand');
      await tap(t, 'hr-back');
      await tap(t, 'hr-back');
      await tap(t, 'hr-back');
      await t.drag(k('mt-page').last, const Offset(0, 3000));
      for (var i = 0; i < 6; i++) { await t.pump(const Duration(milliseconds: 400)); await net(t); } // (the page settles first)
      await tap(t, 'mt-s-all');
      await shot('all');
      await tap(t, 'al-S1');
      await shot('site');
      await tap(t, 'al-t-63');
      await shot('site_task');
      await tap(t, 'hr-back');
      await tap(t, 'hr-back');
      await tap(t, 'mt-new');
      await tap(t, 'new-task');
      await shot('new');
    }
  }, tags: ['golden']);
}
