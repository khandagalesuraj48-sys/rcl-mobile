// (3.269.0, 29-12-2026 – his approved pictures 19, 20 and the video 24; "advertiseing page madhle pratek gost control web warun krta ywil") THE LION PAGE: the Lion of the bar → the fan → a post; everything as the Portal says it.
// The pictures (tag golden) are drawn with the Portal's own ready pictures (LION_PICS=<folder of them>).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/painting.dart' show debugNetworkImageHttpClientProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/lion_page.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'home_one_test.dart' show tapKey;
import 'my_team_home_test.dart' show person;
import 'screens_test.dart' show loadFonts, net, pics;

/// a change of the page is over: the old one is gone
Future<void> calm(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(loadFonts);
  setUp(LionPage.forget);
  Finder k(String x) => find.byKey(Key(x));
  var base = 'https://erp.test/portal/lion/';
  Map<String, dynamic> post(String id, String file, Map<String, dynamic> l, {String media = 'image', String poster = ''}) =>
      {'id': id, 'title': id, 'kind': 'campaign', 'media': media, 'size': 'strip', 'seconds': 5, 'url': '$base$file', 'poster': poster.isEmpty ? '' : '$base$poster', 'lion': {'on': true, 'head': '', 'gold': '', 'sub': '', 'text': '', 'btn': '', 'go': '', 'link': '', 'look': 'dark', 'sound': false, 'fit': 'fill', 'x': 50, 'y': 50, 'z': 1, ...l}};
  List<Map<String, dynamic>> all() => [
        post('ny', 'newyear.mp4', {'head': 'Happy New Year.', 'sub': 'To every Rachana family.', 'y': 72}, media: 'video', poster: 'newyear.jpg'),
        post('app', 'app.jpg', {'head': 'New Lion.', 'sub': 'Everything on one Home.', 'btn': 'See my tasks', 'go': 'tasks', 'y': 58}),
        post('safe', 'safety.jpg', {'head': 'Safety first.', 'gold': 'Always.', 'sub': 'Safety week, 5 to 11 January.', 'btn': 'See the plan', 'go': 'link', 'link': 'https://sketchline.si', 'y': 57}),
        post('bridge', 'bridge.jpg', {'head': 'Built to last.', 'sub': 'Best site of the month.'}),
        post('bday', 'birthday.jpg', {'head': 'Happy birthday.', 'sub': 'From all of us.', 'look': 'light', 'btn': 'Open my team', 'go': 'team', 'y': 56}),
        post('lion', 'lion.jpg', {'head': 'Lion.', 'sub': 'Work, in one place.', 'y': 51}),
      ];
  void phone(WidgetTester t, {double w = 390, double h = 844, bool dark = false, double text = 1}) {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = Size(w * 2, h * 2);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<FakeServer> home(WidgetTester t, void Function(FakeServer) set) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrV198 = true
      ..hrTeamToday = '2026-10-14'
      ..notes = []
      ..hrTeamPeople = [for (var i = 0; i < 4; i++) person(i, 'in', inAt: '08:52', photo: false)];
    set(srv);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
      await s.chooseSite('S1');
    });
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapKey(t, 'mods-hr');
    for (var i = 0; i < 4; i++) {
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
    return srv;
  }

  Future<void> openLionPage(WidgetTester t) async {
    await t.tap(k('nav-lion'));
    await net(t);
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> wall(WidgetTester t, String key) async {
    if (k(key).evaluate().isEmpty) await t.scrollUntilVisible(k(key), 200, scrollable: find.descendant(of: k('lion-wall'), matching: find.byType(Scrollable)).first);
    await t.ensureVisible(k(key));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(k(key));
    await net(t);
  }

  List<Map> asked(FakeServer s) => [for (final x in s.adsAsked) if (x['platform'] == 'lion') x];
  testWidgets('asked only when the Lion is pressed; the wall with the Portal\'s title; a post grows from its place, a swipe brings the next, Back: the wall; a button leads into the app', (t) async {
    phone(t);
    final srv = await home(t, (s) => s.lionPosts = all());
    expect(asked(srv), isEmpty, reason: 'never with Home');
    await openLionPage(t);
    expect(asked(srv).single, {'action': 'live', 'platform': 'lion', 'site': 'S1'});
    expect(t.widget<Text>(k('lion-title')).data, 'Advertise Corner');
    expect(k('lion-open'), findsNothing);
    await wall(t, 'lion-p-app');
    await calm(t);
    expect(t.widget<Text>(k('lion-head')).data, 'New Lion.');
    expect(k('lion-sound'), findsNothing, reason: 'a picture has no sound');
    await t.fling(k('lion-open'), const Offset(-300, 0), 900);
    await calm(t);
    expect(t.widget<Text>(k('lion-head')).data, 'Safety first. Always.');
    await t.binding.handlePopRoute();
    await calm(t);
    expect(k('lion-open'), findsNothing);
    expect(k('lion-wall'), findsOneWidget);
    // the same as a list; only the videos
    await wall(t, 'lion-list');
    expect(find.text('6 posts'), findsOneWidget);
    await wall(t, 'lion-k-video');
    expect(k('lion-r-ny'), findsOneWidget);
    expect(k('lion-r-app'), findsNothing);
    await wall(t, 'lion-r-ny');
    await calm(t);
    expect(find.descendant(of: k('lion-sound'), matching: find.byIcon(Icons.volume_off_rounded)), findsOneWidget, reason: 'silent until he asks');
    await t.tap(k('lion-shut'));
    await calm(t);
    await wall(t, 'lion-k-all');
    await wall(t, 'lion-r-app');
    await calm(t);
    await t.tap(k('lion-btn'));
    await net(t);
    await net(t);
    expect(k('lion-page'), findsNothing);
    expect(k('mt-tabs'), findsOneWidget, reason: 'My tasks');
    await t.binding.handlePopRoute();
    await net(t);
    // opened again within three minutes: at once, not asked again
    await openLionPage(t);
    expect(asked(srv).length, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('no network / no post: the Lion\'s own post, never an error; a pinned post first; the Portal says the first post opens and they turn by themselves', (t) async {
    phone(t);
    await home(t, (s) => s.lionDown = true);
    await openLionPage(t);
    await t.pump(const Duration(seconds: 15));
    await calm(t);
    expect(find.text('Lion.'), findsOneWidget);
    await t.tap(k('lion-close'));
    await net(t);
    LionPage.forget();
    await home(t, (s) => s
      ..lionPosts = [all()[1], post('pin', 'bridge.jpg', {'head': 'Read this.', 'pin': true}), all()[2]]
      ..lionPage = {'on': true, 'title': 'Rachana', 'gold': 'today.', 'sub': '', 'first': 'post', 'turn': true});
    await openLionPage(t);
    expect(t.widget<Text>(k('lion-head')).data, 'Read this.');
    await t.pump(const Duration(seconds: 3));
    await calm(t);
    expect(t.widget<Text>(k('lion-head')).data, 'New Lion.');
    await t.tapAt(const Offset(195, 838));
    await calm(t);
    expect(t.widget<Text>(k('lion-title')).data, 'Rachana today.');
    expect(k('lion-pin-pin'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  Map<String, dynamic> person1(String id, String name, {bool me = false}) => {'id': id, 'name': name, 'site': 'S1', 'site_name': 'NH 45 Site', 'designation': 'Site Engineer', 'photo': '', 'me': me, 'wished': false};
  Map<String, dynamic> bd(Map b, List<Map> l) => b['action'] == 'cheerBdays' ? {'ok': true, 'today': '2026-10-14', 'rows': l} : {'ok': true, 'on': true, 'today': '2026-10-14', 'first': 'Sujit', 'greets': [], 'near': [], 'posts': [], 'thanks': [], 'bday': null};
  testWidgets('today\'s birthdays: open by themselves once a day, one after another; then the tile on the wall; a wish; switched off in the Portal: nothing', (t) async {
    phone(t);
    final people = [person1('1', 'Sneha Naik'), person1('2', 'Vikas Kadam'), person1('3', 'Neha Kulkarni')];
    await home(t, (s) => s
      ..lionPosts = all()
      ..hrCheer = (b) => bd(b, people));
    await openLionPage(t);
    expect(k('bd-page'), findsOneWidget);
    expect(t.widget<Text>(k('bd-n')).data, '3');
    await t.pump(const Duration(seconds: 5));
    await calm(t);
    expect(find.text('Happy Birthday,'), findsOneWidget);
    expect(find.text('Sneha Naik'), findsOneWidget);
    await t.fling(k('bd-page'), const Offset(-300, 0), 900);
    await calm(t);
    expect(find.text('Many Happy Returns,'), findsOneWidget);
    await t.tap(k('bd-wish'));
    await net(t);
    expect(k('wish-page'), findsOneWidget);
    await t.binding.handlePopRoute();
    await net(t);
    await t.tap(k('bd-close'));
    await calm(t);
    expect(k('lion-bday'), findsOneWidget);
    expect(find.text('3 Birthdays Today'), findsOneWidget);
    await t.tap(k('lion-close'));
    await net(t);
    await openLionPage(t);
    expect(k('bd-page'), findsNothing, reason: 'once a day by itself');
    await wall(t, 'lion-bday');
    await calm(t);
    expect(k('bd-page'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('every size: nothing cut, nothing over another', (t) async {
    for (final (w, h, text) in [(280.0, 653.0, 1.0), (360.0, 640.0, 1.5), (717.0, 800.0, 1.0), (800.0, 360.0, 1.0)]) {
      LionPage.forget();
      phone(t, w: w, h: h, text: text);
      await home(t, (s) => s
        ..lionPosts = all()
        ..hrCheer = (b) => bd(b, [for (var i = 0; i < 40; i++) person1('$i', 'Balasaheb Chandrakant $i')]));
      await openLionPage(t);
      expect(t.takeException(), isNull, reason: '$w x $h birthdays');
      await t.pump(const Duration(seconds: 5));
      await calm(t);
      expect(t.takeException(), isNull, reason: '$w x $h one');
      await t.tap(k('bd-close'));
      await calm(t);
      for (var i = 0; i < 4; i++) {
        await t.drag(k('lion-wall'), const Offset(0, -300));
        await t.pump(const Duration(milliseconds: 200));
      }
      await t.drag(k('lion-wall'), const Offset(0, 5000));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull, reason: '$w x $h wall');
      await wall(t, 'lion-p-ny');
      await calm(t);
      expect(k('lion-head'), findsOneWidget);
      expect(t.takeException(), isNull, reason: '$w x $h post');
      await t.tap(k('lion-shut'));
      await calm(t);
      await t.drag(k('lion-wall'), const Offset(0, 5000));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(k('lion-close'));
      await net(t);
    }
  });

  testWidgets('pictures', (t) async {
    final dir = Platform.environment['LION_PICS'] ?? '';
    HttpServer? files;
    if (dir.isNotEmpty) {
      await t.runAsync(() async {
        HttpOverrides.global = null;
        debugNetworkImageHttpClientProvider = HttpClient.new;
        files = await HttpServer.bind('127.0.0.1', 0);
        files!.listen((q) async {
          final f = File('$dir${q.uri.path}');
          q.response.headers.contentType = ContentType('image', 'jpeg');
          if (f.existsSync()) await q.response.addStream(f.openRead());
          await q.response.close();
        });
      });
      base = 'http://127.0.0.1:${files!.port}/';
    }
    Future<void> shot(String n) async {
      await pics(t);
      await t.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e, onError: (_, __) {});
        }
      });
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(t.takeException(), isNull, reason: n);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s270_lion_$n.png'));
    }

    for (final (name, lang, w, h, dark) in [('en', 'en', 390.0, 844.0, false), ('dark', 'mr', 390.0, 844.0, true), ('small', 'en', 320.0, 568.0, false), ('wide', 'en', 760.0, 860.0, false)]) {
      LionPage.forget();
      await t.runAsync(() => Lang.i.set(lang));
      phone(t, w: w, h: h, dark: dark);
      await home(t, (s) => s
        ..lionPosts = all()
        ..hrCheer = ((b) => bd(b, [for (final (i, n) in ['Sneha Naik', 'Vikas Kadam', 'Neha Kulkarni', 'Ravi Patil', 'Anil More', 'Pooja Shinde', 'Sameer Jadhav', 'Mahesh Joshi', 'Rohan Shah', 'Ganesh Pawar'].indexed) person1('$i', n)]))
        ..hrQuick = {
          'approvals': {'ok': true, 'may': true, 'count': 3},
          'onboarding': {'ok': true, 'may': true, 'count': 1},
          'requests': {'ok': true, 'may': true, 'pending': 1},
        });
      await shot('home_$name');
      await tapKey(t, 'nav-me');
      await shot('menu_$name');
      await tapKey(t, 'nav-home');
      await openLionPage(t);
      await shot('bd_all_$name');
      for (var i = 0; i < 3; i++) {
        await t.fling(k('bd-page'), const Offset(-250, 0), 900);
        await calm(t);
        await shot('bd_${i}_$name');
      }
      await t.tap(k('bd-close'));
      await calm(t);
      await shot('wall_$name');
      await t.drag(k('lion-wall'), const Offset(0, -500));
      await t.pump(const Duration(milliseconds: 400));
      await shot('wall2_$name');
      await t.drag(k('lion-wall'), const Offset(0, 3000));
      await t.pump(const Duration(milliseconds: 400));
      await wall(t, 'lion-p-ny');
      await calm(t);
      await shot('open_$name');
      await t.tap(k('lion-shut'));
      await calm(t);
      await wall(t, 'lion-list');
      await shot('list_$name');
      await t.tap(k('lion-close'));
      await net(t);
    }
    await t.runAsync(() => Lang.i.set('en'));
    await t.runAsync(() async => files?.close(force: true));
    debugNetworkImageHttpClientProvider = null;
  }, tags: 'golden');
}
