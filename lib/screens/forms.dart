/* NEW ENTRY – Diesel Issue, Diesel Inward, Diesel Transfer: the same fields and the same server checks as the web pages. The
 * server decides everything (stock, closed month, bill lock, an active machinery, readings); the app shows its answer. A
 * reading that looks wrong comes back as a question – "Save anyway?" – as on the web. Diesel Issue also takes the 4 photos
 * (camera + location), as on the web. Diesel Inward (3.1.13, Mechanical update-120) takes the bill copies – several, from the
 * camera or the gallery – as on the web. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../core/api.dart';
import '../core/device.dart';
import '../core/diesel_hist.dart';
import '../core/draft.dart';
import '../core/format.dart';
import '../core/rdoc.dart' show fmt;
import '../core/kinds.dart';
import '../core/ml_ready.dart';
import '../core/ocr.dart';
import '../core/ocr_read.dart';
import '../core/photo.dart';
import '../core/scan_rules.dart';
import '../core/plate.dart';
import '../core/plate_read.dart';
import '../core/session.dart';
import '../ui/scope.dart';
import '../ui/design.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../ui/t.dart';
import 'scan.dart';
import 'verify.dart';
import 'flow_fix.dart';
import '../ui/help.dart' show GuideButton;
import '../ui/ask_bot.dart';
import '../ui/motion.dart';

/// (3.43.0, Mechanical update-162) the Super Admin gave him no diesel source for this page
const _noSource = 'No diesel source is given to you – ask the Super Admin (Portal → Users & Access → Pages).';

class EntryForm extends StatefulWidget {
  const EntryForm({super.key, required this.kind, this.edit, this.no = '', this.preset = const {}, this.fix});
  final Kind kind;

  /// (3.22.0, Mechanical update-130) his returned / rejected entry, opened to correct: its values in the boxes; sent again corrected
  final FlowFix? fix;

  /// (3.15.0) a new Diesel Issue the assistant prepared ("Open in the form"): its date, shift and litres (the web fills the same).
  final Map<String, Object?> preset;

  /// (3.14.0) a new Diesel Issue for this machinery (a scanned label – the web's qrArrive puts it in the Machinery box)
  final String no;

  /// An entry being changed (as in the list); null = a new one.
  final Map<String, dynamic>? edit;
  @override
  State<EntryForm> createState() => _EntryFormState();
}

class _Shot {
  Uint8List? jpg;
  String path = '';
  bool busy = false;
  /// (3.85.0) the photo as taken (its place and time) – with no network it stays on this phone and goes with the kept entry
  TakenPhoto? taken;
  bool get onPhone => path.isEmpty && taken != null && jpg != null;
  /// (3.129.0) an Other photo: its own name for the kept entry on this phone (the draft)
  String tag = '';
}

/// (3.1.13) a bill copy of an inward: just taken / picked (jpg, being sent until it has its path), or one the inward has (url).
class _Bill {
  _Bill({this.jpg, this.url = '', this.path = ''});
  final Uint8List? jpg;
  final String url;
  String path;
  bool get busy => path.isEmpty;
}

class _EntryFormState extends State<EntryForm> {
  String date = '', shift = 'Day', source = '', from = '', to = '', way = '';
  Machine? machine;
  final qty = TextEditingController(), km = TextEditingController(), hr = TextEditingController(), driver = TextEditingController(), remark = TextEditingController();
  final pump = TextEditingController(), rate = TextEditingController(), billNo = TextEditingController();
  /// (3.45.0, Mechanical update-164) a fill at a site on fuel cards: its ₹ (its card or Cash is [source]; its rate in [rate])
  final amount = TextEditingController();
  // (3.76.0, Mechanical update-203) a tank check every N days (the Super Admin's rule in the Portal): due with this fill → its box,
  // saved with the fill (the tank before filling = the end of the day before). A change of the entry does not ask it.
  final tcPh = TextEditingController(), tcRs = TextEditingController();
  Map<String, dynamic>? tcDue;
  int tcSeq = 0;
  String billDate = '';
  Map<String, dynamic>? bal; // stock at the source for this date + shift (issue)
  Map? tbal; // (3.14.0) a transfer: the opening stock of From and To at this date + shift (getTransferBalance)
  Map? hist; // (3.14.0) the machinery's diesel history up to the date (dieselHistory)
  int histSeq = 0, driverGen = 0;
  bool driverAuto = false; // the Driver box holds the last fill's driver (put there by the app, not typed)
  /// (3.148.0, Mechanical update-269 – asked 19-11-2026: "meter changed as ok user ni he click kel ki tyala new takayla milel reading")
  /// "Meter changed": the reading of this fill is the new meter's – the server does not hold it against the old meter's last reading.
  bool mch = false;
  final shots = <String, _Shot>{};
  bool busy = false, savedOne = false;
  String err = '';
  int balSeq = 0;

  // what the AI read on the photos (dashboard → the reading, dispenser → the litres), as on the web (update-85 / 87)
  final ai = <String, Map<String, dynamic>>{}; // dash / pump → its answer ({wait: true} while reading)
  final aiPut = <TextEditingController>{}; // boxes Lion filled (typing over one makes it the person's)
  int aiTok = 0;

  // (3.28.0) what the phone read on the bill copies of an inward: {wait: true} while reading, else {no, qty, rate} or {none: true}
  Map<String, dynamic>? billRead;
  int billReadTok = 0;

  // (3.1.13, update-120) the bill copies of an inward – mode: new · loading · edit · fail (they could not be read: nothing changes them)
  final bills = <_Bill>[];
  String billMode = 'new';
  bool billChanged = false, billPicking = false;
  int billTok = 0;

  Kind get k => widget.kind;
  /// (3.31.0) a new entry: what is typed is kept on the phone (draft.dart); [draftAt] = it was brought back (typed then)
  Draft? _draft;
  bool _draftReady = false;
  String draftAt = '';
  /// (3.1.8, update-116) this save goes to verification (the Super Admin's rule for him): the button says so
  bool get _sends => SessionScope.read(context).flowWill(k.module, dates: [date], qty: asNum(qty.text) ?? 0);
  bool get issue => k.key == 'issue';

  /* (3.129.0, Mechanical update-259, asked 16-11-2026 – his pictures approved: "user diesel issue jewa buton dabel first vehicle number
   * ani dashbord photo … lagech next selct crd or cash … cash kel tr tithech prt photos magel pump dispenser bill ani other … jr card
   * kel lagesh show hotil recent user tyache khali all … card select hoil lagech photos same option … auto fill manual edit pn ani save";
   * "ho ha flow fkt ho app user sathi asel … other side madhe ha badal nahi zala pahije"; "dispensor photo required bill ch pn required
   * … payment slip … card ni bharo ki cash photo required"; "ai khup storng haway") A NEW FILL AT A SITE ON FUEL CARDS (HO) in four
   * steps – Vehicle (and its dashboard photo, the KM read by the AI) · Paid by (Card or Cash; the cards this person used last on top,
   * then all of them with their vehicles) · Photos (the dispenser, the pump bill and the payment slip – each needed – and Other photos;
   * the AI reads the three together, the boxes stay his to change) · Save (everything once more). Back keeps what is filled. The same
   * entry, the same server checks and the same save as the form; an edit, a correction and every other site: the form as before. */
  int step = 0;
  /// '' = not picked yet · 'card' (its name in [source]) · 'cash'
  String payMode = '';
  final others = <_Shot>[];
  /// what the AI read on the dispenser / bill / slip: {wait: true} · {litres, rate, amount, check} · {error} · {phone: true …} · {none: true}
  Map<String, dynamic>? fillAi;
  int fillTok = 0;
  final cardQ = TextEditingController();
  /// the cards this person paid with at this site, newest first: (name, yyyy-mm-dd)
  List<(String, String)> recentCards = [];

  /// (3.97.0, his design 6) the machinery saved last on this phone at this site (newest first) – one tap to pick it again
  List<String> recent = [];
  String _recentKey(Session s) => 'recent_mach|${s.site?.code ?? ''}';
  Future<void> _loadRecent(Session s) async {
    try {
      final v = await s.api.keep.read(_recentKey(s));
      final l = v == null || v.isEmpty ? <String>[] : [for (final e in jsonDecode(v) as List) '$e'];
      if (mounted) setState(() => recent = l);
    } catch (_) {/* none kept */}
  }

  void _remember(Session s, Machine m) {
    recent = [m.id, ...recent.where((x) => x != m.id)].take(6).toList();
    s.api.keep.write(_recentKey(s), jsonEncode(recent)).catchError((_) {});
  }

  /// (3.129.0) the cards this person paid with here (this phone), newest first
  String _cardKey(Session s) => 'recent_card|${s.site?.code ?? ''}|${s.email}';
  Future<void> _loadRecentCards(Session s) async {
    try {
      final v = await s.api.keep.read(_cardKey(s));
      final l = v == null || v.isEmpty ? <(String, String)>[] : [for (final e in jsonDecode(v) as List) if (e is List && e.length == 2) ('${e[0]}', '${e[1]}')];
      if (mounted) setState(() => recentCards = l);
    } catch (_) {/* none kept */}
  }

  void _rememberCard(Session s) {
    if (!s.cardSite || source == kCash || source.isEmpty) return;
    final k = source.toUpperCase();
    recentCards = [(source, date), ...recentCards.where((x) => x.$1.toUpperCase() != k)].take(8).toList();
    s.api.keep.write(_cardKey(s), jsonEncode([for (final x in recentCards) [x.$1, x.$2]])).catchError((_) {});
  }

  /// (3.97.0, his design 7) the steps of this entry: how many are done (one after the other) – the next one is "now"
  ({List<(String, String)> steps, int done}) _steps(Machine? m, num? q) {
    bool meter() =>
        m != null && (m.debit || m.dieselWay.isEmpty || way == kNoReading || ((!hasKm(way) || km.text.trim().isNotEmpty) && (!hasHr(way) || hr.text.trim().isNotEmpty)));
    final litres = _unit == 'kg' ? ('Kg', 'किलो') : ('Litres', 'लिटर');
    final List<((String, String), bool)> l = switch (k.key) {
      'issue' => [(('Machinery', 'यंत्र'), m != null), (('Meter', 'मीटर'), meter()), (litres, (q ?? 0) > 0)],
      'inward' => [(('Pump', 'पंप'), pump.text.trim().isNotEmpty), (litres, (q ?? 0) > 0), (('Bill', 'बिल'), billNo.text.trim().isNotEmpty)],
      _ => [(('From → To', 'कुठून → कुठे'), from.isNotEmpty && to.isNotEmpty && from != to), (litres, (q ?? 0) > 0)],
    };
    var done = 0;
    while (done < l.length && l[done].$2) {
      done++;
    }
    return (steps: [for (final x in l) x.$1, ('Save', 'सेव्ह')], done: done);
  }
  Map<String, dynamic>? get ed => widget.edit;
  String get editId => '${ed?['id'] ?? ''}';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = SessionScope.read(context);
    if (source.isEmpty) {
      if (issue && widget.edit == null) _loadRecent(s);      // (3.97.0, design 6)
      if (issue && widget.edit == null && s.cardSite) _loadRecentCards(s);      // (3.129.0)
      date = s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
      // his usual diesel place and shift (Settings)
      final loc = s.pref('loc');
      // (3.43.0, update-162) a Diesel Issue / the From of a transfer: only his own diesel sources (Inward: every place)
      final own = k.key == 'inward' ? s.locations : s.mySources('Diesel Issue'), trf = s.mySources('Diesel Transfer');
      // (none given to him: the first place, never empty – an empty source means "not set up yet" here; the red line says it, the
      // server refuses the save)
      final any = s.locations.isNotEmpty ? s.locations.first : 'Dispenser';
      source = own.contains(loc) ? loc : (own.isNotEmpty ? own.first : any);
      if (issue && s.cardSite) source = s.payFor(null).first;      // (3.45.0) a card for every car, else Cash
      from = trf.contains(loc) ? loc : (trf.isNotEmpty ? trf.first : any);
      to = s.transferTos(from).firstWhere((l) => l != from, orElse: () => '');      // (3.44.0) of the From's fuel
      shift = s.myShift(const ['Day', 'Night']); // (14-10-2026) his usual shift, else Day / Night by the time
      final e = ed;
      if (e != null) _fillFrom(s, e);
      final fx = widget.fix, f0 = fx?.first;      // (3.22.0) an entry being corrected: as it was sent
      if (e == null && fx != null && f0 is Map) _fillFrom(s, f0.cast<String, dynamic>());
      if (e == null && issue && widget.no.isNotEmpty) {
        final m = s.machine(widget.no);
        if (m != null) {
          machine = m;
          way = m.debit ? '' : m.dieselWay;
          _fuelSource(s);
        }
      }
      final pre = widget.preset;
      if (e == null && issue && pre.isNotEmpty) {
        if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch('${pre['date'] ?? ''}')) date = '${pre['date']}';
        if (pre['shift'] == 'Day' || pre['shift'] == 'Night') shift = '${pre['shift']}';
        final q = pre['qty'];
        if (q is num && q > 0) qty.text = q == q.roundToDouble() ? '${q.toInt()}' : '$q';
      }
      if (issue) WidgetsBinding.instance.addPostFrameCallback((_) {
        _balance();
        _hist();
      });
      if (_billsHere && e != null) WidgetsBinding.instance.addPostFrameCallback((_) => _loadBills());
      if (k.key == 'transfer') WidgetsBinding.instance.addPostFrameCallback((_) => _balance());
      if (e == null && widget.fix == null && widget.preset.isEmpty && widget.no.isEmpty) {
        _draft = Draft(s.api.keep, '${s.site?.code ?? ''}|${s.email}|${k.key}');
        WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
      }
    }
  }

  /// (3.31.0) the half-filled entry of this page, brought back
  Future<void> _restore() async {
    final dr = _draft;
    if (dr == null) return;
    final d = await dr.read();
    if (!mounted) return;
    if (d != null && machine == null && qty.text.isEmpty) {
      final s = SessionScope.read(context);
      String v(String key) => '${d[key] ?? ''}';
      setState(() {
        // (3.62.1) its date only when it was typed today – one of an earlier day: today's date (not its old day, unseen)
        final sameDay = draftToday(v('at'), s.clock());
        if (v('date').isNotEmpty && sameDay && s.entryDayOk(v('date'), page: k.module)) date = v('date');
        if (v('shift').isNotEmpty && sameDay) shift = v('shift');
        if ((k.key == 'inward' ? s.locations : s.mySources('Diesel Issue')).contains(v('source')) || (issue && s.cardSite && s.payFor(s.machine(v('no'))).contains(v('source')))) source = v('source');
        if (s.mySources('Diesel Transfer').contains(v('from'))) from = v('from');
        if (s.locations.contains(v('to'))) to = v('to');
        if (v('no').isNotEmpty) machine = s.machine(v('no'));
        if (v('no').isNotEmpty && !(s.cardSite ? s.payFor(machine) : s.fuelPlaces(s.mySources('Diesel Issue'), machine)).contains(source)) _fuelSource(s);
        way = machine == null ? '' : v('way');
        qty.text = v('qty');
        km.text = v('km');
        hr.text = v('hr');
        driver.text = v('driver');
        remark.text = v('remark');
        pump.text = v('pump');
        rate.text = v('rate');
        amount.text = v('amount');
        billNo.text = v('billNo');
        billDate = v('billDate');
        for (final x in (d['shots'] as List? ?? const []).whereType<Map>()) {
          final kind = '${x['k'] ?? ''}', path = '${x['p'] ?? ''}', tag = '${x['d'] ?? ''}', jpg = dr.photo(kind == 'oth' ? tag : kind);
          if (kind == 'oth' && tag.isNotEmpty && path.isNotEmpty && jpg != null) {
            others.add(_Shot()..jpg = jpg..path = path..tag = tag);      // (3.129.0) the Other photos
          } else if (kind.isNotEmpty && kind != 'oth' && path.isNotEmpty && jpg != null) {
            shots[kind] = _Shot()..jpg = jpg..path = path;
          }
        }
        if (const ['card', 'cash'].contains(v('pay'))) payMode = v('pay');      // (3.129.0) Card or Cash, as picked
        draftAt = v('at');
      });
      if (issue && machine != null) _hist();
      _balance();
    }
    _draftReady = true;
  }

  /// What is typed now (null = nothing yet).
  Map<String, dynamic>? _snap() {
    final boxes = {'qty': qty, 'km': km, 'hr': hr, 'driver': driver, 'remark': remark, 'pump': pump, 'rate': rate, 'billNo': billNo, 'amount': amount};
    final typed = {for (final e in boxes.entries) if (e.value.text.trim().isNotEmpty && !(e.key == 'driver' && driverAuto)) e.key: e.value.text};
    final photos = [
      for (final e in shots.entries) if (e.value.path.isNotEmpty) {'k': e.key, 'p': e.value.path},
      for (final o in others) if (o.path.isNotEmpty) {'k': 'oth', 'p': o.path, 'd': o.tag},      // (3.129.0)
    ];
    if (machine == null && typed.isEmpty && photos.isEmpty) return null;
    return {
      'date': date,
      'shift': shift,
      'source': source,
      'from': from,
      'to': to,
      'way': way,
      'no': machine?.id ?? '',
      'billDate': billDate,
      if (payMode.isNotEmpty) 'pay': payMode,      // (3.129.0)
      ...typed,
      'shots': photos,
    };
  }

  /// "Start new": the boxes emptied, the kept entry gone.
  void _startNew() {
    setState(() {
      draftAt = '';
      machine = null;
      way = '';
      shots.clear();
      ai.clear();
      aiPut.clear();
      _hoReset();
      for (final c in [qty, km, hr, driver, remark, rate, billNo, pump, amount]) {
        c.clear();
      }
    });
    _draft?.clear();
    _balance();
  }

  /// An entry being changed: its values in the boxes.
  void _fillFrom(Session s, Map<String, dynamic> e) {
    String v(String key) => '${e[key] ?? ''}';
    if (v('date').isNotEmpty) date = v('date');
    if (v('shift').isNotEmpty) shift = v('shift');
    qty.text = v('qty');
    remark.text = v('remark');
    switch (k.key) {
      case 'issue':
        source = v('source').isEmpty ? source : v('source');
        machine = s.machine(v('no'));
        final m = machine;
        // the way it was measured: as saved, else from its readings (KM, Hrs or both), else the machinery's own
        final both = v('kmReading').isNotEmpty && v('hrReading').isNotEmpty;
        final guess = both ? 'KM + Hrs' : v('kmReading').isNotEmpty ? 'KM' : v('hrReading').isNotEmpty ? 'Hrs' : '';
        way = v('mode').isNotEmpty ? v('mode') : (m != null && m.modes.contains(guess) ? guess : (m?.dieselWay ?? ''));
        km.text = v('kmReading');
        hr.text = v('hrReading');
        driver.text = v('driver');
        mch = e['meterChanged'] == true || kMeterCh.hasMatch(v('remark'));      // (3.148.0) "Meter changed" in its Remark (or a returned entry's tick): the tick, the Remark without it
        remark.text = v('remark').replaceFirst(kMeterCh, '');
        if (s.cardSite) {      // (3.45.0) its ₹
          amount.text = v('amount');
          rate.text = v('rate');
        }
      case 'inward':
        source = v('location').isEmpty ? source : v('location');
        pump.text = v('pump');
        rate.text = v('rate');
        billNo.text = v('billNo');
        billDate = v('billDate');
      default:
        from = v('from').isEmpty ? from : v('from');
        to = v('to').isEmpty ? to : v('to');
    }
  }

  @override
  void dispose() {
    _draft?.close();
    for (final c in [qty, km, hr, driver, remark, pump, rate, billNo, amount, tcPh, tcRs, cardQ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _balance() async {
    if (k.key == 'transfer') return _tbal();
    if (!issue) return;
    final s = SessionScope.read(context), my = ++balSeq;
    setState(() => bal = null);
    if (s.cardSite) return;      // (3.45.0) no stock at a site on fuel cards: the card's balance is in s.cards
    try {
      final r = (await s.api.call('getIssueBalance', [date, shift, editId, source]) as Map).cast<String, dynamic>();
      if (my == balSeq && mounted) setState(() => bal = r);
    } catch (_) {/* the server checks the stock at the save anyway */}
  }

  Future<void> _pickDate({bool bill = false}) async {
    final s = SessionScope.read(context);
    final last = s.today.isNotEmpty ? parseKey(s.today) : DateTime.now();
    final cur = bill ? (billDate.isEmpty ? date : billDate) : date;
    // (3.62.1, update-187) a user: from his first day (today) – the Admin and the Super Admin any day
    final low = bill ? DateTime(2024) : (s.entryFirst(page: k.module) ?? DateTime(2024)), at = parseKey(cur);      // (3.64.0) the page's Admin: any day
    final d = await showDatePicker(context: context, initialDate: at.isBefore(low) ? low : (at.isAfter(last) ? last : at), firstDate: low, lastDate: last);
    if (d == null) return;
    setState(() {
      if (bill) {
        billDate = dateKey(d);
      } else {
        date = dateKey(d);
      }
    });
    if (!bill) {
      _balance();
      _hist();
    }
  }

  /// (3.14.0) A transfer's stock of both places – the web's refreshTransferBal / transferLive.
  Future<void> _tbal() async {
    final s = SessionScope.read(context), my = ++balSeq;
    setState(() => tbal = null);
    if (from == to) return;
    try {
      final r = await s.api.call('getTransferBalance', [date, shift, from, to, editId]);
      if (my == balSeq && mounted && r is Map) setState(() => tbal = r);
    } catch (_) {/* the server checks the stock at the save anyway */}
  }

  Widget _transferLive() {
    final q = asNum(qty.text) ?? 0;
    if (from == to) return const InfoLine('From and To cannot be the same.', bad: true);
    final s0 = SessionScope.read(context);
    if (s0.placeFuel(from) != s0.placeFuel(to)) return InfoLine('$from holds ${s0.placeFuel(from)}, $to holds ${s0.placeFuel(to)} – a transfer goes only between places of the same fuel.', bad: true);      // (3.44.0)
    final b0 = tbal;
    // (3.85.0) no network: the figures this phone knows (less what it keeps)
    if (b0 == null && s0.offline) {
      num here(String l) => (s0.stockByLoc[l] ?? 0) - s0.keptAt(l);
      return InfoLine(bi('No network – as this phone knows it: $from ${fmtNum(here(from))} → after ${fmtNum(here(from) - q)} $_unit; $to ${fmtNum(here(to))} → after ${fmtNum(here(to) + q)} $_unit. The entry is kept on this phone and checked when it is sent.',
          'नेटवर्क नाही – फोनला माहीत असलेला stock: $from ${fmtNum(here(from))}, $to ${fmtNum(here(to))} $_unit. Entry फोनवर ठेवली जाते आणि पाठवताना तपासली जाते.'), key: const Key('transfer-offline'));
    }
    if (b0 == null) return const InfoLine('Loading stock…');
    // (3.85.0, Mechanical update-211) less what this phone keeps (the server's figures are already less what waits there)
    final pf = s0.keptAt(from), pt = s0.keptAt(to);
    Map<String, dynamic> less(Map? m, num p) => {...?m?.cast<String, dynamic>(), 'balance': (asNum(m?['balance']) ?? 0) - p, 'available': (asNum(m?['available']) ?? 0) - p};
    final b = {...b0, 'from': less(b0['from'] as Map?, pf), 'to': less(b0['to'] as Map?, pt)};
    final f = (b['from'] as Map?) ?? const {}, t = (b['to'] as Map?) ?? const {};
    final short = q > (asNum(f['available']) ?? double.infinity);
    String waits(Map h, num p) {
      final w = asNum(h['held'] is Map ? (h['held'] as Map)['wait'] : null) ?? 0, k0 = asNum(h['held'] is Map ? (h['held'] as Map)['short'] : null) ?? 0;
      final l = [if (w > 0) '${fmtNum(w)} $_unit waiting', if (k0 > 0) '${fmtNum(k0)} $_unit stock short', if (p > 0) '${fmtNum(p)} $_unit on this phone'];
      return l.isEmpty ? '' : '${l.join(', ')} – already taken out';
    }
    Widget side(String key, String head, Object? open, num after, {String note = '', bool bad = false}) => Expanded(
          child: Container(
            key: Key(key),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: bad ? C.redSoft : C.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: bad ? C.red.withValues(alpha: .4) : C.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(head, style: const TextStyle(fontSize: 13, color: C.muted)),
              Text(fmt(open), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              Text('after ${fmt(after)} $_unit', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              if (note.isNotEmpty) Text(note, style: TextStyle(fontSize: 13, color: bad ? C.red : C.muted, fontWeight: FontWeight.w600)),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        side('t-from', '$from – opening ${showDate(date)} $shift', f['balance'], r2n((asNum(f['balance']) ?? 0) - q), note: [if (short) 'Can transfer up to ${fmt((asNum(f['available']) ?? 0) < 0 ? 0 : f['available'])} $_unit – more is not saved', if (waits(f, pf).isNotEmpty) waits(f, pf)].join('\n'), bad: short),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 6, vertical: 22), child: Icon(Icons.arrow_forward_rounded, color: C.muted)),
        side('t-to', '$to – opening', t['balance'], r2n((asNum(t['balance']) ?? 0) + q), note: waits(t, pt)),
      ]),
    );
  }

  /// (3.14.0) The machinery's diesel history (the web's dhShow): the card, the last reading as the hint, the last driver.
  Future<void> _tcCheck() async {
    final m = machine, my = ++tcSeq;
    if (!issue || m == null || ed != null || m.fuel != 'Diesel') {
      if (tcDue != null) setState(() => tcDue = null);
      return;
    }
    Map<String, dynamic>? r;
    try {
      final x = await SessionScope.read(context).api.call('tankDue', [
        {'no': m.id, 'date': date}
      ]);
      if (x is Map && x['due'] == true) r = x.cast<String, dynamic>();
    } catch (_) {/* (a server before update-203) – it says so at the save */}
    if (my != tcSeq || !mounted) return;
    setState(() => tcDue = r);
  }

  Widget _tcBox() {
    final t = tcDue!;
    final last = '${t['last'] ?? ''}'.isNotEmpty ? 'the last one on ${showDate('${t['last']}')}' : 'no check yet (diesel since ${showDate('${t['start'] ?? ''}')})';
    return Container(
      key: const Key('f-tc'),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.inset, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Tank check due', mr: 'Tank check करायचा आहे', style: const TextStyle(color: C.bad, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text('$last, a check every ${t['days']} days. Measure the tank before filling.', style: const TextStyle(color: C.bad, fontSize: 13)),
        const SizedBox(height: 8),
        TextField(key: const Key('f-tc-ph'), controller: tcPh, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: tr('Diesel found in the tank before filling (L)'))),
        const SizedBox(height: 8),
        TextField(key: const Key('f-tc-rs'), controller: tcRs, decoration: InputDecoration(labelText: tr('Reason (if it differs from the system)'))),
      ]),
    );
  }

  Future<void> _hist() async {
    _tcCheck(); // (3.76.0, update-203) with the machinery and the date
    final m = machine, my = ++histSeq;
    if (!issue || m == null) {
      if (hist != null) setState(() => hist = null);
      return;
    }
    final h = await dieselHistoryOf(SessionScope.read(context), m.id, date);
    if (my != histSeq || !mounted) return;
    setState(() {
      hist = h;
      // the Driver box: the driver of the last fill – only into an empty box or one the app filled (a typed name stays); not when changing
      if (ed == null && (driver.text.trim().isEmpty || driverAuto)) {
        driver.text = dhDriver(h);
        driverAuto = driver.text.isNotEmpty;
        driverGen++;
      }
    });
  }

  /* (3.1.8) THE NUMBER PLATE: a photo of the plate → the phone reads it → the machinery of the Asset Master (on site on the
   * entry's date) is picked by itself. Several look alike: he picks among them; none: he is told what was read and picks. */
  bool plateBusy = false;
  Future<void> _scanPlate() async {
    final s = SessionScope.read(context);
    setState(() {
      plateBusy = true;
      err = '';
    });
    String? text;
    try {
      text = await readPlatePhoto();
    } catch (e) {
      if (mounted) setState(() => err = e is PhotoProblem ? e.message : mlWaiting(e) ? bi(mlWaitText.$1, mlWaitText.$2) : bi('The number plate could not be read on this phone – pick the machinery.', 'नंबर प्लेट वाचता आली नाही – यंत्र निवडा.'));
    }
    if (!mounted) return;
    setState(() => plateBusy = false);
    if (text == null) return;
    final found = plateMatches(text, s.machines.where((m) => m.onSite(date)).toList());
    if (found.length == 1) {
      _useMachine(found.first);
      HapticFeedback.lightImpact();
      toast(context, bi('Number plate: ${found.first.id} – found in the Asset Master.', 'नंबर प्लेट: ${found.first.id} – Asset Master मध्ये सापडली.'));
      return;
    }
    final read = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (found.isEmpty) {
      setState(() => err = bi('This number is not in the Asset Master (read: "${read.length > 40 ? read.substring(0, 40) : read}") – pick the machinery, or take the photo again.',
          'हा नंबर Asset Master मध्ये नाही – यंत्र निवडा किंवा पुन्हा फोटो घ्या.'));
      return;
    }
    final m = await showSheet<Machine>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => MachinePicker(date: date, only: found));
    if (m != null && mounted) _useMachine(m);
  }

  void _useMachine(Machine m) {
    setState(() {
      if (machine?.id != m.id) {
        shots.clear();
        km.clear();
        hr.clear();
        others.clear();      // (3.129.0)
        fillAi = null;
      }
      machine = m;
      way = m.debit ? '' : m.dieselWay;
      _fuelSource(SessionScope.read(context));
      if (payMode == 'card' && !SessionScope.read(context).payFor(m).contains(source)) payMode = '';      // (3.129.0) its card picked again
    });
    _hist();
    _balance();
  }

  /// (3.44.0, Mechanical update-163) the source follows the machinery's fuel: a Petrol car from a Petrol place, CNG from a CNG place
  void _fuelSource(Session s) {
    final l = s.cardSite ? s.payFor(machine) : s.fuelPlaces(s.mySources('Diesel Issue'), machine);      // (3.45.0) the car's cards and Cash
    if (l.isNotEmpty && !l.contains(source)) source = l.first;
  }

  Future<void> _pickMachine() async {
    final m = await showSheet<Machine>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => MachinePicker(date: date));
    if (m == null || !mounted) return;
    setState(() {
      if (machine?.id != m.id) {
        shots.clear(); // the photos belong to one machinery (its number is printed on them)
        km.clear();
        hr.clear();
        others.clear();      // (3.129.0)
        fillAi = null;
      }
      machine = m;
      way = m.debit ? '' : m.dieselWay;      // (3.1.8) by itself, from the Asset Master
      _fuelSource(SessionScope.read(context));
      if (payMode == 'card' && !SessionScope.read(context).payFor(m).contains(source)) payMode = '';      // (3.129.0) its card picked again
    });
    _hist();
    _balance();
  }

  // ---------- photos ----------
  Future<void> _shoot(PhotoKind pk) async {
    final s = SessionScope.read(context), m = machine;
    if (m == null) {
      setState(() => err = 'Pick the machinery first – its number is printed on the photo.');
      return;
    }
    final sh = shots.putIfAbsent(pk.key, _Shot.new);
    if (sh.busy) return;
    setState(() => sh.busy = true);
    try {
      final reads = _reads(pk.key, m);
      TakenPhoto? p;
      Map<String, dynamic>? live; // (3.29.0) the number the live reading agreed on
      if (reads && canOcr) {
        // (3.29.0) the app's own camera reads the meter / the display live and takes the photo by itself (scan.dart)
        final sc = await _scan(pk, m);
        if (sc == null || !mounted || machine?.id != m.id) return;
        if (sc.failed || sc.file == null) {
          p = await cameraShot(pk.en, m.id); // this phone's camera cannot be opened in the app: the phone's camera app, as before
        } else {
          p = await photoFrom(sc.file!, pk.en, m.id);
          final v = sc.value;
          if (v != null) live = pk.key == 'pump' ? {'litres': v, 'check': sc.check} : (_want(pk.key, m).km ? {'km': v, 'check': sc.check} : {'hr': v, 'check': sc.check});
        }
      } else {
        p = await cameraShot(pk.en, m.id);
      }
      if (p == null || !mounted || machine?.id != m.id) return;
      final shot = p;
      setState(() => sh.jpg = shot.jpg);
      // the dashboard / hour meter (its reading) and the dispenser (its litres): read live (3.29.0), else read NOW on the photo while
      // it is being sent – (3.28.0) on the phone itself (no Gemini); a computer (the Windows app) as the web: the server's AI
      if (reads) {
        final got = live;
        if (got != null) {
          setState(() => _putRead(pk.key, got));
        } else if (canOcr) {
          _phoneRead(pk.key, m, shot);
        } else {
          _aiRead(pk.key, m.id, shot.jpg);
        }
      }
      sh.taken = shot;      // (3.85.0) kept with it: with no network it goes with the kept entry
      if (s.offline) {
        if (mounted) toast(context, bi('No network – the photo stays on this phone and goes with the entry.', 'नेटवर्क नाही – फोटो फोनवर राहतो आणि entry सोबत जाईल.'));
        return;
      }
      Map r;
      try {
        r = (await s.api.call('dieselPhoto', [{'kind': pk.key, 'data': shot.dataUrl, 'lat': shot.spot.lat, 'lng': shot.spot.lng, 'acc': shot.spot.acc, 'at': shot.at.toUtc().toIso8601String(), 'no': m.id}], true) as Map);
      } on ApiError catch (e) {
        if (!e.noConnection) rethrow;
        if (mounted) toast(context, bi('No network – the photo stays on this phone and goes with the entry.', 'नेटवर्क नाही – फोटो फोनवर राहतो आणि entry सोबत जाईल.'));
        return;
      }
      if (!mounted || machine?.id != m.id) return;
      setState(() => sh.path = (r['path'] ?? '').toString());
      final dr = _draft, jpg = sh.jpg;
      if (dr != null && jpg != null && sh.path.isNotEmpty) dr.putPhoto(pk.key, jpg);
    } catch (e) {
      if (mounted) {
        setState(() {
          if (sh.path.isEmpty) {
            sh.jpg = null;
            sh.taken = null;
          }
        });
        toast(context, e is PhotoProblem ? e.message : errText(e), bad: true);
      }
    } finally {
      if (mounted) setState(() => sh.busy = false);
    }
  }

  /// (3.29.0) A machinery measured by KM and Hrs (not Debit Basis): its Hour meter photo is asked too (Mechanical update-139).
  bool _both(Machine m) => !m.debit && hasKm(m.dieselWay) && hasHr(m.dieselWay);

  /// What a photo of [kind] is read for: the dashboard – the KM (and the Hrs when the machinery has no Hour meter photo), the
  /// Hour meter photo – the Hrs; "Meter not working" – nothing.
  ({bool km, bool hr}) _want(String kind, Machine m) => switch (kind) {
        'hrs' => (km: false, hr: hasHr(way)),
        'dash' => (km: hasKm(way), hr: hasHr(way) && !_both(m)),
        _ => (km: false, hr: false),
      };

  /// This photo fills a box: the dashboard and the Hour meter (a reading), the dispenser (the litres).
  bool _reads(String kind, Machine m) {
    if (kind == 'pump') return true;
    if (m.debit || (kind != 'dash' && kind != 'hrs')) return false;
    final w = _want(kind, m);
    return w.km || w.hr;
  }

  LastReading? _last(Map? h, String key) {
    if (mch) return null;      // (3.148.0) a new meter: the old meter's last reading is no help
    final v = h?[key];
    final n = v is Map ? asNum(v['value']) : null;
    return n == null ? null : LastReading(n.toDouble(), '${v['date'] ?? ''}');
  }

  /// How one look of the live reading is understood (the rules of ocr_read.dart; sure = it fits the last reading / the three
  /// numbers of the display agreed).
  ScanRead Function(List<OcrLine>) _readerFor(String kind, Machine m, Map? h) {
    if (kind == 'pump') {
      return (lines) {
        final r = pumpFrom(lines);
        return ScanRead(r.litres, sure: r.sure, check: r.check);
      };
    }
    final w = _want(kind, m), lk = _last(h, 'lastKm'), lh = _last(h, 'lastHr'), d = date;
    return (lines) {
      final r = meterFrom(lines, wantKm: w.km, wantHr: w.hr, lastKm: lk, lastHr: lh, today: d);
      return ScanRead(w.km ? r.km : r.hr, sure: (w.km ? lk : lh) != null, check: r.check);
    };
  }

  Future<ScanOutcome?> _scan(PhotoKind pk, Machine m) async {
    final s = SessionScope.read(context);
    final h = pk.key == 'pump' ? null : (hist ?? await dieselHistoryOf(s, m.id, date));
    if (!mounted) return null;
    final pump = pk.key == 'pump', w = _want(pk.key, m);
    return scanPhoto(context,
        title: '${tr(pk.en)} – ${m.id}',
        hint: pump ? tr("Keep the dispenser's display – amount, litres, rate – inside the box.") : tr("Keep the meter's digits inside the box."),
        unit: pump ? 'L' : (w.km ? 'km' : 'hr'),
        read: _readerFor(pk.key, m, h),
        wide: pump);
  }

  Future<void> _aiRead(String kind, String no, Uint8List jpg) async {
    final s = SessionScope.read(context), tok = ++aiTok;
    setState(() => ai[kind] = {'wait': true});
    Map<String, dynamic> r;
    try {
      r = ((await s.api.call('getMeterReading', [{'kind': kind, 'data': await smallCopy(jpg), 'no': no, if (mch) 'fresh': true}])) as Map).cast<String, dynamic>();
    } catch (e) {
      r = {'error': errText(e)};
    }
    if (!mounted || machine?.id != no || tok < aiTok - 4) return;
    setState(() {
      if (r['off'] == true) {
        ai.remove(kind); // Lion is not set up on this site
        return;
      }
      _putRead(kind, r);
    });
  }

  /// A number read on a photo into its box – only an empty box or one filled the same way before (a typed number stays).
  void _fill(TextEditingController c, dynamic v) {
    final n = asNum(v);
    if (n == null) return;
    if (c.text.trim().isEmpty || aiPut.contains(c)) {
      c.text = fmtNum(n).replaceAll(',', '');
      aiPut.add(c);
    }
  }

  void _putRead(String kind, Map<String, dynamic> r) {
    ai[kind] = r;
    if (kind == 'dash') {
      if (hasKm(way)) _fill(km, r['km']);
      if (hasHr(way)) _fill(hr, r['hr']);
    } else if (kind == 'hrs') {
      if (hasHr(way)) _fill(hr, r['hr']); // (3.29.0) the Hour meter photo
    } else {
      _fill(qty, r['litres']);
      if (SessionScope.read(context).cardSite) _fill(amount, r['amount']);      // (3.45.0) the ₹ on the dispenser
    }
  }

  /* (3.28.0) THE PHONE READS THE PHOTO ITSELF (asked 20-10-2026: "app madhe ocr … google gemini api nahi ani te ocr khup fast
   * asawi"): the camera's own picture (without the band) → its text (ocr.dart) → the reading that fits the machinery's last one,
   * or the litres of the fill (ocr_read.dart). Nothing goes to the internet for it. */
  Future<void> _phoneRead(String kind, Machine m, TakenPhoto p) async {
    if (kind != 'pump' && !_reads(kind, m)) return; // "Meter not working": nothing to read
    final s = SessionScope.read(context), tok = ++aiTok;
    setState(() => ai[kind] = {'wait': true});
    Map<String, dynamic> r;
    try {
      // (3.30.0) a display's digits read again by their segments (the decimal point too)
      final lines = await sevenOnPhoto(await ocrLines(path: p.raw, jpg: p.jpg), path: p.raw, jpg: p.jpg);
      if (kind == 'dash' || kind == 'hrs') {
        final h = hist ?? await dieselHistoryOf(s, m.id, date);
        final w = _want(kind, m);
        final mr = meterFrom(lines, wantKm: w.km, wantHr: w.hr, lastKm: _last(h, 'lastKm'), lastHr: _last(h, 'lastHr'), today: date);
        r = {'km': mr.km, 'hr': mr.hr, 'check': mr.check};
      } else {
        final pr = pumpFrom(lines);
        r = {'litres': pr.litres, 'check': pr.check, 'amount': pr.amount};
      }
    } catch (e) {
      r = {'error': errText(e)};
    }
    if (!mounted || machine?.id != m.id || tok < aiTok - 4) return;
    setState(() => _putRead(kind, r));
  }

  /// (3.28.0) The bill copies just taken / chosen are read on the phone: Bill No., litres and rate into their boxes (only empty
  /// ones, or ones the phone filled before); the first copy that gives something is enough for each box.
  Future<void> _readBills(List<Uint8List> jpgs) async {
    if (!canOcr || jpgs.isEmpty || k.key != 'inward') return;
    final tok = ++billReadTok;
    setState(() => billRead = {'wait': true});
    var got = const BillRead();
    try {
      for (final j in jpgs) {
        final b = billFrom(await ocrLines(jpg: j));
        got = BillRead(billNo: got.billNo.isNotEmpty ? got.billNo : b.billNo, qty: got.qty ?? b.qty, rate: got.rate ?? b.rate, amount: got.amount ?? b.amount);
        if (got.billNo.isNotEmpty && got.qty != null && got.rate != null) break;
      }
    } catch (_) {/* nothing read: the boxes stay as they are */}
    if (!mounted || tok != billReadTok) return;
    setState(() {
      if (!got.any) {
        billRead = {'none': true};
        return;
      }
      billRead = {'no': got.billNo, 'qty': got.qty, 'rate': got.rate};
      if (got.billNo.isNotEmpty && (billNo.text.trim().isEmpty || aiPut.contains(billNo))) {
        billNo.text = got.billNo;
        aiPut.add(billNo);
      }
      _fill(qty, got.qty);
      _fill(rate, got.rate);
    });
  }

  /// The line under the bill copies: what the phone read on them.
  String get _billNote {
    final b = billRead;
    if (b == null) return '';
    if (b['wait'] == true) return 'Reading the bill…';
    if (b['none'] == true) return 'Nothing could be read on the bill photo – type the bill number, litres and rate.';
    final parts = [
      if ('${b['no'] ?? ''}'.isNotEmpty) 'Bill No. ${b['no']}',
      if (asNum(b['qty']) != null) '${fmtNum(asNum(b['qty']))} L',
      if (asNum(b['rate']) != null) '₹ ${fmtNum(asNum(b['rate']))} per litre',
    ];
    return 'Read on the bill: ${parts.join(' · ')} – check them; type over a box if it is wrong.';
  }

  // ---------- the bill copies of an inward (3.1.13, update-120) ----------
  /// (3.274.0, Mechanical update-396) a Fuel Transfer takes photos the same way
  bool get _billsHere => k.key == 'transfer' || k.key == 'inward' && ed?['open'] != true && ed?['extra'] != true;
  bool get _xfer => k.key == 'transfer';
  List<String> get _billPaths => [for (final b in bills) b.path];

  /// An edit: the copies the inward has.
  Future<void> _loadBills() async {
    final e = ed;
    if (e == null || !mounted) return;
    if ((asNum(e['ph']) ?? 0) <= 0) {
      setState(() => billMode = 'edit');
      return;
    }
    final s = SessionScope.read(context), tok = ++billTok;
    setState(() => billMode = 'loading');
    try {
      final r = (await s.api.call(_xfer ? 'getTransferPhotos' : 'getInwardPhotos', [editId]) as Map).cast<String, dynamic>();
      if (!mounted || tok != billTok) return;
      setState(() {
        bills
          ..clear()
          ..addAll([for (final x in (r['photos'] as List? ?? [])) if (x is Map && '${x['p'] ?? ''}'.isNotEmpty) _Bill(url: '${x['url'] ?? ''}', path: '${x['p']}')]);
        billMode = 'edit';
      });
    } catch (x) {
      if (!mounted || tok != billTok) return;
      setState(() => billMode = 'fail');
      toast(context, tr(errText(x)), bad: true);
    }
  }

  /// The camera (one) or the gallery (several at once) → each sent at once, one after another; one that cannot be sent is
  /// taken out again (and said why).
  Future<void> _addBills(bool camera) async {
    if (billPicking || !(billMode == 'new' || billMode == 'edit')) return;
    final s = SessionScope.read(context), room = kBillMax - bills.length;
    if (room < 1) return;
    setState(() => billPicking = true);
    var jpgs = <Uint8List>[];
    try {
      jpgs = await pickBills(camera: camera, room: room, title: _xfer ? 'Transfer photo' : 'Bill copy');
    } catch (x) {
      if (mounted) toast(context, x is PhotoProblem ? tr(x.message) : tr(errText(x)), bad: true);
    } finally {
      if (mounted) setState(() => billPicking = false);
    }
    if (!mounted || jpgs.isEmpty) return;
    final tok = billTok, items = [for (final j in jpgs) _Bill(jpg: j)];
    setState(() => bills.addAll(items));
    if (!_xfer) _readBills(jpgs); // (3.28.0) read on the phone while they are being sent
    for (final b in items) {
      if (!mounted || tok != billTok) return;
      try {
        final r = (await s.api.call(_xfer ? 'transferPhoto' : 'inwardPhoto', [{'data': 'data:image/jpeg;base64,${base64Encode(b.jpg!)}'}], true) as Map);
        if (!mounted || tok != billTok || !bills.contains(b)) continue;
        final path = '${r['path'] ?? ''}';
        setState(() {
          if (path.isEmpty) {
            bills.remove(b);
          } else {
            b.path = path;
            billChanged = true;
          }
        });
      } catch (x) {
        if (!mounted || tok != billTok) return;
        setState(() => bills.remove(b));
        toast(context, tr(errText(x)), bad: true);
      }
    }
  }

  void _billsReset() {
    billTok++;
    billReadTok++;
    billRead = null;
    bills.clear();
    billChanged = false;
    billMode = 'new';
  }

  void _billBig(_Bill b) => popDialog<void>(
        context: context,
        builder: (c) => Dialog(
          insetPadding: const EdgeInsets.all(12),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            InteractiveViewer(maxScale: 5, child: b.jpg != null ? Image.memory(b.jpg!) : Image.network(b.url, errorBuilder: (_, __, ___) => const Padding(padding: EdgeInsets.all(40), child: Icon(Icons.receipt_long_outlined, size: 60, color: C.faint)))),
            Positioned(right: 4, top: 4, child: IconButton.filled(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded))),
          ]),
        ),
      );

  Widget _billTile(int i, _Bill b) => Container(
        key: Key('bill-$i'),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: b.busy ? C.line : C.green, width: 1.5)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14.5),
          child: Stack(fit: StackFit.expand, children: [
            GestureDetector(
              onTap: () => _billBig(b),
              child: b.jpg != null
                  ? Image.memory(b.jpg!, fit: BoxFit.cover, gaplessPlayback: true)
                  : Image.network(b.url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: C.bg, child: Center(child: Icon(Icons.receipt_long_outlined, size: 34, color: C.faint)))),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: Container(color: const Color(0xAA000000), padding: const EdgeInsets.symmetric(vertical: 3), child: Text('${_xfer ? 'Photo' : 'Bill copy'} ${i + 1}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)))),
            if (b.busy) const ColoredBox(color: Color(0x66FFFFFF), child: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3)))),
            if (!b.busy) const Positioned(right: 6, top: 6, child: CircleAvatar(radius: 11, backgroundColor: C.brand, child: Icon(Icons.check_rounded, size: 15, color: Colors.white))),
            if (!b.busy)
              Positioned(
                left: 2,
                top: 2,
                child: IconButton(
                  key: Key('bill-x-$i'),
                  tooltip: tr(_xfer ? 'Take this photo out' : 'Take this copy out'),
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(backgroundColor: const Color(0xC80A112C), foregroundColor: Colors.white, minimumSize: const Size(30, 30), padding: EdgeInsets.zero),
                  onPressed: () => setState(() {
                    bills.remove(b);
                    billChanged = true;
                  }),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ),
          ]),
        ),
      );

  Widget _billAdd(bool camera) => Press(
        key: Key(camera ? 'bill-camera' : 'bill-gallery'),
        onTap: billPicking ? null : () => _addBills(camera),
        radius: 16,
        shadow: false,
        border: C.track,
        padding: const EdgeInsets.all(8),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(camera ? Icons.photo_camera_outlined : Icons.photo_library_outlined, size: 30, color: C.blue),
          const SizedBox(height: 6),
          Text(camera ? 'Take photo' : 'Choose photos', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text(camera ? 'camera' : 'several at once', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: C.muted)),
        ]),
      );

  Widget _bills() {
    final add = (billMode == 'new' || billMode == 'edit') && bills.length < kBillMax;
    Widget note(String t) => Container(alignment: Alignment.center, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)), child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: C.muted)));
    return GridView.count(
      key: const Key('bills'),
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: .74, // (UI V3) room for its two lines
      children: [
        for (var i = 0; i < bills.length; i++) _billTile(i, bills[i]),
        if (billMode == 'loading') note(_xfer ? 'Loading the photos' : 'Loading the bill copies'),
        if (billMode == 'fail') note(_xfer ? 'The photos could not be loaded – they stay as they are. Press Edit again to change them.' : 'The bill copies could not be loaded – they stay as they are. Press Edit again to change them.'),
        if (add && !onComputer) _billAdd(true), // (3.19.0) a computer: the files only
        if (add) _billAdd(false),
      ],
    );
  }

  /// The line under the photos: what the AI read, what to check, what it is still reading (as the web).
  String get _aiNote {
    final d = ai['dash'], p = ai['pump'], put = <String>[], warn = <String>[], waiting = <String>[];
    if (d != null) {
      if (d['wait'] == true) {
        waiting.add('the meter');
      } else if (d['error'] != null) {
        warn.add('the meter could not be read now – type the reading');
      } else {
        if (asNum(d['km']) != null) put.add('${fmtNum(asNum(d['km']))} km');
        if (asNum(d['hr']) != null) put.add('${fmtNum(asNum(d['hr']))} hr');
        if ('${d['check'] ?? ''}'.isNotEmpty) warn.add('reading ${d['check']}');
        if (asNum(d['km']) == null && asNum(d['hr']) == null) warn.add('the meter could not be read clearly – type the reading (or take the dashboard photo again, closer)');
      }
    }
    final hm = ai['hrs']; // (3.29.0) the Hour meter photo
    if (hm != null) {
      if (hm['wait'] == true) {
        waiting.add('the hour meter');
      } else if (hm['error'] != null) {
        warn.add('the hour meter could not be read now – type the hours');
      } else {
        if (asNum(hm['hr']) != null) put.add('${fmtNum(asNum(hm['hr']))} hr');
        if ('${hm['check'] ?? ''}'.isNotEmpty) warn.add('reading ${hm['check']}');
        if (asNum(hm['hr']) == null) warn.add('the hour meter could not be read clearly – type the hours (or take the hour meter photo again, closer)');
      }
    }
    if (p != null) {
      if (p['wait'] == true) {
        waiting.add('the litres');
      } else if (p['error'] != null) {
        warn.add('the litres could not be read now – type the litres');
      } else {
        if (asNum(p['litres']) != null) put.add('${fmtNum(asNum(p['litres']))} L');
        if (SessionScope.read(context).cardSite && asNum(p['amount']) != null) put.add('₹ ${fmtNum(asNum(p['amount']))}');      // (3.45.0)
        if ('${p['check'] ?? ''}'.isNotEmpty) warn.add('litres: ${p['check']}');
        if (asNum(p['litres']) == null) warn.add('the litres could not be read clearly – type the litres');
      }
    }
    return [
      if (put.isNotEmpty) 'Read on the photos: ${put.join(' · ')} – check with the photos; type over it if it is wrong.',
      if (warn.isNotEmpty) 'Check: ${warn.join('; ')}.',
      if (waiting.isNotEmpty) 'Reading ${waiting.join(' and ')} on the photo…',
    ].join(' ');
  }

  bool get _photoSending => shots.values.any((x) => x.busy) || others.any((x) => x.busy);
  List<Map<String, String>> get _photoList => [
        for (final pk in kPhotoKinds) if ((shots[pk.key]?.path ?? '').isNotEmpty) {'k': pk.key, 'p': shots[pk.key]!.path},
        for (final o in others) if (o.path.isNotEmpty) {'k': 'oth', 'p': o.path},      // (3.129.0) the Other photos
      ];

  // ---------- save ----------
  Map<String, dynamic> _data() => switch (k.key) {
        'issue' => {
            'date': date, 'shift': shift, 'no': machine?.id ?? '', 'qty': asNum(qty.text) ?? '', 'kmReading': hasKm(way) ? (asNum(km.text) ?? '') : '', 'hrReading': hasHr(way) ? (asNum(hr.text) ?? '') : '',
            'driver': driver.text.trim(), 'remark': remark.text.trim(), 'source': source, 'force': false, 'mode': way,
            if (mch && (hasKm(way) || hasHr(way)) && !(machine?.debit ?? false)) 'meterChanged': true,      // (3.148.0) only when ticked: an untouched entry is sent as before
            if (_photoList.isNotEmpty && ed == null) 'photos': _photoList,
            if (SessionScope.read(context).cardSite) ...{'amount': asNum(amount.text) ?? '', 'rate': asNum(rate.text) ?? ''},      // (3.45.0) its ₹
            if (tcDue != null && ed == null) 'tc': {'physical': asNum(tcPh.text) ?? '', 'reason': tcRs.text.trim()},      // (3.76.0, update-203)
          },
        'inward' => {
            'date': date, 'location': source, 'pump': pump.text.trim(), 'qty': asNum(qty.text) ?? '', 'rate': asNum(rate.text) ?? '', 'billNo': billNo.text.trim(), 'billDate': billDate,
            if (_billsHere && billsForSave(isEdit: ed != null, mode: billMode, changed: billChanged, paths: _billPaths) != null) 'photos': billsForSave(isEdit: ed != null, mode: billMode, changed: billChanged, paths: _billPaths),
          },
        _ => {
            'date': date, 'shift': shift, 'from': from, 'to': to, 'qty': asNum(qty.text) ?? '', 'remark': remark.text.trim(),
            if (_xfer && billsForSave(isEdit: ed != null, mode: billMode, changed: billChanged, paths: _billPaths) != null) 'photos': billsForSave(isEdit: ed != null, mode: billMode, changed: billChanged, paths: _billPaths),
          },
      };

  String? _check() {
    if (issue && machine == null) return 'Pick the machinery.';
    if (issue && machine != null && !machine!.debit && machine!.dieselWay.isNotEmpty && way.isEmpty) way = machine!.dieselWay;
    if (k.key == 'inward' && pump.text.trim().isEmpty) return 'Enter the Pump Name.';
    if (k.key == 'transfer' && from == to) return 'From and To cannot be the same.';
    // (3.44.0, update-163) a fill only from a place of its fuel; a transfer only within one fuel (the server says the same)
    final s = SessionScope.read(context);
    if (issue && s.fuelProblem(machine, source).isNotEmpty) return s.fuelProblem(machine, source);
    if (k.key == 'transfer' && s.placeFuel(from) != s.placeFuel(to)) return 'A transfer goes only between places of the same fuel: $from holds ${s.placeFuel(from)}, $to holds ${s.placeFuel(to)}.';
    if (!((asNum(qty.text) ?? 0) > 0)) return _unit == 'kg' ? 'Enter the kg.' : 'Enter the litres.';
    if (issue && s.cardSite && !((asNum(amount.text) ?? 0) > 0)) return 'Enter the Amount (₹) of this fill.';      // (3.45.0)
    if (_ho) {      // (3.129.0) the HO fill in steps: Card or Cash picked, the three photos taken
      final pay = _payProblem(s), ph = _photoProblem();
      if (pay.isNotEmpty) return pay;
      if (ph.isNotEmpty) return ph;
    }
    if (issue && tcDue != null && ed == null && asNum(tcPh.text) == null) return 'Tank check due: type the diesel found in the tank before filling.';      // (3.76.0, update-203)
    // (3.85.0, Mechanical update-211) more than the stock: the server says so and the app asks "keep it as stock short?" – no stop here
    return null;
  }

  Future<void> _save({bool force = false}) async {
    final s = SessionScope.read(context);
    final bad = _check();
    if (bad != null) {
      setState(() => err = bad);
      HapticFeedback.mediumImpact();
      return;
    }
    if (_photoSending) {
      toast(context, 'A photo is still being sent – wait a moment, then save.', bad: true);
      return;
    }
    if (bills.any((b) => b.busy)) {
      toast(context, tr(_xfer ? 'Wait until every photo shows ✓, then save.' : 'Wait until every bill copy shows ✓, then save.'), bad: true);      // (3.1.13)
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      err = '';
    });
    Map<String, dynamic>? sentD;
    final fx = widget.fix;
    try {
      final d = _data();
      if (force) d['force'] = true;
      // (Mechanical update-145; update-156: Inward and Transfer too) the version it had when it was opened – changed by someone else since → refused
      if (ed != null && '${ed!['ver'] ?? ''}'.isNotEmpty) d['ver'] = '${ed!['ver']}';
      sentD = d;
      // (3.22.0) correcting a returned entry: what he corrected (asked once), then Mechanical's editFlow
      final note = fx == null ? '' : await askFixNote(context, fx);
      if (!mounted) return;
      if (note == null) {
        setState(() => busy = false);
        return;
      }
      // (3.85.0) NO NETWORK: kept on this phone at once (no question) – sent by itself when the network is back
      if (_keepable && s.offline) {
        await _keepNow(s, d, s.api.newRid());
        return;
      }
      // …the network is back: the photos that stayed on the phone go first
      if (_keepable && (shots.values.any((x) => x.onPhone) || others.any((x) => x.onPhone))) {
        if (!await _photosNow(s)) {
          await _keepNow(s, d, s.api.newRid());
          return;
        }
        if (_photoList.isNotEmpty) d['photos'] = _photoList;
      }
      final r = (fx != null ? await s.editFlow(fx.id, note, [d]) : await (ed == null ? s.api.call(k.save, [d], true) : s.api.call(_updateOf(k.key), [editId, d], true)) as Map).cast<String, dynamic>();
      if (!mounted) return;
      if (r['warning'] != null) {
        setState(() => busy = false);
        if (fx != null) {      // (3.22.1, Mechanical update-131) for approval: corrected first – no "anyway"
          setState(() => err = r['warning'].toString().replaceFirst(RegExp(r'\s*Save anyway\?\s*$'), ''));
          return;
        }
        if (await ask(context, 'Please check the reading', r['warning'].toString(), yes: 'Save anyway')) await _save(force: true);
        return;
      }
      if (fx != null) {
        if (r['ok'] != true) {
          setState(() {
            busy = false;
            err = [for (final x in fixNotes(r['errors'], false)) '${x.$1 > 0 ? 'Row ${x.$1}: ' : ''}${x.$2}', if ('${r['error'] ?? ''}'.isNotEmpty) '${r['error']}'].join('\n');
          });
          return;
        }
        HapticFeedback.lightImpact();
        toast(context, tr(fixDoneWords(r)));
        Navigator.pop(context, r);
        return;
      }
      if (r['stock'] != null) s.setStock(r['stock']);
      if (issue && driver.text.trim().isNotEmpty && !s.drivers.contains(driver.text.trim())) s.drivers.add(driver.text.trim());
      if (issue && machine != null) _remember(s, machine!);      // (3.97.0, design 6) for the next one
      if (issue) _rememberCard(s);      // (3.129.0) the card on top next time
      savedOne = true;
      _draft?.clear();
      draftAt = '';
      HapticFeedback.lightImpact();
      if (ed != null) {
        if (mounted) {
          toast(context, bi(tr('${k.en} $editId updated.'), 'बदल जतन झाला.'));
          Navigator.pop(context, true);
        }
        return;
      }
      await _savedSheet(r['id']?.toString() ?? '', d);
      if (!mounted) return;
      setState(() {
        busy = false;
        machine = null;
        way = '';
        shots.clear();
        ai.clear();
        aiPut.clear();
        _billsReset();
        _hoReset();
        for (final c in [qty, km, hr, remark, rate, billNo, amount, tcPh, tcRs]) {
          c.clear();
        }
        tcDue = null;
      });
      _balance();
    } catch (e) {
      // (3.1.7) no network: a NEW entry is kept on the phone and sent by itself later (with the same save number) – (3.85.0) without a
      // question, with its photos
      if (mounted && _keepable && sentD != null && e is ApiError && e.noConnection && e.rid.isNotEmpty) {
        await _keepNow(s, sentD, e.rid);
        return;
      }
      if (mounted && isSent(e)) {
        // (update-114) sent for verification: nothing saved yet; the form is emptied for the next entry (an edit is closed)
        HapticFeedback.lightImpact();
        _draft?.clear();
        draftAt = '';
        if (ed != null) {
          toast(context, errText(e));
          Navigator.pop(context, false);
          return;
        }
        setState(() {
          busy = false;
          err = errText(e);
          machine = null;
          way = '';
          shots.clear();
          ai.clear();
          aiPut.clear();
          _billsReset();
          _hoReset();
          for (final c in [qty, km, hr, remark, rate, billNo]) {
            c.clear();
          }
        });
        return;
      }
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  /// (3.85.0) a new Diesel Issue / Inward / Transfer: kept on this phone when there is no network
  bool get _keepable => ed == null && widget.fix == null && const ['issue', 'inward', 'transfer'].contains(k.key);

  /// (3.85.0) kept on this phone – its photos with it (sent again with it: the server remembers a photo only 6 hours)
  Future<void> _keepNow(Session s, Map<String, dynamic> d, String rid) async {
    final m0 = machine, local = <Map<String, dynamic>>[], paths = <Map<String, String>>[];
    for (final pk in kPhotoKinds) {
      final sh = shots[pk.key], t = sh?.taken;
      if (sh == null || sh.jpg == null) continue;
      if (t != null) {
        local.add({'kind': pk.key, 'jpg': sh.jpg, 'lat': t.spot.lat, 'lng': t.spot.lng, 'acc': t.spot.acc, 'at': t.at.toUtc().toIso8601String(), 'no': m0?.id ?? ''});
      } else if (sh.path.isNotEmpty) {
        paths.add({'k': pk.key, 'p': sh.path});
      }
    }
    for (final o in others) {      // (3.129.0) the Other photos
      final t = o.taken;
      if (o.jpg == null) continue;
      if (t != null) {
        local.add({'kind': 'oth', 'jpg': o.jpg, 'lat': t.spot.lat, 'lng': t.spot.lng, 'acc': t.spot.acc, 'at': t.at.toUtc().toIso8601String(), 'no': m0?.id ?? ''});
      } else if (o.path.isNotEmpty) {
        paths.add({'k': 'oth', 'p': o.path});
      }
    }
    final d2 = {...d}..remove('photos');
    if (paths.isNotEmpty) d2['photos'] = paths;
    if (issue) _rememberCard(s);      // (3.129.0)
    _draft?.clear();
    draftAt = '';
    await s.keepEntry(k.save, [d2], rid, '${tr(k.en)} · ${showDate(date)}${m0 != null ? ' · ${m0.id}' : ''} · ${qty.text.trim()} ${_unit == 'kg' ? 'kg' : 'L'}', photos: local);
    if (!mounted) return;
    final lost = bills.isNotEmpty; // (3.274.0) the pictures themselves are not kept on the phone – said, never lost in silence
    HapticFeedback.lightImpact();
    setState(() {
      busy = false;
      err = lost ? '${Api.keptMsg} ${tr('Its photos are not with it – add them by "Change" after it is saved.')}' : Api.keptMsg;
      machine = null;
      way = '';
      shots.clear();
      ai.clear();
      aiPut.clear();
      _billsReset();
      _hoReset();
      for (final c in [qty, km, hr, remark, rate, billNo, amount, tcPh, tcRs]) {
        c.clear();
      }
      tcDue = null;
    });
    _balance();
  }

  /// (3.85.0) the photos that stayed on the phone, sent now; false = still no network
  Future<bool> _photosNow(Session s) async {
    for (final pk in kPhotoKinds) {
      final sh = shots[pk.key], t = sh?.taken, m = machine;
      if (sh == null || !sh.onPhone || t == null || m == null) continue;
      setState(() => sh.busy = true);
      try {
        final r = await s.api.call('dieselPhoto', [{'kind': pk.key, 'data': t.dataUrl, 'lat': t.spot.lat, 'lng': t.spot.lng, 'acc': t.spot.acc, 'at': t.at.toUtc().toIso8601String(), 'no': m.id}], true);
        if (r is Map && mounted) setState(() => sh.path = '${r['path'] ?? ''}');
      } on ApiError catch (e) {
        if (e.noConnection) return false;
        rethrow;
      } finally {
        if (mounted) setState(() => sh.busy = false);
      }
    }
    for (final o in [...others]) {      // (3.129.0) the Other photos
      final t = o.taken, m = machine;
      if (!o.onPhone || t == null || m == null) continue;
      setState(() => o.busy = true);
      try {
        final r = await s.api.call('dieselPhoto', [{'kind': 'oth', 'data': t.dataUrl, 'lat': t.spot.lat, 'lng': t.spot.lng, 'acc': t.spot.acc, 'at': t.at.toUtc().toIso8601String(), 'no': m.id}], true);
        if (r is Map && mounted) setState(() => o.path = '${r['path'] ?? ''}');
      } on ApiError catch (e) {
        if (e.noConnection) return false;
        rethrow;
      } finally {
        if (mounted) setState(() => o.busy = false);
      }
    }
    return true;
  }

  /// (3.85.0, Mechanical update-211) the stock line of an issue: the server's figure is less what waits (verification, stock short)
  /// and less what this phone keeps; with no network – the figure this phone knows
  String _stockLine(Session s, num? q, num? avail) {
    // (Mechanical update-365) nobody stocks CNG – the pump fills the vehicle: the server keeps no stock of a CNG place
    if (_unit == 'kg') return bi('CNG is filled straight from the pump – no stock of it is kept.', 'CNG pump वरून थेट भरला जातो – त्याचा stock ठेवला जात नाही.');
    final u = _unit == 'kg' ? 'kg' : 'L', phone = s.keptAt(source);
    if (bal == null) {
      final here = (s.stockByLoc[source] ?? 0) - phone;
      return bi('No network – stock at $source as this phone knows it: ${fmtNum(here)} $u${q != null && q > 0 ? ' → after this issue ${fmtNum(here - q)} $u' : ''}. The entry is kept on this phone and checked when it is sent.',
          'नेटवर्क नाही – $source चा stock (फोनला माहीत असलेला): ${fmtNum(here)} $u. Entry फोनवर ठेवली जाते आणि पाठवताना तपासली जाते.');
    }
    final b0 = (asNum(bal!['balance']) ?? 0) - phone, a0 = avail == null ? null : avail - phone;
    final h = (bal!['held'] as Map?) ?? const {}, w = asNum(h['wait']) ?? 0, k0 = asNum(h['short']) ?? 0;
    final held = [if (w > 0) '${fmtNum(w)} $u waiting for verification', if (k0 > 0) '${fmtNum(k0)} $u stock short', if (phone > 0) '${fmtNum(phone)} $u on this phone'].join(', ');
    final main = q == null || q == 0
        ? 'Stock at $source on ${showDate(date)} ($shift): ${fmtNum(b0)} $u'
        : (q > (a0 ?? double.infinity) ? 'Not enough stock at $source: you can issue up to ${fmtNum(a0 != null && a0 < 0 ? 0 : a0)} $u – more is not saved.' : 'Stock after this issue: ${fmtNum(b0 - q)} $u');
    return held.isEmpty ? main : '$main ($held – already taken out)';
  }

  Future<void> _savedSheet(String id, Map<String, dynamic> d) => showSheet<void>(
        context: context,
        showDragHandle: false,
        builder: (c) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (_, v, ch) => Transform.scale(scale: v, child: ch),
              child: Container(width: 76, height: 76, decoration: BoxDecoration(color: fillOf(k.soft), shape: BoxShape.circle), child: Icon(Icons.check_rounded, color: k.color, size: 46)),
            ),
            const SizedBox(height: 14),
            TwoLang('${k.en} saved', 'नोंद झाली', size: 21, weight: FontWeight.w600, align: CrossAxisAlignment.center),
            const SizedBox(height: 10),
            Text([id, if ((d['no'] ?? '').toString().isNotEmpty) d['no'].toString(), '${fmtNum(asNum(d['qty']))} ${_unit == 'kg' ? 'kg' : 'L'}', if (asNum(d['amount']) != null) '₹ ${fmtNum(asNum(d['amount']))} · ${d['source']}', showDate(d['date']?.toString())].where((e) => e.isNotEmpty).join('  ·  '), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: C.muted)),
            if ((d['photos'] as List?)?.isNotEmpty == true)
              Padding(padding: const EdgeInsets.only(top: 6), child: Text(issue ? (_ho ? 'Photos: ${(d['photos'] as List).length}' : 'Photos: ${(d['photos'] as List).length} of 4') : '${tr(_xfer ? 'Photos' : 'Bill copy')}: ${(d['photos'] as List).length}', style: const TextStyle(color: C.muted))),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(c);
                    Navigator.pop(context, true);
                  },
                  child: const Text('Done'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: fillOf(k.color), minimumSize: const Size.fromHeight(52)), onPressed: () => Navigator.pop(c), child: const Text('One more'))),
            ]),
          ]),
        ),
      );

  // ---------- the pieces of the form ----------
  Widget _label(String en, [String mr = '']) => Padding(
        padding: const EdgeInsets.only(top: Sp.block, bottom: Sp.label, left: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Flexible(child: Text(en, mr: mr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.ink))),
          if (mr.isNotEmpty) MrLine('  $mr', style: const TextStyle(fontFamily: 'NotoDeva', fontSize: 13, color: C.muted)),
        ]),
      );

  Widget _chips<T>(List<(T, String)> items, T? value, ValueChanged<T> onPick, {Color? color, bool dense = false}) {
    final chips = [
        for (final it in items)
          ChoiceChip(
            label: Text(it.$2),
            selected: it.$1 == value,
            onSelected: (_) => onPick(it.$1),
            showCheckmark: false,
            labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: it.$1 == value ? Colors.white : C.ink),
            selectedColor: C.brand,
            backgroundColor: C.card,
            side: BorderSide(color: it.$1 == value ? (color ?? k.color) : C.line),
            shape: const StadiumBorder(),
            padding: EdgeInsets.symmetric(horizontal: dense ? 4 : 10, vertical: dense ? 6 : 8),
          ),
      ];
    // (3.106.0) dense: beside the date, in one line whatever happens
    if (dense) return Row(mainAxisSize: MainAxisSize.min, children: [for (final (i, c) in chips.indexed) ...[if (i > 0) const SizedBox(width: 6), c]]);
    return Wrap(spacing: Sp.chips, runSpacing: 4, children: chips);
  }

  /// (3.106.0, asked 12-11-2026: "date ani shift he pn nit dakhaw") the date and the shift side by side – one line less to scroll.
  /// With big letters or on a very narrow screen: one under the other, as before.
  Widget _dateShift() {
    Widget shiftChips({bool dense = false}) => _chips<String>(const [('Day', 'Day'), ('Night', 'Night')], shift, (v) {
          setState(() => shift = v);
          _balance();
        }, dense: dense);
    if (k.key == 'inward') return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_label('Date', 'तारीख'), _dateBox()]);
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.1) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_label('Date', 'तारीख'), _dateBox(), _label('Shift', 'पाळी'), shiftChips()]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_label('Date', 'तारीख'), _dateBox(tight: true)])),
        const SizedBox(width: 10),
        // (its own width: the label's line needs a width to lay itself out in)
        IntrinsicWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_label('Shift', 'पाळी'), SizedBox(height: 52, child: Align(alignment: Alignment.centerLeft, child: shiftChips(dense: true)))])),
      ]);
    });
  }

  Widget _box({required Widget child, VoidCallback? onTap}) => Press(onTap: onTap, radius: 18, shadow: false, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), child: child);

  /// [tight] (3.106.0): beside the shift – less air, the date made a little smaller when it would not fit
  Widget _dateBox({bool tight = false}) => Press(
        onTap: _pickDate,
        radius: 18,
        shadow: false,
        padding: EdgeInsets.symmetric(horizontal: tight ? 12 : 16, vertical: 14),
        child: Row(children: [
          Icon(Icons.calendar_month_outlined, color: C.green, size: tight ? 20 : 24),
          SizedBox(width: tight ? 8 : 12),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(showDate(date), maxLines: 1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)))),
          if (date == SessionScope.read(context).today) ...[const SizedBox(width: 6), const Pill('Today')],
        ]),
      );

  /// (3.45.0, Mechanical update-164) a fill at a site on fuel cards: the Amount (₹), the Rate (or Amount ÷ Qty) and the card's balance
  /// before and after it – red when short (the fill is still saved: the fuel is already in the car); Cash: no card changes
  List<Widget> _cardPart(Session s, num? q) {
    final c = s.card(source), a = asNum(amount.text);
    num base = c?.balance ?? 0;
    if (c != null && ed != null && '${ed!['source']}'.toUpperCase() == c.name.toUpperCase() && (c.openDate.isEmpty || '${ed!['date']}'.compareTo(c.openDate) >= 0)) base += asNum(ed!['amount']) ?? 0;
    final after = base - (a ?? 0);
    return [
      _label('Amount (₹)', 'रक्कम (₹)'),
      TextField(
          key: const Key('d-amount'),
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          onChanged: (_) => setState(() => aiPut.remove(amount)),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          decoration: InputDecoration(hintText: '0.00', prefixText: '₹ ', fillColor: aiPut.contains(amount) ? C.blueSoft : C.card, helperText: aiPut.contains(amount) ? tr('Read from the dispenser photo – check it') : null)),
      _label(_unit == 'kg' ? 'Rate (₹ per kg)' : 'Rate (₹ per litre)', 'दर'),
      TextField(
          key: const Key('d-rate'),
          controller: rate,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => setState(() {
                final r0 = asNum(v);
                if (r0 != null && (q ?? 0) > 0 && (amount.text.isEmpty || aiPut.contains(amount))) amount.text = fmtNum(r0 * q!).replaceAll(',', '');
              }),
          decoration: InputDecoration(hintText: (q ?? 0) > 0 && (a ?? 0) > 0 ? 'Amount ÷ Qty = ${fmtNum(a! / q!)}' : tr('Optional'), prefixText: '₹ ')),
      if (source == kCash) const InfoLine('Paid in Cash – no card balance changes.', icon: Icons.payments_outlined)
      else if (c != null)
        InfoLine(a == null ? 'Card ${c.name} – balance now ₹ ${fmtNum(base)}' : 'Card ${c.name} – balance now ₹ ${fmtNum(base)} → after this fill ₹ ${fmtNum(after)}${after < 0 ? ' – not enough on the card (the fill is still saved)' : ''}',
            bad: a != null && after < 0, icon: Icons.credit_card_outlined),
    ];
  }

  /// The Driver / Operator box: the names typed before are offered; (3.14.0) the last fill's driver put in by itself
  Widget _driverBox(Session s) => Autocomplete<String>(
        key: ValueKey('drv-$driverGen'), // (3.14.0) made again with the last fill's driver in it
        initialValue: TextEditingValue(text: driver.text),
        optionsBuilder: (v) => v.text.isEmpty ? const Iterable<String>.empty() : s.drivers.where((d) => d.toLowerCase().contains(v.text.toLowerCase())).take(8),
        onSelected: (v) {
          driver.text = v;
          driverAuto = false;
        },
        fieldViewBuilder: (c, ctl, f, sub) => TextField(
            key: const Key('d-driver'),
            controller: ctl,
            focusNode: f,
            onChanged: (v) {
              driver.text = v;
              driverAuto = false;
            },
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(hintText: tr('Name (optional)'), prefixIcon: Icon(Icons.person_outlined))),
      );

  /// (3.44.0) the unit of what is typed: kg for CNG, litres for the others
  String get _unit {
    final s = SessionScope.read(context);
    if (issue && s.cardSite) return fuelUnit(machine == null || machine!.fuel == 'Electric' ? 'Diesel' : machine!.fuel);      // (3.45.0) the car's fuel
    return s.placeUnit(k.key == 'transfer' ? from : source);
  }

  Widget _qtyField() => Container(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
        decoration: BoxDecoration(color: aiPut.contains(qty) ? C.blueSoft : C.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: aiPut.contains(qty) ? C.blue : C.line)),
        child: Row(children: [
          Pic(k.pic, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              key: const Key('d-qty'),
              controller: qty,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
              onChanged: (_) => setState(() => aiPut.remove(qty)),
              decoration: const InputDecoration(hintText: '0', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.symmetric(vertical: 10)),
            ),
          ),
          Text(_unit == 'kg' ? 'kg' : 'Litre', style: const TextStyle(fontSize: 16, color: C.muted, fontWeight: FontWeight.w600)),
        ]),
      );

  /// (3.97.0, his design 6) the machinery saved last on this phone – a chip each (on the site that day); a tap picks it as the list does
  Widget _recentRow(Session s) {
    final l = [
      for (final id in recent)
        if (s.machines.where((x) => x.id == id && x.onSite(date)).firstOrNull case final x?) x,
    ].take(5).toList();
    if (l.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SingleChildScrollView(
        key: const Key('d-recent'),
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final x in l)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: Key('d-recent-${x.id}'),
                avatar: Pic(picOfType(x.type), size: 20),
                // (a RichText: the machinery's name stays once as a "text" of the form – the box below shows the one picked)
                label: RichText(textScaler: MediaQuery.textScalerOf(context), text: TextSpan(text: x.id, style: DefaultTextStyle.of(context).style.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: C.ink))),
                selected: machine?.id == x.id,
                showCheckmark: false,
                selectedColor: C.brand,
                side: BorderSide(color: machine?.id == x.id ? C.brandInk : C.track, width: machine?.id == x.id ? 1.6 : 1),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  _useMachine(x);
                },
              ),
            ),
        ]),
      ),
    );
  }

  Widget _machineBox() {
    final m = machine;
    return _box(
      onTap: _pickMachine,
      child: Row(children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(color: C.greenSoft, borderRadius: BorderRadius.circular(16)),
          alignment: Alignment.center,
          child: m == null ? const Icon(Icons.search_rounded, color: C.green, size: 28) : Pic(picOfType(m.type), size: 42),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: m == null
              ? const TwoLang('Pick the machinery', 'यंत्र निवडा', color: C.muted)
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.id, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  Text([if (m.name.isNotEmpty && m.name != m.id) m.name, m.type, m.owner].where((e) => e.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 14)),
                ]),
        ),
        const Icon(Icons.unfold_more_rounded, color: C.muted),
      ]),
    );
  }

  /// (3.106.0) the photos of a Diesel Issue are taken here: a new entry by a person who may enter (as before)
  bool get _shots => issue && ed == null && SessionScope.read(context).canEdit('Diesel Issue');

  /// Is this photo asked for this entry (as before: the Hour meter only for KM + Hrs, the register not at a site on fuel cards,
  /// the pump's bill only there)
  bool _asked(PhotoKind pk) {
    final card = SessionScope.read(context).cardSite;
    return (pk.key != 'hrs' || (machine != null && _both(machine!))) && !(pk.key == 'reg' && card) && !(pk.key == 'bill' && !card) && pk.key != 'slip';      // (3.129.0) the slip: only the HO fill in steps
  }

  /// The photos that stand beside no box: every asked one but the dispenser's – and the dashboard's / the Hour meter's when
  /// their reading box is there ("Meter not working": no box, so they stand here).
  List<PhotoKind> _loose(Machine? m) {
    final dashBox = m != null && (hasKm(way) || hasHr(way)), hrsBox = m != null && hasHr(way) && _both(m);
    return [for (final pk in kPhotoKinds) if (_asked(pk) && pk.key != 'pump' && !(pk.key == 'dash' && dashBox) && !(pk.key == 'hrs' && hrsBox)) pk];
  }

  /// A box with its photo on its left ([pk] null: the box alone).
  Widget _beside(PhotoKind? pk, Widget box) => pk == null ? box : Row(children: [_shotTile(pk), const SizedBox(width: 10), Expanded(child: box)]);

  /// One photo, small: a tap takes it (again). Its picture when taken; a tick when it is sent, a turning ring while it goes.
  Widget _shotTile(PhotoKind pk, {bool wide = false}) {
    final sh = shots[pk.key];
    final done = sh != null && sh.path.isNotEmpty && sh.jpg != null, here = sh != null && sh.onPhone && !sh.busy;      // (3.85.0) kept on the phone
    final has = sh?.jpg != null;
    // what a tap does / where the photo stands – the words as before
    final state = sh?.busy == true ? 'Sending…' : done ? 'Sent' : here ? 'On this phone' : onComputer ? 'Choose photo' : 'Take photo';
    final ink = has ? Colors.white : C.ink, soft = has ? Colors.white70 : C.muted;
    return SizedBox(
      width: wide ? null : 72,
      height: 66,
      child: Press(
        key: Key('photo-${pk.key}'),
        onTap: () => _shoot(pk),
        radius: 16,
        shadow: false,
        padding: EdgeInsets.zero,
        color: has ? C.card : k.soft,
        border: done ? C.ok : C.track,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(fit: StackFit.expand, children: [
            if (has) Image.memory(sh!.jpg!, fit: BoxFit.cover, gaplessPlayback: true),
            if (has) const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54]))),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 4, 5, 4),
              child: wide
                  ? Row(children: [
                      if (!has) Icon(onComputer ? Icons.photo_library_outlined : Icons.photo_camera_outlined, size: 20, color: k.color),
                      if (!has) const SizedBox(width: 6),
                      Expanded(
                        child: Column(mainAxisAlignment: has ? MainAxisAlignment.end : MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(pk.en, mr: pk.mr, maxLines: 1, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: ink))),
                          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(state, maxLines: 1, style: TextStyle(fontSize: 13, color: soft))),
                        ]),
                      ),
                    ])
                  : Column(mainAxisAlignment: has ? MainAxisAlignment.end : MainAxisAlignment.center, children: [
                      if (!has) Icon(onComputer ? Icons.photo_library_outlined : Icons.photo_camera_outlined, size: 16, color: k.color),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(pk.en, mr: pk.mr, maxLines: 1, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: ink))),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(state, maxLines: 1, style: TextStyle(fontSize: 13, color: soft))),
                    ]),
            ),
            if (sh?.busy == true) const Positioned(right: 5, top: 5, child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))),
            if (done) const Positioned(right: 4, top: 4, child: CircleAvatar(radius: 9, backgroundColor: C.brand, child: Icon(Icons.check_rounded, size: 13, color: Colors.white))),
            if (here && !done) const Positioned(right: 4, top: 4, child: CircleAvatar(radius: 9, backgroundColor: C.brand, child: Icon(Icons.smartphone_outlined, size: 12, color: Colors.white))),
          ]),
        ),
      ),
    );
  }

  // ======================= (3.129.0, Mechanical update-259) THE HO FILL IN FOUR STEPS =======================
  /// A new fill at a site on fuel cards (HO), by a person who may enter: the four steps – the rest as before
  bool get _ho {
    final s = SessionScope.read(context);
    return issue && ed == null && widget.fix == null && s.cardSite && s.canEdit('Diesel Issue');
  }

  static const _fillKinds = ['pump', 'bill', 'slip'];

  /// After a save (or "Start new"): the first step again, nothing picked, no photos (inside a setState)
  void _hoReset() {
    mch = false;      // (3.148.0) every way the form is emptied
    step = 0;
    payMode = '';
    others.clear();
    fillAi = null;
    fillTok++;
    cardQ.clear();
  }

  static String _nk(String x) => x.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  static String _cardWord(FuelCard c) => c.cardNo.isNotEmpty ? c.cardNo : c.name;

  String _vehicleProblem(Session s) {
    final m = machine;
    if (m == null) return bi('Pick the vehicle.', 'गाडी निवडा.');
    final f = s.fuelProblem(m, source);
    if (f.isNotEmpty) return f;
    if (!m.debit && m.dieselWay.isNotEmpty && way != kNoReading) {
      if (hasKm(way) && asNum(km.text) == null) return bi('Type the KM reading – or take the dashboard photo, Lion reads it.', 'KM रीडिंग टाका – किंवा dashboard चा फोटो काढा, Lion वाचेल.');
      if (hasHr(way) && asNum(hr.text) == null) return bi('Type the hour meter reading.', 'तास मीटर रीडिंग टाका.');
    }
    return '';
  }

  String _payProblem(Session s) {
    if (payMode == 'cash') return source == kCash ? '' : bi('Pick Card or Cash.', 'Card की Cash ते निवडा.');
    if (payMode != 'card') return bi('Pick how it was paid – Card or Cash.', 'कशाने भरले ते निवडा – Card की Cash.');
    if (source == kCash || !s.payFor(machine).contains(source)) return bi('Pick the card again – $source cannot pay for ${machine?.id ?? 'this vehicle'}.', 'कार्ड पुन्हा निवडा – $source ने ${machine?.id ?? 'या गाडी'} चे भरता येत नाही.');
    return '';
  }

  static const _needed = [('pump', 'the pump dispenser', 'पंप डिस्पेन्सर'), ('bill', 'the pump bill', 'पंप बिल'), ('slip', 'the payment slip', 'पेमेंट स्लिप')];
  String _photoProblem() {
    for (final (k, en, mr) in _needed) {
      if (shots[k]?.jpg == null) return bi('Take the photo of $en – it is needed.', '$mr चा फोटो काढा – तो लागतो.');
    }
    return '';
  }

  void _hoNext() {
    final s = SessionScope.read(context);
    final ph = _photoProblem();
    final bad = switch (step) {
      0 => _vehicleProblem(s),
      1 => _payProblem(s),
      _ => ph.isNotEmpty
          ? ph
          : !((asNum(qty.text) ?? 0) > 0)
              ? (_unit == 'kg' ? 'Enter the kg.' : 'Enter the litres.')
              : !((asNum(amount.text) ?? 0) > 0)
                  ? 'Enter the Amount (₹) of this fill.'
                  : '',
    };
    if (bad.isNotEmpty) {
      setState(() => err = bad);
      HapticFeedback.mediumImpact();
      return;
    }
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      step++;
      err = '';
    });
  }

  void _hoBack() {
    if (step == 0) {
      Navigator.pop(context, savedOne);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      step--;
      err = '';
    });
  }

  void _hoGo(int to) {
    FocusScope.of(context).unfocus();
    setState(() {
      step = to;
      err = '';
    });
  }

  /// Card or Cash picked: the photos at once ("card select hoil lagech photos"); the slip is read again against the card picked
  void _pickPay(String name) {
    HapticFeedback.selectionClick();
    final again = payMode == 'card' && name != source && _fillKinds.any((k) => shots[k]?.jpg != null);
    setState(() {
      source = name;
      payMode = name == kCash ? 'cash' : 'card';
      err = '';
      step = 2;
    });
    if (again || (name != kCash && fillAi == null && _fillKinds.any((k) => shots[k]?.jpg != null))) _fillRead();
  }

  // ---------- the photos of the steps ----------
  /// A photo of [kind] (dash · pump · bill · slip · oth) taken, sent at once (no network: kept on this phone) and read by the AI
  Future<void> _hoShoot(String kind) async {
    final s = SessionScope.read(context), m = machine;
    if (m == null) {
      setState(() => err = bi('Pick the vehicle first – its number is printed on the photo.', 'आधी गाडी निवडा – फोटोवर तिचा नंबर छापला जातो.'));
      return;
    }
    final oth = kind == 'oth';
    if (oth && others.length >= kOtherMax) {
      toast(context, bi('Up to $kOtherMax other photos.', 'जास्तीत जास्त $kOtherMax इतर फोटो.'), bad: true);
      return;
    }
    final sh = oth ? (_Shot()..tag = 'oth${DateTime.now().microsecondsSinceEpoch}') : shots.putIfAbsent(kind, _Shot.new);
    if (sh.busy) return;
    final pk = oth ? kOtherPhoto : kPhotoKinds.firstWhere((p) => p.key == kind);
    setState(() {
      sh.busy = true;
      err = '';
    });
    try {
      // (3.130.0, asked 16-11-2026: "ocr enable rahude") the dashboard: the app's own camera reads the meter live on this phone (as on
      // every site – scan.dart) and takes the photo by itself; a phone that cannot open it: the camera as before
      TakenPhoto? shot;
      Map<String, dynamic>? live;
      if (kind == 'dash' && canOcr && _reads('dash', m)) {
        final sc = await _scan(pk, m);
        if (sc == null || !mounted || machine?.id != m.id) return;
        if (sc.failed || sc.file == null) {
          shot = await cameraShot(pk.en, m.id);
        } else {
          shot = await photoFrom(sc.file!, pk.en, m.id);
          final v = sc.value;
          if (v != null) live = _want('dash', m).km ? {'km': v, 'check': sc.check} : {'hr': v, 'check': sc.check};
        }
      } else {
        shot = await cameraShot(pk.en, m.id);
      }
      final p = shot;
      if (p == null || !mounted || machine?.id != m.id) return;
      setState(() {
        sh.jpg = p.jpg;
        sh.taken = p;
        sh.path = ''; // a photo taken again: the new one is sent (the earlier one is not with the entry)
        if (oth) others.add(sh);
      });
      if (kind == 'dash') {
        final got = live;
        if (got != null) {
          setState(() => _putRead('dash', got));
        } else {
          _hoDashRead(m, p);
        }
      } else if (_fillKinds.contains(kind)) {
        _fillRead();
      }
      if (s.offline) {
        if (mounted) toast(context, bi('No network – the photo stays on this phone and goes with the entry.', 'नेटवर्क नाही – फोटो फोनवर राहतो आणि entry सोबत जाईल.'));
        return;
      }
      Map r;
      try {
        r = (await s.api.call('dieselPhoto', [{'kind': kind, 'data': p.dataUrl, 'lat': p.spot.lat, 'lng': p.spot.lng, 'acc': p.spot.acc, 'at': p.at.toUtc().toIso8601String(), 'no': m.id}], true) as Map);
      } on ApiError catch (e) {
        if (!e.noConnection) rethrow;
        if (mounted) toast(context, bi('No network – the photo stays on this phone and goes with the entry.', 'नेटवर्क नाही – फोटो फोनवर राहतो आणि entry सोबत जाईल.'));
        return;
      }
      if (!mounted || machine?.id != m.id || sh.taken != p) return;
      setState(() => sh.path = '${r['path'] ?? ''}');
      final dr = _draft, jpg = sh.jpg;
      if (dr != null && jpg != null && sh.path.isNotEmpty) dr.putPhoto(oth ? sh.tag : kind, jpg);
    } catch (e) {
      if (mounted) {
        setState(() {
          if (sh.path.isEmpty) {
            sh.jpg = null;
            sh.taken = null;
            if (oth) others.remove(sh);
          }
        });
        toast(context, e is PhotoProblem ? e.message : errText(e), bad: true);
      }
    } finally {
      if (mounted) setState(() => sh.busy = false);
    }
  }

  /// The dashboard (the live camera did not get it): read by the server's AI (the same as the web); no network / no AI there, or the
  /// AI saw no reading – (3.130.0) read on this phone too, so the note comes only when neither sees it
  Future<void> _hoDashRead(Machine m, TakenPhoto p) async {
    if (!_reads('dash', m)) return;
    final s = SessionScope.read(context);
    if (s.offline) {
      if (canOcr) _phoneRead('dash', m, p);
      return;
    }
    final tok = ++aiTok;
    setState(() => ai['dash'] = {'wait': true});
    Map<String, dynamic> r;
    try {
      r = ((await s.api.call('getMeterReading', [{'kind': 'dash', 'data': await smallCopy(p.jpg), 'no': m.id, if (mch) 'fresh': true}])) as Map).cast<String, dynamic>();
    } catch (e) {
      r = {'error': errText(e)};
    }
    if (!mounted || machine?.id != m.id || tok < aiTok - 4) return;
    final none = asNum(r['km']) == null && asNum(r['hr']) == null;
    if ((r['off'] == true || r['error'] != null || none) && canOcr) {
      _phoneRead('dash', m, p);
      return;
    }
    setState(() {
      if (r['off'] == true) {
        ai.remove('dash');
        return;
      }
      _putRead('dash', r);
    });
  }

  /// The dispenser, the bill and the slip taken so far – read by the AI TOGETHER on the server (each checked against the others there);
  /// no network / no AI – read on this phone. The boxes are filled only when empty or filled this way before (a typed number stays).
  Future<void> _fillRead() async {
    final s = SessionScope.read(context), m = machine;
    if (m == null) return;
    final have = [for (final k in _fillKinds) if (shots[k]?.jpg != null) (k, shots[k]!)];
    if (have.isEmpty) return;
    final tok = ++fillTok;
    setState(() => fillAi = {'wait': true});
    Map<String, dynamic> r;
    try {
      if (s.offline) throw ApiError('No network', code: 'net');
      r = ((await s.api.call('getMeterReading', [
        {'kind': 'fill', 'no': m.id, 'card': payMode == 'card' ? source : '', 'date': date, 'photos': [for (final (k, sh) in have) {'kind': k, 'data': await smallCopy(sh.jpg!)}]}
      ])) as Map).cast<String, dynamic>();
    } catch (e) {
      r = {'error': errText(e)};
    }
    if (!mounted || tok != fillTok || machine?.id != m.id) return;
    if (r['off'] == true || r['error'] != null) {
      final ph = await _fillPhone(have);
      if (!mounted || tok != fillTok) return;
      r = ph ?? {'none': true};
    }
    setState(() {
      fillAi = r;
      _fill(qty, r['litres']);
      _fill(rate, r['rate']);
      _fill(amount, r['amount']);
    });
  }

  /// The same three photos read on this phone (Google ML Kit – no internet): the litres and ₹ of the dispenser, the bill's litres, rate, ₹
  Future<Map<String, dynamic>?> _fillPhone(List<(String, _Shot)> have) async {
    if (!canOcr) return null;
    double? litres, amt, rt;
    try {
      for (final (k, sh) in have) {
        final raw = sh.taken?.raw ?? '', jpg = sh.jpg;
        if (k == 'pump') {
          final p = pumpFrom(await sevenOnPhoto(await ocrLines(path: raw, jpg: jpg), path: raw, jpg: jpg));
          litres ??= p.litres;
          amt ??= p.amount;
        } else {
          final b = billFrom(await ocrLines(path: raw, jpg: jpg));
          litres ??= b.qty;
          rt ??= b.rate;
          amt ??= b.amount;
        }
      }
    } catch (_) {/* what was read stays */}
    if (litres == null && amt == null && rt == null) return {'none': true};
    return {'litres': litres, 'rate': rt, 'amount': amt, 'check': '', 'phone': true};
  }

  // ---------- the page ----------
  Widget _hoPage(Session s) {
    const names = [('Vehicle', 'गाडी'), ('Paid by', 'कशाने भरले'), ('Photos', 'फोटो'), ('Save', 'सेव्ह')];
    final last = step == 3;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (step > 0 && !busy) {      // the phone's Back: the step before (what is filled stays)
          _hoBack();
          return;
        }
        Navigator.pop(context, savedOne);
      },
      child: Scaffold(
        appBar: toneBar(
          Tone.diesel,
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context, savedOne)),
          titleSpacing: 0,
          title: Row(children: [
            PicDisc(k.pic),
            const SizedBox(width: 10),
            Expanded(child: TwoLang('New ${k.en}', k.mr, size: 19, weight: FontWeight.w600, color: Colors.white)),
          ]),
          actions: withAsk([GuideButton('diesel')]),
        ),
        body: PinTop(
          top: StepBar(key: const Key('ho-steps'), steps: names, done: step, color: Tone.diesel.b),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a), child: c)),
              layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, if (cur != null) cur]),
              child: Column(
                key: ValueKey('ho-step-$step'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (step == 0 && draftAt.isNotEmpty && (machine != null || qty.text.isNotEmpty)) DraftLine(at: draftAt, color: k.color, onNew: _startNew),
                  if (step == 0) VerifyStrip(module: k.module, margin: const EdgeInsets.only(top: 12)),
                  ...switch (step) { 0 => _hoVehicle(s), 1 => _hoPaid(s), 2 => _hoPhotos(s), _ => _hoCheck(s) },
                  if (err.isNotEmpty) InfoLine(err, bad: true, key: const Key('ho-err')),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(color: C.bg, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 12, offset: const Offset(0, -4))]),
            child: Row(children: [
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(key: const Key('ho-back'), onPressed: busy ? null : _hoBack, icon: const Icon(Icons.arrow_back_rounded), label: const Text('Back', mr: 'मागे')),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  key: Key(last ? 'ho-save' : 'ho-next'),
                  style: FilledButton.styleFrom(backgroundColor: C.brand),
                  onPressed: busy ? null : (last ? _save : _hoNext),
                  icon: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)) : Icon(last ? Icons.check_circle_outlined : Icons.arrow_forward_rounded),
                  label: Text(last ? (busy ? 'Saving…' : _sends ? 'Send to verification' : 'Save') : 'Next', mr: last ? '' : 'पुढे'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _hoTitle(String en, String mr) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 4, left: 2), child: TwoLang(en, mr, size: 21, weight: FontWeight.w600));

  Widget _sec(String en, String mr) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8, left: 2),
        child: Text(en, mr: mr, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.muted, letterSpacing: .4)),
      );

  /// A note under the photos: blue = what was read; amber = what to check
  Widget _note(String t, {bool warn = false, Key? key}) => Container(
        key: key,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: warn ? C.inset : C.blueSoft, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(warn ? Icons.error_outline_rounded : Icons.auto_awesome_outlined, color: warn ? C.gold : C.blue, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: TextStyle(fontSize: 14, color: warn ? C.gold : C.blue, height: 1.35, fontWeight: FontWeight.w600))),
        ]),
      );

  String _stateWord(_Shot sh) => sh.busy ? 'Sending…' : sh.path.isNotEmpty ? 'Sent ✓' : sh.onPhone ? 'On this phone' : '';
  Widget _stateDot(_Shot sh) => sh.busy
      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
      : sh.path.isNotEmpty
          ? const CircleAvatar(radius: 11, backgroundColor: C.brand, child: Icon(Icons.check_rounded, size: 15, color: Colors.white))
          : sh.onPhone
              ? const CircleAvatar(radius: 11, backgroundColor: C.brand, child: Icon(Icons.smartphone_outlined, size: 13, color: Colors.white))
              : const SizedBox.shrink();

  /// A reading box (KM / Hrs): blue while it holds what the AI read
  /// (3.148.0) the hint of a reading box: the last reading – or, "Meter changed" ticked, the new meter's
  String _mchHint(String key, String none) => mch ? tr('New meter reading') : dhHint(hist, key).isNotEmpty ? dhHint(hist, key) : none;
  /// (3.148.0, Mechanical update-269) "Meter changed" – under the reading boxes: ticked, the reading typed is the new meter's
  Widget _mchBox(String key) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Material(
          color: mch ? C.amberSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: Key(key),
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => mch = !mch),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
              child: Row(children: [
                Checkbox(value: mch, onChanged: (v) => setState(() => mch = v == true), activeColor: C.amber),
                const SizedBox(width: 2),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const TwoLang('Meter changed', 'मीटर बदलला', size: 15, weight: FontWeight.w600),
                    Text(bi('The machinery got a new meter – type the new meter\'s reading; the old meter\'s last reading is not checked.', 'नवीन meter बसवला – नवीन meter चे reading टाका; जुन्या meter चे शेवटचे reading तपासले जात नाही.', '\n'),
                        style: const TextStyle(fontSize: 13, color: C.muted, height: 1.3)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
  Widget _readBox(TextEditingController c, String key, String hint, IconData icon) => TextField(
        key: Key(key),
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        onChanged: (_) => setState(() => aiPut.remove(c)),
        decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon), fillColor: aiPut.contains(c) ? C.blueSoft : C.card, helperText: aiPut.contains(c) ? tr('Read by Lion from the photo – check it') : null),
      );

  /// A number of the fill (litres, rate, amount): blue while it holds what the AI read; typing makes it his
  Widget _numBox(String en, String mr, TextEditingController c, String key, {bool big = false, bool money = false, ValueChanged<String>? then}) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _label(en, mr),
        TextField(
          key: Key(key),
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          style: TextStyle(fontSize: big ? 24 : 20, fontWeight: FontWeight.w600),
          onChanged: (v) => setState(() {
            aiPut.remove(c);
            then?.call(v);
          }),
          decoration: InputDecoration(hintText: '0.00', prefixText: money ? '₹ ' : null, fillColor: aiPut.contains(c) ? C.blueSoft : C.card),
        ),
      ]);

  /// The account's balance now and after this fill (a card on its own: its balance); Cash – nothing changes
  Widget _hoBalance(Session s, {bool save = false}) {
    if (payMode == 'cash') return InfoLine(bi('Cash – the account balance does not change.', 'Cash – account ची शिल्लक बदलत नाही.'), icon: Icons.payments_outlined, key: const Key('ho-bal'));
    final c = s.card(source);
    if (c == null) return const SizedBox.shrink();
    final a = s.accountOf(c), base = a?.balance ?? c.balance, amt = asNum(amount.text), after = base - (amt ?? 0);
    final who = a != null ? 'Account balance' : 'Card ${c.name} – balance';
    final t = amt == null ? '$who ₹ ${fmtNum(base)}' : '$who ₹ ${fmtNum(base)} → after this fill ₹ ${fmtNum(after)}${after < 0 ? ' – not enough (the fill is still saved)' : ''}';
    return InfoLine(save ? '$t\nThe entry is kept on card ${_cardWord(c)} (${machine?.id ?? ''}).' : t, key: const Key('ho-bal'), bad: amt != null && after < 0, icon: Icons.account_balance_wallet_outlined);
  }

  // ---------- step 1: the vehicle and its dashboard ----------
  String get _dashNote {
    final d = ai['dash'];
    if (d == null) return '';
    if (d['wait'] == true) return bi('Lion is reading the meter…', 'Lion मीटर वाचत आहे…');
    if (d['error'] != null) return bi('The meter could not be read now – type the reading.', 'मीटर आता वाचता आले नाही – रीडिंग टाका.');
    final v = [if (asNum(d['km']) != null) '${fmtNum(asNum(d['km']))} km', if (asNum(d['hr']) != null) '${fmtNum(asNum(d['hr']))} hr'];
    if (v.isEmpty) {
      return bi('The total reading (ODO) is not seen on this photo – type it, or take the photo again with ODO on the dashboard (not TRIP).',
          'या फोटोत एकूण रीडिंग (ODO) दिसत नाही – रीडिंग टाका, किंवा dashboard वर ODO दाखवून (TRIP नाही) पुन्हा फोटो काढा.');
    }
    return bi('Read on the photo: ${v.join(' · ')} – check it; type over it if it is wrong.', 'फोटोवर वाचले: ${v.join(' · ')} – तपासा; चुकले तर बदला.');
  }

  List<Widget> _hoVehicle(Session s) {
    final m = machine, chk = '${ai['dash']?['check'] ?? ''}';
    return [
      _dateShift(),
      _hoTitle('Vehicle and its dashboard', 'गाडी आणि dashboard चा फोटो'),
      const SizedBox(height: 6),
      _recentRow(s),
      KeyedSubtree(key: const Key('d-machine'), child: _machineBox()),
      if (m != null && s.fuelProblem(m, source).isNotEmpty) InfoLine(s.fuelProblem(m, source), bad: true, help: false),
      if (m != null && m.fuel != 'Electric') ...[
        const SizedBox(height: 12),
        _bigShot('dash', 'Dashboard photo – Lion reads the KM', 'Dashboard चा फोटो – Lion KM वाचेल'),
        if (!m.debit && m.dieselWay.isNotEmpty) ...[
          if (hasKm(way)) ...[_label('KM reading', 'KM रीडिंग'), _readBox(km, 'ho-km', _mchHint('lastKm', tr('Odometer km')), Icons.speed_outlined)],
          if (hasHr(way)) ...[_label('Hour meter', 'तास मीटर'), _readBox(hr, 'ho-hr', _mchHint('lastHr', tr('Hours')), Icons.timer_outlined)],
          if (hasKm(way) || hasHr(way)) _mchBox('ho-mch'),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(key: const Key('ho-nometer'), label: Text(tr('Meter not working')), selected: way == kNoReading, onSelected: (on) => setState(() => way = on ? kNoReading : m.dieselWay)),
            ),
          ),
        ],
        if (_dashNote.isNotEmpty) _note(_dashNote, key: const Key('ho-dash-note')),
        if (chk.isNotEmpty) _note('${bi('Check', 'तपासा')}: ${tr('reading')} $chk', warn: true),
      ],
    ];
  }

  /// The big dashboard photo: a tap takes it (again)
  Widget _bigShot(String kind, String en, String mr) {
    final sh = shots[kind], has = sh?.jpg != null;
    return Press(
      key: Key('ho-photo-$kind'),
      onTap: () => _hoShoot(kind),
      radius: 20,
      shadow: false,
      padding: EdgeInsets.zero,
      color: has ? Colors.black : k.soft,
      border: has ? (sh!.path.isNotEmpty ? C.green : C.line) : k.color.withValues(alpha: .55),
      child: SizedBox(
        height: 180,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(fit: StackFit.expand, children: [
            if (has) Image.memory(sh!.jpg!, fit: BoxFit.cover, gaplessPlayback: true)
            else
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(onComputer ? Icons.photo_library_outlined : Icons.photo_camera_outlined, size: 42, color: k.color),
                const SizedBox(height: 8),
                Text(onComputer ? 'Choose the photo' : 'Take the photo', mr: 'फोटो काढा', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: k.color)),
              ]),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: has ? Colors.black54 : C.inset, borderRadius: BorderRadius.circular(12)),
                child: Text(en, mr: mr, textAlign: TextAlign.center, maxLines: 1, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: has ? Colors.white : C.ink)),
              ),
            ),
            if (has) Positioned(top: 10, right: 10, child: _stateDot(sh!)),
          ]),
        ),
      ),
    );
  }

  // ---------- step 2: paid by ----------
  List<Widget> _hoPaid(Session s) {
    final m = machine;
    final can = [for (final n in s.payFor(m)) if (n != kCash && s.card(n) != null) s.card(n)!];
    final q = _nk(cardQ.text);
    bool hit(FuelCard c) => q.isEmpty || _nk('${c.cardNo} ${c.name} ${c.cars.join(' ')}').contains(q);
    bool own(FuelCard c) => m != null && c.cars.any((x) => _nk(x) == _nk(m.id));
    final mine = <(FuelCard, String)>[
      for (final r in recentCards)
        if (can.where((c) => c.name.toUpperCase() == r.$1.toUpperCase()).firstOrNull case final c? when hit(c)) (c, r.$2),
    ];
    final all = can.where(hit).toList()..sort((a, b) => own(a) != own(b) ? (own(a) ? -1 : 1) : _cardWord(a).compareTo(_cardWord(b)));
    final one = can.length == 1 && can.first.m['acct'] == true ? can.first : null;
    final picked = payMode == 'card' ? s.card(source) : null;
    final accts = {for (final c in can) s.accountOf(c)?.name ?? ''};
    final acct = picked != null ? s.accountOf(picked) : (accts.length == 1 && accts.first.isNotEmpty ? s.accountOf(can.first) : null);
    return [
      _hoTitle('Paid by', 'कशाने भरले'),
      const SizedBox(height: 8),
      // (Mechanical update-379, 29-12-2026: "paid by madhe 2 nch option asel ek account te ani cash") the account itself: one press – no list of vehicle numbers
      if (one != null) ...[
        Row(children: [Expanded(child: _payOpt('card', acct: one)), const SizedBox(width: 10), Expanded(child: _payOpt('cash'))]),
        _strip('${one.name} – account balance', '', (s.accountOf(one)?.balance ?? one.balance), key: const Key('ho-acct')),
      ] else
      Row(children: [Expanded(child: _payOpt('card')), const SizedBox(width: 10), Expanded(child: _payOpt('cash'))]),
      if (one == null && payMode != 'cash') ...[
        if (acct != null) _strip('${acct.name} – account balance', bi('one balance for all its cards', 'सगळ्या कार्डसाठी एकच शिल्लक'), acct.balance, key: const Key('ho-acct'))
        else if (picked != null) _strip('Card ${picked.name} – balance', '', picked.balance, key: const Key('ho-acct')),
        const SizedBox(height: 10),
        TextField(key: const Key('ho-card-q'), controller: cardQ, onChanged: (_) => setState(() {}), decoration: InputDecoration(hintText: tr('Card number or vehicle…'), prefixIcon: const Icon(Icons.search_rounded))),
        if (can.isEmpty) InfoLine(bi('No card may pay for ${m?.id ?? 'this vehicle'} – pick Cash, or give it a card in Fuel Cards.', '${m?.id ?? 'या गाडी'} साठी कोणतेही कार्ड नाही – Cash निवडा, किंवा Fuel Cards मध्ये कार्ड द्या.'), bad: true),
        if (mine.isNotEmpty) ...[_sec('RECENT – USED BY YOU', 'अलीकडे – तुम्ही वापरलेली'), for (final (c, d) in mine) _cardRow(s, c, when: d, own: own(c))],
        if (all.isNotEmpty) ...[_sec('ALL CARDS (${all.length})', 'सगळी कार्ड'), for (final c in all) _cardRow(s, c, own: own(c))],
      ],
    ];
  }

  Widget _payOpt(String kind, {FuelCard? acct}) {
    final cash = kind == 'cash', on = cash ? payMode == 'cash' : acct != null ? payMode == 'card' : payMode != 'cash';
    return Press(
      key: Key('ho-pay-$kind'),
      onTap: () {
        if (cash) {
          _pickPay(kCash);
          return;
        }
        if (acct != null) {
          _pickPay(acct.name);
          return;
        }
        setState(() {
          if (payMode == 'cash') payMode = '';
          err = '';
        });
      },
      radius: 18,
      shadow: false,
      color: on ? C.greenSoft : C.card,
      border: on ? C.green : C.line,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(children: [
        Icon(cash ? Icons.payments_outlined : Icons.credit_card_outlined, size: 30, color: on ? C.green : C.ink),
        const SizedBox(height: 6),
        Text(acct != null ? acct.name : cash ? 'Cash' : 'Card', mr: acct != null ? acct.name : cash ? 'रोख' : 'कार्ड', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: on ? C.greenDark : C.ink)),
      ]),
    );
  }

  Widget _strip(String head, String sub, num bal, {Key? key}) => Container(
        key: key,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.brandLift, C.brand, C.brand])),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(head, style: const TextStyle(fontSize: 13, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w600)),
              if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 14, color: Colors.white)),
            ]),
          ),
          const SizedBox(width: 10),
          Text('₹ ${fmtNum(bal)}', key: const Key('ho-acct-bal'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: bal < 0 ? C.badOnBrand : Colors.white)),
        ]),
      );

  Widget _cardRow(Session s, FuelCard c, {String when = '', bool own = false}) {
    final on = payMode == 'card' && source.toUpperCase() == c.name.toUpperCase();
    final sub = [if (c.cardNo.isNotEmpty && !c.cars.any((x) => _nk(x) == _nk(c.name))) c.name, c.cars.isEmpty ? tr('every vehicle') : c.cars.join(', ')].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Press(
        key: Key('${when.isEmpty ? 'ho-card' : 'ho-rcard'}-${c.name}'),
        onTap: () => _pickPay(c.name),
        radius: 16,
        shadow: false,
        color: on ? C.greenSoft : C.card,
        border: on ? C.green : C.line,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(_cardWord(c), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: .3)),
                if (own) Pill(tr('this vehicle'), color: C.blue, bg: C.blueSoft),
              ]),
              const SizedBox(height: 2),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: C.muted)),
            ]),
          ),
          if (when.isNotEmpty) Text(when == s.today ? tr('today') : showDate(when), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.greenDark)),
          if (on) const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.check_circle_outlined, color: C.green)),
        ]),
      ),
    );
  }

  // ---------- step 3: the photos and what they say ----------
  String get _fillWords {
    final f = fillAi;
    if (f == null) return '';
    if (f['wait'] == true) return bi('Lion is reading the photos…', 'Lion फोटो वाचत आहे…');
    if (f['none'] == true || f['error'] != null) return bi('The photos could not be read now – type the litres, rate and amount from the photos.', 'फोटो आता वाचता आले नाहीत – फोटो बघून लिटर, दर आणि रक्कम टाका.');
    final u = _unit == 'kg' ? 'kg' : 'L';
    final put = [if (asNum(f['litres']) != null) '${fmtNum(asNum(f['litres']))} $u', if (asNum(f['rate']) != null) '₹ ${fmtNum(asNum(f['rate']))} / $u', if (asNum(f['amount']) != null) '₹ ${fmtNum(asNum(f['amount']))}'];
    if (put.isEmpty) return bi('Nothing could be read clearly on the photos – type the litres, rate and amount, or take the photos again, closer.', 'फोटोवर स्पष्ट काही वाचता आले नाही – लिटर, दर आणि रक्कम टाका, किंवा जवळून पुन्हा फोटो काढा.');
    return f['phone'] == true
        ? bi('Read on this phone (Lion could not be reached): ${put.join(' · ')} – check with the photos; type over a box if it is wrong.', 'फोनवर वाचले (Lion मिळाले नाही): ${put.join(' · ')} – फोटोशी तपासा; चुकले तर बदला.')
        : bi('Filled by Lion from the photos: ${put.join(' · ')} – check them; type over a box if it is wrong.', 'Lion ने फोटोवरून भरले: ${put.join(' · ')} – तपासा; चुकले तर बदला.');
  }

  List<Widget> _hoPhotos(Session s) {
    final cash = payMode == 'cash', c = cash ? null : s.card(source), chk = '${fillAi?['check'] ?? ''}';
    final u = _unit == 'kg';
    return [
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Wrap(spacing: 8, runSpacing: 6, children: [
          Pill(cash ? tr('Cash') : 'Card ${c != null ? _cardWord(c) : source}', key: const Key('ho-paid'), icon: cash ? Icons.payments_outlined : Icons.credit_card_outlined, color: C.greenDark, bg: C.greenSoft),
          if (machine != null) Pill(machine!.id, icon: Icons.directions_car_outlined),
        ]),
      ),
      _hoTitle('Photos', 'फोटो'),
      Text('Pump dispenser, pump bill and payment slip – all three are needed; other photos as many as you like.', mr: 'पंप डिस्पेन्सर, पंप बिल आणि पेमेंट स्लिप – तिन्ही लागतात; इतर फोटो हवे तेवढे.', style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
      const SizedBox(height: 10),
      GridView.count(
        key: const Key('ho-photos'),
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.3,
        children: [
          _gridShot('pump', 'Pump dispenser', 'पंप डिस्पेन्सर'),
          _gridShot('bill', 'Pump bill', 'पंप बिल'),
          _gridShot('slip', 'Payment slip', 'पेमेंट स्लिप'),
          _otherAdd(),
        ],
      ),
      if (others.isNotEmpty) _othersRow(),
      if (_fillWords.isNotEmpty) _note(_fillWords, key: const Key('ho-fill-note')),
      if (chk.isNotEmpty) _note('${bi('Check', 'तपासा')}: $chk', warn: true, key: const Key('ho-fill-check')),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _numBox(u ? 'Kg' : 'Litres', u ? 'किलो' : 'लिटर', qty, 'd-qty')),
        const SizedBox(width: 10),
        Expanded(
          child: _numBox(u ? 'Rate (₹/kg)' : 'Rate (₹/L)', 'दर', rate, 'd-rate', then: (v) {
            final r0 = asNum(v), q0 = asNum(qty.text);
            if (r0 != null && (q0 ?? 0) > 0 && (amount.text.isEmpty || aiPut.contains(amount))) amount.text = fmtNum(r0 * q0!).replaceAll(',', '');
          }),
        ),
      ]),
      _numBox('Amount (₹)', 'रक्कम (₹)', amount, 'd-amount', big: true, money: true),
      _hoBalance(s),
    ];
  }

  Widget _gridShot(String kind, String en, String mr) {
    final sh = shots[kind], has = sh?.jpg != null;
    return Press(
      key: Key('ho-photo-$kind'),
      onTap: () => _hoShoot(kind),
      radius: 18,
      shadow: false,
      padding: EdgeInsets.zero,
      color: has ? Colors.black : k.soft,
      border: has ? (sh!.path.isNotEmpty ? C.green : C.line) : k.color.withValues(alpha: .55),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(fit: StackFit.expand, children: [
          if (has) Image.memory(sh!.jpg!, fit: BoxFit.cover, gaplessPlayback: true),
          if (has) const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
          if (!has) Align(alignment: const Alignment(0, -.35), child: Icon(onComputer ? Icons.photo_library_outlined : Icons.photo_camera_outlined, size: 32, color: k.color)),
          Positioned(
            left: 10,
            right: 10,
            bottom: 8,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(en, mr: mr, maxLines: 1, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: has ? Colors.white : C.ink))),
              Text(has ? _stateWord(sh!) : tr('Needed – tap to take'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: has ? Colors.white70 : k.color, fontWeight: FontWeight.w600)),
            ]),
          ),
          if (has) Positioned(top: 8, right: 8, child: _stateDot(sh!)),
        ]),
      ),
    );
  }

  Widget _otherAdd() => Press(
        key: const Key('ho-photo-oth'),
        onTap: others.length >= kOtherMax ? null : () => _hoShoot('oth'),
        radius: 18,
        shadow: false,
        color: C.greenSoft,
        border: C.green.withValues(alpha: .6),
        padding: const EdgeInsets.all(8),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.add_a_photo_outlined, color: C.green, size: 30),
          const SizedBox(height: 6),
          const Text('Other photos', mr: 'इतर फोटो', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: C.greenDark)),
          Text(others.isEmpty ? tr('as many as needed') : '${others.length} / $kOtherMax', style: const TextStyle(fontSize: 13, color: C.greenDark)),
        ]),
      );

  Widget _othersRow() => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Wrap(key: const Key('ho-others'), spacing: 8, runSpacing: 8, children: [
          for (final (i, o) in others.indexed)
            SizedBox(
              width: 72,
              height: 72,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(fit: StackFit.expand, children: [
                  if (o.jpg != null) Image.memory(o.jpg!, fit: BoxFit.cover, gaplessPlayback: true),
                  Positioned(right: 4, bottom: 4, child: _stateDot(o)),
                  Positioned(
                    left: 0,
                    top: 0,
                    child: IconButton(
                      key: Key('ho-oth-x-$i'),
                      tooltip: tr('Take this photo out'),
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(backgroundColor: const Color(0xC80A112C), foregroundColor: Colors.white, minimumSize: const Size(28, 28), padding: EdgeInsets.zero),
                      onPressed: o.busy ? null : () => setState(() => others.remove(o)),
                      icon: const Icon(Icons.close_rounded, size: 16),
                    ),
                  ),
                ]),
              ),
            ),
        ]),
      );

  // ---------- step 4: everything once more, then Save ----------
  List<Widget> _hoCheck(Session s) {
    final m = machine, cash = payMode == 'cash', c = cash ? null : s.card(source);
    final reading = m == null || m.debit || m.dieselWay.isEmpty
        ? ''
        : way == kNoReading
            ? tr('Meter not working')
            : [if (hasKm(way)) '${km.text.trim()} km', if (hasHr(way)) '${hr.text.trim()} hr'].join(' · ');
    final names = [
      if (shots['dash']?.jpg != null) tr('Dashboard'),
      if (shots['pump']?.jpg != null) tr('Dispenser'),
      if (shots['bill']?.jpg != null) tr('Bill'),
      if (shots['slip']?.jpg != null) tr('Payment slip'),
      if (others.isNotEmpty) '${tr('Other')} ${others.length}',
    ];
    final n = [for (final k in const ['dash', 'pump', 'bill', 'slip']) if (shots[k]?.jpg != null) k].length + others.length;
    final u = _unit == 'kg' ? 'kg' : 'L';
    final rows = <Widget>[];
    void row(String key, String en, String mr, String v, int? go) {
      if (rows.isNotEmpty) rows.add(const Divider(height: 1, color: C.line));
      rows.add(InkWell(
        key: Key('ho-sum-$key'),
        onTap: go == null ? null : () => _hoGo(go),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            Text(en, mr: mr, style: const TextStyle(fontSize: 14, color: C.muted)),
            const SizedBox(width: 12),
            Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
            if (go != null) const Padding(padding: EdgeInsets.only(left: 8), child: Text('edit', mr: 'बदला', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.blue))),
          ]),
        ),
      ));
    }

    row('date', 'Date', 'तारीख', '${showDate(date)} · ${tr(shift)}', 0);
    row('veh', 'Vehicle', 'गाडी', m?.id ?? '', 0);
    if (reading.isNotEmpty) row('km', 'Reading', 'रीडिंग', reading, 0);
    row('paid', 'Paid by', 'कशाने भरले', cash ? tr('Cash') : 'Card ${c != null ? _cardWord(c) : source}', 1);
    row('qty', u == 'kg' ? 'Kg' : 'Litres', u == 'kg' ? 'किलो' : 'लिटर', '${qty.text.trim()} $u${(asNum(rate.text) ?? 0) > 0 ? ' × ₹ ${rate.text.trim()}' : ''}', 2);
    row('amt', 'Amount', 'रक्कम', '₹ ${fmtNum(asNum(amount.text) ?? 0)}', 2);
    row('ph', 'Photos', 'फोटो', '${names.join(' · ')} ($n)', 2);
    return [
      _hoTitle('Everything right?', 'सगळे बरोबर? – कोणतीही ओळ दाबून बदला'),
      Container(
        key: const Key('ho-sum'),
        margin: const EdgeInsets.only(top: 10),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
        child: ClipRRect(borderRadius: BorderRadius.circular(17), child: Material(color: C.card, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows))),
      ),
      _hoBalance(s, save: true),
      _label('Driver / Operator', 'चालक'),
      _driverBox(s),
      _label('Remark', 'शेरा'),
      TextField(key: const Key('ho-remark'), controller: remark, decoration: InputDecoration(hintText: tr('Optional'))),
      if (tcDue != null) _tcBox(),      // (3.76.0, update-203) a tank check due with this fill
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final q = asNum(qty.text);
    final m = machine;
    final avail = bal == null ? null : asNum(bal!['available']);
    if (_draftReady) _draft?.put(_snap());
    if (_ho) return _hoPage(s);      // (3.129.0) a new fill at a site on fuel cards: the four steps
    return PopScope(
      canPop: false, // the system Back too says whether something was saved (the list then loads again)
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, savedOne);
      },
      child: Scaffold(
        // (3.97.0, his design 2) the Diesel module's own colour (red) on its entry forms
        appBar: toneBar(
          Tone.diesel,
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context, savedOne)),
          titleSpacing: 0,
          title: Row(children: [
            PicDisc(k.pic),
            const SizedBox(width: 10),
            Expanded(child: TwoLang(widget.fix != null ? tr('Correct {0}').replaceFirst('{0}', widget.fix!.id) : ed == null ? 'New ${k.en}' : 'Change $editId', k.mr, size: 19, weight: FontWeight.w600, color: Colors.white)),
          ]), actions: withAsk([GuideButton(k.key == 'issue' ? 'diesel' : k.key)]),
        ),
        // one scrolling column (not a lazy list): every field stays built, so nothing typed is lost when it scrolls away
        // (3.99.0) the steps stay at the top while the form scrolls: he always sees which step he is on
        body: PinTop(
          top: ListenableBuilder(
            listenable: Listenable.merge([qty, km, hr, pump, billNo]),
            builder: (_, __) {
              final st = _steps(machine, asNum(qty.text));
              return StepBar(steps: st.steps, done: st.done, color: Tone.diesel.b);
            },
          ),
          child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // (3.1.11, update-118) his entries of this page in verification – waiting / sent back / approved, "Remind"
            // (3.31.0) the half-filled entry brought back
            if (draftAt.isNotEmpty && (machine != null || qty.text.isNotEmpty)) DraftLine(at: draftAt, color: k.color, onNew: _startNew),
            if (widget.fix != null) Padding(padding: const EdgeInsets.only(top: 12), child: FixBar(widget.fix!))      // (3.22.0) correcting a returned entry
            else if (ed == null) VerifyStrip(module: k.module, margin: const EdgeInsets.only(top: 12)),
            _dateShift(),
            // ---------- Diesel Issue ----------
            if (issue) ...[
              // (3.43.0, update-162) only his own diesel sources; given some = shown even when one (he sees where it comes from)
              // (3.44.0, update-163) of the machinery's fuel; a site with more than one fuel: shown even when one
              // (3.45.0, Mechanical update-164) a site on fuel cards: paid by one of the car's cards (its balance shown) or in Cash
              if (s.cardSite) ...[
                _label('Paid by', 'कशाने भरले'),
                KeyedSubtree(key: const Key('d-paid'), child: _chips<String>([for (final n in s.payFor(m)) (n, n == kCash ? tr('Cash') : '$n · ₹${fmtNum(s.card(n)?.balance ?? 0)}')], source, (v) => setState(() => source = v))),
              ] else if (s.mySources('Diesel Issue').length > 1 || s.ownSources('Diesel Issue') || s.multiFuel) ...[
                _label(s.multiFuel ? 'Fuel from' : 'Diesel from', s.multiFuel ? 'इंधन कुठून' : 'डिझेल कुठून'),
                if (s.mySources('Diesel Issue').isEmpty) const InfoLine(_noSource, bad: true, help: false),
                _chips<String>([for (final l in s.fuelPlaces(s.mySources('Diesel Issue'), machine)) (l, l)], source, (v) {
                  setState(() => source = v);
                  _balance();
                }),
              ],
              _label('Machinery', 'यंत्र'),
              if (ed == null) _recentRow(s),
              KeyedSubtree(key: const Key('d-machine'), child: _machineBox()),
              if (ed == null && !onComputer) // (3.19.0) the phone's camera reads the plate – not on a computer
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    key: const Key('scan-plate'),
                    onPressed: plateBusy ? null : _scanPlate,
                    icon: plateBusy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5)) : const Icon(Icons.photo_camera_outlined),
                    label: Text(plateBusy ? 'Reading the number…' : 'Photo of the number plate'),
                  ),
                ),
              if (m != null && m.fuel == 'Electric') InfoLine(s.fuelProblem(m, source), bad: true, help: false)      // (3.44.0) no fuel for an Electric machinery
              else if (m != null && s.fuelProblem(m, source).isNotEmpty) InfoLine(s.fuelProblem(m, source), bad: true, help: false),
              // (3.44.0) the history of a Petrol / CNG machinery in its own words and unit
              if (m != null && hist != null) Padding(padding: const EdgeInsets.only(top: 10), child: FuelScope(fuel: m.fuel == 'Electric' ? '' : m.fuel, child: DieselHistoryCard(hist!, today: s.today))),
              // (3.1.8) KM / Hrs / KM + Hrs by itself from the Asset Master – nothing to pick; only "Meter not working"
              if (m != null && !m.debit && m.dieselWay.isNotEmpty) ...[
                _label('Measured by', 'मोजणी'),
                Wrap(spacing: Sp.chips, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Pill(way == kNoReading ? m.dieselWay : '${m.dieselWay} · Asset Master', icon: Icons.verified_outlined, color: way == kNoReading ? C.muted : C.greenDark, bg: way == kNoReading ? C.bg : C.greenSoft),
                  FilterChip(
                    label: Text(tr('Meter not working')),
                    selected: way == kNoReading,
                    onSelected: (on) => setState(() => way = on ? kNoReading : m.dieselWay),
                  ),
                ]),
              ],
              // (3.106.0, asked 12-11-2026: "mothe mothe te section nahi thewnar … dashboard photo tyach samorch auto reading … litres
              // cha photo tyach samorch qty") the photos are no longer a big part at the end: each one small, beside the box it
              // fills – the photo first, the number comes by itself. Only where they are placed changed: what a photo is, what is
              // read on it and what is saved are as before.
              if (_shots) Padding(padding: const EdgeInsets.only(top: 12, left: 2), child: Text(bi('Photo first – the number is read by itself. Type over it if it is wrong.', 'आधी फोटो – आकडा आपोआप भरतो. चुकला तर टाइप करा.', '\n'), key: const Key('photo-first'), style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35))),
              if (m != null && hasKm(way)) ...[
                _label('KM reading', 'KM रीडिंग'),
                _beside(_shots ? kPhotoKinds.firstWhere((p) => p.key == 'dash') : null, TextField(controller: km, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() => aiPut.remove(km)), decoration: InputDecoration(hintText: _mchHint('lastKm', tr('Odometer km')), prefixIcon: const Icon(Icons.speed_outlined), fillColor: aiPut.contains(km) ? C.blueSoft : C.card, helperText: aiPut.contains(km) ? tr('Read from the dashboard photo – check it') : null))),
              ],
              if (m != null && hasHr(way)) ...[
                _label('Hour meter', 'तास मीटर'),
                _beside(!_shots ? null : _both(m) ? kPhotoKinds.firstWhere((p) => p.key == 'hrs') : hasKm(way) ? null : kPhotoKinds.firstWhere((p) => p.key == 'dash'), TextField(controller: hr, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() => aiPut.remove(hr)), decoration: InputDecoration(hintText: _mchHint('lastHr', tr('Hours')), prefixIcon: const Icon(Icons.timer_outlined), fillColor: aiPut.contains(hr) ? C.blueSoft : C.card, helperText: aiPut.contains(hr) ? tr('Read from the dashboard photo – check it') : null))),
              ],
              if (m != null && !m.debit && (hasKm(way) || hasHr(way))) _mchBox('d-mch'),      // (3.148.0)
              _unit == 'kg' ? _label('Kg', 'किलो') : _label('Litres', 'लिटर'),
              _beside(_shots ? kPhotoKinds.firstWhere((p) => p.key == 'pump') : null, _qtyField()),
              // (3.129.0, asked 16-11-2026: "20/50/100/150/200 he kadhunch tak he nkoh aahe") no quick litres – on every site
              // the photos that fill no box (the vehicle with its driver, the register / the pump's bill – and the dashboard when no
              // reading is asked): side by side
              if (_shots) ...[
                const SizedBox(height: 12),
                Row(children: [
                  for (final (i, pk) in _loose(m).indexed) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: _shotTile(pk, wide: true))],
                ]),
                if (_aiNote.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(14)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.auto_awesome_outlined, color: C.blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_aiNote, style: const TextStyle(fontSize: 14, color: C.blue, height: 1.35, fontWeight: FontWeight.w500))),
                    ]),
                  ),
                Padding(
                    padding: const EdgeInsets.only(top: 6, left: 2),
                    child: Text(onComputer ? 'Chosen from a file of this computer – date, time and place are printed on each photo.' : 'Taken with the camera now – date, time and place are printed on each photo.',
                        style: const TextStyle(fontSize: 13, color: C.muted))),
              ],
              if (s.cardSite) ..._cardPart(s, q),      // (3.45.0) the ₹ and the card's balance
              if (bal != null || (s.offline && !s.cardSite))
                InfoLine(_stockLine(s, q, avail), key: const Key('issue-stock'), bad: bal != null && q != null && q > ((avail ?? double.infinity) - s.keptAt(source))),      // (3.85.0) what waits; no network
              _label('Driver / Operator', 'चालक'),
              _driverBox(s),
            ],
            // ---------- Diesel Inward ----------
            if (k.key == 'inward') ...[
              // (3.106.0) the bill's photos first – the bill number, the litres and the rate are read from them
              if (_billsHere) ...[
                _label('Bill copy', 'बिल कॉपी'),
                _bills(),
                if (_billNote.isNotEmpty)
                  Container(
                    key: const Key('bill-read'),
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(14)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.document_scanner_outlined, color: C.blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_billNote, style: const TextStyle(fontSize: 14, color: C.blue, height: 1.35, fontWeight: FontWeight.w500))),
                    ]),
                  ),
                Padding(
                    padding: const EdgeInsets.only(top: 6, left: 2),
                    child: Text(onComputer ? 'Photos of the bill – pick several at once from the files of this computer (up to 10).' : 'Photos of the bill – take them one after another with the camera, or pick several at once from the gallery (up to 10).',
                        style: const TextStyle(fontSize: 13, color: C.muted))),
              ],
              if (s.locations.length > 1) ...[_label('Received at', 'कुठे आले'), _chips<String>([for (final l in s.locations) (l, l)], source, (v) => setState(() => source = v))],
              _label('Pump name', 'पंप'),
              Autocomplete<String>(
                optionsBuilder: (v) => v.text.isEmpty ? s.pumps.take(8) : s.pumps.where((p) => p.toLowerCase().contains(v.text.toLowerCase())).take(8),
                onSelected: (v) => pump.text = v,
                fieldViewBuilder: (c, ctl, f, sub) => TextField(controller: ctl, focusNode: f, onChanged: (v) => pump.text = v, textCapitalization: TextCapitalization.words, decoration: InputDecoration(hintText: tr('Petrol pump'), prefixIcon: Icon(Icons.local_gas_station_outlined))),
              ),
              _unit == 'kg' ? _label('Kg', 'किलो') : _label('Litres', 'लिटर'),
              _qtyField(),
              _label(_unit == 'kg' ? 'Rate (₹ per kg)' : 'Rate (₹ per litre)', 'दर'),
              TextField(
                  controller: rate,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() => aiPut.remove(rate)),
                  decoration: InputDecoration(hintText: '0.00', prefixText: '₹ ', fillColor: aiPut.contains(rate) ? C.blueSoft : C.card, helperText: aiPut.contains(rate) ? tr('Read from the bill photo – check it') : null)),
              if ((asNum(rate.text) ?? 0) > 0 && (q ?? 0) > 0) InfoLine('Amount ₹ ${fmtNum((asNum(rate.text) ?? 0) * (q ?? 0))}', icon: Icons.currency_rupee_outlined),
              _label('Bill number', 'बिल नंबर'),
              TextField(
                  controller: billNo,
                  onChanged: (_) => setState(() => aiPut.remove(billNo)),
                  decoration: InputDecoration(hintText: tr('Optional'), fillColor: aiPut.contains(billNo) ? C.blueSoft : C.card, helperText: aiPut.contains(billNo) ? tr('Read from the bill photo – check it') : null)),
              _label('Bill date', 'बिल तारीख'),
              _box(
                onTap: () => _pickDate(bill: true),
                child: Row(children: [
                  const Icon(Icons.event_note_outlined, color: C.blue),
                  const SizedBox(width: 12),
                  Text(billDate.isEmpty ? 'Optional' : showDate(billDate), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: billDate.isEmpty ? C.faint : C.ink)),
                ]),
              ),
            ],
            // ---------- Diesel Transfer ----------
            if (k.key == 'transfer') ...[
              _label('From', 'कुठून'),
              if (s.mySources('Diesel Transfer').isEmpty) const InfoLine(_noSource, bad: true, help: false),
              _chips<String>([for (final l in s.mySources('Diesel Transfer')) (l, l)], from, (v) {
                setState(() {
                  from = v;
                  // (3.44.0, update-163) the To: a place of the same fuel (another than the From when there is one)
                  final tos = s.transferTos(v);
                  if (!tos.contains(to) || to == v) to = tos.firstWhere((l) => l != v, orElse: () => tos.isNotEmpty ? tos.first : to);
                });
                _balance();
              }),
              _label('To', 'कुठे'),
              _chips<String>([for (final l in s.transferTos(from)) (l, l)], to, (v) {
                setState(() => to = v);
                _balance();
              }),
              _unit == 'kg' ? _label('Kg', 'किलो') : _label('Litres', 'लिटर'),
              _qtyField(),
              _transferLive(),
            ],
            if (k.key != 'inward') ...[_label('Remark', 'शेरा'), TextField(controller: remark, decoration: InputDecoration(hintText: tr('Optional')))],
            // (3.274.0, Mechanical update-396 – "diesel transfer la pn photo …") up to 10, as the bill copies of an inward
            if (_xfer) ...[
              _label('Photos', 'फोटो'),
              _bills(),
              Padding(
                  padding: const EdgeInsets.only(top: 6, left: 2),
                  child: Text(onComputer ? 'Photos of the transfer – pick several at once from the files of this computer (up to 10).' : 'Photos of the transfer – take them one after another with the camera, or pick several at once from the gallery (up to 10).',
                      style: const TextStyle(fontSize: 13, color: C.muted))),
            ],
            if (issue && tcDue != null && ed == null) _tcBox(),      // (3.76.0, update-203)
            if (err.isNotEmpty) InfoLine(err, bad: true),
          ]),
        )),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(color: C.bg, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 12, offset: const Offset(0, -4))]),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: fillOf(k.color)),
              onPressed: busy ? null : _save,
              icon: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)) : const Icon(Icons.check_circle_outlined),
              label: Text(busy ? 'Saving…' : widget.fix != null ? tr('Send again ({0})').replaceFirst('{0}', widget.fix!.id) : _sends ? 'Send to verification' : ed == null ? 'Save ${k.en}' : 'Save the change'),
            ),
          ),
        ),
      ),
    );
  }
}

/// The machinery of the site on [date] (on site that day – update-115; empty = Active) – search by number, name, type or owner.
/// [only]: just these (several read from a number plate).
class MachinePicker extends StatefulWidget {
  const MachinePicker({super.key, this.date = '', this.only});
  final String date;
  final List<Machine>? only;
  @override
  State<MachinePicker> createState() => _MachinePickerState();
}

class _MachinePickerState extends State<MachinePicker> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final list = (widget.only ?? s.machines.where((m) => m.onSite(widget.date))).where((m) => q.isEmpty || m.matches(q)).take(100).toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * .86,
      child: Column(children: [
        const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Align(alignment: Alignment.centerLeft, child: TwoLang('Pick the machinery', 'यंत्र निवडा', size: 20, weight: FontWeight.w600))),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: TextField(autofocus: false, onChanged: (v) => setState(() => q = v), decoration: InputDecoration(hintText: tr('Number, name, type or owner'), prefixIcon: const Icon(Icons.search_rounded), fillColor: C.bg, enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none))),
        ),
        Expanded(
          child: list.isEmpty
              ? const EmptyState('Nothing found', 'Try a part of the number.', pic: 'construction')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final m = list[i];
                    return Press(
                      onTap: () => Navigator.pop(context, m),
                      radius: 18,
                      shadow: false,
                      padding: const EdgeInsets.all(10),
                      child: Row(children: [
                        Container(width: 52, height: 52, decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Pic(picOfType(m.type), size: 40)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(m.id, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                            Text([if (m.name.isNotEmpty && m.name != m.id) m.name, m.type, m.owner].where((e) => e.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13)),
                          ]),
                        ),
                        if (m.debit) const Pill('Debit', color: C.amber, bg: C.amberSoft),
                      ]),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

String _updateOf(String kind) => switch (kind) { 'issue' => 'updateDieselIssue', 'inward' => 'updateInward', _ => 'updateTransfer' };
String deleteOf(String kind) => switch (kind) { 'issue' => 'deleteDieselIssue', 'inward' => 'deleteInward', _ => 'deleteTransfer' };

/// Changes an entry of [k] (from the list); true when it was changed.
Future<bool> changeEntry(BuildContext context, Kind k, Map<String, dynamic> row) async => await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => EntryForm(kind: k, edit: row))) ?? false;

/// Opens a new entry of [k] ([no]: a Diesel Issue for this machinery); true when something was saved.
Future<bool> newEntry(BuildContext context, Kind k, {String no = '', Map<String, Object?> preset = const {}}) async =>
    await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => EntryForm(kind: k, no: no, preset: preset))) ?? false;

/// (3.14.0) The diesel history of a machinery up to [date] – its last 5 fills (null = could not be read; nothing is shown).
Future<Map?> dieselHistoryOf(Session s, String no, String date) async {
  try {
    final r = await s.api.call('dieselHistory', [{'no': no, 'date': date, 'limit': 5}]);
    return r is Map ? r : null;
  } catch (_) {
    return null;
  }
}

/// (3.14.0) The web's "Diesel history – <machinery>" card: last fill, last reading, this month, and the last fills.
class DieselHistoryCard extends StatelessWidget {
  const DieselHistoryCard(this.h, {super.key, required this.today});
  final Map h;
  final String today;

  @override
  Widget build(BuildContext context) {
    final rows = dhRows(h), total = (h['total'] as num?)?.toInt() ?? rows.length;
    String sd(Object? d) => showDate('${d ?? ''}');
    return Container(
      key: const Key('d-hist'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: C.amberSoft, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.history_outlined, size: 18, color: C.amber),
          const SizedBox(width: 6),
          Expanded(child: Text('Diesel history – ${h['no'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
        ]),
        const SizedBox(height: 4),
        Text(dhHead(h, today), style: const TextStyle(fontSize: 13, height: 1.35)),
        for (final x in rows)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${sd(x['date'])} · ${x['shift'] ?? ''} · ${dhRead(x)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  Text([x['source'], '${x['driver'] ?? ''}'.isEmpty ? '–' : x['driver'], x['id']].where((v) => '${v ?? ''}'.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 13, color: C.muted)),
                ]),
              ),
              Text('${fmt(x['qty'])} L', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ]),
          ),
        if (total > rows.length) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Last ${rows.length} of $total fills.', style: const TextStyle(fontSize: 13, color: C.muted))),
      ]),
    );
  }
}

/// A figure to 2 decimals (the web's r2).
num r2n(num v) => (v * 100).round() / 100;

/// (3.31.0) "Half-filled entry brought back · 6:05 PM" – "Start new".
class DraftLine extends StatelessWidget {
  const DraftLine({super.key, required this.at, required this.onNew, this.color = C.blue});
  final String at;
  final VoidCallback onNew;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        key: const Key('draft-back'),
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.history_outlined, color: C.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Half-filled entry brought back', mr: 'अर्धवट एन्ट्री परत आणली', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.blue)),
              Text(draftTime(at, SessionScope.read(context).clock()), style: const TextStyle(fontSize: 13, color: C.blue)),
            ]),
          ),
          TextButton(key: const Key('draft-new'), onPressed: onNew, style: TextButton.styleFrom(foregroundColor: color), child: const Text('Start new')),
        ]),
      );
}
