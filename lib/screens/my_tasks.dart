/// (3.267.0 – his words of 29-12-2026: "my task madhe je mala dilet te aani mi dilele … 2 weg wegle"; "task made attach photo pdf te pn compulsory nahi"; his approved pictures
/// "My tasks: two separate screens") MY TASKS:
///  · My tasks – the one-time work given to him: Pending · Overdue · In review · Completed, search, "Mark as done"; under them his daily work ("2 of 5 completed");
///  · Assigned by me – only for who has people under him: the same four counts, By task / By person, Remind, Review, "Assign a task";
///  · [TaskScreen] – ONE task: what was asked and its files, what was done, its road, chat; the giver accepts it or sends it back.
/// rcl-hr decides everything (`workTasks`, `workTaskRemind`, `workTaskDecide` … of lib/act_work.js); the daily work's report and the team's day stay in my_work.dart / work_team.dart.
library;

import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/attend.dart' show indiaTime;
import '../core/ds.dart';
import '../core/my_work.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/royal_kit.dart';
import '../ui/t.dart';
import '../ui/theme.dart' show royal;
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'messages.dart' show ChatScreen;
import 'my_work.dart';
import 'work_team.dart' show GiveTaskScreen, TeamWorkScreen, WorkFiles, WorkSummaryScreen;

DateTime? _ind(String at) => DateTime.tryParse(at)?.toUtc().add(const Duration(hours: 5, minutes: 30));
String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "today", "yesterday", "31 December" beside [today]
String taskDay(String ymd, String today) {
  final a = DateTime.tryParse('${ymd}T00:00:00Z'), b = DateTime.tryParse('${today}T00:00:00Z');
  if (a == null) return ymd;
  return switch (b == null ? 99 : a.difference(b).inDays) { 0 => wt('today', 'आज', 'आज'), -1 => wt('yesterday', 'काल', 'कल'), 1 => wt('tomorrow', 'उद्या', 'कल'), _ => dayName(ymd) };
}

String _when(String at, String today) {
  final d = _ind(at);
  return d == null ? '' : '${taskDay(_ymd(d), today)} ${indiaTime(at)}';
}

String _cap(String x) => x.isEmpty ? x : '${x[0].toUpperCase()}${x.substring(1)}';
bool _open(Map t) => ws(t['status']) == 'open';

/// pending (open) · overdue · review · completed
String taskGroup(Map t) => switch (ws(t['status'])) { 'open' => t['over'] == true ? 'overdue' : 'pending', 'done' => 'review', 'accepted' => 'completed', _ => 'off' };

(String, String) taskState(Map t, bool given) => switch (taskGroup(t)) {
      'overdue' => (wt('Overdue', 'मुदत संपली', 'समय बीता'), 'r'),
      'review' => (given ? wt('To review', 'तपासायचे', 'जाँचना है') : wt('In review', 'तपासणीत', 'जाँच में'), 'b'),
      'completed' => (wt('Completed', 'पूर्ण', 'पूरा'), 'g'),
      'off' => (wt('Taken back', 'परत घेतले', 'वापस लिया'), ''),
      _ => t['back'] is Map ? (wt('Sent back', 'परत पाठवले', 'वापस भेजा'), 'r') : (wt('Pending', 'बाकी', 'बाकी'), 'y'),
    };

String _files(Map d) => [if (wn(d['photos']) > 0) photosWord(wn(d['photos']).round()), if (wn(d['pdfs']) > 0) '${wn(d['pdfs']).round()} PDF'].join(' • ');

/// the small line of a card: when it is due, when it was done
String taskWhen(Map t, String today) => switch (taskGroup(t)) {
      'review' => [wt('Completed ${_when(ws(wm(t['done'])['at']), today)}', '${_when(ws(wm(t['done'])['at']), today)} ला पूर्ण', '${_when(ws(wm(t['done'])['at']), today)} पूरा'), _files(wm(t['done']))].where((x) => x.isNotEmpty).join(' • '),
      'completed' => wt('Closed ${_when(ws(t['closed_at']), today)}', '${_when(ws(t['closed_at']), today)} ला बंद', '${_when(ws(t['closed_at']), today)} बंद'),
      'off' => _cap(_when(ws(t['closed_at']), today)),
      _ => wt('Due ${taskDay(ws(t['due']), today)}', '${_cap(taskDay(ws(t['due']), today))} पर्यंत', '${_cap(taskDay(ws(t['due']), today))} तक'),
    };

class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key, required this.ask, this.task = 0, this.given = false});
  final HrAsk ask;

  /// a notification of one task: that task is opened
  final int task;

  /// "Assigned by me" stands open
  final bool given;
  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  late bool given = widget.given;
  Map? daily; // myWork – his daily work
  final Map<bool, Map> lists = {}; // workTasks of each side
  String err = '', at = 'pending', q = '', due = '';
  bool byPerson = false;
  final find = TextEditingController();
  final Set<int> told = {};
  int telling = 0;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  @override
  void dispose() {
    find.dispose();
    super.dispose();
  }

  Future<void> _load({bool first = false}) async {
    try {
      final side = given, r = await Future.wait([
        widget.ask({'action': 'workTasks', 'side': side ? 'given' : 'mine'}),
        if (!side) widget.ask({'action': 'myWork'}),
      ]);
      if (!mounted) return;
      setState(() {
        lists[side] = r[0];
        if (!side) daily = r[1];
        err = '';
      });
      if (first && widget.task > 0) {
        final t = wl(r[0]['rows']).where((x) => wn(x['id']) == widget.task).firstOrNull;
        if (t != null) await _show(t);
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  void _side(String k) {
    setState(() {
      given = k == 'given';
      at = 'pending';
      q = due = '';
      find.clear();
      byPerson = false;
      err = '';
    });
    unawaited(_load());
  }

  Future<void> _show(Map t) async {
    final r = await Navigator.of(context).push<bool>(hrRoute<bool>(TaskScreen(ask: widget.ask, task: t, given: given, today: ws(lists[given]?['today']))));
    if (r == true && mounted) unawaited(_load());
  }

  Future<void> _report(Map x, {bool task = false, String day = ''}) async {
    await Navigator.of(context).push<Map>(hrRoute<Map>(WorkReportScreen(ask: widget.ask, what: x, task: task, day: day)));
    if (mounted) unawaited(_load());
  }

  Future<void> _remind(Map t) async {
    final id = wn(t['id']).round();
    setState(() => telling = id);
    final ok = await remindTask(context, widget.ask, t);
    if (mounted) {
      setState(() {
        telling = 0;
        if (ok) told.add(id);
      });
    }
  }

  Future<void> _give({Map to = const {}}) async {
    final ok = await Navigator.of(context).push<bool>(hrRoute<bool>(GiveTaskScreen(ask: widget.ask, to: to)));
    if (ok == true && mounted) unawaited(_load());
  }

  /// what the search and the filter leave
  List<Map> get _rows {
    final j = lists[given] ?? const {}, today = DateTime.tryParse('${ws(j['today'])}T00:00:00Z'), s = q.toLowerCase();
    return [
      for (final t in wl(j['rows']))
        if ((s.isEmpty || '${t['what']} ${wm(t['who'])['name']} ${wm(t['who'])['code']} ${t['by']}'.toLowerCase().contains(s)) &&
            (due.isEmpty || today == null || (DateTime.tryParse('${ws(t['due'])}T00:00:00Z')?.difference(today).inDays ?? 999) <= (due == 'today' ? 0 : due == 'week' ? 7 : 30)))
          t,
    ];
  }

  Future<void> _filter() async {
    final v = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      builder: (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s2), child: m.Text(wt('Due date', 'मुदत', 'अंतिम तारीख'), style: royal(18, sk.ink))),
        for (final (k, t) in [('', wt('Any date', 'कोणतीही तारीख', 'कोई भी तारीख')), ('today', wt('Due till today', 'आजपर्यंतची', 'आज तक')), ('week', wt('Due within 7 days', '7 दिवसांत', '7 दिनों में')), ('month', wt('Due within 30 days', '30 दिवसांत', '30 दिनों में'))])
          ListTile(key: Key('mt-due-$k'), contentPadding: const EdgeInsets.symmetric(horizontal: DS.s5), title: m.Text(t, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)), trailing: due == k ? Icon(Icons.check_circle_rounded, color: waitInk()) : null, onTap: () => Navigator.of(c).pop(k)),
        const SizedBox(height: DS.s4),
      ]),
    );
    if (v != null && mounted) setState(() => due = v);
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final j = lists[given], give = [...lists.values].any((x) => wm(x['may'])['give'] == true), rows = _rows, pad = DS.page(MediaQuery.sizeOf(context).width);
    int n(String g) => rows.where((t) => taskGroup(t) == g).length;
    final shown = [for (final t in rows) if (at == 'pending' ? _open(t) : taskGroup(t) == at || at == 'completed' && taskGroup(t) == 'off') t];
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: given ? wt('Assigned by me', 'मी दिलेली कामे', 'मेरे दिए काम') : wt('My tasks', 'माझी कामे', 'मेरे काम'), sub: given ? wt('Tasks you gave to your team', 'तुम्ही टीमला दिलेली कामे', 'टीम को दिए काम') : wt('Tasks given to you', 'तुम्हाला दिलेली कामे', 'आपको दिए काम')),
      floatingActionButton: given && give ? SizedBox(width: 188, child: rkButton(wt('Assign a task', 'काम द्या', 'काम दें'), key: const Key('mt-give'), icon: Icons.add_rounded, height: 52, onTap: _give)) : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('mt-page'), physics: const AlwaysScrollableScrollPhysics(), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, (given ? 96 : DS.s8) + MediaQuery.paddingOf(context).bottom), children: [
          if (give || widget.given)
            Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: rkSeg([('mine', Icons.assignment_ind_rounded, wt('My tasks', 'माझी कामे', 'मेरे काम')), ('given', Icons.assignment_turned_in_rounded, wt('Assigned by me', 'मी दिलेली', 'मेरे दिए'))], given ? 'given' : 'mine', _side, prefix: 'mt-s-')),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('mt-err'))),
          if (j == null && err.isEmpty) const SkeletonList(),
          if (j != null) ...[
            rkCounts([
              ('pending', rows.where(_open).length, wt('Pending', 'बाकी', 'बाकी'), waitInk()),
              ('overdue', n('overdue'), wt('Overdue', 'मुदत संपली', 'समय बीता'), lateInk()),
              ('review', n('review'), given ? wt('To review', 'तपासायचे', 'जाँचना है') : wt('In review', 'तपासणीत', 'जाँच में'), sk.ink),
              ('completed', n('completed'), wt('Completed', 'पूर्ण', 'पूरे'), doneInk()),
            ], at, (k) => setState(() => at = k), prefix: 'mt-n-'),
            const SizedBox(height: DS.s3),
            _search(),
            if (given) Padding(padding: const EdgeInsets.only(top: DS.s2), child: rkChips([('task', wt('By task', 'कामानुसार', 'काम से')), ('person', wt('By person', 'व्यक्तीनुसार', 'व्यक्ति से'))], byPerson ? 'person' : 'task', (k) => setState(() => byPerson = k == 'person'), prefix: 'mt-by-')),
            const SizedBox(height: DS.s2 + 2),
            if (given && byPerson)
              ..._people(rows)
            else ...[
              if (shown.isEmpty) _none(),
              for (final t in shown) _card(t, ws(j['today'])),
            ],
            if (!given) ..._daily(),
            if (given) ..._team(),
          ],
        ]),
      ),
    );
  }

  Widget _none() => Container(
        key: const Key('mt-none'),
        padding: const EdgeInsets.all(DS.s4),
        margin: const EdgeInsets.only(bottom: DS.s3),
        decoration: sk.box(radius: 22),
        child: m.Text(
            q.isNotEmpty || due.isNotEmpty
                ? wt('Nothing matches your search.', 'शोधल्याप्रमाणे काही नाही.', 'खोज से कुछ नहीं मिला।')
                : switch (at) { 'overdue' => wt('Nothing is overdue.', 'मुदत संपलेले काही नाही.', 'कुछ भी समय से बाहर नहीं।'), 'review' => wt('Nothing is waiting for review.', 'तपासायचे काही नाही.', 'जाँचने को कुछ नहीं।'), 'completed' => wt('No completed task yet.', 'अजून पूर्ण झालेले काम नाही.', 'अभी कोई पूरा काम नहीं।'), _ => given ? wt('No pending task. Assign one below.', 'बाकी काम नाही. खालून काम द्या.', 'कोई बाकी काम नहीं। नीचे से काम दें।') : wt('No pending task.', 'बाकी काम नाही.', 'कोई बाकी काम नहीं।') },
            style: TextStyle(fontSize: 14, color: sk.muted, height: 1.4)),
      );

  Widget _search() => Container(
        constraints: const BoxConstraints(minHeight: 50),
        decoration: sk.box(radius: 25),
        padding: const EdgeInsets.only(left: DS.s4, right: DS.s1),
        child: Row(children: [
          Icon(Icons.search_rounded, size: 21, color: sk.muted),
          const SizedBox(width: DS.s2 + 2),
          Expanded(child: TextField(key: const Key('mt-q'), controller: find, onChanged: (v) => setState(() => q = v.trim()), textInputAction: TextInputAction.search, style: TextStyle(fontSize: 14.5, color: sk.ink), decoration: InputDecoration(isCollapsed: true, contentPadding: const EdgeInsets.symmetric(vertical: 14), border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: given ? wt('Search a task or a person', 'काम किंवा व्यक्ती शोधा', 'काम या व्यक्ति खोजें') : wt('Search a task', 'काम शोधा', 'काम खोजें'), hintStyle: TextStyle(fontSize: 14, color: sk.muted)))),
          IconButton(key: const Key('mt-filter'), tooltip: wt('Filter', 'Filter', 'Filter'), onPressed: _filter, icon: Badge(isLabelVisible: due.isNotEmpty, smallSize: 9, backgroundColor: const Color(0xFFD9A93F), child: Icon(Icons.tune_rounded, size: 21, color: sk.ink))),
        ]),
      );

  Widget _card(Map t, String today) {
    final w = wm(t['who']), name = ws(w['name']).isEmpty ? ws(t['by']) : ws(w['name']), st = taskState(t, given), g = taskGroup(t), id = wn(t['id']).round();
    final tight = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 270; // a narrow phone / big letters: the state under the name
    final Widget? act = !given
        ? _open(t)
            ? rkButton(wt('Mark as done', 'पूर्ण झाले', 'पूरा हुआ'), key: Key('mt-done-$id'), height: 44, size: 13.5, onTap: () => _report(t, task: true))
            : null
        : g == 'review'
            ? rkButton(wt('Review', 'तपासा', 'जाँचें'), key: Key('mt-review-$id'), height: 44, size: 13.5, onTap: () => _show(t))
            : g == 'overdue' || (_open(t) && t['today'] != true && t['back'] is! Map ? false : _open(t))
                ? rkButton(told.contains(id) ? wt('Reminded', 'आठवण दिली', 'याद दिलाया') : wt('Remind', 'आठवण द्या', 'याद दिलाएँ'), key: Key('mt-remind-$id'), kind: RK.line, icon: Icons.notifications_active_rounded, height: 44, size: 13.5, busy: telling == id, onTap: telling > 0 || told.contains(id) ? null : () => _remind(t))
                : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('mt-t-$id'),
          borderRadius: BorderRadius.circular(24),
          onTap: () => _show(t),
          child: Ink(
            decoration: sk.box(radius: 24),
            padding: const EdgeInsets.all(DS.s4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                rkFace(name, ws(w['photo'])),
                const SizedBox(width: DS.s3),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text(ws(t['what']), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3)),
                    const SizedBox(height: 2),
                    m.Text(given ? wt('Assigned to $name', '$name यांना दिले', '$name को दिया') : wt('Assigned by $name', '$name यांनी दिले', '$name ने दिया'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted)),
                  ]),
                ),
                if (!tight) ...[const SizedBox(width: DS.s2), rkTag(st.$1, st.$2)],
              ]),
              if (tight) Padding(padding: const EdgeInsets.only(top: DS.s2), child: Align(alignment: Alignment.centerLeft, child: rkTag(st.$1, st.$2))),
              if (_open(t) && t['back'] is Map) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text('“${wm(t['back'])['why']}”', maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: lateInk(), height: 1.35))),
              const SizedBox(height: DS.s3),
              Row(children: [
                Icon(Icons.event_rounded, size: 19, color: waitInk()),
                const SizedBox(width: DS.s2),
                Expanded(child: m.Text([taskWhen(t, today), if (wn(t['papers']) > 0 && _open(t)) wt('${wn(t['papers']).round()} attached', '${wn(t['papers']).round()} जोडलेले', '${wn(t['papers']).round()} जुड़े')].join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: g == 'overdue' ? lateInk() : sk.muted, height: 1.3))),
                if (act != null) ...[const SizedBox(width: DS.s2), Flexible(flex: 0, child: SizedBox(width: MediaQuery.sizeOf(context).width < 330 ? 104 : 132, child: act))],
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  /// the same list, a person a card: how much is completed, pending, overdue – pressed: his tasks
  List<Widget> _people(List<Map> rows) {
    final by = <String, List<Map>>{};
    for (final t in rows.where((t) => taskGroup(t) != 'off')) {
      (by[ws(wm(t['who'])['id'])] ??= []).add(t);
    }
    final l = by.values.toList()..sort((a, b) => b.where(_open).length - a.where(_open).length);
    if (l.isEmpty) return [_none()];
    return [
      for (final p in l)
        () {
          final w = wm(p.first['who']), c = p.where((t) => taskGroup(t) == 'completed').length, o = p.where((t) => taskGroup(t) == 'overdue').length, e = p.length - c - o;
          Widget part(int n, Color k) => n == 0 ? const SizedBox.shrink() : Expanded(flex: n, child: Container(height: 8, color: k));
          return Padding(
            padding: const EdgeInsets.only(bottom: DS.s3),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: Key('mt-p-${w['code']}'),
                borderRadius: BorderRadius.circular(24),
                onTap: () => setState(() {
                  byPerson = false;
                  find.text = q = ws(w['name']);
                  at = e + o > 0 ? 'pending' : 'completed';
                }),
                child: Ink(
                  decoration: sk.box(radius: 24),
                  padding: const EdgeInsets.all(DS.s4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      rkFace(ws(w['name']), ws(w['photo'])),
                      const SizedBox(width: DS.s3),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(ws(w['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink)), m.Text(p.length == 1 ? wt('1 task', '1 काम', '1 काम') : wt('${p.length} tasks', '${p.length} कामे', '${p.length} काम'), style: TextStyle(fontSize: 13, color: sk.muted))])),
                      Icon(Icons.chevron_right_rounded, size: 22, color: sk.faint),
                    ]),
                    const SizedBox(height: DS.s3),
                    ClipRRect(borderRadius: BorderRadius.circular(4), child: Row(children: [part(c, kDone), part(e, const Color(0xFFE3B24C)), part(o, const Color(0xFFD93A2E))])),
                    const SizedBox(height: DS.s2),
                    Wrap(alignment: WrapAlignment.spaceBetween, spacing: DS.s2, children: [
                      m.Text(wt('$c completed', '$c पूर्ण', '$c पूरे'), style: TextStyle(fontSize: 13, color: doneInk())),
                      m.Text(wt('$e pending', '$e बाकी', '$e बाकी'), style: TextStyle(fontSize: 13, color: waitInk())),
                      m.Text(wt('$o overdue', '$o मुदत संपली', '$o समय बीता'), style: TextStyle(fontSize: 13, color: lateInk())),
                    ]),
                  ]),
                ),
              ),
            ),
          );
        }(),
    ];
  }

  /* ───────── his daily work: the duties of his role ───────── */
  List<Widget> _daily() {
    final j = daily ?? const {}, items = wl(j['items']), back = wl(j['back']), off = ws(j['off']), day = ws(j['day']), done = items.where((i) => i['rep'] is Map).length, by = indiaTime(ws(j['by'])), may = wm(j['may']);
    return [
      if (items.isNotEmpty || off.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(2, DS.s2, 2, DS.s2 + 2),
          child: Row(children: [
            m.Text(wt('Daily work', 'रोजचे काम', 'रोज़ का काम'), style: royal(18, sk.ink)),
            const SizedBox(width: DS.s2),
            if (off.isEmpty) Expanded(child: m.Text(wt('$done of ${items.length} completed', '${items.length} पैकी $done पूर्ण', '${items.length} में से $done पूरे'), key: const Key('mt-daily'), textAlign: TextAlign.end, style: TextStyle(fontSize: 13, color: sk.muted))),
          ]),
        ),
      if (off.isNotEmpty)
        Container(key: const Key('mw-off'), margin: const EdgeInsets.only(bottom: DS.s3), padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 22), child: m.Text(off == 'holiday' ? wt('Holiday – no daily work today.', 'सुट्टी – आज रोजचे काम नाही.', 'छुट्टी – आज रोज़ का काम नहीं।') : wt('Weekly off – no daily work today.', 'Weekly off – आज रोजचे काम नाही.', 'Weekly off – आज रोज़ का काम नहीं।'), style: TextStyle(fontSize: 14, color: sk.muted)))
      else ...[
        if (items.isNotEmpty && done < items.length && by.isNotEmpty)
          Padding(padding: const EdgeInsets.fromLTRB(2, 0, 2, DS.s2 + 2), child: m.Text(j['over'] == true ? wt('The time is over. Submit it now – it will be marked late.', 'वेळ संपली. आता पाठवा – उशिरा अशी नोंद होईल.', 'समय बीत गया। अभी भेजें – देर से दर्ज होगा।') : wt('Submit by $by', '$by पर्यंत पाठवा', '$by तक भेजें'), key: const Key('mt-by'), style: TextStyle(fontSize: 13, color: j['over'] == true ? lateInk() : sk.muted))),
        for (final i in items) workRow(key: Key('mw-i-${i['id']}'), look: workLook(i), name: dutyName(i), sub: i['rep'] is Map ? repLine(i, i['rep'] as Map) : dutyNeeds(i), end: workState(i['rep'] is Map ? i['rep'] as Map : null), onTap: () => _report(i, day: day)),
      ],
      for (final b in back) ...[
        Padding(padding: const EdgeInsets.fromLTRB(2, DS.s2, 2, DS.s2), child: m.Text(wt('Not submitted on ${workDay(ws(b['day']))} – you can still submit it today', '${workDay(ws(b['day']))} चे राहिले – आज अजून पाठवता येईल'), key: Key('mw-back-${b['day']}'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: waitInk()))),
        for (final i in wl(b['items']).where((x) => x['rep'] is! Map)) workRow(key: Key('mw-b-${i['id']}'), look: workLook(i), name: dutyName(i), sub: dutyNeeds(i), end: workState(null), onTap: () => _report(i, day: ws(b['day']))),
      ],
      const SizedBox(height: DS.s2),
      if (items.isNotEmpty) _way('mw-score', Icons.donut_large_rounded, wt('My monthly score', 'माझा महिन्याचा score', 'मेरा महीने का score'), () => WorkScoreScreen(ask: widget.ask)),
      if (may['summary'] == true) _way('mw-sum', Icons.summarize_rounded, wt('Yesterday\'s work – all sites', 'कालचे काम – सगळ्या sites'), () => WorkSummaryScreen(ask: widget.ask)),
    ];
  }

  List<Widget> _team() => [
        const SizedBox(height: DS.s2),
        _way('mw-team', Icons.groups_rounded, wt('Daily work of my team', 'माझ्या टीमचे रोजचे काम', 'मेरी टीम का रोज़ का काम'), () => TeamWorkScreen(ask: widget.ask)),
      ];

  Widget _way(String k, IconData i, String text, Widget Function() page) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s2 + 2),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key(k),
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.of(context).push(hrRoute<void>(page())),
            child: Ink(
              decoration: sk.box(radius: 20),
              padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s3 + 2),
              child: Row(children: [Icon(i, size: 22, color: waitInk()), const SizedBox(width: DS.s3), Expanded(child: m.Text(text, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink))), Icon(Icons.chevron_right_rounded, size: 21, color: sk.faint)]),
            ),
          ),
        ),
      );
}

/// "Remind" – at most once an hour (the server's). true = he was reminded
Future<bool> remindTask(BuildContext context, HrAsk ask, Map t) async {
  final n = ws(wm(t['who'])['name']);
  try {
    final r = await ask({'action': 'workTaskRemind', 'id': t['id']});
    if (context.mounted) toast(context, r['again'] == true ? wt('$n was reminded within the last hour.', '$n यांना गेल्या तासात आठवण दिली आहे.', '$n को पिछले घंटे में याद दिलाया गया।') : wt('Reminder sent to $n.', '$n यांना आठवण पाठवली.', '$n को याद दिलाया।'));
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errText(e), bad: true);
    return false;
  }
}

/* ───────────────────────── ONE TASK ───────────────────────── */
class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key, required this.ask, required this.task, this.given = false, this.today = ''});
  final HrAsk ask;
  final Map task;
  final bool given;
  final String today;
  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final note = TextEditingController();
  bool busy = false, back = false;
  String err = '';
  Map get t => widget.task;
  bool get review => widget.given && ws(t['status']) == 'done';

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _run(Map<String, dynamic> body, String said) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask(body);
      if (!mounted) return;
      toast(context, said);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  Future<void> _decide(bool ok) async {
    if (!ok && !back) return setState(() => back = true); // the reason first
    if (!ok && note.text.trim().length < 3) return setState(() => err = wt('Write what is still to be done.', 'अजून काय करायचे ते लिहा.', 'अभी क्या बाकी है, लिखें।'));
    await _run({'action': 'workTaskDecide', 'id': t['id'], 'ok': ok, 'note': note.text.trim()}, ok ? wt('Accepted. The task is closed.', 'स्वीकारले. काम बंद झाले.', 'स्वीकार किया। काम बंद हुआ।') : wt('Sent back.', 'परत पाठवले.', 'वापस भेजा।'));
  }

  Future<void> _cancel() async {
    if (!await ask(context, wt('Take back this task?', 'हे काम परत घ्यायचे?', 'यह काम वापस लें?'), '${t['what']}\n\n${wt('${wm(t['who'])['name']} will be informed.', '${wm(t['who'])['name']} यांना कळवले जाईल.', '${wm(t['who'])['name']} को बताया जाएगा।')}', yes: wt('Take back', 'परत घ्या', 'वापस लें'), danger: true) || !mounted) return;
    await _run({'action': 'workTaskCancel', 'id': t['id']}, wt('Task taken back.', 'काम परत घेतले.', 'काम वापस लिया।'));
  }

  Future<void> _done() async {
    final r = await Navigator.of(context).push<Map>(hrRoute<Map>(WorkReportScreen(ask: widget.ask, what: t, task: true)));
    if (r != null && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final w = wm(t['who']), name = ws(w['name']).isEmpty ? ws(t['by']) : ws(w['name']), first = name.split(' ').first, d = wm(t['done']), st = taskState(t, widget.given), pad = DS.page(MediaQuery.sizeOf(context).width), open = _open(t);
    final has = wn(d['photos']) + wn(d['pdfs']) > 0 || d['voice'] == true;
    Widget card(Key k, List<Widget> l) => Container(key: k, margin: const EdgeInsets.only(bottom: DS.s3), padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l));
    final foot = review || (open && !widget.given) || (open && widget.given);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: sk.bg,
        appBar: RoyalHead(title: review ? wt('Review task', 'काम तपासा', 'काम जाँचें') : wt('Task', 'काम', 'काम')),
        bottomNavigationBar: !foot
            ? null
            : Container(
                decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.cardLine ?? const Color(0xFFEFE6CC)))),
                padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s3 + MediaQuery.viewPaddingOf(context).bottom),
                child: review
                    ? Row(children: [
                        Expanded(child: rkButton(wt('Send back', 'परत पाठवा', 'वापस भेजें'), key: const Key('wa-no'), kind: RK.red, height: 52, busy: busy && back, onTap: busy ? null : () => _decide(false))),
                        const SizedBox(width: DS.s3),
                        Expanded(child: back ? rkButton(wt('Cancel', 'नको', 'रद्द'), key: const Key('wa-cancel'), kind: RK.line, height: 52, onTap: busy ? null : () => setState(() => back = false)) : rkButton(wt('Accept', 'स्वीकारा', 'स्वीकारें'), key: const Key('wa-yes'), height: 52, busy: busy, onTap: () => _decide(true))),
                      ])
                    : widget.given
                        ? Row(children: [
                            Expanded(child: rkButton(wt('Take back', 'परत घ्या', 'वापस लें'), key: const Key('mt-off'), kind: RK.red, height: 52, onTap: busy ? null : _cancel)),
                            const SizedBox(width: DS.s3),
                            Expanded(
                                child: rkButton(wt('Remind', 'आठवण द्या', 'याद दिलाएँ'), key: const Key('mt-remind'), icon: Icons.notifications_active_rounded, height: 52, busy: busy, onTap: () async {
                              setState(() => busy = true);
                              await remindTask(context, widget.ask, t);
                              if (mounted) setState(() => busy = false);
                            })),
                          ])
                        : rkButton(wt('Mark as done', 'पूर्ण झाले', 'पूरा हुआ'), key: const Key('mt-mark'), height: 52, size: 16, onTap: _done),
              ),
        body: ListView(key: const Key('wa-page'), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s6), children: [
          card(const Key('mt-what'), [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: m.Text(ws(t['what']), style: royal(18, sk.ink).copyWith(height: 1.3))), const SizedBox(width: DS.s2), rkTag(st.$1, st.$2)]),
            const SizedBox(height: DS.s1),
            m.Text(taskWhen(t, widget.today), style: TextStyle(fontSize: 13.5, color: sk.muted)),
            if (wn(t['papers']) > 0) Padding(padding: const EdgeInsets.only(top: DS.s3), child: WorkFiles(ask: widget.ask, of: {'task': t['id'], 'part': 'given'}, title: wt('Attached', 'जोडलेले', 'जुड़ा हुआ'))),
            Padding(padding: const EdgeInsets.symmetric(vertical: DS.s3), child: Divider(height: 1, color: sk.hair)),
            Row(children: [
              rkFace(name, ws(w['photo'])),
              const SizedBox(width: DS.s3),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink)), m.Text([ws(w['designation']), ws(w['code'])].where((x) => x.isNotEmpty).join(' • '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted))])),
              if (ws(w['id']).isNotEmpty)
                IconButton(
                  key: const Key('mt-chat'),
                  tooltip: wt('Chat about this task', 'या कामाबद्दल chat', 'इस काम पर chat'),
                  style: IconButton.styleFrom(minimumSize: const Size(48, 48), side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: () => Navigator.of(context).push(hrRoute<void>(ChatScreen(ask: widget.ask, withId: ws(w['id']), who: w, topic: {'kind': 'task', 'ref': '${t['id']}'}))),
                  icon: Icon(Icons.chat_bubble_outline_rounded, size: 21, color: sk.ink),
                ),
            ]),
          ]),
          if (ws(d['at']).isNotEmpty)
            card(const Key('mt-update'), [
              m.Text(widget.given ? wt('Update from $first', '$first यांच्याकडून', '$first की ओर से') : wt('Your update', 'तुम्ही पाठवलेले', 'आपका update'), style: royal(16.5, sk.ink)),
              if (ws(d['note']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(ws(d['note']), key: const Key('wa-note'), style: TextStyle(fontSize: 15, color: sk.ink, height: 1.4))),
              if (has) Padding(padding: const EdgeInsets.only(top: DS.s3), child: WorkFiles(ask: widget.ask, of: {'task': t['id'], 'part': 'done'}, title: ws(t['what']))),
              if (!has && ws(d['note']).isEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(wt('Marked as done. No note or photo was added.', 'पूर्ण झाले असे सांगितले. माहिती किंवा photo जोडलेला नाही.', 'पूरा बताया। कोई note या photo नहीं।'), style: TextStyle(fontSize: 14, color: sk.muted))),
            ]),
          if (back) ...[
            Padding(padding: const EdgeInsets.fromLTRB(2, 0, 2, DS.s2), child: m.Text(wt('What is still to be done?', 'अजून काय करायचे आहे?', 'अभी क्या बाकी है?'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink))),
            TextField(key: const Key('wa-why'), controller: note, autofocus: true, enabled: !busy, minLines: 2, maxLines: 6, maxLength: 500, decoration: hrInput(hint: wt('Write here', 'इथे लिहा', 'यहाँ लिखें')).copyWith(counterText: '')),
            const SizedBox(height: DS.s3),
          ],
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('wa-err'))),
          card(const Key('mt-road'), _road(name)),
        ]),
      ),
    );
  }

  /// assigned → completed → (sent back →) … → waiting / closed
  List<Widget> _road(String name) {
    final given = widget.given, me = wt('you', 'तुम्ही', 'आप');
    String by(Map x) => ws(x['name']).isEmpty ? name : ws(x['name']);
    final l = <(String, String, bool)>[
      for (final x in wl(t['road']))
        (switch (ws(x['k'])) {
          'given' => wt('Assigned by ${given ? me : by(x)}', '${given ? me : by(x)} ${given ? 'दिले' : 'यांनी दिले'}', '${given ? me : by(x)} ने दिया'),
          'done' => wt('Completed by ${given ? by(x) : me}', '${given ? by(x) : me} ${given ? 'यांनी पूर्ण केले' : 'पूर्ण केले'}', '${given ? by(x) : me} ने पूरा किया'),
          'back' => wt('Sent back by ${given ? me : by(x)}', '${given ? me : by(x)} ${given ? 'परत पाठवले' : 'यांनी परत पाठवले'}', '${given ? me : by(x)} ने वापस भेजा'),
          'accepted' => wt('Accepted by ${given ? me : by(x)}', '${given ? me : by(x)} ${given ? 'स्वीकारले' : 'यांनी स्वीकारले'}', '${given ? me : by(x)} ने स्वीकारा'),
          _ => wt('Taken back by ${given ? me : by(x)}', '${given ? me : by(x)} ${given ? 'परत घेतले' : 'यांनी परत घेतले'}', '${given ? me : by(x)} ने वापस लिया'),
        }, [_cap(_when(ws(x['at']), widget.today)), if (ws(x['k']) == 'back' && ws(x['note']).isNotEmpty) '“${x['note']}”'].join('\n'), true),
      if (ws(t['status']) == 'done') (given ? wt('Waiting for your review', 'तुम्ही तपासायचे आहे', 'आपकी जाँच बाकी') : wt('Waiting for $name to review', '$name यांनी तपासायचे आहे', '$name की जाँच बाकी'), given ? wt('Accept it to close the task', 'स्वीकारले की काम बंद होईल', 'स्वीकारने पर काम बंद होगा') : '', false),
      if (_open(t)) (given ? wt('Waiting for $name', '$name यांच्याकडे बाकी', '$name के पास बाकी') : wt('Waiting for you', 'तुमच्याकडे बाकी', 'आपके पास बाकी'), _cap(taskWhen(t, widget.today)), false),
    ];
    return [
      for (final (i, x) in l.indexed)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Column(children: [
              Icon(x.$3 ? Icons.check_circle_rounded : Icons.radio_button_checked_rounded, size: 24, color: x.$3 ? const Color(0xFFD9A93F) : sk.ink),
              if (i < l.length - 1) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 2), color: const Color(0x80D9A93F))),
            ]),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 2, bottom: i < l.length - 1 ? DS.s4 : 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(x.$1, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)), if (x.$2.isNotEmpty) m.Text(x.$2, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35))]),
              ),
            ),
          ]),
        ),
    ];
  }
}
