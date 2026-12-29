/* THE PIECES OF THE ROYAL PAGES (3.267.0, 29-12-2026 – his approved pictures Final_1 … Final_11): the buttons (gold – what is asked of him, navy – close / open, a line – the other way, red – refuse), the two-part
 * switch, the small word on a card, the row of counts, a face in a gold ring, a page's royal head with something under its title. **A NEW page of HR** takes these – never a button or a head of its own. Look only. */
library;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../screens/hr_me.dart' show hrFace;
import 'hr_look.dart';
import 'hr_skin.dart';
import 'blue.dart' show kPresentOnBlue;
import 'motion.dart' show Bounce;
import 'royal.dart';
import 'theme.dart' show royal;

/// work that is over (his approved pictures Final_4, Final_8: "Completed")
const kDone = Color(0xFF146C2E), kDoneSoft = Color(0xFFDDF3E4);
Color doneInk() => sk.dark ? kPresentOnBlue : kDone;
Color waitInk() => sk.dark ? const Color(0xFFE6CF9A) : const Color(0xFF8A5A0B);
Color lateInk() => sk.dark ? const Color(0xFFF2A59C) : const Color(0xFFB3261E);

enum RK { gold, navy, line, red }

/// A button of a royal page. [busy]: a wheel, and no second press.
Widget rkButton(String text, {required Key key, required VoidCallback? onTap, RK kind = RK.gold, IconData? icon, double height = 48, bool busy = false, double size = 15}) {
  final d = sk.dark, filled = kind == RK.gold || kind == RK.navy;
  final ink = switch (kind) { RK.gold => Sk.goldInk, RK.navy => d ? Royal.goldDark : Royal.gold, RK.line => sk.ink, RK.red => d ? const Color(0xFFF2A59C) : const Color(0xFFB3261E) };
  final off = onTap == null && !busy;
  return Semantics(
    button: true,
    enabled: !off,
    child: Opacity(
      opacity: off ? .5 : 1,
      child: Bounce(
        to: .97,
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            height: height,
            decoration: BoxDecoration(
              gradient: kind == RK.gold ? sk.fill : kind == RK.navy ? (d ? Royal.graphite : Royal.blue) : null,
              color: filled ? null : sk.card,
              borderRadius: BorderRadius.circular(height / 2),
              border: filled ? null : Border.all(color: kind == RK.red ? (d ? const Color(0x66F2A59C) : const Color(0xFFE3B1AC)) : sk.line, width: 1.3),
            ),
            child: InkWell(
              key: key,
              borderRadius: BorderRadius.circular(height / 2),
              onTap: busy ? null : onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  child: busy
                      ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: ink))
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (icon != null) ...[Icon(icon, size: size + 4, color: ink), const SizedBox(width: 7)],
                            m.Text(text, maxLines: 1, style: TextStyle(fontSize: size, fontWeight: FontWeight.w600, color: ink)),
                          ]),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The small word on a card: 'y' waiting (gold) · 'b' in review (blue) · 'r' overdue / refused · 'g' done (green, as on his approved pictures) · '' quiet
Widget rkTag(String text, String tone, {Key? key, IconData? icon}) {
  final d = sk.dark;
  final (Color bg, Color ink) = switch (tone) {
    'y' => d ? (const Color(0x33C8A664), const Color(0xFFE6CF9A)) : (const Color(0xFFFDEFD5), const Color(0xFF8A5A0B)),
    'b' => d ? (const Color(0x336C8BE0), const Color(0xFFC6D3F5)) : (const Color(0xFFDCE2F2), const Color(0xFF1E3162)),
    'r' => d ? (const Color(0x33E5695C), const Color(0xFFF2A59C)) : (const Color(0xFFFCE4E0), const Color(0xFFB3261E)),
    'g' => d ? (kDone.withValues(alpha: .25), kPresentOnBlue) : (kDoneSoft, kDone),
    _ => (sk.blank, sk.muted),
  };
  return Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, size: 13, color: ink), const SizedBox(width: 3)], m.Text(text, maxLines: 1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: ink))]),
  );
}

/// Two (or three) parts of one page – the open one navy with gold words. [onHead]: it stands on the royal head (gold with dark words)
Widget rkSeg(List<(String, IconData?, String)> parts, String at, void Function(String) pick, {bool onHead = false, String prefix = 'seg-'}) => Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: onHead ? const Color(0x1FFFFFFF) : sk.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: onHead ? const Color(0x33FFFFFF) : (sk.cardLine ?? const Color(0xFFEFE6CC)))),
      child: Row(children: [
        for (final (k, icon, name) in parts)
          Expanded(
            child: Semantics(
              button: true,
              selected: at == k,
              child: GestureDetector(
                key: Key('$prefix$k'),
                behavior: HitTestBehavior.opaque,
                onTap: () => pick(k),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(gradient: at != k ? null : onHead ? sk.fill : (sk.dark ? Royal.graphite : Royal.blue), borderRadius: BorderRadius.circular(20)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: () {
                      final c = at == k ? (onHead ? Sk.goldInk : Royal.gold) : (onHead ? Royal.soft : sk.muted);
                      return Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, size: 18, color: c), const SizedBox(width: 6)], m.Text(name, maxLines: 1, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c))]);
                    }(),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );

/// (3.269.0) The parts of a page as one row, a sign over each word – as My tasks has them.
Widget rkParts(List<(String, IconData, String)> parts, String at, void Function(String) pick, {String prefix = 'part-', Key? key}) => Container(
      key: key,
      padding: const EdgeInsets.all(5),
      decoration: sk.box(radius: 23),
      child: Row(children: [
        for (final (k, icon, name) in parts)
          Expanded(
            child: Semantics(
              button: true,
              selected: at == k,
              child: GestureDetector(
                key: Key('$prefix$k'),
                behavior: HitTestBehavior.opaque,
                onTap: at == k ? null : () => pick(k),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 50),
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                  decoration: BoxDecoration(gradient: at == k ? (sk.dark ? Royal.graphite : Royal.blue) : null, borderRadius: BorderRadius.circular(18)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, size: 21, color: at == k ? Royal.gold : sk.muted),
                    const SizedBox(height: 2),
                    FittedBox(fit: BoxFit.scaleDown, child: m.Text(name, maxLines: 1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: at == k ? Royal.gold : sk.muted))),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );

/// A row of round words to choose from (filters): the open one navy.
Widget rkChips(List<(String, String)> l, String at, void Function(String) pick, {String prefix = 'chip-', Widget? end}) => Row(children: [
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (k, t) in l)
              Padding(
                padding: const EdgeInsets.only(right: DS.s2),
                child: GestureDetector(
                  key: Key('$prefix$k'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => pick(k),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(gradient: at == k ? (sk.dark ? Royal.graphite : Royal.blue) : null, color: at == k ? null : sk.card, borderRadius: BorderRadius.circular(18), border: at == k ? null : Border.all(color: sk.line)),
                      child: m.Text(t, maxLines: 1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: at == k ? Royal.gold : sk.ink)),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
      if (end != null) end,
    ]);

/// Counts side by side, each a filter – the open one with a gold edge.
Widget rkCounts(List<(String, int, String, Color)> l, String at, void Function(String) pick, {String prefix = 'n-'}) => IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, x) in l.indexed) ...[
          if (i > 0) const SizedBox(width: DS.s2),
          Expanded(
            child: Semantics(
              button: true,
              selected: at == x.$1,
              child: GestureDetector(
                key: Key('$prefix${x.$1}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => pick(x.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                  decoration: sk.box(radius: 20).copyWith(border: Border.all(color: at == x.$1 ? const Color(0xFFD9A93F) : (sk.cardLine ?? const Color(0xFFEFE6CC)), width: at == x.$1 ? 2 : 1)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    FittedBox(child: m.Text('${x.$2}', key: Key('$prefix${x.$1}-v'), maxLines: 1, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: x.$4, height: 1.2))),
                    FittedBox(child: m.Text(x.$3, maxLines: 1, style: TextStyle(fontSize: 11.5, color: sk.muted))),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]),
    );

/// A heading between two parts of a page, a thin gold line running out beside it.
Widget rkDay(String text, {Widget? end}) => Padding(
      padding: const EdgeInsets.fromLTRB(2, DS.s4, 2, DS.s2),
      child: Row(children: [
        m.Text(text, style: royal(17, sk.ink)),
        const SizedBox(width: DS.s2 + 2),
        Expanded(child: Container(height: 1, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0x99D9A93F), Color(0x00D9A93F)])))),
        if (end != null) end,
      ]),
    );

/// A face in a gold ring; no photo: the first letters on navy.
Widget rkFace(String name, String photo, {double size = 46}) => Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: sk.fill),
      child: hrFace(name, photo, size: size - 4, radius: size / 2, bg: const Color(0xFF14224A), ink: Royal.gold, letters: size * .33),
    );

/// A round sign (navy with a gold sign, a gold ring; [gold]: the other way round).
Widget rkMedal(IconData icon, {double size = 46, bool gold = false}) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: sk.card, border: Border.all(color: gold ? const Color(0xFF14224A) : const Color(0xFFD9A93F), width: 1.5)),
      child: Container(
        width: size - 6,
        height: size - 6,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: gold ? sk.fill : (sk.dark ? Royal.graphite : Royal.blue)),
        child: Icon(icon, size: size * .46, color: gold ? Sk.goldInk : Royal.gold),
      ),
    );

/// The royal head of a page: the way back (none in a tab of the bar), its name, a small gold line of words, [end] on the right, [below] under them.
class RoyalHead extends StatelessWidget implements PreferredSizeWidget {
  const RoyalHead({super.key, required this.title, this.sub = '', this.back = true, this.lead, this.end, this.below, this.height = 74, this.titleSize = 21});
  final String title, sub;
  final bool back;
  final Widget? lead, end, below;
  final double height, titleSize;
  @override
  Size get preferredSize => Size.fromHeight(height);
  @override
  Widget build(BuildContext context) => RoyalGround(
        dark: sk.dark,
        child: SafeArea(
          bottom: false,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s3),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(children: [
                      if (back) ...[Builder(builder: (c) => hrIconBox(Icons.arrow_back_ios_new_rounded, key: const Key('hr-back'), size: 42, icon: 17, tooltip: MaterialLocalizations.of(c).backButtonTooltip, onTap: () => Navigator.of(c).maybePop())), const SizedBox(width: DS.s3)],
                      if (lead != null) ...[lead!, const SizedBox(width: DS.s2 + 2)],
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          m.Text(title, key: const Key('rh-title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: royal(titleSize, Colors.white)),
                          if (sub.isNotEmpty) m.Text(sub, key: const Key('rh-sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: sk.dark ? Royal.goldDark : Royal.gold, height: 1.35)),
                        ]),
                      ),
                      if (end != null) ...[const SizedBox(width: DS.s2), end!],
                    ]),
                  ),
                  if (below != null) Padding(padding: const EdgeInsets.only(top: DS.s2), child: below),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Nothing there: a calm page.
Widget rkEmpty(IconData icon, String title, String text, {Key? key, Widget? action}) => Padding(
      key: key,
      padding: const EdgeInsets.fromLTRB(DS.s6, 56, DS.s6, DS.s8),
      child: Column(children: [
        Container(width: 116, height: 116, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFBF1D6), border: Border.all(color: const Color(0x99E7CF8C))), child: rkMedal(icon, size: 76)),
        const SizedBox(height: DS.s4),
        m.Text(title, textAlign: TextAlign.center, style: royal(22, sk.ink)),
        const SizedBox(height: DS.s2),
        m.Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.45, color: sk.muted)),
        if (action != null) Padding(padding: const EdgeInsets.only(top: DS.s4), child: action),
      ]),
    );

/// A page whose royal head goes on into its first card (his approved picture Final_2): title and [end], then [below] on the same ground; it scrolls with the page – the phone's clock keeps the blue under it.
class RoyalScroll extends StatefulWidget {
  const RoyalScroll({super.key, required this.title, this.sub = '', this.back = false, this.end, this.below, this.note, required this.children, required this.listKey, this.onRefresh, this.foot = 40});
  final String title, sub;
  final bool back;
  final Widget? end, below, note;
  final List<Widget> children;
  final Key listKey;
  final Future<void> Function()? onRefresh;
  final double foot;
  @override
  State<RoyalScroll> createState() => _RoyalScrollState();
}

class _RoyalScrollState extends State<RoyalScroll> {
  final gone = ValueNotifier<bool>(false);

  @override
  void dispose() {
    gone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title, sub = widget.sub, back = widget.back, end = widget.end, below = widget.below, note = widget.note, children = widget.children, listKey = widget.listKey, onRefresh = widget.onRefresh, foot = widget.foot;
    final top = MediaQuery.paddingOf(context).top;
    final list = ListView(key: listKey, physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.only(bottom: foot + MediaQuery.paddingOf(context).bottom), children: [
      RoyalGround(
        dark: sk.dark,
        child: Padding(
          padding: EdgeInsets.fromLTRB(DS.s4 + 2, top + DS.s3, DS.s4 + 2, DS.s5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              if (back) ...[Builder(builder: (c) => hrIconBox(Icons.arrow_back_ios_new_rounded, key: const Key('hr-back'), size: 42, icon: 17, tooltip: MaterialLocalizations.of(c).backButtonTooltip, onTap: () => Navigator.of(c).maybePop())), const SizedBox(width: DS.s3)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(title, key: const Key('rh-title'), maxLines: 1, style: royal(24, Colors.white))),
                  if (sub.isNotEmpty) m.Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: sk.dark ? Royal.goldDark : Royal.gold)),
                ]),
              ),
              if (end != null) ...[const SizedBox(width: DS.s2), end],
            ]),
            if (below != null) Padding(padding: const EdgeInsets.only(top: DS.s4), child: below),
          ]),
        ),
      ),
      if (note != null) note,
      Padding(padding: const EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
    ]);
    // (3.268.0 – his words: "attendance warti black line distey") one blue ground up to the phone's clock; only when the page is scrolled past its head does the same blue stand behind the clock
    return Stack(children: [
      Positioned.fill(child: NotificationListener<ScrollNotification>(onNotification: (n) {
        if (n.metrics.axis == Axis.vertical && n.depth == 0) gone.value = n.metrics.pixels > 90;
        return false;
      }, child: onRefresh == null ? list : RefreshIndicator(edgeOffset: top, onRefresh: onRefresh, child: list))),
      Positioned(left: 0, right: 0, top: 0, height: top, child: IgnorePointer(child: ValueListenableBuilder<bool>(valueListenable: gone, builder: (_, on, __) => AnimatedOpacity(opacity: on ? 1 : 0, duration: const Duration(milliseconds: 160), child: DecoratedBox(decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue)))))),
    ]);
  }
}

/// Figures in one glass strip on the royal ground.
Widget rkStrip(List<(Key, String, String, Color)> l, {Key? key}) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(color: const Color(0x17FFFFFF), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0x47FFFFFF))),
      child: Row(children: [
        for (final (i, x) in l.indexed) ...[
          if (i > 0) Container(width: 1, height: 32, color: const Color(0x33FFFFFF)),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              FittedBox(child: m.Text(x.$2, key: x.$1, maxLines: 1, style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700, color: x.$4, height: 1.2))),
              FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: m.Text(x.$3, maxLines: 1, style: const TextStyle(fontSize: 12, color: Color(0xFFDCE4F8))))),
            ]),
          ),
        ],
      ]),
    );

/// The date of a card: the day over its month, gold on navy.
Widget rkDate(String ymd, {double size = 48}) {
  const mon = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  final d = DateTime.tryParse('${ymd}T00:00:00Z');
  return Container(
    width: size,
    height: size + 2,
    alignment: Alignment.center,
    decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue, borderRadius: BorderRadius.circular(15)),
    child: d == null
        ? const Icon(Icons.event_rounded, size: 21, color: Royal.gold)
        : Column(mainAxisSize: MainAxisSize.min, children: [
            m.Text(d.day.toString().padLeft(2, '0'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Royal.gold, height: 1.1)),
            m.Text(mon[d.month - 1], style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Royal.gold, height: 1.2)),
          ]),
  );
}
