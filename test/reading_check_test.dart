// Mechanical update-313 / 314: Monthly Diesel & Average – the Total is the meter's; a reading to be looked at is said under it,
// and a "Reading check" table says where (the web's lines, word for word).
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/report_defs.dart';
import 'package:rcl_mobile/core/rdoc.dart';

void main() {
  final recon = {
    'unit': 'Hrs', 'open': 5807.41, 'close': 6136.45, 'total': 329.04, 'rec': 323.04, 'diff': 6, 'unex': 6, 'ext': 0, 'told': 0, 'missing': '', 'manual': [], 'notes': [],
    'gaps': [
      {'prevDate': '2026-11-07', 'prevShift': 'Day', 'prevClose': 5873.3, 'nextDate': '2026-11-10', 'nextShift': 'Day', 'nextOpen': 5879.3, 'diff': 6, 'newMeter': false, 'by': '', 'noEntry': [],
        'between': [{'date': '2026-11-08', 'shift': 'Day', 'what': 'Holiday'}, {'date': '2026-11-09', 'shift': 'Day', 'what': 'Holiday'}]},
    ],
  };
  Map<String, dynamic> row(Map<String, dynamic> x) => {'id': 'DG-1', 'name': 'DG', 'type': 'DG', 'owner': 'RCL', 'unit': 'Hrs', 'oHr': 5807.41, 'cHr': 6136.45, 'tHr': 329.04, 'oKm': '', 'cKm': '', 'tKm': '', 'oDate': '2026-11-01', 'cDate': '2026-11-30', 'days': [0, 0], 'total': 2720, 'actual': '8.27 L/hr', 'standard': '10 L/hr', 'status': 'Very good – 17% less diesel', 'statusCode': 'less', ...x};
  Map<String, dynamic> doc(List<Map<String, dynamic>> rows) => {'days': [{'d': 1, 'dow': 'Su'}, {'d': 2, 'dow': 'Mo'}], 'groups': [{'ownership': 'Own', 'rows': rows, 'dayTotals': [0, 0], 'total': 2720}], 'dayTotals': [0, 0], 'total': 2720, 'machines': rows.length, 'monthName': 'November 2026', 'from': '2026-11-01', 'to': '2026-11-30', 'filters': {}};

  test('the lines of the real case – as on the web', () {
    expect(readingCheckLines({'recon': [recon]}), [
      'Hrs – Opening 5,807.41 · Closing 6,136.45 · Meter total (Closing − Opening) 329.04 Hrs · Log Book work 323.04 Hrs · Difference +6 Hrs · Unexplained +6 Hrs',
      'Previous Close: 07-11-2026 Day — 5,873.3 Hrs',
      'In between: 08-11-2026 Day — Holiday ; 09-11-2026 Day — Holiday',
      'Next Start: 10-11-2026 Day — 5,879.3 Hrs',
      'Difference: +6 Hrs — Reading mismatch — verification required',
    ]);
  });

  test('the report: the mark under the Total and the "Reading check" table; a report of before (no mark) is as it was', () {
    final d = monthlyDoc(doc([row({'mm': 'verify', 'mmText': '+6 Hrs', 'recon': [recon]}), row({'id': 'OK-1'})]), true);
    final t = d.blocks.whereType<RTable>().toList();
    expect(t.length, 2);
    expect(t[0].rows[1].cells[6].text, contains('329.04'));
    expect(t[0].rows[1].cells[6].text, contains('⚠ +6 Hrs'));
    expect(t[0].rows[2].cells[6].text.contains('⚠'), false);
    expect(t[1].sheet, 'Reading check');
    expect(t[1].rows.length, 1);
    expect(t[1].rows[0].cells[2].text, contains('Previous Close: 07-11-2026'));
    // no reading: "–" with the words; no mark anywhere: one table, as before
    final m = monthlyDoc(doc([row({'tHr': '', 'mm': 'verify', 'mmText': 'Reading missing', 'recon': const []})]), true).blocks.whereType<RTable>().first;
    expect(m.rows[1].cells[6].text, '–\n⚠ Reading missing');
    expect(monthlyDoc(doc([row({})]), true).blocks.whereType<RTable>().length, 1);
    expect(monthlyDoc(doc([row({'mm': 'verify', 'mmText': 'x', 'recon': [recon]})]), false).blocks.whereType<RTable>().length, 1, reason: 'Monthly Diesel Issue has no readings');
  });

  test('update-315: a step with its reason – external work, another reason and unexplained are said apart; the site-only average', () {
    final k = {
      'unit': 'Hrs', 'open': 0, 'close': 30, 'total': 30, 'rec': 20, 'diff': 10, 'ext': 6, 'told': 1, 'unex': 3, 'missing': '', 'manual': [], 'notes': [],
      'gaps': [
        {'prevDate': '2026-06-01', 'prevShift': 'Full Day', 'prevClose': 10, 'nextDate': '2026-06-02', 'nextShift': 'Full Day', 'nextOpen': 16, 'diff': 6, 'newMeter': false, 'by': '', 'noEntry': [], 'between': [], 'reason': 'worked at the neighbour plant', 'external': true},
        {'prevDate': '2026-06-02', 'prevShift': 'Full Day', 'prevClose': 20, 'nextDate': '2026-06-03', 'nextShift': 'Full Day', 'nextOpen': 21, 'diff': 1, 'newMeter': false, 'by': '', 'noEntry': [], 'between': [], 'reason': 'engine tested', 'external': false},
      ],
    };
    final l = readingCheckLines({'recon': [k], 'siteAvg': '5 L/hr', 'actual': '3.33 L/hr'});
    expect(l.first, 'Hrs – Opening 0 · Closing 30 · Meter total (Closing − Opening) 30 Hrs · Log Book work 20 Hrs · Difference +10 Hrs · Declared external work +6 Hrs · With another reason +1 Hrs · Unexplained +3 Hrs');
    expect(l, containsAll(['Difference: +6 Hrs — external work (declared – not this site\'s work)', 'Reason: worked at the neighbour plant', 'Difference: +1 Hrs — reason written', 'Reason: engine tested']));
    expect(l.last, 'Average on the meter\'s total: 3.33 L/hr · Site-only average (this site\'s recorded work, declared external work left out): 5 L/hr — bills and debits are not changed by either');
  });
}
