// (3.183.0, Mechanical update-306 – his brief of 01-12-2026: "I want to redesign the Diesel Average / Fuel Consumption monitoring module with
// 3 different views … Fill-to-Fill: actual measured fuel efficiency based on consecutive fills. Period-wise: … for a user-selected date
// range … should clearly explain how consumption/average is calculated. Daily: … without falsely claiming exact tank consumption"; "kiti
// wela yana reminder kel … deliver ala ki nahi … average bad ka aahe … systeam genrated reasons")
// The pieces of Average Control's three views – the app's own cards (the web's tables are not shown): the line that says how a view's
// figure is made, a machinery in a period, a machinery day by day, and – for one machinery – why, its parts and the mails about it.
// The server does every calculation (avgBoard, avgPeriodView, avgDaily, avgOne); nothing is worked out here.
import 'package:flutter/material.dart' hide Text;

import '../core/format.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../ui/skeleton.dart';

Map<String, dynamic> _m(Object? v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _l(Object? v) => [for (final x in (v is List ? v : const []).whereType<Map>()) x.cast<String, dynamic>()];
String _d5(Object? k) { final s = showDate('${k ?? ''}'); return s.length >= 5 ? s.substring(0, 5) : s; }
bool _km(Object? u) => u == 'KM' || u == 'KM + Hrs';
bool _hr(Object? u) => u == 'Hrs' || u == 'KM + Hrs';
String avgWork(Map o, Object? unit) => [if (_km(unit)) '${fmtNum(asNum(o['km']) ?? 0)} KM', if (_hr(unit)) '${fmtNum(asNum(o['hr']) ?? 0)} Hrs'].join(' + ');
String _when(Object? iso) {
  final t = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (t == null) return '';
  String p(int n) => n.toString().padLeft(2, '0');
  return '${p(t.day)}-${p(t.month)}-${t.year}, ${p(t.hour)}:${p(t.minute)}';
}
String _lit(Object? v) => asNum(v) == null ? '–' : '${fmtNum(asNum(v))} L';

const kAvgViews = {'fill': 'Fill to Fill', 'period': 'Period', 'daily': 'Daily'};
const kAvgHow = {
  'fill': ('MEASURED', 'From one fill to the next: the run between the two fills and the fuel used in between. Every machinery has ONE line – all its parts together. Fixed litres are given, so the status is of all the parts together, never of one part.'),
  'period': ('MEASURED / ESTIMATE', 'The run = the Log Book of exactly these days. The fuel = the fuel of each fill-to-fill part these days fall in, shared by the work. Days after the last fill are an estimate. Fuel issued in these days is information only.'),
  'daily': ('MONITORING ONLY', 'The work of each day and the fuel issued on it. What is left in the tank is not known, so NO average of a day is shown – only the work, the fuel, what the standard asks and what to look at.'),
};
const kAvgAlerts = {'nolog': 'Fuel without Log Book entry', 'nowork': 'Fuel without work', 'early': 'Early fill', 'big': 'Big fill', 'gap': 'Reading gap'};

/// The small tag: measured (green), estimate (amber), monitoring only (slate).
class AvgTag extends StatelessWidget {
  const AvgTag(this.text, {super.key, this.kind = 'm'});
  final String text, kind;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: kind == 'e' ? C.amber : kind == 'o' ? C.slate : C.greenDark, borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
      );
}

/// The line under the views: what this view's figure is.
class AvgHowLine extends StatelessWidget {
  const AvgHowLine(this.view, {super.key});
  final String view;
  @override
  Widget build(BuildContext context) {
    final h = kAvgHow[view] ?? kAvgHow['fill']!;
    return Container(
      key: Key('avg-how-$view'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AvgTag(h.$1, kind: view == 'daily' ? 'o' : 'm'),
        const SizedBox(height: 6),
        Text(h.$2, style: const TextStyle(fontSize: 12.5, height: 1.4)),
      ]),
    );
  }
}

/// The word of a line in a view: its status when it can be trusted, else why it is not complete.
({String t, String s, Color fg, Color bg}) avgStatus2(Map r, ({String t, String s, Color fg, Color bg}) base) {
  if (r['noWork'] == true) return (t: 'No work', s: '${r['note'] ?? ''}', fg: C.muted, bg: C.bg);
  if (r['est'] == true) return (t: 'Not complete', s: '${r['note'] ?? 'Status after the next fill'}', fg: C.muted, bg: C.bg);
  if (r['little'] == true) return (t: base.t, s: 'too little work to judge', fg: C.amber, bg: C.amberSoft);
  if (r['one'] == true) return (t: base.t, s: 'only 1 part – not counted yet', fg: C.amber, bg: C.amberSoft);
  if (base.t == 'No status') return (t: 'Not complete', s: '${r['note'] ?? ''}', fg: C.muted, bg: C.bg);
  if (r['code'] == 'bad' && asNum(r['pct']) == null) return (t: base.t, s: '${r['note'] ?? 'no run written'}', fg: base.fg, bg: base.bg);
  return base;
}

/// PERIOD – one machinery in exactly the chosen days, with how it was calculated.
class AvgPeriodCard extends StatelessWidget {
  const AvgPeriodCard({super.key, required this.r, required this.status, required this.onTap});
  final Map<String, dynamic> r;
  final ({String t, String s, Color fg, Color bg}) status;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final noWork = r['noWork'] == true, est = r['est'] == true, measured = (asNum(r['measured']) ?? 100).round(), about = measured < 100 && !noWork ? 'about ' : '';
    return Container(
      key: Key('avg-prow-${r['no']}'),
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r['no']}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            Text(['${r['type'] ?? ''}', '${r['owner'] ?? ''}'].where((x) => x.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted)),
            const SizedBox(height: 6),
            Text('Run ${noWork ? '0' : avgWork(r, r['unit'])}  ·  Standard ${'${r['standard'] ?? ''}'.isEmpty ? '–' : r['standard']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            if (!noWork) ...[
              const SizedBox(height: 3),
              Text('Fuel as per standard ${_lit(r['need'])} · used $about${_lit(r['fuel'])}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text('Average $about${'${r['actual'] ?? ''}'.isEmpty ? '–' : r['actual']}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: status.fg)),
            ],
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Pill(status.t, color: status.fg, bg: status.bg),
              if (!noWork) AvgTag(est ? 'estimate' : measured < 100 ? '$measured% measured' : 'measured', kind: est ? 'e' : 'm'),
            ]),
            if (status.s.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(status.s, style: TextStyle(fontSize: 12.5, color: status.fg, fontWeight: FontWeight.w600))),
            const SizedBox(height: 6),
            for (final h in (r['how'] is List ? r['how'] as List : const [])) Padding(padding: const EdgeInsets.only(top: 2), child: Text('$h.', style: const TextStyle(fontSize: 12, color: C.muted, height: 1.35))),
            const SizedBox(height: 4),
            Text('Fuel issued in these days: ${fmtNum(asNum(r['issued']) ?? 0)} L${(asNum(r['fills']) ?? 0) > 0 ? ' (${r['fills']} fill${r['fills'] == 1 ? '' : 's'})' : ''} – information only${noWork && (asNum(r['issued']) ?? 0) > 0 ? ' · fuel without work' : ''}',
                style: TextStyle(fontSize: 12, color: noWork && (asNum(r['issued']) ?? 0) > 0 ? C.red : C.muted, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

/// DAILY – one machinery day by day: the work, the fuel issued, what the standard asks; what to look at. No average of a day.
class AvgDailyCard extends StatelessWidget {
  const AvgDailyCard({super.key, required this.r, required this.onTap});
  final Map<String, dynamic> r;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final days = _l(r['days']), alerts = _l(r['alerts']), unit = r['unit'];
    Widget cell(Map<String, dynamic> o) {
      final f = [for (final x in (o['flags'] is List ? o['flags'] as List : const [])) '$x'], logs = (asNum(o['logs']) ?? 0) > 0, fills = (asNum(o['fills']) ?? 0) > 0;
      final bad = f.contains('nolog') || f.contains('nowork'), warn = f.contains('early') || f.contains('big') || f.contains('gap');
      final word = f.contains('nolog') ? (f.contains('big') ? 'big fill' : '') : f.contains('nowork') ? 'no work' : f.contains('gap') ? 'gap ${o['gap'] ?? ''}' : f.contains('early') ? 'early fill' : f.contains('big') ? 'big fill' : logs && asNum(o['need']) != null ? 'need ${fmtNum(asNum(o['need']))} L' : '';
      return Container(
        key: Key('avg-day-${r['no']}-${o['date']}'),
        width: 104,
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        decoration: BoxDecoration(color: bad ? C.redSoft : warn ? C.amberSoft : !logs && !fills ? C.bg : Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: bad ? C.red.withValues(alpha: .35) : warn ? C.amber.withValues(alpha: .4) : C.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_d5(o['date']), style: const TextStyle(fontSize: 11.5, color: C.muted, fontWeight: FontWeight.w700)),
          Text(logs ? avgWork(o, unit) : (fills ? 'no entry' : '–'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          Text(fills ? '${fmtNum(asNum(o['fuel']))} L' : '–', style: const TextStyle(fontSize: 12.5)),
          Text(word, style: TextStyle(fontSize: 11.5, color: bad ? C.red : warn ? C.amber : C.muted, fontWeight: FontWeight.w600)),
        ]),
      );
    }

    return Container(
      key: Key('avg-drow-${r['no']}'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: onTap,
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r['no']}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                Text(['${r['type'] ?? ''}', '${r['standard'] ?? ''}'].where((x) => x.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: C.faint),
            const SizedBox(width: 10),
          ]),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final o in days) cell(o)])),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Run ${avgWork(r, unit)} · fuel issued ${fmtNum(asNum(r['fuel']) ?? 0)} L · as per standard ${_lit(r['need'])}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            if (alerts.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final a in alerts) Pill('${a['t']}', color: a['lvl'] == 'bad' ? C.red : C.amber, bg: a['lvl'] == 'bad' ? C.redSoft : C.amberSoft)]),
              const SizedBox(height: 4),
              Text('${alerts.first['x'] ?? ''}', style: const TextStyle(fontSize: 12, color: C.muted, height: 1.35)),
            ],
          ]),
        ),
      ]),
    );
  }
}

const _kDel = {
  'delivered': ('Delivered', 'g'), 'bounced': ('Not delivered', 'r'), 'failed': ('Not delivered', 'r'), 'complained': ('Marked as spam', 'r'), 'delivery_delayed': ('Delayed', 'a'), 'sent': ('Sent', 's'),
};
const _kKind = {'daily': 'Daily mail', 'now': 'Send now', 'all': 'Send all now'};

Widget avgDelPill(Object? del) {
  final x = _kDel['$del'] ?? ('Sent', 's');
  return Pill(x.$1, color: x.$2 == 'g' ? C.greenDark : x.$2 == 'r' ? C.red : x.$2 == 'a' ? C.amber : C.muted, bg: x.$2 == 'g' ? C.greenSoft : x.$2 == 'r' ? C.redSoft : x.$2 == 'a' ? C.amberSoft : C.bg);
}

/// One machinery (avgOne): why it is over its standard, its fill-to-fill parts, every mail about it and whether it arrived.
class AvgOnePanel extends StatelessWidget {
  const AvgOnePanel({super.key, required this.one, required this.err, required this.status});
  final Map<String, dynamic>? one;
  final String err;
  final ({String t, String s, Color fg, Color bg}) Function(Map) status;
  @override
  Widget build(BuildContext context) {
    final x = one;
    if (err.isNotEmpty) return InfoLine(err, bad: true);
    if (x == null) return Padding(padding: const EdgeInsets.all(16), child: Skeleton.cards(count: 2));
    final why = _l(x['why']), checked = [for (final c in (x['checked'] is List ? x['checked'] as List : const [])) '$c'], parts = _l(x['parts']), mails = _l(x['mails']), row = _m(x['row']), unit = row['unit'];
    Widget head(String t, Key k) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 4), child: Text(t, key: k, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)));
    Widget box(Widget child, {Key? key}) => Container(key: key, width: double.infinity, margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.fromLTRB(14, 10, 14, 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: child);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      head('Why (${why.where((y) => y['lvl'] != 'info').length})', const Key('avg-why')),
      if (why.isEmpty) Text('In these days this machinery is not over its standard${row['one'] == true ? ' on two parts or more' : ''} – there is nothing to explain.', style: const TextStyle(fontSize: 13, color: C.muted, height: 1.4)),
      if (why.isNotEmpty) const Text('What the entries themselves show – possibilities to check, not a proof.', style: TextStyle(fontSize: 12.5, color: C.muted)),
      for (final (i, y) in why.indexed)
        box(key: Key('avg-why-${y['k']}'), Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 13, backgroundColor: y['lvl'] == 'bad' ? C.red : y['lvl'] == 'warn' ? C.amber : C.slate, child: Text(y['lvl'] == 'info' ? 'i' : '${i + 1}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${y['t']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.3)),
            if ('${y['d'] ?? ''}'.isNotEmpty) Text('${y['d']}', style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.4)),
          ])),
        ])),
      if (why.isNotEmpty && checked.isNotEmpty)
        box(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const CircleAvatar(radius: 13, backgroundColor: C.greenDark, child: Icon(Icons.check_rounded, size: 16, color: Colors.white)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Checked and found in order', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            Text(checked.join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.4)),
          ])),
        ])),
      head('Fill to fill (${parts.length})', const Key('avg-parts')),
      const Text('Fixed litres are given, so one part can be a little up or down; the status is of the total.', style: TextStyle(fontSize: 12.5, color: C.muted)),
      if (parts.isEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${row['note'] ?? 'No part in these days.'}', style: const TextStyle(fontSize: 13, color: C.muted))),
      for (final q in parts)
        box(key: Key('avg-part-${q['from']}'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${_d5(q['from'])} to ${_d5(q['to'])} · ${q['days']} day${q['days'] == 1 ? '' : 's'}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
            Pill(q['code'] == 'bad' && asNum(q['pct']) == null ? 'Fuel, no run' : status(q).t, color: status(q).fg, bg: status(q).bg),
          ]),
          Text('Run ${avgWork(q, unit)} · fuel used ${_lit(q['fuel'])} · as per standard ${_lit(q['need'])}', style: const TextStyle(fontSize: 13, height: 1.4)),
          Text('${'${q['actual'] ?? ''}'.isEmpty ? '–' : q['actual']} · run from ${q['src'] == 'fill' ? 'the fills\' readings' : 'the Log Book${'${q['odd'] ?? ''}'.isEmpty ? '' : ' – ${'${q['odd']}'.toLowerCase()}'}'}', style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.4)),
        ])),
      if (parts.isNotEmpty)
        box(key: const Key('avg-part-total'), Text('Total ${_d5(row['from'])} to ${_d5(row['to'])}: ${avgWork(row, unit)} · ${_lit(row['fuel'])} · ${'${row['actual'] ?? ''}'.isEmpty ? '–' : row['actual']} · as per standard ${_lit(row['need'])}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, height: 1.4))),
      head('Reminders (${mails.length})', const Key('avg-mails')),
      if (mails.isEmpty) const Text('No mail was sent about this machinery yet.', style: TextStyle(fontSize: 13, color: C.muted)),
      for (final (i, m) in mails.indexed)
        box(key: Key('avg-mail-$i'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${_when(m['at'])} · ${_kKind['${m['kind']}'] ?? 'Mail'}${m['trial'] == true ? ' (trial)' : ''}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800))),
            avgDelPill(m['del'] == 'old' || m['del'] == 'unknown' ? 'sent' : m['del']),
          ]),
          Text('To ${(m['to'] is List && (m['to'] as List).isNotEmpty) ? (m['to'] as List).join(', ') : '–'} · ${'${m['by'] ?? ''}'.isEmpty ? 'by itself' : m['by']}', style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.4)),
          Text('${m['note'] ?? ''}'.isEmpty ? 'Usual words' : 'Remark: ${m['note']}', style: const TextStyle(fontSize: 12.5, height: 1.4)),
          if (m['del'] == 'old') const Text('An older mail – its delivery was not recorded.', style: TextStyle(fontSize: 12, color: C.muted)),
          if ('${m['why'] ?? ''}'.isNotEmpty) Text('${m['why']}', style: const TextStyle(fontSize: 12, color: C.red, fontWeight: FontWeight.w600)),
        ])),
    ]);
  }
}
