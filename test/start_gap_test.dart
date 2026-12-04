// Mechanical update-315: the Start must be the Close before it – what the app reads from the server's answer and shows.
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/start_gap.dart';

void main() {
  test('a new entry\'s answer: the reason is asked for the row the server names', () {
    final res = {'ok': false, 'errors': [{'row': 1, 'msg': 'x', 'needReason': [{'w': 'Hrs', 'last': 108, 'v': 109, 'diff': 1, 'pd': '2026-06-02', 'ps': 'Full Day'}]}]};
    final need = startNeed(res);
    expect(need.length, 1);
    expect(need.first['row'], 1);
    expect(startGapLines(need), ['Hrs: previous Close 108 (02-06-2026 Full Day) → Start 109 · difference +1 Hrs']);
    expect(startConfirm(res), isEmpty);
  });

  test('the edit window\'s and the grid\'s answer; a later entry to confirm', () {
    expect(startNeed({'ok': false, 'needReason': [{'w': 'KM', 'last': 120, 'v': 125, 'diff': 5, 'pd': '2026-06-02', 'ps': 'Full Day'}]}).single['w'], 'KM');
    final c = startConfirm({'ok': false, 'needConfirm': {'no': 'T-1', 'affected': [{'name': 'Start KM', 'date': '2026-06-03', 'shift': 'Full Day', 'was': 100, 'now': 120, 'linked': true}]}});
    expect(moveLines(c), ['T-1 – Start KM of 03-06-2026 Full Day: 100 → 120 (linked to the old Close)']);
    final e = startConfirm({'ok': false, 'errors': [{'row': 1, 'msg': 'x', 'confirm': {'no': 'T-1', 'affected': [{'name': 'Start KM', 'date': '2026-06-03', 'shift': 'Full Day', 'was': 100, 'now': 120, 'linked': false}]}}]});
    expect(moveLines(e), ['T-1 – Start KM of 03-06-2026 Full Day: 100 → 120 (the new Close passes it)']);
    expect(startNeed({'ok': false, 'errors': [{'row': 2, 'msg': 'Close KM is less'}]}), isEmpty);
    expect(startConfirm({'ok': true}), isEmpty);
  });

  test('a reason: 3 letters or digits, Latin or Devanagari – blanks and dots are not one', () {
    for (final bad in ['', '   ', '..', ' - ', 'ab']) { expect(startReasonOk(bad), false, reason: '"$bad"'); }
    for (final good in ['abc', 'बाहेरचे काम', 'worked 2 days at the crusher', 'a1b']) { expect(startReasonOk(good), true, reason: good); }
  });

  test('the form\'s own look: 100 → 100 nothing, 101 asked, 99 not asked here (the server refuses it), a new meter never', () {
    expect(startGapOf(newMeter: false, lastKm: 100, startKm: 100), isEmpty);
    final g = startGapOf(newMeter: false, lastKm: 100, startKm: 101, lastHr: 50, startHr: 50, prevDate: '2026-06-01', prevShift: 'Day');
    expect(g, [{'w': 'KM', 'last': 100, 'v': 101, 'diff': 1, 'pd': '2026-06-01', 'ps': 'Day'}]);
    expect(startGapOf(newMeter: false, lastKm: 100, startKm: 99), isEmpty);
    expect(startGapOf(newMeter: true, lastKm: 100, startKm: 500), isEmpty);
    expect(startGapOf(newMeter: false, lastKm: null, startKm: 500), isEmpty, reason: 'a first entry has no Close before it');
    expect(startGapOf(newMeter: false, lastKm: 10, startKm: 12, lastHr: 5, startHr: 5.5).map((x) => '${x['w']} ${x['diff']}').toList(), ['KM 2.0', 'Hrs 0.5']);
  });

  test('update-316: a lower Start is named with its difference; a delete and a difference that stays are said in the confirmation', () {
    final low = startLow({'ok': false, 'errors': [{'row': 1, 'msg': 'x', 'lowStart': [{'w': 'KM', 'last': 150, 'v': 149, 'diff': -1, 'pd': '2026-06-02'}]}]});
    expect(startGapLines(low), ['KM: previous Close 150 (02-06-2026) → Start 149 · difference −1 KM']);
    expect(startLow({'ok': false, 'lowStart': [{'w': 'Hrs', 'last': 10, 'v': 9, 'diff': -1, 'pd': '2026-06-01', 'ps': 'Day'}]}).single['w'], 'Hrs');
    final c = startConfirm({'ok': false, 'needConfirm': {'no': 'T-1', 'del': true, 'affected': [{'name': 'Start KM', 'date': '2026-06-03', 'shift': 'Full Day', 'was': 130, 'now': 100, 'linked': true}],
      'gaps': [{'name': 'KM', 'date': '2026-06-05', 'shift': 'Full Day', 'last': 150, 'v': 175, 'diff': 25}]}});
    expect(confirmIsDelete(c), true);
    expect(moveLines(c), ['T-1 – Start KM of 03-06-2026 Full Day: 130 → 100 (linked to the old Close)', 'T-1 – Start KM 175 of 05-06-2026 Full Day is not changed, but the reading before it would be 150 (difference +25)']);
    expect(confirmIsDelete(startConfirm({'ok': false, 'needConfirm': {'affected': []}})), false);
  });

  test('update-317: a move names the machinery and the entry of each difference it would leave', () {
    final need = startNeed({'ok': false, 'errors': [{'row': 1, 'msg': 'x'}], 'needReason': [{'no': 'A-1', 'date': '2026-06-03', 'shift': 'Full Day', 'w': 'KM', 'last': 100, 'v': 130, 'diff': 30, 'pd': '2026-06-01', 'ps': 'Full Day'}]});
    expect(startGapLines(need), ['A-1 03-06-2026 – KM: previous Close 100 (01-06-2026 Full Day) → Start 130 · difference +30 KM']);
  });

  test('update-318: a confirmation that leaves a difference on a later entry asks its reason', () {
    expect(confirmNeedsWhy(startConfirm({'ok': false, 'needConfirm': {'affected': [], 'needWhy': true, 'gaps': [{'name': 'KM', 'date': '2026-06-05', 'shift': 'Full Day', 'last': 150, 'v': 175, 'diff': 25}]}})), true);
    expect(confirmNeedsWhy(startConfirm({'ok': false, 'needConfirm': {'affected': [{'name': 'Start KM', 'date': '2026-06-03', 'shift': 'Full Day', 'was': 100, 'now': 120, 'linked': true}]}})), false);
  });
}
