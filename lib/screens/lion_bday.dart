/* TODAY'S BIRTHDAYS (3.270.0, 30-12-2026 – his words: "birthday wish by default … saglena lion war click kel advertise madhe te disel slide krun and auto play"; his approved picture 31): made by itself every day from
 * rcl-hr `cheerBdays` (asked only when the Lion is pressed; never a year of birth): [BdayCards] – a card a person, slid with a finger; [BdayPeople] – every name, site by site. */
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';

import '../core/ds.dart';
import '../core/hr_track.dart' show HrAsk;
import '../core/net.dart' show w3;
import '../ui/hr_skin.dart' show hrRoute;
import '../ui/royal_kit.dart' show rkFace;
import '../ui/theme.dart' show royal;
import 'cheer_screens.dart' show WishScreen;

const _goldText = LinearGradient(begin: Alignment(-1, -.3), end: Alignment(1, .3), colors: [Color(0xFFFCE9B4), Color(0xFFD9A93F), Color(0xFFB9852A)], stops: [0, .55, 1]);
String bdayFirst(Object? n) => '${n ?? ''}'.trim().split(RegExp(r'\s+')).first;

/// Small coloured papers, always at the same places – drawn, never moving.
class Confetti extends CustomPainter {
  const Confetti({this.seed = 7, this.light = false});
  final int seed;
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed), n = (size.width * size.height / 5200).clamp(36, 110).round(), c = light ? const [Color(0xFFD9A93F), Color(0xFF16296B), Color(0xFFFFFFFF), Color(0xFFB9852A)] : const [Color(0xFFF1D27A), Color(0xFF5B86E5), Color(0xFFFFFFFF), Color(0xFFD9A93F)];
    for (var i = 0; i < n; i++) {
      final x = r.nextDouble(), y = math.pow(r.nextDouble(), 1.25).toDouble() * .86, w = 5 + r.nextDouble() * 6;
      canvas
        ..save()
        ..translate(x * size.width, y * size.height)
        ..rotate(r.nextDouble() * 3.14);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: w * .55), const Radius.circular(1.5)), Paint()..color = c[i % c.length].withValues(alpha: .35 + r.nextDouble() * .6));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(Confetti old) => old.seed != seed || old.light != light;
}

/// a photo in a thick gold ring
Widget bdayFace(Map p, double size) => Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .028),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: _goldText, boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 26, offset: Offset(0, 12))]),
      child: rkFace('${p['name'] ?? ''}', '${p['photo'] ?? ''}', size: size * .944),
    );

Widget bdayHead(String a, String b, Color ink, double size, {bool gold = true, Key? key}) {
  final st = royal(size, ink).copyWith(height: 1.14, fontWeight: FontWeight.w800);
  final name = m.Text(b, textAlign: TextAlign.center, style: st.copyWith(color: gold ? Colors.white : ink));
  return Column(key: key, mainAxisSize: MainAxisSize.min, children: [m.Text(a, textAlign: TextAlign.center, style: st), gold ? ShaderMask(blendMode: BlendMode.srcIn, shaderCallback: (r) => _goldText.createShader(r), child: name) : name]);
}

/// THE BIRTHDAYS AS CARDS (3.272.0, 31-12-2026 – his words: "bday wish pn card style madeh thew jyat ballons, crackers futel, ek ek card slide krun bghta yeil"): one card a person, his own site first; slid with a finger.
/// The card in front has balloons going up and crackers bursting; the names of everybody are one press away.
class BdayCards extends StatefulWidget {
  const BdayCards({super.key, required this.ask, required this.people, this.here = ''});
  final HrAsk ask;
  final List<Map> people;
  final String here;
  @override
  State<BdayCards> createState() => _BdayCardsState();
}

class _BdayCardsState extends State<BdayCards> {
  late final PageController c = PageController(viewportFraction: .86);
  late final List<Map> l = () {
    final m = widget.people.where((p) => p['me'] == true), site = m.isEmpty ? widget.here : '${m.first['site']}';
    int k(Map p) => p['me'] == true ? 0 : '${p['site']}' == site ? 1 : 2;
    return [for (var r = 0; r < 3; r++) ...widget.people.where((p) => k(p) == r)];
  }();
  int at = 0;
  bool get still => MediaQuery.of(context).disableAnimations;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _wish(Map p) async {
    await Navigator.of(context).push(hrRoute<void>(WishScreen(ask: widget.ask, who: p, sent: () => p['wished'] = true)));
    if (mounted) setState(() {});
  }

  Future<void> _all() async {
    final i = await Navigator.of(context).push(hrRoute<int>(BdayPeople(ask: widget.ask, people: l, here: widget.here)));
    if (!mounted) return;
    setState(() {});
    if (i != null && i >= 0) c.jumpToPage(i);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          key: const Key('bd-page'),
          backgroundColor: const Color(0xFF060A20),
          body: DecoratedBox(
            decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.2), radius: 1.1, colors: [Color(0xFF1B2F7A), Color(0xFF0C1744), Color(0xFF060A20)], stops: [0, .6, 1])),
            child: SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(DS.s5, DS.s2, DS.s2, DS.s2),
                  child: Row(children: [
                    Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(l.length == 1 ? w3('Birthday Today', 'आज वाढदिवस', 'आज जन्मदिन') : w3('${l.length} Birthdays Today', 'आज ${l.length} जणांचे वाढदिवस', 'आज ${l.length} लोगों के जन्मदिन'), key: const Key('bd-title'), style: royal(20, Colors.white)))),
                    IconButton(key: const Key('bd-close'), tooltip: MaterialLocalizations.of(context).closeButtonTooltip, onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded, size: 27, color: Colors.white)),
                  ]),
                ),
                Expanded(
                  child: PageView.builder(
                    key: const Key('bd-cards'),
                    controller: c,
                    itemCount: l.length,
                    onPageChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => at = i);
                    },
                    itemBuilder: (_, i) => AnimatedScale(
                      scale: i == at || still ? 1 : .93,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                      child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460, maxHeight: 720), child: _card(l[i], i))),
                    ),
                  ),
                ),
                if (l.length > 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s3),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      m.Text('${at + 1} / ${l.length}', key: const Key('bd-at'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.white)),
                      const SizedBox(width: DS.s5),
                      TextButton.icon(
                        key: const Key('bd-all'),
                        onPressed: _all,
                        style: TextButton.styleFrom(foregroundColor: const Color(0xFFF1D27A), minimumSize: const Size(44, 44)),
                        icon: const Icon(Icons.format_list_bulleted_rounded, size: 20),
                        label: m.Text(w3('All names', 'सगळी नावे', 'सभी नाम'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
        ),
      );

  Widget _card(Map p, int i) {
    final k = i % 3, light = k != 1, ink = light ? const Color(0xFF0B1536) : Colors.white, soft = light ? const Color(0xFF3F4A68) : const Color(0xFFCED7EE), front = i == at;
    final ground = switch (k) { 0 => const [Color(0xFFFFFAEC), Color(0xFFF9E9BF), Color(0xFFEFD08A)], 1 => const [Color(0xFF29469F), Color(0xFF152663), Color(0xFF0C1744)], _ => const [Color(0xFFF4F7FF), Color(0xFFD9E2F8), Color(0xFFB6C6EF)] };
    final line = switch (k) { 0 => w3('Happy Birthday,', 'वाढदिवसाच्या शुभेच्छा,', 'जन्मदिन मुबारक,'), 1 => w3('Many Happy Returns,', 'खूप खूप शुभेच्छा,', 'ढेर सारी शुभकामनाएँ,'), _ => w3('Have A Great Year,', 'नवे वर्ष सुखाचे जावो,', 'नया साल शुभ हो,') };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DS.s2, vertical: DS.s1),
      child: ClipRRect(
        key: Key('bd-card-${p['id']}'),
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: ground)),
          child: Stack(fit: StackFit.expand, children: [
            Party(key: ValueKey('party-$i-$front'), run: front && !still, seed: i, light: light),
            LayoutBuilder(builder: (context, b) {
              final size = math.min(b.maxWidth * .52, b.maxHeight * .34).clamp(84.0, 240.0);
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: b.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DS.s5, vertical: DS.s5),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      bdayHead(line, '${bdayFirst(p['name'])}!', ink, math.min(b.maxWidth * .083, 32), gold: k == 1, key: Key('bd-head-$i')),
                      const SizedBox(height: DS.s5),
                      bdayFace(p, size),
                      const SizedBox(height: DS.s4),
                      m.Text('${p['name'] ?? ''}', textAlign: TextAlign.center, style: royal(20, ink)),
                      const SizedBox(height: 3),
                      for (final x in [p['designation'], p['site_name']]) if ('${x ?? ''}'.isNotEmpty) m.Text('$x', textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, height: 1.35, fontWeight: FontWeight.w500, color: soft)),
                      const SizedBox(height: DS.s5),
                      if (p['me'] != true)
                        FilledButton.icon(
                          key: Key('bd-wish-${p['id']}'),
                          onPressed: () => _wish(p),
                          style: FilledButton.styleFrom(backgroundColor: light ? const Color(0xFF16296B) : const Color(0xFFDDAE46), foregroundColor: light ? const Color(0xFFF6DD93) : const Color(0xFF241A02), minimumSize: const Size(170, 48), shape: const StadiumBorder()),
                          icon: Icon(p['wished'] == true ? Icons.done_all_rounded : Icons.celebration_rounded, size: 20),
                          label: m.Text(p['wished'] == true ? w3('Wish Sent', 'शुभेच्छा पाठवल्या', 'शुभकामना भेजी') : w3('Send A Wish', 'शुभेच्छा द्या', 'शुभकामना दें'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
                        ),
                    ]),
                  ),
                ),
              );
            }),
          ]),
        ),
      ),
    );
  }
}

/// Balloons going up at the sides and crackers bursting over the card – drawn; 9 seconds, then the balloons stay where they are. Not moving ("remove animations"): one still picture of it.
class Party extends StatefulWidget {
  const Party({super.key, required this.run, this.seed = 0, this.light = false});
  final bool run, light;
  final int seed;
  @override
  State<Party> createState() => _PartyState();
}

class _PartyState extends State<Party> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 9), value: widget.run ? 0 : .5);
  @override
  void initState() {
    super.initState();
    if (widget.run) c.forward();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: ExcludeSemantics(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _PartyPaint(c, widget.seed, widget.light)))));
}

class _PartyPaint extends CustomPainter {
  _PartyPaint(this.c, this.seed, this.light) : super(repaint: c);
  final Animation<double> c;
  final int seed;
  final bool light;
  static const _colors = [Color(0xFFD9A93F), Color(0xFF2B4BB5), Color(0xFFF1D27A), Color(0xFF7FA0F0), Color(0xFFB9852A)];

  @override
  void paint(Canvas canvas, Size s) {
    final t = c.value * 9, r = math.Random(seed * 31 + 5);
    // the crackers: a burst every 1.1 second, high on the card
    for (var i = 0; i < 7; i++) {
      final at = .35 + i * 1.1, v = (t - at) / 1.5, o = Offset(s.width * (i.isEven ? .1 + r.nextDouble() * .25 : .65 + r.nextDouble() * .25), s.height * (.06 + r.nextDouble() * .3)), big = s.width * (.16 + r.nextDouble() * .1), col = light ? _colors[i % 2] : _colors[i.isEven ? 2 : 3];
      if (v <= 0 || v >= 1) continue;
      final far = Curves.easeOutCubic.transform(v), fade = v < .55 ? 1.0 : 1 - (v - .55) / .45;
      for (var k = 0; k < 22; k++) {
        final a = k * 2 * math.pi / 22 + i, d = big * far * (k.isEven ? 1 : .66), dir = Offset(math.cos(a), math.sin(a)), end = o + dir * d + Offset(0, 22 * v * v), from = o + dir * d * .72 + Offset(0, 14 * v * v);
        canvas
          ..drawLine(from, end, Paint()..color = col.withValues(alpha: fade * .9)..strokeWidth = 2.2..strokeCap = StrokeCap.round)
          ..drawCircle(end, 2.4, Paint()..color = (k % 3 == 0 && !light ? Colors.white : col).withValues(alpha: fade));
      }
    }
    // small papers coming down
    for (var i = 0; i < 44; i++) {
      final x = r.nextDouble(), sp = .16 + r.nextDouble() * .2, y = r.nextDouble() * 1.2 - 1.1 + t * sp * .55, w = 5 + r.nextDouble() * 5, turn = r.nextDouble() * 6 + t * (1 + r.nextDouble());
      final p = Offset((x + math.sin(t + i) * .015) * s.width, y * s.height);
      if (p.dy < -10 || p.dy > s.height) continue;
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(turn)
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: w * .5), const Radius.circular(1.5)), Paint()..color = _colors[i % 5].withValues(alpha: .85))
        ..restore();
    }
    // the balloons: three at each side; up, then swaying in their place
    for (var i = 0; i < 6; i++) {
      final left = i.isEven, n = i ~/ 2, up = Curves.easeOutCubic.transform(((t - i * .16) / 2.2).clamp(0, 1)), h = s.width * (.15 - n * .012);
      final home = Offset(left ? s.width * [.1, .2, .055][n] : s.width * [.9, .8, .945][n], s.height * [.72, .86, .56][n]);
      final o = Offset(home.dx + math.sin(t * 1.2 + i * 1.7) * 4, s.height * 1.15 + (home.dy - s.height * 1.15) * up + math.cos(t * 1.1 + i) * 4);
      _balloon(canvas, o, h, _colors[(i + seed) % 5], i.isEven ? 1 : -1);
    }
  }

  void _balloon(Canvas c, Offset o, double w, Color col, int side) {
    final h = w * 1.2, body = Rect.fromCenter(center: o, width: w, height: h), knot = o + Offset(0, h / 2);
    final line = Path()
      ..moveTo(knot.dx, knot.dy + 4)
      ..cubicTo(knot.dx + 7.0 * side, knot.dy + h * .4, knot.dx - 7.0 * side, knot.dy + h * .8, knot.dx + 3.0 * side, knot.dy + h * 1.3);
    c
      ..drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = light ? const Color(0x880B1536) : const Color(0x99FFFFFF))
      ..drawPath(Path()..moveTo(knot.dx, knot.dy - 2)..lineTo(knot.dx - 4, knot.dy + 5)..lineTo(knot.dx + 4, knot.dy + 5)..close(), Paint()..color = Color.lerp(col, Colors.black, .2)!)
      ..drawOval(body, Paint()..shader = RadialGradient(center: const Alignment(-.35, -.45), radius: .95, colors: [Color.lerp(col, Colors.white, .55)!, col, Color.lerp(col, Colors.black, .28)!], stops: const [0, .5, 1]).createShader(body))
      ..drawOval(Rect.fromCenter(center: o + Offset(-w * .2, -h * .24), width: w * .16, height: h * .2), Paint()..color = Colors.white.withValues(alpha: .6));
  }

  @override
  bool shouldRepaint(_PartyPaint old) => old.seed != seed || old.light != light;
}

/// EVERYBODY WHOSE BIRTHDAY IS TODAY (3.272.0): his own site first, then the others; each with "Wish"; a person pressed – big, one after another.
class BdayPeople extends StatefulWidget {
  const BdayPeople({super.key, required this.ask, required this.people, this.here = ''});
  final HrAsk ask;
  final List<Map> people;

  /// the site open now
  final String here;
  @override
  State<BdayPeople> createState() => _BdayPeopleState();
}

class _BdayPeopleState extends State<BdayPeople> {
  Future<void> _wish(Map p) async {
    await Navigator.of(context).push(hrRoute<void>(WishScreen(ask: widget.ask, who: p, sent: () => p['wished'] = true)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final mine = '${widget.people.where((p) => p['me'] == true).firstOrNull?['site'] ?? widget.here}', by = <String, List<Map>>{};
    for (final p in widget.people) {
      (by['${p['site'] ?? ''}'] ??= []).add(p);
    }
    final sites = by.keys.toList()..sort((a, b) => a == mine ? -1 : b == mine ? 1 : by[b]!.length.compareTo(by[a]!.length)), n = widget.people.length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const Key('bd-people'),
        backgroundColor: const Color(0xFF060A20),
        body: Container(
          decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.9), radius: 1.2, colors: [Color(0xFF223E9C), Color(0xFF0C1744), Color(0xFF060A20)], stops: [0, .5, 1])),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: CustomScrollView(slivers: [
                  SliverToBoxAdapter(
                    child: CustomPaint(
                      painter: const Confetti(seed: 11),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s2, DS.s4),
                        child: Column(children: [
                          Align(alignment: Alignment.centerRight, child: IconButton(key: const Key('bd-people-x'), tooltip: MaterialLocalizations.of(context).closeButtonTooltip, onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded, size: 27, color: Colors.white))),
                          ShaderMask(blendMode: BlendMode.srcIn, shaderCallback: (r) => _goldText.createShader(r), child: m.Text('$n', key: const Key('bd-n'), style: royal(60, Colors.white).copyWith(height: 1, fontWeight: FontWeight.w800))),
                          const SizedBox(height: DS.s1),
                          m.Text(n == 1 ? w3('Birthday Today', 'जणाचा आज वाढदिवस', 'व्यक्ति का आज जन्मदिन') : w3('Birthdays Today', 'जणांचे आज वाढदिवस', 'लोगों के आज जन्मदिन'), textAlign: TextAlign.center, style: royal(22, Colors.white)),
                        ]),
                      ),
                    ),
                  ),
                  for (final s in sites) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(DS.s5, DS.s3, DS.s5, DS.s2),
                        child: m.Text('${by[s]!.first['site_name'] ?? s} (${by[s]!.length})', key: Key('bd-site-$s'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFFF1D27A))),
                      ),
                    ),
                    SliverList.builder(itemCount: by[s]!.length, itemBuilder: (_, i) => _row(by[s]![i])),
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: DS.s8)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(Map p) => Padding(
        padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s2),
        child: Material(
          color: const Color(0xFF15224F),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: Key('bd-f-${p['id']}'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).pop(widget.people.indexOf(p)), // (his card)
            child: Padding(
              padding: const EdgeInsets.all(DS.s3),
              child: Row(children: [
                rkFace('${p['name'] ?? ''}', '${p['photo'] ?? ''}', size: 48),
                const SizedBox(width: DS.s3),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text('${p['name'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, height: 1.2, fontWeight: FontWeight.w600, color: Colors.white)),
                    if ('${p['designation'] ?? ''}'.isNotEmpty) m.Text('${p['designation']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xFFC6D3F5))),
                  ]),
                ),
                const SizedBox(width: DS.s2),
                if (p['me'] == true)
                  m.Text(w3('You', 'तुम्ही', 'आप'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFF1D27A)))
                else if (p['wished'] == true)
                  Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.done_all_rounded, size: 18, color: Color(0xFFF1D27A)), const SizedBox(width: 4), m.Text(w3('Sent', 'पाठवल्या', 'भेजी'), key: Key('bd-sent-${p['id']}'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFF1D27A)))])
                else
                  FilledButton(
                    key: Key('bd-w-${p['id']}'),
                    onPressed: () => _wish(p),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDDAE46), foregroundColor: const Color(0xFF241A02), minimumSize: const Size(64, 44), padding: const EdgeInsets.symmetric(horizontal: 16), shape: const StadiumBorder()),
                    child: m.Text(w3('Wish', 'शुभेच्छा', 'शुभकामना'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
              ]),
            ),
          ),
        ),
      );
}
