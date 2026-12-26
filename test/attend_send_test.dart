// (3.255.0 – his order of 26-12-2026 "PRIORITY 0 — ATTENDANCE IN/OUT PROTECTION": "Duplicate punch आणि punch missing होऊ नये"; "एकाच कर्मचाऱ्याने दोनदा Submit";
// "Server confirmation मिळाल्यावरच Attendance successful दाखव") core/attend_send.dart – which answers let a punch go, every step sent again with the SAME number,
// what waits on the phone, one press at a time; and the page: the network cut in the middle, HR busy, a second press.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/api.dart' show ApiError, MemoryKeep;
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/attend_send.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show attendSelfieForTest;
import 'package:rcl_mobile/screens/hr_office.dart' show OutsideProof, sendOutsideProof;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show attPage, clearOfBar, loadFonts, net, ready, settle;

KeptPunch _p(String c, {String kind = 'in', String at = '2026-10-14T04:10:00.000Z'}) => KeptPunch(cid: c * 24, kind: kind, lat: 18.52, lng: 73.85, acc: 9, atDevice: at, place: 'Site office', deviceId: 'and-x', model: 'M', os: 'A');

void main() {
  setUpAll(loadFonts);

  test('a punch leaves the phone only when HR refused THIS punch by a rule', () {
    // stays: no answer, HR busy, the gateway, a fault of the server, the photo's place, the sign-in ended / the door
    for (final e in [
      ApiError('x', code: 'net'), ApiError('x', status: 503, code: 'busy'), ApiError('x', status: 503, code: 'later'), ApiError('x', status: 502), ApiError('x', status: 504), ApiError('x', status: 500), //
      ApiError('x', status: 400, code: 'photo'), ApiError('x', status: 401, code: 'session'), ApiError('x', status: 401), ApiError('x', status: 402, code: 'paused'), ApiError('x', status: 403, code: 'noaccess'), ApiError('x', status: 403, code: 'off'), ApiError('x', status: 409, code: 'tabsite'),
    ]) {
      expect([punchRefused(e), punchRefused(e, live: true)], [false, false], reason: '${e.status} ${e.code}');
    }
    // goes: a rule of attendance, or its photo is gone from the phone
    for (final e in [ApiError('x', status: 409, code: 'already'), ApiError('x', status: 403, code: 'outside'), ApiError('x', status: 403, code: 'mock'), ApiError('x', status: 403, code: 'face'), ApiError('x', status: 403, code: 'nooffline'), ApiError('x', code: 'selfie')]) {
      expect(punchRefused(e), true, reason: e.code);
    }
    // his papers / a policy: a press of this moment is told and pressed again; one that waited stays until he has put it right
    for (final c in ['docs', 'policy', 'selfie']) {
      expect([punchRefused(ApiError('x', status: 403, code: c), live: true), punchRefused(ApiError('x', status: 403, code: c))], [true, false], reason: c);
    }
  });

  group('one sending', () {
    late AttendStore store;
    late List<Map<String, dynamic>> sent;
    late List<String> put;
    // what HR / the photo's place answer, one after the other (an ApiError is thrown; nothing left = all well)
    late Map<String, List<ApiError?>> say;
    late bool there;
    Future<Map<String, dynamic>> ask(Map<String, dynamic> b) async {
      sent.add(b);
      final q = say['${b['action']}'] ?? [];
      final e = q.isEmpty ? null : q.removeAt(0);
      if (e != null) throw e;
      if (b['action'] == 'proofUrl') return {'path': 'me/${b['kind']}${sent.length}', 'url': 'https://p/${b['kind']}'};
      return b['action'] == 'selfieUrl' ? {'there': there, 'url': 'https://p/${b['client_id']}'} : {'ok': true, 'punches': [], 'next': 'out', 'punch': {'time': '09:40'}};
    }

    AttendSender sender() => AttendSender(
          ask: ask,
          outsideProof: (k, had) => sendOutsideProof(ask, (u, b, type) async => put.add(u), OutsideProof.fromJson(k), had),
          face: (b) async => {'ok': true},
          put: (u, jpg) async {
            put.add(u);
            final q = say['photo'] ?? [];
            final e = q.isEmpty ? null : q.removeAt(0);
            if (e != null) throw e;
          },
          keep: MemoryKeep(),
          store: store,
        );
    setUp(() {
      AttendKit.kit = FakeAttendKit();
      store = AttendStore('a@example.test|S1');
      sent = [];
      put = [];
      say = {};
      there = false;
    });
    tearDown(() => AttendKit.kit = AttendKit());
    final jpg = Uint8List.fromList([1, 2, 3]);

    testWidgets('HR busy at the photo\'s address and at the punch: each sent again by itself, the SAME number everywhere', (t) async {
      await store.add(_p('a'), jpg);
      say = {'selfieUrl': [ApiError('busy', status: 503, code: 'busy')], 'punch': [ApiError('x', status: 504), ApiError('x', code: 'net')]};
      final told = <(int, bool)>[];
      Map<String, dynamic>? r;
      unawaited(sender().send(_p('a'), live: true, again: (n, no) => told.add((n, no))).then((x) => r = x));
      await t.pump(const Duration(seconds: 20));
      expect(r?['ok'], true);
      expect([for (final x in sent) x['action']], ['selfieUrl', 'selfieUrl', 'punch', 'punch', 'punch']);
      expect({for (final x in sent) x['client_id']}.length, 1);
      expect(told, [(1, false), (1, false), (2, true)]);
      expect(AttendSender.going, isEmpty);
    });

    testWidgets('the photo\'s answer lost (it IS there): its place refuses a second one – the address is asked again, "there" – the punch goes on', (t) async {
      await store.add(_p('b'), jpg);
      say = {'photo': [ApiError('The photo could not be sent (409)', status: 409, code: 'photo')]};
      var ok = false;
      final s = sender();
      unawaited(s.send(_p('b'), live: true).then((_) => ok = true));
      await t.pump(const Duration(milliseconds: 10));
      there = true;
      await t.pump(const Duration(seconds: 5));
      expect(ok, true);
      expect(put.length, 1);
    });

    testWidgets('the address asked while the selfie was taken: not asked twice; no network then and now: told at once, no four tries', (t) async {
      await store.add(_p('c'), jpg);
      await sender().send(_p('c'), live: true, early: Future.value({'there': false, 'url': 'https://p/early'}));
      expect([put, [for (final x in sent) x['action']]], [['https://p/early'], ['punch']]);
      sent.clear();
      say = {'selfieUrl': [ApiError('x', code: 'net')]};
      Object? e;
      final lost = Future<Map<String, dynamic>>.error(ApiError('x', code: 'net'))..ignore();
      try {
        await sender().send(_p('c'), live: true, early: lost);
      } catch (x) {
        e = x;
      }
      expect([(e as ApiError).code, sent.length], ['net', 1]);
    });

    testWidgets('the same punch is never sent twice beside itself', (t) async {
      await store.add(_p('d'), jpg);
      final gate = Completer<Map<String, dynamic>>();
      final s = sender();
      unawaited(s.send(_p('d'), live: true, early: gate.future));
      await t.pump();
      Object? e;
      try {
        await s.send(_p('d'), live: false);
      } catch (x) {
        e = x;
      }
      expect((e as ApiError).code, 'busy');
      expect((await AttendSync.i.look(s)).length, 0, reason: 'on its way – not "waiting"');
      gate.complete({'there': true});
      await t.pump();
      expect(sent.where((x) => x['action'] == 'punch').length, 1);
    });

    testWidgets('what waits: HR busy / a fault – kept, in its order; HR well – sent, taken off the phone, told to who looks', (t) async {
      await store.add(_p('e'), jpg);
      await store.add(_p('f', kind: 'out', at: '2026-10-14T12:10:00.000Z'), jpg);
      var told = 0;
      void hear() => told++;
      final y = AttendSync.i..addListener(hear);
      say = {'punch': List.filled(4, ApiError('busy', status: 503, code: 'busy'), growable: true)};
      final s = sender();
      unawaited(y.run(s));
      await t.pump(const Duration(seconds: 20));
      expect([for (final p in y.waiting) p.kind], ['in', 'out'], reason: 'nothing lost – before 3.255.0 the first was removed');
      expect(told, 0);
      // by itself: nobody presses anything
      await t.pump(const Duration(seconds: 90));
      await t.pump();
      expect(y.waiting, isEmpty);
      expect((await store.kept()).length, 0);
      expect(told, greaterThan(0));
      expect([for (final x in sent.where((x) => x['action'] == 'punch')) x['kind']].last, 'out');
      expect(sent.lastWhere((x) => x['action'] == 'punch')['offline'], true, reason: 'its own time and place go with it – HR judges it');
      y.removeListener(hear);
    });

    testWidgets('from OUTSIDE: his reason, photo and voice stay with the punch – HR busy, the app closed – and go with it, once', (t) async {
      final proof = {
        'reason': 'Diesel tanker at the quarry',
        'voice': base64Encode([9, 9]),
        'photos': [
          {'jpg': base64Encode([7, 7, 7]), 'at': '2026-10-14T04:09:00.000Z', 'lat': 18.6, 'lng': 73.9, 'acc': 12.0},
        ],
      };
      await store.add(_p('a'), jpg, outside: proof);
      say = {'proofUrl': [null, ApiError('busy', status: 503, code: 'busy')], 'punch': List.filled(4, ApiError('x', status: 504), growable: true)};
      Object? e;
      unawaited(sender().send(_p('a'), live: true).then<void>((_) {}, onError: (Object x) {
        e = x;
      }));
      await t.pump(const Duration(seconds: 40));
      expect([(e as ApiError).status, punchRefused(e as ApiError, live: true)], [504, false]);
      expect(put.where((u) => u == 'https://p/photo').length, 1, reason: 'the voice was asked again – the photo not sent twice');
      expect((await store.kept()).length, 1);
      // the app closed, the phone started again: a new store and a new sender read the same files
      store = AttendStore('a@example.test|S1');
      sent.clear();
      expect(await AttendSync.i.run(sender()), true);
      final b = sent.lastWhere((x) => x['action'] == 'punch'), out = b['outside'] as Map;
      expect([out['reason'], (out['photos'] as List).length, (out['photos'] as List).first['at'], out['voice'] != null], ['Diesel tanker at the quarry', 1, '2026-10-14T04:09:00.000Z', true]);
      expect([b['client_id'], b['at_device'], b['lat']], ['a' * 24, '2026-10-14T04:10:00.000Z', 18.52], reason: 'its own number, time and place');
      expect((AttendKit.kit as FakeAttendKit).files.keys.where((k) => k.contains('_q_')), isEmpty);
    });

    testWidgets('refused by a rule: let go and said; a fault of the server five times: said, never silent; his papers: it waits with HR\'s words', (t) async {
      final s = sender(), y = AttendSync.i;
      await store.add(_p('a'), jpg);
      say = {'punch': [ApiError('You are already IN since 09:30.', status: 409, code: 'already')]};
      await y.run(s);
      expect([(await store.kept()).length, y.refused.single.contains('already IN')], [0, true]);
      await store.add(_p('b'), jpg);
      say = {'punch': List.filled(5, ApiError('A fault', status: 500), growable: true)};
      for (var i = 0; i < 4; i++) {
        await y.run(s);
        expect((await store.kept()).length, 1, reason: 'try ${i + 1}');
      }
      await y.run(s);
      expect([(await store.kept()).length, y.refused.length], [0, 2]);
      await store.add(_p('c'), jpg);
      say = {'punch': [ApiError('Upload your Aadhaar.', status: 403, code: 'docs')]};
      await y.run(s);
      expect([(await store.kept()).length, y.why], [1, 'Upload your Aadhaar.']);
      await y.run(s);
      expect([(await store.kept()).length, y.why], [0, ''], reason: 'put right: it went');
    });
  });

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<(FakeServer, FakeAttendKit)> page(WidgetTester t, {Future<Uint8List?> Function(BuildContext)? selfie}) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = selfie ?? (_) async => jpg;
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()..hrSite = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await attPage(t);
    return (srv, kit);
  }

  Future<void> press(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('att-punch')));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(const Key('att-punch')));
    await t.tap(find.byKey(const Key('att-punch')));
    await t.pump();
  }

  Iterable<Map> punches(FakeServer srv) => srv.hrSent.where((x) => x['action'] == 'punch');

  testWidgets('the network goes AFTER the selfie: not said to be marked, safe on the phone; back – it goes by itself, once', (t) async {
    late FakeServer srv;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    final (a, kit) = await page(t, selfie: (_) async {
      await Future<void>.delayed(const Duration(seconds: 2)); // (his selfie – the photo's address is answered meanwhile)
      srv.hrNet = false; // … and now the internet is gone
      return jpg;
    });
    srv = a;
    await press(t);
    for (var i = 0; i < 30 && find.textContaining('NOT marked yet').evaluate().isEmpty; i++) {
      await net(t, 1500);
    }
    expect(find.textContaining('NOT marked yet'), findsOneWidget);
    expect(find.textContaining('IN marked at'), findsNothing, reason: 'only HR says marked');
    expect(find.byKey(const Key('att-kept-in')), findsOneWidget);
    expect(kit.files.keys.where((k) => k.contains('_q_')).length, 2, reason: 'the punch and its photo');
    expect(srv.hrPunches, isEmpty);
    // the bar does not take a second press meanwhile
    expect(t.widget<FilledButton>(find.byKey(const Key('att-punch'))).onPressed, isNull);
    srv.hrNet = true;
    for (var i = 0; i < 40 && srv.hrPunches.isEmpty; i++) {
      await net(t, 3000);
    }
    await net(t);
    await net(t);
    expect(srv.hrPunches.length, 1, reason: 'sent by itself – nobody pressed');
    expect(kit.files.keys.where((k) => k.contains('_q_')), isEmpty);
    expect(find.byKey(const Key('att-kept-in')), findsNothing);
    expect(find.text('IN 09:40'), findsOneWidget, reason: 'shown now – HR has it');
  });

  testWidgets('the bar pressed three times quickly: ONE selfie, one punch', (t) async {
    var selfies = 0;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    final (srv, _) = await page(t, selfie: (_) async {
      selfies++;
      await Future<void>.delayed(const Duration(seconds: 1));
      return jpg;
    });
    await press(t);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('att-punch')), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 12 && find.textContaining('IN marked at').evaluate().isEmpty; i++) {
      await net(t, 1500);
    }
    expect([selfies, punches(srv).length, srv.hrPunches.length], [1, 1, 1]);
    expect(srv.hrSent.where((x) => x['action'] == 'selfieUrl').length, 1, reason: 'the photo\'s address asked once, while the selfie was taken');
  });
}
