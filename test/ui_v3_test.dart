// (UI V3, 31-12-2026) ONE VISUAL SYSTEM – the colours' contrast in both modes, the mode changed while a page is open (what he typed, where he was and the page itself stay), the main pages at 320 – 430 wide with letters at 100, 130 and 200 %.
// Against the test server; made-up people.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/ui/tokens.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'my_team_home_test.dart' show person;
import 'screens_test.dart' show loadFonts, net;

double _lum(int c) {
  double f(int v) {
    final x = v / 255;
    return x <= .03928 ? x / 12.92 : math.pow((x + .055) / 1.055, 2.4).toDouble();
  }

  return .2126 * f(c >> 16 & 255) + .7152 * f(c >> 8 & 255) + .0722 * f(c & 255);
}

double contrast(int a, int b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  setUpAll(loadFonts);

  test('every word on every ground it stands on: 4.5 : 1 or more, light and dark', () {
    const grounds = {'bg': C.bg, 'card': C.card, 'inset': C.inset};
    const words = {'ink': C.ink, 'muted': C.muted, 'faint': C.faint, 'brandInk': C.brandInk, 'gold': C.gold, 'ok': C.ok, 'bad': C.bad};
    final low = <String>[];
    void see(String name, int fg, int bg, [double least = 4.5]) {
      final x = contrast(fg, bg);
      if (x < least) low.add('$name ${x.toStringAsFixed(2)}');
    }

    for (final g in grounds.entries) {
      for (final w in words.entries) {
        see('light ${w.key} on ${g.key}', w.value.light, g.value.light);
        see('dark ${w.key} on ${g.key}', w.value.dark, g.value.dark);
      }
    }
    see('light ok on okSoft', C.ok.light, C.okSoft.light);
    see('dark ok on okSoft', C.ok.dark, C.okSoft.dark);
    see('light bad on badSoft', C.bad.light, C.badSoft.light);
    see('dark bad on badSoft', C.bad.dark, C.badSoft.dark);
    // white words on the grounds of a button; the words of the blue head at its palest end (0xFF24408A)
    for (final x in {'brand': C.brand, 'brandLift': C.brandLift, 'okFill': C.okFill, 'badFill': C.badFill}.entries) {
      see('white on ${x.key}', 0xFFFFFFFF, x.value.toARGB32());
    }
    for (final x in {'onBrandSoft': C.onBrandSoft, 'goldOnBrand': C.goldOnBrand, 'okOnBrand': C.okOnBrand, 'badOnBrand': C.badOnBrand}.entries) {
      see('${x.key} on the head', x.value.toARGB32(), 0xFF24408A);
    }
    for (final t in const [C.ink, C.muted, C.faint, C.brandInk, C.gold, C.ok, C.bad]) {
      see('white on the fill of ${t.light.toRadixString(16)}', 0xFFFFFFFF, fillOf(t).toARGB32());
    }
    // a ticked box is seen beside the card it stands on
    see('light tick on card', C.tick.light, C.card.light, 3);
    see('white on the dark tick', 0xFFFFFFFF, C.tick.dark);
    expect(low, isEmpty);
  });

  void phone(WidgetTester t, {double w = 390, double h = 844, bool dark = false, double text = 1}) {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = Size(w * 2, h * 2);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Finder k(String x) => find.byKey(Key(x));

  Future<void> tapKey(WidgetTester t, String key) async {
    if (k(key).evaluate().isEmpty) await t.scrollUntilVisible(k(key), 200, scrollable: find.byType(Scrollable).hitTestable().first);
    await t.ensureVisible(k(key).first);
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(k(key).first, warnIfMissed: false);
    await net(t);
    await net(t);
  }

  Future<Session> open(WidgetTester t, {bool hr = true}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = hr
      ..hrV198 = hr
      ..hrTeamToday = '2026-10-14'
      ..hrQuick = {
        'approvals': {'ok': true, 'may': true, 'count': 4},
        'onboarding': {'ok': true, 'may': true, 'count': 1},
        'requests': {'ok': true, 'may': true, 'pending': 1},
      };
    srv.hrTeamPeople = [for (var i = 0; i < 6; i++) person(i, i < 4 ? 'in' : 'not', inAt: i < 4 ? '08:52' : '', photo: false)];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
      await s.chooseSite('S1');
    });
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    if (s.siteHome && !hr) s.pickModule('mechanical');
    if (hr) await tapKey(t, 'mods-hr');
    await net(t);
    return s;
  }

  testWidgets('the phone goes dark while a form is open: the page, what was typed and where it was scrolled stay; its colours change', (t) async {
    phone(t);
    await open(t, hr: false);
    await tapKey(t, 'tab-entries');
    await tapKey(t, 'entries-Log Book');
    await t.enterText(find.byType(TextField).first, 'MH-25');
    await t.pump(const Duration(milliseconds: 400));
    final before = t.element(find.byType(TextField).first);
    t.platformDispatcher.platformBrightnessTestValue = ui.Brightness.dark;
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('MH-25'), findsWidgets);
    expect(identical(before, t.element(find.byType(TextField).first)), isTrue, reason: 'the same box – nothing is made anew');
    expect(Theme.of(before).brightness, Brightness.dark);
    t.platformDispatcher.platformBrightnessTestValue = ui.Brightness.light;
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('MH-25'), findsWidgets);
    expect(Theme.of(before).brightness, Brightness.light);
  });

  testWidgets('HR Home scrolled: the mode changes – it stays where it was', (t) async {
    phone(t, w: 320, h: 568, text: 1.3);
    await open(t);
    final pos = t.state<ScrollableState>(find.descendant(of: k('hr-home'), matching: find.byType(Scrollable)).first).position;
    pos.jumpTo(180);
    await t.pump();
    t.platformDispatcher.platformBrightnessTestValue = ui.Brightness.dark;
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(t.state<ScrollableState>(find.descendant(of: k('hr-home'), matching: find.byType(Scrollable)).first).position.pixels, 180);
  });

  // what a page says when it does not fit
  final bad = <String>[];
  Future<void> walk(WidgetTester t, String name, Future<void> Function() go) async {
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      final x = d.exceptionAsString().split('\n').first, w = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(d.toString())?.group(0) ?? '';
      bad.add('$name: $x $w');
    };
    try {
      await go();
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    } catch (e) {
      bad.add('$name: ${'$e'.split('\n').first}');
    } finally {
      FlutterError.onError = old;
    }
  }

  for (final (w, h) in const [(320.0, 568.0), (360.0, 640.0), (390.0, 844.0), (430.0, 932.0)]) {
    for (final text in const [1.0, 1.3, 2.0]) {
      testWidgets('HR pages fit: ${w.toInt()} wide, letters ${(text * 100).toInt()} %', (t) async {
        bad.clear();
        final reached = <String>[];
        phone(t, w: w, h: h, text: text, dark: w == 360 || w == 430);
        await walk(t, 'Home', () => open(t));
        await walk(t, 'Home end', () async => t.drag(k('hr-home'), const Offset(0, -900)));
        await walk(t, 'My attendance', () => tapKey(t, 'hh-att'));
        for (final x in const ['att-v-leave', 'att-v-reg', 'att-v-pay', 'att-v-mine']) {
          if (k(x).evaluate().isNotEmpty) await walk(t, x, () => tapKey(t, x));
        }
        await walk(t, 'back', () => tapKey(t, 'hr-back'));
        for (final x in const ['hh-team', 'hh-work', 'hh-switch']) {
          await walk(t, x, () => tapKey(t, x));
          await walk(t, '$x back', () async => t.state<NavigatorState>(find.byType(Navigator).last).maybePop());
          await walk(t, '$x back', () => net(t));
        }
        for (final x in const ['me-details', 'me-docs', 'me-policies', 'me-assets', 'me-ourteam', 'me-onb', 'me-transfers', 'me-newemp', 'me-phones', 'me-attpolicy', 'me-lang', 'me-account', 'me-privacy']) {
          t.state<NavigatorState>(find.byType(Navigator).last).popUntil((r) => r.isFirst);
          await t.pump(const Duration(milliseconds: 600));
          if (k('me-details').evaluate().isEmpty) await walk(t, 'Menu', () => tapKey(t, 'nav-me'));
          if (k(x).evaluate().isEmpty) {
            for (var i = 0; i < 12 && k(x).evaluate().isEmpty; i++) {
              await t.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, -200));
              await t.pump(const Duration(milliseconds: 50));
            }
          }
          if (k(x).evaluate().isEmpty) continue; // (not in this person's menu)
          reached.add(x);
          await walk(t, x, () => tapKey(t, x));
          await walk(t, '$x end', () async => t.drag(find.byType(Scrollable).hitTestable().last, const Offset(0, -900), warnIfMissed: false));
        }
        expect(reached.length, greaterThan(7), reason: '$reached');
        expect(bad, isEmpty);
      });

      testWidgets('Vehicle pages fit: ${w.toInt()} wide, letters ${(text * 100).toInt()} %', (t) async {
        bad.clear();
        phone(t, w: w, h: h, text: text, dark: w == 320 || w == 390);
        await walk(t, 'Home', () => open(t, hr: false));
        await walk(t, 'Entries', () => tapKey(t, 'tab-entries'));
        await walk(t, 'Diesel Issue list', () => tapKey(t, 'entries-Diesel Issue'));
        await walk(t, 'New Diesel Issue', () async {
          await t.tap(find.text('New Entry').first);
          await net(t);
        });
        await walk(t, 'back', () async => t.state<NavigatorState>(find.byType(Navigator).last).maybePop());
        await walk(t, 'back', () async => t.state<NavigatorState>(find.byType(Navigator).last).maybePop());
        await walk(t, 'Reports', () => tapKey(t, 'tab-reports'));
        await walk(t, 'Me', () => tapKey(t, 'tab-me'));
        expect(bad, isEmpty);
      });
    }
  }
}
