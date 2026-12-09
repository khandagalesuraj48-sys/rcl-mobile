/* (3.203.0 – his brief "Sketchline Lion – Android Compatibility आणि Skeleton Loading", part 2) SKELETON LOADING – ONE PLACE FOR THE APP.
 *
 * While a screen's data is coming for the FIRST time, it shows the shape of what is coming – its cards, its list, its table, its
 * dashboard, its profile or its form – in soft grey bones with one light shine passing over them; then the data fades in where the
 * bones were (LoadSwap). Never a spinner in the middle of an empty page.
 *
 *   - ONE shine a block: a Skeleton holds one animation; every bone under it shines with it (Shine). No timer of its own per bone.
 *   - Light and dark: the bones follow the screen's theme (the app's light look, an HR look like Midnight Gold).
 *   - Quiet: the shine stops when the phone asks for less motion (Accessibility → Remove animations), when the screen is not seen
 *     (Flutter's TickerMode), and after 30 seconds on its own – a request that never answers does not keep the phone busy. The screen's
 *     own error then shows (the bones are shown only while there is nothing yet AND no error).
 *   - Read by TalkBack as one "Loading" – never as boxes.
 *
 * REFRESH IS NOT THIS: a screen that already shows data keeps it while it asks again (pull to refresh, coming back to it) – no bones,
 * no spinner over it; what changed is put in place when it comes. An action that writes (send the OTP, punch IN / OUT, upload a paper,
 * send for approval, approve …) keeps its own progress on its button until the server has answered. */
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/ds.dart';

/// the bones' colours for this screen's theme
class SkelTone {
  const SkelTone(this.base, this.shine, this.card);
  final Color base, shine, card;
  static const light = SkelTone(Color(0xFFE6EAE7), Color(0xFFF5F7F5), Colors.white);
  static const dark = SkelTone(Color(0xFF2E343B), Color(0xFF3E464F), Color(0xFF1F2429));
  static SkelTone of(BuildContext context) {
    final t = Theme.of(context);
    if (t.brightness != Brightness.dark) return light;
    return SkelTone(dark.base, dark.shine, t.colorScheme.surfaceContainerHigh);
  }
}

class _SkelScope extends InheritedWidget {
  const _SkelScope({required this.anim, required this.moving, required this.tone, required super.child});
  final Animation<double> anim;
  final bool moving;
  final SkelTone tone;
  static _SkelScope? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_SkelScope>();
  @override
  bool updateShouldNotify(_SkelScope o) => o.moving != moving || o.tone != tone || o.anim != anim;
}

/// One block of bones with its one shine. [label] – what TalkBack says ("Loading").
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child, this.label = 'Loading'});
  final Widget child;
  final String label;

  /// a list: rows of [lead] (a round picture) and [lines] lines of text, each in its own card
  static Widget list({Key? key, int rows = 6, bool lead = true, int lines = 2}) => _Preset(key: key, kind: _K.list, n: rows, lead: lead, lines: lines);

  /// cards: a title, lines of text and a row of small chips
  static Widget cards({Key? key, int count = 3}) => _Preset(key: key, kind: _K.cards, n: count);

  /// a table: a header and [rows] rows of [cols] cells (it scrolls sideways when the real one does)
  static Widget table({Key? key, int rows = 7, int cols = 4}) => _Preset(key: key, kind: _K.table, n: rows, cols: cols);

  /// a dashboard: the figures in a row of tiles, a chart, and a short list
  static Widget dashboard({Key? key, int tiles = 4}) => _Preset(key: key, kind: _K.dashboard, n: tiles);

  /// a person's page: the picture and the name, then two parts of details
  static Widget profile({Key? key}) => _Preset(key: key, kind: _K.profile);

  /// a form: [fields] labels with their boxes and the button
  static Widget form({Key? key, int fields = 5}) => _Preset(key: key, kind: _K.form, n: fields);

  /// one record's details: its title and [rows] lines of "name – value"
  static Widget detail({Key? key, int rows = 8}) => _Preset(key: key, kind: _K.detail, n: rows);

  /// tiles of a home: a round icon and a word each
  static Widget tiles({Key? key, int count = 6}) => _Preset(key: key, kind: _K.tiles, n: count);

  /// one block [height] high (a chart, a picture, one card)
  static Widget box({Key? key, double height = 120, double? width, double radius = DS.rCard}) => Skeleton(key: key, child: Shine(child: Bone(w: width, h: height, r: radius)));

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  Timer? _rest;
  bool _still = false, _less = false;

  @override
  void initState() {
    super.initState();
    // (never for ever: after 30 s the bones stay still – the screen's own error or data comes in their place)
    _rest = Timer(const Duration(seconds: 30), () {
      if (!mounted) return;
      _c.stop();
      setState(() => _still = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _less = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_less || _still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.label,
        container: true,
        liveRegion: false,
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: _SkelScope(anim: _c, moving: !_less && !_still, tone: SkelTone.of(context), child: widget.child),
          ),
        ),
      );
}

class _Slide extends GradientTransform {
  const _Slide(this.v);
  final double v;
  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(bounds.width * (v * 2.2 - 1.1), 0, 0);
}

/// The shine over the bones inside it (one card's bones) – the Skeleton above gives its moment.
class Shine extends StatelessWidget {
  const Shine({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final s = _SkelScope.of(context);
    if (s == null || !s.moving) return child;
    final t = s.tone;
    return AnimatedBuilder(
      animation: s.anim,
      child: child,
      builder: (_, ch) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) => LinearGradient(colors: [t.base, t.shine, t.base], stops: const [.3, .5, .7], transform: _Slide(s.anim.value)).createShader(r),
        child: ch,
      ),
    );
  }
}

/// One bone: [w] wide (null – as wide as there is room), [h] high, [r] its corners; [round] – a circle [h] across.
class Bone extends StatelessWidget {
  const Bone({super.key, this.w, this.h = 12, this.r = 6, this.round = false});
  final double? w;
  final double h, r;
  final bool round;
  @override
  Widget build(BuildContext context) {
    final c = (_SkelScope.of(context)?.tone ?? SkelTone.of(context)).base;
    return SizedBox(
      width: round ? h : w,
      height: h,
      child: DecoratedBox(decoration: BoxDecoration(color: c, borderRadius: round ? null : BorderRadius.circular(r), shape: round ? BoxShape.circle : BoxShape.rectangle)),
    );
  }
}

/// A card of bones in the card's own colour (its corners and padding of the ERP's design system).
class SkelCard extends StatelessWidget {
  const SkelCard({super.key, required this.child, this.pad});
  final Widget child;
  final double? pad;
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, tone = _SkelScope.of(context)?.tone ?? SkelTone.of(context);
    return Container(
      padding: EdgeInsets.all(pad ?? DS.card(w)),
      decoration: BoxDecoration(color: tone.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: tone.base.withValues(alpha: .55))),
      child: Shine(child: child),
    );
  }
}

/// The bones while there is nothing yet, the data when it has come – faded one into the other, the layout kept (no jump);
/// at once when the phone asks for less motion. [loading] – nothing to show yet (and no error).
class LoadSwap extends StatelessWidget {
  const LoadSwap({super.key, required this.loading, required this.skeleton, required this.child});
  final bool loading;
  final Widget skeleton, child;
  @override
  Widget build(BuildContext context) {
    final less = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: less ? Duration.zero : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, if (cur != null) cur]),
      // (its own keys – never one a screen gives its own widget: a screen's Key('data') is not taken for this side)
      child: loading ? KeyedSubtree(key: const ValueKey(_Side.bones), child: skeleton) : KeyedSubtree(key: const ValueKey(_Side.data), child: child),
    );
  }
}

enum _Side { bones, data }

enum _K { list, cards, table, dashboard, profile, form, detail, tiles }

class _Preset extends StatelessWidget {
  const _Preset({super.key, required this.kind, this.n = 6, this.lead = true, this.lines = 2, this.cols = 4});
  final _K kind;
  final int n, lines, cols;
  final bool lead;

  @override
  Widget build(BuildContext context) => Skeleton(
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth.isFinite ? box.maxWidth : MediaQuery.sizeOf(context).width, gap = DS.gap(w);
          Widget col(List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: c);
          List<Widget> spaced(Iterable<Widget> items, double g) => [for (final (i, x) in items.indexed) ...[if (i > 0) SizedBox(height: g), x]];
          Widget textLines(int k, {double first = .62}) => col(spaced([for (var i = 0; i < k; i++) FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: i == 0 ? first : (i.isOdd ? .42 : .74), child: Bone(h: i == 0 ? 14 : 11))], DS.s2));
          switch (kind) {
            case _K.list:
              return col(spaced([
                for (var i = 0; i < n; i++)
                  SkelCard(child: Row(children: [
                    if (lead) ...[const Bone(h: 40, round: true), const SizedBox(width: DS.s3)],
                    Expanded(child: textLines(lines, first: i.isEven ? .66 : .54)),
                    const SizedBox(width: DS.s3),
                    const Bone(w: 44, h: 14),
                  ])),
              ], gap));
            case _K.cards:
              return col(spaced([
                for (var i = 0; i < n; i++)
                  SkelCard(child: col([
                    Row(children: [const Expanded(child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .55, child: Bone(h: 16))), const Bone(w: 64, h: 22, r: 11)]),
                    const SizedBox(height: DS.s3),
                    textLines(3, first: .9),
                    const SizedBox(height: DS.s3),
                    Row(children: const [Bone(w: 72, h: 24, r: 12), SizedBox(width: DS.s2), Bone(w: 56, h: 24, r: 12)]),
                  ])),
              ], gap));
            case _K.table:
              final cw = ((w - 2 * DS.card(w)) / cols).clamp(64.0, 160.0);
              Widget row(double h, double f) => Row(children: [for (var c = 0; c < cols; c++) SizedBox(width: cw, child: Padding(padding: const EdgeInsets.only(right: DS.s3), child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: c == 0 ? .9 : f, child: Bone(h: h))))]);
              return SkelCard(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [row(13, .7), const SizedBox(height: DS.s3), ...spaced([for (var i = 0; i < n; i++) row(11, i.isEven ? .6 : .45)], DS.s4)]),
                ),
              );
            case _K.dashboard:
              final per = DS.columns(w, min: 140).clamp(1, n > 0 ? n : 1).toInt();
              final tw = (w - gap * (per - 1)) / per;
              return col([
                Wrap(spacing: gap, runSpacing: gap, children: [
                  for (var i = 0; i < n; i++)
                    SizedBox(width: tw, child: SkelCard(child: col(const [FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .6, child: Bone(h: 11)), SizedBox(height: DS.s3), FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .45, child: Bone(h: 22))]))),
                ]),
                SizedBox(height: gap),
                SkelCard(child: col(const [FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .4, child: Bone(h: 14)), SizedBox(height: DS.s4), Bone(h: 140, r: 10)])),
                SizedBox(height: gap),
                for (var i = 0; i < 3; i++) ...[SkelCard(child: Row(children: [const Bone(h: 34, round: true), const SizedBox(width: DS.s3), Expanded(child: textLines(2))])), if (i < 2) SizedBox(height: gap)],
              ]);
            case _K.profile:
              return col([
                SkelCard(child: Row(children: [const Bone(h: 64, round: true), const SizedBox(width: DS.s4), Expanded(child: textLines(3, first: .7))])),
                SizedBox(height: gap),
                for (final k in const [4, 3]) ...[
                  SkelCard(child: col([
                    const FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .35, child: Bone(h: 14)),
                    const SizedBox(height: DS.s4),
                    ...spaced([for (var i = 0; i < k; i++) Row(children: [const Expanded(flex: 2, child: Bone(h: 11)), const SizedBox(width: DS.s6), Expanded(flex: 3, child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: i.isEven ? .8 : .55, child: const Bone(h: 11)))])], DS.s3),
                  ])),
                  SizedBox(height: gap),
                ],
              ]);
            case _K.form:
              return SkelCard(
                child: col([
                  ...spaced([for (var i = 0; i < n; i++) col([FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: i.isEven ? .3 : .42, child: const Bone(h: 11)), const SizedBox(height: DS.s2), Bone(h: DS.ctlTouch, r: DS.rCtl)])], DS.s4),
                  const SizedBox(height: DS.s6),
                  Align(alignment: Alignment.centerRight, child: Bone(w: w >= DS.tablet ? 180 : w * .5, h: DS.ctlTouch, r: DS.rCtl)),
                ]),
              );
            case _K.detail:
              return SkelCard(
                child: col([
                  const FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .6, child: Bone(h: 18)),
                  const SizedBox(height: DS.s2),
                  const FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .35, child: Bone(h: 12)),
                  const SizedBox(height: DS.s5),
                  ...spaced([for (var i = 0; i < n; i++) Row(children: [const Expanded(flex: 2, child: Bone(h: 11)), const SizedBox(width: DS.s6), Expanded(flex: 3, child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: i % 3 == 0 ? .5 : .85, child: const Bone(h: 11)))])], DS.s4),
                ]),
              );
            case _K.tiles:
              final per = DS.columns(w, min: 96).clamp(3, 6).toInt();
              final tw = (w - gap * (per - 1)) / per;
              return Wrap(spacing: gap, runSpacing: gap, children: [
                for (var i = 0; i < n; i++)
                  SizedBox(width: tw, child: SkelCard(pad: DS.s3, child: col(const [Center(child: Bone(h: 36, round: true)), SizedBox(height: DS.s3), FractionallySizedBox(widthFactor: .7, child: Bone(h: 11))]))),
              ]);
          }
        }),
      );
}
