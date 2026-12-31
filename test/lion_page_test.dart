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

  List<Map> asked(FakeServer s) => [for (final x in s.adsAsked) if (x['platform'] == 'lion') x];
  Offset blade(WidgetTester t, int i, {int n = 6}) {
    final c = t.getCenter(find.descendant(of: k('lion-fan'), matching: find.byType(Image)).last), w = t.view.physicalSize.width / 2;
    return c + Offset.fromDirection(-1.5708 + i * 6.2832 / n, w * .467 * .68);
  }

  testWidgets('asked only when the Lion is pressed; the fan with the Portal\'s words; a blade opens its post; the small Lion brings the fan back; ✕ closes', (t) async {
    phone(t);
    final srv = await home(t, (s) => s.lionPosts = all());
    expect(asked(srv), isEmpty, reason: 'never with Home');
    await openLionPage(t);
    expect(asked(srv).single, {'action': 'live', 'platform': 'lion', 'site': 'S1'});
    expect(k('lion-head'), findsNothing, reason: 'no name of the page');
    expect(find.textContaining('Corner'), findsNothing);
    expect(k('lion-bday'), findsNothing, reason: 'nobody\'s birthday');
    await t.tapAt(blade(t, 1));
    await calm(t);
    expect(find.text('New Lion.'), findsOneWidget);
    expect(find.text('Everything on one Home.'), findsOneWidget);
    // a swipe: the next one – its gold line, its link button
    await t.fling(k('lion-page'), const Offset(-300, 0), 900);
    await calm(t);
    await calm(t);
    expect(find.text('Safety first.'), findsOneWidget);
    expect(find.text('Always.'), findsOneWidget);
    expect(k('lion-sound'), findsNothing, reason: 'a picture has no sound');
    await t.tap(k('lion-mini'));
    await calm(t);
    expect(k('lion-fan'), findsOneWidget);
    // Back from a post: the fan first
    await t.tapAt(blade(t, 0));
    await calm(t);
    expect(find.text('Happy New Year.'), findsOneWidget);
    expect(find.descendant(of: k('lion-sound'), matching: find.byIcon(Icons.volume_off_rounded)), findsOneWidget, reason: 'silent until he asks');
    await t.binding.handlePopRoute();
    await calm(t);
    expect(k('lion-fan'), findsOneWidget);
    await t.tap(k('lion-close'));
    await net(t);
    expect(k('lion-page'), findsNothing);
    expect(k('hh-hero'), findsOneWidget);
    // opened again within three minutes: at once, not asked again
    await openLionPage(t);
    expect(asked(srv).length, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('the fan turned with a finger: the blade under the finger is the one that opens; a button leads into the app', (t) async {
    phone(t);
    await home(t, (s) => s.lionPosts = all());
    await openLionPage(t);
    final from = blade(t, 0), to = blade(t, 1);
    final g = await t.startGesture(from);
    for (var i = 1; i <= 12; i++) {
      final c = t.getCenter(find.descendant(of: k('lion-fan'), matching: find.byType(Image)).last);
      await g.moveTo(c + Offset.fromDirection((from - c).direction + i * 1.0472 / 12, (from - c).distance));
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pump(const Duration(milliseconds: 100));
    await t.tapAt(to); // (the first post went one place to the right)
    await calm(t);
    expect(find.text('Happy New Year.'), findsOneWidget);
    await t.fling(k('lion-page'), const Offset(-300, 0), 900);
    await calm(t);
    await t.tap(k('lion-btn'));
    await net(t);
    await net(t);
    expect(k('lion-page'), findsNothing);
    expect(k('mt-tabs'), findsOneWidget, reason: 'My tasks');
  });

  testWidgets('no network / no post / the page switched off: the Lion\'s own post, never an error; one post: it opens itself; the Portal says the first post opens and they turn by themselves', (t) async {
    phone(t);
    await home(t, (s) => s.lionDown = true);
    await openLionPage(t);
    await t.pump(const Duration(seconds: 15));
    await calm(t);
    expect(find.text('Lion.'), findsOneWidget);
    expect(k('lion-mini'), findsNothing);
    await t.tap(k('lion-close'));
    await net(t);
    LionPage.forget();
    await home(t, (s) => s.lionPosts = [all().first]);
    await openLionPage(t);
    expect(k('lion-fan'), findsNothing);
    expect(find.text('Happy New Year.'), findsOneWidget);
    await t.binding.handlePopRoute();
    await net(t);
    expect(k('lion-page'), findsNothing);
    LionPage.forget();
    await home(t, (s) => s
      ..lionPosts = all().sublist(1, 3)
      ..lionPage = {'on': true, 'title': 'Rachana', 'gold': 'today.', 'sub': '', 'first': 'post', 'turn': true});
    await openLionPage(t);
    expect(find.text('New Lion.'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await calm(t);
    expect(find.text('Safety first.'), findsOneWidget);
    await t.tap(k('lion-mini'));
    await calm(t);
    expect(find.text('Rachana'), findsOneWidget);
    expect(find.text('today.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('every size: nothing cut, nothing over another', (t) async {
    for (final (w, h, text) in [(280.0, 653.0, 1.0), (360.0, 640.0, 1.5), (717.0, 800.0, 1.0), (800.0, 360.0, 1.0)]) {
      LionPage.forget();
      phone(t, w: w, h: h, text: text);
      await home(t, (s) => s.lionPosts = all());
      await openLionPage(t);
      expect(t.takeException(), isNull, reason: '$w x $h');
      await t.tapAt(t.getCenter(find.descendant(of: k('lion-fan'), matching: find.byType(Image)).last));
      await calm(t);
      expect(k('lion-head'), findsOneWidget);
      expect(t.takeException(), isNull, reason: '$w x $h post');
      await t.tap(k('lion-close'));
      await net(t);
    }
  });

  Map<String, dynamic> person1(String id, String name, {bool me = false}) => {'id': id, 'name': name, 'site': 'S1', 'site_name': 'NH 45 Site', 'designation': 'Site Engineer', 'photo': '', 'me': me, 'wished': false};
  Map<String, dynamic> bd(Map b, List<Map> l) => b['action'] == 'cheerBdays' ? {'ok': true, 'today': '2026-10-14', 'rows': l} : {'ok': true, 'on': true, 'today': '2026-10-14', 'first': 'Sujit', 'greets': [], 'near': [], 'posts': [], 'thanks': [], 'bday': null};
  testWidgets('today\'s birthdays: one gold card over the fan; a card a person, his own site first; slid; a wish – "sent" on the card; every name in the list, pressed – that card', (t) async {
    phone(t);
    final wished = <String>[], people = [{...person1('1', 'Sneha Naik'), 'site': 'S2', 'site_name': 'City Tower Site'}, person1('2', 'Vikas Kadam'), person1('3', 'Neha Kulkarni')];
    await home(t, (s) => s
      ..lionPosts = all()
      ..hrCheer = ((b) {
        if (b['action'] == 'wishSend') wished.add('${b['to']}');
        return b['action'] == 'wishSend' ? {'ok': true} : bd(b, people);
      }));
    await openLionPage(t);
    expect(find.text('3 Birthdays Today'), findsOneWidget);
    expect(k('lion-fan'), findsOneWidget, reason: 'the fan first, never a page over it');
    await t.tap(k('lion-bday'));
    await calm(t);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Vikas Kadam'), findsOneWidget, reason: 'his own site first');
    await t.tap(k('bd-wish-2'));
    await net(t);
    expect(k('wish-page'), findsOneWidget);
    await t.scrollUntilVisible(k('wish-send'), 200, scrollable: find.descendant(of: k('wish-page'), matching: find.byType(Scrollable)).first);
    await t.tap(k('wish-send'));
    await net(t);
    await calm(t);
    expect(wished, ['2']);
    expect(find.text('Wish Sent'), findsOneWidget);
    await t.fling(k('bd-cards'), const Offset(-300, 0), 900);
    await calm(t);
    expect(find.text('2 / 3'), findsOneWidget);
    await t.tap(k('bd-all'));
    await calm(t);
    expect(k('bd-sent-2'), findsOneWidget);
    expect(k('bd-site-S2'), findsOneWidget);
    await t.tap(k('bd-f-1'));
    await calm(t);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('Sneha Naik'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the birthday cards on every size', (t) async {
    for (final (w, h, text) in [(280.0, 653.0, 1.0), (360.0, 640.0, 1.5), (717.0, 800.0, 1.0), (800.0, 360.0, 1.0)]) {
      LionPage.forget();
      phone(t, w: w, h: h, text: text);
      await home(t, (s) => s
        ..lionPosts = all()
        ..hrCheer = (b) => bd(b, [for (var i = 0; i < 60; i++) person1('$i', 'Balasaheb Chandrakant $i')]));
      await openLionPage(t);
      await t.tap(k('lion-bday'));
      await calm(t);
      await t.fling(k('bd-cards'), const Offset(-200, 0), 900);
      await calm(t);
      await t.tap(k('bd-all'));
      await calm(t);
      expect(t.takeException(), isNull, reason: '$w x $h');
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
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s272_lion_$n.png'));
    }

    const names = ['Sneha Naik', 'Vikas Kadam', 'Neha Kulkarni', 'Ravi Patil', 'Anil More', 'Pooja Shinde', 'Sameer Jadhav', 'Mahesh Joshi', 'Rohan Shah', 'Ganesh Pawar'];
    for (final (name, lang, w, h, dark) in [('en', 'en', 390.0, 844.0, false), ('mr', 'mr', 390.0, 844.0, false), ('small', 'en', 320.0, 568.0, false)]) {
      LionPage.forget();
      await t.runAsync(() => Lang.i.set(lang));
      phone(t, w: w, h: h, dark: dark);
      await home(t, (s) => s
        ..lionPosts = all()
        ..hrCheer = ((b) => bd(b, [for (var i = 0; i < 24; i++) {...person1('$i', '${names[i % 10].split(' ').first} ${names[(i * 3 + 1) % 10].split(' ').last}'), 'site': i < 9 ? 'S1' : 'S2', 'site_name': i < 9 ? 'NH 45 Site' : 'City Tower Site', 'designation': ['Site Engineer', 'Driver', 'Operator', 'Supervisor'][i % 4], 'wished': i == 1}])));
      await shot('home_$name');
      await openLionPage(t);
      await shot('fan_$name');
      await t.tap(k('lion-bday'));
      await calm(t);
      for (var i = 0; i < 3; i++) {
        await shot('card${i}_$name');
        await t.fling(k('bd-cards'), const Offset(-250, 0), 900);
        await calm(t);
      }
      await t.tap(k('bd-all'));
      await calm(t);
      await shot('people_$name');
      await t.tap(k('bd-people-x'));
      await calm(t);
      await t.tap(k('bd-close'));
      await calm(t);
      await t.tap(find.descendant(of: k('lion-fan'), matching: find.byType(Image)).last);
      await calm(t);
      await shot('post_$name');
      await t.tap(k('lion-close'));
      await net(t);
    }
    await t.runAsync(() => Lang.i.set('en'));
    await t.runAsync(() async => files?.close(force: true));
    debugNetworkImageHttpClientProvider = null;
  }, tags: 'golden');
}
