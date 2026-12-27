// (3.258.0 – his words of 26-12-2026: "my team ha option home screen war haway", his pick B; "app madhe in jyani kel tyanche photo pn disu de … out kelel pn photo disu de … previous date che pn bghta yaw")
//   1. (3.261.0 – his words of 27-12-2026: "My team home fkt tab haway te press kel ki tayche aat detail diste") HR Home: one button "My team" (the gold card), only for who has a team; no numbers, nothing asked for it on Home
//   2. My team: the photo of his IN and of his OUT beside the time, on the day chosen; pressed – full screen; no photo – the time alone; a big team: only the rows on the screen fetch theirs.
// Made-up people; the photos are drawn here.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/hr_me.dart' show MyTeamScreen;
import 'package:rcl_mobile/screens/my_docs.dart' show FileViewer;
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, net, pics;

final fetched = <String>[];

/// a drawn head and shoulders – one colour a person
List<int> face(int n) {
  final c = img.Image(width: 240, height: 240), bg = [img.ColorRgb8(196, 214, 236), img.ColorRgb8(233, 214, 190), img.ColorRgb8(204, 226, 206), img.ColorRgb8(226, 208, 230)][n % 4], shirt = [img.ColorRgb8(36, 64, 138), img.ColorRgb8(150, 60, 40), img.ColorRgb8(30, 110, 70), img.ColorRgb8(90, 60, 130)][n % 4];
  img.fill(c, color: bg);
  img.fillCircle(c, x: 120, y: 262, radius: 96, color: shirt, antialias: true);
  img.fillCircle(c, x: 120, y: 104, radius: 54, color: img.ColorRgb8(188, 140, 106), antialias: true);
  img.fillCircle(c, x: 120, y: 78, radius: 46, color: img.ColorRgb8(44, 34, 30), antialias: true);
  img.fillCircle(c, x: 120, y: 112, radius: 45, color: img.ColorRgb8(188, 140, 106), antialias: true);
  return img.encodeJpg(c, quality: 90);
}

class _Net extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client();
}

class _Client implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    fetched.add(url.path);
    return _Req(url);
  }

  @override
  void close({bool force = false}) {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Req implements HttpClientRequest {
  _Req(this.url);
  final Uri url;
  @override
  Future<HttpClientResponse> close() async => _Res(face(int.tryParse(RegExp(r'(\d+)').firstMatch(url.pathSegments.last)?.group(1) ?? '') ?? 0));
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Res extends Stream<List<int>> implements HttpClientResponse {
  _Res(this.b);
  final List<int> b;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => b.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData, {Function? onError, void Function()? onDone, bool? cancelOnError}) => Stream<List<int>>.value(b).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

Map<String, dynamic> person(int i, String now, {String inAt = '', String out = '', int late = 0, bool photo = true, String day = '14', String place = 'Km 42 camp office'}) => {
      'id': 30 + i, 'code': 'DEMO${i.toString().padLeft(2, '0')}', 'name': 'Demo Person ${String.fromCharCode(65 + i % 26)}', 'designation': i.isEven ? 'Site Engineer' : 'Operator', 'now': now, 'in': inAt, 'out': out, 'late_min': late,
      if (inAt.isNotEmpty) 'place': place, 'month': {'present': 10, 'absent': 1, 'leave': 0, 'late': 2}, 'papers_missing': 0,
      if (photo && inAt.isNotEmpty) 'in_photo': 'https://photos.test/hr-selfies/$day/in$i.jpg?token=x', if (photo && out.isNotEmpty) 'out_photo': 'https://photos.test/hr-selfies/$day/out$i.jpg?token=x',
    };
Map<String, dynamic> team(List<Map<String, dynamic>> p, {String day = '2026-10-14'}) {
  final c = <String, int>{};
  for (final x in p) {
    c['${x['now']}'] = (c['${x['now']}'] ?? 0) + 1;
  }
  return {'ok': true, 'team': p.length, 'today': '2026-10-14', 'day': day, 'people': p, 'counts': c, 'waiting': {'attendance': 0, 'leave': 0}, 'papers_missing': 0};
}

final today = [
  person(0, 'in', inAt: '08:52', out: '18:04'), person(1, 'late', inAt: '09:21', late: 21), person(2, 'in', inAt: '08:40', photo: false), person(3, 'not'), person(4, 'leave'),
];
final before = [person(0, 'present', inAt: '08:47', out: '18:11', day: '13'), person(1, 'present', inAt: '08:55', out: '18:02', day: '13'), person(2, 'absent'), person(3, 'present', inAt: '20:00', out: '06:05', day: '13'), person(4, 'leave')];

void main() {
  setUpAll(loadFonts);
  late HttpOverrides? was;
  setUp(() {
    fetched.clear();
    was = HttpOverrides.current;
    HttpOverrides.global = _Net();
  });
  tearDown(() => HttpOverrides.global = was);

  void phone(WidgetTester t, {double w = 390, double h = 844, bool dark = false}) {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = Size(w * 2, h * 2);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Future<FakeServer> home(WidgetTester t, {List<String> now = const ['in', 'in', 'in', 'in', 'in', 'in', 'in', 'late', 'late', 'not', 'not', 'leave'], bool down = false}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrTeamToday = '2026-10-14'
      ..hrTeamDown = down
      ..hrQuick = {'approvals': {'ok': true, 'may': true, 'count': 4}, 'onboarding': {'ok': true, 'may': true, 'count': 1}, 'requests': {'ok': true, 'may': true, 'pending': 1}};
    srv.hrTeamPeople = [for (final (i, n) in now.indexed) person(i, n, inAt: n == 'in' || n == 'late' ? '08:52' : '', photo: false)];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await net(t);
    return srv;
  }

  Widget look(Widget x, {double text = 1}) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Noto', fontFamilyFallback: const ['NotoDeva']), builder: (c, ch) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: ch!), home: HrLook(key: UniqueKey(), child: x));
  List<Map> asked(FakeServer s) => [for (final x in s.hrSent) if (x['action'] == 'myTeam') x];

  testWidgets('(3.261.0) HR Home: "My team" is one button – no numbers, nothing asked for it; pressed – My team, and Our team inside', (t) async {
    phone(t, h: 1200);
    final srv = await home(t);
    expect(find.byKey(const Key('hh-team')), findsOneWidget);
    expect(find.textContaining('people'), findsNothing, reason: 'no count on Home');
    expect(asked(srv), isEmpty, reason: 'Home asks nothing of the team');
    expect(t.getTopLeft(find.byKey(const Key('hh-team'))).dy < t.getTopLeft(find.byKey(const Key('hh-quick'))).dy, isTrue, reason: 'above the Quick actions');
    await t.tap(find.byKey(const Key('hh-team')));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('team-page')), findsOneWidget);
    expect(asked(srv).last['photos'], true);
    expect(find.byKey(const Key('team-parts')), findsOneWidget);
    await t.tap(find.byKey(const Key('team-part-all')));
    await net(t);
    expect(find.byKey(const Key('ourteam-page')), findsOneWidget);
    await t.tap(find.byKey(const Key('team-part-mine')));
    await net(t);
    expect(find.byKey(const Key('team-page')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the gold card on a folded phone (280 wide) with big letters, in मराठी and हिंदी: its name whole, the arrow alone; "Open" on an ordinary phone', (t) async {
    phone(t, w: 280, h: 900);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() => Lang.i.set('en'));
    await home(t);
    t.takeException(); // (the work places' row at 280 with letters 1.5 times – as before this card)
    for (final (c, name, open, w, f) in [for (final l in [('en', 'My team', 'Open'), ('mr', 'माझी टीम', 'उघडा'), ('hi', 'मेरी टीम', 'खोलें')]) for (final z in [(280.0, 1.5), (280.0, 1.0), (390.0, 1.3)]) (l.$1, l.$2, l.$3, z.$1, z.$2)]) {
      t.view.physicalSize = Size(w * 2, 1800);
      t.platformDispatcher.textScaleFactorTestValue = f;
      await t.runAsync(() => Lang.i.set(c, read: (p) async => File(p).readAsStringSync()));
      await net(t);
      await t.scrollUntilVisible(find.byKey(const Key('hh-team')), 200, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(const Key('hh-team')));
      await t.pump(const Duration(milliseconds: 400));
      final words = find.descendant(of: find.byKey(const Key('hh-team')), matching: find.byType(RichText));
      final said = [for (final x in t.widgetList<RichText>(words)) x.text.toPlainText()];
      expect(said, contains(name), reason: '$c $w $f');
      expect(said.contains(open), w / f >= 270, reason: '$c $w $f');
      for (final e in words.evaluate()) {
        expect((e.renderObject as RenderParagraph).didExceedMaxLines, isFalse, reason: '$c $w $f: a word is cut');
      }
      expect(t.takeException(), isNull, reason: '$c $w $f');
    }
  });

  testWidgets('nobody reports to him: no "My team" on Home; HR does not answer for the team: the row is there, nothing asked on Home', (t) async {
    phone(t, h: 1200);
    final srv = await home(t, now: const []);
    expect(find.byKey(const Key('hh-team')), findsNothing);
    expect(asked(srv), isEmpty);
    await t.pumpWidget(const SizedBox());
    final s2 = await home(t, down: true);
    expect(find.byKey(const Key('hh-team')), findsOneWidget);
    expect(asked(s2), isEmpty);
    expect(find.byKey(const Key('hh-quick')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('My team: the photo of his IN and OUT, today and a day gone; full screen; no photo – the time alone', (t) async {
    phone(t);
    final sent = <Map>[];
    await t.pumpWidget(look(MyTeamScreen(ask: (b) async {
      sent.add(b);
      return b['day'] == '2026-10-13' ? team(before, day: '2026-10-13') : team(today);
    })));
    await net(t);
    expect(sent.first, {'action': 'tvHome'}, reason: '(27-12-2026) the whole chain is asked first; this HR server does not know it – the My team of before');
    expect(sent[1], {'action': 'myTeam', 'photos': true});
    expect(find.byKey(const Key('team-photo-in-DEMO00')), findsOneWidget);
    expect(find.byKey(const Key('team-photo-out-DEMO00')), findsOneWidget);
    expect(find.byKey(const Key('team-photo-in-DEMO01')), findsOneWidget);
    expect(find.byKey(const Key('team-photo-out-DEMO01')), findsNothing, reason: 'no OUT yet');
    expect(find.text('IN 08:40'), findsOneWidget, reason: 'no photo: the time alone, as before');
    expect(find.text('No IN'), findsNWidgets(2));
    expect(find.text('21 min late'), findsOneWidget);
    expect(fetched.where((x) => x.contains('/14/')).toSet(), {'/hr-selfies/14/in0.jpg', '/hr-selfies/14/out0.jpg', '/hr-selfies/14/in1.jpg'});
    await t.tap(find.byKey(const Key('team-day-prev')));
    await net(t);
    expect(sent.last, {'action': 'myTeam', 'day': '2026-10-13', 'photos': true});
    expect(find.byKey(const Key('team-photo-out-DEMO01')), findsOneWidget);
    expect(find.text('06:05'), findsOneWidget);
    await t.tap(find.byKey(const Key('team-photo-out-DEMO00')));
    await net(t);
    expect(find.byType(FileViewer), findsOneWidget);
    final v = t.widget<FileViewer>(find.byType(FileViewer));
    expect([v.title, v.start, v.files.map((f) => f.name).join(' | '), v.files.last.sub, await v.files.last.link()], ['Demo Person A', 1, 'IN 08:47 | OUT 18:11', '13-10-2026', 'https://photos.test/hr-selfies/13/out0.jpg?token=x']);
    expect(t.takeException(), isNull);
  });

  testWidgets('a team of 98: only the rows on the screen fetch their photos', (t) async {
    phone(t);
    await t.pumpWidget(look(MyTeamScreen(ask: (b) async => team([for (var i = 0; i < 98; i++) person(i, 'in', inAt: '08:52', out: '18:00')]))));
    await net(t);
    expect(fetched.length, lessThan(40));
    final n = fetched.length;
    await t.drag(find.byKey(const Key('team-page')), const Offset(0, -1500));
    await net(t);
    expect(fetched.length, greaterThan(n));
    expect(fetched.length, lessThan(90));
  });

  testWidgets('pictures', (t) async {
    phone(t);
    Future<void> shot(String n) async {
      await pics(t);
      await t.pump(const Duration(milliseconds: 100));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tm_$n.png'));
    }

    for (final (name, lang, size, text, dark) in [('en', 'en', const Size(390, 844), 1.0, false), ('mr', 'mr', const Size(390, 844), 1.0, false), ('dark', 'en', const Size(390, 844), 1.0, true), ('280', 'mr', const Size(280, 700), 1.3, false)]) {
      await t.runAsync(() => Lang.i.set(lang));
      phone(t, w: size.width, h: size.height, dark: dark);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(look(MyTeamScreen(key: UniqueKey(), ask: (b) async => team(today)), text: text));
      await net(t);
      await shot('page_$name');
      expect(t.takeException(), isNull);
    }
    await t.runAsync(() => Lang.i.set('en'));
    for (final (name, wide, dark) in [('en', 390.0, false), ('dark', 390.0, true), ('280', 280.0, false)]) {
      phone(t, w: wide, h: 1080, dark: dark);
      await t.pumpWidget(const SizedBox());
      await home(t);
      await shot('home_$name');
      expect(t.takeException(), isNull);
    }
  }, tags: 'golden');
}
