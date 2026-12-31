/* THE LION PAGE (3.269.0; again 3.272.0, 31-12-2026 – his words: "ekach lion icon tya war click kel ki …", "advertise corner as kahi mention nko", "spinner nko aahe", "mala first add konachi second konachi as tharwata yaw", "slide auto pn astil,
 * ek ek krta pn yeil"): the Lion of the bar pressed – the posts themselves over the whole screen, one slide after another: by themselves after their seconds, or with a finger. No wheel, no wall, no name of the page.
 * EVERYTHING of it is the Portal's (console → Advertise): which posts, their ORDER (the arrows of the list), words, picture, button, days and hours, sites. Today's birthdays are the second slide by themselves → a card a person (lion_bday.dart).
 * Asked only when he presses the Lion – never with Home, never beside a punch. No post or no network: the Lion's own post, which is in the app. */
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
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
import '../ui/t.dart' show LangScope;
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

class _LionPageState extends State<LionPage> with WidgetsBindingObserver {
  final PageController pages = PageController();
  List<LionPost> posts = const [];
  List<Map> people = const [];
  Map page = const {};
  int at = 0;
  bool asked = false, got = false, front = true, held = false;
  final loud = <String>{}, quiet = <String>{}; // the sound he switched on / off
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
      if (got) return; // (what is shown stays)
    }
    if (mounted) _have(l, p);
  }

  void _have(List<LionPost> l, Map p) {
    final first = !got;
    setState(() {
      got = true;
      posts = l.isEmpty ? [LionPost.own()] : l;
      page = p;
      if (at >= n) at = 0;
    });
    for (final x in posts) {
      if (x.still.isNotEmpty) precacheImage(NetworkImage(x.still), context, onError: (_, __) {});
    }
    if (first && p['bday'] != false) unawaited(_bdays());
    _again();
  }

  /// the slides: the posts in the Portal's order, today's birthdays after the first one
  bool _isBday(int i) => people.isNotEmpty && i == 1;
  LionPost _post0(int i) => posts[people.isNotEmpty && i > 1 ? i - 1 : i];
  int get n => posts.length + (people.isEmpty ? 0 : 1);

  /// today's birthdays (asked only here, kept 20 minutes); an HR server of before, no network: the fan alone
  Future<void> _bdays() async {
    final ask = widget.ask;
    if (ask == null) return;
    try {
      final old = LionPage._bd, r = old.isNotEmpty && DateTime.now().difference(old['at'] as DateTime) < const Duration(minutes: 20) && old['who'] == HrCache.who ? old['r'] as Map : await ask({'action': 'cheerBdays'}).timeout(const Duration(seconds: 12));
      LionPage._bd = {'at': old['r'] == r ? old['at'] : DateTime.now(), 'who': HrCache.who, 'r': r};
      final l = [for (final x in (r['rows'] as List? ?? const []).whereType<Map>()) x];
      if (!mounted || l.isEmpty) return;
      setState(() {
        if (at > 0) at++; // (the slide he looks at stays)
        people = l;
      });
      if (at > 1) pages.jumpToPage(at);
      _again();
    } catch (_) {/* none */}
  }

  Future<void> _people() async {
    next?.cancel();
    held = true;
    await Navigator.of(context).push(PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'lion-bday'),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => BdayCards(ask: widget.ask!, people: people, here: LionPage._site),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
    if (!mounted) return;
    setState(() => held = false);
    _again();
  }

  /// today's birthdays as a slide: balloons, crackers, how many, a few faces
  Widget _bdaySlide(bool on) => LayoutBuilder(builder: (context, box) {
        final k = people.length, show = people.take(6).toList(), size = math.min(box.maxWidth * .2, box.maxHeight * .12).clamp(48.0, 92.0);
        return GestureDetector(
          key: const Key('lion-bday'),
          behavior: HitTestBehavior.opaque,
          onTap: _people,
          child: DecoratedBox(
            decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.2), radius: 1.1, colors: [Color(0xFF27429E), Color(0xFF0E1A4C), Color(0xFF060A20)], stops: [0, .6, 1])),
            child: Stack(fit: StackFit.expand, children: [
              Party(key: ValueKey('lion-party-$on'), run: on && !still, seed: 3),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(DS.s6, 72, DS.s6, 72),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ShaderMask(blendMode: BlendMode.srcIn, shaderCallback: (b) => _goldFill.createShader(b), child: m.Text('$k', key: const Key('lion-bday-n'), style: royal(84, Colors.white).copyWith(height: 1, fontWeight: FontWeight.w800))),
                    const SizedBox(height: DS.s2),
                    m.Text(k == 1 ? w3('Birthday Today', 'जणाचा आज वाढदिवस', 'व्यक्ति का आज जन्मदिन') : w3('Birthdays Today', 'जणांचे आज वाढदिवस', 'लोगों के आज जन्मदिन'), textAlign: TextAlign.center, style: royal(27, Colors.white)),
                    const SizedBox(height: DS.s6),
                    Wrap(alignment: WrapAlignment.center, spacing: DS.s4, runSpacing: DS.s4, children: [
                      for (final p in show) SizedBox(width: size + 14, child: Column(children: [rkFace('${p['name'] ?? ''}', '${p['photo'] ?? ''}', size: size), const SizedBox(height: 6), m.Text(bdayFirst(p['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white))])),
                    ]),
                    const SizedBox(height: DS.s6),
                    FilledButton.icon(
                      key: const Key('lion-bday-go'),
                      onPressed: _people,
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDDAE46), foregroundColor: const Color(0xFF241A02), minimumSize: const Size(180, 50), shape: const StadiumBorder()),
                      icon: const Icon(Icons.celebration_rounded, size: 20),
                      label: m.Text(w3('Send A Wish', 'शुभेच्छा द्या', 'शुभकामना दें'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        );
      });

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
    pages.dispose();
    super.dispose();
  }

  /// by themselves after their seconds – not while a finger is on them, another page is open, or the Portal switched it off
  void _again() {
    next?.cancel();
    if (n < 2 || page['turn'] == false || !front || held) return;
    next = Timer(Duration(seconds: _isBday(at) ? 8 : _post0(at).ad.seconds), () => _go((at + 1) % n));
  }

  void _go(int i) {
    if (!mounted || !pages.hasClients) return;
    still || i == 0 ? pages.jumpToPage(i) : pages.animateToPage(i, duration: const Duration(milliseconds: 520), curve: Curves.easeInOutCubic);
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
    LangScope.of(context);
    final light = got && !_isBday(at) && _post0(at).light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const Key('lion-page'),
        backgroundColor: _black,
        body: Stack(fit: StackFit.expand, children: [
          if (got)
            Listener(
              onPointerDown: (_) {
                held = true;
                next?.cancel();
              },
              onPointerUp: (_) {
                held = false;
                _again();
              },
              onPointerCancel: (_) {
                held = false;
                _again();
              },
              child: PageView.builder(
                key: const Key('lion-slides'),
                controller: pages,
                itemCount: n,
                onPageChanged: (i) {
                  setState(() => at = i);
                  _again();
                },
                itemBuilder: (_, i) => _isBday(i) ? _bdaySlide(i == at) : _post(_post0(i), i == at),
              ),
            ),
          Positioned(right: DS.s4, top: MediaQuery.paddingOf(context).top + DS.s2, child: _x(light, 44)),
          if (n > 1 && got) Positioned(left: DS.s6, right: DS.s6, bottom: MediaQuery.paddingOf(context).bottom + DS.s4, child: IgnorePointer(child: _dots(light))),
        ]),
      ),
    );
  }

  /// which slide it is
  Widget _dots(bool light) => Semantics(
        label: '${at + 1} / $n',
        child: Row(key: const Key('lion-dots'), mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < n; i++)
            Flexible(
              flex: i == at ? 3 : 1,
              child: AnimatedContainer(duration: const Duration(milliseconds: 260), constraints: BoxConstraints(maxWidth: i == at ? 26 : 8), height: 8, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: i == at ? _gold : (light ? const Color(0x550B1536) : const Color(0x66FFFFFF)), borderRadius: BorderRadius.circular(4))),
            ),
        ]),
      );

  // ---- ONE POST
  Widget _post(LionPost p, bool on) => LayoutBuilder(builder: (context, box) {
        final muted = p.sound ? quiet.contains(p.ad.id) : !loud.contains(p.ad.id), w = box.maxWidth, h = box.maxHeight, pad = MediaQuery.paddingOf(context), ink = p.light ? const Color(0xFF0B0D14) : Colors.white, soft = p.light ? const Color(0xFF4C5468) : const Color(0xFFA9B0C2), ground = p.light ? const Color(0xFFA9AFBA) : Colors.black;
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
                AdMedia(post: p.ad, playing: front && on, muted: muted, fit: p.whole ? BoxFit.contain : BoxFit.cover, soundButton: false, onDone: () {}),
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
              if (p.ad.video)
                Positioned(
                  left: DS.s4,
                  top: pad.top + DS.s2,
                  child: _round('lion-sound', muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, muted ? _t('Sound on', 'आवाज चालू करा') : _t('Sound off', 'आवाज बंद करा'), p.light, 44, () => setState(() => (p.sound ? quiet : loud).contains(p.ad.id) ? (p.sound ? quiet : loud).remove(p.ad.id) : (p.sound ? quiet : loud).add(p.ad.id))),
                ),
            ]),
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
