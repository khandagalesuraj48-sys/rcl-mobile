/* (3.179.0, Mechanical update-302 – asked 01-12-2026 with the Monthly Fuel & Average report: "jya machine ch bad ahe … tyache owner la
 * system auto mail send krel daily … vendor master madhe email compulsory lagtil … app web swata ek pratek login la pop up deil ki email
 * ya lokanche update kra ani te close pn krta yeil … ya war remark pn deta yawet head office or jyana assign asel tyana") FUEL AVERAGE –
 * ACTION: the app's own screens of what the web has in its Monthly Fuel & Average report.
 *   • the list (avgBoard): every machinery that takes more fuel than its standard in the last 30 days up to yesterday – Bad first –
 *     with what is being done about it; the daily mail's state; "Mail settings" for the Head Office (avgMailSet);
 *   • one machinery: its figures, the actions (avgAct – a remark, checked: what was found, the standard is wrong; the Head Office also:
 *     give to a person, stop the mail for some days / start it again, send the mail now, close, open again) and the history;
 *   • the owners without an e-mail (vendorEmailGaps / vendorEmailsSave): offered once at a sign-in to a person who may change Vendor
 *     Master – "Fill now" or "Later".
 * The server decides who may do what; nothing is worked out here. */
import 'package:flutter/material.dart' hide Text;

import '../core/format.dart';
import '../core/session.dart' show Session;
import '../ui/fields.dart';
import '../ui/motion.dart' show popDialog;
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'avg_views.dart';

Future<void> openAvgActions(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AvgActionsScreen()));

const kAvgStates = {'open': 'Open', 'informed': 'Owner informed', 'checking': 'Being checked', 'std': 'Standard is wrong?', 'closed': 'Closed – set right', 'good': 'Good again'};
const kAvgEvents = {
  'bad': 'Became Bad', 'good': 'Good again', 'mail': 'Mail sent', 'remark': 'Remark', 'checked': 'Checked', 'std': 'Standard is wrong', 'assign': 'Given to',
  'pause': 'Mail stopped', 'resume': 'Mail started again', 'close': 'Closed – set right', 'reopen': 'Opened again',
};
Map<String, dynamic> _map(Object? v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _list(Object? v) => [for (final x in (v is List ? v : const []).whereType<Map>()) x.cast<String, dynamic>()];
String _when(Object? iso) {
  final t = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (t == null) return '';
  String p(int n) => n.toString().padLeft(2, '0');
  return '${p(t.day)}-${p(t.month)}-${t.year}, ${p(t.hour)}:${p(t.minute)}';
}

/// "891.5 KM" / "301.6 Hrs" – what the machinery ran in the days of the list
String avgRun(Map r) => [if ((asNum(r['km']) ?? 0) > 0) '${fmtNum(asNum(r['km']))} KM', if ((asNum(r['hr']) ?? 0) > 0) '${fmtNum(asNum(r['hr']))} Hrs'].join(' + ').ifEmpty('–');

/// a reading (KM and / or Hrs)
/// (3.182.0, Mechanical update-305 – "sagle machine dakhwayla hawet pratekacha status disawa … extra zal ki normal aahe ki kami zal")
/// One word for every machinery: Extra (red: Bad, amber: More diesel), Normal (green), Less (blue) – with the litres.
bool avgOver(Map r) => (r['code'] == 'bad' || r['code'] == 'more') && r['one'] != true && r['est'] != true && r['little'] != true;      // (3.183.0: a mail only on a measured figure of two parts or more)
({String t, String s, Color fg, Color bg}) avgStatus(Map r) {
  final d = (asNum(r['diff']) ?? 0).round(), l = '${fmtNum(d.abs())} L', p = '${fmtNum((asNum(r['pct']) ?? 0).abs(), maxDecimals: 0)}%';
  switch ('${r['code'] ?? ''}') {
    case 'bad': return (t: 'Extra $l', s: '$p more – Bad', fg: C.red, bg: C.redSoft);
    case 'more': return (t: 'Extra $l', s: '$p more', fg: C.amber, bg: C.amberSoft);
    case 'ok': return (t: 'Normal', s: d > 0 ? '$l more' : d < 0 ? '$l less' : 'as the standard', fg: C.greenDark, bg: C.greenSoft);
    case 'less': return (t: 'Less $l', s: '$p less', fg: C.blue, bg: C.blueSoft);
    case 'check': return (t: 'Less $l', s: '$p less – check the reading', fg: C.amber, bg: C.amberSoft);
  }
  return (t: 'No status', s: '${r['note'] ?? ''}', fg: C.muted, bg: C.bg);
}
String avgLitres(Object? v) => asNum(v) == null ? '–' : '${fmtNum(asNum(v))} L';

String avgReading(Object? km, Object? hr) => [if (asNum(km) != null) fmtNum(asNum(km)), if (asNum(hr) != null) fmtNum(asNum(hr))].join(' / ').ifEmpty('–');

extension _Or on String {
  String ifEmpty(String v) => isEmpty ? v : this;
}

(Color, Color) _stateColor(String st) => switch (st) {
      'checking' => (C.blue, C.blueSoft),
      'informed' => (C.amber, C.amberSoft),
      'std' => (C.purple, C.purpleSoft),
      'closed' || 'good' => (C.greenDark, C.greenSoft),
      _ => (C.slate, C.slateSoft),
    };

class AvgActionsScreen extends StatefulWidget {
  const AvgActionsScreen({super.key});
  @override
  State<AvgActionsScreen> createState() => _AvgActionsScreenState();
}

class _AvgActionsScreenState extends State<AvgActionsScreen> {
  Map<String, dynamic>? d;
  String err = '';
  bool loading = true, sending = false;
  String show = 'all';      // (3.182.0) every machinery: All · Bad · More diesel · Normal · Less
  // (3.183.0, Mechanical update-306) the three views, the days, the Daily filter; the views' own answers
  String view = 'fill', from = '', to = '', pre = '30', al = 'alert', vErr = '';
  Map<String, dynamic>? pv, dv;
  bool get views => d?['views'] == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = SessionScope.read(context);
    setState(() => loading = true);
    try {
      final r = await s.api.call('avgBoard', from.isEmpty ? const [] : [
        {'from': from, 'to': to}
      ]);
      if (!mounted) return;
      setState(() {
        d = _map(r);
        err = '';
        pv = null;
        dv = null;
        vErr = '';
      });
      if (views && view != 'fill') await _loadView();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // the view Period / Daily of the same days as the list
  Future<void> _loadView() async {
    final s = SessionScope.read(context), v = view, p = _map(d?['period']);
    try {
      final r = _map(await s.api.call(v == 'period' ? 'avgPeriodView' : 'avgDaily', [
        {'from': p['from'], 'to': p['to']}
      ]));
      if (!mounted) return;
      setState(() {
        if (v == 'period') {
          pv = r;
        } else {
          dv = r;
        }
        vErr = '';
      });
    } catch (e) {
      if (mounted) setState(() => vErr = errText(e));
    }
  }

  void _preset(String n) {
    final t = parseKey('${d?['today'] ?? dateKey(DateTime.now())}');
    setState(() {
      pre = n;
      to = dateKey(t.subtract(const Duration(days: 1)));
      from = dateKey(t.subtract(Duration(days: int.parse(n))));
    });
    _load();
  }

  void _goView(String v) {
    if (v == view) return;
    final p = _map(d?['period']), n = p['from'] == null ? 0 : parseKey('${p['to']}').difference(parseKey('${p['from']}')).inDays + 1;
    setState(() {
      view = v;
      show = 'all';
    });
    if (v == 'daily' && (n > 31 || from.isEmpty)) return _preset('7');      // (Daily opens on the last 7 days; a month of days at most)
    if (v != 'fill' && (v == 'period' ? pv : dv) == null) _loadView();
  }

  void _dates(String a, String b) {
    setState(() {
      from = a;
      to = b;
      pre = '';
    });
    if (a.isNotEmpty && b.isNotEmpty) _load();
  }

  Future<void> _open(Map<String, dynamic> row) async {
    final fr = _list(d?['rows']).where((r) => r['key'] == row['key']).firstOrNull ?? row;      // (the window is of the machinery's Fill to Fill line)
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AvgMachineScreen(board: d!, row: fr)));
    if (mounted) _load();
  }

  // (3.180.0, Mechanical update-303) "Send all now": the day's mail at once, for every machinery it is for
  Future<void> _sendAll() async {
    final s = SessionScope.read(context), trial = _map(d?['set'])['trial'] == true;
    final note = await askNote(context, 'Send all now', body: [Text('One mail to each owner, for every machinery the daily mail is for – not one that is closed, stopped or whose standard is said to be wrong. ${trial ? 'Trial: only to our own addresses.' : 'The mails go to the owners.'}', style: const TextStyle(fontSize: 14, height: 1.4))],
        label: 'Your remark for this mail (empty = the usual words)', ok: 'Send', needed: false);
    if (note == null || !mounted) return;
    setState(() {
      sending = true;
      err = '';
    });
    try {
      final r = _map(await s.api.call('avgMailNow', [
        {'text': note}
      ]));
      if (!mounted) return;
      toast(context, 'Mail sent: ${r['note'] ?? ''}');
      await _load();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _settings() async {
    final ok = await Navigator.of(context).push(MaterialPageRoute<bool>(builder: (_) => AvgMailScreen(board: d!)));
    if (ok == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final b = d, rows = _list(b?['rows']), acts = _map(b?['acts']), cfg = _map(b?['set']), per = _map(b?['period']);
    String st(Map<String, dynamic> r) => '${_map(acts[r['key']])['st'] ?? 'open'}';
    final bad = [for (final r in rows) if (r['code'] == 'bad') r];
    int nk(List<Map<String, dynamic>> l, String k) => l.where((r) => _kind(r) == k).length;
    final c0 = _map(b?['counts']);
    final counts = <(String, Color, Color)>[
      ('${views ? c0['bad'] ?? 0 : bad.length} Bad', C.red, C.redSoft),
      ('${views ? c0['checking'] ?? 0 : bad.where((r) => st(r) == 'checking').length} being checked', C.ink, Colors.white),
      ('${views ? c0['noemail'] ?? 0 : bad.where((r) => r['mailTo'] == 'none').length} no e-mail', C.amber, C.amberSoft),
      ('${views ? c0['closed'] ?? 0 : bad.where((r) => st(r) == 'closed').length} closed', C.ink, Colors.white),
    ];
    final src = views && view == 'period' ? _list(pv?['rows']) : rows, per2 = _map(b?['period']);
    final dRows = _list(dv?['rows']).where((r) => al == 'all' || (al == 'alert' ? _list(r['alerts']).isNotEmpty : _list(r['alerts']).any((a) => a['k'] == al))).toList();
    Widget chip(String k, String label, bool on, VoidCallback tap, String key) => ChoiceChip(key: Key(key), label: Text(label), selected: on, onSelected: (_) => tap());
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        title: const Text('Average Control', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [if (b != null && b['head'] == true) IconButton(key: const Key('avg-set'), tooltip: tr('Mail settings'), onPressed: _settings, icon: const Icon(Icons.mail_outline_rounded))],
      ),
      body: RefreshIndicator(
        color: C.green,
        onRefresh: _load,
        child: ListView(key: const Key('avg-list'), padding: const EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
          if (b == null && loading) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
          if (err.isNotEmpty) InfoLine(err, bad: true),
          if (b != null) ...[
            if (views) ...[
              Wrap(spacing: 8, children: [for (final v in kAvgViews.entries) chip(v.key, v.value, view == v.key, () => _goView(v.key), 'avg-view-${v.key}')]),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final n in view == 'daily' ? const ['1', '7', '15'] : view == 'period' ? const ['1', '7', '15', '30'] : const ['7', '15', '30'])
                  chip(n, n == '1' ? 'Yesterday' : '$n days', from.isEmpty ? n == '30' : pre == n, () => _preset(n), 'avg-pre-$n'),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: DateField(key: const Key('avg-from'), label: 'From', value: '${per2['from'] ?? ''}', clear: false, last: parseKey('${b['today'] ?? dateKey(DateTime.now())}'), onChanged: (v) => _dates(v, '${per2['to'] ?? ''}'))),
                const SizedBox(width: 8),
                Expanded(child: DateField(key: const Key('avg-to'), label: 'To', value: '${per2['to'] ?? ''}', clear: false, last: parseKey('${b['today'] ?? dateKey(DateTime.now())}'), onChanged: (v) => _dates('${per2['from'] ?? ''}', v))),
              ]),
              const SizedBox(height: 8),
              AvgHowLine(view),
              const SizedBox(height: 8),
              const Text('Last 30 days (what the mail looks at):', style: TextStyle(fontSize: 12.5, color: C.muted)),
              const SizedBox(height: 4),
            ],
            if (!views)
            Container(
              key: const Key('avg-period'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(12)),
              child: Text('This report: ${showDate('${per['from'] ?? ''}')} to ${showDate('${per['to'] ?? ''}')} (30 days, up to yesterday)', style: const TextStyle(fontSize: 13.5, color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final c in counts) Pill(c.$1, color: c.$2, bg: c.$3)]),
            const SizedBox(height: 8),
            Text(cfg['on'] == true ? 'Daily mail: ON · ${cfg['at'] ?? ''}${cfg['trial'] == true ? ' · trial' : ''}' : 'Daily mail: OFF',
                key: const Key('avg-mail-state'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: cfg['on'] == true ? C.greenDark : C.muted)),
            if (b['head'] == true && (views ? _map(b['over']).isNotEmpty : rows.any(avgOver)))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton.icon(key: const Key('avg-send-all'), onPressed: sending ? null : _sendAll, icon: const Icon(Icons.send_rounded), label: Text(sending ? 'Sending…' : 'Send all now')),
              ),
            if (views && view != 'fill' && vErr.isNotEmpty) InfoLine(vErr, bad: true),
            if (views && view == 'daily') ...[
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(spacing: 8, runSpacing: 4, children: [
                  chip('all', 'All machinery (${_list(dv?['rows']).length})', al == 'all', () => setState(() => al = 'all'), 'avg-al-all'),
                  chip('alert', 'Only with an alert (${_list(dv?['rows']).where((r) => _list(r['alerts']).isNotEmpty).length})', al == 'alert', () => setState(() => al = 'alert'), 'avg-al-alert'),
                  for (final k in kAvgAlerts.entries) chip(k.key, '${k.value} (${_map(dv?['counts'])[k.key] ?? 0})', al == k.key, () => setState(() => al = k.key), 'avg-al-${k.key}'),
                ]),
              ),
              if (dv == null && vErr.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
              if (dv != null && dRows.isEmpty) const EmptyState('Nothing to look at', 'No machinery for this selection in these days.', pic: 'shield'),
              for (final r in dRows) AvgDailyCard(r: r, onTap: () => _open(r)),
            ],
            if (!(views && view == 'daily')) ...[
            if (src.isEmpty && !(views && view == 'period' && pv == null)) const EmptyState('No machinery in these days', 'No machinery took fuel or worked in these days.', pic: 'shield'),
            if (views && view == 'period' && pv == null && vErr.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
            if (src.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final t in [('all', 'All (${src.length})'), ('bad', 'Bad (${nk(src, 'bad')})'), ('more', 'More diesel (${nk(src, 'more')})'), ('ok', 'Normal (${nk(src, 'ok')})'), ('less', 'Less (${nk(src, 'less')})'), if (views) ('nc', 'Not complete (${nk(src, 'nc')})') else if (nk(src, 'na') > 0) ('na', 'No status (${nk(src, 'na')})')])
                    ChoiceChip(key: Key('avg-tab-${t.$1}'), label: Text(t.$2), selected: show == t.$1, onSelected: (_) => setState(() => show = t.$1)),
                ]),
              ),
            for (final r in src.where((r) => show == 'all' || _kind(r) == show))
              if (views && view == 'period') AvgPeriodCard(r: r, status: avgStatus2(r, avgStatus(r)), onTap: () => _open(r)) else _card(r, _map(acts[r['key']])),
            ],
          ],
        ]),
      ),
    );
  }

  // the tab a machinery is under: "check the reading" is with Less; one the report gives no status is 'na'
  String _kind(Map r) { if (r['tab'] != null) return '${r['tab']}'; final c = '${r['code'] ?? ''}'; return c == 'check' ? 'less' : const ['bad', 'more', 'ok', 'less'].contains(c) ? c : 'na'; }

  Widget _card(Map<String, dynamic> r, Map<String, dynamic> a) {
    final st = '${a['st'] ?? 'open'}', col = _stateColor(st), over = views ? _map(d?['over']).containsKey(r['key']) : avgOver(r), sx = views ? avgStatus2(r, avgStatus(r)) : avgStatus(r);
    final why = [for (final w in (r['why'] is List ? r['why'] as List : const [])) '$w'], parts = (asNum(r['parts']) ?? 0).round();
    final words = [
      if ('${a['toName'] ?? ''}'.isNotEmpty) '${a['toName']}',
      if ('${a['pause'] ?? ''}'.isNotEmpty) 'mail stopped up to ${showDate('${a['pause']}')}',
      if (over && r['mailTo'] == 'none' && st != 'closed') 'no e-mail',
    ];
    return Container(
      key: Key('avg-row-${r['no']}'),
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(r),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r['no']}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                Text(['${r['type'] ?? ''}', '${r['owner'] ?? ''}', '${r['ownership'] ?? ''}'].where((x) => x.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted)),
                const SizedBox(height: 6),
                Text('Standard ${'${r['standard'] ?? ''}'.ifEmpty('–')}  ·  Actual ${'${r['actual'] ?? ''}'.ifEmpty('–')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('Fuel as per standard ${avgLitres(r['need'])} · ${views ? 'used' : 'issued'} ${avgLitres(r['fuel'])}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text('Run ${avgRun(r)} · ${r['fills'] ?? 0} fills', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                if (views) Text(parts > 0 ? 'Measured on ${showDate('${r['from'] ?? ''}')} to ${showDate('${r['to'] ?? ''}')} · $parts part${parts == 1 ? '' : 's'}' : 'No part to measure', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                if (!views)
                Text('Reading ${avgReading(r['oKm'], r['oHr'])} (${showDate('${r['oDate'] ?? ''}')}) → ${avgReading(r['cKm'], r['cHr'])} (${showDate('${r['cDate'] ?? ''}')})', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Pill(sx.t, color: sx.fg, bg: sx.bg),
                  if (over || (a.isNotEmpty && st != 'good')) Pill(kAvgStates[st] ?? 'Open', color: col.$1, bg: col.$2),
                ]),
                if (sx.s.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(sx.s, style: TextStyle(fontSize: 12.5, color: sx.fg, fontWeight: FontWeight.w600))),
                if (why.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text('Why: ${why.join(' · ')}', style: const TextStyle(fontSize: 12.5, color: C.red, height: 1.35))),
                if ((asNum(a['mails']) ?? 0) > 0)
                  Padding(padding: const EdgeInsets.only(top: 5), child: Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text('${a['mails']} mail${a['mails'] == 1 ? '' : 's'} · last ${showDate('${a['lastMail'] ?? ''}')}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    if ('${a['lastDel'] ?? ''}'.isNotEmpty) avgDelPill(a['lastDel']),
                  ])),
                if (words.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text(words.join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w600))),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: C.faint),
          ]),
        ),
      ),
    );
  }
}

/// One machinery: its figures, the actions and the history.
class AvgMachineScreen extends StatefulWidget {
  const AvgMachineScreen({super.key, required this.board, required this.row});
  final Map<String, dynamic> board, row;
  @override
  State<AvgMachineScreen> createState() => _AvgMachineScreenState();
}

class _AvgMachineScreenState extends State<AvgMachineScreen> {
  late Map<String, dynamic> act = _map(_map(widget.board['acts'])[widget.row['key']]);
  bool busy = false;
  String err = '';
  // (3.183.0) why, the parts, the mails – asked for when the screen opens (avgOne)
  Map<String, dynamic>? one;
  String oneErr = '';
  bool get views => widget.board['views'] == true;
  bool get sends => views ? _map(widget.board['over']).containsKey(widget.row['key']) : avgOver(widget.row);

  @override
  void initState() {
    super.initState();
    if (views) WidgetsBinding.instance.addPostFrameCallback((_) => _one());
  }

  Future<void> _one() async {
    final s = SessionScope.read(context), p = _map(widget.board['period']);
    try {
      final r = _map(await s.api.call('avgOne', [
        {'no': no, 'from': p['from'], 'to': p['to']}
      ]));
      if (mounted) setState(() { one = r; oneErr = ''; });
    } catch (e) {
      if (mounted) setState(() => oneErr = errText(e));
    }
  }

  String get no => '${widget.row['no']}';
  bool get head => widget.board['head'] == true;
  bool get mine => '${act['to'] ?? ''}'.isNotEmpty && act['to'] == widget.board['me'];

  Future<void> _do(String k, [Map<String, dynamic> x = const {}]) async {
    final s = SessionScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = _map(await s.api.call('avgAct', [
        {'no': no, 'k': k, ...x}
      ]));
      if (!mounted) return;
      setState(() => act = _map(r['act']));
      toast(context, k == 'send' ? 'Mail sent: ${r['note'] ?? ''}' : 'Saved.');
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _note(String k, String title, String label, {bool needed = true}) async {
    final t = await askNote(context, title, label: label, ok: 'Save', needed: needed, neededMsg: 'Write it first.');
    if (t != null && mounted) await _do(k, {'text': t});
  }

  Future<void> _checked() async {
    final found = [for (final f in (widget.board['found'] as List? ?? const [])) '$f'];
    final f = await popDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('What was found'), children: [
        for (final x in found) SimpleDialogOption(key: Key('avg-found-$x'), onPressed: () => Navigator.pop(c, x), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(x, style: const TextStyle(fontSize: 15.5)))),
      ]),
    );
    if (f == null || !mounted) return;
    final t = await askNote(context, 'Checked – $f', label: 'Details', ok: 'Save', needed: f == 'Other', neededMsg: 'Write what was found.');
    if (t != null && mounted) await _do('checked', {'found': f, 'text': t});
  }

  Future<void> _assign() async {
    final people = _list(widget.board['people']);
    final to = await popDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('Give to'), children: [
        if ('${act['to'] ?? ''}'.isNotEmpty) SimpleDialogOption(key: const Key('avg-to-none'), onPressed: () => Navigator.pop(c, ''), child: const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Nobody (take it back)', style: TextStyle(fontSize: 15.5, color: C.red)))),
        for (final p in people) SimpleDialogOption(key: Key('avg-to-${p['email']}'), onPressed: () => Navigator.pop(c, '${p['email']}'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('${p['name']}', style: const TextStyle(fontSize: 15.5)))),
      ]),
    );
    if (to != null && mounted) await _do('assign', {'to': to});
  }

  Future<void> _pause() async {
    final days = await popDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('Stop the mail for'), children: [
        for (final n in const [1, 3, 7, 15, 30]) SimpleDialogOption(key: Key('avg-days-$n'), onPressed: () => Navigator.pop(c, n), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('$n day${n == 1 ? '' : 's'}', style: const TextStyle(fontSize: 15.5)))),
      ]),
    );
    if (days == null || !mounted) return;
    final t = await askNote(context, 'Stop the mail for $days day${days == 1 ? '' : 's'}', label: 'Why – e.g. it is in the workshop', ok: 'Save', neededMsg: 'Write why the mail is stopped.');
    if (t != null && mounted) await _do('pause', {'days': days, 'text': t});
  }

  Future<void> _send() async {
    final trial = _map(widget.board['set'])['trial'] == true;
    final note = await askNote(context, 'Send now – $no', body: [Text(trial ? 'The mail goes now – trial: only to our own addresses.' : 'The mail goes now to its owner.', style: const TextStyle(fontSize: 14, height: 1.4))],
        label: 'Your remark for this mail (empty = the usual words)', ok: 'Send', needed: false);
    if (note != null && mounted) await _do('send', {'text': note});
  }

  // (3.181.0) the owner's e-mail – the vendor's e-mail of Vendor Master – changed from here
  Future<void> _ownerMail() async {
    final s = SessionScope.read(context), owner = '${widget.row['owner'] ?? ''}';
    final v = await askNote(context, 'E-mail of $owner', label: 'E-mail', ok: 'Save', neededMsg: 'Write the e-mail.', max: 120);
    if (v == null || !mounted) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = _map(await s.api.call('avgOwnerMail', [
        {'owner': owner, 'email': v}
      ]));
      if (!mounted) return;
      setState(() {
        widget.row['email'] = r['email'];
        widget.row['mailTo'] = 'owner';
      });
      toast(context, 'E-mail saved.');
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.row, st = '${act['st'] ?? 'open'}', col = _stateColor(st), per = _map(widget.board['period']), may = head || mine;
    final ev = _list(act['ev']), paused = '${act['pause'] ?? ''}'.isNotEmpty, days = asNum(act['days']) ?? 0;
    Widget kp(String l, String v, {bool bad = false}) => Container(
          width: 150,
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l, style: const TextStyle(fontSize: 12, color: C.muted)),
            Text(v, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: bad ? C.red : C.ink)),
          ]),
        );
    Widget btn(String k, String label, VoidCallback on, {bool main = false}) => main
        ? FilledButton(key: Key('avg-do-$k'), style: FilledButton.styleFrom(minimumSize: const Size(0, 46), padding: const EdgeInsets.symmetric(horizontal: 18)), onPressed: busy ? null : on, child: Text(label))
        : OutlinedButton(key: Key('avg-do-$k'), style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), padding: const EdgeInsets.symmetric(horizontal: 18)), onPressed: busy ? null : on, child: Text(label));
    final facts = [
      '${act['toName'] ?? ''}'.isNotEmpty ? 'Given to ${act['toName']}' : 'Given to nobody',
      if (paused) 'Mail stopped up to ${showDate('${act['pause']}')}',
      (asNum(act['mails']) ?? 0) > 0 ? 'Mails sent: ${act['mails']}${'${act['lastMail'] ?? ''}'.isNotEmpty ? ' (last ${showDate('${act['lastMail']}')})' : ''}' : 'No mail sent yet',
    ];
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(title: Text(no, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(key: const Key('avg-one'), padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        Text(['${r['type'] ?? ''}', '${r['owner'] ?? ''}', '${r['ownership'] ?? ''}'].where((x) => x.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 13.5, color: C.muted)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          kp('Opening reading', '${avgReading(r['oKm'], r['oHr'])}\n${showDate('${r['oDate'] ?? ''}')}'),
          kp('Closing reading', '${avgReading(r['cKm'], r['cHr'])}\n${showDate('${r['cDate'] ?? ''}')}'),
          kp('Total run', avgRun(r)),
          kp('Fuel taken', '${fmtNum(asNum(r['fuel']))} L\n${r['fills'] ?? 0} fills'),
          if (r['last'] is Map) kp('Last fill', '${fmtNum(asNum((r['last'] as Map)['qty']))} L\n${showDate('${(r['last'] as Map)['date'] ?? ''}')}'),
          kp('Standard average', '${r['standard'] ?? ''}'.ifEmpty('–')),
          kp('Actual average', '${r['actual'] ?? ''}'.ifEmpty('–'), bad: avgOver(r)),
          kp('Fuel as per standard', avgLitres(r['need'])),
          kp('Status', '${(views ? avgStatus2(r, avgStatus(r)) : avgStatus(r)).t}\n${(views ? avgStatus2(r, avgStatus(r)) : avgStatus(r)).s}', bad: avgOver(r)),
          if (avgOver(r)) kp('Bad for', days > 0 ? '$days day${days == 1 ? '' : 's'}' : '–'),
        ]),
        const SizedBox(height: 8),
        Text('Period: ${showDate('${per['from'] ?? ''}')} to ${showDate('${per['to'] ?? ''}')}', style: const TextStyle(fontSize: 12.5, color: C.muted)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text('Mail goes to: ${'${r['email'] ?? ''}'.isEmpty ? '–' : r['email']}', key: const Key('avg-mailto'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
          if (head && r['ownership'] != 'Own') TextButton(key: const Key('avg-owner-mail'), onPressed: busy ? null : _ownerMail, child: Text('${r['email'] ?? ''}'.isEmpty ? 'Fill' : 'Change')),
        ]),
        OutlinedButton.icon(key: const Key('avg-days'), onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AvgDaysScreen(no: no, from: views ? '${per['from'] ?? ''}' : '', to: views ? '${per['to'] ?? ''}' : ''))), icon: const Icon(Icons.calendar_month_rounded), label: const Text('Day by day – Log Book and fuel')),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (avgOver(r) || act.isNotEmpty) Pill(kAvgStates[st] ?? 'Open', key: const Key('avg-state'), color: col.$1, bg: col.$2),
          Text(facts.join(' · '), style: const TextStyle(fontSize: 13.5, height: 1.4)),
        ]),
        if (avgOver(r) && r['mailTo'] == 'none')
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(r['ownership'] == 'Own' ? 'No address is set for our own machinery (Mail settings).' : 'The owner has no e-mail in Vendor Master.', style: const TextStyle(fontSize: 13.5, color: C.red, fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 12),
        if (!may) const Text('Only a person with Edit on Average Control (or the Admin) or the person this machinery is given to can act on it.', style: TextStyle(fontSize: 13.5, color: C.muted, height: 1.35)),
        if (may)
          Wrap(spacing: 8, runSpacing: 8, children: [
            btn('remark', 'Write a remark', () => _note('remark', 'Write a remark', 'What was said / done'), main: true),
            btn('checked', 'Checked – what was found', _checked),
            btn('std', 'Standard is wrong', () => _note('std', 'Standard is wrong', 'Why the standard is wrong / what it should be')),
            if (head) btn('assign', 'Give to…', _assign),
            if (head && !paused && sends) btn('pause', 'Stop the mail for … days', _pause),
            if (head && paused) btn('resume', 'Start the mail again', () => _do('resume')),
            if (head && sends) btn('send', 'Send the mail now', _send),
            if (head && (st == 'closed' || st == 'std')) btn('reopen', 'Open again', () => _note('reopen', 'Open again', 'Why', needed: false)),
            if (head && st != 'closed') btn('close', 'Close – set right', () => _note('close', 'Close – set right', 'What was set right')),
          ]),
        if (busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(color: C.green)),
        if (err.isNotEmpty) InfoLine(err, bad: true),
        const SizedBox(height: 18),
        if (views) AvgOnePanel(one: one, err: oneErr, status: (q) => avgStatus(q)),
        if (views) const SizedBox(height: 18),
        const Text('History', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: C.muted)),
        const SizedBox(height: 6),
        if (ev.isEmpty) const Text('Nothing done yet.', style: TextStyle(fontSize: 13.5, color: C.muted)),
        for (final (i, e) in ev.indexed)
          Container(
            key: Key('avg-ev-$i'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border(left: BorderSide(width: 3, color: e['k'] == 'bad' ? C.red : e['k'] == 'mail' ? C.amber : e['k'] == 'good' || e['k'] == 'close' ? C.green : C.blue))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${tr(kAvgEvents[e['k']] ?? '${e['k']}')}${'${e['t'] ?? ''}'.isEmpty ? '' : ' – ${e['t']}'}', style: const TextStyle(fontSize: 14, height: 1.35)),
              Text('${_when(e['at'])} · ${'${e['by'] ?? ''}'.isEmpty ? tr('by itself') : e['by']}', style: const TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
      ]),
    );
  }
}

/// The daily mail's settings (the Head Office).
class AvgMailScreen extends StatefulWidget {
  const AvgMailScreen({super.key, required this.board});
  final Map<String, dynamic> board;
  @override
  State<AvgMailScreen> createState() => _AvgMailScreenState();
}

class _AvgMailScreenState extends State<AvgMailScreen> {
  late final Map<String, dynamic> cfg = _map(widget.board['set']);
  late bool on = cfg['on'] == true, trial = cfg['trial'] != false;
  late String when = cfg['when'] == 'more' ? 'more' : 'bad';
  late final at = TextEditingController(text: '${cfg['at'] ?? '08:00'}');
  late final own = TextEditingController(text: [for (final x in (cfg['own'] as List? ?? const [])) '$x'].join(', '));
  late final copy = TextEditingController(text: [for (final x in (cfg['copy'] as List? ?? const [])) '$x'].join(', '));
  late final words = TextEditingController(text: '${cfg['text'] ?? ''}');
  bool busy = false;
  String err = '';

  @override
  void dispose() {
    at.dispose();
    own.dispose();
    copy.dispose();
    words.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final p = at.text.split(':'), t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.tryParse(p.first) ?? 8, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0));
    if (t != null && mounted) setState(() => at.text = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
  }

  // (3.181.0) an employee picked into the addresses (he is also told on his phone when a mail goes)
  Future<void> _pick(TextEditingController into) async {
    final staff = _list(widget.board['staff']);
    final e = await popDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('Add an employee'), children: [
        for (final p in staff) SimpleDialogOption(key: Key('avgm-staff-${p['email']}'), onPressed: () => Navigator.pop(c, '${p['email']}'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('${p['name']} – ${p['email']}', style: const TextStyle(fontSize: 15)))),
      ]),
    );
    if (e == null || !mounted) return;
    final have = into.text.split(RegExp(r'[\s,;]+')).where((x) => x.isNotEmpty).toList();
    if (!have.contains(e)) have.add(e);
    setState(() => into.text = have.join(', '));
  }

  Future<void> _save() async {
    final s = SessionScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await s.api.call('avgMailSet', [
        {'on': on, 'at': at.text.trim(), 'when': when, 'own': own.text, 'copy': copy.text, 'trial': trial, 'text': words.text.trim()}
      ]);
      if (!mounted) return;
      toast(context, 'Mail settings saved.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final miss = '${widget.board['mailMissing'] ?? ''}', last = _map(widget.board['last']);
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(title: const Text('Average Control – the daily mail', style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(key: const Key('avg-mail'), padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        const Text('One time for every owner. The mail looks at the last 30 days up to yesterday.', style: TextStyle(fontSize: 13.5, color: C.muted, height: 1.35)),
        if (miss.isNotEmpty) InfoLine('The server cannot send e-mail yet: $miss', bad: true, help: false),
        SwitchListTile(key: const Key('avgm-on'), contentPadding: EdgeInsets.zero, activeThumbColor: C.green, value: on, onChanged: (v) => setState(() => on = v), title: const Text('Send the mail every day', style: TextStyle(fontWeight: FontWeight.w600))),
        TextField(key: const Key('avgm-at'), controller: at, readOnly: true, onTap: _pickTime, decoration: InputDecoration(labelText: tr('Send daily at'), suffixIcon: const Icon(Icons.schedule_rounded))),
        const SizedBox(height: 12),
        const Text('Send when the status is', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          ChoiceChip(key: const Key('avgm-bad'), label: const Text('Bad (over 30% more fuel)'), selected: when == 'bad', onSelected: (_) => setState(() => when = 'bad')),
          ChoiceChip(key: const Key('avgm-more'), label: const Text('Bad and More diesel (over 10%)'), selected: when == 'more', onSelected: (_) => setState(() => when = 'more')),
        ]),
        const SizedBox(height: 12),
        TextBox(key: const Key('avgm-own'), label: 'Our own machinery – the mail goes to', hint: 'name@company.com, name2@company.com', controller: own, kb: TextInputType.emailAddress, maxLines: 2),
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(key: const Key('avgm-own-add'), onPressed: () => _pick(own), icon: const Icon(Icons.person_add_alt_1_rounded, size: 18), label: const Text('Add an employee'))),
        TextBox(key: const Key('avgm-copy'), label: 'A copy of every mail to', hint: 'name@company.com', controller: copy, kb: TextInputType.emailAddress, maxLines: 2),
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(key: const Key('avgm-copy-add'), onPressed: () => _pick(copy), icon: const Icon(Icons.person_add_alt_1_rounded, size: 18), label: const Text('Add an employee'))),
        TextBox(key: const Key('avgm-words'), label: 'Your own words in every daily mail', controller: words, maxLines: 2),
        SwitchListTile(key: const Key('avgm-trial'), contentPadding: EdgeInsets.zero, activeThumbColor: C.green, value: trial, onChanged: (v) => setState(() => trial = v),
            title: const Text('Trial – send every mail only to our own addresses (the owners get nothing)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5))),
        const Text("A hired machinery's mail goes to its owner's e-mail of Vendor Master. It is sent once a day after this time, by the app open on any computer or phone. Not sent for a machinery that is closed, whose mail is stopped, or whose standard is said to be wrong.",
            style: TextStyle(fontSize: 12.5, color: C.muted, height: 1.4)),
        if (last.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('Last run ${_when(last['at'])}: ${last['sent'] ?? 0} mail(s) for ${last['machines'] ?? 0} machinery${last['trial'] == true ? ' (trial)' : ''}${(asNum(last['failed']) ?? 0) > 0 ? ' · ${last['failed']} not sent: ${last['why'] ?? ''}' : ''}',
                style: const TextStyle(fontSize: 12.5, color: C.muted)),
          ),
        if (err.isNotEmpty) InfoLine(err, bad: true),
        const SizedBox(height: 16),
        FilledButton(key: const Key('avgm-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save')),
      ]),
    );
  }
}

/// (3.181.0, Mechanical update-304) One machinery day by day, for the days of the list: the days, every fill, every Log Book entry (avgDays).
class AvgDaysScreen extends StatefulWidget {
  const AvgDaysScreen({super.key, required this.no, this.from = '', this.to = ''});
  final String no, from, to;      // (3.183.0) the days of the list ('' = the server's own 30 days)
  @override
  State<AvgDaysScreen> createState() => _AvgDaysScreenState();
}

class _AvgDaysScreenState extends State<AvgDaysScreen> {
  Map<String, dynamic>? d;
  String err = '', part = 'days';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = SessionScope.read(context);
    try {
      final r = _map(await s.api.call('avgDays', [
        {'no': widget.no, if (widget.from.isNotEmpty) 'from': widget.from, if (widget.to.isNotEmpty) 'to': widget.to}
      ]));
      if (mounted) setState(() => d = r);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Widget _line(Key key, String date, String a, String b, {String flag = ''}) => Container(
        key: key,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(color: flag.isEmpty ? Colors.white : C.amberSoft, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(date, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
          Text(a, style: const TextStyle(fontSize: 13.5, height: 1.4)),
          if (b.isNotEmpty) Text(b, style: const TextStyle(fontSize: 13.5, height: 1.4)),
          if (flag.isNotEmpty) Text(flag, style: const TextStyle(fontSize: 13, color: C.red, fontWeight: FontWeight.w700)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final x = d, per = _map(x?['period']), tot = _map(x?['total']);
    const flags = {'nolog': 'Fuel taken – no Log Book entry', 'nowork': 'Fuel taken – no work in the Log Book'};
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(title: Text(widget.no, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(key: const Key('avg-days-list'), padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        if (x == null && err.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
        if (err.isNotEmpty) InfoLine(err, bad: true),
        if (x != null) ...[
          Text('Period: ${showDate('${per['from'] ?? ''}')} to ${showDate('${per['to'] ?? ''}')} · Run ${avgRun(tot)} · Fuel ${fmtNum(asNum(tot['fuel']))} L', style: const TextStyle(fontSize: 13.5, color: C.muted, height: 1.35)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final t in const [('days', 'Day by day'), ('fills', 'Fuel entries'), ('logs', 'Log Book entries')]) ChoiceChip(key: Key('avg-part-${t.$1}'), label: Text(t.$2), selected: part == t.$1, onSelected: (_) => setState(() => part = t.$1)),
          ]),
          if (part == 'days')
            for (final y in _list(x['days']))
              _line(Key('avg-day-${y['date']}'), showDate('${y['date']}'), 'Log Book: ${(asNum(y['logs']) ?? 0) > 0 ? '${y['logs']} · ${avgRun(y)}' : tr('none')}', 'Fuel: ${(asNum(y['fills']) ?? 0) > 0 ? '${fmtNum(asNum(y['fuel']))} L (${y['fills']})' : '–'}', flag: flags['${y['flag'] ?? ''}'] ?? ''),
          if (part == 'fills')
            for (final (i, e) in _list(x['fills']).indexed)
              _line(Key('avg-fill-$i'), showDate('${e['date']}'), '${fmtNum(asNum(e['qty']))} L · ${e['source'] ?? ''}${'${e['shift'] ?? ''}'.isEmpty ? '' : ' · ${e['shift']}'}', 'Reading ${avgReading(e['km'], e['hr'])}'),
          if (part == 'logs')
            for (final (i, e) in _list(x['logs']).indexed)
              _line(Key('avg-log-$i'), '${showDate('${e['date']}')}${'${e['shift'] ?? ''}'.isEmpty ? '' : ' · ${e['shift']}'}', 'Reading ${avgReading(e['oKm'], e['oHr'])} → ${avgReading(e['cKm'], e['cHr'])} · ${avgRun(e)}', '${e['driver'] ?? ''}'),
        ],
      ]),
    );
  }
}

/* ---------- the owners without an e-mail ---------- */
final _veAsked = <String>{};

/// Once at a sign-in (of this opening of the app), for a person who may change Vendor Master: the owners without an e-mail –
/// "Fill now" or "Later". A problem reading them stops nothing.
Future<void> offerVendorEmails(BuildContext context, Session s) async {
  if (!s.canEdit('Vendor Master')) return;
  final k = '${s.email}|${s.site?.code ?? ''}';
  if (!_veAsked.add(k)) return;
  List<Map<String, dynamic>> list;
  try {
    list = _list(_map(await s.api.call('vendorEmailGaps', const []))['list']);
  } catch (_) {
    _veAsked.remove(k);
    return;
  }
  if (list.isEmpty || !context.mounted) return;
  final bad = list.where((v) => (asNum(v['bad']) ?? 0) > 0).length;
  final yes = await ask(context, '${list.length} vendor${list.length == 1 ? '' : 's'} have no e-mail',
      'The mail about a low fuel average cannot go to them.${bad > 0 ? ' $bad with a Bad machinery.' : ''} Fill them now, or later.', yes: 'Fill now', no: 'Later');
  if (yes && context.mounted) await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => VendorEmailsScreen(list: list)));
}

/// (a test) asked again at the next call
void forgetVendorEmailsAsked() => _veAsked.clear();

class VendorEmailsScreen extends StatefulWidget {
  const VendorEmailsScreen({super.key, required this.list});
  final List<Map<String, dynamic>> list;
  @override
  State<VendorEmailsScreen> createState() => _VendorEmailsScreenState();
}

class _VendorEmailsScreenState extends State<VendorEmailsScreen> {
  late List<Map<String, dynamic>> list = widget.list;
  final box = <String, TextEditingController>{};
  bool busy = false;
  String err = '';

  TextEditingController _c(String name) => box.putIfAbsent(name, TextEditingController.new);

  @override
  void dispose() {
    for (final c in box.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final s = SessionScope.read(context);
    final out = [
      for (final v in list)
        if (_c('${v['name']}').text.trim().isNotEmpty) {'name': '${v['name']}', 'email': _c('${v['name']}').text.trim()}
    ];
    if (out.isEmpty) {
      setState(() => err = 'Write at least one e-mail, or go back.');
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = _map(await s.api.call('vendorEmailsSave', [out], true));
      if (!mounted) return;
      final n = asNum(r['count']) ?? 0;
      toast(context, 'E-mail saved for $n vendor${n == 1 ? '' : 's'}.');
      final left = _list(r['list']);
      if (left.isEmpty) {
        Navigator.of(context).pop();
      } else {
        setState(() => list = left);
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(title: const Text("Owners' e-mail missing", style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(key: const Key('ve-list'), padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        const Text('These vendors have no e-mail in Vendor Master. The mail about a low fuel average cannot go to them. Fill what you have – the rest later.', style: TextStyle(fontSize: 13.5, color: C.muted, height: 1.35)),
        for (final v in list)
          Container(
            key: Key('ve-row-${v['name']}'),
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${v['name']}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              Text('${v['machines'] ?? 0} machinery${(asNum(v['bad']) ?? 0) > 0 ? ' · ${v['bad']} Bad' : ''}', style: TextStyle(fontSize: 12.5, color: (asNum(v['bad']) ?? 0) > 0 ? C.red : C.muted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextBox(key: Key('ve-box-${v['name']}'), label: 'Email', controller: _c('${v['name']}'), kb: TextInputType.emailAddress),
            ]),
          ),
        if (err.isNotEmpty) InfoLine(err, bad: true),
        const SizedBox(height: 16),
        FilledButton(key: const Key('ve-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save')),
      ]),
    );
  }
}
