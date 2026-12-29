/// MY TASKS (3.270.0 – his approved pictures 25 – 27; the history: CLAUDE.md):
///  · For me – the people who gave him work or wrote to him, the latest on top; one pressed: his tasks; a task pressed: its own chat (messages.dart ChatScreen);
///  · By me – the people he gave work to, and each task of several people as a line of its own; New task, Edit, Add people, Hand over, Delete;
///  · All sites – site by site, only who HR chose; never a chat;
///  · [TaskScreen] – ONE task: what was asked and its files, what was done, its road; the giver accepts it or sends it back.
/// rcl-hr decides everything (`workTasks`, `workTaskEdit`, `workTaskMove`, `workTaskDecide` … of lib/act_work.js).
library;

import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/attend.dart' show indiaTime;
import '../core/chat_seal.dart';
import '../core/ds.dart';
import '../core/my_work.dart';
import '../core/notes.dart';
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
import 'messages.dart' show ChatScreen, FileHold, FilesRow, FoundWords, PinScreen, TopicScreen, askAttachAny, askNewWork, chatWhen, matesOf, openLast, openNewWork, searchBox, taskDue, tickIcon, topicKind, topicWhat, workPage, workState2;
import 'my_work.dart';
import 'work_team.dart' show GiveTaskScreen, PickPeopleScreen, TeamWorkScreen, WorkFiles, WorkSummaryScreen;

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

/// (3.270.0, 29-12-2026 – his words: "my task redesign … user wise jas whats app aste"; "jyani mala task dile te user distil, user war click kel ki tyache task, task war click kel ki tya task chi chat"; "latest hamesha war"; his approved pictures 25 – 27)
/// ONE TASK as a line: every row of it (one, or a person a row), its last message, what he has not read.
class TaskTalk {
  TaskTalk(this.rows, Map<String, List<Map>> chats) {
    final refs = {for (final t in rows) ...['${t['id']}', for (final p in wl(t['people'])) '${p['task']}']};
    for (final r in refs) {
      for (final c in chats[r] ?? const <Map>[]) {
        n += wn(c['n']).round();
        if (c['online'] == true) online = true;
        if (ws(c['last']).isNotEmpty && ws(c['at']).compareTo(ws(last?['at'])) > 0) last = c;
      }
    }
    for (final v in [ws(last?['at']), for (final t in rows) ...[ws(t['at']), if (ws(t['at']).isEmpty) for (final x in wl(t['road'])) ws(x['at'])]]) {
      if (v.compareTo(at) > 0) at = v;
    }
  }
  final List<Map> rows;
  int n = 0;
  Map? last;
  String at = '';
  bool online = false;
  Map get t => rows.firstWhere(_open, orElse: () => rows.firstWhere((x) => ws(x['status']) == 'done', orElse: () => rows.first));
  int get people => rows.length > 1 ? rows.length : wl(t['people']).length;
  bool get live => rows.any((x) => const {'open', 'done'}.contains(ws(x['status'])));
  bool get fresh => rows.any(taskNew);
  int get check => rows.where((x) => ws(x['status']) == 'done').length;
  int get late => rows.where((x) => _open(x) && x['over'] == true).length;
}

List<TaskTalk> talksOf(List<Map> rows, Map<String, List<Map>> chats, {bool given = false}) {
  final by = <String, List<Map>>{};
  for (final t in rows) {
    if (ws(t['status']) == 'cancelled') continue;
    (by[given && ws(t['grp']).isNotEmpty ? ws(t['grp']) : '${t['id']}'] ??= []).add(t);
  }
  return [for (final l in by.values) TaskTalk(l, chats)]..sort((a, b) => b.at.compareTo(a.at));
}

/// a person of the list: his tasks, and (For me) everything else written with him
class _Who {
  _Who(this.who);
  Map who;
  final List<TaskTalk> tasks = [];
  final List<Map> other = [];
  Map? quick, last;
  int n = 0;
  String at = '';
  bool online = false;
  void take(Map? l, String when, int k) {
    n += k;
    if (l != null && ws(l['last']).isNotEmpty && ws(l['at']).compareTo(ws(last?['at'])) > 0) last = l;
    if (when.compareTo(at) > 0) at = when;
  }
}

/// everything of the page, read together: his tasks, the ones he gave, the chats, his daily work
class TaskBook {
  TaskBook(this.ask);
  final HrAsk ask;
  Map? mine, given, daily;
  Map chat = const {};
  bool get ready => mine != null || chat.isNotEmpty;
  bool get all => wm(mine?['may'])['all'] == true || wm(given?['may'])['all'] == true;
  String get today => ws(mine?['today']);

  Future<void> read() async {
    Future<Map?> soft(Map<String, dynamic> b) => ask(b).then<Map?>((r) => r, onError: (_) => null);
    final chats = soft({'action': 'chatList', 'v': 2}).then((r) async => r == null ? null : await openLast(r)), gave = soft({'action': 'workTasks', 'side': 'given'}), work = soft({'action': 'myWork'});
    Object? bad;
    try {
      mine = await ask({'action': 'workTasks', 'side': 'mine'});
    } catch (e) {
      bad = e; // the chats are shown all the same
    }
    given = await gave ?? given ?? const {};
    daily = await work ?? daily;
    chat = await chats ?? chat;
    if (bad != null) throw bad;
  }

  Map<String, List<Map>> get _byTask {
    final m = <String, List<Map>>{};
    for (final r in wl(chat['rows'])) {
      if (ws(wm(r['topic'])['kind']) == 'task') (m[ws(wm(r['topic'])['ref'])] ??= []).add(r);
    }
    return m;
  }

  List<TaskTalk> talks(bool gave) => talksOf(wl((gave ? given : mine)?['rows']), _byTask, given: gave);

  List<_Who> people(bool gave) {
    final by = <String, _Who>{}, seen = <String>{};
    _Who at(Map w, [String name = '']) {
      final id = ws(w['id']).isNotEmpty ? ws(w['id']) : ws(w['name']).isNotEmpty ? ws(w['name']) : name, p = by[id] ??= _Who(ws(w['name']).isEmpty ? {...w, 'name': name} : w);
      if (ws(p.who['photo']).isEmpty && ws(w['photo']).isNotEmpty) p.who = w;
      return p;
    }

    for (final side in [true, false]) {
      for (final k in talks(side)) {
        for (final t in k.rows) {
          seen.addAll(['${t['id']}', for (final p in wl(t['people'])) '${p['task']}']);
        }
        if (side != gave || (gave && k.rows.length > 1)) continue;
        final p = at(wm(k.t['who']), ws(k.t['by']));
        p.tasks.add(k);
        p.take(k.last, k.at, k.n);
        if (k.online) p.online = true;
      }
    }
    for (final m in matesOf(chat)) {
      for (final r in [...m.wait, ...m.done, if (m.quick != null) m.quick!]) {
        final t = wm(r['topic']), k = ws(t['kind']);
        if (k == 'task' && (seen.contains(ws(t['ref'])) || wn(r['id']) <= 0)) continue; // its task stands in the list itself
        if (gave != (k == 'task' && ws(wm(t['info'])['emp']) == m.id)) continue; // (an older task he gave this person: By me)
        final p = at(m.who);
        k == 'quick' ? p.quick = r : p.other.add(r);
        p.take(r['req'] == true && r['mine'] == true ? {...r, 'mine': false} : r, ws(r['at']), wn(r['n']).round());
      }
      if (m.online && by[m.id] != null) by[m.id]!.online = true;
    }
    return by.values.toList()..sort((a, b) => b.at.compareTo(a.at));
  }

  int badge(bool gave) => gave ? talks(true).fold(0, (a, k) => a + k.n + k.check) : people(false).fold(0, (a, p) => a + p.n + p.tasks.where((k) => k.fresh && k.n == 0).length);
}

/// the sign of a task: one person's, or several people's
Widget taskSign({bool many = false, IconData? icon, double size = 48}) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue, borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(icon ?? (many ? Icons.groups_rounded : Icons.task_alt_rounded), size: size * .52, color: Royal.gold),
    );

/// one line, as on WhatsApp: the face or the sign, the name, the last words with the tick, the time, what is unread – and one word of where it stands
Widget waLine({required Key key, required Widget lead, required String name, String words = '', Map? last, String at = '', int n = 0, bool strong = false, List<Widget> under = const [], bool end = false, required VoidCallback onTap}) {
  final mine = last?['mine'] == true && last?['req'] != true, hot = n > 0 || strong;
  return InkWell(
    key: key,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(DS.s3 + 1, DS.s3, DS.s4 - 2, DS.s3),
      decoration: end ? null : BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
      child: Row(children: [
        lead,
        const SizedBox(width: DS.s3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: m.Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink, height: 1.25))),
              const SizedBox(width: DS.s2),
              Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(chatWhen(at), style: TextStyle(fontSize: 12, fontWeight: hot ? FontWeight.w600 : FontWeight.w400, color: hot ? waitInk() : sk.muted))),
            ]),
            if (words.isNotEmpty || n > 0) ...[
              const SizedBox(height: 3),
              Row(children: [
                if (mine) ...[tickIcon(seen: last?['seen'] == true, got: last?['got'] == true, old: last?.containsKey('got') != true), const SizedBox(width: 4)],
                Expanded(child: m.Text(words.replaceAll('\n', ' '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.8, fontWeight: hot ? FontWeight.w600 : FontWeight.w400, color: hot ? sk.ink : sk.muted))),
                if (n > 0) Padding(padding: const EdgeInsets.only(left: DS.s2), child: countBadge(n, key: Key('${(key as ValueKey).value}-n'))),
              ]),
            ],
            if (under.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Wrap(spacing: DS.s2, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: under)),
          ]),
        ),
      ]),
    ),
  );
}

Widget _quiet(String t, {bool gold = true}) => m.Text(t, style: TextStyle(fontSize: 13, fontWeight: gold ? FontWeight.w600 : FontWeight.w400, color: gold ? waitInk() : sk.muted));
String _nTasks(int n) => n == 1 ? wt('1 task', '1 काम', '1 काम') : wt('$n tasks', '$n कामे', '$n काम');
String _nPeople(int n) => n == 1 ? wt('1 person', '1 जण', '1 व्यक्ति') : wt('$n people', '$n जण', '$n लोग');
String _first(String n) => n.trim().split(RegExp(r'\s+')).first;

/// the last words of a line: a message (with the name in a task of several people), else what the task is / where it stands
String _say(Map? last, {bool many = false, String none = ''}) => last == null ? none : many && last['mine'] != true ? '${_first(ws(wm(last['who'])['name']))}: ${last['last']}' : ws(last['last']);

Widget waList(List<Widget> l) => Container(margin: const EdgeInsets.only(bottom: DS.s3), decoration: sk.box(radius: 24), clipBehavior: Clip.antiAlias, child: Material(type: MaterialType.transparency, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l)));

Widget _taskLine(TaskTalk k, bool given, String today, VoidCallback go, {bool end = false}) {
  final t = k.t, many = k.people > 1, done = k.rows.where((x) => !_open(x)).length, st = taskPill(t, given, today);
  final words = _say(k.last, many: many, none: k.fresh && !given ? wt('New task', 'नवीन काम', 'नया काम') : ws(t['status']) == 'done' ? (given ? wt('Says it is done', 'पूर्ण झाले म्हणतात', 'पूरा बताया') : wt('Sent for review', 'तपासणीसाठी पाठवले', 'जाँच के लिए भेजा')) : ws(t['details']));
  return waLine(
    key: Key('mt-t-${t['id']}'),
    lead: taskSign(many: many),
    name: ws(t['what']),
    words: words,
    last: k.last,
    at: k.at,
    n: k.n,
    strong: !given && k.fresh,
    under: [
      if (given && k.rows.length > 1 && k.live) rkTag(wt('$done of ${k.rows.length} done', '${k.rows.length} पैकी $done झाले', '${k.rows.length} में से $done हुए'), 'b') else rkTag(st.$1, st.$2, key: Key('mt-st-${t['id']}')),
      if (many) _quiet(_nPeople(k.people), gold: false),
    ],
    end: end,
    onTap: go,
  );
}

/// a task is ONE screen: its own chat. (Where there is nobody to write to – the task alone.)
Future<void> _openTask(BuildContext context, HrAsk ask, Map t, bool given, String today, {bool review = false}) async {
  if (!given && taskNew(t)) {
    t['opened'] = DateTime.now().toUtc().toIso8601String();
    unawaited(ask({'action': 'workTaskOpen', 'id': t['id']}).then((_) {}, onError: (_) {})); // not told now: the next opening tells it
  }
  final w = wm(t['who']);
  await Navigator.of(context).push<Object?>(hrRoute<Object?>(ws(w['id']).isEmpty || (review && ws(t['status']) == 'done')
      ? TaskScreen(ask: ask, task: t, given: given, today: today)
      : ChatScreen(ask: ask, withId: ws(w['id']), who: w, topic: {'kind': 'task', 'ref': '${t['id']}', 'title': ws(t['what'])})));
}

class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key, required this.ask, this.task = 0, this.given = false, this.tab = 'mine'});
  final HrAsk ask;

  /// a notification of one task: that task is opened
  final int task;

  /// "By me" stands open
  final bool given;

  /// the part that stands open: mine · given · all
  final String tab;
  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  late String tab = widget.given ? 'given' : widget.tab;
  late final TaskBook b = TaskBook(widget.ask);
  bool get given => tab == 'given';
  String err = '', q = '';
  final find = TextEditingController();
  int _fresh = 0;

  @override
  void initState() {
    super.initState();
    Notes.i.changed.addListener(_load);
    _load(first: true);
  }

  @override
  void dispose() {
    Notes.i.changed.removeListener(_load);
    find.dispose();
    super.dispose();
  }

  bool _on = false, _more = false;
  Future<void> _load({bool first = false}) async {
    if (_on) {
      _more = true;
      return;
    }
    _on = true;
    try {
      await b.read();
      if (!mounted) return;
      setState(() => err = '');
      if (first && widget.task > 0) {
        final t = wl((given ? b.given : b.mine)?['rows']).where((x) => wn(x['id']) == widget.task).firstOrNull;
        if (t != null) await _task(t, given, review: true);
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
    _on = false;
    if (_more && mounted) {
      _more = false;
      unawaited(_load());
    }
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(hrRoute<void>(page));
    if (mounted) unawaited(_load());
  }

  Future<void> _task(Map t, bool gave, {bool review = false}) async {
    await _openTask(context, widget.ask, t, gave, b.today, review: review);
    if (mounted) unawaited(_load());
  }

  Future<void> _new() async {
    final v = await askNewWork(context);
    if (v == null || !mounted) return;
    await openNewWork(context, widget.ask, v);
    if (!mounted) return;
    setState(() => _fresh++);
    unawaited(_load());
  }

  void _side(String k) => setState(() {
        tab = k;
        q = '';
        find.clear();
      });

  Widget _tabs() {
    final l = [('mine', wt('For Me', 'माझ्यासाठी', 'मेरे लिए'), b.ready ? b.badge(false) : 0), ('given', wt('By Me', 'मी दिलेली', 'मेरे दिए'), b.ready ? b.badge(true) : 0), if (b.all || tab == 'all') ('all', wt('All Sites', 'सगळ्या Sites', 'सभी Sites'), 0)];
    return Container(
      key: const Key('mt-tabs'),
      margin: const EdgeInsets.only(bottom: DS.s3),
      padding: const EdgeInsets.all(5),
      decoration: sk.box(radius: 25),
      child: Row(children: [
        for (final (k, name, n) in l)
          Expanded(
            child: Semantics(
              button: true,
              selected: tab == k,
              child: GestureDetector(
                key: Key('mt-s-$k'),
                behavior: HitTestBehavior.opaque,
                onTap: tab == k ? null : () => _side(k),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(gradient: tab == k ? (sk.dark ? Royal.graphite : Royal.blue) : null, borderRadius: BorderRadius.circular(20)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      m.Text(name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: tab == k ? Royal.gold : sk.muted)),
                      if (n > 0) Padding(padding: const EdgeInsets.only(left: 6), child: countBadge(n, key: Key('mt-s-$k-n'))),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  String get _sub {
    if (tab == 'all') return wt('All sites', 'सगळ्या sites', 'सभी sites');
    if (!b.ready) return '';
    if (given) {
      final n = {for (final t in wl(b.given?['rows'])) if (_open(t)) ws(wm(t['who'])['id'])}.length;
      return n == 0 ? wt('Nothing is running', 'काही चालू नाही', 'कुछ चालू नहीं') : n == 1 ? wt('1 person is working', '1 जण काम करत आहे', '1 व्यक्ति काम कर रहा है') : wt('$n people are working', '$n जण काम करत आहेत', '$n लोग काम कर रहे हैं');
    }
    final p = b.people(false), n = p.fold(0, (a, x) => a + x.n), fresh = b.talks(false).where((k) => k.fresh).length, todo = wl(b.mine?['rows']).where(_open).length;
    return n > 0
        ? (n == 1 ? wt('1 new message', '1 नवीन message', '1 नया message') : wt('$n new messages', '$n नवीन messages', '$n नए messages'))
        : fresh > 0
            ? (fresh == 1 ? wt('1 new task', '1 नवीन काम', '1 नया काम') : wt('$fresh new tasks', '$fresh नवीन कामे', '$fresh नए काम'))
            : todo > 0
                ? (todo == 1 ? wt('1 task to do', '1 काम करायचे', '1 काम करना है') : wt('$todo tasks to do', '$todo कामे करायची', '$todo काम करने हैं'))
                : wt('All tasks are done', 'सगळी कामे झाली', 'सब काम पूरे');
  }

  bool _hit(Map who, Iterable<TaskTalk> l, [Iterable<Map> other = const []]) {
    final f = q.toLowerCase();
    return f.isEmpty || '${who['name']} ${who['code']} ${[for (final k in l) for (final t in k.rows) '${t['what']} ${t['details'] ?? ''}'].join(' ')} ${[for (final r in other) topicWhat(wm(r['topic']))].join(' ')}'.toLowerCase().contains(f);
  }

  List<Widget> _people() {
    final l = <(String, Widget Function(bool))>[];
    for (final p in b.people(given)) {
      if (!_hit(p.who, p.tasks, p.other)) continue;
      final live = p.tasks.where((k) => k.live).toList(), n = live.length, code = ws(p.who['code']).isEmpty ? ws(p.who['name']) : ws(p.who['code']), check = live.fold(0, (a, k) => a + k.check), late = live.fold(0, (a, k) => a + k.late);
      final top = p.tasks.firstOrNull, newer = top != null && top.fresh && !given && top.at.compareTo(ws(p.last?['at'])) > 0;
      l.add((
        p.at,
        (end) => waLine(
              key: Key('mate-$code'),
              lead: rkFace(ws(p.who['name']), ws(p.who['photo']), size: 52),
              name: ws(p.who['name']),
              words: newer ? wt('New task: ${top.t['what']}', 'नवीन काम: ${top.t['what']}', 'नया काम: ${top.t['what']}') : _say(p.last, none: top == null ? '' : ws(top.t['what'])),
              last: newer ? null : p.last,
              at: p.at,
              n: p.n,
              strong: newer,
              under: [
                if (given && check > 0) rkTag(wt('$check to check', '$check तपासायचे', '$check जाँचने हैं'), 'g'),
                if (late > 0) rkTag(wt('$late late', '$late उशीर', '$late देर'), 'r'),
                if (n > 0) _quiet(_nTasks(n)) else if (p.tasks.isNotEmpty) _quiet(wt('All done', 'सगळी झाली', 'सब पूरे')),
              ],
              end: end,
              onTap: () => _go(PersonTasksScreen(ask: widget.ask, book: b, given: given, id: ws(p.who['id']), who: p.who)),
            ),
      ));
    }
    if (given) {
      for (final k in b.talks(true).where((k) => k.rows.length > 1)) {
        if (_hit({'name': [for (final t in k.rows) wm(t['who'])['name']].join(' ')}, [k])) l.add((k.at, (end) => _taskLine(k, true, b.today, () => _task(k.t, true), end: end)));
      }
    }
    l.sort((a, b) => b.$1.compareTo(a.$1));
    return l.isEmpty ? const [] : [waList([for (final (i, x) in l.indexed) x.$2(i == l.length - 1)])];
  }

  Widget _dailyRow() {
    final j = b.daily ?? const {}, items = wl(j['items']), off = ws(j['off']), done = items.where((i) => i['rep'] is Map).length, by = ampm(indiaTime(ws(j['by'])));
    if (items.isEmpty && off.isEmpty && wl(j['back']).isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('mt-daily-open'),
          borderRadius: BorderRadius.circular(24),
          onTap: () => _go(DailyWorkScreen(ask: widget.ask, first: j)),
          child: Ink(
            decoration: BoxDecoration(color: sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFFFAEE), borderRadius: BorderRadius.circular(24), border: Border.all(color: sk.dark ? const Color(0x55C8A664) : const Color(0xFFEBD9A6))),
            padding: const EdgeInsets.all(DS.s3 + 1),
            child: Row(children: [
              Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.checklist_rounded, size: 26, color: Sk.goldInk)),
              const SizedBox(width: DS.s3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  m.Text(wt('My Daily Work', 'माझे रोजचे काम', 'मेरा रोज़ का काम'), style: royal(15.5, sk.ink)),
                  m.Text(off == 'holiday' ? wt('Holiday today', 'आज सुट्टी', 'आज छुट्टी') : off.isNotEmpty ? wt('Weekly off today', 'आज weekly off', 'आज weekly off') : done == items.length ? wt('All ${items.length} done', 'सगळी ${items.length} झाली', 'सभी ${items.length} हो गए') : by.isEmpty ? wt('$done of ${items.length} done', '${items.length} पैकी $done झाली', '${items.length} में से $done हुए') : wt('$done of ${items.length} done, send by $by', '${items.length} पैकी $done झाली, $by पर्यंत पाठवा', '${items.length} में से $done हुए, $by तक भेजें'), key: const Key('mt-daily'), style: TextStyle(fontSize: 13.5, color: sk.muted, height: 1.35)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, size: 23, color: sk.faint),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final pad = DS.page(MediaQuery.sizeOf(context).width), may = wm(b.daily?['may']), l = b.ready ? _people() : const <Widget>[];
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: wt('My Tasks', 'माझी कामे', 'मेरे काम'), sub: _sub, end: SizedBox(width: 100, child: rkButton(wt('New', 'नवीन', 'नया'), key: const Key('mt-new'), icon: Icons.add_rounded, height: 42, size: 14.5, onTap: _new))),
      body: tab == 'all'
          ? AllSitesView(key: ValueKey('mt-all-$_fresh'), ask: widget.ask, top: _tabs())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('mt-page'), physics: const AlwaysScrollableScrollPhysics(), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
                _tabs(),
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('mt-err'))),
                if (!b.ready && err.isEmpty) const SkeletonList(),
                if (b.ready) ...[
                  Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: searchBox(const Key('mt-q'), wt('Search a name, task or message', 'नाव, काम किंवा message शोधा', 'नाम, काम या message खोजें'), (v) => setState(() => q = v), controller: find)),
                  if (!given && q.isEmpty) _dailyRow(),
                  ...l,
                  if (l.isEmpty && q.isEmpty) _none(),
                  if (q.length >= 2) FoundWords(key: const Key('msg-found'), ask: widget.ask, q: q, j: b.chat, titles: false, onOpen: (who, r) => _go(workPage(widget.ask, who, r))),
                  if (l.isEmpty && q.length == 1) Padding(padding: const EdgeInsets.all(DS.s4), child: m.Text(wt('No one found.', 'कोणी सापडले नाही.', 'कोई नहीं मिला।'), key: const Key('msg-nobody'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: sk.muted))),
                  if (given && q.isEmpty) taskWay(context, 'mw-team', Icons.groups_rounded, wt('Daily Work Of My Team', 'माझ्या टीमचे रोजचे काम', 'मेरी टीम का रोज़ का काम'), () => TeamWorkScreen(ask: widget.ask)),
                  if (!given && q.isEmpty && may['summary'] == true) taskWay(context, 'mw-sum', Icons.summarize_rounded, wt('Yesterday\'s Work, All Sites', 'कालचे काम, सगळ्या sites', 'कल का काम, सभी sites'), () => WorkSummaryScreen(ask: widget.ask)),
                  if (!given && q.isEmpty) Center(child: TextButton.icon(key: const Key('msg-lock'), onPressed: () => _go(PinScreen(ask: widget.ask)), icon: Icon(Icons.lock_outline_rounded, size: 17, color: sk.muted), label: m.Text(wt('Messages Lock', 'Messages चा lock', 'Messages का lock'), style: TextStyle(fontSize: 13, color: sk.muted)))),
                ],
              ]),
            ),
    );
  }

  Widget _none() => rkEmpty(Icons.task_alt_rounded, given ? wt('You Have Not Assigned A Task', 'तुम्ही अजून काम दिले नाही', 'आपने अभी काम नहीं दिया') : wt('No Task For You Now', 'आता तुमच्यासाठी काम नाही', 'अभी आपके लिए काम नहीं'), wt('Press New to assign a task or to start a chat.', 'New दाबा: काम द्या किंवा chat सुरू करा.', 'New दबाएँ: काम दें या chat शुरू करें।'), key: const Key('mt-none'));
}

Widget taskWay(BuildContext context, String k, IconData i, String text, Widget Function() page, {String end = '', VoidCallback? go, Color? ink}) => Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key(k),
          borderRadius: BorderRadius.circular(22),
          onTap: go ?? () => Navigator.of(context).push(hrRoute<void>(page())),
          child: Ink(
            decoration: sk.box(radius: 22),
            padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s3 + 3),
            child: Row(children: [
              Icon(i, size: 24, color: ink ?? waitInk()),
              const SizedBox(width: DS.s3),
              Expanded(child: m.Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink))),
              if (end.isNotEmpty) Expanded(child: m.Text(end, key: Key('$k-n'), textAlign: TextAlign.end, style: TextStyle(fontSize: 13.5, color: sk.muted))),
              const SizedBox(width: DS.s1),
              Icon(Icons.chevron_right_rounded, size: 22, color: sk.faint),
            ]),
          ),
        ),
      ),
    );

/// ONE PERSON: For me – the tasks he gave me and what else was written with him; By me – the tasks I gave him. A task pressed is its chat.
class PersonTasksScreen extends StatefulWidget {
  const PersonTasksScreen({super.key, required this.ask, required this.book, required this.given, required this.id, required this.who});
  final HrAsk ask;
  final TaskBook book;
  final bool given;
  final String id;
  final Map who;
  @override
  State<PersonTasksScreen> createState() => _PersonTasksScreenState();
}

class _PersonTasksScreenState extends State<PersonTasksScreen> {
  String q = '';
  bool done = false;
  TaskBook get b => widget.book;

  @override
  void initState() {
    super.initState();
    Notes.i.changed.addListener(_load);
  }

  @override
  void dispose() {
    Notes.i.changed.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await b.read();
    } catch (_) {/* what is shown stays; pulled down: again */}
    if (mounted) setState(() {});
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(hrRoute<void>(page));
    if (mounted) unawaited(_load());
  }

  Widget _quick() => ChatScreen(ask: widget.ask, withId: widget.id, who: widget.who, topic: const {'kind': 'quick'});
  Future<void> _new() async {
    final v = await askNewWork(context);
    if (v == null || !mounted) return;
    await _go(v == 'task' ? GiveTaskScreen(ask: widget.ask, to: widget.who) : v == 'quick' ? _quick() : TopicScreen(ask: widget.ask, who: widget.who));
  }

  Widget _line(Map r, {bool end = false}) {
    final t = wm(r['topic']), k = ws(t['kind']), over = t.isEmpty || t['closed'] is Map, st = workState2(t, over), what = topicWhat(t);
    return waLine(
      key: Key(r['req'] == true ? 'work-req-${r['kind']}-${r['id']}' : 'work-${r['id']}'),
      lead: taskSign(icon: switch (k) { 'leave' => Icons.event_available_rounded, 'attendance' || 'regularize' || 'outside_punch' => Icons.schedule_rounded, 'document' => Icons.description_rounded, 'loan' => Icons.payments_rounded, 'task' => Icons.task_alt_rounded, _ => Icons.forum_rounded }),
      name: what.isEmpty ? (t.isEmpty ? wt('Old Chat', 'जुना chat', 'पुराना chat') : topicKind(k)) : k == 'task' || k == 'work' || k == 'document' ? what : '${topicKind(k)}, $what',
      words: ws(r['last']),
      last: ws(r['last']).isEmpty ? null : r,
      at: ws(r['at']),
      n: wn(r['n']).round(),
      under: [rkTag(st.$1, st.$2)],
      end: end,
      onTap: () => _go(workPage(widget.ask, widget.who, r)),
    );
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final p = b.people(widget.given).where((x) => ws(x.who['id']) == widget.id && (widget.id.isNotEmpty || ws(x.who['name']) == ws(widget.who['name']))).firstOrNull ?? _Who(widget.who), name = ws(p.who['name']), f = q.toLowerCase(), pad = DS.page(MediaQuery.sizeOf(context).width), real = widget.id.isNotEmpty && p.who['left'] != true;
    bool hit(TaskTalk k) => f.isEmpty || '${k.t['what']} ${k.t['details'] ?? ''}'.toLowerCase().contains(f);
    bool over(Map r) => wm(r['topic']).isEmpty || wm(r['topic'])['closed'] is Map;
    final live = <(String, Widget Function(bool))>[], end = <(String, Widget Function(bool))>[];
    for (final k in p.tasks.where(hit)) {
      (k.live ? live : end).add((k.at, (e) => _taskLine(k, widget.given, b.today, () async {
            await _openTask(context, widget.ask, k.t, widget.given, b.today);
            if (mounted) unawaited(_load());
          }, end: e)));
    }
    for (final r in p.other.where((r) => f.isEmpty || topicWhat(wm(r['topic'])).toLowerCase().contains(f))) {
      (over(r) ? end : live).add((ws(r['at']), (e) => _line(r, end: e)));
    }
    live.sort((a, b) => b.$1.compareTo(a.$1));
    end.sort((a, b) => b.$1.compareTo(a.$1));
    final n = p.tasks.where((k) => k.live).length, qn = wn(p.quick?['n']).round();
    List<Widget> list(List<(String, Widget Function(bool))> l) => l.isEmpty ? const [] : [waList([for (final (i, x) in l.indexed) x.$2(i == l.length - 1)])];
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(
        title: name,
        titleSize: 18.5,
        sub: n == 0 ? (p.online ? 'Online' : ws(p.who['designation'])) : widget.given ? wt('${_nTasks(n)} by you', 'तुम्ही दिलेली ${_nTasks(n)}', 'आपके दिए ${_nTasks(n)}') : wt('${_nTasks(n)} for you', 'तुमच्यासाठी ${_nTasks(n)}', 'आपके लिए ${_nTasks(n)}'),
        lead: rkFace(name, ws(p.who['photo']), size: 44),
        end: !real ? null : Builder(builder: (_) => hrIconBox(Icons.add_rounded, key: const Key('mate-new'), size: 42, icon: 24, tooltip: wt('New', 'नवीन', 'नया'), onTap: _new)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('mate-page'), physics: const AlwaysScrollableScrollPhysics(), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: searchBox(const Key('mate-q'), wt('Search in these tasks', 'या कामांत शोधा', 'इन कामों में खोजें'), (v) => setState(() => q = v))),
          ...list(live),
          if (live.isEmpty && q.isEmpty) Container(margin: const EdgeInsets.only(bottom: DS.s3), padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 22), child: m.Text(wt('No task is running.', 'कोणतेही काम चालू नाही.', 'कोई काम चालू नहीं।'), key: const Key('mate-none'), style: TextStyle(fontSize: 14, color: sk.muted))),
          if (end.isNotEmpty) taskWay(context, 'mate-done', Icons.check_circle_rounded, wt('Completed', 'पूर्ण', 'पूरे'), () => const SizedBox(), end: '${end.length}', ink: doneInk(), go: () => setState(() => done = !done)),
          if (done || q.isNotEmpty) ...list(end),
          if (q.length >= 2 && real) FoundWords(key: const Key('mate-found'), ask: widget.ask, q: q, j: b.chat, withId: widget.id, titles: false, onOpen: (who, r) => _go(workPage(widget.ask, who, r))),
          if (real && q.isEmpty) taskWay(context, 'mate-quick', Icons.timer_rounded, wt('Quick Chat', 'Quick Chat', 'Quick Chat'), _quick, end: qn > 0 ? wt('$qn new', '$qn नवीन', '$qn नए') : wt('Not about a task', 'कामाबद्दल नाही', 'काम के बारे में नहीं'), go: () => _go(_quick())),
        ]),
      ),
    );
  }
}

/* ───────── MY DAILY WORK: the duties of his role ───────── */
class DailyWorkScreen extends StatefulWidget {
  const DailyWorkScreen({super.key, required this.ask, this.first});
  final HrAsk ask;
  final Map? first;
  @override
  State<DailyWorkScreen> createState() => _DailyWorkScreenState();
}

class _DailyWorkScreenState extends State<DailyWorkScreen> {
  late Map? daily = widget.first;
  String err = '';
  @override
  void initState() {
    super.initState();
    if (daily == null) _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'myWork'});
      if (mounted) setState(() {
          daily = r;
          err = '';
        });
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _report(Map x, {String day = ''}) async {
    await Navigator.of(context).push<Map>(hrRoute<Map>(WorkReportScreen(ask: widget.ask, what: x, day: day)));
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final j = daily ?? const {}, items = wl(j['items']), back = wl(j['back']), off = ws(j['off']), day = ws(j['day']), done = items.where((i) => i['rep'] is Map).length, by = ampm(indiaTime(ws(j['by']))), pad = DS.page(MediaQuery.sizeOf(context).width);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: wt('My Daily Work', 'माझे रोजचे काम', 'मेरा रोज़ का काम'), sub: items.isEmpty ? '' : wt('$done of ${items.length} done', '${items.length} पैकी $done झाली', '${items.length} में से $done हुए')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('mw-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
          if (daily == null && err.isEmpty) const SkeletonList(),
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
      if (items.isNotEmpty) taskWay(context, 'mw-score', Icons.donut_large_rounded, wt('My Monthly Score', 'माझा महिन्याचा score', 'मेरा महीने का score'), () => WorkScoreScreen(ask: widget.ask)),
        ]),
      ),
    );
  }
}

/* ───────── HAND OVER ───────── */
/// (his approved picture 26, "Hand over") only who assigned it: the same task goes to another person; the older messages are sealed again for him on THIS phone – the server cannot read them.
class HandOverScreen extends StatefulWidget {
  const HandOverScreen({super.key, required this.ask, required this.task, this.old = const [], this.me = ''});
  final HrAsk ask;
  final Map task;

  /// the messages of its chat with the one who has it now, opened on this phone
  final List<Map> old;
  final String me;
  @override
  State<HandOverScreen> createState() => _HandOverScreenState();
}

class _HandOverScreenState extends State<HandOverScreen> {
  Map? to;
  bool share = true, busy = false;
  String err = '';
  int sent = 0;
  final note = TextEditingController();
  Map get from => wm(widget.task['who']);
  List<Map> get _old {
    final l = [for (final x in widget.old) if (x['shut'] != true) x];
    return l.length > 60 ? l.sublist(l.length - 60) : l;
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final l = await Navigator.of(context).push<List<Map>>(hrRoute<List<Map>>(PickPeopleScreen(ask: widget.ask, one: true, not: {ws(from['id']), for (final p in wl(widget.task['people'])) ws(p['id'])}, title: wt('Hand Over To', 'कोणाकडे द्यायचे', 'किसे सौंपें'))));
    if (l != null && l.isNotEmpty && mounted) setState(() => to = l.first);
  }

  /// false: his phone cannot read messages yet
  Future<bool> _shareOld(Map p) async {
    final r = await widget.ask({'action': 'chatTask', 'task': widget.task['id']});
    ChatSeal.i.learn(r['keys']);
    final w = wl(r['people']).where((x) => ws(x['id']) == ws(p['id'])).firstOrNull, kid = ws(w?['kid']);
    if (w == null || w['write'] != true || kid.isEmpty) return false;
    for (final x in _old) {
      final f = wl(x['files']), fw = wm(x['fw']), was = {'by': fw.isNotEmpty ? fw['by'] : x['mine'] == true ? widget.me : ws(from['name']), 'at': fw.isNotEmpty ? fw['at'] : x['at']};
      await widget.ask({
        'action': 'chatTaskSend',
        'client_id': 'ho${widget.task['id']}-${x['id']}-${ws(p['code'])}'.padRight(12, '0'),
        'kind': x['loc'] is Map ? 'place' : f.isEmpty ? 'text' : ws(f.first['k']),
        'old': true,
        'files': [for (final y in f) {'t': y['t'], 'size': y['s'] ?? 0}],
        'to': [{'with': p['id'], 'topic': w['topic'], 'enc': await ChatSeal.i.seal({'t': ws(x['text']), if (f.isNotEmpty) 'f': [for (final y in f) {'k': y['key'], 'n': y['n'], 't': y['k'], if (y['d'] != null) 'd': y['d'], if (y['s'] != null) 's': y['s']}], if (x['loc'] is Map) 'loc': x['loc'], 'fw': was}, kid)}],
      });
      if (mounted) setState(() => sent++);
    }
    return true;
  }

  Future<void> _go() async {
    final p = to;
    if (p == null) return _pick();
    if (busy) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask({'action': 'workTaskMove', 'id': widget.task['id'], 'to': p['id'], 'note': note.text.trim()});
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
      return;
    }
    var said = wt('Handed over to ${p['name']}.', '${p['name']} यांच्याकडे दिले.', '${p['name']} को सौंपा।'), bad = false;
    if (share && _old.isNotEmpty) {
      try {
        if (!await _shareOld(p)) {
          bad = true;
          said = wt('Handed over. The old chat could not be shared: ${p['name']} has not opened chat in the app yet.', 'काम दिले. जुना chat देता आला नाही: ${p['name']} यांनी app मध्ये chat अजून उघडला नाही.', 'काम सौंपा। पुराना chat साझा नहीं हुआ: ${p['name']} ने app में chat अभी नहीं खोला।');
        }
      } catch (_) {
        bad = true;
        said = wt('Handed over. Only $sent of ${_old.length} old messages were shared.', 'काम दिले. जुन्या ${_old.length} पैकी $sent messages गेले.', 'काम सौंपा। पुराने ${_old.length} में से $sent messages गए।');
      }
    }
    if (!mounted) return;
    toast(context, said, bad: bad);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final pad = DS.page(MediaQuery.sizeOf(context).width), p = to, n = _old.length;
    Widget one(Map w, String sub, {Key? key, VoidCallback? go}) => Expanded(
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(18),
            onTap: busy ? null : go,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DS.s2),
              child: Column(children: [
                w.isEmpty ? Container(width: 74, height: 74, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: sk.blank, border: Border.all(color: const Color(0xFFD9A93F), width: 1.5)), child: Icon(Icons.person_add_alt_1_rounded, size: 30, color: waitInk())) : rkFace(ws(w['name']), ws(w['photo']), size: 74),
                const SizedBox(height: DS.s2),
                m.Text(w.isEmpty ? wt('Choose A Person', 'व्यक्ती निवडा', 'व्यक्ति चुनें') : ws(w['name']), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)),
                if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: 13, fontWeight: go == null ? FontWeight.w400 : FontWeight.w600, color: go == null ? sk.muted : waitInk())),
              ]),
            ),
          ),
        );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: sk.bg,
        appBar: RoyalHead(title: wt('Hand Over', 'दुसऱ्याला द्या', 'दूसरे को सौंपें'), sub: ws(widget.task['what'])),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.cardLine ?? const Color(0xFFEFE6CC)))),
          padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s3 + MediaQuery.viewPaddingOf(context).bottom),
          child: rkButton(p == null ? wt('Choose A Person', 'व्यक्ती निवडा', 'व्यक्ति चुनें') : wt('Hand Over To ${_first(ws(p['name']))}', '${_first(ws(p['name']))} यांना द्या', '${_first(ws(p['name']))} को सौंपें'), key: const Key('ho-go'), height: 52, size: 16, busy: busy, onTap: _go),
        ),
        body: ListView(key: const Key('ho-page'), padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s6), children: [
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('ho-err'))),
          Container(
            padding: const EdgeInsets.all(DS.s3),
            decoration: sk.box(radius: 24),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              one(from, wt('Has it now', 'आता यांच्याकडे', 'अभी इनके पास')),
              Padding(padding: const EdgeInsets.only(top: 26), child: Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, gradient: sk.fill), child: const Icon(Icons.arrow_forward_rounded, size: 22, color: Sk.goldInk))),
              one(p ?? const {}, p == null ? '' : wt('Change', 'बदला', 'बदलें'), key: const Key('ho-to'), go: _pick),
            ]),
          ),
          const SizedBox(height: DS.s3),
          if (n > 0)
            Container(
              margin: const EdgeInsets.only(bottom: DS.s3),
              padding: const EdgeInsets.all(DS.s4),
              decoration: sk.box(radius: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                m.Text(wt('Share the old chat and files too?', 'जुना chat आणि files पण द्यायच्या?', 'पुराना chat और files भी दें?'), style: royal(15.5, sk.ink)),
                const SizedBox(height: DS.s3),
                rkSeg([('yes', null, wt('Yes', 'हो', 'हाँ')), ('no', null, wt('No', 'नाही', 'नहीं'))], share ? 'yes' : 'no', (k) => busy ? null : setState(() => share = k == 'yes'), prefix: 'ho-old-'),
                if (busy && share && sent > 0) Padding(padding: const EdgeInsets.only(top: DS.s3), child: m.Text(wt('Sharing $sent of $n…', '$n पैकी $sent देत आहे…', '$n में से $sent दे रहा है…'), style: TextStyle(fontSize: 13.5, color: sk.muted))),
              ]),
            ),
          TextField(key: const Key('ho-note'), controller: note, enabled: !busy, minLines: 2, maxLines: 5, maxLength: 500, textCapitalization: TextCapitalization.sentences, decoration: hrInput(label: wt('Note (optional)', 'माहिती (हवी असेल तर)', 'Note (चाहें तो)')).copyWith(counterText: '')),
          const SizedBox(height: DS.s3),
          m.Text(wt('Both get a message.', 'दोघांनाही message जातो.', 'दोनों को message जाता है।'), textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: sk.muted)),
        ]),
      ),
    );
  }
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
            FilesRow(widget.hold, button: true, any: () async {
              final h = await askAttachAny(context, place: false, voice: false);
              if (h != null) await widget.hold.pick(h);
            }),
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


/* ───────── ALL SITES (3.268.0 – his words: "sujit sir la mhanje je mi employe select krel tyana site wise konach kay kuthe task chalu aahet te disayla haw"; 3.270.0 – his approved picture 27: the latest on top) – only who HR chose (rcl-hr `workAll`, read only) ───────── */
class AllSitesView extends StatefulWidget {
  const AllSitesView({super.key, required this.ask, required this.top});
  final HrAsk ask;
  final Widget top;
  @override
  State<AllSitesView> createState() => _AllSitesViewState();
}

Map _whoOf(Map j, Object? id) => [...wl(j['people']), ...wl(j['givers'])].where((p) => ws(p['id']) == ws(id)).firstOrNull ?? const {};
String _fromTo(Map j, Map t) {
  final a = _first(ws(t['by'])), b = _first(ws(_whoOf(j, t['to'])['name']));
  return wt('$a assigned to $b', '$a यांनी $b यांना दिले', '$a ने $b को दिया');
}

(String, String) _sitePill(Map t, String today) => _open(t) ? taskDue(ws(t['due']), today) : (wt('To check', 'तपासायचे', 'जाँचना है'), 'g');
String _lastAt(Map t) => ws(t['at']).isEmpty ? ws(t['given_at']) : ws(t['at']);

/// a task of a site: who gave it and who has it – two faces
Widget _siteTask(BuildContext context, HrAsk ask, Map j, Map t, {bool end = false}) {
  final to = _whoOf(j, t['to']), by = {'name': t['by'], ..._whoOf(j, t['by_id'])}, st = _sitePill(t, ws(j['today']));
  return waLine(
    key: Key('al-t-${t['id']}'),
    lead: SizedBox(
      width: 56,
      height: 52,
      child: Stack(children: [rkFace(ws(by['name']), ws(by['photo']), size: 37), Positioned(right: 0, bottom: 0, child: rkFace(ws(to['name']), ws(to['photo']), size: 37))]),
    ),
    name: ws(t['what']),
    words: _fromTo(j, t),
    at: _lastAt(t),
    under: [rkTag(st.$1, st.$2)],
    end: end,
    onTap: () => Navigator.of(context).push(hrRoute<void>(SiteTaskScreen(ask: ask, j: j, t: t))),
  );
}

bool _siteHit(Map j, Map t, String f) => f.isEmpty || '${t['what']} ${_whoOf(j, t['to'])['name']} ${_whoOf(j, t['to'])['code']} ${t['by']}'.toLowerCase().contains(f);

class _AllSitesViewState extends State<AllSitesView> {
  Map? j;
  String err = '', q = '';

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
    final f = q.toLowerCase(), rows = wl(j?['rows'])..sort((a, b) => _lastAt(b).compareTo(_lastAt(a))), pad = DS.page(MediaQuery.sizeOf(context).width);
    int sum(String k) => wl(j?['sites']).fold(0, (a, x) => a + wn(x[k]).round());
    final sites = [for (final x in wl(j?['sites'])) if (wn(x['running']) + wn(x['review']) > 0) (rows.where((t) => ws(t['site']) == ws(x['code'])).firstOrNull, x)]..sort((a, b) => _lastAt(b.$1 ?? const {}).compareTo(_lastAt(a.$1 ?? const {})));
    final show = [for (final s in sites) if (f.isEmpty || '${s.$2['name']} ${s.$2['code']}'.toLowerCase().contains(f)) s], found = f.length < 2 ? const <Map>[] : [for (final t in rows) if (_siteHit(j!, t, f)) t].take(80).toList();
    Widget num(String k, String t, String v) => Expanded(
          child: Column(children: [
            m.Text(v, key: Key('al-$k'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 25, fontWeight: FontWeight.w800, color: Royal.gold, height: 1.2)),
            FittedBox(fit: BoxFit.scaleDown, child: m.Text(t, maxLines: 1, style: const TextStyle(fontSize: 13, color: Colors.white))),
          ]),
        );
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(key: const Key('mt-page'), physics: const AlwaysScrollableScrollPhysics(), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        widget.top,
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('al-err')),
        if (j == null && err.isEmpty) const SkeletonList(),
        if (j != null) ...[
          Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: searchBox(const Key('al-find'), wt('Search a site, name or task', 'Site, नाव किंवा काम शोधा', 'Site, नाम या काम खोजें'), (v) => setState(() => q = v))),
          if (f.isEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: DS.s3),
              padding: const EdgeInsets.symmetric(vertical: DS.s4, horizontal: DS.s2),
              decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFD9A93F), width: 1.2)),
              child: Row(children: [num('run', wt('Running', 'चालू', 'चालू'), '${sum('running') + sum('review')}'), num('late', wt('Late', 'उशीर', 'देर'), '${sum('late')}'), num('done', wt('Done', 'झाली', 'हुए'), '${sum('completed')}')]),
            ),
          if (show.isNotEmpty)
            waList([
              for (final (i, (t, x)) in show.indexed)
                waLine(
                  key: Key('al-${x['code']}'),
                  lead: taskSign(icon: Icons.apartment_rounded, size: 50),
                  name: ws(x['name']),
                  words: ws(t?['what']),
                  at: _lastAt(t ?? const {}),
                  under: [
                    rkTag(wt('${wn(x['running']).round() + wn(x['review']).round()} running', '${wn(x['running']).round() + wn(x['review']).round()} चालू', '${wn(x['running']).round() + wn(x['review']).round()} चालू'), 'b'),
                    if (wn(x['late']) > 0) rkTag(wt('${wn(x['late']).round()} late', '${wn(x['late']).round()} उशीर', '${wn(x['late']).round()} देर'), 'r'),
                  ],
                  end: i == show.length - 1,
                  onTap: () => Navigator.of(context).push(hrRoute<void>(SiteTasksScreen(ask: widget.ask, j: j!, site: x))),
                ),
            ]),
          if (found.isNotEmpty) waList([for (final (i, t) in found.indexed) _siteTask(context, widget.ask, j!, t, end: i == found.length - 1)]),
          if (show.isEmpty && found.isEmpty) Container(padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 22), child: m.Text(f.isEmpty ? wt('No task is running.', 'कोणतेही काम चालू नाही.', 'कोई काम चालू नहीं।') : wt('Nothing found.', 'काही सापडले नाही.', 'कुछ नहीं मिला।'), style: TextStyle(fontSize: 14, color: sk.muted))),
        ],
      ]),
    );
  }
}

/// one site: who gave which task to whom, the latest on top
class SiteTasksScreen extends StatefulWidget {
  const SiteTasksScreen({super.key, required this.ask, required this.j, required this.site});
  final HrAsk ask;
  final Map j, site;
  @override
  State<SiteTasksScreen> createState() => _SiteTasksScreenState();
}

class _SiteTasksScreenState extends State<SiteTasksScreen> {
  String q = '', view = '';
  Future<void> _filter() async {
    final v = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      builder: (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (k, t) in [('', wt('All Tasks', 'सगळी कामे', 'सभी काम')), ('late', wt('Late', 'उशीर झालेली', 'देर से')), ('today', wt('Due Today', 'आजची', 'आज तक')), ('check', wt('To Check', 'तपासायची', 'जाँचने हैं'))])
          ListTile(key: Key('al-f-$k'), contentPadding: const EdgeInsets.symmetric(horizontal: DS.s5), title: m.Text(t, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)), trailing: view == k ? Icon(Icons.check_circle_rounded, color: waitInk()) : null, onTap: () => Navigator.of(c).pop(k)),
        const SizedBox(height: DS.s4),
      ]),
    );
    if (v != null && mounted) setState(() => view = v);
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final f = q.toLowerCase(), pad = DS.page(MediaQuery.sizeOf(context).width), today = ws(widget.j['today']);
    final rows = wl(widget.j['rows']).where((t) => ws(t['site']) == ws(widget.site['code']) && _siteHit(widget.j, t, f) && switch (view) { 'late' => t['over'] == true, 'today' => _open(t) && ws(t['due']) == today, 'check' => !_open(t), _ => true }).toList()..sort((a, b) => _lastAt(b).compareTo(_lastAt(a)));
    final run = wn(widget.site['running']).round() + wn(widget.site['review']).round(), late = wn(widget.site['late']).round();
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: ws(widget.site['name']), sub: [wt('$run running', '$run चालू', '$run चालू'), if (late > 0) wt('$late late', '$late उशीर', '$late देर')].join(', '), end: Builder(builder: (_) => hrIconBox(Icons.tune_rounded, key: const Key('al-filter'), size: 42, icon: 21, tooltip: 'Filter', onTap: _filter))),
      body: ListView(key: const Key('al-page'), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: searchBox(const Key('al-q'), wt('Search a name or task', 'नाव किंवा काम शोधा', 'नाम या काम खोजें'), (v) => setState(() => q = v))),
        if (rows.isNotEmpty) waList([for (final (i, t) in rows.take(300).indexed) _siteTask(context, widget.ask, widget.j, t, end: i == rows.length - 1)]),
        if (rows.isEmpty) Container(padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 22), child: m.Text(f.isEmpty && view.isEmpty ? wt('No task is running here.', 'इथे कोणतेही काम चालू नाही.', 'यहाँ कोई काम चालू नहीं।') : wt('Nothing found.', 'काही सापडले नाही.', 'कुछ नहीं मिला।'), style: TextStyle(fontSize: 14, color: sk.muted))),
      ]),
    );
  }
}

/// one task of a site: where it stands – never its chat
class SiteTaskScreen extends StatelessWidget {
  const SiteTaskScreen({super.key, required this.ask, required this.j, required this.t});
  final HrAsk ask;
  final Map j, t;
  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final today = ws(j['today']), to = _whoOf(j, t['to']), by = {'name': t['by'], ..._whoOf(j, t['by_id'])}, pad = DS.page(MediaQuery.sizeOf(context).width), st = _sitePill(t, today), site = wl(j['sites']).where((s) => ws(s['code']) == ws(t['site'])).firstOrNull, files = wn(t['files']).round(), time = ws(t['time']);
    Widget one(Map w, String sub) => Expanded(child: Column(children: [rkFace(ws(w['name']), ws(w['photo']), size: 74), const SizedBox(height: DS.s2), m.Text(ws(w['name']), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)), m.Text(sub, style: TextStyle(fontSize: 13, color: sk.muted))]));
    Widget fact(IconData i, String k, String v) => Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
          child: Row(children: [Icon(i, size: 22, color: waitInk()), const SizedBox(width: DS.s3), m.Text(k, style: TextStyle(fontSize: 14, color: sk.muted)), const SizedBox(width: DS.s3), Expanded(child: m.Text(v, textAlign: TextAlign.end, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)))]),
        );
    final road = [
      (Icons.add_task_rounded, waitInk(), wt('Assigned', 'दिले', 'दिया'), ws(t['given_at'])),
      if (ws(t['opened']).isNotEmpty) (Icons.visibility_rounded, sk.link, wt('Opened by ${_first(ws(to['name']))}', '${_first(ws(to['name']))} यांनी उघडले', '${_first(ws(to['name']))} ने खोला'), ws(t['opened'])),
      if (!_open(t)) (Icons.check_circle_rounded, doneInk(), wt('Marked Done', 'पूर्ण झाले सांगितले', 'पूरा बताया'), ws(t['done_at'])),
    ];
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: ws(t['what']), titleSize: 17.5, sub: ws(site?['name'])),
      body: ListView(key: const Key('at-page'), padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        Container(
          margin: const EdgeInsets.only(bottom: DS.s3),
          padding: const EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s1),
          decoration: sk.box(radius: 24),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [one(by, wt('Assigned by', 'कोणी दिले', 'किसने दिया')), Padding(padding: const EdgeInsets.only(top: 24), child: Icon(Icons.arrow_forward_rounded, size: 28, color: waitInk())), one(to, wt('Has it now', 'आता यांच्याकडे', 'अभी इनके पास'))]),
            const SizedBox(height: DS.s3),
            fact(Icons.event_rounded, wt('Last Date', 'शेवटची तारीख', 'अंतिम तारीख'), [_cap(taskDay(ws(t['due']), today)), if (time.isNotEmpty) ampm(time)].join(', ')),
            fact(Icons.flag_rounded, wt('Now', 'आता', 'अभी'), st.$1),
            if (files > 0) fact(Icons.attach_file_rounded, 'Files', '$files'),
            if (files > 0) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: Align(alignment: Alignment.centerLeft, child: WorkFiles(ask: ask, of: {'task': t['id'], 'part': _open(t) ? 'given' : 'done'}, title: ws(t['what'])))),
          ]),
        ),
        Container(
          margin: const EdgeInsets.only(bottom: DS.s3),
          padding: const EdgeInsets.all(DS.s4),
          decoration: sk.box(radius: 24),
          child: Column(children: [
            for (final (i, x) in road.indexed)
              Padding(
                padding: EdgeInsets.only(bottom: i == road.length - 1 ? 0 : DS.s3 + 1),
                child: Row(children: [Icon(x.$1, size: 25, color: x.$2), const SizedBox(width: DS.s3), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(x.$3, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)), m.Text(_cap(_when(x.$4, today)), style: TextStyle(fontSize: 13, color: sk.muted))]))]),
              ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.all(DS.s4),
          decoration: sk.box(radius: 22),
          child: Row(children: [Icon(Icons.lock_rounded, size: 21, color: sk.muted), const SizedBox(width: DS.s3), Expanded(child: m.Text(wt('Chat is seen only by the people of this task.', 'Chat फक्त या कामातल्या लोकांनाच दिसतो.', 'Chat केवल इस काम के लोगों को दिखता है।'), style: TextStyle(fontSize: 13.8, color: sk.muted, height: 1.4)))]),
        ),
      ]),
    );
  }
}
