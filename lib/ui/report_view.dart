/* A REPORT ON THE PHONE (3.2.0): the title and dates, the figures on top as tiles, then each table of the report – its heading
 * row stays on top, it slides sideways when it is wider than the phone and up / down inside its box when it is long; group lines
 * (Own / Rental …) green, totals grey, the colour of a sign / status as on the web. */
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../core/rdoc.dart';
import 'theme.dart';
import 't.dart';

Color toneColor(String tone) => switch (tone) { 'bad' => C.red, 'warn' => C.amber, 'good' => C.greenDark, 'info' => C.blue, 'muted' => C.muted, _ => C.ink };

class ReportView extends StatelessWidget {
  const ReportView(this.doc, {super.key, this.onKpi, this.onShare, this.sharing = false});
  final RDoc doc;
  /// (3.230.0, Mechanical update-359) Share of what is shown (the doc's share) – in the page, under "Showing …"; [sharing]: being made
  final VoidCallback? onShare;
  final bool sharing;
  /// (3.230.0, Mechanical update-359) a figure on top that is a filter was pressed (its key – 'all' = all)
  final void Function(String key)? onKpi;
  bool get _on => doc.picked.isNotEmpty && doc.picked != 'all';
  String _key(int i) => i < doc.kpiKeys.length ? doc.kpiKeys[i] : '';
  static Color _tone(String k) => switch (k) { 'bad' => C.red, 'more' => C.amber, 'good' => C.greenDark, 'check' => const Color(0xFFC2410C), _ => C.ink };

  /// One figure on top – a filter when it has a key: pressed, only its machinery; the one chosen marked (its colour, ✓).
  Widget _kpi(int i) {
    final k = _key(i), on = k.isNotEmpty && k != 'all' && k == doc.picked;
    final tone = _tone(k);
    final box = Container(
      key: Key('kpi-$i'),
      constraints: BoxConstraints(minWidth: 96, minHeight: k.isNotEmpty ? 48 : 0),
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      decoration: BoxDecoration(
        color: on ? tone.withValues(alpha: .08) : (i == 0 ? C.greenSoft : Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: on ? tone : C.line, width: on ? 2 : 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(doc.kpis[i].$1, style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(doc.kpis[i].$2, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: i == 0 ? C.greenDark : (k.isNotEmpty && k != 'all' ? tone : C.ink))),
        ]),
        if (on) Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.check_circle_rounded, size: 18, color: tone)),
      ]),
    );
    if (k.isEmpty || onKpi == null) return box;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: Colors.transparent,
        child: InkWell(key: Key('kpi-tap-$k-$i'), borderRadius: BorderRadius.circular(16), onTap: () => onKpi!(k == doc.picked ? 'all' : k), child: box),
      ),
    );
  }
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(doc.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        if (doc.meta.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(doc.meta, style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.35))),
        if (doc.kpis.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < doc.kpis.length; i++) _kpi(i),
          ]),
        ],
        // (3.230.0, Mechanical update-359) what is shown – and "Show all" when a card is chosen
        if (doc.shown.isNotEmpty)
          Container(
            key: const Key('rep-shown'),
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
            decoration: BoxDecoration(color: _on ? _tone(doc.picked).withValues(alpha: .07) : const Color(0xFFF4F6F8), borderRadius: BorderRadius.circular(12), border: Border.all(color: _on ? _tone(doc.picked).withValues(alpha: .35) : C.line)),
            child: Row(children: [
              Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(doc.shown, style: TextStyle(fontSize: 13, height: 1.3, color: _on ? _tone(doc.picked) : C.ink, fontWeight: FontWeight.w600)))),
              if (_on && onKpi != null) TextButton.icon(key: const Key('rep-showall'), onPressed: () => onKpi!('all'), icon: const Icon(Icons.close_rounded, size: 18), label: const Text('Show all')),
            ]),
          ),
        if (doc.share != null && onShare != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('rep-share'),
                onPressed: sharing ? null : onShare,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), foregroundColor: C.ink, side: const BorderSide(color: C.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                icon: sharing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)) : const Icon(Icons.share_rounded, size: 20),
                label: const Text('Share – PDF · WhatsApp'),
              ),
            ),
          ),
        for (final b in doc.blocks)
          if (b is RNote)
            Padding(
              padding: EdgeInsets.only(top: b.heading ? 18 : 8, bottom: b.heading ? 2 : 0),
              child: Text(b.text, style: b.heading ? const TextStyle(fontSize: 16, fontWeight: FontWeight.w800) : b.letter ? const TextStyle(fontSize: 14, color: C.ink, height: 1.4) : const TextStyle(fontSize: 12.5, color: C.muted, height: 1.35)),
            )
          else if (b is RTable)
            Padding(padding: const EdgeInsets.only(top: 12), child: RTableView(b)),
      ]);
}

class RTableView extends StatelessWidget {
  const RTableView(this.tb, {super.key});
  final RTable tb;

  @override
  Widget build(BuildContext context) {
    final units = colUnits(tb);
    final w = [for (var i = 0; i < units.length; i++) math.max(math.max(48.0, math.min(tb.head[i].length, 12) * 8.0 + 18), math.min(300.0, units[i] * 8.8 + 20))];
    final total = w.fold<double>(0, (s, x) => s + x);
    final lines = [...tb.rows, ...tb.foot];
    final tall = lines.length > 14;
    final boxH = math.min(MediaQuery.of(context).size.height * .62, 40.0 + lines.length * 36);
    Widget row(List<RCell> cells, {RKind kind = RKind.normal, bool head = false}) {
      var c = 0;
      final kids = <Widget>[];
      for (final cell in cells) {
        var width = 0.0;
        for (var i = c; i < c + cell.span && i < w.length; i++) {
          width += w[i];
        }
        final right = cell.n || (cell.span == 1 && !head && tb.numCols.contains(c));
        kids.add(Container(
          width: width,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(cell.text,
              textAlign: right ? TextAlign.right : TextAlign.left,
              style: TextStyle(fontSize: head ? 12 : 13, height: 1.25, fontWeight: head || cell.bold || kind == RKind.grand || kind == RKind.group ? FontWeight.w700 : FontWeight.w400, color: head ? C.muted : toneColor(cell.tone))),
        ));
        c += cell.span;
      }
      if (c < w.length) kids.add(SizedBox(width: w.sublist(c).fold<double>(0, (s, x) => s + x)));
      final bg = head
          ? C.slateSoft
          : switch (kind) { RKind.group => cells.isNotEmpty && cells.first.tone.isNotEmpty ? toneColor(cells.first.tone).withValues(alpha: .1) : C.greenSoft, RKind.sub => const Color(0xFFF6F7F9), RKind.grand => const Color(0xFFEDEFF3), RKind.sunday => const Color(0xFFFFF8EE), _ => Colors.white };
      return DecoratedBox(decoration: BoxDecoration(color: bg, border: const Border(bottom: BorderSide(color: C.line))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: kids));
    }

    final header = row([for (final h in tb.head) RCell(h)], head: true);
    final body = lines.isEmpty
        ? Container(width: total, padding: const EdgeInsets.all(16), child: Text(tb.empty.isEmpty ? 'Nothing to show.' : tb.empty, style: const TextStyle(color: C.muted)))
        : tall
            ? SizedBox(
                height: boxH,
                width: total,
                child: ListView.builder(
                  itemCount: lines.length,
                  itemBuilder: (_, i) => row(lines[i].cells, kind: i >= tb.rows.length ? RKind.grand : lines[i].kind),
                ),
              )
            : Column(children: [for (var i = 0; i < lines.length; i++) row(lines[i].cells, kind: i >= tb.rows.length ? RKind.grand : lines[i].kind)]);
    return Container(
      key: Key('rtable-${tb.sheet}'),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: total, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [header, body])),
      ),
    );
  }
}
