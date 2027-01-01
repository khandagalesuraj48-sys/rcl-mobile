// (3.276.0, Mechanical update-397) the diesel average on the diesel USED – the app's tankUse against the web's / server's own answers (fixture made by rclerp test/actual-average.test.js),
// and the Log Book sheet: his example 1.47 → 1.81, a bill submitted before exactly as it was. Made-up machinery.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/dash.dart';
import 'package:rcl_mobile/core/lb_print.dart';
import 'package:rcl_mobile/core/report_defs.dart';

void main() {
  test('tankUse = the web\'s and the server\'s', () {
    final l = jsonDecode(File('test/fixtures/bill/web_avg.json').readAsStringSync()) as List;
    expect(l.length, greaterThan(8));
    for (final f in l.cast<Map>()) {
      final u = tankUse(f['x'] as Map?, f['issued'] as num, f['debit'] as num, f['run'] as num), o = f['out'] as Map;
      expect([u.kind, u.open, u.openKnown, u.close ?? '', u.issued, u.debit, u.run, u.used, u.bad], [o['kind'], o['open'], o['openKnown'], o['close'], o['issued'], o['debit'], o['run'], o['used'], o['bad']], reason: '$f');
      expect(tankUseCalc(u), f['calc']);
    }
    expect(runLitres('Start gap – KM +20 (Close 10 of 01-10-2026 Day → Start 30) – reason: other site – debit 10 L (20 km ÷ 2)'), 10);
    expect(runLitres('New meter – changed'), 0);
  });

  final cell = RegExp(r'<th>DIESEL MONTHLY AVERAGE</th><td>(.*?)</td>');
  List<String> cells(List<Map<String, dynamic>> rows, List master, Map extra, String from, String to) {
    final ms = {for (final m in master.cast<Map<String, dynamic>>()) '${m['id']}'.toUpperCase(): m};
    final h = logBookPrint(rows: rows, from: from, to: to, head: 'T', site: 'T', extra: extra, machine: (no) => ms[no.toUpperCase()]).html;
    return [for (final x in cell.allMatches(h)) x[1]!];
  }

  List<Map<String, dynamic>> rowsOf(List l) => [for (final r in l) (r as Map).cast<String, dynamic>()];

  test('the average on the Log Book sheet, word for word as the web: opening / closing known or not; no avgChecks (a bill submitted before) as it was', () {
    final want = jsonDecode(File('test/fixtures/bill/web_avg_sheets.json').readAsStringSync()) as List;
    final files = {for (final f in ['web_round.json', 'web_tank.json']) f: {for (final c in (jsonDecode(File('test/fixtures/bill/$f').readAsStringSync())['cases'] as List).cast<Map>()) c['name']: c}};
    for (final w in want.cast<Map>()) {
      final c = files[w['file']]![w['name']]!, a = c['args'] as Map, master = c['master'] as List, extra = {...(c['extra'] as Map)};
      if (w['x'] != null) extra['avgChecks'] = {for (final m in master) '${m['id']}'.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), ''): w['x']};
      expect(cells(rowsOf(c['rows'] as List), master, extra, '${a['from']}', '${a['to']}'), w['cells'], reason: '${w['name']} – ${w['way']}');
    }
    expect(want.length, greaterThan(20));
  });

  test('no tank check = "Estimated – Unverified": its own part and card, never under Good / Very good; the Dashboard never says OK for it', () {
    final d = jsonDecode(File('test/fixtures/reports/avg359.json').readAsStringSync()) as Map<String, dynamic>;
    final rows = [for (final g in d['groups'] as List) ...((g as Map)['rows'] as List).cast<Map>()];
    for (final r in rows.where((r) => r['statusCode'] == 'ok' || r['statusCode'] == 'less')) {
      r.addAll(<String, dynamic>{'estCode': r['statusCode'], 'statusCode': 'est', 'status': 'Estimated – Unverified', 'avgKind': 'est', 'avgNote': 'Estimated – Actual Tank Check Not Available – 25 L issued'});
    }
    final a = monthlyDoc(d, true);
    String kpi(String k) => '${a.kpis[a.kpiKeys.indexOf(k)].$2}';
    expect([kpi('good'), kpi('est'), a.kpis.length], ['0', '2', a.kpiKeys.length]);
    final e = monthlyDoc(d, true, sel: 'est');
    expect(e.shown, startsWith('Showing Estimated – Unverified'));
    expect(e.share!.text, allOf(contains('*Estimated – Unverified (no tank check) – 2*'), contains('(estimated)'), isNot(contains('Very good'))));
    expect(e.share!.file, startsWith('Diesel_Average_Estimated_'));
    Map<String, dynamic> m(String flag, num pct, num extra) => {'avgFlag': flag, 'extraPct': pct, 'extra': extra};
    expect([lbDieselWord(m('est', -20, -30)), lbDieselWord(m('est', 34, 60)), lbDieselWord(m('invalid', 0, 0)), lbDieselWord(m('', 34, 60)), lbDieselWord(m('', -5, -3))],
        ['Estimated – Unverified', 'Estimated – Unverified (+34%)', 'Check reading – Invalid data', 'High +34%', 'OK']);
  });
}
