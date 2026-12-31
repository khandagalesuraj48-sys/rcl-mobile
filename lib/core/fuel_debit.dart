/* FUEL DEBIT CHECK (3.271.0 – Mechanical update-393 / 394, 31-12-2026; his words: "A machine cha debit rahun gela … compny che nuksan"; "report party wise month wise"; "month from to"; then
 * "he samjawayla khup heavy aahe easy kr"): the diesel given to other parties' machinery that no bill has debited yet. EVERY figure is the server's (fuelDebitCheck, fuelDebitParty); here only the web's
 * own words of a party, a machinery and a month (App.html fdEasy, fdParty, fdOutSplit). */
import 'bill_reports.dart' show brMonthName;
import 'format.dart' show showDate;
import 'lb_print.dart' show fmt, r0;
import 'log_edit.dart' show r2;
import 'rdoc.dart' show RCell, RDoc, RKind, RRow, RTable;

num _n(Object? v) => v is num ? v : (num.tryParse('${v ?? ''}'.trim()) ?? 0);
String _s(Object? v) => v == null ? '' : '$v';
List<Map<String, dynamic>> mapsOf(Object? l) => [for (final x in (l as List? ?? const []).whereType<Map>()) x.cast<String, dynamic>()];

String fdL(Object? q) => '${fmt(_n(q))} L';
String fdR(Object? a) => '₹${fmt(r0(_n(a)))}';

/// company diesel given, nothing in the Log Book
bool fdNoLog(Object? w) => w is Map && _n(w['days']) > 0 && _n(w['noLog']) == _n(w['days']);
String fdWork(Object? w) {
  if (w is! Map || _n(w['days']) == 0) return '–';
  final d = '${fmt(_n(w['days']))} day${_n(w['days']) == 1 ? '' : 's'}';
  if (fdNoLog(w)) return 'diesel on $d, no Log Book entry';
  final l = [if (_n(w['hr']) != 0) '${fmt(_n(w['hr']))} hr', if (_n(w['km']) != 0) '${fmt(_n(w['km']))} km', if (_n(w['hr']) == 0 && _n(w['km']) == 0 && _n(w['trip']) != 0) '${fmt(_n(w['trip']))} trips'];
  return l.isEmpty ? d : l.join(' + ');
}

bool fdOpen(Map r) => _n((r['open'] as Map?)?['days']) > 0;
num fdSum(Iterable<Map> l, String k) => r2(l.fold<num>(0, (a, r) => a + _n(r[k])));

/// one line a party, the biggest first
class FdLine {
  const FdLine(this.party, this.rows, this.sort);
  final String party;
  final List<Map<String, dynamic>> rows;
  final num sort;
  String get names => rows.length > 2 ? '${rows.length} machinery' : rows.map((r) => _s(r['no'])).join(', ');
}

List<FdLine> fdBy(List<Map<String, dynamic>> l, num Function(List<Map<String, dynamic>>) amt) {
  final p = <String>[for (final r in l) _s(r['party'])].toSet();
  return [
    for (final x in p)
      () {
        final rows = [for (final r in l) if (_s(r['party']) == x) r];
        return FdLine(x, rows, amt(rows));
      }()
  ]..sort((a, b) => b.sort != a.sort ? b.sort.compareTo(a.sort) : a.party.compareTo(b.party));
}

/// the three lists of the easy view: to be debited · only the bill is left · this month so far
class FdEasy {
  FdEasy(List<Map<String, dynamic>> r)
      : pen = [for (final x in r) if (_n(x['pend']) > 0) x],
        run = [for (final x in r) if (_n(x['run']) > 0) x],
        opn = [for (final x in r) if (fdOpen(x) && x['openRun'] != true && !(_n(x['pend']) > 0)) x];
  final List<Map<String, dynamic>> pen, run, opn;
  List<FdLine> get debit => fdBy(pen, (x) => fdSum(x, 'pendAmt'));
  List<FdLine> get bill => fdBy(opn, (x) => fdSum(x, 'given'));
  List<FdLine> get month => fdBy(run, (x) => fdSum(x, 'runAmt'));
}

/// a month of a machinery: what stands in its box – (tone, the figure, the words)
(String, String, String) fdBox(Map? c, String k, String now) {
  if (c == null || (_n(c['given']) == 0 && _n((c['open'] as Map?)?['days']) == 0)) return ('na', '–', 'No diesel');
  final by = [for (final b in mapsOf(c['bills'])) 'RA ${b['no']}', for (final b in mapsOf(c['outs'])) 'Outside ${b['no']}'].join(', '), left = [for (final x in (c['leftOut'] as List? ?? const [])) '$x'];
  if (_n(c['pend']) > 0) {
    final late = mapsOf(c['issues']).firstWhere((i) => _s(i['late']).isNotEmpty, orElse: () => {});
    return ('bad', '${fdL(c['pend'])} pending', _n(c['debited']) > 0 ? (_n(c['late']) > 0 || c['late'] == true ? 'entered after RA ${_s(late['late'])}' : 'Partial · $by') : left.isNotEmpty ? 'Left out of RA ${left.join(', ')}' : 'No bill');
  }
  if (_n(c['run']) > 0) return ('low', fdL(c['run']), 'Month running');
  if (_n(c['due']) > 0) return _n(c['skipped']) >= _n(c['due']) - 0.005 ? ('na', fdL(c['due']), 'Not to be debited') : ('ok', fdL(c['due']), 'Debited${by.isEmpty ? '' : ' · $by'}');
  if (_n((c['open'] as Map?)?['days']) > 0) return ('low', _n(c['given']) > 0 ? fdL(c['given']) : fdWork(c['open']), k == now ? 'Month running' : 'Bill pending');
  final cov = [for (final b in mapsOf(c['covered'])) '${b['no']}'];
  return ('ok', fdL(c['given']), 'Company diesel${cov.isEmpty ? '' : ' · RA ${cov.join(', ')}'}');
}

/// everything of the party that can be laid on an outside bill (a correction: with what that bill holds now)
List<Map<String, dynamic>> fdOutList(Map p, String id) {
  final o = id.isEmpty ? null : mapsOf(p['out']).firstWhere((x) => x['id'] == id, orElse: () => {}), out = <Map<String, dynamic>>[];
  for (final m in mapsOf(p['machines'])) {
    final cells = (m['cells'] as Map?) ?? const {};
    for (final k in [for (final x in cells.keys) '$x']..sort()) {
      final c = cells[k] as Map, mine = mapsOf(o?['lines']).where((l) => l['no'] == m['no'] && l['m'] == k).fold<num>(0, (a, l) => a + _n(l['q'])), q = r2(_n(c['pend']) + _n(c['run']) + mine);
      if (q > 0) out.add({'key': '${m['no']}|$k', 'no': m['no'], 'm': k, 'q': q, 'amt': r0(q * _n(c['rate']))});
    }
  }
  return out..sort((a, b) => a['m'] != b['m'] ? _s(a['m']).compareTo(_s(b['m'])) : _s(a['no']).compareTo(_s(b['no'])));
}

/// the money of the outside bill laid on the ticked lines in their order: what each takes, what is over, what stays pending
({Map<String, num> by, num over, num due, num rest}) fdOutSplit(List<Map<String, dynamic>> list, Set<String> on, num amount) {
  num left = r2(amount), due = 0;
  final by = <String, num>{};
  for (final l in list.where((l) => on.contains(l['key']))) {
    final a = _n(l['amt']), t = r2(left < a ? left : a);
    by[_s(l['key'])] = t;
    left = r2(left - t);
    due = r2(due + a);
  }
  return (by: by, over: left, due: due, rest: r2(due - amount));
}

String fdBillWords(Map r) {
  final l = [for (final b in mapsOf(r['bills'])) 'RA ${b['no']}${b['old'] == true ? ' (earlier month)' : ''}', for (final b in mapsOf(r['outs'])) 'Outside ${b['no']}'];
  return l.isNotEmpty ? l.join(', ') : r['outside'] == true ? 'Bill outside ERP' : 'No bill';
}

String fdStateWords(Map r) {
  final pend = _n(r['pend']), late = _n(r['late']), due = _n(r['due']);
  final o = [
    if (pend > 0) late >= pend - 0.005 && late > 0 ? '${fdL(late)} entered after the bill' : _n(r['debited']) > 0 ? 'Partial debit' : 'Debit pending',
    if (_n(r['run']) > 0) 'Month running',
  ];
  if (o.isEmpty && due > 0) o.add(_n(r['skipped']) >= due - 0.005 ? 'Not to be debited' : 'Debited');
  if (fdOpen(r)) o.add(r['openRun'] == true ? 'Bill – month running' : 'Bill pending');
  return o.isNotEmpty ? o.join(', ') : _n(r['given']) > 0 ? 'Billed' : 'OK';
}

/// the machinery-wise table (Print and Excel) – every machinery of the dates, party by party
RDoc fdDoc(List<Map<String, dynamic>> rows, String from, String to) {
  RCell q(Object? v, {String tone = ''}) => RCell(fmt(_n(v)), n: true, value: _n(v), tone: tone);
  final parties = {for (final r in rows) _s(r['party'])};
  RRow tot(String name, List<Map<String, dynamic>> l, RKind k) =>
      RRow([RCell(name, bold: true), const RCell(''), q(fdSum(l, 'given')), q(fdSum(l, 'debited')), q(fdSum(l, 'pend')), q(r0(fdSum(l, 'pendAmt'))), q(fdSum(l, 'run')), const RCell(''), const RCell('')], kind: k);
  return RDoc(
    title: 'Fuel Debit Check',
    period: '${showDate(from)} to ${showDate(to)}',
    portrait: false,
    file: 'Fuel_Debit_Check_${from}_to_$to',
    blocks: [
      RTable(
        sheet: 'Fuel Debit Check',
        head: const ['Machinery', 'Diesel terms', 'Given (L)', 'Debited (L)', 'Pending (L)', 'Pending (₹)', 'This month (L)', 'Bill', 'Status'],
        numCols: const {2, 3, 4, 5, 6},
        rows: [
          for (final p in parties) ...[
            tot(p, [for (final r in rows) if (_s(r['party']) == p) r], RKind.sub),
            for (final r in rows.where((r) => _s(r['party']) == p))
              RRow([
                RCell('${r['no']}${_s(r['type']).isEmpty ? '' : '\n${r['type']}'}', bold: true),
                RCell(_s(r['terms'])),
                q(r['given']),
                q(r['debited']),
                q(r['pend'], tone: _n(r['pend']) > 0 ? 'bad' : ''),
                q(r0(_n(r['pendAmt'])), tone: _n(r['pend']) > 0 ? 'bad' : ''),
                q(r['run']),
                RCell(fdBillWords(r)),
                RCell(fdStateWords(r), tone: _n(r['pend']) > 0 ? 'bad' : ''),
              ]),
          ],
        ],
        foot: rows.isEmpty ? const [] : [tot('Total', rows, RKind.grand)],
      ),
    ],
  );
}

String fdRuleWords(Map r) => r['mode'] == 'fixed' ? 'Fixed ₹${_n(r['val']).toStringAsFixed(2)}' : 'System rate + ₹${_n(r['val']).toStringAsFixed(2)}';
String fdMonth(Object? m) => _s(m).isEmpty ? '–' : brMonthName(_s(m));
