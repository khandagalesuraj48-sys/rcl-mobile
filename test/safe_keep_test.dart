// (25-12-2026 – his words of a OnePlus Nord CE4: "app open hot nahi … preparing your workspace 5 percentage che pudhe nahi jat") A phone whose safe
// (Android Keystore) does not answer: the app does not wait for ever – the sign-in is shown with why, he signs in and works; the safe answers late:
// his kept sign-in is used after all; what must never be taken for "nothing kept" (entries not sent yet, the app lock) is not.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/applock.dart';
import 'package:rcl_mobile/core/safe_keep.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_server.dart';

/// A safe that gives no answer until [open] – then every asking that waited is answered.
class StuckSafe implements Keep {
  StuckSafe([Map<String, String>? had]) {
    if (had != null) data.addAll(had);
  }
  final data = <String, String>{};
  final _gate = Completer<void>();
  bool stuck = true, fault = false;
  int asked = 0;
  void open() {
    stuck = false;
    if (!_gate.isCompleted) _gate.complete();
  }

  @override
  Future<String?> read(String key) async {
    asked++;
    if (fault) throw Exception('KeyStoreException');
    if (stuck) await _gate.future;
    return data[key];
  }

  @override
  Future<void> write(String key, String? value) async {
    asked++;
    if (fault) throw Exception('KeyStoreException');
    if (stuck) await _gate.future;
    value == null ? data.remove(key) : data[key] = value;
  }
}

class _Gate implements LockGate {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  const quick = Duration(milliseconds: 60);

  test('no answer: said once after its time, everything after it at once; an answer that comes late brings it back', () async {
    final p = StuckSafe({'a': '1'}), k = TimedKeep(p, wait: quick, again: const Duration(milliseconds: 80));
    addTearDown(k.dispose);
    await expectLater(k.read('a'), throwsA(isA<SafeNoAnswer>()));
    expect(k.down.value, isTrue);
    final sw = Stopwatch()..start();
    await expectLater(k.read('a'), throwsA(isA<SafeNoAnswer>()));
    await expectLater(k.write('b', '2'), throwsA(isA<SafeNoAnswer>()));
    expect(sw.elapsedMilliseconds, lessThan(40), reason: 'not another wait each');
    p.open();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(k.down.value, isFalse);
    expect(await k.read('a'), '1');
  });

  test('an asking lost for good (its answer never comes): the safe is tried again by itself', () async {
    var lose = true;
    final had = MemoryKeep()..data['a'] = '1';
    final k = TimedKeep(_Lossy(had, () => lose), wait: quick, again: const Duration(milliseconds: 50));
    addTearDown(k.dispose);
    await expectLater(k.read('a'), throwsA(isA<SafeNoAnswer>()));
    lose = false; // only that one was lost
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(await k.read('a'), '1');
  });

  test('the app\'s own keeping: "not there" and in memory while it is down – never for the entries not sent, the keys and the lock', () async {
    final p = StuckSafe({'kept_a@b.c': '[{"rid":"1"}]', Api.kCookie: 'rcl_portal=old'}), t = TimedKeep(p, wait: quick), k = SoftKeep(t);
    addTearDown(t.dispose);
    expect(await k.read(Api.kCookie), isNull);
    expect(k.lost, isTrue);
    for (final s in ['kept_a@b.c', 'hr_file_key', 'hr_device_key', AppLock.kKey]) {
      await expectLater(k.read(s), throwsA(anything), reason: s);
      await expectLater(k.write(s, 'x'), throwsA(anything), reason: s);
    }
    await k.write(Api.kCookie, 'rcl_portal=new');
    expect(await k.read(Api.kCookie), 'rcl_portal=new', reason: 'he works on – in memory');
    expect(p.data[Api.kCookie], 'rcl_portal=old');
    p.open();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(p.data[Api.kCookie], 'rcl_portal=new', reason: 'back: his sign-in of meanwhile is put into the safe');
    expect(p.data['kept_a@b.c'], '[{"rid":"1"}]', reason: 'the entries not sent yet are untouched');
    expect(k.lost, isFalse);
  });

  testWidgets('the app opened on such a phone: not 5 % for ever – the sign-in with why; he signs in and is in', (t) async {
    t.view.physicalSize = const Size(412 * 2, 915 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final srv = FakeServer()..portalSignedIn = false;
    final p = StuckSafe(), safe = TimedKeep(p), keep = SoftKeep(safe);
    final s = Session(Api(portalUrl: 'https://p.test/portal', client: srv.client, keep: keep));
    unawaited(s.start());
    await t.pumpWidget(RclApp(session: s));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('5%'), findsOneWidget, reason: 'his picture');
    await t.pump(const Duration(seconds: 8));
    await t.pump(const Duration(seconds: 1));
    expect(s.stage, Stage.signedOut);
    expect(find.byKey(const Key('splash-pct')), findsNothing);
    expect(find.textContaining('could not read your saved sign-in'), findsOneWidget);
    expect(p.asked, lessThan(4), reason: 'one wait, not one for each thing kept');
    srv.portalSignedIn = true;
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pump(const Duration(seconds: 1));
    expect(s.stage, isNot(Stage.signedOut), reason: 'in – with the sign-in in memory');
    expect(p.data, isEmpty);
    safe.dispose();
    await t.pumpWidget(const SizedBox());
  });

  test('a slow phone: the safe answers after the sign-in was shown – his kept sign-in is used, nothing typed', () async {
    final srv = FakeServer()..portalSignedIn = true;
    final p = StuckSafe({Api.kCookie: 'rcl_portal=abc123'}), safe = TimedKeep(p, wait: quick), keep = SoftKeep(safe);
    addTearDown(safe.dispose);
    final s = Session(Api(portalUrl: 'https://p.test/portal', client: srv.client, keep: keep));
    keep.onBack = () {
      if (s.stage == Stage.signedOut && !s.api.hasPortal) s.start();
    };
    await s.start();
    expect(s.stage, Stage.signedOut);
    expect(s.error, contains('could not read your saved sign-in'));
    p.open();
    for (var i = 0; i < 60 && s.stage == Stage.signedOut; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(s.api.hasPortal, isTrue);
    expect(s.stage, isNot(Stage.signedOut));
  });

  test('a safe that gives a fault (not silence): the sign-in too, never stuck; the app lock stays closed when it cannot be read', () async {
    final p = StuckSafe()..fault = true;
    final safe = TimedKeep(p);
    addTearDown(safe.dispose);
    final srv = FakeServer()..portalSignedIn = false;
    final s = Session(Api(portalUrl: 'https://p.test/portal', client: srv.client, keep: SoftKeep(safe)));
    await s.start();
    expect(s.stage, Stage.signedOut);
    final lock = AppLock(_Gate(), keep: safe)..retries = 0;
    await lock.open();
    lock.user = 'a@b.c';
    expect(lock.closed, isTrue, reason: 'not readable is not "no lock"');
    lock.dispose();
  });
}

class _Lossy implements Keep {
  _Lossy(this._in, this.lose);
  final Keep _in;
  final bool Function() lose;
  @override
  Future<String?> read(String key) => lose() ? Completer<String?>().future : _in.read(key);
  @override
  Future<void> write(String key, String? value) => lose() ? Completer<void>().future : _in.write(key, value);
}
