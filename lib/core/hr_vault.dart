/* HR'S FILES ON THE PHONE ARE KEPT ENCRYPTED (3.187.0 – the security audit of 04-12-2026, M-02; his words: "use the trusted
 * cryptography package for AES-256-GCM … do not implement custom encryption"; "never delete unsynced business data during migration,
 * expiry or logout").
 *   – AES-256-GCM (package:cryptography – nothing of the cipher is written here). The key: 32 random bytes made once on this phone
 *     and kept only in the phone's safe (Android Keystore / iOS Keychain – the same place as the sign-in); it never leaves the phone.
 *   – Each file is sealed TOGETHER WITH ITS NAME: a sealed file put under another name (another person, another site) does not open.
 *   – A file kept by an app of before (plain) is still read – and is sealed the next time it is written; nothing is lost.
 *   – The phone's safe gives a fault: a file that MUST stay (a punch not sent yet, places not sent yet) is kept as before (plain) and
 *     sealed later; what was only read from the server (a page's last answer) is simply not kept. A NEW key is made only when the
 *     safe answers "nothing kept" – never over a key that could not be read (what it sealed would be lost).
 *   – No safe given at all (the tests of the other screens): files as before. */
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'api.dart' show Keep;

class HrVault {
  HrVault._();

  /// The phone's safe (main.dart gives it at the start).
  static Keep? keep;
  static const kKey = 'hr_file_key';
  static const _mark = 'RCLENC1:';
  static const _magic = [0x52, 0x43, 0x4C, 0x45, 0x01]; // "RCLE" + the format's number
  static final _gcm = AesGcm.with256bits();
  static SecretKey? _key;
  static Keep? _keyOf;

  /// The key – made once. null: no safe, or the safe gave a fault (asked again the next time).
  /// ONE asking at a time: two files written in the same moment must never each make a key of their own.
  static Future<SecretKey?>? _asking;
  static Future<SecretKey?> _k() {
    final k = keep;
    if (k == null) return Future.value(null);
    if (_key != null && identical(_keyOf, k)) return Future.value(_key);
    return _asking ??= _make(k).whenComplete(() => _asking = null);
  }

  static Future<SecretKey?> _make(Keep k) async {
    try {
      var b64 = await k.read(kKey).timeout(const Duration(seconds: 5));
      if (b64 == null || b64.isEmpty) {
        final r = Random.secure();
        b64 = base64Url.encode(List<int>.generate(32, (_) => r.nextInt(256)));
        await k.write(kKey, b64);
      }
      final bytes = base64Url.decode(b64);
      if (bytes.length != 32) return null; // (not ours: never replaced – what it sealed would be lost)
      _keyOf = k;
      return _key = SecretKey(bytes);
    } catch (_) {
      return null;
    }
  }

  /// Is a safe there and its key readable now?
  static Future<bool> ready() async => await _k() != null;
  static bool sealedText(String v) => v.startsWith(_mark);
  static bool sealedBytes(List<int> v) => v.length > _magic.length && [for (var i = 0; i < _magic.length; i++) v[i]].join(',') == _magic.join(',');

  static Future<Uint8List?> _seal(String name, List<int> plain) async {
    final key = await _k();
    if (key == null) return null;
    final box = await _gcm.encrypt(plain, secretKey: key, aad: utf8.encode(name));
    return Uint8List.fromList([...box.nonce, ...box.cipherText, ...box.mac.bytes]);
  }

  static Future<Uint8List?> _open(String name, List<int> sealed) async {
    final key = await _k();
    if (key == null || sealed.length < 28) return null;
    try {
      final box = SecretBox(sealed.sublist(12, sealed.length - 16), nonce: sealed.sublist(0, 12), mac: Mac(sealed.sublist(sealed.length - 16)));
      return Uint8List.fromList(await _gcm.decrypt(box, secretKey: key, aad: utf8.encode(name)));
    } catch (_) {
      return null; // (another key, another name, a damaged file)
    }
  }

  /// What is written into the file [name] for [plain]. No key now: [must] → as before (plain – it must stay); else null (not kept).
  static Future<String?> sealText(String name, String plain, {bool must = false}) async {
    if (keep == null) return plain;
    final s = await _seal(name, utf8.encode(plain));
    return s == null ? (must ? plain : null) : _mark + base64Url.encode(s);
  }

  /// What the file [name] holds: a plain one of before as it is; a sealed one opened. null: it cannot be opened (now).
  static Future<String?> openText(String name, String stored) async {
    if (!sealedText(stored)) return stored;
    try {
      final b = await _open(name, base64Url.decode(stored.substring(_mark.length)));
      return b == null ? null : utf8.decode(b);
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> sealBytes(String name, Uint8List plain, {bool must = false}) async {
    if (keep == null) return plain;
    final s = await _seal(name, plain);
    return s == null ? (must ? plain : null) : Uint8List.fromList([..._magic, ...s]);
  }

  static Future<Uint8List?> openBytes(String name, Uint8List stored) async => sealedBytes(stored) ? _open(name, stored.sublist(_magic.length)) : stored;

  /// (a test) the key is read again
  static void reset() {
    _key = null;
    _keyOf = null;
    _asking = null;
  }
}
