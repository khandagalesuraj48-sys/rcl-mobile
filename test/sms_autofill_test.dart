// (3.202.0 – his words of 07-12-2026: "otp auto fetch banwaych aahe user la otp takaychi garaj lagu naye otp ala ki lagech app auto fetch krel otp
// fill krel login krel") the SMS code read by itself: Android's channel "sl/sms" (SmsKit.kt) is played here – "Send OTP" sends the app's hash,
// the app waits for that SMS (Android's one-tap "Allow"; no tap when the Portal says the hash is in it), the code it brings fills the six boxes
// and signs him in with nothing typed; "Forgot password?" by the mobile number fills its code box. Nothing heard: typed as before.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart' show RclApp;

import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, make, net, settle, tapK, seen;

const _ch = MethodChannel('sl/sms');

/// The phone's side: what the app asked (hash / listen / stop) – and an SMS arriving ([sms]).
class FakePhone {
  final asked = <String>[];
  final listened = <bool>[];
  String hash = 'FA+9qCX9VSu';
  bool canListen = true;
  void install(WidgetTester t) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_ch, (c) async {
      asked.add(c.method);
      switch (c.method) {
        case 'hash':
          return hash;
        case 'listen':
          listened.add((c.arguments as Map)['hash'] == true);
          return canListen;
        case 'stop':
          return true;
      }
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_ch, null));
  }

  /// the SMS came (after "Allow", or by itself with the hash): its six digits to the app
  Future<void> sms(WidgetTester t, String code) async {
    await t.binding.defaultBinaryMessenger.handlePlatformMessage('sl/sms', const StandardMethodCodec().encodeMethodCall(MethodCall('code', {'code': code})), (_) {});
  }
}

void phoneSize(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(loadFonts);
  testWidgets('(3.202.0) Login with mobile number: "Send OTP" sends the app\'s hash; the SMS\'s code fills the six boxes and signs him in – nothing typed', (t) async {
    phoneSize(t);
    final ph = FakePhone()..install(t);
    final srv = FakeServer()..smsOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget);
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '9876543210');
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.smsApp, ['FA+9qCX9VSu'], reason: 'the app\'s 11-letter hash goes with "Send OTP"');
    expect(ph.listened, [false], reason: 'the Portal did not say the hash is in the SMS: Android\'s one-tap "Allow"');
    expect(find.byKey(const Key('login-sms-auto')), findsOneWidget);
    expect(find.text('When the SMS comes, tap "Allow" – the code goes in and you are signed in.'), findsOneWidget);
    expect(s.stage, Stage.signedOut);
    // the SMS came – "Allow": the six digits go in, the sixth checks by itself, he is in
    await ph.sms(t, '482913');
    await settle(t, 300);
    expect(t.widget<TextField>(find.byKey(const Key('login-wa-code'))).controller!.text, '482913', reason: 'filled – nothing typed');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(t, 1300);
    await net(t, 1800);
    expect(srv.calls.where((c) => c == 'portal:smsLogin').length, 1, reason: 'checked once, by itself');
    expect(s.stage, Stage.pickSite);
    expect(ph.asked, containsAllInOrder(['hash', 'listen', 'stop']), reason: 'not listening any more once he is in');
  });

  testWidgets('(3.202.0) the Portal says the hash is in the SMS: no tap at all; a code after he left the card goes nowhere; nothing to listen with: as before', (t) async {
    phoneSize(t);
    final ph = FakePhone()..install(t);
    final srv = FakeServer()
      ..smsOn = true
      ..smsHashVar = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '9876543210');
    await tapK(t, 'login-go');
    await net(t);
    expect(ph.listened, [true], reason: 'auto: hash – the SMS Retriever (no tap)');
    expect(find.text('The code goes in by itself when the SMS comes – nothing to type.'), findsOneWidget);
    // "Change" – back to the number: no longer listening; a code that comes now fills nothing
    await tapK(t, 'login-wa-change');
    await settle(t, 600);
    expect(ph.asked.last, 'stop');
    await ph.sms(t, '482913');
    await settle(t, 300);
    expect(find.byKey(const Key('login-wa-code')), findsNothing);
    expect(srv.calls, isNot(contains('portal:smsLogin')));
    // a phone that cannot listen (no Google Play services): no line, the code is typed as before
    ph.canListen = false;
    srv.smsHashVar = false;
    await tapK(t, 'login-go');
    await net(t);
    expect(find.byKey(const Key('login-wa-code')), findsOneWidget);
    expect(find.byKey(const Key('login-sms-auto')), findsNothing, reason: 'not listening: nothing promised');
    await t.enterText(find.byKey(const Key('login-wa-code')), '482913');
    await settle(t, 300);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(t, 1300);
    await net(t, 1800);
    expect(s.stage, Stage.pickSite, reason: 'typed – as before');
  });

  testWidgets('(3.202.0) "Forgot password?" by the mobile number: the SMS\'s code fills its box; the new password is still his to type', (t) async {
    phoneSize(t);
    final ph = FakePhone()..install(t);
    final srv = FakeServer()
      ..smsOn = true
      ..otpOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapK(t, 'login-wa-pw');
    await settle(t, 600);
    await t.enterText(find.byType(TextField).at(0), '98765 43210');
    await tapK(t, 'login-forgot');
    await settle(t, 600);
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.resetTo, ['9876543210']);
    expect(srv.smsApp, ['FA+9qCX9VSu']);
    expect(ph.listened, [false]);
    expect(find.text('When the SMS comes, tap "Allow" – the code goes in by itself.'), findsOneWidget);
    await ph.sms(t, '482913');
    await settle(t, 300);
    expect(t.widget<TextField>(find.byKey(const Key('login-reset-code'))).controller!.text, '482913');
    expect(srv.calls, isNot(contains('portal:smsReset')), reason: 'not sent by itself – the new password is his to type');
    await t.enterText(find.byType(TextField).at(2), 'Mule#2026x');
    await t.enterText(find.byType(TextField).at(3), 'Mule#2026x');
    await seen(t, find.byKey(const Key('login-go')));
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.newPassword, 'Mule#2026x');
    expect(s.stage, Stage.pickSite);
  });
}
