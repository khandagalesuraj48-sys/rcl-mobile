/* BILLING – the app's own screens (3.8.0) of the web's billing pages (Home → Billing): Machinery Billing (build the bills of a
 * period from the Log Book, the diesel and the BOQ – one bill per vendor or per machinery –, check them, Verify & Submit; the
 * company details on the bills; the month close of the Admin), RCL Drive (the saved bills and debit notes), Bill Summary,
 * Machinery Payments, Vendor Ledger and Vendor Outstanding – each by its access, as the web's tabs. The bills are the web's own
 * working (core/bill.dart); the server checks and saves them (billInit, billCorrections, verifyBills, submitBills …). */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;

import '../core/bill.dart';
import '../core/bill_reports.dart' show brMonthName;
import '../core/ds.dart';
import '../core/format.dart';
import '../core/fuel_debit.dart';
import '../core/lb_print.dart' show n2, fmt;
import '../core/log_edit.dart' show r2;
import '../core/net.dart' show w3;
import '../core/session.dart';
import '../ui/fields.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'bill_drive.dart';
import 'fuel_debit.dart';
import 'bill_money.dart';
import 'bill_print.dart';
import 'log_print.dart';
import '../ui/help.dart' show GuideButton;
import '../ui/ask_bot.dart';
import '../ui/motion.dart';
import '../ui/skeleton.dart';
import '../ui/royal.dart';

/// The billing pages and their access (as the web's tabs).
const kBillPages = [
  ('Machinery Billing', 'यंत्र बिलिंग', 'Machinery Billing', 'receipt', 'Build the bills of a period, check, submit'),
  ('Fuel Debit Check', 'इंधन डेबिट तपासणी', kFuelDebit, 'fuel_pump', 'Diesel given to parties and not debited yet'), // (3.271.0, Mechanical update-393)
  ('RCL Drive', 'RCL ड्राइव्ह', 'Saved Bills', 'clipboard', 'Saved bills and debit notes – view, print'),
  ('Bill Summary', 'बिल सारांश', 'Bill Summary', 'bar_chart', 'Net payable month-wise, the detail of every bill'),
  ('Machinery Payments', 'यंत्र पेमेंट', 'Machinery Payments', 'ledger', 'Payments and opening balances of vendors'),
  ('Vendor Ledger', 'vendor खाते', 'Vendor Ledger', 'ledger', 'One vendor: bills, notes, payments, balance'),
  ('Vendor Outstanding', 'vendor बाकी', 'Vendor Outstanding', 'office_building', 'Every vendor\'s balance and the month-end balances'),
];

/// The Fuel Debit Check is seen by who sees Machinery Billing – no access of its own (as the web's tab).
const kFuelDebit = 'Fuel Debit Check';
String billAccess(String page) => page == kFuelDebit ? 'Machinery Billing' : page;

bool seesBilling(Session s) => kBillPages.any((p) => s.canSee(billAccess(p.$3)));

Future<void> openBilling(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BillingHub()));

void openBillPage(BuildContext context, String access, {String vendor = '', String from = '', String to = ''}) {
  final Widget w = switch (access) {
    'Machinery Billing' => const BillMakeScreen(),
    kFuelDebit => const FuelDebitScreen(),
    'Saved Bills' => const DriveScreen(),
    'Bill Summary' => const BillSummaryScreen(),
    'Machinery Payments' => const PaymentsScreen(),
    'Vendor Ledger' => LedgerScreen(vendor: vendor, from: from, to: to),
    _ => const OutstandingScreen(),
  };
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
}

class BillingHub extends StatelessWidget {
  const BillingHub({super.key});
  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final list = kBillPages.where((p) => s.canSee(billAccess(p.$3))).toList();
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: const TwoLang('Billing', 'बिलिंग', size: 20, weight: FontWeight.w600)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        Text(s.siteName, style: const TextStyle(fontSize: 16, color: C.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        if (list.isEmpty) const EmptyState('No billing page for you yet', 'Ask the Admin for access to Machinery Billing.', pic: 'receipt'),
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Press(
              key: Key('bh-${p.$3}'),
              onTap: () => openBillPage(context, p.$3),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(width: 58, height: 58, decoration: BoxDecoration(color: C.purpleSoft, borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: Pic(p.$4, size: 40)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    TwoLang(p.$1, p.$2, size: 17, weight: FontWeight.w600),
                    const SizedBox(height: 2),
                    Text(p.$5, style: const TextStyle(fontSize: 13, color: C.muted)),
                  ]),
                ),
                if (!s.canEdit(billAccess(p.$3))) Pill('View', color: C.slate, bg: C.slateSoft),
                const Icon(Icons.chevron_right_rounded, color: C.faint),
              ]),
            ),
          ),
      ]),
    );
  }
}

String _lastMonthFrom(String today) {
  final t = parseKey(today);
  return dateKey(DateTime(t.year, t.month - 1, 1));
}

String _lastMonthTo(String today) {
  final t = parseKey(today);
  return dateKey(DateTime(t.year, t.month, 0));
}

const kBillNames = ['Sketchline Industries', 'Rachana Construction Limited'];

// =====================================================================================================================
//  MACHINERY BILLING
// =====================================================================================================================
class BillMakeScreen extends StatefulWidget {
  const BillMakeScreen({super.key});
  @override
  State<BillMakeScreen> createState() => _BillMakeScreenState();
}

class _BillMakeScreenState extends State<BillMakeScreen> {
  String from = '', to = '', billDate = '', co = kBillNames.first, per = 'vendor', err = '', lkDate = '';
  Map<String, dynamic>? init;
  final picked = <String, Set<String>>{};
  BillLogs? logs;
  List<Map<String, dynamic>> bills = [];
  String builtFrom = '', builtTo = '', builtCo = '';
  bool busy = false, showCo = false, loading = true;
  final _c = <String, TextEditingController>{};
  final _co = <String, TextEditingController>{};
  final _tcEdit = <String>{}; // (3.72.2, update-199) machinery whose month-end check is being entered again (Change)
  int _gen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (from.isNotEmpty) return;
    final s = SessionScope.read(context), t = s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
    from = _lastMonthFrom(t);
    to = _lastMonthTo(t);
    billDate = t;
    lkDate = s.closedUpto;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInit());
  }

  @override
  void dispose() {
    for (final c in [..._c.values, ..._co.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInit() async {
    final s = SessionScope.read(context);
    try {
      final d = ((await s.api.call('billInit')) as Map).cast<String, dynamic>();
      if (!mounted) return;
      d['vendors'] = d['vendors'] ?? [];
      d['lastNo'] = d['lastNo'] ?? {};
      setState(() {
        init = d;
        loading = false;
        err = '';
      });
      _fillCo();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        err = errText(e);
      });
    }
  }

  List<Map<String, dynamic>> get _vendors => [for (final v in (init?['vendors'] as List? ?? const []).whereType<Map>()) v.cast<String, dynamic>()];
  List<String> _ids(Map v) => [for (final m in (v['machines'] as List? ?? const []).whereType<Map>()) '${m['id']}'];

  Map get _settings => (init?['settings'] as Map?) ?? const {};

  void _fillCo() {
    final st = _settings, cos = (st['companies'] as Map?) ?? const {};
    TextEditingController c(String k, Object? v) {
      final x = _co.putIfAbsent(k, () => TextEditingController());
      x.text = '${v ?? ''}';
      return x;
    }

    c('project', st['project']);
    c('site', st['siteAddress']);
    for (final n in cos.keys) {
      final x = (cos[n] as Map?) ?? const {};
      for (final k in const ['address', 'gstin', 'pan', 'invPrefix', 'dnPrefix']) {
        c('$n|$k', x[k]);
      }
    }
  }

  // ---------- the vendors picked ----------
  String _pickText() {
    final names = picked.keys.where((n) => picked[n]!.isNotEmpty).toList(), all = _vendors.length;
    if (names.isEmpty) return 'Pick vendors';
    final part = names.where((n) => picked[n]!.length < _ids(_vendors.firstWhere((v) => v['name'] == n, orElse: () => const {})).length).toList();
    final nM = names.fold<int>(0, (a, n) => a + picked[n]!.length);
    if (names.length == 1) return '${names.first}${part.isNotEmpty ? ' – ${picked[names.first]!.join(', ')}' : ''}';
    if (names.length == all && part.isEmpty) return 'All vendors ($all)';
    return '${names.length} vendors, $nM machinery: ${names.join(', ')}';
  }

  Future<void> _pickVendors() async {
    await showSheet<void>(context: context, isScrollControlled: true, builder: (_) => _VendorSheet(vendors: _vendors, picked: picked));
    if (mounted) setState(() {});
  }

  // ---------- build ----------
  Future<void> _build() async {
    final s = SessionScope.read(context);
    if (from.isEmpty || to.isEmpty) return toast(context, 'Pick the period (From – To).', bad: true);
    if (to.compareTo(from) < 0) return toast(context, '"To" must be on or after "From".', bad: true);
    final p = {for (final e in picked.entries) if (e.value.isNotEmpty) e.key: [for (final v in _vendors) if (v['name'] == e.key) ..._ids(v).where(e.value.contains)]};
    p.removeWhere((k, v) => v.isEmpty);
    if (p.isEmpty) return toast(context, 'Pick at least one vendor / machinery (Vendors drop-down).', bad: true);
    if (init == null) await _loadInit();
    if (init == null || !mounted) return;
    setState(() => busy = true);
    try {
      final nos = [for (final v in _vendors) if (p.containsKey(v['name'])) ..._ids(v)];
      final res = await Future.wait([
        s.api.call('getLogBookList', [
          {'from': from, 'to': to, 'all': true}
        ]),
        s.api.call('logPrintExtra', [
          {'from': from, 'to': to, 'nos': nos}
        ]),
      ]);
      final l = BillLogs([for (final r in ((res[0] as Map)['rows'] as List? ?? const []).whereType<Map>()) r.cast<String, dynamic>()], from, to, (res[1] as Map?) ?? const {});
      final made = buildBills(init: init!, picked: p, per: per, from: from, to: to, company: co, billDate: billDate.isNotEmpty ? billDate : s.today, logs: l, machine: (no) => s.machine(no)?.m);
      await _corrLoad(s, made);
      await _oldLoad(s, made, bills);
      if (!mounted) return;
      for (final c in _c.values) {
        c.dispose();
      }
      _c.clear();
      setState(() {
        logs = l;
        bills = made;
        builtFrom = from;
        builtTo = to;
        builtCo = co;
        busy = false;
        _gen++;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, errText(e), bad: true);
    }
  }

  /// The differences of earlier bills (an entry of a submitted bill was changed): on the vendor's first bill of this batch.
  Future<void> _corrLoad(Session s, List<Map<String, dynamic>> list) async {
    final seen = <String>{};
    for (final b in list) {
      b['corr'] = <Map<String, dynamic>>[];
      b.remove('corrErr');
    }
    for (final b in list) {
      final g = '${(b['vendor'] as Map)['name']}'.toUpperCase() + '|${b['company']}';
      if (!seen.add(g)) continue;
      final grp = list.where((z) => '${(z['vendor'] as Map)['name']}'.toUpperCase() + '|${z['company']}' == g).toList();
      try {
        final r = (await s.api.call('billCorrections', [
          {
            'vendor': (b['vendor'] as Map)['name'],
            'company': b['company'],
            'bills': [
              for (final z in grp) {'from': z['from'], 'to': z['to'], 'machines': [for (final x in (z['machines'] as List).whereType<Map>()) x['no']]}
            ],
          }
        ])) as Map?;
        b['corr'] = [for (final z in ((r?['items'] as List?) ?? const []).whereType<Map>()) {...z.cast<String, dynamic>(), 'checked': false}];
      } catch (e) {
        b['corrErr'] = errText(e);
      }
      mbTotals(b);
    }
  }

  /* (3.271.0, Mechanical update-393 – his words: "A machine cha debit rahun gela … bill banawtana system ne sangawe") THE DIESEL OF THE PARTY NO BILL HAS DEBITED YET, and its machinery left out:
   * on the first bill of each party of the batch (`b['odl']`), each one chosen – taken here, or kept pending with the reason. The server refuses a bill with one not chosen. The web's mbOldLoad. */
  Map<String, Map<String, dynamic>> _old = {}; // party → { b: its bill, items, err }
  String _vk(Map b) => '${(b['vendor'] as Map)['name']}'.trim().toUpperCase();
  Map<String, dynamic>? _oldOf(Map b) {
    final o = _old[_vk(b)];
    return o != null && identical(o['b'], b) ? o : null;
  }

  Map<String, dynamic> _oldAt(Map b, Object? key) => mapsOf(b['odl']).firstWhere((l) => l['key'] == key, orElse: () => {});
  Map<String, dynamic> _oldTake(Map b, Map z) => {'key': z['key'], 'no': z['no'], 'm': z['m'], 'do': 'take', 'qty': z['qty'], 'rate': z['rate'], 'amount': b['round'] == true ? (_nm(z['qty']) * _nm(z['rate'])).round() : r2(_nm(z['qty']) * _nm(z['rate']))};
  List<Map<String, dynamic>> _oldLeft(Map b) => [for (final z in mapsOf(_oldOf(b)?['items'])) if ('${_oldAt(b, z['key'])['do'] ?? ''}'.isEmpty) z];
  void _oldPut(Map<String, dynamic> b, Map<String, dynamic> l) {
    b['odl'] = [for (final q in mapsOf(b['odl'])) if (q['key'] != l['key']) q, l];
    mbTotals(b);
  }

  Future<void> _oldLoad(Session s, List<Map<String, dynamic>> list, List<Map<String, dynamic>> before) async {
    final had = <String, Map<String, dynamic>>{for (final b in before) for (final l in mapsOf(b['odl'])) '${_vk(b)}|${l['key']}': l}, old = <String, Map<String, dynamic>>{};
    for (final b in list) {
      final vk = _vk(b);
      if (old.containsKey(vk)) {
        b.remove('odl');
        mbTotals(b);
        continue;
      }
      final o = old[vk] = {'b': b, 'items': <Map<String, dynamic>>[], 'err': ''};
      try {
        final r = await s.api.call('fuelDebitFor', [
          {
            'vendor': (b['vendor'] as Map)['name'],
            'company': b['company'],
            'bills': [
              for (final z in list)
                if (_vk(z) == vk) {'from': z['from'], 'to': z['to'], 'machines': [for (final x in mapsOf(z['machines'])) x['no']]}
            ],
          }
        ]);
        o['items'] = mapsOf((r as Map?)?['items']);
      } catch (e) {
        o['err'] = errText(e);
      }
      b['odl'] = [
        for (final z in mapsOf(o['items']))
          () {
            final h = had['$vk|${z['key']}'], d = '${h?['do'] ?? ''}';
            if (h != null && d.isNotEmpty && (d != 'take' || _nm(h['qty']) <= _nm(z['qty']))) return {...h, 'qty': d == 'take' ? h['qty'] : z['qty']};
            return z['kind'] == 'old' ? _oldTake(b, z) : <String, dynamic>{'key': z['key'], 'no': z['no'], 'm': z['m'], 'do': ''};
          }()
      ];
      mbTotals(b);
    }
    _old = old;
  }

  Future<String?> _oldWhy(String what) => askNote(context, 'Keep it pending?', body: [Text('$what stays in the Fuel Debit Check until a bill takes it.')], label: 'Reason', ok: 'Keep it pending', neededMsg: 'Type the reason.', max: 200);

  Future<void> _oldKeep(Map<String, dynamic> b, List<Map<String, dynamic>> list) async {
    final w = await _oldWhy(list.length > 1 ? 'All that is not chosen yet' : '${list.first['no']}${'${list.first['m'] ?? ''}'.isEmpty ? '' : ' ${brMonthName('${list.first['m']}')}'}');
    if (w == null || !mounted) return;
    setState(() {
      for (final z in list) {
        _oldPut(b, {'key': z['key'], 'no': z['no'], 'm': z['m'], 'do': 'keep', 'qty': z['qty'], 'why': w});
      }
      _gen++;
    });
  }

  Future<void> _oldSkip(Map<String, dynamic> b, Map<String, dynamic> z) async {
    final s = SessionScope.read(context);
    final w = await askNote(context, 'Not to be debited?', body: [Text('${z['no']} ${brMonthName('${z['m']}')} – ${fdL(z['qty'])} (${fdR(z['amount'])}) will not be debited to the party, in this bill or later.')], label: 'Reason', ok: 'Not to be debited', neededMsg: 'Type the reason.', max: 200, danger: true);
    if (w == null || !mounted) return;
    await _work(() async {
      await s.api.call('saveNotDebited', [
        {'no': z['no'], 'm': z['m'], 'why': w}
      ], true);
      await _oldLoad(s, bills, bills);
    });
  }

  /// a machinery left out comes into this bill: its BOQ and diesel are read, every bill worked out again (the web's mbAddMach)
  Future<void> _oldAdd(Map<String, dynamic> b, Object? no) async {
    final s = SessionScope.read(context), v = _vendors.firstWhere((x) => x['name'] == (b['vendor'] as Map)['name'], orElse: () => const {}), l = logs;
    final id = _ids(v).firstWhere((x) => x.toUpperCase() == '$no'.toUpperCase(), orElse: () => '');
    if (id.isEmpty || l == null) return toast(context, '$no is not in the list of this vendor – check it in Asset Master.', bad: true);
    await _work(() async {
      final nos = {for (final z in bills) ...[for (final x in z['picked'] as List) '$x'], id}.toList();
      final extra = (await s.api.call('logPrintExtra', [
        {'from': l.from, 'to': l.to, 'nos': nos}
      ])) as Map?;
      b['picked'] = [...(b['picked'] as List), id];
      b['partial'] = (b['picked'] as List).length < _ids(v).length;
      final nl = BillLogs(l.rows, l.from, l.to, extra ?? const {});
      for (final z in bills) {
        mbFill(z, nl, (n) => s.machine(n)?.m);
      }
      logs = nl;
      await _corrLoad(s, bills);
      await _oldLoad(s, bills, bills);
      if (mounted) toast(context, '$id is in this bill now.');
    });
  }

  Future<void> _work(Future<void> Function() f) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) {
      setState(() {
        busy = false;
        _gen++;
      });
    }
  }

  void _refill(Map<String, dynamic> b) => setState(() => mbFill(b, logs!, (no) => SessionScope.read(context).machine(no)?.m));

  TextEditingController _box(int i, String f, String v) => _c.putIfAbsent('$_gen|$i|$f', () => TextEditingController(text: v));

  /// (3.210.0, Mechanical update-335) the screen as it opens: last month, today's bill date, the first name on the bill, one bill per vendor,
  /// no vendor picked, no bill built (submitted bills stay in RCL Drive)
  void _fresh() {
    final s = SessionScope.read(context), t = s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
    setState(() {
      picked.clear();
      bills = [];
      logs = null;
      from = _lastMonthFrom(t);
      to = _lastMonthTo(t);
      billDate = t;
      co = kBillNames.first;
      per = 'vendor';
      showCo = false;
      _gen++;
    });
  }

  Future<void> _clear() async {
    if (bills.isNotEmpty && !await ask(context, 'Clear the bills built on this page?', 'What is typed here and not saved will be removed. Saved entries are not touched.', yes: 'Clear')) return;
    setState(() {
      picked.clear();
      bills = [];
      logs = null;
    });
  }

  // ---------- print ----------
  Future<String> _sheets(Map<String, dynamic> b, String cls, String logo) async {
    final s = SessionScope.read(context), l = logs;
    final lb = l == null ? '' : billLogSheets(s, b, l.rows, l.from, l.to, l.extra, logo: logo);
    return billSheets(b, cls, logo: logo) + lb;
  }

  Future<void> _preview([int? one]) async {
    if (bills.isEmpty) return;
    final logo = await logoFor(builtCo);
    final list = one == null ? bills : [bills[one]];
    final pages = StringBuffer();
    var anyLb = false;
    for (final b in list) {
      final p = await _sheets(b, ' draft', logo);
      if (p.contains('class="lbsheet"')) anyLb = true;
      pages.write(p);
    }
    if (!mounted) return;
    await showBillPrint(context, 'Bill preview – ${showDate(builtFrom)} to ${showDate(builtTo)}', '$pages', withLb: anyLb, foot: builtCo);
  }

  Future<void> _logPrint(List<Map<String, dynamic>> list) async {
    final l = logs, s = SessionScope.read(context);
    if (l == null) return;
    final nos = {for (final b in list) for (final m in (b['machines'] as List).whereType<Map>()) '${m['no']}'.toUpperCase()};
    final rows = l.rows.where((r) => nos.contains('${r['no']}'.toUpperCase())).toList();
    if (rows.isEmpty) return toast(context, 'No Log Book entries for these machinery in these dates.', bad: true);
    String k(Object? no) => '$no'.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final idle = {for (final b in list) for (final m in (b['machines'] as List).whereType<Map>()) k(m['no']): b['idlePaid'] != false};
    final rateBy = {
      for (final b in list)
        if ((num.tryParse('${b['dieselRate'] ?? ''}') ?? 0) > 0)
          for (final m in (b['machines'] as List).whereType<Map>()) k(m['no']): num.parse('${b['dieselRate']}')
    };
    final one = list.length == 1 ? (num.tryParse('${list.first['dieselRate'] ?? ''}') ?? 0) : 0;
    await printLogBook(context, s, rows: rows, from: l.from, to: l.to, idle: idle, rateBy: rateBy, dieselRate: one > 0 ? one : 0, fig: lbFig(list));
  }

  // ---------- Verify & Submit ----------
  Future<void> _submit() async {
    final s = SessionScope.read(context);
    if (bills.isEmpty) return;
    if (!s.canEdit('Machinery Billing')) return toast(context, 'You have View access only for Machinery Billing.', bad: true);
    final noIdle = bills.where((b) => (num.tryParse('${b['idleDays']}') ?? 0) > 0 && !b.containsKey('idlePaid')).toList();
    if (noIdle.isNotEmpty) {
      await tellLines(context, 'Idle days – Paid or Not paid?', [
        'These bills have Idle days in the Log Book. Choose Paid or Not paid in the Idle days of each bill, then verify again:',
        for (final b in noIdle) '${(b['vendor'] as Map)['name']}${b['partial'] == true ? ' (${(b['picked'] as List).join(', ')})' : ''} – ${b['idleDays']} Idle day(s)',
      ]);
      return;
    }
    setState(() => busy = true);
    try {
      final v = (await s.api.call('verifyBills', [
        {'bills': bills}
      ])) as Map;
      final res = [for (final x in (v['bills'] as List? ?? const []).whereType<Map>()) x.cast<String, dynamic>()];
      if (!mounted) return;
      setState(() => busy = false);
      final good = res.where((x) => !_bad(x)).length, bad = res.where(_bad).toList();
      if (good == 0) {
        await _checks('Cannot submit – please correct', res, top: 'Correct the ✖ points (Log Book, Diesel, BOQ, Master, bill details), then Build bills again and verify.', alert: true);
        return;
      }
      final okBills = [for (var i = 0; i < bills.length && i < res.length; i++) if (!_bad(res[i])) bills[i]];
      final go = await _checks('Verification – $good of ${res.length} bill${res.length == 1 ? '' : 's'} ready', res,
          foot: [if (bad.isNotEmpty) '${bad.length} bill(s) with ✖ will not be submitted: ${bad.map((x) => x['vendor']).join(', ')}.', 'Submitted bills are saved exactly as they are and cannot be changed later.'], yes: 'Submit $good bill${good == 1 ? '' : 's'}');
      if (!go || !mounted) return;
      await _send(s, okBills);
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, errText(e), bad: true);
    }
  }

  bool _bad(Map x) => (num.tryParse('${x['bad'] ?? 0}') ?? 0) > 0 || x['bad'] == true;

  Map<String, dynamic> _pack(List<Map<String, dynamic>> ok, bool? keep) => {
        'bills': [
          for (final b in ok) {'vendor': (b['vendor'] as Map)['name'], 'company': b['company'], 'billNo': b['billNo'], 'from': b['from'], 'to': b['to'], 'billDate': b['billDate'], 'net': billPay(b), 'data': {...b, 'edited': false}}
        ],
        'confirm': keep != null,
      };

  Future<void> _send(Session s, List<Map<String, dynamic>> ok) async {
    setState(() => busy = true);
    try {
      var res = ((await s.api.call('submitBills', [_pack(ok, null)], true)) as Map).cast<String, dynamic>();
      if (!mounted) return;
      if (res['ok'] != true && res['errors'] is List) {
        setState(() => busy = false);
        await tellLines(context, 'Not submitted', [for (final e in res['errors'] as List) '$e']);
        return;
      }
      if (res['ok'] != true && res['duplicates'] is List) {
        setState(() => busy = false);
        final dups = [for (final d in (res['duplicates'] as List).whereType<Map>()) d];
        final keep = await _askDup(dups);
        if (keep == null || !mounted) return;
        if (!keep) {
          final dupIdx = [for (final d in dups) d['i']];
          final nx = <String, num>{};
          for (var k = 0; k < ok.length; k++) {
            if (!dupIdx.contains(k)) continue;
            final b = ok[k], nk = '${(b['vendor'] as Map)['name']}'.toUpperCase() + '|${b['company']}';
            nx[nk] = (nx[nk] ?? (num.tryParse('${(init?['lastNo'] as Map?)?[nk] ?? 0}') ?? 0)) + 1;
            b['billNo'] = '${nx[nk]!.toInt()}';
          }
          setState(() => _gen++);
        }
        setState(() => busy = true);
        res = ((await s.api.call('submitBills', [_pack(ok, keep)], true)) as Map).cast<String, dynamic>();
        if (!mounted) return;
        if (res['ok'] != true) {
          setState(() => busy = false);
          await tellLines(context, 'Not submitted', [for (final e in (res['errors'] as List? ?? const ['Try again.'])) '$e']);
          return;
        }
      }
      final saved = [for (final x in (res['saved'] as List? ?? const []).whereType<Map>()) x];
      for (var k = 0; k < saved.length && k < ok.length; k++) {
        ok[k]['rev'] = saved[k]['rev'];
        ok[k]['billId'] = saved[k]['id'];
      }
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, '${saved.length} bill(s) verified and submitted.');
      // (3.210.0, Mechanical update-335 – his words: "last verify and submit zal ki fresh from open houde bill banwayla … bill submit alert nantr")
      // every bill built was submitted: after the alert the screen as it opens; some bills with ✖ not submitted – as before
      final l0 = logs;
      if (ok.length == bills.length) _fresh();
      _loadInit();
      // the submitted bills exactly as saved – with Print
      final got = await Future.wait([
        for (final x in saved)
          s.api
              .call('getBills', [
                {'id': x['id']}
              ])
              .then<Map?>((r) => ((r as Map)['bills'] as List).first as Map)
              .catchError((Object _) => null)
      ]);
      final logo = await logoFor(builtCo);
      final pages = StringBuffer();
      var anyLb = false;
      for (final b in got.whereType<Map>()) {
        final data = <String, dynamic>{'dnNo': b['dnNo'], ...((b['data'] as Map?) ?? const {}).cast<String, dynamic>(), 'billNo': b['billNo'], 'rev': b['rev']};
        final l = l0;
        var lb = ''; // (3.32.0) each bill's Log Book from the evidence saved with it; else (no evidence) the Log Book built
        try {
          final x = await savedBillLog(s, b);
          if (x.fixed && x.rows.isNotEmpty) lb = await savedBillLogSheets(s, b, data, x, logo: logo);
        } catch (_) {
          lb = '';
        }
        if (lb.isEmpty) lb = l == null ? '' : billLogSheets(s, {...data, 'company': b['company']}, l.rows, l.from, l.to, data['avgTank'] == null ? ({...l.extra}..remove('avgChecks')) : l.extra, logo: logo); // (3.276.0, update-397) a bill submitted before keeps its average
        if (lb.isNotEmpty) anyLb = true;
        pages.write(billSheets(data, '', logo: logo) + lb);
      }
      if (pages.isEmpty || !mounted) return;
      await showBillPrint(context, 'Submitted bill${got.length == 1 ? '' : 's'} – ${showDate(builtFrom)} to ${showDate(builtTo)}', '$pages', withLb: anyLb, foot: builtCo);
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, errText(e), bad: !isSent(e));
    }
  }

  Future<bool?> _askDup(List<Map> dups) {
    var keep = true;
    return popDialog<bool>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (dc, set) => AlertDialog(
          title: Text('Already submitted'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('These vendors already have a submitted bill for the same period:'),
            const SizedBox(height: 6),
            for (final d in dups)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• ${d['vendor']}: ${[for (final x in (d['existing'] as List? ?? const []).whereType<Map>()) 'RA Bill ${x['billNo']}${(num.tryParse('${x['rev']}') ?? 0) != 0 ? ' rev ${x['rev']}' : ''} of ${showDate('${x['billDate']}')} (₹${n2(x['net'])}, ${x['status']})'].join('; ')}', style: const TextStyle(fontSize: 14)),
              ),
            const SizedBox(height: 6),
            Text('The new bill will also be saved and the older one marked Superseded.', style: const TextStyle(color: C.muted)),
            for (final o in const [(true, 'Keep the same bill number (saved as a revision)'), (false, 'Give a new bill number')])
              ListTile(
                key: Key('dup-${o.$1 ? 'keep' : 'new'}'),
                contentPadding: EdgeInsets.zero,
                onTap: () => set(() => keep = o.$1),
                leading: Icon(keep == o.$1 ? Icons.radio_button_checked_outlined : Icons.radio_button_off_outlined, color: keep == o.$1 ? C.green : C.faint),
                title: Text(o.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dc), child: Text('Cancel')),
            FilledButton(key: const Key('dup-ok'), style: FilledButton.styleFrom(minimumSize: const Size(110, 46)), onPressed: () => Navigator.pop(dc, keep), child: Text('Submit')),
          ],
        ),
      ),
    );
  }

  String _partyLine(Map b, Map z) {
    final bill = z['here'] == true ? 'in this bill' : '${z['bill'] ?? ''}'.isNotEmpty ? 'RA ${z['bill']}' : _nm((z['work'] as Map?)?['days']) > 0 ? 'NOT BILLED' : 'no work';
    final old = [
      for (final q in mapsOf(z['old']))
        () {
          final l = mapsOf(b['odl']).firstWhere((l) => l['no'] == z['no'] && l['m'] == q['m'], orElse: () => {});
          return l['do'] == 'take' ? '${fdL(l['qty'])} of ${brMonthName('${q['m']}')} taken here' : '${fdL(q['qty'])} of ${brMonthName('${q['m']}')} pending';
        }()
    ];
    return '• ${z['no']} – ${fdWork(z['work'])}${_nm(z['given']) > 0 ? ' · diesel ${fdL(z['given'])}' : ''} · $bill${old.isEmpty ? '' : ' · ${old.join(', ')}'}';
  }

  /// The server's checks of every bill (✔ ⚠ ✖).
  Future<bool> _checks(String title, List<Map<String, dynamic>> res, {String top = '', List<String> foot = const [], String yes = 'OK', bool alert = false}) async =>
      await popDialog<bool>(
        context: context,
        builder: (dc) => AlertDialog(
          title: Text(title),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (top.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(top)),
            for (var i = 0; i < res.length; i++) _checkCard(res[i], i < bills.length ? bills[i] : const {}),
            for (final f in foot) Padding(padding: const EdgeInsets.only(top: 6), child: Text(f, style: TextStyle(fontSize: 14, color: f.contains('✖') ? C.red : C.muted))),
          ]),
          actions: [
            if (!alert) TextButton(onPressed: () => Navigator.pop(dc, false), child: Text('Cancel')),
            FilledButton(key: const Key('vf-ok'), style: FilledButton.styleFrom(minimumSize: const Size(110, 46)), onPressed: () => Navigator.pop(dc, !alert), child: Text(yes)),
          ],
        ),
      ) ??
      false;

  Widget _checkCard(Map x, Map b) {
    final bad = num.tryParse('${x['bad'] ?? 0}') ?? 0, warn = num.tryParse('${x['warn'] ?? 0}') ?? 0;
    final col = bad > 0 ? C.red : warn > 0 ? C.amber : C.greenDark, bg = bad > 0 ? C.redSoft : warn > 0 ? C.amberSoft : C.greenSoft;
    const icon = {'ok': '✔', 'warn': '⚠', 'bad': '✖'};
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${x['vendor']}${b['partial'] == true ? ' (${(b['picked'] as List).join(', ')})' : ''} – RA Bill ${'${x['billNo'] ?? ''}'.isNotEmpty ? x['billNo'] : '–'} – Net ₹${mbA(b, x['net'])}', style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(bad > 0 ? '✖ ${fmt(bad)} problem${bad == 1 ? '' : 's'} – cannot submit' : warn > 0 ? '⚠ OK with ${fmt(warn)} note${warn == 1 ? '' : 's'}' : '✔ All correct', style: TextStyle(color: col, fontWeight: FontWeight.w600)),
        if (mapsOf(x['party']).isNotEmpty) ...[
          // (3.271.0, Mechanical update-393) every machinery of this party in these dates – the web's vfParty
          const SizedBox(height: DS.s1),
          Text('All machinery of this party in these dates', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          for (final z in mapsOf(x['party'])) Text(_partyLine(b, z), style: TextStyle(fontSize: 13, color: z['here'] == true || '${z['bill'] ?? ''}'.isNotEmpty || _nm((z['work'] as Map?)?['days']) == 0 ? C.ink : C.red)),
        ],
        for (final c in (x['checks'] as List? ?? const []).whereType<Map>())
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('${icon[c['s']] ?? '•'} ${c['t']}', style: TextStyle(fontSize: 13, color: c['s'] == 'bad' ? C.red : c['s'] == 'warn' ? C.amber : C.ink)),
          ),
      ]),
    );
  }

  // ---------- company details / month close ----------
  Future<void> _saveCo() async {
    final s = SessionScope.read(context), cos = <String, Map<String, String>>{};
    for (final n in ((_settings['companies'] as Map?) ?? const {}).keys) {
      cos['$n'] = {for (final k in const ['address', 'gstin', 'pan', 'invPrefix', 'dnPrefix']) k: _co['$n|$k']?.text.trim() ?? ''};
    }
    setState(() => busy = true);
    try {
      final st = await s.api.call('saveBillSettings', [
        {'project': _co['project']?.text.trim() ?? '', 'siteAddress': _co['site']?.text.trim() ?? '', 'companies': cos}
      ], true);
      if (!mounted) return;
      setState(() {
        busy = false;
        init?['settings'] = st;
      });
      _fillCo();
      toast(context, 'Company details saved.');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, errText(e), bad: !isSent(e));
    }
  }

  Future<void> _lock(bool close) async {
    final s = SessionScope.read(context);
    if (close && lkDate.isEmpty) return toast(context, 'Select a Date.', bad: true);
    final ok = close
        ? await ask(context, 'Close entries up to ${showDate(lkDate)}?', 'No diesel, Log Book, tank-check or breakdown entry dated on or before ${showDate(lkDate)} can then be added, changed or deleted by anyone – until you reopen it here. Submit the bills of that period first.', yes: 'Close')
        : await ask(context, 'Reopen the closed period?', 'Entries of every date can be changed again${s.closedUpto.isNotEmpty ? ' (now closed up to ${showDate(s.closedUpto)})' : ''}. A bill that was submitted may then no longer match its entries – build it again after the correction.', yes: 'Reopen');
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      final r = (await s.api.call('saveBooksLock', [
        {'upto': close ? lkDate : ''}
      ], true)) as Map;
      s.closedUpto = '${r['upto'] ?? ''}';
      if (!mounted) return;
      setState(() {
        busy = false;
        lkDate = s.closedUpto;
      });
      toast(context, close ? 'Entries up to ${showDate(s.closedUpto)} are closed.' : 'Reopened – nothing is closed now.');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, errText(e), bad: !isSent(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context), can = s.canEdit('Machinery Billing');
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), title: const TwoLang('Machinery Billing', 'यंत्र बिलिंग', size: 20, weight: FontWeight.w600), actions: withAsk([const GuideButton('bill'), IconButton(tooltip: tr('Refresh'), onPressed: _loadInit, icon: const Icon(Icons.refresh_rounded))])),
      bottomNavigationBar: bills.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: const BoxDecoration(color: C.card, border: Border(top: BorderSide(color: C.line))),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(key: const Key('mb-preview'), style: kSmallBtn, onPressed: busy ? null : () => _preview(), icon: const Icon(Icons.visibility_outlined, size: 20), label: Text('Preview', maxLines: 1))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(key: const Key('mb-logbook'), style: kSmallBtn, onPressed: busy ? null : () => _logPrint(bills), icon: const Icon(Icons.menu_book_rounded, size: 20), label: Text('Log Book', maxLines: 1))),
                  ]),
                  const SizedBox(height: 8),
                  SizedBox(width: double.infinity, child: FilledButton.icon(key: const Key('mb-submit'), style: FilledButton.styleFrom(minimumSize: const Size(0, 50)), onPressed: busy || !can ? null : _submit, icon: const Icon(Icons.verified_outlined), label: Text('Verify & Submit', maxLines: 1))),
                ]),
              ),
            ),
      body: loading
          ? ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 30), children: [Skeleton.list(rows: 4, lead: false)])
          : ListView(key: const Key('mb-list'), padding: const EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
              if (err.isNotEmpty) InfoLine(err, bad: true),
              if (s.admin) _lockCard(s),
              _filters(s, can),
              if (showCo && can) _coCard(),
              if (bills.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Bills – ${bills.length} vendor${bills.length == 1 ? '' : 's'}', key: const Key('mb-title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                Text('${showDate(builtFrom)} to ${showDate(builtTo)} · $builtCo', style: const TextStyle(fontSize: 13, color: C.muted)),
                const SizedBox(height: 8),
                for (var i = 0; i < bills.length; i++) _billCard(i, bills[i]),
              ],
            ]),
    );
  }

  Widget _card(List<Widget> children, {Key? key, Color? bg}) => Container(
        key: key,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg ?? C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _lockCard(Session s) => _card(key: const Key('lk-card'), bg: C.slateSoft, [
        Text('Month close', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        Text('Admin only. After the bills of a month are submitted, close the month: no diesel, Log Book, tank-check or breakdown entry dated on or before the date can then be added, changed or deleted – by anyone. Bills, debit notes and payments are not closed.', style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
        const SizedBox(height: 8),
        DateField(key: const Key('lk-date'), label: 'Entries are closed up to', value: lkDate, onChanged: (v) => setState(() => lkDate = v)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton(key: const Key('lk-save'), onPressed: busy ? null : () => _lock(true), child: Text('Close up to this date')),
          OutlinedButton(key: const Key('lk-open'), style: kSmallBtn, onPressed: busy ? null : () => _lock(false), child: Text('Reopen (close nothing)')),
        ]),
        const SizedBox(height: 6),
        Text(s.closedUpto.isNotEmpty ? 'Now closed up to ${showDate(s.closedUpto)}.' : 'Nothing is closed now.', key: const Key('lk-now'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ]);

  Widget _filters(Session s, bool can) {
    final t = s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
    return _card([
      Text('Pick the period and the vendors – one bill (one page) per vendor, all its machinery in it. Preview to check; Verify & Submit – the system checks each bill against the Log Book, diesel and BOQ, then submits and opens it to print.', style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: DateField(key: const Key('mb-from'), label: 'From', value: from, clear: false, onChanged: (v) => setState(() => from = v))),
        const SizedBox(width: 8),
        Expanded(child: DateField(key: const Key('mb-to'), label: 'To', value: to, clear: false, onChanged: (v) => setState(() => to = v))),
      ]),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        ActionChip(key: const Key('mb-this'), label: Text('This month'), onPressed: () => setState(() {
              from = '${t.substring(0, 8)}01';
              to = t;
            })),
        ActionChip(key: const Key('mb-last'), label: Text('Last month'), onPressed: () => setState(() {
              from = _lastMonthFrom(t);
              to = _lastMonthTo(t);
            })),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: DateField(key: const Key('mb-date'), label: 'Bill Date', value: billDate, onChanged: (v) => setState(() => billDate = v))),
        const SizedBox(width: 8),
        Expanded(child: PickField(key: const Key('mb-co'), label: 'Name on the bill', value: co, items: kBillNames, onChanged: (v) => setState(() => co = v))),
      ]),
      const SizedBox(height: 10),
      Text('Vendors (Rental / Hired / Debit)', style: const TextStyle(fontSize: 13, color: C.muted)),
      const SizedBox(height: 4),
      Press(
        key: const Key('mb-vendors'),
        radius: 14,
        shadow: false,
        padding: const EdgeInsets.all(12),
        onTap: _vendors.isEmpty ? null : _pickVendors,
        child: Row(children: [
          Expanded(child: Text(_vendors.isEmpty ? 'No Rental / Hired / Debit vendor with machinery yet.' : _pickText(), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: picked.values.any((x) => x.isNotEmpty) ? C.ink : C.muted))),
          const Icon(Icons.expand_more_rounded, color: C.muted),
        ]),
      ),
      const SizedBox(height: 8),
      PickField(
        key: const Key('mb-per'),
        label: 'One bill per',
        value: per == 'vendor' ? 'Vendor – its picked machinery in one bill' : 'Machinery – a separate bill for each',
        items: const ['Vendor – its picked machinery in one bill', 'Machinery – a separate bill for each'],
        onChanged: (v) => setState(() => per = v.startsWith('Vendor') ? 'vendor' : 'machine'),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(key: const Key('mb-build'), onPressed: busy ? null : _build, icon: const Icon(Icons.receipt_long_outlined), label: Text(busy ? 'Building…' : 'Build bills')),
        OutlinedButton(key: const Key('mb-clear'), style: kSmallBtn, onPressed: busy ? null : _clear, child: Text('Clear')),
        if (can) OutlinedButton(key: const Key('mb-co-btn'), style: kSmallBtn, onPressed: () => setState(() => showCo = !showCo), child: Text('Company details')),
      ]),
    ]);
  }

  Widget _coCard() {
    final cos = ((_settings['companies'] as Map?) ?? const {}).keys.map((k) => '$k').toList();
    TextEditingController c(String k) => _co.putIfAbsent(k, () => TextEditingController());
    return _card(key: const Key('mb-co-card'), [
      TextBox(label: 'Project Name (printed on every bill)', controller: c('project'), maxLines: 3),
      const SizedBox(height: 8),
      TextBox(label: 'Site Address (a separate line on every bill – same for Sketchline and Rachana)', controller: c('site'), maxLines: 3),
      for (final n in cos) ...[
        const SizedBox(height: 12),
        Text(n, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextBox(label: 'Address (as per GST)', controller: c('$n|address'), maxLines: 2),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: TextBox(label: 'GSTIN', controller: c('$n|gstin'), upper: true)),
          const SizedBox(width: 8),
          Expanded(child: TextBox(label: 'PAN', controller: c('$n|pan'), upper: true)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: TextBox(label: 'Tax Invoice no. starts with', controller: c('$n|invPrefix'), hint: 'e.g. SLI/VTR/RA-')),
          const SizedBox(width: 8),
          Expanded(child: TextBox(label: 'Debit Note no. starts with', controller: c('$n|dnPrefix'), hint: 'e.g. SLI/VTR/DN-')),
        ]),
      ],
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: FilledButton(key: const Key('mbs-save'), onPressed: busy ? null : _saveCo, child: Text('Save company details'))),
    ]);
  }

  // ---------- one bill ----------
  Widget _billCard(int i, Map<String, dynamic> b) {
    final v = (b['vendor'] as Map?) ?? const {}, warns = [for (final w in (b['warnings'] as List? ?? const [])) '$w'];
    final ne = billNoEntry(b), corr = [for (final z in (b['corr'] as List? ?? const []).whereType<Map>()) z], dnOpen = [for (final n in (b['dnOpen'] as List? ?? const []).whereType<Map>()) n];
    final dns = [for (final n in (b['dns'] as List? ?? const []).whereType<Map>()) n];
    final ms = [for (final m in (b['machines'] as List? ?? const []).whereType<Map>()) m];
    final idleDays = num.tryParse('${b['idleDays'] ?? 0}') ?? 0, hasDiesel = ms.any((x) => (num.tryParse('${x['debitQty'] ?? 0}') ?? 0) + (num.tryParse('${x['excessQty'] ?? 0}') ?? 0) > 0);
    final auto = ms.isNotEmpty ? ms.first['autoRate'] : 0, j = num.tryParse('${b['J'] ?? 0}') ?? 0;
    Widget fig(String k, String v, {bool strong = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(k, style: TextStyle(fontSize: 14, color: strong ? C.ink : C.muted, fontWeight: strong ? FontWeight.w600 : FontWeight.w500))),
            Text(v, style: TextStyle(fontSize: strong ? 18 : 14, fontWeight: strong ? FontWeight.w600 : FontWeight.w600, color: color ?? C.ink)),
          ]),
        );
    return Padding(
      key: Key('mb-bill-$i'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
      color: C.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: warns.isEmpty ? C.line : C.amber)),
      child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${v['name']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              if (b['partial'] == true) Text((b['picked'] as List).join(', '), style: const TextStyle(fontSize: 13, color: C.muted)),
              Text('${ms.length} machinery', style: const TextStyle(fontSize: 13, color: C.muted)),
            ]),
          ),
          warns.isEmpty ? Pill('OK', color: C.greenDark, bg: C.greenSoft) : Pill('${warns.length} to check', color: C.amber, bg: C.amberSoft),
        ]),
        if (ne.isNotEmpty) _note('⚠ Diesel issued on a day with no Log Book entry: $ne. It is counted in this bill.', C.amber, C.amberSoft),
        if (warns.isNotEmpty) _note(['⚠ To check before submitting:', for (final w in warns) '• $w'].join('\n'), C.amber, C.amberSoft, key: Key('mb-warn-$i')),
        if (ms.any((m) => m['tc'] is Map && (m['tc'] as Map)['need'] == true)) _tcCard(i, b, [for (final m in ms) if (m['tc'] is Map && (m['tc'] as Map)['need'] == true) m]),
        if ('${b['corrErr'] ?? ''}'.isNotEmpty) _note('⚠ Earlier bills could not be checked: ${b['corrErr']}', C.red, C.redSoft),
        if (corr.isNotEmpty) ...[
          _note('Earlier bills changed – tick each one after checking (it is taken in this bill; without it the bill is not submitted):', C.blue, C.blueSoft),
          for (final z in corr)
            CheckboxListTile(
              key: Key('mb-corr-$i-${z['key']}'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: z['checked'] == true,
              onChanged: (on) => setState(() => z['checked'] = on == true),
              title: Text('RA Bill ${z['billNo']}${(num.tryParse('${z['rev']}') ?? 0) != 0 ? ' rev ${z['rev']}' : ''} · ${z['no']} (${showDate('${z['from']}')} to ${showDate('${z['to']}')})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                  '${corrCalc(z).replaceAll('<br>', '\n').replaceAll(RegExp(r'<[^>]+>'), '')} → ${z['kind'] == 'Credit' ? 'Credit Note' : 'Debit Note'} ${corrSgn(z['kind'] == 'Credit' ? (num.tryParse('${z['total']}') ?? 0) : -(num.tryParse('${z['total']}') ?? 0))}${(num.tryParse('${z['gst'] ?? 0}') ?? 0) != 0 || (num.tryParse('${z['tds'] ?? 0}') ?? 0) != 0 ? ' (incl. GST ${fmt(z['gstPct'])}%, TDS ${fmt(z['tdsPct'])}%)' : ''}',
                  style: const TextStyle(fontSize: 13)),
            ),
        ],
        if (dnOpen.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('Debit notes to deduct:', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          for (final n in dnOpen)
            CheckboxListTile(
              key: Key('mb-dn-$i-${n['id']}'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: dns.any((z) => z['id'] == n['id']),
              onChanged: (on) => setState(() {
                final keep = [for (final z in dns) if (z['id'] != n['id']) z];
                if (on == true) keep.add({'id': n['id'], 'no': n['no'], 'date': n['date'], 'total': n['total']});
                b['dns'] = keep;
                mbTotals(b);
              }),
              title: Text('${n['no']} · ₹${n2(n['total'])}', style: const TextStyle(fontSize: 14)),
            ),
        ],
        const Divider(height: 18),
        if (idleDays > 0)
          Row(children: [
            Expanded(child: Text('Idle days: ${fmt(idleDays)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
            SizedBox(
              width: 170,
              child: PickField(
                key: Key('mb-idle-$i'),
                label: 'Pay them in this bill?',
                value: !b.containsKey('idlePaid') ? 'choose…' : b['idlePaid'] == true ? 'Paid' : 'Not paid',
                items: const ['choose…', 'Paid', 'Not paid'],
                onChanged: (x) {
                  if (x == 'choose…') {
                    b.remove('idlePaid');
                  } else {
                    b['idlePaid'] = x == 'Paid';
                  }
                  _refill(b);
                },
              ),
            ),
          ]),
        ..._oldBox(i, b), // (3.271.0, Mechanical update-393) the diesel no bill has debited yet, the machinery left out
        fig('Workdone (A)', mbA(b, b['A'])),
        _calcBox(i, b, ms),      // (3.208.0, Mechanical update-330) how the work done is counted, as on the bill
        fig('Diesel ded. (B)', _nm((b['xd'] as Map?)?['dsl']) > 0 || (b['xd'] as Map?)?['dX'] != null ? '(${mbA(b, b['B'])}) – in line X' : mbA(b, b['B'])),
        if (hasDiesel)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Focus(
              onFocusChange: (on) {
                if (!on) _rate(b, _box(i, 'dr', ''));
              },
              child: TextField(
                key: Key('mb-dr-$i'),
                controller: _box(i, 'dr', (num.tryParse('${b['dieselRate'] ?? ''}') ?? 0) > 0 ? '${b['dieselRate']}' : ''),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                onSubmitted: (_) => _rate(b, _box(i, 'dr', '')),
                decoration: InputDecoration(isDense: true, labelText: tr('Diesel rate ₹/L of this bill'), hintText: '${n2(auto)} auto', helperText: tr('Empty = automatic: the higher of the average rate of the period and the last purchase rate.'), helperMaxLines: 3),
              ),
            ),
          ),
        Row(children: [
          Expanded(
            child: TextField(
              key: Key('mb-c-$i'),
              controller: _box(i, 'c', (num.tryParse('${b['C'] ?? 0}') ?? 0) != 0 ? '${b['C']}' : ''),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              onChanged: (x) => setState(() {
                b['C'] = num.tryParse(x) ?? 0;
                mbTotals(b);
              }),
              decoration: InputDecoration(isDense: true, labelText: tr('Other ded. (C)'), hintText: '0'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: Key('mb-cr-$i'),
              controller: _box(i, 'cr', '${b['cReason'] ?? ''}'),
              onChanged: (x) => setState(() => b['cReason'] = x),
              decoration: InputDecoration(isDense: true, labelText: tr('Reason for C'), hintText: tr('reason')),
            ),
          ),
        ]),
        _xdBox(i, b), // (3.244.0, Mechanical update-364) the contractor's invoice
        // (3.203.0, Mechanical update-325) the party's own bill: after the debit (as before) or without it – the full work done; not with his invoice typed
        if ((num.tryParse('${b['B'] ?? 0}') ?? 0) + (num.tryParse('${b['C'] ?? 0}') ?? 0) > 0 && billXdBlank(b['xd'])) ...[
          const SizedBox(height: 8),
          Text("The party's own bill", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          SegmentedButton<bool>(
            key: Key('mb-pf-$i'),
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: false, label: Text('After the debit', mr: 'डेबिट वजा करून')), ButtonSegment(value: true, label: Text('Without the debit', mr: 'डेबिट वजा न करता'))],
            selected: {b['pFull'] == true},
            onSelectionChanged: (x) => setState(() {
              b['pFull'] = x.first;
              mbTotals(b);
            }),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(b['pFull'] == true ? 'Without the debit – the full work done (A)' : 'After the debit (A − B − C) – as the company', style: TextStyle(fontSize: 13, color: C.muted)),
          ),
        ],
        const SizedBox(height: 4),
        if (billXdOn(b))
          ..._xdRows(i, b, fig) // (3.244.0, Mechanical update-364) D, S, GST, G, H, X, I – as the Abstract of Bill
        else ...[
          ..._taxHow(b, fig),      // (3.208.0, Mechanical update-330) the value for GST and TDS; how GST and TDS are counted
          if (billPf(b)) ...[
            fig("Net payable as per the party's bill", mbA(b, b['I'])),
            _how(_netHow(b)),
            fig('Other debit – the party billed without the debit', '− ${mbA(b, b['L'])}', color: C.red),
            fig('Net Payable', mbA(b, b['M']), strong: true, color: C.greenDark),
          ] else ...[
            fig('Net Payable', mbA(b, b['I']), strong: true, color: C.greenDark),
            _how(_netHow(b)),
          ],
        ],
        if (_nm(b['O']) != 0) _how('Diesel debit of earlier months: ${odlSay(b)} – ₹${mbA(b, b['O'])}, taken off after the net payable'), // (3.271.0, Mechanical update-393)
        if (j != 0) fig('${j > 0 ? 'less' : 'add'} notes ${mbA(b, j.abs())} · balance', mbA(b, b['K']), strong: true),
        const SizedBox(height: 6),
        TextField(
          key: Key('mb-no-$i'),
          controller: _box(i, 'no', '${b['billNo'] ?? ''}'),
          onChanged: (x) => setState(() => b['billNo'] = x.trim()),
          decoration: InputDecoration(
            isDense: true,
            labelText: tr('RA Bill No'),
            hintText: b['firstBill'] == true ? tr('first bill – type no.') : null,
            helperText: b['firstBill'] == true ? tr('First bill of this vendor under this name – type its RA bill number; after this the next number comes by itself') : null,
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          OutlinedButton.icon(key: Key('mb-papers-$i'), style: kSmallBtn, onPressed: () => _preview(i), icon: const Icon(Icons.description_outlined), label: Text('Papers')),
          OutlinedButton.icon(key: Key('mb-lb-$i'), style: kSmallBtn, onPressed: () => _logPrint([b]), icon: const Icon(Icons.menu_book_rounded), label: Text('Log Book')),
        ]),
      ]),
      ),
      ),
    );
  }

  List<Widget> _oldBox(int i, Map<String, dynamic> b) {
    final o = _oldOf(b);
    if (o == null) return const [];
    if ('${o['err']}'.isNotEmpty) return [_note('The diesel still to be debited could not be checked: ${o['err']}', C.red, C.redSoft, key: Key('mb-od-err-$i'))];
    final items = mapsOf(o['items']), dec = [for (final z in items) if ('${_oldAt(b, z['key'])['do'] ?? ''}'.isNotEmpty) z], ask = _oldLeft(b), sup = SessionScope.read(context).superAdmin;
    if (items.isEmpty) return const [];
    String mon(Map z) => '${z['m'] ?? ''}'.isEmpty ? '' : brMonthName('${z['m']}');
    Widget num2(Map<String, dynamic> z, Map<String, dynamic> l, String f, String label) => SizedBox(
          width: 118,
          child: Focus(
            onFocusChange: (on) {
              if (!on) _oldNum(b, z, l, f, _box(i, 'od-$f-${z['key']}', '').text);
            },
            child: TextField(
              key: Key('mb-od-$f-$i-${z['key']}'),
              controller: _box(i, 'od-$f-${z['key']}', '${l[f]}'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              textAlign: TextAlign.right,
              onSubmitted: (t) => _oldNum(b, z, l, f, t),
              decoration: InputDecoration(isDense: true, labelText: tr(label)),
            ),
          ),
        );
    return [
      if (dec.isNotEmpty)
        Container(
          key: Key('mb-od-$i'),
          margin: const EdgeInsets.only(bottom: DS.s2),
          padding: const EdgeInsets.all(DS.s3),
          decoration: BoxDecoration(color: C.greenSoft, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: C.green)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Diesel debit – earlier months / machinery left out', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            for (final z in dec) ...(() {
              final l = _oldAt(b, z['key']), t = l['do'] == 'take';
              return <Widget>[
                const SizedBox(height: DS.s2),
                Row(children: [
                  if (z['kind'] != 'work')
                    SizedBox(
                      width: 40,
                      child: Checkbox(
                        key: Key('mb-odck-$i-${z['key']}'),
                        value: t,
                        onChanged: (on) {
                          if (on == true) {
                            setState(() {
                              _oldPut(b, _oldTake(b, z));
                              _gen++;
                            });
                          } else {
                            _oldKeep(b, [z]);
                          }
                        },
                      ),
                    ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${z['no']}${mon(z).isEmpty ? '' : ' · ${mon(z)}'}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      if ('${z['late'] ?? ''}'.isNotEmpty) Text('entered after RA ${z['late']}', style: const TextStyle(fontSize: 13, color: C.muted)),
                      if (!t) Text('${z['kind'] == 'work' ? 'Billed separately' : '${fdL(z['qty'])} kept pending'} – ${l['why'] ?? ''}', style: const TextStyle(fontSize: 13, color: C.muted)),
                    ]),
                  ),
                  if (t) Text('₹ ${mbA(b, l['amount'])}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  if (!t)
                    TextButton(
                      key: Key('mb-odx-$i-${z['key']}'),
                      onPressed: () => setState(() => _oldPut(b, {'key': z['key'], 'no': z['no'], 'm': z['m'], 'do': ''})),
                      child: Text('Change'),
                    ),
                ]),
                if (t) Padding(padding: const EdgeInsets.only(top: DS.s1), child: Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [num2(z, l, 'qty', 'Litres'), num2(z, l, 'rate', 'Rate ₹/L')])),
              ];
            })(),
          ]),
        ),
      for (final z in ask)
        Container(
          key: Key('mb-odask-$i-${z['key']}'),
          margin: const EdgeInsets.only(bottom: DS.s2),
          padding: const EdgeInsets.all(DS.s3),
          decoration: BoxDecoration(color: C.amberSoft, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: C.amber)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
                '${z['kind'] == 'work' ? '${z['no']}${fdNoLog(z['work']) ? ' – company diesel given in these dates, no Log Book entry, not in this bill.' : ' – worked in these dates (${fdWork(z['work'])} of work), not in this bill.'}' : z['kind'] == 'left' ? '${z['no']} – not in this bill${z['work'] is Map ? ' (${fdWork(z['work'])} of work)' : ''}. Its ${fdL(z['qty'])} of ${mon(z)} (${fdR(z['amount'])}) will stay undebited.' : '${z['no']} – ${fdL(z['qty'])} of ${mon(z)} (${fdR(z['amount'])}) is still pending.'} What to do?',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: DS.s2),
            Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
              if (z['kind'] != 'old') OutlinedButton(key: Key('mb-odadd-$i-${z['key']}'), style: kSmallBtn, onPressed: busy ? null : () => _oldAdd(b, z['no']), child: Text('Add ${z['no']} to this bill')),
              if (z['kind'] != 'work')
                OutlinedButton(
                    key: Key('mb-odtake-$i-${z['key']}'),
                    style: kSmallBtn,
                    onPressed: () => setState(() {
                          _oldPut(b, _oldTake(b, z));
                          _gen++;
                        }),
                    child: Text(z['kind'] == 'left' ? 'Take only its diesel debit in this bill' : 'Take it in this bill')),
              OutlinedButton(key: Key('mb-odkeep-$i-${z['key']}'), style: kSmallBtn, onPressed: () => _oldKeep(b, [z]), child: Text(z['kind'] == 'old' ? 'Keep it pending' : 'Bill it separately – keep it pending')),
              if (sup && z['kind'] != 'work') OutlinedButton(key: Key('mb-odskip-$i-${z['key']}'), style: kSmallBtn, onPressed: busy ? null : () => _oldSkip(b, z), child: Text('Not to be debited (Super Admin)')),
            ]),
          ]),
        ),
      if (ask.length > 1) Align(alignment: Alignment.centerLeft, child: TextButton(key: Key('mb-odall-$i'), onPressed: () => _oldKeep(b, ask), child: Text('Keep all ${ask.length} pending – one reason'))),
    ];
  }

  void _oldNum(Map<String, dynamic> b, Map<String, dynamic> z, Map<String, dynamic> l, String f, String t) {
    final v = r2(num.tryParse(t.trim()) ?? 0);
    if (v == _nm(l[f])) return;
    if (f == 'qty' ? !(v > 0 && v <= _nm(z['qty'])) : !(v >= 0.01 && v < 1000)) {
      toast(context, f == 'qty' ? 'Litres: more than 0 and up to ${fmt(z['qty'])} L (what is pending).' : 'Rate: type ₹ per litre.', bad: true);
      setState(() => _gen++);
      return;
    }
    setState(() {
      final n = {...l, f: v};
      n['amount'] = b['round'] == true ? (_nm(n['qty']) * _nm(n['rate'])).round() : r2(_nm(n['qty']) * _nm(n['rate']));
      _oldPut(b, n);
    });
  }

  /* (3.208.0, Mechanical update-330 – his words: "ethe mala working days kiti rate total same calculation disawet gst kiti tds kiti jas bill war
   * diste tas"; his picture approved: "banaw") the bill says how it is counted, as the web's step 3 (App.html mbwCalc): each machinery with its
   * Log Book days; each line's days / quantity × rate = amount (a Monthly rent ÷ its month's days or ÷ 26; a month stopped at 26 said); a BOQ
   * item with no work as 0; Workdone (A); the value for GST and TDS; GST, TDS and the net payable with their working. Words only – the figures
   * are the bill's own (mbMachine, mbTotals). */
  static const _units = {'Days': 'days', 'Hrs': 'hr', 'KM': 'km', 'Trips': 'trips', 'Night trips': 'night trips'};
  static const _mons = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String _month(Object? ym) => '$ym'.length >= 7 ? '${_mons[(int.tryParse('$ym'.substring(5, 7)) ?? 1) - 1]} ${'$ym'.substring(0, 4)}' : '$ym';
  String _kindWord(Object? basis) => basis == 'Per Hour' ? 'hr' : basis == 'Per KM' ? 'km' : basis == 'Per Trip' ? 'trips' : 'days';
  num _nm(Object? v) => num.tryParse('${v ?? 0}') ?? 0;
  String _logDays(Map b, Map m) {
    final paid = b['idlePaid'] != false, idle = _nm(m['idleDays']), nights = _nm(m['nights']), hol = _nm(m['holidays']);
    return 'Log Book: ${['Day ${fmt(_nm(m['workDays']))}', if (nights != 0) 'Night ${fmt(nights)}', if (idle != 0) paid ? 'of them Idle ${fmt(idle)}' : 'Idle ${fmt(idle)} (not paid)', if (hol != 0) 'Holiday / Breakdown ${fmt(hol)} (not paid)'].join(' · ')}';
  }

  /* (3.244.0, Mechanical update-364 – his words: "MI FKT CONTRACTOR BASIC TYACHI GST HE 2 NCH TAKEL OK SYSYTEAM TE BGHUN AUTO KAREL"; his approved
   * picture entry_2_invoice_more_phone) THE CONTRACTOR'S INVOICE in the bill: his Invoice No, date, Basic, CGST and SGST as written on his invoice;
   * the bill stays the system's; his invoice beside the system's and what is above it – the Excess Debit, its own Debit Note, taken off after GST
   * and TDS; his invoice less: red, the bill is not submitted (the server refuses it too). Empty = the bill as before. The web's mbXdBox. */
  Widget _xdBox(int i, Map<String, dynamic> b) {
    final x = (b['xd'] as Map?) ?? const {}, blank = billXdBlank(b['xd']), on = billXdOn(b), word = billXdWord(b), half = fmt(_nm(b['gstPct']) / 2);
    String v(String k) => x[k] == null ? '' : '${x[k]}';
    void put(String k, Object v) => setState(() {
          final m = <String, dynamic>{...((b['xd'] as Map?) ?? const {}).cast<String, dynamic>(), k: v};
          b['xd'] = m;
          mbTotals(b);
        });
    Object numOf(String t) => t.trim().isEmpty ? '' : (num.tryParse(t.trim()) ?? t.trim());
    Widget numBox(String k, String key, String label) => TextField(
          key: Key('$key-$i'),
          controller: _box(i, key, v(k)),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          textAlign: TextAlign.right,
          onChanged: (t) => put(k, numOf(t)),
          decoration: InputDecoration(isDense: true, labelText: tr(label)),
        );
    Widget card(String head, List<Object?> vals, {bool ex = false, Key? key}) => Container(
          key: key,
          margin: const EdgeInsets.only(top: DS.s2),
          padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2, DS.s3, DS.s2),
          decoration: BoxDecoration(color: ex ? C.inset : C.card, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: C.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(head, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ex ? C.bad : C.ink)),
            for (final (k, l) in const ['Basic', 'CGST', 'SGST', 'Total'].indexed)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(children: [
                  Expanded(child: Text(k == 0 || k == 3 ? l : '$l $half%', style: TextStyle(fontSize: 13, color: C.muted, fontWeight: k == 3 ? FontWeight.w600 : FontWeight.w500))),
                  Text(n2(vals[k]), style: TextStyle(fontSize: 14, fontWeight: k == 3 || ex ? FontWeight.w600 : FontWeight.w600, color: ex ? C.bad : C.ink)),
                ]),
              ),
          ]),
        );
    return Container(
      key: Key('mb-xd-$i'),
      margin: const EdgeInsets.only(top: DS.s2),
      padding: const EdgeInsets.all(DS.s3),
      decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: word.isNotEmpty && x['full'] == true ? C.line : C.track)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text("Contractor's invoice", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          if (!blank) Text(word.isNotEmpty ? (x['less'] == true ? 'less' : 'to fill') : mbA(b, x['X']), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: word.isNotEmpty ? C.red : C.muted)),
        ]),
        Text('Type it as written on his invoice – the system compares it with this bill by itself · empty = the bill as today', style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: DS.s2),
        LayoutBuilder(builder: (context, cs) {
          final cols = cs.maxWidth >= 560 ? 3 : 2, w = (cs.maxWidth - DS.s2 * (cols - 1)) / cols;
          return Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
            SizedBox(
              width: w,
              child: TextField(key: Key('mb-xno-$i'), controller: _box(i, 'mb-xno', v('no')), onChanged: (t) => put('no', t), decoration: InputDecoration(isDense: true, labelText: tr('Invoice No'))),
            ),
            SizedBox(width: w, child: DateField(key: Key('mb-xdt-$i'), label: 'Invoice date', value: v('date'), onChanged: (t) => put('date', t))),
            SizedBox(width: w, child: numBox('S', 'mb-xs', 'Basic ₹')),
            SizedBox(width: w, child: numBox('cE', 'mb-xc', 'CGST ₹')),
            SizedBox(width: w, child: numBox('cF', 'mb-xg', 'SGST ₹')),
            SizedBox(
              width: w,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Total with GST', style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                Text(blank ? '–' : '₹ ${n2(x['G'])}', key: Key('mb-xdg-$i'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]);
        }),
        const SizedBox(height: DS.s2),
        TextField(
          key: Key('mb-xr-$i'),
          controller: _box(i, 'mb-xr', v('rem')),
          inputFormatters: [LengthLimitingTextInputFormatter(300)],
          onChanged: (t) => put('rem', t),
          decoration: InputDecoration(isDense: true, labelText: w3('Remark (printed on the Debit Note)', 'शेरा (Debit Note वर छापला जाईल)', 'टिप्पणी (Debit Note पर छपेगी)')),
        ), // (Mechanical update-381)
        if (x['full'] == true) ...[
          card('His invoice ${v('no')}', [x['S'], x['cE'], x['cF'], x['G']], key: Key('mb-xd-his-$i')),
          card('As per the system (D – Log Book & BOQ)', [billXdW(b), x['aHalf'], x['aHalf'], x['aG']], key: Key('mb-xd-sys-$i')),
          if (on) card(x['dX'] != null ? 'Excess' : 'Excess – Debit Note', [x['exB'], x['exC'], x['exS'], r2(_nm(x['exB']) + _nm(x['exC']) + _nm(x['exS']))], ex: true, key: Key('mb-xd-ex-$i')),
        ],
        if (word.isNotEmpty)
          x['full'] != true
              ? Padding(padding: const EdgeInsets.only(top: DS.s2), child: Text("Contractor's invoice: $word", key: Key('mb-xd-hint-$i'), style: const TextStyle(fontSize: 13, color: C.amber, fontWeight: FontWeight.w600)))
              : _note(
                  x['less'] == true
                      ? '✗ His invoice (Basic ₹${n2(x['S'])}, total with GST ₹${n2(x['G'])}) is LESS than this bill as per the system (D ₹${n2(billXdW(b))}, total with GST ₹${n2(x['aG'])}) – the bill cannot be submitted. Get a corrected invoice from the contractor.'
                      : '✗ This bill is not above ₹0 – nothing to compare it with; leave his invoice empty.',
                  C.red,
                  C.redSoft,
                  key: Key('mb-xd-bad-$i'))
        else if (on)
          _note(
              x['dX'] != null
                  ? '✓ Line X ₹${n2(x['X'])} = the difference of the two bills: ${_xdDsl(x)}${billXdEx(x) != 0 ? ' + ${_xdExc(x)}' : ''} – ${billXdEx(x) != 0 ? 'two separate Debit Notes, each' : 'its own Debit Note,'} taken off once.'
                  : _nm(x['dsl']) > 0
                  ? '✓ Line X ₹${n2(x['X'])} = ${billXdEx(x) != 0 ? 'the excess with GST ₹${n2(billXdEx(x))} + ' : ''}the diesel ₹${n2(x['dsl'])} (no GST) – ${billXdEx(x) != 0 ? 'two separate Debit Notes, each' : 'its own Debit Note,'} taken off once, after GST and TDS.'
                  : _nm(x['X']) != 0
                  ? '✓ His invoice is more by ₹${n2(x['X'])} (₹${n2(x['exB'])} + CGST ₹${n2(x['exC'])} + SGST ₹${n2(x['exS'])}) – the Excess Debit Note is made by itself and taken off in line X, after GST and TDS.'
                  : '✓ His invoice is the same as this bill – no Excess Debit.',
              C.greenDark,
              C.greenSoft,
              key: Key('mb-xd-ok-$i')),
      ]),
    );
  }

  // (3.271.0, Mechanical update-387 / 389) the two parts of line X in words
  String _xdDsl(Map x) => 'Diesel debit ₹${n2(x['dX'])}';
  String _xdExc(Map x) => '${xdExName(x)} ₹${n2(billXdEx(x))}';

  /// (3.244.0, Mechanical update-364) the lines under the invoice when it is filled – as the Abstract of Bill: D, S, GST, G, H, X, I (the web's mbXdRows).
  List<Widget> _xdRows(int i, Map<String, dynamic> b, Widget Function(String, String, {bool strong, Color? color}) fig) {
    final x = b['xd'] as Map, xx = _nm(x['X']), gst = r2(_nm(x['cE']) + _nm(x['cF'])), t = _nm(b['tdsPct']), th = _nm(x['tH']), ah = _nm(x['aHalf']), dsl = _nm(x['dsl']), ex = billXdEx(x), nw = x['dX'] != null, rem = '${x['rem'] ?? ''}'.trim().isEmpty ? '' : ' · ${'${x['rem']}'.trim()}';
    String a(Object? v) => mbA(b, v);
    return [
      fig('Net Work Done (D)', a(nw ? billXdW(b) : b['D'])),
      _how(nw
          ? '${_nm(b['C']) != 0 ? 'A − C = ₹${a(b['A'])} − ₹${a(b['C'])}' : 'A'} · as per the system; the debit is in line X'
          : dsl > 0
          ? 'A${_nm(b['C']) != 0 ? ' − C = ₹${a(b['A'])} − ₹${a(b['C'])}' : ' = ₹${a(b['A'])}'} · as per the system; the diesel (B) is in line X'
          : 'A − B − C = ₹${a(b['A'])} − ₹${a(b['B'])} − ₹${a(b['C'])} · as per the system'),
      fig("Contractor's Basic (S)", a(x['S'])),
      _how('his invoice ${x['no']} dated ${showDate('${x['date']}')}'),
      fig('GST – as on his invoice', '+ ${a(gst)}'),
      _how('CGST ₹${n2(x['cE'])} + SGST ₹${n2(x['cF'])}'),
      fig('Total with GST (G)', a(x['G'])),
      _how('S + GST = ₹${a(x['S'])} + ₹${a(gst)}'),
      fig('TDS (H)', '${th != 0 ? '− ' : ''}${a(th)}', color: th != 0 ? C.red : null),
      _how(t == 0 ? 'no TDS on this bill' : '${fmt(t)}% × S ₹${a(x['S'])} = ₹${a(th)} – on the same amount as the GST'),
      if (nw) ...[
        fig('Total debit – Debit Note${ex != 0 ? 's' : ''} (X)', '− ${n2(xx)}', color: C.red),
        _how('${_xdDsl(x)}${ex != 0 ? ' + ${_xdExc(x)}' : ''}$rem'),
      ] else if (xx != 0) ...[
        fig(dsl > 0 ? (ex != 0 ? 'Excess debit + diesel debit (X)' : 'Diesel debit (X)') : 'Excess debit – Debit Note (X)', '− ${a(xx)}', color: C.red),
        _how(dsl > 0
            ? '${ex != 0 ? 'Excess ₹${n2(x['exB'])} + GST ₹${n2(r2(_nm(x['exC']) + _nm(x['exS'])))} + ' : ''}diesel ₹${n2(dsl)} (no GST) = ₹${n2(xx)}${'${x['rem'] ?? ''}'.trim().isEmpty ? '' : ' · ${'${x['rem']}'.trim()}'}'
            : '₹${n2(x['exB'])} + CGST ₹${n2(x['exC'])} + SGST ₹${n2(x['exS'])} = ₹${n2(xx)}${'${x['rem'] ?? ''}'.trim().isEmpty ? '' : ' · ${'${x['rem']}'.trim()}'}'),
      ],
      KeyedSubtree(key: Key('mb-xd-net-$i'), child: fig('Net Payable', nw ? n2(x['I']) : a(x['I']), strong: true, color: C.greenDark)),
      _how(nw ? 'G − H${xx != 0 ? ' − X' : ''} = ₹${a(x['G'])} − ₹${a(th)}${xx != 0 ? ' − ₹${n2(xx)}' : ''} · the ERP\'s own net' : 'G − H${xx != 0 ? ' − X' : ''} = ₹${a(x['G'])} − ₹${a(th)}${xx != 0 ? ' − ₹${a(xx)}' : ''} · check: D ₹${a(b['D'])} + GST ${fmt(b['gstPct'])}% ₹${a(r2(2 * ah))} − TDS ₹${a(th)}${dsl > 0 ? ' − diesel ₹${a(dsl)}' : ''} = ₹${a(r2(_nm(b['D']) + 2 * ah - th - dsl))}'),
    ];
  }

  Widget _how(String t) => t.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(bottom: DS.s1), child: Text(t, style: const TextStyle(fontSize: 13, color: C.muted)));

  String _netHow(Map b) => '₹${mbA(b, b['D'])}${_nm(b['E']) + _nm(b['F']) != 0 ? ' + GST ₹${mbA(b, r2(_nm(b['E']) + _nm(b['F'])))}' : ''}${_nm(b['H']) != 0 ? ' − TDS ₹${mbA(b, b['H'])}' : ''}';

  List<Widget> _taxHow(Map<String, dynamic> b, Widget Function(String, String, {bool strong, Color? color}) fig) {
    final d = _nm(b['D']), g = _nm(b['gstPct']), t = _nm(b['tdsPct']), cmp = b['cmp'] != null, on = d > 0;
    return [
      fig('Value for GST and TDS', mbA(b, d)),
      _how('${cmp ? "A – the party's bill, without the debit" : 'A − B − C = ₹${mbA(b, b['A'])} − ₹${mbA(b, b['B'])} − ₹${mbA(b, b['C'])}'}${on ? '' : ' – not above 0: no GST, no TDS'}'),
      fig('GST', g != 0 ? mbA(b, r2(_nm(b['E']) + _nm(b['F']))) : '–'),
      _how(g == 0 ? 'no GST on this bill' : on ? 'CGST ${fmt(g / 2)}% × ₹${mbA(b, d)} = ₹${mbA(b, b['E'])} + SGST ${fmt(g / 2)}% × ₹${mbA(b, d)} = ₹${mbA(b, b['F'])}' : 'CGST + SGST ${fmt(g)}% – none, the value is not above 0'),
      fig('TDS', mbA(b, b['H'])),
      _how(t == 0 ? 'no TDS on this bill' : on ? '${fmt(t)}% × ₹${mbA(b, d)} = ₹${mbA(b, b['H'])}' : '${fmt(t)}% – none, the value is not above 0'),
    ];
  }

  Widget _calcBox(int i, Map<String, dynamic> b, List<Map> ms) {
    final boq = ((logs?.extra ?? const {})['boq'] as Map?) ?? const {};
    String key(Object? no) => '$no'.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    String money(Object? v) => '₹${mbA(b, v)}';
    final many = ms.length > 1, rows = <Widget>[];
    Widget line(String what, List<String> how, String qty, String amt, {bool zero = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: DS.s1),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(what, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: zero ? C.muted : C.ink)),
                if (qty.isNotEmpty) Text(qty, style: const TextStyle(fontSize: 13, color: C.muted)),
                for (final h in how) Text(h, style: const TextStyle(fontSize: 13, color: C.muted)),
              ]),
            ),
            const SizedBox(width: DS.s2),
            Text(amt, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: zero ? C.muted : C.ink)),
          ]),
        );
    Widget sum(String k, String v) => Padding(
          padding: const EdgeInsets.only(top: DS.s1),
          child: Row(children: [Expanded(child: Text(k, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))), Text(v, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))]),
        );
    for (final m in ms) {
      final items = <Map>[];
      for (final d in ((boq[key(m['no'])] as Map?) ?? const {}).values) {
        for (final it in ((d is Map ? d['items'] : null) as List? ?? const []).whereType<Map>()) {
          if (!items.any((x) => x['name'] == it['name'])) items.add(it);
        }
      }
      rows.add(Padding(
        padding: const EdgeInsets.only(top: DS.s2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${m['no']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          Text(_logDays(b, m), style: const TextStyle(fontSize: 13, color: C.muted)),
        ]),
      ));
      final used = <String>{}, said = <String>{}, lines = [for (final x in (m['lines'] as List? ?? const []).whereType<Map>()) x];
      for (final l in lines) {
        final unit = '${l['unit'] ?? ''}', item = '${l['item'] ?? ''}', note = '${l['note'] ?? ''}', d26 = note == '26-day month', monthly = _nm(l['monthly']), rate = _nm(l['rate']);
        final base = item.isNotEmpty ? item : unit == 'Days' ? (monthly > 0 ? 'Monthly rent' : 'Per day') : unit == 'Hrs' ? 'Per hour' : unit == 'KM' ? 'Per KM' : unit == 'Night trips' ? 'Night trip' : unit == 'Trips' ? 'Per trip' : unit;
        final how = <String>[if (unit == 'Days' && monthly > 0 && rate > 0) '₹${n2(monthly)} ÷ ${d26 ? 26 : (monthly / rate).round()} = ₹${n2(rate)} a day'];
        if (l['ot'] == true) how.add('${fmt(l['qty'])} hr of overtime in the Log Book (its overtime From – To) × its rate of Asset Master');      // (3.225.0, Mechanical update-357)
        if ((num.tryParse('${l['min'] ?? ''}') ?? 0) > 0) {
          // (3.242.0, Mechanical update-361) the days of this work billed its whole first hour – the web's mbwCalc
          final ds = [for (final z in (m['minHr'] as List? ?? const []).whereType<Map>()) if ('${z['n'] ?? ''}' == item) '${showDate('${z['d']}').substring(0, 5)} ${fmt(z['q'])} hr worked → 1 hr'];
          how.add('Minimum First Hour Billing (Asset Master): ${ds.join(', ')} – above 1 hour as before');
        }
        if (l['again'] != null && l['again'] != false) {
          // (3.271.0, Mechanical update-386) the First Hour again for each entry of the day
          how.add('First Hour again for each entry of the day: ${[for (final z in mapsOf(m['fhAgain'])) if ('${z['n'] ?? ''}' == item) '${showDate('${z['d']}').substring(0, 5)} ${[for (final h in z['h'] as List) fmt(h)].join(' + ')} hr'].join(', ')}');
        }
        final cw = item.isNotEmpty ? 'I:$item' : 'L';
        if (d26 && said.add(cw)) {
          for (final c in (m['cut26'] as List? ?? const []).whereType<Map>().where((c) => c['what'] == cw)) {
            how.add('${_month(c['month'])}: ${fmt(c['days'])} days in the Log Book → 26 paid = the full Monthly rent');
          }
        }
        if (item.isNotEmpty) used.add(item);
        rows.add(line('$base${d26 ? ' – 26-day month' : note.isNotEmpty ? ' – $note' : ''}', how, '${fmt(l['qty'])} ${_units[unit] ?? unit} × ₹${n2(rate)}', money(l['amount'])));
      }
      final zero = items.where((it) => !used.contains('${it['name']}')).toList();
      for (final it in zero) {
        rows.add(line('${it['name']}', const ['none in the Log Book for these dates'], '0 ${_kindWord(it['basis'])} × ${(it['slabs'] as List? ?? const []).isNotEmpty ? 'slabs' : '₹${n2(it['rate'])}'}', money(0), zero: true));
      }
      if (lines.isEmpty && zero.isEmpty) rows.add(line('nothing to bill for these dates', const [], '', money(0), zero: true));
      if (many) rows.add(sum('${m['no']}', money(m['amount'])));
    }
    rows.add(const Divider(height: DS.s3));
    rows.add(sum('Workdone (A)', money(b['A'])));
    return Container(
      key: Key('mb-calc-$i'),
      margin: const EdgeInsets.only(top: DS.s1, bottom: DS.s2),
      padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2, DS.s3, DS.s2),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('How the work done is counted – as on the bill', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.muted)),
        ...rows,
      ]),
    );
  }

  /* (3.72.2, Mechanical update-199) THE MONTH-END TANK CHECK on the bill (the web's "Tank check" box): for each machinery that needs
   * one – what should be in its tank as per the standard, and the diesel found (Save; "Change" to enter it again). Saved
   * (saveBillTankCheck – the server works the figure out again), the dates' data is read again and every bill is worked out again. */
  Widget _tcCard(int i, Map<String, dynamic> b, List<Map> ms) {
    String f(Object? v) => fmt(v);
    return Container(
      key: Key('mb-tc-$i'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: C.greenSoft, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Tank check (month end) – ${showDate('${b['to']}')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.greenDark)),
        Text('diesel found in the tank', style: const TextStyle(fontSize: 13, color: C.muted)),
        for (final m in ms) ...(() {
          final t = m['tc'] as Map, no = '${m['no']}', k = no.toUpperCase(), edit = t['missing'] == true || _tcEdit.contains(k), cap = num.tryParse('${t['cap']}') ?? 0;
          final short = num.tryParse('${t['short']}') ?? 0, over = num.tryParse('${t['over']}') ?? 0;
          final box = _box(i, 'tc|$k', _tcEdit.contains(k) ? '${t['found']}' : '');
          return <Widget>[
            const SizedBox(height: 8),
            Text('$no: ${f(t['expect'])} L as per the standard', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            Text('opening ${f(t['open'])} + issued ${f(t['issued'])} − standard ${f(t['std'])}${over > 0 ? ' = ${f(t['system'])} L; the tank holds ${f(cap)} L' : ''}', style: const TextStyle(fontSize: 13, color: C.muted)),
            if (!edit)
              Row(children: [
                Expanded(child: Text('found ${f(t['found'])} L (${t['checkId']}) → ${short > 0 ? '${f(short)} L short – debited' : 'nothing short'}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: short > 0 ? C.red : C.greenDark))),
                TextButton(key: Key('mb-tcc-$i-$k'), onPressed: busy ? null : () => setState(() => _tcEdit.add(k)), child: Text('Change')),
              ])
            else if (!(cap > 0))
              Text('set its Tank Capacity in Asset Master first', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.red))
            else
              Row(children: [
                Expanded(
                  child: TextField(
                    key: Key('mb-tcf-$i-$k'),
                    controller: box,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    onSubmitted: (_) => _tcSave(b, no, box),
                    decoration: InputDecoration(isDense: true, labelText: tr('Diesel found (L)'), helperText: '${tr('tank')} ${f(cap)} L'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(key: Key('mb-tcs-$i-$k'), style: FilledButton.styleFrom(minimumSize: const Size(84, 44)), onPressed: busy ? null : () => _tcSave(b, no, box), child: Text('Save')),
                if (_tcEdit.contains(k)) TextButton(key: Key('mb-tcx-$i-$k'), onPressed: () => setState(() => _tcEdit.remove(k)), child: Text('Cancel')),
              ]),
          ];
        })(),
      ]),
    );
  }

  Future<void> _tcSave(Map<String, dynamic> b, String no, TextEditingController c) async {
    final s = SessionScope.read(context), k = no.toUpperCase(), l = logs;
    if (!s.canEdit('Machinery Billing')) return toast(context, 'You have View access only for Machinery Billing.', bad: true);
    final v = num.tryParse(c.text.trim());
    if (v == null || v < 0 || l == null) return toast(context, 'Type the diesel found in the tank of $no (litres).', bad: true);
    setState(() => busy = true);
    try {
      final r = ((await s.api.call('saveBillTankCheck', [
        {'no': no, 'from': b['from'], 'to': b['to'], 'physical': v, 'replace': _tcEdit.contains(k)}
      ], true)) as Map).cast<String, dynamic>();
      final nos = {for (final x in bills) for (final p in (x['picked'] as List? ?? const [])) '$p'}.toList();
      final extra = ((await s.api.call('logPrintExtra', [
        {'from': l.from, 'to': l.to, 'nos': nos}
      ])) as Map?) ?? const {};
      if (!mounted) return;
      setState(() {
        logs = BillLogs(l.rows, l.from, l.to, extra); // the checks as saved now – every bill of these dates is worked out again
        _tcEdit.remove(k);
        for (final x in bills) {
          mbFill(x, logs!, (n) => s.machine(n)?.m);
        }
        busy = false;
      });
      final sh = num.tryParse('${r['short']}') ?? 0;
      toast(context, '${r['no']}: tank check of ${showDate('${r['date']}')} saved – found ${fmt(r['physical'])} L${sh > 0 ? ', ${fmt(sh)} L short – debited in the bill.' : ', nothing short.'}');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, tr(errText(e)), bad: true);
    }
  }

  void _rate(Map<String, dynamic> b, TextEditingController c) {
    final t = c.text.trim(), v = t.isEmpty ? null : num.tryParse(t);
    final now = num.tryParse('${b['dieselRate'] ?? ''}') ?? 0;
    if (t.isNotEmpty && (v == null || !(r2(v) >= 0.01 && v < 1000))) {
      toast(context, 'Diesel rate: type ₹ per litre (for example 95.50), or leave it empty for the automatic rate.', bad: true);
      c.text = now > 0 ? '$now' : '';
      return;
    }
    if ((v == null && now == 0) || (v != null && r2(v) == now)) return;
    b['dieselRate'] = v == null ? '' : r2(v);
    _refill(b);
    toast(context, v == null ? 'Diesel rate of this bill: automatic again.' : 'Diesel of this bill is debited at ₹${n2(v)} per litre.');
  }

  Widget _note(String t, Color c, Color bg, {Key? key}) => Container(
        key: key,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: fillOf(bg), borderRadius: BorderRadius.circular(12)),
        child: Text(t, style: TextStyle(fontSize: 13, color: c, height: 1.35, fontWeight: FontWeight.w600)),
      );
}

/// The vendors and their machinery to bill: search, a vendor ticks all its machinery, Select all / Clear the vendors shown.
class _VendorSheet extends StatefulWidget {
  const _VendorSheet({required this.vendors, required this.picked});
  final List<Map<String, dynamic>> vendors;
  final Map<String, Set<String>> picked;
  @override
  State<_VendorSheet> createState() => _VendorSheetState();
}

class _VendorSheetState extends State<_VendorSheet> {
  String q = '';
  final open = <String>{};

  List<Map> _ms(Map v) => [for (final m in (v['machines'] as List? ?? const []).whereType<Map>()) m];

  bool _hit(Map v) {
    if (q.isEmpty) return true;
    final x = q.toLowerCase();
    return '${v['name']}'.toLowerCase().contains(x) || _ms(v).any((m) => '${m['id']} ${m['type'] ?? ''} ${m['ownership'] ?? ''}'.toLowerCase().contains(x));
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.vendors.where(_hit).toList(), p = widget.picked;
    final nV = p.values.where((x) => x.isNotEmpty).length, nM = p.values.fold<int>(0, (a, x) => a + x.length);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .82,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: TextField(key: const Key('mbv-q'), autofocus: false, onChanged: (v) => setState(() => q = v.trim()), decoration: InputDecoration(hintText: tr('Search vendor…'), prefixIcon: const Icon(Icons.search_rounded), isDense: true)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(children: [
                TextButton(
                  key: const Key('mbv-all'),
                  onPressed: () => setState(() {
                    for (final v in shown) {
                      p['${v['name']}'] = {for (final m in _ms(v)) '${m['id']}'};
                    }
                  }),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                  child: Text('Select all'),
                ),
                TextButton(
                  key: const Key('mbv-none'),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                  onPressed: () => setState(() {
                    for (final v in shown) {
                      p.remove('${v['name']}');
                    }
                  }),
                  child: Text('Clear'),
                ),
                Expanded(child: Text('$nV of ${widget.vendors.length} vendors · $nM machinery', textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.muted))),
              ]),
            ),
            Expanded(
              child: ListView(children: [
                for (final v in shown) ..._vendor(v),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(width: double.infinity, child: FilledButton(key: const Key('mbv-done'), onPressed: () => Navigator.pop(context), child: Text('Done'))),
            ),
          ]),
        ),
      ),
    );
  }

  List<Widget> _vendor(Map v) {
    final name = '${v['name']}', ms = _ms(v), got = widget.picked[name] ?? <String>{};
    final n = ms.where((m) => got.contains('${m['id']}')).length;
    final mHit = q.isNotEmpty && !name.toLowerCase().contains(q.toLowerCase());
    final isOpen = open.contains(name) || mHit;
    return [
      ListTile(
        key: Key('mbv-$name'),
        leading: Checkbox(
          tristate: true,
          value: n == 0 ? false : n == ms.length ? true : null,
          onChanged: (_) => setState(() {
            if (n == ms.length) {
              widget.picked.remove(name);
            } else {
              widget.picked[name] = {for (final m in ms) '${m['id']}'};
            }
          }),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: TextButton.icon(
          key: Key('mbv-exp-$name'),
          onPressed: () => setState(() => open.contains(name) ? open.remove(name) : open.add(name)),
          icon: Icon(isOpen ? Icons.expand_less_rounded : Icons.chevron_right_rounded),
          label: Text('${n > 0 && n < ms.length ? '$n of ' : ''}${ms.length} machinery'),
        ),
      ),
      if (isOpen)
        for (final m in ms)
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: CheckboxListTile(
              key: Key('mbv-m-${m['id']}'),
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: got.contains('${m['id']}'),
              onChanged: (on) => setState(() {
                final s = widget.picked.putIfAbsent(name, () => <String>{});
                on == true ? s.add('${m['id']}') : s.remove('${m['id']}');
              }),
              title: Text('${m['id']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text([m['type'], m['ownership']].where((x) => '${x ?? ''}'.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 13)),
            ),
          ),
    ];
  }
}
