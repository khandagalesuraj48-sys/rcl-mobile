// (24-12-2026 – his words: "ata sagle kahi banwayla chalu kr … aplela apple store warun apli app return reject kahich zale nahi pahije") THE
// IPHONE APP and Apple's App Review: no word of another phone system or its shop; the outside AI services named and asked before anything of
// his goes to them; no price and no way to pay; his account deleted on his word, asked in the app; the camera's "no" in words; a notification
// known by one number here and at the Portal. Android: everything as before (checked beside each). The phone's kind is a stand-in (onIphone).
// NOT here: a real iPhone, Apple's own dialogs, push through Apple.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/alerts.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/app_share.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/iphone.dart';
import 'package:rcl_mobile/core/ml_ready.dart';
import 'package:rcl_mobile/core/photo.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/core/whats_new.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/consent_gate.dart';
import 'package:rcl_mobile/screens/module_home.dart' show payChip;
import 'package:rcl_mobile/ui/scope.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, settle;

void main() {
  setUpAll(loadFonts);
  void iphone() {
    onIphone = () => true;
    addTearDown(() => onIphone = () => Platform.isIOS);
  }

  Session make(FakeServer srv) => Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);

  Future<void> tapKey(WidgetTester t, String key) async {
    if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await net(t);
  }

  String allText(WidgetTester t) => t.widgetList<RichText>(find.byType(RichText)).map((w) => w.text.toPlainText()).join('\n');

  test('the words: the way to the permissions as the iPhone names it; Android – as before; the camera\'s "no" is known', () {
    const w = 'Allow the camera (Settings › Apps › Sketchline › Permissions), then try again.';
    expect(phoneWords(w), w);
    iphone();
    expect(phoneWords(w), 'Allow the camera (Settings › Apps › Sketchline), then try again.');
    expect(cameraRefused(PlatformException(code: 'camera_access_denied')), isTrue);
    expect(cameraRefused(PlatformException(code: 'photo_access_denied')), isFalse);
    expect(cameraRefused(StateError('x')), isFalse);
    expect(mlWaiting(Exception('Waiting for the text optional module to be downloaded. Please wait.')), isFalse, reason: 'an iPhone has the readers in the app');
  });

  test('the camera refused on an iPhone comes back as words with the way to allow it; another fault stays itself', () async {
    iphone();
    await expectLater(cameraSaid<int>(() async => throw PlatformException(code: 'camera_access_denied')),
        throwsA(isA<PhotoProblem>().having((e) => e.message, 'words', contains('Settings › Apps › Sketchline)'))));
    await expectLater(cameraSaid<int>(() async => throw PlatformException(code: 'camera_access_denied'), ApiError.new), throwsA(isA<ApiError>()));
    await expectLater(cameraSaid<int>(() async => throw StateError('other')), throwsA(isA<StateError>()));
    expect(await cameraSaid(() async => 7), 7);
  });

  test('What is new on an iPhone: no line speaks of Android, Google Play or an APK; both languages keep the same lines; elsewhere the whole list', () {
    expect(identical(newsList, kNews), isTrue);
    iphone();
    expect(newsList, isNotEmpty);
    for (final n in newsList) {
      expect(n.en, isNotEmpty);
      for (final l in [...n.en, ...n.mr]) {
        expect(androidWords.hasMatch(l), isFalse, reason: '${n.id}: $l');
      }
    }
    expect(newsList.length, greaterThan(kNews.length - 4), reason: 'only the lines about the other phones are left out');
  });

  testWidgets('What is new is not shown at an iPhone\'s FIRST opening (nothing was updated yet) – the next version is', (t) async {
    iphone();
    final keep = MemoryKeep();
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold(body: SizedBox());
    })));
    await offerNews(ctx, keep, force: true);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('news-pop')), findsNothing);
    expect(await keep.read(kNewsSeen), '${kNews.first.id}');
  });

  test('Share app on an iPhone: only when its App Store page is known; never the page of a file', () {
    expect(canShareApp(), isTrue);
    expect(appShareText(), contains('/app'));
    iphone();
    expect(canShareApp(), kAppStorePage.isNotEmpty);
    expect(appShareText(), isNot(contains(kAppPage)));
  });

  test('a notification\'s number – the same here and at the Portal (rcl-portal lib/notify.js noteNum, test/notify_ios.test.js has these)', () {
    expect(Alerts.noteNum('a'), 1678518572);
    expect(Alerts.noteNum('3f0c1f8e-7d3a-4a52-9f0e-1c2b3a4d5e6f'), 472271686);
    expect(Alerts.noteNum(''), 18652613);
  });

  test('HR\'s chip: no price, no "pay" on an iPhone', () {
    expect(payChip({'s': 'due'}), 'Subscription due');
    iphone();
    expect(payChip({'s': 'due'}), '');
    expect(payChip({'s': 'trial', 'till': '2027-01-01'}), '');
    expect(payChip({'s': 'paused'}), 'Not open now');
  });

  testWidgets('HR paused on an iPhone: said plainly, whom to ask – no amount, no Pay, no UPI, no link', (t) async {
    iphone();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrPausedNow = true
      ..payWay = 'upi'
      ..hrPay = {'s': 'paused', 'who': 'employee', 'grace': '2026-10-10', 'canPay': true, 'amount': {'total': 4720, 'units': 1, 'rateAll': 4720, 'from': '2026-10-14', 'to': '2026-10-28', 'per': '15 days'}};
    final s = make(srv);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('pay-gate')), findsOneWidget);
    expect(find.byKey(const Key('pay-iphone')), findsOneWidget);
    expect(allText(t), contains('ask the administrator of your company'));
    for (final w in ['₹', 'Pay', 'UPI', 'subscription', 'taxes']) {
      expect(allText(t), isNot(contains(w)), reason: w);
    }
    expect(find.byKey(const Key('pay-go')), findsNothing);
  });

  Future<(FakeServer, Session, BuildContext)> inside(WidgetTester t) async {
    final srv = FakeServer(), s = make(srv);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    late BuildContext ctx;
    await t.pumpWidget(SessionScope(
        session: s,
        child: MaterialApp(home: Builder(builder: (c) {
          ctx = c;
          return const Scaffold(body: SizedBox());
        }))));
    return (srv, s, ctx);
  }

  testWidgets('before anything goes to Lion on an iPhone: Anthropic and Google are named; "Not now" = no, asked again; "I agree" = yes, never again', (t) async {
    iphone();
    final (_, _, ctx) = await inside(t);
    var f = lionMay(ctx);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lion-consent')), findsOneWidget);
    expect(allText(t), allOf(contains('Anthropic'), contains('Google'), contains('AI'), contains('Privacy Policy')));
    await t.tap(find.byKey(const Key('lion-consent-no')));
    await t.pumpAndSettle();
    expect(await f, isFalse);
    f = lionMay(ctx);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lion-consent-yes')));
    await t.pumpAndSettle();
    expect(await f, isTrue);
    f = lionMay(ctx);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lion-consent')), findsNothing, reason: 'asked once');
    expect(await f, isTrue);
  });

  testWidgets('another phone: nothing new is asked before a paper or his voice; the assistant\'s own question keeps its words', (t) async {
    final (_, s, ctx) = await inside(t);
    expect(await lionMay(ctx), isTrue);
    final f = aiConsent(ctx, s);
    await t.pumpAndSettle();
    expect(allText(t), allOf(contains('Lion service'), isNot(contains('Anthropic'))));
    await t.tap(find.text('Allow'));
    await t.pumpAndSettle();
    expect(await f, isTrue);
  });

  Future<(FakeServer, Session)> open(WidgetTester t, {void Function(FakeServer)? before}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true;
    before?.call(srv);
    final s = make(srv);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return (srv, s);
  }

  testWidgets('the notice on an iPhone: "I agree" (not "Allow" – that is the phone\'s own word), the AI services named; Android – as before', (t) async {
    iphone();
    await open(t, before: (s) => s.consentNeed = '2026-11-20');
    expect(find.byKey(const Key('consent-allow')), findsOneWidget);
    expect(allText(t), allOf(contains('I agree'), contains('Anthropic and Google'), contains('Privacy Policy'), isNot(contains('Decline'))));
    expect(find.text('Allow'), findsNothing);
    expect(find.byKey(const Key('acc-del')), findsNothing, reason: 'the notice at the opening is the notice only');
    onIphone = () => false;
  });

  testWidgets('Menu → Privacy → "Delete my account…": what goes, what may stay; asked first; sent; taken back', (t) async {
    final (srv, _) = await open(t, before: (s) => s.deleteAt = '');
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-settings'); // (3.261.0) Privacy is in Settings
    await tapKey(t, 'me-privacy');
    await tapKey(t, 'acc-del');
    expect(allText(t), allOf(contains('What is deleted'), contains('What may have to stay')));
    await tapKey(t, 'acc-del-ask');
    expect(srv.deleteDone, ['look'], reason: 'asked first');
    await t.tap(find.text('Cancel'));
    await settle(t, 400);
    expect(srv.deleteDone, ['look']);
    await tapKey(t, 'acc-del-ask');
    await t.tap(find.text('Send the request'));
    await net(t);
    expect(srv.deleteDone, ['look', 'ask']);
    expect(find.byKey(const Key('acc-del-sent')), findsOneWidget);
    expect(allText(t), contains('24-12-2026'));
    await tapKey(t, 'acc-del-back');
    expect(srv.deleteDone.last, 'back');
    expect(find.byKey(const Key('acc-del-ask')), findsOneWidget);
  });

  testWidgets('a Portal of before (it does not know the request): the website\'s steps instead of a button that does nothing', (t) async {
    await open(t);
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-settings'); // (3.261.0) Privacy is in Settings
    await tapKey(t, 'me-privacy');
    await tapKey(t, 'acc-del');
    expect(find.byKey(const Key('acc-del-web')), findsOneWidget);
    expect(find.byKey(const Key('acc-del-ask')), findsNothing);
  });

  // A NEW screen that names Android, Google Play or an APK: it asks onIphone() first (or can never be on an iPhone) – then it is named here with why.
  test('words of the other phones in the app\'s code: only in the places known not to be on an iPhone\'s screen', () {
    const known = {
      'lib/core/notes.dart': 'what the server is told of an Android phone',
      'lib/core/whats_new.dart': 'left out by newsList',
      'lib/core/iphone.dart': 'the words themselves',
      'lib/core/note_kit.dart': 'steps read from Android (health is empty elsewhere)',
      'lib/core/update.dart': 'the update by a file – checkUpdate gives nothing on an iPhone',
      'lib/core/ml_ready.dart': 'never on an iPhone (mlWaiting)',
      'lib/core/alerts.dart': 'names of Android classes',
      'lib/screens/me.dart': 'only onPlay()',
      'lib/screens/hr_menu.dart': 'only onPlay()',
      'lib/screens/play_rows.dart': 'only onPlay()',
      'lib/screens/notes_screens.dart': 'the set-up and the health page – opened only for steps an Android phone gives',
      'lib/screens/note_layer.dart': 'reminders read from Android; the Play rule is not asked on an iPhone',
      'lib/screens/app_link_prompt.dart': 'Android\'s own links',
      'lib/screens/call.dart': 'other words on an iPhone',
      'lib/screens/meet_screens.dart': 'the phone\'s screen – Android alone (canScreen)',
    };
    final quoted = RegExp(r"'(?:[^'\\\n]|\\.)*'" '|' r'"(?:[^"\\\n]|\\.)*"');
    final found = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final code = f.readAsStringSync().replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '').split('\n').where((l) => !l.trimLeft().startsWith('//')).map((l) => l.replaceFirst(RegExp(r'\s//\s.*$'), '')).join('\n');
      if (quoted.allMatches(code).any((m) => RegExp(r'\bAndroid\b|Google Play|Play Store|\bAPK\b').hasMatch(m.group(0)!))) found.add(f.path.replaceAll('\\', '/'));
    }
    expect(found.difference(known.keys.toSet()), isEmpty, reason: 'a new place – ask onIphone() there, then name it here');
  });

  test('what Apple reads in the project: every permission said, the privacy manifest, push, iPhone only', () {
    final info = File('ios/Runner/Info.plist').readAsStringSync(), proj = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    for (final k in ['Camera', 'Microphone', 'PhotoLibrary', 'LocationWhenInUse', 'LocationAlwaysAndWhenInUse', 'FaceID', 'Motion', 'SpeechRecognition', 'AppleMusic']) {
      expect(info, contains('<key>NS${k}UsageDescription</key>'), reason: k);
    }
    expect(info, allOf(contains('<string>remote-notification</string>'), contains('<string>location</string>')));
    expect(RegExp('CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;').allMatches(proj).length, 3);
    expect(proj, allOf(contains('PrivacyInfo.xcprivacy in Resources */,'), isNot(contains('TARGETED_DEVICE_FAMILY = "1,2"'))));
    expect(File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync(), contains('NSPrivacyCollectedDataTypePreciseLocation'));
    final wf = File('.github/workflows/appstore.yml').readAsStringSync();
    expect(wf, allOf(contains('flutter build ipa'), isNot(contains('shorebird release'))));
  });
}
