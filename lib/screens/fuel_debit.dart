/* FUEL DEBIT CHECK (3.271.0 – Mechanical update-393 / 394) – the app's own screens of the web's page: one figure – how much diesel is not debited yet – and one line a party, the biggest first; a party opens month
 * by month; a month opens its diesel issues and what to do. The figures and every rule are the server's; seen by who sees Machinery Billing, changed by who may change it, "Not to be debited" by the
 * Super Admin, the debit rate by the Admin. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import '../core/ds.dart';
import '../core/format.dart';
import '../core/fuel_debit.dart';
import '../core/lb_print.dart' show n2, fmt;
import '../core/session.dart';
import '../ui/ask_bot.dart';
import '../ui/fields.dart';
import '../ui/scope.dart';
import '../ui/skeleton.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../ui/outputs.dart' show printDoc, shareDocXlsx;
import 'bill_print.dart' show kSmallBtn, viewSavedBill;
import '../ui/royal.dart';

num _n(Object? v) => v is num ? v : (num.tryParse('${v ?? ''}'.trim()) ?? 0);
String _today(Session s) => s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
(Color, Color) _tone(String t) => switch (t) { 'bad' => (C.red, C.redSoft), 'low' => (C.amber, C.amberSoft), 'ok' => (C.greenDark, C.greenSoft), _ => (C.slate, C.slateSoft) };

/// The one figure on top (red: to be debited · green: nothing old is pending).
Widget _big(String head, String sub, bool ok, {Key? key}) => Container(
      key: key,
      padding: const EdgeInsets.all(DS.s4),
      decoration: BoxDecoration(color: ok ? C.greenSoft : C.redSoft, borderRadius: BorderRadius.circular(DS.rCard)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(head, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: ok ? C.greenDark : C.red)),
        const SizedBox(height: DS.s1),
        Text(sub, style: const TextStyle(fontSize: 13, color: C.muted)),
      ]),
    );

class FuelDebitScreen extends StatefulWidget {
  const FuelDebitScreen({super.key});
  @override
  State<FuelDebitScreen> createState() => _FuelDebitScreenState();
}

class _FuelDebitScreenState extends State<FuelDebitScreen> {
  String from = '', to = '', per = 'last', err = '';
  List<Map<String, dynamic>> rows = [];
  bool loading = true, more = false;
  int _seq = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (from.isNotEmpty) return;
    _range('last');
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _range(String k) {
    final t = parseKey(_today(SessionScope.read(context))), m = k == 'last' ? t.month - 1 : t.month;
    per = k;
    if (k == 'free') return;
    from = dateKey(DateTime(t.year, m, 1));
    to = dateKey(DateTime(t.year, m + 1, 0));
  }

  Future<void> _load() async {
    if (from.compareTo(to) > 0) return toast(context, 'From date is after To date.', bad: true);
    final s = SessionScope.read(context), my = ++_seq;
    setState(() => loading = true);
    try {
      final d = (await s.api.call('fuelDebitCheck', [
        {'from': from, 'to': to}
      ])) as Map;
      if (my != _seq || !mounted) return;
      setState(() {
        rows = mapsOf(d['rows']);
        loading = false;
        err = '';
      });
    } catch (e) {
      if (my != _seq || !mounted) return;
      setState(() {
        loading = false;
        err = errText(e);
      });
    }
  }

  Future<void> _open(String party) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FuelDebitPartyScreen(party: party, from: from, to: to)));
    if (mounted) _load();
  }

  Widget _line(String of, FdLine z, String sub, String big, String small, Color c) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s2),
        child: Press(
          key: Key('fd-$of-${z.party}'),
          onTap: () => _open(z.party),
          padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s3),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(z.party, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(sub, style: const TextStyle(fontSize: 13, color: C.muted)),
              ]),
            ),
            const SizedBox(width: DS.s2),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (big.isNotEmpty) Text(big, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c)),
              Text(small, style: TextStyle(fontSize: 13, color: big.isEmpty ? c : C.muted)),
            ]),
            const Icon(Icons.chevron_right_rounded, color: C.faint),
          ]),
        ),
      );

  Widget _h(String t, String sub) => Padding(
        padding: const EdgeInsets.fromLTRB(2, DS.s4, 2, DS.s2),
        child: Row(children: [Expanded(child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))), Text(sub, style: const TextStyle(fontSize: 13, color: C.muted))]),
      );

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context), e = FdEasy(rows), p = e.debit, o = e.bill, u = e.month;
    String pt(int n) => '$n ${n == 1 ? 'party' : 'parties'}';
    final doc = rows.isEmpty ? null : fdDoc(rows, from, to);
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), title: const TwoLang('Fuel Debit Check', 'इंधन डेबिट तपासणी', size: 20, weight: FontWeight.w600), actions: withAsk([IconButton(tooltip: tr('Refresh'), onPressed: _load, icon: const Icon(Icons.refresh_rounded))])),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('fd-list'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s6), children: [
          Wrap(spacing: DS.s2, runSpacing: DS.s1, children: [
            for (final (k, t) in const [('last', 'Last month'), ('this', 'This month'), ('free', 'Choose dates')])
              ChoiceChip(
                key: Key('fd-per-$k'),
                label: Text(t),
                selected: per == k,
                onSelected: (_) {
                  setState(() => _range(k));
                  if (k != 'free') _load();
                },
              ),
          ]),
          if (per == 'free') ...[
            const SizedBox(height: DS.s2),
            Row(children: [
              Expanded(
                child: DateField(
                    key: const Key('fd-from'),
                    label: 'From',
                    value: from,
                    clear: false,
                    onChanged: (v) {
                      setState(() => from = v);
                      _load();
                    }),
              ),
              const SizedBox(width: DS.s2),
              Expanded(
                child: DateField(
                    key: const Key('fd-to'),
                    label: 'To',
                    value: to,
                    clear: false,
                    onChanged: (v) {
                      setState(() => to = v);
                      _load();
                    }),
              ),
            ]),
          ],
          const SizedBox(height: DS.s3),
          if (err.isNotEmpty) InfoLine(err, bad: true),
          if (loading && rows.isEmpty) Skeleton.list(rows: 5, lead: false),
          if (!(loading && rows.isEmpty) && err.isEmpty) ...[
            p.isNotEmpty
                ? _big('${fdR(fdSum(e.pen, 'pendAmt'))} of diesel is not debited yet', '${fdL(fdSum(e.pen, 'pend'))} · ${pt(p.length)}', false, key: const Key('fd-big'))
                : _big(u.isNotEmpty ? 'Nothing old is pending ✓' : 'All diesel is debited ✓', rows.isEmpty ? 'No diesel was given to other parties in these dates.' : 'Nothing to debit from the earlier months in these dates.', true, key: const Key('fd-big')),
            if (p.isNotEmpty) _h('Debit this diesel', 'press a party'),
            for (final z in p) _line('p', z, '${z.names}${z.rows.first['outside'] == true ? ' · bill made outside' : z.rows.any(fdOpen) ? ' · bill not made yet' : ''}', fdR(z.sort), fdL(fdSum(z.rows, 'pend')), C.red),
            if (o.isNotEmpty) _h('Only the bill is left', pt(o.length)),
            for (final z in o)
              _line('b', z, z.names, '', fdSum(z.rows, 'given') > 0 ? '${fdL(fdSum(z.rows, 'given'))} given' : '${fmt(z.rows.fold<num>(0, (a, r) => a + _n((r['open'] as Map?)?['days'])))} days worked', C.amber),
            if (u.isNotEmpty) ...[
              const SizedBox(height: DS.s3),
              TextButton(
                key: const Key('fd-month'),
                onPressed: () => setState(() => more = !more),
                child: Text('This month so far: ${fdL(fdSum(e.run, 'run'))} (${fdR(fdSum(e.run, 'runAmt'))}) – comes in this month\'s bills'),
              ),
              if (more || (p.isEmpty && o.isEmpty))
                for (final z in u) _line('m', z, z.names, fdR(z.sort), fdL(fdSum(z.rows, 'run')), C.amber),
            ],
            const SizedBox(height: DS.s4),
            Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
              OutlinedButton.icon(key: const Key('fd-print'), style: kSmallBtn, onPressed: doc == null ? null : () => printDoc(context, s, doc), icon: const Icon(Icons.print_outlined), label: Text('Print')),
              OutlinedButton.icon(key: const Key('fd-xls'), style: kSmallBtn, onPressed: doc == null ? null : () => shareDocXlsx(s, doc), icon: const Icon(Icons.table_view_outlined), label: Text('Excel')),
              if (s.admin)
                OutlinedButton.icon(
                    key: const Key('fd-rate'),
                    style: kSmallBtn,
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DebitRateScreen())).then((_) {
                          if (mounted) _load();
                        }),
                    icon: const Icon(Icons.currency_rupee_outlined),
                    label: Text('Debit rate')),
            ]),
          ],
        ]),
      ),
    );
  }
}

// =====================================================================================================================
//  ONE PARTY – month by month
// =====================================================================================================================
class FuelDebitPartyScreen extends StatefulWidget {
  const FuelDebitPartyScreen({super.key, required this.party, required this.from, required this.to});
  final String party, from, to;
  @override
  State<FuelDebitPartyScreen> createState() => _FuelDebitPartyScreenState();
}

class _FuelDebitPartyScreenState extends State<FuelDebitPartyScreen> {
  Map<String, dynamic>? d;
  String err = '';
  bool busy = false, _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final r = ((await SessionScope.read(context).api.call('fuelDebitParty', [
        {'vendor': widget.party}
      ])) as Map)
          .cast<String, dynamic>();
      if (!mounted) return;
      setState(() {
        d = r;
        err = '';
      });
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _act(String fn, Map<String, dynamic> x, String say) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await SessionScope.read(context).api.call(fn, [x], true);
      if (mounted) toast(context, say);
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _cell(Map m, String k) async {
    final c = (m['cells'] as Map)[k] as Map, s = SessionScope.read(context), edit = s.canEdit('Machinery Billing'), pend = _n(c['pend']) > 0 || _n(c['run']) > 0;
    String inTxt(Map x) => x['t'] == 'skip' ? 'Not to be debited – ${x['why']}' : '${x['t'] == 'out' ? 'Outside bill ' : 'RA '}${x['no']}${x['t'] == 'old' && '${x['to']}'.length >= 7 ? ' (${fdMonth('${x['to']}'.substring(0, 7))} bill)' : ''}';
    final go = await showSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sc) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s5), children: [
        Text('${m['no']} · ${fdMonth(k)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        Text(
            '${_n(c['pend']) > 0 ? '${fdL(c['pend'])} pending' : _n(c['run']) > 0 ? '${fdL(c['run'])} – month running' : _n(c['due']) > 0 ? 'debited' : 'company diesel'}${_n((c['work'] as Map?)?['days']) > 0 ? ' · work ${fdWork(c['work'])}${mapsOf(c['covered']).isNotEmpty ? ' – RA ${mapsOf(c['covered']).map((b) => b['no']).join(', ')}' : fdOpen(c) ? ' – no bill' : ''}' : ''}',
            style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: DS.s2),
        for (final i in mapsOf(c['issues']))
          () {
            final into = mapsOf(i['in']), rate = into.isNotEmpty && _n(into.first['rate']) > 0 ? _n(into.first['rate']) : _n(c['rate']), deb = i['debit'] == true, left = _n(i['left']) > 0;
            return Container(
              padding: const EdgeInsets.symmetric(vertical: DS.s2),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${showDate('${i['dk']}')} · ${i['id']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    if (!deb) Text('Company diesel', style: const TextStyle(fontSize: 13, color: C.muted)),
                    if (deb)
                      for (final x in into) Text('${into.length > 1 || left ? '${fdL(x['q'])} · ' : ''}${inTxt(x)}', style: const TextStyle(fontSize: 13, color: C.greenDark)),
                    if (deb && left)
                      Text('${into.isNotEmpty ? '${fdL(i['left'])} ' : ''}Pending${'${i['late'] ?? ''}'.isNotEmpty ? ' – entered after RA ${i['late']}' : ''}', style: const TextStyle(fontSize: 13, color: C.red, fontWeight: FontWeight.w600)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(fdL(i['q']), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  if (deb) Text('× ₹${n2(rate)} = ${fdR(_n(i['q']) * rate)}', style: const TextStyle(fontSize: 13, color: C.muted)),
                ]),
              ]),
            );
          }(),
        const SizedBox(height: DS.s3),
        Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          for (final b in mapsOf(c['bills'])) OutlinedButton(style: kSmallBtn, onPressed: () => Navigator.pop(sc, 'bill|${b['id']}'), child: Text('Open RA ${b['no']}')),
          if (pend && edit) ...[
            FilledButton(key: const Key('fd-next'), onPressed: () => Navigator.pop(sc, 'next'), child: Text('Debit in the next bill')),
            OutlinedButton(key: const Key('fd-out'), onPressed: () => Navigator.pop(sc, 'out'), child: Text('Debited in an outside bill…')),
          ],
          if (pend && d?['super'] == true) OutlinedButton(key: const Key('fd-skip'), onPressed: () => Navigator.pop(sc, 'skip'), child: Text('Not to be debited…')),
        ]),
      ]),
    );
    if (go == null || !mounted) return;
    if (go.startsWith('bill|')) return viewSavedBill(context, s, go.substring(5));
    if (go == 'next') {
      await tellLines(context, 'Debit in the next bill', ['Nothing more to do here. When the next bill of ${d!['vendor']} is made (Machinery Billing), this diesel comes in it by itself, ticked. Until then it stays pending here.']);
    } else if (go == 'out') {
      await _outside(null, '${m['no']}|$k');
    } else if (go == 'skip') {
      final w = await askNote(context, 'Not to be debited?', body: [Text('${m['no']} · ${fdMonth(k)} – ${fdL(_n(c['pend']) + _n(c['run']))} (${fdR(_n(c['pendAmt']) + _n(c['runAmt']))}) will not be debited to ${d!['vendor']}.')], label: 'Reason', ok: 'Not to be debited', neededMsg: 'Type the reason.', max: 200, danger: true);
      if (w != null) await _act('saveNotDebited', {'no': m['no'], 'm': k, 'why': w}, 'Saved – not to be debited.');
    }
  }

  Future<void> _outside(Map<String, dynamic>? o, String key) async {
    final x = await Navigator.of(context).push(MaterialPageRoute<Map<String, dynamic>>(builder: (_) => _OutsideBill(party: d!, had: o, start: key)));
    if (x != null && mounted) await _act('saveOutsideDebit', x, 'Outside bill ${x['no']} saved.');
  }

  @override
  Widget build(BuildContext context) {
    final p = d, s = SessionScope.of(context), edit = s.canEdit('Machinery Billing');
    final cells = <Map>[for (final m in mapsOf(p?['machines'])) for (final c in ((m['cells'] as Map?) ?? const {}).values) c as Map], pend = fdSum(cells, 'pend'), run = fdSum(cells, 'run');
    final live = [for (final o in mapsOf(p?['out'])) if (o['gone'] == null) o], sk = [for (final o in mapsOf(p?['skip'])) if (o['gone'] == null) o], keep = mapsOf(p?['keep']);
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), title: m2(widget.party), actions: withAsk()),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('fdp-list'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s6), children: [
          if (err.isNotEmpty) InfoLine(err, bad: true),
          if (p == null && err.isEmpty) Skeleton.list(rows: 4, lead: false),
          if (p != null) ...[
            pend > 0
                ? _big('${fdR(fdSum(cells, 'pendAmt'))} is not debited yet', '${fdL(pend)} in all months', false)
                : _big('Nothing old is pending ✓', 'Debited so far: ${fdL(fdSum(cells, 'debited'))}', true),
            if (run > 0) Padding(padding: const EdgeInsets.only(top: DS.s2), child: Text('This month so far: ${fdL(run)} – comes in the next bill.', style: const TextStyle(fontSize: 13, color: C.muted))),
            Padding(
              padding: const EdgeInsets.only(top: DS.s4, bottom: DS.s1),
              child: Text('Month by month', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            Text('Red = to be debited · Yellow = bill not made · Green = done. Press a box.', style: const TextStyle(fontSize: 13, color: C.muted)),
            for (final m in mapsOf(p['machines'])) ...[
              Padding(
                padding: const EdgeInsets.only(top: DS.s3, bottom: DS.s2),
                child: Text('${m['no']}  ${[m['type'], m['terms']].where((x) => '${x ?? ''}'.isNotEmpty).join(' · ')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              LayoutBuilder(builder: (context, cs) {
                final cols = (cs.maxWidth / 158).floor().clamp(1, 6), w = (cs.maxWidth - DS.s2 * (cols - 1)) / cols;
                return Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
                  for (final k in [for (final x in (p['months'] as List? ?? const [])) '$x'])
                    () {
                      final c = ((m['cells'] as Map?) ?? const {})[k] as Map?, b = fdBox(c, k, '${p['now']}'), t = _tone(b.$1);
                      return SizedBox(
                        width: w,
                        child: Material(
                          color: fillOf(t.$2),
                          borderRadius: BorderRadius.circular(DS.rCtl),
                          child: InkWell(
                            key: Key('fd-c-${m['no']}-$k'),
                            borderRadius: BorderRadius.circular(DS.rCtl),
                            onTap: c == null || b.$2 == '–' ? null : () => _cell(m, k),
                            child: Padding(
                              padding: const EdgeInsets.all(DS.s2),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(fdMonth(k), style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                                Text(b.$2, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: t.$1)),
                                Text(b.$3, style: const TextStyle(fontSize: 13, color: C.ink)),
                              ]),
                            ),
                          ),
                        ),
                      );
                    }(),
                ]);
              }),
            ],
            if (live.isNotEmpty) _part('Outside bills'),
            for (final o in live)
              _card([
                Text('${o['company']} · ${o['no']} · ${showDate('${o['date']}')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text('Basic ₹${n2(o['basic'])} · GST ₹${n2(o['gst'])} · Diesel debited ₹${n2(o['amount'])}', style: const TextStyle(fontSize: 13)),
                for (final l in mapsOf(o['lines'])) Text('${l['no']} ${fdMonth(l['m'])} – ${fdL(l['q'])}${_n(l['of']) - _n(l['amt']) >= 1 ? ' (partial: ${fdR(l['amt'])} of ${fdR(l['of'])})' : ''}', style: const TextStyle(fontSize: 13, color: C.muted)),
                if (edit)
                  Row(children: [
                    TextButton(key: Key('fd-oe-${o['id']}'), onPressed: busy ? null : () => _outside(o, ''), child: Text('Edit')),
                    TextButton(
                      key: Key('fd-ox-${o['id']}'),
                      onPressed: busy
                          ? null
                          : () async {
                              final w = await askNote(context, 'Remove the outside bill ${o['no']}?', body: [Text('Its diesel (${fdR(o['amount'])}) will be pending again.')], label: 'Reason', ok: 'Remove', neededMsg: 'Type the reason.', max: 200, danger: true);
                              if (w != null) await _act('removeOutsideDebit', {'id': o['id'], 'why': w}, 'Removed – its diesel is pending again.');
                            },
                      child: Text('Remove'),
                    ),
                  ]),
              ]),
            if (sk.isNotEmpty || keep.isNotEmpty) _part('Not to be debited · kept pending'),
            for (final o in sk)
              _card([
                Text('${o['no']} ${fdMonth(o['m'])} · ${fdL(o['q'])}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text('Not to be debited – ${o['why']}', style: const TextStyle(fontSize: 13)),
                if (p['super'] == true)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: Key('fd-sx-${o['id']}'),
                      onPressed: busy
                          ? null
                          : () async {
                              final w = await askNote(context, 'Take it back?', body: [Text('${o['no']} ${fdMonth(o['m'])} – ${fdL(o['q'])} will be pending again.')], label: 'Reason', ok: 'Take back', neededMsg: 'Type the reason.', max: 200);
                              if (w != null) await _act('removeNotDebited', {'id': o['id'], 'why': w}, 'Taken back – it is pending again.');
                            },
                      child: Text('Take back'),
                    ),
                  ),
              ]),
            for (final o in keep)
              _card([
                Text('${o['no']} ${fdMonth(o['m'])}${_n(o['qty']) > 0 ? ' · ${fdL(o['qty'])}' : ''}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text('Kept pending in RA ${o['bill']} – ${o['why']}', style: const TextStyle(fontSize: 13)),
              ]),
          ],
        ]),
      ),
    );
  }

  Widget m2(String t) => Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis);
  Widget _part(String t) => Padding(padding: const EdgeInsets.only(top: DS.s5, bottom: DS.s2), child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)));
  Widget _card(List<Widget> l) => Container(
        margin: const EdgeInsets.only(bottom: DS.s2),
        padding: const EdgeInsets.all(DS.s3),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: C.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l),
      );
}

// ---------------------------------------------------------------------------------------------------------------------
//  Debited in an outside bill – its details, and which months it is of
// ---------------------------------------------------------------------------------------------------------------------
class _OutsideBill extends StatefulWidget {
  const _OutsideBill({required this.party, required this.had, required this.start});
  final Map<String, dynamic> party;
  final Map<String, dynamic>? had;
  final String start;
  @override
  State<_OutsideBill> createState() => _OutsideBillState();
}

class _OutsideBillState extends State<_OutsideBill> {
  static const _other = 'Another company…';
  late final List<String> cos = [for (final c in (widget.party['companies'] as List? ?? const [])) '$c'];
  late String co = () {
    final c = '${widget.had?['company'] ?? ''}';
    return c.isEmpty || cos.contains(c) ? c : _other;
  }();
  late String date = '${widget.had?['date'] ?? ''}';
  late final on = <String>{if (widget.start.isNotEmpty) widget.start, for (final l in mapsOf(widget.had?['lines'])) '${l['no']}|${l['m']}'};
  late final other = TextEditingController(text: co == _other ? '${widget.had?['company']}' : ''), no = TextEditingController(text: '${widget.had?['no'] ?? ''}'), basic = TextEditingController(text: '${widget.had?['basic'] ?? ''}'), gst = TextEditingController(text: '${widget.had?['gst'] ?? ''}'), amt = TextEditingController(text: '${widget.had?['amount'] ?? ''}');

  @override
  void dispose() {
    for (final c in [other, no, basic, gst, amt]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _num(String key, String label, TextEditingController c) => Padding(
        padding: const EdgeInsets.only(top: DS.s3),
        child: TextField(key: Key(key), controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr(label))),
      );

  @override
  Widget build(BuildContext context) {
    final id = '${widget.had?['id'] ?? ''}', list = fdOutList(widget.party, id), a = num.tryParse(amt.text) ?? 0, sp = fdOutSplit(list, on, a), name = co == _other ? other.text.trim() : co;
    final (say, ok) = a <= 0
        ? ('', true)
        : sp.over >= 1
            ? ('${fdR(sp.over)} more than what is ticked – tick the other months it is of, or correct the amount.', false)
            : sp.rest >= 1
                ? ('Partial debit – ${fdR(sp.rest)} is still pending; it stays in the report until another bill takes it.', true)
                : ('Debited – complete ✓', true);
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), title: Text(id.isEmpty ? 'In which bill was it debited?' : 'Correct the outside bill')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(DS.s4), children: [
          PickField(key: const Key('fdo-co'), label: 'Company name (bill made in the name of)', value: co, items: [...cos, _other], blank: '– pick –', onChanged: (v) => setState(() => co = v)),
          if (co == _other) Padding(padding: const EdgeInsets.only(top: DS.s3), child: TextField(key: const Key('fdo-co2'), controller: other, maxLength: 120, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr('Company name')))),
          const SizedBox(height: DS.s3),
          TextField(key: const Key('fdo-no'), controller: no, decoration: InputDecoration(labelText: tr('Invoice No'))),
          const SizedBox(height: DS.s3),
          DateField(key: const Key('fdo-date'), label: 'Invoice date', value: date, onChanged: (v) => setState(() => date = v)),
          _num('fdo-basic', 'Basic (₹)', basic),
          _num('fdo-gst', 'GST (₹)', gst),
          _num('fdo-amt', 'Diesel debited in it (₹)', amt),
          const SizedBox(height: DS.s4),
          Text('It is of these months', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          for (final l in list)
            CheckboxListTile(
              key: Key('fdo-ck-${l['key']}'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: on.contains(l['key']),
              onChanged: (x) => setState(() => x == true ? on.add('${l['key']}') : on.remove('${l['key']}')),
              title: Text('${l['no']} · ${fdMonth(l['m'])}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Text('${fdL(l['q'])} · to be debited ${fdR(l['amt'])}${_n(sp.by['${l['key']}']) > 0 ? ' · taken ${fdR(sp.by['${l['key']}'])}' : ''}', style: const TextStyle(fontSize: 13, color: C.muted)),
            ),
          if (say.isNotEmpty) InfoLine(say, key: const Key('fdo-say'), bad: !ok),
          const SizedBox(height: DS.s4),
          FilledButton(
            key: const Key('fdo-save'),
            onPressed: () => Navigator.pop(context, {
              'id': id,
              'vendor': widget.party['vendor'],
              'company': name,
              'no': no.text.trim(),
              'date': date,
              'basic': basic.text.trim(),
              'gst': gst.text.trim(),
              'amount': amt.text.trim(),
              'lines': [for (final l in list) if (on.contains(l['key'])) {'no': l['no'], 'm': l['m']}],
            }),
            child: Text('Save'),
          ),
        ]),
      ),
    );
  }
}

// =====================================================================================================================
//  THE DEBIT RATE (the Admin): the system rate + an extra, and a party's own rate
// =====================================================================================================================
class DebitRateScreen extends StatefulWidget {
  const DebitRateScreen({super.key});
  @override
  State<DebitRateScreen> createState() => _DebitRateScreenState();
}

class _DebitRateScreenState extends State<DebitRateScreen> {
  Map<String, dynamic>? d;
  String err = '', from = '';
  final add = TextEditingController();
  bool busy = false, _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    from = _today(SessionScope.read(context));
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    add.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = ((await SessionScope.read(context).api.call('getDebitRates', [<String, dynamic>{}])) as Map).cast<String, dynamic>();
      if (!mounted) return;
      setState(() {
        d = r;
        err = '';
        final all = r['all'] as Map;
        add.text = all['mode'] == 'add' ? '${all['val']}' : '0';
      });
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _save(Map<String, dynamic> x) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await SessionScope.read(context).api.call('saveDebitRate', [x], true);
      if (mounted) toast(context, x['remove'] == true ? 'Removed.' : 'Diesel debit rate saved – used in the bills made from now.');
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _form(Map<String, dynamic>? r) async {
    var party = '${r?['party'] ?? ''}', mode = '${r?['mode'] ?? 'fixed'}', f = '${r?['from'] ?? from}', t = '${r?['to'] ?? ''}';
    final val = TextEditingController(text: '${r?['val'] ?? ''}'), parties = [for (final p in (d!['parties'] as List? ?? const [])) '$p'];
    final x = await showSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (sc) => StatefulBuilder(
        builder: (sc, set) => Padding(
          padding: EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s4 + MediaQuery.viewInsetsOf(sc).bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PickField(key: const Key('fdr-party'), label: 'Party', value: party, items: parties, blank: r != null && party.isEmpty ? 'All parties' : '– pick –', enabled: r == null, onChanged: (v) => set(() => party = v)),
              const SizedBox(height: DS.s3),
              PickField(key: const Key('fdr-mode'), label: 'Rate', value: mode, items: const ['fixed', 'add'], labels: const {'fixed': 'Fixed rate', 'add': 'System rate + extra'}, onChanged: (v) => set(() => mode = v)),
              const SizedBox(height: DS.s3),
              TextField(key: const Key('fdr-val'), controller: val, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], decoration: InputDecoration(labelText: tr('₹ per litre'))),
              const SizedBox(height: DS.s3),
              DateField(label: 'From date', value: f, clear: false, onChanged: (v) => set(() => f = v)),
              const SizedBox(height: DS.s3),
              DateField(label: 'To date (empty = no end)', value: t, onChanged: (v) => set(() => t = v)),
              const SizedBox(height: DS.s4),
              FilledButton(
                key: const Key('fdr-save'),
                onPressed: () {
                  if (r == null && party.isEmpty) return toast(context, 'Pick the party.', bad: true);
                  Navigator.pop(sc, {'id': r?['id'] ?? '', 'party': party, 'mode': mode, 'val': val.text.trim(), 'from': f, 'to': t});
                },
                child: Text('Save'),
              ),
            ]),
          ),
        ),
      ),
    );
    if (x != null) await _save(x);
  }

  @override
  Widget build(BuildContext context) {
    final r = d, all = (r?['all'] as Map?) ?? const {};
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), title: Text('Diesel debit rate')),
      body: ListView(padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s6), children: [
        if (err.isNotEmpty) InfoLine(err, bad: true),
        if (r == null && err.isEmpty) Skeleton.list(rows: 3, lead: false),
        if (r != null) ...[
          Text('For every party', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          Text('used by itself in the bill and in the Fuel Debit Check', style: const TextStyle(fontSize: 13, color: C.muted)),
          const SizedBox(height: DS.s3),
          Text('System rate (${fdMonth(r['m'])}) ₹${n2(r['sys'])} → debit rate now ₹${n2(all['rate'])}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: DS.s3),
          Row(children: [
            Expanded(child: TextField(key: const Key('fdr-add'), controller: add, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr('Extra per litre (₹)')))),
            const SizedBox(width: DS.s2),
            Expanded(child: DateField(label: 'From date', value: from, clear: false, onChanged: (v) => setState(() => from = v))),
          ]),
          const SizedBox(height: DS.s3),
          FilledButton(key: const Key('fdr-all'), onPressed: busy ? null : () => _save({'mode': 'add', 'val': add.text.trim(), 'from': from}), child: Text('Save')),
          const SizedBox(height: DS.s5),
          Text('A different rate where needed', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          for (final x in mapsOf(r['rules']))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${'${x['party'] ?? ''}'.isEmpty ? 'All parties' : x['party']} · ₹${n2(x['rate'])}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Text('${fdRuleWords(x)} · ${showDate('${x['from']}')} – ${'${x['to'] ?? ''}'.isEmpty ? '' : showDate('${x['to']}')}', style: const TextStyle(fontSize: 13)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(tooltip: tr('Edit'), onPressed: busy ? null : () => _form(x), icon: const Icon(Icons.edit_outlined)),
                IconButton(
                    tooltip: tr('Remove'),
                    onPressed: busy
                        ? null
                        : () async {
                            if (await ask(context, 'Remove this rate?', '${'${x['party'] ?? ''}'.isEmpty ? 'All parties' : x['party']} – ${fdRuleWords(x)}. Bills already saved keep their rate.', yes: 'Remove')) await _save({'id': x['id'], 'remove': true});
                          },
                    icon: const Icon(Icons.delete_outlined)),
              ]),
            ),
          Align(alignment: Alignment.centerLeft, child: OutlinedButton(key: const Key('fdr-new'), onPressed: () => _form(null), child: Text('+ Add a party\'s own rate'))),
          const SizedBox(height: DS.s2),
          Text('The rate can still be typed in a single bill. A bill already saved keeps its own rate.', style: const TextStyle(fontSize: 13, color: C.muted)),
        ],
      ]),
    );
  }
}
