/* (3.5.0) The Dashboard's and Tank Check's rules as the web works them out – from the real answers of the test server
 * (test/fixtures/dash: getDashboard, getStockLedger, logDashboard, pendingLog …; user names replaced). */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/dash.dart';
import 'package:rcl_mobile/screens/tank_check.dart' show tankFound, tankDiff;

dynamic fx(String n) => jsonDecode(File('test/fixtures/dash/$n.json').readAsStringSync());
Map<String, dynamic> mfx(String n) => (fx(n) as Map).cast<String, dynamic>();

void main() {
  test('The dates: the quick ranges, which one is on, the words', () {
    expect(dashRange('today', '2026-10-16'), ('2026-10-16', '2026-10-16'));
    expect(dashRange('yesterday', '2026-10-01'), ('2026-09-30', '2026-09-30'));
    expect(dashRange('month', '2026-10-16'), ('2026-10-01', '2026-10-16'));
    expect(dashRange('lastmonth', '2026-01-10'), ('2025-12-01', '2025-12-31'));
    expect(dashRange('all', '2026-10-16'), ('', ''));
    expect(dashWhich('2026-10-01', '2026-10-16', '2026-10-16'), 'month');
    expect(dashWhich('2026-10-02', '2026-10-16', '2026-10-16'), '');
    expect(rangeText('', ''), 'All dates');
    expect(rangeText('2026-10-01', '2026-10-01'), '01-10-2026');
    expect(rangeText('2026-10-01', ''), 'From 01-10-2026');
    expect(lbRange('7', '2026-10-16'), ('2026-10-10', '2026-10-16'));
  });

  test('The stock of each place and combined – each adds up (Opening + Received − Sent − Issued = Closing)', () {
    final d = mfx('getDashboard');
    final cards = locationCards(mapsOf(d['locations']), '2026-10-01', '2026-10-16', ['Dispenser', 'VTR Store']);
    expect(cards.map((c) => c.title), ['Combined – all locations', 'Dispenser', 'VTR Store']);
    expect(cards.every((c) => c.ok), true);
    expect(cards.first.lines.first, ('Opening stock on 01-10-2026', 19895, ''));
    expect(cards.first.lines[3], ('= Closing stock on 16-10-2026', 20014, 'tot'));
    expect(cards.first.lines.last.$1, startsWith('Moved Dispenser ↔ VTR Store'));
    expect(cards[1].lines[2].$1, '+ Received from VTR Store');
    final bad = locationCards([{'loc': 'X', 'opening': 10, 'inward': 5, 'issued': 1, 'closing': 99, 'current': 0}], '', '', ['X']);
    expect(bad[1].ok, false);
    expect(bad[1].check, 'Does not add up: 14 vs 99');
  });

  test('The day-wise stock: newest first, the whole period at the foot; a place has its transfers', () {
    final l = mfx('getStockLedger');
    final all = ledgerTable(l, '', ['Dispenser', 'VTR Store']);
    expect(all.head, ['Date', 'Opening stock', '+ Received from pump', '− Issued to machinery', 'Closing stock']);
    expect(all.rows.first.cells.first.text, '16-10-2026');
    expect(all.foot.single.cells.map((c) => c.text).toList(), ['Whole period', '19,895', '121', '2', '20,014']);
    final one = ledgerTable(l, 'Dispenser', ['Dispenser', 'VTR Store']);
    expect(one.head, contains('+ Received from VTR Store'));
    expect(ledgerHelp('', ['Dispenser', 'VTR Store']), contains('Dispenser and VTR Store'));
  });

  test('(3.38.0 – Mechanical update-159) 18B, three stock points: a "Received from" and a "Sent to" line and column for EACH, never "A / B"', () {
    const cp = 'CAMP PUMP', ze = 'DISPENSER - MH12ZE-1739', wj = 'DISPENSER - MH12WJ-1381';
    const places = [cp, ze, wj];
    final cards = locationCards([
      {'loc': wj, 'opening': 0, 'inward': 0, 'tin': 1800, 'tout': 0, 'issued': 150, 'closing': 1650, 'current': 1650, 'tinBy': {cp: 1500, ze: 300}, 'toutBy': <String, dynamic>{}, 'others': [cp, ze]},
    ], '2026-10-25', '2026-10-25', places);
    expect(cards[1].lines.map((l) => (l.$1, l.$2)).toList(), [
      ('Opening stock on 25-10-2026', 0), ('+ Received from pump (inward)', 0), ('+ Received from $cp', 1500), ('+ Received from $ze', 300),
      ('− Sent to $cp', 0), ('− Sent to $ze', 0), ('− Issued to machinery', 150), ('= Closing stock on 25-10-2026', 1650),
    ]);
    expect(cards[1].ok, true);
    expect(cards.expand((c) => c.lines).any((l) => l.$1.contains(' / ')), false);
    final l = <String, dynamic>{
      'others': [ze, wj],
      'rows': [
        {'date': '2026-10-25', 'opening': 0, 'inward': 12000, 'tin': 0, 'tout': 3500, 'issued': 0, 'closing': 8500, 'tinBy': <String, dynamic>{}, 'toutBy': {ze: 2000, wj: 1500}},
      ],
    };
    final t = ledgerTable(l, cp, places);
    expect(t.head, ['Date', 'Opening stock', '+ Received from pump', '+ Received from $ze', '+ Received from $wj', '− Sent to $ze', '− Sent to $wj', '− Issued to machinery', 'Closing stock']);
    expect(t.rows.single.cells.map((c) => c.text).toList(), ['25-10-2026', '0', '12,000', '0', '0', '2,000', '1,500', '0', '8,500']);
    expect(t.foot.single.cells.map((c) => c.text).toList(), ['Whole period', '0', '12,000', '0', '0', '2,000', '1,500', '0', '8,500']);
    expect(ledgerHelp(cp, places), contains('Each "Received from" / "Sent to" column is the diesel transfers with that one stock point'));
    expect(ledgerTable(<String, dynamic>{'rows': []}, cp, places).head, contains('− Sent to $ze / $wj'), reason: 'a server before update-159 (no others): as the app showed before');
  });

  test('A tank: how full, low below the level', () {
    final t = tankOf({'Dispenser': 800}, {'caps': {'Dispenser': 10000}, 'low': 1000}, 'Dispenser', 0);
    expect((t.qty, t.cap, t.low, t.chip), (800, 10000, true, 'Low stock'));
    expect(t.note, 'Below 1,000 Ltr – refill soon');
    expect(tankOf({'VTR Store': 1500}, {'caps': {}, 'low': 1000}, 'VTR Store', 1).cap, 2000, reason: 'no size set: the store holds 2,000 (as the web)');
    expect(tankOf({'VTR Store': 1500}, {'caps': {}, 'low': 1000}, 'VTR Store', 1).chip, 'Good');
  });

  test('The Log Book dashboard: status, the chips, the most used first; compared with the days before', () {
    final d = mfx('logDashboard');
    final all = lbMachines(d, 'all');
    expect(all.length, 48);
    expect(all.first['no'], 'EX-200');
    expect(lbMachines(d, 'idle').length, 48);
    expect(lbMachines(d, 'diesel'), isEmpty);
    expect(lbStatus({'workDays': 0}).$2, 'No work');
    expect(lbStatus({'workDays': 3, 'idleFor': 4}).$2, 'Idle 4 days');
    expect(lbStatus({'workDays': 3, 'idleFor': 1}).$2, 'Working');
    expect(lbCmp(0.26, 0.91, true), ('▼ 71% vs the period before', false));
    expect(lbCmp(5, 0, true).$1, '');
    expect(lbWork({'hrs': 16, 'km': 0, 'trips': 2}, ' · '), '16 hrs · 2 trips');
  });

  test('Pending Log Book: one card per machinery, the oldest first; the chips count the days by age', () {
    final p = mfx('pendingLog');
    final r = pendingCards(p, ownOf: (_) => 'Own');
    expect(r.counts, {'all': 126, 'today': 8, 'd1': 8, 'd7': 48, 'old': 62});
    expect(r.cards.length, 8);
    expect((r.cards.first.no, r.cards.first.dates.first, r.cards.first.dates.length), ('MH-15-AB-0001', '2026-10-01', 16));
    expect(pendingCards(p, chip: 'today', ownOf: (_) => 'Own').cards.every((c) => c.oldest == 0), true);
    expect(pendingCards(p, own: 'Rental,Hired', ownOf: (_) => 'Own').counts['all'], 0, reason: 'ownership of Asset Master');
    expect(pendingCards(p, q: 'ex-200', ownOf: (_) => 'Own').cards.single.no, 'EX-200');
  });

  test('(3.54.0, Mechanical update-179) the Pending Log Book printed for a period: Own, Rental, Hired; the dates as runs; the filters', () {
    expect(pendRuns(['2026-10-01', '2026-10-02', '2026-10-03', '2026-10-04', '2026-10-05', '2026-10-08', '2026-10-10', '2026-10-11']), '01-10 → 05-10 (5), 08-10, 10-10 → 11-10 (2)');
    expect(pendRuns(['2026-12-31', '2027-01-01'], year: true), '31-12-2026 → 01-01-2027 (2)');
    final info = {
      'R-1': {'id': 'R-1', 'name': 'Bolero', 'type': 'Bolero', 'owner': 'Shree Travels', 'ownership': 'Rental'},
      'OWN-1': {'id': 'OWN-1', 'name': 'OWN-1', 'type': 'JCB', 'owner': 'Rachana Construction Limited', 'ownership': 'Own'},
      'H-1': {'id': 'H-1', 'name': '', 'type': 'Tipper', 'owner': 'Amol Patil', 'ownership': 'Hired'},
    };
    final items = [
      ['R-1', '2026-10-02'], ['R-1', '2026-10-01'], ['OWN-1', '2026-10-03'], ['H-1', '2026-10-01'], ['H-1', '2026-10-02'], ['H-1', '2026-10-03'],
    ];
    Map<String, String>? of(String n) => info[n];
    final d = pendPrintDoc(items: items, kind: 'period', from: '2026-10-01', to: '2026-10-31', upTo: '2026-10-28', info: of);
    expect(d.title, 'Pending Log Book – 01-10-2026 to 31-10-2026');
    expect(d.period, 'Period: 01-10-2026 to 31-10-2026');
    expect(d.meta, startsWith('3 machinery · 6 days pending\n'));
    expect(d.meta, endsWith('Counted up to today (28-10-2026).'));
    final t = d.tables.single;
    expect(t.head, ['#', 'Machinery', 'Type', 'Owner / Vendor', 'Ownership', 'Pending days', 'Dates pending']);
    expect([for (final r in t.rows) r.cells.map((c) => c.text).toList()], [
      ['1', 'OWN-1', 'JCB', 'Rachana Construction Limited', 'Own', '1', '03-10'],
      ['2', 'R-1 Bolero', 'Bolero', 'Shree Travels', 'Rental', '2', '01-10 → 02-10 (2)'],
      ['3', 'H-1', 'Tipper', 'Amol Patil', 'Hired', '3', '01-10 → 03-10 (3)'],
    ], reason: 'Own, Rental, Hired; the dates sorted');
    expect(t.foot.single.cells.map((c) => c.text), ['Total – 3 machinery', '6', '']);
    // (Mechanical update-368) the diesel given in the whole period: its own column, its total; another fuel in its own unit
    final g = pendPrintDoc(items: items, kind: 'period', from: '2026-10-01', to: '2026-10-28', upTo: '2026-10-28', diesel: {'OWN1': {'Diesel': 1200.5}, 'R1': {'CNG': 5.2}}, info: of).tables.single;
    expect(g.head, ['#', 'Machinery', 'Type', 'Owner / Vendor', 'Ownership', 'Pending days', 'Diesel given (Ltr)', 'Dates pending']);
    expect([for (final r in g.rows) r.cells[6].text], ['1,200.5', 'CNG 5.2 kg', '–']);
    expect(g.rows.first.cells[6].value, 1200.5);
    expect(g.foot.single.cells.map((c) => c.text), ['Total – 3 machinery', '6', '1,200.5, CNG 5.2 kg', '']);
    // the filters: Rental + Hired; a vendor; one machinery; a date; nothing
    expect(pendPrintDoc(items: items, kind: 'period', from: '2026-10-01', to: '2026-10-28', upTo: '2026-10-28', own: 'Rental,Hired', info: of).tables.single.rows.length, 2);
    expect(pendPrintDoc(items: items, kind: 'period', from: '2026-10-01', to: '2026-10-28', upTo: '2026-10-28', vendor: 'shree travels', info: of).tables.single.rows.single.cells[1].text, 'R-1 Bolero');
    expect(pendPrintDoc(items: items, kind: 'period', from: '2026-10-01', to: '2026-10-28', upTo: '2026-10-28', no: 'h1', info: of).tables.single.rows.single.cells[5].text, '3');
    expect(pendPrintDoc(items: items, kind: 'date', from: '2026-10-02', to: '2026-10-02', upTo: '2026-10-02', info: of).tables.single.rows.map((r) => r.cells[1].text), ['R-1 Bolero', 'H-1'], reason: 'only the days of the period asked');
    final one = pendPrintDoc(items: [for (final x in items) if (x[1] == '2026-10-01') x], kind: 'date', from: '2026-10-01', to: '2026-10-01', upTo: '2026-10-01', info: of);
    expect([one.title, one.period, one.tables.single.rows.length], ['Pending Log Book – 01-10-2026', 'Date: 01-10-2026', 2]);
    final none = pendPrintDoc(items: const [], kind: 'month', from: '2026-10-01', to: '2026-10-31', upTo: '2026-10-28', own: 'Own', info: of);
    expect([none.title, none.tables.single.rows.length, none.tables.single.foot.length, none.tables.single.empty], ['Pending Log Book – October 2026', 0, 0, '✔ Nothing pending for Own in these dates.']);
    // the Dashboard's list ({no, date, type, owner}) – a machinery not in the Asset Master here: the list's own type and owner
    final dsh = pendPrintDoc(items: [{'no': 'X-9', 'date': '2026-10-05', 'type': 'Crane', 'owner': 'Somebody'}], kind: 'period', from: '2026-10-01', to: '2026-10-05', upTo: '2026-10-05', info: (_) => null);
    expect(dsh.tables.single.rows.single.cells.map((c) => c.text), ['1', 'X-9', 'Crane', 'Somebody', '', '1', '05-10']);
  });

  test('Own vehicle papers: expired and due within 30 days, the soonest first', () {
    final l = ownPapersDue({
      'docs': ['Tax', 'PUC'],
      'machines': [
        {'no': 'A', 'type': 'Tipper', 'ownership': 'Own', 'docs': {'Tax': {'s': 'due', 'v': '2026-10-20', 'days': 4}, 'PUC': {'s': 'expired', 'v': '2026-10-01', 'days': -15}}},
        {'no': 'B', 'type': 'Tipper', 'ownership': 'Rental', 'docs': {'Tax': {'s': 'expired', 'v': '2026-09-01', 'days': -45}}},
      ],
    });
    expect(l.map((x) => '${x['no']} ${x['doc']}'), ['A PUC', 'A Tax']);
  });

  test('The ownership list\'s print and the Daily report', () {
    final o = ownershipDoc({'ownership': 'Own', 'from': '2026-10-01', 'to': '2026-10-16', 'rows': [{'no': 'A', 'type': 'Tipper', 'owner': 'RCL', 'entries': 2, 'first': '2026-10-02', 'last': '2026-10-05', 'qty': 40}], 'total': {'qty': 40, 'entries': 2}});
    expect(o.title, 'Diesel Issue Report – Own');
    expect(o.tables.single.foot.single.cells.last.text, '40 Ltr');
    final html = dailyReportHtml(
      day: '2026-10-16', company: 'Rachana Construction Limited', site: 'VTR', madeAt: '16-10-2026 12:00', madeBy: 'Tester',
      dash: mfx('getDashboard'),
      issues: [{'no': 'MH-15-AB-0002', 'type': 'Tipper', 'qty': 2, 'shift': 'Day', 'source': 'Dispenser', 'kmReading': 1200, 'hrReading': ''}],
      inwards: [{'location': 'Dispenser', 'pump': 'IOC', 'billNo': 'B1', 'qty': 22, 'rate': 90, 'amount': 1980}],
      logs: [{'no': 'EX-200', 'shift': 'Full Day', 'mode': 'Hrs', 'ohr': 1000, 'chr': 1008, 'whr': 8, 'qty': 0, 'work': 'Excavation', 'itemQty': [{'n': 'Bucket', 'k': 'hr', 'q': 8}]}],
      breakdowns: const {},
      activeMachines: [{'id': 'EX-200'}, {'id': 'MH-15-AB-0001'}],
    );
    expect(html, contains('Rachana Construction Limited – Daily Report'));
    expect(html, contains('Diesel issued but no Log Book entry (1):</b> MH-15-AB-0002'));
    expect(html, contains('Active machinery without a Log Book entry (1 of 2):</b> MH-15-AB-0001'));
    expect(html, contains('1,000 → 1,008'));
    expect(html, contains('<b>Bucket 8 hr</b> Excavation'));
    expect(html, contains('worked 1 · idle 0 · holiday 0 · breakdown 0'));
    expect(html, contains('1. Diesel stock'), reason: 'one fuel: as before');
    expect(html, isNot(contains('dr-fuel">')));
    // (3.44.0, Mechanical update-163) a site with more than one fuel: the stock, received and issued of EACH fuel on its own
    final two = dailyReportHtml(
      day: '2026-10-16', company: 'Rachana Construction Limited', site: 'HO', madeAt: '16-10-2026 12:00', madeBy: 'Tester',
      dash: const {},
      issues: [{'no': 'CAR-P', 'type': 'Car', 'qty': 30, 'shift': 'Day', 'source': 'PETROL CARD'}, {'no': 'CAR-C', 'type': 'Car', 'qty': 8, 'shift': 'Day', 'source': 'CNG CARD'}],
      inwards: [{'location': 'PETROL CARD', 'pump': 'Card', 'qty': 150, 'rate': 100, 'amount': 15000}, {'location': 'CNG CARD', 'pump': 'Card', 'qty': 40, 'rate': 90, 'amount': 3600}],
      logs: const [], breakdowns: const {}, activeMachines: const [],
      fuelDash: {'Petrol': {'locations': [{'loc': 'PETROL CARD', 'opening': 0, 'inward': 150, 'issued': 30, 'closing': 120}]}, 'CNG': {'locations': [{'loc': 'CNG CARD', 'opening': 0, 'inward': 40, 'issued': 8, 'closing': 32}]}},
      placeFuels: const {'PETROL CARD': 'Petrol', 'CNG CARD': 'CNG'},
    );
    expect(two, contains('1. Fuel stock'));
    expect(two, contains('<h4 class="dr-fuel">Petrol</h4>'));
    expect(two, contains('<h4 class="dr-fuel">CNG</h4>'));
    expect(two, contains('<b>120 L</b><span>Petrol stock at close</span>'));
    expect(two, contains('<b>32 kg</b><span>CNG stock at close</span>'));
    expect(two, contains('<b>8 kg</b><span>CNG issued (1)</span>'));
    expect(two, contains('Qty (kg)'));
  });

  test('Tank check: what was found, measured or by filling to full; the difference and when to ask why', () {
    expect(tankFound('measure', 400, '150', ''), 150);
    expect(tankFound('full', 400, '', '250'), 150);
    expect(tankFound('full', 0, '', '250'), isNull, reason: 'no tank size');
    expect(tankFound('measure', 400, '', ''), isNull);
    expect(tankDiff(150, 200), (-50, 'Less than the system (−25%) – ask why', true));
    expect(tankDiff(204, 200).$3, false, reason: 'within 10% / 5 L');
    expect(tankDiff(200, 200).$2, 'Matches the system');
  });

  test('(3.21.0, Mechanical update-126) a number of the Diesel dashboard → the entries behind it; the big number is the card\'s', () async {
    final d = mfx('getDashboard');
    final asked = <List<dynamic>>[];
    final answers = <String, dynamic>{
      'getInwards': {'rows': [
        {'id': 'IN-3', 'date': '2026-10-12', 'qty': 500, 'rate': 92.5, 'amount': 46250, 'location': 'Dispenser', 'pump': 'HP Pump', 'billNo': 'B-7', 'billDate': '2026-10-12', 'enteredBy': 'Ravi'},
        {'id': 'IN-2', 'date': '2026-10-05', 'qty': 200, 'rate': 92, 'amount': 18400, 'location': 'VTR Store', 'pump': 'HP Pump', 'billNo': 'B-6', 'billDate': '', 'enteredBy': 'Ravi'},
        {'id': 'IN-1', 'date': '2026-10-01', 'qty': 1000, 'rate': '', 'amount': '', 'location': 'Dispenser', 'pump': 'Opening stock', 'open': true},
      ]},
      'getDieselIssues': {'count': 3, 'totalQty': 95.5, 'share': [
        {'no': 'JCB-1', 'type': 'JCB', 'owner': 'A', 'qty': 60, 'entries': 2},
        {'no': 'TP-2', 'type': 'Tipper', 'owner': 'B', 'qty': 35.5, 'entries': 1},
      ], 'rows': [
        {'id': 'DI-3', 'date': '2026-10-14', 'shift': 'Day', 'no': 'JCB-1', 'qty': 30, 'hrReading': 1200, 'kmReading': '', 'source': 'Dispenser'},
        {'id': 'DI-2', 'date': '2026-10-13', 'shift': 'Night', 'no': 'TP-2', 'qty': 35.5, 'kmReading': 9800, 'hrReading': '', 'source': 'Dispenser'},
        {'id': 'DI-1', 'date': '2026-10-12', 'shift': 'Day', 'no': 'JCB-1', 'qty': 30, 'hrReading': 1190, 'kmReading': '', 'source': 'VTR Store'},
      ]},
    };
    Future<dynamic> call(String fn, List<dynamic> a) async {
      asked.add([fn, ...a]);
      return answers[fn];
    }

    const from = '2026-10-01', to = '2026-10-14', today = '2026-10-14';
    // the places: the Dashboard's own figures (the fixture: Dispenser 19,895 → 20,014; VTR Store 0)
    var x = await numDetail('open', d, from, to, today, call);
    expect(x.big, '19,895 Ltr');
    expect(x.rows.map((r) => r.title), ['Dispenser', 'VTR Store']);
    expect(x.rows.first.lines.map((l) => l.$2), ['19,895', '121', '0', '0', '2', '20,014']);
    expect(x.total!.value, '19,895 L');
    expect(asked, isEmpty, reason: 'the places need no call');
    x = await numDetail('close', d, from, to, today, call);
    expect(x.big, '20,014 Ltr');
    expect(x.bigSub, 'as on end of 14-10-2026');
    x = await numDetail('now', d, from, to, today, call);
    expect(x.big, '20,014 Ltr');
    expect(x.rows.first.lines, [('Tank size (Ltr)', '10,000'), ('Full', '200%')]);
    // received: the opening stock entered ON the start date is part of the opening (as getDashboard counts it)
    x = await numDetail('in', d, from, to, today, call);
    expect(asked.removeLast(), ['getInwards', {'from': from, 'to': to, 'all': true}]);
    expect(x.big, '700 Ltr');
    expect(x.bigSub, '₹64,650, 2 bills');
    expect(x.rows.map((r) => r.title), ['1. HP Pump', '2. HP Pump']);
    x = await numDetail('in', d, '2026-09-30', to, today, call);
    asked.removeLast();
    expect(x.big, '1,700 Ltr', reason: 'an opening stock AFTER the start date is received diesel');
    // the Diesel Issue entries: the dates; today; the average; machine by machine
    x = await numDetail('issued', d, from, to, today, call);
    expect(asked.removeLast(), ['getDieselIssues', {'from': from, 'to': to}]);
    expect((x.big, x.bigSub, x.total!.title, x.total!.value), ('95.5 Ltr', '3 entries', 'Total – 3 entries', '95.5 L'));
    expect(x.rows.first.lines, contains(('KM / Hrs reading', 'Hrs 1,200')));
    expect(x.rows[1].lines, contains(('KM / Hrs reading', 'KM 9,800')));
    await numDetail('today', d, from, to, today, call);
    expect(asked.removeLast(), ['getDieselIssues', {'from': today, 'to': today}]);
    x = await numDetail('entries', d, from, to, today, call);
    asked.removeLast();
    expect(x.big, '3 entries');
    x = await numDetail('avg', d, from, to, today, call);
    asked.removeLast();
    expect((x.big, x.bigSub), ('31.83 Ltr', '95.5 Ltr ÷ 3 entries'));
    x = await numDetail('machines', d, from, to, today, call);
    asked.removeLast();
    expect((x.big, x.total!.title, x.total!.value), ('2 machines', 'Total – 2 machines', '95.5 L'));
    expect(x.rows.map((r) => '${r.title} ${r.value}'), ['1. JCB-1 60 L', '2. TP-2 35.5 L']);
    // more entries than the server lists: said so, the total is of all
    answers['getDieselIssues'] = {...(answers['getDieselIssues'] as Map), 'count': 812};
    x = await numDetail('issued', d, from, to, today, call);
    expect(x.note, 'The latest 3 of the 812 entries are listed here; the total is of all 812.');
    // the same access as the pages: the server's refusal comes through (the sheet shows it)
    Future<dynamic> refuse(String fn, List<dynamic> a) async => throw Exception('You do not have access to Diesel Issue.');
    await expectLater(numDetail('issued', d, from, to, today, refuse), throwsA(isA<Exception>()));
  });
}
