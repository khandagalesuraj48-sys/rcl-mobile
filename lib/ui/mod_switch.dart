/* CHANGE MODULE – THE SAME BUTTON IN EVERY MODULE (3.265.0, 28-12-2026 – his words: "modual change kel ki list yeil site chi ani jya site madhe jaych te modual open hoil ani pratek modual madhun modual change krta yeil"; "modual change
 * krtana ani site selection je pop up aahet yat effects and animations pn add kar"; his approved pictures).
 *   [showModuleSwitch] – the sheet: his modules over all his sites; one pressed: its sites slide in; a site pressed: that module opens THERE. A module of one site opens at once.
 *   [_Veil]            – the module's own colour opens as a circle out of the touched row, its sign lands on it; it stays until the site is ready, then lets the page through. Look only – never longer than the opening itself.
 *   [ModuleButton]     – the round button for a coloured bar (Store, Purchase, Engineering); [canSwitch] – false where he has one module at one site: no button.
 * What opens is what opened before: Session.chooseSite / pickModule and the modules' own pages. "Remove animations" of the phone: a plain fade. **A NEW module** gets its line in [_all] and [_open]. */
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart' show HapticFeedback, SystemUiOverlayStyle;

import '../core/app_kind.dart' show isElephant;
import '../core/ds.dart';
import '../core/net.dart' show w3;
import '../core/session.dart';
import '../screens/attendance.dart' show hrSite;
import '../screens/engineering.dart' show openEngineering;
import '../screens/purchase.dart' show openPurchase;
import '../screens/store.dart' show openStore;
import 'crest.dart' show CrestLines;
import 'hr_skin.dart';
import 'motion.dart';
import 'royal.dart';
import 'scope.dart';
import 'sys_bars.dart';
import 't.dart';
import 'widgets.dart' show showSheet;

class SwitchMod {
  const SwitchMod(this.key, this.name, this.mr, this.icon, this.c);
  final String key, name, mr;
  final IconData icon;
  final Color c;
  String get say => Lang.i.pair(name, mr);
}

const _all = [
  SwitchMod('hr', 'HR', 'HR', Icons.groups_rounded, Color(0xFF2B57B8)),
  SwitchMod('mechanical', 'Vehicle', 'Vehicle', Icons.local_shipping_rounded, Color(0xFFB98A26)),
  SwitchMod('store', 'Store', 'स्टोअर', Icons.inventory_2_rounded, Color(0xFF14275C)),
  SwitchMod('engineering', 'Engineering', 'अभियांत्रिकी', Icons.architecture_rounded, Color(0xFF2F6FC4)),
  SwitchMod('purchase', 'Purchase', 'खरेदी', Icons.shopping_cart_rounded, Color(0xFF94701A)),
];

bool _has(SiteChoice x, String k) => switch (k) {
      'hr' => x.module('hr') != null || x.module('hrme') != null,
      'mechanical' => x.module('mechanical') != null,
      _ => x.module(k) != null && x.module('mechanical') != null, // (the app opens these from the site home)
    };

/// His modules, each with the sites it is at.
List<(SwitchMod, List<SiteChoice>)> modulesOf(Session s) => [
      for (final q in _all)
        if (!isElephant || q.key == 'hr')
          if ([for (final x in s.sites) if (_has(x, q.key)) x] case final l when l.isNotEmpty) (q, l),
    ];

/// There is somewhere else to go.
bool canSwitch(Session s) => modulesOf(s).fold<int>(0, (n, x) => n + x.$2.length) > 1;

/// The module on the screen now and its site – [mod]: a page over the site home says which it is.
(String, String) _here(Session s, String? mod) => mod != null
    ? (mod, mod == 'hr' ? hrSite(s)?.code ?? s.site?.code ?? '' : s.site?.code ?? '')
    : s.showHr
        ? ('hr', hrSite(s)?.code ?? s.site?.code ?? '')
        : s.moduleHome
            ? ('', s.site?.code ?? '')
            : ('mechanical', s.site?.code ?? '');

Future<void> showModuleSwitch(BuildContext context, {String? here}) async {
  final s = SessionScope.read(context), nav = Navigator.of(context, rootNavigator: true);
  HapticFeedback.selectionClick();
  final to = await showSheet<(SwitchMod, SiteChoice, Offset)>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (c) => _Sheet(mods: modulesOf(s), here: _here(s, here)),
  );
  if (to == null || !nav.mounted) return;
  await goToModule(s, nav, to.$1, to.$2, from: to.$3);
}

/// Opens [mod] at [site]: under the veil the pages over the first one are closed, the site is opened when it is another one, then the module.
Future<void> goToModule(Session s, NavigatorState nav, SwitchMod mod, SiteChoice site, {Offset? from}) async {
  final veil = GlobalKey<_VeilState>(), on = nav.overlay;
  final entry = OverlayEntry(builder: (_) => _Veil(key: veil, mod: mod, site: site.name, from: from));
  on?.insert(entry);
  try {
    await Future<void>.delayed(const Duration(milliseconds: 440)); // (the circle covers the page first: nothing is seen jumping)
    if (!nav.mounted) return;
    nav.popUntil((r) => r.isFirst);
    if (s.site?.code != site.code || s.stage != Stage.ready) {
      await s.chooseSite(site.code).timeout(const Duration(seconds: 12), onTimeout: () {}); // (longer: the opening screen of before says it and offers "Back to sites")
    }
    if (s.stage != Stage.ready || s.site?.code != site.code) return;
    if (s.siteHome) s.pickModule(mod.key == 'hr' || mod.key == 'mechanical' ? mod.key : null);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (nav.mounted && nav.context.mounted) {
      switch (mod.key) {
        case 'store':
          unawaited(openStore(nav.context));
        case 'purchase':
          unawaited(openPurchase(nav.context));
        case 'engineering':
          unawaited(openEngineering(nav.context));
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 420)); // (its sign is seen, the page behind it is drawn)
  } finally {
    await veil.currentState?.lift();
    if (entry.mounted) entry.remove();
  }
}

/// The button in a coloured bar.
class ModuleButton extends StatelessWidget {
  const ModuleButton({super.key, required this.here});
  final String here;
  @override
  Widget build(BuildContext context) => !canSwitch(SessionScope.of(context))
      ? const SizedBox.shrink()
      : IconButton(key: const Key('mod-switch'), tooltip: w3('Change module', 'Module बदला', 'Module बदलें'), onPressed: () => showModuleSwitch(context, here: here), icon: const Icon(Icons.grid_view_rounded));
}

/* ───────── the sheet ───────── */
class _Sheet extends StatefulWidget {
  const _Sheet({required this.mods, required this.here});
  final List<(SwitchMod, List<SiteChoice>)> mods;
  final (String, String) here;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  (SwitchMod, List<SiteChoice>)? at;

  void _go(SwitchMod q, SiteChoice x) {
    HapticFeedback.lightImpact();
    if (widget.here == (q.key, x.code)) return Navigator.of(context).pop(); // he is there
    Navigator.of(context).pop((q, x, TapSpot.last ?? Offset.zero));
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final now = at, still = Mo.still(context), h = MediaQuery.sizeOf(context).height;
    final page = now == null ? _mods() : _sites(now);
    return PopScope(
      canPop: now == null,
      onPopInvokedWithResult: (did, _) {
        if (!did) setState(() => at = null);
      },
      child: Container(
        key: const Key('mod-sheet'),
        constraints: BoxConstraints(maxHeight: h * .82),
        decoration: BoxDecoration(
          color: sk.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 30, offset: Offset(0, -8))],
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 44, height: 5, decoration: BoxDecoration(color: sk.line, borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: DS.s4),
              still
                  ? page
                  : AnimatedSize(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 340),
                        reverseDuration: const Duration(milliseconds: 160),
                        switchInCurve: Curves.easeOutCubic,
                        layoutBuilder: (now, old) => Stack(alignment: Alignment.topCenter, children: [for (final o in old) Positioned(left: 0, right: 0, top: 0, child: o), if (now != null) now]),
                        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: Offset(c.key == const ValueKey('sites') ? .3 : -.3, 0), end: Offset.zero).animate(a), child: c)),
                        child: page,
                      ),
                    ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _title(String en, String mr, String hi, {Key? key}) => m.Text(w3(en, mr, hi), key: key, style: TextStyle(fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.w800, color: sk.ink, height: 1.2));

  Widget _mods() => Column(key: const ValueKey('mods'), crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        _title('Change module', 'Module बदला', 'Module बदलें'),
        const SizedBox(height: DS.s1),
        m.Text(w3('Where do you want to go?', 'कुठे जायचे आहे?', 'कहाँ जाना है?'), style: TextStyle(fontSize: 14, color: sk.muted)),
        const SizedBox(height: DS.s3),
        for (final (i, x) in widget.mods.indexed)
          _Come(
            order: i,
            child: _line(
              key: Key('mod-${x.$1.key}'),
              icon: x.$1.icon,
              c: x.$1.c,
              title: x.$1.say,
              sub: x.$1.key == widget.here.$1
                  ? w3('You are here now', 'तुम्ही आत्ता इथे आहात', 'आप अभी यहाँ हैं')
                  : x.$2.length == 1
                      ? x.$2.first.name
                      : w3('${x.$2.length} sites', '${x.$2.length} sites', '${x.$2.length} sites'),
              on: x.$1.key == widget.here.$1,
              more: x.$2.length > 1,
              onTap: () {
                if (x.$2.length == 1) return _go(x.$1, x.$2.first);
                HapticFeedback.selectionClick();
                setState(() => at = x);
              },
            ),
          ),
      ]);

  Widget _sites((SwitchMod, List<SiteChoice>) x) => Column(key: const ValueKey('sites'), crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Semantics(
            button: true,
            label: w3('Back', 'मागे', 'पीछे'),
            child: GestureDetector(
              key: const Key('mod-back'),
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => at = null),
              child: Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: sk.line)), child: Icon(Icons.chevron_left_rounded, size: 26, color: sk.ink)),
            ),
          ),
          const SizedBox(width: DS.s3),
          _Come(order: 0, pop: true, child: _Sign(icon: x.$1.icon, c: x.$1.c, size: 44)),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title(x.$1.say, x.$1.say, x.$1.say, key: const Key('mod-title')),
              m.Text(w3('Choose the site', 'Site निवडा', 'Site चुनें'), style: TextStyle(fontSize: 14, color: sk.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: DS.s4),
        for (final (i, q) in x.$2.indexed)
          _Come(
            order: i + 1,
            child: _line(
              key: Key('mod-site-${q.code}'),
              icon: Icons.location_on_rounded,
              c: sk.dark ? const Color(0xFF8A6A2A) : const Color(0xFFB8841F),
              title: q.name,
              sub: widget.here == (x.$1.key, q.code) ? w3('You are here now', 'तुम्ही आत्ता इथे आहात', 'आप अभी यहाँ हैं') : q.show,
              on: widget.here == (x.$1.key, q.code),
              onTap: () => _go(x.$1, q),
            ),
          ),
      ]);

  Widget _line({required Key key, required IconData icon, required Color c, required String title, required String sub, bool on = false, bool more = false, required VoidCallback onTap}) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s2 + 2),
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            key: key,
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Bounce(
              to: .96,
              child: Container(
                constraints: const BoxConstraints(minHeight: 68),
                padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2, vertical: DS.s2 + 2),
                decoration: BoxDecoration(
                  color: sk.card,
                  borderRadius: BorderRadius.circular(DS.s5),
                  border: Border.all(color: on ? const Color(0xFFDDAD40) : sk.line, width: on ? 1.6 : 1),
                  boxShadow: [BoxShadow(color: c.withValues(alpha: .14), blurRadius: 16, spreadRadius: -6, offset: const Offset(0, 8))],
                ),
                child: Row(children: [
                  _Sign(icon: icon, c: c, size: 44),
                  const SizedBox(width: DS.s3 + 2),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      m.Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink, height: 1.2)),
                      const SizedBox(height: 2),
                      m.Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted)),
                    ]),
                  ),
                  if (on && !more) const Icon(Icons.check_circle_rounded, size: 24, color: Color(0xFFC79A2B)) else Icon(Icons.chevron_right_rounded, size: 24, color: sk.muted),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _Sign extends StatelessWidget {
  const _Sign({required this.icon, required this.c, required this.size});
  final IconData icon;
  final Color c;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .32),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(c, Colors.white, .22)!, c]),
          boxShadow: [BoxShadow(color: c.withValues(alpha: .35), blurRadius: size * .28, offset: Offset(0, size * .12))],
        ),
        child: Icon(icon, size: size * .52, color: Colors.white),
      );
}

/// One row after the other: it comes from the right and settles ([pop]: it grows into its place).
class _Come extends StatefulWidget {
  const _Come({required this.order, required this.child, this.pop = false});
  final int order;
  final bool pop;
  final Widget child;
  @override
  State<_Come> createState() => _ComeState();
}

class _ComeState extends State<_Come> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: 420 + 60 * math.min(widget.order, 8)));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Mo.still(context)) {
      _c.value = 1;
    } else if (_c.isDismissed) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final from = 60 * math.min(widget.order, 8) / _c.duration!.inMilliseconds;
    final a = CurvedAnimation(parent: _c, curve: Interval(from, 1, curve: Curves.easeOutBack)), f = CurvedAnimation(parent: _c, curve: Interval(from, math.min(1, from + .5)));
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Opacity(opacity: f.value, child: widget.pop ? Transform.scale(scale: .4 + .6 * a.value, child: child) : Transform.translate(offset: Offset(46 * (1 - a.value), 0), child: child)),
      child: widget.child,
    );
  }
}

/* ───────── the veil ───────── */
class _Veil extends StatefulWidget {
  const _Veil({super.key, required this.mod, required this.site, this.from});
  final SwitchMod mod;
  final String site;
  final Offset? from;
  @override
  State<_Veil> createState() => _VeilState();
}

class _VeilState extends State<_Veil> with TickerProviderStateMixin {
  late final _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 760));
  late final _out = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  late final _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = Mo.still(context);
    if (_still) {
      _in.value = 1;
    } else if (_in.isDismissed) {
      _in.forward();
      _turn.repeat();
    }
  }

  Future<void> lift() async {
    if (!mounted) return;
    try {
      _turn.stop();
      await _out.forward().orCancel.timeout(const Duration(seconds: 1));
    } catch (_) {/* taken away meanwhile */}
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AbsorbPointer(
        child: AnimatedBuilder(
          animation: Listenable.merge([_in, _out]),
          builder: (context, _) {
            final open = Curves.easeInOutCubic.transform((_in.value / .56).clamp(0.0, 1.0)), land = Curves.elasticOut.transform(((_in.value - .4) / .6).clamp(0.0, 1.0));
            final words = ((_in.value - .55) / .35).clamp(0.0, 1.0);
            return Opacity(
              opacity: 1 - Curves.easeIn.transform(_out.value),
              child: Transform.scale(
                scale: 1 + .12 * _out.value,
                child: ClipPath(
                  clipper: _Round(open, widget.from),
                  // (3.266.0 – his words of 29-12-2026, of the plain blue one: "hr open hotana pn ha colour nako aahe, royal feel haway") the deep navy of Home's card with its gold lines, the sign in gold on navy, two gold rings
                  child: AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SysBars.on(darkTop: true, darkBottom: true),
                    child: DecoratedBox(
                    key: const Key('mod-veil'),
                    decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.12), radius: 1.05, colors: [Color(0xFF1B2F74), Color(0xFF0D1740), Color(0xFF050918)], stops: [0, .5, 1])),
                    child: CustomPaint(
                    painter: const _Lines(),
                    child: Material(
                      type: MaterialType.transparency,
                      child: SizedBox.expand(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.all(DS.s6),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Transform.scale(
                                scale: land,
                                child: Stack(alignment: Alignment.center, children: [
                                  RotationTransition(turns: _turn, child: const SizedBox(width: 136, height: 136, child: CustomPaint(painter: _Ring()))),
                                  Container(
                                    width: 92,
                                    height: 92,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: Royal.blue, border: Border.all(color: const Color(0xFFDDAD40), width: 1.6), boxShadow: const [BoxShadow(color: Color(0x66E6B94E), blurRadius: 34)]),
                                    child: ShaderMask(shaderCallback: (r) => Sk.goldFill.createShader(r), child: Icon(widget.mod.icon, size: 44, color: Colors.white)),
                                  ),
                                ]),
                              ),
                              const SizedBox(height: DS.s5),
                              Opacity(
                                opacity: words,
                                child: Transform.translate(
                                  offset: Offset(0, 14 * (1 - words)),
                                  child: Column(children: [
                                    m.Text(widget.mod.say, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 25, fontWeight: FontWeight.w800, color: Colors.white)),
                                    const SizedBox(height: DS.s1),
                                    ConstrainedBox(constraints: const BoxConstraints(maxWidth: 300), child: m.Text(widget.site, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: Color(0xFFF1D27A)))),
                                  ]),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                    )),
                  ),
                ),
              ),
            );
          },
        ),
      );
}

/// the fine gold lines over the whole page (Home's card has the same)
class _Lines extends CustomPainter {
  const _Lines();
  @override
  void paint(Canvas canvas, Size size) => CrestLines(eddy: Offset(size.width * .5, size.height * .44), ring: 250, color: const Color(0x2EE6B94E), depth: 1).paint(canvas, size);
  @override
  bool shouldRepaint(_Lines o) => false;
}

class _Round extends CustomClipper<Path> {
  const _Round(this.t, this.from);
  final double t;
  final Offset? from;
  @override
  Path getClip(Size z) {
    final c = from ?? Offset(z.width / 2, z.height), far = [Offset.zero, Offset(z.width, 0), Offset(0, z.height), Offset(z.width, z.height)].map((p) => (p - c).distance).reduce(math.max);
    return Path()..addOval(Rect.fromCircle(center: c, radius: far * t * 1.02));
  }

  @override
  bool shouldReclip(_Round o) => o.t != t;
}

class _Ring extends CustomPainter {
  const _Ring();
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size, p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r.deflate(3), 0, math.pi * 2, false, p..color = const Color(0x33FFFFFF));
    canvas.drawArc(r.deflate(3), -math.pi / 2, math.pi * .6, false, p..color = const Color(0xFFF1D27A));
  }

  @override
  bool shouldRepaint(_Ring o) => false;
}
