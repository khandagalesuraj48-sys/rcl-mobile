/* (Mechanical update-315) The two questions of "the Start must be the Close before it" – see core/start_gap.dart. */
import 'package:flutter/material.dart' hide Text;
import '../core/start_gap.dart';
import 't.dart';
import 'theme.dart';
import 'widgets.dart';

/// Why is the Start above the Close before it? → { startReason, startKind } – null when the person goes back (nothing is saved).
Future<Map<String, dynamic>?> askStartReason(BuildContext context, List<Map<String, dynamic>> need) async {
  for (var n = 0; n < 5; n++) {
    if (!context.mounted) return null;
    final why = await askNote(
      context,
      'Opening reading does not match',
      body: [
        const Text(startGapMsg, style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        for (final l in startGapLines(need)) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $l', style: const TextStyle(fontSize: 14.5, height: 1.35))),
        const SizedBox(height: 6),
        const Text('If the previous entry\'s Close is wrong, go back and correct it in Edit Log Book. If the machinery really ran in between, write why – the entry is not saved without it.', style: TextStyle(fontSize: 13.5, height: 1.4, color: C.muted)),
      ],
      label: 'Reason (must be written)',
      ok: 'Next',
      neededMsg: 'Write the reason first.',
      max: 200,
    );
    if (why == null) return null;
    final text = why.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (!startReasonOk(text)) {
      if (context.mounted) toast(context, 'Write the reason (3 letters or more).', bad: true);
      continue;
    }
    if (!context.mounted) return null;
    final ext = await ask(context, 'Was it external work?', 'External work = the machinery ran for others, not for this site\'s work. It is shown apart in the Monthly Fuel & Average reading check.\n\nReason: $text', yes: 'External work', no: 'Another reason');
    return {'startReason': text, 'startKind': ext ? 'external' : 'other'};
  }
  return null;
}

/// One save, asked again with what the server needs. [call] sends it; [set] puts the answer into what is sent
/// ({startReason, startKind} with the readings asked, or {moveNext: true}). Null = the person went back – nothing was saved.
Future<Map<String, dynamic>?> startSave(BuildContext context, Future<Map<String, dynamic>> Function() call, void Function(Map<String, dynamic> o, List<Map<String, dynamic>> need) set) async {
  var res = <String, dynamic>{};
  for (var n = 0; n < 4; n++) {
    res = await call();
    if (res['ok'] != false) return res;
    final need = startNeed(res), conf = startConfirm(res);
    if (need.isNotEmpty) {
      if (!context.mounted) return res;
      final a = await askStartReason(context, need);
      if (a == null) return null;
      set(a, need);
      continue;
    }
    if (conf.isNotEmpty) {
      if (!context.mounted) return res;
      final yes = await askLines(context, 'A later entry would change', moveLines(conf),
          note: 'A later entry is never changed by itself. An entry that is approved, in a submitted bill or in a closed period is not changed at all.', yes: 'Confirm and save');
      if (!yes) return null;
      set({'moveNext': true}, const []);
      continue;
    }
    return res;
  }
  return res;
}
