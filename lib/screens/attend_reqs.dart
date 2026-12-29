/* HR – REGULARIZATION: to set an old day right (3.103.0, rcl-hr step 5; the web's "Requests"): a person who forgot IN or OUT, or
 * whose phone was dead, asks for a day already gone – the IN and / or OUT time and what happened. It counts only when approved: by
 * the HR office, or first by the person he reports to (the HR office's setting). Today is never asked for – today is marked with
 * the phone.
 * (3.267.0) Only his OWN requests are here now – what waits for his decision is in Approvals alone; photos and PDFs go with a request.
 * (3.156.0, his choice of 21-11-2026 from the pictures – "approved … he ask to set he name nay thewaych, ethe regularization as")
 * The page is called REGULARIZATION. On top the navy card with "+ New" and how many wait / are approved / are rejected; the parts
 * by where they stand. Every request is a card with its road (Sent → Verification by the reporting person → Approval by the HR office) and in words who
 * it is with; a touch opens it. The form is "Regularize a day". Nothing new is asked of the server (rcl-hr, lib/act_muster.js,
 * lib/act_leave.js) – it checks everything again. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/cupertino.dart' show CupertinoPicker;

import '../core/api.dart' show ApiError;
import '../core/attend.dart';
import '../core/hr_cache.dart';
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../core/ds.dart';
import '../ui/royal.dart';
import '../ui/scope.dart';
import '../ui/royal_kit.dart';
import '../ui/theme.dart' show royal;
import 'hr_office.dart' show papersOf;
import 'messages.dart' show ChatFiles, FileHold, FilesRow;
import '../ui/t.dart';
import '../ui/design.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import '../ui/no_flow.dart';
import 'att_policy.dart' show askSpecial;
import 'leave.dart' show LeaveRoad, flowRoad, goesTo, leaveHero, leaveTrack, roadFace, roadTone;
import 'req_talk.dart' show AnswerBox, TalkView, askOf, talkOf;

typedef HrAsk = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(String ymd) => ymd.length >= 10 ? '${ymd.substring(8, 10)}-${ymd.substring(5, 7)}-${ymd.substring(0, 4)}' : ymd;
const _week = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// "IN 09:00 · OUT 18:00" of a request (only what was asked).
String _times(Map q) => [
      if ('${q['in_time'] ?? ''}'.isNotEmpty) 'IN ${q['in_time']}',
      if ('${q['out_time'] ?? ''}'.isNotEmpty) 'OUT ${q['out_time']}${q['out_next_day'] == true ? ' (+1)' : ''}',
    ].join(' • ');

/// The last word written by a person who decided ('' = none).
String _note(Map q) {
  for (final p in (q['steps'] as List? ?? const []).whereType<Map>().toList().reversed) {
    if ('${p['note'] ?? ''}'.isNotEmpty) return '${p['note']}';
  }
  return '${q['note'] ?? ''}';
}

/// The chip and the small line of a request (his own): waiting – with whom; approved; refused – why.
(String, String, String) reqState(Map q, String reason) {
  final st = '${q['status']}';
  if (st == 'approved') return (_t('Approved', 'मंजूर'), 'a', [if (reason.isNotEmpty) reason, _t('approved by HR office', 'HR office ने मंजूर केले')].join(' · '));
  if (st == 'refused') return (_t('Rejected', 'नाकारले'), 'x', '${_t('Rejected', 'नाकारले')}: ${_note(q)}');
  if (st == 'cancelled') return (_t('Withdrawn', 'मागे घेतले'), 's', reason);
  final wf = q['flow'] is Map ? '${(q['flow'] as Map)['waits'] ?? ''}' : ''; // (3.186.0) on its Approval Workflow: "Approval – (name)"
  if (wf.isNotEmpty) return (_t('Pending', 'बाकी'), 'w', [if (reason.isNotEmpty) reason, _t('pending with $wf', '$wf कडे थांबले आहे')].join(' · '));
  return (_t('Pending', 'बाकी'), 'w', [if (reason.isNotEmpty) reason, q['level'] == 1 ? _t('pending with the reporting manager', 'reporting manager कडे') : _t('pending with HR', 'HR office कडे')].join(' · '));
}

/// (3.204.0, rcl-hr of 09-12-2026 – his words: "REGULARIZATION LIMIT HAWAY EMPLOYEE 3 … 3 NANTRCHE DIRECT HEAD OFFICE HR KADE"; "jo parynt
/// salary paid hot nahi to prynt regularization on asel tya month sathi") what the server says of the day's month (myMonth `reg`): the month
/// is closed – his salary of it is paid, or the HO HR approved it – or this request goes past the month's limit straight to the person
/// chosen. An HR server of before says nothing: nothing is shown. In the words of the web's My HR.
String regClosedWords(Map reg) => '${reg['why']}' == 'paid'
    ? _t('Salary of this month is already paid, so attendance cannot be regularized. Please contact HR.', 'या महिन्याचा पगार झाला आहे – त्या महिन्यातील दिवस आता Regularize करता येत नाही. HR office ला विचारा.')
    : _t('Attendance of this month is already approved by HO HR. Please contact HR.', 'या महिन्याची हजेरी HO HR ने मंजूर केली आहे – HR office ला विचारा.');

/// '' = the usual steps; else "Your 4th request this month … goes to (name)."
String regOverWords(Map reg) {
  final limit = reg['limit'] is num ? (reg['limit'] as num).toInt() : 0, count = reg['count'] is num ? (reg['count'] as num).toInt() : 0, to = '${reg['next_to'] ?? ''}';
  if (limit <= 0 || to.isEmpty) return '';
  final n = count + 1, th = n % 100 >= 11 && n % 100 <= 13 ? 'th' : n % 10 == 1 ? 'st' : n % 10 == 2 ? 'nd' : n % 10 == 3 ? 'rd' : 'th', vi = n == 1 ? 'ली' : n == 2 || n == 3 ? 'री' : n == 4 ? 'थी' : 'वी';
  return _t('Your $n$th request this month. The first $limit go by the usual steps – this one goes to $to.', 'या महिन्यातील तुमची $n $vi विनंती. पहिल्या $limit नेहमीच्या steps ने जातात – ही $to यांच्याकडे जाते.');
}

/// The red box of the HR screens (as "Absent – by order of the management").
Widget regRedNote(String text, {Key? key}) => Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFD2001A).withValues(alpha: sk.dark ? .18 : .08), borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFD2001A).withValues(alpha: .35))),
      child: Text(text, style: TextStyle(fontSize: 12.5, height: 1.35, color: sk.dark ? const Color(0xFFFF9AA5) : const Color(0xFFA80015))),
    );

/// the row of [ymd] in a month's answer
Map dayOf(Map j, String ymd) => (j['all'] as List? ?? const []).whereType<Map>().firstWhere((x) => '${x['day']}' == ymd, orElse: () => const {});

/// (3.251.0) the time of a day is over: said, and the way of a late correction with proof
Widget regEnded(BuildContext context, HrAsk ask, String day, String until) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      regRedNote(_t('The time to regularize this day ended on $until.', 'या दिवसाची दुरुस्तीची मुदत $until ला संपली.'), key: const Key('reg-ended')),
      TextButton.icon(
        key: const Key('reg-special'),
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: sk.link),
        onPressed: () => askSpecial(context, ask, kind: 'day', today: indiaDay(AttendKit.kit.now()), day: day),
        icon: const Icon(Icons.fact_check_outlined, size: 19),
        label: m.Text(_t('Technical or unavoidable reason? Request HR with proof', 'तांत्रिक अडचण किंवा अपरिहार्य कारण? पुराव्यासह HR ला विचारा'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
      ),
    ]);

/// The form for [day] (yyyy-MM-dd; '' = he chooses the day). true = sent.
Future<bool> askRegularize(BuildContext context, HrAsk ask, String day, {String inNow = '', String outNow = '', String code = ''}) async =>
    await Navigator.of(context).push<bool>(hrRoute<bool>(RegAskScreen(ask: ask, day: day, inNow: inNow, outNow: outNow, code: code, known: day.isNotEmpty))) ?? false;

/// REGULARIZE A DAY – the form: the day, what it counts as now, IN, OUT, the reason.
class RegAskScreen extends StatefulWidget {
  const RegAskScreen({super.key, required this.ask, this.day = '', this.inNow = '', this.outNow = '', this.code = '', this.known = false});
  final HrAsk ask;
  final String day, inNow, outNow, code;

  /// the day's state was given by the page that opened the form (else it is read when a day is chosen)
  final bool known;
  @override
  State<RegAskScreen> createState() => _RegAskScreenState();
}

/// (3.185.0, his words: "regularization cha time format change kr – pratek weli tya watch war click krayla lagte"; then "timing che ek
/// slide de – AM PM select krta yaw, time hrs and minute wale"; the picture approved) A TIME IS CHOSEN ON A SLIDE: three wheels – hour
/// 01–12, every minute, AM / PM. The form keeps and sends HH:MM of 24 hours as always; [hm12] is how it is shown.
String hm12(String hm) {
  final x = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(hm.trim());
  if (x == null) return '';
  final h = int.parse(x.group(1)!) % 24, h12 = h % 12 == 0 ? 12 : h % 12;
  return '${h12.toString().padLeft(2, '0')}:${x.group(2)} ${h < 12 ? 'AM' : 'PM'}';
}

/// The slide itself, from below: `null` = left as it was, '' = cleared, else HH:MM of 24 hours.
Future<String?> pickHm(BuildContext context, {required String title, required String now, required String start}) {
  final x = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch((now.trim().isEmpty ? start : now).trim());
  final h0 = x == null ? 9 : int.parse(x.group(1)!) % 24, m0 = x == null ? 0 : int.parse(x.group(2)!) % 60;
  var hour = (h0 % 12 == 0 ? 12 : h0 % 12) - 1, minute = m0, pm = h0 >= 12 ? 1 : 0;
  final ch = FixedExtentScrollController(initialItem: hour), cm = FixedExtentScrollController(initialItem: minute), ca = FixedExtentScrollController(initialItem: pm);
  String two(int n) => n.toString().padLeft(2, '0');
  String value() => '${two(pm == 1 ? (hour + 1) % 12 + 12 : (hour + 1) % 12)}:${two(minute)}';
  return showSheet<String>(
    context: context,
    backgroundColor: sk.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => StatefulBuilder(builder: (c, set) {
      Widget wheel(String key, FixedExtentScrollController ctl, List<String> items, int sel, ValueChanged<int> on, {int flex = 10}) => Expanded(
            flex: flex,
            child: CupertinoPicker(
              key: Key(key),
              scrollController: ctl,
              itemExtent: 44,
              diameterRatio: 1.6,
              squeeze: 1,
              useMagnifier: false,
              selectionOverlay: const SizedBox.shrink(),
              onSelectedItemChanged: (k) => set(() => on(k)),
              children: [
                for (var k = 0; k < items.length; k++)
                  Center(child: m.Text(items[k], style: TextStyle(fontSize: k == sel ? 26 : 21, fontWeight: k == sel ? FontWeight.w800 : FontWeight.w600, color: k == sel ? sk.ink : sk.faint))),
              ],
            ),
          );
      Widget cap(String en, String mr, {int flex = 10}) => Expanded(flex: flex, child: Text(en, mr: mr, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted)));
      return SafeArea(
        child: Padding(
          key: const Key('tm-sheet'),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 44, height: 5, decoration: BoxDecoration(color: sk.line, borderRadius: BorderRadius.circular(9))),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(child: m.Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: sk.ink))),
              m.Text(hm12(value()), key: const Key('tm-big'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: sk.link)),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: Stack(children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 88,
                  height: 44,
                  child: IgnorePointer(
                    child: Container(decoration: BoxDecoration(color: sk.link.withValues(alpha: .06), borderRadius: BorderRadius.circular(8), border: Border(top: BorderSide(color: sk.link, width: 2), bottom: BorderSide(color: sk.link, width: 2)))),
                  ),
                ),
                Row(children: [
                  wheel('tm-h', ch, [for (var k = 1; k <= 12; k++) two(k)], hour, (k) => hour = k),
                  wheel('tm-m', cm, [for (var k = 0; k < 60; k++) two(k)], minute, (k) => minute = k),
                  wheel('tm-ap', ca, const ['AM', 'PM'], pm, (k) => pm = k, flex: 8),
                ]),
              ]),
            ),
            Row(children: [cap('Hour', 'तास'), cap('Minute', 'मिनिट'), cap('AM / PM', 'AM / PM', flex: 8)]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('tm-clear'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: () => Navigator.pop(c, ''),
                  child: Text('Clear', mr: 'रिकामे करा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: hrButton('Done', 'ठीक', key: const Key('tm-done'), onTap: () => Navigator.pop(c, value()))),
            ]),
          ]),
        ),
      );
    }),
  ).whenComplete(() {
    ch.dispose();
    cm.dispose();
    ca.dispose();
  });
}

class _RegAskScreenState extends State<RegAskScreen> {
  late final tin = TextEditingController(text: widget.inNow), tout = TextEditingController(text: widget.outNow);
  final why = TextEditingController();
  late String day = widget.day, code = widget.code, inNow = widget.inNow, outNow = widget.outNow;
  late bool known = widget.known;
  bool next = false, busy = false;
  String err = '';
  FileHold? hold; // (3.267.0 – his words: "pratek thikana hun image camera file galary madhun photo pdf attch krta yawet") photos and PDFs with the request

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    hold ??= FileHold(widget.ask, (a, b, c) => SessionScope.read(context).api.hrFile(a, b, c));
  }

  Map one = const {}; // (3.251.0) the day itself as the server said it: `reg_until`, `reg_open` – the 24 hours of rcl-hr lib/attpolicy.js
  /* (3.268.0, 29-12-2026 – his words: "regularization madhe type haway jas ki personal and official … office sathi gelel … 3 use nahi zal pahije"; his approved picture 4) what it was for: Personal counts in the month's limit, Official –
     office work: where, for what – never does (rcl-hr step 54 – `reg.types`; an HR server of before: no choice, as before) */
  bool official = false;
  final place = TextEditingController(), work = TextEditingController();
  bool get types => reg['types'] == true;
  bool get off => official && types;
  Map get flow => (off ? reg['flow_official'] : reg['flow']) is Map ? (off ? reg['flow_official'] : reg['flow']) as Map : const {};

  Map reg = const {}; // (3.204.0) the day's month: closed, or past the month's limit – asked when the form opens and when a day is chosen

  @override
  void initState() {
    super.initState();
    if (day.isNotEmpty) _reg(day);
  }

  Future<void> _reg(String ymd) async {
    try {
      final j = await widget.ask({'action': 'myMonth', 'month': ymd.substring(0, 7)});
      if (mounted && day == ymd) {
        setState(() {
          reg = j['reg'] is Map ? j['reg'] as Map : const {};
          one = dayOf(j, ymd);
        });
      }
    } catch (_) {/* not said – the server checks it again at Send */}
  }

  @override
  void dispose() {
    hold?.dispose();
    tin.dispose();
    tout.dispose();
    why.dispose();
    place.dispose();
    work.dispose();
    super.dispose();
  }

  Future<void> _time(TextEditingController c, String title, String start) async {
    final t = await pickHm(context, title: title, now: c.text, start: start);
    if (t != null && mounted) setState(() => c.text = t);
  }

  // the day is chosen here (opened by "+ New"): a day gone, not today – how far back is the server's
  Future<void> _pickDay() async {
    final today = DateTime.parse('${indiaDay(AttendKit.kit.now())}T00:00:00'), last = today.subtract(const Duration(days: 1));
    final d = await showDatePicker(context: context, initialDate: DateTime.tryParse('${day}T00:00:00') ?? last, firstDate: today.subtract(const Duration(days: 366)), lastDate: last);
    if (d == null || !mounted) return;
    final ymd = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    setState(() {
      day = ymd;
      known = false;
      code = '';
      reg = const {};
      one = const {};
    });
    try {
      final j = await widget.ask({'action': 'myMonth', 'month': ymd.substring(0, 7)});
      if (!mounted || day != ymd) return;
      setState(() {
        reg = j['reg'] is Map ? j['reg'] as Map : const {};
        one = dayOf(j, ymd);
      });
      for (final x in (j['all'] as List? ?? const []).whereType<Map>()) {
        if ('${x['day']}' == ymd) {
          setState(() {
            known = true;
            code = '${x['code'] ?? ''}';
            inNow = '${x['in'] ?? ''}';
            outNow = '${x['out'] ?? ''}';
            if (tin.text.isEmpty) tin.text = inNow;
            if (tout.text.isEmpty) tout.text = outNow;
          });
        }
      }
    } catch (_) {/* what it counts as is simply not said */}
  }

  Future<void> _send() async {
    if (busy || hold!.busy) return;
    if (day.isEmpty) {
      setState(() => err = _t('Please select the date first.', 'आधी दिवस निवडा.'));
      return;
    }
    if (off && (place.text.trim().length < 2 || work.text.trim().length < 3)) {
      setState(() => err = place.text.trim().length < 2 ? _t('Write where you went.', 'कुठे गेला होता ते लिहा.') : _t('Write for what work.', 'कोणत्या कामासाठी ते लिहा.'));
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask({'action': 'regAsk', 'day': day, 'in_time': tin.text.trim(), 'out_time': tout.text.trim(), 'out_next_day': next, 'reason': off ? '' : why.text.trim(), if (types) 'type': off ? 'official' : 'personal', if (off) ...{'place': place.text.trim(), 'work': work.text.trim()}, if (hold!.files.isNotEmpty) 'files': hold!.body});
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          if (isNoFlowError(e)) reg = {...reg, off ? 'flow_official' : 'flow': {'ok': false, 'words': (e as ApiError).data['words'] ?? const {}}};      // (3.236.0) refused: nobody set
          err = isNoFlowError(e) ? '' : e is ApiError ? e.message : 'Something went wrong – please try again.';
        });
      }
    }
  }

  int get limit => reg['limit'] is num ? (reg['limit'] as num).toInt() : 0;
  int get used => reg['count'] is num ? (reg['count'] as num).toInt() : 0;

  Widget _kind(bool v, IconData i, String t, String s) {
    final on = official == v;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        key: Key(v ? 'reg-official' : 'reg-personal'),
        borderRadius: BorderRadius.circular(20),
        onTap: busy
            ? null
            : () => setState(() {
                  official = v;
                  err = '';
                }),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(10, 13, 10, 13),
          decoration: BoxDecoration(gradient: on ? (sk.dark ? Royal.graphite : Royal.blue) : null, color: on ? null : sk.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: on ? const Color(0xFFD9A93F) : sk.line, width: on ? 2 : 1.2)),
          child: Column(children: [
            Icon(i, size: 29, color: on ? Royal.gold : sk.link),
            const SizedBox(height: 5),
            m.Text(t, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: on ? Colors.white : sk.ink)),
            const SizedBox(height: 3),
            m.Text(s, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.2, color: on ? const Color(0xFFDCE4F8) : sk.muted, height: 1.35)),
          ]),
        ),
      ),
    );
  }

  String get _now {
    const names = {'P': 'present', 'HD': 'half day', 'A': 'absent', 'WO': 'weekly off', 'H': 'holiday', 'WOP': 'worked on off', 'HP': 'worked on holiday', 'MIS': 'no OUT', 'L': 'leave'};
    final t = [if (inNow.isNotEmpty) 'IN $inNow', if (outNow.isNotEmpty) 'OUT $outNow'].join(' · ');
    return '${t.isEmpty ? 'no punch' : t}${names[code] == null ? '' : ' – ${names[code]}'}';
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse('${day}T00:00:00Z'), goes = [for (final x in (flow['to'] is List ? flow['to'] as List : const [])) '$x'];
    Widget time(String key, TextEditingController c, String title, String start) => GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : () => _time(c, title, start),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: sk.line)),
            child: Row(children: [
              Expanded(child: c.text.trim().isEmpty ? Text('Select', mr: 'निवडा', style: TextStyle(fontSize: 15, color: sk.faint)) : m.Text(hm12(c.text), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink))),
              Icon(Icons.expand_more_rounded, size: 22, color: sk.faint),
            ]),
          ),
        );
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Regularize attendance', mr: 'हजेरी Regularize करा', height: 64),
      body: SingleChildScrollView(
        key: const Key('reg-page'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          hrField(
            'Day',
            'दिवस',
            GestureDetector(
              key: const Key('reg-day'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.day.isNotEmpty || busy ? null : _pickDay,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: sk.line)),
                child: Row(children: [
                  Expanded(child: d == null ? Text('Choose the day', mr: 'दिवस निवडा', style: TextStyle(fontSize: 15, color: sk.faint)) : Text('${_dmy(day)} · ${_week[d.weekday - 1]}', style: TextStyle(fontSize: 15, color: sk.ink))),
                  if (widget.day.isEmpty) Icon(Icons.calendar_month_rounded, size: 20, color: sk.faint),
                ]),
              ),
            ),
          ),
          if (known && day.isNotEmpty) ...[const SizedBox(height: 12), hrNote(_t('What counts now: $_now', 'आता धरलेले: $_now'), warm: false, key: const Key('reg-now'))],
          if (types) ...[
            const SizedBox(height: DS.s4),
            m.Text(_t('What was it for?', 'कशासाठी होते?'), style: royal(16, sk.ink)),
            const SizedBox(height: DS.s2 + 2),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: _kind(false, Icons.person_rounded, _t('Personal', 'वैयक्तिक'), limit > 0 ? _t('Counted in your $limit for the month', 'महिन्याच्या $limit मध्ये धरले जाते') : _t('Your own reason', 'तुमचे स्वतःचे कारण'))),
                const SizedBox(width: DS.s3),
                Expanded(child: _kind(true, Icons.business_center_rounded, _t('Official', 'ऑफिस काम'), limit > 0 ? _t('Office work. Not counted in the $limit', 'ऑफिसचे काम. $limit मध्ये धरले जात नाही') : _t('Office work', 'ऑफिसचे काम'))),
              ]),
            ),
          ],
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: hrField('IN', '', time('reg-in', tin, _t('IN time', 'IN ची वेळ'), '09:00'))),
            const SizedBox(width: 10),
            Expanded(child: hrField('OUT', '', time('reg-out', tout, _t('OUT time', 'OUT ची वेळ'), '18:00'))),
          ]),
          GestureDetector(
            key: const Key('reg-next'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => next = !next),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Icon(next ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, size: 22, color: next ? sk.accent : sk.faint),
                const SizedBox(width: 8),
                Expanded(child: Text('OUT on the next day (night shift)', mr: 'OUT दुसऱ्या दिवशी (रात्रपाळी)', style: TextStyle(fontSize: 13.5, color: sk.muted))),
              ]),
            ),
          ),
          if (off) ...[
            hrField('Where did you go?', 'कुठे गेला होता?', TextField(key: const Key('reg-place'), controller: place, maxLength: 120, style: const TextStyle(fontSize: 15), decoration: hrInput(hint: _t('For example: PWD office, Nagpur', 'उदा. PWD office, नागपूर')).copyWith(counterText: ''))),
            const SizedBox(height: 12),
            hrField('For what work?', 'कोणत्या कामासाठी?', TextField(key: const Key('reg-work'), controller: work, maxLength: 160, style: const TextStyle(fontSize: 15), decoration: hrInput(hint: _t('For example: bill submission', 'उदा. bill submission')).copyWith(counterText: ''))),
          ] else hrField('Reason', 'कारण', TextField(key: const Key('reg-why'), controller: why, maxLines: 3, minLines: 3, maxLength: 200, style: const TextStyle(fontSize: 15), decoration: hrInput(hint: _t('What happened?', 'काय झाले?')).copyWith(counterText: ''))),
          FilesRow(hold!, button: true),
          const SizedBox(height: 12),
          // (3.251.0) till when this day can be asked for; after it: no Send – a late correction with proof
          if (one['reg_until'] != null && reg['closed'] != true)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: one['reg_open'] == false ? regEnded(context, widget.ask, day, '${one['reg_until']}') : hrNote(_t('Send before ${one['reg_until']}.', '${one['reg_until']} पूर्वी पाठवा.'), key: const Key('reg-until'))),
          // (3.204.0) a closed month: said, no Send; past the month's limit: where this one goes – before he sends
          if (reg['closed'] == true)
            regRedNote(regClosedWords(reg), key: const Key('reg-closed'))
          // (3.236.0, rcl-hr lib/wfroute.js) nobody is set to decide it on his site: the words, no Send
          else if (isNoFlow(flow))
            NoFlowCard(flow['words'], key: const Key('reg-noflow'), margin: EdgeInsets.zero)
          else if (!off && regOverWords(reg).isNotEmpty)
            regRedNote(regOverWords(reg), key: const Key('reg-over'))
          else
            goes.isNotEmpty ? goesTo(goes, key: const Key('reg-goes')) : hrNote(_t('Sent to your reporting manager and HR for approval.', 'मंजुरीसाठी reporting manager आणि HR office कडे जाते.')),
          // (3.268.0) what it does to his number of the month
          if (types && limit > 0 && reg['closed'] != true && !isNoFlow(flow) && day.isNotEmpty && (off || used < limit))
            Container(
              key: const Key('reg-count'),
              margin: const EdgeInsets.only(top: DS.s3),
              padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 1, vertical: DS.s3 - 1),
              decoration: BoxDecoration(color: off ? (sk.dark ? const Color(0xFF35C98A).withValues(alpha: .12) : const Color(0xFFEAF7EF)) : (sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFFFAF0)), borderRadius: BorderRadius.circular(18), border: Border.all(color: off ? (sk.dark ? const Color(0xFF35C98A).withValues(alpha: .33) : const Color(0xFFDDF3E4)) : (sk.dark ? const Color(0x55C8A664) : const Color(0xFFEBD9A6)))),
              child: Row(children: [
                Icon(off ? Icons.verified_rounded : Icons.info_rounded, size: 22, color: off ? doneInk() : waitInk()),
                const SizedBox(width: DS.s2 + 2),
                Expanded(child: m.Text(off ? _t('Not counted. You still have ${limit - used < 0 ? 0 : limit - used} of $limit left.', 'धरले जाणार नाही. तुमचे $limit पैकी ${limit - used < 0 ? 0 : limit - used} बाकी आहेत.') : _t('This will be ${used + 1} of $limit for this month.', 'हे या महिन्याचे $limit पैकी ${used + 1} वे असेल.'), style: TextStyle(fontSize: 13.5, color: sk.ink, height: 1.4))),
              ]),
            ),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err, key: const Key('reg-err'), style: const TextStyle(color: C.red, fontSize: 13.5, height: 1.35))),
          if (reg['closed'] != true && !isNoFlow(flow) && one['reg_open'] != false) ...[
            const SizedBox(height: 14),
            ListenableBuilder(listenable: hold!, builder: (_, __) => rkButton(_t('Submit request', 'विनंती पाठवा'), key: const Key('reg-send'), height: 52, size: 16, onTap: hold!.busy ? null : _send, busy: busy)),
          ],
        ]),
      ),
    );
  }
}

/// MY REGULARIZATION: his OWN requests, the newest first. (3.267.0 – his words: "approvals fkt approvals madhech … regularize madhe fkt swatachech") what waits for his decision is in Approvals only.
class AttendRegsScreen extends StatefulWidget {
  const AttendRegsScreen({super.key, required this.ask, this.tabs});

  /// (3.269.0) it stands in My attendance › Regularize: that page's parts, under the head
  final Widget? tabs;
  final HrAsk ask;
  @override
  State<AttendRegsScreen> createState() => _AttendRegsScreenState();
}

class _AttendRegsScreenState extends State<AttendRegsScreen> {
  List<Map> rows = [];
  String err = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map> _rows(Map<String, dynamic> j) => [for (final x in (j['rows'] as List? ?? const []).whereType<Map>()) x];

  Map month = const {}; // this month's numbers: personal of the limit, official
  Future<void> _month() async {
    try {
      final j = await widget.ask({'action': 'myMonth', 'month': indiaDay(AttendKit.kit.now()).substring(0, 7)});
      if (mounted && j['reg'] is Map) setState(() => month = j['reg'] as Map);
    } catch (_) {/* the list stands without them */}
  }

  Future<void> _load() async {
    unawaited(_month());
    try {
      final j = await widget.ask({'action': 'myRegs'});
      if (!mounted) return;
      setState(() {
        rows = _rows(j);
        loading = false;
        err = '';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  Future<void> _new() async {
    final ok = await askRegularize(context, widget.ask, '');
    if (!ok || !mounted) return;
    donePop(context, _t('Request sent', 'विनंती पाठवली'), detail: _t('It counts after approval.', 'मंजूर झाल्यावर धरले जाईल.'));
    _load();
  }

  Widget _num(String v, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s3),
        decoration: sk.box(radius: 20),
        child: Column(children: [m.Text(v, style: royal(21, sk.ink)), FittedBox(fit: BoxFit.scaleDown, child: m.Text(t, maxLines: 1, style: TextStyle(fontSize: 12.6, color: sk.muted)))]),
      );

  /// the part of the page that is open: (3.241.0) 0 pending, 1 approved, 2 rejected
  int part = 0;

  @override
  Widget build(BuildContext context) {
    // (3.241.0 – his words: "fkt request approved and rejected as thew") his requests in three tabs – a deleted one under Rejected, said so
    bool inTab(Map q, int t) => t == 1 ? '${q['status']}' == 'approved' && q['deleted'] == null : t == 2 ? '${q['status']}' == 'refused' || '${q['status']}' == 'cancelled' || q['deleted'] != null : '${q['status']}' == 'pending';
    final shown = [for (final q in rows) if (inTab(q, part)) q], n = rows.where((q) => inTab(q, 0)).length;
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: widget.tabs != null ? _t('My attendance', 'माझी हजेरी') : _t('My regularization', 'माझे Regularization'), sub: widget.tabs != null ? '' : _t('Only your own requests', 'फक्त तुमच्या विनंत्या')),
      body: loading
          ? (widget.tabs == null ? const SkeletonList(tiles: 0, rows: 4) : ListView(padding: const EdgeInsets.all(DS.s4), children: [widget.tabs!, const SkeletonList(tiles: 0, rows: 4)]))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('regs-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
                if (widget.tabs != null) widget.tabs!,
                leaveHero(
                  key: const Key('regs-hero'),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(_t('Missed IN or OUT?', 'IN किंवा OUT राहिले?'), maxLines: 1, style: royal(19, Royal.gold))),
                        const SizedBox(height: 3),
                        m.Text(_t('Send a request. It counts after approval.', 'विनंती पाठवा. मंजूर झाल्यावर धरले जाते.'), style: const TextStyle(fontSize: 13, color: Color(0xFFDCE4F8), height: 1.4)),
                      ]),
                    ),
                    const SizedBox(width: DS.s3),
                    SizedBox(width: 104, child: rkButton(_t('New', 'नवीन'), key: const Key('regs-new'), icon: Icons.add_rounded, height: 46, onTap: _new)),
                  ]),
                ),
                if (month['types'] == true)
                  Padding(
                    padding: const EdgeInsets.only(top: DS.s3),
                    child: Row(key: const Key('regs-count'), children: [
                      Expanded(child: _num(month['limit'] is num && (month['limit'] as num) > 0 ? _t('${month['count'] ?? 0} of ${month['limit']}', '${month['limit']} पैकी ${month['count'] ?? 0}') : '${month['count'] ?? 0}', _t('Personal this month', 'या महिन्यात वैयक्तिक'))),
                      const SizedBox(width: DS.s3),
                      Expanded(child: _num('${month['official'] ?? 0}', _t('Official, no limit', 'ऑफिस काम, मर्यादा नाही'))),
                    ]),
                  ),
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(err, bad: true, help: false)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: DS.s3),
                  child: rkSeg([('mine', null, n > 0 ? '${_t('Pending', 'बाकी')} $n' : _t('Pending', 'बाकी')), ('ok', null, _t('Approved', 'मंजूर')), ('no', null, _t('Rejected', 'नाकारले'))], const ['mine', 'ok', 'no'][part], (k) => setState(() => part = const ['mine', 'ok', 'no'].indexOf(k)), prefix: 'regs-t-'),
                ),
                Column(key: const Key('regs-mine'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (shown.isEmpty) hrCard([Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: m.Text(part == 1 ? _t('No approved request.', 'मंजूर विनंती नाही.') : part == 2 ? _t('No rejected requests.', 'नाकारलेले काही नाही.') : _t('Nothing is pending.', 'काही बाकी नाही.'), key: const Key('regs-none'), style: TextStyle(fontSize: 13.5, color: sk.muted)))]),
                  for (final q in shown)
                    GestureDetector(
                      key: Key('reg-open-${q['id']}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () async {
                        final said = await Navigator.of(context).push<String>(hrRoute<String>(RegDetailScreen(request: q, ask: widget.ask)));
                        if (!mounted) return;
                        if (said != null && said.isNotEmpty) donePop(context, said);
                        _load();
                      },
                      child: regCard(q, key: Key('reg-${q['id']}')),
                    ),
                ]),
              ]),
            ),
    );
  }
}

String _at(Object? at) {
  final d = DateTime.tryParse('${at ?? ''}');
  if (d == null) return '';
  final i = d.toUtc().add(const Duration(hours: 5, minutes: 30));
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(i.day)}-${two(i.month)}-${i.year} ${two(i.hour)}:${two(i.minute)}';
}

/// WHERE A REQUEST STANDS, as the road of a leave (screens/leave.dart): Sent → Verification (the person he reports to – only
/// when the HR office's setting asks for it) → Approval (the HR office). From what the server says: its level (1 = with the
/// reporting person, 2 = with the HR office) and its steps (who decided, when, the note). The reporting person's NAME is his
/// own record's ("My HR" – read on Home); when it is not known: "the reporting person".
LeaveRoad regRoad(Map q, {String? boss}) {
  final st = '${q['status']}', steps = [for (final x in (q['steps'] as List? ?? const []).whereType<Map>()) x];
  final mgr = boss ?? '${((HrCache.now('myHr')?['employee'] as Map?)?['manager']) ?? ''}';
  final rp = mgr.isNotEmpty ? mgr : _t('Reporting manager', 'Reporting manager'), hr = _t('HR office', 'HR office');
  // (in a sentence: "with Amit Patil", "with the HR office")
  String the(String who) => who == mgr && mgr.isNotEmpty ? who : _t(who == hr ? 'HR' : 'the reporting manager', who);
  Map? of(int level) => steps.where((x) => x['level'] == level).lastOrNull;
  final s1 = of(1), s2 = of(2);
  ({String name, String who, String state, String when}) step(bool verify, String who, String state, String when) => (name: verify ? 'Verification' : _t('Approval', 'मंजुरी'), who: who, state: state, when: when);
  final sent = (name: _t('Sent', 'पाठवली'), who: _t('You', 'तुम्ही'), state: 'done', when: _at(q['asked_at']));
  final verDone = s1 != null && '${s1['decision']}' == 'approved' ? step(true, rp, 'done', '${_t('Verified', 'Verify केली')} · ${_at(s1['at'])}') : null;
  // (3.241.0) deleted – by him or by the HR office (rcl-hr: status refused with a "deleted" step)
  if (q['deleted'] is Map) {
    final d = q['deleted'] as Map, by = d['self'] == true ? _t('you', 'तुम्ही') : '${d['by'] ?? hr}';
    return LeaveRoad([sent, step(false, hr, 'bad', '${_t('Deleted', 'Delete केली')} · ${_at(d['at'])}')], _t('Deleted', 'Delete केली'), [_t('by $by', '$by यांनी'), if ('${d['note'] ?? ''}'.isNotEmpty) '“${d['note']}”'].join(' – '), 's', d['self'] == true ? '' : by);
  }
  switch (st) {
    case 'approved':
      return LeaveRoad([sent, if (verDone != null) verDone, step(false, hr, 'done', '${_t('Approved', 'मंजूर')}${s2 == null ? '' : ' · ${_at(s2['at'])}'}')], _t('Approved', 'मंजूर'), _t('by ${the(hr)}', '$hr ने'), 'a', hr);
    case 'refused':
      final atVerify = verDone == null && s1 != null, by = atVerify ? rp : hr, last = atVerify ? s1 : s2, note = _note(q);
      final bad = step(atVerify, by, 'bad', '${_t('Rejected', 'नाकारले')}${last == null ? '' : ' · ${_at(last['at'])}'}');
      return LeaveRoad([sent, if (verDone != null) verDone, bad, if (atVerify) step(false, hr, 'todo', '')], _t('Rejected', 'नाकारले'), [_t('by ${the(by)}', '$by यांनी'), if (note.isNotEmpty) '“$note”'].join(' – '), 'x', by);
    case 'cancelled':
      return LeaveRoad([sent, step(false, hr, 'todo', '')], _t('Withdrawn', 'मागे घेतले'), '', 's', '');
    default:
      final onFlow = flowRoad(q, sent); // (3.186.0) on its Approval Workflow: every step with its person's name
      if (onFlow != null) return onFlow;
      if (q['level'] == 1) {
        return LeaveRoad([sent, step(true, rp, 'now', _t('Pending', 'बाकी')), step(false, hr, 'todo', _t('After verification', 'Verification नंतर'))], _t('Under verification', 'Verification मध्ये'), _t('with ${the(rp)}', '$rp कडे'), 'w', rp);
      }
      return LeaveRoad([sent, if (verDone != null) verDone, step(false, hr, 'now', _t('Pending', 'बाकी'))], _t('Pending approval', 'मंजुरीसाठी प्रलंबित'), _t('with ${the(hr)}', '$hr कडे'), 'w', hr);
  }
}

/// Personal / Official on a request (rcl-hr step 54 says `type`; a server of before: nothing)
Widget? regTag(Map q, {Key? key}) => switch ('${q['type'] ?? ''}') { 'official' => rkTag(_t('Official', 'ऑफिस काम'), 'b', key: key, icon: Icons.business_center_rounded), 'personal' => rkTag(_t('Personal', 'वैयक्तिक'), 'y', key: key), _ => null };

/// WHO DECIDES sees what it was for – and sets it right: "Is this office work?" (rcl-hr `regType`; Personal then counts in his month)
class RegKind extends StatefulWidget {
  const RegKind({super.key, required this.ask, required this.q, required this.id});
  final HrAsk ask;
  final Map q;
  final Object id;
  @override
  State<RegKind> createState() => _RegKindState();
}

class _RegKindState extends State<RegKind> {
  bool busy = false;
  Future<void> _set(String v) async {
    if (busy || v == '${widget.q['type']}') return;
    setState(() => busy = true);
    try {
      await widget.ask({'action': 'regType', 'id': widget.id, 'type': v});
      widget.q['type'] = v;
      if (mounted) toast(context, v == 'official' ? _t('Official – not counted in his month.', 'ऑफिस काम – त्याच्या महिन्यात धरले जाणार नाही.') : _t('Personal – it counts in his month.', 'वैयक्तिक – त्याच्या महिन्यात धरले जाईल.'));
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = '${widget.q['type'] ?? ''}', o = widget.q['official'] is Map ? widget.q['official'] as Map : const {};
    if (t.isEmpty) return const SizedBox.shrink();
    Widget fact(IconData i, String k, String v) => Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [Icon(i, size: 18, color: waitInk()), const SizedBox(width: DS.s2), m.Text(k, style: TextStyle(fontSize: 13, color: sk.muted)), const SizedBox(width: DS.s2), Expanded(child: m.Text(v, textAlign: TextAlign.end, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.ink)))]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if ('${o['place'] ?? ''}'.isNotEmpty) fact(Icons.location_on_rounded, _t('Went to', 'कुठे गेले'), '${o['place']}'),
      if ('${o['work'] ?? ''}'.isNotEmpty) fact(Icons.work_rounded, _t('Work', 'काम'), '${o['work']}'),
      Padding(
        padding: const EdgeInsets.only(top: DS.s2 + 2),
        child: Row(children: [
          Expanded(child: m.Text(_t('Is this office work?', 'हे ऑफिसचे काम आहे का?'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.ink))),
          const SizedBox(width: DS.s2),
          SizedBox(width: 188, child: IgnorePointer(ignoring: busy, child: rkSeg([('official', null, _t('Official', 'ऑफिस')), ('personal', null, _t('Personal', 'वैयक्तिक'))], t, _set, prefix: 'rt-${widget.id}-'))),
        ]),
      ),
    ]);
  }
}

/// One request on the page: the day, the times asked, the reason, its road, and in words who it is with.
Widget regCard(Map q, {Key? key}) {
  final road = regRoad(q), tone = roadTone(road.tone);
  return Container(
    key: key,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: sk.box(radius: 24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        rkDate('${q['day']}'),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(dayName('${q['day']}', week: true), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink)),
            m.Text(_times(q), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted)),
          ]),
        ),
        if (regTag(q) != null) regTag(q)!,
        Icon(Icons.chevron_right_rounded, size: 20, color: sk.blankInk),
      ]),
      if ('${q['reason'] ?? ''}'.isNotEmpty)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12)),
          child: m.Text('${q['reason']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.3)),
        ),
      Padding(padding: const EdgeInsets.fromLTRB(0, 12, 0, 10), child: leaveTrack(road)),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: tone.$2, borderRadius: BorderRadius.circular(16), border: Border.all(color: tone.$3)),
        child: Row(children: [
          roadFace(road.holder),
          const SizedBox(width: 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(road.title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: tone.$1)),
              if (road.sub.isNotEmpty) m.Text(road.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.25)),
            ]),
          ),
        ]),
      ),
    ]),
  );
}

/// A REQUEST OPENED: who it is with now and how far it has come; each step with its person and its time; what he asked.
/// (3.241.0 – his words: "same regularizetion pn delet krta yaw app madhun doghana pn"; his picture) with [ask]: the day as it counts now beside what he
/// asked, the question and his answer, and Delete – one that waits, or an approved one while its month is open (rcl-hr `myRegDelete`). Pops with what to say.
class RegDetailScreen extends StatefulWidget {
  const RegDetailScreen({super.key, required this.request, this.ask});
  final Map request;
  final HrAsk? ask;
  @override
  State<RegDetailScreen> createState() => _RegDetailScreenState();
}

class _RegDetailScreenState extends State<RegDetailScreen> {
  late Map q = widget.request;
  Map? dayNow;
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    if ('${q['status']}' == 'pending' && q['deleted'] == null) _day();
  }

  // the day as it counts now (his month – read only)
  Future<void> _day() async {
    final a = widget.ask, day = '${q['day'] ?? ''}';
    if (a == null || day.length < 10) return;
    try {
      final j = await a({'action': 'myMonth', 'month': day.substring(0, 7)});
      final d = [for (final x in (j['all'] as List? ?? const []).whereType<Map>()) x].where((x) => '${x['day']}' == day).firstOrNull;
      if (mounted && d != null) setState(() => dayNow = d);
    } catch (_) {/* the times asked are shown alone */}
  }

  Future<void> _delete() async {
    final a = widget.ask;
    if (a == null || busy) return;
    final appr = '${q['status']}' == 'approved';
    if (!await ask(context, appr ? _t('Cancel this approved request?', 'ही मंजूर विनंती Delete करायची?') : _t('Cancel this request?', 'ही विनंती Delete करायची?'),
            '${dayName('${q['day']}', week: true)} · ${_times(q)}${appr ? '\n\n${_t('The day goes back to your original punches. Possible only while the month is open.', 'तो दिवस तुमच्या punch प्रमाणे परत धरला जातो. Month open असेपर्यंतच.')}' : ''}',
            yes: _t('Delete', 'Delete करा'), danger: true) ||
        !mounted) {
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await a({'action': 'myRegDelete', 'id': q['id']});
      if (mounted) Navigator.of(context).pop(_t('Request cancelled', 'विनंती Delete केली'));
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
    final road = regRoad(q), tone = roadTone(road.tone), bad = road.tone == 'x', can = q['can'] is Map && (q['can'] as Map)['delete'] == true;
    const gold = Color(0xFFDDAD40), red = Color(0xFFE5484D);
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Regularization', mr: 'Regularization', pill: headPill(dayName('${q['day']}', week: true)), height: 64),
      body: ListView(key: const Key('regd-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        leaveHero(
          key: const Key('regd-stand'),
          edge: bad ? const Color(0xB3E5484D) : const Color(0x8CE6B94E),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              roadFace(road.holder, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  m.Text(road.title.toUpperCase(), key: const Key('regd-state'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: bad ? const Color(0xFFFF9A92) : const Color(0xFFF3D889))),
                  const SizedBox(height: 2),
                  m.Text(road.sub.isEmpty ? road.title : '${road.sub[0].toUpperCase()}${road.sub.substring(1)}', key: const Key('regd-waits'), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 16.5, fontWeight: FontWeight.w800, color: Colors.white, height: 1.25)),
                  Padding(padding: const EdgeInsets.only(top: 3), child: m.Text(_times(q), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Color(0xFFC9D3EE)))),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(children: [
                Container(height: 7, color: const Color(0x24FFFFFF)),
                FractionallySizedBox(widthFactor: road.far, child: Container(height: 7, decoration: BoxDecoration(gradient: LinearGradient(colors: [const Color(0xFFC9960A), bad ? red : const Color(0xFFF7DE8E)]), borderRadius: BorderRadius.circular(4)))),
              ]),
            ),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final x in road.steps) m.Text(x.name, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EE)))]),
          ]),
        ),
        const SizedBox(height: 14),
        hrCard(key: const Key('regd-road'), [
          hrTitle('Where it stands', 'सध्याची स्थिती'),
          for (final (i, x) in road.steps.indexed)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Column(children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: x.state == 'done' ? sk.fill : null, color: x.state == 'bad' ? red : x.state == 'done' ? null : sk.card, border: Border.all(color: x.state == 'todo' ? (sk.cardLine ?? sk.line) : x.state == 'bad' ? red : gold, width: 2)),
                    child: Icon(x.state == 'done' ? Icons.check_rounded : x.state == 'bad' ? Icons.close_rounded : x.state == 'now' ? Icons.schedule_rounded : Icons.more_horiz_rounded, size: 14, color: x.state == 'done' ? Sk.goldInk : x.state == 'bad' ? Colors.white : x.state == 'now' ? sk.link : sk.faint),
                  ),
                  if (i < road.steps.length - 1) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 2), color: x.state == 'done' ? gold.withValues(alpha: .6) : sk.hair)),
                ]),
                const SizedBox(width: 13),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 3, bottom: i < road.steps.length - 1 ? 16 : 2),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      m.Text(x.name, style: TextStyle(fontFamily: 'Montserrat', fontSize: 13.5, fontWeight: FontWeight.w800, color: x.state == 'todo' ? sk.faint : x.state == 'bad' ? tone.$1 : sk.ink)),
                      if (i > 0 && x.who.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 7, bottom: 5),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(color: x.state == 'now' ? gold.withValues(alpha: .1) : x.state == 'bad' ? red.withValues(alpha: .08) : sk.blank, borderRadius: BorderRadius.circular(14), border: x.state == 'now' ? Border.all(color: gold.withValues(alpha: .5)) : x.state == 'bad' ? Border.all(color: red.withValues(alpha: .35)) : null),
                          child: Row(children: [roadFace(x.who, size: 32), const SizedBox(width: 10), Expanded(child: m.Text(x.who, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25)))]),
                        ),
                      if (x.when.isNotEmpty) m.Text(i == 0 ? '${x.when} · ${_t('by you', 'तुम्ही')}' : x.when, style: TextStyle(fontSize: 12, height: 1.3, fontWeight: x.state == 'now' || x.state == 'bad' ? FontWeight.w600 : FontWeight.w400, color: x.state == 'now' ? sk.link : x.state == 'bad' ? tone.$1 : sk.muted)),
                      if (x.state == 'bad' && _note(q).isNotEmpty) m.Text('“${_note(q)}”', style: TextStyle(fontSize: 12.5, height: 1.3, color: tone.$1)),
                    ]),
                  ),
                ),
              ]),
            ),
        ]),
        // (3.241.0) the day as it counts now, beside what he asked
        if (dayNow != null) ...[
          const SizedBox(height: 12),
          Row(key: const Key('regd-compare'), children: [
            Expanded(child: _cmp(_t('The day now', 'आत्ताचा दिवस'), 'IN ${'${dayNow!['in'] ?? ''}'.isEmpty ? '–' : dayNow!['in']} · OUT ${'${dayNow!['out'] ?? ''}'.isEmpty ? '–' : dayNow!['out']}', false)),
            const SizedBox(width: 10),
            Expanded(child: _cmp(_t('You asked', 'तुम्ही मागितले'), _times(q), true)),
          ]),
        ],
        const SizedBox(height: 12),
        hrCard(key: const Key('regd-asked'), [
          hrTitle('What you asked', 'तुम्ही काय मागितले'),
          reqRow(key: const Key('regd-day'), main: dayName('${q['day']}', week: true), small: _dmy('${q['day']}'), chips: const []),
          reqRow(key: const Key('regd-times'), main: _times(q), small: _t('Requested time', 'मागितलेल्या वेळा'), chips: const [], last: '${q['reason'] ?? ''}'.isEmpty),
          if ('${q['reason'] ?? ''}'.isNotEmpty) reqRow(key: const Key('regd-why'), main: '${q['reason']}', small: _t('Reason', 'कारण'), chips: const [], last: true),
        ]),
        if (papersOf(q).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: hrCard(key: const Key('regd-papers'), [hrTitle('Attachments', 'जोडलेले'), ChatFiles(papersOf(q))])),
        // (3.241.0) the question and his answer – here too
        if (talkOf(q).isNotEmpty || askOf(q) != null) ...[
          const SizedBox(height: 12),
          hrCard(key: const Key('regd-talk'), [
            hrTitle('Question and answer', 'प्रश्न आणि उत्तर'),
            TalkView(talk: talkOf(q), ask: askOf(q), mine: true),
            if (widget.ask != null && '${q['status']}' == 'pending' && askOf(q) != null)
              AnswerBox(
                ask: widget.ask!,
                kind: 'regularize',
                id: q['id'],
                asker: '${askOf(q)!['name'] ?? ''}',
                onSent: (r) {
                  final now = [for (final x in (r['regularize'] as List? ?? r['rows'] as List? ?? const []).whereType<Map>()) x].where((x) => '${x['id']}' == '${q['id']}').firstOrNull;
                  if (now != null && mounted) setState(() => q = now);
                },
              ),
          ]),
        ],
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(err, bad: true, help: false, key: const Key('regd-err'))),
        if (widget.ask != null && can) ...[
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('regd-delete'),
            onPressed: busy ? null : _delete,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), elevation: 0, backgroundColor: sk.dark ? const Color(0xFF2A1C1C) : const Color(0xFFFBE4E1), foregroundColor: sk.dark ? const Color(0xFFFF7A70) : C.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19))),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Cancel this request', mr: 'ही विनंती Delete करा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ],
      ]),
    );
  }

  Widget _cmp(String label, String value, bool asked) {
    final t = asked ? sk.tint(C.greenDark, C.greenSoft) : sk.tint(C.red, C.redSoft);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: t.$2, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        m.Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sk.muted)),
        const SizedBox(height: 2),
        m.Text(value, style: TextStyle(fontFamily: 'Montserrat', fontSize: 13.5, fontWeight: FontWeight.w800, color: sk.ink, height: 1.3)),
      ]),
    );
  }
}

/// "15 Nov · 1 day", "15 – 17 Nov · 3 days", "3 Nov · half day" of a leave request.
String leaveDays(Map q) {
  final from = '${q['from'] ?? ''}', to = '${q['to'] ?? from}', n = q['days'] is num ? q['days'] as num : 0;
  final days = '${q['part'] ?? 'full'}' != 'full' ? _t('half day', 'अर्धा दिवस') : n == 1 ? _t('1 day', '1 दिवस') : _t('${n == n.roundToDouble() ? n.round() : n} days', '${n == n.roundToDouble() ? n.round() : n} दिवस');
  final span = to == from || to.isEmpty
      ? dayName(from)
      : from.substring(0, 7) == to.substring(0, 7)
          ? '${int.tryParse(from.substring(8, 10)) ?? ''} – ${dayName(to)}'
          : '${dayName(from)} – ${dayName(to)}';
  return '$span · $days';
}
