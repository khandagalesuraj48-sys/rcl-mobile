/* (3.207.0, Mechanical update-329 – his words: "kahi machinery month wise astat day 30 ale tr 30 ani 31 ale tr 31 but kahinch 26 days cha month
 * asto … te mala set krta yaw"; his answers: each line / Monthly item, the month's own days or 26, never more than the Monthly rent)
 * A Monthly rent on a 26-day month: the app's bill against the web's OWN bill code on the same made-up data
 * (test/fixtures/bill/web_26days.json – the web's mbMachine run in the in-memory harness, no live data); the BOQ form keeps and sends
 * "Days in a month"; the Log Book print's payable and daily rate; the bill's warning. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/bill.dart';
import 'package:rcl_mobile/core/lb_print.dart';
import 'package:rcl_mobile/core/masters.dart';

final fx = jsonDecode(File('test/fixtures/bill/web_26days.json').readAsStringSync()) as Map<String, dynamic>;
final master = {for (final m in (fx['master'] as List).cast<Map<String, dynamic>>()) '${m['id']}'.toUpperCase(): m};
Map<String, dynamic>? machine(String no) => master[no.toUpperCase()];
List<Map<String, dynamic>> rowsOf(String key, [String? no]) =>
    [for (final r in (((fx['periods'] as Map)[key] as Map)['rows'] as List).cast<Map<String, dynamic>>()) if (no == null || r['no'] == no) r];
Map extraOf(String key) => ((fx['periods'] as Map)[key] as Map)['extra'] as Map;

/// The first place two JSON values differ ('' = the same): numbers by value (2 = 2.0).
String differ(Object? a, Object? b, [String at = r'$']) {
  if (a is num && b is num) return (a - b).abs() < 0.005 ? '' : '$at: $a ≠ $b';
  if (a is Map && b is Map) {
    for (final k in {...a.keys, ...b.keys}) {
      final d = differ(a[k], b[k], '$at.$k');
      if (d.isNotEmpty) return d;
    }
    return '';
  }
  if (a is List && b is List) {
    if (a.length != b.length) return '$at: ${a.length} items ≠ ${b.length} items (${jsonEncode(a)} ≠ ${jsonEncode(b)})';
    for (var i = 0; i < a.length; i++) {
      final d = differ(a[i], b[i], '$at[$i]');
      if (d.isNotEmpty) return d;
    }
    return '';
  }
  return a == b ? '' : '$at: ${jsonEncode(a)} ≠ ${jsonEncode(b)}';
}

void main() {
  for (final c in (fx['cases'] as List).cast<Map<String, dynamic>>()) {
    test('(3.207.0) the bill of ${c['no']} for ${c['from']} – ${c['to']}: the same lines, amount and months stopped at 26 as the web', () {
      final key = '${c['from']}|${c['to']}';
      final got = mbMachine('${c['no']}', rowsOf(key, '${c['no']}'), extraOf(key), '${c['from']}', '${c['to']}', machine, rnd: true);
      expect(differ(got['amount'], c['amount']), '');
      expect(differ(got['lines'], c['lines']), '');
      expect(differ(got['cut26'], c['cut26']), '', reason: 'only when a month stopped at 26 – else no cut26, as the web');
    });
  }

  test('(3.207.0) October (31 days): 26 paid – MD26-1 20 days at 2,000 + 6 at 3,000 (an amendment from the 21st); MD30-3 (30 / 31) as before', () {
    const key = '2026-10-01|2026-10-31';
    num amt(String no) => mbMachine(no, rowsOf(key, no), extraOf(key), '2026-10-01', '2026-10-31', machine, rnd: true)['amount'] as num;
    expect(amt('MD26-1'), 20 * 2000 + 6 * 3000);
    expect(amt('MD26-2'), 26 * 1000 + 2 * 500);
    expect(amt('MD30-3'), 31000);
  });

  test('(3.207.0) the bill says which month stopped at 26 – the web\'s words', () {
    final b = <String, dynamic>{'from': '2026-10-01', 'to': '2026-10-31', 'picked': ['MD26-1', 'MD26-2', 'MD30-3'], 'idlePaid': true};
    mbFill(b, BillLogs(rowsOf('2026-10-01|2026-10-31'), '2026-10-01', '2026-10-31', extraOf('2026-10-01|2026-10-31')), machine);
    final w = (b['warnings'] as List).join(' | ');
    expect(w, contains('MD26-1: 26-day month – 31 days in Oct 2026, 26 paid (the full Monthly rent)'));
    expect(w, contains('MD26-2 – Monthly rent: 26-day month – 31 days in Oct 2026, 26 paid (the full Monthly rent)'));
    expect(w, isNot(contains('MD30-3: 26')));
  });

  test('(3.207.0) the Log Book print: PAYABLE AMOUNT by the same rule, DAILY RATE ÷ 26 (÷ 31 for a 30 / 31 line)', () {
    const key = '2026-10-01|2026-10-31';
    String sheet(String no) => logBookPrint(rows: rowsOf(key, no), from: '2026-10-01', to: '2026-10-31', head: 'Test', site: 'Test', extra: extraOf(key), machine: machine).html.replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll(RegExp(r'\s+'), ' ');
    final a = sheet('MD26-1'), b = sheet('MD30-3'), c = sheet('MD26-2');
    expect(RegExp(r'PAYABLE AMOUNT ₹ ?58,000\.00').hasMatch(a), isTrue, reason: a.substring(a.indexOf('DAILY RATE')).substring(0, 160));
    expect(a, contains('(÷ 26)'));
    expect(RegExp(r'PAYABLE AMOUNT ₹ ?31,000\.00').hasMatch(b), isTrue);
    expect(b, contains('(÷ 31)'));
    expect(RegExp(r'PAYABLE AMOUNT ₹ ?27,000\.00').hasMatch(c), isTrue);
  });

  test('(3.207.0) the BOQ form keeps and sends "Days in a month" – only on a Monthly line / item; the words say "(26-day month)"', () {
    final l = BoqLine.of({'no': 'MD26-1', 'basis': 'Monthly', 'rate': 52000, 'mdays': 26, 'diesel': 'Company'});
    expect(l.mdays, '26');
    expect(l.toJson()['mdays'], '26');
    expect(l.sameFor('MD26-9').mdays, '26');
    expect(l.termsText, contains('Monthly ₹52000 (26-day month)'));
    expect(BoqLine.of({'no': 'X', 'basis': 'Monthly', 'rate': 31000}).toJson()['mdays'], '', reason: 'a line of before: 30 / 31 – said, so the server takes it as it is');
    final pd = BoqLine.of({'no': 'X', 'basis': 'Per Day', 'rate': 1000, 'mdays': 26});
    expect(pd.toJson()['mdays'], '');
    final iw = BoqLine.of({'no': 'MD26-2', 'basis': 'Item-wise', 'items': [{'name': 'Monthly rent', 'basis': 'Monthly', 'rate': 26000, 'mdays': 26}, {'name': 'Overtime', 'basis': 'Per Hour', 'rate': 500, 'qty': 'typed'}]});
    expect([for (final it in iw.items) it.mdays], ['26', '']);
    expect([for (final it in (iw.toJson()['items'] as List)) (it as Map)['mdays']], ['26', '']);
    expect(iw.items.first.copy().mdays, '26');
    expect(boqLineText({'basis': 'Monthly', 'rate': 52000, 'mdays': 26}), contains('(26-day month)'));
    expect(boqLineText({'basis': 'Monthly', 'rate': 31000}), isNot(contains('26-day')));
    expect(boqLineText({'basis': 'Item-wise', 'items': [{'name': 'Monthly rent', 'basis': 'Monthly', 'rate': 26000, 'mdays': 26}]}), contains('Monthly rent – Monthly ₹26,000 (26-day month)'));
  });
}
