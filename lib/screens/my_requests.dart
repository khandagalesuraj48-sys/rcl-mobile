/* MY REQUESTS (3.198.0 – his brief "ADDITIONAL REQUIREMENTS – HR HOME, DYNAMIC ACCESS CONTROL AND MY REQUESTS" of 06-12-2026; his
 * pictures 04–06 approved): every request of HIS in one place – his leave, "set a day right" (regularization) and a punch from outside.
 *   The list   – Pending · Approved · Rejected · Cancelled counted on top; All / Pending / Approved / Rejected / Cancelled / Leave /
 *                Regularization; by month; each with what it is, the days asked, when he applied, when it last changed, and – while it
 *                waits – "Step 2 of 4 · with (name)".
 *   One        – where it stands (the step and the person it is with, since when), what was asked, the reason, its papers (opened inside
 *                the app), and the whole history: who decided each step, when, and what he wrote.
 * Read from rcl-hr `myRequests` (his leave and regularization rows as the Leave and Regularization pages read them) and `myFlows` (his
 * punches from outside). Only his own – the server's rule. Nothing is decided or changed here. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/api.dart' show ApiError;
import '../core/ds.dart';
import '../core/hr_cache.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart';
import '../ui/net_chip.dart' show SavedLine, afterAnswer;
import '../ui/royal_kit.dart' show RoyalHead;
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk, leaveDays, regRoad;
import 'leave_give.dart' show GivenCard, givenLine;      // (3.262.0) the days asked and the days given
import 'leave.dart' show LeaveRoad, fyiStep, leaveLine, leaveRoad, stepLabel;
import 'my_docs.dart' show FileViewer, ViewFile, docWhen;
import 'req_talk.dart' show AnswerBox, TalkView, askOf, talkOf;      // (3.218.0) Send back with a question

String _t(String en, String mr) => Lang.i.pair(en, mr);
const _mon = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Wed 3 Dec" of yyyy-MM-dd.
String _day(String ymd, {bool year = false}) {
  final d = DateTime.tryParse('${ymd}T00:00:00Z');
  if (d == null) return ymd;
  return '${_wd[d.weekday - 1]} ${d.day} ${_mon[d.month - 1].substring(0, 3)}${year ? ' ${d.year}' : ''}';
}

/// One request of his, as the list shows it.
class MyReq {
  MyReq(this.type, this.raw);
  final String type; // leave · reg · outside
  final Map raw;

  String get id => '${raw['id']}';

  /// pending · approved · rejected · cancelled
  String get status => switch ('${raw['status']}') { 'approved' => 'approved', 'refused' || 'rejected' => 'rejected', 'cancelled' => 'cancelled', _ => 'pending' };

  String get applied => '${raw['asked_at'] ?? ''}';

  /// the last time it changed: the last step written on it, else when it was decided, else when he applied
  String get updated {
    var last = applied;
    void see(Object? at) {
      final a = '${at ?? ''}';
      if (a.isNotEmpty && a.compareTo(last) > 0) last = a;
    }
    for (final h in (raw['history'] as List? ?? const []).whereType<Map>()) {
      see(h['at']);
    }
    for (final s in (raw['steps'] as List? ?? const []).whereType<Map>()) {
      see(s['at']);
    }
    see(raw['decided_at']);
    return last;
  }

  String get title => switch (type) {
        'leave' => _t('Leave', 'रजा'),
        'reg' => _t('Regularization', 'Regularization'),
        _ => _t('Punch from outside', 'बाहेरून punch'),
      };

  /// "Mon 15 – Tue 16 Dec · 2 days", "Wed 3 Dec · OUT 18:30"
  String get dates => switch (type) {
        'leave' => leaveDays(raw),
        'reg' => [_day('${raw['day'] ?? ''}'), if ('${raw['in_time'] ?? ''}'.isNotEmpty) 'IN ${raw['in_time']}', if ('${raw['out_time'] ?? ''}'.isNotEmpty) 'OUT ${raw['out_time']}${raw['out_next_day'] == true ? ' (+1)' : ''}'].join(' · '),
        _ => [_day('${raw['day'] ?? ''}'), '${'${raw['punch']}' == 'out' ? 'OUT' : 'IN'} ${_hm(raw['at'])}'].join(' · '),
      };

  /// its road: the steps, the one it is at, the person it is with
  LeaveRoad get road {
    if (type == 'leave') return leaveRoad(raw);
    if (type == 'reg') return regRoad(raw);
    final chain = [for (final c in (raw['chain'] as List? ?? const []).whereType<Map>()) c], st = status;
    final steps = <({String name, String who, String state, String when})>[
      (name: _t('Sent', 'पाठवली'), who: _t('You', 'तुम्ही'), state: 'done', when: docWhen(raw['asked_at'], time: true)),
      for (final (i, c) in chain.indexed)
        (
          name: stepLabel(c), // (3.237.0) the server's label – "Verification + Final approval"
          who: '${c['name'] ?? ''}',
          state: st == 'rejected' && i == (raw['step'] as num? ?? 0).toInt() ? 'bad' : c['done'] == true ? 'done' : c['here'] == true ? 'now' : 'todo',
          when: '',
        ),
      if (fyiStep(raw) != null) fyiStep(raw)!, // (3.237.0) told at the end, for information
    ];
    final at = chain.indexWhere((c) => c['here'] == true), who = at < 0 ? '' : '${chain[at]['name'] ?? ''}';
    return switch (st) {
      'approved' => LeaveRoad(steps, _t('Approved', 'मंजूर'), '', 'a', chain.isEmpty ? '' : '${chain.last['name'] ?? ''}'),
      'rejected' => LeaveRoad(steps, _t('Rejected', 'नाकारले'), '${raw['note'] ?? ''}', 'x', ''),
      _ => LeaveRoad(steps, _t('Step ${at + 1} of ${chain.length}', 'Step ${at + 1} / ${chain.length}'), who.isEmpty ? '' : _t('with $who', '$who कडे'), 'w', who),
    };
  }

  /// "Step 3 of 4 · with Kavita More" while it waits ('' when it does not)
  String get stepLine {
    if (status != 'pending') return '';
    final r = road, n = r.steps.length, at = r.steps.indexWhere((s) => s.state == 'now');
    final where = at > 0 ? _t('Step $at of ${n - 1}', 'Step $at / ${n - 1}') : r.title;
    return [where, if (r.holder.isNotEmpty) _t('with ${r.holder}', '${r.holder} कडे') else if (r.sub.isNotEmpty) r.sub].join(' · ');
  }
}

String _hm(Object? at) {
  final d = DateTime.tryParse('${at ?? ''}');
  if (d == null) return '';
  final i = d.toUtc().add(const Duration(hours: 5, minutes: 30));
  return '${i.hour.toString().padLeft(2, '0')}:${i.minute.toString().padLeft(2, '0')}';
}

/// His requests from the server's answers (the newest first).
List<MyReq> myReqsOf(Map? r, Map? flows) {
  final out = <MyReq>[
    for (final q in (r?['leaves'] as List? ?? const []).whereType<Map>()) MyReq('leave', q),
    for (final q in (r?['regularize'] as List? ?? const []).whereType<Map>()) MyReq('reg', q),
    for (final q in (flows?['rows'] as List? ?? const []).whereType<Map>()) MyReq('outside', q),
  ];
  out.sort((a, b) => b.applied.compareTo(a.applied));
  return out;
}

class MyRequestsScreen extends StatefulWidget {
  /// [type] the list opened on one kind ('leave' / 'reg' / 'outside'); [openId] – a notification's request: its page opens at once
  const MyRequestsScreen({super.key, required this.ask, this.type = '', this.openId = '', this.tabs});
  final HrAsk ask;

  /// (3.270.0) a part of My attendance: its parts stand on top
  final Widget? tabs;
  final String type, openId;
  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  Map<String, dynamic>? r, flows;
  String err = '', _src = '';
  late String pick = switch (widget.type) { 'leave' => 'leave', 'reg' => 'reg', _ => 'all' };
  bool loading = true, _opened = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (r == null) {
      final k = await HrCache.read('myRequests'), f = await HrCache.read('myFlows');
      if (mounted && k != null && r == null) {
        setState(() {
          r = k;
          flows = f;
          loading = false;
          _src = 'saved';
        });
      }
    }
    try {
      final j = await widget.ask({'action': 'myRequests'});
      Map<String, dynamic>? f;
      try {
        f = await widget.ask({'action': 'myFlows'});
        HrCache.put('myFlows', f);
      } catch (_) {/* the punches from outside are not set up: none */}
      HrCache.put('myRequests', j);
      if (!mounted) return;
      setState(() {
        r = j;
        flows = f;
        loading = false;
        err = '';
        _src = afterAnswer(_src);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        final net = e is ApiError && e.code == 'net' && r != null;
        err = net ? '' : errText(e);
        if (net) _src = 'stale';
      });
    }
    // a notification's request: its own page
    if (!_opened && widget.openId.isNotEmpty && mounted && r != null) {
      _opened = true;
      final q = myReqsOf(r, flows).where((x) => x.id == widget.openId && (widget.type.isEmpty || x.type == widget.type)).firstOrNull;
      if (q != null) unawaited(_open(q));
    }
  }

  Future<void> _open(MyReq q) async {
    await Navigator.of(context).push(hrRoute<void>(MyRequestScreen(ask: widget.ask, req: q)));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w), all = myReqsOf(r, flows);
    int n(String st) => all.where((q) => q.status == st).length;
    final shown = all.where((q) => switch (pick) { 'all' => true, 'leave' => q.type == 'leave', 'reg' => q.type == 'reg', _ => q.status == pick }).toList();
    final chips = [('all', _t('All', 'सर्व'), all.length), ('pending', _t('Pending', 'प्रलंबित'), n('pending')), ('approved', _t('Approved', 'मंजूर'), n('approved')), ('rejected', _t('Rejected', 'नाकारले'), n('rejected')), ('cancelled', _t('Cancelled', 'रद्द'), n('cancelled')), ('leave', _t('Leave', 'रजा'), all.where((q) => q.type == 'leave').length), ('reg', _t('Regularization', 'Regularization'), all.where((q) => q.type == 'reg').length)];
    final rows = <Widget>[];
    var month = '';
    for (final q in shown) {
      final d = DateTime.tryParse(q.applied)?.toUtc().add(const Duration(hours: 5, minutes: 30)), mo = d == null ? '' : '${_mon[d.month - 1]} ${d.year}';
      if (mo != month) {
        month = mo;
        rows.add(Padding(padding: const EdgeInsets.fromLTRB(DS.s1, DS.s5, DS.s1, DS.s2), child: m.Text(mo, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.muted))));
      }
      rows.add(_card(q));
    }
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: widget.tabs != null ? RoyalHead(title: _t('My attendance', 'माझी हजेरी')) : hrHead(context, sky: _sky, title: 'My requests', mr: 'माझ्या विनंत्या', height: 64),
      body: Column(children: [
        SavedLine(kind: _src, at: HrCache.savedAt('myRequests')),
        Expanded(
          child: loading
              ? (widget.tabs == null ? const SkeletonList(tiles: 0, rows: 5) : ListView(padding: const EdgeInsets.all(DS.s4), children: [widget.tabs!, const SkeletonList(tiles: 0, rows: 5)]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(key: const Key('myreq-page'), padding: EdgeInsets.fromLTRB(pad, DS.s2, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
                    if (widget.tabs != null) ...[const SizedBox(height: DS.s2), widget.tabs!],
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('myreq-err')),
                    _hero(n('pending'), n('approved'), n('rejected'), n('cancelled')),
                    const SizedBox(height: DS.s4),
                    SizedBox(
                      height: DS.ctlTouch,
                      child: ListView(key: const Key('myreq-chips'), scrollDirection: Axis.horizontal, children: [
                        for (final (k, label, c) in chips)
                          Padding(
                            padding: const EdgeInsets.only(right: DS.s2),
                            child: GestureDetector(
                              key: Key('myreq-chip-$k'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => pick = k),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: DS.s4),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: pick == k ? const Color(0xFF13203F) : sk.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: pick == k ? const Color(0xFF13203F) : (sk.cardLine ?? sk.line))),
                                child: m.Text.rich(TextSpan(children: [TextSpan(text: label), TextSpan(text: '  $c', style: TextStyle(color: pick == k ? const Color(0xFFB4BCD3) : sk.faint))]), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: pick == k ? Colors.white : sk.ink)),
                              ),
                            ),
                          ),
                      ]),
                    ),
                    if (shown.isEmpty)
                      Padding(padding: const EdgeInsets.only(top: DS.s6), child: hrCard(key: const Key('myreq-none'), [Padding(padding: const EdgeInsets.symmetric(vertical: DS.s2), child: Text('No request here.', mr: 'इथे विनंती नाही.', style: TextStyle(fontSize: 14, color: sk.faint)))])),
                    ...rows,
                  ]),
                ),
        ),
      ]),
    );
  }

  static const _sky = LinearGradient(colors: [Color(0xFF0B1733), Color(0xFF24408A)]);

  Widget _hero(int p, int a, int x, int c) {
    Widget stat(String key, int v, Color col, String en, String mr) => Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            m.Text('$v', key: Key('myreq-n-$key'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 22, fontWeight: FontWeight.w800, color: col, height: 1.1)),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFC9D3EE)))),
          ]),
        );
    Widget bar() => Container(width: 1, height: 34, color: const Color(0x33FFFFFF));
    return Container(
      key: const Key('myreq-hero'),
      padding: const EdgeInsets.fromLTRB(DS.s5, DS.s4, DS.s5, DS.s4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B1733), Color(0xFF1B2F66), Color(0xFF24408A)], stops: <double>[0, .6, 1]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x400B1733), blurRadius: 22, offset: Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        const Text('Your HR requests', mr: 'तुमच्या HR विनंत्या', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .4, color: Color(0xFFF2CC62))),
        const SizedBox(height: DS.s3),
        Container(
          padding: const EdgeInsets.symmetric(vertical: DS.s3, horizontal: DS.s1),
          decoration: BoxDecoration(color: const Color(0x17FFFFFF), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0x29FFFFFF))),
          child: Row(children: [
            stat('pending', p, const Color(0xFFF7DE8E), 'Pending', 'प्रलंबित'),
            bar(),
            stat('approved', a, const Color(0xFF7F99DF), 'Approved', 'मंजूर'),
            bar(),
            stat('rejected', x, const Color(0xFFFF9A90), 'Rejected', 'नाकारले'),
            bar(),
            stat('cancelled', c, Colors.white, 'Cancelled', 'रद्द'),
          ]),
        ),
      ]),
    );
  }

  Widget _card(MyReq q) {
    final (String word, Color fg, Color bg) = statusLook(q.status);
    final (IconData icon, Color c, Color soft) = typeLook(q.type);
    final up = q.updated, step = q.stepLine;
    final cancelledBy = q.status == 'cancelled' ? [for (final h in (q.raw['history'] as List? ?? const []).whereType<Map>()) if ('${h['kind']}' == 'deleted') h].lastOrNull : null;
    final under = q.status == 'cancelled' && cancelledBy != null
        ? '${_t('Applied ${docWhen(q.applied)}', '${docWhen(q.applied)} ला अर्ज')} · ${cancelledBy['self'] == true ? _t('cancelled by you ${docWhen(cancelledBy['at'])}', 'तुम्ही ${docWhen(cancelledBy['at'])} ला रद्द केली') : _t('cancelled ${docWhen(cancelledBy['at'])}', '${docWhen(cancelledBy['at'])} ला रद्द')}'
        : '${_t('Applied ${docWhen(q.applied)}', '${docWhen(q.applied)} ला अर्ज')}${up != q.applied ? ' · ${_t('updated ${docWhen(up, time: true)}', '${docWhen(up, time: true)} ला बदल')}' : ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: GestureDetector(
        key: Key('myreq-${q.type}-${q.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(q),
        child: Bounce(
          to: .98,
          child: Container(
            padding: EdgeInsets.all(DS.card(MediaQuery.sizeOf(context).width) + 2),
            decoration: sk.box(radius: 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: sk.tint(c, soft).$2, borderRadius: BorderRadius.circular(15)), child: Icon(icon, size: 23, color: sk.tint(c, soft).$1)),
                const SizedBox(width: DS.s3),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: m.Text(q.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15.5, fontWeight: FontWeight.w800, color: sk.ink))),
                      const SizedBox(width: DS.s2),
                      Container(key: Key('myreq-st-${q.type}-${q.id}'), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)), child: m.Text(word, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: fg))),
                    ]),
                    const SizedBox(height: 2),
                    m.Text(q.dates, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink)),
                    if (q.type == 'leave' && GivenCard.of(q.raw) && q.status != 'cancelled') m.Text(givenLine(q.raw['given'], waiting: q.status == 'pending'), key: Key('myreq-given-${q.id}'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.dark ? const Color(0xFFF1D79B) : const Color(0xFF7A5200))),
                    m.Text(under, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.faint)),
                  ]),
                ),
              ]),
              // (3.218.0) Send back: a question that waits for his answer
              if (q.raw['ask'] is Map)
                Container(
                  key: Key('myreq-ask-${q.type}-${q.id}'),
                  margin: const EdgeInsets.only(top: DS.s3),
                  padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2 + 2),
                  decoration: BoxDecoration(color: sk.tint(const Color(0xFF1F5FBF), const Color(0xFFE6EEFB)).$2, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    Icon(Icons.question_answer_outlined, size: 18, color: sk.tint(const Color(0xFF1F5FBF), const Color(0xFFE6EEFB)).$1),
                    const SizedBox(width: DS.s2),
                    Expanded(child: m.Text(_t('${(q.raw['ask'] as Map)['name'] ?? ''} asked a question – tap to answer', '${(q.raw['ask'] as Map)['name'] ?? ''} यांनी प्रश्न विचारला – उत्तर द्या'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.tint(const Color(0xFF1F5FBF), const Color(0xFFE6EEFB)).$1))),
                  ]),
                ),
              if (step.isNotEmpty)
                Container(
                  key: Key('myreq-step-${q.type}-${q.id}'),
                  margin: const EdgeInsets.only(top: DS.s3),
                  padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2 + 2),
                  decoration: BoxDecoration(color: sk.tint(const Color(0xFF8A5A00), const Color(0xFFFFF8E6)).$2, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFDDAD40).withValues(alpha: .45))),
                  child: Row(children: [
                    Icon(Icons.hourglass_top_rounded, size: 18, color: sk.tint(const Color(0xFF8A5A00), const Color(0xFFFFF8E6)).$1),
                    const SizedBox(width: DS.s2),
                    Expanded(child: m.Text(step, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.tint(const Color(0xFF6B4A00), const Color(0xFFFFF8E6)).$1))),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The word of a state and its colours.
(String, Color, Color) statusLook(String st) => switch (st) {
      'approved' => (_t('Approved', 'मंजूर'), sk.tint(const Color(0xFF152655), const Color(0xFFE3E8F7)).$1, sk.tint(const Color(0xFF152655), const Color(0xFFE3E8F7)).$2),
      'rejected' => (_t('Rejected', 'नाकारले'), sk.tint(const Color(0xFFC22A1B), const Color(0xFFFFE6E3)).$1, sk.tint(const Color(0xFFC22A1B), const Color(0xFFFFE6E3)).$2),
      'cancelled' => (_t('Cancelled', 'रद्द'), sk.muted, sk.blank),
      _ => (_t('Pending', 'प्रलंबित'), sk.tint(const Color(0xFF8A5A00), const Color(0xFFFFF3D1)).$1, sk.tint(const Color(0xFF8A5A00), const Color(0xFFFFF3D1)).$2),
    };

(IconData, Color, Color) typeLook(String type) => switch (type) {
      'leave' => (Icons.event_available_rounded, const Color(0xFF3E6A8E), const Color(0xFFE8F0F6)),
      'reg' => (Icons.edit_calendar_outlined, const Color(0xFF8A5A00), const Color(0xFFFFF3D1)),
      _ => (Icons.location_on_rounded, const Color(0xFF1F5FBF), const Color(0xFFE6EEFB)),
    };

/// ONE REQUEST OF HIS (pictures 05, 06): where it stands, what was asked, its papers, and its history with every remark.
class MyRequestScreen extends StatefulWidget {
  const MyRequestScreen({super.key, required this.ask, required this.req});
  final HrAsk ask;
  final MyReq req;
  @override
  State<MyRequestScreen> createState() => _MyRequestScreenState();
}

class _MyRequestScreenState extends State<MyRequestScreen> {
  List<Map> files = const [];
  bool filesRead = false;
  String err = '';

  /// (3.218.0) after his answer: the request as the server says it now
  late MyReq _q = widget.req;
  MyReq get q => _q;

  void _answered(Map<String, dynamic> r) {
    final list = [for (final x in (r[q.type == 'leave' ? 'leaves' : q.type == 'reg' ? 'regularize' : 'flows'] as List? ?? const []).whereType<Map>()) x];      // (3.240.0) a punch from outside: his punches again (flows)
    final now = list.where((x) => '${x['id']}' == q.id).firstOrNull;
    if (now != null && mounted) setState(() => _q = MyReq(q.type, now));
  }

  @override
  void initState() {
    super.initState();
    if (q.type == 'leave') _files();
  }

  Future<void> _files() async {
    try {
      final j = await widget.ask({'action': 'myLeaveFiles', 'request': q.raw['id']});
      if (mounted) {
        setState(() {
          files = [for (final f in (j['files'] as List? ?? const []).whereType<Map>()) f];
          filesRead = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          filesRead = true;
          err = errText(e);
        });
      }
    }
  }

  void _view(int at) => Navigator.of(context).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => FileViewer(title: _t('Leave attachment', 'रजेचा कागद'), start: at, download: true, files: [
          for (final f in files)
            ViewFile(name: '${f['name'] ?? _t('Paper', 'कागद')}', mime: '${f['mime'] ?? ''}', sub: _t('added ${docWhen(f['added_at'])}', '${docWhen(f['added_at'])} ला जोडला'), link: () async => '${(await widget.ask({'action': 'myLeaveFileLink', 'file': f['id']}))['url']}'),
        ]),
      ));

  /// the history: what was done, by whom, when, what he wrote – then (while it waits) the step it is at and what comes after
  List<({String title, String sub, String note, String state})> _timeline(LeaveRoad road) {
    final out = <({String title, String sub, String note, String state})>[];
    String by(Map h) => h['self'] == true ? _t('You', 'तुम्ही') : '${h['name'] ?? h['by'] ?? ''}';
    if (q.type == 'leave') {
      for (final h in (q.raw['history'] as List? ?? const []).whereType<Map>()) {
        final k = '${h['kind']}', what = leaveLine(h).$1;
        out.add((title: k == 'asked' ? _t('Applied', 'अर्ज केला') : what, sub: [k == 'asked' ? _t('You', 'तुम्ही') : by(h), docWhen(h['at'], time: true)].where((x) => x.isNotEmpty).join(' · '), note: k == 'asked' || k == 'extension' ? '' : '${h['note'] ?? ''}', state: k == 'refused' ? 'bad' : 'done'));
      }
    } else {
      out.add((title: _t('Sent', 'पाठवली'), sub: '${_t('You', 'तुम्ही')} · ${docWhen(q.applied, time: true)}', note: '', state: 'done'));
      for (final s in (q.raw['steps'] as List? ?? const []).whereType<Map>()) {
        final ok = q.type == 'outside' ? s['ok'] == true : '${s['decision']}' == 'approved';
        final stage = '${s['wf'] ?? ''}'.isNotEmpty ? '${s['wf']}' : (q.type == 'outside' ? ('${s['stage']}' == 'verify' ? 'Verification' : _t('Approval', 'मंजुरी')) : (s['level'] == 1 ? 'Verification' : _t('Approval', 'मंजुरी')));
        out.add((title: '${ok ? _t('Approved', 'मंजूर') : _t('Rejected', 'नाकारले')} – $stage', sub: [by(s), docWhen(s['at'], time: true)].where((x) => x.isNotEmpty).join(' · '), note: '${s['note'] ?? ''}', state: ok ? 'done' : 'bad'));
      }
    }
    if (q.status == 'pending') {
      for (final s in road.steps.where((s) => s.state == 'now' || s.state == 'todo')) {
        out.add((
          title: s.state == 'now' ? _t('Waiting – ${s.name}', 'प्रलंबित – ${s.name}') : s.name,
          sub: s.state == 'now' ? [s.who, if (q.updated.isNotEmpty) _t('since ${docWhen(q.updated, time: true)}', '${docWhen(q.updated, time: true)} पासून')].where((x) => x.isNotEmpty).join(' · ') : s.who.isNotEmpty ? s.who : s.when,
          note: '',
          state: s.state,
        ));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w), road = q.road, st = q.status;
    final (IconData icon, Color c, Color soft) = typeLook(q.type);
    final at = road.steps.indexWhere((s) => s.state == 'now'), n = road.steps.length;
    final kicker = switch (st) {
      'approved' => '${_t('Approved', 'मंजूर')} · ${docWhen(q.updated, time: true)}',
      'rejected' => '${_t('Rejected', 'नाकारले')} · ${docWhen(q.updated, time: true)}',
      'cancelled' => _t('Cancelled', 'रद्द'),
      _ => at > 0 ? '${_t('Pending', 'प्रलंबित')} · ${_t('Step $at of ${n - 1}', 'Step $at / ${n - 1}')}' : _t('Pending', 'प्रलंबित'),
    };
    final big = switch (st) {
      'approved' => q.type == 'leave' ? _t('Your leave is approved', 'तुमची रजा मंजूर') : q.type == 'reg' ? _t('Attendance regularized', 'दिवस बरोबर केला') : _t('Your punch counts', 'तुमचा punch धरला'),
      'rejected' => road.holder.isNotEmpty ? _t('Rejected by ${road.holder}', '${road.holder} यांनी नाकारले') : _t('Rejected', 'नाकारले'),
      'cancelled' => _t('This request was cancelled', 'ही विनंती रद्द झाली'),
      _ => road.holder.isNotEmpty ? _t('With ${road.holder}', '${road.holder} कडे') : road.sub.isNotEmpty ? road.sub : road.title,
    };
    final small = st == 'pending' ? _t('Since ${docWhen(q.updated, time: true)}', '${docWhen(q.updated, time: true)} पासून') : st == 'rejected' && '${q.raw['note'] ?? ''}'.isNotEmpty ? '“${q.raw['note']}”' : '';
    final colors = switch (st) {
      'approved' => const [Color(0xFF0E1A39), Color(0xFF14234E), Color(0xFF24376C)],
      'rejected' => const [Color(0xFF3B0E0B), Color(0xFF7A1E16), Color(0xFFA2382C)],
      'cancelled' => const [Color(0xFF2A3247), Color(0xFF3B4560), Color(0xFF4D5876)],
      _ => const [Color(0xFF0B1733), Color(0xFF1B2F66), Color(0xFF24408A)],
    };
    final pill = switch (q.type) {
      'leave' => '${q.raw['from'] ?? ''}' == '${q.raw['to'] ?? q.raw['from']}' ? _day('${q.raw['from']}') : '${DateTime.tryParse('${q.raw['from']}T00:00:00Z')?.day ?? ''} – ${_day('${q.raw['to']}').substring(4)}',
      _ => _day('${q.raw['day'] ?? ''}').length > 4 ? _day('${q.raw['day'] ?? ''}').substring(4) : '',
    };
    Widget row(String key, String en, String mr, Widget v, {bool last = false}) => Container(
          key: Key(key),
          padding: const EdgeInsets.symmetric(vertical: DS.s3),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: w < 360 ? 96 : 118, child: Text(en, mr: mr, style: TextStyle(fontSize: 14, color: sk.muted))), Expanded(child: v)]),
        );
    TextStyle strong = TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink, height: 1.3);
    final rec = q.raw['recorded'] is Map ? q.raw['recorded'] as Map : null;
    final timeline = _timeline(road);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: _MyRequestsScreenState._sky, title: q.type == 'leave' ? 'My leave' : q.type == 'reg' ? 'Regularization' : 'Punch from outside', mr: q.type == 'leave' ? 'माझी रजा' : q.type == 'reg' ? 'Regularization' : 'बाहेरून punch', height: 64, pill: pill.isEmpty ? null : Container(padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2), decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: sk.cardLine ?? sk.line)), child: m.Text(pill, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: sk.ink)))),
      body: ListView(key: const Key('myreq-one'), padding: EdgeInsets.fromLTRB(pad, DS.s2, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        // where it stands
        Container(
          key: const Key('myreq-one-hero'),
          padding: const EdgeInsets.fromLTRB(DS.s5, DS.s4, DS.s5, DS.s4),
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors), borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(kicker.toUpperCase(), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: .8, color: st == 'approved' ? const Color(0xFF9DB0E6) : st == 'rejected' ? const Color(0xFFFFB4AA) : const Color(0xFFF2CC62))),
            const SizedBox(height: DS.s1),
            m.Text(big, key: const Key('myreq-one-big'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, height: 1.25)),
            if (small.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(small, style: const TextStyle(fontSize: 13.5, color: Color(0xFFD8DEF0), height: 1.3))),
            if (st == 'pending' && n > 1) ...[
              const SizedBox(height: DS.s4),
              Row(children: [
                for (final (i, s) in road.steps.indexed)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == n - 1 ? 0 : DS.s2),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(height: 6, decoration: BoxDecoration(color: s.state == 'done' ? const Color(0xFFE9C46A) : s.state == 'now' ? const Color(0xFF9C8A5A) : const Color(0x40FFFFFF), borderRadius: BorderRadius.circular(3))),
                        const SizedBox(height: DS.s2),
                        m.Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                      ]),
                    ),
                  ),
              ]),
            ],
          ]),
        ),
        // (3.262.0) approved with other days than he asked: given, not given, back to work, what was written
        if (q.type == 'leave' && GivenCard.of(q.raw) && st != 'cancelled') GivenCard(key: const Key('myreq-given'), given: q.raw['given'], waiting: st == 'pending'),
        // (3.218.0) Send back with a question: what was asked, his answers – and his answer to the question that waits
        if ((q.raw['talk'] as List? ?? const []).isNotEmpty) ...[
          const SizedBox(height: DS.s4),
          Container(
            key: const Key('myreq-talk'),
            padding: EdgeInsets.fromLTRB(DS.card(w) + 3, DS.s4, DS.card(w) + 3, DS.s3),
            decoration: sk.box(radius: 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text('Questions and answers', mr: 'प्रश्न आणि उत्तरे', style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: sk.ink)),
              const SizedBox(height: DS.s3),
              TalkView(talk: talkOf(q.raw), ask: askOf(q.raw), mine: true),
              // (3.240.0, rcl-hr #278) a punch from outside asked about too – his answer (myReqAnswer kind outside_punch)
              if (q.raw['ask'] is Map && q.status == 'pending')
                AnswerBox(key: Key('myreq-answer-${q.id}'), ask: widget.ask, kind: q.type == 'leave' ? 'leave' : q.type == 'reg' ? 'regularize' : 'outside_punch', id: q.raw['id'], asker: '${(q.raw['ask'] as Map)['name'] ?? ''}', onSent: _answered),
            ]),
          ),
        ],
        const SizedBox(height: DS.s4),
        // what was asked
        Container(
          padding: EdgeInsets.fromLTRB(DS.card(w) + 3, DS.s3, DS.card(w) + 3, DS.s1),
          decoration: sk.box(radius: 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (q.type == 'reg' && rec != null)
              Padding(
                padding: const EdgeInsets.only(top: DS.s1, bottom: DS.s3),
                child: Row(children: [
                  Expanded(child: _box('myreq-recorded', _t('Recorded', 'नोंद'), ['IN ${'${rec['in'] ?? ''}'.isEmpty ? '–' : rec['in']}', 'OUT ${'${rec['out'] ?? ''}'.isEmpty ? '–' : rec['out']}'].join(' · '), false)),
                  const SizedBox(width: DS.s3),
                  Expanded(child: _box('myreq-asked', _t('Asked', 'मागितले'), [if ('${q.raw['in_time'] ?? ''}'.isNotEmpty) 'IN ${q.raw['in_time']}', if ('${q.raw['out_time'] ?? ''}'.isNotEmpty) 'OUT ${q.raw['out_time']}'].join(' · '), true)),
                ]),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: DS.s1, bottom: DS.s3),
                child: Row(children: [
                  Container(width: 50, height: 50, alignment: Alignment.center, decoration: BoxDecoration(color: sk.tint(c, soft).$2, borderRadius: BorderRadius.circular(15)), child: Icon(icon, size: 24, color: sk.tint(c, soft).$1)),
                  const SizedBox(width: DS.s3),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      m.Text(q.type == 'leave' ? '${q.title} · ${leaveDays(q.raw).split(' · ').last}' : q.title, style: TextStyle(fontFamily: 'Montserrat', fontSize: 16.5, fontWeight: FontWeight.w800, color: sk.ink)),
                      m.Text(q.type == 'leave' ? _range() : q.dates, style: TextStyle(fontSize: 14, color: sk.muted)),
                    ]),
                  ),
                ]),
              ),
            Container(height: 1, color: sk.hair),
            row('myreq-applied', 'Applied on', 'अर्जाची तारीख', m.Text(docWhen(q.applied, time: true), style: strong)),
            if (q.type == 'outside' && '${q.raw['place'] ?? ''}'.isNotEmpty) row('myreq-place', 'Place', 'ठिकाण', m.Text('${q.raw['distance'] ?? ''}'.isEmpty ? '${q.raw['place']}' : _t('${q.raw['distance']} from ${q.raw['place']}', '${q.raw['place']} पासून ${q.raw['distance']}'), style: strong)),
            row('myreq-reason', 'Reason', 'कारण', m.Text('${q.raw['reason'] ?? ''}'.isEmpty ? '–' : '${q.raw['reason']}', style: strong), last: q.type == 'outside'),
            if (q.type != 'outside')
              row(
                'myreq-files',
                files.length > 1 ? 'Attachments' : 'Attachment',
                'कागद',
                q.type == 'leave' && !filesRead
                    ? const Align(alignment: Alignment.centerLeft, child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                    : files.isEmpty
                        ? Text('None', mr: 'नाही', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.faint))
                        : Column(mainAxisSize: MainAxisSize.min, children: [
                            for (final (i, f) in files.indexed)
                              GestureDetector(
                                key: Key('myreq-file-$i'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _view(i),
                                child: Padding(
                                  padding: EdgeInsets.only(bottom: i == files.length - 1 ? 0 : DS.s2),
                                  child: Row(children: [
                                    Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(10)), child: Icon('${f['mime']}'.contains('pdf') ? Icons.picture_as_pdf_rounded : Icons.image_outlined, size: 20, color: sk.muted)),
                                    const SizedBox(width: DS.s2),
                                    Expanded(child: m.Text('${f['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: strong)),
                                    Text('View', mr: 'पहा', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: sk.dark ? const Color(0xFFD9BE7E) : const Color(0xFFA9741A))),
                                  ]),
                                ),
                              ),
                          ]),
                last: true,
              ),
          ]),
        ),
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
        const SizedBox(height: DS.s4),
        // its history
        Container(
          key: const Key('myreq-history'),
          padding: EdgeInsets.fromLTRB(DS.card(w) + 3, DS.s4, DS.card(w) + 3, DS.s2),
          decoration: sk.box(radius: 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(q.type == 'leave' ? 'Approval history' : 'Status timeline', mr: q.type == 'leave' ? 'मंजुरीचा इतिहास' : 'स्थिती', style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(height: DS.s3),
            for (final (i, e) in timeline.indexed) _step(e, i == timeline.length - 1),
          ]),
        ),
      ]),
    );
  }

  String _range() {
    final a = '${q.raw['from'] ?? ''}', b = '${q.raw['to'] ?? a}';
    return a == b || b.isEmpty ? _day(a, year: true) : '${_day(a)} – ${_day(b, year: true)}';
  }

  Widget _box(String key, String label, String v, bool asked) {
    final (Color c, Color bg) = asked ? sk.tint(const Color(0xFF8A5A00), const Color(0xFFFFF8E6)) : (sk.muted, sk.blank);
    return Container(
      key: Key(key),
      padding: const EdgeInsets.all(DS.s3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: asked ? Border.all(color: const Color(0xFFDDAD40).withValues(alpha: .55)) : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        m.Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c)),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(v.isEmpty ? '–' : v, maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink))),
      ]),
    );
  }

  Widget _step(({String title, String sub, String note, String state}) e, bool last) {
    const gold = Color(0xFFDDAD40);
    final bad = e.state == 'bad', now = e.state == 'now', todo = e.state == 'todo';
    final dot = Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: e.state == 'done' ? sk.fill : null,
        color: bad ? const Color(0xFFE5484D) : e.state == 'done' ? null : sk.card,
        border: Border.all(color: todo ? (sk.cardLine ?? sk.line) : bad ? const Color(0xFFE5484D) : gold, width: 2),
      ),
      child: Icon(e.state == 'done' ? Icons.check_rounded : bad ? Icons.close_rounded : now ? Icons.schedule_rounded : Icons.circle_outlined, size: 16, color: e.state == 'done' ? Sk.goldInk : bad ? Colors.white : now ? gold : sk.faint),
    );
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: 30, child: Column(children: [dot, if (!last) Expanded(child: Container(width: 2, color: todo || now ? sk.hair : gold.withValues(alpha: .7)))])),
        const SizedBox(width: DS.s3),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? DS.s2 : DS.s4, top: 3),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(e.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: now ? (sk.dark ? const Color(0xFFD9BE7E) : const Color(0xFFA9741A)) : bad ? (sk.dark ? const Color(0xFFFF7A70) : const Color(0xFFC22A1B)) : todo ? sk.faint : sk.ink)),
              if (e.sub.isNotEmpty) m.Text(e.sub, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.3)),
              if (e.note.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: DS.s2),
                  padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2 + 2),
                  decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(14)),
                  child: m.Text('“${e.note}”', style: TextStyle(fontSize: 13.5, height: 1.35, color: sk.ink)),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}
