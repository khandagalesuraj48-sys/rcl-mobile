// (3.262.0 – his words of 28-12-2026: "Build it as a new "My Work" module inside your existing Lion app"; his approved pictures 3 and 4) MY WORK in the app's own screens, against the test server
// (rcl-hr lib/work.js, lib/act_work.js):
//   1. HR Home: its card only once he is IN and something is asked; the list – sent, the ERP's own, what is left, a task due today, yesterday's that can still be sent;
//   2. one report: nothing missing is let go (photo, how much, why), sent once with the same number after a fault; "Not done" with why by voice; a task done; corrected;
//   3. HIS OUT: marked first; only then "n items pending" – Later leaves it, nothing left or an HR server of before: nothing is shown;
//   4. the team: who is missing, Remind once, a task given, accepted / sent back with why; one person's photos; yesterday site by site; the score;
//   5. 280 wide, big letters, dark, Marathi: nothing runs over. Made-up people.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/my_work.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/core/voice.dart' as voice;
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show attendSelfieForTest;
import 'package:rcl_mobile/screens/attend_reqs.dart' show HrAsk;
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk;
import 'package:rcl_mobile/screens/my_tasks.dart';
import 'package:rcl_mobile/screens/my_work.dart';
import 'package:rcl_mobile/screens/work_team.dart';
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;
import 'package:image/image.dart' as img;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, hoCamera, loadFonts, net, pics, settle;

Map<String, dynamic> duty(int id, String name, {String mr = '', int photos = 0, String unit = '', String auto = '', Map? rep}) => {'id': id, 'name': name, 'mr': mr, 'photos': photos, 'unit': unit, 'auto': auto, 'rep': rep};
Map<String, dynamic> rep({bool done = true, String why = '', num? qty, String note = '', int photos = 0, bool voice = false, bool auto = false, bool late = false}) =>
    {'id': 90, 'done': done, 'why': why, 'qty': qty, 'note': note, 'photos': photos, 'voice': voice, 'auto': auto, 'late': late, 'at': '2026-10-14T04:50:00+00:00'};

/// rcl-hr's side, as small as the screens need
Map<String, dynamic> gave(int id, String what, String who, String name, String des, String due, {String status = 'open', bool over = false, Map? done, int papers = 0}) => {
      'id': id, 'what': what, 'due': due, 'over': over, 'today': due == '2026-10-14', 'photo': false, 'status': status, 'by': 'Babu Demo', 'done': done, 'back': null, 'papers': papers, 'reminded': '', 'closed_at': status == 'accepted' ? '2026-10-10T05:00:00Z' : '', //
      'who': {'id': who, 'name': name, 'code': 'E000$who', 'designation': des, 'photo': ''},
      'road': [{'k': 'given', 'at': '2026-10-12T12:00:00Z', 'name': 'Babu Demo', 'note': ''}, if (done != null) {'k': 'done', 'at': done['at'], 'name': name, 'note': ''}],
    };

class Work {
  final sent = <Map>[], files = <String>[];
  List<Map<String, dynamic>> items = [
    duty(1, 'Morning toolbox talk', mr: 'सकाळचा toolbox talk', photos: 1, rep: rep(photos: 1)),
    duty(2, 'Diesel entry', mr: 'डिझेल entry', auto: 'diesel', rep: rep(note: '2 entries in the ERP', auto: true)),
    duty(3, 'Today\'s progress', mr: 'आजचे काम', photos: 1, unit: 'm'),
    duty(4, 'Site photos', mr: 'साइटचे photo', photos: 3),
  ];
  List<Map<String, dynamic>> tasks = [
    {'id': 7, 'what': 'Culvert 12/400 marking', 'due': '2026-10-14', 'over': false, 'today': true, 'photo': true, 'status': 'open', 'by': 'Suresh Kale', 'done': null, 'back': null},
  ];
  List<Map<String, dynamic>> back = [];
  bool isIn = true, busyOnce = false, teamWork = true;
  Map<String, dynamic> mine() {
    final all = items.length + tasks.where((t) => t['status'] == 'open').length, done = items.where((i) => i['rep'] != null).length;
    return {'ok': true, 'ready': true, 'on': all > 0, 'day': '2026-10-14', 'today': '2026-10-14', 'off': '', 'in': isIn, 'over': false, 'n': {'all': all, 'done': done, 'left': all - done, if (isIn) 'pend': all - done}, 'may': {'team': teamWork, 'work': teamWork, 'summary': teamWork}, 'items': items, 'tasks': tasks, 'back': back, 'by': '2026-10-14T12:30:00+00:00', 'start': '2026-10-14T02:30:00.000Z', 'me': {'id': 'e1', 'name': 'Babu Demo', 'code': 'E1'}};
  }

  Map<String, dynamic> person(String id, String name, List<Map<String, dynamic>> i, {int before = 0, bool over = true}) => {'id': id, 'name': name, 'code': 'E000$id', 'designation': 'Site Engineer', 'site': 'S1', 'boss': 'Babu Demo', 'st': i.every((x) => x['rep'] != null) ? 'done' : 'left', 'over': over, 'by': '2026-10-14T12:30:00+00:00', 'n': i.length, 'sent': 0, 'before': before, 'told': '', 'left': [for (final x in i) if (x['rep'] == null) {'name': x['name'], 'mr': x['mr']}], 'items': i};
  /// the tasks he gave
  List<Map<String, dynamic>> given = [
    gave(12, 'Shuttering check at pier P3', '32', 'Vikas Kadam', 'Surveyor', '2026-10-14', status: 'done', done: {'at': '2026-10-14T04:20:00+00:00', 'note': 'Level and props checked. Ready for concrete.', 'photos': 2, 'pdfs': 0, 'voice': false}),
    gave(13, 'Site photos of km 14', '33', 'Ravi Patil', 'Site Engineer', '2026-10-13', over: true),
    gave(14, 'Safety talk attendance sheet', '31', 'Amit Pawar', 'Site Engineer', '2026-10-14', papers: 1),
    for (var i = 0; i < 4; i++) gave(20 + i, 'Old task ${i + 1}', i < 3 ? '32' : '31', i < 3 ? 'Vikas Kadam' : 'Amit Pawar', 'Surveyor', '2026-10-0${i + 1}', status: 'accepted'),
  ];
  final reminded = <String>{};
  Map<String, dynamic> call(Map b) {
    final a = b['action'];
    if (a != 'myWork' || b['brief'] != true) sent.add(Map.of(b));
    switch (a) {
      case 'myWork':
        return mine();
      case 'workTasks':
        final given = b['side'] == 'given', l = given ? this.given : [for (final t in tasks) {...t, 'papers': 0, 'closed_at': '', 'reminded': '', 'road': [{'k': 'given', 'at': '2026-10-13T12:00:00Z', 'name': 'Suresh Kale', 'note': ''}, if (t['done'] != null) {'k': 'done', 'at': '2026-10-14T05:00:00Z', 'name': 'Babu Demo', 'note': ''}], 'who': {'id': '9', 'name': 'Suresh Kale', 'code': 'E00009', 'designation': 'Project Manager', 'photo': ''}}];
        int n(bool Function(Map t) f) => l.where(f).length;
        return {'ok': true, 'side': b['side'], 'today': '2026-10-14', 'n': {'pending': n((t) => t['status'] == 'open' && t['over'] != true), 'overdue': n((t) => t['status'] == 'open' && t['over'] == true), 'review': n((t) => t['status'] == 'done'), 'completed': n((t) => t['status'] == 'accepted')}, 'may': {'give': teamWork}, 'rows': l};
      case 'workTaskRemind':
        return {'ok': true, 'told': true, if (!reminded.add('t${b['id']}')) 'again': true};
      case 'workFileUrl':
        files.add('work/e1/2026-10-14/${b['kind'] == 'voice' ? 'v' : 'p'}${files.length}.jpg');
        return {'ok': true, 'path': files.last, 'url': 'https://photos.test/work/up/${files.length}'};
      case 'workSubmit':
        if (busyOnce) {
          busyOnce = false;
          return {'error': 'HR is very busy right now – please try again.', 'code': 'busy', 'status': 503};
        }
        items = [for (final i in items) i['id'] == b['duty'] ? {...i, 'rep': rep(done: b['done'] == true, why: '${b['why'] ?? ''}', qty: b['qty'] as num?, note: '${b['note'] ?? ''}', photos: (b['files'] as List).length)} : i];
        return mine();
      case 'workTaskDone':
        tasks = [for (final t in tasks) t['id'] == b['id'] ? {...t, 'status': 'done', 'back': null, 'done': {'at': '2026-10-14T05:00:00Z', 'note': b['note'], 'photos': 1, 'voice': false}} : t];
        return mine();
      case 'myWorkScore':
        return {'ok': true, 'month': b['month'] ?? '2026-10', 'today': '2026-10-14', 'on': 23, 'late': 1, 'missed': 1, 'free': 3, 'n': 25, 'pct': 92, 'days': []};
      case 'workTeam':
        final m = [person('32', 'Vikas Kadam', [duty(3, 'Today\'s progress'), duty(4, 'Site photos')]), person('33', 'Ravi Patil', [duty(4, 'Site photos')], before: 2)], s = [person('31', 'Amit Pawar', [duty(3, 'Today\'s progress', unit: 'm', rep: rep(qty: 120, note: 'GSB complete, WMM tomorrow', photos: 2, voice: true))])];
        return {'ok': true, 'today': '2026-10-14', 'day': b['day'] ?? '2026-10-14', 'all': b['all'] == true, 'more': true, 'team': 5, 'n': {'sent': 1, 'left': 2, 'over': 2, 'leave': 1, 'notin': 1}, 'missing': m, 'sent': s, 'away': [{'id': '34', 'name': 'Sunil Jadhav', 'code': 'E00034', 'why': 'leave'}, {'id': '35', 'name': 'Anil More', 'code': 'E00035', 'why': 'notin'}], 'accept': const [], 'tasks': [{'id': 13, 'what': 'Bar bending list', 'due': '2026-10-12', 'over': true, 'today': false, 'photo': false, 'status': 'open', 'by': 'Babu Demo', 'who': {'id': '32', 'name': 'Vikas Kadam', 'code': 'E00032'}}]};
      case 'workRemind':
        return {'ok': true, 'told': true, if (!reminded.add('${b['id']}')) 'again': true};
      case 'workPeople':
        final l = [{'id': '31', 'name': 'Amit Pawar', 'code': 'E00031', 'site': 'S1', 'designation': 'Site Engineer'}, {'id': '32', 'name': 'Vikas Kadam', 'code': 'E00032', 'site': 'S1', 'designation': 'Surveyor'}].where((p) => '${p['name']}'.toLowerCase().contains('${b['q'] ?? ''}'.toLowerCase())).toList();
        return {'ok': true, 'total': l.length, 'people': l};
      case 'workTaskGive':
        return {'ok': true, 'given': true, 'id': 21};
      case 'workTaskDecide':
        given = [for (final t in given) if (t['id'] == b['id']) {...t, 'status': b['ok'] == true ? 'accepted' : 'open', 'closed_at': '2026-10-14T05:30:00Z'} else t];
        return {'ok': true, 'done': true, 'status': b['ok'] == true ? 'accepted' : 'open'};
      case 'workTaskCancel':
        return {'ok': true, 'done': true};
      case 'workFiles':
        return {'ok': true, 'files': [{'kind': 'photo', 'seconds': 0, 'url': 'https://files.test/a.jpg'}, {'kind': 'photo', 'seconds': 0, 'url': 'https://files.test/b.jpg'}, {'kind': 'voice', 'seconds': 12, 'url': 'https://files.test/v.m4a'}]};
      case 'workSummary':
        return {'ok': true, 'day': b['day'] ?? '2026-10-13', 'today': '2026-10-14', 'total': {'n': 54, 'sent': 46, 'overdue': 3}, 'sites': [{'code': 'S1', 'name': 'NH 45 Site', 'n': 20, 'sent': 19, 'late': 1}, {'code': 'R1', 'name': 'RMC Plant', 'n': 16, 'sent': 14, 'late': 0}, {'code': 'H1', 'name': 'Head Office', 'n': 18, 'sent': 13, 'late': 0}], 'again': [{'id': '33', 'name': 'Ravi Patil', 'code': 'E00033', 'site': 'NH 45 Site', 'boss': 'Suresh Kale', 'days': 3}], 'overdue': [{'id': '32', 'name': 'Vikas Kadam', 'code': 'E00032', 'site': 'NH 45 Site', 'boss': 'Suresh Kale', 'what': 'Bar bending list', 'due': '2026-10-12', 'by': 'Suresh Kale'}]};
    }
    return {'error': 'Unknown action.', 'status': 400};
  }
}

void main() {
  setUpAll(loadFonts);
  setUp(() => workHere = true);
  tearDown(() {
    workHere = false;
    Lang.i.set('');
  });

  void phone(WidgetTester t, [Size s = const Size(360, 780)]) {
    t.view.physicalSize = s * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<(FakeServer, Work, HrAsk)> start(WidgetTester t, {void Function(FakeServer, Work)? set, bool old = false}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final w = Work(), srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrTeam = 1;
    if (!old) srv.hrWork = w.call;
    set?.call(srv, w);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 9, 41);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return (srv, w, (Map<String, dynamic> body) => hrAsk(s, body));
  }

  Future<void> open(WidgetTester t, Widget page) async {
    Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(page)).ignore();
    await net(t);
    await net(t);
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 220, scrollable: find.byType(Scrollable).last);
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await net(t);
  }

  String txt(WidgetTester t, String key) => t.widget<Text>(find.byKey(Key(key))).data ?? '';
  Future<void> shot(WidgetTester t, String name) async {
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_$name.png'));
  }

  testWidgets('(3.269.0) nothing for him, but he gave 3: said so, with the way to them – never a bare "nothing"', (t) async {
    phone(t);
    final (srv, w, ask) = await start(t);
    w.tasks.clear();
    Future<Map<String, dynamic>> ask2(Map<String, dynamic> b) async => {...await ask(b), if (b['action'] == 'workTasks' && b['side'] == 'mine') 'given': 3};
    await open(t, MyTasksScreen(ask: ask2));
    expect(find.text('0 for you, 3 given by you'), findsOneWidget);
    expect(find.text('No task for you now'), findsOneWidget);
    expect(txt(t, 'mt-s-given-n'), '3');
    await shot(t, 'tasks_gave');
    await tapKey(t, 'mt-gave-see');
    expect(find.byKey(const Key('mt-gave')), findsNothing);
    expect(srv.hrSent.where((x) => x['action'] == 'workTasks').last['side'], 'given');
  }, tags: 'golden');

  testWidgets('(3.262.0) the list; a report: what is missing is said, sent once after a fault; not done by voice; a task done', (t) async {
    phone(t);
    hoCamera();
    final l0 = voice.listenOnce;
    voice.listenOnce = (lang, heard) async => 'पाऊस झाला';
    addTearDown(() => voice.listenOnce = l0);
    final (_, w, ask) = await start(t);
    await open(t, MyTasksScreen(ask: ask));
    expect(txt(t, 'mt-daily'), '2 of 4 completed');
    expect(find.text('Submit by 18:00'), findsOneWidget);
    expect(find.text('From Suresh Kale'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);
    expect(find.text('To do 1'), findsOneWidget);
    await shot(t, 'work_list');
    // Today's progress: one photo and a quantity
    await tapKey(t, 'mw-i-3');
    await tapKey(t, 'wr-send');
    expect(find.textContaining('Press Done or Not done'), findsOneWidget);
    await tapKey(t, 'wr-done');
    await tapKey(t, 'wr-send');
    expect(find.textContaining('Take the photo'), findsOneWidget);
    await tapKey(t, 'wr-camera');
    expect(find.byKey(const Key('wr-p-0')), findsOneWidget);
    await tapKey(t, 'wr-send');
    expect(find.textContaining('Write how much (m)'), findsOneWidget);
    expect(w.sent.where((x) => x['action'] == 'workSubmit'), isEmpty);
    await t.enterText(find.byKey(const Key('wr-qty')), '120');
    await tapKey(t, 'wr-mic');
    await settle(t, 300);
    await t.drag(find.byKey(const Key('wr-page')), const Offset(0, 600));
    await settle(t, 300);
    await shot(t, 'work_report');
    w.busyOnce = true;
    await tapKey(t, 'wr-send');
    await net(t);
    expect(find.textContaining('Nothing is lost – press Submit again'), findsOneWidget);
    await tapKey(t, 'wr-send');
    await net(t);
    final s = w.sent.where((x) => x['action'] == 'workSubmit').toList();
    expect([s.length, s[0]['client_id'] == s[1]['client_id'], s[1]['duty'], s[1]['done'], s[1]['qty'], (s[1]['files'] as List).length, s[1]['note'], w.files.length], [2, true, 3, true, 120, 1, 'पाऊस झाला', 1], reason: 'the same number; the photo that arrived is not sent twice');
    expect(txt(t, 'mt-daily'), '3 of 4 completed');
    // Site photos: not done, why by voice
    await tapKey(t, 'mw-i-4');
    await tapKey(t, 'wr-not');
    await tapKey(t, 'wr-send');
    expect(find.textContaining('Say or write why'), findsOneWidget);
    await tapKey(t, 'wr-mic');
    await tapKey(t, 'wr-send');
    await net(t);
    final no = w.sent.lastWhere((x) => x['action'] == 'workSubmit');
    expect([no['duty'], no['done'], no['why'], no['files']], [4, false, 'पाऊस झाला', []]);
    // the task: a photo or a PDF is never compulsory (3.267.0)
    await t.drag(find.byKey(const Key('mt-page')), const Offset(0, 900));
    await settle(t, 300);
    await tapKey(t, 'mt-done-7');
    expect(find.text('Mark as done?'), findsOneWidget);
    await shot(t, 's268_task_done');
    await tapKey(t, 'td-send');
    await net(t);
    final dn = w.sent.lastWhere((x) => x['action'] == 'workTaskDone');
    expect([dn['id'], dn['files']], [7, []]);
    expect(find.text('To do 0'), findsOneWidget);
    await tapKey(t, 'mt-n-review');
    expect(find.text('In review'), findsOneWidget, reason: 'the card');
    // what was sent opens to look, and can be corrected
    await tapKey(t, 'mw-i-3');
    expect(find.byKey(const Key('wr-sent')), findsOneWidget);
    expect(find.textContaining('120 m'), findsWidgets);
    await tapKey(t, 'wr-again');
    expect(find.byKey(const Key('wr-done')), findsOneWidget);
    await settle(t, 4000);
  }, tags: ['golden']);

  testWidgets('(3.262.0) HR Home: the card once he is IN; after his OUT what is left is asked – the OUT is marked first; Later; an HR server of before: nothing', (t) async {
    phone(t);
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => jpg;
    addTearDown(() => attendSelfieForTest = null);
    final (srv, w, _) = await start(t);
    await settle(t, 2000);
    await net(t);
    expect(find.textContaining('3 pending'), findsNothing, reason: 'not IN yet: nothing is asked of HR or of him');
    expect(srv.hrSent.where((x) => x['action'] == 'myWork'), isEmpty);
    Future<void> mark(String yes) async {
      final want = srv.hrPunches.length + 1;
      await tapKey(t, 'hh-slide');
      if (yes.isNotEmpty) await tapKey(t, yes);
      for (var i = 0; i < 25 && srv.hrPunches.length < want; i++) {
        await net(t, 1200);
      }
      expect(srv.hrPunches.length, want);
    }

    await mark('');
    for (var i = 0; i < 12 && find.text('3 pending').evaluate().isEmpty; i++) {
      await net(t, 1500);
    }
    expect(find.text('3 pending'), findsOneWidget);
    await settle(t, 500);
    await shot(t, 'work_home');
    expect(w.sent.where((x) => x['action'] == 'myWork'), isEmpty, reason: 'only the counts are asked by Home');
    await mark('so-yes');
    expect(srv.hrPunches.last['kind'], 'out', reason: 'his OUT is marked – before anything is asked');
    for (var i = 0; i < 20 && find.byKey(const Key('wo-sheet')).evaluate().isEmpty; i++) {
      await net(t, 1200);
    }
    expect(txt(t, 'wo-n'), '3 items pending – one minute');
    await settle(t, 400);
    await shot(t, 'work_out');
    await tapKey(t, 'wo-later');
    expect(find.byKey(const Key('wo-sheet')), findsNothing);
    expect(srv.hrPunches.length, 2);
    await settle(t, 6000);
  }, tags: ['golden']);

  testWidgets('(3.262.0) nothing left / an HR server of before: after the OUT nothing is shown', (t) async {
    phone(t);
    final (srv, _, ask) = await start(t, old: true);
    await settle(t, 2500);
    WorkOut.marked.value++;
    for (var i = 0; i < 6; i++) {
      await net(t, 1000);
    }
    expect(find.byKey(const Key('wo-sheet')), findsNothing);
    expect(find.byKey(const Key('hh-work')), findsOneWidget); // (3.265.0) "My task" stands on Home always – his picture
    srv.hrWork = (Work()
          ..items = [duty(1, 'Site photos', photos: 1, rep: rep(photos: 1))]
          ..tasks = [])
        .call;
    final c = t.element(find.byType(Scaffold).first);
    await t.runAsync(() => askWorkAfterOut(c, ask));
    await net(t);
    expect(find.byKey(const Key('wo-sheet')), findsNothing, reason: 'everything is sent');
    await settle(t, 6000);
  });

  testWidgets('(3.262.0) the team: missing, Remind, a task given, accepted / sent back; a person; yesterday; the score', (t) async {
    phone(t);
    final (_, w, ask) = await start(t);
    await open(t, TeamWorkScreen(ask: ask));
    expect(find.text('Vikas Kadam'), findsOneWidget);
    expect(find.textContaining('Day 3 in a row · Site photos'), findsOneWidget);
    await shot(t, 'work_team');
    await tapKey(t, 'wt-r-E00032');
    expect(w.reminded, {'32'});
    expect(find.text('Reminded'), findsOneWidget);
    await settle(t, 3500);
    // one person
    await tapKey(t, 'wt-p-E00031');
    expect(find.text('GSB complete, WMM tomorrow'), findsOneWidget);
    expect(find.byKey(const Key('wf-1')), findsOneWidget);
    expect(find.byKey(const Key('wf-voice')), findsOneWidget);
    await shot(t, 'work_person');
    await tapKey(t, 'hr-back');
    await tapKey(t, 'hr-back');
    // the tasks he gave: by task, by person, search, Remind, Review – send back, accept
    await open(t, MyTasksScreen(ask: ask));
    await tapKey(t, 'mt-s-given');
    expect([find.text('Pending 3').evaluate().length, find.text('All 7').evaluate().length], [1, 1]);
    await shot(t, 'tasks_given');
    await tapKey(t, 'mt-remind-13');
    expect(w.reminded.contains('t13'), isTrue);
    expect(find.text('Reminded'), findsOneWidget);
    await settle(t, 3500);
    await tapKey(t, 'mt-by-person');
    expect(find.text('3 completed'), findsOneWidget);
    await shot(t, 'tasks_people');
    await tapKey(t, 'mt-by-task');
    await t.enterText(find.byKey(const Key('mt-q')), 'safety');
    await settle(t, 300);
    expect(find.textContaining('Pending '), findsOneWidget);
    expect(find.text('Site photos of km 14'), findsNothing);
    await t.enterText(find.byKey(const Key('mt-q')), '');
    await settle(t, 300);
    await tapKey(t, 'mt-review-12');
    expect(txt(t, 'wa-note'), 'Level and props checked. Ready for concrete.');
    await shot(t, 'work_accept');
    await tapKey(t, 'wa-no');
    await tapKey(t, 'wa-no');
    expect(find.textContaining('Write what is still to be done'), findsOneWidget);
    await t.enterText(find.byKey(const Key('wa-why')), 'North side is left');
    await tapKey(t, 'wa-no');
    await net(t);
    final d = w.sent.lastWhere((x) => x['action'] == 'workTaskDecide');
    expect([d['id'], d['ok'], d['note']], [12, false, 'North side is left']);
    await settle(t, 3500);
    // a task
    await tapKey(t, 'mt-new');
    await tapKey(t, 'new-task');
    await tapKey(t, 'wg-send');
    expect(find.textContaining('select the person'), findsOneWidget);
    await tapKey(t, 'wg-to');
    await t.enterText(find.byKey(const Key('ww-q')), 'vikas');
    await settle(t, 500);
    await net(t);
    await tapKey(t, 'ww-E00032');
    await t.enterText(find.byKey(const Key('wg-what')), 'Culvert 12/400 marking पूर्ण करा');
    await tapKey(t, 'wg-d1');
    await shot(t, 'work_give');
    await tapKey(t, 'wg-send');
    await net(t);
    final g = w.sent.lastWhere((x) => x['action'] == 'workTaskGive');
    expect([g['to'], g['what'], g['photo'] == null, '${g['client_id']}'.length >= 8, '${g['due']}'.length], ['32', 'Culvert 12/400 marking पूर्ण करा', true, true, 10]);
    await settle(t, 3500);
    await open(t, WorkSummaryScreen(ask: ask));
    expect(find.text('46 of 54'), findsOneWidget);
    await shot(t, 'work_summary');
    await open(t, WorkScoreScreen(ask: ask));
    expect(txt(t, 'ws-pct'), '92%');
    await shot(t, 'work_score');
    await tapKey(t, 'ws-prev');
    expect(w.sent.last['month'], '2026-09');
    await settle(t, 4000);
  }, tags: ['golden']);

  testWidgets('(3.262.0) 280 wide, big letters, dark, Marathi: nothing runs over', (t) async {
    phone(t);
    final (_, w, ask) = await start(t, set: (srv, w) => w.back = [{'day': '2026-10-13', 'items': [duty(4, 'Site photos', mr: 'साइटचे photo', photos: 3)]}]);
    Lang.i.set('mr');
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await open(t, MyTasksScreen(ask: ask)); // (the pages are looked at – not Home under them)
    t.view.physicalSize = const Size(280, 640) * 3;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(t, 300);
    t.takeException();
    await settle(t, 300);
    for (final p in [MyTasksScreen(ask: ask), WorkReportScreen(ask: ask, what: w.items[3], day: '2026-10-14'), TeamWorkScreen(ask: ask), GiveTaskScreen(ask: ask), TaskScreen(ask: ask, task: w.given.first, given: true, today: '2026-10-14'), MyTasksScreen(ask: ask, given: true), WorkSummaryScreen(ask: ask), WorkScoreScreen(ask: ask)]) {
      await open(t, p);
      if (p is WorkReportScreen) await tapKey(t, 'wr-done');
      for (var i = 0; i < 6; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, -420));
        await settle(t, 150);
      }
      final ex = t.takeException();
      if (ex is FlutterError) debugPrint(ex.toStringDeep());
      expect(ex, isNull, reason: '${p.runtimeType}');
      if (p is MyTasksScreen) {
        await t.drag(find.byType(ListView).last, const Offset(0, 4000));
        await settle(t, 300);
        await shot(t, 'work_list_dark_mr');
      }
    }
    await settle(t, 4000);
  }, tags: ['golden']);
}
