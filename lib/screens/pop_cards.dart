/* WHAT COMES IN OPENS AS A BIG CARD (3.267.0, 29-12-2026 – his words: "app open kel ki notification pop up … ekach veli jast astil tar ek mage ek slide"; "jyala action lagte tyala approve reject, information asel tr close"; "app band astana
 * notification yetey but app open kel ki pop up"; his approved pictures Final_1 and Final_9):
 *   · a chat (rcl-hr `chatPop`): who, what it is about, the message, a reply right there (words or voice); the leave it is about – decided right there by who may decide it
 *   · a request that waits for him (a notification of the one engine whose work is his): Approve · Reject · Ask – the same actions as on the Approvals page, the server's checks as there; what needs its own page (Smart Onboarding, a loan …): Review
 *   · a task: Open task · information: Close (read) / View details
 * Several: one behind another – a swipe brings the next. "View later", Back: everything stays unread where it is.
 * WHEN: over HR's Home / a page of its bar only ([free]) – never while a punch is being made or sent, never over a page he opened, never over the same chat. A notification opens so ONCE; one whose work still waits: again at an opening 6 hours later.
 * Nothing here is asked before Home is read; a fault: nothing is shown. */
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/api.dart' show ApiError;
import '../core/attend.dart' show AttendKit;
import '../core/chat_voice.dart';
import '../core/ds.dart';
import '../core/net.dart' show w3;
import '../core/notes.dart';
import '../core/session.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart' show Mo;
import '../ui/royal.dart';
import '../ui/royal_kit.dart';
import '../ui/scope.dart';
import '../ui/theme.dart' show royal;
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk, RegKind;
import 'hr_office.dart' show ApprovalsScreen, apKind, askRejectReason, papersOf;
import 'leave.dart' show leavePapersChip;
import 'messages.dart';
import 'my_tasks.dart' show MyTasksScreen;
import 'notes_screens.dart' show noteOpen, noteSign;
import 'req_talk.dart' show TalkView, askOf, askSendBack, talkOf;
import '../ui/tokens.dart';

String _s(Object? v) => '${v ?? ''}';
Map _m(Object? v) => v is Map ? v : const {};
List<Map> _l(Object? v) => [for (final x in (v as List? ?? const []).whereType<Map>()) x];

/// One card.
class PopItem {
  PopItem.chat(Map c) : kind = 'chat', chat = c, note = null;
  PopItem.note(NoteItem n, this.kind) : note = n, chat = null;

  /// chat · ask (a request with its row) · review (a request that has its own page) · task · info
  final String kind;
  final Map? chat;
  final NoteItem? note;

  /// the request of an 'ask' (or the leave a chat is about, when he may decide it) and where it came from: wf (a step of the Approval Workflow) · tl · tr (his team's) · fl (a punch from outside)
  Map? row;
  String src = '';
  String get id => chat != null ? 'c${chat!['id']}' : 'n${note!.id}';
}

/// the kinds decided on a card – anything else has its own page
const _direct = {'leave', 'regularize', 'outside_punch', 'overtime', 'compoff', 'extra_leave', 'special'};
const _notHere = {'chat', 'post', 'home', 'mark', 'bday'};

/// What decides the request [q] (its row and where it came from) – [how]: yes · no · ask (sent back with a question). The same actions as on the Approvals page.
Map<String, dynamic> decideBody(Map q, String src, String how, String note) => switch (src) {
      'wf' => {'action': 'wfDecide', 'kind': q['kind'], 'ref': q['ref'], if (how == 'ask') 'back': true else 'ok': how == 'yes', 'note': note},
      'fl' => {'action': 'flowDecide', 'id': q['ref'], if (how == 'ask') 'back': true else 'ok': how == 'yes', 'note': note},
      _ => {'action': 'teamLeaveDecide', 'id': q['id'], 'decision': how == 'ask' ? 'back' : how == 'yes' ? 'approved' : 'refused', 'note': note},
    };

/// The request a notification [id] is about, among the steps that wait for him ([steps] – rcl-hr `wfMine`): its row and where it is decided; null = it has its own page.
(Map, String)? stepOf(List<Map> steps, String id) {
  final r = steps.where((r) => _direct.contains(r['kind']) && id.isNotEmpty && (r['flow'] == true ? _s(r['ref']) == id : _s(r['run']) == id)).firstOrNull;
  return r == null ? null : (r, r['flow'] == true ? 'fl' : 'wf');
}

class PopCards {
  PopCards._();
  static bool _busy = false;
  static const _key = 'pop_seen', _again = Duration(hours: 6), _young = Duration(days: 3), _most = 8;

  /// what waits to be shown, asked now
  static Future<List<PopItem>> load(Session s, HrAsk ask) async {
    Future<T?> q<T>(Future<T> f) => f.then<T?>((v) => v).catchError((Object _) => null);
    Map seen = const {};
    try {
      seen = _m(jsonDecode(await AttendKit.kit.readText(_key) ?? '{}'));
    } catch (_) {/* (never written yet) */}
    final now = AttendKit.kit.now();
    final (chats, got) = await (Notes.i.shown('hr') ? q(chatPops(s, ask)) : Future<List<Map>?>.value(), q(Notes.i.list(filter: 'unread'))).wait;
    final out = <PopItem>[];
    for (final c in chats ?? const <Map>[]) {
      if (_s(seen['c${c['id']}']) == _s(c['at']) || c['id'] == ChatScreen.open || ChatScreen.opens.contains(c['id'])) continue;
      out.add(PopItem.chat(c));
    }
    final notes = <PopItem>[];
    for (final n in got == null || got.saved ? const <NoteItem>[] : got.rows) {
      final p = _s(n.route['p']), at = seen['n${n.id}'];
      if (_notHere.contains(p) || n.archived || DateTime.now().difference(n.at) > _young) continue;
      if (at is num && (!n.pending || now - at < _again.inMilliseconds)) continue;
      notes.add(PopItem.note(n, p == 'work' ? 'task' : n.pending && p == 'approvals' ? 'review' : 'info'));
    }
    notes.sort((a, b) => a.note!.rank != b.note!.rank ? a.note!.rank - b.note!.rank : b.note!.at.compareTo(a.note!.at));
    out.addAll(notes);
    final list = out.take(_most).toList();
    // the requests themselves – only when a card is about one
    if (list.any((x) => x.kind == 'review' || _s(_m(x.chat?['topic'])['kind']) == 'leave')) {
      final (w, tl) = await (q(ask({'action': 'wfMine'})), q(ask({'action': 'teamLeaves'}))).wait;
      final steps = _l(w?['rows']), team = [for (final x in _l(tl?['rows'])) if (x['flow'] == null) x];
      for (final x in list) {
        if (x.kind == 'review') {
          final r = stepOf(steps, _s(x.note!.route['id']));
          if (r != null) {
            x
              ..row = r.$1
              ..src = r.$2;
          }
        } else if (x.chat != null) {
          final t = _m(x.chat!['topic']), ref = _s(t['ref']);
          if (t['kind'] != 'leave' || t['closed'] is Map) continue;
          final a = steps.where((r) => r['kind'] == 'leave' && _s(r['ref']) == ref && r['own'] != true).firstOrNull, b = team.where((r) => _s(r['id']) == ref).firstOrNull;
          if (a != null || b != null) {
            x
              ..row = a ?? b
              ..src = a != null ? 'wf' : 'tl';
          }
        }
      }
    }
    return list;
  }

  static Future<void> _mark(PopItem x) async {
    try {
      final m = Map<String, dynamic>.from(jsonDecode(await AttendKit.kit.readText(_key) ?? '{}') as Map);
      m[x.id] = x.chat != null ? _s(x.chat!['at']) : AttendKit.kit.now();
      while (m.length > 200) {
        m.remove(m.keys.first);
      }
      await AttendKit.kit.writeText(_key, jsonEncode(m));
    } catch (_) {/* shown again another time */}
  }

  /// asked and shown – [free]: may a card stand over the screen this moment
  /// true: something was shown
  static Future<bool> show(BuildContext context, HrAsk ask, {required bool Function() free}) async {
    if (_busy || !free()) return false;
    _busy = true;
    try {
      final l = await load(SessionScope.read(context), ask);
      if (l.isEmpty || !free() || !context.mounted) return false;
      await showGeneralDialog<void>(
        context: context,
        barrierColor: const Color(0xD90A112C),
        barrierDismissible: false,
        transitionDuration: Mo.still(context) ? Duration.zero : const Duration(milliseconds: 320),
        transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .08), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child)),
        pageBuilder: (c, _, __) => PopCardsView(items: l, ask: ask),
      );
      return true;
    } catch (_) {
      return false; /* never in the way of the app */
    } finally {
      _busy = false;
    }
  }
}

class PopCardsView extends StatefulWidget {
  const PopCardsView({super.key, required this.items, required this.ask});
  final List<PopItem> items;
  final HrAsk ask;
  @override
  State<PopCardsView> createState() => _PopCardsViewState();
}

class _PopCardsViewState extends State<PopCardsView> with SingleTickerProviderStateMixin {
  late final List<PopItem> l = [...widget.items];
  late final int all = widget.items.length;
  late final AnimationController fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
  int at = 0;
  bool ready = false; // (3.268.0) it may come under his finger: for the first moment a touch does nothing
  Timer? _ready;
  double dx = 0, _from = 0, _to = 0;
  VoidCallback? _after;

  @override
  void initState() {
    super.initState();
    _ready = Timer(const Duration(milliseconds: 700), () => mounted ? setState(() => ready = true) : null);
    fly.addListener(() => setState(() => dx = _from + (_to - _from) * Curves.easeOutCubic.transform(fly.value)));
    fly.addStatusListener((s) {
      if (s != AnimationStatus.completed) return;
      final go = _after;
      _after = null;
      setState(() {
        dx = 0;
        go?.call();
      });
      _seen();
    });
    _seen();
  }

  @override
  void dispose() {
    _ready?.cancel();
    fly.dispose();
    super.dispose();
  }

  void _seen() {
    if (at < l.length) unawaited(PopCards._mark(l[at]));
  }

  void _move(double to, [VoidCallback? then]) {
    _from = dx;
    _to = to;
    _after = then;
    if (Mo.still(context)) fly.duration = Duration.zero;
    fly.forward(from: 0);
  }

  void _end(DragEndDetails d) {
    final w = MediaQuery.sizeOf(context).width, v = d.primaryVelocity ?? 0;
    if (l.length < 2 || (dx.abs() < w * .22 && v.abs() < 500)) return _move(0);
    final next = dx < 0;
    _move(next ? -w * 1.15 : w * 1.15, () => at = (at + (next ? 1 : -1) + l.length) % l.length);
  }

  /// this one is done with: the next comes; the last one – closed
  void _gone(PopItem x) {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    if (l.length <= 1) {
      Navigator.of(context).pop();
      return;
    }
    _move(-MediaQuery.sizeOf(context).width * 1.15, () {
      final i = l.indexOf(x);
      l.remove(x);
      if (i < at || at >= l.length) at = math.max(0, at - 1);
      if (at >= l.length) at = 0;
    });
  }

  /// a page of it: the cards go, then the page
  void _leave(void Function(NavigatorState nav) go) {
    final nav = Navigator.of(context);
    nav.pop();
    go(nav);
  }

  @override
  Widget build(BuildContext context) {
    final z = MediaQuery.sizeOf(context), keys = MediaQuery.viewInsetsOf(context).bottom, n = l.length, few = n > 1, w = math.min(z.width - 24, 480.0);
    if (n == 0) return const SizedBox.shrink();
    return AbsorbPointer(absorbing: !ready, child: Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: keys),
          child: Column(children: [
            const SizedBox(height: DS.s4),
            SizedBox(height: 30, child: few ? m.Text(w3('${at + 1} of $n', '$n पैकी ${at + 1}', '$n में से ${at + 1}'), key: const Key('pop-n'), style: royal(20, Colors.white)) : null),
            const SizedBox(height: DS.s2),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: w,
                  child: Stack(clipBehavior: Clip.none, children: [
                    // the ones behind it
                    for (var k = math.min(2, n - 1); k > 0; k--)
                      Positioned(top: 22 - k * 11.0, left: 14.0 * k, right: 14.0 * k, height: 80, child: DecoratedBox(decoration: BoxDecoration(color: Color.lerp(sk.card, C.brandInk, k * .28), borderRadius: BorderRadius.circular(30)))),
                    Positioned.fill(
                      top: 22,
                      child: Transform.translate(
                        offset: Offset(dx, 0),
                        child: Transform.rotate(
                          angle: dx / z.width * .06,
                          child: GestureDetector(
                            key: const Key('pop-card'),
                            onHorizontalDragUpdate: few ? (d) => setState(() => dx += d.delta.dx) : null,
                            onHorizontalDragEnd: few ? _end : null,
                            child: Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(color: C.brandLift, borderRadius: BorderRadius.circular(32)),
                              padding: const EdgeInsets.only(top: 4),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: ColoredBox(color: fillOf(sk.card), child: _PopBody(key: ValueKey('pop-${l[at].id}'), x: l[at], ask: widget.ask, gone: () => _gone(l[at]), leave: _leave)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            if (keys == 0) ...[
              const SizedBox(height: DS.s4),
              if (few)
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < n; i++) Container(width: i == at ? 24 : 8, height: 8, margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(color: i == at ? Royal.gold : const Color(0x80FFFFFF), borderRadius: BorderRadius.circular(4))),
                ]),
              const SizedBox(height: DS.s1),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (few) ...[
                  const Icon(Icons.swipe_outlined, size: 21, color: Royal.gold),
                  const SizedBox(width: 6),
                  m.Text(w3('Swipe for next', 'पुढचे पाहण्यासाठी सरकवा', 'अगला देखने के लिए सरकाएँ'), style: const TextStyle(fontSize: 14, color: Colors.white)),
                  const SizedBox(width: DS.s3),
                ],
                TextButton(key: const Key('pop-later'), onPressed: () => Navigator.of(context).pop(), child: m.Text(w3('View later', 'नंतर पाहतो', 'बाद में देखें'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white, decoration: TextDecoration.underline, decorationColor: Colors.white))),
              ]),
            ],
            const SizedBox(height: DS.s2),
          ]),
        ),
      ),
    ));
  }
}

class _PopBody extends StatefulWidget {
  const _PopBody({super.key, required this.x, required this.ask, required this.gone, required this.leave});
  final PopItem x;
  final HrAsk ask;
  final VoidCallback gone;
  final void Function(void Function(NavigatorState nav) go) leave;
  @override
  State<_PopBody> createState() => _PopBodyState();
}

class _PopBodyState extends State<_PopBody> {
  String busy = '', err = '';
  final c = TextEditingController();
  final voice = ChatVoice();
  FileHold? hold;
  int rec = -1;
  Timer? _t;
  String _cid = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.x.chat != null) hold ??= FileHold(widget.ask, (a, b, c) => SessionScope.read(context).api.hrFile(a, b, c), locked: true);
  }

  @override
  void dispose() {
    _t?.cancel();
    if (rec >= 0) unawaited(voice.stop().catchError((_) => null));
    c.dispose();
    hold?.dispose();
    super.dispose();
  }

  Future<void> _run(String what, Future<void> Function() go, String said) async {
    if (busy.isNotEmpty) return;
    setState(() {
      busy = what;
      err = '';
    });
    try {
      await go();
      if (!mounted) return;
      toast(context, said);
      widget.gone();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
    if (mounted) setState(() => busy = '');
  }

  Future<void> _decide(String how) async {
    final q = widget.x.row!, src = widget.x.src;
    var note = '';
    if (how != 'yes') {
      final r = how == 'ask' ? await askSendBack(context, _s(q['name']), colleagues: q['kind'] == 'new_employee') : await askRejectReason(context);
      if (r == null || !mounted) return;
      note = r;
    }
    final back = how == 'ask', body = decideBody(q, src, how, note);
    await _run(how, () async {
      await widget.ask(body);
      final n = widget.x.note;
      if (n != null) unawaited(Notes.i.opened(n.id));
      if (widget.x.chat != null) unawaited(widget.ask({'action': 'chatSeen', 'id': widget.x.chat!['id']}).then((_) {}, onError: (_) {}));
    }, back ? w3('Your question is sent.', 'तुमचा प्रश्न पाठवला.', 'आपका सवाल भेजा गया।') : how == 'yes' ? w3('Approved.', 'मंजूर.', 'मंज़ूर।') : w3('Rejected.', 'नाकारले.', 'नामंज़ूर।'));
  }

  /// read – and the next one
  void _close() {
    final n = widget.x.note, ch = widget.x.chat;
    if (n != null) unawaited(Notes.i.act('read', [n.id]).catchError((Object _) {}));
    if (ch != null) unawaited(widget.ask({'action': 'chatSeen', 'id': ch['id']}).then((_) {}, onError: (_) {}));
    widget.gone();
  }

  Future<void> _reply() async {
    final t = c.text.trim();
    if (t.isEmpty && hold!.files.isEmpty) return;
    if (_cid.isEmpty) _cid = chatNewId(); // (sent again after a fault: the same number – never twice)
    await _run('reply', () => chatAnswer(widget.ask, widget.x.chat!, t, hold: hold, cid: _cid), w3('Reply sent.', 'उत्तर पाठवले.', 'जवाब भेजा गया।'));
  }

  Future<void> _mic() async {
    if (rec >= 0) {
      final n = rec;
      _t?.cancel();
      setState(() => rec = -1);
      final b = await voice.stop().catchError((_) => null);
      if (b == null || !mounted) return;
      await hold!.voice(b, n);
      if (mounted && hold!.err.isEmpty) await _reply();
      return;
    }
    try {
      if (!await voice.start()) {
        if (mounted) setState(() => err = w3('Allow the microphone for a voice message.', 'आवाजाच्या message साठी microphone ची परवानगी द्या.', 'आवाज़ के message के लिए microphone की अनुमति दें।'));
        return;
      }
      if (!mounted) return;
      setState(() => rec = 0);
      _t = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => rec++);
        if (rec >= ChatVoice.maxSeconds) unawaited(_mic());
      });
    } on ApiError catch (e) {
      if (mounted) setState(() => err = errText(e));
    } catch (_) {
      if (mounted) setState(() => err = w3('The microphone could not be opened.', 'Microphone उघडता आला नाही.', 'Microphone नहीं खुला।'));
    }
  }

  Widget _line(IconData icon, String t, String v) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [
          Icon(icon, size: 21, color: waitInk()),
          const SizedBox(width: DS.s3),
          m.Text(t, style: TextStyle(fontSize: 14, color: sk.muted)),
          const SizedBox(width: DS.s3),
          Expanded(child: m.Text(v, textAlign: TextAlign.end, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink))),
        ]),
      );

  Widget _box(List<Widget> l) => Container(width: double.infinity, margin: const EdgeInsets.only(top: DS.s4), padding: const EdgeInsets.all(DS.s3 + 2), decoration: BoxDecoration(color: fillOf(sk.blank), borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: l));

  Widget _shell(List<Widget> top, List<Widget> foot) => Column(children: [
        Expanded(
          child: LayoutBuilder(
            builder: (_, b) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(DS.s5, DS.s5, DS.s5, DS.s3),
              child: Column(children: top),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s4),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s2), child: InfoLine(err, bad: true, help: false, key: const Key('pop-err'))),
            ...foot,
          ]),
        ),
      ]);

  Widget _two(Widget a, Widget b, {int fa = 1, int fb = 1}) => Row(children: [Expanded(flex: fa, child: a), const SizedBox(width: DS.s2 + 2), Expanded(flex: fb, child: b)]);

  @override
  Widget build(BuildContext context) => switch (widget.x.kind) { 'chat' => _chat(), 'review' when widget.x.row != null => _request(), _ => _info() };

  // ---- a request that waits for him
  Widget _request() {
    final q = widget.x.row!, k = _s(q['kind']), free = busy.isEmpty, n = q['days'] is num ? q['days'] as num : 0;
    final lines = <Widget>[
      if (k == 'regularize') ...[
        _line(Icons.event_outlined, w3('Date', 'तारीख', 'तारीख़'), dayName(_s(q['day']), week: true)),
        if (_s(q['in_time']).isNotEmpty) _line(Icons.login_outlined, w3('IN (requested)', 'IN (मागितले)', 'IN (माँगा)'), ampm(_s(q['in_time']))),
        if (_s(q['out_time']).isNotEmpty) _line(Icons.logout_outlined, w3('OUT (requested)', 'OUT (मागितले)', 'OUT (माँगा)'), ampm(_s(q['out_time']))),
        if (q['ref'] ?? q['id'] case final Object id) RegKind(ask: widget.ask, q: q, id: id), // (3.268.0) Personal / Official
      ] else if (k == 'leave') ...[
        _line(Icons.event_outlined, w3('Leave', 'रजा', 'छुट्टी'), topicDays(_s(q['from']), _s(q['to']))),
        if (n > 0) _line(Icons.timelapse_outlined, w3('Days', 'दिवस', 'दिन'), n == n.roundToDouble() ? '${n.round()}' : '$n'),
      ] else
        Padding(padding: const EdgeInsets.only(bottom: DS.s1), child: m.Text(_s(q['text']), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.45, color: sk.ink))),
    ];
    return _shell([
      rkTag('${apKind(k, _s(q['what']))} ${w3('request', 'विनंती', 'अनुरोध')}', 'y', key: const Key('pop-kind')),
      const SizedBox(height: DS.s4),
      rkFace(_s(q['name']), _s(q['photo']), size: 84),
      const SizedBox(height: DS.s3),
      m.Text(_s(q['name']), key: const Key('pop-name'), textAlign: TextAlign.center, style: royal(23, sk.ink)),
      m.Text([_s(q['code']), siteShow(q['site'])].where((x) => x.isNotEmpty).join(' • '), style: TextStyle(fontSize: 13, color: sk.muted)),
      const SizedBox(height: DS.s4),
      ...lines,
      if (_s(q['reason']).isNotEmpty) _box([m.Text(w3('Reason', 'कारण', 'कारण'), style: TextStyle(fontSize: 13, color: sk.muted)), const SizedBox(height: 2), m.Text(_s(q['reason']), style: TextStyle(fontSize: 14, height: 1.4, color: sk.ink))]),
      if (k == 'leave') Align(alignment: Alignment.centerLeft, child: leavePapersChip(context, widget.ask, q, id: q['ref'], key: const Key('pop-papers'))),
      if (papersOf(q).isNotEmpty) Align(alignment: Alignment.centerLeft, child: ChatFiles(papersOf(q))),
      if (talkOf(q).isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: TalkView(talk: talkOf(q), ask: askOf(q), fold: true)),
      if (k == 'outside_punch' || k == 'special')
        TextButton.icon(key: const Key('pop-proof'), onPressed: () => widget.leave((nav) => nav.push(hrRoute<void>(ApprovalsScreen(ask: widget.ask)))), icon: Icon(Icons.photo_camera_outlined, size: 19, color: waitInk()), label: m.Text(w3('See the photo and place first', 'आधी photo आणि जागा पहा', 'पहले photo और जगह देखें'), style: TextStyle(fontWeight: FontWeight.w600, color: waitInk()))),
    ], [
      rkButton(w3('Approve', 'मंजूर', 'मंज़ूर'), key: const Key('pop-yes'), height: 52, size: 16, busy: busy == 'yes', onTap: free ? () => _decide('yes') : null),
      const SizedBox(height: DS.s2 + 2),
      if (q['back'] == true)
        _two(rkButton(w3('Reject', 'नाकारा', 'नामंज़ूर'), key: const Key('pop-no'), kind: RK.red, busy: busy == 'no', onTap: free ? () => _decide('no') : null), rkButton(w3('Ask', 'विचारा', 'पूछें'), key: const Key('pop-ask'), kind: RK.line, busy: busy == 'ask', onTap: free ? () => _decide('ask') : null))
      else
        rkButton(w3('Reject', 'नाकारा', 'नामंज़ूर'), key: const Key('pop-no'), kind: RK.red, busy: busy == 'no', onTap: free ? () => _decide('no') : null),
    ]);
  }

  // ---- information, a task, a request with its own page
  Widget _info() {
    final n = widget.x.note!, act = n.pending, task = widget.x.kind == 'task';
    void open() => widget.leave((nav) {
          if (task && n.event != 'work_summary' && n.event != 'work_missing' && n.event != 'work_task_done') {
            unawaited(nav.push(hrRoute<void>(MyTasksScreen(ask: widget.ask, task: int.tryParse(_s(n.route['id'])) ?? 0))));
            unawaited(Notes.i.opened(n.id));
          } else {
            noteOpen(n);
          }
        });
    return _shell([
      const SizedBox(height: DS.s5),
      Container(width: 104, height: 104, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, gradient: sk.fill), child: Icon(noteSign(n), size: 50, color: Sk.goldInk)),
      const SizedBox(height: DS.s5),
      m.Text(n.title, key: const Key('pop-title'), textAlign: TextAlign.center, style: royal(23, sk.ink)),
      const SizedBox(height: DS.s2 + 2),
      m.Text(n.body, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.5, color: sk.muted)),
      const SizedBox(height: DS.s3),
      m.Text([if (n.module != 'hr') noteModule(n.module), chatWhen(n.at.toUtc().toIso8601String())].where((x) => x.isNotEmpty).join(' • '), style: TextStyle(fontSize: 13, color: sk.muted)),
    ], [
      if (act || task) rkButton(task ? w3('Open task', 'काम उघडा', 'काम खोलें') : w3('Review', 'तपासा', 'जाँचें'), key: const Key('pop-open'), height: 52, size: 16, onTap: open) else rkButton(w3('Close', 'बंद करा', 'बंद करें'), key: const Key('pop-close'), kind: RK.navy, height: 52, size: 16, onTap: _close),
      const SizedBox(height: DS.s2 + 2),
      if (act || task) rkButton(w3('Later', 'नंतर', 'बाद में'), key: const Key('pop-skip'), kind: RK.line, onTap: widget.gone) else rkButton(w3('View details', 'सविस्तर पहा', 'विस्तार से देखें'), key: const Key('pop-open'), kind: RK.line, onTap: open),
    ]);
  }

  // ---- a message
  Widget _chat() {
    final ch = widget.x.chat!, who = _m(ch['who']), t = _m(ch['topic']), msgs = _l(ch['msgs']), q = _m(ch['quote']), free = busy.isEmpty, answered = q.isNotEmpty;
    final head = [answered ? w3('replied', 'उत्तर दिले', 'जवाब दिया') : _s(who['designation']), chatWhen(ch['at'])].where((x) => x.isNotEmpty).join(' • ');
    return _shell([
      rkTag(w3('New message', 'नवीन message', 'नया message'), 'b', key: const Key('pop-kind')),
      const SizedBox(height: DS.s3),
      rkFace(_s(who['name']), _s(who['photo']), size: 78),
      const SizedBox(height: DS.s3),
      m.Text(_s(who['name']), key: const Key('pop-name'), textAlign: TextAlign.center, style: royal(22, sk.ink)),
      m.Text(head, style: TextStyle(fontSize: 13, color: sk.muted)),
      _box([
        if (answered)
          Container(
            margin: const EdgeInsets.only(bottom: DS.s3),
            padding: const EdgeInsets.only(left: DS.s3),
            decoration: const BoxDecoration(border: Border(left: BorderSide(color: C.track, width: 3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(w3('You', 'तुम्ही', 'आप'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: waitInk())), m.Text(_s(q['text']), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.4, color: sk.muted))]),
          )
        else if (t.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: TopicCard(t)),
        for (final x in msgs)
          Padding(
            key: Key('pop-msg-${x['id']}'),
            padding: const EdgeInsets.only(bottom: DS.s2),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (x['shut'] == true) m.Text(lockedWords(), style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: sk.muted)) else if (_s(x['text']).isNotEmpty) m.Text(_s(x['text']), style: TextStyle(fontSize: 16, height: 1.45, color: sk.ink)),
              ChatFiles(_l(x['files'])),
            ]),
          ),
        if (answered && t.isNotEmpty) TopicCard(t),
      ]),
    ], [
      if (widget.x.row != null) ...[
        _two(rkButton(w3('Reject', 'नाकारा', 'नामंज़ूर'), key: const Key('pop-no'), kind: RK.red, busy: busy == 'no', onTap: free ? () => _decide('no') : null), rkButton(w3('Approve leave', 'रजा मंजूर', 'छुट्टी मंज़ूर'), key: const Key('pop-yes'), busy: busy == 'yes', onTap: free ? () => _decide('yes') : null), fa: 2, fb: 3),
        const SizedBox(height: DS.s2 + 2),
      ],
      if (ch['write'] == true) ...[
        Row(children: [
          Expanded(
            child: rec >= 0
                ? Container(height: 48, alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: DS.s4), decoration: BoxDecoration(color: fillOf(sk.blank), borderRadius: BorderRadius.circular(24)), child: Row(children: [Icon(Icons.fiber_manual_record_outlined, size: 14, color: lateInk()), const SizedBox(width: 6), m.Text('${rec ~/ 60}:${(rec % 60).toString().padLeft(2, '0')}', style: TextStyle(color: sk.ink))]))
                : TextField(
                    key: const Key('pop-reply'),
                    controller: c,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: hrInput(hint: w3('Type a reply', 'उत्तर लिहा', 'जवाब लिखें')).copyWith(border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: sk.line)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: C.track, width: 1))),
                  ),
          ),
          const SizedBox(width: DS.s2),
          SizedBox(
            width: 50,
            child: Semantics(
              label: c.text.trim().isNotEmpty || rec >= 0 ? w3('Send', 'पाठवा', 'भेजें') : w3('Voice message', 'आवाजाचा message', 'आवाज़ का message'),
              child: rkButton('', key: const Key('pop-send'), height: 50, icon: c.text.trim().isNotEmpty || rec >= 0 ? Icons.send_outlined : Icons.mic_outlined, busy: busy == 'reply', onTap: !free ? null : c.text.trim().isNotEmpty ? _reply : _mic),
            ),
          ),
        ]),
        const SizedBox(height: DS.s2 + 2),
      ],
      _two(
        rkButton(w3('Open chat', 'Chat उघडा', 'Chat खोलें'), key: const Key('pop-chat'), kind: RK.line, onTap: () => widget.leave((nav) => nav.push(hrRoute<void>(ChatScreen(ask: widget.ask, id: ch['id'] is num ? (ch['id'] as num).toInt() : 0, who: who))))),
        rkButton(w3('Close', 'बंद करा', 'बंद करें'), key: const Key('pop-close'), kind: RK.navy, onTap: _close),
      ),
    ]);
  }
}
