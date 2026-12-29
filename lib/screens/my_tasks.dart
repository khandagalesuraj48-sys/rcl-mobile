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
import '../ui/royal.dart';
import '../ui/royal_kit.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/theme.dart' show royal;
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'messages.dart' show ChatScreen, FileHold, FilesRow, MessagesScreen, askNewWork, openNewWork, taskDue, tickIcon;
import 'my_work.dart';
import 'work_team.dart' show TeamWorkScreen, WorkFiles, WorkSummaryScreen;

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
      'off' => (wt('Withdrawn', 'परत घेतले', 'वापस लिया'), ''),
      _ => t['back'] is Map ? (wt('Sent back', 'परत पाठवले', 'वापस भेजा'), 'r') : (wt('Pending', 'बाकी', 'बाकी'), 'y'),
    };

/// (3.268.0, 29-12-2026 – his words: "new task asign hotil te warti disayla hawet and open nasel kela task tr new as badge asel"; his approved picture 3) not opened by the person it was given to yet – an HR server of before says nothing of it
bool taskNew(Map t) => _open(t) && t.containsKey('opened') && ws(t['opened']).isEmpty;

/// ONE status a card: when it is due while it is open, else where it stands
(String, String) taskPill(Map t, bool given, String today) => switch (taskGroup(t)) {
      'pending' || 'overdue' => taskDue(ws(t['due']), today),
      'review' => (given ? wt('Review', 'तपासा', 'जाँचें') : wt('In review', 'तपासणीत', 'जाँच में'), 'g'),
      _ => taskState(t, given),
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
  const MyTasksScreen({super.key, required this.ask, this.task = 0, this.given = false, this.tab = 'mine'});
  final HrAsk ask;

  /// a notification of one task: that task is opened
  final int task;

  /// "Assigned by me" stands open
  final bool given;

  /// the tab that stands open: mine · people · given · all
  final String tab;
  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  late String tab = widget.given ? 'given' : widget.tab;
  bool get given => tab == 'given';
  int unread = 0; // messages (the tab "People")
  int _fresh = 0; // a new chat / task was made: the people are read again
  Map? daily; // myWork – his daily work
  final Map<bool, Map> lists = {}; // workTasks of each side
  String err = '', at = 'todo', q = '', due = '';
  bool byPerson = false;
  final find = TextEditingController();
  final Set<int> told = {};
  int telling = 0;

  @override
  void initState() {
    super.initState();
    _load(first: true);
    unawaited(widget.ask({'action': 'chatHome'}).then((r) {
      if (mounted && r['unread'] is num) setState(() => unread = (r['unread'] as num).toInt());
    }, onError: (_) {}));
  }

  @override
  void dispose() {
    find.dispose();
    super.dispose();
  }

  /// (3.269.0) how many tasks HE gave are not finished yet (rcl-hr says it with his own list too)
  int get gave {
    final g = lists[true], m = lists[false];
    if (g != null) return wl(g['rows']).where((t) => _open(t) || taskGroup(t) == 'review').length;
    return m?['given'] is num ? (m!['given'] as num).toInt() : 0;
  }

  Future<void> _load({bool first = false}) async {
    if (tab == 'people' || tab == 'all') return;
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
      tab = k;
      at = 'todo';
      q = due = '';
      find.clear();
      byPerson = false;
      err = '';
    });
    unawaited(_load());
  }

  /// opened: the badge goes, and who gave it sees when
  Future<void> _new() async {
    final v = await askNewWork(context);
    if (v == null || !mounted) return;
    await openNewWork(context, widget.ask, v);
    if (!mounted) return;
    setState(() => _fresh++);
    unawaited(_load());
  }

  /// the four parts of one place (3.268.0 – his words: "tab bar warun chat remove krun apan my task madhe he sagle theu"; his approved picture 13)
  Widget _tabs() {
    final all = [...lists.values].any((x) => wm(x['may'])['all'] == true) || widget.tab == 'all';
    final l = [('mine', Icons.task_alt_rounded, wt('My tasks', 'माझी कामे', 'मेरे काम'), 0), ('people', Icons.forum_rounded, wt('Chat', 'Chat', 'Chat'), unread), ('given', Icons.outbox_rounded, wt('Assigned', 'मी दिलेली', 'मेरे दिए'), gave), if (all) ('all', Icons.apartment_rounded, wt('All sites', 'सगळ्या sites', 'सभी sites'), 0)];
    return Container(
      key: const Key('mt-tabs'),
      padding: const EdgeInsets.all(5),
      decoration: sk.box(radius: 23),
      child: Row(children: [
        for (final x in l)
          Expanded(
            child: Semantics(
              button: true,
              selected: tab == x.$1,
              child: GestureDetector(
                key: Key('mt-s-${x.$1}'),
                behavior: HitTestBehavior.opaque,
                onTap: tab == x.$1 ? null : () => _side(x.$1),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 50),
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                  decoration: BoxDecoration(gradient: tab == x.$1 ? (sk.dark ? Royal.graphite : Royal.blue) : null, borderRadius: BorderRadius.circular(18)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                    Stack(clipBehavior: Clip.none, children: [
                      Icon(x.$2, size: 21, color: tab == x.$1 ? Royal.gold : sk.muted),
                      if (x.$4 > 0) Positioned(left: 13, top: -7, child: countBadge(x.$4, key: Key('mt-s-${x.$1}-n'))),
                    ]),
                    const SizedBox(height: 2),
                    FittedBox(fit: BoxFit.scaleDown, child: m.Text(x.$3, maxLines: 1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tab == x.$1 ? Royal.gold : sk.muted))),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Future<void> _show(Map t) async {
    if (!given && taskNew(t)) {
      final now = DateTime.now().toUtc().toIso8601String();
      setState(() => t['opened'] = now);
      unawaited(widget.ask({'action': 'workTaskOpen', 'id': t['id']}).then((_) {}, onError: (_) {})); // not told now: the next opening tells it
    }
    // (3.268.0) a task is ONE screen: itself on top, its chat under it. To review – and where there is nobody to write to – the task alone
    final w = wm(t['who']), alone = ws(w['id']).isEmpty || (given && ws(t['status']) == 'done');
    await Navigator.of(context).push<Object?>(hrRoute<Object?>(alone ? TaskScreen(ask: widget.ask, task: t, given: given, today: ws(lists[given]?['today'])) : ChatScreen(ask: widget.ask, withId: ws(w['id']), who: w, topic: {'kind': 'task', 'ref': '${t['id']}', 'title': ws(t['what'])})));
    if (mounted) unawaited(_load());
  }

  Future<void> _report(Map x, {bool task = false, String day = ''}) async {
    await Navigator.of(context).push<Map>(hrRoute<Map>(WorkReportScreen(ask: widget.ask, what: x, task: task, day: day)));
    if (mounted) unawaited(_load());
  }

  Future<void> _tick(Map t) async {
    if (await askTaskDone(context, widget.ask, t) && mounted) unawaited(_load());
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
    final j = lists[given], rows = _rows, pad = DS.page(MediaQuery.sizeOf(context).width);
    int n(String g) => rows.where((t) => taskGroup(t) == g).length;
    final fresh = given ? const <Map>[] : [for (final t in rows) if (taskNew(t)) t], todo = rows.where(_open).length;
    final shown = [
      for (final t in rows)
        if (switch (at) { 'todo' => _open(t) && !fresh.contains(t) || given && taskGroup(t) == 'review', 'review' => taskGroup(t) == 'review', 'all' => true, _ => taskGroup(t) == 'completed' || taskGroup(t) == 'off' }) t,
    ];
    if (at != 'completed') shown.sort((a, b) => '${taskGroup(a) == 'review' && given ? 0 : _open(a) ? 1 : 2}${ws(a['due'])}'.compareTo('${taskGroup(b) == 'review' && given ? 0 : _open(b) ? 1 : 2}${ws(b['due'])}'));
    final today = ws(j?['today']), dueNow = rows.where((t) => _open(t) && ws(t['due']) == today).length, late = n('overdue');
    final said = given
        ? wt('Tasks you gave to your team', 'तुम्ही टीमला दिलेली कामे', 'आपके टीम को दिए काम')
        : j == null
            ? ''
            : [
                if (fresh.isNotEmpty) wt('${fresh.length} new', '${fresh.length} नवीन', '${fresh.length} नए'),
                if (late > 0) wt('$late late', '$late उशीर', '$late देर से'),
                if (dueNow > 0) wt('$dueNow due today', '$dueNow आजपर्यंत', '$dueNow आज तक'),
                if (gave > 0 && fresh.isEmpty && late == 0 && dueNow == 0) wt('$todo for you, $gave given by you', '$todo तुमची, $gave तुम्ही दिलेली', '$todo आपके, $gave आपके दिए') else if (fresh.isEmpty && late == 0 && dueNow == 0) todo == 0 ? wt('All tasks are done', 'सगळी कामे झाली', 'सब काम पूरे') : wt('$todo to do', '$todo करायची', '$todo करने हैं'),
              ].join(', ');
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(
        title: wt('My tasks', 'माझी कामे', 'मेरे काम'),
        sub: tab == 'people' ? (unread == 0 ? wt('No unread message', 'न वाचलेला message नाही', 'कोई नया message नहीं') : unread == 1 ? wt('1 unread message', '1 न वाचलेला message', '1 नया message') : wt('$unread unread messages', '$unread न वाचलेले messages', '$unread नए messages')) : tab == 'all' ? wt('Running tasks of every site', 'सगळ्या sites ची चालू कामे', 'सभी sites के चालू काम') : said,
        end: SizedBox(width: 100, child: rkButton(wt('New', 'नवीन', 'नया'), key: const Key('mt-new'), icon: Icons.add_rounded, height: 42, size: 14.5, onTap: _new)),
      ),
      body: tab == 'people'
          ? MessagesScreen(key: ValueKey('mt-people-$_fresh'), ask: widget.ask, top: _tabs(), onRead: (n) {
              if (mounted && n != unread) setState(() => unread = n);
            })
          : tab == 'all'
              ? AllSitesView(key: ValueKey('mt-all-$_fresh'), ask: widget.ask, top: _tabs())
              : RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('mt-page'), physics: const AlwaysScrollableScrollPhysics(), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: _tabs()),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('mt-err'))),
          if (j == null && err.isEmpty) const SkeletonList(),
          if (j != null) ...[
            rkSeg(
                given
                    ? [('todo', null, wt('Pending ${todo + n('review')}', 'बाकी ${todo + n('review')}', 'बाक़ी ${todo + n('review')}')), ('all', null, wt('All ${rows.length}', 'सगळी ${rows.length}', 'सभी ${rows.length}')), ('completed', null, wt('Completed', 'पूर्ण', 'पूरे'))]
                    : [('todo', null, wt('To do $todo', 'करायची $todo', 'करने हैं $todo')), ('review', null, n('review') == 0 ? wt('In review', 'तपासणीत', 'जाँच में') : wt('In review ${n('review')}', 'तपासणीत ${n('review')}', 'जाँच में ${n('review')}')), ('completed', null, wt('Completed', 'पूर्ण', 'पूरे'))],
                at,
                (k) => setState(() => at = k),
                prefix: 'mt-n-'),
            // a long list only: search, and by person
            if (wl(j['rows']).length > 6) ...[
              const SizedBox(height: DS.s3),
              _search(),
              if (given) Padding(padding: const EdgeInsets.only(top: DS.s2), child: rkChips([('task', wt('By task', 'कामानुसार', 'काम से')), ('person', wt('By person', 'व्यक्तीनुसार', 'व्यक्ति से'))], byPerson ? 'person' : 'task', (k) => setState(() => byPerson = k == 'person'), prefix: 'mt-by-')),
            ],
            SizedBox(height: !given && at == 'todo' ? 0 : DS.s3),
            if (given && byPerson)
              ..._people(rows)
            else ...[
              if (!given && at == 'todo' && fresh.isNotEmpty) ...[
                _title(wt('New', 'नवीन', 'नए'), fresh.length),
                for (final t in fresh) _card(t, today),
              ],
              if (!given && at == 'todo' && shown.isNotEmpty) _title(wt('To do', 'करायची', 'करने हैं'), shown.length),
              if (shown.isEmpty && (at != 'todo' || fresh.isEmpty)) Padding(padding: EdgeInsets.only(top: !given && at == 'todo' ? DS.s3 : 0), child: !given && at == 'todo' && gave > 0 && q.isEmpty && due.isEmpty ? _gave() : _none()),
              for (final t in shown) _card(t, today),
              if (!given && at == 'todo' && todo > 0)
                Padding(
                  padding: const EdgeInsets.only(top: DS.s1, bottom: DS.s4),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.radio_button_unchecked_rounded, size: 17, color: waitInk()), const SizedBox(width: DS.s2), Flexible(child: m.Text(wt('Tap the circle when the work is done', 'काम झाले की गोलावर दाबा', 'काम होने पर गोले को दबाएँ'), style: TextStyle(fontSize: 13, color: sk.muted)))]),
                ),
            ],
            if (!given) ..._daily(),
            if (given) ..._team(),
          ],
        ]),
      ),
    );
  }

  Widget _title(String t, int n) => Padding(
        padding: const EdgeInsets.fromLTRB(2, DS.s4, 2, DS.s2),
        child: Row(children: [m.Text(t, style: royal(16.5, sk.ink)), const SizedBox(width: DS.s2), m.Text('$n', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.muted))]),
      );

  /// (3.269.0 – his words of 29-12-2026: "task … nothing mhanun yet … noting nay ale pahije, je count ahe asign aso ki dilela") nothing for him – but what he gave, and the way to it
  Widget _gave() => Container(
        key: const Key('mt-gave'),
        padding: const EdgeInsets.all(DS.s4),
        margin: const EdgeInsets.only(bottom: DS.s3),
        decoration: sk.box(radius: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          m.Text(wt('No task for you now', 'आता तुमच्यासाठी काम नाही', 'अभी आपके लिए काम नहीं'), style: royal(16, sk.ink)),
          const SizedBox(height: 3),
          m.Text(gave == 1 ? wt('You have given 1 task to others.', 'तुम्ही इतरांना 1 काम दिले आहे.', 'आपने दूसरों को 1 काम दिया है।') : wt('You have given $gave tasks to others.', 'तुम्ही इतरांना $gave कामे दिली आहेत.', 'आपने दूसरों को $gave काम दिए हैं।'), style: TextStyle(fontSize: 14, color: sk.muted, height: 1.4)),
          const SizedBox(height: DS.s3),
          rkButton(gave == 1 ? wt('See the task', 'ते काम पहा', 'वह काम देखें') : wt('See the $gave tasks', 'ती $gave कामे पहा', 'वे $gave काम देखें'), key: const Key('mt-gave-see'), onTap: () => _side('given')),
        ]),
      );

  Widget _none() => Container(
        key: const Key('mt-none'),
        padding: const EdgeInsets.all(DS.s4),
        margin: const EdgeInsets.only(bottom: DS.s3),
        decoration: sk.box(radius: 22),
        child: m.Text(
            q.isNotEmpty || due.isNotEmpty
                ? wt('Nothing matches your search.', 'शोधल्याप्रमाणे काही नाही.', 'खोज से कुछ नहीं मिला।')
                : at == 'review'
                    ? wt('Nothing is waiting for review.', 'तपासणीत काही नाही.', 'जाँच में कुछ नहीं।')
                    : at == 'completed'
                        ? wt('Nothing is completed yet.', 'अजून काही पूर्ण नाही.', 'अभी कुछ पूरा नहीं।')
                        : wt('No task is pending.', 'कोणतेही काम बाकी नाही.', 'कोई काम बाक़ी नहीं।'),
            style: TextStyle(fontSize: 14, color: sk.muted, height: 1.4)),
      );

  Widget _search() => Container(
        constraints: const BoxConstraints(minHeight: 50),
        decoration: sk.box(radius: 25),
        padding: const EdgeInsets.only(left: DS.s4, right: DS.s1),
        child: Row(children: [
          Icon(Icons.search_rounded, size: 21, color: sk.muted),
          const SizedBox(width: DS.s2 + 2),
          Expanded(child: TextField(key: const Key('mt-q'), controller: find, onChanged: (v) => setState(() => q = v.trim()), textInputAction: TextInputAction.search, style: TextStyle(fontSize: 14.5, color: sk.ink), decoration: InputDecoration(isCollapsed: true, contentPadding: const EdgeInsets.symmetric(vertical: 14), border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: given ? wt('Search task or name', 'काम किंवा व्यक्ती शोधा', 'काम या व्यक्ति खोजें') : wt('Search a task', 'काम शोधा', 'काम खोजें'), hintStyle: TextStyle(fontSize: 14, color: sk.muted)))),
          IconButton(key: const Key('mt-filter'), tooltip: wt('Filter', 'Filter', 'Filter'), onPressed: _filter, icon: Badge(isLabelVisible: due.isNotEmpty, smallSize: 9, backgroundColor: const Color(0xFFD9A93F), child: Icon(Icons.tune_rounded, size: 21, color: sk.ink))),
        ]),
      );

  Widget _card(Map t, String today) {
    final w = wm(t['who']), name = ws(w['name']).isEmpty ? ws(t['by']) : ws(w['name']), g = taskGroup(t), id = wn(t['id']).round(), st = taskPill(t, given, today), open = _open(t), fresh = !given && taskNew(t), clips = wn(open ? t['papers'] : wn(wm(t['done'])['photos']) + wn(wm(t['done'])['pdfs'])).round();
    final tight = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 300; // a narrow phone / big letters: the status under the name
    final pill = rkTag(st.$1, st.$2, key: Key('mt-st-$id')), opened = ws(t['opened']), done = ws(wm(t['done'])['at']);
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3 - 1),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('mt-t-$id'),
          borderRadius: BorderRadius.circular(22),
          onTap: () => _show(t),
          child: Ink(
            decoration: fresh ? sk.box(radius: 22).copyWith(color: sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFFFAEE), border: Border.all(color: const Color(0xFFD9A93F), width: 1.4)) : sk.box(radius: 22),
            padding: EdgeInsets.fromLTRB(given ? DS.s4 - 2 : DS.s1, DS.s3 + 1, DS.s4 - 2, DS.s3 + 1),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                if (given)
                  Padding(padding: const EdgeInsets.only(right: DS.s3), child: rkFace(name, ws(w['photo'])))
                else if (open)
                  IconButton(key: Key('mt-done-$id'), tooltip: wt('Mark as done', 'पूर्ण झाले', 'पूरा हुआ'), onPressed: () => _tick(t), icon: Icon(Icons.radio_button_unchecked_rounded, size: 27, color: waitInk()))
                else
                  Padding(padding: const EdgeInsets.all(12), child: Icon(g == 'completed' ? Icons.check_circle_rounded : g == 'off' ? Icons.remove_circle_outline_rounded : Icons.hourglass_top_rounded, size: 25, color: g == 'completed' ? doneInk() : sk.muted)),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text(ws(t['what']), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3)),
                    const SizedBox(height: 2),
                    Row(children: [
                      Flexible(child: m.Text(given ? name : wt('From $name', '$name यांच्याकडून', '$name की ओर से'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted))),
                      if (clips > 0) ...[const SizedBox(width: DS.s2), Icon(Icons.attach_file_rounded, size: 15, color: sk.muted), m.Text('$clips', style: TextStyle(fontSize: 13, color: sk.muted))],
                    ]),
                    if (open && t['back'] is Map) Padding(padding: const EdgeInsets.only(top: 3), child: m.Text(wt('Sent back: ${wm(t['back'])['why']}', 'परत पाठवले: ${wm(t['back'])['why']}', 'वापस भेजा: ${wm(t['back'])['why']}'), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: lateInk(), height: 1.35))),
                    if (tight) Padding(padding: const EdgeInsets.only(top: DS.s2), child: Wrap(spacing: DS.s2, runSpacing: 4, children: [if (fresh) _newBadge(id), pill])),
                  ]),
                ),
                if (!tight) ...[const SizedBox(width: DS.s2), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [if (fresh) Padding(padding: const EdgeInsets.only(bottom: 5), child: _newBadge(id)), pill])],
              ]),
              // who gave it sees whether it was opened
              if (given && (open || g == 'review')) ...[
                Padding(padding: const EdgeInsets.only(top: DS.s3), child: Divider(height: 1, color: sk.hair)),
                const SizedBox(height: DS.s1),
                Row(children: [
                  if (g == 'review') Icon(Icons.check_circle_rounded, size: 18, color: doneInk()) else if (opened.isNotEmpty) tickIcon(seen: true, got: true, size: 18) else Icon(t.containsKey('opened') ? Icons.mark_email_unread_rounded : Icons.event_rounded, size: 18, color: sk.muted),
                  const SizedBox(width: DS.s2),
                  Expanded(
                      child: m.Text(g == 'review' ? wt('Done ${_when(done, today)}', '${_when(done, today)} ला पूर्ण', '${_when(done, today)} पूरा') : opened.isNotEmpty ? wt('Opened ${_when(opened, today)}', '${_when(opened, today)} ला उघडले', '${_when(opened, today)} खोला') : t.containsKey('opened') ? wt('Not opened yet', 'अजून उघडले नाही', 'अभी खोला नहीं') : taskWhen(t, today),
                          key: Key('mt-seen-$id'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.3))),
                  if (g == 'review')
                    Padding(padding: const EdgeInsets.only(top: DS.s1), child: SizedBox(width: 104, child: rkButton(wt('Review', 'तपासा', 'जाँचें'), key: Key('mt-review-$id'), height: 42, size: 13.5, onTap: () => _show(t))))
                  else
                    TextButton(key: Key('mt-remind-$id'), onPressed: telling == id || told.contains(id) ? null : () => _remind(t), style: TextButton.styleFrom(minimumSize: const Size(72, 44), foregroundColor: waitInk()), child: m.Text(told.contains(id) ? wt('Reminded', 'आठवण दिली', 'याद दिलाया') : wt('Remind', 'आठवण द्या', 'याद दिलाएँ'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
                ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _newBadge(int id) => Container(
        key: Key('mt-new-$id'),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: const Color(0xFFD93A2E), borderRadius: BorderRadius.circular(99)),
        child: m.Text(wt('New', 'नवीन', 'नया'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
      );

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
                  at = e + o > 0 ? 'todo' : 'completed';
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

/// "Mark as done?" – ONE question: a note, a photo or a PDF only if he wants. true = sent for review
Future<bool> askTaskDone(BuildContext context, HrAsk ask, Map t) async {
  final api = SessionScope.read(context).api;
  return await showSheet<bool>(context: context, backgroundColor: sk.card, showDragHandle: true, isScrollControlled: true, builder: (_) => _DoneSheet(ask: ask, t: t, hold: FileHold(ask, api.hrFile, via: 'workFileUrl'))) == true;
}

class _DoneSheet extends StatefulWidget {
  const _DoneSheet({required this.ask, required this.t, required this.hold});
  final HrAsk ask;
  final Map t;
  final FileHold hold;
  @override
  State<_DoneSheet> createState() => _DoneSheetState();
}

class _DoneSheetState extends State<_DoneSheet> {
  final note = TextEditingController();
  bool busy = false;
  String err = '';

  @override
  void dispose() {
    widget.hold.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (busy || widget.hold.busy) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask({'action': 'workTaskDone', 'id': widget.t['id'], 'note': note.text.trim(), 'files': widget.hold.body});
      if (!mounted) return;
      toast(context, wt('Submitted for review.', 'तपासणीसाठी पाठवले.', 'जाँच के लिए भेजा।'));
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

  @override
  Widget build(BuildContext context) {
    final w = wm(widget.t['who']), name = ws(w['name']).isEmpty ? ws(widget.t['by']) : ws(w['name']), what = ws(widget.t['what']).split('\n').first;
    return PopScope(
      canPop: !busy,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s5),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            m.Text(wt('Mark as done?', 'काम पूर्ण झाले?', 'काम पूरा हुआ?'), key: const Key('td-title'), style: royal(20, sk.ink)),
            const SizedBox(height: DS.s1),
            m.Text(wt('$what. $name will review it.', '$what. $name तपासतील.', '$what. $name जाँचेंगे।'), style: TextStyle(fontSize: 14, color: sk.muted, height: 1.4)),
            const SizedBox(height: DS.s4),
            TextField(key: const Key('td-note'), controller: note, enabled: !busy, minLines: 2, maxLines: 5, maxLength: 500, decoration: hrInput(hint: wt('Note (optional)', 'माहिती (हवी असेल तर)', 'Note (चाहें तो)')).copyWith(counterText: '')),
            const SizedBox(height: DS.s3),
            FilesRow(widget.hold, button: true),
            if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('td-err'))),
            const SizedBox(height: DS.s4),
            ListenableBuilder(
              listenable: widget.hold,
              builder: (_, __) => Row(children: [
                Expanded(child: rkButton(wt('Not yet', 'अजून नाही', 'अभी नहीं'), key: const Key('td-not'), kind: RK.line, height: 50, onTap: busy ? null : () => Navigator.of(context).pop(false))),
                const SizedBox(width: DS.s3),
                Expanded(child: rkButton(wt('Done', 'झाले', 'हो गया'), key: const Key('td-send'), height: 50, busy: busy, onTap: widget.hold.busy ? null : _go)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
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
  const TaskScreen({super.key, required this.ask, required this.task, this.given = false, this.today = '', this.chat = true});
  final HrAsk ask;
  final Map task;

  /// "Ask about this task" (not when it was opened from its chat)
  final bool chat;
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
    await _run({'action': 'workTaskCancel', 'id': t['id']}, wt('Task withdrawn.', 'काम परत घेतले.', 'काम वापस लिया।'));
  }

  Future<void> _done() async {
    if (await askTaskDone(context, widget.ask, t) && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final w = wm(t['who']), name = ws(w['name']).isEmpty ? ws(t['by']) : ws(w['name']), first = name.split(' ').first, d = wm(t['done']), st = taskPill(t, widget.given, widget.today), pad = DS.page(MediaQuery.sizeOf(context).width), open = _open(t);
    final has = wn(d['photos']) + wn(d['pdfs']) > 0 || d['voice'] == true;
    Widget card(Key k, List<Widget> l) => Container(key: k, margin: const EdgeInsets.only(bottom: DS.s3), padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l));
    final at = ws((wl(t['road']).where((x) => x['k'] == 'given').firstOrNull ?? const {})['at']);
    Widget fact(IconData i, String k, String v) => Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
          child: Row(children: [Icon(i, size: 20, color: waitInk()), const SizedBox(width: DS.s3), m.Text(k, style: TextStyle(fontSize: 13.5, color: sk.muted)), const SizedBox(width: DS.s3), Expanded(child: m.Text(v, textAlign: TextAlign.end, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)))]),
        );
    final foot = review || (open && !widget.given) || (open && widget.given);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: sk.bg,
        appBar: RoyalHead(title: review ? wt('Review task', 'काम तपासा', 'काम जाँचें') : wt('Task', 'काम', 'काम'), sub: widget.given ? wt('To $name', '$name यांना', '$name को') : wt('From $name', '$name यांच्याकडून', '$name की ओर से')),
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
                        : rkButton(wt('Mark as done', 'पूर्ण झाले', 'पूरा हुआ'), key: const Key('mt-mark'), icon: Icons.check_rounded, height: 52, size: 16, onTap: _done),
              ),
        body: ListView(key: const Key('wa-page'), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s6), children: [
          if (back) ...[
            Padding(padding: const EdgeInsets.fromLTRB(2, 0, 2, DS.s2), child: m.Text(wt('What is still to be done?', 'अजून काय करायचे आहे?', 'अभी क्या बाकी है?'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink))),
            TextField(key: const Key('wa-why'), controller: note, autofocus: true, enabled: !busy, minLines: 2, maxLines: 6, maxLength: 500, decoration: hrInput(hint: wt('Write here', 'इथे लिहा', 'यहाँ लिखें')).copyWith(counterText: '')),
            const SizedBox(height: DS.s3),
          ],
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('wa-err'))),
          card(const Key('mt-what'), [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: m.Text(ws(t['what']), style: royal(18, sk.ink).copyWith(height: 1.3))), const SizedBox(width: DS.s2), rkTag(st.$1, st.$2)]),
            if (wn(t['papers']) > 0) Padding(padding: const EdgeInsets.only(top: DS.s3), child: WorkFiles(ask: widget.ask, of: {'task': t['id'], 'part': 'given'}, title: wt('Attached', 'जोडलेले', 'जुड़ा हुआ'))),
            const SizedBox(height: DS.s2),
            fact(Icons.event_rounded, wt('Due', 'मुदत', 'अंतिम तारीख'), _cap(taskDay(ws(t['due']), widget.today))),
            fact(Icons.person_rounded, widget.given ? wt('Given to', 'कोणाला दिले', 'किसे दिया') : wt('Given by', 'कोणी दिले', 'किसने दिया'), name),
            if (at.isNotEmpty) fact(Icons.schedule_rounded, wt('Given at', 'कधी दिले', 'कब दिया'), _cap(_when(at, widget.today))),
            if (widget.given && open && t.containsKey('opened')) fact(Icons.done_all_rounded, wt('Opened', 'उघडले', 'खोला'), ws(t['opened']).isEmpty ? wt('Not opened yet', 'अजून उघडले नाही', 'अभी खोला नहीं') : _cap(_when(ws(t['opened']), widget.today))),
          ]),
          if (widget.chat && ws(w['id']).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: DS.s3),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: const Key('mt-chat'),
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => Navigator.of(context).push(hrRoute<void>(ChatScreen(ask: widget.ask, withId: ws(w['id']), who: w, topic: {'kind': 'task', 'ref': '${t['id']}'}))),
                  child: Ink(
                    decoration: sk.box(radius: 22),
                    padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s3 + 3),
                    child: Row(children: [Icon(Icons.forum_rounded, size: 22, color: waitInk()), const SizedBox(width: DS.s3), Expanded(child: m.Text(wt('Ask about this task', 'या कामाबद्दल विचारा', 'इस काम के बारे में पूछें'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink))), Icon(Icons.chevron_right_rounded, size: 21, color: sk.faint)]),
                  ),
                ),
              ),
            ),
          if (ws(d['at']).isNotEmpty)
            card(const Key('mt-update'), [
              m.Text(widget.given ? wt('Update from $first', '$first यांच्याकडून', '$first की ओर से') : wt('Your update', 'तुम्ही पाठवलेले', 'आपका update'), style: royal(16.5, sk.ink)),
              if (ws(d['note']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(ws(d['note']), key: const Key('wa-note'), style: TextStyle(fontSize: 15, color: sk.ink, height: 1.4))),
              if (has) Padding(padding: const EdgeInsets.only(top: DS.s3), child: WorkFiles(ask: widget.ask, of: {'task': t['id'], 'part': 'done'}, title: ws(t['what']))),
              if (!has && ws(d['note']).isEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(wt('Marked as done. No note or photo was added.', 'पूर्ण झाले असे सांगितले. माहिती किंवा photo जोडलेला नाही.', 'पूरा बताया। कोई note या photo नहीं।'), style: TextStyle(fontSize: 14, color: sk.muted))),
            ]),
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
          _ => wt('Withdrawn by ${given ? me : by(x)}', '${given ? me : by(x)} ${given ? 'परत घेतले' : 'यांनी परत घेतले'}', '${given ? me : by(x)} ने वापस लिया'),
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


/* ───────── ALL SITES (3.268.0 – his words: "sujit sir la mhanje je mi employe select krel tyana site wise konach kay kuthe task chalu aahet te disayla haw"; his approved picture 13) – only who HR chose (rcl-hr `workAll`, read only) ───────── */
class AllSitesView extends StatefulWidget {
  const AllSitesView({super.key, required this.ask, required this.top});
  final HrAsk ask;
  final Widget top;
  @override
  State<AllSitesView> createState() => _AllSitesViewState();
}

class _AllSitesViewState extends State<AllSitesView> {
  Map? j;
  String err = '', view = 'site';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'workAll'});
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
    final rows = wl(j?['rows']), late = rows.where((t) => t['over'] == true).toList(), pad = DS.page(MediaQuery.sizeOf(context).width);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(key: const Key('mt-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        widget.top,
        const SizedBox(height: DS.s3),
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('al-err')),
        if (j == null && err.isEmpty) const SkeletonList(),
        if (j != null) ...[
          rkChips([('site', wt('Site wise', 'Site प्रमाणे', 'Site अनुसार')), ('late', wt('Late ${late.length}', 'उशीर ${late.length}', 'देर ${late.length}')), ('person', wt('Person wise', 'व्यक्तीप्रमाणे', 'व्यक्ति अनुसार'))], view, (k) => setState(() => view = k), prefix: 'al-v-'),
          const SizedBox(height: DS.s3),
          if (view == 'site') ...[
            for (final x in wl(j!['sites'])) _site(x),
            if (wl(j!['sites']).isEmpty) _empty(wt('No task is running.', 'कोणतेही काम चालू नाही.', 'कोई काम चालू नहीं।')),
          ] else ...[
            ...peopleTasks(j!, view == 'late' ? late : rows),
            if ((view == 'late' ? late : rows).isEmpty) _empty(view == 'late' ? wt('Nothing is late.', 'काहीही उशीर नाही.', 'कुछ भी देर नहीं।') : wt('No task is running.', 'कोणतेही काम चालू नाही.', 'कोई काम चालू नहीं।')),
          ],
        ],
      ]),
    );
  }

  Widget _empty(String t) => Container(padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 22), child: m.Text(t, style: TextStyle(fontSize: 14, color: sk.muted)));

  Widget _site(Map x) {
    Widget n(String k, String t, Color c) => Expanded(
          child: Column(children: [
            m.Text('${wn(x[k]).round()}', key: Key('al-${x['code']}-$k'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: c)),
            FittedBox(fit: BoxFit.scaleDown, child: m.Text(t, maxLines: 1, style: TextStyle(fontSize: 11.8, color: sk.muted))),
          ]),
        );
    final p = wn(x['people']).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('al-${x['code']}'),
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.of(context).push(hrRoute<void>(SiteTasksScreen(j: j!, site: x))),
          child: Ink(
            decoration: sk.box(radius: 22),
            padding: const EdgeInsets.all(DS.s3 + 1),
            child: Column(children: [
              Row(children: [
                Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.apartment_rounded, size: 23, color: Royal.gold)),
                const SizedBox(width: DS.s3),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text(ws(x['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
                    m.Text(p == 1 ? wt('1 person has tasks', '1 जणाकडे काम', '1 व्यक्ति के पास काम') : wt('$p people have tasks', '$p जणांकडे कामे', '$p लोगों के पास काम'), style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, size: 22, color: sk.faint),
              ]),
              Padding(padding: const EdgeInsets.symmetric(vertical: DS.s2 + 2), child: Divider(height: 1, color: sk.hair)),
              Row(children: [n('running', wt('Running', 'चालू', 'चालू'), sk.ink), n('late', wt('Late', 'उशीर', 'देर'), lateInk()), n('review', wt('In review', 'तपासणीत', 'जाँच में'), waitInk()), n('completed', wt('Completed', 'पूर्ण', 'पूरे'), doneInk())]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// the tasks of [rows], a person a card: what, by whom, opened or not, one status
List<Widget> peopleTasks(Map j, List<Map> rows) {
  final by = <String, List<Map>>{}, who = {for (final p in wl(j['people'])) ws(p['id']): p}, today = ws(j['today']);
  for (final t in rows) {
    (by[ws(t['to'])] ??= []).add(t);
  }
  final l = by.entries.toList()..sort((a, b) => b.value.where((t) => t['over'] == true).length - a.value.where((t) => t['over'] == true).length);
  return [
    for (final e in l)
      () {
        final p = who[e.key] ?? const {}, run = e.value.where(_open).length;
        return Container(
          key: Key('al-p-${p['code']}'),
          margin: const EdgeInsets.only(bottom: DS.s3),
          decoration: sk.box(radius: 22),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(DS.s3),
              child: Row(children: [
                rkFace(ws(p['name']), ws(p['photo'])),
                const SizedBox(width: DS.s3),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(ws(p['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)), m.Text([ws(p['designation']), ws(p['code'])].where((x) => x.isNotEmpty).join(' • '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted))])),
                if (run > 0) rkTag(wt('$run running', '$run चालू', '$run चालू'), 'y'),
              ]),
            ),
            for (final t in e.value)
              Container(
                padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2 + 2, DS.s3, DS.s2 + 2),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      m.Text(ws(t['what']), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3)),
                      m.Text([wt('From ${t['by']}', '${t['by']} यांच्याकडून', '${t['by']} की ओर से'), if (_open(t)) ws(t['opened']).isEmpty ? wt('not opened', 'उघडले नाही', 'खोला नहीं') : wt('opened', 'उघडले', 'खोला')].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.3, color: sk.muted, height: 1.4)),
                    ]),
                  ),
                  const SizedBox(width: DS.s2),
                  () {
                    final st = _open(t) ? taskDue(ws(t['due']), today) : (wt('In review', 'तपासणीत', 'जाँच में'), 'g');
                    return rkTag(st.$1, st.$2);
                  }(),
                ]),
              ),
          ]),
        );
      }(),
  ];
}

/// one site: who has which task, given by whom
class SiteTasksScreen extends StatefulWidget {
  const SiteTasksScreen({super.key, required this.j, required this.site});
  final Map j, site;
  @override
  State<SiteTasksScreen> createState() => _SiteTasksScreenState();
}

class _SiteTasksScreenState extends State<SiteTasksScreen> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final who = {for (final p in wl(widget.j['people'])) ws(p['id']): p}, f = q.toLowerCase(), pad = DS.page(MediaQuery.sizeOf(context).width);
    final rows = wl(widget.j['rows']).where((t) => ws(t['site']) == ws(widget.site['code']) && (f.isEmpty || '${t['what']} ${who[ws(t['to'])]?['name']} ${who[ws(t['to'])]?['code']} ${t['by']}'.toLowerCase().contains(f))).toList();
    final run = wn(widget.site['running']).round(), late = wn(widget.site['late']).round();
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: ws(widget.site['name']), sub: [wt('$run running', '$run चालू', '$run चालू'), if (late > 0) wt('$late late', '$late उशीर', '$late देर')].join(', ')),
      body: ListView(key: const Key('al-page'), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        TextField(key: const Key('al-q'), onChanged: (v) => setState(() => q = v.trim()), decoration: hrInput(hint: wt('Search a person or task', 'व्यक्ती किंवा काम शोधा', 'व्यक्ति या काम खोजें')).copyWith(prefixIcon: const Icon(Icons.search_rounded))),
        const SizedBox(height: DS.s3),
        ...peopleTasks(widget.j, rows),
        if (rows.isEmpty) Container(padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 22), child: m.Text(wt('No task is running here.', 'इथे कोणतेही काम चालू नाही.', 'यहाँ कोई काम चालू नहीं।'), style: TextStyle(fontSize: 14, color: sk.muted))),
      ]),
    );
  }
}
