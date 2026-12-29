/// (3.262.0 – his words of 28-12-2026: "1 hour later: reporting manager gets one list of missing names"; "one-time tasks (person, due date, photo proof;
/// closes only when the manager accepts)"; "next morning: he gets one site-wise summary"; his approved picture 4) MY WORK – who has people under him:
///  · [TeamWorkScreen] – a day: sent, missing, on leave; who is missing with what and "Remind";
///  · [PersonWorkScreen] – one person's day: each duty, his words, the photos (full screen inside the app), his voice;
///  · [GiveTaskScreen] – to whom, what, by when, its photos / PDFs (3.267.0: his tasks and the ones to review are in my_tasks.dart);
///  · [WorkSummaryScreen] – yesterday, site by site, who is missing again and again, the tasks overdue.
/// Whom he may see or give to is rcl-hr's (`lib/act_work.js` – the whole chain under him); nobody accepts his own.
library;

import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:url_launcher/url_launcher.dart';

import '../core/attend.dart' show indiaTime;
import '../core/ds.dart';
import '../core/my_work.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'hr_me.dart' show hrFace, kMeSky;
import 'messages.dart' show FileHold, FilesRow;
import 'my_docs.dart' show FileViewer, ViewFile;
import 'my_work.dart' show WorkScoreScreen, kWorkGold, kWorkSoft, repLine, workAmber, workDay, workGreen, workLook, workRed, workSign, workState;

String _plus(String ymd, int n) => DateTime.parse('${ymd}T00:00:00Z').add(Duration(days: n)).toIso8601String().substring(0, 10);
Widget _face(String name, {double size = 42}) => hrFace(name, '', size: size, radius: size / 2, bg: sk.dark ? const Color(0xFF2E2E33) : const Color(0xFF14224A), ink: const Color(0xFFF3D889), letters: size * .34);
EdgeInsets _pad(BuildContext c) {
  final p = DS.page(MediaQuery.sizeOf(c).width);
  return EdgeInsets.fromLTRB(p, DS.s3, p, DS.s8 + MediaQuery.paddingOf(c).bottom);
}

Widget _small(Key key, String en, String mr, VoidCallback? on, {IconData? icon, bool navy = false}) => FilledButton(
      key: key,
      onPressed: on,
      style: FilledButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 14), elevation: 0, backgroundColor: navy ? (sk.dark ? const Color(0xFF3A3427) : const Color(0xFF14224A)) : (sk.dark ? const Color(0xFF2A2A30) : const Color(0xFFF4F5FA)), foregroundColor: navy ? Colors.white : sk.ink, disabledBackgroundColor: sk.dark ? const Color(0xFF242428) : const Color(0xFFF1F2F6), shape: const StadiumBorder()),
      child: Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, size: 17, color: navy ? null : workAmber), const SizedBox(width: 5)], Text(en, mr: mr, maxLines: 1, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))]),
    );

/// a person's line in a card
Widget _line(Widget lead, String a, String b, Widget? end, {Key? key, bool last = false, bool red = false, VoidCallback? onTap}) => InkWell(
      key: key,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [
          lead,
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(a, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25)),
              if (b.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(b, style: TextStyle(fontSize: 12.5, color: red ? workRed : sk.muted, height: 1.3))),
            ]),
          ),
          if (end != null) ...[const SizedBox(width: DS.s2), end],
        ]),
      ),
    );

class TeamWorkScreen extends StatefulWidget {
  const TeamWorkScreen({super.key, required this.ask, this.day = ''});
  final HrAsk ask;
  final String day;
  @override
  State<TeamWorkScreen> createState() => _TeamWorkScreenState();
}

class _TeamWorkScreenState extends State<TeamWorkScreen> {
  Map? d;
  String err = '', only = '';
  late String day = widget.day;
  bool all = false, reading = false;
  final Set<String> told = {};
  String telling = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => reading = true);
    try {
      final j = await widget.ask({'action': 'workTeam', if (day.isNotEmpty) 'day': day, if (all) 'all': true});
      if (!mounted) return;
      setState(() {
        d = j;
        day = ws(j['day']);
        err = '';
      });
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  Future<void> _remind(Map p) async {
    setState(() => telling = ws(p['id']));
    try {
      final r = await widget.ask({'action': 'workRemind', 'id': p['id'], 'day': day});
      if (!mounted) return;
      setState(() => told.add(ws(p['id'])));
      toast(context, r['again'] == true ? wt('${p['name']} was reminded a short time ago.', '${p['name']} यांना थोड्या वेळापूर्वीच आठवण दिली आहे.') : wt('${p['name']} is reminded.', '${p['name']} यांना आठवण पाठवली.'));
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    } finally {
      if (mounted) setState(() => telling = '');
    }
  }

  void _person(Map p) => Navigator.of(context).push(hrRoute<void>(PersonWorkScreen(ask: widget.ask, person: p, day: day)));

  static String why(String w) => switch (w) { 'leave' => wt('On leave', 'रजेवर'), 'off' => wt('Weekly off', 'Weekly off'), 'holiday' => wt('Holiday', 'सुट्टी'), _ => wt('Not in', 'आलेले नाहीत') };

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final j = d ?? const {}, n = wm(j['n']), today = ws(j['today']), missing = wl(j['missing']), sent = wl(j['sent']), away = wl(j['away']);
    Widget count(String k, String en, String mr, Object? v, Color c) {
      final on = only == k;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            key: Key('wt-c-$k'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => only = on ? '' : k),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: DS.s3, horizontal: 4),
              decoration: sk.box(radius: 18).copyWith(border: on ? Border.all(color: const Color(0xFFDDAD40), width: 1.6) : null),
              child: Column(mainAxisSize: MainAxisSize.min, children: [m.Text('${wn(v).round()}', style: TextStyle(fontFamily: 'Montserrat', fontSize: 23, fontWeight: FontWeight.w800, color: c)), FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted)))]),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Team work', mr: 'टीमचे काम', height: 64),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('wt-page'), padding: _pad(context), children: [
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false)),
          if (d == null && err.isEmpty) const SkeletonList(),
          if (d != null) ...[
            Row(children: [
              IconButton(key: const Key('wt-prev'), tooltip: wt('The day before', 'आधीचा दिवस'), onPressed: reading ? null : () { day = _plus(day, -1); _load(); }, icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(child: m.Text(day == today ? wt('Today · ${dayName(day)}', 'आज · ${dayName(day)}') : workDay(day), key: const Key('wt-day'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink))),
              IconButton(key: const Key('wt-next'), tooltip: wt('The next day', 'पुढचा दिवस'), onPressed: reading || day.compareTo(today) >= 0 ? null : () { day = _plus(day, 1); _load(); }, icon: const Icon(Icons.chevron_right_rounded)),
            ]),
            if (j['more'] == true)
              Padding(
                padding: const EdgeInsets.only(bottom: DS.s3),
                child: SegmentedButton<bool>(
                  key: const Key('wt-all'),
                  showSelectedIcon: false,
                  segments: [ButtonSegment(value: false, label: Text('Report to me', mr: 'मला report करणारे', maxLines: 1)), ButtonSegment(value: true, label: Text('Everybody', mr: 'सगळे', maxLines: 1))],
                  selected: {all},
                  onSelectionChanged: reading ? null : (v) { all = v.first; _load(); },
                ),
              ),
            Row(children: [count('sent', 'Submitted', 'पाठवले', n['sent'], workGreen), const SizedBox(width: DS.s2 + 2), count('left', 'Missing', 'राहिले', n['left'], workRed), const SizedBox(width: DS.s2 + 2), count('away', 'Leave / not in', 'रजा / नाहीत', wn(n['leave']) + wn(n['notin']), sk.muted)]),
            const SizedBox(height: DS.s3),
            if ((only.isEmpty || only == 'left') && missing.isNotEmpty)
              hrCard(key: const Key('wt-missing'), [
                hrTitle('Missing', 'राहिलेले'),
                for (final (i, p) in missing.indexed)
                  _line(
                    _face(ws(p['name'])),
                    ws(p['name']),
                    [if (wn(p['before']) > 0) wt('Day ${wn(p['before']).round() + 1} in a row', 'सलग ${wn(p['before']).round() + 1} वा दिवस'), wl(p['left']).map(dutyName).join(', '), if (p['over'] != true && day == today) wt('until ${indiaTime(ws(p['by']))}', '${indiaTime(ws(p['by']))} पर्यंत वेळ', '${indiaTime(ws(p['by']))} तक समय')].join(' · '),
                    day.compareTo(_plus(today, -1)) < 0 ? null : _small(Key('wt-r-${p['code']}'), told.contains(ws(p['id'])) ? 'Reminded' : 'Remind', told.contains(ws(p['id'])) ? 'आठवण दिली' : 'आठवण द्या', telling.isNotEmpty || told.contains(ws(p['id'])) ? null : () => _remind(p), icon: Icons.notifications_active_rounded),
                    key: Key('wt-p-${p['code']}'),
                    red: wn(p['before']) > 0,
                    last: i == missing.length - 1,
                    onTap: () => _person(p),
                  ),
              ]),
            if (only.isEmpty && missing.isEmpty) hrCard(key: const Key('wt-none'), [m.Text(sent.isEmpty && away.isEmpty ? wt('No work is set for your team yet. HR sets it on the web: My Work.', 'तुमच्या टीमसाठी काम अजून ठरवलेले नाही. HR ते web वर ठरवते: My Work.') : sent.isEmpty ? wt('Nobody of your team is at work yet.', 'टीममधील कोणी अजून कामावर नाही.') : wt('Everybody who is at work has sent it.', 'कामावर असलेल्या सगळ्यांनी पाठवले आहे.'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.35))]),
            if ((only.isEmpty || only == 'sent') && sent.isNotEmpty) ...[
              const SizedBox(height: DS.s3),
              hrCard(key: const Key('wt-sent'), [
                hrTitle('Submitted', 'पाठवले'),
                for (final (i, p) in sent.indexed) _line(_face(ws(p['name'])), ws(p['name']), wl(p['items']).map((x) => wm(x['rep'])['done'] == true ? dutyName(x) : wt('${dutyName(x)}: not done', '${dutyName(x)}: झाले नाही', '${dutyName(x)}: नहीं हुआ')).join(' · '), ws(p['st']) == 'late' ? stateChip(wt('Late', 'उशिरा'), 's') : Icon(Icons.chevron_right_rounded, size: 21, color: sk.muted), key: Key('wt-p-${p['code']}'), last: i == sent.length - 1, onTap: () => _person(p)),
              ]),
            ],
            if ((only.isEmpty || only == 'away') && away.isNotEmpty) ...[
              const SizedBox(height: DS.s3),
              hrCard(key: const Key('wt-away'), [
                hrTitle('Nothing is asked of them', 'यांना काही विचारले जात नाही'),
                for (final (i, p) in away.indexed) _line(_face(ws(p['name'])), ws(p['name']), why(ws(p['why'])), null, last: i == away.length - 1),
              ]),
            ],
          ],
        ]),
      ),
    );
  }

}

/// The photos and the voice of a report / a task – asked when it is opened; a photo opens full screen inside the app, the voice in the phone's player.
class WorkFiles extends StatefulWidget {
  const WorkFiles({super.key, required this.ask, required this.of, required this.title});
  final HrAsk ask;

  /// { report: id } or { task: id }
  final Map<String, Object?> of;
  final String title;
  @override
  State<WorkFiles> createState() => _WorkFilesState();
}

class _WorkFilesState extends State<WorkFiles> {
  List<Map>? files;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List<Map>> _read() async => wl((await widget.ask({'action': 'workFiles', ...widget.of}))['files']);
  Future<void> _load() async {
    try {
      final l = await _read();
      if (mounted) setState(() => files = l);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  void _open(int at) => Navigator.of(context).push(hrRoute<void>(FileViewer(title: widget.title, start: at, files: [
        for (final (i, f) in files!.where((f) => f['kind'] != 'voice').indexed) ViewFile(name: ws(f['name']).isNotEmpty ? ws(f['name']) : '${widget.title} ${i + 1}', mime: f['kind'] == 'pdf' ? 'application/pdf' : 'image/jpeg', sub: '', link: () async => ws((await _read()).where((f) => f['kind'] != 'voice').elementAt(i)['url'])),
      ])));

  @override
  Widget build(BuildContext context) {
    if (err.isNotEmpty) return m.Text(err, style: TextStyle(fontSize: 13, color: workRed));
    final l = files;
    if (l == null) return const Padding(padding: EdgeInsets.all(DS.s3), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)));
    final ph = [for (final f in l) if (f['kind'] != 'voice') f], v = l.where((f) => f['kind'] == 'voice').firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (ph.isNotEmpty)
        Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          for (final (i, f) in ph.indexed) GestureDetector(key: Key('wf-$i'), onTap: () => _open(i), child: f['kind'] == 'pdf' ? Container(width: 104, height: 104, padding: const EdgeInsets.all(DS.s2), decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(14)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.picture_as_pdf_rounded, size: 34, color: sk.link), const SizedBox(height: 4), m.Text(ws(f['name']), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: sk.ink))])) : ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(ws(f['url']), width: 104, height: 104, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 104, height: 104, color: sk.dark ? const Color(0xFF2E2E33) : const Color(0xFFDDE3EE), child: Icon(Icons.image_outlined, color: sk.muted))))),
        ]),
      if (v != null)
        TextButton.icon(
          key: const Key('wf-voice'),
          onPressed: () async {
            try {
              await launchUrl(Uri.parse(ws(v['url'])), mode: LaunchMode.externalApplication);
            } catch (_) {/* no player on this phone */}
          },
          icon: const Icon(Icons.play_circle_outline_rounded, size: 21),
          label: Text('Hear the voice', mr: 'आवाज ऐका'),
        ),
      if (l.isEmpty) m.Text(wt('The files are not there any more.', 'Files आता उपलब्ध नाहीत.'), style: TextStyle(fontSize: 13, color: sk.muted)),
    ]);
  }
}

class PersonWorkScreen extends StatelessWidget {
  const PersonWorkScreen({super.key, required this.ask, required this.person, required this.day});
  final HrAsk ask;
  final Map person;
  final String day;

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final items = wl(person['items']);
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: ws(person['name']), mr: ws(person['name']), height: 84, below: [m.Text([ws(person['code']), if (ws(person['designation']).isNotEmpty) ws(person['designation']), workDay(day)].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.onHead.withValues(alpha: .72)))]),
      body: ListView(key: const Key('wp-page'), padding: _pad(context), children: [
        for (final i in items) ...[
          () {
            final r = i['rep'] is Map ? i['rep'] as Map : null, say = r == null ? '' : [ws(r['why']), if (r['auto'] != true) ws(r['note'])].where((x) => x.isNotEmpty).join('\n');
            return hrCard(key: Key('wp-i-${i['id']}'), [
              Row(children: [workSign(workLook(i), size: 38), const SizedBox(width: DS.s3), Expanded(child: m.Text(dutyName(i), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25))), workState(r)]),
              const SizedBox(height: DS.s2),
              m.Text(r == null ? wt('Not sent', 'पाठवले नाही') : repLine(i, r), style: TextStyle(fontSize: 13, fontWeight: r == null ? FontWeight.w700 : FontWeight.w400, color: r == null ? workRed : sk.muted, height: 1.35)),
              if (say.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(say, style: TextStyle(fontSize: 15, color: sk.ink, height: 1.4))),
              if (r != null && (wn(r['photos']) > 0 || r['voice'] == true)) Padding(padding: const EdgeInsets.only(top: DS.s3), child: WorkFiles(ask: ask, of: {'report': r['id']}, title: dutyName(i))),
            ]);
          }(),
          const SizedBox(height: DS.s3),
        ],
        OutlinedButton(key: const Key('wp-score'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => Navigator.of(context).push(hrRoute<void>(WorkScoreScreen(ask: ask, id: ws(person['id']), name: ws(person['name'])))), child: Text('Score of the month', mr: 'महिन्याचा score')),
      ]),
    );
  }
}

/* ───────────────────────── A ONE-TIME TASK ───────────────────────── */
class GiveTaskScreen extends StatefulWidget {
  const GiveTaskScreen({super.key, required this.ask, this.to = const {}});
  final HrAsk ask;
  final Map to;
  @override
  State<GiveTaskScreen> createState() => _GiveTaskScreenState();
}

class _GiveTaskScreenState extends State<GiveTaskScreen> {
  final what = TextEditingController();
  late Map to = widget.to;
  late String due = today;
  bool busy = false;
  late final FileHold hold = FileHold(widget.ask, (a, b, c) => SessionScope.read(context).api.hrFile(a, b, c), via: 'workFileUrl');
  String err = '';
  late final String cid = WorkSend(widget.ask, (a, b, c) async {}).cid;

  String get today => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(0, 10);

  @override
  void dispose() {
    hold.dispose();
    what.dispose();
    super.dispose();
  }

  Future<void> _who() async {
    final p = await Navigator.of(context).push<Map>(hrRoute<Map>(_WhoScreen(ask: widget.ask)));
    if (p != null && mounted) {
      setState(() {
        to = p;
        err = '';
      });
    }
  }

  Future<void> _date() async {
    final t = DateTime.parse(today), d = await showDatePicker(context: context, initialDate: DateTime.parse(due), firstDate: t, lastDate: t.add(const Duration(days: 365)));
    if (d != null && mounted) setState(() => due = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}');
  }

  Future<void> _give() async {
    final w = what.text.trim(), bad = to.isEmpty ? wt('Please select the person.', 'कोणाला ते निवडा.') : w.length < 3 ? wt('Write the task.', 'काम लिहा.') : '';
    if (bad.isNotEmpty) return setState(() => err = bad);
    if (hold.busy) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask({'action': 'workTaskGive', 'client_id': cid, 'to': to['id'], 'what': w, 'due': due, if (hold.files.isNotEmpty) 'files': hold.body});
      if (!mounted) return;
      toast(context, wt('Task assigned to ${to['name']}.', '${to['name']} यांना काम दिले.', '${to['name']} को काम दिया।'));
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
    LangScope.of(context);
    final t = today, days = [t, _plus(t, 1), _plus(t, 2)];
    Widget label(String en, String mr) => Padding(padding: const EdgeInsets.fromLTRB(2, DS.s4, 2, DS.s2), child: Text(en, mr: mr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.muted)));
    Widget chip(String k, String text, bool on, VoidCallback go) => ChoiceChip(key: Key(k), label: m.Text(text), selected: on, onSelected: busy ? null : (_) => go(), showCheckmark: false, selectedColor: sk.dark ? const Color(0xFF3A3427) : const Color(0xFF14224A), backgroundColor: sk.card, side: BorderSide(color: on ? Colors.transparent : sk.hair), shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11), labelStyle: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: on ? Colors.white : sk.ink));
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Assign a task', mr: 'काम द्या', height: 64),
      body: ListView(key: const Key('wg-page'), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: _pad(context), children: [
        label('Assign to', 'कोणाला'),
        Material(color: Colors.transparent, child: InkWell(key: const Key('wg-to'), borderRadius: BorderRadius.circular(18), onTap: busy ? null : _who, child: Ink(decoration: sk.box(radius: 18), padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s4), child: Row(children: [Expanded(child: m.Text(to.isEmpty ? wt('Choose', 'निवडा') : '${to['name']} · ${to['code']}', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: to.isEmpty ? sk.muted : sk.ink))), Icon(Icons.chevron_right_rounded, color: sk.muted)])))),
        label('Task', 'काय काम'),
        TextField(key: const Key('wg-what'), controller: what, enabled: !busy, minLines: 3, maxLines: 8, maxLength: 500, keyboardType: TextInputType.multiline, textCapitalization: TextCapitalization.sentences, style: TextStyle(fontSize: 15.5, color: sk.ink), decoration: InputDecoration(filled: true, fillColor: sk.card, counterText: '', border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)))),
        label('Due date', 'कधीपर्यंत'),
        Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          chip('wg-d0', wt('Today', 'आज'), due == days[0], () => setState(() => due = days[0])),
          chip('wg-d1', wt('Tomorrow', 'उद्या'), due == days[1], () => setState(() => due = days[1])),
          chip('wg-d2', dayName(days[2]), due == days[2], () => setState(() => due = days[2])),
          chip('wg-dx', days.contains(due) ? wt('Another day', 'दुसरा दिवस') : dayName(due), !days.contains(due), _date),
        ]),
        const SizedBox(height: DS.s4),
        label('Photo or PDF (optional)', 'Photo किंवा PDF (हवे असेल तर)'),
        FilesRow(hold, button: true),
        const SizedBox(height: DS.s3),
        m.Text(wt('The task closes only after you accept it.', 'तुम्ही स्वीकारल्यावरच काम बंद होते.', 'आपके स्वीकारने पर ही काम बंद होगा।'), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.4)),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('wg-err'))),
        const SizedBox(height: DS.s5),
        hrButton('Assign task', 'काम द्या', key: const Key('wg-send'), busy: busy, onTap: _give),
      ]),
    );
  }
}

class _WhoScreen extends StatefulWidget {
  const _WhoScreen({required this.ask});
  final HrAsk ask;
  @override
  State<_WhoScreen> createState() => _WhoScreenState();
}

class _WhoScreenState extends State<_WhoScreen> {
  List<Map>? people;
  String err = '', q = '';
  Timer? _t;
  int _no = 0;

  @override
  void initState() {
    super.initState();
    _look();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _look() async {
    final n = ++_no;
    try {
      final r = await widget.ask({'action': 'workPeople', 'q': q});
      if (mounted && n == _no) {
        setState(() {
          people = wl(r['people']);
          err = '';
        });
      }
    } catch (e) {
      if (mounted && n == _no) setState(() => err = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final l = people;
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Assign to', mr: 'कोणाला', height: 64),
      body: ListView(key: const Key('ww-page'), padding: _pad(context), children: [
        TextField(
          key: const Key('ww-q'),
          onChanged: (v) {
            q = v.trim();
            _t?.cancel();
            _t = Timer(const Duration(milliseconds: 300), _look);
          },
          decoration: InputDecoration(hintText: wt('Name or code', 'नाव किंवा code'), prefixIcon: const Icon(Icons.search_rounded), filled: true, fillColor: sk.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18))),
        ),
        const SizedBox(height: DS.s3),
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
        if (l == null && err.isEmpty) const SkeletonList(),
        if (l != null && l.isEmpty) hrCard([Text('No team member found with this name or code.', mr: 'तुमच्या टीममध्ये या नावाचे कोणी नाही.', style: TextStyle(fontSize: 14, color: sk.muted))]),
        if (l != null && l.isNotEmpty) hrCard([for (final (i, p) in l.indexed) _line(_face(ws(p['name'])), ws(p['name']), [ws(p['code']), if (ws(p['designation']).isNotEmpty) ws(p['designation'])].join(' · '), null, key: Key('ww-${p['code']}'), last: i == l.length - 1, onTap: () => Navigator.of(context).pop(p))]),
      ]),
    );
  }
}

/* ───────────────────────── THE MORNING'S PAGE ───────────────────────── */
class WorkSummaryScreen extends StatefulWidget {
  const WorkSummaryScreen({super.key, required this.ask, this.day = ''});
  final HrAsk ask;
  final String day;
  @override
  State<WorkSummaryScreen> createState() => _WorkSummaryScreenState();
}

class _WorkSummaryScreenState extends State<WorkSummaryScreen> {
  Map? d;
  String err = '';
  late String day = widget.day;
  bool reading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => reading = true);
    try {
      final j = await widget.ask({'action': 'workSummary', if (day.isNotEmpty) 'day': day});
      if (mounted) {
        setState(() {
          d = j;
          day = ws(j['day']);
          err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final j = d ?? const {}, t = wm(j['total']), sites = wl(j['sites']), again = wl(j['again']), over = wl(j['overdue']), today = ws(j['today']), y = today.isEmpty ? '' : _plus(today, -1);
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: day == y || day.isEmpty ? 'Yesterday\'s work' : 'The work of a day', mr: day == y || day.isEmpty ? 'कालचे काम' : 'दिवसाचे काम', height: 64),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('wy-page'), padding: _pad(context), children: [
          if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
          if (d == null && err.isEmpty) const SkeletonList(),
          if (d != null) ...[
            Row(children: [
              IconButton(key: const Key('wy-prev'), tooltip: wt('The day before', 'आधीचा दिवस'), onPressed: reading ? null : () { day = _plus(day, -1); _load(); }, icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(child: m.Text('${workDay(day)} · ${wt('all sites', 'सगळ्या sites')}', key: const Key('wy-day'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink))),
              IconButton(key: const Key('wy-next'), tooltip: wt('The next day', 'पुढचा दिवस'), onPressed: reading || day.compareTo(today) >= 0 ? null : () { day = _plus(day, 1); _load(); }, icon: const Icon(Icons.chevron_right_rounded)),
            ]),
            Container(
              key: const Key('wy-total'),
              padding: const EdgeInsets.symmetric(horizontal: DS.s5, vertical: DS.s4),
              decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0C1533), Color(0xFF1D3478)]), borderRadius: BorderRadius.circular(22)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [FittedBox(fit: BoxFit.scaleDown, child: m.Text(wt('${wn(t['sent']).round()} of ${wn(t['n']).round()}', '${wn(t['n']).round()} पैकी ${wn(t['sent']).round()}', '${wn(t['n']).round()} में से ${wn(t['sent']).round()}'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 26, fontWeight: FontWeight.w800, color: kWorkGold))), Text('reports submitted', mr: 'reports आले', style: const TextStyle(fontSize: 13.5, color: kWorkSoft))])),
                const SizedBox(width: DS.s3),
                Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [m.Text('${wn(t['overdue']).round()}', style: const TextStyle(fontFamily: 'Montserrat', fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)), Text('tasks overdue', mr: 'कामांची तारीख गेली', style: const TextStyle(fontSize: 13, color: kWorkSoft))]),
              ]),
            ),
            const SizedBox(height: DS.s3),
            hrCard(key: const Key('wy-sites'), [
              hrTitle('Sites', 'Sites'),
              if (sites.isEmpty) Text('No request on this day.', mr: 'या दिवशी काही विचारले नव्हते.', style: TextStyle(fontSize: 14, color: sk.muted)),
              for (final (i, x) in sites.indexed)
                Container(
                  key: Key('wy-s-${x['code']}'),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(border: i == sites.length - 1 ? null : Border(bottom: BorderSide(color: sk.hair))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [Expanded(child: m.Text(ws(x['name']), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink))), m.Text('${wn(x['sent']).round()}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: workGreen)), m.Text(' / ${wn(x['n']).round()}', style: TextStyle(fontSize: 14.5, color: sk.muted))]),
                    const SizedBox(height: 8),
                    ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: wn(x['n']) == 0 ? 0 : (wn(x['sent']) / wn(x['n'])).toDouble(), minHeight: 7, backgroundColor: sk.dark ? const Color(0xFF4A2B29) : const Color(0xFFF6D5D1), color: const Color(0xFF223978))),
                  ]),
                ),
            ]),
            if (again.isNotEmpty) ...[
              const SizedBox(height: DS.s3),
              hrCard(key: const Key('wy-again'), [hrTitle('Again and again missing', 'पुन्हा पुन्हा राहिलेले'), for (final (i, p) in again.indexed) _line(_face(ws(p['name'])), ws(p['name']), [wt('${wn(p['days']).round()} days', '${wn(p['days']).round()} दिवस'), if (ws(p['boss']).isNotEmpty) wt('reports to ${p['boss']}', '${p['boss']} यांना report', '${p['boss']} को report'), ws(p['site'])].join(' · '), null, last: i == again.length - 1)]),
            ],
            if (over.isNotEmpty) ...[
              const SizedBox(height: DS.s3),
              hrCard(key: const Key('wy-over'), [hrTitle('Tasks overdue', 'तारीख गेलेली कामे'), for (final (i, q) in over.indexed) _line(_face(ws(q['name'])), ws(q['what']), '${q['name']} · ${wt('was due ${dayName(ws(q['due']))}', '${dayName(ws(q['due']))} पर्यंत होते', '${dayName(ws(q['due']))} तक था')}', null, red: true, last: i == over.length - 1)]),
            ],
          ],
        ]),
      ),
    );
  }
}
