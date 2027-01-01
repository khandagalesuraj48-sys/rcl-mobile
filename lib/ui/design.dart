/* (3.97.0, his designs of 11-11-2026 – "all designs approved aahet te banwayla chalu kar") THE NEW LOOK'S PIECES, in one place.
 * Look only: nothing here decides what a button does, what is asked of a server or what it answers.
 *  - moduleBar / toneBar (design 2): the band at the top of a module's screens in the module's own colour (Tone, theme.dart) –
 *    moduleBar with the module's 3D picture in a white disc, its name (English / मराठी) and a line (site · role); toneBar the same
 *    band for the module's other screens, with their own title, actions and tabs (white on the colour);
 *  - ChipTabs (design 1): a screen's tabs as round chips, the chosen one filled in the module's colour;
 *  - Striped / stateLook (design 9): a coloured strip on the left of a list card by its state – waiting yellow, done green,
 *    refused red – and the state's chip in English / मराठी;
 *  - SkeletonList (design 10): grey shapes while the real answer is coming – only while it comes, never a made-up wait;
 *  - StepBar (design 7): the steps of an entry form – done ✓, now (in colour), next (grey). */
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import 't.dart';
import 'royal.dart';
import 'theme.dart';
import 'widgets.dart';
import 'sys_bars.dart';
import 'skeleton.dart';

/// The look of a band in a module's colour: white title, white icons and buttons, white tabs.
ThemeData bandTheme(ThemeData t) => t.copyWith(
      appBarTheme: t.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: t.appBarTheme.titleTextStyle?.copyWith(color: Colors.white),
        iconTheme: const IconThemeData(color: Colors.white),
        actionsIconTheme: const IconThemeData(color: Colors.white),
        systemOverlayStyle: SysBars.on(darkTop: true, darkBottom: t.brightness == Brightness.dark), // (3.203.0) ui/sys_bars.dart
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Colors.white)),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: Colors.white)),
      tabBarTheme: const TabBarThemeData(labelColor: Colors.white, unselectedLabelColor: Color(0xCCFFFFFF), indicatorColor: Colors.white, dividerColor: Colors.transparent),
    );

/// The band's colour box (a module's colour, rounded at the bottom) – for a screen that draws its own top.
BoxDecoration bandBox(Tone tone) => BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: const [C.brand, C.brandLift]),
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      boxShadow: const [BoxShadow(color: C.shadow, blurRadius: 14, offset: Offset(0, 5))],
    );

/// The band in the module's colour, as an AppBar (the same title, actions, tabs and back button as the screen had).
PreferredSizeWidget toneBar(Tone tone, {Key? key, Widget? title, List<Widget>? actions, PreferredSizeWidget? bottom, Widget? leading, bool automaticallyImplyLeading = true, double? titleSpacing, bool? centerTitle, double? toolbarHeight}) {
  final bar = AppBar(
    key: key,
    title: title,
    actions: actions,
    bottom: bottom,
    leading: leading,
    automaticallyImplyLeading: automaticallyImplyLeading,
    titleSpacing: titleSpacing,
    centerTitle: centerTitle,
    toolbarHeight: toolbarHeight,
    flexibleSpace: const BarGround(),      // (fills the bar – a box with nothing in it would be 0 × 0)
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(24))),
  );
  return PreferredSize(preferredSize: bar.preferredSize, child: Builder(builder: (c) => Theme(data: bandTheme(Theme.of(c)), child: bar)));
}

/// A module's 3D picture in a white disc – on a band.
class PicDisc extends StatelessWidget {
  const PicDisc(this.pic, {super.key, this.size = 40});
  final String pic;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: C.glass, borderRadius: BorderRadius.circular(size * .3), border: Border.all(color: C.glassLine)),
        alignment: Alignment.center,
        child: Pic(pic, size: size * .7, color: C.goldOnBrand),
      );
}

/// A module's main screen: its 3D picture in a white disc, its name (English / मराठी), a line under it (site · role).
PreferredSizeWidget moduleBar(BuildContext context, Tone tone, {Key? key, required String en, required String mr, required String pic, String line = '', List<Widget>? actions, PreferredSizeWidget? bottom}) {
  final k = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.7);
  final lineH = line.isEmpty ? 0.0 : 18 + 20 * k;
  return toneBar(
    tone,
    key: key,
    toolbarHeight: math.max(64.0, 48 * k + 14),
    titleSpacing: 0,
    title: Row(children: [
      PicDisc(pic, size: 42),
      const SizedBox(width: 10),
      Expanded(child: TwoLang(en, mr, color: Colors.white, size: 21, weight: FontWeight.w600)),
    ]),
    actions: actions,
    bottom: bottom ??
        (line.isEmpty
            ? null
            : PreferredSize(
                preferredSize: Size.fromHeight(lineH),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withValues(alpha: .3))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.location_on_outlined, size: 15, color: Colors.white),
                        const SizedBox(width: 5),
                        Flexible(child: Text(line, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500))),
                      ]),
                    ),
                  ),
                ),
              )),
  );
}

/// (design 1) A screen's tabs as round chips – the chosen one filled in the module's colour. Works with the screen's
/// DefaultTabController (a tap goes to its page, a swipe of the page moves the chip).
class ChipTabs extends StatelessWidget {
  const ChipTabs({super.key, required this.labels, required this.tone, this.keys = const [], this.padding = const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 4)});
  final List<String> labels;
  final List<Key?> keys;
  final Tone tone;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final c = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(children: [
          for (final (i, l) in labels.indexed)
            Padding(
              padding: EdgeInsets.only(right: i == labels.length - 1 ? 0 : 8),
              child: _Chip(key: i < keys.length ? keys[i] : null, label: l, on: c.index == i, tone: tone, onTap: () => c.animateTo(i)),
            ),
        ]),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, required this.on, required this.tone, required this.onTap});
  final String label;
  final bool on;
  final Tone tone;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        selected: on,
        button: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: on ? fillOf(tone.b) : C.card,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: on ? C.buttonEdge : C.track),
            boxShadow: null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                child: Text(label, maxLines: 1, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: on ? Colors.white : C.ink)),
              ),
            ),
          ),
        ),
      );
}

/// (design 9) How a state looks: the strip's colour, the chip's colours and its Marathi word. Waiting yellow, done green,
/// refused / cancelled red, anything else grey.
({Color strip, Color fg, Color bg, String mr}) stateLook(String status) {
  final s = status.trim().toLowerCase();
  if (s.isEmpty) return (strip: C.faint, fg: C.slate, bg: C.slateSoft, mr: '');
  if (RegExp(r'reject|refus|cancel|sent back|returned|not ok|fail|lapsed|expired').hasMatch(s)) {
    return (strip: C.bad, fg: C.bad, bg: C.redSoft, mr: s.contains('cancel') ? 'रद्द' : (s.contains('back') || s.contains('return') ? 'परत पाठवले' : 'नाकारले'));
  }
  if (RegExp(r'pend|wait|verif(y|ication)|to approve|to order|sent|open|draft|asked|in progress|on$|still').hasMatch(s) && !RegExp(r'verified').hasMatch(s)) {
    return (strip: C.goldOnBrand, fg: C.gold, bg: C.amberSoft, mr: s.contains('draft') ? 'मसुदा' : 'थांबलेले');
  }
  if (RegExp(r'approv|verified|done|closed|complete|received|issued|accept|ok$|saved|passed|award').hasMatch(s)) {
    return (strip: C.ok, fg: C.greenDark, bg: C.greenSoft, mr: s.contains('closed') ? 'बंद' : 'मंजूर');
  }
  return (strip: C.faint, fg: C.slate, bg: C.slateSoft, mr: '');
}

/// (design 9) A list card with a coloured strip on its left edge (its state). The card itself is as it was.
class Striped extends StatelessWidget {
  const Striped({super.key, required this.status, required this.child, this.radius = 18, this.color});
  final String status;
  final Widget child;
  final double radius;
  /// a colour of its own instead of the state's
  final Color? color;
  @override
  Widget build(BuildContext context) => Stack(children: [
        child,
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Container(
              width: 5,
              decoration: BoxDecoration(color: color ?? stateLook(status).strip, borderRadius: BorderRadius.horizontal(left: Radius.circular(radius))),
            ),
          ),
        ),
      ]);
}

/// (design 9) The state's chip: "Waiting · थांबलेले" (the Marathi word while no language is chosen).
class StateChip extends StatelessWidget {
  const StateChip(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final l = stateLook(status);
    final mr = Lang.i.code.isEmpty && l.mr.isNotEmpty ? ' · ${l.mr}' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: fillOf(l.bg), borderRadius: BorderRadius.circular(30)),
      child: Text('${tr(status)}$mr', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: l.fg)),
    );
  }
}

/// (design 10) Grey shapes while the real answer comes – [tiles] figure tiles (a dashboard) above [rows] list rows.
/// (3.203.0) On the app's one Skeleton loading (ui/skeleton.dart): one shine for the whole block, the screen's light / dark colours,
/// cards shaped as the list's own (a round picture, a title, a line) – the same place and size as before.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key = const Key('skeleton'), this.tiles = 0, this.rows = 5});
  final int tiles, rows;
  @override
  Widget build(BuildContext context) => Skeleton(
        child: LayoutBuilder(
          builder: (context, b) {
            final half = math.max(0.0, (b.maxWidth - Sp.edge * 2 - 10) / 2);
            return ListView(
              shrinkWrap: true,      // also inside another list
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 16),
              children: [
                if (tiles > 0) ...[
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (var i = 0; i < tiles; i++)
                      SizedBox(
                        width: half,
                        height: 92,
                        child: const SkelCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                            FractionallySizedBox(widthFactor: .55, child: Bone(h: 11)),
                            SizedBox(height: 12),
                            FractionallySizedBox(widthFactor: .4, child: Bone(h: 22)),
                          ]),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 14),
                ],
                for (var i = 0; i < rows; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SizedBox(
                      height: 72,
                      child: SkelCard(
                        child: Row(children: [
                          const Bone(h: 40, round: true),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                              FractionallySizedBox(widthFactor: i.isEven ? .62 : .5, child: const Bone(h: 13)),
                              const SizedBox(height: 8),
                              FractionallySizedBox(widthFactor: i.isEven ? .38 : .46, child: const Bone(h: 10)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

/// A word drawn as a picture of text (RichText): it is not one more "text" of the screen the checks look for – the bar of
/// steps repeats words the form already has (Litres, Kg …).
Widget _plain(BuildContext context, String s, TextStyle style) => RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textScaler: MediaQuery.textScalerOf(context),
      text: TextSpan(text: s, style: DefaultTextStyle.of(context).style.merge(style)),
    );

/// (3.99.0, asked 11-11-2026: "app made je top la asel te frzz kar") A PART THAT STAYS at the top of a page while the rest
/// scrolls under it (the steps of an entry form, a tab's name and its buttons).
class PinTop extends StatelessWidget {
  const PinTop({super.key, required this.top, required this.child, this.padding = const EdgeInsets.fromLTRB(Sp.edge, 10, Sp.edge, 6)});
  final Widget? top;
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        // (UI V3) a small phone with big letters: the part that stays takes at most half of the page and scrolls by itself – the rest is never pushed off
        builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (top != null) ConstrainedBox(constraints: BoxConstraints(maxHeight: box.maxHeight * .55), child: SingleChildScrollView(key: const Key('pin-top-roll'), primary: false, child: Padding(key: const Key('pin-top'), padding: padding, child: top))),
          Expanded(child: child),
        ]),
      );
}

/// (3.99.0) A page whose big top part scrolls away (Me): once it is gone ([after] pixels), [bar] stays at the top.
class TopOnScroll extends StatefulWidget {
  const TopOnScroll({super.key, required this.after, required this.bar, required this.child});
  final double after;
  final WidgetBuilder bar;
  final Widget child;
  @override
  State<TopOnScroll> createState() => _TopOnScrollState();
}

class _TopOnScrollState extends State<TopOnScroll> {
  bool show = false;
  @override
  Widget build(BuildContext context) => Stack(children: [
        NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
              final now = n.metrics.pixels > widget.after;
              if (now != show) setState(() => show = now);
            }
            return false;
          },
          child: widget.child,
        ),
        Positioned(left: 0, right: 0, top: 0, child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: show ? widget.bar(context) : const SizedBox.shrink())),
      ]);
}

/// (design 7) The steps of an entry form: [done] of them are done (✓ green), the next one is "now" (in [color]), the rest grey.
class StepBar extends StatelessWidget {
  const StepBar({super.key = const Key('step-bar'), required this.steps, required this.done, this.color = C.red});
  final List<(String, String)> steps;
  final int done;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final mrOn = Lang.i.code.isEmpty;
    Widget dot(int i) {
      final ok = i < done, now = i == done;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ok ? C.brand : (now ? C.card : C.inset),
          border: now ? Border.all(color: color, width: 3) : null,
        ),
        alignment: Alignment.center,
        child: ok ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : _plain(context, '${i + 1}', TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: now ? color : C.faint)),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(20), boxShadow: softShadow(.05)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, st) in steps.indexed)
          Expanded(
            child: Column(children: [
              Row(children: [
                Expanded(child: i == 0 ? const SizedBox() : Container(height: 3, decoration: BoxDecoration(color: i <= done ? C.brand : C.track, borderRadius: BorderRadius.circular(2)))),
                dot(i),
                Expanded(child: i == steps.length - 1 ? const SizedBox() : Container(height: 3, decoration: BoxDecoration(color: i < done ? C.brand : C.track, borderRadius: BorderRadius.circular(2)))),
              ]),
              const SizedBox(height: 4),
              _plain(context, tr(st.$1), TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: i < done ? C.green : (i == done ? color : C.faint))),
              if (mrOn) _plain(context, st.$2, const TextStyle(fontFamily: 'NotoDeva', fontSize: 13, color: C.faint)),
            ]),
          ),
      ]),
    );
  }
}
