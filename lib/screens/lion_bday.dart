/* TODAY'S BIRTHDAYS (3.270.0, 30-12-2026 – his words: "birthday wish by default … saglena lion war click kel advertise madhe te disel slide krun and auto play"; his approved picture 31): made by itself every day from
 * rcl-hr `cheerBdays` (asked only when the Lion is pressed; never a year of birth) – first everybody together, then one after another in three designs, by itself; a press goes on, a swipe goes either way. */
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

class BdayStory extends StatefulWidget {
  const BdayStory({super.key, required this.ask, required this.people, required this.from, this.each = const Duration(seconds: 6)});
  final HrAsk ask;
  final List<Map> people;

  /// "Rachana" – whose wishes they are; '' = "all of us"
  final String from;
  final Duration each;
  @override
  State<BdayStory> createState() => _BdayStoryState();
}

class _BdayStoryState extends State<BdayStory> with SingleTickerProviderStateMixin {
  late final AnimationController run = AnimationController(vsync: this, duration: widget.each)..addStatusListener((s) => s == AnimationStatus.completed ? _to(at + 1) : null);
  late final List<Map> l = [...widget.people];
  int at = 0;
  bool get all => l.length > 1;
  int get n => l.length + (all ? 1 : 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!run.isAnimating && run.value == 0 && !MediaQuery.of(context).disableAnimations) run.forward();
  }

  @override
  void dispose() {
    run.dispose();
    super.dispose();
  }

  void _to(int i) {
    if (!mounted) return;
    if (i >= n) return Navigator.of(context).pop();
    setState(() => at = i < 0 ? 0 : i);
    run.value = 0;
    if (!MediaQuery.of(context).disableAnimations) run.forward();
  }

  Future<void> _wish(Map p) async {
    run.stop();
    await Navigator.of(context).push(hrRoute<void>(WishScreen(ask: widget.ask, who: p)));
    if (mounted && !MediaQuery.of(context).disableAnimations) run.forward();
  }

  @override
  Widget build(BuildContext context) {
    final p = all ? (at == 0 ? null : l[at - 1]) : l[at], k = p == null ? 1 : l.indexOf(p) % 3, light = p != null && k != 1, ink = light ? const Color(0xFF0B1536) : Colors.white, soft = light ? const Color(0xFF3F4A68) : const Color(0xFFCED7EE), pad = MediaQuery.paddingOf(context);
    final ground = switch (k) {
      0 => const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFFAEC), Color(0xFFF7E8C0), Color(0xFFEED089)])),
      1 => const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.1), radius: 1.05, colors: [Color(0xFF223E9C), Color(0xFF0C1744), Color(0xFF060A20)], stops: [0, .62, 1])),
      _ => const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF4F7FF), Color(0xFFD5DFF7), Color(0xFFB2C3EE)])),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const Key('bd-page'),
        backgroundColor: const Color(0xFF060A20),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _to(d.localPosition.dx < MediaQuery.sizeOf(context).width * .28 ? at - 1 : at + 1),
          onLongPressStart: (_) => run.stop(),
          onLongPressEnd: (_) => run.forward(),
          onHorizontalDragEnd: (d) => (d.primaryVelocity ?? 0).abs() > 80 ? _to((d.primaryVelocity ?? 0) < 0 ? at + 1 : at - 1) : null,
          child: Container(
            decoration: ground,
            child: CustomPaint(
              painter: Confetti(seed: 11 + at, light: light),
              child: Padding(
                padding: EdgeInsets.fromLTRB(DS.s4, pad.top + DS.s3, DS.s4, pad.bottom + DS.s4),
                child: Column(children: [
                  _bars(ink, light),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(key: const Key('bd-close'), tooltip: MaterialLocalizations.of(context).closeButtonTooltip, onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, size: 27, color: ink)),
                  ),
                  Expanded(child: LayoutBuilder(builder: (context, b) => SingleChildScrollView(child: ConstrainedBox(constraints: BoxConstraints(minHeight: b.maxHeight, minWidth: b.maxWidth), child: Center(child: p == null ? _everybody(b) : _one(p, k, b, ink, soft)))))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// how far it is: a bar a page, or – more than 24 – one bar and the number
  Widget _bars(Color ink, bool light) => AnimatedBuilder(
        animation: run,
        builder: (_, __) {
          Widget bar(double v) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 1.5), child: ClipRRect(borderRadius: BorderRadius.circular(2), child: LinearProgressIndicator(value: v, minHeight: 3.5, backgroundColor: ink.withValues(alpha: .24), color: v >= 1 ? ink : const Color(0xFFD9A93F)))));
          return Semantics(label: '${at + 1} / $n', excludeSemantics: true, child: Row(children: n > 24 ? [bar((at + run.value) / n), Padding(padding: const EdgeInsets.only(left: DS.s2), child: m.Text('${at + 1} / $n', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: ink)))] : [for (var i = 0; i < n; i++) bar(i < at ? 1 : i == at ? run.value : 0)]));
        },
      );

  Widget _everybody(BoxConstraints b) {
    final show = l.take(12).toList(), more = l.length - show.length, w = math.min(b.maxWidth, 460.0);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      ShaderMask(blendMode: BlendMode.srcIn, shaderCallback: (r) => _goldText.createShader(r), child: m.Text('${l.length}', key: const Key('bd-n'), style: royal(72, Colors.white).copyWith(height: 1, fontWeight: FontWeight.w800))),
      const SizedBox(height: DS.s2),
      m.Text(w3('Birthdays Today', 'जणांचे आज वाढदिवस', 'लोगों के आज जन्मदिन'), textAlign: TextAlign.center, style: royal(25, Colors.white)),
      const SizedBox(height: DS.s6),
      SizedBox(
        width: w,
        child: Wrap(alignment: WrapAlignment.center, runSpacing: DS.s4, children: [
          for (final p in show)
            SizedBox(
              width: w / 3 - .5,
              child: InkWell(
                key: Key('bd-f-${p['id']}'),
                onTap: () => _to(l.indexOf(p) + 1),
                child: Column(children: [rkFace('${p['name'] ?? ''}', '${p['photo'] ?? ''}', size: 62), const SizedBox(height: 6), m.Text(bdayFirst(p['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white))]),
              ),
            ),
        ]),
      ),
      if (more > 0) Padding(padding: const EdgeInsets.only(top: DS.s4), child: m.Text(w3('and $more more', 'आणि अजून $more', 'और $more'), style: const TextStyle(fontSize: 14, color: Color(0xFFCED7EE)))),
    ]);
  }

  Widget _one(Map p, int k, BoxConstraints b, Color ink, Color soft) {
    final size = math.min(math.min(b.maxWidth * .6, b.maxHeight * .36), 300.0).clamp(96.0, 300.0), f = '${bdayFirst(p['name'])}.', from = widget.from;
    final line = switch (k) { 0 => w3('Happy Birthday,', 'वाढदिवसाच्या शुभेच्छा,', 'जन्मदिन मुबारक,'), 1 => w3('Many Happy Returns,', 'खूप खूप शुभेच्छा,', 'ढेर सारी शुभकामनाएँ,'), _ => w3('Have A Great Year,', 'नवे वर्ष सुखाचे जावो,', 'नया साल शुभ हो,') };
    return Column(mainAxisSize: MainAxisSize.min, children: [
      bdayHead(line, f, ink, math.min(b.maxWidth * .088, 40), gold: k == 1, key: const Key('bd-head')),
      const SizedBox(height: DS.s6),
      bdayFace(p, size),
      const SizedBox(height: DS.s5),
      m.Text('${p['name'] ?? ''}', textAlign: TextAlign.center, style: royal(23, ink)),
      const SizedBox(height: 3),
      m.Text([p['designation'], p['site_name']].map((x) => '${x ?? ''}').where((x) => x.isNotEmpty).join(', '), textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, color: soft)),
      const SizedBox(height: DS.s3),
      m.Text(from.isEmpty ? w3('With best wishes from all of us', 'आपल्या सगळ्यांकडून शुभेच्छा', 'हम सबकी ओर से शुभकामनाएँ') : w3('With best wishes from all of $from', 'संपूर्ण $from परिवाराकडून शुभेच्छा', 'पूरे $from परिवार की ओर से शुभकामनाएँ'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: soft)),
      const SizedBox(height: DS.s5),
      if (p['me'] != true)
        FilledButton.icon(
          key: const Key('bd-wish'),
          onPressed: () => _wish(p),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDDAE46), foregroundColor: const Color(0xFF241A02), minimumSize: const Size(160, 48), shape: const StadiumBorder()),
          icon: const Icon(Icons.celebration_rounded, size: 20),
          label: m.Text(p['wished'] == true ? w3('Wish Again', 'पुन्हा शुभेच्छा द्या', 'फिर शुभकामना दें') : w3('Send A Wish', 'शुभेच्छा द्या', 'शुभकामना दें'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
        ),
    ]);
  }
}
