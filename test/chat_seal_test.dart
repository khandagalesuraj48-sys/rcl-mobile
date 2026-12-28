// (3.265.0) core/chat_seal.dart: two phones, a file, a new phone with the PIN; core/cheer.dart: a greeting is none again until all were shown.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart' show MemoryKeep;
import 'package:rcl_mobile/core/chat_seal.dart';
import 'package:rcl_mobile/core/cheer.dart';
import 'package:rcl_mobile/core/hr_vault.dart';

void main() {
  setUp(() => ChatSeal.here = true);
  Future<ChatSeal> phone(String who) async {
    final p = ChatSeal.other();
    HrVault.keep = MemoryKeep();
    await p.open(who);
    return p;
  }

  void meet(List<ChatSeal> l) {
    for (final a in l) {
      for (final b in l) {
        a.known[b.kid] = b.pub;
      }
    }
  }

  test('sealed for one phone: the two read it, a third does not; each time another box', () async {
    final a = await phone('a'), b = await phone('b'), c = await phone('c');
    meet([a, b, c]);
    final x = await a.seal({'t': 'गुप्त'}, b.kid), y = await a.seal({'t': 'गुप्त'}, b.kid);
    expect(x['d'], isNot(y['d']));
    expect(jsonEncode(x).contains('गुप्त'), isFalse);
    expect((await a.read(x))!['t'], 'गुप्त');
    expect((await b.read(x))!['t'], 'गुप्त');
    expect(await c.read(x), isNull);
    final d = base64Decode('${x['d']}');
    d[0] ^= 1;
    expect(await (await phone('z')).read({...x, 'd': base64Encode(d)}), isNull);
    final b2 = ChatSeal.other()..known[a.kid] = a.pub;
    await b2.open('b2');
    expect(await b2.read({...x, 'd': base64Encode(d)}), isNull, reason: 'changed on the way: not opened');
  });

  test('a file: sealed, opened, a wrong key refused', () async {
    final f = Uint8List.fromList(List.generate(5000, (i) => i % 251)), s = await ChatSeal.sealFile(f);
    expect(s.bytes.length, f.length + 28);
    expect(await ChatSeal.openFile(s.bytes, s.key), f);
    await expectLater(ChatSeal.openFile(s.bytes, base64Encode(List.filled(32, 7))), throwsA(anything));
  });

  test('the PIN: the older messages on a new phone; a wrong PIN has another proof and opens nothing', () async {
    final a = await phone('a'), b = await phone('b');
    meet([a, b]);
    final x = await a.seal({'t': 'older'}, b.kid), box = await b.lockRing('482913');
    expect(jsonEncode(box).contains('482913'), isFalse);
    final n = await phone('b');
    n.known.addAll(a.known);
    expect(await n.read(x), isNull);
    expect(await n.proof('111222', box['s']!), isNot(box['p']));
    await expectLater(n.addRing(box), throwsA(anything));
    expect(await n.proof('482913', box['s']!), box['p']);
    await n.addRing(box);
    expect((await n.read(x))!['t'], 'older');
    expect(n.kid, isNot(b.kid), reason: 'the new phone keeps its own key');
  });

  test('the keys stay on the phone', () async {
    final keep = MemoryKeep();
    HrVault.keep = keep;
    final p = ChatSeal.other();
    await p.open('me@x.test');
    final q = ChatSeal.other();
    await q.open('me@x.test');
    expect(q.kid, p.kid);
  });

  test('a greeting is not shown again until all were shown – also over the end of a round', () {
    for (final n in [3, 5, 24]) {
      for (final who in ['a', 'b', 'c']) {
        String? last;
        for (var round = 0; round < 40; round++) {
          final o = Cheer.orderOf(who, 'in', n, round);
          expect(o.toSet().length, n);
          for (final i in o) {
            expect('$i', isNot(last));
            last = '$i';
          }
        }
      }
    }
    expect(Cheer.orderOf('a', 'in', 24, 1), isNot(Cheer.orderOf('b', 'in', 24, 1)));
  });
}
