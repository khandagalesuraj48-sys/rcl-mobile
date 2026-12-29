/* A LIST OF SETTINGS IN CARDS (3.261.0, 27-12-2026 – his words: "card systeam banaw iphone setting page kas aahe tas"; his pictures of the same day): cards of rows on a quiet page –
 * a coloured sign, the name, a small word of where it stands, ›; a fine line between two rows that begins under the name. Look only: what a row opens is the page's own.
 *   SetPage – the page: a big title (the menu) or a thin bar with the way back · SetCard – one card · SetRow – one row · SetLine – the line between two.
 * Every size from [DS]; the person's text size is respected; from 280 (a folded phone's cover) to a tablet (the cards stop at 620). */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import 'hr_skin.dart';
import 'royal.dart';
import 'motion.dart' show Bounce;
import 't.dart';

/// the colours of the signs – one a kind of thing, the same in the light and the dark
abstract final class SetC {
  static const blue = Color(0xFF2F6FDE), green = Color(0xFF1D3473), slate = Color(0xFF6A7387), violet = Color(0xFF5558C8), teal = Color(0xFF1C3372), orange = Color(0xFFD9A22B), red = Color(0xFFCF4A41), gold = Color(0xFFB9831A), grey = Color(0xFF7B8394);
  static Color get page => sk.dark ? sk.bg : const Color(0xFFF2F3F7);
  static Color get card => sk.dark ? const Color(0xFF1F1F22) : Colors.white;
  static Color get line => sk.dark ? const Color(0xFF313136) : const Color(0xFFE6E8EE);
  static Color get quiet => sk.dark ? const Color(0xFF9A9AA2) : const Color(0xFF6F778B);
  static Color get arrow => sk.dark ? const Color(0xFF5C5C64) : const Color(0xFFB4BAC8);
  static Color get good => sk.dark ? const Color(0xFF9DB4F5) : const Color(0xFF17295B);
  static Color get warn => sk.dark ? const Color(0xFFE0B25A) : const Color(0xFF9A6414);
  static Color get bad => sk.dark ? const Color(0xFFFF7A70) : const Color(0xFFC22A1B);
}

/// The page: its cards one under another, never wider than 620, clear of the phone's bars. [back] – the thin bar with the way back to that page; none – a big title.
class SetPage extends StatelessWidget {
  const SetPage({super.key, required this.listKey, required this.title, this.mr = '', this.back, this.backMr = '', required this.children, this.onRefresh});
  final Key listKey;
  final String title, mr, backMr;
  final String? back;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context), side = mq.size.width > 652 ? (mq.size.width - 620) / 2 : DS.s4;
    final list = ListView(
      key: listKey,
      padding: EdgeInsets.fromLTRB(side, back == null ? mq.padding.top + DS.s3 : DS.s3, side, DS.s6 + mq.padding.bottom),
      children: [
        if (back == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(DS.s1, DS.s1, 0, DS.s3),
            child: Row(children: [
              Expanded(child: Text(title, mr: mr, style: TextStyle(fontFamily: 'Montserrat', fontSize: 27, fontWeight: FontWeight.w800, color: sk.ink, height: 1.2))),
            ]),
          ),
        ...children,
      ],
    );
    final body = onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, edgeOffset: back == null ? mq.padding.top : 0, child: list);
    if (back == null) return ColoredBox(color: SetC.page, child: body);
    final way = sk.dark ? Royal.goldDark : Royal.gold;
    return Scaffold(
      backgroundColor: SetC.page,
      body: Column(children: [
        RoyalGround(dark: sk.dark, child: SafeArea(
          bottom: false,
          minimum: const EdgeInsets.only(bottom: DS.s2),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            // (the title in the middle of the page whatever the way back is called; a long pair of names: the title gives way first)
            child: LayoutBuilder(
              builder: (context, box) => Stack(alignment: Alignment.center, children: [
                Padding(padding: EdgeInsets.symmetric(horizontal: box.maxWidth * .29), child: Text(title, mr: mr, key: const Key('set-title'), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: Colors.white))),
                Row(children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * .29),
                    child: Tooltip(
                      message: MaterialLocalizations.of(context).backButtonTooltip,
                      child: InkWell(
                        key: const Key('hr-back'),
                        borderRadius: BorderRadius.circular(DS.rCtl),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: DS.ctlTouch, minWidth: DS.ctlTouch),
                          child: Padding(
                            padding: const EdgeInsets.only(left: DS.s1),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.chevron_left_rounded, size: 28, color: way),
                              Flexible(child: Text(back!, mr: backMr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, color: way))),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                ]),
              ]),
            ),
          ),
        )),
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: body)),
      ]),
    );
  }
}

/// One card of rows; a line between two of them ([lines] false: the rows bring their own).
class SetCard extends StatelessWidget {
  const SetCard({super.key, required this.children, this.lines = true});
  final List<Widget> children;
  final bool lines;
  @override
  Widget build(BuildContext context) => children.isEmpty
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(bottom: DS.s5),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: SetC.card, borderRadius: BorderRadius.circular(DS.s4), border: Border.all(color: sk.cardLine ?? SetC.line)),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, w) in children.indexed) ...[if (i > 0 && lines) const SetLine(), w],
          ]),
        );
}

/// the fine line between two rows – it begins under the name
class SetLine extends StatelessWidget {
  const SetLine({super.key});
  @override
  Widget build(BuildContext context) => Container(height: 1, margin: const EdgeInsets.only(left: 56), color: SetC.line);
}

/// One row: its sign, its name, where it stands ([good] green with nothing to do, [warn] something to do), ›.
class SetRow extends StatelessWidget {
  const SetRow(this.k, this.icon, this.color, this.en, this.mr, {super.key, this.value = '', this.tone = 0, this.busy = false, this.arrow = true, this.onTap});
  final String k, en, mr, value;
  final IconData icon;
  final Color color;

  /// of the small word: 0 quiet, 1 good, 2 something to do
  final int tone;
  final bool busy, arrow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key(k),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, DS.s2, DS.s3, DS.s2),
              child: Row(children: [
                Container(width: 29, height: 29, alignment: Alignment.center, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(DS.s2)), child: Icon(icon, size: 19, color: Colors.white)),
                const SizedBox(width: 13),
                Expanded(
                  child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: DS.s2, children: [
                    Text(en, mr: mr, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, color: sk.ink, height: 1.25)),
                    if (value.isNotEmpty)
                      m.Text(value, key: Key('$k-st'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: tone == 1 ? SetC.good : tone == 2 ? SetC.warn : SetC.quiet, height: 1.25)),
                  ]),
                ),
                if (busy) Padding(padding: const EdgeInsets.only(left: DS.s2), child: SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: SetC.quiet))),
                if (arrow) Padding(padding: const EdgeInsets.only(left: 3), child: Icon(Icons.chevron_right_rounded, size: 21, color: SetC.arrow)),
              ]),
            ),
          ),
        ),
      );
}

/// A card that is one button ("Sign out").
class SetButton extends StatelessWidget {
  const SetButton(this.k, this.en, this.mr, {super.key, required this.onTap, this.danger = false});
  final String k, en, mr;
  final VoidCallback onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => Bounce(
        to: .98,
        child: SetCard(children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: Key(k),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 50),
                child: Center(child: Padding(padding: const EdgeInsets.all(DS.s3), child: Text(en, mr: mr, textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: danger ? SetC.bad : sk.link)))),
              ),
            ),
          ),
        ]),
      );
}

/// Two parts of one page ("My team | Our team"): the one shown is raised.
class SetSwitch extends StatelessWidget {
  const SetSwitch({super.key, required this.parts, required this.at, required this.onPick, this.counts = const {}});

  /// (3.269.0) a small red number beside a part's name (by its key; 0 = none)
  final Map<String, int> counts;

  /// key, English, मराठी
  final List<(String, String, String)> parts;
  final int at;
  final void Function(int) onPick;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(DS.s3), border: Border.all(color: sk.cardLine ?? sk.line)),
        child: Row(children: [
          for (final (i, p) in parts.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == at,
                child: GestureDetector(
                  key: Key(p.$1),
                  behavior: HitTestBehavior.opaque,
                  onTap: i == at ? null : () => onPick(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: DS.s2, vertical: DS.s1),
                    decoration: BoxDecoration(
                      gradient: i == at ? (sk.dark ? Royal.graphite : Royal.blue) : null,
                      border: i == at ? Border.all(color: sk.dark ? const Color(0x59C8A664) : const Color(0x8CE6B94E)) : null,
                      borderRadius: BorderRadius.circular(DS.rCtl),
                      boxShadow: i == at && !sk.dark ? const [BoxShadow(color: Color(0x1F0F1F3D), blurRadius: 6, offset: Offset(0, 2))] : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(p.$2, mr: p.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: i == at ? FontWeight.w600 : FontWeight.w500, color: i == at ? (sk.dark ? Royal.goldDark : Royal.gold) : SetC.quiet)),
                        if ((counts[p.$1] ?? 0) > 0) Padding(padding: const EdgeInsets.only(left: 5), child: Container(key: Key('${p.$1}-n'), constraints: const BoxConstraints(minWidth: 18), height: 18, padding: const EdgeInsets.symmetric(horizontal: 5), alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFD93025), borderRadius: BorderRadius.circular(9)), child: m.Text('${counts[p.$1]}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white, height: 1)))),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// a page's body with [lead] (a [SetSwitch]) fixed over it; none – the body as it is
Widget under(Widget? lead, Widget body) => lead == null
    ? body
    : Column(children: [
        LayoutBuilder(builder: (_, box) => Padding(padding: EdgeInsets.symmetric(horizontal: DS.page(box.maxWidth), vertical: DS.s2), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: lead)))),
        Expanded(child: body),
      ]);
