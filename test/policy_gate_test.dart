// (3.252.0 – rcl-hr step 40; his words of 26-12-2026: "user employee policy accept krel nantr app chalu hoil ani tyach te acceptance normal
// acceptance nasel as a degital signuture sarke asel"; "compny policy first page war mark in out nko deus … read as nko … user la floww samjw";
// "ok otp theu") the company's policies first: 1 their own pages and one button "Accept – get OTP" · 2 the OTP, read from its SMS by itself,
// accepted by itself · 3 the stamp, "Open the app". No IN / OUT is offered before it. Also: a wrong OTP, the SMS that does not go (e-mail), no
// code at all (let in today), HR not answering (the app is never locked), an IN refused for a policy, Menu → Company policies. Made-up data.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show attendPdfOut, attendSelfieForTest;
import 'package:rcl_mobile/screens/policy_gate.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show attPage, clearOfBar, loadFonts, net, pics, settle;
import 'sms_autofill_test.dart' show FakePhone;

/// Two pages of a made-up policy (POL_PAGES = a folder of PNGs, to look at real ones).
Future<List<Uint8List>?> _pages(Uint8List _) async {
  final dir = Platform.environment['POL_PAGES'] ?? '';
  if (dir.isNotEmpty) return [for (final f in Directory(dir).listSync().whereType<File>().toList()..sort((a, b) => a.path.compareTo(b.path))) f.readAsBytesSync()];
  return [
    for (var p = 1; p <= 2; p++)
      () {
        final i = img.Image(width: 620, height: 877)..clear(img.ColorRgb8(255, 255, 255));
        img.drawString(i, 'POLICY - page $p', font: img.arial24, x: 60, y: 60, color: img.ColorRgb8(20, 30, 60));
        for (var y = 130; y < 800; y += 28) {
          img.fillRect(i, x1: 60, y1: y, x2: y % 5 == 0 ? 460 : 560, y2: y + 8, color: img.ColorRgb8(200, 205, 215));
        }
        return Uint8List.fromList(img.encodePng(i));
      }()
  ];
}

final _two = [
  {'policy': 1, 'title': 'Loan Policy', 'version': 1, 'version_id': 11, 'effective_from': '2027-01-01', 'pages': 2, 'changed': '', 'again': false},
  {'policy': 2, 'title': 'Disciplinary Action Policy', 'version': 1, 'version_id': 12, 'effective_from': '2027-01-01', 'pages': 2, 'changed': '', 'again': false},
];

void main() {
  setUpAll(loadFonts);

  Future<(FakeServer, Session, FakePhone)> open(WidgetTester t, {List<Map<String, dynamic>>? gate, void Function(FakeServer)? set, Size size = const Size(1080, 2340), String lang = ''}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    AttendKit.kit = FakeAttendKit();
    PolicyPages.fake = _pages;
    addTearDown(() {
      AttendKit.kit = AttendKit();
      PolicyPages.fake = null;
      Lang.i.set('');
    });
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => selfie;
    addTearDown(() => attendSelfieForTest = null);
    final ph = FakePhone()..install(t);
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true;
    srv.hrPolGate.addAll([for (final r in gate ?? _two) {...r}]);
    set?.call(srv);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => File(p).readAsStringSync())..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    if (lang.isNotEmpty) await t.runAsync(() => Lang.i.set(lang, read: (p) async => File(p).readAsStringSync()));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await net(t);
    return (srv, s, ph);
  }

  testWidgets('the app opens only after: the pages → "Accept – get OTP" → the SMS\'s code goes in and accepts by itself → the stamp → Home', (t) async {
    final (srv, _, ph) = await open(t);
    expect(find.byKey(const Key('pol-gate')), findsOneWidget);
    expect(find.byKey(const Key('hr-home')), findsNothing, reason: 'the app waits – no IN / OUT, nothing else');
    expect(find.byKey(const Key('pol-step-1')), findsOneWidget);
    expect(find.text('Loan Policy'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.byKey(const Key('pol-page-11-0')), findsOneWidget, reason: 'the policy\'s own pages, no button to open them');
    expect(find.text('I have read both policies and I accept them.'), findsOneWidget);
    expect(srv.hrPolOtps, isEmpty);
    await t.tap(find.byKey(const Key('pol-otp')));
    await net(t);
    expect(srv.hrPolOtps.single['versions'], [11, 12]);
    expect([srv.hrPolOtps.single['via'], srv.hrPolOtps.single['app']], ['sms', 'FA+9qCX9VSu'], reason: 'the app\'s hash goes with it – the number never');
    expect(find.byKey(const Key('pol-step-2')), findsOneWidget);
    expect(find.text('Sent to your mobile ••••••4321'), findsOneWidget);
    expect(find.byKey(const Key('pol-wait')), findsOneWidget);
    expect(find.byKey(const Key('pol-resend')), findsNothing);
    // the SMS came: the six digits go in, the sixth accepts
    await ph.sms(t, '482913');
    await settle(t, 300);
    await net(t);
    await settle(t, 700);
    expect(srv.hrPolSigns.single['versions'], [11, 12]);
    expect([srv.hrPolSigns.single['code'], srv.hrPolSigns.single['via'], '${srv.hrPolSigns.single['shown_at']}'.endsWith('Z')], ['482913', 'app', true]);
    expect(find.byKey(const Key('pol-done')), findsOneWidget);
    expect(find.text('Policies accepted'), findsOneWidget);
    expect(find.text('Ramesh Shinde'), findsWidgets);
    expect(find.text('Verified by OTP • ••••4321'), findsOneWidget);
    expect(find.text('Ref POL-2026-000123'), findsOneWidget);
    expect(find.text('Loan Policy V1'), findsOneWidget);
    await t.tap(find.byKey(const Key('pol-open')));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('pol-gate')), findsNothing);
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
  });

  testWidgets('a wrong OTP: said, the boxes empty, typed again; the phone\'s Back does not leave the policies', (t) async {
    final (srv, _, _) = await open(t, gate: [_two.first]);
    expect(find.text('I have read this policy and I accept it.'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t, 400);
    expect(find.byKey(const Key('pol-gate')), findsOneWidget);
    await t.tap(find.byKey(const Key('pol-otp')));
    await net(t);
    await t.enterText(find.byKey(const Key('pol-code')), '111111');
    await net(t);
    await settle(t, 900);
    expect(find.byKey(const Key('pol-otp-err')), findsOneWidget);
    expect(find.textContaining('The OTP is wrong or has expired. 5 left to try.'), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('pol-code'))).controller!.text, '');
    expect(srv.hrPolSigns, isEmpty);
    await t.enterText(find.byKey(const Key('pol-code')), '482913');
    await net(t);
    await settle(t, 700);
    expect(srv.hrPolSigns.length, 1);
    expect(find.text('Policy accepted'), findsOneWidget);
  });

  testWidgets('the SMS does not go: the code comes by e-mail by itself; after a minute "Send the OTP again"', (t) async {
    final (srv, _, _) = await open(t, set: (s) => s.hrPolSmsFail = true);
    await t.tap(find.byKey(const Key('pol-otp')));
    await net(t);
    await net(t);
    expect([for (final o in srv.hrPolOtps) o['via']], ['sms', 'mail']);
    expect(find.text('Sent to your e-mail ra•••@rcl.test'), findsOneWidget);
    for (var i = 0; i < 61; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.byKey(const Key('pol-resend')), findsOneWidget);
    await t.tap(find.byKey(const Key('pol-resend')));
    await net(t);
    expect(srv.hrPolOtps.length, 3);
  });

  testWidgets('no code could be sent at all: he is let in today, nothing is accepted', (t) async {
    final (srv, _, _) = await open(t, set: (s) => s.hrPolLater = true);
    srv.hrPolGate.clear(); // the server does not hold him today
    await t.tap(find.byKey(const Key('pol-otp')));
    await net(t);
    await net(t);
    expect(srv.hrPolSigns, isEmpty);
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
    await settle(t, 6000);
  });

  testWidgets('opened again while a policy waits: Home is not shown before HR has answered; HR not reached – the app opens (never locked)', (t) async {
    final (srv, s, _) = await open(t);
    expect(find.byKey(const Key('pol-gate')), findsOneWidget);
    expect(await s.api.keep.read('pol_wait'), '1');
    await t.pumpWidget(const SizedBox());
    final hold = srv.hrGateWait = Completer<void>();
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('pol-asking')), findsOneWidget);
    expect(find.byKey(const Key('hr-home')), findsNothing, reason: 'no IN / OUT for a moment before the policies');
    hold.complete();
    for (var i = 0; i < 8 && find.byKey(const Key('hr-home')).evaluate().isEmpty; i++) {
      await net(t, 1500);
    }
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
  });

  testWidgets('a changed policy: what has changed is said on top of its new version', (t) async {
    await open(t, gate: [
      {'policy': 1, 'title': 'Loan Policy', 'version': 2, 'version_id': 21, 'effective_from': '2027-02-01', 'pages': 2, 'changed': 'Monthly instalment: up to 25 % of the salary (was 20 %).', 'again': true}
    ]);
    expect(find.byKey(const Key('pol-changed-21')), findsOneWidget);
    expect(find.text('Loan Policy has changed'), findsOneWidget);
    expect(find.text('Loan Policy – Version 2'), findsOneWidget);
    await pics(t);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s252_policy_changed.png')); // (a picture – drawn, never compared here)
  });

  testWidgets('an IN is refused for a policy (published while the app was open): the three steps open over the page, then he marks', (t) async {
    final (srv, _, ph) = await open(t, gate: const []);
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
    srv.hrPolGate.addAll([for (final r in _two) {...r}]);
    srv.hrPolStop = true;
    await attPage(t);
    await t.ensureVisible(find.byKey(const Key('att-punch')));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(const Key('att-punch')));
    await t.tap(find.byKey(const Key('att-punch')));
    for (var i = 0; i < 12 && find.byKey(const Key('pol-gate')).evaluate().isEmpty; i++) {
      await net(t, 1500);
    }
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'punch')['pol'], 1, reason: 'the server knows this app can ask the policy');
    expect(find.byKey(const Key('pol-gate')), findsOneWidget, reason: 'the policies, not only a message');
    expect(srv.hrPunches, isEmpty);
    await t.tap(find.byKey(const Key('pol-otp')));
    await net(t);
    await ph.sms(t, '482913');
    await settle(t, 300);
    await net(t);
    await settle(t, 700);
    await t.tap(find.byKey(const Key('pol-open')));
    await net(t);
    await settle(t, 900);
    expect(find.byKey(const Key('pol-gate')), findsNothing);
    expect(srv.hrPolSigns.length, 1);
    await settle(t, 6000);
  });

  testWidgets('Menu → Company policies: accepted with the stamp, all versions, his accepted copy into Downloads; one that waits opens the three steps', (t) async {
    final was = attendPdfOut;
    final out = <String>[];
    attendPdfOut = (b, n) async => out.add(n);
    addTearDown(() => attendPdfOut = was);
    final stamp = {'name': 'Ramesh Shinde', 'code': 'RCL007', 'company': 'Rachana Construction Company', 'when': '26-12-2026, 10:42:18 AM', 'via': 'sms', 'to': '••••4321', 'ref': 'POL-2026-000123'};
    final (srv, _, _) = await open(t, gate: const [], set: (s) => s.hrPolicies.addAll([
          {'policy': 1, 'title': 'Loan Policy', 'mandatory': true, 'version': 2, 'version_id': 21, 'effective_from': '2027-02-01', 'body': '', 'has_file': true, 'otp': true, 'gate': true, 'pages': 7, 'changed': 'x', 'accepted_at': '2026-12-26T05:12:18.000Z', 'stamp': stamp, 'ref': 'POL-2026-000123',
            'versions': [
              {'version': 2, 'version_id': 21, 'effective_from': '2027-02-01', 'accepted': '26-12-2026, 10:42:18 AM', 'copy': true},
              {'version': 1, 'version_id': 11, 'effective_from': '2027-01-01', 'accepted': '20-12-2026, 09:05:00 AM', 'copy': true}
            ]},
          {'policy': 2, 'title': 'Disciplinary Action Policy', 'mandatory': true, 'version': 1, 'version_id': 12, 'effective_from': '2027-01-01', 'body': '', 'has_file': true, 'otp': true, 'gate': false, 'pages': 4, 'accepted_at': null}
        ]));
    await t.tap(find.byKey(const Key('nav-me')));
    await net(t);
    await t.tap(find.byKey(const Key('me-policies')));
    await net(t);
    await settle(t, 500);
    expect(find.text('Version 2 • in force from 01-02-2027'), findsOneWidget);
    expect(find.text('Accepted 26-12-2026, 10:42 AM'), findsOneWidget);
    expect(find.text('Read and accept'), findsOneWidget);
    await pics(t);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s252_policies_list.png')); // (a picture – drawn, never compared here)
    await t.tap(find.byKey(const Key('pol-1')));
    await net(t);
    await settle(t, 500);
    expect(find.byKey(const Key('pol-stamp')), findsOneWidget);
    expect(find.byKey(const Key('pol-pdf')), findsOneWidget);
    await pics(t);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s252_policy_one.png')); // (a picture – drawn, never compared here)
    await t.ensureVisible(find.byKey(const Key('pol-copy')));
    await t.tap(find.byKey(const Key('pol-copy')));
    await net(t);
    expect(out, ['Loan_Policy_V1_RCL007.pdf']);
    await t.scrollUntilVisible(find.byKey(const Key('pol-v-1')), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Accepted 20-12-2026'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await settle(t, 500);
    // the one that waits
    await t.tap(find.byKey(const Key('pol-2')));
    await net(t);
    await settle(t, 500);
    expect(find.byKey(const Key('pol-gate')), findsOneWidget);
    expect(find.byKey(const Key('pol-close')), findsOneWidget, reason: 'opened by him from the list: it can be closed');
    await t.tap(find.byKey(const Key('pol-otp')));
    await net(t);
    await t.enterText(find.byKey(const Key('pol-code')), '482913');
    await net(t);
    await settle(t, 700);
    await t.tap(find.byKey(const Key('pol-open')));
    await net(t);
    await settle(t, 700);
    expect(srv.hrPolSigns.single['versions'], [12]);
    expect(find.text('Read and accept'), findsNothing);
  });

  for (final (name, size, lang) in [('', const Size(1080, 2340), ''), ('_mr', const Size(1080, 2340), 'mr'), ('_hi', const Size(1080, 2340), 'hi'), ('_small', const Size(960, 1704), ''), ('_wide', const Size(2208, 2400), ''), ('_dark', const Size(1080, 2340), 'mr')]) {
    testWidgets('(picture) the three steps$name', (t) async {
      if (name == '_dark') {
        t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      }
      final (_, _, _) = await open(t, size: size, lang: lang);
      expect(t.takeException(), isNull);
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s252_policy_1$name.png'));
      await t.tap(find.byKey(const Key('pol-otp')));
      await net(t);
      await settle(t, 400);
      await t.enterText(find.byKey(const Key('pol-code')), '482');
      await settle(t, 300);
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s252_policy_2$name.png'));
      await t.enterText(find.byKey(const Key('pol-code')), '482913');
      await net(t);
      await settle(t, 900);
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s252_policy_3$name.png'));
      expect(t.takeException(), isNull);
    }, tags: ['golden']);
  }
}
