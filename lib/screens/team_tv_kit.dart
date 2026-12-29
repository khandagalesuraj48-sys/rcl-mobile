/* MY TEAM – THE WHOLE CHAIN (27-12-2026, step 44 – his Final Plan and the 16 pictures): the pieces its pages are built from – the head, cards, rows, faces, photos, the ring, the lines – in the look of his pictures
 * (navy and gold; on a dark phone graphite with a quiet gold – hr_skin.dart). Spacing from DS. Look only. */
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../core/ds.dart';
import '../core/kept_pic.dart';
import '../core/team_tv.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/royal.dart';
import '../ui/sys_bars.dart';
import '../ui/blue.dart' show kPresentBar;
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'leave.dart' show roadFace;
import 'my_docs.dart' show FileViewer, ViewFile;
import 'messages.dart' show openChat;

(Color, Color) tvTone(String t) {
  final x = tvTones[t] ?? tvTones['s']!;
  return sk.tint(x.c, x.soft);
}

/// numbers and headings – the app's Montserrat
TextStyle tvBig(double size, {Color? c, double h = 1.15}) => TextStyle(fontFamily: 'Montserrat', fontSize: size, fontWeight: FontWeight.w800, color: c ?? sk.ink, height: h);
TextStyle tvSub([Color? c, double size = 12.5]) => TextStyle(fontSize: size, color: c ?? sk.muted, height: 1.3);
TextStyle tvName([double size = 14.5]) => TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: sk.ink, height: 1.3);

const _navy = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C2F5B), Color(0xFF0B1730)]);
const _coal = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A2A2F), Color(0xFF18181B)]);
const tvGold = Color(0xFFF2CC62);
Gradient get tvDeep => sk.dark ? _coal : _navy;

/// the parts of a day on the navy card / on white
const tvOnNavy = {'g': Color(0xFF34C37F), 'r': Color(0xFFFF7B68), 'y': Color(0xFFF2CC62), 'b': Color(0xFF6FA3FF), 's': Color(0xFF8E9AB5), 'o': Color(0xFFF0BC4B)};
const tvBar = {'g': kPresentBar, 'r': Color(0xFFE2604F), 'y': Color(0xFFE7B53C), 'b': Color(0xFF4F8BEE), 's': Color(0xFFB7C0D2), 'd': Color(0xFFC9922A)};
const tvColors = [Color(0xFF1C2F5B), Color(0xFFC9922A), Color(0xFF2563C9), Color(0xFF182B5F), Color(0xFF4F8FC4), Color(0xFFC2880C), Color(0xFF64708A), Color(0xFFB7791F)];

/// a day's people in five parts: [count, tone, word]
List<(num, String, String)> tvParts(Map l) => [
      (tvN(l['present']), 'g', 'Present'),
      (tvN(l['absent']), 'r', 'Absent'),
      (tvN(l['not']), 'y', 'Not marked'),
      (tvN(l['leave']) + tvN(l['unpaid']), 'b', 'Leave'),
      (tvN(l['off']) + tvN(l['holiday']), 's', 'Off'),
    ];

/// A page of My team: his head (back · title · where · signs), the body under it.
class TvPage extends StatelessWidget {
  const TvPage({super.key, required this.title, this.sub = '', this.actions = const [], required this.child, this.foot, this.back = true});
  final String title, sub;
  final List<Widget> actions;
  final Widget child;
  final Widget? foot;
  final bool back;
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, p = DS.page(w);
    return Scaffold(
      backgroundColor: sk.bg,
      bottomNavigationBar: foot,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: sk.pageFill),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SysBars.on(darkTop: true, darkBottom: sk.dark),
          child: Column(children: [
            RoyalGround(dark: sk.dark, child: SafeArea(bottom: false, child: Padding(
              padding: EdgeInsets.fromLTRB(p, DS.s2, p, DS.s3 + 2),
              child: Row(children: [
                if (back) ...[
                  hrIconBox(Icons.arrow_back_ios_new_rounded, key: const Key('hr-back'), size: 44, icon: 17, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: DS.s3),
                ],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(title, key: const Key('tv-title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvBig(20, c: Colors.white)),
                    if (sub.isNotEmpty) Text(sub, key: const Key('tv-sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Royal.gold, height: 1.3)),
                  ]),
                ),
                for (final a in actions) Padding(padding: const EdgeInsets.only(left: DS.s2), child: a),
              ]),
            ))),
            Expanded(child: child),
          ]),
        ),
      ),
    );
  }
}

Widget tvIcon(IconData i, {required String key, required String tip, required VoidCallback? onTap, int count = 0}) => Stack(clipBehavior: Clip.none, children: [
      hrIconBox(i, key: Key(key), size: 44, icon: 21, tooltip: tip, onTap: onTap),
      if (count > 0)
        Positioned(
          right: -4,
          top: -4,
          child: IgnorePointer(
            child: Container(
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(9)),
              child: Text('$count', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Sk.goldInk, height: 1)),
            ),
          ),
        ),
    ]);

/// What a page reads and reads again: his pull, LION LIVE's word, quietly by itself while it is looked at ([every]).
abstract class TvRead<T extends StatefulWidget> extends State<T> with WidgetsBindingObserver {
  Map j = const {};
  bool loading = true;
  String err = '', code = '';
  Timer? _again;
  int _seq = 0;
  bool _front = true;

  HrAsk get ask;
  Future<Map> read();

  /// how often it is read again while in front; null = only by his pull and LION LIVE
  Duration? get every => null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    _again?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final f = state == AppLifecycleState.resumed;
    if (f && !_front) load();
    _front = f;
  }

  Future<void> load({bool fresh = false}) async {
    final my = ++_seq;
    _again?.cancel();
    if (fresh) setState(() => loading = true);
    try {
      final r = await read();
      if (!mounted || my != _seq) return;
      setState(() {
        j = r;
        loading = false;
        err = '';
        code = '';
      });
    } catch (e) {
      if (!mounted || my != _seq) return;
      if (failed(e)) return;
      setState(() {
        loading = false;
        err = errText(e);
      });
    }
    _next();
  }

  /// the page's own answer to a fault (true = done with it)
  bool failed(Object e) => false;

  void _next() {
    final e = every;
    if (e == null || !mounted) return;
    _again = Timer(e, () {
      if (!mounted) return;
      if (_front && (ModalRoute.of(context)?.isCurrent ?? true)) {
        load();
      } else {
        _next();
      }
    });
  }

  /// the page's list, pulled down to read again; the first time – its bones; a fault – said, with "Try again"
  Widget body(List<Widget> Function(double width) kids, {int rows = 5}) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, p = DS.page(w), bottom = MediaQuery.paddingOf(context).bottom;
        if (loading && j.isEmpty) return SkeletonList(rows: rows);
        return RefreshIndicator(
          onRefresh: load,
          child: ListView(
            key: const Key('tv-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(p, DS.s1, p, DS.s6 + bottom),
            children: [
              if (err.isNotEmpty) ...[InfoLine(err, bad: true, help: false, key: const Key('tv-err')), Align(alignment: Alignment.centerLeft, child: tvPill(tv('Try again'), key: 'tv-again', onTap: () => load(fresh: j.isEmpty)))],
              if (j.isNotEmpty) ...kids(w),
            ],
          ),
        );
      });
}

/// Two columns on an unfolded phone / a tablet, one under the other on a phone.
Widget tvTwo(double w, List<Widget> a, List<Widget> b) => w < 720
    ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...a, ...b])
    : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: a)),
        SizedBox(width: DS.gap(w)),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: b)),
      ]);

Widget tvGap([double h = DS.s3]) => SizedBox(height: h);

Widget tvCard({Key? key, required Widget child, EdgeInsets pad = const EdgeInsets.all(DS.s3 + 2), VoidCallback? onTap, bool goldTop = false, Color? color}) {
  final c = Container(
    key: key,
    margin: const EdgeInsets.only(bottom: DS.s3),
    clipBehavior: Clip.antiAlias,
    decoration: sk.box(radius: 20, color: color),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (goldTop) Container(height: 3, decoration: BoxDecoration(gradient: sk.fill)),
          Padding(padding: pad, child: child),
        ]),
      ),
    ),
  );
  return c;
}

/// the navy card with the gold line
Widget tvNavy({Key? key, required Widget child, EdgeInsets pad = const EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s3 + 2), VoidCallback? onTap}) => Container(
      key: key,
      margin: const EdgeInsets.only(bottom: DS.s3),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(gradient: tvDeep, borderRadius: BorderRadius.circular(22), border: Border.all(color: sk.dark ? const Color(0x1FFFFFFF) : const Color(0xFF0B1730)), boxShadow: sk.shadow),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Container(height: 3, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFC9960A), Color(0xFFF7DE8E), Color(0xFFC9960A)]))),
            Padding(padding: pad, child: child),
          ]),
        ),
      ),
    );

const tvWhite = Color(0xFFFFFFFF), tvSoft = Color(0xFFC9D2E6);

Widget tvTitle(IconData i, String t, {Widget? end}) => Padding(
      padding: const EdgeInsets.only(bottom: DS.s2 + 2),
      child: Row(children: [
        Icon(i, size: 19, color: sk.link),
        const SizedBox(width: DS.s2),
        Expanded(child: Text(t, style: tvName(14.5))),
        if (end != null) end,
      ]),
    );

Widget tvSection(String t, {String more = '', String key = '', VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.fromLTRB(DS.s1, DS.s1, 0, DS.s2),
      child: Row(children: [
        Expanded(child: Text(t, style: tvBig(15.5))),
        if (more.isNotEmpty) onTap == null ? Text(more, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.link)) : tvLink(more, key: key, onTap: onTap),
      ]),
    );

Widget tvLink(String t, {String key = '', required VoidCallback? onTap}) => InkWell(
      key: key.isEmpty ? null : Key(key),
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: DS.s1, vertical: DS.s3 - 1), child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.link, height: 1.3))),
    );

/// a small mark: Estimated, Outside, 21 min late …
Widget tvMark(String t, String tone, {Key? key}) {
  final (c, soft) = tvTone(tone);
  return Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(8)),
    child: Text(t, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c, height: 1.25)),
  );
}

/// (3.263.0, rcl-hr act_tv `hidden`) [hidden]: the amount would be ONE person's – shown only with "Individual Employee Salary"
Widget tvEst(String state, {bool hidden = false}) => hidden
    ? tvMark(tv('One person – not shown'), 's')
    : state == 'final'
    ? tvMark(tv('Final'), 'g')
    : state == 'none'
        ? tvMark(tv('Not configured'), 'y')
        : state == 'off'
            ? tvMark(tv('Not counted'), 's')
            : tvMark(tv('Estimated'), 'y');

/// a chip to choose: a group, a site, a filter
Widget tvPill(String t, {required String key, bool on = false, String tone = '', String n = '', IconData? icon, required VoidCallback? onTap}) {
  final base = tvTones[tone.isEmpty ? 'n' : tone]!.c, solid = sk.dark ? Color.lerp(base, Colors.black, .15)! : base;
  final ink = on ? Colors.white : sk.muted;
  return Semantics(
    button: true,
    selected: on,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key(key),
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          height: 42,
          decoration: BoxDecoration(color: !on ? sk.card : tone.isEmpty ? null : solid, gradient: on && tone.isEmpty ? tvDeep : null, borderRadius: BorderRadius.circular(22), border: Border.all(color: on ? Colors.transparent : sk.line)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(icon, size: 17, color: ink)),
            Text(t, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: ink, height: 1.2)),
            if (n.isNotEmpty) Text('  $n', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: on ? (tone.isEmpty ? tvGold : Colors.white) : sk.ink, height: 1.2)),
          ]),
        ),
      ),
    ),
  );
}

/// the big gold button
Widget tvButton(String t, {required String key, IconData? icon, required VoidCallback? onTap}) => Opacity(
      opacity: onTap == null ? .55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key(key),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: DS.s4),
            decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(16)),
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) Padding(padding: const EdgeInsets.only(right: 8), child: Icon(icon, size: 19, color: Sk.goldInk)),
                Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Sk.goldInk))),
              ]),
            ),
          ),
        ),
      ),
    );

/// said on top: the total is not complete, no reporting manager …
Widget tvNote(String t, {String key = '', IconData icon = Icons.warning_amber_rounded, String link = '', String linkKey = '', VoidCallback? onTap}) {
  final c = sk.dark ? const Color(0xFFE2C27A) : const Color(0xFF6B4C07);
  return Container(
    key: key.isEmpty ? null : Key(key),
    margin: const EdgeInsets.only(bottom: DS.s3),
    padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2, DS.s2, DS.s2),
    constraints: const BoxConstraints(minHeight: 48),
    decoration: BoxDecoration(color: sk.dark ? const Color(0x22DDAD40) : const Color(0xFFFFF8E6), borderRadius: BorderRadius.circular(16), border: Border.all(color: sk.dark ? const Color(0x44DDAD40) : const Color(0xFFF1DDA8))),
    child: Row(children: [
      Icon(icon, size: 19, color: sk.link),
      const SizedBox(width: DS.s2 + 2),
      Expanded(child: Text(t, style: TextStyle(fontSize: 13, color: c, height: 1.35))),
      if (link.isNotEmpty) tvLink(link, key: linkKey, onTap: onTap),
    ]),
  );
}

Widget tvLive(String t, {Color? c}) {
  final g = c ?? tvTone('g').$1;
  return Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 13, height: 13, alignment: Alignment.center, decoration: BoxDecoration(color: g.withValues(alpha: .22), shape: BoxShape.circle), child: Container(width: 7, height: 7, decoration: BoxDecoration(color: g, shape: BoxShape.circle))),
    const SizedBox(width: 5),
    Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: g, height: 1.3)),
  ]);
}

Widget tvEmpty(String t) => Padding(padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s5), child: Text(t, textAlign: TextAlign.center, style: tvSub()));

/// his face: the photo of his papers, else his letters; [ring] = how he stands now
Widget tvFace(Map p, {double size = 42, String ring = '', bool square = false}) {
  final url = tvS(p['photo']), c = ring.isEmpty ? const Color(0xFFD9AC45) : tvTone(ring).$1, r = square ? size * .3 : size / 2;
  final letters = roadFace(tvS(p['name']), size: size);
  return Container(
    width: size,
    height: size,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(r), color: sk.blank),
    foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(r), border: Border.all(color: c, width: size > 50 ? 2 : 1.6)),
    child: url.isEmpty
        ? letters
        : Image(image: ResizeImage.resizeIfNeeded((size * 3).round(), null, KeptPic(url, keep: false)), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, excludeFromSemantics: true, errorBuilder: (_, __, ___) => letters, frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : letters),
  );
}

/// the photo of his IN / OUT; pressed – full screen (both); none – an empty place
Widget tvShot(BuildContext context, Map p, String k, {double size = 56, String day = ''}) {
  final url = tvS(p['${k}_photo']), tone = k == 'in' ? 'g' : 'o', c = tvTone(tone).$1;
  if (url.isEmpty) {
    return Container(width: size, height: size, alignment: Alignment.center, decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(size * .28), border: Border.all(color: sk.line, width: 1.4)), child: Icon(tvS(p[k]).isEmpty ? Icons.photo_camera_outlined : Icons.person_outline_rounded, size: size * .38, color: sk.faint));
  }
  return Semantics(
    button: true,
    label: tv('{0} photo of {1}', [k == 'in' ? 'IN' : 'OUT', p['name']]),
    child: GestureDetector(
      key: Key('tv-photo-$k-${p['code']}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => tvPhotos(context, p, k, day),
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(size * .28)),
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(size * .28), border: Border.all(color: c, width: 2)),
        child: Image(image: ResizeImage.resizeIfNeeded((size * 3.2).round(), null, KeptPic(url, keep: false)), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => Icon(Icons.person_outline_rounded, size: size * .4, color: sk.faint), frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Icon(Icons.person_outline_rounded, size: size * .4, color: sk.faint)),
      ),
    ),
  );
}

void tvPhotos(BuildContext context, Map p, String k, String day) {
  final of = [for (final x in const ['in', 'out']) if (tvS(p['${x}_photo']).isNotEmpty) x];
  Navigator.of(context).push(MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => FileViewer(title: tvS(p['name']), start: math.max(0, of.indexOf(k)), files: [for (final x in of) ViewFile(name: '${x == 'in' ? 'IN' : 'OUT'} ${p[x]}', mime: 'image/jpeg', sub: tvDmy(day), link: () async => tvS(p['${x}_photo']))]),
  ));
}

/// The ring of a day's people.
class TvRing extends StatelessWidget {
  const TvRing({super.key, required this.parts, required this.size, this.width = 14, this.track, required this.child});
  final List<(num, Color)> parts;
  final double size, width;
  final Color? track;
  final Widget child;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _RingPaint(parts, width, track ?? sk.hair), child: Center(child: Padding(padding: EdgeInsets.all(width + 2), child: FittedBox(fit: BoxFit.scaleDown, child: child)))),
      );
}

class _RingPaint extends CustomPainter {
  _RingPaint(this.parts, this.w, this.track);
  final List<(num, Color)> parts;
  final double w;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCircle(center: size.center(Offset.zero), radius: (size.width - w) / 2), p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    final list = parts.where((x) => x.$1 > 0).toList(), sum = list.fold<num>(0, (n, x) => n + x.$1);
    if (sum <= 0) return;
    var a = -math.pi / 2;
    final gap = list.length > 1 ? .045 : 0.0;
    for (final (n, c) in list) {
      final s = n / sum * math.pi * 2;
      canvas.drawArc(r, a, math.max(.01, s - gap), false, p..color = c);
      a += s;
    }
  }

  @override
  bool shouldRepaint(_RingPaint o) => o.parts != parts || o.track != track || o.w != w;
}

Widget tvPct(Object? pct, {double size = 52, bool navy = false}) {
  final n = pct == null ? null : tvN(pct).toDouble(), c = n == null ? sk.faint : n >= 88 ? kPresentBar : n >= 75 ? const Color(0xFFD9A12F) : const Color(0xFFE2604F);
  return TvRing(parts: [(n ?? 0, c), (n == null ? 1 : math.max(0, 100 - n), Colors.transparent)], size: size, width: 6.5, track: navy ? const Color(0x26FFFFFF) : null, child: Text(n == null ? '–' : '${n.round()}%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: navy ? tvWhite : sk.ink)));
}

/// one bar in parts
Widget tvSeg(List<(num, Color)> parts, {double h = 9, bool navy = false}) {
  final l = parts.where((x) => x.$1 > 0).toList(), sum = l.fold<num>(0, (n, x) => n + x.$1);
  return ClipRRect(
    borderRadius: BorderRadius.circular(h / 2),
    child: Container(
      height: h,
      color: navy ? const Color(0x1CFFFFFF) : sk.hair,
      child: sum <= 0 ? null : Row(children: [for (final (i, x) in l.indexed) Expanded(flex: math.max(1, (x.$1 / sum * 1000).round()), child: Container(margin: EdgeInsets.only(right: i == l.length - 1 ? 0 : 1.6), color: x.$2))]),
    ),
  );
}

/// the words under a bar, two in a line: [word, colour, value]
Widget tvLegend(List<(String, Color, String)> rows) {
  Widget one((String, Color, String) r) => Row(children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: r.$2, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Expanded(child: Text(r.$1, maxLines: 2, style: tvSub())),
        Text(r.$3, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.ink)),
      ]);
  return Column(children: [
    for (var i = 0; i < rows.length; i += 2)
      Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: one(rows[i])), const SizedBox(width: DS.s4), Expanded(child: i + 1 < rows.length ? one(rows[i + 1]) : const SizedBox())]),
      ),
  ]);
}

Widget tvKeys(List<(String, Color)> k, {Color? c}) => Wrap(spacing: DS.s3, runSpacing: 4, children: [
      for (final x in k)
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(color: x.$2, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(x.$1, style: TextStyle(fontSize: 11.5, color: c ?? sk.muted, height: 1.3)),
        ]),
    ]);

/// people present each day: this month over the one before (its line in dashes)
class TvLines extends StatelessWidget {
  const TvLines({super.key, required this.now, required this.was, required this.days, this.height = 150});
  final List now, was;
  final int days;
  final double height;
  @override
  Widget build(BuildContext context) => Semantics(
        label: tv('People present each day'),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _LinePaint([for (final p in now.whereType<List>()) (tvN(p[0]).toDouble(), tvN(p[1]).toDouble())], [for (final p in was.whereType<List>()) (tvN(p[0]).toDouble(), tvN(p[1]).toDouble())], math.max(2, days), tvTone('g').$1, sk.faint, sk.hair, sk.card)),
        ),
      );
}

class _LinePaint extends CustomPainter {
  _LinePaint(this.a, this.b, this.days, this.c, this.c2, this.grid, this.dot);
  final List<(double, double)> a, b;
  final int days;
  final Color c, c2, grid, dot;
  @override
  void paint(Canvas canvas, Size z) {
    const foot = 18.0;
    final h = z.height - foot, mx = [...a, ...b].fold<double>(1, (m, p) => math.max(m, p.$2)) * 1.08;
    Offset at((double, double) p) => Offset(4 + (p.$1 - 1) * (z.width - 8) / (days - 1), 6 + (h - 6) * (1 - p.$2 / mx));
    final g = Paint()..color = grid;
    for (final k in const [0.0, .5, 1.0]) {
      final y = 6 + (h - 6) * k;
      canvas.drawLine(Offset(0, y), Offset(z.width, y), g);
    }
    Path line(List<(double, double)> l) {
      final p = Path();
      for (final (i, x) in l.indexed) {
        final o = at(x);
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p;
    }

    if (b.length > 1) {
      final pen = Paint()
        ..color = c2
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      for (final m in line(b).computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 7) {
          canvas.drawPath(m.extractPath(d, math.min(m.length, d + 4)), pen);
        }
      }
    }
    if (a.length > 1) {
      final p = line(a), last = at(a.last), fill = Path.from(p)
        ..lineTo(last.dx, h)
        ..lineTo(at(a.first).dx, h)
        ..close();
      canvas.drawPath(fill, Paint()..color = c.withValues(alpha: .13));
      canvas.drawPath(
          p,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeJoin = StrokeJoin.round);
      canvas.drawCircle(last, 5, Paint()..color = c);
      canvas.drawCircle(last, 2.6, Paint()..color = dot);
    }
    for (final d in {1, 7, 14, 21, days}.where((d) => d == days || days - d > 2)) {
      final t = TextPainter(text: TextSpan(text: '$d', style: TextStyle(fontFamily: 'Rubik', fontSize: 11, color: c2)), textDirection: TextDirection.ltr)..layout();
      final x = 4 + (d - 1) * (z.width - 8) / (days - 1);
      t.paint(canvas, Offset((x - t.width / 2).clamp(0, z.width - t.width), h + 4));
    }
  }

  @override
  bool shouldRepaint(_LinePaint o) => o.a != a || o.b != b || o.days != days || o.c != c;
}

/// a line of a list
Widget tvRow({Key? key, required Widget lead, required String name, List<Widget> lines = const [], List<Widget> end = const [], VoidCallback? onTap, bool first = false, Color? color, Widget? tail}) => Material(
      color: color ?? Colors.transparent,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.fromLTRB(DS.s3 + 1, DS.s2 + 2, DS.s2 + 2, DS.s2 + 2),
          decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: sk.hair))),
          child: LayoutBuilder(
            builder: (context, box) => Row(children: [
              lead,
              const SizedBox(width: DS.s3 - 1),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: tvName()), ...lines])),
              if (end.isNotEmpty) ...[
                const SizedBox(width: DS.s2),
                ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * .4), child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [for (final x in end) FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: x)])),
              ],
              if (tail != null) ...[const SizedBox(width: DS.s2), tail] else if (onTap != null) Icon(Icons.chevron_right_rounded, size: 21, color: sk.faint),
            ]),
          ),
        ),
      ),
    );

/// (3.265.0 – his words: "my team madhe … late aahe tr tithun direct message pn deta yawa") the message button beside a person; what it is about – his IN of that day and how late – goes with it
class TvChat extends StatelessWidget {
  const TvChat(this.ask, this.p, {super.key, this.day = ''});
  final HrAsk ask;
  final Map p;
  final String day;
  @override
  Widget build(BuildContext context) => IconButton(
        key: Key('tv-msg-${p['code']}'),
        tooltip: tv('Message'),
        style: IconButton.styleFrom(backgroundColor: sk.dark ? const Color(0xFF2E2E33) : const Color(0xFF14275C), fixedSize: const Size(44, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        onPressed: () => openChat(context, ask, p, about: tvI(p['late']) > 0 && day.isNotEmpty ? {'day': day, 'in': tvS(p['in']), 'late': tvI(p['late'])} : null),
        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20, color: Color(0xFFF1D27A)),
      );
}

/// a list's card: its coloured heading and its rows
Widget tvListCard({Key? key, String tone = '', IconData? icon, String head = '', String count = '', required List<Widget> rows}) {
  final (c, soft) = tvTone(tone.isEmpty ? 'n' : tone);
  return tvCard(
    key: key,
    pad: EdgeInsets.zero,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (head.isNotEmpty)
        Container(
          color: soft,
          padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 1, vertical: DS.s3 - 1),
          child: Row(children: [
            if (icon != null) Padding(padding: const EdgeInsets.only(right: DS.s2), child: Icon(icon, size: 19, color: c)),
            Expanded(child: Text(head, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c))),
            Text(count, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c)),
          ]),
        ),
      ...rows,
    ]),
  );
}

Widget tvPlaceLine(String t, {bool bad = false}) => Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(children: [
        Icon(Icons.place_rounded, size: 13, color: bad ? tvTone('r').$1 : sk.faint),
        const SizedBox(width: 4),
        Expanded(child: Text(t, maxLines: 2, overflow: TextOverflow.ellipsis, style: tvSub(bad ? tvTone('r').$1 : null))),
      ]),
    );

String tvId(Map p, {bool site = false}) => [tvS(p['code']), tvS(p['designation']), if (site) tvS(p['site'])].where((x) => x.isNotEmpty).join(' · ');

/// two or three figures beside each other in one card
Widget tvFigures(List<(String, String, String)> f, {String key = ''}) => tvCard(
      key: key.isEmpty ? null : Key(key),
      pad: const EdgeInsets.symmetric(vertical: DS.s3),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, x) in f.indexed)
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: DS.s3),
                decoration: BoxDecoration(border: i == 0 ? null : Border(left: BorderSide(color: sk.hair))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.$1, style: tvSub(null, 12)), const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(x.$2, style: tvBig(16.5, c: x.$3.isEmpty ? null : tvTone(x.$3).$1)))]),
              ),
            ),
        ]),
      ),
    );

Widget tvLine(String a, String b, {bool strong = false, Widget? right, Color? c}) => Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: EdgeInsets.symmetric(vertical: right == null ? 9 : 0),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: strong ? sk.line : sk.hair))),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(child: Text(a, style: TextStyle(fontSize: 13.5, fontWeight: strong ? FontWeight.w700 : FontWeight.w400, color: strong ? sk.ink : sk.muted, height: 1.3))),
        const SizedBox(width: DS.s3),
        right ?? Flexible(child: Text(b, textAlign: TextAlign.end, style: TextStyle(fontSize: strong ? 15 : 13.5, fontWeight: strong ? FontWeight.w800 : FontWeight.w600, color: c ?? sk.ink, height: 1.3))),
      ]),
    );

/// ‹ the day › – never a day to come; the day pressed – a calendar
class TvDayBar extends StatelessWidget {
  const TvDayBar({super.key, required this.day, required this.today, required this.onDay});
  final String day, today;
  final void Function(String day) onDay;
  @override
  Widget build(BuildContext context) {
    final d = day.isEmpty ? today : day, live = d == today;
    Widget arrow(String k, IconData i, String tip, VoidCallback? f) => IconButton(key: Key(k), tooltip: tip, onPressed: f, constraints: const BoxConstraints(minWidth: 48, minHeight: 48), icon: Icon(i, size: 26, color: f == null ? sk.line : sk.ink));
    return tvCard(
      pad: const EdgeInsets.symmetric(horizontal: DS.s1),
      child: Row(children: [
        arrow('tv-prev', Icons.chevron_left_rounded, tv('The day before'), today.isEmpty ? null : () => onDay(tvAdd(d, -1))),
        Expanded(
          child: InkWell(
            key: const Key('tv-date'),
            borderRadius: BorderRadius.circular(14),
            onTap: today.isEmpty ? null : () => _pick(context, d),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DS.s2 + 1),
              child: Column(children: [
                Text('${tvDay(d)} ${d.length < 4 ? '' : d.substring(0, 4)}', key: const Key('tv-day'), textAlign: TextAlign.center, style: tvBig(14.5)),
                const SizedBox(height: 3),
                Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
                  if (live) tvLive(tv('Live')) else GestureDetector(key: const Key('tv-today'), behavior: HitTestBehavior.opaque, onTap: () => onDay(''), child: Text(tv('Today'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: tvTone('g').$1))),
                  Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.calendar_month_rounded, size: 15, color: sk.link), const SizedBox(width: 4), Text(tv('Choose a day'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.link))]),
                ]),
              ]),
            ),
          ),
        ),
        arrow('tv-next', Icons.chevron_right_rounded, tv('The day after'), live ? null : () => onDay(tvAdd(d, 1))),
      ]),
    );
  }

  Future<void> _pick(BuildContext context, String d) async {
    final now = tvDate(today)!, at = tvDate(d) ?? now, x = await showDatePicker(context: context, initialDate: DateTime(at.year, at.month, at.day), firstDate: DateTime(now.year - 1, now.month, now.day), lastDate: DateTime(now.year, now.month, now.day));
    if (x != null) onDay('${x.year}-${'${x.month}'.padLeft(2, '0')}-${'${x.day}'.padLeft(2, '0')}');
  }
}

/// chips in one line that slides
Widget tvChips(List<Widget> kids, {int on = -1}) => TvChips(kids: kids, on: on);

/// chips in one line that slide; the chosen one ([on]) is brought into sight when the page opens or another is chosen
class TvChips extends StatefulWidget {
  const TvChips({super.key, required this.kids, this.on = -1});
  final List<Widget> kids;
  final int on;
  @override
  State<TvChips> createState() => _TvChipsState();
}

class _TvChipsState extends State<TvChips> {
  final _at = GlobalKey();
  @override
  void initState() {
    super.initState();
    _see(0);
  }

  @override
  void didUpdateWidget(TvChips old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on || old.kids.length != widget.kids.length) _see(220);
  }

  void _see(int ms) => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _at.currentContext, r = c?.findRenderObject();
        if (!mounted || c == null || r == null) return;
        final at = Scrollable.of(c).position; // (this line only – never the page around it)
        ms == 0 ? at.ensureVisible(r, alignment: .5) : at.ensureVisible(r, alignment: .5, duration: Duration(milliseconds: ms), curve: Curves.easeOut);
      });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [for (final (i, x) in widget.kids.indexed) ...[if (i > 0) const SizedBox(width: DS.s2), i == widget.on ? KeyedSubtree(key: _at, child: x) : x]]),
        ),
      );
}

/// better / lower: the sign before a figure (an icon – not every phone's font has the letters ▲ ▼)
InlineSpan tvUp(bool up, Color c, [double size = 19]) => WidgetSpan(alignment: PlaceholderAlignment.middle, child: Icon(up ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded, size: size, color: c));

/// one of two (or four): Overview · Attendance · Leave · Salary
Widget tvSwitch(List<(String, String)> of, String on, void Function(String) go, {String key = 'tv-tab'}) => Container(
      margin: const EdgeInsets.only(bottom: DS.s3),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: sk.dark ? sk.blank : const Color(0xFFE4E9F3), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        for (final x in of)
          Expanded(
            child: Semantics(
              button: true,
              selected: on == x.$1,
              child: GestureDetector(
                key: Key('$key-${x.$1}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => go(x.$1),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: on == x.$1 ? BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(12), boxShadow: sk.shadow) : null,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(x.$2, style: TextStyle(fontSize: 13.5, fontWeight: on == x.$1 ? FontWeight.w700 : FontWeight.w500, color: on == x.$1 ? sk.ink : sk.muted))),
                ),
              ),
            ),
          ),
      ]),
    );

/// ‹ December 2026 ›
Widget tvMonthHead(String m, {required bool before, required bool after, required void Function(int) go}) => Row(children: [
      IconButton(key: const Key('tv-mprev'), tooltip: tv('The month before'), onPressed: before ? () => go(-1) : null, icon: Icon(Icons.chevron_left_rounded, size: 26, color: before ? sk.ink : sk.line)),
      Expanded(child: Text('${tvMonth(m)} ${m.substring(0, 4)}', key: const Key('tv-month'), textAlign: TextAlign.center, style: tvBig(15.5))),
      IconButton(key: const Key('tv-mnext'), tooltip: tv('The month after'), onPressed: after ? () => go(1) : null, icon: Icon(Icons.chevron_right_rounded, size: 26, color: after ? sk.ink : sk.line)),
    ]);

/// a month's boxes, Monday first
Widget tvGrid(String month, Widget Function(int day) cell, {double h = 50}) {
  final lead = tvDate('$month-01')!.weekday - 1, last = tvLast(month), rows = ((lead + last) / 7).ceil();
  Widget seven(List<Widget> k) => Row(children: [for (final (i, x) in k.indexed) ...[if (i > 0) const SizedBox(width: 5), Expanded(child: x)]]);
  return Column(children: [
    seven([for (final w in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) Padding(padding: const EdgeInsets.only(bottom: 4), child: FittedBox(fit: BoxFit.scaleDown, child: Text(tv(w), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sk.faint))))]),
    for (var r = 0; r < rows; r++)
      Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: seven([for (var c = 0; c < 7; c++) SizedBox(height: h, child: r * 7 + c < lead || r * 7 + c - lead >= last ? const SizedBox() : cell(r * 7 + c - lead + 1))]),
      ),
  ]);
}

/// bars side by side: [value, height part 0–1, colour, word on top, word under]
Widget tvBars(List<(double, Gradient, String, String)> of, {double h = 96, Color? top, double gap = 9}) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final (i, x) in of.indexed) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(x.$3, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: top ?? sk.ink))),
            const SizedBox(height: 4),
            Container(height: math.max(3, h * x.$1.clamp(0, 1)), decoration: BoxDecoration(gradient: x.$2, borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(3)))),
            const SizedBox(height: 5),
            Text(x.$4, textAlign: TextAlign.center, maxLines: 2, style: tvSub(null, 11.5)),
          ]),
        ),
      ],
    ]);

LinearGradient tvFlat(Color c) => LinearGradient(colors: [c, c]);
const tvGreenBar = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF35C883), Color(0xFF0F8A4F)]);
const tvNavyBar = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A4480), Color(0xFF0F1F3D)]);
const tvGoldBar = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFEFC766), Color(0xFFC9922A)]);

/// a person in a list: his face, who he is, where / why, how he stands
Widget tvPerson(Map p, {required VoidCallback? onTap, bool site = false, bool first = false, bool photo = false, BuildContext? context, String day = '', List<Widget>? end, HrAsk? chat}) {
  final (word, tone) = tvState(tvS(p['k']));
  final k = tvS(p['k']), here = k == 'in' || k == 'out' || k == 'miss', why = tvWhy(p), at = here ? (k == 'out' && tvS(p['out_place']).isNotEmpty ? tvS(p['out_place']) : tvS(p['place'])) : '';
  final late = tvI(p['late']), streak = tvI(p['streak']);
  return tvRow(
    key: Key('tv-p-${p['code']}'),
    first: first,
    onTap: onTap,
    tail: chat == null ? null : TvChat(chat, p, day: day),
    lead: photo && context != null && here ? tvShot(context, p, k == 'out' ? 'out' : 'in', day: day) : tvFace(p, size: photo ? 50 : 44, ring: k == 'in' || k == 'miss' ? 'g' : k == 'out' ? 'o' : ''),
    name: tvS(p['name']),
    lines: [
      Text(tvId(p, site: site), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub()),
      if (at.isNotEmpty) tvPlaceLine(tvPlace(at), bad: p['outside'] == true) else if (why.isNotEmpty) Text(why, maxLines: 2, overflow: TextOverflow.ellipsis, style: tvSub()),
    ],
    end: end ??
        [
          if (here) ...[
            Text(k == 'out' ? tvS(p['out']) : tvS(p['in']), style: tvBig(16, c: tvTone(tone).$1)),
            if (k == 'miss')
              tvMark(tv('No OUT'), 'r')
            else if (p['wait'] == true)
              tvMark(tv('Waits'), 'y')
            else if (p['outside'] == true)
              tvMark(tv('Outside'), 'r')
            else if (late > 0)
              tvMark(tv('{0} min late', [late]), 'h')
            else if (p['half'] == true)
              tvMark(tv('Half day'), 'h')
            else if (tvI(p['early']) > 0 && k == 'out')
              tvMark(tv('Early'), 'o')
            else
              Text(p['hand'] == true ? tv('By hand') : k == 'out' ? 'OUT' : late == 0 && k == 'in' && p['shift'] != null ? tv('On time') : 'IN', style: tvSub()),
          ] else if (k == 'absent' && streak > 1)
            tvMark(tv('{0} days in a row', [streak]), 'r')
          else
            tvMark(word, tone),
        ],
  );
}

/// somebody with people of his own: "Team of 7 · 5 present"
Widget tvBoss(Map p, {required VoidCallback onTap, bool first = false}) => tvRow(
      key: Key('tv-p-${p['code']}'),
      first: first,
      onTap: onTap,
      lead: tvFace(p, size: 44, ring: tvS(p['k']) == 'in' ? 'g' : ''),
      name: tvS(p['name']),
      lines: [Text(tvId(p), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub())],
      end: [
        tvMark(tv('Team of {0}', [p['team']]), 'h'),
        if (p['team_present'] != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text.rich(TextSpan(children: [TextSpan(text: '${p['team_present']} ', style: TextStyle(fontWeight: FontWeight.w800, color: tvTone('g').$1)), TextSpan(text: tv('present'))]), style: tvSub())),
      ],
    );
