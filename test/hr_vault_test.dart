// (3.187.0 – the security audit of 04-12-2026, M-02 / M-07) HR's files on the phone: sealed (AES-256-GCM, package:cryptography), the
// person / company / site inside, 30 days, removed at sign-out – and a punch or places NOT SENT YET are never lost.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/hr_cache.dart';
import 'package:rcl_mobile/core/hr_track.dart';
import 'package:rcl_mobile/core/hr_vault.dart';

import 'fake_attend.dart';

class _DeadKeep extends MemoryKeep {
  @override
  Future<String?> read(String key) async => throw StateError('the safe did not answer');
}

KeptPunch _punch(String cid) => KeptPunch(cid: cid, kind: 'in', lat: 18.5, lng: 73.8, acc: 9, atDevice: '2026-12-04T03:30:00.000Z', place: 'p1', deviceId: 'and-1', model: 'M', os: 'A');
Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 300));

void main() {
  late FakeAttendKit kit;
  late MemoryKeep keep;
  setUp(() {
    kit = FakeAttendKit();
    AttendKit.kit = kit;
    keep = MemoryKeep();
    HrVault.keep = keep;
    HrVault.reset();
    HrCache.clear();
  });
  tearDown(() {
    HrVault.keep = null;
    HrVault.reset();
    HrCache.clear();
  });

  test('the vault: AES-256-GCM, the key made once in the phone\'s safe; a file opens only under its own name; a changed file does not open', () async {
    final a = await HrVault.sealText('a.json', '{"salary":"secret"}');
    expect(a, startsWith('RCLENC1:'));
    expect(a, isNot(contains('secret')));
    expect(base64Url.decode(keep.data[HrVault.kKey]!).length, 32, reason: '256 bits');
    final key1 = keep.data[HrVault.kKey];
    final b = await HrVault.sealText('a.json', '{"salary":"secret"}');
    expect(b, isNot(a), reason: 'a new random number each time');
    expect(keep.data[HrVault.kKey], key1, reason: 'the key is made once');
    expect(await HrVault.openText('a.json', a!), '{"salary":"secret"}');
    expect(await HrVault.openText('b.json', a), null, reason: 'sealed with its name: under another name (another person / site) it does not open');
    final raw = base64Url.decode(a.substring(8));
    raw[20] ^= 1;
    expect(await HrVault.openText('a.json', 'RCLENC1:${base64Url.encode(raw)}'), null, reason: 'one changed bit: refused');
    expect(await HrVault.openText('a.json', '{"plain":1}'), '{"plain":1}', reason: 'a file of an app of before is read as it is');
    final jpg = Uint8List.fromList(List<int>.generate(5000, (i) => i % 251)), s = await HrVault.sealBytes('x.jpg', jpg);
    expect([HrVault.sealedBytes(s!), s.length], [true, 5000 + 5 + 12 + 16]);
    expect(await HrVault.openBytes('x.jpg', s), jpg);
    // the safe gives a fault: NO new key is made over the old one
    HrVault.keep = _DeadKeep()..data.addAll(keep.data);
    HrVault.reset();
    expect(await HrVault.ready(), false);
    expect(await HrVault.sealText('a.json', 'x'), null, reason: 'what was only read is not kept plain');
    expect(await HrVault.sealText('a.json', 'x', must: true), 'x', reason: 'what must stay is kept as before');
    expect((HrVault.keep as MemoryKeep).data[HrVault.kKey], key1);
  });

  test('two files written in the same moment share ONE key (a key each would make the first one unreadable)', () async {
    final r = await Future.wait([HrVault.sealText('a', 'one'), HrVault.sealText('b', 'two'), HrVault.sealText('c', 'three')]);
    expect([await HrVault.openText('a', r[0]!), await HrVault.openText('b', r[1]!), await HrVault.openText('c', r[2]!)], ['one', 'two', 'three']);
  });

  test('the HR cache: sealed on the phone; strictly this person, company and site; a plain file of before is taken over', () async {
    HrCache.who = 'asha@rcl.test|C1|S1';
    HrCache.put('myLeave', {'balance': 4, 'name': 'Asha Private'});
    await _settle();
    final f = kit.files.keys.singleWhere((k) => k.startsWith('hrc_'));
    expect(kit.files[f], startsWith('RCLENC1:'));
    expect('${kit.files[f]}', isNot(contains('Asha Private')), reason: 'nothing readable on the phone');
    HrCache.who = 'asha@rcl.test|C1|S1 ';
    HrCache.who = 'asha@rcl.test|C1|S1';
    expect((await HrCache.read('myLeave'))?['balance'], 4, reason: 'the next opening shows it at once');
    // another company's site with the same code, another site, another person: nothing of hers
    for (final w in ['asha@rcl.test|C2|S1', 'asha@rcl.test|C1|S2', 'ravi@rcl.test|C1|S1']) {
      HrCache.who = w;
      expect(await HrCache.read('myLeave'), null, reason: w);
    }
    // two names that make the SAME file name: the owner inside the sealed answer decides
    HrCache.who = 'a.b@rcl.test|C1|S1';
    HrCache.put('myHr', {'pan': 'X'});
    await _settle();
    HrCache.who = 'a_b@rcl.test|C1|S1';
    expect(await HrCache.read('myHr'), null, reason: 'the same file name, another person: not shown');
    // a plain file kept by an app of before
    HrCache.who = 'old@rcl.test|C1|S1';
    kit.files['hrc_old_rcl_test_C1_S1_myMonth.json'] = jsonEncode({'days': 3, '_savedAt': DateTime.fromMillisecondsSinceEpoch(kit.clock).toUtc().toIso8601String()});
    expect((await HrCache.read('myMonth'))?['days'], 3);
    await HrCache.sweep(again: true);
    expect(kit.files['hrc_old_rcl_test_C1_S1_myMonth.json'], startsWith('RCLENC1:'), reason: 'sealed at the next opening – nothing lost');
    HrCache.who = 'x';
    HrCache.who = 'old@rcl.test|C1|S1';
    expect((await HrCache.read('myMonth'))?['days'], 3);
  });

  test('30 days: an older answer is not shown and is removed; a punch not sent yet is never touched by expiry', () async {
    HrCache.who = 'asha@rcl.test|C1|S1';
    HrCache.put('myLeave', {'balance': 4});
    HrCache.put('myMonth', {'days': 20});
    await _settle();
    final st = AttendStore('asha@rcl.test|S1');
    await st.add(_punch('aaaaaaaaaaaaaaaaaaaaaaaa'), Uint8List.fromList([1, 2, 3, 4]));
    kit.clock += const Duration(days: 29).inMilliseconds;
    HrCache.who = 'x';
    HrCache.who = 'asha@rcl.test|C1|S1';
    expect((await HrCache.read('myLeave'))?['balance'], 4, reason: '29 days: still shown');
    kit.clock += const Duration(days: 2).inMilliseconds;
    HrCache.who = 'x';
    HrCache.who = 'asha@rcl.test|C1|S1';
    expect(await HrCache.read('myLeave'), null, reason: '31 days: not shown');
    expect(await HrCache.sweep(again: true), 1, reason: 'the other old answer goes at the opening');
    expect(kit.files.keys.where((k) => k.startsWith('hrc_')), isEmpty);
    expect((await st.kept()).map((p) => p.cid), ['aaaaaaaaaaaaaaaaaaaaaaaa'], reason: 'the punch waits – 31 days or 300');
    expect(await st.photo('aaaaaaaaaaaaaaaaaaaaaaaa'), [1, 2, 3, 4]);
  });

  test('signed out: what was READ for him is removed; his punch not sent yet stays, sealed, under his name – and another person\'s files are not touched', () async {
    HrCache.who = 'asha@rcl.test|C1|S1';
    HrCache.put('myLeave', {'balance': 4});
    HrCache.who = 'ravi@rcl.test|C1|S1';
    HrCache.put('myLeave', {'balance': 9});
    await _settle();
    final asha = AttendStore('asha@rcl.test|S1'), ravi = AttendStore('ravi@rcl.test|S1');
    await asha.keep({'next': 'out'}, 100);
    await ravi.keep({'next': 'in'}, 100);
    await asha.add(_punch('bbbbbbbbbbbbbbbbbbbbbbbb'), Uint8List.fromList([9, 9]));
    expect(kit.files['asha_rcl_test_S1_q_bbbbbbbbbbbbbbbbbbbbbbbb.json'], startsWith('RCLENC1:'));
    expect(HrVault.sealedBytes(kit.files['asha_rcl_test_S1_q_bbbbbbbbbbbbbbbbbbbbbbbb.jpg'] as Uint8List), true, reason: 'the selfie too');
    // … she signs out
    expect(await HrCache.forget('asha@rcl.test'), 1);
    expect(await AttendStore.forgetRead('asha@rcl.test'), 1);
    expect(kit.files.keys.where((k) => k.contains('asha')).toList()..sort(), ['asha_rcl_test_S1_q_bbbbbbbbbbbbbbbbbbbbbbbb.jpg', 'asha_rcl_test_S1_q_bbbbbbbbbbbbbbbbbbbbbbbb.json'], reason: 'only her punch is left');
    expect(kit.files.keys.where((k) => k.contains('ravi')).length, 2, reason: 'his are his');
    // … Ravi uses the phone: her punch is not his
    expect(await ravi.kept(), isEmpty);
    // … she signs in again: it is there, as taken
    final back = await AttendStore('asha@rcl.test|S1').kept();
    expect([back.single.cid, back.single.kind, back.single.lat, back.single.atDevice], ['bbbbbbbbbbbbbbbbbbbbbbbb', 'in', 18.5, '2026-12-04T03:30:00.000Z']);
    expect(await AttendStore('asha@rcl.test|S1').photo('bbbbbbbbbbbbbbbbbbbbbbbb'), [9, 9]);
  });

  test('the update itself loses nothing: a punch and its photo kept PLAIN by the app of before are read, sent as they were, and sealed', () async {
    final p = _punch('cccccccccccccccccccccccc');
    kit.files['asha_rcl_test_S1_q_cccccccccccccccccccccccc.json'] = jsonEncode(p.toJson());
    kit.files['asha_rcl_test_S1_q_cccccccccccccccccccccccc.jpg'] = Uint8List.fromList([7, 7, 7]);
    kit.files['asha_rcl_test_S1_last.json'] = jsonEncode({'next': 'out', 'anchor_elapsed': 5});
    final st = AttendStore('asha@rcl.test|S1');
    expect((await st.last())?['next'], 'out');
    final k = await st.kept();
    expect(jsonEncode(k.single.toJson()), jsonEncode(p.toJson()), reason: 'the same punch, nothing changed');
    expect(await st.photo('cccccccccccccccccccccccc'), [7, 7, 7]);
    expect(kit.files['asha_rcl_test_S1_q_cccccccccccccccccccccccc.json'], startsWith('RCLENC1:'));
    expect(HrVault.sealedBytes(kit.files['asha_rcl_test_S1_q_cccccccccccccccccccccccc.jpg'] as Uint8List), true);
    expect((await st.kept()).single.cid, 'cccccccccccccccccccccccc', reason: 'and read again, sealed');
    await st.remove('cccccccccccccccccccccccc'); // (the server has it)
    expect(await st.kept(), isEmpty);
  });

  test('the phone\'s safe gives a fault: a punch is still kept (as before) and still read – never lost; sealed when the safe answers again', () async {
    HrVault.keep = _DeadKeep();
    HrVault.reset();
    final st = AttendStore('asha@rcl.test|S1');
    await st.add(_punch('dddddddddddddddddddddddd'), Uint8List.fromList([5]));
    expect((await st.kept()).single.cid, 'dddddddddddddddddddddddd');
    HrVault.keep = keep;
    HrVault.reset();
    expect((await st.kept()).single.cid, 'dddddddddddddddddddddddd');
    expect(kit.files['asha_rcl_test_S1_q_dddddddddddddddddddddddd.json'], startsWith('RCLENC1:'));
    // a sealed punch while the safe does not answer: left where it is – not removed, not shown as "nothing"
    HrVault.keep = _DeadKeep();
    HrVault.reset();
    expect(await st.kept(), isEmpty);
    expect(kit.files.containsKey('asha_rcl_test_S1_q_dddddddddddddddddddddddd.json'), true);
    HrVault.keep = keep;
    HrVault.reset();
    expect((await st.kept()).single.cid, 'dddddddddddddddddddddddd', reason: 'there again');
  });

  test('M-07 places not sent yet stay with their owner: another person\'s are put aside (never sent as his, never removed) and come back to their owner', () {
    final a1 = {'seq': 1, 'lat': 1.0}, a2 = {'seq': 2, 'lat': 2.0}, b1 = {'seq': 9, 'lat': 9.0};
    // Asha's places wait; Ravi starts on the same phone
    var r = trackSplit({'who': 'asha|S1', 'points': [a1, a2]}, const {}, 'ravi|S1');
    expect([r.mine, r.parked, r.changed], [<Map>[], {'asha|S1': [a1, a2]}, true]);
    // Ravi's own wait later; Asha starts again: hers come back, his are put aside
    r = trackSplit({'who': 'ravi|S1', 'points': [b1]}, r.parked, 'asha|S1');
    expect([r.mine, r.parked], [[a1, a2], {'ravi|S1': [b1]}]);
    // the same person: his own
    r = trackSplit({'who': 'asha|S1', 'points': [a1]}, const {}, 'asha|S1');
    expect([r.mine, r.changed], [[a1], false]);
    // kept by an app of before (it says nobody): as before – nothing is dropped
    r = trackSplit({'points': [a1]}, const {}, 'asha|S1');
    expect(r.mine, [a1]);
  });
}
