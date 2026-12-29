/* THE ADVERTISE CORNER – the Lion of the bar (3.270.0, 30-12-2026 – his pick "6 final", Gold Wall, over the fan of 3.269.0): a near-black page with gold – the pinned post across the page, the others in two columns
 * (three on a wide screen) that end on one line, or the same posts as a list; All · Photos · Videos; a post pressed grows from its place with its words and its button; a swipe brings the next.
 * Today's birthdays stand on top and open by themselves once a day (lion_bday.dart).
 * EVERYTHING of it is the Portal's (console → Advertise): which posts, pinned or not, their words, picture, button, days and hours, sites, order, and the page's own title. The app only shows it.
 * Asked only when he presses the Lion – never with Home, never beside a punch. No post or no network: the Lion's own post, which is in the app. */
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/ds.dart';
import '../core/hr_cache.dart';
import '../core/hr_track.dart' show HrAsk;
import '../core/lang.dart';
import '../core/net.dart' show w3;
import '../ui/advert.dart';
import '../ui/royal_kit.dart' show rkFace;
import '../ui/scope.dart';
import '../ui/t.dart' show LangScope;
import '../ui/theme.dart' show royal;
import 'lion_bday.dart';

const _black = Color(0xFF06080F), _card = Color(0xFF121826), _line = Color(0xFF263047), _gold = Color(0xFFF0C768), _soft = Color(0xFFA9B2C6), _ink = Color(0xFF17130A);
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
  bool get pin => l['pin'] == true;
  String get title => [head, gold].where((x) => x.isNotEmpty).join(' ').trim().isEmpty ? ad.title : [head, gold].where((x) => x.isNotEmpty).join(' ');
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

class _LionPageState extends State<LionPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 340), reverseDuration: const Duration(milliseconds: 220));
  List<LionPost> posts = const [];
  List<Map> people = const [];
  Map page = const {};
  int at = -1; // -1 = the wall
  bool asked = false, got = false, front = true, muted = true, list = false;
  String kind = 'all';
  Rect? from; // where the pressed post stood
  Timer? next;
  final ratio = <String, double>{};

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
    final first = !got, id = at >= 0 && at < posts.length ? posts[at].ad.id : '';
    setState(() {
      got = true;
      posts = l.isEmpty ? [LionPost.own()] : [...l.where((x) => x.pin), ...l.where((x) => !x.pin)];
      page = p;
      if (at >= 0) at = posts.indexWhere((x) => x.ad.id == id);
    });
    for (final x in posts) {
      if (x.still.isNotEmpty) _size(x);
    }
    if (first) {
      if (p['first'] == 'post' && l.isNotEmpty) _show(0);
      if (p['bday'] != false) unawaited(_bdays());
    }
    _again();
  }

  /// the true shape of a picture, as soon as the phone has it
  void _size(LionPost p) {
    final s = NetworkImage(p.still).resolve(createLocalImageConfiguration(context));
    late final ImageStreamListener on;
    on = ImageStreamListener((i, _) {
      final r = i.image.width / math.max(1, i.image.height);
      s.removeListener(on);
      if (mounted && ratio[p.ad.id] != r) setState(() => ratio[p.ad.id] = r);
    }, onError: (_, __) => s.removeListener(on));
    s.addListener(on);
  }

  // ---- TODAY'S BIRTHDAYS: by themselves once a day, then the tile on top
  Future<void> _bdays() async {
    final ask = widget.ask;
    if (ask == null) return;
    try {
      final old = LionPage._bd, r = old.isNotEmpty && DateTime.now().difference(old['at'] as DateTime) < const Duration(minutes: 20) && old['who'] == HrCache.who ? old['r'] as Map : await ask({'action': 'cheerBdays'}).timeout(const Duration(seconds: 12));
      LionPage._bd = {'at': old['r'] == r ? old['at'] : DateTime.now(), 'who': HrCache.who, 'r': r};
      final l = [for (final x in (r['rows'] as List? ?? const []).whereType<Map>()) x];
      if (!mounted || l.isEmpty) return;
      setState(() => people = l);
      final day = _s(r['today']), was = HrCache.now('lionBday') ?? await HrCache.read('lionBday');
      if (!mounted || was?['day'] == day || at >= 0) return;
      HrCache.put('lionBday', {'day': day});
      _story();
    } catch (_) {/* an HR server of before, no network: the wall alone */}
  }

  Future<void> _story() async {
    final s = SessionScope.read(context), co = '${s.site?.company ?? ''}'.trim();
    await Navigator.of(context).push(PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'lion-bday'),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => BdayStory(ask: widget.ask!, people: people, from: co.isEmpty ? '' : bdayFirst(co)),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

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
    grow.dispose();
    super.dispose();
  }

  List<int> get shown => [for (var i = 0; i < posts.length; i++) if (kind == 'all' || (kind == 'video') == posts[i].ad.video) i];

  /// the open post goes on by itself only where the Portal says so
  void _again() {
    next?.cancel();
    if (at < 0 || shown.length < 2 || page['turn'] != true || !front) return;
    next = Timer(Duration(seconds: posts[at].ad.seconds), () => _step(1));
  }

  void _step(int d) {
    final l = shown, i = l.indexOf(at);
    if (l.length > 1) _show(l[((i < 0 ? 0 : i) + d + l.length) % l.length]);
  }

  void _show(int i, [Rect? place]) {
    if (!mounted) return;
    final first = at < 0;
    setState(() {
      at = i;
      if (first) from = place;
      muted = !posts[i].sound;
    });
    if (first) still ? grow.value = 1 : grow.forward(from: 0);
    _again();
  }

  Future<void> _shut() async {
    next?.cancel();
    if (!still) await grow.reverse();
    if (mounted) setState(() => at = -1);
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
    final p = at >= 0 && at < posts.length ? posts[at] : null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: p == null,
        onPopInvokedWithResult: (did, _) => did ? null : _shut(), // (Back: one step – the post, then the wall)
        child: Scaffold(
          key: const Key('lion-page'),
          backgroundColor: _black,
          body: LayoutBuilder(builder: (context, box) => Stack(children: [Positioned.fill(child: ExcludeSemantics(excluding: p != null, child: _wall(box))), if (p != null) Positioned.fill(child: _open(p, box))])),
        ),
      ),
    );
  }

  // ---- THE WALL
  Widget _wall(BoxConstraints box) {
    final pad = MediaQuery.paddingOf(context), side = DS.s3 + pad.left, w = math.min(box.maxWidth - side * 2, 920.0), l = shown;
    final title = page.isEmpty ? 'Advertise Corner' : [_s(page['title']), _s(page['gold'])].where((x) => x.isNotEmpty).join(' ');
    return Center(
      child: SizedBox(
        width: w + side * 2,
        child: Column(children: [
          Padding(padding: EdgeInsets.fromLTRB(side, pad.top + DS.s2, side, DS.s3), child: Column(children: [
          Row(children: [
            IconButton(key: const Key('lion-close'), tooltip: MaterialLocalizations.of(context).backButtonTooltip, onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 21, color: Colors.white)),
            Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(title.isEmpty ? 'Advertise Corner' : title, key: const Key('lion-title'), style: royal(22, Colors.white)))),
            const SizedBox(width: DS.s2),
            lionFace(46, 1.8),
          ]),
          const SizedBox(height: DS.s3),
          _bar(),
          ])),
          Expanded(child: ListView(key: const Key('lion-wall'), padding: EdgeInsets.fromLTRB(side, 0, side, pad.bottom + DS.s6), children: [
          if (people.isNotEmpty && kind == 'all') ...[_bdayTile(), const SizedBox(height: 10)],
          if (!got) for (final h in const [260.0, 150.0, 150.0]) Container(height: h, margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(18))),
          if (got && l.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 48), child: m.Text(kind == 'video' ? w3('No videos now.', 'आता video नाही.', 'अभी video नहीं।') : w3('No photos now.', 'आता photo नाही.', 'अभी photo नहीं।'), key: const Key('lion-none'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: _soft))),
          if (got) ...(list ? _rows(l, w) : _groups(l, w)),
          ])),
        ]),
      ),
    );
  }

  Widget _bar() {
    Widget chip(String k, String t) => Semantics(
          button: true,
          selected: kind == k,
          child: GestureDetector(
            key: Key('lion-k-$k'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => kind = k),
            child: Container(
              height: 44,
              margin: const EdgeInsets.only(right: DS.s2),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: kind == k ? _gold : _card, borderRadius: BorderRadius.circular(14)),
              child: m.Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kind == k ? _ink : Colors.white)),
            ),
          ),
        );
    Widget way(bool v, IconData i, String tip) => Semantics(
          button: true,
          selected: list == v,
          label: tip,
          child: GestureDetector(
            key: Key(v ? 'lion-list' : 'lion-grid'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => list = v),
            child: Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(color: list == v ? _gold : null, borderRadius: BorderRadius.circular(14)), child: Icon(i, size: 20, color: list == v ? _ink : Colors.white)),
          ),
        );
    return Row(children: [
      Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [chip('all', w3('All', 'सगळे', 'सभी')), chip('photo', w3('Photos', 'Photos', 'Photos')), chip('video', w3('Videos', 'Videos', 'Videos'))]))),
      Container(decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(14)), child: Row(children: [way(false, Icons.grid_view_rounded, w3('Pictures', 'चित्रे', 'चित्र')), way(true, Icons.menu_rounded, w3('List', 'यादी', 'सूची'))])),
    ]);
  }

  Widget _bdayTile() {
    final n = people.length, one = people.first;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: const Key('lion-bday'),
        borderRadius: BorderRadius.circular(18),
        onTap: _story,
        child: Ink(
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF14235C), Color(0xFF223E9C)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD9A93F), width: 1.2)),
          child: CustomPaint(
            painter: const Confetti(seed: 5),
            child: Padding(
              padding: const EdgeInsets.all(DS.s3 + 2),
              child: Row(children: [
                SizedBox(
                  width: 44.0 + 24 * (math.min(n, 4) - 1),
                  height: 44,
                  child: Stack(children: [for (final (i, p) in people.take(4).indexed) Positioned(left: i * 24, child: rkFace('${p['name'] ?? ''}', '${p['photo'] ?? ''}', size: 44))]),
                ),
                const SizedBox(width: DS.s3),
                Expanded(child: m.Text(n == 1 ? w3('Happy Birthday, ${bdayFirst(one['name'])}', '${bdayFirst(one['name'])} यांचा आज वाढदिवस', '${bdayFirst(one['name'])} का आज जन्मदिन') : w3('$n Birthdays Today', 'आज $n जणांचे वाढदिवस', 'आज $n लोगों के जन्मदिन'), style: royal(16.5, Colors.white))),
                const Icon(Icons.chevron_right_rounded, size: 24, color: _gold),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  double _r(LionPost p) => p.own ? 1.1 : ratio[p.ad.id] ?? .62;

  /// the pinned one (or the first) and every wide picture across the page; the others in columns that end on one line
  List<Widget> _groups(List<int> l, double w) {
    const gap = 10.0;
    final cols = w > 560 ? 3 : 2, out = <Widget>[];
    var buf = <int>[];
    void flush() {
      if (buf.isEmpty) return;
      final c = math.min(cols, buf.length), cw = (w - gap * (c - 1)) / c, col = List.generate(c, (_) => <int>[]), h = List.filled(c, 0.0);
      if (c == 1) {
        out.add(_tile(buf.first, w, math.min(w / _r(posts[buf.first]), w * .95)));
      } else {
        for (final i in buf) {
          final k = h.indexOf(h.reduce(math.min));
          col[k].add(i);
          h[k] += _high(posts[i], cw) + (_over(posts[i]) ? 0 : 74) + gap;
        }
        out.add(IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var k = 0; k < c; k++) ...[
              if (k > 0) const SizedBox(width: gap),
              SizedBox(
                width: cw,
                child: Column(children: [
                  for (final (n, i) in col[k].indexed) ...[if (n > 0) const SizedBox(height: gap), if (n == col[k].length - 1) Expanded(child: _tile(i, cw, _high(posts[i], cw), grows: true)) else _tile(i, cw, _high(posts[i], cw))],
                ]),
              ),
            ],
          ]),
        ));
      }
      out.add(const SizedBox(height: gap));
      buf = [];
    }

    for (final (n, i) in l.indexed) {
      final p = posts[i];
      if (p.pin || n == 0 || _r(p) > 1.7) {
        flush();
        out
          ..add(_tile(i, w, (w / _r(p)).clamp(w * .45, w * .86).clamp(0, math.max(150, math.min(460, MediaQuery.sizeOf(context).height * .5))), hero: true))
          ..add(const SizedBox(height: gap));
      } else {
        buf.add(i);
        if (buf.length == cols * 3) flush();
      }
    }
    flush();
    return out;
  }

  double _high(LionPost p, double w) => w / _r(p).clamp(.6, 1.7);

  /// an upright poster has its own empty place for the words: they stand on it
  bool _over(LionPost p) => _r(p) < .62;

  Widget _still(LionPost p) => p.own
      ? Image.asset(kLionPic, fit: BoxFit.cover, alignment: const Alignment(-.2, -.4))
      : p.still.isEmpty
          ? const ColoredBox(color: _card)
          : Transform.scale(scale: p.ad.fz, alignment: p.ad.at, child: Image.network(p.still, fit: BoxFit.cover, alignment: p.ad.at, gaplessPlayback: true, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => const ColoredBox(color: _card)));

  Widget _play(double s) => Center(child: Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xA6161A22), border: Border.all(color: Colors.white, width: 1.6)), child: Icon(Icons.play_arrow_rounded, size: s * .56, color: Colors.white)));

  Widget _tile(int i, double w, double h, {bool hero = false, bool grows = false}) {
    final p = posts[i], over = !hero && _over(p), key = GlobalObjectKey('lion-tile-${p.ad.id}');
    final media = Stack(children: [
      SizedBox(width: w, height: h),
      Positioned.fill(child: _still(p)),
      if (hero) const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x00000000), Color(0xC9000000)], stops: [0, .45, 1])))),
      if (over) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: p.light ? const [Color(0xB3FFFFFF), Color(0x00FFFFFF)] : const [Color(0xB3000000), Color(0x00000000)], stops: const [0, .5])))),
      if (p.ad.video) Positioned.fill(child: _play(hero ? 58 : 42)),
      if (p.pin)
        Positioned(
          left: DS.s3,
          top: DS.s3,
          child: Container(
            key: Key('lion-pin-${p.ad.id}'),
            padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
            decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(9)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.push_pin_rounded, size: 14, color: _ink), const SizedBox(width: 5), m.Text(w3('Pinned', 'Pinned', 'Pinned'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _ink))]),
          ),
        ),
      if (hero) Positioned(left: DS.s4 + 2, right: DS.s6, bottom: DS.s4, child: m.Text(p.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: royal(w > 560 ? 27 : 24, Colors.white).copyWith(height: 1.14))),
      if (over)
        Positioned(
          left: DS.s3 + 2,
          right: DS.s3,
          top: DS.s3 + 2,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(p.title, maxLines: 4, overflow: TextOverflow.ellipsis, style: royal(16.5, p.light ? const Color(0xFF0B1536) : Colors.white).copyWith(height: 1.18)),
            if (p.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: m.Text(p.sub, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, height: 1.3, color: p.light ? const Color(0xFF26314F) : const Color(0xFFE3E8F4)))),
          ]),
        ),
    ]);
    final words = hero
        ? (p.sub.isEmpty ? null : m.Text(p.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.35, color: Colors.white)))
        : over
            ? null
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                m.Text(p.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: royal(14.5, Colors.white).copyWith(height: 1.2)),
                if (p.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: m.Text(p.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, height: 1.35, color: _soft))),
              ]);
    return Semantics(
      button: true,
      label: p.title,
      child: GestureDetector(
        key: Key('lion-p-${p.ad.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _press0(i, key),
        child: Container(
          key: key,
          width: w,
          decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(18)),
          foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)),
          clipBehavior: Clip.antiAlias,
          child: Column(mainAxisSize: grows ? MainAxisSize.max : MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            grows ? Expanded(child: media) : SizedBox(height: h, child: media),
            if (words != null) Padding(padding: const EdgeInsets.fromLTRB(DS.s3 + 2, DS.s3, DS.s3, DS.s3 + 1), child: words),
          ]),
        ),
      ),
    );
  }

  void _press0(int i, GlobalKey k) {
    HapticFeedback.selectionClick();
    final b = k.currentContext?.findRenderObject();
    _show(i, b is RenderBox && b.hasSize ? b.localToGlobal(Offset.zero) & b.size : null);
  }

  // ---- THE SAME POSTS AS A LIST
  List<Widget> _rows(List<int> l, double w) => [
        if (l.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(DS.s1, DS.s1, DS.s1, DS.s3),
            child: Row(children: [
              Expanded(child: m.Text(w3('Latest Updates', 'नवीन माहिती', 'नई जानकारी'), style: royal(18, Colors.white))),
              m.Text(l.length == 1 ? w3('1 post', '1 post', '1 post') : w3('${l.length} posts', '${l.length} posts', '${l.length} posts'), style: const TextStyle(fontSize: 13.5, color: _soft)),
            ]),
          ),
        for (final i in l) _row(i),
      ];

  Widget _row(int i) {
    final p = posts[i], key = GlobalObjectKey('lion-row-${p.ad.id}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        label: p.title,
        child: GestureDetector(
          key: Key('lion-r-${p.ad.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _press0(i, key),
          child: Container(
            key: key,
            padding: const EdgeInsets.all(DS.s2),
            decoration: BoxDecoration(color: p.pin ? const Color(0xFF2B2410) : _card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.pin ? const Color(0xFF8A6B26) : _line)),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 112, height: 74, child: Stack(fit: StackFit.expand, children: [_still(p), if (p.ad.video) _play(34)]))),
              const SizedBox(width: DS.s3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  m.Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: royal(14.5, Colors.white).copyWith(height: 1.22)),
                  if (p.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: m.Text(p.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.8, height: 1.35, color: _soft))),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, size: 24, color: _gold),
            ]),
          ),
        ),
      ),
    );
  }

  // ---- ONE POST: it grows from its place
  Widget _open(LionPost p, BoxConstraints box) {
    final pad = MediaQuery.paddingOf(context), cw = math.min(box.maxWidth - DS.s3 * 2, 560.0), room = box.maxHeight - pad.vertical - DS.s6 * 2, h = p.whole ? math.min(cw / _r(p), room * .72) : math.min(cw / _r(p).clamp(.62, 1.9), room * (p.text.isEmpty ? .7 : .6));
    final card = GestureDetector(
      key: const Key('lion-open'),
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      onHorizontalDragEnd: (d) => (d.primaryVelocity ?? 0).abs() > 80 ? _step((d.primaryVelocity ?? 0) < 0 ? 1 : -1) : null,
      child: Container(
        width: cw,
        constraints: BoxConstraints(maxHeight: room),
        decoration: BoxDecoration(color: const Color(0xFF161D2C), borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: still ? 0 : 260),
            child: Column(key: ValueKey('post-${p.ad.id}'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                height: h,
                child: Stack(fit: StackFit.expand, children: [
                  if (p.own) _still(p) else ColoredBox(color: Colors.black, child: AdMedia(post: p.ad, playing: front, muted: muted, fit: p.whole ? BoxFit.contain : BoxFit.cover, soundButton: false, onDone: () {})),
                  Positioned(right: DS.s3, top: DS.s3, child: _round('lion-shut', Icons.close_rounded, MaterialLocalizations.of(context).closeButtonTooltip, _shut)),
                  if (p.ad.video) Positioned(left: DS.s3, top: DS.s3, child: _round('lion-sound', muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, muted ? _t('Sound on', 'आवाज चालू करा') : _t('Sound off', 'आवाज बंद करा'), () => setState(() => muted = !muted))),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(DS.s5, DS.s4, DS.s5, DS.s5),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  m.Text(p.title, key: const Key('lion-head'), style: royal(23, Colors.white).copyWith(height: 1.18)),
                  if (p.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: m.Text(p.sub, key: const Key('lion-line'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.35, color: _gold))),
                  if (p.text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(p.text, style: const TextStyle(fontSize: 14.5, height: 1.5, color: Color(0xFFDDE2EE)))),
                  if (p.btn.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: DS.s4),
                      child: FilledButton(
                        key: const Key('lion-btn'),
                        style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _ink, minimumSize: const Size(120, 46), padding: const EdgeInsets.symmetric(horizontal: 22), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: () => _press(p),
                        child: m.Text(p.btn, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: grow,
      child: card,
      builder: (_, child) {
        final v = Curves.easeOutCubic.transform(grow.value), a = from, c = Offset(box.maxWidth / 2, box.maxHeight / 2), s = a == null ? .92 : (a.width / cw).clamp(.2, 1.0), d = a == null ? Offset.zero : (a.center - c) * (1 - v);
        return GestureDetector(
          key: const Key('lion-dim'),
          behavior: HitTestBehavior.opaque,
          onTap: _shut,
          child: ColoredBox(
            color: Colors.black.withValues(alpha: .72 * v),
            child: Center(child: Opacity(opacity: (v * 1.6).clamp(0, 1), child: Transform.translate(offset: d, child: Transform.scale(scale: s + (1 - s) * v, child: child)))),
          ),
        );
      },
    );
  }

  Widget _round(String key, IconData icon, String tip, VoidCallback go) => Material(
        color: const Color(0xB3121620),
        shape: const CircleBorder(),
        child: InkWell(key: Key(key), customBorder: const CircleBorder(), onTap: go, child: Tooltip(message: tip, child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 21, color: Colors.white)))),
      );
}

/// The Lion in a gold ring.
Widget lionFace(double size, double line) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF0B0D14), border: Border.all(color: _gold, width: line)),
      child: ClipOval(child: Transform.scale(scale: 1.22, child: Image.asset(kLionPic, fit: BoxFit.cover, alignment: const Alignment(-.12, -.06)))),
    );
