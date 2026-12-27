/* (3.259.0, 27-12-2026 – his words: "photo kadhle ki app sakr band hote prt chalu hote … as problem konala yeu naye") THE APP WAS CLOSED BY THE PHONE WHILE IT WAS BEING USED – told once to the "Faults of the app"
 * (Session.reportFault), with Android's own reason (ExitKit.kt), so the next such thing is known by its cause, not guessed. Told only when it matters: a crash / "not answering" since the last time asked, or the app
 * ended and was opened again within 3 minutes. A person who closes it, an update, a phone that tidies up an app nobody uses: nothing is told. */
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import 'api.dart' show Keep;

class ExitNote {
  static const _ch = MethodChannel('sl/exit'), _k = 'exit_told';

  /// Android's record (a test puts its own)
  static Future<List> Function() last = () async => Platform.isAndroid ? (await _ch.invokeMethod<List>('last') ?? const []) : const [];
  static bool _done = false;

  /// (tests)
  static void again() => _done = false;

  /// what is to be told of [list] (the newest first) at [now]; '' = nothing
  static ({String msg, String detail}) words(List list, DateTime now, int told) {
    final l = [for (final x in list) if (x is Map) x];
    int at(Map x) => (x['at'] as num?)?.toInt() ?? 0;
    const bad = {'crash', 'native crash', 'not answering', 'did not start', 'too much used'}, quiet = {'closed by the person', 'itself', 'user stopped'};
    final hit = [
      for (final (i, x) in l.indexed)
        if (at(x) > told && now.millisecondsSinceEpoch - at(x) < 3 * 86400000)
          if (bad.contains('${x['why']}') || (i == 0 && !quiet.contains('${x['why']}') && now.millisecondsSinceEpoch - at(x) < 180000)) x
    ];
    if (hit.isEmpty) return (msg: '', detail: '');
    String t(Map x) => DateTime.fromMillisecondsSinceEpoch(at(x)).toString().substring(5, 19);
    return (msg: 'The phone closed the app: ${hit.first['why']}', detail: [for (final x in l) '${t(x)} ${x['why']} · importance ${x['imp']} · status ${x['status']} · ${x['mb']} MB ${'${x['words'] ?? ''}'.isEmpty ? '' : '· ${x['words']}'}'].join('\n') + (l.isEmpty ? '' : '\nphone ${l.first['ram']} MB, free now ${l.first['free']} MB'));
  }

  /// once a start of the app, after the sign-in; [tell] = Session.reportFault
  static Future<void> check(Keep keep, void Function(String msg, String detail) tell, {DateTime? now}) async {
    if (_done) return;
    _done = true;
    try {
      final t = now ?? DateTime.now(), l = await last(), told = int.tryParse(await keep.read(_k) ?? '') ?? 0, w = words(l, t, told);
      await keep.write(_k, '${t.millisecondsSinceEpoch}');
      if (w.msg.isNotEmpty) tell(w.msg, w.detail);
    } catch (_) {/* not known: nothing is told */}
  }
}
