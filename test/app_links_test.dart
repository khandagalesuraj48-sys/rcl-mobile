// (3.223.0 – his brief "AUTOMATIC APP LINK PERMISSION DETECTION", 15-12-2026) the "Enable App Links" box: shown only when Android says the
// ERP's links do not open in the app; "Enable Now" opens Android's "Open by default" page; back from it Android is read again – on: the box
// closes by itself with a short "App Links are on"; still off: it says so; "Not Now" (Back, a touch outside): not asked again for a day;
// on: never shown; switched off later: asked at a coming back; one box at a time; never in HR's own app. Android itself is a stand-in here
// (AppLinkKit) – the real phone's answers are NOT checked by these tests. Pictures: s223_applinks_* (tag golden).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/app_kind.dart' as kind;
import 'package:rcl_mobile/core/app_links.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/app_link_prompt.dart';
import 'package:rcl_mobile/ui/motion.dart' show popDialog;

import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, net, pics, ready, settle;

class _LinkKit extends AppLinkKit {
  _LinkKit(this.st);
  AppLinkState st;
  int asked = 0, opened = 0;
  String page = 'default';
  @override
  Future<AppLinkState> state() async {
    asked++;
    return st;
  }

  @override
  Future<String> open() async {
    opened++;
    return page;
  }
}

const _host = 'oneclicksolution-erp.vercel.app';
AppLinkState _off() => const AppLinkState({'sdk': 34, 'how': 'dvm', 'allowed': true, 'hosts': {_host: 'none'}, 'enabled': false});
AppLinkState _offAllow() => const AppLinkState({'sdk': 34, 'how': 'dvm', 'allowed': false, 'hosts': {_host: 'verified'}, 'enabled': false});
AppLinkState _on() => const AppLinkState({'sdk': 34, 'how': 'dvm', 'allowed': true, 'hosts': {_host: 'verified'}, 'enabled': true});
AppLinkState _old() => const AppLinkState({'sdk': 30, 'how': 'resolve', 'handler': 'chooser', 'enabled': false});

final _t0 = DateTime(2026, 10, 14, 10, 30);
const _msg = 'Enable supported links to open ERP links and QR codes directly in Sketchline Lion.';
const _ok = 'App Links are on – ERP links and QR codes open in Sketchline Lion.';

void main() {
  setUpAll(loadFonts);

  Future<Session> open(WidgetTester t, _LinkKit kit, {Size size = const Size(1080, 2340), double dpr = 3, Brightness? light}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = dpr;
    addTearDown(t.view.reset);
    if (light != null) {
      t.platformDispatcher.platformBrightnessTestValue = light;
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    }
    final was = AppLinkKit.kit;
    AppLinkKit.kit = kit;
    AppLinkPrompt.i.reset();
    AppLinkPrompt.i.clock = () => _t0;
    addTearDown(() {
      AppLinkKit.kit = was;
      AppLinkPrompt.i.reset();
    });
    final s = await ready(t, FakeServer());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return s;
  }

  // the app to the background (Android's settings in front) and back
  Future<void> back(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await settle(t, 200);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await net(t);
  }

  test('the rule: asked only when Android SAYS off, and not for a day after "Not Now"', () {
    final day = kAppLinkQuiet.inMilliseconds;
    expect(appLinkAsk(_off(), laterAt: 0, now: _t0), isTrue);
    expect(appLinkAsk(_on(), laterAt: 0, now: _t0), isFalse);
    expect(appLinkAsk(AppLinkState.unknown, laterAt: 0, now: _t0), isFalse, reason: 'not readable: never asked');
    final at = _t0.millisecondsSinceEpoch;
    expect(appLinkAsk(_off(), laterAt: at - day + 60000, now: _t0), isFalse, reason: '"Not Now" less than a day ago');
    expect(appLinkAsk(_off(), laterAt: at - day, now: _t0), isTrue, reason: 'a day after "Not Now"');
    expect(_off().missing, 'add');
    expect(_offAllow().missing, 'allow');
    expect(_old().missing, 'old');
    expect(_off().hosts, {_host: 'none'});
  });

  testWidgets('off (Android 12+): the box at the opening; "Enable Now" opens "Open by default" once and the box stays; back with it ON → the box closes by itself and says so', (t) async {
    final kit = _LinkKit(_off());
    final s = await open(t, kit);
    expect(find.byKey(const Key('al-box')), findsOneWidget);
    expect(find.text('Enable App Links'), findsOneWidget);
    expect(find.text(_msg), findsOneWidget);
    expect(find.text('Enable Now'), findsOneWidget);
    expect(find.text('Not Now'), findsOneWidget);
    expect(find.text('In Settings, tap "Add link" and tick $_host.'), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets, reason: 'the app is open behind it');
    await t.tap(find.byKey(const Key('al-enable')));
    await settle(t, 400);
    expect(kit.opened, 1, reason: 'one press – one page; nothing opens by itself');
    expect(find.byKey(const Key('al-box')), findsOneWidget, reason: 'the box waits while he is in the settings');
    kit.st = _on(); // he switched it on in Android's settings
    await back(t);
    expect(find.byKey(const Key('al-box')), findsNothing, reason: 'read again: on → closed by itself');
    expect(find.text(_ok), findsOneWidget, reason: 'a short line that it is on');
    expect(await s.api.keep.read(kAppLinkLater), isNull, reason: 'not a "Not Now"');
    expect(kit.opened, 1);
    await settle(t, 3500); // (the line goes by itself)
    await back(t);
    expect(find.byKey(const Key('al-box')), findsNothing, reason: 'on: never shown again');
  });

  testWidgets('back from the settings still OFF: the box stays and says so (one box only); "Not Now" closes it; not asked for a day; after the day asked again', (t) async {
    final kit = _LinkKit(_off());
    final s = await open(t, kit);
    await t.tap(find.byKey(const Key('al-enable')));
    await settle(t, 400);
    await back(t);
    expect(find.byKey(const Key('al-box')), findsOneWidget, reason: 'never a second box');
    expect(find.byKey(const Key('al-still')), findsOneWidget);
    expect(find.text('Still off on this phone – try again, or choose Not Now.'), findsOneWidget);
    await back(t);
    await back(t);
    expect(find.byKey(const Key('al-box')), findsOneWidget, reason: 'many comings back – still one box');
    await t.tap(find.byKey(const Key('al-later')));
    await settle(t, 600);
    expect(find.byKey(const Key('al-box')), findsNothing);
    expect(await s.api.keep.read(kAppLinkLater), '${_t0.millisecondsSinceEpoch}', reason: 'his choice is kept');
    final asked = kit.asked;
    await back(t);
    expect(kit.asked, asked + 1, reason: 'Android is still read at every coming back');
    expect(find.byKey(const Key('al-box')), findsNothing, reason: 'not asked again within the day');
    AppLinkPrompt.i.clock = () => _t0.add(const Duration(hours: 25));
    await back(t);
    expect(find.byKey(const Key('al-box')), findsOneWidget, reason: 'a day later, still off: asked again');
  });

  testWidgets('on: never shown – at the opening and the comings back; switched OFF later: asked at the coming back', (t) async {
    final kit = _LinkKit(_on());
    await open(t, kit);
    expect(kit.asked, greaterThanOrEqualTo(1), reason: 'read at the opening');
    expect(find.byKey(const Key('al-box')), findsNothing);
    await back(t);
    expect(find.byKey(const Key('al-box')), findsNothing);
    kit.st = _offAllow(); // he switched "Open supported links" off
    await back(t);
    expect(find.byKey(const Key('al-box')), findsOneWidget);
    expect(find.text('In Settings, turn on "Open supported links".'), findsOneWidget);
  });

  testWidgets('not readable (Android did not say) – never shown; HR\'s own app (Elephant) – never asked', (t) async {
    final kit = _LinkKit(AppLinkState.unknown);
    await open(t, kit);
    expect(find.byKey(const Key('al-box')), findsNothing);
    await back(t);
    expect(find.byKey(const Key('al-box')), findsNothing);
    final was = kind.appKind;
    kind.appKind = () => 'elephant';
    addTearDown(() => kind.appKind = was);
    kit
      ..st = _off()
      ..asked = 0;
    await back(t);
    expect(find.byKey(const Key('al-box')), findsNothing);
    expect(kit.asked, 0, reason: 'HR\'s app is not on the site\'s assetlinks.json – not asked');
  });

  testWidgets('another box on the screen first: the "Enable App Links" box waits for it, then comes once', (t) async {
    final kit = _LinkKit(_on());
    await open(t, kit);
    final nav = Navigator.of(t.element(find.byType(Scaffold).first), rootNavigator: true);
    popDialog<void>(context: nav.context, builder: (c) => AlertDialog(key: const Key('other-box'), content: const Text('Other'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))])).ignore();
    await settle(t, 600);
    kit.st = _off();
    await back(t);
    expect(find.byKey(const Key('other-box')), findsOneWidget);
    expect(find.byKey(const Key('al-box')), findsNothing, reason: 'never one box over another');
    await t.tap(find.text('OK'));
    await settle(t, 3600); // (it looks again every 3 s)
    await net(t);
    expect(find.byKey(const Key('al-box')), findsOneWidget, reason: 'after the other box');
  });

  testWidgets('Android 11 and before: asked when another app opens the link; a phone without the settings page: the way to it in words; Back = Not Now', (t) async {
    final kit = _LinkKit(_old())..page = '';
    final s = await open(t, kit);
    expect(find.byKey(const Key('al-box')), findsOneWidget);
    expect(find.text('In Settings, open "Open by default" and choose "Open in this app".'), findsOneWidget);
    await t.tap(find.byKey(const Key('al-enable')));
    await settle(t, 400);
    expect(find.text('Open Android Settings → Apps → Sketchline Lion → Open by default.'), findsOneWidget);
    await t.binding.handlePopRoute(); // the phone's Back
    await settle(t, 600);
    expect(find.byKey(const Key('al-box')), findsNothing);
    expect(await s.api.keep.read(kAppLinkLater), isNotNull, reason: 'Back is his "Not Now"');
  });

  testWidgets('a folded phone\'s cover (280 wide): the box fits (no overflow)', (t) async {
    final kit = _LinkKit(_off());
    await open(t, kit, size: const Size(840, 1800), dpr: 3);
    expect(find.byKey(const Key('al-box')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final (name, size, dpr, light) in [
    ('s223_applinks_light', const Size(1080, 2340), 3.0, Brightness.light),
    ('s223_applinks_dark', const Size(1080, 2340), 3.0, Brightness.dark),
    ('s223_applinks_tablet', const Size(2560, 1600), 2.0, Brightness.light),
  ]) {
    testWidgets('(picture) $name', (t) async {
      await open(t, _LinkKit(_off()), size: size, dpr: dpr, light: light);
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }, tags: ['golden']);
  }
}
