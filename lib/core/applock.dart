/* THE APP LOCK (3.27.0, asked 20-10-2026: "ॲप उघडायला Fingerprint / Face lock … KR PERFECT"; asked again when the app was away for
 * more than a minute).
 * (3.127.0, asked 15-11-2026: "app lock … by default ti on aahe – ata as nasel, te setting madhe asel – app la lock lawaych ki nahi
 * to user cha perspective asel, ani kas lawaych te user tharwel: pin thewaych ki password ki only finger ki only face – mhanje phone
 * lock cha nahi"; "jyani phone la lock nahi lawale tyana sakke notification jate lock lawaysathi – te ata band hoil") THE PERSON
 * CHOOSES:
 *   – OFF unless he himself turns it on (My settings → App lock) – for every person, also those who had it before.
 *   – He chooses how it opens: his own 4-digit PIN, his own password (both for this phone only – kept here as a salted fingerprint
 *     (SHA-256), never sent anywhere), only his fingerprint or only his face (the phone's own popup, WITHOUT the phone's PIN /
 *     pattern). The phone's own screen lock is not used any more, and nobody is told to set one.
 *   – Kept on this phone, for each person who signs in on it.
 *   – Forgot the PIN / password: he signs in again with his Sketchline password (the PIN / password he forgot is gone; he can set a
 *     new one). Fingerprint / face not working: "Use password instead" – the same sign-in (his choice stays). 5 wrong PINs /
 *     passwords: signed out – the sign-in with his Sketchline password opens it.
 *   – A sign-in typed just now (the password) is not asked again. Locked again after more than [away] in the background.
 * Nothing goes to the server: the fingerprint / face never leaves the phone (the phone only answers "it is him" or not).
 * (3.187.0 – the security audit of 04-12-2026, M-03 / M-04 / M-08; his words: "implement fail-secure App Lock with safe account
 * recovery … persist failed PIN attempts across app restarts … current OWASP KDF recommendations … backward compatibility")
 *   – FAIL-SECURE: the kept choices could not be READ (a fault of the phone's safe, not "nothing kept") → the app does NOT open by
 *     itself any more: the lock screen says so and offers the one way in that always works – "Sign in again" with his Sketchline
 *     password. It is read again in the background; when it can be read, the screen is what he chose (or open, when he has no lock).
 *   – THE WRONG TRIES ARE KEPT on the phone, per person: closing the app and opening it gives no new tries. 5 in a row → he signs
 *     in again (as before); the right PIN / password or a fresh sign-in sets them to 0.
 *   – THE PIN / PASSWORD is kept as Argon2id (OWASP's first choice: 19 MiB, 2 passes, 1 lane – package:cryptography, worked out
 *     off the screen's thread), compared in constant time. One kept the old way (SHA-256 × 20,000) still opens the app and is kept
 *     the new way at that moment – nobody sets his lock again. */
import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:cryptography/dart.dart' show DartArgon2id;
import 'package:cryptography/cryptography.dart' show SecretKey;
import 'package:flutter/foundation.dart';

import 'api.dart' show Keep;

/// How the phone is asked for the fingerprint / face (local_auth on the phone – lock_gate.dart; a pretend one in the tests).
abstract class LockGate {
  /// Asks the phone for the fingerprint / face only (never the phone's PIN); [reason] is shown in the phone's own popup.
  Future<LockAnswer> ask(String reason);

  /// (3.127.0) what this phone can open the app with: 'finger', 'face' (an iPhone says which one it has; an Android phone only says
  /// that it has one – both are offered, its own popup takes what is set). Empty: none is set on this phone.
  Future<Set<String>> bios();
}

/// ok – it is him; no – he did not (cancelled, wrong finger); noLock – no fingerprint / face is set on this phone; busy – asked
/// already; error – something else (said in [LockAnswer.text]).
enum LockOutcome { ok, no, noLock, busy, error }

class LockAnswer {
  const LockAnswer(this.outcome, [this.text = '']);
  final LockOutcome outcome;
  final String text;
}

/// (3.127.0) what a person chose: [how] 'pin' | 'password' | 'finger' | 'face'; for a PIN / password its salted fingerprint.
class LockChoice {
  const LockChoice(this.how, {this.salt = '', this.hash = '', this.kdf = ''});
  final String how, salt, hash;

  /// (3.187.0) how [hash] was made: '' = the way of before (SHA-256 × 20,000), [AppLock.kKdf] = Argon2id
  final String kdf;
  bool get code => how == 'pin' || how == 'password';
  Map<String, String> toJson() => {'how': how, if (code) 'salt': salt, if (code) 'hash': hash, if (code && kdf.isNotEmpty) 'kdf': kdf};
  static LockChoice? fromJson(Object? j) {
    if (j is! Map) return null;
    final how = '${j['how'] ?? ''}';
    if (!const ['pin', 'password', 'finger', 'face'].contains(how)) return null;
    final c = LockChoice(how, salt: '${j['salt'] ?? ''}', hash: '${j['hash'] ?? ''}', kdf: '${j['kdf'] ?? ''}');
    return c.code && (c.salt.isEmpty || c.hash.isEmpty) ? null : c;
  }
}

/// The words of each way (My settings → App lock).
String lockWay(String how) => switch (how) { 'pin' => 'PIN', 'password' => 'Password', 'finger' => 'Fingerprint only', 'face' => 'Face only', _ => 'Off' };

class AppLock extends ChangeNotifier {
  AppLock(this.gate, {Keep? keep, this.away = const Duration(minutes: 1)})
      : _keep = keep,
        loaded = keep == null;
  final LockGate gate;
  final Keep? _keep;
  final Duration away;
  DateTime Function() clock = DateTime.now;

  /// Where the choices are kept on the phone.
  static const kKey = 'applock';
  /// Wrong PINs / passwords in a row before he must sign in again.
  static const maxWrong = 5;

  final _choices = <String, LockChoice>{};

  /// The choices are read (until then a signed-in app shows the lock's ground – nothing of the ERP).
  bool loaded;
  /// The person signed in now (the lock layer says it). (3.187.0) A password typed just now (signedIn) sets HIS wrong tries to 0 –
  /// also when the layer names him a moment after the sign-in.
  String _user = '';
  bool _fresh = false;
  String get user => _user;
  set user(String v) {
    if (v == _user) return;
    _user = v;
    if (_fresh && _u.isNotEmpty) {
      _fresh = false;
      _setWrong(0);
    }
  }
  /// Locked until he opens it (the app has just been opened, or was away too long).
  bool locked = true;
  /// Asking the phone right now.
  bool asking = false;
  /// The last "no" / problem, for the lock screen.
  String said = '';
  /// (3.187.0) the kept choices could not be read (a fault – not "nothing kept"): closed until it can be read or he signs in again
  bool unreadable = false;
  /// (3.187.0) wrong PINs / passwords in a row – of each person, KEPT on the phone (closing the app gives no new tries)
  final _wrong = <String, int>{};
  static const kWrongKey = 'applock_wrong';
  String get _u => user.trim().toLowerCase();
  int get wrong => _wrong[_u] ?? 0;
  Future<void> _setWrong(int n) async {
    if (_u.isEmpty) return;
    if (n <= 0) {
      if (_wrong.remove(_u) == null) return;
    } else {
      _wrong[_u] = n;
    }
    try {
      await _keep?.write(kWrongKey, _wrong.isEmpty ? null : jsonEncode(_wrong));
    } catch (_) {/* kept in memory for now */}
  }

  /// How often the phone's safe is asked again in the background after it could not be read, and how long between.
  int retries = 6;
  Duration retryEvery = const Duration(seconds: 5);
  Timer? _retry;
  bool _broken = false;
  DateTime? _left;
  bool _leftForPicker = false;

  /// What the person signed in now chose; null = the lock is off for him.
  LockChoice? get choice => _choices[user.trim().toLowerCase()];
  /// The lock screen is over the app now.
  bool get closed => user.isNotEmpty && (!loaded || (locked && (choice != null || unreadable)));
  bool get tooMany => wrong >= maxWrong;

  /// (3.41.0, asked 25-10-2026: "complete process zal shiway madhech cut hou naye") the app's OWN camera, gallery or file box is open
  /// (a photo for an entry, Scan with Mobile, a bill copy …): the phone shows another screen, but the person is still at work in the
  /// app – the lock does not come in the middle of it. Only when that box stays open longer than [pickerAway] is it locked again.
  static int outside = 0;
  static const pickerAway = Duration(minutes: 10);

  /// [f] opens the app's own camera / gallery / file box – while it is open the app is not "away".
  static Future<T> whileOutside<T>(Future<T> Function() f) async {
    outside++;
    try {
      return await f();
    } finally {
      outside--;
    }
  }

  /// What is kept, read once: true = read (also "nothing kept"), false = the phone's safe did not answer / gave a fault.
  Future<bool> _read() async {
    try {
      final k = _keep;
      if (k == null) return true;
      final raw = await k.read(kKey).timeout(const Duration(seconds: 5));
      final w = await k.read(kWrongKey).timeout(const Duration(seconds: 5));
      Object? j;
      try {
        j = raw == null || raw.isEmpty ? null : jsonDecode(raw);
      } catch (_) {
        _broken = true; // what is kept is damaged: closed until he signs in again – then it is put away (signedIn)
        return false;
      }
      _choices.clear();
      if (j is Map) {
        j.forEach((k, v) {
          final c = LockChoice.fromJson(v);
          if (c != null) _choices['$k'] = c;
        });
      }
      Object? wj;
      try {
        wj = w == null || w.isEmpty ? null : jsonDecode(w);
      } catch (_) {/* a damaged count: the count in memory stays */}
      if (wj is Map) {
        wj.forEach((k, v) {
          if (v is num && v > 0) _wrong['$k'] = max(_wrong['$k'] ?? 0, v.toInt());
        });
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Reads the choices kept on this phone (main.dart, at the start). (3.187.0) Not readable: the lock screen stays – with "Sign in
  /// again" – and the phone's safe is asked again every [retryEvery], [retries] times; never the open app, never a stuck screen.
  Future<void> open() async {
    final ok = await _read();
    unreadable = !ok;
    loaded = true;
    notifyListeners();
    if (ok) return;
    var left = retries;
    _retry?.cancel();
    _retry = Timer.periodic(retryEvery, (t) async {
      if (!unreadable || --left < 0) return t.cancel();
      if (await _read()) {
        unreadable = false;
        t.cancel();
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      await _keep?.write(kKey, _choices.isEmpty ? null : jsonEncode(_choices.map((k, v) => MapEntry(k, v.toJson()))));
    } catch (_) {/* kept in memory for now */}
  }

  /// The way of before 3.187.0 – only to open a lock kept that way (it is kept the new way at that moment).
  static String _hashOld(String salt, String code) {
    List<int> d = utf8.encode('$salt|$code');
    for (var i = 0; i < 20000; i++) {
      d = sha256.convert(d).bytes;
    }
    return base64Url.encode(d);
  }

  /// (3.187.0) Argon2id with OWASP's numbers (the Password Storage Cheat Sheet: m = 19 MiB, t = 2, p = 1), 32 bytes.
  static const kKdf = 'argon2id-19456-2-1';
  static Future<String> _argon(String salt, String code) async {
    final k = await const DartArgon2id(parallelism: 1, memory: 19456, iterations: 2, hashLength: 32).deriveKey(secretKey: SecretKey(utf8.encode(code)), nonce: base64Url.decode(salt));
    return base64Url.encode(await k.extractBytes());
  }

  /// Worked out off the screen's thread (about half a second on a phone); a test may put its own in its place.
  static Future<String> Function(String salt, String code) kdf = (salt, code) => Isolate.run(() => _argon(salt, code));

  /// (the tests) Argon2id itself, worked out in place
  @visibleForTesting
  static Future<String> argon2id(String salt, String code) => _argon(salt, code);

  /// The same in every case, however many letters are right (no timing to learn from).
  static bool _same(String a, String b) {
    final x = utf8.encode(a), y = utf8.encode(b);
    var d = x.length ^ y.length;
    for (var i = 0; i < x.length && i < y.length; i++) {
      d |= x[i] ^ y[i];
    }
    return d == 0;
  }

  /// He turns the lock on (or changes how it opens): [code] is the PIN / password for 'pin' / 'password'.
  Future<void> choose(String how, [String code = '']) async {
    final u = user.trim().toLowerCase();
    if (u.isEmpty) return;
    if (how == 'pin' || how == 'password') {
      final r = Random.secure(), salt = base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
      _choices[u] = LockChoice(how, salt: salt, hash: await kdf(salt, code), kdf: kKdf);
    } else {
      _choices[u] = LockChoice(how);
    }
    locked = false; // (he is in the app now)
    unreadable = false;
    said = '';
    await _setWrong(0);
    await _save();
    notifyListeners();
  }

  /// He turns the lock off – or forgot his PIN / password (then he signs in again).
  Future<void> forget() async {
    final u = user.trim().toLowerCase();
    if (_choices.remove(u) == null) return;
    await _save();
    notifyListeners();
  }

  /// The app went to the background (another app, the screen off).
  void away0() {
    if (asking) return; // (the phone's own popup is another screen: not "away")
    if (_left == null) _leftForPicker = outside > 0;
    _left ??= clock();
  }

  /// The app is back: locked again when it was away for more than [away] (its own camera / file box: more than [pickerAway]).
  void back() {
    final l = _left;
    _left = null;
    if (asking || l == null || locked) return;
    if (clock().difference(l) >= (_leftForPicker ? pickerAway : away)) {
      locked = true;
      said = '';
      notifyListeners();
    }
  }

  /// Locked at once (as after a minute away).
  void lockNow() {
    _left = null;
    locked = true;
    said = '';
    notifyListeners();
  }

  /// A password typed just now (a fresh sign-in): not asked again.
  void signedIn() {
    _left = null;
    unreadable = false; // (he typed his password just now: it is him – what could not be read is read again in the background)
    if (_broken) {
      _broken = false;
      _save(); // what was damaged is put away: from the next opening "nothing kept" – he sets his lock again in My settings
    }
    if (_u.isEmpty) {
      _fresh = true;
    } else {
      _setWrong(0);
    }
    if (!locked && said.isEmpty) return;
    locked = false;
    said = '';
    notifyListeners();
  }

  /// His PIN / password typed on the lock screen: right → open; wrong → said (after [maxWrong] he signs in again).
  Future<bool> tryCode(String code) async {
    final c = choice;
    if (c == null || !c.code || !locked) return true;
    if (tooMany) return false; // (he signs in again – no more tries, also after the app was closed and opened)
    final old = c.kdf != kKdf, right = old ? _same(_hashOld(c.salt, code), c.hash) : _same(await kdf(c.salt, code), c.hash);
    if (right) {
      locked = false;
      said = '';
      await _setWrong(0);
      if (old) {
        // kept the way of before: kept the new way now, with a new salt – he notices nothing
        final r = Random.secure(), salt = base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
        _choices[_u] = LockChoice(c.how, salt: salt, hash: await kdf(salt, code), kdf: kKdf);
        await _save();
      }
      notifyListeners();
      return true;
    }
    await _setWrong(wrong + 1);
    said = c.how == 'pin' ? 'Wrong PIN.' : 'Wrong password.';
    notifyListeners();
    return false;
  }

  /// Asks the phone for the fingerprint / face (the lock screen does this by itself when it is shown, and on "Unlock").
  Future<void> unlock(String reason) async {
    if (!locked || asking) return;
    asking = true;
    said = '';
    notifyListeners();
    LockAnswer a;
    try {
      a = await gate.ask(reason);
    } catch (e) {
      a = LockAnswer(LockOutcome.error, '$e');
    }
    asking = false;
    switch (a.outcome) {
      case LockOutcome.ok:
        locked = false;
        _setWrong(0);
      case LockOutcome.noLock:
        said = 'No fingerprint or face is set on this phone – use your password.';
      case LockOutcome.no:
        said = a.text; // (cancelled: nothing to say – Unlock asks again)
      case LockOutcome.busy:
        break;
      case LockOutcome.error:
        said = 'The phone could not ask – press Unlock to try again.';
    }
    _left = null;
    notifyListeners();
  }
}
