/* (3.225.0, Mechanical update-357 – his words: "over time user fkt time fill krel baki tr auto asel … ha BOQ mi ekdach banwel jo standerd aahe to
 * overtime cha BOQ nahi banwanar … fkt asset master amdhe mi tick krel"; his pick: the rate in Asset Master) THE BILL'S "Overtime" LINE: the app's
 * bill against the web's own (test/fixtures/bill/web_overtime.json – the web's mbMachine run in Mechanical's in-memory harness on made-up cars,
 * no live data; the server's billMachineCalc_ gave the same amounts): hours × the Asset Master rate on a day whose BOQ pays no hour; an old
 * Over time BOQ at its own rate – never both; no rate: not billed, said. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/bill.dart';
import 'package:rcl_mobile/core/lb_print.dart' show lbPrintWork;
import 'package:rcl_mobile/core/log_edit.dart';
import 'package:rcl_mobile/core/session.dart' show otApart;

final fx = jsonDecode(File('test/fixtures/bill/web_overtime.json').readAsStringSync()) as Map<String, dynamic>;
final master = {for (final m in (fx['master'] as List).cast<Map<String, dynamic>>()) '${m['id']}'.toUpperCase(): m};
Map<String, dynamic>? machine(String no) => master[no.toUpperCase()];
const key = '2026-11-01|2026-11-30';
List<Map<String, dynamic>> rowsOf([String? no]) => [for (final r in (((fx['periods'] as Map)[key] as Map)['rows'] as List).cast<Map<String, dynamic>>()) if (no == null || r['no'] == no) r];
Map get extra => ((fx['periods'] as Map)[key] as Map)['extra'] as Map;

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
  /* (3.277.0, Mechanical update-398 – his words with a tractor on Hrs: "ya amchine la extra takayche option ka nahi … asset madhe jr on asel tr extra
   * takaycha option haa aahe all machinery") every way: the overtime apart. The web's own answers (rclerp test/overtime-time.test.js, OT_FIXTURE=…). */
  group('(3.277.0, update-398) a tractor on Hrs / Time / Trip', () {
    final fx2 = jsonDecode(File('test/fixtures/bill/web_overtime_any.json').readAsStringSync()) as Map<String, dynamic>;
    final m2 = ((fx2['master'] as List).first as Map).cast<String, dynamic>(), per = (fx2['periods'] as Map)[key] as Map, rows = (per['rows'] as List).cast<Map<String, dynamic>>();
    test('the bill: the same as the web – 7.5 hr × ₹90 beside the rent', () {
      final c = (fx2['cases'] as List).first as Map, got = mbMachine('${c['no']}', rows, per['extra'] as Map, '${c['from']}', '${c['to']}', (_) => m2, rnd: true);
      expect(differ(got['amount'], c['amount']), '');
      expect(differ(got['lines'], c['lines']), '');
      expect((got['lines'] as List).where((l) => l['ot'] == true).map((l) => l['amount']).single, 675);
    });
    test('the list and the print: its own hours, "+ 3.5 HR OT (19:00 – 22:30)"', () {
      final r = rows.firstWhere((r) => r['date'] == '2026-11-02');
      expect((r['whr'], otApart(r)), (8, 3.5));
      expect(lbPrintWork(r, 'Hrs'), contains('8 <small>HR</small><br><small>+ 3.5 HR OT (19:00 – 22:30)</small>'));
    });
    test('Edit Log Book: "+ Overtime" on a row by Hrs; 8 hr stay; sent with its From – To; its BOQ per hour: not there', () {
      Map<String, dynamic> d() => (jsonDecode(jsonEncode(fx2['edit'])) as Map).cast<String, dynamic>();
      final e = LogEdit(d(), superUser: false, today: '2026-11-30');
      expect((e.rows[0].otOn, e.rows[0].otFrom, e.otCan(e.rows[1]), e.calc().bad, e.calc().chg), (true, '19:00', true, 0, 0));
      expect(e.rows[0].items.containsKey('_otx'), false);
      e.otSet(e.rows[1], true);
      e.type(e.rows[1], 'otFrom', '18:00');
      e.type(e.rows[1], 'otTo', '20:00');
      final c = e.calc();
      expect((c.bad, c.figs[1].total), (0, '8 hr\n+ 2 hr OT'));
      final row = (e.save().body['rows'] as List).firstWhere((r) => r['date'] == '2026-11-03') as Map;
      expect(row['items'], {'_otT': '18:00-20:00'});
      final h = LogEdit(d()..['boqHr'] = {'2026-11-03': true}, superUser: false, today: '2026-11-30');
      expect(h.otCan(h.rows[1]), false);
    });
  });

  for (final c in (fx['cases'] as List).cast<Map<String, dynamic>>()) {
    test('(3.225.0) the bill of ${c['no']}: the same lines, amount and unpaid overtime as the web', () {
      final got = mbMachine('${c['no']}', rowsOf('${c['no']}'), extra, '${c['from']}', '${c['to']}', machine, rnd: true);
      expect(differ(got['amount'], c['amount']), '');
      expect(differ(got['lines'], c['lines']), '');
      expect(differ(got['otNoRate'] ?? 0, c['otNoRate'] ?? 0), '');
    });
  }

  test('(3.225.0) by hand: OTF-1 4 days × ₹1,000 + Overtime 8.25 hr × ₹200 (19:30–22:30, 22:00–02:00, 18:00–19:15); OTF-3 its BOQ\'s ₹150 – no Overtime line', () {
    Map<String, dynamic> b(String no) => mbMachine(no, rowsOf(no), extra, '2026-11-01', '2026-11-30', machine, rnd: true);
    final one = b('OTF-1');
    expect(one['amount'], 4 * 1000 + 8.25 * 200);
    expect((one['lines'] as List).where((l) => l['ot'] == true).single, {'unit': 'Hrs', 'qty': 8.25, 'rate': 200, 'amount': 1650, 'monthly': '', 'note': '', 'item': 'Overtime', 'ot': true});
    final three = b('OTF-3');
    expect(three['amount'], 2 * 1000 + 3.5 * 150);
    expect((three['lines'] as List).any((l) => l['ot'] == true), false, reason: 'never both');
    expect(boqPaysHr({'basis': 'Monthly'}), false);
    expect(boqPaysHr({'basis': 'Per Hour'}), true);
    expect(boqPaysHr({'basis': 'Item-wise', 'items': [{'name': 'Over time', 'basis': 'Per Hour'}]}), true);
  });

  test('(3.225.0) ticked without a rate: not billed – the bill says so in the web\'s words', () {
    final b = <String, dynamic>{'from': '2026-11-01', 'to': '2026-11-30', 'picked': ['OTF-1', 'OTF-2', 'OTF-3'], 'idlePaid': true};
    mbFill(b, BillLogs(rowsOf(), '2026-11-01', '2026-11-30', extra), machine);
    final w = (b['warnings'] as List).join(' | ');
    expect(w, contains('OTF-2: 2.5 hr of overtime in the Log Book – its Overtime rate is not set in Asset Master, so it is not billed. Set the rate (Asset Master → Overtime) and build the bill again.'));
    expect(w, isNot(contains('OTF-1: ')));
  });
}
