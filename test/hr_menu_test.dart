// (3.261.0, 27-12-2026 – his words: "he 2 page redesign kr he khup heavy watat aahe"; "card systeam banaw iphone setting page kas aahe tas"; "ekach gost 2 thikani nasu nko"; "Site and modual … home screen la haway";
// "My team home fkt tab haway … my team madhech our team haway")
//   1. the menu – his card, his own things, the team / office pages, Ask Lion, Settings; what stands on Home is not here (My team, New employees with Smart Onboarding, the site, the modules);
//   2. Settings – language, e-mail & password, privacy, app update (its page), sign out asked first; 3. Home – the site and the module under his name; "My team" one plain tab, nothing asked for it;
//   4. My team | Our team in one page; 5. the leave & attendance policy inside Company policies; 6. pictures (light, dark, मराठी, 280 wide with big letters, a tablet).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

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

void main() {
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
  Future<(Session, FakeServer)> home(WidgetTester t, {bool full = true, int team = 12, bool onb = true, bool whole = false}) async {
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
  const menu = ['me-details', 'me-docs', 'me-policies', 'me-assets', 'me-ourteam', 'me-small', 'me-newemp', 'me-transfers', 'me-phones', 'me-settings'];

  testWidgets('the menu: one thing in one place – what stands on Home is not here; Settings: its own page', (t) async {
    phone(t);
    final (s, _) = await home(t);
    await tapKey(t, 'nav-me');
    expect(rows(t, menu), ['me-details', 'me-docs', 'me-policies', 'me-assets', 'me-small', 'me-transfers', 'me-phones', 'me-settings'], reason: 'My team / Our team: Home; New employees: Smart Onboarding on Home');
    for (final x in ['me-team', 'me-mods', 'me-site', 'me-attpolicy', 'me-lang', 'me-out', 'me-close', 'me-role', 'me-code']) {
      expect(k(x), findsNothing, reason: x);
    }
    expect(t.getBottomLeft(k('me-settings')).dy < t.getTopLeft(k('hr-nav')).dy, isTrue, reason: 'the whole menu on one screen – nothing to scroll');
    await tapKey(t, 'me-settings');
    expect(rows(t, ['me-lang', 'me-account', 'me-privacy', 'me-update', 'me-out', 'me-mods', 'me-site']), ['me-lang', 'me-account', 'me-privacy', 'me-update', 'me-out']);
    await tapKey(t, 'me-update');
    expect(k('upd-page'), findsOneWidget);
    expect(k('me-news'), findsOneWidget);
    expect(k('upd-check'), findsOneWidget);
    await tapKey(t, 'hr-back');
    expect(k('set-page'), findsOneWidget);
    // sign out: asked first; no – he stays; yes – signed out, no page of HR left
    await tapKey(t, 'me-out');
    await t.tap(find.text('Cancel'));
    await net(t);
    expect(k('set-page'), findsOneWidget);
    await tapKey(t, 'me-out');
    await t.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await net(t);
    await net(t);
    expect(k('set-page'), findsNothing);
    expect(k('me-page'), findsNothing);
    expect(s.stage == Stage.ready, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('without Smart Onboarding: New employees stays in the menu; nobody reports to him: Our team stays, no tab on Home', (t) async {
    phone(t);
    await home(t, onb: false, team: 0);
    expect(k('hh-team'), findsNothing);
    await tapKey(t, 'nav-me');
    expect(rows(t, menu), menu);
    await tapKey(t, 'me-ourteam');
    expect(k('ourteam-page'), findsOneWidget);
    expect(k('team-parts'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('an employee of one site: no site, no module on Home; a short menu', (t) async {
    phone(t);
    await home(t, full: false, team: 0);
    expect([k('hh-site'), k('hh-mods')].every((f) => f.evaluate().isEmpty), isTrue);
    await tapKey(t, 'nav-me');
    expect(rows(t, menu), ['me-details', 'me-docs', 'me-policies', 'me-assets', 'me-ourteam', 'me-settings']);
    expect(t.takeException(), isNull);
  });

  testWidgets('Home: the site and the module under his name – pressed: the modules of the site, his sites', (t) async {
    phone(t);
    final (s, _) = await home(t);
    expect(t.widget<Text>(k('hh-site-name')).data, contains('VTR'));
    expect(t.getSize(k('hh-site')).height, greaterThanOrEqualTo(44));
    expect(t.getSize(k('hh-mods')).height, greaterThanOrEqualTo(44));
    await t.tap(k('hh-mods'));
    await net(t);
    expect(s.modPick, isNull);
    expect(k('mods-hr'), findsOneWidget);
    await t.tap(k('mods-hr'));
    await net(t);
    await net(t);
    await t.tap(k('hh-site'));
    await net(t);
    expect(k('hr-home'), findsNothing);
    expect(s.stage, Stage.pickSite);
    expect(t.takeException(), isNull);
  });

  testWidgets('"My team" on Home is a tab only – nothing asked for it; inside: My team | Our team', (t) async {
    phone(t, h: 1190);
    final (_, srv) = await home(t);
    expect(k('hh-team'), findsOneWidget);
    expect([for (final x in t.widgetList<Text>(find.descendant(of: k('hh-team'), matching: find.byType(Text)))) x.data], ['My team', 'Open'], reason: 'its name and "Open" – no number');
    expect(srv.hrSent.where((x) => x['action'] == 'myTeam'), isEmpty);
    await tapKey(t, 'hh-team');
    await net(t);
    expect(k('team-page'), findsOneWidget);
    await tapKey(t, 'team-part-all');
    await net(t);
    expect(k('ourteam-page'), findsOneWidget);
    expect(k('team-page'), findsNothing);
    await tapKey(t, 'team-part-mine');
    await net(t);
    expect(k('team-page'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the whole chain (My team of 3.260.0) with Our team beside it; back on My team its numbers stand at once', (t) async {
    phone(t, h: 1190);
    await home(t, whole: true);
    await tapKey(t, 'hh-team');
    await net(t);
    expect(k('tv-hero'), findsOneWidget);
    expect(k('team-parts'), findsOneWidget);
    await tapKey(t, 'team-part-all');
    await net(t);
    expect(k('ourteam-page'), findsOneWidget);
    await t.tap(k('team-part-mine'));
    await t.pump();
    expect(k('tv-hero'), findsOneWidget);
    await net(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('Company policies: the leave & attendance policy stands with them', (t) async {
    phone(t);
    await home(t);
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-policies');
    expect(k('me-attpolicy'), findsOneWidget);
    await tapKey(t, 'me-attpolicy');
    await net(t);
    expect(k('policy-page'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('pictures', (t) async {
    Future<void> shot(String n) async {
      await pics(t);
      await t.pump(const Duration(milliseconds: 100));
      expect(t.takeException(), isNull, reason: n);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s261_$n.png'));
    }

    for (final (name, lang, w, h, text, dark) in [('en', 'en', 384.0, 832.0, 1.0, false), ('dark', 'en', 384.0, 832.0, 1.0, true), ('mr', 'mr', 384.0, 832.0, 1.0, false), ('hi', 'hi', 384.0, 832.0, 1.0, false), ('280', 'mr', 280.0, 760.0, 1.3, false), ('tablet', 'en', 820.0, 1180.0, 1.0, false)]) {
      await t.runAsync(() => Lang.i.set(lang));
      phone(t, w: w, h: name == 'en' || name == 'dark' ? 1190 : h, dark: dark, text: text);
      await home(t, whole: true);
      await shot('home_$name');
      phone(t, w: w, h: h, dark: dark, text: text);
      await t.pump();
      await tapKey(t, 'nav-me');
      await shot('menu_$name');
      await tapKey(t, 'me-settings');
      await shot('settings_$name');
      await tapKey(t, 'me-update');
      await shot('update_$name');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'hr-back');
      await tapKey(t, 'nav-home');
      phone(t, w: w, h: name == '280' ? 1500 : 1190, dark: dark, text: text);
      await t.pump();
      await tapKey(t, 'hh-team');
      phone(t, w: w, h: h, dark: dark, text: text);
      await t.pump();
      await net(t);
      await shot('team_$name');
      await tapKey(t, 'team-part-all');
      await net(t);
      await shot('ourteam_$name');
    }
    await t.runAsync(() => Lang.i.set('en'));
  }, tags: 'golden');
}
