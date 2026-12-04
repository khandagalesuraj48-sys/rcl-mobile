/* (Mechanical update-315, 04-12-2026 – his words: "Opening must match Previous Closing … NO REASON = NO SAVE")
 * THE START MUST BE THE CLOSE BEFORE IT. The server decides (the same checks as the web page); the app only shows what it is
 * told and sends the answer back:
 *   · a Start ABOVE the Close before it → the server answers `needReason` (which reading, the previous entry, the difference):
 *     the reason is asked and the save is sent again with `startReason` / `startKind`;
 *   · a later entry whose Start would follow a corrected Close → `needConfirm` / `confirm`: shown, sent again with `moveNext`;
 *   · a Start BELOW it is refused by the server – a reason does not open it.
 * This file holds what needs no screen (tested by test/start_gap_test.dart); the questions are in ui/start_gap_ask.dart. */
import 'format.dart';

/// The words the web and the server say (his brief).
const startGapMsg = 'Opening reading does not match the previous closing reading. Please verify the previous Log Book entry and correct the incorrect reading before proceeding.';

List<Map<String, dynamic>> _maps(dynamic v) => [if (v is List) for (final x in v) if (x is Map) x.cast<String, dynamic>()];

/// The readings whose reason the server asks for: of the answer itself (edit window, grid) or of its rows' errors (a new entry).
List<Map<String, dynamic>> startNeed(Map res) {
  final top = _maps(res['needReason']);
  if (top.isNotEmpty) return top;
  return [
    for (final e in _maps(res['errors']))
      for (final g in _maps(e['needReason'])) {...g, 'row': e['row']},
  ];
}

/// The later entries the server asks to confirm.
List<Map<String, dynamic>> startConfirm(Map res) {
  final one = res['needConfirm'];
  if (one is Map) return [one.cast<String, dynamic>()];
  return [for (final e in _maps(res['errors'])) if (e['confirm'] is Map) (e['confirm'] as Map).cast<String, dynamic>()];
}

String _sign(num v) => '${v > 0 ? '+' : ''}${fmtNum(v)}';

/// (update-316) A Start BELOW the Close before it, as the server names it – of the answer itself or of its rows' errors. It is never saved.
List<Map<String, dynamic>> startLow(Map res) {
  final top = _maps(res['lowStart']);
  if (top.isNotEmpty) return top;
  return [
    for (final e in _maps(res['errors']))
      for (final g in _maps(e['lowStart'])) {...g, 'row': e['row']},
  ];
}

/// The reason typed at an attempt that could not be saved – kept until the reading is put right, offered again.
String startDraft = '';

/// What differs, one line a reading: "Hrs: previous Close 108 (02-06-2026 Full Day) → Start 109 · difference +1 Hrs".
List<String> startGapLines(List<Map<String, dynamic>> need) => [
      for (final g in need)
        '${'${g['no'] ?? ''}'.isEmpty || '${g['date'] ?? ''}'.isEmpty ? '' : '${g['no']} ${showDate('${g['date']}')} – '}${g['w'] ?? ''}: previous Close ${fmtNum(asNum(g['last']))}${'${g['pd'] ?? ''}'.isEmpty ? '' : ' (${showDate('${g['pd']}')} ${g['ps'] ?? ''})'.replaceAll(' )', ')')} → Start ${fmtNum(asNum(g['v']))} · difference ${_sign(asNum(g['diff']) ?? 0)} ${g['w'] ?? ''}',
    ];

/// The later entries that would change: "Start KM of 03-06-2026 Full Day: 100 → 120 (linked to the old Close)".
List<String> moveLines(List<Map<String, dynamic>> conf) => [
      for (final c in conf)
        for (final a in _maps(c['affected']))
          '${'${a['no'] ?? c['no'] ?? ''}'.isEmpty ? '' : '${a['no'] ?? c['no']} – '}${a['name'] ?? 'Start'} of ${showDate('${a['date'] ?? ''}')} ${a['shift'] ?? ''}: ${fmtNum(asNum(a['was']))} → ${fmtNum(asNum(a['now']))} (${a['linked'] == true ? 'linked to the old Close' : 'the new Close passes it'})',
      // (update-316) an entry that is NOT changed, but would no longer follow the reading before it
      for (final c in conf)
        for (final g in _maps(c['gaps']))
          '${'${g['no'] ?? c['no'] ?? ''}'.isEmpty ? '' : '${g['no'] ?? c['no']} – '}Start ${g['name'] ?? ''} ${fmtNum(asNum(g['v']))} of ${showDate('${g['date'] ?? ''}')} ${g['shift'] ?? ''} is not changed, but the reading before it would be ${fmtNum(asNum(g['last']))} (difference ${_sign(asNum(g['diff']) ?? 0)})',
    ];

/// (update-318) Does the confirmation leave a difference on a later entry? Then its reason is asked – "Confirm" alone is not enough.
bool confirmNeedsWhy(List<Map<String, dynamic>> conf) => conf.any((c) => c['needWhy'] == true || _maps(c['gaps']).isNotEmpty);

/// Is the confirmation about a delete? (its title and button say so)
bool confirmIsDelete(List<Map<String, dynamic>> conf) => conf.any((c) => c['del'] == true);

/// A reason is 3 letters or digits (Latin or Devanagari) or more – blanks and dots are not one (the server's own rule).
bool startReasonOk(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9ऀ-ॿ]'), '').length >= 3;

/// A new entry's own look before it is sent (also for an entry kept on the phone without network): the Start typed against the
/// Close the form was opened with. Empty = nothing to ask. A "new meter" entry is never asked.
List<Map<String, dynamic>> startGapOf({required bool newMeter, num? lastKm, num? startKm, num? lastHr, num? startHr, String prevDate = '', String prevShift = ''}) {
  if (newMeter) return const [];
  Map<String, dynamic> one(String w, num last, num v) => {'w': w, 'last': last, 'v': v, 'diff': ((v - last) * 100).round() / 100, 'pd': prevDate, 'ps': prevShift};
  return [
    if (lastKm != null && startKm != null && startKm > lastKm + 0.005) one('KM', lastKm, startKm),
    if (lastHr != null && startHr != null && startHr > lastHr + 0.005) one('Hrs', lastHr, startHr),
  ];
}
