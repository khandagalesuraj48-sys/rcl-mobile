// (3.265.0, 28-12-2026 – his words: "home screen mala scroll nahi zali pahije … konta hi mobile aso foldable asla tari"; "3 line war click kel ki design … adhi hoti tashi return"; "pratek modual madhun modual change krta yeil"; "ek seprate chat box";
// "working hours … konalach dakhwaycha nahiye"; "network ms … only super admin") HR HOME ON ONE SCREEN · CHANGE MODULE · THE ☰ MENU OF BEFORE · MESSAGES · MY TEAM – against the test server; made-up people.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/chat_seal.dart';
import 'package:rcl_mobile/core/chat_voice.dart';
import 'package:rcl_mobile/core/hr_vault.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attach_box.dart' show pickAttFiles;
import 'package:rcl_mobile/screens/hr_places.dart' show StillMap, StillMapState;
import 'package:rcl_mobile/ui/one_screen.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'my_team_home_test.dart' show person;
import 'screens_test.dart' show loadFonts, net, pics;

Future<void> tapKey(WidgetTester t, String key) async {
  if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 200, scrollable: find.byType(Scrollable).hitTestable().first);
  final f = find.byKey(Key(key)).hitTestable().evaluate().isNotEmpty ? find.byKey(Key(key)).hitTestable() : find.byKey(Key(key));
  await t.ensureVisible(f.first);
  await t.pump(const Duration(milliseconds: 50));
  await t.tap(f.first);
  await net(t);
}

/// rcl-hr's Messages, as small as the screens need
class Chat {
  final sent = <Map>[], asked = <Map>[];
  bool cut = false;
  int unread = 3;

  /// Ganesh's phone (its key is there from the start) and what the app said of its own key
  final peer = ChatSeal.other();
  String myKid = '';
  final keys = <String, String>{}, put = <String, List<int>>{};
  bool newApp = true;
  Map<String, dynamic> who(String id, String name, String code) => {'id': id, 'name': name, 'code': code, 'designation': 'Supervisor', 'photo': '', 'left': false};
  late List<Map<String, dynamic>> msgs = [
    {'id': 1, 'mine': true, 'text': 'Why are you late today?', 'at': '2026-10-14T03:54:00Z', 'files': [], 'about': {'day': '2026-10-14', 'in': '09:22', 'late': 22}},
    {'id': 2, 'mine': false, 'text': 'Sir, the tyre was punctured on the way.', 'at': '2026-10-14T03:55:00Z', 'files': [{'k': 'photo', 'n': 'Tyre.jpg', 's': 9, 't': 'x.y'}]},
    {'id': 3, 'mine': true, 'text': 'OK. See this plan and start work.', 'at': '2026-10-14T03:57:00Z', 'files': [{'k': 'pdf', 'n': 'Today work plan.pdf', 's': 9, 't': 'x.z'}]},
  ];
  Map<String, dynamic> call(Map b) {
    asked.add(b);
    switch ('${b['action']}') {
      case 'chatHome':
        return {'ok': true, 'on': true, 'unread': unread};
      case 'chatList':
        return {
          'ok': true, 'me': 'me', 'unread': unread,
          'rows': [
            {'id': 5, 'who': who('g', 'Ganesh Pawar', 'E00031'), 'last': 'Yes Sir, starting now', 'at': '2026-10-14T03:59:00Z', 'mine': false, 'n': 3},
            {'id': 6, 'who': who('a', 'Amit Patil', 'E00003'), 'last': 'Culvert photos sent', 'at': '2026-10-13T08:00:00Z', 'mine': true, 'n': 0},
          ],
          'reqs': [
            {'kind': 'leave', 'id': 44, 'own': false, 'emp': 'y', 'status': 'pending', 'day': '2026-10-30', 'to': '2026-10-31', 'waits': false, 'at': '2026-10-13T09:00:00Z', 'last': 'Who takes your work?', 'mine': true, 'who': who('y', 'Yogesh Bhosale', 'E00033'), 'talk': [{'who': 'asked', 'name': 'Sujit Mule', 'note': 'Who takes your work?', 'at': '2026-10-13T09:00:00Z'}, {'who': 'answered', 'name': 'Yogesh Bhosale', 'note': 'Ganesh Pawar', 'at': '2026-10-13T09:10:00Z', 'files': [{'k': 'pdf', 'n': 'Handover.pdf', 's': 9, 't': 'x.q'}]}]},
          ],
        };
      case 'chatOpen':
        unread = 0;
        return {'ok': true, 'id': 5, 'who': who('g', 'Ganesh Pawar', 'E00031'), 'write': true, 'more': false, 'seen': 1, 'msgs': msgs, 'kid': newApp ? peer.kid : '', 'my_kid': myKid, 'keys': {...keys, if (newApp) peer.kid: peer.pub}, 'online': true, 'seen_at': ''};
      case 'chatKey':
        myKid = '${b['kid']}';
        keys[myKid] = '${b['pub']}';
        return {'ok': true, 'kid': myKid};
      case 'chatReact':
        msgs = [for (final m in msgs) m['id'] == b['id'] ? {...m, 'react': {'me': b['r'], 'other': ''}} : m];
        return {'ok': true, 'r': b['r']};
      case 'chatPinOpen':
        return {'ok': true, 'has': false};
      case 'chatPinSave':
        return {'ok': true};
      case 'chatSend':
        sent.add(b);
        if (cut) {
          cut = false;
          return {'error': 'HR is busy – please try again.', 'code': 'x', 'status': 409};
        }
        final m = {'id': msgs.length + 1, 'mine': true, 'text': '', 'enc': b['enc'], 'kind': b['kind'], 'at': '2026-10-14T04:10:00Z', 'files': [for (final _ in b['files'] as List) {'k': 'bin', 'n': '', 's': 1, 't': 'x.n'}]};
        msgs = [...msgs, m];
        return {'ok': true, 'id': 5, 'msg': m};
      case 'chatPeople':
        return {'ok': true, 'total': 1, 'people': [{...who('g', 'Ganesh Pawar', 'E00031'), 'why': 'team'}]};
      case 'chatFileUrl':
        return {'ok': true, 'path': b['kind'] == 'bin' ? 'chat/f/1.bin' : 'chat/f/1.jpg', 'url': 'https://photos.test/hr-docs/chat/f/1.jpg'};
      case 'chatFile':
        return {'ok': true, 'url': 'https://photos.test/hr-docs/chat/f/1.jpg'};
    }
    return {'error': 'no', 'status': 400};
  }
}

var box = Chat();

void main() {
  setUp(() async {
    box = Chat();
    ChatSeal.here = true;
    ChatSeal.i.forget();
    HrVault.keep = MemoryKeep();
    await box.peer.open('ganesh');
  });
  setUpAll(loadFonts);
  // rcl-hr's own recorded answers of My team (made-up people – see team_tv_test.dart)
  final tv = jsonDecode(utf8.decode(gzip.decode(File('test/fixtures/tv/answers.json.gz').readAsBytesSync()))) as Map;
  Map? chain(Map b) {
    final q = jsonEncode({for (final k in b.keys.map((k) => '$k').toList()..sort()) k: b[k]});
    return (tv['people']['manager'] as Map)[q] as Map?;
  }

  void phone(WidgetTester t, {double w = 384, double h = 832, bool dark = false, double text = 1}) {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = Size(w * 2, h * 2);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// HR's Home. [full] – a site with Vehicle and HR, two sites, HR's office; else a person of "My HR" at one site
  Future<(Session, FakeServer)> home(WidgetTester t, {bool full = true, int team = 12, bool onb = true, bool whole = false, bool chat = true, bool work = true}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrV198 = true
      ..hrTeamToday = '2026-10-14'
      ..hrTv = whole ? chain : null
      ..hrQuick = {
        'approvals': {'ok': true, 'may': full, 'count': 4},
        'onboarding': {'ok': true, 'may': full && onb, 'count': 1},
        'requests': {'ok': true, 'may': true, 'pending': 1},
        if (full) 'small': {'ok': true, 'may': true, 'mark': true},
      };
    if (!full) {
      srv
        ..hrKey = 'hrme'
        ..hrOnlyUser = true;
    }
    if (work) {
      srv.hrWork = (b) => {'ok': true, 'ready': true, 'on': true, 'day': '2026-10-14', 'today': '2026-10-14', 'off': '', 'in': true, 'over': false, 'n': {'all': 5, 'done': 2, 'left': 3}, 'may': {'team': false, 'work': false, 'summary': false}, 'items': [], 'tasks': [], 'back': []};
    }
    if (chat) srv.hrChat = box.call;
    srv.hrTeamPeople = [for (var i = 0; i < team; i++) person(i, i < 9 ? 'in' : 'not', inAt: i < 9 ? '08:52' : '', photo: false)];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
      if (full) await s.chooseSite('S1');
    });
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    if (full) await tapKey(t, 'mods-hr');
    await net(t);
    await net(t);
    return (s, srv);
  }

  Finder k(String x) => find.byKey(Key(x));
  List<String> rows(WidgetTester t, List<String> keys) => [for (final x in keys) if (k(x).evaluate().isNotEmpty) x];
  const parts = ['hh-id', 'hh-hero', 'hh-team', 'hh-work', 'hh-quick', 'hh-places'];
  const sizes = [('412', 412.0, 868.0, 1.0), ('360', 360.0, 640.0, 1.0), ('360big', 360.0, 640.0, 1.6), ('280', 280.0, 653.0, 1.0), ('717', 717.0, 800.0, 1.0), ('land', 800.0, 360.0, 1.0), ('tablet', 820.0, 1180.0, 1.0)];

  testWidgets('HR Home stands on ONE screen at every size – nothing scrolls, nothing is under the bar, every part is there', (t) async {
    for (final (name, w, h, text) in sizes) {
      phone(t, w: w, h: h, text: text);
      await home(t);
      await t.pump(const Duration(seconds: 3));
      await net(t);
      expect(rows(t, parts), parts, reason: name);
      final pos = t.state<ScrollableState>(find.descendant(of: k('hr-home'), matching: find.byType(Scrollable)).first).position;
      expect(pos.maxScrollExtent, 0, reason: '$name: no scroll');
      final foot = t.getTopLeft(k('hr-nav')).dy;
      for (final x in parts) {
        final r = t.getRect(k(x));
        expect(r.bottom, lessThanOrEqualTo(foot + 1), reason: '$name $x above the bar');
        expect(r.left >= 0 && r.right <= w + .5, isTrue, reason: '$name $x inside the width');
        expect(k(x).hitTestable(), findsWidgets, reason: '$name $x can be pressed');
      }
      final all = t.renderObjectList<RenderOneScreen>(find.byType(OneScreen));
      expect(all.every((r) => r.scale > .55), isTrue, reason: '$name: ${all.map((r) => r.scale)}');
      expect(t.takeException(), isNull, reason: name);
      await t.drag(k('hr-home'), const Offset(0, -300));
      await t.pump();
      expect(pos.pixels, 0);
    }
  });

  testWidgets('Home: the blue card, no hours, My team | My task, no "For you"', (t) async {
    phone(t);
    await home(t);
    await t.pump(const Duration(seconds: 3));
    await net(t);
    expect(t.widget<Text>(k('hh-code')).data, 'E00012');
    expect(t.widget<Text>(k('hh-dept')).data, 'Projects');
    expect(t.widget<Text>(k('hh-boss')).data, 'Amit Patil');
    expect(t.widget<Text>(k('hh-team-n')).data, contains('people'));
    expect(t.widget<Text>(k('hh-work-n')).data, 'Today', reason: 'asked only once he is IN');
    expect(t.widget<Text>(k('hh-chat-n')).data, '3');
    for (final x in ['hh-site', 'hh-mods', 'net-chip', 'hh-week']) {
      expect(k(x), findsNothing, reason: x);
    }
    expect(find.textContaining(RegExp(r'\d+ ?(ms|hr)\b')), findsNothing);
    expect(k('hh-for'), findsNothing, reason: '(3.266.0)');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.267.0) the map of Home stands still: the clock, his place read again, Home read again, a line above it – the SAME map, one size; he moves far: made once more', (t) async {
    phone(t);
    await home(t);
    await t.pump(const Duration(seconds: 3));
    await net(t);
    final kit = AttendKit.kit as FakeAttendKit, map = t.state<StillMapState>(find.byType(StillMap)), el = t.element(k('hh-map')), size = t.renderObject<RenderBox>(k('hh-map')).size, made = map.made;
    for (var i = 0; i < 8; i++) {
      kit.lat += i.isEven ? .00009 : -.00009; // some 10 m, as a phone lying on a table says
      await t.pump(const Duration(seconds: 15));
      await net(t);
    }
    await t.pump(const Duration(minutes: 2));
    await t.drag(k('hr-home'), const Offset(0, 400)); // pulled down: everything read again
    await t.pump(const Duration(seconds: 1));
    await net(t);
    await t.pump(const Duration(seconds: 2));
    expect([map.mounted, map.made, identical(el, t.element(k('hh-map'))), t.renderObject<RenderBox>(k('hh-map')).size == size], [true, made, true, true], reason: 'the same map');
    kit.lat += .02;
    await t.pump(const Duration(seconds: 15));
    await net(t);
    expect([map.mounted, map.made, identical(el, t.element(k('hh-map')))], [true, made + 1, true], reason: 'he is somewhere else: its pins once more, never a new map');
    expect(t.takeException(), isNull);
  });

  testWidgets('Change module: the modules, then the sites; another module of this site; another site; the same button in Vehicle', (t) async {
    phone(t);
    final (s, _) = await home(t);
    await tapKey(t, 'hh-switch');
    expect(k('mod-hr'), findsOneWidget);
    expect(k('mod-mechanical'), findsOneWidget);
    await tapKey(t, 'mod-mechanical');
    if (k('mod-site-S1').evaluate().isNotEmpty) await tapKey(t, 'mod-site-S1');
    await t.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 8; i++) {
      await net(t);
    }
    expect(s.modPick, 'mechanical');
    expect(s.stage, Stage.ready);
    expect(k('mod-veil'), findsNothing, reason: 'the veil is gone');
    expect(k('hr-home'), findsNothing);
    // from Vehicle to HR of another site
    final other = s.sites.firstWhere((x) => x.code != 'S1' && (x.module('hr') != null || x.module('hrme') != null), orElse: () => s.sites.first);
    await t.tap(find.text('Change module').first);
    await net(t);
    await tapKey(t, 'mod-hr');
    if (k('mod-site-${other.code}').evaluate().isNotEmpty) await tapKey(t, 'mod-site-${other.code}');
    for (var i = 0; i < 8; i++) {
      await net(t);
    }
    expect(s.site?.code, other.code);
    expect(s.showHr, isTrue);
    expect(k('mod-veil'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('one module at one site: no "Change module"', (t) async {
    phone(t);
    await home(t, full: false, team: 0);
    expect(k('hh-switch'), findsNothing);
    expect(k('hh-team'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('the ☰ menu of before: its head, cards, round signs, settings; Network the Super Admin\'s alone; sign out asked', (t) async {
    phone(t);
    final (s, _) = await home(t);
    await tapKey(t, 'nav-me');
    expect(rows(t, ['me-bridge', 'me-face', 'me-name', 'me-details', 'me-docs', 'me-policies', 'me-ourteam', 'me-assets', 'me-small', 'me-newemp', 'me-transfers', 'me-phones']).length, 12);
    expect(k('me-net'), s.superAdmin ? findsOneWidget : findsNothing);
    for (final x in ['me-mods', 'me-site', 'me-team']) {
      expect(k(x), findsNothing, reason: x);
    }
    s.superAdmin = !s.superAdmin;
    await tapKey(t, 'nav-me');
    await tapKey(t, 'nav-me');
    expect(k('me-net'), s.superAdmin ? findsOneWidget : findsNothing);
    await tapKey(t, 'me-attpolicy');
    expect(k('policy-page'), findsOneWidget);
    await tapKey(t, 'hr-back');
    await tapKey(t, 'me-update');
    expect(k('upd-page'), findsOneWidget);
    await tapKey(t, 'hr-back');
    await tapKey(t, 'me-out');
    await t.tap(find.text('Cancel'));
    await net(t);
    expect(k('me-page'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Messages: the list, a conversation, a fault and "send again" with the same number, a photo, a request\'s chat', (t) async {
    phone(t);
    await home(t);
    await t.pump(const Duration(seconds: 3));
    await net(t);
    await tapKey(t, 'hh-chat');
    expect(k('msg-5'), findsOneWidget);
    expect(k('msg-req-leave-44'), findsOneWidget);
    await tapKey(t, 'msg-req-leave-44');
    expect(k('msg-talk'), findsOneWidget);
    expect(find.text('Handover.pdf'), findsOneWidget);
    await tapKey(t, 'hr-back');
    await tapKey(t, 'msg-5');
    expect(k('chat-1'), findsOneWidget);
    expect(find.text('IN 09:22 · 22 min late'), findsOneWidget);
    expect(find.text('Today work plan.pdf'), findsOneWidget);
    box.cut = true;
    await t.enterText(k('chat-box'), 'Send me a photo\nafter lunch');
    await t.pump();
    await tapKey(t, 'chat-send');
    expect(k('chat-again'), findsOneWidget);
    await tapKey(t, 'chat-again');
    expect(k('chat-again'), findsNothing);
    expect([for (final x in box.sent) x['client_id']].toSet().length, 1, reason: 'the same number');
    expect(box.sent.length, 2);
    final was = pickAttFiles;
    pickAttFiles = (how, room) async => [(name: 'Site.jpg', bytes: kTinyPng)];
    addTearDown(() => pickAttFiles = was);
    await tapKey(t, 'chat-clip');
    await tapKey(t, 'att-gallery');
    await net(t);
    await net(t);
    await net(t);
    expect(k('held-x-0'), findsOneWidget);
    await tapKey(t, 'chat-send');
    expect((box.sent.last['files'] as List).single['path'], 'chat/f/1.bin');
    expect(t.takeException(), isNull);
  });

  testWidgets('Messages locked end to end: nothing readable goes out; the other phone opens it; a reply, a sign, a voice; an app of before is said', (t) async {
    phone(t);
    await home(t);
    await t.pump(const Duration(seconds: 3));
    await net(t);
    await tapKey(t, 'hh-chat');
    await tapKey(t, 'msg-5');
    expect(box.myKid, ChatSeal.i.kid);
    expect(find.text('Online'), findsOneWidget);
    await t.runAsync(() async {
      box.peer.learn(box.keys);
      box.msgs = [...box.msgs, {'id': 9, 'mine': false, 'text': '', 'kind': 'text', 'enc': await box.peer.seal({'t': 'The culvert is ready'}, box.myKid), 'at': '2026-10-14T04:00:00Z', 'files': []}];
      final x = ChatSeal.other(); // a phone he does not have any more
      HrVault.keep = MemoryKeep();
      await x.open('old');
      x.learn(box.keys);
      x.known[box.peer.kid] = box.peer.pub;
      box.msgs = [...box.msgs, {'id': 10, 'mine': false, 'text': '', 'kind': 'text', 'enc': await x.seal({'t': 'old words'}, box.peer.kid), 'at': '2026-10-14T04:01:00Z', 'files': []}];
    });
    await t.pump(const Duration(seconds: 21));
    await net(t);
    await net(t);
    expect(find.text('The culvert is ready'), findsOneWidget);
    expect(find.textContaining('it was sent to your other phone'), findsOneWidget);
    await t.longPress(find.text('The culvert is ready'));
    await net(t);
    await tapKey(t, 'sign-like');
    expect(k('react-like'), findsOneWidget);
    await t.longPress(find.text('The culvert is ready'));
    await net(t);
    await tapKey(t, 'msg-reply');
    expect(k('chat-reply'), findsOneWidget);
    await t.enterText(k('chat-box'), 'Very good work');
    await t.pump();
    await tapKey(t, 'chat-send');
    await net(t);
    final one = box.sent.last;
    expect(jsonEncode(one).contains('Very good'), isFalse);
    expect(one.containsKey('text'), isFalse);
    final opened = await t.runAsync(() => box.peer.read(one['enc']));
    expect(opened!['t'], 'Very good work');
    expect((opened['r'] as Map)['t'], 'The culvert is ready');
    expect(find.text('Very good work'), findsOneWidget);
    ChatVoice.fake = () => kTinyPng;
    addTearDown(() => ChatVoice.fake = null);
    await tapKey(t, 'chat-mic');
    await t.pump(const Duration(seconds: 1));
    await tapKey(t, 'mic-send');
    for (var i = 0; i < 5; i++) {
      await net(t);
    }
    expect(box.sent.last['kind'], 'voice');
    expect((await t.runAsync(() => box.peer.read(box.sent.last['enc'])))!['f'][0]['t'], 'voice');
    expect(k('voice-play'), findsOneWidget);
    box.newApp = false;
    await t.pump(const Duration(seconds: 21));
    await net(t);
    expect(k('chat-nokey'), findsOneWidget);
    expect(k('chat-box'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('My team: no "You", no hours; the message button carries what it is about', (t) async {
    phone(t, h: 1190);
    await home(t, whole: true);
    await tapKey(t, 'hh-team');
    await net(t);
    expect(find.text('You'), findsNothing);
    expect(find.textContaining('hours'), findsNothing);
    await t.tap(find.byWidgetPredicate((w) => '${w.key}'.contains('tv-t-')).first);
    await net(t);
    await net(t);
    final b = find.byWidgetPredicate((w) => w is IconButton && '${w.key}'.contains('tv-msg-'));
    expect(b, findsWidgets);
    await t.ensureVisible(b.first);
    await t.pump();
    await t.tap(b.first);
    await net(t);
    expect(k('chat-page'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('an HR server without Messages: no sign on Home', (t) async {
    phone(t);
    await home(t, chat: false);
    await t.pump(const Duration(seconds: 3));
    await net(t);
    expect(k('hh-chat'), findsNothing);
    expect(k('hh-bell'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('pictures: another module opens – the gold on navy (3.266.0)', (t) async {
    phone(t);
    await home(t);
    await tapKey(t, 'hh-switch');
    await t.tap(k('mod-mechanical'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    if (k('mod-site-S1').evaluate().isNotEmpty) await t.tap(k('mod-site-S1'));
    for (var i = 0; i < 9; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(k('mod-veil'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s266_open.png'));
    for (var i = 0; i < 8; i++) {
      await net(t);
    }
  }, tags: 'golden');

  testWidgets('pictures', (t) async {
    Future<void> shot(String n) async {
      await pics(t);
      await t.pump(const Duration(milliseconds: 100));
      expect(t.takeException(), isNull, reason: n);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s265_$n.png'));
    }

    for (final (name, w, h, text) in sizes) {
      phone(t, w: w, h: h, text: text);
      await home(t);
      await t.pump(const Duration(seconds: 3));
      await net(t);
      await shot('home_$name');
    }
    for (final (name, lang, w, h, dark) in [('en', 'en', 412.0, 868.0, false), ('dark', 'en', 412.0, 868.0, true), ('mr', 'mr', 360.0, 740.0, false), ('hi', 'hi', 360.0, 740.0, false), ('small', 'en', 280.0, 653.0, false)]) {
      await t.runAsync(() => Lang.i.set(lang));
      phone(t, w: w, h: h, dark: dark);
      await home(t, whole: true);
      await t.pump(const Duration(seconds: 3));
      await net(t);
      if (name != 'en') await shot('home_$name');
      await tapKey(t, 'hh-switch');
      await shot('mods_$name');
      if (k('mod-hr').evaluate().isNotEmpty) await tapKey(t, 'mod-hr');
      if (k('mod-title').evaluate().isNotEmpty) await shot('sites_$name');
      while (k('mod-sheet').evaluate().isNotEmpty) {
        await t.tapAt(const Offset(20, 40));
        await net(t);
      }
      await tapKey(t, 'nav-me');
      await shot('menu_$name');
      await tapKey(t, 'nav-me');
      await tapKey(t, 'hh-chat');
      await shot('messages_$name');
      await tapKey(t, 'msg-5');
      await shot('chat_$name');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'nav-att');
      await shot('attendance_$name');
      await tapKey(t, 'nav-leave');
      await shot('leave_$name');
      await tapKey(t, 'nav-home');
      await tapKey(t, 'hh-team');
      await shot('team_$name');
    }
    await t.runAsync(() => Lang.i.set('en'));
  }, tags: 'golden');
}
