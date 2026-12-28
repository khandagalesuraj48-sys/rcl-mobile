/// (3.262.0 – his words of 28-12-2026: "fixed duties by role … set once, appear every day"; "1-minute report … Done / Not done, photo or Marathi voice note,
/// submit"; "linked to sign-out: 2 items pending, submit now … the OUT is still saved"; "monthly score, not linked to salary"; his approved picture 3)
/// MY WORK – the employee's own:
///  · [MyWorkScreen] – today: how much is done and until when, each duty and each one-time task with where it stands; yesterday's that can still be sent;
///  · [WorkReportScreen] – ONE duty or task: Done / Not done, how much, the photos, his voice in words, Submit;
///  · [askWorkAfterOut] – after his OUT is marked: what is left, "Submit now" / "Later" – nothing of the OUT waits for it;
///  · [WorkScoreScreen] – the month: on time, late, missed;
///  · [workHomeCard] – its card on HR Home, only when something is asked of him.
/// rcl-hr decides everything (`lib/act_work.js`); an HR server of before (it does not know `myWork`): no card, no row, nothing.
library;

import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';

import '../core/attend.dart' show indiaTime;
import '../core/ds.dart';
import '../core/my_work.dart';
import '../core/photo.dart';
import '../core/vl_voice.dart';
import '../core/voice.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'hr_me.dart' show kMeSky;
import 'work_team.dart' show TeamWorkScreen, WorkSummaryScreen;

const _night = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0C1533), Color(0xFF1D3478)]);
const kWorkGold = Color(0xFFF2C75C), kWorkSoft = Color(0xFFC9D3EE);
Color get workGreen => sk.dark ? const Color(0xFF7BD3A0) : const Color(0xFF17703F);
Color get workRed => sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E);
Color get workAmber => sk.dark ? const Color(0xFFF2C75C) : const Color(0xFF8A5A00);

/// the sign of a duty: what is asked – a photo, a quantity, the ERP's own, a task
(IconData, Color, Color) workLook(Map d, {bool task = false}) => task
    ? (Icons.task_alt_rounded, const Color(0xFFFFE6E3), const Color(0xFFB3261E))
    : switch (ws(d['auto'])) {
        'diesel' => (Icons.local_gas_station_rounded, const Color(0xFFDDF3E4), const Color(0xFF17703F)),
        'logbook' => (Icons.menu_book_rounded, const Color(0xFFDDF3E4), const Color(0xFF17703F)),
        _ => ws(d['unit']).isNotEmpty
            ? (Icons.flag_rounded, const Color(0xFFE0E9FC), const Color(0xFF1F55C4))
            : wn(d['photos']) > 0
                ? (Icons.photo_camera_rounded, const Color(0xFFEFE4F7), const Color(0xFF6B3FA0))
                : (Icons.checklist_rounded, const Color(0xFFFFF0CC), const Color(0xFF8A5A00)),
      };

Widget workSign((IconData, Color, Color) k, {double size = 42}) {
  final (i, bg, ink) = k;
  return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: sk.dark ? Color.alphaBlend(bg.withValues(alpha: .16), sk.card) : bg, borderRadius: BorderRadius.circular(size * .3)),
      child: Icon(i, size: size * .54, color: sk.dark ? Color.lerp(ink, Colors.white, .55) : ink));
}

/// where one duty stands, on its right: ✓ sent · ✕ not done · Auto · an empty circle
Widget workState(Map? rep) {
  if (rep == null) return Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: sk.dark ? const Color(0xFF6A6E7A) : const Color(0xFFC3CAD9), width: 2)));
  if (rep['auto'] == true) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: sk.dark ? const Color(0xFF1F3A2B) : const Color(0xFFDDF3E4), borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.bolt_rounded, size: 15, color: workGreen), const SizedBox(width: 3), m.Text('Auto', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: workGreen))]),
    );
  }
  final ok = rep['done'] == true;
  return Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, color: ok ? const Color(0xFF17803F) : const Color(0xFFB8860B)), child: Icon(ok ? Icons.check_rounded : Icons.close_rounded, size: 18, color: Colors.white));
}

/// what was sent, in one line: "14:20 · 120 m · 1 photo · voice · late"
String repLine(Map d, Map r) => [
      if (r['done'] != true) wt('Not done', 'झाले नाही'),
      if (r['auto'] == true) ws(r['note']) else indiaTime(ws(r['at'])),
      if (r['qty'] != null) '${wq(r['qty'])} ${ws(d['unit'])}'.trim(),
      if (wn(r['photos']) > 0) photosWord(wn(r['photos']).round()),
      if (r['voice'] == true) wt('voice', 'आवाज'),
      if (r['late'] == true) wt('late', 'उशिरा'),
    ].where((x) => x.isNotEmpty).join(' · ');

const _wdEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], _wdMr = ['सोम', 'मंगळ', 'बुध', 'गुरु', 'शुक्र', 'शनि', 'रवि'];
String workDay(String ymd) {
  final d = DateTime.tryParse('${ymd}T00:00:00Z');
  return d == null ? ymd : '${wt(_wdEn[d.weekday - 1], _wdMr[d.weekday - 1])}, ${dayName(ymd)}';
}

/// a line of the list: a duty or a task
Widget workRow({required Key key, required (IconData, Color, Color) look, required String name, required String sub, required Widget end, bool red = false, VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.only(bottom: DS.s2 + 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Ink(
            decoration: sk.box().copyWith(border: red ? Border.all(color: sk.dark ? const Color(0xFF8C3A34) : const Color(0xFFF2B8B2), width: 1.3) : null),
            padding: const EdgeInsets.fromLTRB(DS.s3 + 2, DS.s3, DS.s3 + 2, DS.s3),
            child: Row(children: [
              workSign(look),
              const SizedBox(width: DS.s3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  m.Text(name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25)),
                  if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(sub, style: TextStyle(fontSize: 12.5, color: red ? workRed : sk.muted, height: 1.3))),
                ]),
              ),
              const SizedBox(width: DS.s3),
              end,
            ]),
          ),
        ),
      ),
    );

String taskLine(Map t) => [
      if (ws(t['by']).isNotEmpty) wt('From ${t['by']}', '${t['by']} यांच्याकडून', '${t['by']} की ओर से'),
      if (ws(t['status']) == 'done') wt('waiting for them to accept', 'त्यांनी accept करायचे आहे') else if (t['over'] == true) wt('was due ${dayName(ws(t['due']))}', '${dayName(ws(t['due']))} पर्यंत होते', '${dayName(ws(t['due']))} तक था') else if (t['today'] == true) wt('due today', 'आजपर्यंत') else wt('by ${dayName(ws(t['due']))}', '${dayName(ws(t['due']))} पर्यंत', '${dayName(ws(t['due']))} तक'),
      if (t['photo'] == true && ws(t['status']) != 'done') wt('photo needed', 'photo लागेल'),
    ].join(' · ');

class MyWorkScreen extends StatefulWidget {
  const MyWorkScreen({super.key, required this.ask, this.task = 0});
  final HrAsk ask;

  /// a notification of a one-time task: that task is opened
  final int task;
  @override
  State<MyWorkScreen> createState() => _MyWorkScreenState();
}

class _MyWorkScreenState extends State<MyWorkScreen> {
  Map? d;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({bool first = false}) async {
    try {
      final j = await widget.ask({'action': 'myWork'});
      if (!mounted) return;
      setState(() {
        d = j;
        err = '';
      });
      if (first && widget.task > 0) {
        final t = wl(j['tasks']).where((x) => wn(x['id']) == widget.task && ws(x['status']) == 'open').firstOrNull;
        if (t != null) await _open(t, task: true);
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _open(Map x, {bool task = false, String day = ''}) async {
    final j = await Navigator.of(context).push<Map>(hrRoute<Map>(WorkReportScreen(ask: widget.ask, what: x, task: task, day: day)));
    if (!mounted) return;
    if (j != null) {
      setState(() => d = j);
    } else {
      unawaited(_load());
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final j = d ?? const {}, pad = DS.page(MediaQuery.sizeOf(context).width), items = wl(j['items']), tasks = wl(j['tasks']), back = wl(j['back']), n = wm(j['n']), may = wm(j['may']), off = ws(j['off']);
    final day = ws(j['day']), by = indiaTime(ws(j['by'])), start = indiaTime(ws(j['start']));
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'My Work', mr: 'माझे काम', height: day.isEmpty ? 64 : 84, below: [
        if (day.isNotEmpty) m.Text([workDay(day), if (start.isNotEmpty && by.isNotEmpty) '$start – $by'].join(' · '), key: const Key('mw-day'), style: TextStyle(fontSize: 13, color: sk.onHead.withValues(alpha: .72))),
      ]),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('mw-page'), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('mw-err'))),
          if (d == null && err.isEmpty) const SkeletonList(),
          if (d != null) ...[
            if (off.isNotEmpty)
              hrCard(key: const Key('mw-off'), [Row(children: [workSign((Icons.weekend_rounded, const Color(0xFFE0E9FC), const Color(0xFF1F55C4))), const SizedBox(width: DS.s3), Expanded(child: Text(off == 'holiday' ? 'A holiday – nothing is asked today.' : 'Your weekly off – nothing is asked today.', mr: off == 'holiday' ? 'सुट्टी आहे – आज काही विचारले जात नाही.' : 'तुमची weekly off – आज काही विचारले जात नाही.', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.35)))])])
            else if (wn(n['all']) > 0)
              _count(n, by, j['over'] == true)
            else
              hrCard(key: const Key('mw-none'), [Text('No work is set for you today.', mr: 'आज तुमच्यासाठी काम ठरवलेले नाही.', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink))]),
            const SizedBox(height: DS.s3),
            if (off.isEmpty)
              for (final i in items)
                workRow(
                  key: Key('mw-i-${i['id']}'),
                  look: workLook(i),
                  name: dutyName(i),
                  sub: i['rep'] is Map ? repLine(i, i['rep'] as Map) : dutyNeeds(i),
                  end: workState(i['rep'] is Map ? i['rep'] as Map : null),
                  onTap: () => _open(i, day: day),
                ),
            for (final t in tasks)
              workRow(
                key: Key('mw-t-${t['id']}'),
                look: workLook(t, task: true),
                name: ws(t['what']),
                sub: [taskLine(t), if (t['back'] is Map) wt('Sent back: ${wm(t['back'])['why']}', 'परत पाठवले: ${wm(t['back'])['why']}')].join('\n'),
                red: ws(t['status']) == 'open' && (t['over'] == true || t['today'] == true || t['back'] is Map),
                end: ws(t['status']) == 'done' ? Icon(Icons.hourglass_top_rounded, size: 24, color: workAmber) : workState(null),
                onTap: ws(t['status']) == 'open' ? () => _open(t, task: true) : null,
              ),
            for (final b in back) ...[
              Padding(padding: const EdgeInsets.fromLTRB(2, DS.s2, 2, DS.s2), child: m.Text(wt('Not sent on ${workDay(ws(b['day']))} – it can still be sent today', '${workDay(ws(b['day']))} चे राहिले – आज अजून पाठवता येईल'), key: Key('mw-back-${b['day']}'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: workAmber))),
              for (final i in wl(b['items']).where((x) => x['rep'] is! Map))
                workRow(key: Key('mw-b-${i['id']}'), look: workLook(i), name: dutyName(i), sub: dutyNeeds(i), end: workState(null), onTap: () => _open(i, day: ws(b['day']))),
            ],
            const SizedBox(height: DS.s2),
            if (items.isNotEmpty) _way('mw-score', Icons.donut_large_rounded, 'My score of the month', 'माझा महिन्याचा score', () => Navigator.of(context).push(hrRoute<void>(WorkScoreScreen(ask: widget.ask)))),
            if (may['team'] == true) _way('mw-team', Icons.groups_rounded, 'Team work', 'टीमचे काम', () => Navigator.of(context).push(hrRoute<void>(TeamWorkScreen(ask: widget.ask)))),
            if (may['summary'] == true) _way('mw-sum', Icons.summarize_rounded, 'Yesterday\'s work – all sites', 'कालचे काम – सगळ्या sites', () => Navigator.of(context).push(hrRoute<void>(WorkSummaryScreen(ask: widget.ask)))),
          ],
        ]),
      ),
    );
  }

  Widget _count(Map n, String by, bool over) {
    final all = wn(n['all']).round(), done = wn(n['done']).round(), left = wn(n['left']).round();
    return Container(
      key: const Key('mw-count'),
      padding: const EdgeInsets.fromLTRB(DS.s5, DS.s4, DS.s5, DS.s4),
      decoration: BoxDecoration(gradient: _night, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              FittedBox(fit: BoxFit.scaleDown, child: m.Text(wt('$done of $all done', '$all पैकी $done झाले'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 25, fontWeight: FontWeight.w800, color: kWorkGold))),
              const SizedBox(height: 2),
              m.Text(left == 0 ? wt('All sent – thank you', 'सगळे पाठवले – धन्यवाद') : over ? wt('The time is over – send it now, it is marked late', 'वेळ संपली – आता पाठवा, उशिरा अशी नोंद होईल') : by.isEmpty ? '' : wt('Submit by $by', '$by पर्यंत पाठवा'), style: const TextStyle(fontSize: 13.5, color: kWorkSoft, height: 1.3)),
            ]),
          ),
          const SizedBox(width: DS.s3),
          const Icon(Icons.assignment_rounded, size: 40, color: kWorkGold),
        ]),
        const SizedBox(height: DS.s3),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: all == 0 ? 0 : done / all, minHeight: 8, backgroundColor: const Color(0xFF43568F), color: kWorkGold)),
      ]),
    );
  }

  Widget _way(String k, IconData i, String en, String mr, VoidCallback go) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s2),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key(k),
            borderRadius: BorderRadius.circular(16),
            onTap: go,
            child: Ink(
              decoration: sk.box(radius: 16),
              padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s3),
              child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 24), child: Row(children: [Icon(i, size: 22, color: sk.link), const SizedBox(width: DS.s3), Expanded(child: Text(en, mr: mr, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink))), Icon(Icons.chevron_right_rounded, size: 21, color: sk.muted)])),
            ),
          ),
        ),
      );
}

/* ───────────────────────── ONE REPORT ───────────────────────── */
class WorkReportScreen extends StatefulWidget {
  const WorkReportScreen({super.key, required this.ask, required this.what, this.task = false, this.day = ''});
  final HrAsk ask;
  final Map what;
  final bool task;
  final String day;
  @override
  State<WorkReportScreen> createState() => _WorkReportScreenState();
}

class _WorkReportScreenState extends State<WorkReportScreen> {
  final qty = TextEditingController(), words = TextEditingController();
  final photos = <TakenPhoto>[];
  Uint8List? voice;
  int secs = 0;
  bool? done;
  bool busy = false, listening = false, again = false, camera = false;
  String err = '';
  WorkSend? _send;

  Map get w => widget.what;
  Map? get rep => w['rep'] is Map ? w['rep'] as Map : null;
  int get need => widget.task ? (w['photo'] == true ? 1 : 0) : wn(w['photos']).round();
  String get unit => widget.task ? '' : ws(w['unit']);
  static const _max = 6;

  @override
  void initState() {
    super.initState();
    if (widget.task) done = true;
  }

  @override
  void dispose() {
    qty.dispose();
    words.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    if (photos.length >= _max || busy || camera) return;
    setState(() {
      camera = true;
      err = '';
    });
    try {
      final p = await cameraShot(widget.task ? ws(w['what']).split('\n').first : ws(w['name']), 'My Work'); // the camera only – the time and the place are written on it
      if (p != null && mounted) setState(() => photos.add(p));
    } on PhotoProblem catch (e) {
      if (mounted) setState(() => err = '$e');
    } catch (_) {
      if (mounted) setState(() => err = wt('The photo could not be taken – try again.', 'Photo काढता आला नाही – पुन्हा करा.'));
    } finally {
      if (mounted) setState(() => camera = false);
    }
  }

  Future<void> _listen() async {
    if (listening) return stopListening();
    setState(() {
      listening = true;
      err = '';
    });
    final t0 = DateTime.now(), keep = SessionScope.read(context).api.keep, rec = await VlVoice.i.allowed(keep);
    if (rec) await VlVoice.i.start(); // his voice is kept while the phone listens – where the phone gives both the microphone
    try {
      final before = words.text.trim();
      String join(String x) => before.isEmpty ? x : '$before\n$x';
      final got = await listenOnce(const ['mr', 'hi', 'en'].contains(Lang.i.code) ? Lang.i.code : 'mr', (x) {
        if (mounted) setState(() => words.text = join(x));
      });
      final v = rec ? await VlVoice.i.stop() : null;
      if (v != null) {
        voice = v;
        secs = DateTime.now().difference(t0).inSeconds;
      }
      if (!mounted) return;
      if (got.trim().isNotEmpty) {
        words.text = join(got.trim());
      } else if (v != null) {
        await VlVoice.i.notBoth(keep); // (this phone gives the microphone to one at a time – his voice is there)
      } else {
        setState(() => err = wt('Nothing was heard – press the mic again, or write.', 'काहीच ऐकू आले नाही – mic पुन्हा दाबा किंवा लिहा.'));
      }
    } catch (_) {
      if (rec) await VlVoice.i.stop();
      if (mounted) setState(() => err = wt('The phone could not listen – please write.', 'फोन ऐकू शकला नाही – कृपया लिहा.'));
    } finally {
      if (mounted) setState(() => listening = false);
    }
  }

  Future<void> _submit() async {
    final say = words.text.trim(), q = qty.text.trim().replaceAll(',', '');
    String bad = '';
    if (done == null) {
      bad = wt('Press Done or Not done.', '"झाले" किंवा "झाले नाही" दाबा.');
    } else if (done == true && need > photos.length) {
      bad = need == 1 ? wt('Take the photo.', 'Photo काढा.') : wt('$need photos are needed – ${photos.length} taken.', '$need photo हवेत – ${photos.length} काढले.');
    } else if (done == true && unit.isNotEmpty && (q.isEmpty || num.tryParse(q) == null)) {
      bad = wt('Write how much ($unit).', 'किती झाले ते लिहा ($unit).');
    } else if (done == false && say.length < 3 && voice == null) {
      bad = wt('Say or write why it was not done.', 'का झाले नाही ते सांगा किंवा लिहा.');
    }
    if (bad.isNotEmpty) return setState(() => err = bad);
    setState(() {
      busy = true;
      err = '';
    });
    final api = SessionScope.read(context).api, s = _send ??= WorkSend(widget.ask, api.hrFile);
    try {
      final f = await s.files([for (final p in photos) p.jpg], voice, secs);
      final j = widget.task
          ? await widget.ask({'action': 'workTaskDone', 'id': w['id'], 'note': say, 'files': f})
          : await widget.ask({'action': 'workSubmit', 'client_id': s.cid, 'day': widget.day, 'duty': w['id'], 'done': done, if (unit.isNotEmpty && q.isNotEmpty) 'qty': num.parse(q), if (done == true) 'note': say else 'why': say, 'files': f});
      if (!mounted) return;
      HapticFeedback.lightImpact();
      toast(context, widget.task ? wt('Sent – it closes when they accept it.', 'पाठवले – त्यांनी accept केले की बंद होईल.') : wt('Sent.', 'पाठवले.'));
      Navigator.of(context).pop(j);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = '${errText(e)} ${wt('Nothing is lost – press Submit again.', 'काहीच गेले नाही – Submit पुन्हा दाबा.')}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final pad = DS.page(MediaQuery.sizeOf(context).width), r = rep, name = widget.task ? ws(w['what']) : dutyName(w), look = r != null && !again;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: hrHead(context, sky: kMeSky, title: widget.task ? wt('Task', 'काम') : name, mr: widget.task ? 'काम' : name, height: 84, below: [m.Text(widget.task ? taskLine(w) : wt('My Work', 'माझे काम') + (widget.day.isEmpty ? '' : ' · ${workDay(widget.day)}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.onHead.withValues(alpha: .72)))]),
        body: ListView(key: const Key('wr-page'), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          if (look) ..._sent(r) else ..._form(name),
        ]),
      ),
    );
  }

  /// what he sent – and "Send again" (the last one counts; the earlier one is kept by HR)
  List<Widget> _sent(Map r) => [
        hrCard(key: const Key('wr-sent'), [
          Row(children: [workState(r), const SizedBox(width: DS.s3), Expanded(child: m.Text(r['done'] == true ? wt('Done', 'झाले') : wt('Not done', 'झाले नाही'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: sk.ink)))]),
          const SizedBox(height: DS.s2),
          m.Text(repLine(w, r), style: TextStyle(fontSize: 14, color: sk.muted, height: 1.4)),
          if (r['auto'] != true && [ws(r['why']), ws(r['note'])].any((x) => x.isNotEmpty)) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text([ws(r['why']), ws(r['note'])].where((x) => x.isNotEmpty).join('\n'), style: TextStyle(fontSize: 15, color: sk.ink, height: 1.4))),
        ]),
        const SizedBox(height: DS.s4),
        OutlinedButton(key: const Key('wr-again'), onPressed: () => setState(() => again = true), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), child: Text(r['auto'] == true ? 'Add photos or a note' : 'Correct it – send again', mr: r['auto'] == true ? 'Photo किंवा माहिती जोडा' : 'दुरुस्त करून पुन्हा पाठवा')),
      ];

  Widget _label(String en, String mr) => Padding(padding: const EdgeInsets.fromLTRB(2, DS.s4, 2, DS.s2), child: Text(en, mr: mr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.muted)));

  Widget _pick(String k, bool v, IconData i, String en, String mr, Color on) {
    final sel = done == v;
    return Expanded(
      child: Semantics(
        button: true,
        selected: sel,
        child: InkWell(
          key: Key(k),
          borderRadius: BorderRadius.circular(18),
          onTap: busy
              ? null
              : () => setState(() {
                    done = v;
                    err = '';
                  }),
          child: Ink(
            height: 60,
            decoration: sel ? BoxDecoration(color: on, borderRadius: BorderRadius.circular(18)) : sk.box(radius: 18),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, size: 22, color: sel ? Colors.white : sk.ink), const SizedBox(width: DS.s2), Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: sel ? Colors.white : sk.ink))))]),
          ),
        ),
      ),
    );
  }

  List<Widget> _form(String name) => [
        if (widget.task)
          hrCard(key: const Key('wr-what'), [
            m.Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: sk.ink, height: 1.4)),
            if (w['back'] is Map) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(wt('${wm(w['back'])['by']} sent it back: ${wm(w['back'])['why']}', '${wm(w['back'])['by']} यांनी परत पाठवले: ${wm(w['back'])['why']}'), key: const Key('wr-back'), style: TextStyle(fontSize: 14, color: workRed, height: 1.4))),
          ])
        else
          Row(children: [_pick('wr-done', true, Icons.check_rounded, 'Done', 'झाले', const Color(0xFF17803F)), const SizedBox(width: DS.s3), _pick('wr-not', false, Icons.close_rounded, 'Not done', 'झाले नाही', const Color(0xFFB3261E))]),
        if (done == true && unit.isNotEmpty) ...[
          _label('Quantity', 'किती झाले'),
          TextField(key: const Key('wr-qty'), controller: qty, enabled: !busy, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: sk.ink), decoration: InputDecoration(suffixText: unit, hintText: '0', filled: true, fillColor: sk.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
        ],
        if (done != null) ...[
          _label(need > 0 && done == true ? (need == 1 ? 'Photo' : 'Photos ($need needed)') : 'Photo (if you want)', need > 0 && done == true ? (need == 1 ? 'Photo' : 'Photo ($need हवेत)') : 'Photo (हवा असेल तर)'),
          _photos(),
          _label(done == false ? 'Why? Say it – no need to write' : 'Say it – no need to write', done == false ? 'का? बोला – लिहायची गरज नाही' : 'मराठीत बोला – लिहायची गरज नाही'),
          _voice(),
        ],
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('wr-err'))),
        const SizedBox(height: DS.s5),
        hrButton('Submit', 'Submit करा', key: const Key('wr-send'), busy: busy, onTap: listening || camera ? null : _submit),
        if (widget.task) Padding(padding: const EdgeInsets.only(top: DS.s3), child: Text('It is closed when the person who gave it accepts it.', mr: 'ज्यांनी दिले त्यांनी accept केले की काम बंद होते.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: sk.muted))),
      ];

  Widget _photos() => Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
        for (final (i, p) in photos.indexed)
          Stack(children: [
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(p.jpg, key: Key('wr-p-$i'), width: 104, height: 104, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 104, height: 104, color: const Color(0xFF8FA3B8)))),
            Positioned(right: 0, top: 0, child: Semantics(button: true, label: wt('Take this photo away', 'हा photo काढून टाका'), child: GestureDetector(key: Key('wr-px-$i'), behavior: HitTestBehavior.opaque, onTap: busy ? null : () => setState(() => photos.removeAt(i)), child: const Padding(padding: EdgeInsets.all(6), child: CircleAvatar(radius: 13, backgroundColor: Colors.black54, child: Icon(Icons.close_rounded, size: 16, color: Colors.white)))))),
          ]),
        if (photos.length < _max)
          Semantics(
            button: true,
            child: GestureDetector(
              key: const Key('wr-camera'),
              behavior: HitTestBehavior.opaque,
              onTap: _photo,
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: sk.dark ? const Color(0xFF6A6E7A) : const Color(0xFFC3CAD9), width: 1.5)),
                alignment: Alignment.center,
                child: camera ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)) : Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.photo_camera_rounded, size: 30, color: sk.muted), const SizedBox(height: 4), Text('Camera', mr: 'Camera', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted))]),
              ),
            ),
          ),
      ]);

  Widget _voice() => hrCard(key: const Key('wr-voice'), [
        Row(children: [
          Semantics(
            button: true,
            label: listening ? wt('Stop', 'थांबवा') : wt('Speak', 'बोला'),
            child: GestureDetector(
              key: const Key('wr-mic'),
              behavior: HitTestBehavior.opaque,
              onTap: busy ? null : _listen,
              child: Container(width: 52, height: 52, decoration: BoxDecoration(shape: BoxShape.circle, color: listening ? const Color(0xFFC22A1B) : const Color(0xFF14224A)), child: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded, color: const Color(0xFFF3D27A), size: 26)),
            ),
          ),
          const SizedBox(width: DS.s3),
          Expanded(child: m.Text(listening ? wt('Listening… press to stop', 'ऐकत आहे… थांबवायला दाबा') : voice != null ? wt('Your voice is kept ($secs s)', 'तुमचा आवाज ठेवला आहे ($secs s)') : wt('Press and speak', 'दाबा आणि बोला'), key: const Key('wr-voice-say'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: voice != null && !listening ? workGreen : sk.muted, height: 1.3))),
          if (voice != null && !listening) IconButton(key: const Key('wr-voice-x'), tooltip: wt('Take the voice away', 'आवाज काढून टाका'), onPressed: busy ? null : () => setState(() => voice = null), icon: const Icon(Icons.delete_outline_rounded, size: 21)),
        ]),
        const SizedBox(height: DS.s2),
        TextField(key: const Key('wr-words'), controller: words, enabled: !busy, minLines: 1, maxLines: 6, keyboardType: TextInputType.multiline, textInputAction: TextInputAction.newline, style: TextStyle(fontSize: 15, color: sk.ink), decoration: InputDecoration(hintText: wt('…or write here', '…किंवा इथे लिहा'), border: InputBorder.none, isDense: true)),
      ]);
}

/* ───────────────────────── AFTER HIS OUT ───────────────────────── */
/// His OUT is marked – what is left of today, "Submit now" or "Later". Nothing left, nothing asked of him, HR busy: nothing is shown.
Future<void> askWorkAfterOut(BuildContext context, HrAsk ask) async {
  final Map j;
  try {
    j = await ask({'action': 'myWork'});
  } catch (_) {
    return;
  }
  final left = [for (final i in wl(j['items'])) if (i['rep'] is! Map) dutyName(i), for (final t in wl(j['tasks'])) if (ws(t['status']) == 'open' && (t['today'] == true || t['over'] == true)) wt('Task: ${t['what']}', 'काम: ${t['what']}', 'काम: ${t['what']}')];
  if (ws(j['off']).isNotEmpty || left.isEmpty || !context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
  final go = await showSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (c) => Padding(
      key: const Key('wo-sheet'),
      padding: const EdgeInsets.fromLTRB(DS.s5, DS.s4, DS.s5, DS.s5),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF17803F), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.check_rounded, color: Colors.white, size: 25)),
            const SizedBox(width: DS.s3),
            Expanded(child: m.Text(wt('Your OUT is saved.', 'तुमचा OUT नोंदला आहे.'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: workGreen))),
          ]),
          const SizedBox(height: DS.s4),
          m.Text(left.length == 1 ? wt('1 item pending – one minute', '1 काम बाकी – एक मिनिट') : wt('${left.length} items pending – one minute', '${left.length} कामे बाकी – एक मिनिट'), key: const Key('wo-n'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(height: DS.s2),
          for (final x in left.take(6)) Container(margin: const EdgeInsets.only(bottom: DS.s2), padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s3), decoration: BoxDecoration(color: sk.dark ? const Color(0xFF26262B) : const Color(0xFFF2F4FA), borderRadius: BorderRadius.circular(14)), child: m.Text(x, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink))),
          const SizedBox(height: DS.s3),
          hrButton('Submit now', 'आता पाठवा', key: const Key('wo-now'), onTap: () => Navigator.of(c).pop(true)),
          const SizedBox(height: DS.s2 + 2),
          OutlinedButton(key: const Key('wo-later'), onPressed: () => Navigator.of(c).pop(false), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: const Text('Later', mr: 'नंतर')),
          const SizedBox(height: DS.s3),
          Text('Your OUT never waits for it. It changes nothing of your attendance or salary.', mr: 'राहिले तरी OUT कधीही थांबत नाही. हजेरी आणि पगारावर परिणाम नाही.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
        ]),
      ),
    ),
  );
  if (go == true && context.mounted) await Navigator.of(context).push(hrRoute<void>(MyWorkScreen(ask: ask)));
}

/* ───────────────────────── THE MONTH ───────────────────────── */
class WorkScoreScreen extends StatefulWidget {
  const WorkScoreScreen({super.key, required this.ask, this.id = '', this.name = ''});
  final HrAsk ask;

  /// a person under him ('' = himself)
  final String id, name;
  @override
  State<WorkScoreScreen> createState() => _WorkScoreScreenState();
}

class _WorkScoreScreenState extends State<WorkScoreScreen> {
  Map? d;
  String err = '', month = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = await widget.ask({'action': 'myWorkScore', if (month.isNotEmpty) 'month': month, if (widget.id.isNotEmpty) 'id': widget.id});
      if (mounted) {
        setState(() {
          d = j;
          err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  void _go(int n) {
    final x = month.isEmpty ? ws(d?['month']) : month, y = int.parse(x.substring(0, 4)), k = int.parse(x.substring(5, 7)) + n, t = DateTime.utc(y, k);
    setState(() => month = '${t.year}-${t.month.toString().padLeft(2, '0')}');
    _load();
  }

  static const _mon = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final j = d ?? const {}, pad = DS.page(MediaQuery.sizeOf(context).width), mo = month.isEmpty ? ws(j['month']) : month, now = ws(j['today']).length >= 7 ? ws(j['today']).substring(0, 7) : '', pct = j['pct'];
    Widget line(String en, String mr, String v, Color c, {bool last = false}) => Container(padding: const EdgeInsets.symmetric(vertical: 13), decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))), child: Row(children: [Expanded(child: Text(en, mr: mr, style: TextStyle(fontSize: 14.5, color: sk.muted))), const SizedBox(width: DS.s2), Expanded(child: m.Text(v, textAlign: TextAlign.end, style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: c)))]));
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: widget.id.isEmpty ? 'My score' : widget.name, mr: widget.id.isEmpty ? 'माझा score' : widget.name, height: 64),
      body: ListView(key: const Key('ws-page'), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
        if (d == null && err.isEmpty) const SkeletonList(),
        if (d != null) ...[
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(key: const Key('ws-prev'), tooltip: wt('The month before', 'मागचा महिना'), onPressed: () => _go(-1), icon: const Icon(Icons.chevron_left_rounded)),
            Flexible(child: m.Text(mo.length < 7 ? '' : '${_mon[int.parse(mo.substring(5, 7)) - 1]} ${mo.substring(0, 4)}', key: const Key('ws-month'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink))),
            IconButton(key: const Key('ws-next'), tooltip: wt('The next month', 'पुढचा महिना'), onPressed: mo.compareTo(now) >= 0 ? null : () => _go(1), icon: const Icon(Icons.chevron_right_rounded)),
          ]),
          const SizedBox(height: DS.s2),
          hrCard(key: const Key('ws-ring'), padding: const EdgeInsets.symmetric(vertical: DS.s6), [
            Center(
              child: SizedBox(
                width: 168,
                height: 168,
                child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(value: pct == null ? 0 : (wn(pct) / 100).clamp(0, 1).toDouble(), strokeWidth: 17, strokeCap: StrokeCap.round, backgroundColor: sk.dark ? const Color(0xFF2C2C33) : const Color(0xFFE7EBF4), color: const Color(0xFFC8962B)),
                  Center(child: Column(mainAxisSize: MainAxisSize.min, children: [m.Text(pct == null ? '–' : '${wn(pct).round()}%', key: const Key('ws-pct'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 34, fontWeight: FontWeight.w800, color: sk.ink)), Text('on time', mr: 'वेळेत', style: TextStyle(fontSize: 13.5, color: sk.muted))])),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: DS.s3),
          hrCard(padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s1), [
            line('Submitted on time', 'वेळेत पाठवले', '${wn(j['on']).round()}', workGreen),
            line('Late', 'उशिरा', '${wn(j['late']).round()}', workAmber),
            line('Missed', 'राहिले', '${wn(j['missed']).round()}', workRed),
            line('Leave / weekly off', 'रजा / weekly off', wt('${wn(j['free']).round()} – not counted', '${wn(j['free']).round()} – मोजत नाही'), sk.ink, last: true),
          ]),
          const SizedBox(height: DS.s3),
          Text(pct == null ? 'The day that runs is counted when it is over.' : 'The salary does not depend on this score.', mr: pct == null ? 'चालू दिवस संपल्यावर मोजला जातो.' : 'या score चा पगाराशी संबंध नाही.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: sk.muted)),
        ],
      ]),
    );
  }
}

/* ───────────────────────── HR HOME ───────────────────────── */
/// Is something of My Work asked of him today? (rcl-hr `myWork` { brief }) – only once he is IN
bool workOn(Map? b) => b != null && b['ready'] == true && b['on'] == true && b['in'] == true && ws(b['off']).isEmpty && wn(wm(b['n'])['all']) > 0;

/// Its card on Home: "2 of 5 done" with a thin bar; pressed: My Work.
Widget workHomeCard(Map b, VoidCallback open) {
  final n = wm(b['n']), all = wn(n['all']).round(), done = wn(n['done']).round(), ok = done >= all;
  return Semantics(
    button: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('hh-work'),
        borderRadius: BorderRadius.circular(22),
        onTap: open,
        child: Ink(
          decoration: BoxDecoration(gradient: _night, borderRadius: BorderRadius.circular(22), boxShadow: sk.box().boxShadow),
          padding: const EdgeInsets.fromLTRB(15, 13, 14, 13),
          child: Row(children: [
            const Icon(Icons.assignment_rounded, size: 32, color: kWorkGold),
            const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: DS.s2, children: [
                  Text('My Work', mr: 'माझे काम', style: const TextStyle(fontFamily: 'Montserrat', fontSize: 16.5, fontWeight: FontWeight.w800, color: Colors.white)),
                  m.Text(ok ? wt('All done', 'सगळे झाले') : wt('$done of $all done', '$all पैकी $done झाले'), key: const Key('hh-work-n'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kWorkGold)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: all == 0 ? 0 : done / all, minHeight: 6, backgroundColor: const Color(0xFF43568F), color: kWorkGold)),
              ]),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.chevron_right_rounded, size: 22, color: Colors.white),
          ]),
        ),
      ),
    ),
  );
}
