// (3.265.0, 28-12-2026) GREETINGS AFTER IN / OUT · BIRTHDAYS · A MESSAGE TO EVERYBODY · LION'S LOOK AT A TEAM – against the test server; made-up people.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/cheer.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/cheer_screens.dart';
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk;
import 'package:rcl_mobile/screens/team_insight.dart';
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'home_one_test.dart' show tapKey;
import 'package:rcl_mobile/screens/hr_me.dart' show MyTeamScreen;
import 'screens_test.dart' show loadFonts, net, pics;

class Hr {
  final asked = <Map>[];
  String first = 'Rahul';
  bool vip = false, bday = false, post = false, may = true;
  final wished = <String>{};
  Map<String, dynamic> g(int id, String side, String t, String x, String scene) => {'id': id, 'side': side, 'mood': 'work', 'scene': scene, 'pic': '', 'words': {'en': [t, x], 'mr': ['सुप्रभात, {name}!', 'आज बांधलेला एक मीटर रस्ता उद्या हजारो प्रवास सोपे करतो.'], 'hi': ['सुप्रभात, {name}!', 'आज का एक मीटर रास्ता कल हज़ारों सफ़र आसान करेगा।']}};
  Map<String, dynamic> call(Map b) {
    asked.add(b);
    switch ('${b['action']}') {
      case 'cheerHome':
        return {
          'ok': true, 'on': true, 'today': '2026-10-14', 'first': first, 'may_post': may,
          'greets': [g(1, 'in', 'Good morning, {name}!', 'What we build today will carry people for the next fifty years. Give it your best.', 'team'), g(2, 'out', 'Well done today, {name}!', 'Your family is waiting. Phone down, stories up.', 'home'), g(3, 'bday', 'Happy birthday, {name}!', 'The whole team wishes you health, luck and long roads.', 'cake')],
          'bday': bday ? {'today': true, 'day': '2026-10-14', 'last': '2026-10-15', 'all_thanked': false, 'wishes': [{'id': 7, 'vip': vip, 'by': 'Sujit Demo', 'code': 'E1', 'designation': 'Director', 'photo': '', 'card': 'gfire', 'text': 'Many happy returns of the day!', 'pic': '', 'at': '2026-10-14T03:00:00Z', 'thanked': false}, {'id': 8, 'by': 'Amit Demo', 'code': 'E2', 'designation': 'Engineer', 'photo': '', 'card': 'cake', 'text': 'Keep smiling!', 'pic': '', 'at': '2026-10-14T03:10:00Z', 'thanked': true}]} : null,
          'near': [{'id': 'r', 'name': 'Ganesh Pawar', 'site': 'S1', 'designation': 'Supervisor', 'in': 0, 'day': '2026-10-14', 'photo': '', 'wished': wished.contains('r')}, {'id': 'q', 'name': 'Yogesh Bhosale', 'site': 'TT', 'site_name': 'Trump Tower', 'designation': 'Driver', 'in': 3, 'day': '2026-10-17', 'photo': '', 'wished': false}],
          'posts': post ? [{'id': 4, 'kind': 'md', 'topic': 'win', 'by': 'Sujit Demo', 'role': 'Director', 'title': 'The bridge is ready', 'text': 'Two months early. Every one of you built it.', 'pic': '', 'gif': false, 'at': '2026-10-14T03:00:00Z'}] : [],
          'thanks': [],
        };
      case 'wishSend':
        wished.add('${b['to']}');
        return {'ok': true};
      case 'postSeen':
        post = false;
        return {'ok': true};
      case 'postList':
        return {'ok': true, 'posts': [{'id': 4, 'topic': 'win', 'title': 'The bridge is ready', 'text': '', 'pic': '', 'seen': 212, 'of': 293, 'liked': 188, 'waits': false}], 'sites': [{'code': 'S1', 'name': 'NH 848'}, {'code': 'TT', 'name': 'Trump Tower'}], 'depts': []};
      case 'teamInsight':
        Map p(String id, String n, String dots, int late, int avg) => {'id': id, 'name': n, 'code': id, 'designation': 'Engineer', 'photo': '', 'dots': dots, 'late': late, 'late_avg': avg, 'half': 0, 'absent': 0, 'leave': 0, 'off': 0, 'worked': 22};
        return {'ok': true, 'month': '2026-10', 'months': ['2026-10', '2026-09'], 'n': {'ontime': 1, 'late': 2, 'off': 0, 'half': 0}, 'lists': {'ontime': ['E7'], 'late': ['E3', 'E4'], 'off': [], 'half': []}, 'people': {'E3': p('E3', 'Amit Patil', 'ooloollooo', 6, 24), 'E4': p('E4', 'Ravi Jadhav', 'oolooooloo', 4, 15), 'E7': p('E7', 'Suresh More', 'oooooooooo', 0, 0)}};
    }
    return {'ok': true};
  }
}

void main() {
  setUpAll(loadFonts);
  var hr = Hr();
  final played = <String>[];
  setUp(() {
    hr = Hr();
    played.clear();
    LionSound.fake = played.add;
    Cheer.i.reset();
  });
  tearDown(() => LionSound.fake = null);

  void phone(WidgetTester t, {double w = 384, double h = 832, bool dark = false}) {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = Size(w * 2, h * 2);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Future<Session> home(WidgetTester t, {bool cheer = true}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrV198 = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true;
    if (cheer) srv.hrCheer = hr.call;
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await t.pump(const Duration(seconds: 4));
    await net(t);
    return s;
  }

  Finder k(String x) => find.byKey(Key(x));
  void go(WidgetTester t, Widget w) => Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(w)).ignore();

  testWidgets('a message to everybody comes over Home once; "Congratulate" goes to HR; birthdays: a wish with a card', (t) async {
    phone(t);
    hr.post = true;
    await home(t);
    expect(k('post-pop'), findsOneWidget);
    expect(find.text('The bridge is ready'), findsOneWidget);
    await tapKey(t, 'post-like');
    expect(k('post-pop'), findsNothing);
    expect(hr.asked.where((b) => b['action'] == 'postSeen').single['like'], true);
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-bdays');
    expect(find.text('Ganesh Pawar'), findsOneWidget);
    await tapKey(t, 'wish-to-r');
    await tapKey(t, 'card-gcake');
    await t.enterText(k('wish-box'), 'Happy birthday Ganesh');
    await tapKey(t, 'wish-send');
    final w = hr.asked.where((b) => b['action'] == 'wishSend').single;
    expect([w['to'], w['card'], w['text']], ['r', 'gcake', 'Happy birthday Ganesh']);
    expect(k('wished-r'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a wish of a person HR chose: over the whole screen, once, in its own look and in English; thanked there; first and gold on his page', (t) async {
    phone(t);
    hr
      ..bday = true
      ..vip = true
      ..first = 'Asha';
    await t.runAsync(() => Lang.i.set('mr'));
    await home(t);
    expect(find.text('Happy Birthday,'), findsOneWidget, reason: 'English, whatever the app\'s language');
    await tapKey(t, 'bday-close');
    await net(t);
    expect(k('vip-page'), findsOneWidget);
    expect(find.text('A Special Birthday Wish'), findsOneWidget);
    expect(find.text('Sujit Demo'), findsOneWidget);
    await tapKey(t, 'vip-thank-7');
    await tapKey(t, 'thank-send');
    expect(hr.asked.where((b) => b['action'] == 'wishThank').single['id'], 7);
    await tapKey(t, 'vip-x');
    await net(t);
    expect(k('vip-page'), findsNothing);
    await t.runAsync(() => Lang.i.set('en'));
    expect(t.takeException(), isNull);
  });

  testWidgets('his own birthday: opens once a day by itself, with the sound; one person thanked; everybody thanked', (t) async {
    phone(t);
    hr.bday = true;
    await home(t);
    expect(k('bday-page'), findsOneWidget);
    expect(played, contains('bday'));
    expect(k('bday-title'), findsOneWidget);
    await tapKey(t, 'bday-see');
    await tapKey(t, 'wish-thank-7');
    await t.enterText(k('thank-box'), 'Thank you sir');
    await tapKey(t, 'thank-send');
    expect(hr.asked.where((b) => b['action'] == 'wishThank').single['text'], 'Thank you sir');
    await t.pump(const Duration(seconds: 3));
    await tapKey(t, 'bday-all');
    await tapKey(t, 'post-send');
    expect(hr.asked.where((b) => b['action'] == 'thanksAll'), hasLength(1));
    expect(t.takeException(), isNull);
  });

  testWidgets('who may send: the list, a new message to one site, asked first; who may not: no row', (t) async {
    phone(t);
    await home(t);
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-posts');
    expect(find.text('212 of 293 saw it'), findsOneWidget);
    await tapKey(t, 'post-add');
    await t.enterText(k('post-title'), 'Well done');
    await tapKey(t, 'to-TT');
    await tapKey(t, 'post-look');
    expect(k('post-pop'), findsOneWidget);
    await tapKey(t, 'post-close');
    await tapKey(t, 'post-send');
    expect(hr.asked.any((b) => b['action'] == 'postSave'), isFalse, reason: 'asked first');
    await t.tap(find.widgetWithText(FilledButton, 'Send').last);
    await net(t);
    expect(hr.asked.where((b) => b['action'] == 'postSave').single['sites'], ['TT']);
    hr.may = false;
    Cheer.i.reset();
    await home(t);
    await tapKey(t, 'nav-me');
    expect(k('me-posts'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('the greeting: the app\'s language, the sound; an HR server of before: nothing of it', (t) async {
    phone(t, w: 320, h: 560);
    await home(t);
    go(t, GreetPage(kind: 'in', time: '08:58', place: 'NH 848', g: Cheer.i.pick('in')!));
    await net(t);
    expect(find.text('Good morning, Rahul!'), findsOneWidget);
    expect(played.last, 'in');
    await tapKey(t, 'att-ok');
    expect(k('att-ok-page'), findsNothing);
    await t.runAsync(() => Lang.i.set('mr'));
    expect(Cheer.i.pick('in')!.title, 'सुप्रभात, Rahul!');
    await t.runAsync(() => Lang.i.set('en'));
    Cheer.i.reset();
    await home(t, cheer: false);
    expect(Cheer.i.on, isFalse);
    expect(Cheer.i.pick('in'), isNull);
    expect(k('hh-hero'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Lion\'s look: the lists, well done', (t) async {
    phone(t);
    final s = await home(t);
    go(t, TeamInsightScreen(ask: (b) => hrAsk(s, b)));
    await net(t);
    expect(k('ti-p-E3'), findsOneWidget);
    await tapKey(t, 'ti-ontime');
    await tapKey(t, 'ti-praise-E7');
    expect(hr.asked.where((b) => b['action'] == 'praise').single['id'], 'E7');
    await tapKey(t, 'ti-3');
    expect(hr.asked.last['span'], 3);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.269.0) Birthdays inside My team: every site; my site; a chosen site; a wish from there', (t) async {
    phone(t);
    final s = await home(t);
    Future<Map<String, dynamic>> ask(Map<String, dynamic> b) => hrAsk(s, b);
    await t.runAsync(() => Cheer.i.load(ask, now: true));
    go(t, MyTeamScreen(ask: ask));
    await net(t);
    await net(t);
    expect(t.widget<Text>(find.descendant(of: k('team-part-bday-n'), matching: find.byType(Text))).data, '1', reason: 'today\'s');
    await tapKey(t, 'team-part-bday');
    expect(find.text('Ganesh Pawar'), findsOneWidget);
    expect(find.text('Yogesh Bhosale'), findsOneWidget);
    expect(find.text('Trump Tower'), findsWidgets);
    await tapKey(t, 'bdays-s-TT');
    expect(find.text('Ganesh Pawar'), findsNothing);
    expect(find.text('Yogesh Bhosale'), findsOneWidget);
    await tapKey(t, 'bdays-my');
    expect(find.text('Ganesh Pawar'), findsOneWidget);
    expect(find.text('Yogesh Bhosale'), findsNothing);
    await tapKey(t, 'bdays-all');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s269_bdays.png'));
    await tapKey(t, 'wish-to-r');
    expect(k('wish-box'), findsOneWidget);
    expect(t.takeException(), isNull);
  }, tags: 'golden');

  testWidgets('pictures', (t) async {
    Future<void> shot(String n) async {
      await pics(t);
      await t.pump(const Duration(milliseconds: 900));
      expect(t.takeException(), isNull, reason: n);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s265b_$n.png'));
    }

    for (final (n, w, h, dark, lang) in [('en', 390.0, 844.0, false, 'en'), ('dark', 390.0, 844.0, true, 'en'), ('mr', 360.0, 640.0, false, 'mr')]) {
      await t.runAsync(() => Lang.i.set(lang));
      phone(t, w: w, h: h, dark: dark);
      hr = Hr();
      Cheer.i.reset();
      final s = await home(t);
      Future<void> page(Widget p, String name) async {
        go(t, p);
        await net(t);
        await shot('${name}_$n');
        Navigator.of(t.element(find.byType(Scaffold).last)).pop();
        await net(t);
      }

      Future<Map<String, dynamic>> ask(Map<String, dynamic> b) => hrAsk(s, b);
      Cheer.i.work = {'on': true, 'n': {'all': 5, 'done': 4, 'left': 1}};
      await page(GreetPage(kind: 'in', time: '08:58', place: 'NH 848', g: Cheer.i.pick('in')!), 'in');
      await page(GreetPage(kind: 'out', time: '18:32', place: 'NH 848', g: Cheer.i.pick('out')!), 'out');
      await page(BdaysScreen(ask: ask), 'bdays');
      await page(WishScreen(ask: ask, who: Cheer.i.near.first), 'wish');
      await page(PostsScreen(ask: ask), 'posts');
      await page(TeamInsightScreen(ask: ask), 'look');
      hr.bday = true;
      await t.runAsync(() => Cheer.i.load(ask, now: true));
      await page(BdayScreen(ask: ask), 'bday');
      await page(VipWishScreen(ask: ask, w: {'id': 9, 'vip': true, 'by': 'Sujit Demo', 'designation': 'Managing Director', 'photo': '', 'text': 'Many happy returns of the day! Your hard work makes us proud.', 'pic': '', 'thanked': false}), 'vip');
      go(t, const Scaffold(backgroundColor: Color(0xFF223355), body: HrLook(child: PostPop({'kind': 'md', 'topic': 'win', 'by': 'Sujit Demo', 'role': 'Director', 'title': 'The bridge is ready', 'text': 'Two months early. Every one of you built it.'}))));
      await net(t);
      await shot('post_$n');
    }
    await t.runAsync(() => Lang.i.set('en'));
  }, tags: 'golden');
}
