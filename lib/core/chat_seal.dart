/* MESSAGES LOCKED END TO END (3.265.0, 28-12-2026 – his words: "perfect securly end to end encrypted"). A message is sealed on the sender's phone and opened on the two phones only; the server (rcl-hr lib/act_chat.js) keeps what it cannot read.
 *   HIS KEYS: an X25519 pair made on this phone, kept in the phone's safe (HrVault.keep, "kept_chat_…"). Only the public half goes to the server. A new phone makes a new pair; the older ones stay in the ring – the older messages stay readable.
 *   A MESSAGE: the secret of the two (X25519) → HKDF-SHA256 with a fresh salt, bound to both keys' ids → AES-256-GCM. In the sealed box: the words, what it answers, and each file's own key, name and kind.
 *   A FILE: sealed by itself (AES-256-GCM, its own random key) before it leaves the phone.
 *   THE PIN (his own choice): his ring locked by PBKDF2 of six digits, kept by the server and given back only for the right PIN (5 tries a day). Not set: nothing of his keys is outside this phone.
 * NOT hidden from the server: who writes to whom, when, how big, and whether it is words, a photo, a PDF or a voice. The server hands out the public keys – as in every such system one trusts it for that. */
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show compute, visibleForTesting;

import 'hr_vault.dart';

class ChatSeal {
  ChatSeal._();
  static final i = ChatSeal._();

  /// (a test) the other person's phone
  @visibleForTesting
  factory ChatSeal.other() => ChatSeal._();
  static final _x = X25519(), _gcm = AesGcm.with256bits();
  static final _rnd = math.Random.secure();
  static List<int> rand(int n) => [for (var k = 0; k < n; k++) _rnd.nextInt(256)];

  String _who = '';
  Map<String, dynamic> _ring = {}; // { key id: { p: public, s: private } }
  String kid = '';

  /// what the server said of public keys: { key id: public key }
  final Map<String, String> known = {};
  void learn(Object? keys) {
    if (keys is Map) keys.forEach((k, v) => known['$k'] = '$v');
  }

  String get _at => 'kept_chat_${_who.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_')}';
  String get pub => kid.isEmpty ? '' : '${(_ring[kid] as Map)['p']}';
  bool get ready => kid.isNotEmpty;

  /// His ring of this phone; none: a new pair. A safe that does not answer is a fault – never a new pair over the old one.
  Future<void> open(String who) async {
    if (who == _who && ready) return;
    final keep = HrVault.keep;
    if (keep == null) throw StateError('no safe');
    _who = who;
    kid = '';
    _ring = {};
    final t = await keep.read(_at);
    if (t != null && t.isNotEmpty) {
      final j = jsonDecode(t) as Map<String, dynamic>;
      _ring = Map<String, dynamic>.from(j['ring'] as Map);
      kid = '${j['kid']}';
    }
    if (!ready) await _fresh();
  }

  Future<void> _fresh() async {
    final k = await _x.newKeyPair(), p = await k.extractPublicKey();
    final id = base64Url.encode(rand(15));
    _ring[id] = {'p': base64Encode(p.bytes), 's': base64Encode(await k.extractPrivateKeyBytes())};
    kid = id;
    await _save();
  }

  Future<void> _save() async => HrVault.keep!.write(_at, jsonEncode({'v': 1, 'kid': kid, 'ring': _ring}));

  Future<SecretKey> _key(String mine, String theirs, List<int> salt, String a, String b) async {
    final me = _ring[mine] as Map, sk = SimpleKeyPairData(base64Decode('${me['s']}'), publicKey: SimplePublicKey(base64Decode('${me['p']}'), type: KeyPairType.x25519), type: KeyPairType.x25519);
    final sh = await _x.sharedSecretKey(keyPair: sk, remotePublicKey: SimplePublicKey(base64Decode(theirs), type: KeyPairType.x25519));
    return Hkdf(hmac: Hmac.sha256(), outputLength: 32).deriveKey(secretKey: sh, nonce: salt, info: utf8.encode('sketchline-lion-chat-1|$a|$b'));
  }

  /// [body] sealed for the phone whose key is [to].
  Future<Map<String, dynamic>> seal(Map<String, dynamic> body, String to) async {
    final theirs = known[to];
    if (theirs == null || !ready) throw StateError('no key');
    final salt = rand(16), iv = rand(12), k = await _key(kid, theirs, salt, kid, to);
    final b = await _gcm.encrypt(utf8.encode(jsonEncode(body)), secretKey: k, nonce: iv);
    return {'v': 1, 'a': kid, 'b': to, 's': base64Encode(salt), 'i': base64Encode(iv), 'd': base64Encode([...b.cipherText, ...b.mac.bytes])};
  }

  final Map<String, Map<String, dynamic>?> _open = {};

  /// What was sealed; null – it was sealed for a phone whose key is not in this ring.
  Future<Map<String, dynamic>?> read(Object? enc) async {
    if (enc is! Map || enc['v'] != 1) return null;
    final id = '${enc['s']}${enc['i']}';
    if (_open[id] != null) return _open[id];
    final a = '${enc['a']}', b = '${enc['b']}', mine = _ring.containsKey(a) ? a : _ring.containsKey(b) ? b : '', other = mine == a ? b : a;
    final theirs = _ring.containsKey(other) ? '${(_ring[other] as Map)['p']}' : known[other];
    if (mine.isEmpty || theirs == null) return null;
    try {
      final d = base64Decode('${enc['d']}'), k = await _key(mine, theirs, base64Decode('${enc['s']}'), a, b);
      final c = await _gcm.decrypt(SecretBox(d.sublist(0, d.length - 16), nonce: base64Decode('${enc['i']}'), mac: Mac(d.sublist(d.length - 16))), secretKey: k);
      if (_open.length > 800) _open.clear();
      return _open[id] = Map<String, dynamic>.from(jsonDecode(utf8.decode(c)) as Map);
    } catch (_) {
      return null;
    }
  }

  /* ───── a file ───── */
  static Future<({Uint8List bytes, String key})> sealFile(Uint8List b) async {
    final k = rand(32);
    return (bytes: b.length > 200000 && !here ? await compute(_sealIt, (b, k)) : await _sealIt((b, k)), key: base64Encode(k));
  }

  static Future<Uint8List> openFile(Uint8List b, String key) async => b.length > 200000 && !here ? compute(_openIt, (b, base64Decode(key))) : _openIt((b, base64Decode(key)));

  /// (a test) everything on this thread
  static bool here = false;

  /* ───── the PIN: his ring for a new phone ───── */
  static Future<List<int>> _stretch(String pin, List<int> salt) async => here ? _pbk((pin, salt)) : compute(_pbk, (pin, salt));
  Future<Map<String, String>> lockRing(String pin) async {
    final salt = rand(16), iv = rand(12), k = await _stretch(pin, salt);
    final b = await _gcm.encrypt(utf8.encode(jsonEncode({'kid': kid, 'ring': _ring})), secretKey: SecretKey(k.sublist(0, 32)), nonce: iv);
    return {'s': base64Encode(salt), 'i': base64Encode(iv), 'd': base64Encode([...b.cipherText, ...b.mac.bytes]), 'p': base64Encode(k.sublist(32))};
  }

  List<int>? _k;

  /// what the server compares – the PIN itself never leaves the phone
  Future<String> proof(String pin, String salt) async => base64Encode((_k = await _stretch(pin, base64Decode(salt))).sublist(32));

  /// The ring that came back: its keys beside this phone's own.
  Future<void> addRing(Map box) async {
    final d = base64Decode('${box['d']}');
    final c = await _gcm.decrypt(SecretBox(d.sublist(0, d.length - 16), nonce: base64Decode('${box['i']}'), mac: Mac(d.sublist(d.length - 16))), secretKey: SecretKey(_k!.sublist(0, 32)));
    final j = jsonDecode(utf8.decode(c)) as Map;
    (j['ring'] as Map).forEach((k, v) => _ring.putIfAbsent('$k', () => v));
    _open.removeWhere((_, v) => v == null);
    await _save();
  }

  /// (a test) another phone
  void forget() {
    _who = '';
    kid = '';
    _ring = {};
    known.clear();
    _open.clear();
  }
}

Future<Uint8List> _sealIt((Uint8List, List<int>) x) async {
  final iv = ChatSeal.rand(12), b = await AesGcm.with256bits().encrypt(x.$1, secretKey: SecretKey(x.$2), nonce: iv);
  return Uint8List.fromList([...iv, ...b.cipherText, ...b.mac.bytes]);
}

Future<Uint8List> _openIt((Uint8List, List<int>) x) async {
  final b = x.$1;
  return Uint8List.fromList(await AesGcm.with256bits().decrypt(SecretBox(b.sublist(12, b.length - 16), nonce: b.sublist(0, 12), mac: Mac(b.sublist(b.length - 16))), secretKey: SecretKey(x.$2)));
}

Future<List<int>> _pbk((String, List<int>) x) async => (await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 60000, bits: 512).deriveKeyFromPassword(password: x.$1, nonce: x.$2)).extractBytes();
