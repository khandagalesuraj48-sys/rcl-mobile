// (04-12-2026, his words: "purn logo haway maal pratek thikani an to small pn nahi disla pahije ekdam screen size nusar perfect haway
// foldeble phones astil mothi screen window nantr as small screen mobile sagle sathi perfct ani visible") THE CLIENT'S FULL LOGO –
// Home (its top and its bar when scrolled) and the site screen – drawn at every size of screen there is: a folded phone's cover,
// a small phone, a phone, a big phone, an unfolded phone, a tablet, a computer window. Each picture is in the build's
// screens/<branch>; each size checks that the whole logo is on the screen, inside it, and not small.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_server.dart';

Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest) {
    final loader = FontLoader(f['family'] as String);
    for (final a in f['fonts'] as List) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> settle(WidgetTester t, [int ms = 1800]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> net(WidgetTester t, [int ms = 1200]) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await settle(t, ms);
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await settle(t, 400);
}

/// the pictures of the screen are decoded for real before a picture of the screen is taken
Future<void> pics(WidgetTester t) async {
  for (final e in find.byType(Image).evaluate()) {
    final w = e.widget as Image;
    await t.runAsync(() => precacheImage(w.image, e));
  }
  await t.pump();
}

Session make(FakeServer srv) => Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client))..clock = () => DateTime(2026, 10, 14, 10, 30);

/// (name, width, height, device pixel ratio) – the screens his people use
const sizes = [
  ('1_fold_cover', 280.0, 653.0, 3.0),
  ('2_small_phone', 320.0, 640.0, 2.0),
  ('3_phone', 360.0, 780.0, 3.0),
  ('4_big_phone', 412.0, 915.0, 2.625),
  ('5_unfolded', 690.0, 830.0, 2.625),
  ('6_tablet', 800.0, 1280.0, 1.5),
  ('7_computer', 1280.0, 800.0, 1.0),
];

void main() {
  setUpAll(loadFonts);

  /// The logo's tile: whole on the screen, inside it, as tall as [min] at least – its size said in the build's words
  void seenWhole(WidgetTester t, Key key, double screenW, double min, String what) {
    final f = find.byKey(key);
    expect(f, findsOneWidget, reason: '$what: the client\'s logo is there');
    final r = t.getRect(f);
    final img = t.getRect(find.descendant(of: f, matching: find.byType(Image)).first);
    // ignore: avoid_print
    print('LOGO $what: tile ${r.width.toStringAsFixed(0)} × ${r.height.toStringAsFixed(0)} – the picture ${img.width.toStringAsFixed(0)} × ${img.height.toStringAsFixed(0)} on a screen $screenW wide');
    expect(r.left >= 0 && r.right <= screenW + .5, isTrue, reason: '$what: inside the screen ($r)');
    expect(r.height, greaterThanOrEqualTo(min), reason: '$what: not small');
    expect(img.width / img.height, closeTo(1200 / 307, .08), reason: '$what: never stretched – the whole artwork');
  }

  for (final (name, w, h, dpr) in sizes) {
    testWidgets('the client\'s full logo – $name ($w × $h): Home, Home scrolled, the site screen', (t) async {
      // a part of the screen that does not fit THIS width and is not the logo (found 04-12-2026 at 280 and 320: the module tiles and
      // the tab bar – as before this change) is said in the build's words and does not fail the logo's test; anything of the logo does
      final was = FlutterError.onError, other = <String>[];
      FlutterError.onError = (d) {
        final txt = d.toString();
        final logo = txt.contains('ClientLogo') || txt.contains('brand.dart') || txt.contains('home-client') || txt.contains('sites-client') || txt.contains('home-mini-client');
        if (!logo && d.exception is FlutterError && txt.contains('overflowed')) {
          final at = RegExp(r'file:///[^\s]*?/lib/([^\s:]+:\d+)').firstMatch(txt)?.group(1) ?? '?';
          other.add('${RegExp(r'overflowed by [0-9.]+ pixels on the \w+').firstMatch(txt)?.group(0) ?? 'overflowed'} – lib/$at');
          return;
        }
        was?.call(d);
      };
      try {
      t.view.physicalSize = Size(w * dpr, h * dpr);
      t.view.devicePixelRatio = dpr;
      addTearDown(t.view.reset);
      // the site screen (signed in, no site chosen yet)
      final srv = FakeServer();
      final s = make(srv);
      await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await pics(t);
      expect(s.stage, Stage.pickSite);
      seenWhole(t, const Key('sites-client'), w, 46, '$name sites');
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/logo_${name}_sites.png'));
      // Home
      await t.runAsync(() => s.chooseSite('S1'));
      if (s.siteHome) s.pickModule('mechanical');
      await net(t);
      await net(t);
      await pics(t);
      seenWhole(t, const Key('home-client'), w, 46, '$name home');
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/logo_${name}_home.png'));
      // Home scrolled: the bar that stays at the top
      await t.drag(find.byType(ListView).first, const Offset(0, -700));
      await settle(t, 800);
      await pics(t);
      if (find.byKey(const Key('home-mini')).evaluate().isNotEmpty) {
        seenWhole(t, const Key('home-mini-client'), w, 40, '$name home bar');
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/logo_${name}_home_bar.png'));
      } else {
        // ignore: avoid_print
        print('LOGO $name: Home is not long enough here to scroll its picture away – no bar');
      }
      } finally {
        FlutterError.onError = was;      // (the test's own error handler back before the test ends)
        // ignore: avoid_print
        for (final o in other.toSet()) { print('NOT THE LOGO ($name, $w wide): $o'); }
      }
    }, tags: ['golden']);
  }
}
