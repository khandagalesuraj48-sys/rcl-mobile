/* MACHINERY BILLING (3.8.0) – the web's own rules (App.html "MACHINERY BILLING"), line by line: one bill per vendor (or per
 * machinery) for a period, built from the Log Book and the diesel / BOQ of the dates (mbMachine, mbFill, mbTotals); the warnings
 * to check before submitting; and the papers of a bill – Abstract of Bill, Tax Invoice, Declaration of GST non-enrolment, Debit
 * Note (diesel) – and a saved debit note (billHtml, taxInvoiceHtml, gstDeclHtml, debitNoteHtml, debitNoteDocHtml). A bill is
 * kept as the same map the web keeps (it is what verifyBills / submitBills are sent and what is saved). */
import 'bill_reports.dart' show brMonthName;
import 'dash.dart' show kDayStatus;
import 'format.dart' show showDate;
import 'lb_print.dart' show fmt, n2, grp, r0, tankLeft, tankText, tankMonthEnd, tcText, itemDaySegs, dayPart, mfhSlabs, fhStarts, slabDay, debitAuto;
import 'log_edit.dart' show r2, js;
import 'print_css.dart';
import 'session.dart' show hasKm, hasHr, kNoReading, otApart;

const kLogoUrl = 'https://i.ibb.co/CpSfBqXX/RCL-LOGO-PDF.png';
const kSketchlineLogo = 'https://i.ibb.co/hF8CPrw3/sketchline.jpg';
const kItemWord = {'hr': 'hr', 'km': 'km', 'trip': 'trips'};

String _s(Object? v) => v == null ? '' : '$v';
bool _blank(Object? v) => v == null || v == '';
num _n(Object? v) => v is num ? v : (num.tryParse(_s(v).trim()) ?? 0);
String _up(Object? t) => _s(t).toUpperCase();
String _key(Object? no) => _s(no).toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
String _nodash(Object? no) => _s(no).replaceAll('-', '');
String _e(Object? s) => js(s).replaceAllMapped(RegExp('[&<>"\']'), (m) => const {'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'}[m[0]]!);
String _mode(Map r) => _s(r['mode']).isNotEmpty ? _s(r['mode']) : _s(r['unit']);
bool _isHol(Map r) => _mode(r) == 'Holiday' || _mode(r) == 'Breakdown';
int _dim(String d) => DateTime(int.parse(d.substring(0, 4)), int.parse(d.substring(5, 7)) + 1, 0).day;
String _dateAdd(String dk, int n) {
  final p = dk.split('-').map(int.parse).toList(), d = DateTime(p[0], p[1], p[2] + n);
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

List<Map<String, dynamic>> _maps(Object? l) => [for (final x in (l as List? ?? const []).whereType<Map>()) x.cast<String, dynamic>()];

/// 28.05.2026 (the bill's way of writing a date).
String mbDot(Object? d) => _blank(d) ? '' : _e(_s(d).split('-').reversed.join('.'));

/// "+ ₹1,234.00" / "− ₹1,234.00"
String corrSgn(num v) => '${v < 0 ? '− ' : '+ '}₹${n2(v.abs())}';

/// (3.75.0, Mechanical update-202) the Log Book of bills made in whole rupees: the bill's own amount and diesel debit of each machinery
/// (logBookPrint's round / figBy) – the web's lbFig.
({bool round, Map<String, Map<String, num>> figBy}) lbFig(Iterable<Map?> bills) {
  var round = false;
  final fig = <String, Map<String, num>>{};
  for (final b in bills) {
    if (b == null || b['round'] != true) continue;
    round = true;
    for (final m in _maps(b['machines'])) {
      // (3.242.0, Mechanical update-361) 'mfh': 1 – the bill was made with Minimum First Hour Billing ON (the web's mfh: true)
      fig[_key(_s(m['noNow']).isNotEmpty ? m['noNow'] : m['no'])] = {'amount': _n(m['amount']), 'excessAmt': _n(m['excessAmt']), if (m['mfh'] == true) 'mfh': 1, if (m['fhr'] == true) 'fhr': 1, if (b['pOnce'] == true || (b['xd'] is Map && _n((b['xd'] as Map)['dsl']) != 0 && (b['xd'] as Map)['dX'] == null)) 'after': 1};
    }
  }
  return (round: round, figBy: fig);
}

/// (3.75.0, Mechanical update-202) an amount of a bill made in whole rupees without paise (1,74,003); else as before (1,74,002.82) – the web's mbA.
String mbA(Map? b, Object? v) => b != null && b['round'] == true && r2(_n(v)) == r2(_n(v)).truncateToDouble() ? grp(_n(v), maxD: 0) : n2(v);

/// What changed in an earlier bill, line by line (work at its rate, diesel debited at its rate).
String corrCalc(Map z) => [
      for (final w in _maps(z['work'])) '${_e(w['unit'])} ${fmt(w['from'])} → ${fmt(w['to'])}${w['rate'] != '' ? ' × ₹${n2(w['rate'])}' : ''} = ${corrSgn(_n(w['amount']))}',
      if (z['diesel'] is Map)
        'Diesel debited ${fmt((z['diesel'] as Map)['from'])} L → ${fmt((z['diesel'] as Map)['to'])} L × ₹${n2((z['diesel'] as Map)['rate'])} = ${corrSgn(-_n((z['diesel'] as Map)['amount']))} <small>(issued ${fmt((z['diesel'] as Map)['issuedFrom'])} → ${fmt((z['diesel'] as Map)['issuedTo'])} L)</small>',
    ].join('<br>');

String billTank(Map b) => _maps(b['machines']).where((m) => m['tank'] is Map && _n((m['tank'] as Map)['applied']) > 0).map((m) => '${_nodash(m['no'])}: ${tankText(m['tank'] as Map)}').join(' | ');
/// (3.72.2, update-199) the month-end tank check of each machinery that needs one, in words (the Abstract's line B, the Debit Note).
String billTc(Map b) => _maps(b['machines'])
    .where((m) => m['tc'] is Map && ((m['tc'] as Map)['need'] == true || (m['tc'] as Map)['final'] == true || _n((m['tc'] as Map)['over']) > 0))
    .map((m) => '${_nodash(m['no'])}: ${tcText(m['tc'] as Map, _s(b['to']))}')
    .join(' | ');
String billFinal(Map b) => _maps(b['machines']).where((m) => _s(m['final']).isNotEmpty).map((m) => '${_nodash(m['no'])}: FINAL BILL – left the site on ${showDate(_s(m['final']))}, the diesel in its tank is debited (nothing left out)').join(' | ');
String billEst(Map b) => _maps(b['machines']).where((m) => m['est'] is Map && _n((m['est'] as Map)['days']) != 0).map((m) {
      final x = m['est'] as Map;
      return '${_nodash(m['no'])} ${x['days']} day(s) ${[if (_n(x['km']) != 0) '${fmt(x['km'])} km', if (_n(x['hr']) != 0) '${fmt(x['hr'])} hr'].join(' + ')}';
    }).join(', ');
String billNoEntry(Map b) => [for (final m in _maps(b['machines'])) for (final x in _maps(m['noEntry'])) '${_nodash(m['no'])} ${showDate(_s(x['d']))} ${fmt(x['q'])} L'].join(', ');

// =====================================================================================================================
//  ONE MACHINERY'S BILL FOR THE DATES (mbMachine) – the same rules as the Log Book print
// =====================================================================================================================
/// (3.225.0, Mechanical update-357) the BOQ of a day pays hours (a line per hour, or a work per hour of an Item-wise BOQ) – then it pays the
/// overtime itself (the web's boqPaysHr / the server's boqPaysHr_).
bool boqPaysHr(Map? b) => b != null && (b['basis'] == 'Per Hour' || (b['items'] as List? ?? const []).any((it) => it is Map && it['basis'] == 'Per Hour'));

Map<String, dynamic> mbMachine(String no, List<Map<String, dynamic>> list0, Map extra, String from, String to, Map<String, dynamic>? Function(String) machine, {String vt = '', bool idlePaid = true, bool rnd = false}) {
  final m = machine(no) ?? <String, dynamic>{'id': no};
  final u = _s(m['unit']).isNotEmpty ? _s(m['unit']) : (list0.isNotEmpty && _s(list0.first['unit']).isNotEmpty ? _s(list0.first['unit']) : 'KM');
  final key = _key(no);
  final bday = ((extra['boq'] as Map?)?[key] as Map?) ?? const {}, iss0 = ((extra['issues'] as Map?)?[key] as Map?) ?? const {};
  bool isIdle(Map r) => _mode(r) == 'Idle';
  final idleDays = list0.where(isIdle).map((r) => r['date']).toSet().length;
  final holidays = list0.where(_isHol).length;
  final list = list0.where((r) => !_isHol(r) && (idlePaid || !isIdle(r))).toList();
  final units = <String, Map<String, num>>{};
  for (final r in list) {
    final x = units.putIfAbsent(_s(r['date']), () => {'day': 0, 'night': 0}), p = dayPart(r);
    if (r['shift'] == 'Night') {
      x['night'] = x['night']! > p ? x['night']! : p;
    } else {
      x['day'] = x['day']! > p ? x['day']! : p;
    }
  }
  final workDays = r2(units.values.fold<num>(0, (a, x) => a + x['day']!)), nights = r2(units.values.fold<num>(0, (a, x) => a + x['night']!));
  final segs = <String, Map<String, dynamic>>{};
  num periodHrs = 0;
  Map? last;
  final zero = <String, List<String>>{}, itemHrs = <String, num>{}, itemNotes = <String>[];
  Map<String, dynamic> seg(String k, Map<String, dynamic> o) => segs.putIfAbsent(k, () => {'qty': 0, 'amount': 0, ...o});
  void add(Map<String, dynamic> s1, num q, num a) {
    s1['qty'] = _n(s1['qty']) + q;
    s1['amount'] = _n(s1['amount']) + a;
  }

  String ways(List<Map> rows) => rows.map(_mode).toSet().join('/');
  final otRate = _n(m['otRate']) > 0 ? _n(m['otRate']) : 0;      // (3.225.0, Mechanical update-357) its overtime rate of Asset Master
  num otNoRate = 0;
  // (3.242.0, Mechanical update-361) Minimum First Hour Billing of Asset Master – the web's mbMachine / the server's billMachineCalc_
  final mf = m['mfh'] == true, mins = <Map<String, dynamic>>[], again = <Map<String, dynamic>>[]; // (3.271.0, update-386) again: another entry the same day
  for (final d in units.keys.toList()..sort()) {
    final x = units[d]!, n = x['day']! + x['night']!, b = bday[d] as Map?;
    final dayRows = list.where((r) => r['date'] == d).toList();
    final hrs = dayRows.fold<num>(0, (s, r) => s + _n(r['whr'])), km = dayRows.fold<num>(0, (s, r) => s + _n(r['wkm'])), trips = dayRows.fold<num>(0, (s, r) => s + _n(r['trip']));
    // (3.225.0, Mechanical update-357) OVERTIME AT ITS ASSET MASTER RATE – the web's mbMachine / the server's billMachineCalc_: the hours of its
    // entries by KM on a day whose BOQ pays no hour – a line "Overtime" of its own; a BOQ with a work per hour pays them at its own rate
    final otH = r2(dayRows.fold<num>(0, (s, r) => s + (_mode(r) == 'KM' ? (_n(r['whr']) > 0 ? _n(r['whr']) : 0) : otApart(r)))); // (3.277.0, update-398: of its other entries – the overtime kept apart)
    if (otH > 0 && (b != null || _n(m['monthlyRate']) != 0) && !boqPaysHr(b)) {
      if (otRate > 0) {
        add(seg('OT', {'unit': 'Hrs', 'rate': otRate, 'item': 'Overtime', 'ot': true}), otH, otRate * otH);
      } else {
        otNoRate = r2(otNoRate + otH);
      }
    }
    final basis = _s(b?['basis']);
    // a BOQ paid per hour / KM / trip on a day whose Log Book has none of that → the day earns nothing: noted for checking
    if (b != null && ((basis == 'Per Hour' && !(hrs > 0)) || (basis == 'Per KM' && !(km > 0)) || (basis == 'Per Trip' && !(trips > 0)))) {
      zero.putIfAbsent(basis, () => []).add('${showDate(d).substring(0, 5)} (${ways(dayRows)})');
    }
    if (b == null) {
      final mr = _n(m['monthlyRate']);
      if (mr != 0) add(seg('legacy|${_dim(d)}', {'unit': 'Days', 'rate': mr / _dim(d), 'monthly': mr}), n, mr / _dim(d) * n);
      continue;
    }
    last = b;
    final bk = '${b['boq']}${_n(b['amendNo']) != 0 ? '/${b['amendNo']}' : ''}';
    if ((b['items'] as List? ?? const []).isNotEmpty) {
      for (final r in dayRows) {
        for (final t in (r['itemOver'] as List? ?? const [])) {
          itemNotes.add('${showDate(d).substring(0, 5)}: $t – correct the items in the Log Book');
        }
        for (final t in (r['itemUnknown'] as List? ?? const [])) {
          itemNotes.add('${showDate(d).substring(0, 5)}: item "$t" is not in the BOQ');
        }
        ((r['itemLeft'] as Map?) ?? const {}).forEach((k, v) => itemNotes.add('${showDate(d).substring(0, 5)}: ${fmt(v)} ${kItemWord[k]} given to no item (not billed)'));
      }
      if (!(itemDaySegs(b, bk, d, dayRows, itemHrs, seg, mfh: mf, mins: mins, fhr: mf, again: again) > 0) && dayRows.any((r) => _mode(r) != 'Idle')) zero.putIfAbsent('Item-wise', () => []).add('${showDate(d).substring(0, 5)} (${ways(dayRows)})');
      continue;
    }
    final rate = _n(b['rate']);
    if (basis == 'Monthly' && _n(b['mdays']) == 26) {
      // (3.207.0, Mechanical update-329) a 26-day month: the rent ÷ 26; a calendar month never more than the rent – the web's mbMachine
      final k26 = '_26|L|${d.substring(0, 7)}', had = itemHrs[k26] ?? 0, room = 26 - had;
      final num t = room <= 0 ? 0 : (n < room ? n : room);
      itemHrs[k26] = had + n;
      if (t > 0) add(seg('$bk|M26', {'unit': 'Days', 'rate': rate / 26, 'monthly': b['rate'], 'note': '26-day month'}), t, rate / 26 * t);
    } else if (basis == 'Monthly') {
      add(seg('$bk|M|${_dim(d)}', {'unit': 'Days', 'rate': rate / _dim(d), 'monthly': b['rate']}), n, rate / _dim(d) * n);
    } else if (basis == 'Per Day') {
      add(seg('$bk|D', {'unit': 'Days', 'rate': b['rate']}), n, rate * n);
    } else if (basis == 'Per KM') {
      add(seg('$bk|K', {'unit': 'KM', 'rate': b['rate']}), km, rate * km);
    } else if (basis == 'Per Trip' && _n(b['nightRate']) > 0) {
      final tN = dayRows.where((r) => r['shift'] == 'Night').fold<num>(0, (s, r) => s + _n(r['trip'])), tD = trips - tN;
      if (tD > 0) add(seg('$bk|T', {'unit': 'Trips', 'rate': b['rate']}), tD, rate * tD);
      if (tN > 0) add(seg('$bk|TN', {'unit': 'Night trips', 'rate': _n(b['nightRate'])}), tN, _n(b['nightRate']) * tN);
    } else if (basis == 'Per Trip') {
      add(seg('$bk|T', {'unit': 'Trips', 'rate': b['rate']}), trips, rate * trips);
    } else if (basis == 'Per Hour') {
      final slabs = _maps(b['slabs']);
      if (slabs.isNotEmpty) {
        final hs = mf && mfhSlabs(slabs, b['slabOn']) ? fhStarts(d, dayRows, '', hrs) : <num>[hrs]; // (3.271.0, update-386)
        if (hs.length > 1) again.add({'d': d, 'n': '', 'h': hs});
        slabDay(slabs: slabs, slabOn: b['slabOn'], hs: hs, start: b['slabOn'] == 'Period' ? periodHrs : 0, mfh: mf, d: d, n: '', mins: mins, seg: (k, sl, note) => seg('$bk|S$k', {'unit': 'Hrs', 'rate': sl['rate'], 'note': note}));
        periodHrs += hrs;
      } else {
        add(seg('$bk|H', {'unit': 'Hrs', 'rate': b['rate']}), hrs, rate * hrs);
      }
    }
  }
  final lines = [
    for (final x in segs.values)
      {'unit': x['unit'], 'qty': r2(_n(x['qty'])), 'rate': r2(_n(x['rate'])), 'amount': rnd ? r0(x['amount']) : r2(_n(x['amount'])), 'monthly': _blank(x['monthly']) || x['monthly'] == 0 ? '' : x['monthly'], 'note': '${_s(x['note'])}${_n(x['again']) > 0 ? ' (another entry the same day: ${_n(x['again']).toInt()}${_n(x['again']) > 1 ? ' times' : ' time'})' : ''}${_n(x['min']) > 0 ? ' (min. 1 hr: ${_n(x['min']).toInt()}${x['minT'] == true ? ' time' : ' day'}${_n(x['min']) > 1 ? 's' : ''})' : ''}', 'item': _s(x['item']), if (x['ot'] == true) 'ot': true, if (_n(x['min']) > 0) 'min': _n(x['min']).toInt(), if (_n(x['again']) > 0) 'again': _n(x['again']).toInt()},
  ].where((x) => _n(x['qty']) != 0 || _n(x['amount']) != 0).toList();
  final zeroWork = [for (final k in zero.keys) {'basis': k, 'days': zero[k]}];
  // (3.207.0, Mechanical update-329) a 26-day month that had more days: the days after the 26th paid day were not paid
  final cut26 = [
    for (final e in itemHrs.entries)
      if (e.key.startsWith('_26|') && e.value > 26) {'what': e.key.split('|')[1], 'month': e.key.split('|')[2], 'days': r2(e.value)}
  ];
  final amount = r2(lines.fold<num>(0, (s, x) => s + _n(x['amount'])));
  // diesel: on a debited day ALL of it is recovered; on a company day only what is above the standard average
  bool isDebit(String d) {
    final bd = bday[d] as Map?;
    if (vt == 'Full Debit' || vt == 'Rental – diesel debit') return true;
    if (vt == 'Rental – company diesel') return false;
    return bd != null ? bd['diesel'] == 'Debit Basis' : m['supply'] == 'Debit Basis';
  }

  final issued = r2(iss0.values.fold<num>(0, (s, x) => s + _n((x as Map?)?['qty'])));
  final debitQty = r2(iss0.keys.map((k) => '$k').where(isDebit).fold<num>(0, (s, d) => s + _n((iss0[d] as Map?)?['qty']))), companyQty = r2(issued - debitQty);
  final own = list.where((r) => !isDebit(_s(r['date']))).toList();
  final tKm = own.fold<num>(0, (s, r) => s + _n(r['wkm'])), tHr = own.fold<num>(0, (s, r) => s + _n(r['whr']));
  final kmStd = _n(m['kmStd']), hrStd = _n(m['hrStd']);
  final stdQty = r2((hasKm(u) && kmStd != 0 ? tKm / kmStd : 0) + (hasHr(u) && hrStd != 0 ? tHr * hrStd : 0));
  final rawExcess = stdQty > 0 ? (r2(companyQty - stdQty) > 0 ? r2(companyQty - stdQty) : 0) : 0;
  // final bill: the machinery left the site (Inactive from a date up to the day after the period) → no "still in the tank" allowance
  final dayAfter = _dateAdd(to, 1), inf = _s(m['inactiveFrom']), inf10 = inf.length > 10 ? inf.substring(0, 10) : inf;
  // (the server's leftOn_: the date it went Inactive – the web page names the same date)
  final leftOn = m['status'] == 'Inactive' && inf10.isNotEmpty ? inf10 : '';
  final fin = (m['status'] == 'Inactive' && inf10.isNotEmpty && inf10.compareTo(dayAfter) <= 0) || _maps(m['earlier']).any((p) => _s(p['until']).compareTo(from) > 0 && _s(p['until']).compareTo(dayAfter) <= 0);
  // (3.72.2, update-199) a period of the month-end tank check rule: the check decides (a machinery with a standard); before it – the last fill
  final tc = extra['checks'] is Map && ((hasKm(u) && kmStd > 0) || (hasHr(u) && hrStd > 0)) ? tankMonthEnd(m, no, extra, companyQty, stdQty, fin) : null;
  final tank = fin || extra['checks'] is Map ? null : tankLeft(m, u, own, iss0, isDebit, rawExcess);
  final excessQty = tc != null ? r2(_n(tc['debit'])) : r2(rawExcess - (tank != null ? _n(tank['applied']) : 0));
  final autoRate = debitAuto(extra, key), manRate = _n(extra['manualRate']) > 0 ? r2(_n(extra['manualRate'])) : 0;
  final dRate = manRate > 0 ? manRate : autoRate, excessAmt = rnd ? r0((debitQty + excessQty) * dRate) : r2((debitQty + excessQty) * dRate);
  // diesel issued on a day that has no WORKING Log Book entry: counted in the bill, and the bill says so
  final worked = {for (final r in list) if (!kDayStatus.contains(_mode(r))) _s(r['date'])};
  final noEntry = [
    for (final d in iss0.keys.map((k) => '$k').toList()..sort())
      if (!worked.contains(d) && _n((iss0[d] as Map?)?['qty']) > 0) {'d': d, 'q': r2(_n((iss0[d] as Map?)?['qty']))},
  ];
  // days entered WITHOUT a reading (meter not working): their work is an estimate
  final offRows = list.where((r) => _mode(r) == kNoReading).toList();
  final est = {'days': offRows.map((r) => r['date']).toSet().length, 'km': r2(offRows.fold<num>(0, (s, r) => s + _n(r['wkm']))), 'hr': r2(offRows.fold<num>(0, (s, r) => s + _n(r['whr'])))};
  return {
    'final': fin ? leftOn : '', 'tank': tank != null && _n(tank['applied']) > 0 ? tank : null, 'tc': tc, 'rawExcess': rawExcess, 'est': est, 'noEntry': noEntry,
    'no': _s(m['id']).isNotEmpty ? m['id'] : no, 'type': _s(m['type']), 'name': _s(m['name']), 'unit': u, 'supply': _s(m['supply']),
    'workDays': workDays, 'nights': nights, 'holidays': holidays, 'idleDays': idleDays, 'itemNotes': itemNotes, 'lines': lines, 'amount': amount, 'zeroWork': zeroWork, if (cut26.isNotEmpty) 'cut26': cut26,      // only when a month stopped at 26 – the web's
    if (otNoRate > 0) 'otNoRate': otNoRate,      // (3.225.0, Mechanical update-357) overtime hours not paid: no Overtime rate in Asset Master
    // (3.242.0, Mechanical update-361) kept with the bill – worked out again as it was made (the web's mfh / minHr; mfh only when ON, as otNoRate)
    if (mf) 'mfh': true, if (mf) 'fhr': true, if (again.isNotEmpty) 'fhAgain': again, if (mins.isNotEmpty) 'minHr': mins,
    'issued': issued, 'stdQty': stdQty, 'excessQty': excessQty, 'debitQty': debitQty, 'dieselRate': dRate, 'autoRate': autoRate, 'rateManual': manRate > 0, 'excessAmt': excessAmt, 'days': units.length,
    'gstPct': last != null && !_blank(last['gstPct']) ? _n(last['gstPct']) : 0,
    'tdsPct': last != null && !_blank(last['tdsPct']) ? _n(last['tdsPct']) : _n(m['tdsRate']),
    'woNo': last != null ? _s(last['woNo']) : '', 'woDate': last != null ? _s(last['woDate']) : '', 'hasBoq': last != null,
  };
}

/// The Log Book rows and the diesel / BOQ of the dates a bill is built from.
class BillLogs {
  BillLogs(this.rows, this.from, this.to, this.extra);
  final List<Map<String, dynamic>> rows;
  final String from, to;
  final Map extra;
}

/// The machinery, warnings and totals of a bill from the Log Book of the dates (again when the Idle choice or the rate changes).
/// [round] (3.75.0, update-202): a bill made from now on is in whole rupees (b['round']); false only for the tests of the bills before.
Map<String, dynamic> mbFill(Map<String, dynamic> b, BillLogs l, Map<String, dynamic>? Function(String) machine, {bool round = true, bool txD = true}) {
  final byNo = <String, List<Map<String, dynamic>>>{};
  for (final r in l.rows) {
    byNo.putIfAbsent(_up(r['no']), () => []).add(r);
  }
  final ex = _n(b['dieselRate']) > 0 ? {...l.extra, 'manualRate': _n(b['dieselRate'])} : l.extra;
  final idlePaid = b['idlePaid'] != false;
  final picked = [for (final x in (b['picked'] as List? ?? const [])) '$x'];
  final machines = [
    for (final id in picked) mbMachine(id, byNo[id.toUpperCase()] ?? [], ex, _s(b['from']), _s(b['to']), machine, idlePaid: idlePaid, rnd: round || b['round'] == true),
  ].where((x) => _n(x['days']) != 0 || _n(x['issued']) != 0 || _n(x['amount']) != 0 || _n(x['idleDays']) != 0).toList();
  final wo = machines.where((x) => _s(x['woNo']).isNotEmpty).firstOrNull ?? const {};
  b['machines'] = machines;
  b['txNet'] = true; // (3.20.0, Mechanical update-124) a bill made from now on: its Tax Invoice is of the value after the diesel debit
  if (round) b['round'] = true; // (3.75.0, Mechanical update-202) a bill made from now on: every amount in whole rupees
  if (txD) b['txD'] = true; // (3.77.0, Mechanical update-204) … its Tax Invoice of the Net Work Done Amount (D): no deduction on it
  b['woNo'] = _s(wo['woNo']);
  b['woDate'] = _s(wo['woDate']);
  b['idleDays'] = machines.fold<num>(0, (a, x) => a + _n(x['idleDays']));
  final w = <String>[];
  if (machines.isEmpty) w.add('no Log Book / diesel in these dates${picked.length == 1 ? ' for ${picked.first}' : ''}');
  for (final x in machines.where((x) => x['hasBoq'] != true && x['supply'] != 'Debit Basis')) {
    w.add('${x['no']}: no BOQ in these dates');
  }
  const what = {'Per Hour': 'hours', 'Per KM': 'KM', 'Per Trip': 'trips', 'Item-wise': 'work for its items'};
  for (final x in machines) {
    for (final z in _maps(x['zeroWork'])) {
      final days = [for (final d in (z['days'] as List? ?? const [])) '$d'];
      w.add('${x['no']}: BOQ ${z['basis']} but no ${what[z['basis']]} on ${days.length} day(s) – ${days.take(4).join(', ')}${days.length > 4 ? ' …' : ''} (not billed)');
    }
  }
  for (final x in machines) {
    for (final t in (x['itemNotes'] as List? ?? const []).take(6)) {
      w.add('${x['no']} – $t');
    }
  }
  const mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  for (final x in machines) {      // (3.207.0, Mechanical update-329) the web's words
    for (final c in _maps(x['cut26'])) {
      final what = _s(c['what']), ym = _s(c['month']);
      w.add('${x['no']}${what == 'L' ? '' : ' – ${what.substring(2)}'}: 26-day month – ${fmt(c['days'])} days in ${mon[int.parse(ym.substring(5, 7)) - 1]} ${ym.substring(0, 4)}, 26 paid (the full Monthly rent)');
    }
  }
  for (final x in machines) {      // (3.225.0, Mechanical update-357) the web's words
    if (_n(x['otNoRate']) > 0) w.add('${x['no']}: ${fmt(x['otNoRate'])} hr of overtime in the Log Book – its Overtime rate is not set in Asset Master, so it is not billed. Set the rate (Asset Master → Overtime) and build the bill again.');
  }
  for (final x in machines) {
    if (_s(x['final']).isNotEmpty) w.add('${x['no']}: FINAL BILL – the machinery left the site on ${showDate(_s(x['final']))}; the diesel in its tank is debited, and every open debit note of the vendor should be deducted');
  }
  for (final x in machines) {
    final t = x['tc'] as Map?; // (3.72.2, update-199) the month-end tank check
    if (t == null || t['final'] == true) continue;
    if (t['missing'] == true) {
      w.add('${x['no']}: tank check of ${showDate(_s(b['to']))} needed – ${fmt(t['expect'])} L should be in the tank as per the standard${_n(t['cap']) > 0 ? '' : ' (first set its Tank Capacity in Asset Master)'}; the diesel found in the tank goes in the box below (Tank check) – the bill is not submitted without it');
    }
    if (_n(t['over']) > 0) w.add('${x['no']}: as per the standard ${fmt(t['system'])} L, more than its tank holds (${fmt(t['cap'])} L) – the ${fmt(t['over'])} L above the tank is debited; check the Log Book and the diesel issued');
  }
  for (final x in machines) {
    final t = x['tank'] as Map?;
    if (t != null && _n(t['applied']) > 0 && !(_n(machine(_s(x['no']))?['tankCap']) > 0)) {
      w.add('${x['no']}: ${fmt(t['applied'])} L of the last fill taken as still in the tank – Tank Capacity is not set in Asset Master, so this is not limited by the tank');
    }
  }
  for (final x in machines) {
    final est = x['est'] as Map?;
    if (est != null && _n(est['days']) != 0) w.add('${x['no']}: ${est['days']} day(s) without a reading (meter not working) – work estimated: ${[if (_n(est['km']) != 0) '${fmt(est['km'])} km', if (_n(est['hr']) != 0) '${fmt(est['hr'])} hr'].join(' + ')}');
  }
  if (_n(b['idleDays']) != 0 && !b.containsKey('idlePaid')) w.add('${b['idleDays']} Idle day(s) – choose Paid / Not paid (shown as paid until you choose)');
  final v = (b['vendor'] as Map?) ?? const {};
  if (_s(v['pan']).isEmpty) w.add('PAN missing in Vendor Master');
  if (_s(v['account']).isEmpty || _s(v['ifsc']).isEmpty) w.add('bank details missing');
  b['warnings'] = w;
  return mbTotals(b);
}

bool gstDeclNeed(Map? v, Object? gstPct) => _s(v?['gstReg']) != 'Yes' && _s(v?['gst']).trim().isEmpty && !(_n(gstPct) > 0);
bool gstDeclOn(Map b) {
  final v = (b['vendor'] as Map?) ?? const {};
  if (_s(v['name']).trim().isEmpty) return false;
  return b.containsKey('gstDecl') && b['gstDecl'] != null ? b['gstDecl'] == true : gstDeclNeed(v, b['gstPct']);
}

/// A–K of a bill.
Map<String, dynamic> mbTotals(Map<String, dynamic> b) {
  final ms = _maps(b['machines']);
  num rr(Object? v) => b['round'] == true ? r0(v) : r2(_n(v)); // (3.75.0, update-202) a bill made in whole rupees
  final a = r2(ms.fold<num>(0, (s, x) => s + _n(x['amount']))), bb = r2(ms.fold<num>(0, (s, x) => s + _n(x['excessAmt']))), c = rr(b['C']);
  final d = r2(a - bb - c);
  num mx(String k) => ms.fold<num>(0, (m0, x) => _n(x[k]) > m0 ? _n(x[k]) : m0);
  final gstPct = mx('gstPct'), tdsPct = mx('tdsPct'), plus = d > 0;
  final ee = plus ? rr(d * gstPct / 200) : 0, g = r2(d + ee + ee), h = plus ? rr(d * tdsPct / 100) : 0, i = r2(g - h);
  final odO = r2(odlTake(b).fold<num>(0, (s, l) => s + _n(l['amount']))); // (3.271.0, Mechanical update-393) the diesel debit of earlier months, as it is – after the net payable
  final j = r2(_maps(b['dns']).fold<num>(0, (s, n) => s + _n(n['total'])) + _maps(b['corr']).fold<num>(0, (s, z) => s + (z['kind'] == 'Credit' ? -_n(z['total']) : _n(z['total']))) + odO);
  b
    ..['A'] = a
    ..['B'] = bb
    ..['C'] = c
    ..['D'] = d
    ..['gstPct'] = gstPct
    ..['tdsPct'] = tdsPct
    ..['E'] = ee
    ..['F'] = ee
    ..['G'] = g
    ..['H'] = h
    ..['I'] = i
    ..['O'] = odO
    ..['J'] = j
    ..['K'] = r2(i - j)
    ..['gstDecl'] = gstDeclNeed(b['vendor'] as Map?, gstPct);
  /* (3.203.0, Mechanical update-325) THE PARTY BILLED THE FULL WORK DONE, WITHOUT THE DEBIT (B + C) – chosen in the bill (pFull): the bill is
   * of the party's figures (D = A, GST and TDS on A, I the party's net); the difference to the company's own net (cmp) is taken off after it
   * as "Other debit" (L); the party gets the company's net (M = I − L); K = M − J. Not chosen, or no debit: exactly as before. */
  if (!billXdBlank(b['xd'])) b['pFull'] = false; // (3.244.0, update-364) his invoice typed: it compares his bill with this one by itself – "Without the debit" is not used
  if (b['pFull'] == true && bb + c > 0) {
    final pl = a > 0, pe = pl ? rr(a * gstPct / 200) : 0, pg = r2(a + pe + pe), ph = pl ? rr(a * tdsPct / 100) : 0, pi = r2(pg - ph);
    b
      ..['cmp'] = {'D': d, 'E': ee, 'F': ee, 'G': g, 'H': h, 'I': i}
      ..['D'] = a
      ..['E'] = pe
      ..['F'] = pe
      ..['G'] = pg
      ..['H'] = ph
      ..['I'] = pi
      ..['L'] = r2(pi - i)
      ..['M'] = i;
    b.remove('pOnce'); // (3.271.0, Mechanical update-387) the company's own figures are A − B − C with their GST and TDS again; a bill saved with 'pOnce' (update-385) keeps its papers
  } else {
    b
      ..remove('pOnce')
      ..remove('cmp')
      ..remove('L')
      ..remove('M');
  }
  final xw = billXdWay(b); // (Mechanical update-382, 387) he billed the work without the diesel debit: the diesel's difference is in X
  billXd(b, xw ? bb : 0); // (3.244.0, Mechanical update-364) the contractor's invoice
  if (b['xd'] is Map) {
    final x = (b['xd'] as Map)..remove('sD');
    if (xw && x['less'] == true) {
      x['sD'] = r2(a - c); // his GST less than the work done's: not submitted
      _xdNo(x);
    }
  }
  b['K'] = r2(billPay(b) - j);
  return b;
}

/// (3.203.0, update-325) the party billed without the debit: its Other debit (L) and the company's net (M) are on the bill
bool billPf(Map? b) => b != null && b['cmp'] is Map && b['L'] != null && b['M'] != null;

/// (3.203.0, update-325) what the bill pays before the notes: M when the party billed without the debit, else I;
/// (3.244.0, update-364) after the Excess Debit when the contractor's invoice is above the system's bill
num billPay(Map b) => billXdOn(b) ? _n((b['xd'] as Map)['I']) : billPf(b) ? _n(b['M']) : _n(b['I']);

/* (3.244.0, Mechanical update-364 – his words: "MI FKT CONTRACTOR BASIC TYACHI GST HE 2 NCH TAKEL OK SYSYTEAM TE BGHUN AUTO KAREL … BILL FINAL
 * SYSYTEAM MADHE JO DATA AAHE TYACH PRAMANE HOIL MG JR CONTRACTER NE JAST BILL DILE AMOUNT H TR SYSTEAM JE BAROBAR AE TE DEBIT KREL"; his answers:
 * less – "Bill submit होऊ नये", "Invoice No आणि तारीख पण", "CGST आणि SGST वेगळे") THE CONTRACTOR'S INVOICE (b['xd']): his Invoice No, date, Basic (S),
 * CGST and SGST. The bill stays as the system makes it (A − B − C = D, GST on D, TDS on D); what his invoice is above it – the Basic and each GST –
 * is the Excess Debit (X), taken off after GST and TDS by its own Debit Note: I = G − H − X (= D + GST − TDS). His invoice LESS than the system's
 * (the Basic, or the total with GST): the bill is not submitted. The web's mbXd and the server's billXdCalc_ – the same figures. */
bool billXdBlank(Object? x) => x is! Map || const ['no', 'date', 'S', 'cE', 'cF'].every((k) => _blank(x[k]));

/* (Mechanical update-382, 31-12-2026 – his words: "Diesel Recovery वर GST लागू करू नको … GST आणि TDS Actual Work Done वर … Line X मध्ये Excess Billing with GST +
 * Diesel Debit एकत्र … दोन्ही Debit Notes स्वतंत्र … Double Deduction होणार नाही") he billed the work without taking the diesel off (his Basic is not below A − C) and the
 * bill has a diesel debit: D = A − C (GST and TDS on it), the diesel comes off in X without GST (xd['dsl']). His Basic below A − C: he took it off himself – as
 * update-364. A bill saved before has no 'dsl' and keeps its papers. The web's mbXdWay, the server's billXdWay_. */
bool billXdWay(Map b) {
  final x = b['xd'];
  if (x is! Map || billXdBlank(x)) return false;
  num? v(String k) => _blank(x[k]) ? null : num.tryParse('${x[k]}'.trim());
  final w = r2(_n(b['A']) - _n(b['C'])), s = v('S'), ce = v('cE'), cf = v('cF');
  return _n(b['B']) > 0 && r2(w - _n(b['B'])) > 0 && _s(x['no']).trim().isNotEmpty && _s(x['date']).isNotEmpty && s != null && ce != null && cf != null && ce >= 0 && cf >= 0 && r2(s) >= w;
}

/// The excess alone – what the Excess Debit Note is of (X without the diesel in it).
num billXdEx(Object? x) => x is! Map ? 0 : r2(_n(x['X']) - _n(x['dX'] ?? x['dsl']));

/* (3.271.0, Mechanical update-387 / 389, 31-12-2026 – his words: "workdone madhun debit minus houn yenar aahe basic … basic war TDS and GST lagnar … jo kahi sum hoil te abstract madhe X madhe yeil"; his pick
 * X = 9,683.68; "diesel debit 5948 ch … tyat kahi wadhwaych nahi") with a diesel debit the two bills are compared whole: ERP – work done − diesel = Basic (D), GST and TDS on it; his – no debit, GST as
 * billed, TDS on his Basic. X = the difference of the two nets = the diesel as it is (xd['dX'] = xd['dsl']) + the rest: the excess, the GST difference (eG) less the TDS difference (eT). The party gets
 * the ERP's own net. This replaces "no GST on the diesel" for new bills; a bill saved before has no 'dX' and keeps its papers. The web's mbXd, the server's billXdCalc_. */
void _xdNo(Map x) {
  for (final k in const ['dsl', 'dX', 'dG', 'dT', 'eG', 'eT', 'bGst', 'bT']) {
    x.remove(k);
  }
}

/// The work done his Basic is compared with (A − C) – the web's mbXdW.
num billXdW(Map b) {
  final x = b['xd'] is Map ? b['xd'] as Map : const {};
  return x['sD'] != null ? _n(x['sD']) : r2(_n(b['D']) + (x['dX'] != null ? _n(x['dsl']) : 0));
}

/// (Mechanical update-387) nothing billed above the work done: only the GST and TDS of the debit he did not take off
String xdExName(Map x) => _n(x['exB']) > 0 ? 'Excess debit' : 'GST and TDS difference';

/// (3.271.0, Mechanical update-393) the earlier diesel debits taken in this bill (b['odl'], do = 'take'), and in words
List<Map<String, dynamic>> odlTake(Map b) => _maps(b['odl']).where((l) => l['do'] == 'take').toList();
String odlSay(Map b) => odlTake(b).map((l) => '${_s(l['no']).replaceAll('-', '')} ${brMonthName(_s(l['m']))} ${fmt(l['qty'])} L').join(' · ');

/// (Mechanical update-383 / 384, 31-12-2026 – his words: "GST ज्या amount वर आहे त्याच amount वर TDS हवा आहे"; "Excess Debit Note मधून ₹48 TDS कमी करू नको … TDS एकदाच Line H मध्ये deduct कर")
/// the TDS is on his Basic (xd['tH']), once, in line H; the excess is debited with its whole GST. A bill saved before has no 'tH' and keeps its papers.
void billXd(Map<String, dynamic> b, [num dsl = 0]) {
  final x0 = b['xd'];
  if (billXdBlank(x0)) {
    final rem = x0 is Map ? _s(x0['rem']) : ''; // (Mechanical update-381) a remark typed first waits for his invoice
    rem.trim().isEmpty ? b.remove('xd') : b['xd'] = <String, dynamic>{'rem': rem};
    return;
  }
  final x = x0 as Map;
  bool typed(String k) => !_blank(x[k]) && x[k] is! bool && x[k] is! Map && x[k] is! List && (num.tryParse('${x[k]}'.trim())?.isFinite ?? false);
  num v(String k) => typed(k) ? r2(_n(x[k])) : 0;
  final bd = _n(b['D']), hp = _n(b['gstPct']) / 200, tp = _n(b['tdsPct']) / 100, d = r2(bd + dsl), half = r2(d * hp), s = v('S'), ce = v('cE'), cf = v('cF');
  final full = _s(x['no']).trim().isNotEmpty && _s(x['date']).isNotEmpty && typed('S') && typed('cE') && typed('cF') && s > 0 && ce >= 0 && cf >= 0;
  final ag = r2(d + 2 * half), g = r2(s + ce + cf), exB = r2(s - d), exC = r2(ce - half), exS = r2(cf - half);
  final t0 = s * tp, th = b['round'] == true ? r0(t0) : r2(t0);
  var xx = r2(exB + exC + exS);
  _xdNo(x);
  if (dsl != 0) {
    final bg = r2(2 * r2(bd * hp)), bt = r2(bd * tp);
    xx = r2(g - th - (bd + bg - bt));
    x
      ..['dsl'] = dsl
      ..['bGst'] = bg
      ..['bT'] = bt
      ..['dX'] = dsl // (update-389) the diesel debit is the diesel, nothing added; the GST and TDS difference stands with the excess
      ..['eG'] = r2(ce + cf - bg)
      ..['eT'] = r2(th - bt);
  }
  x
    ..['full'] = full
    ..['aHalf'] = half
    ..['aG'] = ag
    ..['G'] = g
    ..['exB'] = exB
    ..['exC'] = exC
    ..['exS'] = exS
    ..['tH'] = th
    ..['X'] = xx
    ..['less'] = full && (s < d || g < ag)
    ..['I'] = r2(g - th - xx);
  x.remove('exT');
}

/// His invoice is typed in full and is not less than the system's bill – the bill pays after the Excess Debit.
bool billXdOn(Map? b) {
  final x = b?['xd'];
  return x is Map && !billXdBlank(x) && x['full'] == true && x['less'] != true && x['I'] != null;
}

/// What is wrong with his invoice (empty = nothing): not all five typed, a bill not above ₹0, his invoice less – the web's mbXdWord.
String billXdWord(Map b) {
  final x = b['xd'];
  if (billXdBlank(x)) return '';
  x as Map;
  if (x['full'] != true) return 'type its Invoice No, date, Basic, CGST and SGST – or leave all five empty.';
  if (!(_n(b['D']) > 0)) return 'this bill is not above ₹0 – nothing to compare it with; leave his invoice empty.';
  if (x['less'] == true) {
    return 'his invoice (Basic ₹${n2(x['S'])}, total with GST ₹${n2(x['G'])}) is LESS than this bill as per the system (D ₹${n2(billXdW(b))}, total with GST ₹${n2(x['aG'])}) – the bill cannot be submitted. Get a corrected invoice from the contractor.';
  }
  return '';
}

/// The bills to make: one per vendor (its picked machinery) or one per machinery; the bill numbers go on from the last one.
List<Map<String, dynamic>> buildBills({
  required Map init,
  required Map<String, List<String>> picked,
  required String per,
  required String from,
  required String to,
  required String company,
  required String billDate,
  required BillLogs logs,
  required Map<String, dynamic>? Function(String) machine,
  bool round = true,
  bool txD = true,
}) {
  final st = (init['settings'] as Map?) ?? const {};
  final vs = _maps(init['vendors']).where((v) => picked.containsKey(_s(v['name']))).toList();
  final nextNo = <String, num>{};
  final out = <Map<String, dynamic>>[];
  for (final v in vs) {
    final ids = picked[_s(v['name'])] ?? const [], ms = _maps(v['machines']).where((m) => ids.contains(_s(m['id']))).toList();
    final jobs = per == 'machine' ? [for (final m in ms) [m]] : [ms];
    for (final pick in jobs) {
      final nk = '${_up(v['name'])}|$company';
      nextNo[nk] ??= _n((init['lastNo'] as Map?)?[nk]);
      final lastNo = nextNo[nk]!;
      if (lastNo != 0) nextNo[nk] = lastNo + 1;
      final b = <String, dynamic>{
        'company': company, 'companyInfo': ((st['companies'] as Map?)?[company] as Map?) ?? <String, dynamic>{}, 'project': st['project'], 'siteAddress': _s(st['siteAddress']),
        'from': from, 'to': to, 'billDate': billDate,
        'vendor': {
          'name': v['name'], 'address': _s(v['address']), 'account': _s(v['account']), 'ifsc': _s(v['ifsc']), 'pan': _s(v['pan']), 'phone': _s(v['phone']), 'gst': _s(v['gst']),
          'gstReg': v['gstReg'] == 'Yes' ? 'Yes' : 'No', 'bank': _s(v['bank']), 'branch': _s(v['branch']),
        },
        'billNo': lastNo != 0 ? '${(lastNo + 1).toInt()}' : '', 'firstBill': lastNo == 0, 'woNo': '', 'woDate': '', 'machines': <Map<String, dynamic>>[], 'C': 0, 'cReason': '', 'edited': false,
        'picked': [for (final m in pick) m['id']], 'partial': pick.length < _maps(v['machines']).length,
        'dnOpen': [for (final n in _maps(init['pendingDn'])) if (_up(_s(n['vendor']).trim()) == _up(_s(v['name']).trim()) && n['company'] == company) n],
        'dns': <Map<String, dynamic>>[],
      };
      out.add(mbFill(b, logs, machine, round: round, txD: txD));
    }
  }
  return out;
}

// =====================================================================================================================
//  THE PAPERS OF A BILL
// =====================================================================================================================
/// (3.203.0, Mechanical update-325) "Other debit (L) – how it is made": the company's own figures (A − B − C, its GST and TDS), the party's bill
/// (the full work done, without the debit) and the difference of each – the web's pfTable.
String pfTable(Map b) {
  final c = b['cmp'];
  if (c is! Map) return '';
  if (b['pOnce'] == true) {
    return cmpTable(b, 'Other debit (L) – how it is made: the party billed the full work done, without the debit', 'The party\'s bill (without the debit)',
        [_n(c['D']), r2(_n(c['E']) + _n(c['F'])), _n(c['G']), _n(b['H']), _n(c['I'])], [_n(b['D']), r2(_n(b['E']) + _n(b['F'])), _n(b['G']), _n(b['H']), _n(b['I'])], _n(b['B']),
        'Other debit L = the diesel (B) without GST${_n(b['C']) != 0 ? ' + the other deduction (C) with the GST the party billed on it' : ''}. The GST and the TDS are on the same amount – the full work done. The party gets ₹${mbA(b, _n(b['M']))}.', _n(b['L']));
  }
  String a(num v) => mbA(b, v.abs());
  String m(num v) => '${v < 0 ? '− ' : ''}${a(v)}';
  String d(num v) => v == 0 ? '–' : '${v < 0 ? '− ' : ''}${a(v)}';
  final deb = r2(_n(b['B']) + _n(b['C'])), gst = _n(b['gstPct']), tds = _n(b['tdsPct']);
  final rows = <List<String>>[
    ['Workdone (A)', m(_n(b['A'])), m(_n(b['A'])), '–'],
    ['Debit – diesel (B)${_n(b['C']) != 0 ? ' + other (C)' : ''}', '− ${a(deb)}', 'not taken off', a(deb)],
    ['Basic (D)', m(_n(c['D'])), m(_n(b['D'])), d(r2(_n(b['D']) - _n(c['D'])))],
    ['${gst != 0 ? 'GST ${fmt(gst)}%' : 'GST'} (E + F)', m(r2(_n(c['E']) + _n(c['F']))), m(r2(_n(b['E']) + _n(b['F']))), d(r2(_n(b['E']) + _n(b['F']) - _n(c['E']) - _n(c['F'])))],
    ['Total (G = D + E + F)', m(_n(c['G'])), m(_n(b['G'])), d(r2(_n(b['G']) - _n(c['G'])))],
    ['${tds != 0 ? 'TDS ${fmt(tds)}%' : 'TDS'} (H)', _n(c['H']) != 0 ? '− ${a(_n(c['H']))}' : '–', _n(b['H']) != 0 ? '− ${a(_n(b['H']))}' : '–', d(r2(_n(c['H']) - _n(b['H'])))],
    ['Net (I = G − H)', m(_n(c['I'])), m(_n(b['I'])), d(_n(b['L']))],
  ];
  return '<table class="bl-t bl-pf"><colgroup><col style="width:34%"><col style="width:23%"><col style="width:25%"><col style="width:18%"></colgroup><thead><tr><th colspan="4">Other debit (L) – how it is made: the party billed the full work done, without the debit</th></tr>'
      '<tr><th></th><th class="n">As the company (A − B − C)</th><th class="n">The party\'s bill (without the debit)</th><th class="n">Difference</th></tr></thead><tbody>'
      '${[for (final (k, r) in rows.indexed) '<tr${k == rows.length - 1 ? ' class="tot"' : ''}><td>${r[0]}</td><td class="n">${r[1]}</td><td class="n">${r[2]}</td><td class="n">${r[3]}</td></tr>'].join()}'
      '<tr class="tot"><td colspan="3">Other debit L = the difference of the net – taken off in this bill. It is not only diesel: the debit (B + C) with the GST the party billed on it, less the TDS on it. The party gets ₹${a(_n(b['M']))} – the same as the company\'s own figures.</td><td class="n">− ${a(_n(b['L']))}</td></tr></tbody></table>';
}

/// (Mechanical update-385) the two bills side by side, in the look of RA Bill 62: [co] / [his] = [Basic, GST, Total, TDS, Net]; the TDS once; the diesel without GST; the difference
/// of the net is what the bill takes off (line X with the contractor's invoice, line L without it) – the web's cmpTable.
String cmpTable(Map b, String title, String hisHead, List<num> co, List<num> his, num dsl, String say, num off) {
  String a(num v) => mbA(b, v.abs());
  String m(num v) => '${v < 0 ? '− ' : ''}${a(v)}';
  String d(num v) => v == 0 ? '–' : '${v < 0 ? '− ' : ''}${a(v)}';
  String t(num v) => v != 0 ? '− ${a(v)}' : '–';
  final c = _n(b['C']), gst = _n(b['gstPct']), tds = _n(b['tdsPct']), own = _n(b['B']) > 0 && dsl == 0;
  final rows = <List<String>>[
    if (!own) ['Workdone (A)', m(_n(b['A'])), m(his[0]), d(r2(his[0] - _n(b['A'])))],
    if (!own && c != 0) ['Other deduction (C)', '− ${a(c)}', 'not taken off', a(c)],
    if (own || c != 0) ['Basic (D)', m(co[0]), m(his[0]), d(r2(his[0] - co[0]))],
    ['${gst != 0 ? 'GST ${fmt(gst)}%' : 'GST'} (E + F)', m(co[1]), m(his[1]), d(r2(his[1] - co[1]))],
    ['Total with GST (G)', m(co[2]), m(his[2]), d(r2(his[2] - co[2]))],
    ['${tds != 0 ? 'TDS ${fmt(tds)}%' : 'TDS'} (H) – once, on the bill\'s Basic', t(co[3]), t(his[3]), '–'],
    if (dsl != 0) ['Debit – diesel (B), no GST', '− ${a(dsl)}', 'not taken off', a(dsl)],
    ['Net', m(co[4]), m(his[4]), d(r2(his[4] - co[4]))],
  ];
  return '<table class="bl-t bl-pf"><colgroup><col style="width:34%"><col style="width:23%"><col style="width:25%"><col style="width:18%"></colgroup><thead><tr><th colspan="4">$title</th></tr>'
      '<tr><th></th><th class="n">As the company (ERP)</th><th class="n">$hisHead</th><th class="n">Difference</th></tr></thead><tbody>'
      '${[for (final (k, r) in rows.indexed) '<tr${k == rows.length - 1 ? ' class="tot"' : ''}><td>${r[0]}</td><td class="n">${r[1]}</td><td class="n">${r[2]}</td><td class="n">${r[3]}</td></tr>'].join()}'
      '<tr class="tot"><td colspan="3">$say</td><td class="n">${off != 0 ? '− ${a(off)}' : '–'}</td></tr></tbody></table>';
}

/// The Abstract of Bill. [logo]: the Rachana logo as a data: address (empty = the web's own picture).
/// (3.271.0, Mechanical update-387 / 388) line X, how it is made: the two bills one under the other's steps, ending with the Net, whose difference is X – the web's xdTable.
String xdTable(Map b) {
  final x = b['xd'] as Map, bC = _n(b['C']), bD = _n(b['D']), xs = _n(x['S']), hG = r2(_n(x['cE']) + _n(x['cF'])), xG = _n(x['G']), bg = _n(x['bGst']), bt = _n(x['bT']), th = _n(x['tH']);
  String m(num v) => '${v < 0 ? '− ' : ''}${n2(v.abs())}';
  String d(num v) => v == 0 ? '–' : m(v);
  final g = _n(b['gstPct']) != 0 ? 'GST ${fmt(b['gstPct'])}%' : 'GST', t = _n(b['tdsPct']) != 0 ? 'TDS ${fmt(b['tdsPct'])}%' : 'TDS';
  final rows = <(List<String>, bool)>[
    (['Workdone (A)', m(_n(b['A'])), m(xs), d(r2(xs - _n(b['A'])))], false),
    (['Debit – diesel (B)', '− ${n2(b['B'])}', '0.00', n2(b['B'])], false),
    if (bC != 0) (['Other deduction (C)', '− ${n2(bC)}', '0.00', n2(bC)], false),
    (['Basic (A − B${bC != 0 ? ' − C' : ''})', m(bD), m(xs), d(r2(xs - bD))], true),
    (['$g on the Basic', m(bg), m(hG), d(r2(hG - bg))], false),
    (['Total with GST', m(r2(bD + bg)), m(xG), d(r2(xG - bD - bg))], false),
    (['$t on the Basic', bt != 0 ? '− ${n2(bt)}' : '–', th != 0 ? '− ${n2(th)}' : '–', d(r2(bt - th))], false),
    (['Net – the difference is line X', m(_n(x['I'])), m(r2(xG - th)), d(_n(x['X']))], true),
  ];
  return '<table class="bl-t bl-pf"><colgroup><col style="width:34%"><col style="width:23%"><col style="width:25%"><col style="width:18%"></colgroup><thead><tr><th colspan="4">Line X – how it is made: the bill as per the ERP and the contractor\'s invoice</th></tr>'
      '<tr><th></th><th class="n">As the company (ERP)</th><th class="n">Contractor\'s Invoice No ${_e(x['no'])}</th><th class="n">Difference</th></tr></thead><tbody>'
      '${rows.map((z) => '<tr${z.$2 ? ' class="tot"' : ''}><td>${z.$1.first}</td>${z.$1.skip(1).map((v) => '<td class="n">$v</td>').join()}</tr>').join()}</tbody></table>';
}

/// (3.271.0, Mechanical update-393) the diesel debit of earlier months taken in this bill – the web's odlTable.
String odlTable(Map b) {
  final l = odlTake(b);
  return l.isEmpty
      ? ''
      : '<table class="bl-t bl-corr"><thead><tr><th colspan="5">Diesel debit – earlier months${_s(b['odlNo']).isNotEmpty ? ' (Debit Note ${_e(b['odlNo'])})' : ''}</th></tr><tr><th>Vehicle No</th><th>Month</th><th class="n">Litres</th><th class="n">Rate</th><th class="n">Amount</th></tr></thead><tbody>'
          '${l.map((z) => '<tr><td><b>${_e(_nodash(z['no']))}</b></td><td>${brMonthName(_s(z['m']))}</td><td class="n">${fmt(z['qty'])}</td><td class="n">${n2(z['rate'])}</td><td class="n">${mbA(b, z['amount'])}</td></tr>').join()}</tbody></table>';
}

String billHtml(Map b, {String logo = ''}) {
  final co = _s(b['company']), ci = (b['companyInfo'] as Map?) ?? const {}, v = (b['vendor'] as Map?) ?? const {};
  final logoHtml = RegExp('rachana', caseSensitive: false).hasMatch(co)
      ? (logo.isNotEmpty ? '<span class="bl-logo-r"><img src="$logo" alt="" style="width:100%;height:auto;display:block"></span>' : '<span class="rlogo bl-logo-r"><img src="$kLogoUrl" alt="" onerror="this.parentNode.remove()"></span>')
      : '<span class="bl-logo-s"><img src="$kSketchlineLogo" alt="" onerror="this.parentNode.remove()"></span>';
  final machines = _maps(b['machines']);
  final monthly = <Object?>[];
  for (final m in machines) {
    final mo = _maps(m['lines']).where((l) => !_blank(l['monthly']) && l['monthly'] != 0).firstOrNull?['monthly'];
    if (mo != null && !_blank(mo) && mo != 0 && !monthly.any((x) => _n(x) == _n(mo))) monthly.add(mo);
  }
  final pmCol = monthly.length > 1;
  final rows = <String>[];
  for (final m in machines) {
    final lines = _maps(m['lines']);
    if (lines.isEmpty) {
      rows.add('<tr><td>${_e(_up(m['type']))}</td><td><b>${_e(_nodash(m['no']))}</b></td><td>${_e(_up(_s(m['name']).isNotEmpty ? m['name'] : m['type']))}</td>${pmCol ? '<td class="n">–</td>' : ''}<td class="c">–</td><td class="c">0</td><td class="n">–</td><td class="n">0.00</td></tr>');
      continue;
    }
    for (var k = 0; k < lines.length; k++) {
      final l = lines[k], item = _s(l['item']), unit = _s(l['unit']), note = _s(l['note']);
      final shift = unit == 'Days' ? (item.isNotEmpty ? 'DAY' : (_n(m['nights']) != 0 ? 'DAY + ${_e(m['nights'])} NIGHT' : 'DAY')) : _e(item.isNotEmpty ? note : (note.isNotEmpty ? note : unit.toUpperCase()));
      rows.add('<tr><td>${k > 0 ? '' : _e(_up(m['type']))}</td><td>${k > 0 ? '' : '<b>${_e(_nodash(m['no']))}</b>'}</td><td>${k > 0 ? '' : _e(_up(_s(m['name']).isNotEmpty ? m['name'] : m['type']))}'
          '${pmCol ? '</td><td class="n"><b>${!_blank(l['monthly']) && l['monthly'] != 0 ? n2(l['monthly']) : '–'}</b>' : ''}</td>'
          '<td class="c">${item.isNotEmpty ? '<b>${_e(item.toUpperCase())}</b>${unit == 'Days' || note.isNotEmpty ? ' – ' : ''}' : ''}$shift</td>'
          '<td class="c">${fmt(l['qty'])}${unit != 'Days' ? ' ${_e(unit)}' : ''}</td><td class="n">${n2(l['rate'])}</td><td class="n">${mbA(b, l['amount'])}</td></tr>');
    }
  }
  final dq = machines.fold<num>(0, (a, x) => a + _n(x['debitQty'])), eq = machines.fold<num>(0, (a, x) => a + (x['tc'] is Map ? 0 : _n(x['excessQty']))), tq = machines.fold<num>(0, (a, x) => a + (x['tc'] is Map ? _n(x['excessQty']) : 0));
  final bNote = [if (dq != 0) 'diesel debit ${fmt(r2(dq))} L', if (eq != 0) 'excess diesel over standard ${fmt(r2(eq))} L', if (tq != 0) 'diesel debited by the month-end tank check ${fmt(r2(tq))} L'].join(' + ');
  final bNoEntry = billNoEntry(b), est = billEst(b), fin = billFinal(b), tank = billTank(b), tcB = billTc(b);
  final num bB = _n(b['B']), bC = _n(b['C']), bJ = _n(b['J']), gstPct = _n(b['gstPct']), tdsPct = _n(b['tdsPct']);
  final corr = _maps(b['corr']), dns = _maps(b['dns']);
  final rate0 = machines.isNotEmpty ? _n(machines.first['dieselRate']) : 0;
  final sum = <(String, String, Object, String)>[
    ('A', 'Workdone amount >>>${est.isNotEmpty ? '<small>incl. days without a reading (meter not working), work estimated: ${_e(est)}</small>' : ''}', _n(b['A']), ''),
    (
      'B',
      'Less- Diesel Deduction >>>${fin.isNotEmpty ? '<small>${_e(fin)}</small>' : ''}${tank.isNotEmpty ? '<small>${_e(tank)}</small>' : ''}${tcB.isNotEmpty ? '<small>Tank check: ${_e(tcB)}</small>' : ''}${bB != 0 ? '<small>$bNote${rate0 != 0 ? ' @ ₹${fmt(rate0)}/L' : ''}</small>${bNoEntry.isNotEmpty ? '<small>incl. diesel issued on days with no Log Book entry: ${_e(bNoEntry)}</small>' : ''}' : ''}',
      bB != 0 ? -bB : '',
      ''
    ),
    ('C', 'Other Deduction >>>${bC != 0 && _s(b['cReason']).isNotEmpty ? '<small>${_e(b['cReason'])}</small>' : ''}', bC != 0 ? -bC : '', ''),
    ('D', 'Net Work Done Amount D=(A-B-C) >>>', _n(b['D']), ''),
    ('E', 'Add CGST >>>', gstPct != 0 ? _n(b['E']) : '', gstPct != 0 ? '${fmt(gstPct / 2)}%' : ''),
    ('F', 'Add SGST >>>', gstPct != 0 ? _n(b['F']) : '', gstPct != 0 ? '${fmt(gstPct / 2)}%' : ''),
    ('G', 'Total Amount (G=D+E+F)', _n(b['G']), ''),
    ('H', 'Less TDS >>>', _n(b['H']) != 0 ? -_n(b['H']) : '', tdsPct != 0 ? '${fmt(tdsPct)}%' : ''),
    ('I', 'Net Payable Amt I = (G-H) >>>>', _n(b['I']), ''),
    if (bJ != 0 || corr.isNotEmpty) ...[
      (
        'J',
        '${corr.isNotEmpty ? 'Less – Debit Note(s) / Add – Credit Note(s) >>>' : _n(b['O']) != 0 && dns.isEmpty ? 'Less – Diesel debit of earlier months >>>' : 'Less – Debit Note(s) >>>'}<small>${_e([if (_n(b['O']) != 0) 'Diesel ${odlSay(b)} – DN ${_s(b['odlNo']).isNotEmpty ? b['odlNo'] : '(number on submit)'}', ...dns.map((n) => _s(n['no'])), ...corr.map((z) => '${z['kind'] == 'Credit' ? 'CN ' : 'DN '}${_s(z['noteNo']).isNotEmpty ? z['noteNo'] : '(number on submit)'}')].join(', '))}</small>',
        -bJ,
        ''
      ),
      ('K', 'Balance Payable K = (${billPf(b) ? 'M' : 'I'}-J) >>>>', _n(b['K']), ''),
    ],
  ];
  // (3.203.0, update-325) the party billed the full work done, without the debit: B and C are not taken off in D – they are in L
  final pf = billPf(b);
  if (pf) {
    const nt = '<small>not taken off in the party\'s bill – in L below</small>';
    sum[1] = (sum[1].$1, '${sum[1].$2}$nt', bB != 0 ? '(${mbA(b, bB)})' : '', sum[1].$4);
    sum[2] = (sum[2].$1, '${sum[2].$2}${bC != 0 ? nt : ''}', bC != 0 ? '(${mbA(b, bC)})' : '', sum[2].$4);
    sum[3] = ('D', 'Net Work Done Amount D = A (the party\'s bill, without the debit) >>>', _n(b['D']), '');
    sum.insertAll(9, [
      ('L', 'Less – Other debit >>><small>${b['pOnce'] == true ? 'diesel ₹ ${mbA(b, bB)} (no GST)${bC != 0 ? ' + other deduction ₹ ${mbA(b, bC)} with its GST' : ''} – see "Other debit (L) – how it is made"' : 'the party billed without the debit (B + C): the difference to the company\'s net – see "Other debit (L) – how it is made"'}</small>', -_n(b['L']), ''),
      ('M', 'Net Payable M = (I-L) >>>>', _n(b['M']), ''),
    ]);
  }
  /* (3.244.0, Mechanical update-364) the contractor's invoice: the lines A – D as the system has them, then his invoice (S, E, F, G), the TDS on D (H)
   * and what is above the system's bill, with its GST, taken off after them (X) – his approved paper RA63_bill_with_Excess_Debit_Note; the web's billHtml */
  final xo = !pf && billXdOn(b), xdx = (b['xd'] as Map?) ?? const {};
  if (xo) {
    final hp = gstPct != 0 ? '${fmt(gstPct / 2)}%' : '', bH = _n(b['H']), xX = _n(xdx['X']);
    sum.replaceRange(4, 9, [
      ('S', 'Contractor\'s Basic >>><small>as per Contractor\'s Invoice No ${_e(xdx['no'])} dated ${mbDot(xdx['date'])}</small>', n2(xdx['S']), ''),
      ('E', 'Add CGST >>><small>as on his invoice</small>', n2(xdx['cE']), hp),
      ('F', 'Add SGST >>><small>as on his invoice</small>', n2(xdx['cF']), hp),
      ('G', 'Total Amount with GST (G=S+E+F)', n2(xdx['G']), ''),
      if (xdx['tH'] != null)
        ('H', 'Less TDS >>><small>${fmt(tdsPct)}% on S – the Contractor\'s Basic ₹ ${n2(xdx['S'])}, the same amount as the GST</small>', _n(xdx['tH']) != 0 ? '− ${n2(xdx['tH'])}' : '', tdsPct != 0 ? '${fmt(tdsPct)}%' : '')
      else
        ('H', 'Less TDS >>><small>${fmt(tdsPct)}% on D – the Net Work Done Amount ₹ ${n2(b['D'])} (as per the Log Book and the BOQ)</small>', bH != 0 ? '− ${n2(bH)}' : '', tdsPct != 0 ? '${fmt(tdsPct)}%' : ''),
    ]);
    final xdsl = _n(xdx['dsl']), xEx = billXdEx(xdx), xnew = xdx['dX'] != null; // (3.271.0, update-387 – 389) the debit stands in line X alone
    if (xnew) {
      String xl(String t, Object? no, Object? v) => '<small class="bl-xl"><span>$t${_s(no).isNotEmpty ? ' – ${_e(no)}' : ''}</span><b>₹ ${n2(v)}</b></small>';
      sum.insert(9, ('X', 'Less – Total Debit (Debit Note${xEx != 0 ? 's' : ''}) >>>${xl('Diesel debit', b['dnNo'], xdx['dX'])}${xEx != 0 ? xl(xdExName(xdx), xdx['dnNo'], xEx) : ''}', '− ${n2(xX)}', ''));
    } else if (xdsl > 0) {
      sum.insert(9, (
        'X',
        'Less – ${xEx != 0 ? 'Excess Debit with GST + Diesel Debit (Debit Notes)' : 'Diesel Debit (Debit Note)'} >>><small>'
            '${xEx != 0 ? 'Excess ₹ ${n2(xdx['exB'])} + CGST ₹ ${n2(xdx['exC'])} + SGST ₹ ${n2(xdx['exS'])} = ₹ ${n2(xEx)} – see the Excess Debit Note${_s(xdx['dnNo']).isNotEmpty ? ' ${_e(xdx['dnNo'])}' : ''}</small><small>' : ''}'
            'Diesel ₹ ${n2(xdsl)} (no GST) – $bNote${rate0 != 0 ? ' @ ₹${fmt(rate0)}/L' : ''} – see the Debit Note – Diesel${_s(b['dnNo']).isNotEmpty ? ' ${_e(b['dnNo'])}' : ''}</small>'
            '${[fin, tank, if (tcB.isNotEmpty) 'Tank check: $tcB', if (bNoEntry.isNotEmpty) 'incl. diesel issued on days with no Log Book entry: $bNoEntry'].where((z) => z.isNotEmpty).map((z) => '<small>${_e(z)}</small>').join()}',
        '− ${n2(xX)}',
        ''
      ));
    } else if (xX != 0) {
      sum.insert(9, ('X', 'Less – Excess Debit (Debit Note) >>><small>Excess ₹ ${n2(xdx['exB'])} + CGST ₹ ${n2(xdx['exC'])} + SGST ₹ ${n2(xdx['exS'])} – see the Excess Debit Note${_s(xdx['dnNo']).isNotEmpty ? ' ${_e(xdx['dnNo'])}' : ''}</small>', '− ${n2(xX)}', ''));
    }
    sum.insert(xX != 0 ? 10 : 9, ('I', 'Net Payable Amt I = (G-H${xX != 0 ? '-X' : ''}) >>>>', n2(xdx['I']), ''));
    if (xnew) {
      sum[1] = (sum[1].$1, 'Less- Diesel Deduction >>><small>in line X below</small>', '–', sum[1].$4);
      sum[3] = ('D', 'Net Work Done Amount D=${bC != 0 ? '(A-C)' : 'A'} >>>', mbA(b, billXdW(b)), sum[3].$4);
    } else if (xdsl > 0) {
      // (update-382) the diesel is in X only; (update-385 – "view asa de", RA Bill 62) line B is shown in brackets, not taken off
      sum[3] = ('D', 'Net Work Done Amount D = ${bC != 0 ? '(A-C)' : 'A'} (the diesel is in line X) >>>', sum[3].$3, sum[3].$4);
      sum[1] = (sum[1].$1, '${sum[1].$2}<small>not taken off here – in line X below, without GST</small>', '(${mbA(b, bB)})', sum[1].$4);
    }
  }
  final xdChk = xo
      ? '<style>.bl-sum tr.rX td { background: #FFF7ED; } .bl .bl-xdchk { margin-top: 2mm; border: 1.2px solid #111; padding: 1.6mm 2.4mm; line-height: 1.4; } body.rep-bill .bl .bl-xdchk { font-size: 12.5pt; }${xdx['dX'] != null ? ' .bl-sum td small.bl-xl { display: flex; justify-content: flex-end; font-size: 1em; font-style: normal; color: #111; } .bl-xl b { min-width: 30mm; text-align: right; }' : ''}</style>'
          '${xdx['tH'] != null && xdx['dX'] != null ? xdTable(b) : xdx['tH'] != null ? cmpTable(b, 'Line X – how it is made: the bill as per the ERP and the contractor\'s invoice', 'Contractor\'s Invoice No ${_e(xdx['no'])}', [_n(b['D']), r2(2 * _n(xdx['aHalf'])), _n(xdx['aG']), _n(xdx['tH']), _n(xdx['I'])], [_n(xdx['S']), r2(_n(xdx['cE']) + _n(xdx['cF'])), _n(xdx['G']), _n(xdx['tH']), r2(_n(xdx['G']) - _n(xdx['tH']))], _n(xdx['dsl']), 'Line X = ${billXdEx(xdx) != 0 ? 'the excess billing with its GST ₹ ${n2(billXdEx(xdx))}' : ''}${billXdEx(xdx) != 0 && _n(xdx['dsl']) != 0 ? ' + ' : ''}${_n(xdx['dsl']) != 0 ? 'the diesel ₹ ${n2(xdx['dsl'])} without GST' : ''}${_n(xdx['X']) != 0 ? '' : 'nothing – his invoice is the same as this bill'}. The TDS is taken once, in line H. The party gets ₹ ${n2(xdx['I'])}.', _n(xdx['X'])) : ''}'
          '<div class="bl-xdchk">${xdx['tH'] != null ? '' : 'Check: Net Work Done (D) ₹ ${n2(b['D'])} + GST ${fmt(gstPct)}% ₹ ${n2(r2(2 * _n(xdx['aHalf'])))} − TDS ₹ ${n2(xdx['tH'] ?? b['H'])}${_n(xdx['dsl']) > 0 ? ' − Diesel ₹ ${n2(xdx['dsl'])}' : ''} = <b>₹ ${n2(r2(_n(b['D']) + 2 * _n(xdx['aHalf']) - _n(xdx['tH'] ?? b['H']) - _n(xdx['dsl'])))}</b> – the bill is paid as per the data in the system.<br>'}'
          '<b>In Word (Net Payable): ${_e(rupeesWords(xdx['I']))} /-</b></div>'
      : '';
  final netRow = bJ != 0 ? 'K' : pf ? 'M' : 'I';
  String cell((String, String, Object, String) x) {
    if (x.$3 == '') return '–';
    if (x.$3 is String) return x.$3 as String;
    final v0 = x.$3 as num;
    return '${v0 < 0 ? '− ' : x.$1 == 'J' ? '+ ' : ''}${mbA(b, v0.abs())}';
  }

  String cS(num v) => '${v < 0 ? '− ' : '+ '}₹${mbA(b, v.abs())}'; // (3.75.0, update-202) whole rupees on a bill made in whole rupees
  final corrT = corr.isEmpty
      ? ''
      : '<table class="bl-t bl-corr"><thead><tr><th colspan="7">Corrections of earlier bills taken in this bill (at the earlier bill\'s rates)</th></tr><tr><th>Earlier RA Bill</th><th>Vehicle No</th><th>What changed</th><th class="n">Difference</th><th class="n">GST</th><th class="n">TDS</th><th class="n">Note</th></tr></thead><tbody>'
          '${corr.map((z) => '<tr><td>${_e(z['billNo'])}${_n(z['rev']) != 0 ? ' (Rev ${_e(z['rev'])})' : ''}<br><small>${mbDot(z['from'])} To ${mbDot(z['to'])}</small></td><td><b>${_e(_nodash(z['no']))}</b></td><td>${corrCalc(z)}</td><td class="n">${cS(_n(z['net']))}</td>'
              '<td class="n">${_n(z['gst']) != 0 ? '${mbA(b, z['gst'])}<small>${fmt(z['gstPct'])}%</small>' : '–'}</td><td class="n">${_n(z['tds']) != 0 ? '− ${mbA(b, z['tds'])}<small>${fmt(z['tdsPct'])}%</small>' : '–'}</td>'
              '<td class="n"><b>${z['kind'] == 'Credit' ? 'Credit Note' : 'Debit Note'}</b><br>${_e(_s(z['noteNo']).isNotEmpty ? z['noteNo'] : 'on submit')}<br><b>${cS(z['kind'] == 'Credit' ? _n(z['total']) : -_n(z['total']))}</b></td></tr>').join()}</tbody></table>';
  final rev = _n(b['rev']);
  // (3.75.0, Mechanical update-202) a bill made in whole rupees: "Checked By – Billing Dept" no more; after the General Manager the
  // Head Office (Checked By, then Verified By – HO Accounts). A bill before keeps the signatures it had.
  final round = b['round'] == true;
  final signs = [
    ['Accepted By', 'Sub Contractor'],
    ['Prepared & Checked By', 'Mechanical Dept'],
    ['Checked By', 'Site Incharge'],
    if (!round) ['Checked By', 'Billing Dept'],
    ['Checked & Verified By', 'Acc. Dept'],
    ['Verified By', 'Project Manager'],
    ['Approved By', 'General Manager']
  ];
  return '<div class="bl"><div class="bl-frame">'
      '<div class="bl-top">$logoHtml<div class="bl-co">${_e(co.toUpperCase())}</div></div>'
      '<div class="bl-proj"><b>Project Name :-</b> ${_e(b['project'] ?? '')}</div>'
      '<div class="bl-title">Abstract of Bill</div>'
      '<table class="bl-head"><colgroup><col class="c1"><col class="c2"><col class="c3"></colgroup><tbody>'
      '<tr><td rowspan="4" class="bl-v"><b>${_e(_up(v['name']))}</b>${_s(v['address']).isNotEmpty ? '<br>${_e(v['address'])}' : ''}${_s(v['account']).isNotEmpty ? '<br>A/C NO :- ${_e(v['account'])}' : ''}${_s(v['ifsc']).isNotEmpty ? '<br>IFSC CODE :- ${_e(v['ifsc'])}' : ''}'
      '${_s(v['bank']).isNotEmpty ? '<br>BANK :- ${_e(v['bank'])}${_s(v['branch']).isNotEmpty ? ', ${_e(v['branch'])}' : ''}' : ''}'
      '${_s(v['pan']).isNotEmpty ? '<br>PAN NO :- ${_e(v['pan'])}' : ''}${_s(v['gst']).isNotEmpty ? '<br>GSTIN :- ${_e(v['gst'])}' : ''}${_s(v['phone']).isNotEmpty ? '<br>MOBILE NO :- ${_e(v['phone'])}' : ''}</td>'
      '<td class="k">RA BILL -</td><td class="val big"><b>${_e(b['billNo'] ?? '')}${rev != 0 ? ' (Rev ${b['rev']})' : ''}</b></td></tr>'
      '<tr><td class="k">Work Period -</td><td class="val big">${mbDot(b['from'])} To ${mbDot(b['to'])}</td></tr>'
      '<tr><td class="k">Dated -</td><td class="val">${mbDot(b['billDate'])}</td></tr>'
      '<tr><td class="k">Work Order No</td><td class="val">${_e(_s(b['woNo']).isNotEmpty ? b['woNo'] : '–')}${_s(b['woDate']).isNotEmpty ? '<br><small>Dated :- ${mbDot(b['woDate'])}</small>' : ''}</td></tr>'
      '<tr><td rowspan="2" class="bl-v"><b>${_e(co.toUpperCase())}.</b>${_s(ci['address']).isNotEmpty ? '<br>${_e(ci['address'])}' : ''}</td><td class="k">GSTIN NO -</td><td class="val">${_e(_s(ci['gstin']).isNotEmpty ? ci['gstin'] : '–')}</td></tr>'
      '<tr><td class="k">PAN NO -</td><td class="val">${_e(_s(ci['pan']).isNotEmpty ? ci['pan'] : '–')}</td></tr>'
      '${_s(b['siteAddress']).isNotEmpty ? '<tr class="bl-site"><td colspan="3"><b>SITE ADDRESS :-</b> ${_e(b['siteAddress'])}</td></tr>' : ''}'
      '</tbody></table>'
      '<div class="bl-wc"><span>Work Contract: Rent On Vehicle</span>${monthly.length == 1 ? '<span class="rpm">Rent Per Month : ₹ ${n2(monthly.first)}</span>' : monthly.length > 1 ? '<span class="rpm">Rent Per Month : as per vehicle</span>' : ''}</div>'
      '<table class="bl-t"><thead>'
      '<tr><th>Machine type</th><th>Vehicle No</th><th>Vehicle Type</th>${pmCol ? '<th class="n">Rent / Month</th>' : ''}<th>Shift</th><th>Qty</th><th>Rate</th><th>Amount</th></tr></thead><tbody>${rows.join()}</tbody></table>'
      '<table class="bl-sum"><tbody>${sum.map((x) => '<tr class="r${x.$1}"><td class="c l">${x.$1}</td><td class="t">${x.$2}</td><td class="p">${x.$4}</td><td class="n${x.$1 == netRow ? ' net' : ''}">${cell(x)}</td></tr>').join()}</tbody></table>$xdChk${pf ? pfTable(b) : ''}$corrT${_n(b['O']) != 0 ? odlTable(b) : ''}</div>'
      '<div class="bl-sign${round ? ' six' : ''}">${signs.map((x) => '<div><span></span><b>${x[0]}</b><small>${x[1]}</small></div>').join()}</div>'
      '${round ? '<div class="bl-ho"><div class="bl-ho-t">HEAD OFFICE</div>${const [['Checked By', 'HO Accounts'], ['Verified By', 'HO Accounts']].map((x) => '<div><span></span><b>${x[0]}</b><small>${x[1]}</small></div>').join()}</div>' : ''}'
      '</div>';
}

const kDocCss = '<style>'
    '.tx, .dnp { font-family: Arial, sans-serif; color: #000; border: 1.6px solid #111; font-size: 10.5pt; line-height: 1.35; }'
    '.tx table, .dnp table { width: 100%; border-collapse: collapse; table-layout: fixed; } .tx td, .tx th, .dnp td, .dnp th { border: 1px solid #111; padding: 4px 7px; vertical-align: top; text-align: left; background: #fff; color: #000; font-size: inherit; font-weight: 400; white-space: normal; overflow-wrap: anywhere; letter-spacing: 0; text-transform: none; position: static; }'
    '.tx th, .dnp th, .tx td.k { font-weight: 700; }'
    '.tx .n, .dnp .n { text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; } .tx .c, .dnp .c { text-align: center; }'
    '.tx-name, .dnp-co { text-align: center; font-weight: 700; font-size: 17pt; padding: 7px 6px 5px; border-bottom: 1px solid #111; }'
    '.tx-title, .dnp-title { text-align: center; font-weight: 700; letter-spacing: .06em; padding: 3px; border-bottom: 1px solid #111; background: #EEF1F4; }'
    '.tx th, .dnp th { background: #EEF1F4; font-weight: 700; } .tx .k { font-weight: 700; white-space: nowrap; } .tx small, .dnp small { font-size: 8.5pt; color: #333; display: block; }'
    '.tx .foot .k { white-space: normal; } .tx .sum td { font-weight: 700; } .tx .foot td { border-top: 1.6px solid #111; } .tx-sign { height: 30mm; text-align: center; vertical-align: bottom !important; }'
    '.tx-decl { text-align: center; font-size: 9pt; padding: 5px; border-top: 1px solid #111; } .dnp-sign { display: flex; justify-content: space-between; padding: 22mm 10mm 6px; font-weight: 700; }'
    '.dnp-note { padding: 6px 8px; font-size: 9.5pt; border-top: 1px solid #111; }'
    '.gdn { font-family: Arial, sans-serif; color: #000; font-size: 11pt; line-height: 1.5; padding: 10mm 12mm 4mm; background: #fff; } .gdn p { margin: 0 0 4.5mm; } .gdn-title { font-weight: 700; font-size: 12.5pt; letter-spacing: .02em; margin: 0 0 12mm; }'
    '.gdn .gdn-pt { padding-left: 4mm; } .gdn-f { font-weight: 700; border-bottom: 1px solid #111; padding: 0 1.5mm; } .gdn-sign { margin-top: 10mm; } .gdn-sign p { margin: 0 0 5mm; } .gdn-room { height: 16mm; }'
    '.gdn-line { display: inline-block; min-width: 70mm; border-bottom: 1px solid #111; padding: 0 1.5mm; min-height: 1.3em; vertical-align: bottom; }'
    '</style>';

/// 40000 → "Rupees Forty Thousand Only" (Indian counting: thousand, lakh, crore).
String rupeesWords(Object? n0) {
  var n = r2(_n(n0));
  final neg = n < 0;
  n = n.abs();
  var r = (n + 1e-9).floor();
  var p = ((n - r) * 100 + .5).floor();
  if (p >= 100) {
    r += 1;
    p = 0;
  }
  const a = ['', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen'];
  const t = ['', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'];
  String two(int x) => x < 20 ? a[x] : t[x ~/ 10] + (x % 10 != 0 ? ' ${a[x % 10]}' : '');
  String three(int x) => (x >= 100 ? '${a[x ~/ 100]} Hundred${x % 100 != 0 ? ' ' : ''}' : '') + (x % 100 != 0 ? two(x % 100) : '');
  String words(int x) {
    if (x == 0) return '';
    final out = <String>[];
    final cr = x ~/ 10000000;
    x %= 10000000;
    final lk = x ~/ 100000;
    x %= 100000;
    final th = x ~/ 1000;
    x %= 1000;
    if (cr != 0) out.add('${words(cr)} Crore');
    if (lk != 0) out.add('${two(lk)} Lakh');
    if (th != 0) out.add('${two(th)} Thousand');
    if (x != 0) out.add(three(x));
    return out.join(' ');
  }

  final w = words(r);
  return '${neg ? 'Minus ' : ''}Rupees ${w.isEmpty ? 'Zero' : w}${p != 0 ? ' and ${two(p)} Paise' : ''} Only';
}

String docDash(Object? v) => _blank(v) || _n(v) == 0 ? '-' : n2(v);

/// (3.20.0, Mechanical update-124) The month of a bill ("FOR THE MONTH OF SEPTEMBER 2026") when it is one whole calendar month,
/// else its dates ("FOR THE PERIOD 01.09.2026 TO 15.09.2026") – the web's txPeriod.
String txPeriod(Map b) {
  final f = _s(b['from']), t = _s(b['to']);
  const months = ['JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'];
  final y = int.tryParse(f.length >= 4 ? f.substring(0, 4) : '') ?? 0, mo = int.tryParse(f.length >= 7 ? f.substring(5, 7) : '') ?? 0;
  final last = mo > 0 ? DateTime.utc(y, mo + 1, 0).day : 0;
  if (RegExp(r'^\d{4}-\d{2}-01$').hasMatch(f) && mo <= 12 && t == '${f.substring(0, 8)}${'$last'.padLeft(2, '0')}') return 'FOR THE MONTH OF ${months[mo - 1]} $y';
  return 'FOR THE PERIOD ${mbDot(f)} TO ${mbDot(t)}';
}

/// The party's Tax Invoice to the company – the same figures as the Abstract (no TDS on it).
/// (3.20.0, Mechanical update-124: "tax invoice war debit as nko … fkt month ani tya month chi amount") a bill made from now on
/// (txNet): each vehicle for the month and its amount AFTER its diesel debit – no hours / days / rate, no diesel line. A bill
/// made before keeps its paper as it was.
///
/// (3.77.0, Mechanical update-204: "je party tax invoice ahe tya war debit amount nko dakhau tith direct ji abstract warti Net Work
/// Done Amount … debit kiti kay tax invoice warti nay yenar") a bill made from now on (txD): the invoice is of the Net Work Done Amount
/// (D = A − B − C) – no "Less" line. The other deduction (C) is taken off the vehicles' amounts in proportion to them (whole rupees on
/// a bill in whole rupees, the rest on the last vehicle) – the web's txShares.
List<num> txShares(Map b, List<num> base) {
  final c = _n(b['C']), tot = base.fold<num>(0, (a, x) => a + x);
  num rr(num x) => b['round'] == true ? r0(x) : r2(x);
  if (!(c > 0) || base.isEmpty) return [for (final _ in base) 0];
  var left = c;
  final out = <num>[];
  for (var i = 0; i < base.length; i++) {
    if (i == base.length - 1) {
      out.add(rr(left));
    } else {
      final num s = tot > 0 ? rr(c * base[i] / tot) : 0;
      left = r2(left - s);
      out.add(s);
    }
  }
  return out;
}

/* (3.244.0, Mechanical update-364) the Tax Invoice when the contractor's invoice is above the system's bill: HIS invoice – his number and date, his Basic,
 * CGST and SGST – each vehicle at the system's amount and what he billed above it on a line of its own ("BILLED ABOVE THE LOG BOOK & BOQ"): the system
 * cannot know which vehicle he billed it on. GST on each line only when his GST is the rate on his Basic. The web's xdInvBill. */
Map<String, dynamic> xdInvBill(Map b) {
  final x = b['xd'] as Map, ms = _maps(b['machines']), dNet = b['txD'] == true, net = b['txNet'] == true || dNet;
  final base = [for (final m in ms) net && !(_n(x['dsl']) > 0) ? r2(_n(m['amount']) - _n(m['excessAmt'])) : _n(m['amount'])], cs = dNet ? txShares(b, base) : [for (final _ in base) 0];
  final c = <String, dynamic>{
    ...b.cast<String, dynamic>(),
    'machines': [for (var i = 0; i < ms.length; i++) <String, dynamic>{...ms[i], 'amount': r2(base[i] - cs[i]), 'excessAmt': 0}],
    '_xdInv': true, 'round': false, 'txD': true, 'txNet': true,
    'A': x['S'], 'B': 0, 'C': 0, 'D': x['S'], 'E': x['cE'], 'F': x['cF'], 'G': x['G'], 'billNo': x['no'], 'billDate': x['date'], 'rev': 0,
    'companyInfo': <String, dynamic>{...((b['companyInfo'] as Map?) ?? const {}).cast<String, dynamic>(), 'invPrefix': ''},
  }..remove('xd');
  if (_n(x['exB']) != 0) (c['machines'] as List).add(<String, dynamic>{'no': '', 'type': '', 'amount': x['exB'], 'excessAmt': 0, 'lines': <Map>[], 'xdRow': true});
  final g = _n(b['gstPct']);
  c['noRowTax'] = !(r2(_n(x['S']) * g / 200) == _n(x['cE']) && _n(x['cE']) == _n(x['cF']));
  return c;
}

String taxInvoiceHtml(Map b) {
  if (b['_xdInv'] != true && billXdOn(b)) return taxInvoiceHtml(xdInvBill(b)); // (3.244.0, update-364)
  final co = _s(b['company']), ci = (b['companyInfo'] as Map?) ?? const {}, v = (b['vendor'] as Map?) ?? const {}, gst = _n(b['gstPct']), half = gst / 2;
  // (3.203.0, update-325) the party billed the full work done, without the debit: its invoice is of the work done (A) – each vehicle's whole amount
  final pf = billPf(b), dNet = !pf && b['txD'] == true, net = !pf && (b['txNet'] == true || dNet);
  final machines = _maps(b['machines']);
  final base = [for (final m in machines) net ? r2(_n(m['amount']) - _n(m['excessAmt'])) : _n(m['amount'])], cs = dNet ? txShares(b, base) : [for (final _ in base) 0];
  num amt(int i) => r2(base[i] - cs[i]);
  final Object? before = pf ? b['A'] : dNet ? b['D'] : net ? r2(_n(b['A']) - _n(b['B'])) : b['A'];
  final less = dNet || pf ? 0 : (net ? 0 : _n(b['B'])) + _n(b['C']), rowTax = gst > 0 && less == 0 && _n(b['D']) > 0 && b['noRowTax'] != true;
  final rows = <String>[];
  for (var i = 0; i < machines.length; i++) {
    final m = machines[i], ls = _maps(m['lines']);
    final lines = net || pf ? <Map>[] : ls.where((l) => !(!_blank(l['monthly']) && l['monthly'] != 0 && ls.length == 1)).toList();
    final detail = net || pf
        ? [txPeriod(b)]
        : lines.map((l) => '${_s(l['item']).isNotEmpty ? '${_up(l['item'])}${_s(l['note']).isNotEmpty ? ' – ${l['note']}' : ''}: ' : (_s(l['note']).isNotEmpty ? '${l['note']}: ' : '')}${fmt(l['qty'])} ${_s(l['unit'])} × ${n2(l['rate'])} = ${n2(l['amount'])}').toList();
    final a = amt(i);
    final num tax = rowTax ? (b['round'] == true ? r0(a * half / 100) : r2(a * half / 100)) : 0;
    rows.add('<tr><td class="c">${i + 1}</td><td>${m['xdRow'] == true ? '<b>BILLED ABOVE THE LOG BOOK &amp; BOQ</b>' : '<b>RENT ON VEHICLE ${_e(_nodash(m['no']).toUpperCase())}</b>'}${_s(m['type']).isNotEmpty ? ' <span>(${_e(_up(m['type']))})</span>' : ''}'
        '${detail.isNotEmpty ? '<small>${detail.map(_e).join('<br>')}</small>' : ''}</td><td class="n">${mbA(b, net ? a : m['amount'])}</td><td class="n">${rowTax ? mbA(b, tax) : '-'}</td><td class="n">${rowTax ? mbA(b, tax) : '-'}</td><td class="n">${mbA(b, r2(a + 2 * tax))}</td></tr>');
  }
  final pct = gst != 0 ? '${fmt(half)}%' : '';
  String dd(Object? v) => docDash(v) == '-' ? '-' : mbA(b, v); // (3.75.0, update-202) whole rupees on a bill made in whole rupees
  final sum = <(String, String)>[
    ('Total Amount Before Tax', mbA(b, before)),
    if (_n(b['B']) != 0 && !net && !pf) ('Less: Diesel deduction${_s(b['dnNo']).isNotEmpty ? ' (Debit Note ${_e(b['dnNo'])})' : ''}', '− ${mbA(b, b['B'])}'),
    if (_n(b['C']) != 0 && !dNet && !pf) ('Less: Other deduction${_s(b['cReason']).isNotEmpty ? ' (${_e(b['cReason'])})' : ''}', '− ${mbA(b, b['C'])}'),
    ('Basic Value', mbA(b, b['D'])),
    ('SGST $pct', dd(b['F'])),
    ('CGST $pct', dd(b['E'])),
    ('Total Billing Amt', mbA(b, b['G'])),
    ('Net Cheque Amount', mbA(b, b['G'])),
  ];
  final party = '<b>${_e(co.toUpperCase())}</b>', rev = _n(b['rev']);
  return '$kDocCss<div class="tx"><div class="tx-name">${_e(v['name'] ?? '')}</div><div class="tx-title">TAX INVOICE</div>'
      '<table><colgroup><col style="width:23%"><col style="width:27%"><col style="width:50%"></colgroup><tbody>'
      '<tr><td class="k">INVOICE NO:</td><td><b>${_e('${ci['invPrefix'] ?? ''}${b['billNo'] ?? ''}')}${rev != 0 ? ' (Rev ${b['rev']})' : ''}</b></td><td>${_e(b['woNo'] ?? '')}${_s(b['woDate']).isNotEmpty ? ' &nbsp; Dated :- ${mbDot(b['woDate'])}' : ''}</td></tr>'
      '<tr><td class="k">INVOICE DATE:</td><td><b>${mbDot(b['billDate'])}</b></td><td><b>Period of Service:</b> ${mbDot(b['from'])} To ${mbDot(b['to'])}</td></tr>'
      '<tr><td class="k">Reverse Charge (Y/N):</td><td>N</td><td rowspan="2"><b>Place of Service :</b> Rent On Vehicle</td></tr>'
      '<tr><td class="k">State :</td><td>MAHARASHTRA</td></tr></tbody></table>'
      '<table><colgroup><col style="width:50%"><col style="width:50%"></colgroup><tbody><tr><th class="c">Bill to Party</th><th class="c">Ship to Party</th></tr>'
      '<tr><td>To,<br>$party${_s(ci['address']).isNotEmpty ? '<br>Address : ${_e(ci['address'])}' : ''}<br><b>GST : ${_e(_s(ci['gstin']).isNotEmpty ? ci['gstin'] : '–')}</b></td>'
      '<td>To,<br>$party${_s(b['siteAddress']).isNotEmpty ? '<br>Address : ${_e(b['siteAddress'])}' : ''}<br><b>GST : ${_e(_s(ci['gstin']).isNotEmpty ? ci['gstin'] : '–')}</b></td></tr></tbody></table>'
      '<table><colgroup><col style="width:7%"><col style="width:43%"><col style="width:14%"><col style="width:11%"><col style="width:11%"><col style="width:14%"></colgroup><thead><tr><th class="c">Sr.No</th><th class="c">Description of Work</th><th class="c">Amount</th><th class="c">Add CGST $pct</th><th class="c">Add SGST $pct</th><th class="c">Total Amount</th></tr></thead><tbody>'
      '${rows.join()}<tr class="sum"><td colspan="2" class="c">Total Billing Amount</td><td class="n">${mbA(b, before)}</td><td class="n">-</td><td class="n">-</td><td class="n">${mbA(b, before)}</td></tr></tbody></table>'
      '<table class="foot"><colgroup><col style="width:50%"><col style="width:36%"><col style="width:14%"></colgroup><tbody>'
      '${[for (var i = 0; i < sum.length; i++) '<tr>${i == 0 ? '<td rowspan="${sum.length}"><b>In Word : ${_e(rupeesWords(b['G']))} /-</b></td>' : ''}<td class="k">${sum[i].$1}</td><td class="n"><b>${sum[i].$2}</b></td></tr>'].join()}'
      '<tr><td>${_e(v['name'] ?? '')}${_s(v['address']).isNotEmpty ? '<br>${_e(v['address'])}' : ''}${_s(v['account']).isNotEmpty ? '<br>AC.NO : - ${_e(v['account'])}' : ''}${_s(v['ifsc']).isNotEmpty ? '<br>IFSC CODE :${_e(v['ifsc'])}' : ''}${_s(v['bank']).isNotEmpty ? '<br>BANK : ${_e(v['bank'])}${_s(v['branch']).isNotEmpty ? ', ${_e(v['branch'])}' : ''}' : ''}'
      '${_s(v['pan']).isNotEmpty ? '<br>PAN NO :- ${_e(v['pan'])}' : ''}${_s(v['gst']).isNotEmpty ? '<br>GSTIN :- ${_e(v['gst'])}' : ''}</td><td colspan="2" class="tx-sign"><b>${_e(v['name'] ?? '')}</b><br>Authorised Signature</td></tr>'
      '</tbody></table><div class="tx-decl"><b>Declaration:</b><br>We declare that all particulars shown in the above Tax Invoice are true and correct.<br>All disputes subject to Jurisdiction of Pune</div></div>';
}

/// The Debit Note (diesel) of a bill – only when diesel is deducted (B).
String debitNoteHtml(Map b) {
  if (!(_n(b['B']) > 0)) return '';
  final co = _s(b['company']), ci = (b['companyInfo'] as Map?) ?? const {}, v = (b['vendor'] as Map?) ?? const {};
  var sr = 0;
  final rows = <String>[];
  for (final m in _maps(b['machines'])) {
    final amt = _n(m['excessAmt']);
    if (!(amt > 0)) continue;
    num rr(num v) => b['round'] == true ? r0(v) : r2(v); // (3.75.0, update-202) whole rupees
    final rate = _n(m['dieselRate']), dq = _n(m['debitQty']), eq = _n(m['excessQty']), first = dq != 0 && eq != 0 ? rr(dq * rate) : amt;
    void add(String what, num q, num a) => rows.add('<tr><td class="c">${++sr}</td><td><b>${_e(_nodash(m['no']).toUpperCase())}</b>${_s(m['type']).isNotEmpty ? ' ${_e(_up(m['type']))}' : ''}</td><td>$what</td><td class="n">${fmt(r2(q))}</td><td class="n">${rate != 0 ? n2(rate) : '-'}</td><td class="n">${mbA(b, a)}</td></tr>');
    if (dq != 0) add('Diesel issued – debit basis', dq, first);
    final t = m['tc'] as Map?;
    final num eAmt = dq != 0 ? r2(amt - first) : amt;
    if (eq != 0 && t != null && t['final'] == true) {
      add('Diesel in its tank as per the standard – the machinery left the site (final bill)', eq, eAmt);
    } else if (eq != 0 && t != null) {
      // (3.72.2, update-199) the month-end tank check: above the tank, short at the check
      final num over = _n(t['over']), short = _n(t['short']), oAmt = over > 0 && short > 0 ? rr(over * rate) : over > 0 ? eAmt : 0;
      if (over > 0) add('Diesel above the tank capacity (${fmt(t['cap'])} L) as per the standard', over, oAmt);
      if (short > 0) add('Diesel short in the tank at the check of ${mbDot(t['foundDate'])}', short, r2(eAmt - oAmt));
    } else if (eq != 0) {
      add('Diesel used over the standard average', eq, eAmt);
    }
    if (dq == 0 && eq == 0) add('Diesel deduction', 0, amt);
  }
  final rev = _n(b['rev']), ne = billNoEntry(b), tank = billTank(b), tcB = billTc(b);
  return '$kDocCss<div class="dnp"><div class="dnp-co">${_e(co.toUpperCase())}</div><div class="dnp-title">DEBIT NOTE – DIESEL</div>'
      '<table><colgroup><col style="width:50%"><col style="width:20%"><col style="width:30%"></colgroup><tbody>'
      '<tr><td rowspan="4">To,<br><b>${_e(_up(v['name']))}</b>${_s(v['address']).isNotEmpty ? '<br>${_e(v['address'])}' : ''}${_s(v['pan']).isNotEmpty ? '<br>PAN NO :- ${_e(v['pan'])}' : ''}${_s(v['gst']).isNotEmpty ? '<br>GSTIN :- ${_e(v['gst'])}' : ''}</td>'
      '<td><b>Debit Note No</b></td><td><b>${_s(b['dnNo']).isNotEmpty ? _e(b['dnNo']) : '(given when the bill is submitted)'}</b></td></tr>'
      '<tr><td><b>Date</b></td><td>${mbDot(b['billDate'])}</td></tr><tr><td><b>Against RA Bill</b></td><td>${_e(b['billNo'] ?? '')}${rev != 0 ? ' (Rev ${b['rev']})' : ''}</td></tr>'
      '<tr><td><b>Work Period</b></td><td>${mbDot(b['from'])} To ${mbDot(b['to'])}</td></tr>'
      '<tr><td colspan="3"><b>${_e(co.toUpperCase())}</b>${_s(ci['address']).isNotEmpty ? ', ${_e(ci['address'])}' : ''} &nbsp; <b>GSTIN :</b> ${_e(_s(ci['gstin']).isNotEmpty ? ci['gstin'] : '–')}${_s(b['woNo']).isNotEmpty ? ' &nbsp; <b>Work Order :</b> ${_e(b['woNo'])}' : ''}</td></tr></tbody></table>'
      '<table><colgroup><col style="width:7%"><col style="width:25%"><col style="width:32%"><col style="width:11%"><col style="width:11%"><col style="width:14%"></colgroup><thead><tr><th class="c">Sr.No</th><th>Machinery</th><th>Particular</th><th class="c">Qty (Ltr)</th><th class="c">Rate (₹/Ltr)</th><th class="c">Amount</th></tr></thead><tbody>'
      '${rows.join()}<tr><td colspan="5" class="n"><b>Total debit</b></td><td class="n"><b>${mbA(b, b['B'])}</b></td></tr>'
      '<tr><td colspan="6"><b>In Word : ${_e(rupeesWords(b['B']))} /-</b></td></tr></tbody></table>'
      '<div class="dnp-note">This amount is deducted in RA Bill No <b>${_e(b['billNo'] ?? '')}</b> ${billPf(b) ? '(in line L of the Abstract of Bill, "Less – Other debit": the party billed without the debit).' : billXdOn(b) && (b['xd'] as Map)['dX'] != null ? '(in line X of the Abstract of Bill, "Less – Diesel Debit"): the Contractor\'s Invoice No ${_e((b['xd'] as Map)['no'])} was made without this debit.' : billXdOn(b) && _n((b['xd'] as Map)['dsl']) > 0 ? '(in line X of the Abstract of Bill, after GST and TDS). No GST is debited on the diesel.' : '(line B of the Abstract of Bill, "Less – Diesel Deduction").'}${ne.isNotEmpty ? '<br>It includes diesel issued on days with no Log Book entry: ${_e(ne)}.' : ''}${tank.isNotEmpty ? '<br>Left out: ${_e(tank)}.' : ''}${tcB.isNotEmpty ? '<br>Tank check: ${_e(tcB)}.' : ''}</div>'
      '<div class="dnp-sign"><span>Accepted by – ${_e(v['name'] ?? '')}</span><span>For ${_e(co)}</span></div></div>';
}

/// The Declaration of GST non-enrolment (a party without GST registration) – one of the bill's papers.
String gstDeclHtml(Map b) {
  if (!gstDeclOn(b)) return '';
  final v = (b['vendor'] as Map?) ?? const {}, name = _s(v['name']).trim(), co = _s(b['company']).trim();
  final nos = <String>[];
  for (final m in _maps(b['machines'])) {
    final x = _nodash(m['no']).toUpperCase();
    if (x.isNotEmpty && !nos.contains(x)) nos.add(x);
  }
  final what = 'Rent on vehicle${nos.length > 1 ? 's' : ''}${nos.isNotEmpty ? ' ${nos.join(', ')}' : ''}';
  final entity = RegExp(r'^[A-Z]{3}[CFHATBLJG][A-Z][0-9]{4}[A-Z]$').hasMatch(_s(v['pan']).trim().toUpperCase());
  String f(String t) => '<b class="gdn-f">${_e(t)}</b>';
  String line(String t) => '<span class="gdn-line">${t.isNotEmpty ? '<b>${_e(t)}</b>' : ''}</span>';
  return '$kDocCss<div class="gdn"><div class="gdn-title">DECLARATION OF GST NON-ENROLMENT</div>'
      '<p>Dear Sir/Madam,</p>'
      '<p>Sub: Declaration of non-requirement of registration under the Central/State/UT/Integrated Goods and Services Tax Act, 2017</p>'
      '<p>I/We ${f(name)}, do hereby declare that I/we am/are not registered under the Goods and Services Tax Act, 2017</p>'
      '<p class="gdn-pt">-I/We deal in/supply the category of goods or services ${f(what)} which are exempted under the Goods and Service Tax Act, 2017.</p>'
      '<p class="gdn-pt">-I/We have the annual aggregate turnover below the taxable limit as specified under the Goods and Services Tax Act, 2017.</p>'
      '<p class="gdn-pt">-I/We are yet to register ourselves under the Goods and Services Tax Act, 2017.</p>'
      '<p>I/We hereby also confirm that if anytime during any financial year I/we decide or require or become liable to register under the GST, I/we undertake to provide all the requisite documents and information.</p>'
      '<p>I/We request you to consider this communication as a declaration for not requiring to be registered under the Goods and Service Tax Act, 2017.</p>'
      '<p>I/We hereby also confirm ${f(co.toUpperCase())} that shall not be liable for any loss accrued to me/us, due to any registration default with the GST.</p>'
      '<div class="gdn-sign"><p>Signature of Authorised Signatory:</p><div class="gdn-room"></div>'
      '<p>Name of the Authorised Signatory: ${line(entity ? '' : name)}</p>'
      '<p>Name of Business: ${line(entity ? name : '')}</p>'
      '<p>Date: ${line(mbDot(b['billDate']))}</p>'
      '<p>Stamp/Seal of the business entity:</p><div class="gdn-room"></div></div></div>';
}

/* (3.244.0, Mechanical update-364) THE EXCESS DEBIT NOTE – the same paper as the Debit Note (diesel): to whom, against which bill and invoice, the system's
 * work done vehicle by vehicle (A, B, C, D), his invoice against the system's bill (Basic, CGST, SGST, Total) and the difference – debited with its GST –
 * in words, why, where it is taken off (line X), the signatures. His approved paper RA63_bill_with_Excess_Debit_Note (page 3); the web's xdNoteHtml. */
String xdNoteHtml(Map b) {
  if (!billXdOn(b) || !(billXdEx(b['xd']) > 0)) return '';
  final x = b['xd'] as Map, co = _s(b['company']), ci = (b['companyInfo'] as Map?) ?? const {}, v = (b['vendor'] as Map?) ?? const {}, half = fmt(_n(b['gstPct']) / 2);
  final ms = _maps(b['machines']), xdsl = _n(x['dsl']), ex = billXdEx(x);
  final nw = x['tH'] != null, tp = fmt(_n(b['tdsPct'])), w = billXdW(b), dx = x['dX'] != null; // (3.271.0, update-387 – 389)
  final veh = '${[for (var i = 0; i < ms.length; i++) '<tr><td class="c">${i + 1}</td><td><b>${_e(_nodash(ms[i]['no']).toUpperCase())}</b>${_s(ms[i]['type']).isNotEmpty ? ' ${_e(_up(ms[i]['type']))}' : ''}</td><td class="n">${n2(ms[i]['amount'])}</td></tr>'].join()}'
      '<tr><td colspan="2" class="n"><b>Workdone (A)</b></td><td class="n"><b>${n2(b['A'])}</b></td></tr>'
      '${_n(b['B']) != 0 && !(xdsl > 0) ? '<tr><td colspan="2" class="n">Less – Diesel Deduction (B) – its own Debit Note – Diesel${_s(b['dnNo']).isNotEmpty ? ' ${_e(b['dnNo'])}' : ''}</td><td class="n">− ${n2(b['B'])}</td></tr>' : ''}'
      '${_n(b['C']) != 0 ? '<tr><td colspan="2" class="n">Less – Other Deduction (C)${_s(b['cReason']).isNotEmpty ? ' – ${_e(b['cReason'])}' : ''}</td><td class="n">− ${n2(b['C'])}</td></tr>' : ''}'
      '<tr class="xd-dt"><td colspan="2" class="n"><b>${dx ? 'Work done as per the system – before the diesel debit' : 'Net Work Done (D) – as per the system'}</b></td><td class="n"><b>${n2(w)}</b></td></tr>';
  final cmp = <(String, Object?, Object?, Object?, Object?, bool)>[
    ('Contractor\'s Invoice No ${_e(x['no'])} dated ${mbDot(x['date'])}', x['S'], x['cE'], x['cF'], x['G'], false),
    ('As per the system – RA Bill No ${_e(b['billNo'] ?? '')}, line D (Log Book &amp; BOQ)', b['D'], x['aHalf'], x['aHalf'], x['aG'], false),
    ('Excess – debited by this note', x['exB'], x['exC'], x['exS'], ex, true),
  ];
  final rev = _n(b['rev']);
  final before =
      '<table class="xd-rec"><colgroup><col style="width:40%"><col style="width:16%"><col style="width:14%"><col style="width:14%"><col style="width:16%"></colgroup><thead><tr><th colspan="5">Bill difference</th></tr>'
      '<tr><th></th><th class="c">Basic</th><th class="c">CGST $half%</th><th class="c">SGST $half%</th><th class="c">Total</th></tr></thead><tbody>'
      '${cmp.map((z) => '<tr${z.$6 ? ' class="xd-ap"' : ''}><td>${z.$1}</td><td class="n">${n2(z.$2)}</td><td class="n">${n2(z.$3)}</td><td class="n">${n2(z.$4)}</td><td class="n">${n2(z.$5)}</td></tr>').join()}'
      '<tr><td colspan="5"><b>Total debit (with GST) : ₹ ${n2(ex)} &nbsp; In Word : ${_e(rupeesWords(ex))} /-</b></td></tr></tbody></table>';
  /* (Mechanical update-384 – his words with a picture of this note: "yat pn diesel debit … dakhaw mg erp nusar kiti yeyla hawa hot contractor ni kasy dile ani excess debit samora samor lage samjel") side by side, the
   * web's: as per the ERP · as the contractor billed · the difference; then the diesel (its own note) and the two together = line X. */
  final sbs = <(String, Object?, Object?, Object?, int)>[
    if (dx) ...[
      ('Workdone', w, x['S'], x['exB'], 0),
      ('GST ${fmt(_n(b['gstPct']))}% (ERP: on ${n2(b['D'])}, after the diesel debit)', x['bGst'], r2(_n(x['cE']) + _n(x['cF'])), x['eG'], 0),
      ('Less – TDS $tp%', x['bT'], x['tH'], r2(-_n(x['eT'])), 0),
      ('Debited by this note', null, null, ex, 1),
    ] else ...[
      ('Basic', w, x['S'], x['exB'], 0),
      ('CGST $half%', x['aHalf'], x['cE'], x['exC'], 0),
      ('SGST $half%', x['aHalf'], x['cF'], x['exS'], 0),
      ('Total with GST – the excess, debited by this note', x['aG'], x['G'], r2(_n(x['exB']) + _n(x['exC']) + _n(x['exS'])), 1),
    ],
    if (xdsl > 0) ...[
      ('Diesel debit${dx ? '' : ' (no GST)'} – by its own Debit Note – Diesel${_s(b['dnNo']).isNotEmpty ? ' ${_e(b['dnNo'])}' : ''}', xdsl, null, xdsl, 0),
      ('Total debit in the bill – line X (${dx ? 'both' : 'excess + diesel'})', null, null, x['X'], 2),
    ],
  ];
  String sc(Object? v, int k) => '<td class="n">${k > 0 ? '<b>' : ''}${v == null ? '–' : '${_n(v) < 0 ? '− ' : ''}${n2(_n(v).abs())}'}${k > 0 ? '</b>' : ''}</td>';
  final sideBySide = '<table class="xd-rec"><colgroup><col style="width:37%"><col style="width:21%"><col style="width:21%"><col style="width:21%"></colgroup><thead><tr><th colspan="4">Bill difference – side by side</th></tr>'
      '<tr><th></th><th class="c">As per the ERP<br>(Log Book &amp; BOQ)</th><th class="c">Contractor\'s Invoice<br>No ${_e(x['no'])} dated ${mbDot(x['date'])}</th><th class="c">Difference<br>(debit)</th></tr></thead><tbody>'
      '${sbs.map((z) => '<tr${z.$5 == 1 ? ' class="xd-ap"' : ''}><td>${z.$5 > 0 ? '<b>${z.$1}</b>' : z.$1}</td>${sc(z.$2, z.$5)}${sc(z.$3, z.$5)}${sc(z.$4, z.$5)}</tr>').join()}'
      '<tr><td colspan="4"><b>Total of this Debit Note (with GST${dx ? ', less TDS' : ''}) : ₹ ${n2(ex)} &nbsp; In Word : ${_e(rupeesWords(ex))} /-</b></td></tr></tbody></table>';
  // its own rows' look here – kDocCss is every paper's and stays as the web's papers of before (test/bill_test.dart, to the character)
  return '$kDocCss<style>.dnp tr.xd-dt td { background: #EEF1F4; } .dnp table.xd-rec { margin-top: 2mm; } .dnp table.xd-rec tr.xd-ap td { font-weight: 700; background: #FFF7ED; }</style>'
      '<div class="dnp"><div class="dnp-co">${_e(co.toUpperCase())}</div><div class="dnp-title">DEBIT NOTE – EXCESS CLAIM (BILL DIFFERENCE)</div>'
      '<table><colgroup><col style="width:50%"><col style="width:20%"><col style="width:30%"></colgroup><tbody>'
      '<tr><td rowspan="5">To,<br><b>${_e(_up(v['name']))}</b>${_s(v['address']).isNotEmpty ? '<br>${_e(v['address'])}' : ''}${_s(v['pan']).isNotEmpty ? '<br>PAN NO :- ${_e(v['pan'])}' : ''}${_s(v['gst']).isNotEmpty ? '<br>GSTIN :- ${_e(v['gst'])}' : ''}</td>'
      '<td><b>Debit Note No</b></td><td><b>${_s(x['dnNo']).isNotEmpty ? _e(x['dnNo']) : '(given when the bill is submitted)'}</b></td></tr>'
      '<tr><td><b>Date</b></td><td>${mbDot(b['billDate'])}</td></tr><tr><td><b>Against RA Bill</b></td><td>${_e(b['billNo'] ?? '')}${rev != 0 ? ' (Rev ${b['rev']})' : ''}</td></tr>'
      '<tr><td><b>Contractor\'s Invoice</b></td><td>No ${_e(x['no'])} dated ${mbDot(x['date'])}</td></tr>'
      '<tr><td><b>Work Period</b></td><td>${mbDot(b['from'])} To ${mbDot(b['to'])}</td></tr>'
      '<tr><td colspan="3"><b>${_e(co.toUpperCase())}</b>${_s(ci['address']).isNotEmpty ? ', ${_e(ci['address'])}' : ''} &nbsp; <b>GSTIN :</b> ${_e(_s(ci['gstin']).isNotEmpty ? ci['gstin'] : '–')}${_s(b['woNo']).isNotEmpty ? ' &nbsp; <b>Work Order :</b> ${_e(b['woNo'])}' : ''}</td></tr></tbody></table>'
      '<table><colgroup><col style="width:8%"><col style="width:66%"><col style="width:26%"></colgroup><thead><tr><th colspan="3">Work done as per the Log Book and the BOQ – this bill</th></tr>'
      '<tr><th class="c">Sr.No</th><th>Machinery</th><th class="c">Amount</th></tr></thead><tbody>$veh</tbody></table>'
      '${nw ? sideBySide : before}'
      '<div class="dnp-note"><b>Debit reason:</b> ${dx && !(_n(x['exB']) > 0) ? 'the Contractor\'s invoice was made without the diesel debit, so its GST and TDS are of the full work done (₹ ${n2(x['S'])}).' : 'the Contractor\'s invoice is above the work done as per the Log Book and the BOQ of this bill (₹ ${n2(x['S'])} against ₹ ${n2(w)}).'} '
      'This amount is deducted in RA Bill No <b>${_e(b['billNo'] ?? '')}</b> – line X of the Abstract of Bill, "Less – ${dx ? 'Total Debit' : 'Excess Debit${xdsl > 0 ? ' with GST + Diesel Debit' : ''}'}", after GST and TDS. ${nw ? 'The TDS of the bill is on the Contractor\'s Basic, as the GST ($tp% of ₹ ${n2(x['S'])} = ₹ ${n2(x['tH'])}) and is deducted ${dx ? 'in line H; the TDS on what is debited is given back in this note (₹ ${n2(x['eT'])}).' : 'once, in line H.'}' : 'The TDS of the bill is on D (${fmt(b['tdsPct'])}% of ₹ ${n2(b['D'])} = ₹ ${n2(b['H'])}).'}'
      '${xdsl > 0 ? ' The diesel (₹ ${n2(xdsl)}${dx ? '' : ', no GST'}) is debited by its own Debit Note – Diesel${_s(b['dnNo']).isNotEmpty ? ' ${_e(b['dnNo'])}' : ''}, not by this one; both are in line X.' : _n(b['B']) != 0 ? ' The diesel is debited by its own Debit Note – Diesel (line B), not by this one.' : ''}${_s(x['rem']).trim().isNotEmpty ? '<br><b>Remark:</b> ${_e(_s(x['rem']).trim())}' : ''}</div>'
      '<div class="dnp-sign"><span>Accepted by – ${_e(v['name'] ?? '')}</span><span>For ${_e(co)}</span></div></div>';
}

/// The papers of one bill as print pages: Abstract, Tax Invoice, GST declaration (a party without GST), Debit Note (when there is one),
/// (3.244.0, update-364) the Excess Debit Note after the diesel's.
String billSheets(Map b, String cls, {String logo = ''}) {
  final dn = debitNoteHtml(b), gd = gstDeclHtml(b), xn = xdNoteHtml(b);
  return [
    '<section class="billsheet$cls">${billHtml(b, logo: logo)}</section>',
    '<section class="billsheet$cls">${taxInvoiceHtml(b)}</section>',
    if (gd.isNotEmpty) '<section class="billsheet$cls">$gd</section>',
    if (dn.isNotEmpty) '<section class="billsheet$cls">$dn</section>',
    if (xn.isNotEmpty) '<section class="billsheet$cls">$xn</section>',
  ].join();
}

/// A saved debit note (work charged to a party, or a correction) as printed.
String debitNoteDocHtml(Map n) {
  final ci = (n['companyInfo'] as Map?) ?? const {}, v = (n['vendorInfo'] as Map?) ?? {'name': n['vendor']};
  String pct(Object? x) => _n(x) != 0 ? '${fmt(x)}%' : '';
  final lines = _maps(n['lines']);
  final rows = [for (var i = 0; i < lines.length; i++) '<tr><td class="c">${i + 1}</td><td><b>${_e(lines[i]['machinery'] ?? '')}</b></td><td>${_e(lines[i]['particular'] ?? '')}</td><td class="n">${fmt(lines[i]['qty'])} ${_e(lines[i]['unit'] ?? '')}</td><td class="n">${n2(lines[i]['rate'])}</td><td class="n">${n2(lines[i]['amount'])}</td></tr>'];
  final cn = n['kind'] == 'Correction CN';
  final sum = <(String, String)>[
    ('Amount', n2(n['amount'])),
    if (_n(n['gst']) != 0) ('Add: GST ${pct(n['gstPct'])}', n2(n['gst'])),
    if (_n(n['tds']) != 0) ('Less: TDS ${pct(n['tdsPct'])}', '− ${n2(n['tds'])}'),
    (cn ? 'Total credit' : 'Total debit', n2(n['total'])),
  ];
  final vName = _s(v['name']).isNotEmpty ? v['name'] : n['vendor'];
  return '$kDocCss<div class="dnp"><div class="dnp-co">${_e(_up(n['company']))}</div><div class="dnp-title">${cn ? 'CREDIT NOTE' : 'DEBIT NOTE'}${n['status'] == 'Cancelled' ? ' – CANCELLED' : ''}</div>'
      '<table><colgroup><col style="width:50%"><col style="width:20%"><col style="width:30%"></colgroup><tbody>'
      '<tr><td rowspan="3">To,<br><b>${_e(_up(vName))}</b>${_s(v['address']).isNotEmpty ? '<br>${_e(v['address'])}' : ''}${_s(v['pan']).isNotEmpty ? '<br>PAN NO :- ${_e(v['pan'])}' : ''}${_s(v['gst']).isNotEmpty ? '<br>GSTIN :- ${_e(v['gst'])}' : ''}</td>'
      '<td><b>${cn ? 'Credit' : 'Debit'} Note No</b></td><td><b>${_e(n['no'])}</b></td></tr><tr><td><b>Date</b></td><td>${mbDot(n['date'])}</td></tr>'
      '<tr><td><b>Work Period</b></td><td>${_s(n['from']).isNotEmpty ? '${mbDot(n['from'])} To ${mbDot(_s(n['to']).isNotEmpty ? n['to'] : n['from'])}' : '–'}</td></tr>'
      '<tr><td colspan="3"><b>${_e(_up(n['company']))}</b>${_s(ci['address']).isNotEmpty ? ', ${_e(ci['address'])}' : ''} &nbsp; <b>GSTIN :</b> ${_e(_s(ci['gstin']).isNotEmpty ? ci['gstin'] : '–')}</td></tr></tbody></table>'
      '<table><colgroup><col style="width:7%"><col style="width:22%"><col style="width:33%"><col style="width:13%"><col style="width:11%"><col style="width:14%"></colgroup><thead><tr><th class="c">Sr.No</th><th>Machinery</th><th>Particular</th><th class="c">Qty</th><th class="c">Rate</th><th class="c">Amount</th></tr></thead><tbody>'
      '${rows.join()}${[for (var i = 0; i < sum.length; i++) '<tr><td colspan="5" class="n">${i == sum.length - 1 ? '<b>${sum[i].$1}</b>' : sum[i].$1}</td><td class="n">${i == sum.length - 1 ? '<b>${sum[i].$2}</b>' : sum[i].$2}</td></tr>'].join()}'
      '<tr><td colspan="6"><b>In Word : ${_e(rupeesWords(n['total']))} /-</b></td></tr></tbody></table>'
      '${_s(n['remark']).isNotEmpty ? '<div class="dnp-note">${_e(n['remark'])}</div>' : ''}'
      '<div class="dnp-sign"><span>Accepted by – ${_e(vName ?? '')}</span><span>For ${_e(n['company'] ?? '')}</span></div></div>';
}

/// (3.32.0 – the web's update-151) The note printed above a saved bill's Log Book, word for word as the web's billLogOf. [ev] is
/// (3.34.0, Mechanical update-153 – the web's billAttHtml) the annex of a saved bill's files (getBillAttachments): each file once,
/// with its entries and fingerprint; photos shown, a PDF marked; "as submitted" (its evidence) or, a legacy bill, today's.
String billAttHtml(Map? r) {
  final files = [for (final f in (r?['files'] as List? ?? const [])) if (f is Map) f];
  if (files.isEmpty) return '';
  final fixed = r!['fixed'] == true, rev = '${r['rev'] ?? ''}';
  final b = StringBuffer('<section class="billsheet bill-att"><h2>Attachments of the Log Book – RA Bill ${_e('${r['billNo'] ?? ''}')}${rev.isNotEmpty && rev != '0' ? ' rev ${_e(rev)}' : ''} (${files.length} file${files.length == 1 ? '' : 's'})</h2>');
  b.write('<div class="ev-note${fixed ? '' : ' legacy'}">${fixed ? 'The files each entry had when the bill was submitted – kept with the bill; a file is kept under its fingerprint (SHA-256) and never changed.' : 'This bill was submitted before files were kept with bills: these are the files the entries have TODAY.'}</div><div class="ba-grid">');
  for (final (i, f) in files.indexed) {
    final pdf = '${f['mime']}' == 'application/pdf', url = '${f['url'] ?? ''}', sha = '${f['sha'] ?? ''}';
    final ents = [for (final e in (f['entries'] as List? ?? const [])) if (e is Map) _e('${e['no']} · ${showDate('${e['date'] ?? ''}')} · ${e['shift'] ?? ''}')].join('<br>');
    final name = '${f['name'] ?? ''}'.isNotEmpty ? '${f['name']}' : (pdf ? 'document.pdf' : 'photo');
    b.write('<figure>${pdf ? '<div class="ba-pdf">PDF</div>' : url.isNotEmpty ? '<img alt="" src="${_e(url)}">' : ''}<figcaption><b>${i + 1}.</b> ${_e(name)}<br>$ents<br>SHA-256 ${_e(sha.length > 20 ? sha.substring(0, 20) : sha)}…</figcaption></figure>');
  }
  b.write('</div></section>');
  return b.toString();
}

/// the server's getBillEvidence answer: kind 'submission' – the Log Book AS SUBMITTED (kept with the bill, never changed), with
/// its check; anything else (a bill submitted before, or no answer) – the Log Book of TODAY, said so, with how many entries of its
/// machinery and dates changed after the bill was saved. [now]: the time of this print (the phone's time).
String evNoteHtml(Map b, Map? ev, DateTime now) {
  String two(int v) => v.toString().padLeft(2, '0');
  String stamp(DateTime t) => '${showDate('${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}')} ${two(t.hour)}:${two(t.minute)}';
  int n(Object? v) => (num.tryParse('${v ?? 0}') ?? 0).toInt();
  if (ev != null && ev['kind'] == 'submission') {
    final c = (ev['check'] as Map?) ?? const {}, ok = c['ok'] == true, bad = (c['bad'] as List?) ?? const [];
    final t0 = DateTime.tryParse('${ev['submittedAt'] ?? ''}')?.toLocal(); // (the database keeps the time in UTC – shown in the phone's time)
    final billNo = '${ev['billNoThen'] ?? ''}'.isNotEmpty ? ev['billNoThen'] : b['billNo'];
    final rev = num.tryParse('${ev['revThen'] ?? 0}') ?? 0, by = '${ev['submittedBy'] ?? ''}', count = n(ev['count']), hash = '${ev['hash'] ?? ''}';
    return '<div class="ev-note${ok ? '' : ' bad'}">Log Book as submitted with RA Bill ${_e(billNo)}${rev != 0 ? ' rev ${_e(ev['revThen'])}' : ''}'
        '${t0 != null ? ' on ${_e(stamp(t0))}' : ''}${by.isNotEmpty ? ' by ${_e(by)}' : ''} – kept with the bill, never changed afterwards. '
        '${ok ? 'Evidence check ✔ ($count entr${count == 1 ? 'y' : 'ies'}, SHA-256 ${_e(hash.length > 16 ? hash.substring(0, 16) : hash)}…).' : 'EVIDENCE CHECK FAILED – ${bad.isNotEmpty ? '${bad.length} entr${bad.length == 1 ? 'y does not match its record' : 'ies do not match their records'}' : 'the record does not match its fingerprint'}. Tell the Super Admin.'}</div>';
  }
  final ch = ev == null ? null : ev['changes'] as Map?;
  final changed = n(ch?['changed']), added = n(ch?['added']), deleted = n(ch?['deleted']);
  return '<div class="ev-note legacy">This bill was submitted before the Log Book was kept with bills. The Log Book below is TODAY\'S Log Book (${_e(stamp(now))}), not a record of the time of submission.'
      '${ch != null ? ' Since the bill was saved: ${changed != 0 || added != 0 || deleted != 0 ? '$changed entr${changed == 1 ? 'y' : 'ies'} changed, $added added, $deleted deleted' : 'no entry of its machinery and dates was changed, added or deleted'} (by the database\'s own times).' : ''}</div>';
}

/// The page to print: bills (and their Log Books) on A4, as the web's print window. [foot]: the name at the foot of each page.
String billPrintHtml(String title, String pages, {bool withLb = false, String foot = ''}) =>
    '<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>${_e(title)}</title>'
    '<style>$kPrintCss${foot.isNotEmpty ? '@page { @bottom-left { content: "${(RegExp('sketchline', caseSensitive: false).hasMatch(foot) ? foot.toUpperCase() : foot).replaceAll(RegExp(r'["\\]'), '')}  |  Fleet ERP"; } }' : ''}</style>'
    '<style id="orient">$kOrientP</style></head><body class="rep rep-bill${withLb ? ' rep-lb' : ''}"><div class="sheet">$pages</div></body></html>';
