/* (3.242.0, Mechanical update-361 – his briefs "Minimum First Hour Billing" and "IMPORTANT ADDITIONAL REQUIREMENT": a work with a First Hour rate,
 * 1 to 60 minutes in a day = its full first hour, above 60 minutes as before; each machinery its own ON / OFF in Asset Master; "Backend aani Frontend
 * madhe vegveglya Calculation hou naye") THE APP'S BILL AND LOG BOOK PRINT against the web's own: test/fixtures/bill/web_mfh.json – the web's
 * mbMachine and logSheetsBuild run in the page on the local test copy (Mechanical's test/browser/mfh361.js, made-up machinery – no live data; the
 * server's verifyBills found no difference). R361-IW (Item-wise FARANA / HYDRA / JHULA, ON), R361-PH (a line paid per hour, ON), R361-OFF (OFF). */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/assets.dart';
import 'package:rcl_mobile/core/bill.dart';
import 'package:rcl_mobile/core/lb_print.dart';

final fx = jsonDecode(File('test/fixtures/bill/web_mfh.json').readAsStringSync()) as Map<String, dynamic>;
final master = {for (final m in (fx['master'] as List).cast<Map<String, dynamic>>()) '${m['id']}'.toUpperCase(): m};
Map<String, dynamic>? machine(String no) => master[no.toUpperCase()];
List<Map<String, dynamic>> rowsOf(String no) => [for (final r in (fx['rows'] as List).cast<Map<String, dynamic>>()) if (r['no'] == no) jsonDecode(jsonEncode(r)) as Map<String, dynamic>];
Map get extra => jsonDecode(jsonEncode(fx['extra'])) as Map;
Map get bills => fx['bills'] as Map;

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

String diffAt(String a, String b) {
  if (a == b) return '';
  var i = 0;
  while (i < a.length && i < b.length && a[i] == b[i]) {
    i++;
  }
  final s = i > 160 ? i - 160 : 0;
  return 'at $i of ${a.length}/${b.length}:\n app: …${a.substring(s, (i + 160).clamp(0, a.length))}\n web: …${b.substring(s, (i + 160).clamp(0, b.length))}';
}

Map<String, dynamic> bill(String no) => mbMachine(no, rowsOf(no), extra, '${fx['from']}', '${fx['to']}', machine, rnd: true);

void main() {
  for (final no in ['R361-IW', 'R361-PH', 'R361-OFF']) {
    test('(3.242.0) the bill of $no: the same amount, lines, days billed their first hour and ON / OFF as the web', () {
      final got = bill(no), want = bills[no] as Map;
      expect(differ(got['amount'], want['amount']), '');
      expect(differ(got['lines'], want['lines']), '');
      expect(differ(got['minHr'] ?? const [], want['minHr'] ?? const []), '');
      expect(got['mfh'] ?? false, want['mfh']);
    });
  }

  test('(3.242.0) by hand: 1, 30, 50, 59, 60 minutes = ₹2,200; 61 = ₹2,234; 90 = ₹3,050; 120 = ₹3,900; OFF exactly as before; JHULA (a flat rate) and a first slab not of 1 hr untouched', () {
    num money(num q) => q <= 1 ? q * 2200 : 2200 + (q - 1) * 1700;
    final on = [1, 1, 1, 1, 1, 1.02, 1.5, 2], off = [0.02, 0.5, 0.83, 0.98, 1, 1.02, 1.5, 2];
    expect([for (final q in on) money(q)], [2200, 2200, 2200, 2200, 2200, 2234, 3050, 3900]);
    num sum(List<num> qs) => qs.fold<num>(0, (a, q) => a + money(q));
    // + two slots of 20 minutes (₹2,200 once), FARANA 30 + HYDRA 40 minutes typed (₹2,200 + ₹1,700), JHULA 30 minutes (₹750), 30 + 15 minutes in two shifts (₹2,200)
    expect(bill('R361-IW')['amount'], (sum(on) + 2200 + 2200 + 1700 + 750 + 2200 + 2200).round()); // (3.271.0, Mechanical update-386) the 13th has two entries: the first hour for each
    expect(bill('R361-OFF')['amount'], (sum(off) + 0.67 * 2200 + 0.5 * 2200 + 0.67 * 1700 + 750 + 0.75 * 2200).round());
    expect(bill('R361-PH')['amount'], 2200 + 3050 + 2200);
    final fl = (bill('R361-IW')['lines'] as List).cast<Map>().firstWhere((l) => l['item'] == 'FARANA' && '${l['note']}'.startsWith('up to 1 hr'));
    expect([fl['qty'], fl['note'], fl['min']], [12, 'up to 1 hr (another entry the same day: 1 time) (min. 1 hr: 8 times)', 8]);
    expect((bill('R361-OFF')['lines'] as List).cast<Map>().any((l) => l['min'] != null), false);
    expect(bill('R361-OFF').containsKey('mfh'), false, reason: 'OFF: no mark (the server reads none as OFF), as otNoRate');
    // the rule itself – the web's mfhSlabs / mfhHrs, the server's mfhSlabs_ / mfhHrs_
    const fa = [{'upTo': 1, 'rate': 2200}, {'upTo': '', 'rate': 1700}];
    expect([for (final q in [0, 0.02, 0.5, 0.98, 0.999, 1, 1.02, 2]) mfhHrs(true, fa, 'Day', q)], [0, 1, 1, 1, 0.999, 1, 1.02, 2]);
    expect([mfhHrs(false, fa, 'Day', 0.5), mfhHrs(true, fa, 'Period', 0.5), mfhHrs(true, const [{'upTo': 2, 'rate': 2200}, {'upTo': '', 'rate': 1700}], 'Day', 0.5), mfhHrs(true, const [], 'Day', 0.5)], [0.5, 0.5, 0.5, 0.5]);
  });

  final sheets = (fx['sheets'] as Map).cast<String, String>();
  for (final k in sheets.keys) {
    test('(3.242.0) the Log Book print $k: the same sheet as the web\'s (actual, billable, first hour / after it; OFF as before)', () {
      final p = k.split('|'), no = p[0], fm = p[1], billOn = p.length > 2;
      final b = bills['R361-IW'] as Map, off = bills['R361-OFF'] as Map;
      final out = logBookPrint(
        rows: rowsOf(no), from: '${fx['from']}', to: '${fx['to']}', head: '${fx['head']}', site: '${fx['site']}', extra: extra, machine: machine, fmtF: fm, sample: '', dieselRate: 0, idle: const {},
        // a bill made ON, printed with the bill after the machinery was switched OFF – as it was made (lbFig's 'mfh': 1)
        round: billOn, figBy: billOn ? {'R361OFF': {'amount': b['amount'], 'excessAmt': off['excessAmt'] ?? 0, 'mfh': 1, 'fhr': 1}} : null,
      );
      final s = out.html.indexOf('<div class="sheet">') + '<div class="sheet">'.length, e = out.html.lastIndexOf('</div></body>');
      expect(diffAt(out.html.substring(s, e), sheets[k]!), '');
    });
  }

  test('(3.242.0) a bill keeps how it was made: lbFig marks a machinery billed ON ("mfh": 1) – OFF / a bill of before: no mark', () {
    final f = lbFig([
      {'round': true, 'machines': [{'no': 'R361-IW', 'amount': 29234, 'excessAmt': 0, 'mfh': true}, {'no': 'R361-OFF', 'amount': 22623, 'excessAmt': 0, 'mfh': false}, {'no': 'X-1', 'amount': 5, 'excessAmt': 0}]},
    ]);
    expect(f.figBy, {'R361IW': {'amount': 29234, 'excessAmt': 0, 'mfh': 1}, 'R361OFF': {'amount': 22623, 'excessAmt': 0}, 'X1': {'amount': 5, 'excessAmt': 0}});
  });

  test('(3.242.0) Asset Master: the change is shown as Yes / No only when it was sent (changed by hand); Edit selected shows it as Yes / No', () {
    final before = <String, dynamic>{'id': 'R361-IW', 'no': 'R361-IW', 'mfh': false};
    expect(masterChanges(before, {...before, 'mfh': 'Yes'}).where((c) => c.$1 == 'Minimum First Hour Billing').toList(), [('Minimum First Hour Billing', 'No', 'Yes')]);
    expect(masterChanges({...before, 'mfh': true}, {...before, 'mfh': 'No'}).where((c) => c.$1 == 'Minimum First Hour Billing').toList(), [('Minimum First Hour Billing', 'Yes', 'No')]);
    expect(masterChanges({...before, 'mfh': true}, {...before}..remove('mfh')).where((c) => c.$1 == 'Minimum First Hour Billing'), isEmpty, reason: 'not sent: nothing changes');
    expect([meVal({'mfh': true}, 'mfh'), meVal({'mfh': false}, 'mfh'), meVal({}, 'mfh')], ['Yes', 'No', 'No']);
    expect(kMeFields.where((f) => f.key == 'mfh').single.label, 'Minimum First Hour Billing (Yes = ON / No = OFF)');
  });
}
