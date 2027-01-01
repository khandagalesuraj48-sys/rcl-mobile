/* (3.6.0) Edit Log Book – the web's rules (App.html "EDIT LOG BOOK") worked out in the app's own code: what is worked out live,
 * the Close that moves the next Start, the red rows and "Use it", a machinery on hours only (update-77), a row for each work in a
 * shift (saved as one entry with its rows), + Add row / Add all missing dates / Delete, dates of a submitted bill, what saveLogBulk
 * is sent; a water tanker's trips; and the Log Book print – the SAME sheets as the web's own code makes (web_sheets.json is made
 * by running the web's logSheetsBuild on the same rows: scratchpad lbweb/gen.js). */
import 'dart:convert';
import 'dart:io';
import 'dart:math' show min;

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/lb_print.dart';
import 'package:rcl_mobile/core/log_edit.dart';

Map<String, dynamic> fx(String n) => (jsonDecode(File('test/fixtures/logedit/$n.json').readAsStringSync()) as Map).cast<String, dynamic>();

/// A KM machinery (the test server's GAPX-1) with three days.
Map<String, dynamic> kmData() {
  final m = fx('gapx')['machine'];
  Map<String, dynamic> row(String d, num a, num b) => {
        'key': 'GAPX-1|$d|Full Day', 'date': d, 'shift': 'Full Day', 'unit': 'KM', 'mode': 'KM', 'okm': a, 'ckm': b, 'ohr': '', 'chr': '', 'tStart': '', 'tEnd': '', 'tBrk': '', 'trip': '',
        'challan': '', 'remark': '', 'chFrom': '', 'chTo': '', 'work': '', 'odsl': '', 'odSet': '', 'itemWork': {}, 'half': false,
      };
  return {
    'machine': m, 'from': '2026-09-28', 'to': '2026-09-30', 'boqItems': {},
    'rows': [row('2026-09-28', 1000, 1100), row('2026-09-29', 1100, 1150), row('2026-09-30', 1150, 1200)],
    'prev': {'date': '2026-09-27', 'shift': 'Full Day', 'okm': 990, 'ckm': 1000, 'ohr': '', 'chr': '', 'stock': 50},
    'next': {'date': '2026-10-01', 'shift': 'Full Day', 'okm': 1200, 'ohr': '', 'stock': 0},
    'diesel': {'2026-09-29': {'Day': 20, 'Night': 0}}, 'prevKm': 1000, 'prevHr': '', 'locks': [], 'nextHr': null, 'hrsOnly': false,
  };
}

String diffAt(String a, String b) {
  var i = 0;
  while (i < a.length && i < b.length && a[i] == b[i]) {
    i++;
  }
  if (i == a.length && i == b.length) return '';
  final s = i > 70 ? i - 70 : 0;
  return 'at $i: web «${a.substring(s, min(a.length, i + 90))}» app «${b.substring(s, min(b.length, i + 90))}»';
}

void main() {
  test('Times: past midnight, the break, the gaps of a split', () {
    expect(lgTimeHrs('22:00', '02:00', ''), 4);
    expect(lgTimeHrs('08:00', '13:30', 30), 5);
    expect(lgTimeHrs('08:00', '', 30), '');
    expect(slotsGap(slotsParse('11:00-13:00,14:00-17:00')), 60);
    expect(r2(-1.005), -1, reason: 'a half goes up, as the browser');
    expect(js(1008.0), '1008');
  });

  test('(3.274.0, Mechanical update-396) "Meter changed": a Start below the Close before it – red, then the new meter\'s; nothing moves it; sent only when changed', () {
    LogEdit e0([Map? more]) => LogEdit(kmData()..['rows'] = [for (final (i, r) in (kmData()['rows'] as List).indexed) {...(r as Map), if (i == 1 && more != null) ...more}], superUser: false, today: '2026-10-16');
    List<Map> out(LogEdit e) => (e.save().body['rows'] as List).cast<Map>();
    final e = e0();
    e.type(e.rows[1], 'okm', '0.8');
    e.type(e.rows[1], 'ckm', '40');
    var c = e.calc();
    expect([c.figs[1].bad, c.figs[1].meterAsk, c.figs[1].note], [true, true, 'Start cannot be less than 1,100 (Close of the last reading before it)']);
    e.meterSet(e.rows[1], true);
    c = e.calc();
    expect([c.figs[1].bad, c.figs[1].meterNew, c.figs[1].note, e.rows[2].okm], [false, true, '', 40]);
    e.type(e.rows[0], 'ckm', '1120');
    e.place(e.rows[1]);
    expect(e.rows[1].okm, 0.8, reason: 'the Close before it changed: the new meter\'s Start stays');
    e.calc();
    expect([for (final r in out(e)) r['meter']], [null, 'new', null], reason: 'only the row that was marked');
    e.meterSet(e.rows[1], false);
    c = e.calc();
    expect([c.figs[1].bad, out(e)[1].containsKey('meter')], [true, false], reason: '"Undo": as before');
    // one marked already (the Log Book form's tick): not red, nothing sent; taken off: 'old'
    final m = e0({'okm': 5, 'ckm': 30, 'meter': 'New meter – Meter changed'});
    m.rows[2].okm = 30;
    expect([m.calc().figs[1].bad, out(m)[1].containsKey('meter'), m.changed(m.rows[1])], [false, false, false]);
    m.meterSet(m.rows[1], false);
    m.calc();
    expect(out(m)[1]['meter'], 'old');
  });

  test('(3.73.1, Mechanical update-200) a tank check: the tank starts again from what was found – from the next row on (as the server saves it)', () {
    // 28-09: 50 − 25 (100 km ÷ 4) = 25; the check of 28-09 found 30 → 29-09 opens at 30 (not 25): 30 + 20 − 12.5 = 37.5; 30-09: 37.5 − 12.5 = 25
    final e0 = LogEdit(kmData(), superUser: false, today: '2026-10-16');
    final c0 = e0.calc();
    final d = kmData()..['checks'] = [{'id': 'TC-00001', 'date': '2026-09-28', 'physical': 30}];
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    final c = e.calc();
    expect([c.figs[0].open, c.figs[1].open, c0.figs[1].open], [c0.figs[0].open, 30, c0.figs[0].close]);
    expect(c.figs[1].close, r2(30 + 20 - c.figs[1].need));
    expect(c.figs[2].open, c.figs[1].close);
    // a check before the entry before: already in its stock (not used again)
    final d2 = kmData()..['checks'] = [{'id': 'TC-00002', 'date': '2026-09-20', 'physical': 99}];
    expect(LogEdit(d2, superUser: false, today: '2026-10-16').calc().figs[0].open, c0.figs[0].open);
  });

  test('Open: an hour machinery on an Item-wise BOQ – the figures, the work picked by itself, nothing changed', () {
    final e = LogEdit(fx('ex200'), superUser: false, today: '2026-10-16');
    expect(e.ho, true, reason: 'read by the hour meter only');
    expect(e.rows.map((r) => '${r.date} ${r.shift} ${r.mode} ${js(r.ohr)}-${js(r.chr)}'), ['2026-10-01 Full Day Hrs 1008-1016', '2026-10-02 Full Day Hrs 1016-1024']);
    final c = e.calc();
    expect(c.figs[0].total, '8 hr');
    expect((c.figs[0].open, c.figs[0].need, c.figs[0].close), (-96, 96, -192));
    expect(c.figs[1].close, -288);
    final b0 = c.figs[0].box!, b1 = c.figs[1].box!;
    expect((b0.kinds.single.pick, b0.kinds.single.say, b0.kinds.single.restSay), ('Bucket', '8 hr', 'Bucket 8 hr'));
    expect((b1.kinds.single.pick, b1.kinds.single.restSay), ('_split', 'Bucket 5 hr'));
    expect((c.chg, c.bad, c.canSave, c.sum), (0, 0, false, 'No changes yet'));
    expect(e.prevText, 'Entry before: 30-09-2026 (Full Day) closed at 1,008, diesel left −96 L.');
  });

  test('A machinery on hours: a Close moves no other entry; the Start below it is red – "Use it"; then saved as the web sends it', () {
    final e = LogEdit(fx('ex200'), superUser: false, today: '2026-10-16');
    e.calc();
    expect(e.type(e.rows[0], 'chr', 1020), isNull, reason: 'update-77: another entry never moves');
    expect(e.rows[1].ohr, 1016);
    var c = e.calc();
    expect(c.figs[1].misH, true);
    expect(c.figs[1].note, 'Start cannot be less than 1,020 (Close of the last reading before it)');
    expect(c.figs[1].fixable, true);
    expect((c.bad, c.canSave, c.badSay), (1, false, '1 row(s) in red – Start must be the Close before it'));
    e.useFix(e.rows[1]);
    c = e.calc();
    expect((c.bad, c.chg, c.canSave, c.sum), (0, 2, true, '2 changed / new, 0 deleted'));
    expect(c.figs[1].total, '4 hr');
    expect(c.figs[1].box!.kinds.single.restSay, 'Bucket 1 hr');
    final p = e.save();
    expect(p.problem, '');
    expect(p.ask, ['2 entries changed', '0 new entries added', '0 entries deleted']);
    expect(p.notes, ['Totals, diesel Opening / Closing and averages are worked out again for this machinery.']);
    final rows = p.body['rows'] as List;
    expect(rows.first, containsPair('key', 'EX-200|2026-10-01|Full Day'));
    expect(rows.first, containsPair('closingHr', 1020));
    expect(rows.first, containsPair('same', false));
    expect(rows.first.containsKey('joinRows'), false);
    expect(rows.first['items'], {'Breaker': ''});
    expect(rows[1]['items'], {'Breaker': 3});
    expect(p.body['deleted'], isEmpty);
  });

  test('The Close cannot pass the Start of the next entry of an hours machinery', () {
    final d = fx('ex200')..['nextHr'] = {'date': '2026-10-17', 'shift': 'Full Day', 'ohr': 1030};
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    e.type(e.rows[1], 'chr', 1040);
    final c = e.calc();
    expect(c.figs[1].overNote, 'Close cannot be more than 1,030 – the Start of the entry of 17-10-2026 (Full Day), which is not changed by itself. Correct one of them.');
    expect(c.figs[1].bad, true);
  });

  test('A KM machinery: the next Start follows; Use it; the other shift of a ticked date; a Full Day stands alone; delete', () {
    final e = LogEdit(kmData(), superUser: false, today: '2026-10-16');
    var c = e.calc();
    expect([for (final f in c.figs) (f.open, f.iss, f.need, f.close)], [(50, 0, 25, 25), (25, 20, 12.5, 32.5), (32.5, 0, 12.5, 20)]);
    expect(e.type(e.rows[0], 'ckm', 1090), same(e.rows[1]));
    expect(e.rows[1].okm, 1090);
    e.type(e.rows[1], 'okm', 1080);
    c = e.calc();
    expect(c.figs[1].note, 'Start cannot be less than 1,090 (Close of the last reading before it)');
    e.useFix(e.rows[1]);
    expect(e.calc().bad, 0);
    // a Night for the 28th
    e.rows[0].sel = true;
    final (say, bad, row) = e.addRow();
    expect(bad, false);
    expect(say, '1 row(s) added: 28-09-2026 Night – type the readings if the meter moved, tick "½" for a half, then Save.');
    expect(e.rows.map((r) => '${r.date} ${r.shift}'), ['2026-09-28 Day', '2026-09-28 Night', '2026-09-29 Full Day', '2026-09-30 Full Day']);
    expect((row!.okm, row.ckm), (1090, 1090), reason: 'it starts and closes where the Day closed');
    expect(e.addRow().$1, 'Every date in this range has an entry. To add a Night (or Day) entry to a date: tick its row, then press "+ Add row".');
    // a Full Day entry stands alone
    e.change(e.rows[1], 'shift', 'Full Day');
    c = e.calc();
    expect(c.figs[0].slotNote, '28-09-2026: a Full Day entry stands alone – make one Day and the other Night.');
    expect(c.badSay, '2 row(s) in red – a date has two entries on the same shift');
    e.change(e.rows[1], 'shift', 'Night');
    expect(e.calc().bad, 0);
    // delete the 29th: the 30th starts where the row before closed
    e.remove([e.rows[2]]);
    expect(e.deleted, ['GAPX-1|2026-09-29|Full Day']);
    expect(e.rows.last.okm, 1090);
    final p = e.save();
    expect(p.ask, ['2 entries changed', '1 new entry added', '1 entry deleted']);
    expect(p.notes.first, 'The entry after (01-10-2026) will start at the last Close here.');
    expect(p.body['deleted'], ['GAPX-1|2026-09-29|Full Day']);
    expect((p.body['rows'] as List).map((r) => '${r['key']}|${r['date']}|${r['shift']}'), ['GAPX-1|2026-09-28|Full Day|2026-09-28|Day', '|2026-09-28|Night', 'GAPX-1|2026-09-30|Full Day|2026-09-30|Full Day']);
  });

  test('Missing dates (not after today, not of a submitted bill), Add all missing dates, + Add row; locks', () {
    final d = kmData()
      ..['from'] = '2026-10-10'
      ..['to'] = '2026-10-20';
    final rows = d['rows'] as List;
    rows[0]['date'] = '2026-10-11';
    rows[0]['key'] = 'GAPX-1|2026-10-11|Full Day';
    rows[1]['date'] = '2026-10-14';
    rows[1]['key'] = 'GAPX-1|2026-10-14|Full Day';
    rows.removeLast();
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect(e.missing(), ['2026-10-10', '2026-10-12', '2026-10-13', '2026-10-15', '2026-10-16']);
    expect(e.fillGaps(), ('2 row(s) added for 12-10-2026 to 13-10-2026 – type their Close readings.', false));
    final (_, _, r) = e.addRow();
    expect(r!.date, '2026-10-15', reason: 'the first free date after the first entry');
    final d2 = kmData()
      ..['locks'] = [
        {'from': '2026-09-29', 'to': '2026-09-30', 'billNo': 'RA-3', 'rev': 0, 'vendor': 'Vendor 5', 'company': 'RCL'}
      ];
    final l = LogEdit(d2, superUser: false, today: '2026-10-16');
    expect(l.rows.map((r) => r.lock?['billNo']), [null, 'RA-3', 'RA-3']);
    expect(l.lockTexts.single, startsWith('29-09-2026 to 30-09-2026 are in the submitted RA Bill RA-3 of Vendor 5 (RCL, 29-09-2026 to 30-09-2026) – the entries of those dates are shown but cannot be changed here.'));
    expect(l.change(l.rows[0], 'date', '2026-09-29'), startsWith('Log Book entry of GAPX-1 on 29-09-2026: this machinery is in the submitted RA Bill RA-3 of Vendor 5'));
    expect(LogEdit(d2, superUser: true, today: '2026-10-16').rows.every((r) => r.lock == null), true, reason: 'update-108: the Super Admin changes them');
    expect(l.lockTexts.single, isNot(contains('the Admin deletes that bill')), reason: 'update-152: a deleted bill keeps them locked – no such way out');
    // (3.33.0 – Mechanical update-152) an approved entry: read-only for everybody but the Super Admin; the note says so
    final d3 = kmData();
    (d3['rows'] as List)[0]['ap'] = {'by': 'Checker One', 'at': '2026-10-14T05:00:00.000Z', 'ref': 'VF-00003'};
    final ap = LogEdit(d3, superUser: false, today: '2026-10-16');
    expect(ap.rows.map((r) => r.lock?['ap'] != null), [true, false, false]);
    expect(ap.lockTexts.single, startsWith('Entries marked ✔ Approved were approved in verification – they are shown but cannot be changed here.'));
    expect(LogEdit(d3, superUser: true, today: '2026-10-16').rows.every((r) => r.lock == null), true, reason: 'the Super Admin changes them (with his reason)');
    expect(lockText({'billNo': '9', 'rev': 0, 'status': 'Deleted', 'vendor': 'V', 'company': 'RCL', 'from': '2026-09-01', 'to': '2026-09-30'}, 'X-1', '2026-09-02', 'Log Book entry'),
        'Log Book entry of X-1 on 02-09-2026: this machinery is in the submitted RA Bill 9 (deleted) of V (RCL, 01-09-2026 to 30-09-2026) – its Log Book and diesel entries of those dates cannot be added, changed or deleted without the Super Admin (a bill replaced or deleted keeps them locked). To correct them: change the entry and send it to the Super Admin for approval (the page asks) – approved, it is saved and the difference is taken in the next bill of this vendor.');
  });

  test('A row for each work in a shift: opened as its rows, saved back as the same entry; + work in this shift', () {
    final d = fx('ex200');
    final r0 = (d['rows'] as List)[0] as Map;
    r0['whr'] = 8;
    r0['itemWork'] = {'Breaker': 3};
    r0['itemParts'] = [
      {'n': 'Bucket', 'q': 5, 'k': 'hr', 'c': 'C1', 'p': '', 'f': '', 't': '', 'w': 'Dig'},
      {'n': 'Breaker', 'q': 3, 'k': 'hr', 'c': 'C2', 'p': '', 'f': '', 't': '', 'w': 'Break'},
    ];
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect(e.rows.map((r) => '${js(r.ohr)}-${js(r.chr)} ${e.pickOf(r, 'hr')} ${r.challan} ${r.work}'), ['1008-1013 Bucket C1 Dig', '1013-1016 Breaker C2 Break', '1016-1024   ']);
    expect(e.later(e.rows[1]), true);
    expect(e.partWord(e.rows[1]), 'work 2 of this day');
    var c = e.calc();
    expect((c.bad, c.chg, c.entries), (0, 0, 2));
    expect(c.figs[1].iss, 0, reason: 'the shift takes its diesel once');
    final rows = e.save().body['rows'] as List;
    expect(rows.first['same'], true);
    expect((rows.first['items'] as Map)['_parts'], [
      {'n': 'Bucket', 'q': 5, 'c': 'C1', 'p': '', 'f': '', 't': '', 'w': 'Dig'},
      {'n': 'Breaker', 'q': 3, 'c': 'C2', 'p': '', 'f': '', 't': '', 'w': 'Break'},
    ]);
    expect((rows.first['openingHr'], rows.first['closingHr']), (1008, 1016));
    // one more work in that shift
    final n = e.addWork(e.rows[1])!;
    expect((n.date, n.shift, n.ohr, n.chr), ('2026-10-01', 'Full Day', 1016, 1016));
    c = e.calc();
    expect(c.figs[2].slotNote, '01-10-2026 Full Day: this row has no work yet – type its Close (or delete the row).');
    e.type(n, 'chr', 1018);
    c = e.calc();
    expect(c.figs[2].slotNote, '01-10-2026 Full Day: each row of this shift is ONE work – press Bucket / Breaker (not Split).');
    e.pressWork(n, 'hr', 'Bucket');
    c = e.calc();
    expect(c.figs[2].slotNote, '');
    expect(c.figs[3].note, 'Start cannot be less than 1,018 (Close of the last reading before it)', reason: 'the next entry is not moved (update-77)');
  });

  test('(update-144) every row of a shift by Time: his screen – Bucket 14:00 – 18:00, + work Breaker 09:00 – 13:00: no red; saved as ONE entry by Time in the order of the day; two rows at the same time red', () {
    final d = fx('ex200');
    final r0 = (d['rows'] as List)[0] as Map<String, dynamic>;
    r0.addAll({'mode': 'Time', 'unit': 'Time', 'ohr': '', 'chr': '', 'whr': 4, 'tStart': '14:00', 'tEnd': '18:00', 'tBrk': '', 'tSlots': '', 'itemWork': <String, Object?>{}, 'work': 'LOADING'});
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect('${e.rows[0].mode} ${e.rows[0].tStart}-${e.rows[0].tEnd} ${e.pickOf(e.rows[0], 'hr')}', 'Time 14:00-18:00 Bucket');
    final n = e.addWork(e.rows[0])!;
    expect(e.change(n, 'mode', 'Time'), isNull);
    e.type(n, 'tStart', '09:00');
    e.type(n, 'tEnd', '13:00');
    e.pressWork(n, 'hr', 'Breaker');
    e.type(n, 'work', 'BREAKING');
    var c = e.calc();
    expect(c.figs[0].slotNote, '');
    expect(c.figs[1].slotNote, '', reason: 'no "the rows of this shift are all by Time" any more');
    expect(c.bad, 0);
    final p = e.save();
    expect(p.problem, '');
    final row = (p.body['rows'] as List).first as Map;
    expect((row['mode'], row['tStart'], row['tEnd'], row['tBreak']), ('Time', '09:00', '18:00', ''));
    expect(row['tSlots'], [['09:00', '13:00'], ['14:00', '18:00']]);
    expect(((row['items'] as Map)['_parts'] as List).map((q) => '${q['n']} ${q['ts']} ${(q['q'] as num).round()} ${q['m']}'), ['Breaker 09:00-13:00 4 T', 'Bucket 14:00-18:00 4 T'], reason: 'the rows in the order of the day');
    expect(row['work'], 'BREAKING / LOADING', reason: 'the entry\'s texts in the order of the day');
    // the Breaker row into the Bucket time: both red with the reason
    e.type(n, 'tEnd', '15:00');
    c = e.calc();
    expect(c.figs[1].slotNote, '01-10-2026 Full Day: this row (09:00 – 15:00) is at the same time as row 1 of this shift (14:00 – 18:00) – a machinery does one work at a time: correct the From – To.');
    expect(c.bad > 0, true);
  });

  test('(Mechanical update-145) Edit Log Book sends every entry of the grid with the version it had when the grid was opened', () {
    final d = fx('ex200');
    ((d['rows'] as List)[0] as Map<String, dynamic>)['ver'] = 'v1';
    ((d['rows'] as List)[1] as Map<String, dynamic>)['ver'] = 'v2';
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    e.type(e.rows[0], 'work', 'Loading');
    e.calc();
    final p = e.save();
    expect(p.problem, '');
    expect(p.body['vers'], {'EX-200|2026-10-01|Full Day': 'v1', 'EX-200|2026-10-02|Full Day': 'v2'});
  });

  test('(Mechanical update-144, 23-10-2026) a machinery on Time only (his Hydra MH-46-B-0651): 10:00 – 18:00 (split) and + work 19:00 – 22:00 the same Day – no "two entries", one entry by Time', () {
    final d = fx('ex200');
    (d['machine'] as Map<String, dynamic>).addAll(<String, dynamic>{'unit': 'Time', 'worksOn': ['Time'], 'modes': ['Time'], 'modesX': <String>[], 'lbFormat': 'G', 'meterHr': false, 'meterKm': false});
    final r0 = (d['rows'] as List)[0] as Map<String, dynamic>;
    r0.addAll({'mode': 'Time', 'unit': 'Time', 'ohr': '', 'chr': '', 'whr': 7, 'tStart': '10:00', 'tEnd': '18:00', 'tBrk': 60, 'tSlots': '10:00-13:00,14:00-18:00', 'itemWork': <String, Object?>{}});
    (d['rows'] as List).removeAt(1);
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect(e.ho, false, reason: 'no hour meter');
    final n = e.addWork(e.rows[0]);
    expect(n, isNotNull, reason: '"+ work in this shift" is there for a row by Time');
    e.type(n!, 'tStart', '19:00');
    e.type(n, 'tEnd', '22:00');
    e.pressWork(n, 'hr', 'Breaker');
    final c = e.calc();
    expect((c.figs[0].slotNote, c.figs[1].slotNote, c.bad), ('', '', 0));
    final row = (e.save().body['rows'] as List).first as Map;
    expect((row['mode'], row['tStart'], row['tEnd']), ('Time', '10:00', '22:00'));
    expect(row['tSlots'], [['10:00', '13:00'], ['14:00', '18:00'], ['19:00', '22:00']]);
  });

  test('(3.243.0, Mechanical update-363) every time of a row by Time is changed here: a time in the middle, + Time, ×, the break typed; the split is kept and sent as it is now', () {
    final d = fx('ex200');
    (d['machine'] as Map<String, dynamic>).addAll(<String, dynamic>{'unit': 'Time', 'worksOn': ['Time'], 'modes': ['Time'], 'modesX': <String>[], 'lbFormat': 'G', 'meterHr': false, 'meterKm': false});
    final r0 = (d['rows'] as List)[0] as Map<String, dynamic>;
    r0.addAll({'mode': 'Time', 'unit': 'Time', 'ohr': '', 'chr': '', 'whr': 7, 'tStart': '10:00', 'tEnd': '18:00', 'tBrk': 60, 'tSlots': '10:00-13:00,14:00-18:00', 'itemWork': <String, Object?>{}});
    (d['rows'] as List).removeAt(1);
    final e = LogEdit(d, superUser: false, today: '2026-10-16'), r = e.rows[0];
    expect(e.timesOn(r), [['10:00', '13:00'], ['14:00', '18:00']]);
    expect(e.typedBreak(r), '', reason: 'the hour between the times is not a break typed');
    var c = e.calc();
    expect((c.figs[0].wh, c.bad, e.changed(r)), (7, 0, false));
    // the second time's To 18:00 → 17:30: 6.5 hr, the split kept
    e.typeTime(r, 1, 1, '17:30');
    expect((r.tStart, r.tEnd, r.tSlots, r.tBrk), ('10:00', '17:30', '10:00-13:00,14:00-17:30', 60));
    c = e.calc();
    expect((c.figs[0].wh, c.bad, e.changed(r)), (6.5, 0, true));
    var row = (e.save().body['rows'] as List).first as Map;
    expect((row['tStart'], row['tEnd'], row['tBreak'], row['same']), ('10:00', '17:30', '', false));
    expect(row['tSlots'], [['10:00', '13:00'], ['14:00', '17:30']]);
    // a break of 30 typed: 6 hr; sent as the break typed (the server adds the hour between the times)
    e.type(r, 'tBrk', 30);
    expect((r.tBrk, e.typedBreak(r)), (90, 30));
    c = e.calc();
    expect(c.figs[0].wh, 6);
    row = (e.save().body['rows'] as List).first as Map;
    expect(row['tBreak'], 30);
    expect(row['tSlots'], [['10:00', '13:00'], ['14:00', '17:30']]);
    // + Time: an empty third time – red until it is whole; 18:30 – 19:00 → 6.5 hr
    expect(e.addTime(r), true);
    c = e.calc();
    expect((c.figs[0].timeNote, c.bad > 0), ('time 3: enter both From and To (or press × to take it away).', true));
    expect(e.addTime(r), false, reason: 'the last time is not whole yet');
    e.typeTime(r, 2, 0, '18:30');
    e.typeTime(r, 2, 1, '19:00');
    c = e.calc();
    expect((c.figs[0].timeNote, c.figs[0].wh, c.bad), ('', 6.5, 0));
    expect(r.tSlots, '10:00-13:00,14:00-17:30,18:30-19:00');
    // a time before the one above it ends: red with the server's words
    e.typeTime(r, 1, 0, '12:00');
    c = e.calc();
    expect(c.figs[0].timeNote, 'time 2 (12:00 – 17:30) starts before time 1 ends (13:00) – the times must be in the order they were worked, without overlap.');
    e.typeTime(r, 1, 0, '14:00');
    // × on time 3 and time 2: one time left – sent as its one time (the split is not kept), the break typed
    e.removeTime(r, 2);
    e.removeTime(r, 1);
    expect((r.tStart, r.tEnd, r.tSlots, r.tBrk), ('10:00', '13:00', '', 30));
    row = (e.save().body['rows'] as List).first as Map;
    expect((row['tStart'], row['tEnd'], row['tBreak']), ('10:00', '13:00', 30));
    expect(row['tSlots'], [['10:00', '13:00']]);
  });

  test('(3.243.0, Mechanical update-363) his 23-10: a row with two times and "work 2 of this day" – a time of the first row changed; both rows saved as ONE entry with every time', () {
    final d = fx('ex200');
    (d['machine'] as Map<String, dynamic>).addAll(<String, dynamic>{'unit': 'Time', 'worksOn': ['Time'], 'modes': ['Time'], 'modesX': <String>[], 'lbFormat': 'G', 'meterHr': false, 'meterKm': false});
    final r0 = (d['rows'] as List)[0] as Map<String, dynamic>;
    r0.addAll({'mode': 'Time', 'unit': 'Time', 'ohr': '', 'chr': '', 'whr': 5.5, 'tStart': '09:00', 'tEnd': '15:30', 'tBrk': 60, 'tSlots': '09:00-13:00,14:00-15:30', 'itemWork': <String, Object?>{}});
    (d['rows'] as List).removeAt(1);
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    final n = e.addWork(e.rows[0])!;
    e.type(n, 'tStart', '17:30');
    e.type(n, 'tEnd', '18:20');
    e.pressWork(n, 'hr', 'Breaker');
    e.typeTime(e.rows[0], 1, 1, '16:00');
    final c = e.calc();
    expect((c.figs[0].wh, c.figs[1].wh, c.bad), (6, 0.83, 0));
    final row = (e.save().body['rows'] as List).first as Map;
    expect(row['tSlots'], [['09:00', '13:00'], ['14:00', '16:00'], ['17:30', '18:20']]);
    expect(((row['items'] as Map)['_parts'] as List).map((q) => '${q['n']} ${q['ts']} ${q['tb']}'), ['Bucket 09:00-13:00,14:00-16:00 0', 'Breaker 17:30-18:20 0'], reason: 'the first row keeps its two times, as they are now');
  });

  test('(Mechanical update-146, 23-10-2026 "sagle machinery la ha rule ghe") a tipper on KM: + work in this shift; its rows follow each other; saved as ONE entry that keeps them', () {
    final e = LogEdit(kmData(), superUser: false, today: '2026-10-16');
    final n = e.addWork(e.rows[1]);
    expect(n, isNotNull, reason: 'one work in its BOQ (none here) – before: no "+ work", "two entries on Full Day"');
    expect(e.addWorkSay(n!), 'Row added for another work of 29-09-2026 (Full Day): type its Close – it starts where the row above closed.');
    expect((n.okm, n.ckm), (1150, 1150));
    e.type(n, 'ckm', 1180);
    e.type(n, 'work', 'CARTING');
    var c = e.calc();
    expect((c.bad, c.figs[2].slotNote), (0, ''));
    expect(e.rows[3].okm, 1180, reason: 'the 30th follows the new last Close of the 29th');
    e.type(n, 'okm', 1160);
    c = e.calc();
    expect(c.figs[2].note, startsWith('This work starts where the row above closed: 1,150'), reason: 'a gap: the KM between belong to a row');
    e.type(n, 'okm', 1150);
    final row = (e.save().body['rows'] as List).firstWhere((r) => r['date'] == '2026-09-29') as Map;
    expect((row['openingKm'], row['closingKm'], row['work']), (1100, 1180, 'CARTING'));
    expect((row['items'] as Map)['_parts'], [
      {'n': '', 'q': 50, 'c': '', 'p': '', 'f': '', 't': '', 'w': '', 'k': 'km'},
      {'n': '', 'q': 30, 'c': '', 'p': '', 'f': '', 't': '', 'w': 'CARTING', 'k': 'km'},
    ]);
  });

  test('(Mechanical update-146) by trips: + work – its trips; the same row twice is a duplicate; saved as ONE entry of all the trips; Idle beside a work says why', () {
    final d = kmData();
    (d['machine'] as Map<String, dynamic>).addAll(<String, dynamic>{'unit': 'Trip', 'worksOn': ['Trip'], 'modes': ['Trip'], 'meterKm': false, 'meterHr': false});
    d['rows'] = [
      for (final r in (d['rows'] as List).cast<Map<String, dynamic>>().take(1)) {...r, 'unit': 'Trip', 'mode': 'Trip', 'okm': '', 'ckm': '', 'trip': 5, 'challan': 'T1', 'work': 'SOIL'},
    ];
    d['prevKm'] = '';
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    final n = e.addWork(e.rows[0])!;
    expect(e.addWorkSay(n), 'Row added for another work of 28-09-2026 (Full Day): type its trips, challan and work.');
    e.type(n, 'trip', 5);
    e.type(n, 'challan', 'T1');
    e.type(n, 'work', 'SOIL');
    var c = e.calc();
    expect(c.figs[1].slotNote, '28-09-2026 Full Day: the same as row 1 of this shift (the same trips, challan, chainage and work) – the same work is not saved twice.');
    e.type(n, 'trip', 3);
    e.type(n, 'challan', 'T2');
    e.type(n, 'work', 'MURUM');
    c = e.calc();
    expect(c.bad, 0);
    final row = (e.save().body['rows'] as List).first as Map;
    expect((row['mode'], row['trip'], row['challan'], row['work']), ('Trip', 8, 'T1 / T2', 'SOIL / MURUM'));
    expect([for (final p in (row['items'] as Map)['_parts'] as List) (p['k'], p['q'], p['c'])], [('trip', 5, 'T1'), ('trip', 3, 'T2')]);
    // a day without work beside a work of the same shift: said, not "two entries"
    e.change(n, 'mode', 'Idle');
    expect(e.calc().figs[1].slotNote, '28-09-2026 Full Day: Idle is the whole shift – it cannot be one of two rows of the same shift. Keep one row for it (or make one Day and the other Night).');
  });

  test('(Mechanical update-146) read in KM + Hrs: each row keeps its own hours (o); opened again as its rows', () {
    final d = kmData();
    (d['machine'] as Map<String, dynamic>).addAll(<String, dynamic>{'unit': 'KM + Hrs', 'worksOn': ['KM', 'Hrs'], 'modes': ['KM', 'Hrs', 'KM + Hrs'], 'meterKm': true, 'meterHr': true, 'hrStd': 4});
    d['rows'] = [for (final r in (d['rows'] as List).cast<Map<String, dynamic>>().take(1)) {...r, 'unit': 'KM + Hrs', 'mode': 'KM + Hrs', 'ohr': 100, 'chr': 103}];
    d['prevHr'] = 100;
    var e = LogEdit(d, superUser: false, today: '2026-10-16');
    final n = e.addWork(e.rows[0])!;
    expect((n.okm, n.ohr), (1100, 103));
    e.type(n, 'ckm', 1130);
    e.type(n, 'chr', 107);
    expect(e.calc().bad, 0);
    final row = (e.save().body['rows'] as List).first as Map;
    expect((row['openingKm'], row['closingKm'], row['openingHr'], row['closingHr']), (1000, 1130, 100, 107));
    expect([for (final p in (row['items'] as Map)['_parts'] as List) (p['k'], p['q'], p['o'])], [('km', 100, 3), ('km', 30, 4)]);
    // opened again (the server's rows): each row its own hours
    final r0 = (d['rows'] as List)[0] as Map<String, dynamic>;
    r0.addAll({'ckm': 1130, 'chr': 107, 'itemParts': [{'n': '', 'q': 100, 'k': 'km', 'o': 3}, {'n': '', 'q': 30, 'k': 'km', 'o': 4}]});
    e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect([for (final r in e.rows) (r.okm, r.ckm, r.ohr, r.chr)], [(1000, 1100, 100, 103), (1100, 1130, 103, 107)]);
  });

  test('(Mechanical update-146 review) a typed item on rows without a work picked comes back on its rows; untouched – sent back as loaded; changed – each row keeps its own', () {
    final d = kmData();
    d['boqItems'] = {'2026-09-29': [{'name': 'CARTING', 'basis': 'Per KM', 'qty': 'typed'}]};
    final r1 = (d['rows'] as List)[1] as Map<String, dynamic>;
    r1.addAll({'itemWork': {'CARTING': 50}, 'itemParts': [{'n': '', 'q': 20, 'k': 'km'}, {'n': '', 'q': 30, 'k': 'km'}]});
    var e = LogEdit(d, superUser: false, today: '2026-10-16');
    final rs = e.rows.where((r) => r.date == '2026-09-29').toList();
    expect([for (final r in rs) r.items['CARTING']], [20, 30], reason: 'saved before the rows kept it: shared out over the rows, each up to its KM');
    expect(e.calc().bad, 0);
    var row = (e.save().body['rows'] as List).firstWhere((r) => r['date'] == '2026-09-29') as Map;
    expect((row['items'] as Map)['CARTING'], 50);
    expect([for (final p in (row['items'] as Map)['_parts'] as List) p['x']], [null, null], reason: 'not touched: sent back as it was loaded');
    e.type(rs[1], 'work', 'MORE');
    row = (e.save().body['rows'] as List).firstWhere((r) => r['date'] == '2026-09-29') as Map;
    expect([for (final p in (row['items'] as Map)['_parts'] as List) p['x']], [{'CARTING': 20}, {'CARTING': 30}]);
    // opened again with x: each row exactly what it had
    r1['itemParts'] = [{'n': '', 'q': 20, 'k': 'km', 'x': {'CARTING': 5}}, {'n': '', 'q': 30, 'k': 'km', 'x': {'CARTING': 45}}];
    e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect([for (final r in e.rows.where((r) => r.date == '2026-09-29')) r.items['CARTING']], [5, 45]);
  });

  test('(Mechanical update-146 review) trips with two works (SOIL / MURUM): each row ONE of them – pressed, sent as its work', () {
    final d = kmData();
    (d['machine'] as Map<String, dynamic>).addAll(<String, dynamic>{'unit': 'Trip', 'worksOn': ['Trip'], 'modes': ['Trip'], 'meterKm': false, 'meterHr': false});
    d['boqItems'] = {'2026-09-28': [{'name': 'SOIL', 'basis': 'Per Trip', 'qty': 'typed'}, {'name': 'MURUM', 'basis': 'Per Trip', 'qty': 'rest'}]};
    d['rows'] = [for (final r in (d['rows'] as List).cast<Map<String, dynamic>>().take(1)) {...r, 'unit': 'Trip', 'mode': 'Trip', 'okm': '', 'ckm': '', 'trip': 5, 'itemWork': {'SOIL': 5}}];
    d['prevKm'] = '';
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    final n = e.addWork(e.rows[0])!;
    e.type(n, 'trip', 3);
    expect(e.calc().figs[1].slotNote, '28-09-2026 Full Day: each row of this shift is ONE work – press SOIL / MURUM (not Split).');
    e.pressWork(n, 'trip', 'MURUM');
    expect(e.calc().bad, 0);
    final row = (e.save().body['rows'] as List).first as Map;
    expect(row['trip'], 8);
    expect([for (final p in (row['items'] as Map)['_parts'] as List) (p['n'], p['q'], p['k'])], [('SOIL', 5, 'trip'), ('MURUM', 3, 'trip')]);
  });

  test('A water tanker: the trips, what is wrong before saving, what is sent', () {
    final t = LtEdit({
      'machine': {'id': 'WT-1', 'owner': 'Jal Agency', 'type': 'Water Tanker'},
      'from': '2026-10-01', 'to': '2026-10-31',
      'trips': [
        {'date': '2026-10-02', 'shift': 'Day', 'c': 'W-1', 'a': '08:00', 'b': '08:40', 'ch': '12+500', 'u': 'Curing', 'old': 0},
      ],
      'days': [{'date': '2026-10-03', 'shift': 'Day', 'status': 'Breakdown'}], 'locks': [],
    }, superUser: false, today: '2026-10-16');
    expect(t.info, 'Agency: Jal Agency  |  01-10-2026 to 31-10-2026  |  Without trips: 03-10-2026 Day (Breakdown)');
    expect(t.dirty, false);
    final n = t.add();
    expect((n.date, n.shift), ('2026-10-02', 'Day'));
    expect(t.dirty, false, reason: 'an empty row is nothing');
    n
      ..c = 'w-1'
      ..a = '08:20'
      ..b = '09:00';
    expect(t.dirty, true);
    expect(t.problems().map((x) => x.$2), ['Row 2: DUPLICATE challan w-1 – also in row 1.', 'Row 2: DUPLICATE time – 08:20–09:00 falls on row 1 (08:00–08:40).']);
    n
      ..c = 'W-2'
      ..a = '09:00'
      ..b = '';
    expect(t.problems().map((x) => x.$2), ['Row 2: enter the Unload time.']);
    n.b = '09:30';
    expect(t.problems(), isEmpty);
    expect((t.body()['trips'] as List).last, {'date': '2026-10-02', 'shift': 'Day', 'c': 'W-2', 'a': '09:00', 'b': '09:30', 'ch': '', 'u': '', 'old': 0});
    expect(t.nightTrips, 0);
  });

  // ---------- the Log Book print: the same sheets as the web ----------
  final cases = jsonDecode(File('test/fixtures/lbprint/web_sheets.json').readAsStringSync()) as List;
  for (final c0 in cases) {
    final c = (c0 as Map).cast<String, dynamic>();
    test('Log Book print "${c['name']}" – the same sheets as the web prints', () {
      final ms = (c['machines'] as Map).cast<String, dynamic>();
      final p = logBookPrint(
        rows: [for (final r in c['rows'] as List) (r as Map).cast<String, dynamic>()],
        from: '${c['from']}',
        to: '${c['to']}',
        head: '${c['head']}',
        site: '${c['site']}',
        extra: c['extra'] as Map,
        machine: (no) => (ms[no] as Map?)?.cast<String, dynamic>(),
        fmtF: '${c['fmt']}',
        sample: '${c['sample']}',
        dieselRate: c['dieselRate'] as num,
        idle: c['idle'] as Map?,
      );
      final a = p.html.indexOf('<div class="sheet">') + '<div class="sheet">'.length, b = p.html.lastIndexOf('</div></body>');
      expect(diffAt('${c['sheets']}', p.html.substring(a, b)), '');
      expect(p.title, c['title']);
    });
  }
  test('(3.32.0) a saved bill\'s Log Book: its note printed above the sheets (the sheets themselves the same)', () {
    final c = (cases.first as Map).cast<String, dynamic>(), ms = (c['machines'] as Map).cast<String, dynamic>();
    LbPrint make(String note) => logBookPrint(
          rows: [for (final r in c['rows'] as List) (r as Map).cast<String, dynamic>()],
          from: '${c['from']}',
          to: '${c['to']}',
          head: '${c['head']}',
          site: '${c['site']}',
          extra: c['extra'] as Map,
          machine: (no) => (ms[no] as Map?)?.cast<String, dynamic>(),
          fmtF: '${c['fmt']}',
          sample: '${c['sample']}',
          dieselRate: c['dieselRate'] as num,
          idle: c['idle'] as Map?,
          note: note,
        );
    const n = '<div class="ev-note">Log Book as submitted with RA Bill 7 – kept with the bill, never changed afterwards.</div>';
    final p = make(n), q = make('');
    expect(p.html, contains('<div class="sheet">$n<section class="lbsheet">'));
    expect(p.sheets, q.sheets);
    expect(p.html.replaceFirst(n, ''), q.html);
    expect(p.html, contains('.ev-note { font: 9pt/1.35 Arial, sans-serif;'));
  });

  /* (Mechanical update-349, 15-12-2026) a car read in KM whose BOQ pays "Over time" per hour – his words: "km pn haw aste ani time pn haw aste …
   * same day madhe km and overtime as 2 entry krtoy … erro nakoy 2 ni pn save krta yaw": Time is offered for that date (Time NOT ticked), its
   * overtime by Time beside its KM in the same shift – no red, saved as ONE entry by KM that keeps both rows (the server's update-349). */
  Map<String, dynamic> otData() {
    final d = kmData();
    final ot = [
      {'name': 'Monthly rent', 'basis': 'Monthly', 'qty': ''},
      {'name': 'Over time', 'basis': 'Per Hour', 'qty': 'typed'},
    ];
    d['boqItems'] = {'2026-09-29': ot, '2026-09-30': ot};
    return d;
  }

  test('(Mechanical update-349) a car on KM: + work in this shift by Time – its overtime 18:00 – 20:30, Over time 2.5: no red, ONE entry by KM with both rows', () {
    final e = LogEdit(otData(), superUser: false, today: '2026-10-16');
    expect(e.waysOf(e.rows[0]).contains('Time'), false, reason: '28-09: its BOQ pays nothing per hour that day');
    expect(e.waysOf(e.rows[1]).take(2).toList(), ['KM', 'Time'], reason: '29-09: Time offered for its overtime (not ticked in Asset Master)');
    final n = e.addWork(e.rows[1])!;
    e.change(n, 'mode', 'Time');
    e.type(n, 'tStart', '18:00');
    e.type(n, 'tEnd', '20:30');
    n.items['Over time'] = 2.5;
    final c = e.calc(), i = e.rows.indexOf(n);
    expect((c.bad, c.figs[i].slotNote, c.figs[e.rows.indexOf(e.rows[1])].slotNote), (0, '', ''));
    expect(c.figs[i].need, 0, reason: 'its diesel is that of the KM – no hour standard for the row by Time');
    final row = (e.save().body['rows'] as List).firstWhere((r) => r['date'] == '2026-09-29') as Map;
    expect((row['mode'], row['openingKm'], row['closingKm']), ('KM', 1100, 1150));
    final its = row['items'] as Map;
    expect(its['Over time'], 2.5);
    expect(its['_parts'], [
      {'n': '', 'q': 50, 'c': '', 'p': '', 'f': '', 't': '', 'w': '', 'k': 'km'},
      {'n': '', 'q': 2.5, 'c': '', 'p': '', 'f': '', 't': '', 'w': '', 'm': 'T', 'ts': '18:00-20:30', 'tb': 0, 'x': {'Over time': 2.5}},
    ]);
    // two rows by Time at the same time: red
    final n2 = e.addWork(n)!;
    e.change(n2, 'mode', 'Time');
    e.type(n2, 'tStart', '19:00');
    e.type(n2, 'tEnd', '21:00');
    expect(e.calc().figs[e.rows.indexOf(n2)].slotNote, contains('is at the same time as row 2 of this shift'));
  });

  /* (3.225.0, Mechanical update-357) such an entry – a KM row and a row by Time in one shift, the BOQ paying its Over time per hour – opens as ONE
   * KM row with its overtime From – To (the web's lxOtMerge); printed as before: its KM on its KM row, its hours on its row by Time. */
  test('(Mechanical update-349 / 357) such an entry opens as ONE KM row with its overtime From – To – also when its row by Time came first; printed: its KM on its KM row, its hours on its row by Time', () {
    final d = otData();
    final r1 = (d['rows'] as List)[1] as Map<String, dynamic>, r2 = (d['rows'] as List)[2] as Map<String, dynamic>;
    r1['whr'] = 2.5;
    r1['itemWork'] = {'Over time': 2.5, '_parts': []};
    r1['itemParts'] = [
      {'n': '', 'q': 50, 'k': 'km'},
      {'n': '', 'q': 2.5, 'k': 'hr', 'm': 'T', 'ts': '18:00-20:30', 'x': {'Over time': 2.5}},
    ];
    r2['whr'] = 1.5;
    r2['itemWork'] = {'Over time': 1.5, '_parts': []};
    r2['itemParts'] = [
      {'n': '', 'q': 1.5, 'k': 'hr', 'm': 'T', 'ts': '06:00-07:30', 'x': {'Over time': 1.5}},
      {'n': '', 'q': 50, 'k': 'km'},
    ];
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    // a number as the page shows it: 1100.0 → 1100 (the Start of a row worked out from the entry's Start is a double)
    String n(Object? v) => v is num && v == v.roundToDouble() ? '${v.toInt()}' : '${v ?? ''}';
    String say(LxRow r) => '${r.date.substring(8)} ${e.way(r)} ${n(r.okm)}-${n(r.ckm)} ${r.tStart}-${r.tEnd}';
    expect(e.rows.map(say).toList(), ['28 KM 1000-1100 -', '29 KM 1100-1150 -', '30 KM 1150-1200 -']);
    expect([for (final r in e.rows) '${r.otOn} ${r.otFrom}-${r.otTo}'], ['false -', 'true 18:00-20:30', 'true 06:00-07:30']);
    expect(e.calc().bad, 0);
    final pr = lbWorkRows({...r1, 'itemQty': [{'n': 'Monthly rent', 'q': 1, 'k': 'day'}, {'n': 'Over time', 'q': 2.5, 'k': 'hr'}], 'wkm': 50})!;
    expect([for (final y in pr) '${y['mode']} ${n(y['okm'])}-${n(y['ckm'])} km ${n(y['wkm'])} hr ${n(y['whr'])}'], ['KM 1100-1150 km 50 hr ', 'Time - km  hr 2.5']);
  });

  /* (3.224.0, Mechanical update-355; 3.225.0, update-357 – his words: "over time user fkt time fill krel baki tr auto asel … km ani overtime mix zaley
   * tr he proper de") a car with "Overtime" ticked in Asset Master: its KM row alone in its shift takes ONE overtime From – To; its only work per
   * hour fills by itself; sent as "_otT" (the server works out its hours); an entry of before keeps its typed hours; not ticked: "too many" as
   * before, with the way to the tick; update-349's KM + Time rows of one shift are ONE row with its From – To. */
  test('(Mechanical update-357) Overtime ticked: From 18:00 To 21:00 on a KM row – Over time 3 by itself, sent with its From – To; an entry of before typed; not ticked: too many + how to tick it', () {
    final d = otData();
    (d['machine'] as Map)['overtime'] = true;
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect((e.otCan(e.rows[1]), e.otAutoName(e.rows[1])), (true, 'Over time'));
    e.otSet(e.rows[1], true);
    e.type(e.rows[1], 'otFrom', '18:00');
    e.type(e.rows[1], 'otTo', '18:00');
    expect(e.calc().figs[1].otBad, 'Overtime: its From and To are the same – type when it ended.');
    e.type(e.rows[1], 'otTo', '21:00');
    final c = e.calc();
    expect((c.bad, c.figs[1].box?.bad ?? '', c.figs[1].ot, e.rows[1].items['Over time'], c.tot), (0, '', 3, 3, 3));
    expect(c.figs[1].total, '50 km\n+ 3 hr OT');
    final row = (e.save().body['rows'] as List).firstWhere((r) => r['date'] == '2026-09-29') as Map;
    expect((row['mode'], row['openingKm'], row['closingKm']), ('KM', 1100, 1150));
    expect(row['items'], {'Over time': 3, '_otT': '18:00-21:00'});
    // past midnight: 22:00 – 01:30 = 3.5
    e.type(e.rows[1], 'otFrom', '22:00');
    e.type(e.rows[1], 'otTo', '01:30');
    expect((e.calc().figs[1].ot, e.rows[1].items['Over time']), (3.5, 3.5));
    // taken off (×): sent without it – the works with nothing in Over time
    e.otSet(e.rows[1], false);
    e.calc();
    final off = (e.save().body['rows'] as List).firstWhere((r) => r['date'] == '2026-09-29') as Map;
    expect((off['items'] as Map).containsKey('_otT'), false);
    // an entry of before (update-355): its hours typed stay typed until a From – To is given
    final d2 = otData();
    (d2['machine'] as Map)['overtime'] = true;
    ((d2['rows'] as List)[1] as Map)['itemWork'] = {'Over time': 2, '_ot': 2};
    final o = LogEdit(d2, superUser: false, today: '2026-10-16');
    expect((o.rows[1].otTyped, o.rows[1].items.containsKey('_ot'), o.otAutoName(o.rows[1])), (true, false, ''));
    final oc = o.calc();
    expect((oc.bad, oc.figs[1].ot, oc.figs[1].changed), (0, 2, false));
    // the same row on a car NOT ticked: as before – red, with the way to the tick; no "+ Overtime"
    final n = LogEdit(otData(), superUser: false, today: '2026-10-16');
    n.typeItem(n.rows[1], 'Over time', 3);
    final nb = n.calc().figs[1].box!.bad;
    expect(nb, 'Items have 3 hr but the entry has only 0 hr. For overtime on its KM entry: tick "Overtime" in its Asset Master.');
    expect(n.otAutoName(n.rows[1]), '');
    // ticked, but the KM row is one of two rows of its shift (update-349's row by Time beside it): its hours are those of its rows, as before
    final g = LogEdit(otData()..['machine'] = {...(otData()['machine'] as Map), 'overtime': true}, superUser: false, today: '2026-10-16');
    final w2 = g.addWork(g.rows[1])!;
    g.change(w2, 'mode', 'Time');
    g.type(w2, 'tStart', '18:00');
    g.type(w2, 'tEnd', '20:00');
    g.typeItem(g.rows[1], 'Over time', 3);
    expect((g.otCan(g.rows[1]), g.calc().figs[1].box!.bad), (false, 'Items have 3 hr but the entry has only 0 hr.'), reason: 'not alone in its shift: no hours of its own (and ticked – no hint)');
  });

  test('(Mechanical update-357) an entry of before – its KM and its overtime as a row by Time – is ONE row with its From – To; unchanged it stays as saved; changed: one KM entry with its From – To', () {
    final d = otData();
    (d['machine'] as Map)['overtime'] = true;
    final r1 = (d['rows'] as List)[1] as Map;
    r1['itemWork'] = {'Over time': 2, '_parts': [
      {'n': '', 'q': 50, 'k': 'km'},
      {'n': '', 'q': 2, 'm': 'T', 'ts': '18:00-20:00', 'x': {'Over time': 2}},
    ]};
    r1['itemParts'] = [
      {'n': '', 'q': 50, 'k': 'km'},
      {'n': '', 'q': 2, 'm': 'T', 'ts': '18:00-20:00', 'x': {'Over time': 2}},
    ];
    final e = LogEdit(d, superUser: false, today: '2026-10-16');
    expect(e.rows.length, 3, reason: 'one row, not two');
    final r = e.rows[1];
    expect((r.mode, r.otOn, r.otFrom, r.otTo), ('KM', true, '18:00', '20:00'));
    expect(r.items, {'Over time': 2});
    var c = e.calc();
    expect((c.bad, c.chg, c.figs[1].ot), (0, 0, 2), reason: 'nothing changed');
    var row = (e.save().body['rows'] as List).firstWhere((x) => x['date'] == '2026-09-29') as Map;
    expect((row['same'], row.containsKey('joinRows')), (true, false), reason: 'kept exactly as it was saved');
    e.type(r, 'otTo', '21:00');
    c = e.calc();
    expect((c.bad, c.chg, r.items['Over time']), (0, 1, 3));
    row = (e.save().body['rows'] as List).firstWhere((x) => x['date'] == '2026-09-29') as Map;
    expect(row['same'], false);
    expect(row['items'], {'Over time': 3, '_otT': '18:00-21:00'}, reason: 'one KM entry with its From – To – no rows any more');
    // a row by Time with something of its own (a challan): not merged – two rows, as before
    final d2 = otData();
    final r2x = (d2['rows'] as List)[1] as Map;
    r2x['itemParts'] = [
      {'n': '', 'q': 50, 'k': 'km'},
      {'n': '', 'q': 2, 'm': 'T', 'ts': '18:00-20:00', 'c': 'CH-9', 'x': {'Over time': 2}},
    ];
    expect(LogEdit(d2, superUser: false, today: '2026-10-16').rows.length, 4);
  });
}
