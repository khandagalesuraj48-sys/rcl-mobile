/* THE PHONE'S SAFE NEVER HOLDS THE APP (25-12-2026 – his words of a OnePlus Nord CE4: "app open hot nahi sagle kel uninstall all permission dile
 * tri pn … preparing your workspace 5 percentage che pudhe nahi jat").
 *   The sign-in is kept in the phone's own safe (Android Keystore / iOS Keychain – main.dart SecureKeep). On a phone whose safe does not answer,
 *   the very first reading of the opening waited for ever: 5 %, on every opening, also after the app was removed and put in again (the fault is
 *   the phone's, not the app's files).
 *   – [TimedKeep]: every asking of the safe has a time ([wait]). No answer: the safe is DOWN – every other asking is refused at once (not
 *     another wait each); it is tried again beside the work, and an answer that comes late brings it back ([down]).
 *   – [SoftKeep] – what the app itself reads with (Api.keep): a thing that could not be read is "not there", a thing that could not be written
 *     is kept in MEMORY while the app runs – so he can sign in and work; nothing of it is ever put in a plain file. The safe is back: what he
 *     signed in with meanwhile is put into it; not signed in meanwhile: his kept sign-in is used after all ([onBack]).
 *   – What must never be taken for "nothing kept" is NOT softened ([strict]): entries waiting on this phone to be sent, the keys of HR's files
 *     and of attendance, the app lock (it gets the TimedKeep itself and stays closed when it cannot be read). */
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart' show Api, Keep;

/// The phone's safe gave no answer in its time (or is known to give none).
class SafeNoAnswer implements Exception {
  const SafeNoAnswer();
  @override
  String toString() => 'The phone\'s secure storage did not answer.';
}

class TimedKeep implements Keep {
  TimedKeep(this._safe, {this.wait = const Duration(seconds: 8), this.again = const Duration(seconds: 20)});
  final Keep _safe;

  /// How long one asking may take, and how long after it the safe is tried again while it is down.
  final Duration wait, again;

  /// true: the safe gives no answer now.
  final ValueNotifier<bool> down = ValueNotifier<bool>(false);
  Timer? _next;

  void _answered() {
    _next?.cancel();
    _next = null;
    down.value = false;
  }

  void _fell(Future<Object?> late) {
    // the answer of this very asking may still come (a slow phone): then the safe is there after all – a fault is an answer too
    late.then((_) => _answered(), onError: (Object _) => _answered());
    down.value = true;
    _next ??= Timer(again, _try);
  }

  void _try() {
    _next = null;
    if (!down.value) return;
    _safe.read('safe_probe').then((_) => _answered(), onError: (Object _) => _answered());
    _next = Timer(again, _try);
  }

  Future<T> _ask<T>(Future<T> Function() f) async {
    if (down.value) throw const SafeNoAnswer();
    final q = f();
    return q.timeout(wait, onTimeout: () {
      _fell(q);
      throw const SafeNoAnswer();
    });
  }

  @override
  Future<String?> read(String key) => _ask(() => _safe.read(key));
  @override
  Future<void> write(String key, String? value) => _ask(() => _safe.write(key, value));

  void dispose() {
    _next?.cancel();
    _next = null;
  }
}

class SoftKeep implements Keep {
  SoftKeep(this._safe) {
    _safe.down.addListener(_changed);
  }
  final TimedKeep _safe;
  final _mem = <String, String?>{};

  /// Something could not be read or written in this run of the app.
  bool lost = false;

  /// The safe is back and he did not sign in meanwhile: his kept sign-in can be read now (main.dart: the session starts again).
  void Function()? onBack;

  static bool strict(String key) => key.startsWith('kept_') || key.startsWith('applock') || key == 'hr_file_key' || key == 'hr_device_key';

  void _changed() {
    if (_safe.down.value) {
      lost = true;
    } else {
      unawaited(_back());
    }
  }

  Future<void> _back() async {
    if (!_mem.containsKey(Api.kCookie)) {
      // nobody signed in (or out) meanwhile: what the safe holds is the truth – nothing of these minutes is written over it
      _mem.clear();
      lost = false;
      onBack?.call();
      return;
    }
    for (final k in _mem.keys.toList()) {
      final v = _mem[k];
      try {
        await _safe.write(k, v);
        if (_mem.containsKey(k) && _mem[k] == v) _mem.remove(k);
      } catch (_) {
        return; // down again: the rest stays in memory, the next time
      }
    }
    lost = false;
  }

  @override
  Future<String?> read(String key) async {
    if (strict(key)) return _safe.read(key);
    if (_mem.containsKey(key)) return _mem[key];
    try {
      return await _safe.read(key);
    } catch (_) {
      lost = true;
      return null;
    }
  }

  @override
  Future<void> write(String key, String? value) async {
    if (strict(key)) return _safe.write(key, value);
    try {
      await _safe.write(key, value);
      _mem.remove(key);
    } catch (_) {
      lost = true;
      _mem[key] = value;
    }
  }
}
