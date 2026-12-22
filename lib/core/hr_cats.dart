/// (3.245.0 – his words of 22-12-2026: "category banwata yawit employee ch categery change krta yaweit") THE CATEGORIES OF EMPLOYEES are the
/// company's own list now (rcl-hr lib/cats.js): a sign-in to HR brings it (`cats`), a form's own answer too. Until then – or from an HR server of
/// before – the four. Names only: a category's key never changes.
class HrCats {
  static const _four = [('staff', 'Staff'), ('operator', 'Operator'), ('driver', 'Driver'), ('labour', 'Labour')];
  static List<(String, String)> _all = _four, _on = _four;

  /// The ones offered for a choice; [keep] – what a form has already, also when it is switched off.
  static List<(String, String)> choice([String keep = '']) => [..._on, if (keep.isNotEmpty && !_on.any((x) => x.$1 == keep)) (keep, name(keep))];

  static void take(Object? list) {
    if (list is! List) return;
    final l = [for (final c in list.whereType<Map>()) if ('${c['key'] ?? ''}'.isNotEmpty && '${c['name'] ?? ''}'.isNotEmpty) ('${c['key']}', '${c['name']}', c['on'] != false)];
    if (l.isEmpty) return;
    _all = [for (final c in l) (c.$1, c.$2)];
    _on = [for (final c in l) if (c.$3) (c.$1, c.$2)];
    if (_on.isEmpty) _on = _all;
  }

  /// Its name; a key not known here (a new one): the key as a word ("gang_leader" → "Gang leader"); none: ''.
  static String name(String key) {
    for (final c in _all) {
      if (c.$1 == key) return c.$2;
    }
    if (key.isEmpty || key == 'null') return '';
    final w = key.replaceAll('_', ' ').trim();
    return w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1);
  }

  /// (a test) the four again.
  static void reset() => _all = _on = _four;
}
