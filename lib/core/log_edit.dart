/* EDIT LOG BOOK (3.6.0) – one machinery and a range of dates: all its entries open together, everything is worked out again while
 * typing, and one save sends the whole lot (getLogEditData → saveLogBulk). The web's rules word for word (App.html "EDIT LOG BOOK",
 * LX): a changed Close moves the Start of the next row that reads that meter; Start below the Close before it is red ("Use it");
 * one entry a shift and a Full Day entry stands alone; a machinery whose BOQ has two or more hour (or KM) works may have a row for
 * each work in one shift (saved as ONE entry with its rows, "_parts"); a machinery on hours only (update-77 / 78) may start a row
 * higher (the hours between are not counted) and have a row by Time among its rows by Hrs, and no other entry is moved by it;
 * dates of a submitted RA Bill are shown, not changed (the Super Admin changes them); "+ Add row" (the first free date, or the other
 * shift of the ticked dates), "Add all missing dates", "+ work in this shift", Delete; the opening diesel of the month on the 1st;
 * the Item-wise BOQ box (pick one work, or Split). Only the screen is the phone's own (screens/log_edit.dart). */
import 'assets.dart' show worksOf;
import 'dash.dart' show kDayStatus;
import 'format.dart';
import 'masters.dart' show itemKind;
import 'session.dart';

const kWaysAll = ['KM', 'Hrs', 'KM + Hrs', 'Time', 'Trip', 'Day'];
const kItemWords = {'hr': 'hr', 'km': 'km', 'trip': 'trips'};

/// As the web's Math.round(n * 100) / 100 (a half goes up, also below 0).
num r2(num n) => (n * 100 + .5).floor() / 100;

/// '' / null → '' (empty), else the number (as the web's lxN).
Object lxN(Object? v) => v == null || v == '' ? '' : (v is num ? v : (num.tryParse('$v'.trim()) ?? ''));

/// A value as the web writes it with String(): 1008 (not 1008.0), '' for nothing.
String js(Object? v) {
  if (v == null) return '';
  if (v is double && v.isFinite && v == v.truncateToDouble() && v.abs() < 1e15) return v.toInt().toString();
  return '$v';
}

num _n0(Object? v) => asNum(v) ?? 0;
String _s(Object? v) => v == null ? '' : '$v';

// ---------- times (as the web: tMin, slotMin, slotsParse, slotsGap, lgTimeHrs) ----------
int? tMin(String t) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(t);
  return m == null ? null : int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
}

int? slotMin(String a, String b) {
  final x = tMin(a), y = tMin(b);
  if (x == null || y == null) return null;
  var d = y - x;
  if (d <= 0) d += 1440;
  return d;
}

/// '11:00-13:00,14:00-17:00' → [[11:00, 13:00], [14:00, 17:00]]
List<List<String>> slotsParse(Object? v) => [
      for (final x in _s(v).split(','))
        if (RegExp(r'^\s*(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})\s*$').firstMatch(x) case final m?) [m.group(1)!, m.group(2)!],
    ];

/// Minutes between the times of a split.
int slotsGap(List<List<String>> sl) {
  int? cur, first;
  var mins = 0;
  for (final x in sl) {
    final a = tMin(x[0]), d = slotMin(x[0], x[1]);
    if (a == null || d == null) return 0;
    var at = a;
    if (cur != null) {
      while (at < cur) {
        at += 1440;
      }
    }
    first ??= at;
    cur = at + d;
    mins += d;
  }
  return first == null ? 0 : (cur! - first) - mins;
}

/// update-144: the From – To of a row by Time as minutes in the order of its shift (a Night's times after midnight come last; the
/// row's own times follow each other) – the web's timeSpansP / the server's timeSpans_.
List<List<int>> timeSpans(List<List<String>> sl, String shift) {
  int? cur;
  final out = <List<int>>[];
  for (final x in sl) {
    final a = tMin(x[0]), d = slotMin(x[0], x[1]);
    if (a == null || d == null) continue;
    var at = cur == null ? (shift == 'Night' && a < 720 ? a + 1440 : a) : a;
    if (cur != null) {
      while (at < cur) {
        at += 1440;
      }
    }
    cur = at + d;
    out.add([at, at + d]);
  }
  return out;
}

/// Two rows "meet" when one of their times overlaps.
bool spansMeet(List<List<int>> a, List<List<int>> b) => a.any((u) => b.any((v) => u[0] < v[1] && v[0] < u[1]));
String slotsSay(List<List<String>> sl) => sl.map((x) => '${x[0]} – ${x[1]}').join(', ');

/// Hours of From – To less the break in minutes ('' when a time is missing).
Object lgTimeHrs(String a, String b, Object? brk) {
  if (a.isEmpty || b.isEmpty) return '';
  final x = tMin(a), y = tMin(b);
  if (x == null || y == null) return 0;
  num mins = y - x;
  if (mins <= 0) mins += 1440;
  final br = _n0(brk);
  mins -= br > 0 ? br : 0;
  return mins > 0 ? r2(mins / 60) : 0;
}

/// The typed items as one comparable text (blank / 0 left out, the first Day item is the default) – as the web's itemSig.
String itemSig(List<Map> items, Map<String, Object?> vals) {
  final days = items.where((it) => itemKind('${it['basis']}') == 'day').toList(), first = days.isEmpty ? '' : '${days.first['name']}';
  final keys = vals.keys.where((k) => k == '_day' ? days.length > 1 && _s(vals[k]).isNotEmpty && vals[k] != first : _n0(vals[k]) > 0).toList()..sort();
  return keys.map((k) => k == '_day' ? 'Day item: ${vals[k]}' : '$k ${js(_n0(vals[k]))}').join(', ');
}

// =====================================================================================================================
//  ONE ROW OF THE GRID
// =====================================================================================================================
class LxRow {
  String key = '', date = '', shift = 'Full Day', mode = '';
  bool isNew = false, half = false, sel = false;
  Object okm = '', ckm = '', ohr = '', chr = '', tBrk = '', trip = '', odsl0 = '', odSet = '';
  String tStart = '', tEnd = '', tSlots = '', challan = '', remark = '', chFrom = '', chTo = '', work = '', itemSig = '';
  Map<String, Object?> items = {};
  Map<String, String>? pick; // the work picked of each kind ('' = none yet, '_split') – as the web's r._pick
  Map<String, Object?>? orig; // as loaded (a new row: {})
  Map? lock; // the submitted bill that holds its date
  num? fixK, fixH; // "Use it": the Start it should have
  /// (3.225.0, Mechanical update-357) its overtime From – To on a row by KM (otOn: shown); otTyped: an entry of before whose hours were typed
  bool otOn = false, otTyped = false;
  String otFrom = '', otTo = '';
  /// (3.274.0, Mechanical update-396) "Meter changed": its Start is the new meter's – not held against the Close before it, never moved by itself
  bool nm = false;
  /// (3.243.0, Mechanical update-363) the times of a row by Time as they stand on the screen (a time half typed too); null = as loaded
  List<List<String>>? sl;

  static const compared = ['shift', 'mode', 'half', 'okm', 'ckm', 'ohr', 'chr', 'tStart', 'tEnd', 'tBrk', 'tSlots', 'trip', 'challan', 'remark', 'chFrom', 'chTo', 'work', 'odSet', 'itemSig', 'otOn', 'otFrom', 'otTo', 'nm'];

  Object? operator [](String f) => switch (f) {
        'key' => key,
        'date' => date,
        'shift' => shift,
        'mode' => mode,
        'half' => half,
        'okm' => okm,
        'ckm' => ckm,
        'ohr' => ohr,
        'chr' => chr,
        'tStart' => tStart,
        'tEnd' => tEnd,
        'tBrk' => tBrk,
        'tSlots' => tSlots,
        'trip' => trip,
        'challan' => challan,
        'remark' => remark,
        'chFrom' => chFrom,
        'chTo' => chTo,
        'work' => work,
        'odSet' => odSet,
        'itemSig' => itemSig,
        'otOn' => otOn,
        'otFrom' => otFrom,
        'otTo' => otTo,
        'nm' => nm,
        _ => null,
      };

  void operator []=(String f, Object? v) {
    switch (f) {
      case 'okm':
        okm = lxN(v);
      case 'ckm':
        ckm = lxN(v);
      case 'ohr':
        ohr = lxN(v);
      case 'chr':
        chr = lxN(v);
      case 'tBrk':
        tBrk = lxN(v);
      case 'trip':
        trip = lxN(v);
      case 'odSet':
        odSet = lxN(v);
      case 'tStart':
        tStart = _s(v);
      case 'tEnd':
        tEnd = _s(v);
      case 'challan':
        challan = _s(v);
      case 'remark':
        remark = _s(v);
      case 'chFrom':
        chFrom = _s(v);
      case 'chTo':
        chTo = _s(v);
      case 'work':
        work = _s(v);
      case 'otFrom':
        otFrom = _s(v);
      case 'otTo':
        otTo = _s(v);
    }
  }

  Map<String, Object?> snap() => {for (final k in [...compared, 'date']) k: this[k]};

  LxRow copy() => LxRow()
    ..key = key
    ..date = date
    ..shift = shift
    ..mode = mode
    ..isNew = isNew
    ..half = half
    ..okm = okm
    ..ckm = ckm
    ..ohr = ohr
    ..chr = chr
    ..tStart = tStart
    ..tEnd = tEnd
    ..tBrk = tBrk
    ..tSlots = tSlots
    ..trip = trip
    ..challan = challan
    ..remark = remark
    ..chFrom = chFrom
    ..chTo = chTo
    ..work = work
    ..odsl0 = odsl0
    ..odSet = odSet
    ..items = {...items}
    ..itemSig = itemSig
    ..otOn = otOn
    ..otTyped = otTyped
    ..otFrom = otFrom
    ..otTo = otTo
    ..nm = nm
    ..sl = sl == null ? null : [for (final t in sl!) [...t]]
    ..pick = pick == null ? null : {...pick!};
}

/// The item box of a row (the web's itemBoxHtml / itemBoxCalc): the works of each kind, the pick, what is left for the "rest" item.
class LxKind {
  LxKind(this.k, this.names, this.inputs, this.restName);
  final String k, restName;
  final List<String> names, inputs; // every work of the kind (the chips) · the works typed (not "rest")
  bool get group => names.length > 1; // a work to pick (or Split)
  String pick = '', say = '', restSay = '';
  bool restBad = false, need = false;
}

class LxBox {
  final kinds = <LxKind>[];
  final days = <String>[]; // Day items to pick from (two or more)
  String day = '', bad = '';
  bool get empty => kinds.isEmpty && days.isEmpty;
}

/// The figures of a row (lxCalc).
class LxFig {
  Object wk = '', wh = '';
  num need = 0, open = 0, iss = 0, close = 0;
  bool bad = false, changed = false, odBox = false, odTyped = false, overCap = false, misK = false, misH = false, fixable = false, meterNew = false, meterAsk = false;
  String total = '–', note = '', gapNote = '', slotNote = '', overNote = '';
  LxBox? box;
  num ot = 0; // (3.225.0, update-357) its overtime hours
  String otBad = '';
  String timeNote = ''; // (3.243.0, Mechanical update-363) its times: a time not whole, or not in the order they were worked
}

class LxCalc {
  final figs = <LxFig>[];
  num tk = 0, th = 0, ti = 0, tc = 0, closing = 0, tot = 0; // tot: the overtime hours (3.225.0, update-357)
  int bad = 0, chg = 0, slots = 0, pbad = 0, mis = 0, entries = 0, deleted = 0;
  bool canSave = false;
  String sum = '', badSay = '';
  int get total => chg + deleted;
}

// =====================================================================================================================
//  THE GRID
// =====================================================================================================================
class LogEdit {
  LogEdit(Map<String, dynamic> data, {required this.superUser, required this.today, this.canEdit = true}) : d = data {
    _load();
  }
  final Map<String, dynamic> d;
  final bool superUser, canEdit;
  final String today;
  List<LxRow> rows = [];
  final deleted = <String>[];
  final odsl = '';
  final cut = <String, bool>{};
  final pc = <String, int>{};
  final pk = <String, ({bool o, bool x, bool tr})>{}; // (Mechanical update-146 review) what the loaded rows of an entry carry

  Map<String, dynamic> get m => (d['machine'] as Map? ?? {}).cast<String, dynamic>();
  Machine get mach => Machine(m);
  String get no => '${m['id'] ?? ''}';
  String get from => '${d['from'] ?? ''}';
  String get to => '${d['to'] ?? ''}';
  String get unit => '${m['unit'] ?? ''}';
  List<Map> get locks => (d['locks'] as List? ?? const []).whereType<Map>().toList();
  Map get boqItems => d['boqItems'] as Map? ?? const {};
  bool get itemCol => boqItems.isNotEmpty;
  List<Map> boqOf(String date) => (boqItems[date] as List? ?? const []).whereType<Map>().toList();
  List<String> get modes => mach.modes;
  List<String> get modesAll => [...modes, ...kDayStatus];
  bool get meterKm => Machine.fmtModes[mach.lbFormat]?.any(hasKm) ?? (worksOf(m).contains('KM') || worksOf(m).contains('KM + Hrs'));
  bool get meterHr => Machine.fmtModes[mach.lbFormat]?.any(hasHr) ?? (worksOf(m).contains('Hrs') || worksOf(m).contains('KM + Hrs'));
  bool get ho => meterHr && !meterKm; // update-77: read by the hour meter only

  /// (Mechanical update-349, 15-12-2026 – a car on KM whose BOQ pays "Over time" per hour; his words: "km pn haw aste ani time pn haw aste … 2 ni pn
  /// save krta yaw") a row by Time (its overtime) on a date whose BOQ pays a work per hour and fewer than two per KM – without Time ticked (the
  /// server's otTimeOk_); its Asset Master, averages and the monthly report stay by KM.
  bool otTime(String date) {
    final its = boqOf(date);
    return !ho && mach.lbFormat != 'I' && modes.contains('KM') && !modes.contains('Time') &&
        its.any((it) => itemKind('${it['basis']}') == 'hr') && its.where((it) => itemKind('${it['basis']}') == 'km').length < 2;
  }

  /// (update-349) rows by KM and rows by Time in one shift – one entry by KM: its KM from the rows by KM, its hours from the rows by Time
  /// (a KM meter, not on hours only, fewer than two works paid per KM in its BOQ – as the server's logRowsKind_).
  bool kt(List<LxRow> grp) =>
      !ho && grp.length > 1 && grp.any((x) => way(x) == 'KM') && grp.any((x) => way(x) == 'Time') && grp.every((x) => way(x) == 'KM' || way(x) == 'Time') &&
      boqOf(grp.first.date).where((it) => itemKind('${it['basis']}') == 'km').length < 2;

  String way(LxRow r) => r.mode.isNotEmpty ? r.mode : unit;
  String slot(LxRow r) => '${r.date}|${r.shift}';
  List<LxRow> slotRows(LxRow r) => rows.where((x) => x.date == r.date && x.shift == r.shift).toList();

  /// The submitted bill that holds a date (null = free; the Super Admin changes them – update-108).
  Map? lockOf(String dk) => superUser ? null : locks.where((l) => '${l['from']}'.compareTo(dk) <= 0 && dk.compareTo('${l['to']}') <= 0).firstOrNull;

  /// (3.33.0 – Mechanical update-152) an approved entry (saved through a verification rule): read-only here too, but for the Super Admin.
  Map? apLock(Map r) => superUser || r['ap'] is! Map ? null : {'ap': r['ap']};

  /// The kind of work that may have a row each on this row's date ('hr' / 'km'; '' = none).
  String partKind(LxRow r) {
    final its = boqOf(r.date), w = way(r);
    int n(String k) => its.where((it) => itemKind('${it['basis']}') == k).length;
    if (ho && (hasHr(w) || w == 'Time')) return 'hr';
    if (w == 'Time') return 'hr'; // (Mechanical update-144, 23-10-2026 "sagle machinery la ha rule ghe": every machinery – rows by Time)
    if (hasHr(w) && n('hr') > 1) return 'hr';
    if (hasKm(w) && n('km') > 1) return 'km';
    // (Mechanical update-146) every machinery – rows by its readings, by trips or by the day (a water tanker: its own trip list)
    return hasKm(w) ? 'km' : hasHr(w) ? 'hr' : w == 'Trip' && mach.lbFormat != 'I' ? 'trip' : w == 'Day' ? 'day' : '';
  }

  /// Its rows need no work picked when the BOQ has fewer than two works of the row's measure (update-146: any machinery; by trips / by the day always).
  bool plain(LxRow r) {
    final k = partKind(r);
    return k.isNotEmpty && (k == 'day' || boqOf(r.date).where((it) => itemKind('${it['basis']}') == k).length < 2); // (review: trips with two works – each row ONE of them)
  }
  bool later(LxRow r) => partKind(r).isNotEmpty && slotRows(r).first != r;
  bool canMore(LxRow r) => partKind(r).isNotEmpty && r.lock == null && !kDayStatus.contains(way(r));

  num rowQty(LxRow r, String k) {
    if (k == 'trip') return asNum(r.trip) ?? 0;
    if (k == 'day') return 1;
    if (way(r) == 'Time') return asNum(lgTimeHrs(r.tStart, r.tEnd, r.tBrk)) ?? 0; // (update-349: also a row by Time among the rows by KM)
    if (k == 'hr') return r.ohr != '' && r.chr != '' ? r2(_n0(r.chr) - _n0(r.ohr)) : 0;
    return r.okm != '' && r.ckm != '' ? r2(_n0(r.ckm) - _n0(r.okm)) : 0;
  }

  /// (3.224.0, Mechanical update-355) the hours typed in a row's works per hour (the web's otTyped) – the overtime of a KM row.
  num otTyped(LxRow r) => r2(boqOf(r.date).where((it) => itemKind('${it['basis']}') == 'hr' && it['qty'] != 'rest').fold<num>(0, (a, it) => a + (_n0(r.items['${it['name']}']) > 0 ? _n0(r.items['${it['name']}']) : 0)));

  /// (update-355) a vehicle read in KM whose Overtime is not ticked: the way to it, under its "too many" (the web's otHint; the server says it too).
  /* (3.225.0, Mechanical update-357) the overtime of a row: a row by KM of a vehicle on KM, alone in its shift (its From – To; "+ Overtime" – only
   * when "Overtime" is ticked in its Asset Master) – the web's lxOtCan; an old shift of a row by KM and ONE row by Time with nothing of its own
   * (no break, challan, chainage, work) is shown as that one row with its From – To (lxOtMerge). */
  bool otCan(LxRow r) => mach.lbFormat != 'I' && slotRows(r).length <= 1 && (way(r) == 'KM' ? !ho : kOtApart.contains(way(r)) && !otHr(r)); // (3.277.0, update-398: every way, not KM only)
  /// (update-398) the BOQ of that date pays per hour – all its hours are paid already.
  bool otHr(LxRow r) => kOtApart.contains(way(r)) && (d['boqHr'] as Map?)?[r.date] == true;
  ({String a, String b, Map k})? otMerge(List<Map> ps) {
    if (ps.length != 2) return null;
    bool isT(Map p) => p['m'] == 'T';
    final t = ps.where(isT).firstOrNull, k = ps.where((p) => !isT(p)).firstOrNull;
    if (t == null || k == null || k['k'] != 'km' || _n0(k['g']) > 0 || k['o'] != null || _n0(t['tb']) > 0 || ['c', 'p', 'f', 't', 'w'].any((f) => _s(t[f]).trim().isNotEmpty)) return null;
    final sl = slotsParse(_s(t['ts']).replaceAll(',', ', '));
    return sl.length == 1 && sl[0][0].isNotEmpty && sl[0][1].isNotEmpty ? (a: sl[0][0], b: sl[0][1], k: k) : null;
  }
  /// its From – To as the server takes it ("19:30-22:30"), '' = none (or not both / the same / not on such a row)
  String otT(LxRow r) => r.otOn && otCan(r) && r.otFrom.isNotEmpty && r.otTo.isNotEmpty && r.otFrom != r.otTo ? '${r.otFrom}-${r.otTo}' : '';
  num otH(LxRow r) => otT(r).isEmpty ? 0 : r2((slotMin(r.otFrom, r.otTo) ?? 0) / 60);
  /// its ONLY work per hour fills by itself (shown, not typed) – '' = none (several: typed as shares; an entry of before: typed)
  String otAutoName(LxRow r) {
    if (!(way(r) == 'KM' && otCan(r) && (mach.overtime || r.otOn) && !r.otTyped)) return '';
    final hr = boqOf(r.date).where((it) => itemKind('${it['basis']}') == 'hr').toList();
    return hr.length == 1 && hr.first['qty'] != 'rest' ? '${hr.first['name']}' : '';
  }
  String otBad(LxRow r) => !r.otOn
      ? ''
      : !otCan(r)
          ? (otHr(r) ? 'Its BOQ pays per hour – all its hours are paid already. Take the overtime off (×).' : 'Overtime is kept on an entry of one row – take the overtime off (×) or the other row of this shift.')
          : r.otFrom.isEmpty || r.otTo.isEmpty
              ? 'Overtime: type both its From and its To (or × – no overtime).'
              : r.otFrom == r.otTo
                  ? 'Overtime: its From and To are the same – type when it ended.'
                  : '';
  /// "+ Overtime" / ×
  void otSet(LxRow r, bool on) {
    r.otOn = on;
    if (!on) {
      r.otFrom = '';
      r.otTo = '';
    }
  }
  /// its works as they are sent (its overtime From – To with them) – the web's lxItemsOut
  Map<String, Object?>? itemsOut(LxRow r, String own) {
    final base = boqOf(r.date).isNotEmpty ? <String, Object?>{...r.items} : (pc[own] ?? 1) > 1 ? <String, Object?>{} : null;
    final ot = r.otOn && otCan(r) && r.otFrom.isNotEmpty && r.otTo.isNotEmpty ? '${r.otFrom}-${r.otTo}' : '';
    if (ot.isNotEmpty) return {...?base, '_otT': ot};
    if (r.orig?['otOn'] == true && !r.otOn) return base ?? <String, Object?>{};      // its overtime taken off: its works go without it
    return base;
  }

  String otHint(String bad, String w) =>
      bad.isNotEmpty && w == 'KM' && !mach.overtime && bad.contains(' hr but the entry has only 0 hr.') ? '$bad For overtime on its KM entry: tick "Overtime" in its Asset Master.' : bad;

  /// The ONE work of a row ('' = none picked yet, or Split).
  String pickOf(LxRow r, String k) {
    final its = boqOf(r.date).where((it) => itemKind('${it['basis']}') == k).toList(), pk = r.pick?[k];
    if (pk != null) return pk.isNotEmpty && pk != '_split' && its.any((it) => it['name'] == pk) ? pk : '';
    final typed = its.where((it) => it['qty'] != 'rest' && _n0(r.items['${it['name']}']) > 0).toList(), rest = its.where((it) => it['qty'] == 'rest').firstOrNull, tot = rowQty(r, k);
    if (typed.isEmpty) return rest == null ? '' : '${rest['name']}';
    return typed.length == 1 && (_n0(r.items['${typed.first['name']}']) - tot).abs() < .005 ? '${typed.first['name']}' : '';
  }

  /// (Mechanical update-146 review) what was typed on a row (its own share of the entry's typed items).
  Map<String, Object?> rowX(LxRow r) {
    final its = boqOf(r.date), o = <String, Object?>{};
    for (final n in r.items.keys) {
      final it = its.where((q) => q['name'] == n).firstOrNull, v = asNum(r.items[n]) ?? 0;
      if (it != null && itemKind('${it['basis']}') != 'day' && v > 0) o[n] = v;
    }
    return o;
  }

  Map<String, Object?> otherItems(List<LxRow> g, String kind) {
    final its = boqOf(g.first.date), o = <String, Object?>{};
    for (final x in g) {
      for (final n in x.items.keys) {
        final it = its.where((q) => q['name'] == n).firstOrNull, v = asNum(x.items[n]) ?? 0;
        if (it != null && itemKind('${it['basis']}') != kind && itemKind('${it['basis']}') != 'day' && v > 0) o[n] = r2(_n0(o[n]) + v);
      }
    }
    return o;
  }

  String sig(LxRow r) {
    final k = partKind(r);
    return itemSig(boqOf(r.date), r.items) + (k.isNotEmpty ? '|${pickOf(r, k)}' : '');
  }

  /// (update-146) The same row twice by trips / by the day: the same trips, challan, chainage, work, remark (and in / out times that meet).
  bool sameRow(LxRow a, LxRow b) {
    String t(Object? v) => '${v ?? ''}'.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    if (![(LxRow x) => x.challan, (LxRow x) => x.chFrom, (LxRow x) => x.chTo, (LxRow x) => x.work, (LxRow x) => x.remark].every((f) => t(f(a)) == t(f(b)))) return false;
    if (way(a) == 'Trip' && (asNum(a.trip) ?? 0) != (asNum(b.trip) ?? 0)) return false;
    if (a.tStart.isEmpty || a.tEnd.isEmpty || b.tStart.isEmpty || b.tEnd.isEmpty) return true;
    return spansMeet(timeSpans([[a.tStart, a.tEnd]], a.shift), timeSpans([[b.tStart, b.tEnd]], b.shift));
  }

  /// What is wrong with this row as one of several rows of its shift: null = this machinery cannot have several rows a shift, '' = fine.
  String? partsProblem(List<LxRow> grp, LxRow r) {
    // (update-146) a day without work / without a reading is the whole shift – said, never "two entries"
    final st = grp.map(way).where(kDayStatus.contains).firstOrNull;
    if (st != null) return '$st is the whole shift – it cannot be one of two rows of the same shift. Keep one row for it (or make one Day and the other Night).';
    if (grp.any((x) => way(x) == kNoReading)) return 'a row without a meter reading ($kNoReading) cannot be one of two rows of the same shift – keep one row, with the estimated work of the whole shift.';
    final kmT = kt(grp), mixOk = kmT || (ho && grp.every((x) => hasHr(way(x)) || way(x) == 'Time')); // (update-349: KM and Time rows)
    if (!mixOk && grp.any((x) => way(x) != way(grp.first))) return 'the rows of one shift must be measured the same way (${way(grp.first)}).';
    final k = kmT ? 'km' : partKind(grp.first);
    if (k.isEmpty) return null;
    final allTime = grp.every((x) => way(x) == 'Time'); // (update-144: every row by Time – any machinery)
    final j = grp.indexOf(r), names = boqOf(r.date).where((it) => itemKind('${it['basis']}') == k).map((it) => '${it['name']}').join(' / ');
    if (!(rowQty(r, k) > 0)) return k == 'trip' ? 'this row has no trips yet – type its trips (or delete the row).' : 'this row has no work yet – type its ${way(r) == 'Time' ? 'From and To' : 'Close'} (or delete the row).';
    if (k == 'trip' || k == 'day') {
      final o = grp.take(j).where((x) => sameRow(x, r)).firstOrNull;
      if (o != null) return 'the same as row ${grp.indexOf(o) + 1} of this shift (the same ${k == 'trip' ? 'trips, ' : ''}challan, chainage and work) – the same work is not saved twice.';
      if (k == 'trip' && r.tStart.isNotEmpty && r.tEnd.isNotEmpty) {
        final mine = timeSpans([[r.tStart, r.tEnd]], r.shift);
        final o2 = grp.where((x) => x != r && x.tStart.isNotEmpty && x.tEnd.isNotEmpty && spansMeet(mine, timeSpans([[x.tStart, x.tEnd]], x.shift))).firstOrNull;
        if (o2 != null) return 'this row (${slotsSay([[r.tStart, r.tEnd]])}) is at the same time as row ${grp.indexOf(o2) + 1} of this shift (${slotsSay([[o2.tStart, o2.tEnd]])}) – a machinery does one work at a time: correct the in / out time.';
      }
    }
    // (update-349) its rows by Time beside its rows by KM – never at the same time as another of them; no work to pick
    if (kmT) {
      if (way(r) != 'Time') return '';
      List<List<String>> sl(LxRow x) => slotsParse(timePart(x)['ts']);
      final mine = timeSpans(sl(r), r.shift), o = grp.where((x) => x != r && way(x) == 'Time' && rowQty(x, k) > 0 && spansMeet(mine, timeSpans(sl(x), x.shift))).firstOrNull;
      return o == null ? '' : 'this row (${slotsSay(sl(r))}) is at the same time as row ${grp.indexOf(o) + 1} of this shift (${slotsSay(sl(o))}) – the same time is not counted twice: correct the From – To.';
    }
    // update-144: every row of the shift by Time (no row by Hrs) – each row its own From – To, never at the same time as another row
    if (allTime) {
      List<List<String>> sl(LxRow x) => slotsParse(timePart(x)['ts']);
      final mine = timeSpans(sl(r), r.shift), o = grp.where((x) => x != r && rowQty(x, k) > 0 && spansMeet(mine, timeSpans(sl(x), x.shift))).firstOrNull;
      if (o != null) return 'this row (${slotsSay(sl(r))}) is at the same time as row ${grp.indexOf(o) + 1} of this shift (${slotsSay(sl(o))}) – a machinery does one work at a time: correct the From – To.';
    }
    if (plain(r)) return '';
    final p = pickOf(r, k);
    if (p.isEmpty) return 'each row of this shift is ONE work – press $names (not Split).';
    return ''; // (update-146: the same work may come again in a row of its own – its own readings, challan, chainage)
  }

  static const _ord = {'Day': 0, 'Full Day': 0, 'Night': 1};

  /// By date and shift; the rows of one shift keep their order (a stable sort, as the browser's).
  void sort() {
    final at = {for (var i = 0; i < rows.length; i++) rows[i]: i};
    rows.sort((a, b) {
      final c = a.date.compareTo(b.date);
      if (c != 0) return c;
      final s = (_ord[a.shift] ?? 0) - (_ord[b.shift] ?? 0);
      return s != 0 ? s : at[a]! - at[b]!;
    });
  }

  bool changed(LxRow r) {
    if (r.isNew || (r.key.isNotEmpty && cut[r.key] == true)) return true;
    final o = r.orig ?? const {};
    return LxRow.compared.any((k) => js(r[k]) != js(o[k]));
  }

  bool get dirty => deleted.isNotEmpty || rows.any((r) => r.isNew || changed(r));

  /// The Close of the last row before [i] that read that meter (else the entry before these dates).
  num? prevRead(int i, String f) {
    for (var k = i - 1; k >= 0; k--) {
      final r = rows[k];
      if ((f == 'ckm' ? hasKm(way(r)) : hasHr(way(r))) && r[f] != '') return _n0(r[f]);
    }
    final v = f == 'ckm' ? d['prevKm'] : d['prevHr'];
    return v == null || v == '' ? null : asNum(v);
  }

  int nextReader(int i, String f) {
    for (var k = i + 1; k < rows.length; k++) {
      if (f == 'ckm' ? hasKm(way(rows[k])) : hasHr(way(rows[k]))) return k;
    }
    return -1;
  }

  /// Diesel issued for a row, from the day's Diesel Issue (Full Day = both shifts; a later row of its shift: 0).
  num issued(LxRow r) {
    if (later(r)) return 0;
    final x = ((d['diesel'] as Map?)?[r.date] as Map?) ?? const {};
    final day = _n0(x['Day']), night = _n0(x['Night']);
    return r.shift == 'Full Day' ? r2(day + night) : r.shift == 'Night' ? night : day;
  }

  // ---------------------------------------------------------------------------------------------------------------
  //  OPEN
  // ---------------------------------------------------------------------------------------------------------------
  void _load() {
    final md0 = modesAll;
    for (final r0 in (d['rows'] as List? ?? const []).whereType<Map>()) {
      final r = r0.cast<String, dynamic>();
      final x = LxRow()
        ..key = _s(r['key'])
        ..half = r['half'] == true || r['half'] == 1
        ..nm = RegExp('^New meter', caseSensitive: false).hasMatch(_s(r['meter']))
        ..date = _s(r['date'])
        ..shift = _s(r['shift']).isEmpty ? 'Full Day' : _s(r['shift']);
      final mo = _s(r['mode']), un = _s(r['unit']);
      x.mode = md0.contains(mo) ? mo : md0.contains(un) ? un : kWaysAll.contains(un) ? un : (md0.isNotEmpty ? md0.first : un);
      x
        ..okm = lxN(r['okm'])
        ..ckm = lxN(r['ckm'])
        ..ohr = lxN(r['ohr'])
        ..chr = lxN(r['chr'])
        ..tStart = _s(r['tStart'])
        ..tEnd = _s(r['tEnd'])
        ..tBrk = lxN(r['tBrk'])
        ..tSlots = _s(r['tSlots'])
        ..trip = lxN(r['trip'])
        ..challan = _s(r['challan'])
        ..remark = _s(r['remark'])
        ..chFrom = _s(r['chFrom'])
        ..chTo = _s(r['chTo'])
        ..work = _s(r['work']).isNotEmpty ? _s(r['work']) : _s(r['remark'])
        ..odsl0 = lxN(r['odsl'])
        ..odSet = lxN(r['odSet'])
        ..items = {...((r['itemWork'] as Map?) ?? const {}).cast<String, Object?>()};
      x.items.remove('_parts');
      // (3.225.0, Mechanical update-357) its overtime by time (From – To) on the entry by KM: one row with its From – To; (update-355) hours typed before it stay typed
      final ot = _s(x.items['_otT']).split('-');
      x.otOn = ot.length == 2 && ot[0].isNotEmpty;
      x.otFrom = x.otOn ? ot[0] : '';
      x.otTo = x.otOn ? ot[1] : '';
      x.otTyped = !x.otOn && _n0(x.items['_ot']) > 0;
      x.items
        ..remove('_otT')
        ..remove('_ot')
        ..remove('_otx');
      final ps0 = (r['itemParts'] as List?)?.whereType<Map>().toList();
      // (update-357) an entry of before: its KM and its overtime as a row by Time (update-349) – shown as ONE row with its overtime From – To; saved
      // as it is while nothing of it changes (changed: saved as the KM entry with its overtime From – To – the same hours, its Over time by itself)
      final otM = ps0 != null && ps0.length > 1 && x.mode == 'KM' ? otMerge(ps0) : null;
      if (otM != null) {
        x
          ..otOn = true
          ..otFrom = otM.a
          ..otTo = otM.b;
        final k = otM.k;
        if (_s(k['c']).isNotEmpty) x.challan = _s(k['c']);
        if (_s(k['p']).isNotEmpty) x.remark = _s(k['p']);
        if (_s(k['f']).isNotEmpty) x.chFrom = _s(k['f']);
        if (_s(k['t']).isNotEmpty) x.chTo = _s(k['t']);
        if (_s(k['w']).isNotEmpty) x.work = _s(k['w']);
      }
      x.itemSig = sig(x);
      final ps = otM == null && ps0 != null && ps0.length > 1 ? ps0 : null, its = boqOf(x.date);
      pc[x.key] = ps?.length ?? 1;
      if (ps == null) {
        x.orig = x.snap();
        x.lock = lockOf(x.date) ?? apLock(r);
        rows.add(x);
        continue;
      }
      // the entry holds the rows of its shift: one grid row for each work, its Start / Close worked out from the entry's Start
      final k0 = (ps.where((p) => p['m'] != 'T').firstOrNull ?? ps.first)['k']; // (update-349: a row by Time may come first)
      var at = _n0(k0 == 'hr' ? r['ohr'] : r['okm']);
      final lastR = [for (var j = 0; j < ps.length; j++) if (ps[j]['m'] != 'T') j].lastOrNull;
      // (Mechanical update-146) read in KM + Hrs: each row its other meter too (o)
      final two = ps.any((p) => p['o'] != null);
      var at2 = _n0(k0 == 'km' ? r['ohr'] : r['okm']);
      // (review) rows without a work picked: each row gets back what was typed on it (x); rows saved before it had that: the entry's
      // typed items are shared out over its rows in order, each up to its own quantity (as the web)
      final plainP = ps.every((p) => _s(p['n']).isEmpty), hasX = plainP && ps.any((p) => p['x'] is Map), hasTr = ps.any((p) => p['tr'] != null);
      pk[x.key] = (o: two, x: hasX, tr: hasTr);
      final dist = [for (final _ in ps) <String, Object?>{}];
      if (plainP && !hasX) {
        final used = [for (final _ in ps) <String, num>{}];
        String kindOf(Map p) => p['m'] == 'T' ? 'hr' : (_s(p['k']).isEmpty ? 'hr' : _s(p['k']));
        for (final n in x.items.keys.where((n) => !n.startsWith('_') && _n0(x.items[n]) > 0).toList()) {
          final o = its.where((q) => q['name'] == n).firstOrNull, ik = o == null ? '' : itemKind('${o['basis']}');
          num left = _n0(x.items[n]);
          for (var j = 0; j < ps.length; j++) {
            if (left <= .005 || kindOf(ps[j]) != ik) continue;
            final cap = _n0(ps[j]['q']) - (used[j][ik] ?? 0), take = r2(left < cap ? left : (cap > 0 ? cap : 0));
            if (take > 0) {
              dist[j][n] = r2(_n0(dist[j][n]) + take);
              used[j][ik] = r2((used[j][ik] ?? 0) + take);
              left = r2(left - take);
            }
          }
          if (left > .005) {
            final jj = ik.isNotEmpty && ps.any((p) => kindOf(p) == ik) ? ps.length - 1 : 0;
            dist[jj][n] = r2(_n0(dist[jj][n]) + left);
          }
        }
      }
      for (var j = 0; j < ps.length; j++) {
        final p = ps[j], y = x.copy(), it = its.where((q) => q['name'] == p['n']).firstOrNull ?? const {};
        final k = _s(p['k']);
        if (p['m'] == 'T') {
          // update-78: a row by Time – its From / To and break, no reading
          final sl = slotsParse(_s(p['ts']).replaceAll(',', ', '));
          y
            ..mode = 'Time'
            ..ohr = ''
            ..chr = ''
            ..okm = ''
            ..ckm = '';
          y.tStart = sl.isEmpty ? '' : sl.first[0];
          y.tEnd = sl.isEmpty ? '' : sl.last[1];
          y.tSlots = sl.length > 1 ? sl.map((t) => '${t[0]}-${t[1]}').join(',') : '';
          final b = r2(_n0(p['tb']) + slotsGap(sl));
          y.tBrk = b == 0 ? '' : b;
        } else if (k == 'trip' || k == 'day') {
          // (update-146) a row by trips (its own in / out time) or by the day – no reading
          final ti = _s(p['ti']).split('-');
          y
            ..okm = ''
            ..ckm = ''
            ..ohr = ''
            ..chr = ''
            ..trip = k == 'trip' ? (p['q'] ?? '') : ''
            ..tStart = ti.length == 2 ? ti[0] : ''
            ..tEnd = ti.length == 2 ? ti[1] : '';
        } else {
          final a = r2(at + _n0(p['g'])), b = r2(a + _n0(p['q']));
          at = b;
          if (k == 'hr') {
            y
              ..ohr = a
              ..chr = b;
            if (j > 0) {
              y
                ..okm = lxN(r['ckm'])
                ..ckm = lxN(r['ckm']);
            }
          } else {
            y
              ..okm = a
              ..ckm = b;
            if (j > 0) {
              y
                ..ohr = lxN(r['chr'])
                ..chr = lxN(r['chr']);
            }
          }
          if (j == lastR) {
            if (k == 'hr') {
              y.chr = lxN(r['chr']);
            } else {
              y.ckm = lxN(r['ckm']);
            }
          }
          if (two) {
            final a2 = at2, b2 = j == lastR ? _n0(k == 'km' ? r['chr'] : r['ckm']) : r2(a2 + _n0(p['o']));
            at2 = b2;
            if (k == 'km') {
              y
                ..ohr = a2
                ..chr = b2;
            } else {
              y
                ..okm = a2
                ..ckm = b2;
            }
          }
        }
        final others = <String, Object?>{};
        if (j == 0) {
          for (final n in x.items.keys) {
            final o = its.where((q) => q['name'] == n).firstOrNull;
            if (o != null && itemKind('${o['basis']}') != k) others[n] = x.items[n];
          }
        }
        final pn = _s(p['n']);
        y.items = plainP
            ? {if (_s(x.items['_day']).isNotEmpty) '_day': x.items['_day'], ...(hasX ? ((p['x'] as Map?) ?? const {}).cast<String, Object?>() : dist[j])}
            : {if (_s(x.items['_day']).isNotEmpty) '_day': x.items['_day'], ...others, if (pn.isNotEmpty && it['qty'] != 'rest') pn: p['q']};
        y.pick = {k: pn};
        y.itemSig = sig(y);
        y
          ..challan = _s(p['c'])
          ..remark = _s(p['p'])
          ..chFrom = _s(p['f'])
          ..chTo = _s(p['t'])
          ..work = _s(p['w']);
        if (k != 'trip' && hasTr) {
          y.trip = p['tr'] ?? ''; // (review: each row its own trips – Format B)
        } else if (j > 0 && k != 'trip') {
          y.trip = '';
        }
        y.orig = y.snap();
        y.lock = lockOf(y.date) ?? apLock(r);
        rows.add(y);
      }
    }
    sort();
  }

  // ---------------------------------------------------------------------------------------------------------------
  //  THE ITEM BOX OF A ROW (itemBoxHtml + itemBoxCalc + itemBoxRead)
  // ---------------------------------------------------------------------------------------------------------------
  /// [tot]: hr / km / trip of the row. The pick of each kind and the values it puts in; the problem (box.bad).
  LxBox? _box(LxRow r, Map<String, num> tot) {
    final its = boqOf(r.date), w = way(r);
    if (its.isEmpty || w == 'Holiday' || w == 'Breakdown') return null;
    final box = LxBox();
    if (w != 'Idle') {
      for (final k in const ['hr', 'km', 'trip']) {
        final of = its.where((it) => itemKind('${it['basis']}') == k).toList();
        if (of.isEmpty) continue;
        final rest = of.where((it) => it['qty'] == 'rest').firstOrNull;
        box.kinds.add(LxKind(k, [for (final it in of) '${it['name']}'], [for (final it in of) if (it['qty'] != 'rest') '${it['name']}'], rest == null ? '' : '${rest['name']}'));
      }
    }
    final days = its.where((it) => itemKind('${it['basis']}') == 'day').map((it) => '${it['name']}').toList();
    if (days.length > 1) {
      box.days.addAll(days);
      box.day = days.contains(_s(r.items['_day'])) ? _s(r.items['_day']) : days.first;
    }
    final vals = <String, Object?>{for (final x in box.kinds) for (final n in x.inputs) n: lxN(r.items[n])};
    var bad = '';
    for (final x in box.kinds.where((x) => x.group)) {
      final total = (tot[x.k] ?? 0) > 0 ? tot[x.k]! : 0;
      final typed = x.inputs.where((n) => _n0(vals[n]) > 0).toList();
      var p = r.pick?[x.k];
      if (p == null) {
        p = typed.isEmpty ? (x.restName.isNotEmpty ? x.restName : '_split') : typed.length == 1 && total > 0 && (_n0(vals[typed.first]) - total).abs() < .005 ? typed.first : '_split';
        (r.pick ??= {})[x.k] = p;
      }
      if (p.isEmpty && typed.isNotEmpty) {
        p = '_split';
        r.pick![x.k] = p;
      }
      if (p.isNotEmpty && p != '_split') {
        for (final n in x.inputs) {
          vals[n] = n == p && total > 0 ? total : '';
        }
      }
      x.pick = p;
      x.say = p.isNotEmpty && p != '_split' ? (total > 0 ? '${fmtNum(total)} ${kItemWords[x.k]}' : '') : p.isEmpty ? '← pick' : '';
      x.need = p.isEmpty;
      if (p.isEmpty && total > 0) bad = 'Pick the work of this entry: ${[...x.names, 'Split'].join(' / ')}.';
    }
    for (final x in box.kinds) {
      final total = (tot[x.k] ?? 0) > 0 ? tot[x.k]! : 0;
      final sum = x.inputs.fold<num>(0, (a, n) => a + _n0(vals[n])), left = r2(total - sum);
      if (left < -.005) {
        bad = 'Items have ${fmtNum(r2(sum))} ${kItemWords[x.k]} but the entry has only ${fmtNum(total)} ${kItemWords[x.k]}.';
        x.restSay = '${fmtNum(r2(-left))} ${kItemWords[x.k]} too many';
        x.restBad = true;
      } else if (x.restName.isNotEmpty) {
        x.restSay = '${x.restName} ${fmtNum(left)} ${kItemWords[x.k]}';
      } else {
        x.restSay = left > .005 ? '${fmtNum(left)} ${kItemWords[x.k]} not given to an item' : '';
      }
    }
    box.bad = bad;
    // a picked work follows the entry's total: the row's items are what the box now holds
    if (box.kinds.any((x) => x.group)) {
      r.items = {...vals, if (box.days.isNotEmpty) '_day': box.day};
    }
    return box;
  }

  /// What the box holds now (after a typed item / a Day item picked) – the web's itemBoxRead.
  Map<String, Object?> boxRead(LxRow r) {
    final its = boqOf(r.date), w = way(r), o = <String, Object?>{};
    if (its.isEmpty || w == 'Holiday' || w == 'Breakdown') return {...r.items};
    if (w != 'Idle') {
      for (final k in const ['hr', 'km', 'trip']) {
        for (final it in its.where((it) => itemKind('${it['basis']}') == k && it['qty'] != 'rest')) {
          o['${it['name']}'] = lxN(r.items['${it['name']}']);
        }
      }
    }
    final days = its.where((it) => itemKind('${it['basis']}') == 'day').map((it) => '${it['name']}').toList();
    if (days.length > 1) o['_day'] = days.contains(_s(r.items['_day'])) ? r.items['_day'] : days.first;
    return o;
  }

  /// A work pressed in the item box of a row ('_split' = Split).
  void pressWork(LxRow r, String k, String p) {
    final was = r.pick?[k];
    (r.pick ??= {})[k] = p;
    if (p == '_split' && was != null && was.isNotEmpty && was != '_split') {
      for (final it in boqOf(r.date).where((it) => itemKind('${it['basis']}') == k)) {
        if (r.items.containsKey('${it['name']}')) r.items['${it['name']}'] = '';
      }
    }
    r.items = boxRead(r);
  }

  /// A quantity typed for one work (Split) – or the Day item picked ('_day').
  void typeItem(LxRow r, String name, Object? v) {
    r.items[name] = name == '_day' ? v : lxN(v);
    r.items = boxRead(r);
  }

  // ---------------------------------------------------------------------------------------------------------------
  //  WORKED OUT LIVE (lxCalc)
  // ---------------------------------------------------------------------------------------------------------------
  LxCalc calc() {
    final c = LxCalc(), kmStd = _n0(m['kmStd']), hrStd = _n0(m['hrStd']), capX = _n0(m['tankCap']) > 0 ? _n0(m['tankCap']) : 0;
    final prev = d['prev'] as Map?;
    num open = prev != null ? _n0(prev['stock']) : (odsl != '' ? _n0(odsl) : (rows.isNotEmpty && rows.first.odsl0 != '' ? _n0(rows.first.odsl0) : 0));
    // (3.73.1, Mechanical update-200) the tank checks: after one, the tank starts from what was found (as the server saves it)
    final cks = [for (final x in (d['checks'] as List? ?? const [])) if (x is Map) x];
    var ckAt = prev != null ? _s(prev['date']) : '';
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i], f = LxFig(), w = way(r), km = hasKm(w), hr = hasHr(w), tm = w == 'Time', tp = w == 'Trip';
      f.wk = km && r.okm != '' && r.ckm != '' ? r2(_n0(r.ckm) - _n0(r.okm)) : '';
      f.wh = hr && r.ohr != '' && r.chr != '' ? r2(_n0(r.chr) - _n0(r.ohr)) : tm ? lgTimeHrs(r.tStart, r.tEnd, r.tBrk) : '';
      final wk = f.wk is num ? f.wk as num : null, wh = f.wh is num ? f.wh as num : null;
      final ktT = tm && kt(slotRows(r)); // (update-349: a row by Time beside the rows by KM – its hours are paid, its diesel is that of the KM)
      f.need = r2((km && (wk ?? 0) > 0 && kmStd > 0 ? wk! / kmStd : 0) + ((hr || tm) && !ktT && (wh ?? 0) > 0 && hrStd > 0 ? wh! * hrStd : 0));
      f.odBox = r.date.endsWith('-01') && !later(r);
      f.odTyped = f.odBox && r.odSet != '';
      if (r.date.isNotEmpty) {
        final ck = cks.where((x) => _s(x['date']).compareTo(r.date) < 0 && (ckAt.isEmpty || _s(x['date']).compareTo(ckAt) >= 0)).lastOrNull;
        if (ck != null) open = _n0(ck['physical']);
        ckAt = r.date;
      }
      if (f.odTyped) open = _n0(r.odSet);
      f.open = open;
      f.iss = issued(r);
      f.close = r2(open + f.iss - f.need);
      // Start must be the Close just before it (the row above, or the entry before these dates)
      final nm = nmOf(r), expK = km && !nm ? prevRead(i, 'ckm') : null, expH = hr && !nm ? prevRead(i, 'chr') : null;
      f.meterNew = nm;
      final grp = slotRows(r), inShift = later(r) && (!ho || grp.sublist(0, grp.indexOf(r)).any((x) => hasHr(way(x))));
      final okm = r.okm, ohr = r.ohr;
      final misK = expK != null && (okm == '' || _n0(okm) < expK || (inShift && _n0(okm) > expK));
      final misH = expH != null && (ohr == '' || _n0(ohr) < expH || (inShift && !ho && _n0(ohr) > expH));
      final gapK = expK != null && !misK && _n0(okm) > expK ? r2(_n0(okm) - expK) : 0, gapH = expH != null && !misH && _n0(ohr) > expH ? r2(_n0(ohr) - expH) : 0;
      r.fixK = misK ? expK : null;
      r.fixH = misH ? expH : null;
      f.misK = misK;
      f.misH = misH;
      if (misK || misH) {
        final what = [if (misK) '${fmtNum(expK)}${hr ? ' km' : ''}', if (misH) '${fmtNum(expH)}${km ? ' hr' : ''}'].join(' / ');
        f.note = '${inShift && !ho ? 'This work starts where the row above closed: ' : 'Start cannot be less than '}$what (Close of ${inShift ? 'the row above' : 'the last reading before it'})'
            '${r.lock != null ? (r.lock!['ap'] != null ? ' – this entry was approved: lower the Close before it' : ' – this entry is in RA Bill ${r.lock!['billNo']}: lower the Close before it') : ''}';
        f.fixable = r.lock == null;
        f.meterAsk = r.lock == null && !inShift;
      } else if (gapK > 0 || gapH > 0) {
        f.gapNote = [if (gapK > 0) '${fmtNum(gapK)} km', if (gapH > 0) '${fmtNum(gapH)} hr'].join(' + ') + (inShift ? ' not worked between the rows – not counted' : ' ran elsewhere before this entry – not counted');
      }
      String itemBad = '';
      // (3.225.0, Mechanical update-357) its overtime From – To: the hours worked out; its only work per hour takes them by itself. (update-355) hours typed before it stay typed
      final otB = otBad(r), otN = otAutoName(r), otHr = otH(r);
      if (otN.isNotEmpty) {
        final v = otHr > 0 ? otHr : '';
        if (js(r.items[otN]) != js(v)) r.items[otN] = v;
      }
      final otR = otT(r).isNotEmpty ? otHr : km && !hr && mach.otOn(w) && grp.length <= 1 && r.otTyped ? otTyped(r) : 0;
      f.ot = otR;
      if (itemCol) {
        f.box = _box(r, {'hr': w == 'KM' && otR > 0 ? otR : (wh ?? 0), 'km': wk ?? 0, 'trip': _n0(r.trip)});
        itemBad = otB.isNotEmpty ? otB : otHint(f.box?.bad ?? '', w);
        if (f.box != null) f.box!.bad = itemBad;
        r.itemSig = sig(r);
      } else {
        itemBad = otB;
      }
      f.otBad = otB;
      // one entry per shift on a date, and a Full Day entry stands alone (a row for each work: see partsProblem)
      final oth = rows.where((x) => x != r && x.date == r.date && x.shift != r.shift).toList();
      final partBad = grp.length > 1 ? partsProblem(grp, r) : '';
      final slotBad = partBad == null ? 'two entries on ${r.shift}' : oth.isNotEmpty && (r.shift == 'Full Day' || oth.any((x) => x.shift == 'Full Day')) ? 'a Full Day entry stands alone' : '';
      if (slotBad.isNotEmpty) {
        f.slotNote = '${showDate(r.date)}: $slotBad – make one Day and the other Night.';
        c.slots++;
      } else if ((partBad ?? '').isNotEmpty) {
        f.slotNote = '${showDate(r.date)} ${r.shift}: $partBad';
        c.pbad++;
      }
      final nh = d['nextHr'] as Map?;
      final overNext = ho && hr && nh != null && lxN(nh['ohr']) != '' && r.chr != '' && nextReader(i, 'chr') == -1 && _n0(r.chr) > _n0(nh['ohr']) + .005;
      if (overNext) f.overNote = 'Close cannot be more than ${fmtNum(_n0(nh['ohr']))} – the Start of the entry of ${showDate(_s(nh['date']))} (${nh['shift']}), which is not changed by itself. Correct one of them.';
      f.timeNote = tm ? timesBad(r) : ''; // (Mechanical update-363)
      f.bad = slotBad.isNotEmpty || (partBad ?? '').isNotEmpty || f.timeNote.isNotEmpty || misK || misH || overNext || (wk != null && wk < 0) || (wh != null && wh < 0) || (km && r.ckm == '') || (hr && r.chr == '') ||
          (tm && (r.tStart.isEmpty || r.tEnd.isEmpty || !((wh ?? 0) > 0))) || (tp && !(_n0(r.trip) > 0)) || itemBad.isNotEmpty;
      final tot = [if (wk != null) '${fmtNum(wk)} km', if (wh != null) '${fmtNum(wh)} hr', if (otR > 0) '+ ${fmtNum(otR)} hr OT', if (tp) '${fmtNum(_n0(r.trip))} trips', if (w == 'Day') 'day'].join('\n');
      f.total = tot.isEmpty ? '–' : tot;
      f.overCap = capX > 0 && f.close > capX;
      f.changed = changed(r);
      if (f.bad) c.bad++;
      if (f.changed) c.chg++;
      c.tk += (wk ?? 0) > 0 ? wk! : 0;
      c.th += (wh ?? 0) > 0 ? wh! : 0;
      c.tot += otR > 0 ? otR : 0;      // (update-357) its overtime
      c.ti += f.iss;
      c.tc += f.need;
      open = f.close;
      c.figs.add(f);
    }
    c.closing = open;
    c.tk = r2(c.tk);
    c.th = r2(c.th);
    c.tot = r2(c.tot);
    c.ti = r2(c.ti);
    c.tc = r2(c.tc);
    c.entries = rows.map(slot).toSet().length;
    c.deleted = deleted.length;
    c.mis = rows.where((r) => r.fixK != null || r.fixH != null).length;
    c.sum = c.total > 0 ? '${c.chg} changed / new, ${c.deleted} deleted' : 'No changes yet';
    if (c.bad > 0) {
      c.badSay = '${c.bad} row(s) in red${c.slots > 0 ? ' – a date has two entries on the same shift' : c.mis > 0 ? ' – Start must be the Close before it' : c.pbad > 0 ? ' – a shift with a row for each work is not complete (see the note on the row)' : ' need a correct Close'}';
    }
    c.canSave = c.total > 0 && canEdit && c.bad == 0; // nothing wrong can be saved
    return c;
  }

  // ---------------------------------------------------------------------------------------------------------------
  //  TYPING AND CHANGING
  // ---------------------------------------------------------------------------------------------------------------
  /// A box typed in: a changed Close moves the next row's Start (the only automatic link). → the row moved (to show), or null.
  LxRow? type(LxRow r, String f, Object? v) {
    // (Mechanical update-363) a row by Time: its From is its first time's, its To its last time's; its break the break typed
    if (way(r) == 'Time' && (f == 'tStart' || f == 'tEnd')) {
      typeTime(r, f == 'tStart' ? 0 : timesOn(r).length - 1, f == 'tStart' ? 0 : 1, _s(v));
      return null;
    }
    if (way(r) == 'Time' && f == 'tBrk') {
      setTimes(r, timesOn(r), v);
      return null;
    }
    final was = r[f];
    r[f] = v;
    if (f != 'ckm' && f != 'chr') return null;
    final i = rows.indexOf(r), ni = nextReader(i, f);
    // update-77: a machinery on hours – another ENTRY never moves; only the next row of the SAME shift, while it starts where this row closed
    final hoStop = f == 'chr' && ho && ni > -1 && (slot(rows[ni]) != slot(r) || js(rows[ni].ohr) != js(was));
    final nx = ni > -1 && rows[ni].lock == null && !hoStop && !nmOf(rows[ni]) ? rows[ni] : null;
    if (nx == null) return null;
    nx[f == 'ckm' ? 'okm' : 'ohr'] = r[f];
    return nx;
  }

  /// A date / shift / way changed: the row moves to its place and takes its Start from the row before. A date of a submitted
  /// bill is refused (→ the words to show).
  String? change(LxRow r, String f, String v) {
    if (f == 'date') {
      final l = lockOf(v);
      if (l != null) return lockText(l, no, v, 'Log Book entry');
      r.date = v;
    } else if (f == 'shift') {
      r.shift = v;
    } else if (f == 'mode') {
      r.mode = v;
      if (!hasKm(v)) {
        r.okm = '';
        r.ckm = '';
      }
      if (!hasHr(v)) {
        r.ohr = '';
        r.chr = '';
      }
    }
    if (f != 'mode') fullToDay(r);
    place(r);
    return null;
  }

  void fullToDay(LxRow r) {
    if (r.shift != 'Night') return;
    for (final x in rows) {
      if (x != r && x.date == r.date && x.shift == 'Full Day') x.shift = 'Day';
    }
  }

  void place(LxRow r) {
    sort();
    final i = rows.indexOf(r), pk = prevRead(i, 'ckm'), ph = prevRead(i, 'chr');
    if (hasKm(way(r)) && pk != null && !nmOf(r)) r.okm = pk;
    if (hasHr(way(r)) && ph != null && !nmOf(r) && (!ho || r.isNew || r.ohr == '')) r.ohr = ph; // (a machinery on hours: a saved entry keeps its own Start)
    final nk = nextReader(i, 'ckm'), nh = nextReader(i, 'chr');
    if (nk > -1 && rows[nk].lock == null && !nmOf(rows[nk]) && hasKm(way(r)) && r.ckm != '') rows[nk].okm = r.ckm;
    if (!ho && nh > -1 && rows[nh].lock == null && !nmOf(rows[nh]) && hasHr(way(r)) && r.chr != '') rows[nh].ohr = r.chr;
  }

  /// A row marked "Meter changed" (only a first row of its shift that reads a meter – the web's lxNm).
  bool nmOf(LxRow r) => r.nm && !later(r) && (hasKm(way(r)) || hasHr(way(r)));

  /// "Meter changed" / "Undo".
  void meterSet(LxRow r, bool on) {
    if (r.lock == null) r.nm = on;
  }

  /// "Use it": the suggested Start (the Close before it).
  void useFix(LxRow r) {
    if (r.lock != null) return;
    if (r.fixK != null) r.okm = r.fixK!;
    if (r.fixH != null) r.ohr = r.fixH!;
  }

  /// Rows taken out (× or Delete selected): the row after each gap starts where the row before it closed.
  void remove(List<LxRow> list) {
    final gone = list.where((r) => r.lock == null).toSet();
    final stay = <String>{for (final r in rows) if (!gone.contains(r) && r.key.isNotEmpty) r.key};
    for (final r in rows) {
      if (!gone.contains(r) || r.isNew || r.key.isEmpty) continue;
      if (stay.contains(r.key)) {
        cut[r.key] = true;
      } else if (!deleted.contains(r.key)) {
        deleted.add(r.key);
      }
    }
    rows = rows.where((r) => !gone.contains(r)).toList();
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      if (r.lock != null || nmOf(r)) continue;
      final pk = prevRead(i, 'ckm'), ph = prevRead(i, 'chr');
      if (hasKm(way(r)) && pk != null) r.okm = pk;
      if (hasHr(way(r)) && ph != null && !ho) r.ohr = ph;
    }
  }

  void selectAll(bool on) {
    for (final r in rows) {
      r.sel = on && r.lock == null;
    }
  }

  /// Dates in the range without an entry (not today's future, not a date of a submitted bill).
  List<String> missing() {
    final have = {for (final r in rows) r.date}, out = <String>[], end = to.compareTo(today) < 0 ? to : today;
    var t = parseKey(from);
    for (var k = 0; k < 100; k++) {
      final dk = dateKey(t);
      if (dk.compareTo(end) > 0) break;
      if (!have.contains(dk) && lockOf(dk) == null) out.add(dk);
      t = DateTime(t.year, t.month, t.day + 1);
    }
    return out;
  }

  LxRow _blank(String dk, String shift, String mode) => LxRow()
    ..isNew = true
    ..date = dk
    ..shift = shift
    ..mode = mode
    ..orig = {};

  LxRow add(String dk) {
    final md = modes, last = rows.lastOrNull;
    final mode = last != null && md.contains(last.mode) && !mach.modesX.contains(last.mode) ? last.mode : (md.contains(unit) ? unit : (md.isNotEmpty ? md.first : unit));
    final r = _blank(dk, 'Full Day', mode);
    rows.add(r);
    place(r);
    return r;
  }

  /// The other shift of a date that has its entry (a Night under a Day; a Full Day becomes Day). null = not possible.
  LxRow? addShift(String dk) {
    final md = modes, same = rows.where((x) => x.date == dk).toList();
    bool has(String sh) => same.any((x) => x.shift == sh);
    if (same.isEmpty || (has('Day') && has('Night')) || lockOf(dk) != null) return null;
    final like = same.first;
    final r = _blank(dk, has('Night') ? 'Day' : 'Night', md.contains(way(like)) ? way(like) : (md.contains(unit) ? unit : (md.isNotEmpty ? md.first : unit)))
      ..chFrom = like.chFrom
      ..chTo = like.chTo;
    rows.add(r);
    fullToDay(r);
    place(r);
    if (hasKm(way(r)) && r.okm != '') r.ckm = r.okm; // closes where it starts, until a reading is typed
    if (hasHr(way(r)) && r.ohr != '') r.chr = r.ohr;
    return r;
  }

  /// "+ work in this shift": a row under this one, same date and shift.
  LxRow? addWork(LxRow of) {
    if (of.lock != null || partKind(of).isEmpty) return null;
    final r = _blank(of.date, of.shift, way(of))
      ..chFrom = of.chFrom
      ..chTo = of.chTo
      ..pick = {partKind(of): ''};
    rows.add(r);
    place(r);
    if (hasKm(way(r)) && r.okm != '') r.ckm = r.okm;
    if (hasHr(way(r)) && r.ohr != '') r.chr = r.ohr;
    return r;
  }

  /// What to type in the row just added (as the web's lxMoreSay – Mechanical update-146).
  String addWorkSay(LxRow r) {
    final k = partKind(r), w = way(r), at = '${showDate(r.date)} (${r.shift})';
    if (ho && w != 'Time') return 'Row added in $at: type its Start (the Close of the row above, or higher – the hours between are not counted) and its Close${plain(r) ? '.' : ', and press its work.'}';
    if (w == 'Time') return 'Row added in $at: type its From and To${plain(r) ? '.' : ', and press its work.'}';
    if (k == 'trip') return 'Row added for another work of $at: type its trips, challan and work.';
    if (k == 'day') return 'Row added for another work of $at: type its work (and challan / chainage) – the shift stays one day.';
    return plain(r) ? 'Row added for another work of $at: type its Close – it starts where the row above closed.' : 'Row added for another work of $at: press its work, then type its Close – or lower the Close of the row above, its Start follows.';
  }

  /// "+ Add row": the ticked dates get their other shift; nothing ticked – the first free date. → (words, bad?, the row added).
  (String, bool, LxRow?) addRow() {
    final ticked = <String>[];
    for (final r in rows.where((r) => r.sel)) {
      if (!ticked.contains(r.date)) ticked.add(r.date);
    }
    if (ticked.isNotEmpty) {
      final added = ticked.map(addShift).whereType<LxRow>().toList();
      for (final r in rows) {
        r.sel = false;
      }
      if (added.isEmpty) return ('The ticked date(s) already have a Day and a Night entry.', true, null);
      return (
        '${added.length} row(s) added: ${added.take(6).map((r) => '${showDate(r.date)} ${r.shift}').join(', ')}${added.length > 6 ? ' …' : ''} – type the readings if the meter moved, tick "½" for a half, then Save.'
            '${added.length < ticked.length ? ' (${ticked.length - added.length} date(s) already have Day and Night.)' : ''}',
        false,
        added.first
      );
    }
    final miss = missing();
    if (miss.isEmpty) {
      return (
        locks.isNotEmpty
            ? 'No date is free in this range: every date has its entry or is in a submitted bill (see the note above – a date of a submitted bill takes no new entry). To add a Night (or Day) entry to a free date: tick its row, then press "+ Add row".'
            : 'Every date in this range has an entry. To add a Night (or Day) entry to a date: tick its row, then press "+ Add row".',
        true,
        null
      );
    }
    final first = rows.isNotEmpty ? rows.first.date : '';
    final r = add(miss.where((dk) => dk.compareTo(first) > 0).firstOrNull ?? miss.first);
    sort();
    return ('', false, r);
  }

  /// "Add all missing dates" – the gaps between the entries.
  (String, bool) fillGaps() {
    var miss = missing();
    if (rows.isNotEmpty) {
      final a = rows.first.date, b = rows.last.date;
      miss = miss.where((dk) => dk.compareTo(a) > 0 && dk.compareTo(b) < 0).toList();
    }
    if (miss.isEmpty) return ('No gaps between the entries.', true);
    for (final dk in miss) {
      add(dk);
    }
    sort();
    return ('${miss.length} row(s) added for ${showDate(miss.first)}${miss.length > 1 ? ' to ${showDate(miss.last)}' : ''} – type their Close readings.', false);
  }

  // ---------------------------------------------------------------------------------------------------------------
  //  SAVE (the payload of saveLogBulk, as the web builds it)
  // ---------------------------------------------------------------------------------------------------------------
  /// → the problem (nothing saved), or the plan: what is asked before saving and what is sent.
  LxSave save() {
    final bad = rows.where((r) {
      final w = way(r), km = hasKm(w), hr = hasHr(w);
      return (km && (r.ckm == '' || r.okm == '' || _n0(r.ckm) < _n0(r.okm))) || (hr && (r.chr == '' || r.ohr == '' || _n0(r.chr) < _n0(r.ohr))) ||
          (w == 'Time' && !(_n0(lgTimeHrs(r.tStart, r.tEnd, r.tBrk)) > 0)) || (w == 'Trip' && !(_n0(r.trip) > 0));
    }).toList();
    if (bad.isNotEmpty) return LxSave.no('Fix the rows in red first: every row needs its readings (Close not less than Start), its From / To time or its trips (${bad.map((r) => showDate(r.date)).join(', ')}).');
    // the rows of one date + shift are ONE entry: the one saved on that date + shift; else an entry whose rows all moved here; else new
    final groups = <List<LxRow>>[], bySlot = <String, List<LxRow>>{};
    for (final r in rows) {
      final k = slot(r);
      if (!bySlot.containsKey(k)) groups.add(bySlot[k] = []);
      bySlot[k]!.add(r);
    }
    final home = <String, String>{for (final r in rows) if (r.key.isNotEmpty && (r.orig?['date'] ?? '') != '') r.key: '${r.orig!['date']}|${r.orig!['shift']}'};
    final used = <String>{}, owner = <List<LxRow>, String>{};
    for (final g in groups) {
      final k = g.map((r) => r.key).where((k) => k.isNotEmpty && home[k] == slot(g.first)).firstOrNull;
      if (k != null) {
        owner[g] = k;
        used.add(k);
      }
    }
    for (final g in groups) {
      if (owner.containsKey(g)) continue;
      final k = g.map((r) => r.key).where((k) => k.isNotEmpty && !used.contains(k)).firstOrNull;
      owner[g] = k ?? '';
      if (k != null) used.add(k);
    }
    final del = [...deleted, ...{for (final r in rows) if (r.key.isNotEmpty && !used.contains(r.key) && !deleted.contains(r.key)) r.key}];
    for (final g in groups.where((g) => g.length > 1)) {
      for (final r in g) {
        final pb = partsProblem(g, r);
        if (pb == null) return LxSave.no('${showDate(r.date)}: two entries on ${r.shift} – make one Day and the other Night.');
        if (pb.isNotEmpty) return LxSave.no('${showDate(r.date)} ${r.shift}: $pb');
      }
    }
    final ch = rows.where((r) => !r.isNew && changed(r)).length, nw = rows.where((r) => r.isNew).length;
    final moved = del.where((k) => !deleted.contains(k)).map((k) {
      final q = k.split('|');
      return '${showDate(q.length > 1 ? q[1] : '')} ${q.length > 2 ? q[2] : ''}';
    }).toList();
    final nextHr = d['nextHr'] as Map?, next = d['next'] as Map?;
    final ask = [
      '$ch entr${ch == 1 ? 'y' : 'ies'} changed',
      '$nw new entr${nw == 1 ? 'y' : 'ies'} added',
      '${del.length} entr${del.length == 1 ? 'y' : 'ies'} deleted${moved.isNotEmpty ? ' (${moved.join(', ')}: its rows were moved into another entry of that date – it becomes part of that entry)' : ''}',
    ];
    final notes = [
      if (d['hrsOnly'] == true && nextHr != null) 'The entry after (${showDate(_s(nextHr['date']))}) is not changed – its Start stays ${fmtNum(_n0(nextHr['ohr']))}.',
      if (d['hrsOnly'] != true && next != null) 'The entry after (${showDate(_s(next['date']))}) will start at the last Close here.',
      'Totals, diesel Opening / Closing and averages are worked out again for this machinery.',
    ];
    String joinTxt(Iterable<String> a) {
      final o = <String>[];
      for (final x in a.map((x) => x.trim()).where((x) => x.isNotEmpty)) {
        if (!o.contains(x)) o.add(x);
      }
      return o.join(' / ');
    }

    final fmtB = mach.lbFormat == 'B';
    final out = <Map<String, dynamic>>[];
    for (final g in groups) {
      final r = g.first, own = owner[g] ?? '', hg = g.where((x) => hasHr(way(x))).toList(), mix = g.length > 1 && ho && hg.isNotEmpty && hg.length < g.length;
      final kmT = kt(g), kg = kmT ? g.where((x) => way(x) == 'KM').toList() : <LxRow>[]; // (update-349: rows by KM and by Time – the entry by KM)
      final rr = mix ? hg.first : kmT ? kg.first : r, z = mix ? hg.last : kmT ? kg.last : g.last, w = way(rr), k = hasKm(w), h = hasHr(w);
      final odSet = r.date.endsWith('-01') ? r.odSet : '';
      // update-144: every row of the shift by Time – ONE entry by Time: its times are the rows' times in the order of the shift, its break
      // the breaks typed on the rows; the rows go in that order too
      final allT = g.length > 1 && hg.isEmpty && g.every((x) => way(x) == 'Time');
      int at0(LxRow x) => (timeSpans(slotsParse(timePart(x)['ts']), x.shift).firstOrNull ?? const [0])[0];
      // (Mechanical update-146) rows by trips, each with its in / out time – in the order of the day too
      final allTi = g.length > 1 && w == 'Trip' && g.every((x) => x.tStart.isNotEmpty && x.tEnd.isNotEmpty);
      int ti0(LxRow x) => (timeSpans([[x.tStart, x.tEnd]], x.shift).firstOrNull ?? const [0])[0];
      final gg = allT ? ([...g]..sort((a, b) => at0(a) - at0(b))) : allTi ? ([...g]..sort((a, b) => ti0(a) - ti0(b))) : g;
      // (every time of every row in the order of the shift – a row with "+ time" may hold times around another row's)
      final tSl = <List<String>>[];
      if (allT) {
        final each = <(int, List<String>)>[];
        for (final x in gg) {
          final sl = slotsParse(timePart(x)['ts']), sp = timeSpans(sl, x.shift);
          for (var j = 0; j < sl.length; j++) {
            each.add(((j < sp.length ? sp[j] : (sp.firstOrNull ?? const [0]))[0], sl[j]));
          }
        }
        each.sort((a, b) => a.$1 - b.$1);
        tSl.addAll(each.map((e) => e.$2));
      }
      final tB = allT ? r2(gg.fold<num>(0, (a, x) => a + _n0(timePart(x)['tb']))) : 0;
      if (g.length > 1) {
        final kind = kmT ? 'km' : partKind(r), parts = <Map<String, Object?>>[];
        bool plainX(LxRow x) => kmT || plain(x);
        // (review) an entry not touched is sent back as it was loaded – nothing new is added to its rows
        final pk0 = pk[own], fresh = g.any((x) => x.isNew || changed(x)) || (pc[own] ?? 1) != g.length;
        for (var j = 0; j < gg.length; j++) {
          final x = gg[j], ph = gg.sublist(0, j).where((y) => hasHr(way(y))).lastOrNull;
          final p = <String, Object?>{'n': plainX(x) ? '' : pickOf(x, kind), 'q': rowQty(x, kind), 'c': x.challan, 'p': x.remark, 'f': x.chFrom, 't': x.chTo, 'w': x.work};
          if (way(x) == 'Time') {
            p.addAll(timePart(x));
          } else if (ph != null && kind == 'hr' && ho && _n0(x.ohr) > _n0(ph.chr)) {
            p['g'] = r2(_n0(x.ohr) - _n0(ph.chr)); // (update-77: hours not worked before this row)
          }
          // (Mechanical update-146) a plain row says its measure (KM, trips, the day); a row read in KM + Hrs keeps its other meter (o);
          // a row by trips its in / out time
          if (way(x) != 'Time' && ((plainX(x) && kind != 'hr') || kind == 'trip')) p['k'] = kind;
          if (k && h && (kind == 'km' || kind == 'hr') && way(x) != 'Time' && (fresh || (pk0?.o ?? false))) p['o'] = rowQty(x, kind == 'km' ? 'hr' : 'km');
          if (kind == 'trip' && x.tStart.isNotEmpty && x.tEnd.isNotEmpty) p['ti'] = '${x.tStart}-${x.tEnd}';
          // (review) a plain row keeps what was typed on it; a row of Format B its trips
          final rx = rowX(x);
          if (plainX(x) && (fresh || (pk0?.x ?? false)) && rx.isNotEmpty) p['x'] = rx;
          if (kind != 'trip' && fmtB && '${x.trip}'.isNotEmpty && (fresh || (pk0?.tr ?? false))) p['tr'] = asNum(x.trip) ?? 0;
          parts.add(p);
        }
        final trips = g.fold<num>(0, (a, x) => a + _n0(x.trip));
        out.add({
          'key': own,
          if (nmOf(r) != (r.orig?['nm'] == true)) 'meter': nmOf(r) ? 'new' : 'old', // (Mechanical update-396) only when changed
          'same': g.every((x) => !x.isNew && !changed(x) && x.key == own) && pc[own] == g.length,
          'half': r.half, 'date': r.date, 'shift': r.shift, 'mode': w,
          'openingKm': k ? rr.okm : '', 'closingKm': k ? z.ckm : '', 'openingHr': h ? rr.ohr : '', 'closingHr': h ? z.chr : '',
          'tStart': allT ? tSl.first[0] : allTi ? gg.first.tStart : '', 'tEnd': allT ? tSl.last[1] : allTi ? gg.last.tEnd : '', 'tBreak': allT && tB > 0 ? tB : '',
          if (allT) 'tSlots': tSl,
          'remark': joinTxt(gg.map((x) => x.remark)),
          'trip': (fmtB || w == 'Trip') && trips != 0 ? trips : '',
          'challan': joinTxt(gg.map((x) => x.challan)),
          'chFrom': gg.where((x) => x.chFrom.trim().isNotEmpty).firstOrNull?.chFrom ?? '',
          'chTo': gg.reversed.where((x) => x.chTo.trim().isNotEmpty).firstOrNull?.chTo ?? '',
          'work': joinTxt(gg.map((x) => x.work)), 'odSet': odSet,
          'items': {
            if (_s(r.items['_day']).isNotEmpty) '_day': r.items['_day'],
            ...otherItems(g, plainX(r) ? '' : kind),
            '_parts': parts,
          },
        });
        continue;
      }
      final one = (pc[own] ?? 1) > 1;
      out.add({
        'key': own,
        if (one) 'joinRows': true,
        if (nmOf(r) != (r.orig?['nm'] == true)) 'meter': nmOf(r) ? 'new' : 'old', // (Mechanical update-396) only when changed
        'same': !r.isNew && !changed(r) && r.key == own && !one,
        'half': r.half, 'date': r.date, 'shift': r.shift, 'mode': w,
        'openingKm': k ? r.okm : '', 'closingKm': k ? r.ckm : '', 'openingHr': h ? r.ohr : '', 'closingHr': h ? r.chr : '',
        'tStart': w == 'Time' || w == 'Trip' ? r.tStart : '', 'tEnd': w == 'Time' || w == 'Trip' ? r.tEnd : '',
        // (Mechanical update-363) its times as they are now when it has (or had) more than one – the break then the one typed
        'tBreak': w == 'Time' ? (manyT(r) ? typedBreak(r) : r.tBrk) : '',
        if (w == 'Time' && manyT(r)) 'tSlots': times(r),
        'remark': r.remark, 'trip': w == 'Trip' || (fmtB && !kDayStatus.contains(w)) ? r.trip : '', 'challan': r.challan,
        'chFrom': r.chFrom, 'chTo': r.chTo, 'work': r.work, 'odSet': odSet,
        if (itemsOut(r, own) case final io?) 'items': io, // (an entry that had rows and has one now: its rows go – update-146: any machinery; update-357: its overtime From – To)
      });
    }
    // (Mechanical update-145) every entry of the grid as it was opened – one changed by someone else since: nothing is saved
    final vers = <String, String>{
      for (final r in (d['rows'] as List? ?? const []).whereType<Map>())
        if ('${r['key'] ?? ''}'.isNotEmpty && '${r['ver'] ?? ''}'.isNotEmpty) '${r['key']}': '${r['ver']}',
    };
    return LxSave(ask, notes, {'no': no, 'from': from, 'to': to, 'rows': out, 'deleted': del, 'openingDiesel': odsl, if (vers.isNotEmpty) 'vers': vers});
  }

  /// update-78: a row by Time among the rows by Hrs – its times and the break typed. (Mechanical update-363) its times as they stand now:
  /// a split is changed time by time here, so it is sent as it is.
  Map<String, Object> timePart(LxRow x) {
    final sl = times(x), b = r2(_n0(x.tBrk) - (sl.length > 1 ? slotsGap(sl) : 0));
    return {'m': 'T', 'ts': sl.map((t) => '${t[0]}-${t[1]}').join(','), 'tb': b > 0 ? b : 0};
  }

  /* (3.243.0, Mechanical update-363 – his picture of Edit Log Book, MH-46-B-0651 23-10: "split: 09:00 – 13:00 (4) + 14:00 – 15:30 (1.5)" and "work 2 of
   * this day": "HE AS DAKHAU NKO YA ULE SPLIT ADN 2 WORK OF THIS EDIT LOG BOOK MADHUN EDIT KRTA YEINA PRATEK ENTRY EDIT KRTA YWIL AS BAANAW"; his pick: every
   * time in its row) a row by Time shows EACH of its times (From – To), each changed here; "+ Time" adds one, × takes one away; the Break box is the
   * break typed. The row keeps, as loaded and as the server keeps them: tStart (its first From), tEnd (its last To), tSlots ('' = one time) and tBrk
   * (the break typed + the gaps between its times) – the web's lxTimes / lxSl / lxSlSet / lxSlBad. */
  bool manyT(LxRow r) => slotsParse(r.tSlots).length > 1 || slotsParse(r.orig?['tSlots']).length > 1;

  List<List<String>> times(LxRow x) {
    final sl = slotsParse(x.tSlots);
    return sl.length > 1 ? sl : [[x.tStart, x.tEnd]];
  }

  /// The times on the screen (a time half typed too).
  List<List<String>> timesOn(LxRow r) => [for (final t in r.sl ?? times(r)) [...t]];

  /// The break typed (the time between two times is not in it) – what the Break box shows.
  Object typedBreak(LxRow r) {
    if (lxN(r.tBrk) == '') return '';
    final sl = slotsParse(r.tSlots), many = sl.length > 1, t = r2(_n0(r.tBrk) - (many ? slotsGap(sl) : 0)), v = t > 0 ? t : 0;
    return many && v == 0 ? '' : v;
  }

  void setTimes(LxRow r, List<List<String>> sl, Object? typed) {
    r.sl = sl;
    final full = [for (final t in sl) if (t[0].isNotEmpty && t[1].isNotEmpty) t], one = sl.length == 1, gap = full.length > 1 ? slotsGap(full) : 0;
    r.tStart = one ? sl[0][0] : (full.isEmpty ? '' : full.first[0]);
    r.tEnd = one ? sl[0][1] : (full.isEmpty ? '' : full.last[1]);
    r.tSlots = full.length > 1 ? full.map((t) => '${t[0]}-${t[1]}').join(',') : '';
    final b = lxN(typed);
    r.tBrk = b == '' && gap == 0 ? '' : r2(_n0(b) + gap);
  }

  /// Time [j]'s From (k 0) or To (k 1) picked.
  void typeTime(LxRow r, int j, int k, String v) {
    final sl = timesOn(r);
    if (j >= 0 && j < sl.length) sl[j][k] = v;
    setTimes(r, sl, typedBreak(r));
  }

  /// "+ Time": another From – To under the last one (false: the last one is not whole yet).
  bool addTime(LxRow r) {
    final sl = timesOn(r);
    if (sl.last[0].isEmpty || sl.last[1].isEmpty) return false;
    setTimes(r, [...sl, ['', '']], typedBreak(r));
    return true;
  }

  /// ×: time [j] taken away.
  void removeTime(LxRow r, int j) {
    final sl = timesOn(r);
    if (j >= 0 && j < sl.length) sl.removeAt(j);
    setTimes(r, sl.isEmpty ? [['', '']] : sl, typedBreak(r));
  }

  /// A time not whole, or times not in the order they were worked (the server's timeSlots_ says the same) – '' = fine.
  String timesBad(LxRow r) {
    final sl = r.sl ?? times(r);
    if (sl.length < 2) return '';
    for (var j = 0; j < sl.length; j++) {
      if (sl[j][0].isEmpty || sl[j][1].isEmpty) return 'time ${j + 1}: enter both From and To (or press × to take it away).';
    }
    int? cur, first;
    for (var j = 0; j < sl.length; j++) {
      final a = tMin(sl[j][0]), dd = slotMin(sl[j][0], sl[j][1]);
      if (a == null || dd == null) return 'time ${j + 1}: enter both From and To.';
      var at = a, wrapped = false;
      if (cur != null) {
        while (at < cur) {
          at += 1440;
          wrapped = true;
        }
        if (wrapped && at - cur >= 720) return 'time ${j + 1} (${sl[j][0]} – ${sl[j][1]}) starts before time $j ends (${sl[j - 1][1]}) – the times must be in the order they were worked, without overlap.';
      }
      first ??= at;
      cur = at + dd;
    }
    return cur! - first! > 1440 ? 'the times together cover more than 24 hours – check every From and To.' : '';
  }

  // ---------------------------------------------------------------------------------------------------------------
  //  WORDS ABOVE THE GRID
  // ---------------------------------------------------------------------------------------------------------------
  String get title => no + (machineKind(m).isNotEmpty ? ' – ${machineKind(m)}' : '');

  String get info {
    final std = [if (meterKmCol && _n0(m['kmStd']) > 0) '${js(m['kmStd'])} km/L', if (meterHrCol && _n0(m['hrStd']) > 0) '${js(m['hrStd'])} L/hr'].join(' + ');
    return 'Works on ${worksOf(m).join(', ')}  |  Standard $std  |  ${showDate(from)} to ${showDate(to)}';
  }

  bool get meterKmCol => meterKm || rows.any((r) => hasKm(way(r)));
  bool get meterHrCol => meterHr || rows.any((r) => hasHr(way(r)));

  String _two(Object? a, Object? b) {
    final km = meterKmCol, hr = meterHrCol;
    return [if (km && lxN(a) != '') '${fmtNum(_n0(a))}${hr ? ' km' : ''}', if (hr && lxN(b) != '') '${fmtNum(_n0(b))}${km ? ' hr' : ''}'].join(' / ');
  }

  String get prevText {
    final p = d['prev'] as Map?;
    return p != null
        ? 'Entry before: ${showDate(_s(p['date']))} (${p['shift']}) closed at ${_two(p['ckm'], p['chr'])}, diesel left ${fmtNum(_n0(p['stock']))} L.'
        : 'No entry before ${showDate(from)} – the first row is the first entry of this machinery.';
  }

  String get nextText {
    final p = d['next'] as Map?;
    return p == null ? '' : 'Entry after: ${showDate(_s(p['date']))} (${p['shift']}) starts at ${_two(p['okm'], p['ohr'])} – it follows the last Close here when it was joined to it, or when that Close passes it.';
  }

  List<String> get lockTexts => [
        for (final l in locks)
          '${showDate('${l['from']}'.compareTo(from) < 0 ? from : '${l['from']}')} to ${showDate('${l['to']}'.compareTo(to) > 0 ? to : '${l['to']}')} are in the submitted RA Bill ${l['billNo']}${_s(l['rev']).isNotEmpty && l['rev'] != 0 ? ' rev ${l['rev']}' : ''}'
              ' of ${l['vendor']} (${l['company']}, ${showDate(_s(l['from']))} to ${showDate(_s(l['to']))}) – '
              '${superUser ? 'you are the Super Admin: you can change them here; the difference is taken in the next bill of the vendor.' : 'the entries of those dates are shown but cannot be changed here. To correct one: Log Book list → Edit / Delete on that entry – the change goes to the Super Admin for approval.'}',
        if (rows.any((r) => r.lock?['ap'] != null))
          'Entries marked ✔ Approved were approved in verification – they are shown but cannot be changed here. To correct one: Log Book list → Edit / Delete on that entry – the change goes to the Super Admin for approval.',
      ];

  /// The ways a row may be put in (a saved entry keeps a way the format no longer offers).
  List<String> waysOf(LxRow r) {
    final o = _s(r.orig?['mode']);
    // (update-349) Time for its overtime on a date whose BOQ pays a work per hour
    final all = otTime(r.date) ? [...modes.take(modes.indexOf('KM') + 1), 'Time', ...modes.skip(modes.indexOf('KM') + 1), ...kDayStatus] : modesAll;
    return kWaysAll.contains(o) && !all.contains(o) ? [o, ...all] : all;
  }

  /// The words of "work 2 of this day".
  String partWord(LxRow r) => 'work ${slotRows(r).indexOf(r) + 1} of this ${r.shift == 'Night' ? 'night' : 'day'}';

}

class LxSave {
  LxSave(this.ask, this.notes, this.body) : problem = '';
  LxSave.no(this.problem)
      : ask = const [],
        notes = const [],
        body = const {};
  final String problem;
  final List<String> ask, notes;
  final Map<String, dynamic> body;
}

/// The words when a date of a submitted RA Bill is picked (as the web's lockText).
String lockText(Map l, String no, String dk, String what) =>
    '$what of $no on ${showDate(dk)}: this machinery is in the submitted RA Bill ${l['billNo']}${_s(l['rev']).isNotEmpty && l['rev'] != 0 ? ' rev ${l['rev']}' : ''}${_s(l['status']).isNotEmpty ? ' (${_s(l['status']).toLowerCase()})' : ''} of ${l['vendor']} (${l['company']}, ${showDate(_s(l['from']))} to ${showDate(_s(l['to']))})'
    ' – its Log Book and diesel entries of those dates cannot be added, changed or deleted without the Super Admin (a bill replaced or deleted keeps them locked). To correct them: change the entry and send it to the Super Admin for approval (the page asks) – approved, it is saved and the difference is taken in the next bill of this vendor.';

// =====================================================================================================================
//  A WATER TANKER (Log Book Format I): its trips, one row each (update-104) – getTankerRange → saveTankerRange
// =====================================================================================================================
class LtTrip {
  String date = '', shift = 'Day', c = '', a = '', b = '', ch = '', u = '', orig = '';
  int old = 0;
  bool sel = false;
  String get sig => [wtKey(c), a, b, ch.trim(), u.trim(), date, shift].join('|');
  bool get blank => orig.isEmpty && c.isEmpty && a.isEmpty && b.isEmpty && ch.isEmpty && u.isEmpty;
  bool get changed => orig.isNotEmpty && sig != orig;
  Map<String, dynamic> get out => {'date': date, 'shift': shift, 'c': c.trim(), 'a': a, 'b': b, 'ch': ch.trim(), 'u': u.trim(), 'old': old};
}

String wtKey(String c) => c.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

/// Dispatch → unload in minutes of the day (a Night trip after midnight runs on).
List<int>? wtSpan(String a, String b, String sh) {
  final x0 = tMin(a), y0 = tMin(b);
  if (x0 == null || y0 == null) return null;
  final int x = sh == 'Night' && x0 < 720 ? x0 + 1440 : x0;
  int y = y0;
  while (y <= x) {
    y += 1440;
  }
  return [x, y];
}

class LtEdit {
  LtEdit(this.d, {required this.superUser, required this.today}) {
    trips = [
      for (final t in (d['trips'] as List? ?? const []).whereType<Map>())
        LtTrip()
          ..date = _s(t['date'])
          ..shift = _s(t['shift']).isEmpty ? 'Day' : _s(t['shift'])
          ..c = _s(t['c'])
          ..a = _s(t['a'])
          ..b = _s(t['b'])
          ..ch = _s(t['ch'])
          ..u = _s(t['u'])
          ..old = t['old'] == 1 || t['old'] == true ? 1 : 0,
    ];
    for (final t in trips) {
      t.orig = t.sig;
    }
    saved = trips.length;
    if (trips.isEmpty) add();
  }
  final Map<String, dynamic> d;
  final bool superUser;
  final String today;
  List<LtTrip> trips = [];
  int saved = 0;

  Map get machine => d['machine'] as Map? ?? const {};
  String get no => _s(machine['id']);
  String get from => _s(d['from']);
  String get to => _s(d['to']);
  List<Map> get locks => (d['locks'] as List? ?? const []).whereType<Map>().toList();
  Map? lockOf(String dk) => superUser ? null : locks.where((l) => '${l['from']}'.compareTo(dk) <= 0 && dk.compareTo('${l['to']}') <= 0).firstOrNull;
  String get top => to.compareTo(today) < 0 ? to : today;

  List<LtTrip> get real => trips.where((t) => !t.blank).toList();
  bool get dirty {
    final now = real;
    return now.length != saved || now.any((t) => t.orig.isEmpty || t.sig != t.orig);
  }

  int get nightTrips => real.where((t) => t.shift == 'Night').length;

  String get info {
    final days = (d['days'] as List? ?? const []).whereType<Map>().toList();
    return 'Agency: ${_s(machine['owner']).isEmpty ? '–' : machine['owner']}  |  ${showDate(from)} to ${showDate(to)}'
        '${days.isNotEmpty ? '  |  Without trips: ${days.map((x) => '${showDate(_s(x['date']))} ${x['shift']} (${x['status']})').join(', ')}' : ''}';
  }

  List<String> get lockTexts => [
        for (final l in locks)
          '${showDate(_s(l['from']))} to ${showDate(_s(l['to']))} are in the submitted RA Bill ${l['billNo']} of ${l['vendor']} – '
              '${superUser ? 'you are the Super Admin: you can change those trips; the difference is taken in the next bill.' : 'those trips are shown, not changed here (Log Book list → Edit on a trip: the change goes to the Super Admin for approval).'}',
      ];

  /// One more trip (the date and shift of the row above).
  LtTrip add() {
    final last = trips.lastOrNull;
    final t = LtTrip()
      ..date = last != null && last.date.isNotEmpty ? last.date : top
      ..shift = last != null && last.shift != 'Full Day' ? last.shift : 'Day';
    trips.add(t);
    return t;
  }

  void remove(Iterable<LtTrip> l) {
    final gone = l.toSet();
    trips = trips.where((t) => !gone.contains(t)).toList();
    if (trips.isEmpty) add();
  }

  /// What is wrong in the rows before anything is sent (the server checks all of it again) – [row index, words].
  List<(int, String)> problems() {
    final out = <(int, String)>[], keys = <String, int>{}, spans = <(String, List<int>, int, String, String)>[];
    final rows = real;
    for (var i = 0; i < rows.length; i++) {
      final t = rows[i], at = 'Row ${i + 1}: ', kept = t.orig.isNotEmpty && t.sig == t.orig;
      if (t.date.isEmpty) {
        out.add((i, '${at}select the Date.'));
        continue;
      }
      if (!kept) {
        if (t.c.trim().isEmpty) out.add((i, '${at}enter the Challan No.'));
        if (tMin(t.a) == null) out.add((i, '${at}enter the Dispatch time.'));
        if (tMin(t.b) == null) out.add((i, '${at}enter the Unload time.'));
        if (t.a.isNotEmpty && t.a == t.b) out.add((i, '${at}the Dispatch and Unload time are the same.'));
      }
      final k = wtKey(t.c);
      if (k.isNotEmpty) {
        if (keys.containsKey(t.date + k)) {
          out.add((i, '${at}DUPLICATE challan ${t.c.trim()} – also in row ${keys[t.date + k]}.'));
        } else {
          keys[t.date + k] = i + 1;
        }
      }
      final sp = wtSpan(t.a, t.b, t.shift);
      if (sp == null) continue;
      final hit = spans.where((x) => x.$1 == t.date && sp[0] < x.$2[1] && x.$2[0] < sp[1]).firstOrNull;
      if (hit != null) {
        out.add((i, '${at}DUPLICATE time – ${t.a}–${t.b} falls on row ${hit.$3} (${hit.$4}–${hit.$5}).'));
      } else {
        spans.add((t.date, sp, i + 1, t.a, t.b));
      }
    }
    return out;
  }

  Map<String, dynamic> body() => {'no': no, 'from': from, 'to': to, 'trips': [for (final t in real) t.out]};
}
