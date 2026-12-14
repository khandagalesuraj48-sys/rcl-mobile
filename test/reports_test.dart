// (3.2.0) The reports of the web in the app: every report built from the REAL answer of the test server (test/fixtures/reports),
// its tables as the web draws them, the Excel file (a real .xlsx: a zip with a sheet per table) and the PDF; the filters as the web.
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/rdoc.dart';
import 'package:rcl_mobile/core/report_defs.dart';
import 'package:rcl_mobile/core/rprint.dart';
import 'package:rcl_mobile/core/xlsx.dart';
import 'package:rcl_mobile/screens/maintenance.dart' show maintCharged, maintKind, maintKindsOf;
import 'package:rcl_mobile/screens/report_screen.dart';

Map<String, dynamic> fx(String fn) => (jsonDecode(File('test/fixtures/reports/$fn.json').readAsStringSync()) as Map).cast<String, dynamic>();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = [...kDieselReports, kDailyReport, kMonthlyReport, kAvgReport];

  test('every report of the web is here, each from its own server report', () {
    expect(kDieselReports.map((d) => d.key).toList(), ['debit', 'ldebit', 'mcost', 'driver', 'cost', 'purchase', 'ledger', 'watch', 'owner', 'type', 'stock', 'daybook', 'compare', 'tank', 'average']);
    for (final p in ['rdaily', 'rmonthly', 'ravg', 'rp-average', 'rp-ledger', 'rp-stock', 'rp-daybook', 'rp-purchase', 'rp-cost', 'rp-mcost', 'rp-driver', 'rp-owner', 'rp-type', 'rp-compare', 'rp-watch', 'rp-tank', 'rp-debit', 'rp-ldebit']) {
      expect(reportOfPage(p), isNotNull, reason: p);
    }
    expect(reportOfPage('dash'), isNull, reason: 'the Dashboard is its own screen');
  });

  for (final def in all) {
    test('${def.key}: built from the server\'s answer – tables, totals, Excel', () {
      final d = fx(def.fn);
      final doc = def.build(d);
      expect(doc.title, isNotEmpty);
      expect(doc.tables, isNotEmpty);
      for (final tb in doc.tables) {
        for (final r in [...tb.rows, ...tb.foot]) {
          final width = r.cells.fold<int>(0, (s, c) => s + c.span);
          expect(width <= tb.head.length, true, reason: '${def.key} ${tb.sheet}: a line of $width cells under ${tb.head.length} headings');
        }
      }
      final x = reportXlsx(doc, ['Rachana Construction Limited', 'VTR Site – NH 848', doc.title, doc.period]);
      final z = ZipDecoder().decodeBytes(x);
      final names = z.files.map((f) => f.name).toSet();
      expect(names.containsAll(['[Content_Types].xml', 'xl/workbook.xml', 'xl/styles.xml', 'xl/worksheets/sheet1.xml']), true);
      expect(names.where((n) => n.startsWith('xl/worksheets/')).length, doc.tables.length);
      final sheet1 = utf8.decode(z.files.firstWhere((f) => f.name == 'xl/worksheets/sheet1.xml').content as List<int>);
      expect(sheet1, contains(doc.tables.first.head.first.replaceAll('&', '&amp;')));
      expect(sheet1, contains('Rachana Construction Limited'));
    });
  }

  test('(3.90.0, Mechanical update-215) the Maintenance Log Book\'s tyres & batteries – the bill lines that name one, not the puncture (the real answer of the rig)', () {
    String row(RRow r) => r.cells.map((c) => c.text).join('|');
    final doc = kMaintLog.build(fx('maintLog')), tb = doc.tables.firstWhere((t) => t.sheet == 'Tyres and batteries');
    expect(tb.head, ['Sr', 'Date', 'Tyre / Battery', 'Particulars', 'Qty', 'Party / bill', 'Paid (₹)', 'Reading then', 'Run since (km)', 'Age']);
    expect(tb.rows.map(row).toList(), [
      '1|03-11-2026|Tyre|Tyre 10.00-20 MRF (FL)|1 Nos|MRF Tyres Nashik · Bill MRF-215|17,700.00|5,000|320|5 days',
      '2|03-11-2026|Battery|Battery Exide 12V 150AH|1 Nos|MRF Tyres Nashik · Bill MRF-215|7,500.00|5,000|320|5 days',
    ]);
    final log = doc.tables.firstWhere((t) => t.sheet == 'Log Book');
    expect(log.rows.map(row).where((r) => r.contains('Tyre puncture')).length, 1, reason: 'the puncture stays a line of the bill – not a tyre of the list');
  });

  test('(3.89.0, Mechanical update-214) the Driver-wise Report (HO: its fuel ₹) and the cost sheet\'s Maintenance (the real answers of the rig)', () {
    String row(RRow r) => r.cells.map((c) => c.text).join('|');
    final dd = kDieselReports.firstWhere((x) => x.key == 'driver').build(fx('rptDriver'));
    final sum = dd.tables.firstWhere((t) => t.sheet == 'Summary'), det = dd.tables.firstWhere((t) => t.sheet == 'Details');
    expect(sum.head, ['Sr', 'Driver', 'Days', 'Machinery', 'KM', 'Hrs', 'Trips', 'Fills', 'Fuel (Ltr)', 'Fuel (₹)', 'More diesel on'], reason: 'a site on fuel cards: the ₹ of his fills');
    expect(sum.rows.map(row).toList(), ['1|Ramesh Pawar|1|1|480|–|–|2|70|6,650.00|1 machinery', '2|Sunil Jadhav|1|1|300|–|–|2|45|4,725.00|1 machinery']);
    expect(row(sum.foot.single), 'Total – 2 drivers|2||780|–|–|4|115|11,375.00|');
    expect(row(det.rows.first), 'Ramesh Pawar  |  1 day  |  1 machinery');
    expect(row(det.rows[1]), '1|RCL-HO-21|Car|1|480|–|–|2|70 Ltr|6,650.00|6.86 km/L|12 km/L|Bad – 75% more diesel');
    expect(det.rows[1].cells.last.tone, 'bad');
    expect(dd.kpis.map((k) => k.$1).toList(), ['Drivers', 'Days driven', 'KM', 'Hrs', 'Fuel', 'Fuel ₹', 'More diesel']);
    final mc = kDieselReports.firstWhere((x) => x.key == 'mcost').build(fx('rptMachineCost'));
    final tb = mc.tables.single;
    expect(tb.head[9], 'Diesel cost (₹)'); expect(tb.head[10], 'Maintenance (₹)');
    final how = tb.rows.map(row).firstWhere((r) => r.contains('Maintenance 2,440.00'));
    expect(how, contains('Maintenance 2,440.00 (1 bill 1,800.00 + 1 store outward 640.00)'), reason: 'the bill and the RCL Store\'s outward (the debit issue not ours)');
    expect(mc.kpis.map((k) => k.$1).take(4).toList(), ['Machinery', 'Rent', 'Diesel cost', 'Maintenance']);
    expect(mc.kpis[3].$2, '₹2,440.00');
  });

  test('(3.31.7) the Log Book Debit Statement: party by party, each entry, the totals, its Debit Note (the real answer of the server)', () {
    final doc = kDieselReports.firstWhere((x) => x.key == 'ldebit').build(fx('rptLogDebit'));
    final sum = doc.tables.firstWhere((t) => t.sheet == 'Summary'), det = doc.tables.firstWhere((t) => t.sheet == 'Details');
    String row(RRow r) => r.cells.map((c) => c.text).join('|');
    expect(sum.rows.map(row).toList(), ['1|Chalke Enterprises|1|2|100 KM|1|5,500.00', '2|I E Enterprises|1|2|12.5 Hrs|–|13,750.00']);
    expect(row(sum.foot.single), 'Total – 2 parties|2|4|100 KM, 12.5 Hrs|1|19,250.00');
    expect(det.rows.map(row).first, 'Chalke Enterprises  |  1 machinery  |  2 entries');
    expect(row(det.rows[1]), startsWith('1|14-10-2026|Day|MH-25-LD-2169|Tipper|KM|42|KM|Murum carting for Chalke|RCL/'));
    expect(row(det.rows[1]), endsWith('|55.00|2,310.00'));
    expect(doc.kpis.map((k) => k.$2).toList(), ['2', '4', '100 KM, 12.5 Hrs', '₹19,250.00']);
    // the Excel lines of an import, as the web reads them
    final rows = ldImportRows([
      {'line': '2', 'date': '15-10-2026', 'shift': 'Day', 'no': 'MH-25-LD-2169', 'to': 'I E Enterprises', 'rate': '₹ 1,050', '_has': {'date': 0, 'shift': 1, 'no': 2, 'to': 3, 'rate': 4}},
      {'line': '3', 'date': 46310, 'shift': '', 'no': 'MH-25-LD-0210', 'to': '', 'rate': 60, '_has': {'date': 0, 'no': 2, 'rate': 4}},
      {'line': '4', 'date': '2026-10-14', 'shift': 'Night', 'no': 'MH-25-LD-0210', 'to': '  ', 'rate': 61, '_has': {'date': 0, 'shift': 1, 'no': 2, 'to': 3, 'rate': 4}},
    ]);
    expect(rows.first, {'line': '2', 'date': '2026-10-15', 'shift': 'Day', 'no': 'MH-25-LD-2169', 'to': 'I E Enterprises', 'rate': '1050'});
    expect(rows[1].containsKey('to'), false, reason: 'no "Debit to" column: the entry keeps its party');
    expect(rows[1]['shift'], '');
    expect(rows[2].containsKey('to'), false, reason: 'a blank "Debit to" cell: the entry keeps its party (as the web)');
  });

  test('(3.119.0) the Diesel Day Book: each diesel source its own five columns; an entry fills only its source; a transfer two; the day and the period add up (as the web)', () {
    final d = fx('rptDayBook'), def = kDieselReports.firstWhere((x) => x.key == 'daybook'), doc = def.build(d), tb = doc.tables.single;
    expect(def.filters, ['range', 'today']);
    expect(doc.portrait, false);
    expect(tb.head, ['Type', 'ID', 'Who / what', 'Detail', 'Dispenser – Opening', 'Dispenser – Received', 'Dispenser – Transfer', 'Dispenser – Issued', 'Dispenser – Balance', 'VTR Store – Opening', 'VTR Store – Received', 'VTR Store – Transfer', 'VTR Store – Issued', 'VTR Store – Balance', 'Entered by']);
    String line(RRow r) => r.cells.map((c) => c.text).join('|');
    expect(tb.rows.first.kind, RKind.group);
    expect(tb.rows.first.cells.single.text, '10-02-2026 · Tuesday');
    expect(line(tb.rows[1]).startsWith('Inward|IN-000001|Test Pump → Dispenser|Bill DB1 · Rate 90|0|1,000|||1,000||||||'), true, reason: line(tb.rows[1]));
    expect(line(tb.rows[2]).startsWith('Transfer|TR-000001|Dispenser → VTR Store|Day|1,000||−300||700|0||+300||300|'), true, reason: line(tb.rows[2]));
    final day1 = tb.rows.firstWhere((r) => r.kind == RKind.sub);
    expect(line(day1), 'Total of 10-02-2026|0|1,000|−300|150|550|0||+300|120|180|');
    expect(line(tb.foot.single), 'Whole period 10-02-2026 to 12-02-2026|0|1,000|−300|230|470|0||+300|120|180|');
    expect(tb.rows.where((r) => r.kind == RKind.group).length, 2, reason: 'only the days with an entry');
    expect(doc.kpis, [('Inward', '1,000'), ('Transfer', '300'), ('Issued', '350')]);
    final p = ReportPick()..start('2026-10-16', ['Dispenser', 'VTR Store'], def);
    expect([p.from, p.to], ['2026-10-16', '2026-10-16'], reason: 'it opens on today');
  });

  test('the Stock Register: opening, every movement with its balance, the closing (as the web)', () {
    final d = fx('rptStock'), doc = kDieselReports.firstWhere((x) => x.key == 'stock').build(d);
    final tb = doc.tables.single;
    expect(tb.head, ['Sr', 'Date', 'Shift', 'Ref. ID', 'Particulars', 'In (Ltr)', 'Out (Ltr)', 'Balance (Ltr)']);
    expect(tb.rows.first.cells[4].text, 'Opening balance');
    expect(tb.rows.length, (d['rows'] as List).length + 1);
    expect(tb.foot.single.cells.first.text, startsWith('Total  |  Closing balance on'));
    expect(doc.kpis.map((k) => k.$1).toList(), ['Opening', 'In', 'Out', 'Closing']);
  });

  test('the web\'s numbers: 12,34,567.5 · money 2 decimals · – for nothing · +% ', () {
    expect(fmt(1234567.5), '12,34,567.5');
    expect(money(1387.5), '1,387.50');
    expect(z(0), '–');
    expect(pct(12.5), '+12.5%');
    expect(dmy('2026-10-16'), '16-10-2026');
  });

  test('the filters as the web: dates needed, an ownership, a machinery', () {
    final p = ReportPick()..start('2026-10-16', ['Dispenser', 'VTR Store'], kDieselReports.firstWhere((x) => x.key == 'stock'));
    expect([p.from, p.to, p.monthA, p.monthB, p.location], ['2026-10-01', '2026-10-16', '2026-09', '2026-10', 'Dispenser']);
    final cost = kDieselReports.firstWhere((x) => x.key == 'cost');
    expect(reportFilters(cost, p), {'from': '2026-10-01', 'to': '2026-10-16', 'rateMode': 'last', 'fixedRate': '', 'ownerships': kOwns});
    p.owns.clear();
    expect(() => reportFilters(cost, p), throwsA(isA<ArgumentError>().having((e) => e.message, 'message', 'Tick at least one Ownership.')));
    final ledger = kDieselReports.firstWhere((x) => x.key == 'ledger');
    expect(() => reportFilters(ledger, ReportPick()..start('2026-10-16', [], ledger)), throwsA(isA<ArgumentError>().having((e) => e.message, 'message', 'Pick a machinery from Master.')));
    // (3.31.7) the Log Book Debit Statement: a party and one machinery – both may be blank (all)
    final ld = kDieselReports.firstWhere((x) => x.key == 'ldebit');
    final lp = ReportPick()..start('2026-10-16', [], ld);
    expect(reportFilters(ld, lp), {'from': '2026-10-01', 'to': '2026-10-16', 'party': '', 'no': ''});
    lp
      ..party = ' Chalke Enterprises '
      ..no = 'MH-25-LD-2169';
    expect(reportFilters(ld, lp), {'from': '2026-10-01', 'to': '2026-10-16', 'party': 'Chalke Enterprises', 'no': 'MH-25-LD-2169'});
    final m = ReportPick()..start('2026-10-16', [], kAvgReport);
    expect(reportFilters(kAvgReport, m)['withReadings'], true);
    expect(reportFilters(kMonthlyReport, m)['withReadings'], false);
  });

  test('the print: A4 as the web (landscape for the wide ones), the company on top, every table, the signatures', () {
    final doc = kAvgReport.build(fx('getMonthlyAvgReport'));
    final h = reportHtml(doc, company: 'Sketchline Industries', site: 'VTR Site – NH 848', printed: '16-10-2026 16:16');
    expect(h, contains('size:A4 landscape'));
    expect(h, contains('<h1>SKETCHLINE INDUSTRIES</h1>'));
    expect(h, contains('<th>Total diesel (Ltr)</th>'));
    expect(h, contains('Prepared by'));
    expect(reportHtml(kDailyReport.build(fx('getDailyInwardIssueReport')), company: 'Rachana Construction Limited', site: '', printed: ''), contains('size:A4 portrait'));
  });

  test('(3.211.0, Mechanical update-336) the print: the heading – the name, the site, the title, the dates – at the top of EVERY page (the head of a table around the page); a row never cut over two pages', () {
    final h = reportHtml(kAvgReport.build(fx('getMonthlyAvgReport')), company: 'Sketchline Industries', site: 'VTR Site – NH 848', printed: '16-10-2026 16:16');
    expect(h, contains('<body><table class="pg"><thead><tr><td><div class="h">'));
    expect(h.indexOf('<h1>SKETCHLINE INDUSTRIES</h1>') < h.indexOf('</td></tr></thead><tbody><tr><td>'), true, reason: 'the heading in the head');
    expect(h.indexOf('</td></tr></thead><tbody><tr><td>') < h.indexOf('<th>Total diesel (Ltr)</th>'), true, reason: 'the tables in the body');
    expect(h, endsWith('</div></td></tr></tbody></table></body></html>'));
    expect(h, contains('thead{display:table-header-group}tr{break-inside:avoid;page-break-inside:avoid}'));
    expect(h, contains('table.pg>tbody>tr{break-inside:auto;page-break-inside:auto}'));
  });

  test('(3.38.0 – Mechanical update-159) the daily report at 18B: a "Received from" and a "Sent to" column for EACH other stock point', () {
    const cp = 'CAMP PUMP', ze = 'DISPENSER - MH12ZE-1739', wj = 'DISPENSER - MH12WJ-1381';
    final doc = kDailyReport.build(<String, dynamic>{
      'company': 'Rachana Construction Limited', 'from': '2026-10-25', 'to': '2026-10-25', 'location': wj, 'byLocation': true, 'otherLocations': [cp, ze], 'groups': ['Own', 'Rental', 'Debit'],
      'rows': [
        {'date': '2026-10-25', 'opening': 0, 'inward': 0, 'tin': 1800, 'tout': 0, 'tinBy': {cp: 1500, ze: 300}, 'toutBy': {}, 'issue': {'Own': 150}, 'issued': 150, 'closing': 1650},
      ],
      'totals': {'opening': 0, 'inward': 0, 'tin': 1800, 'tout': 0, 'tinBy': {cp: 1500, ze: 300}, 'toutBy': {}, 'issued': 150, 'issue': {'Own': 150}, 'closing': 1650},
      'generated': '25-10-2026 13:00',
    });
    final t = doc.blocks.whereType<RTable>().single;
    expect(t.head.sublist(0, 7), ['Date', 'Opening stock', 'Inward (pump)', 'Received from $cp', 'Received from $ze', 'Sent to $cp', 'Sent to $ze']);
    expect(t.head.any((h) => h.contains(' / ')), false, reason: 'never "A / B" together');
    expect(t.rows.single.cells.sublist(3, 7).map((c) => c.text).toList(), ['1,500', '300', '–', '–']);
    expect(t.foot.single.cells.sublist(3, 7).map((c) => c.text).toList(), ['1,500', '300', '0', '0']);
    expect(doc.meta, contains('+ Received 1,800 − Sent 0 − Issued 150 = Closing 1,650'));
    // a server before update-159 (no tinBy): one column for the other places together, as the app showed before
    final old = kDailyReport.build(<String, dynamic>{'from': '2026-10-25', 'to': '2026-10-25', 'location': wj, 'byLocation': true, 'otherLocations': [cp, ze], 'groups': ['Own'],
      'rows': [{'date': '2026-10-25', 'opening': 0, 'inward': 0, 'tin': 1800, 'tout': 0, 'issue': {}, 'issued': 0, 'closing': 1800}], 'totals': {'opening': 0, 'inward': 0, 'tin': 1800, 'tout': 0, 'issued': 0, 'issue': {}, 'closing': 1800}});
    final ot = old.blocks.whereType<RTable>().single;
    expect(ot.head.sublist(3, 5), ['Received from $cp / $ze', 'Sent to $cp / $ze']);
    expect(ot.rows.single.cells[3].text, '1,800');
    // all locations: no transfer columns, as before
    expect(kDailyReport.build(fx('getDailyInwardIssueReport')).blocks.whereType<RTable>().single.head.sublist(0, 4), ['Date', 'Opening stock', 'Inward (pump)', 'Issued – Own']);
  });

  test('(3.44.0, Mechanical update-163) a report of one fuel in its words – the screen, the print and Excel (fuelDoc); Diesel as it is', () {
    final d = RDoc(title: 'Diesel Cost Report', meta: 'Rate of the day', kpis: [('Total diesel', '240 Ltr')], blocks: [
      RTable(sheet: 'Diesel', head: ['Machinery', 'Diesel (Ltr)'], rows: [const RRow([RCell('MH-12-HO-2163'), RCell('8', n: true, value: 8)])], foot: [const RRow([RCell('Total diesel'), RCell('8', n: true)])]),
      const RNote('Every diesel issue of the dates.'),
    ]);
    expect(identical(fuelDoc(d, 'Diesel'), d), true);
    final c = fuelDoc(d, 'CNG');
    expect([c.title, c.kpis.single, c.tables.single.head, c.tables.single.foot.single.cells.first.text, (c.blocks.last as RNote).text],
        ['CNG Cost Report', ('Total CNG', '240 kg'), ['Machinery', 'CNG (kg)'], 'Total CNG', 'Every CNG issue of the dates.']);
    expect(c.tables.single.rows.single.cells.last.value, 8, reason: 'the numbers stay as they are');
    expect(fuelDoc(d, 'Petrol').title, 'Petrol Cost Report');
  });

  // (3.52.0, Mechanical update-172) a bill of before with its taxes as lines of their own: no GST row in the log book – each tax on the
  // bill's items (by its %, else in their proportion), the name of a line without its kind (Paid by is its column)
  test('the Maintenance Log Book: a bill of before – its CGST / SGST lines on its items, no GST row; a line\'s name without its kind', () {
    final b = <Map<String, dynamic>>[
      {'work': 'Filter – engine oil element', 'type': 'Service Plan', 'qty': 1, 'rate': 1966.56, 'amount': 0},
      {'work': 'Fluid – diesel exhaust', 'type': 'Paid', 'qty': 1, 'rate': 5610.42, 'amount': 5610.42},
      {'work': 'Battery – additional, L', 'type': 'Paid', 'qty': 1, 'rate': 724.59, 'amount': 724.59},
      {'work': 'CGST @ 9%', 'type': 'Paid', 'amount': 570.15}, {'work': 'SGST @ 9%', 'type': 'Paid', 'amount': 570.15},
      {'work': 'Adjustment', 'type': 'Paid', 'amount': -0.31},
    ];
    final s = maintSpread(b);
    expect([for (final l in s) l['work']], ['Filter – engine oil element', 'Fluid – diesel exhaust', 'Battery – additional, L', 'Adjustment']);
    expect([s[1]['tax'], s[2]['tax'], s[1]['taxRate']], [{'c': 504.94, 's': 504.94, 'i': 0}, {'c': 65.21, 's': 65.21, 'i': 0}, 18]);
    // a tax that does not fit its %: in the items' proportion; "GST 18%": half CGST, half SGST; IGST: the GST column; as saved: two rates, a cess
    expect([for (final l in maintSpread([{'work': 'A', 'amount': 1000}, {'work': 'B', 'amount': 333}, {'work': 'CGST 9%', 'amount': 60}, {'work': 'SGST 9%', 'amount': 60}])) l['tax']],
        [{'c': 45.01, 's': 45.01, 'i': 0}, {'c': 14.99, 's': 14.99, 'i': 0}]);
    expect([for (final l in maintSpread([{'work': 'Engine oil', 'amount': 1200}, {'work': 'Labour', 'amount': 500}, {'work': 'GST 18%', 'amount': 306}])) l['tax']],
        [{'c': 108, 's': 108, 'i': 0}, {'c': 45, 's': 45, 'i': 0}]);
    expect(maintSpread([{'work': 'Tyre', 'amount': 10000}, {'work': 'IGST 28%', 'amount': 2800}]).single['tax'], {'c': 0, 's': 0, 'i': 2800});
    expect(maintSpread([{'work': 'Oil', 'amount': 1000}, {'work': 'CGST 9%', 'amount': 90}, {'work': 'CGST 14%', 'amount': 28}]).length, 3);
    expect(maintSpread([{'work': 'Oil', 'amount': 1000}, {'work': 'Cess 1%', 'amount': 10}]).length, 2);
    // the log book of that bill: 4 rows, CGST 9% / SGST 9% in the heading, each item its part; the Total as the bill
    final doc = kMaintLog.build({'title': 'Maintenance Log Book – DD-01-G-0169', 'from': '2025-08-01', 'to': '2026-10-27', 'machine': {'id': 'DD-01-G-0169', 'meter': 'KM'}, 'card': false,
      'lines': [{'date': '2025-09-12', 'kind': 'Maintenance', 'garage': 'Navnit Motors Pvt Ltd', 'billNo': 'S2526NMM2-04590', 'km': 13153, 'service': true, 'amount': 7475, 'lines': b}],
      'total': {'maint': {'amount': 7475, 'bills': 1, 'billTotal': 7475, 'insurance': 0, 'free': 1966.56}, 'byWork': []}});
    final t = doc.tables.first;
    expect(t.head, ['Sr No', 'Date', 'Party Name', 'Current Reading', 'Particulars', 'Qty', 'Uom', 'Basic Rate', 'Amount', 'CGST 9%', 'SGST 9%', 'GST 18%', 'Amount With GST', 'Paid by', 'Insurance claim', 'Service', 'Total']);
    expect([for (final r in t.rows) r.cells[4].text], ['Filter – engine oil element', 'Fluid – diesel exhaust', 'Battery – additional, L', 'Adjustment'], reason: 'no CGST / SGST row; no "(Service Plan)" after the name');
    expect([for (final c in t.rows[1].cells.sublist(8)) c.text], ['5,610.42', '504.94', '504.94', '1,009.88', '6,620.30', 'RCL', 'No', 'Yes', '6,620.30']);
    expect([for (final c in t.rows[0].cells.sublist(12, 14)) c.text], ['0.00', 'Service Plan']);
    expect([for (final c in t.foot.first.cells) c.text], ['Total – 1 bill(s)', '6,334.70', '570.15', '570.15', '1,140.30', '7,475.00', '', '', '', '7,475.00']);
  });

  test('(3.210.0, Mechanical update-334) the Store\'s outward register in the log book: a line of kind Store – no rate in the register – its amounts blank, never "FOC" or 0.00; Paid by "Store"', () {
    final doc = kMaintLog.build({'title': 'Maintenance Log Book – MH-12-XQ-4101', 'from': '2026-11-01', 'to': '2026-11-30', 'machine': {'id': 'MH-12-XQ-4101', 'meter': 'KM'}, 'card': false,
      'lines': [
        {'date': '2026-11-10', 'kind': 'Maintenance', 'garage': 'Made-up Garage', 'billNo': 'G-1', 'amount': 500, 'lines': [{'work': 'Labour', 'type': 'Paid', 'amount': 500}]},
        {'date': '2026-11-17', 'kind': 'Maintenance', 'garage': 'RCL Store', 'billNo': 'Outward 905', 'km': 1500, 'amount': 0, 'lines': [{'work': 'AD Blue', 'type': 'Store', 'amount': 0, 'qty': 20, 'uom': 'Ltr'}]},
      ],
      'total': {'maint': {'amount': 500, 'bills': 2, 'billTotal': 500, 'insurance': 0, 'free': 0}, 'byWork': []}});
    final t = doc.tables.first;
    final sto = t.rows.firstWhere((r) => r.cells[4].text == 'AD Blue').cells, h = t.head;
    String at(String k) => sto[h.indexOf(k)].text;
    expect([at('Party Name'), at('Qty'), at('Uom'), at('Basic Rate'), at('Amount'), at('Amount With GST'), at('Paid by'), at('Total')], ['RCL Store · Bill Outward 905', '20', 'Ltr', '', '', '', 'Store', '']);
    expect(t.foot.first.cells.last.text, '500.00', reason: 'the totals as before – the Store line adds nothing');
    // a bill of the import opened to be changed: its line keeps "Store" (never turned into "RCL"); a new line is not offered it
    expect([maintKind('Store'), maintKind('FOC'), maintKind(null), maintKind('Something')], ['Store', 'FOC', 'Paid', 'Paid']);
    expect(maintKindsOf('Store').last, 'Store');
    expect(maintKindsOf('Paid').contains('Store'), false);
    expect(maintCharged('Store'), false);
  });
}
