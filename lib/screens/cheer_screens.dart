/* AFTER IN / OUT, A BIRTHDAY, A MESSAGE TO EVERYBODY (3.265.0, 28-12-2026 – his words and his approved pictures 1–3; rcl-hr lib/act_cheer.js; what is shown when: core/cheer.dart).
 *   GreetPage     – IN / OUT is marked: the time and the place, today's greeting in the app's language, the app's own sound (AttendDone shows it when the phone has one)
 *   BdayScreen    – his own birthday: fireworks; who wished him – thanked one by one, or all with one message (the day and one day more)
 *   BdaysScreen   – whose birthday is today / in the next 7 days → WishScreen: a card (four of them move), a photo or GIF, his words
 *   showPosts     – a message to everybody / the thanks of a birthday: once, closed with ✕; "Congratulate"
 *   PostsScreen   – who may send one: what he sent, how many saw it; a new one with a preview
 * [cheerPops]: after Home was read, only while Home is on top – never over an IN / OUT. */
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:url_launcher/url_launcher.dart';

import '../core/applock.dart' show AppLock;
import '../core/attend.dart' show AttendKit;
import '../core/cheer.dart';
import '../core/ds.dart';
import '../core/my_work.dart' show workJpg;
import '../core/net.dart' show w3;
import '../ui/crest.dart' show CrestLines;
import '../ui/design.dart' show SkeletonList;
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart';
import '../ui/royal_kit.dart' show rkFace;
import '../ui/scenes.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/theme.dart' show royal;
import '../ui/widgets.dart';
import 'attach_box.dart' show pickAttFiles;
import 'attend_reqs.dart' show HrAsk;
import 'attendance.dart' show hrSite;
import 'hr_me.dart' show hrFace;
import 'lion_bday.dart' show Party, bdayFace, bdayFirst, bdayHead;

String _s(Object? v) => '${v ?? ''}';
List<Map> _l(Object? v) => [for (final x in (v as List? ?? const []).whereType<Map>()) x];
String _first(String n) => n.trim().split(RegExp(r'\s+')).first;
const _navy = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B1734), Color(0xFF1F3A8C)]);

Widget _net(String url, {BoxFit fit = BoxFit.cover}) => Image.network(url, fit: fit, gaplessPlayback: true, errorBuilder: (_, __, ___) => ColoredBox(color: sk.blank, child: Icon(Icons.image_not_supported_outlined, color: sk.faint)), loadingBuilder: (_, c, p) => p == null ? c : ColoredBox(color: sk.blank));

Widget _btn(String key, String t, VoidCallback? go, {bool gold = false, bool soft = false, IconData? icon, bool busy = false}) => SizedBox(
      height: 50,
      child: FilledButton(
        key: Key(key),
        style: FilledButton.styleFrom(backgroundColor: soft ? (sk.dark ? const Color(0x33C8A664) : const Color(0xFFFBF1D6)) : gold ? const Color(0xFFDDAD40) : const Color(0xFF14275C), foregroundColor: soft ? (sk.dark ? const Color(0xFFE6CF9A) : const Color(0xFF7A5205)) : gold ? Sk.goldInk : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), padding: const EdgeInsets.symmetric(horizontal: 14)),
        onPressed: busy ? null : go,
        child: busy
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
            : FittedBox(child: Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)], m.Text(t, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600))])),
      ),
    );

/* ───────── IN / OUT ───────── */
class GreetPage extends StatefulWidget {
  const GreetPage({super.key, required this.kind, required this.time, required this.place, required this.g});
  final String kind, time, place;
  final Greeting g;
  @override
  State<GreetPage> createState() => _GreetPageState();
}

class _GreetPageState extends State<GreetPage> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  bool _on = false;
  @override
  void initState() {
    super.initState();
    unawaited(LionSound.play(widget.kind == 'in' ? 'in' : 'out'));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_on) return;
    _on = true;
    Mo.still(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final inn = widget.kind == 'in', g = widget.g, work = Cheer.i.work, wn = work?['n'] is Map ? work!['n'] as Map : const {}, has = work?['on'] == true && (wn['all'] as num? ?? 0) > 0;
    final left = (wn['left'] as num? ?? 0).toInt();
    Widget fact(IconData i, String a, String b) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Icon(i, size: 20, color: sk.link),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(a, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: sk.muted)), m.Text(b, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink))])),
            ]),
          ),
        );
    final card = Container(
      constraints: const BoxConstraints(maxWidth: 420),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 40, offset: Offset(0, 18))]),
      foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0xFFDDAD40), width: 1.6)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Flexible(child: SizedBox(height: 230, child: Stack(fit: StackFit.expand, children: [
          g.pic.isEmpty ? Scene(g.scene) : Stack(fit: StackFit.expand, children: [Scene(g.scene), _net(g.pic)]),
          Positioned(right: 10, top: 10, child: _x(() => Navigator.of(context).pop())),
        ]))),
        Transform.translate(
          offset: const Offset(0, -20),
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 8),
              decoration: BoxDecoration(gradient: Sk.goldFill, borderRadius: BorderRadius.circular(22), border: Border.all(color: sk.card, width: 3)),
              child: m.Text('${inn ? 'IN' : 'OUT'} ${widget.time}${widget.place.isEmpty ? '' : ' · ${widget.place}'}', key: const Key('att-ok-time'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Sk.goldInk)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            m.Text(g.title, key: const Key('greet-title'), textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 22, height: 1.25, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(height: 8),
            m.Text(g.text, key: const Key('greet-text'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, height: 1.45, color: sk.muted)),
            if (has) ...[
              const SizedBox(height: 14),
              Row(children: [
                fact(inn ? Icons.schedule_rounded : Icons.task_alt_rounded, inn ? w3('Marked at', 'वेळ', 'समय') : w3('Done today', 'आज पूर्ण', 'आज पूरा'), inn ? widget.time : '${(wn['done'] as num? ?? 0).toInt()}'),
                const SizedBox(width: 9),
                fact(Icons.assignment_outlined, w3('Work left', 'बाकी काम', 'बाक़ी काम'), '$left'),
              ]),
            ],
            if (!inn) ...[
              const SizedBox(height: 14),
              _btn('greet-call', w3('Call home', 'घरी call करा', 'घर call करें'), () => unawaited(AppLock.whileOutside(() => launchUrl(Uri.parse('tel:')))), soft: true, icon: Icons.call_rounded),
            ],
            const SizedBox(height: 10),
            _btn('att-ok', inn ? w3('Let us begin', 'चला, सुरू करूया', 'चलिए, शुरू करें') : w3('See you', 'पुन्हा भेटू', 'फिर मिलेंगे'), () => Navigator.of(context).pop()),
          ]),
        ),
      ]),
    );
    return Scaffold(
      key: const Key('att-ok-page'),
      body: Container(
        decoration: const BoxDecoration(gradient: _navy),
        child: CustomPaint(
          painter: CrestLines(eddy: const Offset(300, 90), ring: 220, color: const Color(0x2EE6B94E), depth: 1),
          child: SafeArea(
          child: LayoutBuilder(
            builder: (_, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: AnimatedBuilder(animation: _c, child: card, builder: (_, ch) => Opacity(opacity: Curves.easeOut.transform((_c.value * 2).clamp(0, 1)), child: Transform.translate(offset: Offset(0, 60 * (1 - Curves.easeOutBack.transform(_c.value))), child: Transform.scale(scale: .9 + .1 * Curves.easeOutBack.transform(_c.value), child: ch)))),
                  ),
                ),
              ),
            ),
          ),
        )),
      ),
    );
  }
}

Widget _x(VoidCallback go, {Key key = const Key('cheer-x')}) => GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: go,
      child: Container(width: 44, height: 44, alignment: Alignment.center, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x700A1330)), child: Icon(Icons.close_rounded, size: 21, color: Colors.white, semanticLabel: w3('Close', 'बंद करा', 'बंद करें'))),
    );

/* ───────── what comes by itself over Home ───────── */
final _shown = <String>{};
bool _busy = false;

/// His birthday (once a day), then the messages he has not seen, then the thanks he got. [free]: Home is still on top and nothing of an IN / OUT is going on.
Future<void> cheerPops(BuildContext context, HrAsk ask, {required bool Function() free}) async {
  if (_busy || !Cheer.i.on) return;
  _busy = true;
  try {
    final b = Cheer.i.bday, day = _s(Cheer.i.j['today']);
    if (b != null && b['today'] == true && _shown.add('b$day${Cheer.i.j['first']}') && free() && context.mounted) {
      final t = await AttendKit.kit.readText('cheer_bday').catchError((_) => null);
      if (t != '$day${Cheer.i.j['first']}' && free() && context.mounted) {
        unawaited(AttendKit.kit.writeText('cheer_bday', '$day${Cheer.i.j['first']}').catchError((_) {}));
        unawaited(LionSound.play('bday'));
        await Navigator.of(context).push(hrRoute<void>(BdayScreen(ask: ask)));
      }
    }
    // (3.272.0 – his words: "md sir ne jr wish kel … tyanche wish ek wegle style madhe user la disel") the wish of a person HR chose: over the whole screen, each once
    final vip = [for (final w in _l(b?['wishes'])) if (w['vip'] == true) w];
    if (vip.isNotEmpty) {
      final had = (await AttendKit.kit.readText('cheer_vip').catchError((_) => null) ?? '').split(',').toSet();
      for (final w in vip.where((w) => !had.contains('${w['id']}')).toList()) {
        if (!free() || !context.mounted) return;
        had.add('${w['id']}');
        unawaited(AttendKit.kit.writeText('cheer_vip', had.where((x) => x.isNotEmpty).toList().reversed.take(40).join(',')).catchError((_) {}));
        unawaited(LionSound.play('bday'));
        await Navigator.of(context).push(hrRoute<void>(VipWishScreen(ask: ask, w: w)));
      }
    }
    for (final p in Cheer.i.posts) {
      if (!free() || !context.mounted) return;
      final like = await showGeneralDialog<bool>(context: context, barrierColor: const Color(0xB00A1330), barrierDismissible: false, transitionDuration: const Duration(milliseconds: 340), transitionBuilder: (c, a, _, ch) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .88, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: ch)), pageBuilder: (_, __, ___) => HrLook(child: PostPop(p)));
      Cheer.i.drop('posts', p['id']);
      unawaited(ask({'action': 'postSeen', 'id': p['id'], if (like == true) 'like': true}).then((_) {}, onError: (_) {}));
    }
    final th = Cheer.i.thanks;
    if (th.isNotEmpty && free() && context.mounted) {
      Cheer.i.set('thanks', const []);
      final one = th.first;
      donePop(context, '${_s(one['by'])} ${w3('thanked you', 'यांनी धन्यवाद दिले', 'ने धन्यवाद कहा')}', detail: _s(one['text']), stay: const Duration(milliseconds: 4200));
      unawaited(ask({'action': 'thanksSeen', 'ids': [for (final x in th) x['id']]}).then((_) {}, onError: (_) {}));
    }
  } finally {
    _busy = false;
  }
}

/// A message to everybody / the thanks of a birthday.
class PostPop extends StatelessWidget {
  const PostPop(this.p, {super.key, this.look = false});
  final Map p;

  /// only to see how it will look (before it is sent)
  final bool look;
  @override
  Widget build(BuildContext context) {
    final thanks = p['kind'] == 'thanks', title = _s(p['title']), text = _s(p['text']), pic = _s(p['pic']), bytes = p['bytes'];
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Material(
            key: const Key('post-pop'),
            color: sk.card,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Stack(children: [
                    if (bytes is Uint8List || pic.isNotEmpty)
                      ConstrainedBox(constraints: const BoxConstraints(maxHeight: 360, minHeight: 160), child: bytes is Uint8List ? Image.memory(bytes, fit: BoxFit.cover) : _net(pic))
                    else
                      SizedBox(height: 190, child: Stack(fit: StackFit.expand, children: [Scene(thanks || p['topic'] == 'wish' ? 'cake' : p['topic'] == 'win' ? 'bridge' : 'road'), if (thanks || p['topic'] != 'news') const Fireworks(rounds: 3)])),
                    Positioned(right: 10, top: 10, child: _x(() => Navigator.of(context).pop(false), key: const Key('post-x'))),
                  ]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        hrFace(_s(p['by']), '', size: 44, radius: 22),
                        const SizedBox(width: 11),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(_s(p['by']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink)), if (_s(p['role']).isNotEmpty) m.Text(_s(p['role']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted))])),
                      ]),
                      if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: m.Text(thanks ? w3('Thank you!', 'धन्यवाद!', 'धन्यवाद!') : title, style: TextStyle(fontSize: 21, height: 1.25, fontWeight: FontWeight.w700, color: sk.ink))),
                      if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: m.Text(text, style: TextStyle(fontSize: 15, height: 1.45, color: sk.muted))),
                      const SizedBox(height: 18),
                      Row(children: [
                        if (!thanks && !look) ...[Expanded(child: _btn('post-like', w3('Congratulate', 'अभिनंदन', 'बधाई'), () => Navigator.of(context).pop(true), soft: true, icon: Icons.thumb_up_rounded)), const SizedBox(width: 10)],
                        Expanded(child: _btn('post-close', w3('Close', 'बंद करा', 'बंद करें'), () => Navigator.of(context).pop(false))),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ───────── his own birthday ───────── */
class BdayScreen extends StatefulWidget {
  const BdayScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<BdayScreen> createState() => _BdayScreenState();
}

class _BdayScreenState extends State<BdayScreen> {
  bool see = false; // "See The Wishes" pressed
  Map me = const {};
  @override
  void initState() {
    super.initState();
    unawaited(Cheer.i.load(widget.ask, now: true));
    unawaited(widget.ask({'action': 'cheerBdays'}).then((r) {
      final x = _l(r['rows']).where((x) => x['me'] == true).firstOrNull;
      if (mounted && x != null) setState(() => me = x);
    }, onError: (_) {})); // (an HR server of before: his first letters)
  }

  Future<void> _thank(Map w) async {
    final t = await _write(context, w3('Thank ${_first(_s(w['by']))}', '${_first(_s(w['by']))} यांना धन्यवाद', '${_first(_s(w['by']))} को धन्यवाद'), [w3('Thank you so much!', 'खूप खूप धन्यवाद!', 'बहुत बहुत धन्यवाद!'), w3('Your wish made my day.', 'तुमच्या शुभेच्छांनी दिवस छान झाला.', 'आपकी शुभकामना से दिन बन गया।')]);
    if (t == null || !mounted) return;
    try {
      await widget.ask({'action': 'wishThank', 'id': w['id'], 'text': t});
      if (mounted) donePop(context, w3('Sent', 'पाठवले', 'भेजा'));
      await Cheer.i.load(widget.ask, now: true);
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Cheer.i,
        builder: (context, _) {
          LangScope.of(context);
          final b = Cheer.i.bday, wishes = _l(b?['wishes']), site = '${SessionScope.read(context).site?.company ?? ''}'.trim(), co = site.isEmpty ? '' : bdayFirst(site), first = _s(Cheer.i.j['first']), all = b?['all_thanked'] == true;
          return Scaffold(
            backgroundColor: const Color(0xFF0A1330),
            body: Stack(fit: StackFit.expand, children: [
              const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.4), radius: 1.1, colors: [Color(0xFF1F3A8C), Color(0xFF0A1330)]))),
              Party(run: !Mo.still(context), seed: 1),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: ListView(key: const Key('bday-page'), padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
                      Align(alignment: Alignment.centerRight, child: _x(() => Navigator.of(context).pop(), key: const Key('bday-x'))),
                      // (3.270.0 – his approved picture 31) his photo, the words, who wished him
                      Center(child: bdayFace(me.isEmpty ? {'name': first} : me, math.min(MediaQuery.sizeOf(context).height * .26, 230))),
                      const SizedBox(height: 26),
                      bdayHead('Happy Birthday,', '$first!', Colors.white, math.min(MediaQuery.sizeOf(context).width * .098, 44), key: const Key('bday-title')),
                      const SizedBox(height: 14),
                      m.Text('Wishing you and your family good health, happiness and success in the year ahead.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 15.5, height: 1.5, color: Color(0xFFD4DEF8))),
                      const SizedBox(height: 10),
                      m.Text(co.isEmpty ? 'With warm wishes from all of us' : 'With warm wishes from all of $co', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Color(0xFFF1D27A))),
                      const SizedBox(height: 22),
                      if (b != null && wishes.isEmpty) m.Text('Your wishes will appear here.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Color(0xFFAEBBDD))),
                      if (wishes.isNotEmpty && !see) ...[
                        Center(
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            SizedBox(width: 40.0 + 24 * (math.min(wishes.length, 4) - 1), height: 40, child: Stack(children: [for (final (i, w) in wishes.take(4).indexed) Positioned(left: i * 24, child: rkFace(_s(w['by']), _s(w['photo']), size: 40))])),
                            const SizedBox(width: 12),
                            m.Text(wishes.length == 1 ? '1 wish for you' : '${wishes.length} wishes for you', key: const Key('bday-n'), style: const TextStyle(fontSize: 15, color: Colors.white)),
                          ]),
                        ),
                        const SizedBox(height: 26),
                        _btn('bday-see', 'See The Wishes', () => setState(() => see = true), gold: true),
                      ],
                      if (!see) Center(child: TextButton(key: const Key('bday-close'), onPressed: () => Navigator.of(context).pop(), child: m.Text(w3('Close', 'बंद करा', 'बंद करें'), style: const TextStyle(fontSize: 14.5, color: Color(0xFFAEBBDD))))),
                      if (wishes.isNotEmpty && see) ...[
                        m.Text(w3('${wishes.length} wished you', '${wishes.length} जणांनी शुभेच्छा दिल्या', '${wishes.length} लोगों ने शुभकामनाएँ दीं'), key: const Key('bday-n'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                        const SizedBox(height: 4),
                        for (final w in wishes) w['vip'] == true ? _vip(w) : _wish(w),
                        const SizedBox(height: 16),
                        if (!all) _btn('bday-all', w3('Thank everyone', 'सगळ्यांना धन्यवाद', 'सबको धन्यवाद'), () async {
                          await Navigator.of(context).push(hrRoute<void>(_Compose(ask: widget.ask, thanks: true)));
                          if (context.mounted) unawaited(Cheer.i.load(widget.ask, now: true));
                        }, gold: true),
                        const SizedBox(height: 8),
                        m.Text(all ? w3('Your thanks went to everybody.', 'तुमचे धन्यवाद सगळ्यांना गेले.', 'आपका धन्यवाद सबको गया।') : w3('Open today and tomorrow only.', 'फक्त वाढदिवसाला आणि दुसऱ्या दिवशी सुरू असते.', 'केवल जन्मदिन और अगले दिन खुला रहता है।'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: Color(0xFFB9C8F0))),
                      ],
                    ]),
                  ),
                ),
              ),
            ]),
          );
        },
      );

  /// the wish of a person HR chose: gold, large, before the others
  Widget _vip(Map w) => Padding(
        key: Key('vip-${w['id']}'),
        padding: const EdgeInsets.only(top: 12),
        child: VipCard(w: w, onThank: w['thanked'] == true ? null : () => _thank(w)),
      );

  Widget _wish(Map w) {
    final card = _s(w['card']), pic = _s(w['pic']), text = _s(w['text']);
    return Container(
      key: Key('wish-${w['id']}'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0x1AFFFFFF), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0x2EFFFFFF))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          hrFace(_s(w['by']), _s(w['photo']), size: 42, radius: 21),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(_s(w['by']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)), m.Text(_s(w['designation']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Color(0xFFB9C8F0)))])),
          w['thanked'] == true
              ? Icon(Icons.done_all_rounded, color: const Color(0xFFF1D27A), semanticLabel: w3('Thanked', 'धन्यवाद दिले', 'धन्यवाद कहा'))
              : TextButton(key: Key('wish-thank-${w['id']}'), style: TextButton.styleFrom(foregroundColor: const Color(0xFFF1D27A), minimumSize: const Size(44, 44)), onPressed: () => _thank(w), child: m.Text(w3('Say thanks', 'धन्यवाद म्हणा', 'धन्यवाद कहें'), style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
        if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 9), child: m.Text(text, style: const TextStyle(fontSize: 14.5, height: 1.45, color: Colors.white))),
        if (pic.isNotEmpty || card.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(height: 170, child: pic.isNotEmpty ? _net(pic) : WishCard(card)))),
      ]),
    );
  }
}

/// A wish of the Managing Director, a director … (chosen in HR → Greetings): a gold card, his photo, his words large. English.
class VipCard extends StatelessWidget {
  const VipCard({super.key, required this.w, this.onThank, this.big = false});
  final Map w;
  final VoidCallback? onThank;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final pic = _s(w['pic']), text = _s(w['text']);
    const ink = Color(0xFF241A02);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF3CF), Color(0xFFB9852A), Color(0xFFFCE9B4), Color(0xFF9A6C1C)]), borderRadius: BorderRadius.circular(26), boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 26, offset: Offset(0, 12))]),
      child: Container(
        padding: EdgeInsets.fromLTRB(DS.s5, big ? DS.s8 : DS.s5, DS.s5, DS.s5),
        decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFFBF0), Color(0xFFF8E7BB)]), borderRadius: BorderRadius.circular(24)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          bdayFace({'name': w['by'], 'photo': w['photo']}, big ? 128 : 84),
          const SizedBox(height: DS.s4),
          if (text.isNotEmpty) m.Text('\u201C$text\u201D', textAlign: TextAlign.center, style: royal(big ? 23 : 18, ink).copyWith(height: 1.35, fontWeight: FontWeight.w700)),
          if (pic.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s4), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(height: big ? 220 : 170, width: double.infinity, child: _net(pic)))),
          const SizedBox(height: DS.s4),
          Container(width: 54, height: 2, color: const Color(0xFFB9852A)),
          const SizedBox(height: DS.s3),
          m.Text(_s(w['by']), textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
          if (_s(w['designation']).isNotEmpty) m.Text(_s(w['designation']), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF6B5010))),
          const SizedBox(height: DS.s4),
          onThank == null
              ? const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.done_all_rounded, size: 19, color: Color(0xFF7A5205)), SizedBox(width: 6), m.Text('Thanked', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF7A5205)))])
              : FilledButton(key: Key('vip-thank-${w['id']}'), onPressed: onThank, style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16296B), foregroundColor: const Color(0xFFF6DD93), minimumSize: const Size(150, 46), shape: const StadiumBorder()), child: const m.Text('Say Thank You', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
        ]),
      ),
    );
  }
}

class VipWishScreen extends StatefulWidget {
  const VipWishScreen({super.key, required this.ask, required this.w});
  final HrAsk ask;
  final Map w;
  @override
  State<VipWishScreen> createState() => _VipWishScreenState();
}

class _VipWishScreenState extends State<VipWishScreen> {
  late Map w = widget.w;
  Future<void> _thank() async {
    final n = _first(_s(w['by'])), t = await _write(context, 'Thank $n', ['Thank you so much!', 'Your wish made my day.']);
    if (t == null || !mounted) return;
    try {
      await widget.ask({'action': 'wishThank', 'id': w['id'], 'text': t});
      if (!mounted) return;
      setState(() => w = {...w, 'thanked': true});
      donePop(context, w3('Sent', 'पाठवले', 'भेजा'));
      unawaited(Cheer.i.load(widget.ask, now: true));
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        key: const Key('vip-page'),
        backgroundColor: const Color(0xFF0A1330),
        body: Stack(fit: StackFit.expand, children: [
          const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.4), radius: 1.1, colors: [Color(0xFF1F3A8C), Color(0xFF0A1330)]))),
          Party(run: !Mo.still(context), seed: 2),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(DS.s5, 64, DS.s5, DS.s6),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    m.Text('A Special Birthday Wish', textAlign: TextAlign.center, style: royal(25, const Color(0xFFF1D27A))),
                    const SizedBox(height: DS.s5),
                    VipCard(w: w, big: true, onThank: w['thanked'] == true ? null : _thank),
                  ]),
                ),
              ),
            ),
          ),
          Positioned(right: DS.s4, top: MediaQuery.paddingOf(context).top + DS.s2, child: _x(() => Navigator.of(context).pop(), key: const Key('vip-x'))),
        ]),
      );
}

class WishCardArt extends StatelessWidget {
  const WishCardArt({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(child: CustomPaint(painter: _CakeOnly(), size: Size.infinite));
}

class _CakeOnly extends CustomPainter {
  const _CakeOnly();
  @override
  void paint(Canvas c, Size s) => paintCake(c, Offset(s.width / 2, s.height * .46), s.height / 150);
  @override
  bool shouldRepaint(_CakeOnly o) => false;
}

/// A few words: typed, or one of the ready ones.
Future<String?> _write(BuildContext context, String title, List<String> ready) {
  final c = TextEditingController(text: ready.first);
  return showSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: sk.card,
    showDragHandle: true,
    builder: (x) => Padding(
      padding: EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s4 + MediaQuery.viewInsetsOf(x).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        m.Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: sk.ink)),
        const SizedBox(height: DS.s3),
        TextField(key: const Key('thank-box'), controller: c, minLines: 2, maxLines: 5, maxLength: 500, decoration: InputDecoration(filled: true, fillColor: sk.blank, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        Wrap(spacing: 8, children: [for (final r in ready) ActionChip(label: m.Text(r), onPressed: () => c.text = r)]),
        const SizedBox(height: DS.s3),
        _btn('thank-send', w3('Send', 'पाठवा', 'भेजें'), () => Navigator.of(x).pop(c.text.trim().isEmpty ? ready.first : c.text.trim()), icon: Icons.send_rounded),
      ]),
    ),
  );
}

/* ───────── whose birthday it is ───────── */
class BdaysScreen extends StatefulWidget {
  const BdaysScreen({super.key, required this.ask, this.lead});

  /// (3.269.0) it stands in My team › Birthdays: that page's parts, over the list; then every site's, his own or a chosen one's
  final Widget? lead;
  final HrAsk ask;
  @override
  State<BdaysScreen> createState() => _BdaysScreenState();
}

class _BdaysScreenState extends State<BdaysScreen> {
  bool got = false;
  String site = ''; // '' = every site
  @override
  void initState() {
    super.initState();
    unawaited(Cheer.i.load(widget.ask, now: true).then((_) {
      if (mounted) setState(() => got = true);
    }));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Cheer.i,
        builder: (context, _) {
          LangScope.of(context);
          final all = Cheer.i.near, near = [for (final x in all) if (site.isEmpty || _s(x['site']) == site) x], today = [for (final x in Cheer.i.today) if (site.isEmpty || _s(x['site']) == site) x], next = [for (final x in near) if (x['in'] != 0) x];
          final here = hrSite(SessionScope.read(context))?.code ?? '', codes = {for (final x in all) if (_s(x['site']).isNotEmpty) _s(x['site']): _s(x['site_name']).isEmpty ? _s(x['site']) : _s(x['site_name'])};
          Widget chip(String key, String text, bool on, VoidCallback go) => Padding(
                padding: const EdgeInsets.only(right: DS.s2),
                child: GestureDetector(
                  key: Key(key),
                  behavior: HitTestBehavior.opaque,
                  onTap: go,
                  child: Container(constraints: const BoxConstraints(minHeight: 40), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: DS.s4), decoration: BoxDecoration(gradient: on ? _navy : null, color: on ? null : sk.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: on ? Colors.transparent : (sk.cardLine ?? sk.line))), child: m.Text(text, maxLines: 1, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: on ? const Color(0xFFF1D27A) : sk.ink))),
                ),
              );
          return Scaffold(
            backgroundColor: sk.bg,
            appBar: hrHead(context, sky: Sk.goldFill, title: widget.lead != null ? 'My team' : 'Birthdays', mr: widget.lead != null ? 'माझी टीम' : 'वाढदिवस', height: 64),
            body: RefreshIndicator(
              onRefresh: () => Cheer.i.load(widget.ask, now: true),
              child: ListView(key: const Key('bdays-page'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s8), children: [
                if (widget.lead != null) ...[
                  Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: widget.lead!),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: DS.s3),
                    child: Row(children: [
                      chip('bdays-all', w3('All sites', 'सगळ्या sites', 'सभी sites'), site.isEmpty, () => setState(() => site = '')),
                      if (here.isNotEmpty) chip('bdays-my', w3('My site', 'माझी site', 'मेरी site'), site == here, () => setState(() => site = here)),
                      for (final e in codes.entries) if (e.key != here) chip('bdays-s-${e.key}', e.value, site == e.key, () => setState(() => site = e.key)),
                    ]),
                  ),
                ],
                if (Cheer.i.bday != null) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: _btn('bdays-mine', w3('Your birthday wishes', 'तुमच्या शुभेच्छा', 'आपकी शुभकामनाएँ'), () => Navigator.of(context).push(hrRoute<void>(BdayScreen(ask: widget.ask))), gold: true, icon: Icons.cake_rounded)),
                if (!got && near.isEmpty) const SkeletonList(tiles: 0, rows: 4),
                for (final p in today)
                  Container(
                    margin: const EdgeInsets.only(bottom: DS.s3),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(gradient: _navy, borderRadius: BorderRadius.circular(22)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        hrFace(_s(p['name']), _s(p['photo']), size: 58, radius: 29),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(w3('Today', 'आज', 'आज'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFF1D27A))), m.Text(_s(p['name']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)), m.Text([_s(p['designation']), _s(p['site_name']).isEmpty ? _s(p['site']) : _s(p['site_name'])].where((x) => x.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 13, color: Color(0xFFC6D3F5)))])),
                      ]),
                      const SizedBox(height: 14),
                      p['wished'] == true
                          ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.done_all_rounded, size: 19, color: Color(0xFFF1D27A)), const SizedBox(width: 7), m.Text(w3('Your wish is sent', 'तुमच्या शुभेच्छा गेल्या', 'आपकी शुभकामना गई'), key: Key('wished-${p['id']}'), style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFFF1D27A)))])
                          : _btn('wish-to-${p['id']}', w3('Send a wish', 'शुभेच्छा द्या', 'शुभकामना दें'), () => Navigator.of(context).push(hrRoute<void>(WishScreen(ask: widget.ask, who: p))), gold: true, icon: Icons.celebration_rounded),
                    ]),
                  ),
                if (got && near.isEmpty) InfoLine(w3('No birthday today or in the next 7 days.', 'आज किंवा पुढच्या 7 दिवसांत वाढदिवस नाही.', 'आज या अगले 7 दिनों में जन्मदिन नहीं।'), help: false),
                if (next.isNotEmpty) ...[
                  Padding(padding: const EdgeInsets.fromLTRB(4, DS.s2, 4, DS.s2), child: m.Text(w3('Next 7 days', 'पुढचे 7 दिवस', 'अगले 7 दिन'), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink))),
                  Container(
                    decoration: sk.box(radius: 20),
                    child: Column(children: [
                      for (final (i, p) in next.indexed) ...[
                        if (i > 0) Divider(height: 1, indent: 70, color: sk.hair),
                        Padding(padding: const EdgeInsets.all(12), child: Row(children: [hrFace(_s(p['name']), _s(p['photo']), size: 44, radius: 22), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(_s(p['name']), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)), m.Text([_s(p['designation']), _s(p['site_name']).isEmpty ? _s(p['site']) : _s(p['site_name'])].where((x) => x.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted))])), m.Text(p['in'] == 1 ? w3('Tomorrow', 'उद्या', 'कल') : dayName(_s(p['day'])), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: sk.link))])),
                      ],
                    ]),
                  ),
                ],
              ]),
            ),
          );
        },
      );
}

/// One picture of his own (a photo, or a GIF as it is) – sent to HR's store when chosen.
class _Pic extends ChangeNotifier {
  _Pic(this.ask);
  final HrAsk ask;
  Uint8List? bytes;
  String path = '';
  bool busy = false;
  Future<void> pick(BuildContext context) async {
    final s = SessionScope.read(context);
    final l = await pickAttFiles('gallery', 1);
    if (l.isEmpty) return;
    var b = l.first.bytes;
    final gif = b.length > 6 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46 && b.length < 4 << 20;
    busy = true;
    notifyListeners();
    try {
      if (!gif) b = await workJpg(b);
      final u = await ask({'action': 'cheerFileUrl', 'gif': gif});
      await s.api.hrFile(_s(u['url']), b, gif ? 'image/gif' : 'image/jpeg');
      bytes = b;
      path = _s(u['path']);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void clear() {
    bytes = null;
    path = '';
    notifyListeners();
  }
}

Widget _picBox(BuildContext context, _Pic p, {double h = 190}) => ListenableBuilder(
      listenable: p,
      builder: (_, __) => p.bytes == null
          ? OutlinedButton.icon(
              key: const Key('cheer-pic'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), foregroundColor: sk.link, side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: p.busy ? null : () => p.pick(context).catchError((Object e) { if (context.mounted) toast(context, errText(e), bad: true); }),
              icon: p.busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_photo_alternate_outlined),
              label: m.Text(w3('Your own photo or GIF', 'स्वतःचा photo किंवा GIF', 'अपना photo या GIF')),
            )
          : ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: h, child: Stack(fit: StackFit.expand, children: [Image.memory(p.bytes!, fit: BoxFit.cover), Positioned(right: 8, top: 8, child: _x(p.clear, key: const Key('cheer-pic-x')))]))),
    );

class WishScreen extends StatefulWidget {
  const WishScreen({super.key, required this.ask, required this.who, this.sent});
  final HrAsk ask;
  final Map who;

  /// the wish went
  final VoidCallback? sent;
  @override
  State<WishScreen> createState() => _WishScreenState();
}

class _WishScreenState extends State<WishScreen> {
  late final c = TextEditingController(text: w3('Many happy returns of the day!', 'वाढदिवसाच्या खूप खूप शुभेच्छा!', 'जन्मदिन की बहुत बहुत शुभकामनाएँ!'));
  late final pic = _Pic(widget.ask);
  String card = 'gfire';
  bool busy = false;
  @override
  void dispose() {
    c.dispose();
    pic.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (busy || pic.busy) return;
    setState(() => busy = true);
    try {
      await widget.ask({'action': 'wishSend', 'to': widget.who['id'], 'card': pic.path.isEmpty ? card : '', 'text': c.text.trim(), 'pic': pic.path});
      widget.sent?.call();
      Cheer.i.set('near', [for (final x in Cheer.i.near) x['id'] == widget.who['id'] ? {...x, 'wished': true} : x]);
      if (!mounted) return;
      donePop(context, w3('Your wish is sent', 'तुमच्या शुभेच्छा गेल्या', 'आपकी शुभकामना गई'));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, errText(e), bad: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final n = _first(_s(widget.who['name']));
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: Sk.goldFill, title: w3('A wish for $n', '$n यांना शुभेच्छा', '$n को शुभकामना'), height: 64),
      body: ListView(key: const Key('wish-page'), padding: EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s6 + MediaQuery.paddingOf(context).bottom), children: [
        ListenableBuilder(
          listenable: pic,
          builder: (_, __) => pic.bytes != null
              ? const SizedBox.shrink()
              : LayoutBuilder(
                  builder: (_, b) => GridView.count(
                    crossAxisCount: b.maxWidth > 560 ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.35,
                    children: [
                      for (final k in const ['gfire', 'gcake', 'gballoon', 'gconfetti', 'fire', 'cake', 'party', 'star'])
                        GestureDetector(
                          key: Key('card-$k'),
                          onTap: () => setState(() => card = k),
                          child: Container(
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: card == k ? const Color(0xFFDDAD40) : Colors.transparent, width: 3)),
                            padding: const EdgeInsets.all(2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Stack(fit: StackFit.expand, children: [
                                WishCard(k, play: card == k),
                                if (k.startsWith('g')) Positioned(left: 8, top: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: const Color(0x8C0A1330), borderRadius: BorderRadius.circular(8)), child: const m.Text('GIF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)))),
                                if (card == k) const Positioned(right: 8, top: 8, child: CircleAvatar(radius: 12, backgroundColor: Color(0xFFDDAD40), child: Icon(Icons.check_rounded, size: 16, color: Sk.goldInk))),
                              ]),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: DS.s3),
        _picBox(context, pic),
        const SizedBox(height: DS.s3),
        TextField(key: const Key('wish-box'), controller: c, minLines: 3, maxLines: 6, maxLength: 500, decoration: InputDecoration(filled: true, fillColor: sk.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: sk.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: sk.line)))),
        Wrap(spacing: 8, children: [for (final t in [w3('Keep smiling always!', 'असाच हसत राहा!', 'ऐसे ही मुस्कुराते रहें!'), w3('When is the treat?', 'Treat कधी?', 'Treat कब?')]) ActionChip(label: m.Text(t), onPressed: () => c.text = '${c.text.trim()} $t'.trim())]),
        const SizedBox(height: DS.s4),
        _btn('wish-send', w3('Send', 'पाठवा', 'भेजें'), _send, icon: Icons.send_rounded, busy: busy),
      ]),
    );
  }
}

/* ───────── a message to everybody / the thanks to all ───────── */
class _Compose extends StatefulWidget {
  const _Compose({required this.ask, this.thanks = false, this.sites = const [], this.depts = const []});
  final HrAsk ask;
  final bool thanks;
  final List<Map> sites, depts;
  @override
  State<_Compose> createState() => _ComposeState();
}

class _ComposeState extends State<_Compose> {
  final t = TextEditingController(), c = TextEditingController();
  late final pic = _Pic(widget.ask);
  String topic = 'win';
  final sites = <String>{}, depts = <String>{};
  DateTime? at;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    if (widget.thanks) c.text = w3('Thank you everybody for your wishes!', 'शुभेच्छांबद्दल सगळ्यांचे मनापासून धन्यवाद!', 'शुभकामनाओं के लिए सभी का धन्यवाद!');
  }

  @override
  void dispose() {
    t.dispose();
    c.dispose();
    pic.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (busy || pic.busy || (t.text.trim().isEmpty && c.text.trim().isEmpty && pic.path.isEmpty)) return;
    if (!widget.thanks) {
      final to = sites.isEmpty ? w3('everybody at all sites', 'सगळ्या site वरील सगळे', 'सभी site के सब लोग') : [for (final z in widget.sites) if (sites.contains(_s(z['code']))) _s(z['name'])].join(', ');
      if (!await ask(context, w3('Send this message?', 'हा संदेश पाठवायचा?', 'यह संदेश भेजें?'), '${w3('It is shown once on the app of', 'तो यांच्या app वर एकदा दिसेल:', 'यह इनके app पर एक बार दिखेगा:')} $to.', yes: w3('Send', 'पाठवा', 'भेजें'))) return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      await widget.ask(widget.thanks ? {'action': 'thanksAll', 'text': c.text.trim(), 'pic': pic.path} : {'action': 'postSave', 'topic': topic, 'title': t.text.trim(), 'text': c.text.trim(), 'pic': pic.path, 'sites': sites.isEmpty ? ['*'] : sites.toList(), 'depts': depts.toList(), if (at != null) 'at': at!.toUtc().toIso8601String()});
      if (!mounted) return;
      donePop(context, w3('Sent', 'पाठवले', 'भेजा'));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, errText(e), bad: true);
      }
    }
  }

  Future<void> _when() async {
    final now = DateTime.now(), d = await showDatePicker(context: context, initialDate: at ?? now, firstDate: now, lastDate: now.add(const Duration(days: 59)));
    if (d == null || !mounted) return;
    final h = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(at ?? now.add(const Duration(hours: 1))));
    if (h != null && mounted) setState(() => at = DateTime(d.year, d.month, d.day, h.hour, h.minute));
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    InputDecoration box(String hint) => InputDecoration(hintText: hint, filled: true, fillColor: sk.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: sk.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: sk.line)));
    Widget chip(String key, String label, bool on, VoidCallback go) => ChoiceChip(key: Key(key), label: m.Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: on ? sk.onAccent : sk.ink)), selected: on, showCheckmark: false, selectedColor: sk.accent, backgroundColor: sk.card, side: BorderSide(color: on ? sk.accent : sk.line), shape: const StadiumBorder(), onSelected: (_) => setState(go));
    Widget head(String x) => Padding(padding: const EdgeInsets.fromLTRB(2, DS.s4, 2, DS.s2), child: m.Text(x, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)));
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: Sk.goldFill, title: widget.thanks ? w3('Thank everyone', 'सगळ्यांना धन्यवाद', 'सबको धन्यवाद') : w3('New message', 'नवीन संदेश', 'नया संदेश'), height: 64),
      body: ListView(key: const Key('post-new'), padding: EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s6 + MediaQuery.paddingOf(context).bottom), children: [
        if (!widget.thanks) ...[
          Wrap(spacing: 8, runSpacing: 8, children: [chip('topic-win', w3('Success', 'यश', 'सफलता'), topic == 'win', () => topic = 'win'), chip('topic-news', w3('Notice', 'सूचना', 'सूचना'), topic == 'news', () => topic = 'news'), chip('topic-wish', w3('Wishes', 'शुभेच्छा', 'शुभकामना'), topic == 'wish', () => topic = 'wish')]),
          const SizedBox(height: DS.s3),
        ],
        _picBox(context, pic, h: 210),
        const SizedBox(height: DS.s3),
        if (!widget.thanks) ...[TextField(key: const Key('post-title'), controller: t, maxLength: 120, style: const TextStyle(fontWeight: FontWeight.w600), decoration: box(w3('Title', 'शीर्षक', 'शीर्षक'))), const SizedBox(height: DS.s1)],
        TextField(key: const Key('post-text'), controller: c, minLines: 3, maxLines: 10, maxLength: 2000, decoration: box(w3('Message', 'मजकूर', 'संदेश'))),
        if (!widget.thanks) ...[
          head(w3('To whom', 'कोणाला', 'किसको')),
          Wrap(spacing: 8, runSpacing: 8, children: [chip('to-all', w3('All sites', 'सगळ्या site', 'सभी site'), sites.isEmpty, sites.clear), for (final z in widget.sites) chip('to-${z['code']}', _s(z['name']), sites.contains(_s(z['code'])), () => sites.contains(_s(z['code'])) ? sites.remove(_s(z['code'])) : sites.add(_s(z['code'])))]),
          if (widget.depts.length > 1) ...[
            head(w3('Department', 'विभाग', 'विभाग')),
            Wrap(spacing: 8, runSpacing: 8, children: [chip('dep-all', w3('All', 'सगळे', 'सभी'), depts.isEmpty, depts.clear), for (final z in widget.depts) chip('dep-${z['id']}', _s(z['name']), depts.contains(_s(z['id'])), () => depts.contains(_s(z['id'])) ? depts.remove(_s(z['id'])) : depts.add(_s(z['id'])))]),
          ],
          head(w3('When', 'कधी', 'कब')),
          Wrap(spacing: 8, runSpacing: 8, children: [chip('at-now', w3('Now', 'लगेच', 'अभी'), at == null, () => at = null), ChoiceChip(key: const Key('at-later'), label: m.Text(at == null ? w3('Choose a time', 'वेळ निवडा', 'समय चुनें') : '${at!.day}-${at!.month} · ${TimeOfDay.fromDateTime(at!).format(context)}', style: TextStyle(fontWeight: FontWeight.w600, color: at != null ? sk.onAccent : sk.ink)), selected: at != null, showCheckmark: false, selectedColor: sk.accent, backgroundColor: sk.card, side: BorderSide(color: sk.line), shape: const StadiumBorder(), onSelected: (_) => _when())]),
        ],
        const SizedBox(height: DS.s5),
        Row(children: [
          Expanded(
              child: _btn('post-look', w3('See how it looks', 'कसे दिसेल ते पाहा', 'कैसा दिखेगा देखें'), () {
            final s = SessionScope.read(context);
            showDialog<void>(context: context, barrierColor: const Color(0xB00A1330), builder: (_) => HrLook(child: PostPop({'kind': widget.thanks ? 'thanks' : 'md', 'topic': widget.thanks ? 'wish' : topic, 'by': s.name, 'title': widget.thanks ? 'x' : t.text.trim(), 'text': c.text.trim(), 'bytes': pic.bytes}, look: true)));
          }, soft: true)),
          const SizedBox(width: 10),
          Expanded(child: _btn('post-send', w3('Send', 'पाठवा', 'भेजें'), _send, gold: true, icon: Icons.send_rounded, busy: busy)),
        ]),
      ]),
    );
  }
}

class PostsScreen extends StatefulWidget {
  const PostsScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<PostsScreen> createState() => _PostsScreenState();
}

class _PostsScreenState extends State<PostsScreen> {
  Map? j;
  String err = '';
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'postList'});
      if (mounted) setState(() {
          j = r;
          err = '';
        });
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final l = _l(j?['posts']);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: Sk.goldFill, title: 'Message to everybody', mr: 'सगळ्यांना संदेश', height: 64),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(DS.s4), child: _btn('post-add', w3('New message', 'नवीन संदेश', 'नया संदेश'), j == null ? null : () async {
        await Navigator.of(context).push(hrRoute<void>(_Compose(ask: widget.ask, sites: _l(j?['sites']), depts: _l(j?['depts']))));
        if (mounted) await _load();
      }, icon: Icons.add_rounded))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('posts-page'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s6), children: [
          if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
          if (j == null && err.isEmpty) const SkeletonList(tiles: 0, rows: 4),
          if (j != null && l.isEmpty) InfoLine(w3('Nothing sent yet.', 'अजून काही पाठवले नाही.', 'अभी कुछ नहीं भेजा।'), help: false),
          for (final p in l)
            Container(
              key: Key('post-${p['id']}'),
              margin: const EdgeInsets.only(bottom: DS.s3),
              clipBehavior: Clip.antiAlias,
              decoration: sk.box(radius: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_s(p['pic']).isNotEmpty) SizedBox(height: 140, child: _net(_s(p['pic']))),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text(_s(p['title']).isEmpty ? _s(p['text']) : _s(p['title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink)),
                    const SizedBox(height: 10),
                    ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(minHeight: 9, value: (p['of'] as num? ?? 0) > 0 ? ((p['seen'] as num) / (p['of'] as num)).clamp(0, 1).toDouble() : 0, backgroundColor: sk.blank, color: const Color(0xFFDDAD40))),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: m.Text(p['waits'] == true ? w3('Scheduled', 'वेळ झाल्यावर जाईल', 'समय पर जाएगा') : w3('${p['seen']} of ${p['of']} saw it', '${p['of']} पैकी ${p['seen']} जणांनी पाहिले', '${p['of']} में से ${p['seen']} ने देखा'), style: TextStyle(fontSize: 13, color: sk.muted))),
                      if ((p['liked'] as num? ?? 0) > 0) ...[const Icon(Icons.thumb_up_rounded, size: 17, color: Color(0xFFC08E27)), const SizedBox(width: 5), m.Text('${p['liked']}', style: TextStyle(fontWeight: FontWeight.w600, color: sk.ink))],
                      IconButton(
                        key: Key('post-del-${p['id']}'),
                        tooltip: w3('Take away', 'काढा', 'हटाएँ'),
                        onPressed: () async {
                          if (!await ask(context, w3('Take this message away?', 'हा संदेश काढायचा?', 'यह संदेश हटाएँ?'), w3('Whoever has not seen it yet does not get it.', 'ज्यांनी अजून पाहिला नाही त्यांना तो दिसणार नाही.', 'जिन्होंने अभी नहीं देखा उन्हें नहीं दिखेगा।'), yes: w3('Take away', 'काढा', 'हटाएँ'), danger: true)) return;
                          try {
                            await widget.ask({'action': 'postRemove', 'id': p['id']});
                            await _load();
                          } catch (e) {
                            if (context.mounted) toast(context, errText(e), bad: true);
                          }
                        },
                        icon: Icon(Icons.delete_outline_rounded, color: sk.muted),
                      ),
                    ]),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}
