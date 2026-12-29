/* EVERY WORD'S FIRST LETTER CAPITAL (3.270.0, 29-12-2026 – his words: "all app madeh 2 work ek sath asel tr pratek weli word cha first letter cpitalch asel … good aftrnoonn a small ahe as kuthceh nahi za pahije").
 * One rule for every label, heading and button of the app, in English: 2 to 5 words together, no sentence (nothing that ends with . ! ? …). A unit (km, hr …) stays small.
 * ONLY THE APP'S OWN WORDS: what a person typed or what comes from the data is never changed – a text without its Marathi beside it is changed only when it is one of the app's known words ([learn]). */
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class Caps {
  Caps._();

  /// the tests written before this rule look for the words as the code has them
  static bool on = true;
  static Set<String> _known = const {};
  static final _seen = <String, String>{};
  static const _small = {'km', 'hr', 'hrs', 'kg', 'ltr', 'min', 'mins', 'mm', 'cm', 'm', 'sec', 'ms', 'am', 'pm', 'x', 'px', 'kb', 'mb'};

  static String of(String s) {
    if (!on || s.length < 4 || s.length > 60) return s;
    final hit = _seen[s];
    if (hit != null) return hit;
    if (_seen.length > 6000) _seen.clear();
    return _seen[s] = _make(s);
  }

  static bool _fits(String s) {
    final t = s.trim();
    if (t.isEmpty || t.contains('\n') || RegExp(r'[.!?…]$|[.!?;] |://|@').hasMatch(t)) return false;
    final n = t.split(RegExp(r'\s+')).where((w) => RegExp(r'[A-Za-z0-9]').hasMatch(w)).length;
    return n >= 2 && n <= 5;
  }

  static String _make(String s) => !_fits(s) ? s : s.replaceAllMapped(RegExp(r'(^|[\s(/])([a-z][A-Za-z\u2019\x27-]*)'), (m) => _small.contains(m[2]) ? m[0]! : '${m[1]}${m[2]![0].toUpperCase()}${m[2]!.substring(1)}');

  /// a text that may be data: only a known one
  static String known(String s) => on && _known.contains(s.trim()) ? of(s) : s;

  /// The app's own English words – the keys of its Marathi and Hindi. Read once, beside the opening, off the screen's thread.
  static Future<void> learn({Future<String> Function(String path)? read}) async {
    if (_known.isNotEmpty) return;
    try {
      final rd = read ?? rootBundle.loadString;
      _known = await compute(_keys, [for (final f in const ['app_hi', 'app_mr', 'web_mr']) await rd('assets/i18n/$f.json')]);
    } catch (_) {/* the words stay as the code has them */}
  }
}

Set<String> _keys(List<String> files) => {for (final f in files) for (final k in (jsonDecode(f) as Map).keys) if ('$k'.length <= 60 && !'$k'.contains('{') && Caps._fits('$k')) '$k'.trim()};
