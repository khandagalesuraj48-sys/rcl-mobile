// (06-12-2026 – his decisions after the network analysis; the Portal's step 25) THE QUIET SCREENS AND THE AUTOMATIC RECOVERY:
// core/net_cfg.dart (the Portal's settings, kept within limits), core/net.dart (who sees what, the one "No internet" line, what happens in
// the background, the kinds of failure, the diagnostics), core/api.dart (a request that never left is sent again; one that may have
// reached the server only when it is safe – a question, HR's punch by its number; honest words), ui/net_chip.dart (the chip only for
// the Super Admins and the people named). With the new behaviour off: everything exactly as before (net_test.dart, the screen tests).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/net.dart';
import 'package:rcl_mobile/core/net_cfg.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/ui/net_chip.dart';

import 'fake_attend.dart';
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

Future<void> pics(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in t.widgetList<Image>(find.byType(Image))) {
      final c = Completer<void>();
      final st = e.image.resolve(ImageConfiguration.empty);
      late ImageStreamListener l;
      l = ImageStreamListener((_, __) {
        if (!c.isCompleted) c.complete();
        st.removeListener(l);
      }, onError: (_, __) {
        if (!c.isCompleted) c.complete();
      });
      st.addListener(l);
      await c.future.timeout(const Duration(seconds: 5), onTimeout: () {});
    }
  });
  await settle(t, 300);
}

void phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

final t0 = DateTime(2026, 12, 6, 15, 40);

/// his second screenshot: Portal 359 ms, Mechanical 1.6 s, HR 729 ms, the internet 164 ms – 24 answers, nothing failed
void hisNumbers(NetMonitor m) {
  const p = [340, 352, 355, 359, 359, 362, 370, 381], me = [1210, 1420, 1540, 1590, 1610, 1680, 1900, 2350], h = [640, 690, 715, 728, 730, 744, 790, 860];
  for (var i = 0; i < 8; i++) {
    m.record('portal', p[i], NetEnd.ok);
    m.record('mech', me[i], NetEnd.ok);
    m.record('hr', h[i], NetEnd.ok);
  }
}

void main() {
  late DateTime clk;
  setUp(() {
    clk = t0;
    NetCfg.i.reset();
  });
  tearDown(() {
    NetCfg.i.reset();
    NetMonitor.i = NetMonitor();
  });

  NetMonitor monitor({int? internetMs = 164}) {
    final m = NetMonitor()
      ..on = true
      ..now = (() => clk)
      ..internetCheck = () async => internetMs;
    NetMonitor.i = m;
    return m;
  }

  group('the settings', () {
    test('nothing said = off: the app exactly as before; every number within the Portal\'s limits', () {
      final c = NetCfg();
      expect(c.on, false);
      expect(c.tech, true, reason: 'off: the chip as before');
      c.take({'rollout': 'all', 'retries': 99, 'backoff_ms': 1, 'connect_s': '7', 'timeout_s': 'x', 'probe_s': 0, 'hack': 3});
      expect([c.on, c.retries, c.backoffMs, c.connectS, c.timeoutS, c.probeS], [true, 4, 200, 7, 40, 0]);
      c.take({'rollout': 'everybody'});
      expect(c.rollout, 'all', reason: 'an unknown rollout changes nothing');
    });

    test('testers first: the new behaviour only for a tester; the chip only for who may see the diagnostics; nothing of him after sign-out', () {
      final c = NetCfg()..take({'rollout': 'testers'});
      expect(c.on, false);
      c.fromMe({'user': {'tester': true}, 'net': {'rollout': 'testers', 'diag': false}});
      expect([c.on, c.tech], [true, false], reason: 'a tester: the new behaviour, no chip');
      c.fromMe({'user': {'tester': true, 'super': true}, 'net': {'rollout': 'testers', 'diag': true}});
      expect([c.on, c.tech], [true, true], reason: 'the Super Admin: the chip and its sheet');
      c.fromMe({'user': {'super': true}, 'net': {'rollout': 'testers', 'diag': true}});
      expect([c.on, c.tech], [true, true], reason: 'the Super Admin is not a tester (the beta copies) – he has it with them all the same');
      c.forgetPerson();
      expect([c.on, c.tester, c.diagMe], [false, false, false]);
      expect(c.rollout, 'testers', reason: 'the numbers are nobody\'s – they stay');
    });

    test('kept on the phone for the next opening', () async {
      final k = MemoryKeep();
      final a = NetCfg()..keep = k;
      a.fromMe({'user': {'tester': true}, 'net': {'rollout': 'all', 'retries': 3, 'diag': false}});
      await Future<void>.delayed(Duration.zero);
      final b = NetCfg()..keep = k;
      await b.load();
      expect([b.rollout, b.retries, b.tester, b.diagMe], ['all', 3, true, false]);
    });
  });

  test('the kind of a failure – and whether it can have reached the server', () {
    expect(netErrOf(const SocketException('Failed host lookup: \'erp.test\'')), NetErr.dns);
    expect(netErrOf(const SocketException('Connection refused')), NetErr.refused);
    expect(netErrOf(const SocketException('Connection failed', osError: OSError('Network is unreachable', 101))), NetErr.unreachable);
    expect(netErrOf(const SocketException('HTTP connection timed out after 0:00:10.000000')), NetErr.connectTimeout);
    expect(netErrOf(http.ClientException('Connection closed before full header was received')), NetErr.closed);
    expect(netErrOf(const SocketException('Connection reset by peer')), NetErr.reset);
    expect(netErrOf(TimeoutException('x')), NetErr.timeout);
    for (final e in [NetErr.dns, NetErr.refused, NetErr.unreachable, NetErr.connectTimeout, NetErr.tls]) {
      expect(neverSent(e), true, reason: '$e never left the phone');
    }
    for (final e in [NetErr.closed, NetErr.reset, NetErr.timeout, NetErr.other, NetErr.server]) {
      expect(neverSent(e), false, reason: '$e may have reached the server');
    }
  });

  group('what a person sees (the new behaviour)', () {
    test('his numbers: "Server slow" before (800 ms) – nothing with the Portal\'s thresholds; the one line only for a real "no internet"', () async {
      final m = monitor();
      hisNumbers(m);
      expect(m.stateOf('mech'), NetState.slow, reason: 'before: Mechanical\'s 1.6 s is "slow"');
      NetCfg.i.take({'rollout': 'all'});
      expect(m.stateOf('mech'), NetState.good, reason: 'Mechanical\'s own threshold (2.5 s)');
      expect(NetMonitor.slowFor('mech'), 2500);
      expect(NetMonitor.slowFor('hr'), 1500);
      // one connection lost while the internet works: no line for anybody
      m.record('portal', 3000, NetEnd.noConnection, err: NetErr.closed, door: 'auth');
      await m.checkInternet(now0: true);
      m.update();
      expect(m.stateOf('portal'), NetState.serverDown);
      expect(netLineKind(m), '', reason: 'never "Portal is not answering" for him');
      expect(m.log.last.what, 'fail');
      expect(m.log.last.err, NetErr.closed);
      expect(m.log.last.door, 'auth');
      // answered again: written down as a recovery
      m.record('portal', 300, NetEnd.ok, door: 'auth');
      expect(m.log.last.what, 'back');
      expect(m.log.last.after, 1);
    });

    test('the internet really gone: the line after it held 5 s, Android\'s check again every 5 s; back – the line goes', () async {
      final m = monitor(internetMs: null);
      NetCfg.i.take({'rollout': 'all'});
      m.record('hr', 4000, NetEnd.noConnection, err: NetErr.dns);
      await m.checkInternet(now0: true);
      m.update();
      expect(m.state, NetState.offline);
      expect(netLineKind(m), '', reason: 'not before it held 5 s');
      clk = clk.add(const Duration(seconds: 6));
      expect(netLineKind(m), 'quiet');
      // the internet is back: the next check answers – no line any more, without any request of his
      m.internetCheck = () async => 150;
      clk = clk.add(const Duration(seconds: 6));
      m.tick();
      await Future<void>.delayed(Duration.zero);
      expect(netLineKind(m), '');
      expect(m.log.map((e) => e.what), contains('online'));
    });

    test('the background is only written down: the attendance\'s places failing while the phone sleeps never show in front', () {
      final m = monitor();
      NetCfg.i.take({'rollout': 'all'});
      m.foreground = false;
      m.record('hr', 9000, NetEnd.noConnection, err: NetErr.unreachable, door: 'hr');
      expect(m.servers, isEmpty);
      expect(m.state, NetState.checking);
      expect(m.log.single.front, false);
      expect(m.log.single.line, contains('B hr/hr fail · network unreachable'));
    });

    test('no small request to the Portal for him; for who sees the diagnostics every probe_s', () {
      var asked = 0;
      final m = monitor()..probe = () async => asked++;
      NetCfg.i.take({'rollout': 'all', 'probe_s': 60});
      clk = clk.add(const Duration(minutes: 10));
      m.tick();
      expect(asked, 0, reason: 'an employee: never');
      NetCfg.i.take(null, diag: true);
      m.tick();
      expect(asked, 1, reason: 'the Super Admin: the small check');
    });

    test('off: everything as before – the red line for a server not answering', () async {
      final m = monitor();
      m.record('portal', 3000, NetEnd.noConnection);
      await m.checkInternet(now0: true);
      m.update();
      expect(netLineKind(m), 'server');
      expect(m.log, isEmpty, reason: 'nothing written down with it off');
    });
  });

  group('automatic recovery (core/api.dart)', () {
    // a pretend Portal + HR: [hr] answers HR's actions as the test says
    Api api(Future<http.Response> Function(http.Request r, Map<String, dynamic> body, int n) hr, {List<String>? log}) {
      var n = 0;
      return Api(
          portalUrl: 'https://erp.test/portal',
          keep: MemoryKeep(),
          client: MockClient((r) async {
            log?.add(r.url.path);
            if (r.url.path == '/portal/api/go') return http.Response(jsonEncode({'ticket': 'tk'}), 200);
            if (r.url.path == '/hr/api/sso') return http.Response(jsonEncode({'ok': true}), 200, headers: {'set-cookie': 'rcl_hr=c1; Path=/'});
            if (r.url.path == '/hr/api/hr') return hr(r, jsonDecode(r.body) as Map<String, dynamic>, ++n);
            if (r.url.path == '/portal/api/auth') return hr(r, jsonDecode(r.body) as Map<String, dynamic>, ++n);
            return http.Response('{}', 404);
          }));
    }

    test('a request that never left the phone (no address) is sent again – whatever it is', () async {
      NetCfg.i.take({'rollout': 'all', 'backoff_ms': 200});
      final a = api((r, b, n) async => n == 1 ? throw const SocketException('Failed host lookup: \'erp.test\'') : http.Response(jsonEncode({'ok': true}), 200));
      final res = await a.hr('S1', 'https://erp.test/hr', 'hrme', {'action': 'leaveAsk', 'from': '2026-12-08'});
      expect(res['ok'], true);
    });

    test('a lost connection: a question and HR\'s punch (its number) are sent again; a leave is NOT – he is told it may not be saved', () async {
      NetCfg.i.take({'rollout': 'all', 'backoff_ms': 200});
      final sent = <Map<String, dynamic>>[];
      Future<http.Response> once(http.Request r, Map<String, dynamic> b, int n) async {
        sent.add(b);
        if (n == 1) throw http.ClientException('Connection closed before full header was received');
        return http.Response(jsonEncode({'ok': true, 'again': n > 1}), 200);
      }

      final a = api(once);
      expect((await a.hr('S1', 'https://erp.test/hr', 'hrme', {'action': 'punch', 'client_id': 'abcdefghijklmnop', 'kind': 'in'}))['ok'], true);
      expect(sent.length, 2);
      expect(sent[0]['client_id'], sent[1]['client_id'], reason: 'the SAME punch number – HR keeps it once');
      sent.clear();
      final b = api(once);
      expect((await b.hr('S1', 'https://erp.test/hr', 'hrme', {'action': 'myQuick'}))['ok'], true);
      expect(sent.length, 2);
      sent.clear();
      final c = api(once);
      await expectLater(c.hr('S1', 'https://erp.test/hr', 'hrme', {'action': 'leaveAsk', 'from': '2026-12-08'}),
          throwsA(isA<ApiError>().having((e) => e.code, 'code', 'net').having((e) => e.message, 'message', contains('may not have been saved'))));
      expect(sent.length, 1, reason: 'a leave is never sent twice by itself');
    });

    test('a question the server is too busy for (503) is asked again; at most "retries" more', () async {
      NetCfg.i.take({'rollout': 'all', 'backoff_ms': 200, 'retries': 2});
      var n = 0;
      final a = api((r, b, i) async {
        n++;
        return http.Response(jsonEncode({'error': 'busy'}), 503);
      });
      await expectLater(a.auth({'action': 'me'}), throwsA(isA<ApiError>()));
      expect(n, 3, reason: 'once + 2 more');
      n = 0;
      final b = api((r, b, i) async => throw const SocketException('Connection refused'));
      await expectLater(b.auth({'action': 'smsSend', 'mobile': '9876543210'}), throwsA(isA<ApiError>().having((e) => e.message, 'message', contains('Not saved'))));
    });

    test('off: exactly as before – one try, the words of before', () async {
      var n = 0;
      final a = api((r, b, i) async {
        n++;
        throw const SocketException('Failed host lookup: \'erp.test\'');
      });
      await expectLater(a.auth({'action': 'me'}), throwsA(isA<ApiError>().having((e) => e.message, 'message', 'No connection – check the internet and try again.')));
      expect(n, 1);
    });
  });

  group('the screens – before / after', () {
    setUpAll(loadFonts);

    testWidgets('sign-in: the red "Portal is not answering" before; nothing after; the one line only when the internet is really gone', (t) async {
      phone(t);
      final m = monitor();
      final srv = FakeServer()
        ..smsOn = true
        ..otpOn = true;
      final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client))
        ..api.keep.write(Session.kCompany, 'RCL') // the company code typed on this phone already (as the screen tests)
        ..companyCode = 'RCL'
        ..clock = () => DateTime(2026, 10, 14, 10, 30);
      await t.runAsync(s.start);
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget);
      // one Portal request lost while the internet works
      m.record('portal', 3200, NetEnd.noConnection, err: NetErr.dns);
      await t.runAsync(() => m.checkInternet(now0: true));
      m.update();
      await settle(t, 1200);
      expect(find.byKey(const Key('net-line-server')), findsOneWidget, reason: 'before');
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/net_signin_before.png'));
      // the new behaviour (the Portal says so in the sign-in's options)
      NetCfg.i.take({'rollout': 'all'});
      m.update();
      await settle(t, 1500);
      expect(find.byKey(const Key('net-line-server')), findsNothing);
      expect(find.byKey(const Key('net-line-quiet')), findsNothing);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/net_signin_after.png'));
      // the internet really gone, for 6 s: one calm line in his words
      m.internetCheck = () async => null;
      m.record('portal', 4000, NetEnd.noConnection, err: NetErr.unreachable);
      await t.runAsync(() => m.checkInternet(now0: true));
      m.update();
      await settle(t, 1200);
      expect(find.byKey(const Key('net-line-quiet')), findsNothing, reason: 'not before it held');
      clk = clk.add(const Duration(seconds: 6));
      await settle(t, 1500);
      expect(find.byKey(const Key('net-line-quiet')), findsOneWidget);
      expect(find.text('No internet connection'), findsOneWidget);
      expect(find.text('Please reconnect and try again.'), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/net_signin_offline.png'));
      // (that the line goes by itself when the internet is back: the test "the internet really gone" above – here the page ends with it)
      await settle(t, 4000);
    }, tags: ['golden']);

    testWidgets('HR Home: "Server · 729 ms" before; no chip after; the Super Admin still has the chip and the diagnostics', (t) async {
      phone(t);
      AttendKit.kit = FakeAttendKit();
      addTearDown(() => AttendKit.kit = AttendKit());
      final m = monitor();
      final srv = FakeServer()
        ..hrSite = true
        ..hrKey = 'hrme'
        ..hrOnlyUser = true
        ..hrV198 = true
        ..tester = true
        ..hrQuick = {'approvals': {'ok': true, 'may': true, 'count': 5}, 'onboarding': {'ok': true, 'may': true, 'count': 2}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 2}};
      final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
      await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await net(t);
      if (find.byKey(const Key('gps-on')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const Key('gps-on')));
        await net(t);
      }
      m.reset();
      m
        ..on = true
        ..now = (() => clk)
        ..internetCheck = () async => 164;
      hisNumbers(m);
      m.internet = true;
      m.internetMs = 164;
      m.internetAt = clk;
      m.update();
      await settle(t, 4000); // the 3 s hold of today's chip
      expect(find.text('Server · 729 ms'), findsOneWidget, reason: 'before: 24 answers, 0 failed – still "Server"');
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/net_hr_home_before.png'));
      // the new behaviour for the testers – he is one
      NetCfg.i.take({'rollout': 'testers'}, tester: true, diag: false);
      await settle(t, 600);
      expect(find.byKey(const Key('net-chip')), findsNothing, reason: 'after: no chip for him');
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/net_hr_home_after.png'));
      // the Super Admin / a person named: the chip and its sheet with the diagnostics
      m.record('hr', 2900, NetEnd.noConnection, err: NetErr.closed, door: 'hr');
      m.record('hr', 610, NetEnd.ok, door: 'hr');
      NetCfg.i.take(null, diag: true);
      await settle(t, 4000);
      expect(find.byKey(const Key('net-chip')), findsOneWidget);
      await t.tap(find.byKey(const Key('net-chip')));
      await settle(t, 1200);
      await t.dragUntilVisible(find.byKey(const Key('net-copy')), find.byType(NetSheet), const Offset(0, -200));
      await settle(t, 600);
      expect(find.textContaining('hr/hr fail · connection closed'), findsOneWidget);
      expect(find.textContaining('hr/hr back'), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/net_sheet_diag.png'));
      await t.pumpWidget(const SizedBox());
      await settle(t, 4000);
    }, tags: ['golden']);
  });
}
