// (3.187.0 – the security audit of 04-12-2026: M-03 fail-secure, M-04 the wrong tries are kept, M-08 Argon2id with the old way taken over)
import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/applock.dart';

class _Gate implements LockGate {
  @override
  Future<LockAnswer> ask(String reason) async => const LockAnswer(LockOutcome.ok);
  @override
  Future<Set<String>> bios() async => {'finger'};
}

/// A phone's safe that gives a fault for its first [bad] readings.
class _BrokenKeep extends MemoryKeep {
  _BrokenKeep(this.bad);
  int bad;
  @override
  Future<String?> read(String key) async {
    if (bad > 0) {
      bad--;
      throw StateError('the safe did not answer');
    }
    return super.read(key);
  }
}

String _oldHash(String salt, String code) {
  List<int> d = utf8.encode('$salt|$code');
  for (var i = 0; i < 20000; i++) {
    d = sha256.convert(d).bytes;
  }
  return base64Url.encode(d);
}

void main() {
  setUp(() => AppLock.kdf = AppLock.argon2id); // (the real Argon2id – the screen tests take a stand-in, flutter_test_config.dart)
  test('M-03 fail-secure: the kept lock cannot be read → the app stays closed (never open by itself); read again later → what he chose', () async {
    final good = MemoryKeep(), a = AppLock(_Gate(), keep: good);
    await a.open();
    a.user = 'sujit@rcl.test';
    await a.choose('pin', '4826');
    final keep = _BrokenKeep(2)..data.addAll(good.data);
    final l = AppLock(_Gate(), keep: keep)
      ..retries = 3
      ..retryEvery = const Duration(milliseconds: 20);
    await l.open();
    l.user = 'sujit@rcl.test';
    expect([l.loaded, l.unreadable, l.choice, l.closed], [true, true, null, true], reason: 'not readable: closed – before 3.187.0 the app opened without the lock');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect([l.unreadable, l.choice?.how, l.closed], [false, 'pin', true], reason: 'read again in the background: his PIN is asked');
    expect(await l.tryCode('4826'), true);
    expect(l.closed, false);
    l.dispose();
  });

  test('M-03 nobody is locked out: it never becomes readable → "Sign in again" (his password) opens the app; a person with no lock is let in when it can be read', () async {
    final l = AppLock(_Gate(), keep: _BrokenKeep(1000))
      ..retries = 2
      ..retryEvery = const Duration(milliseconds: 10);
    await l.open();
    l.user = 'asha@rcl.test';
    expect(l.closed, true);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(l.closed, true, reason: 'still not readable: still closed');
    l.user = ''; // (the lock screen's "Sign in again": signed out)
    expect(l.closed, false, reason: 'the sign-in screen is not under the lock');
    l.signedIn(); // (the password typed just now)
    l.user = 'asha@rcl.test';
    expect([l.closed, l.unreadable], [false, false]);
    l.dispose();
    // nothing kept at all is NOT a fault: no lock, open – as before
    final n = AppLock(_Gate(), keep: MemoryKeep());
    await n.open();
    n.user = 'asha@rcl.test';
    expect([n.unreadable, n.closed], [false, false]);
    // readable on the second try, and he has no lock: the app opens by itself
    final k = AppLock(_Gate(), keep: _BrokenKeep(1))
      ..retries = 3
      ..retryEvery = const Duration(milliseconds: 10);
    await k.open();
    k.user = 'asha@rcl.test';
    expect(k.closed, true);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect([k.unreadable, k.closed], [false, false]);
    k.dispose();
  });

  test('M-03 what is kept is damaged (not readable as what it should be): closed, his password opens it, and it is put away – no asking at every opening', () async {
    final keep = MemoryKeep()..data[AppLock.kKey] = '{"sujit@rcl.test": {"how": "pin", "salt": ';
    final l = AppLock(_Gate(), keep: keep)..retries = 0;
    await l.open();
    l.user = 'sujit@rcl.test';
    expect([l.unreadable, l.closed], [true, true]);
    l.user = '';
    l.signedIn();
    l.user = 'sujit@rcl.test';
    await Future<void>.delayed(Duration.zero);
    expect([l.closed, keep.data[AppLock.kKey]], [false, null]);
    final l2 = AppLock(_Gate(), keep: keep);
    await l2.open();
    l2.user = 'sujit@rcl.test';
    expect([l2.unreadable, l2.closed], [false, false], reason: 'the next opening: nothing kept – no lock, no question');
    l.dispose();
  });

  test('M-04 the wrong tries are kept on the phone: closing the app gives no new tries; 5 → too many also after a restart; a fresh sign-in sets them to 0', () async {
    final keep = MemoryKeep(), l = AppLock(_Gate(), keep: keep);
    await l.open();
    l.user = 'sujit@rcl.test';
    await l.choose('pin', '4826');
    l.lockNow();
    for (var i = 0; i < 3; i++) {
      expect(await l.tryCode('0000'), false);
    }
    expect(jsonDecode(keep.data[AppLock.kWrongKey]!), {'sujit@rcl.test': 3});
    // the app is closed and opened
    final l2 = AppLock(_Gate(), keep: keep);
    await l2.open();
    l2.user = 'sujit@rcl.test';
    expect(l2.wrong, 3, reason: 'before 3.187.0: 0 again');
    expect(await l2.tryCode('1111'), false);
    expect(await l2.tryCode('2222'), false);
    expect(l2.tooMany, true);
    expect(await l2.tryCode('4826'), false, reason: 'after 5 wrong even the right PIN does not open it – he signs in again');
    final l3 = AppLock(_Gate(), keep: keep);
    await l3.open();
    l3.user = 'sujit@rcl.test';
    expect(l3.tooMany, true, reason: 'still too many after another restart');
    // another person on the same phone is not touched
    l3.user = 'asha@rcl.test';
    expect([l3.wrong, l3.tooMany], [0, false]);
    // he signs in again with his password: the tries are 0 – also when the layer names him only after the sign-in
    l3.user = '';
    l3.signedIn();
    l3.user = 'sujit@rcl.test';
    expect([l3.wrong, l3.tooMany, keep.data[AppLock.kWrongKey]], [0, false, null]);
    l3.lockNow();
    expect(await l3.tryCode('4826'), true, reason: 'his PIN is still his PIN');
  });

  test('M-08 Argon2id, and a lock kept the way of before is taken over: the old PIN opens it once and is kept the new way – nobody sets his lock again', () async {
    final keep = MemoryKeep(), l = AppLock(_Gate(), keep: keep);
    await l.open();
    l.user = 'new@rcl.test';
    await l.choose('password', 'Tiger#2026');
    final c = (jsonDecode(keep.data[AppLock.kKey]!) as Map)['new@rcl.test'] as Map;
    expect([c['kdf'], base64Url.decode('${c['hash']}').length, base64Url.decode('${c['salt']}').length], [AppLock.kKdf, 32, 16]);
    expect(keep.data[AppLock.kKey], isNot(contains('Tiger')));
    // a person of an app before 3.187.0
    const salt = 'c2FsdHNhbHRzYWx0c2FsdA==';
    keep.data[AppLock.kKey] = jsonEncode({'old@rcl.test': {'how': 'pin', 'salt': salt, 'hash': _oldHash(salt, '4826')}});
    final o = AppLock(_Gate(), keep: keep);
    await o.open();
    o.user = 'old@rcl.test';
    expect([o.closed, o.choice?.kdf], [true, '']);
    expect(await o.tryCode('1234'), false);
    expect(o.choice?.kdf, '', reason: 'a wrong PIN changes nothing of what is kept');
    expect(await o.tryCode('4826'), true);
    final now = (jsonDecode(keep.data[AppLock.kKey]!) as Map)['old@rcl.test'] as Map;
    expect([now['how'], now['kdf'], now['hash'] == _oldHash(salt, '4826'), now['salt'] == salt], ['pin', AppLock.kKdf, false, false]);
    final o2 = AppLock(_Gate(), keep: keep);
    await o2.open();
    o2.user = 'old@rcl.test';
    expect(await o2.tryCode('4826'), true, reason: 'the same PIN, kept the new way');
    // how long one check takes here (a phone: about 2 to 4 times as long)
    final sw = Stopwatch()..start();
    o2.lockNow();
    await o2.tryCode('0000');
    // ignore: avoid_print
    print('Argon2id (19 MiB, t=2, p=1), one check: ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(5000));
  });
}
