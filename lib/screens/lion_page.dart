/* THE LION PAGE (3.269.0, 29-12-2026 – his words: "lion icon warti click kel ki te fan circle and advertising astil tyat"; "advertising jas apple samasung krtat n tase haway"; "advertiseing page madhle pratek
 * gost control web warun krta ywil"; his approved pictures 19, 20 and the video 24): the Lion of the bar opens a black page. A fan of pictures opens round the Lion – turned with a finger, a picture pressed opens its
 * post over the whole screen: a big headline, a short line, one button, one picture or video, and at the foot the small Lion with a small fan that shows which post is open (press it: the fan again).
 * EVERYTHING of it is the Portal's (console → Advertise → "Lion page"): which posts, their words, picture, button, days and hours, sites, order, and the page's own words. The app only shows it.
 * (3.272.0, 31-12-2026 – his words: "jas yet hot tasch … advertise corner as kahi mention nko"; "lokanche bday … wish pn jamle pahije, saglena samjaw yancha bday aahe") THE FAN AGAIN – the wall of 3.270.0 is gone; no name of the
 * page stands on it unless the Portal gives one of its own. Today's birthdays: one gold card over the fan → a card a person with balloons and crackers, and the list of every name (lion_bday.dart).
 * Asked only when he presses the Lion – never with Home, never beside a punch. No post or no network: the Lion's own post, which is in the app. */
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/physics.dart' show FrictionSimulation;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/ds.dart';
import '../core/hr_track.dart' show HrAsk;
import '../core/hr_cache.dart' show HrCache;
import '../core/lang.dart';
import '../core/net.dart' show w3;
import '../ui/advert.dart';
import '../ui/royal_kit.dart' show rkFace;
import '../ui/scope.dart';
import '../ui/theme.dart' show royal;
import 'lion_bday.dart';

const _black = Color(0xFF050609), _gold = Color(0xFFE7BC57), _goldLine = Color(0xFFD9A93F);
const _goldFill = LinearGradient(begin: Alignment(-1, -.3), end: Alignment(1, .3), colors: [Color(0xFFFCE9B4), Color(0xFFD9A93F), Color(0xFFB9852A)], stops: [0, .55, 1]);
const kLionPic = 'assets/brand/sketchline_lion.png';

String _s(Object? v) => '${v ?? ''}';
String _t(String en, String mr) => Lang.i.pair(en, mr);

/// One post of the Lion page: the picture (the same as the Advertise Corner's) and the words the Portal gave for this page.
class LionPost {
  LionPost(Map r)
      : l = r['lion'] is Map ? r['lion'] as Map : const {},
        ad = AdPost({
          ...r,
          'fit': {
            'app': {for (final k in const ['x', 'y', 'z']) k: r['lion'] is Map ? (r['lion'] as Map)[k] : null}
          }
        }),
        own = false;

  /// the Lion's own post – in the app itself, for a day with no post and for a phone with no network
  LionPost.own()
      : l = {'head': _t('Lion.', 'Lion.'), 'sub': _t('Work, in one place.', 'सगळे काम, एका जागी.')},
        ad = AdPost(const {'id': 'lion-own'}),
        own = true;
  final Map l;
  final AdPost ad;
  final bool own;
  String get head => _s(l['head']);
  String get gold => _s(l['gold']);
  String get sub => _s(l['sub']);
  String get text => _s(l['text']);
  String get btn => _s(l['btn']);
  String get go => _s(l['go']);
  String get link => _s(l['link']);
  bool get light => l['look'] == 'light';
  bool get whole => l['fit'] == 'whole';
  bool get sound => l['sound'] == true;

  /// the still picture of it (a video's own still)
  String get still => ad.video ? ad.poster : ad.url;
}

/// Opens the Lion page. [go] – where a post's button leads inside the app ('team', 'tasks', 'approvals', 'attendance', 'leave', 'salary', 'policies'); null = the place is not known.
Future<void> openLion(BuildContext context, {required void Function(String) go, HrAsk? ask}) => Navigator.of(context).push(PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'lion-page'),
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => LionPage(go: go, ask: ask),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));

class LionPage extends StatefulWidget {
  const LionPage({super.key, required this.go, this.ask});
  final void Function(String) go;

  /// HR – for today's birthdays; null: none
  final HrAsk? ask;

  /// the last answer, while the app runs: opened again it is there at once (a file's link works one hour)
  static List<LionPost> _kept = const [];
  static Map _page = const {};
  static DateTime? _at;
  static String _site = '';
  static Map _bd = const {};
  static void forget() {
    _bd = const {};
    _kept = const [];
    _page = const {};
    _at = null;
    _site = '';
  }

  @override
  State<LionPage> createState() => _LionPageState();
}

class _LionPageState extends State<LionPage> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController open = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final AnimationController turn = AnimationController.unbounded(vsync: this);
  List<LionPost> posts = const [];
  List<Map> people = const [];
  Map page = const {};
  int at = -1; // -1 = the fan
  bool asked = false, front = true, muted = true;
  Timer? next;

  bool get still => MediaQuery.of(context).disableAnimations;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (asked) return;
    asked = true;
    final site = SessionScope.read(context).api.site ?? '', old = LionPage._at;
    if (old != null && LionPage._site == site && DateTime.now().difference(old) < const Duration(minutes: 45)) {
      _have(LionPage._kept, LionPage._page);
      if (DateTime.now().difference(old) > const Duration(minutes: 3)) unawaited(_load(site));
    } else {
      unawaited(_load(site));
    }
  }

  Future<void> _load(String site) async {
    final api = SessionScope.read(context).api;
    List<LionPost> l = const [];
    Map p = const {};
    try {
      if (site.isNotEmpty && api.hasPortal) {
        final r = await api.ads({'action': 'live', 'platform': 'lion', 'site': site}).timeout(const Duration(seconds: 12));
        p = r['page'] is Map ? r['page'] as Map : const {};
        l = [for (final x in (r['posts'] as List? ?? const []).whereType<Map>()) if (x['lion'] is Map) LionPost(x)].where((x) => x.ad.url.startsWith('https://') || x.ad.url.startsWith('http://127.0.0.1')).toList();
        LionPage._kept = l;
        LionPage._page = p;
        LionPage._at = DateTime.now();
        LionPage._site = site;
      }
    } catch (_) {
      if (posts.isNotEmpty) return; // (what is shown stays)
    }
    if (mounted) _have(l, p);
  }

  void _have(List<LionPost> l, Map p) {
    final first = posts.isEmpty, id = at >= 0 && at < posts.length ? posts[at].ad.id : '';
    setState(() {
      posts = l.isEmpty ? [LionPost.own()] : l;
      page = p;
      if (first) {
        at = posts.length == 1 || p['first'] == 'post' ? 0 : -1; // (one post has no fan to turn)
      } else if (at >= 0) {
        final k = posts.indexWhere((x) => x.ad.id == id);
        at = k < 0 ? (posts.length == 1 ? 0 : -1) : k;
      }
      if (at >= 0) muted = !posts[at].sound;
    });
    for (final x in posts) {
      if (x.still.isNotEmpty) precacheImage(NetworkImage(x.still), context, onError: (_, __) {});
    }
    if (first) {
      still ? open.value = 1 : open.forward();
      if (p['bday'] != false) unawaited(_bdays());
    }
    _again();
  }

  /// today's birthdays (asked only here, kept 20 minutes); an HR server of before, no network: the fan alone
  Future<void> _bdays() async {
    final ask = widget.ask;
    if (ask == null) return;
    try {
      final old = LionPage._bd, r = old.isNotEmpty && DateTime.now().difference(old['at'] as DateTime) < const Duration(minutes: 20) && old['who'] == HrCache.who ? old['r'] as Map : await ask({'action': 'cheerBdays'}).timeout(const Duration(seconds: 12));
      LionPage._bd = {'at': old['r'] == r ? old['at'] : DateTime.now(), 'who': HrCache.who, 'r': r};
      final l = [for (final x in (r['rows'] as List? ?? const []).whereType<Map>()) x];
      if (mounted && l.isNotEmpty) setState(() => people = l);
    } catch (_) {/* none */}
  }

  Future<void> _people() async {
    await Navigator.of(context).push(PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'lion-bday'),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => BdayCards(ask: widget.ask!, people: people, here: LionPage._site),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
    if (mounted) setState(() {});
  }

  /// over the fan: how many, a few faces
  Widget _bdayCard() {
    final n = people.length, k = math.min(n, 4), one = bdayFirst(people.first['name']);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: const Key('lion-bday'),
        borderRadius: BorderRadius.circular(20),
        onTap: _people,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(DS.s3, DS.s3, DS.s2, DS.s3),
          decoration: BoxDecoration(gradient: _goldFill, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            SizedBox(width: 44.0 + 24 * (k - 1), height: 44, child: Stack(children: [for (final (i, p) in people.take(k).indexed) Positioned(left: i * 24, child: rkFace('${p['name'] ?? ''}', '${p['photo'] ?? ''}', size: 44))])),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(n == 1 ? w3('$one\'s Birthday Today', 'आज $one यांचा वाढदिवस', 'आज $one का जन्मदिन') : w3('$n Birthdays Today', 'आज $n जणांचे वाढदिवस', 'आज $n लोगों के जन्मदिन'), maxLines: 2, overflow: TextOverflow.ellipsis, style: royal(17, const Color(0xFF241A02)).copyWith(height: 1.15)),
                m.Text(w3('See who, send a wish', 'कोणाचे ते पाहा, शुभेच्छा द्या', 'किनके हैं देखें, शुभकामना दें'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF4A3608))),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, size: 26, color: Color(0xFF241A02)),
          ]),
        ),
      ),
    );
  }

  /// the page's own words, only the Portal's: its first ones ("Advertise Corner", "Turn the fan …") are not words of his
  String get _title => _s(page['title']) == 'Advertise' || _s(page['title']).toLowerCase() == 'advertise corner' ? '' : _s(page['title']);
  String get _titleGold => _s(page['gold']) == 'Corner' ? '' : _s(page['gold']);
  String get _sub => _s(page['sub']).startsWith('Turn the fan') ? '' : _s(page['sub']);

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    final f = st == AppLifecycleState.resumed;
    if (f == front || !mounted) return;
    setState(() => front = f);
    _again();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    next?.cancel();
    open.dispose();
    turn.dispose();
    super.dispose();
  }

  /// the posts turn by themselves only where the Portal says so
  void _again() {
    next?.cancel();
    if (at < 0 || posts.length < 2 || page['turn'] != true || !front) return;
    next = Timer(Duration(seconds: posts[at % posts.length].ad.seconds), () => _show((at + 1) % posts.length));
  }

  void _show(int i) {
    if (!mounted) return;
    setState(() {
      at = i;
      if (i >= 0) muted = !posts[i].sound;
    });
    _again();
  }

  void _press(LionPost p) {
    if (p.go == 'link') {
      final u = Uri.tryParse(p.link);
      if (u != null && u.scheme == 'https') unawaited(launchUrl(u, mode: LaunchMode.externalApplication).catchError((_) => false));
      return;
    }
    Navigator.of(context).pop();
    widget.go(p.go);
  }

  @override
  Widget build(BuildContext context) {
    final p = at >= 0 && at < posts.length ? posts[at] : null, light = p?.light == true;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: at < 0 || posts.length < 2,
        onPopInvokedWithResult: (did, _) {
          if (!did) _show(-1); // (Back: one step – the post, then the fan)
        },
        child: Scaffold(
          key: const Key('lion-page'),
          backgroundColor: _black,
          body: AnimatedSwitcher(
            duration: Duration(milliseconds: still ? 0 : 380),
            child: p == null ? KeyedSubtree(key: const ValueKey('fan'), child: _fan()) : KeyedSubtree(key: ValueKey('post-${p.ad.id}'), child: _post(p)),
          ),
        ),
      ),
    );
  }

  // ---- THE FAN
  Widget _fan() => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight, r = math.min(w * .467, h * .285), c = Offset(w / 2, h * .535), pad = MediaQuery.paddingOf(context);
        // a full circle always: fewer than five posts stand in it more than once
        final n = posts.isEmpty ? 6 : posts.length >= 5 ? math.min(posts.length, 10) : posts.length * (6 / posts.length).ceil();
        return Stack(children: [
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, c.dy / h * 2 - 1), radius: r * 2.2 / math.min(w, h), colors: const [Color(0xFF1B2036), _black])))),
          Positioned.fill(
            child: GestureDetector(
              key: const Key('lion-fan'),
              behavior: HitTestBehavior.opaque,
              onPanDown: (_) => turn.stop(),
              onPanUpdate: (d) {
                final a = d.localPosition - c, b = a - d.delta;
                if (a.distance < 24) return;
                var x = a.direction - b.direction;
                if (x > math.pi) x -= 2 * math.pi;
                if (x < -math.pi) x += 2 * math.pi;
                turn.value += x;
              },
              onPanEnd: (d) {
                if (still) return;
                final v = d.velocity.pixelsPerSecond.dx.abs() + d.velocity.pixelsPerSecond.dy.abs();
                if (v < 60) return;
                final k = _spin(d.velocity.pixelsPerSecond, d.localPosition - c);
                turn.animateWith(FrictionSimulation(.12, turn.value, k.clamp(-14, 14)));
              },
              onTapUp: (d) {
                final a = d.localPosition - c;
                if (posts.isEmpty || a.distance > r * 1.04) return;
                if (a.distance < r * .34) return _show(0);
                final step = 2 * math.pi / n, k = (((a.direction + math.pi / 2 - turn.value) / step).round() % n + n) % n;
                HapticFeedback.selectionClick();
                _show(k % posts.length);
              },
              child: AnimatedBuilder(
                animation: Listenable.merge([open, turn]),
                builder: (_, __) {
                  final o = Curves.easeOutCubic.transform((open.value / .85).clamp(0.0, 1.0)), sc = .25 + .75 * Curves.easeOutCubic.transform((open.value / .55).clamp(0.0, 1.0));
                  final rot = turn.value - 2 * math.pi / 3 * (1 - Curves.easeInOut.transform(open.value));
                  return Stack(children: [
                    if (posts.isNotEmpty && open.value > 0)
                      for (final k in _order(n)) _blade(posts[k % posts.length], c, r * sc, -math.pi / 2 + rot + (k > n / 2 ? k - n : k) * 2 * math.pi / n * o, 2 * math.pi / n, k),
                    Positioned(left: c.dx - r * .286, top: c.dy - r * .286, child: lionFace(r * .572, 2)),
                  ]);
                },
              ),
            ),
          ),
          Positioned(
            left: DS.s6,
            right: DS.s6,
            top: pad.top + math.max(12, (c.dy - r - pad.top) * .28),
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: open,
                builder: (_, child) => Opacity(opacity: ((open.value - .5) / .35).clamp(0.0, 1.0), child: child),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (_title.isNotEmpty || _titleGold.isNotEmpty) _headline(_title, _titleGold, Colors.white, math.min(w * .097, h * .06), oneLine: true),
                  if (_sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(_sub, key: const Key('lion-sub'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Color(0xFFA9B0C2)))),
                ]),
              ),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: pad.bottom + math.max(DS.s4, h * .05), child: Center(child: _x(false, 46))),
          if (people.isNotEmpty) Positioned(left: DS.s4, right: DS.s4, top: pad.top + DS.s3, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: _bdayCard()))),
        ]);
      });

  /// how fast the fan goes on after the finger left it (radians a second)
  double _spin(Offset v, Offset from) => from.distance < 24 ? 0 : (from.dx * v.dy - from.dy * v.dx) / (from.distance * from.distance);

  /// the blades at the back first, the top one last
  List<int> _order(int n) => [for (var k = n - 1; k >= 0; k--) k]..sort((a, b) => math.min(b, n - b).compareTo(math.min(a, n - a)));

  Widget _blade(LionPost p, Offset c, double r, double mid, double step, int k) {
    final path = _bladePath(c, r * .352, r, mid, step - .038), on = c + Offset(math.cos(mid), math.sin(mid)) * r * .676;
    final wide = r * (.88 * math.max(step, .8)), high = wide * 2.163, x = p.ad.fx / 100, y = p.ad.fy / 100;
    return Positioned.fill(
      child: Semantics(
        button: true,
        label: p.head.isEmpty ? p.ad.title : p.head,
        onTap: () => _show(k % posts.length),
        child: CustomPaint(
          foregroundPainter: _Edge(path),
          child: ClipPath(
            clipper: _Shape(path),
            child: ColoredBox(
              color: p.light ? const Color(0xFFA9AFBA) : _black,
              child: Stack(children: [
                if (p.own) Positioned(left: on.dx - r * .5, top: on.dy - r * .5, width: r, height: r, child: Image.asset(kLionPic, fit: BoxFit.cover)),
                if (p.still.isNotEmpty)
                  Positioned(
                    left: on.dx - wide * x,
                    top: on.dy - high * y,
                    width: wide,
                    height: high,
                    child: Image.network(p.still, fit: BoxFit.cover, gaplessPlayback: true, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => const SizedBox.expand(), frameBuilder: (_, w, f, sync) => sync || still ? w : AnimatedOpacity(opacity: f == null ? 0 : 1, duration: const Duration(milliseconds: 260), child: w)),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  // ---- ONE POST
  Widget _post(LionPost p) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight, pad = MediaQuery.paddingOf(context), ink = p.light ? const Color(0xFF0B0D14) : Colors.white, soft = p.light ? const Color(0xFF4C5468) : const Color(0xFFA9B0C2), ground = p.light ? const Color(0xFFA9AFBA) : Colors.black;
        final words = Column(mainAxisSize: MainAxisSize.min, children: [
          _headline(p.head, p.gold, ink, math.min(w * .1, h * .06)),
          if (p.sub.isNotEmpty) ...[const SizedBox(height: DS.s2), m.Text(p.sub, key: const Key('lion-line'), textAlign: TextAlign.center, style: TextStyle(fontSize: 16.5, height: 1.35, color: soft))],
          if (p.text.isNotEmpty) ...[const SizedBox(height: DS.s2), m.Text(p.text, textAlign: TextAlign.center, maxLines: 6, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.45, color: soft))],
          if (p.btn.isNotEmpty) ...[
            const SizedBox(height: DS.s4),
            FilledButton(
              key: const Key('lion-btn'),
              style: FilledButton.styleFrom(backgroundColor: p.light ? const Color(0xFF0B0D14) : Colors.white, foregroundColor: p.light ? Colors.white : const Color(0xFF0B0D14), minimumSize: const Size(88, 44), padding: const EdgeInsets.symmetric(horizontal: 22), shape: const StadiumBorder()),
              onPressed: () => _press(p),
              child: m.Text(p.btn, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ],
        ]);
        return ColoredBox(
          color: ground,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: posts.length < 2
                ? null
                : (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v.abs() > 80) _show((at + (v < 0 ? 1 : posts.length - 1)) % posts.length);
                  },
            child: Stack(fit: StackFit.expand, children: [
              if (p.own)
                Align(
                  alignment: const Alignment(0, .12),
                  child: ShaderMask(
                    shaderCallback: (b) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00FFFFFF), Colors.white, Colors.white, Color(0x00FFFFFF)], stops: [0, .22, .72, 1]).createShader(b),
                    child: SizedBox(width: w, height: math.min(w * 1.1, h * .56), child: Image.asset(kLionPic, fit: BoxFit.cover, alignment: const Alignment(-.2, -.4))),
                  ),
                )
              else
                AdMedia(post: p.ad, playing: front, muted: muted, fit: p.whole ? BoxFit.contain : BoxFit.cover, soundButton: false, onDone: () {}),
              Positioned(left: 0, right: 0, bottom: 0, height: h * .225, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [ground.withValues(alpha: 0), ground.withValues(alpha: .92)], stops: const [0, .62]))))),
              Positioned(
                left: DS.s5,
                right: DS.s5,
                top: pad.top + math.max(56, h * .065),
                child: still
                    ? words
                    : TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 700),
                        curve: const Interval(.25, 1, curve: Curves.easeOut),
                        builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: child)),
                        child: words,
                      ),
              ),
              Positioned(right: DS.s4, top: pad.top + DS.s2, child: _x(p.light, 44)),
              if (p.ad.video)
                Positioned(
                  left: DS.s4,
                  top: pad.top + DS.s2,
                  child: _round('lion-sound', muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, muted ? _t('Sound on', 'आवाज चालू करा') : _t('Sound off', 'आवाज बंद करा'), p.light, 44, () => setState(() => muted = !muted)),
                ),
              if (posts.length > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: pad.bottom + DS.s5,
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: _t('All posts', 'सगळ्या posts'),
                      child: GestureDetector(key: const Key('lion-mini'), behavior: HitTestBehavior.opaque, onTap: () => _show(-1), child: SizedBox(width: 120, height: 92, child: CustomPaint(painter: _Mini(posts.length, at, p.light), child: Align(alignment: Alignment.bottomCenter, child: lionFace(56, 2))))),
                    ),
                  ),
                ),
            ]),
          ),
        );
      });

  Widget _headline(String head, String gold, Color ink, double size, {bool oneLine = false}) {
    final st = royal(size, ink).copyWith(height: 1.08, letterSpacing: -.02 * size, fontWeight: FontWeight.w800);
    final g = ShaderMask(blendMode: BlendMode.srcIn, shaderCallback: (b) => _goldFill.createShader(b), child: m.Text(gold, textAlign: TextAlign.center, style: st.copyWith(color: Colors.white)));
    if (oneLine) return FittedBox(fit: BoxFit.scaleDown, child: Row(key: const Key('lion-head'), mainAxisSize: MainAxisSize.min, children: [if (head.isNotEmpty) m.Text(head, style: st), if (head.isNotEmpty && gold.isNotEmpty) SizedBox(width: size * .26), if (gold.isNotEmpty) g]));
    return Column(key: const Key('lion-head'), mainAxisSize: MainAxisSize.min, children: [if (head.isNotEmpty) m.Text(head, textAlign: TextAlign.center, style: st), if (gold.isNotEmpty) g]);
  }

  Widget _x(bool light, double size) => _round('lion-close', Icons.close_rounded, MaterialLocalizations.of(context).closeButtonTooltip, light, size, () => Navigator.of(context).pop());

  Widget _round(String key, IconData icon, String tip, bool light, double size, VoidCallback go) => Material(
        color: light ? const Color(0x33000000) : const Color(0xFF2A2B2F),
        shape: const CircleBorder(),
        child: InkWell(key: Key(key), customBorder: const CircleBorder(), onTap: go, child: Tooltip(message: tip, child: SizedBox(width: size, height: size, child: Icon(icon, size: 20, color: light ? const Color(0xFF0B0D14) : Colors.white)))),
      );
}

/// The Lion in a gold ring.
Widget lionFace(double size, double line) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF0B0D14), border: Border.all(color: _goldLine, width: line)),
      child: ClipOval(child: Transform.scale(scale: 1.22, child: Image.asset(kLionPic, fit: BoxFit.cover, alignment: const Alignment(-.12, -.06)))),
    );

Path _bladePath(Offset c, double r0, double r1, double mid, double span) {
  final a = mid - span / 2;
  return Path()
    ..arcTo(Rect.fromCircle(center: c, radius: r1), a, span, true)
    ..arcTo(Rect.fromCircle(center: c, radius: r0), a + span, -span, false)
    ..close();
}

class _Shape extends CustomClipper<Path> {
  const _Shape(this.path);
  final Path path;
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(_Shape old) => old.path != path;
}

class _Edge extends CustomPainter {
  const _Edge(this.path);
  final Path path;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..shader = _goldFill.createShader(path.getBounds()));
  @override
  bool shouldRepaint(_Edge old) => old.path != path;
}

/// the small fan at the foot of a post: the gold blade is the one that is open
class _Mini extends CustomPainter {
  const _Mini(this.n, this.at, this.light);
  final int n, at;
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height - 28), k = math.min(n, 9), step = math.min(23.0, 150 / math.max(1, k - 1)) * math.pi / 180, on = at % k;
    for (var i = 0; i < k; i++) {
      final a = -math.pi / 2 + (i - (k - 1) / 2) * step;
      canvas.drawPath(_bladePath(c, 36, i == on ? 56 : 49, a, step * .78), Paint()..color = i == on ? _gold : (light ? const Color(0x300A1236) : const Color(0x3AFFFFFF)));
    }
  }

  @override
  bool shouldRepaint(_Mini old) => old.at != at || old.n != n || old.light != light;
}
