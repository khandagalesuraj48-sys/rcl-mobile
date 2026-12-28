/* HR – REGULARIZATION: to set an old day right (3.103.0, rcl-hr step 5; the web's "Requests"): a person who forgot IN or OUT, or
 * whose phone was dead, asks for a day already gone – the IN and / or OUT time and what happened. It counts only when approved: by
 * the HR office, or first by the person he reports to (the HR office's setting). Today is never asked for – today is marked with
 * the phone.
 * (3.156.0, his choice of 21-11-2026 from the pictures – "approved … he ask to set he name nay thewaych, ethe regularization as")
 * The page is called REGULARIZATION. On top the navy card with "+ New" and how many wait / are approved / are rejected; the parts
 * "My requests" and – for a person others report to – "To approve" (their requests and their leave: Reject / Approve). Every
 * request is a card with its road (Sent → Verification by the reporting person → Approval by the HR office) and in words who
 * it is with; a touch opens it. The form is "Regularize a day". Nothing new is asked of the server (rcl-hr, lib/act_muster.js,
 * lib/act_leave.js) – it checks everything again. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/cupertino.dart' show CupertinoPicker;

import '../core/api.dart' show ApiError;
import '../core/attend.dart';
import '../core/hr_cache.dart';
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/design.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../ui/no_flow.dart';
import 'att_policy.dart' show askSpecial;
import 'leave.dart' show LeaveRoad, flowRoad, leaveHero, leavePapersChip, leaveTrack, roadFace, roadTone;
import 'leave_give.dart' show GivenCard, giveButton, mayGive;      // (3.262.0) approve a leave with other days
import 'req_talk.dart' show AnswerBox, TalkView, askOf, askSendBack, talkOf;
import 'team_hist.dart' show TeamHistoryScreen, teamStrip;

typedef HrAsk = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(String ymd) => ymd.length >= 10 ? '${ymd.substring(8, 10)}-${ymd.substring(5, 7)}-${ymd.substring(0, 4)}' : ymd;
const _week = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// "IN 09:00 · OUT 18:00" of a request (only what was asked).
String _times(Map q) => [
      if ('${q['in_time'] ?? ''}'.isNotEmpty) 'IN ${q['in_time']}',
      if ('${q['out_time'] ?? ''}'.isNotEmpty) 'OUT ${q['out_time']}${q['out_next_day'] == true ? ' (+1)' : ''}',
    ].join(' · ');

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
  if (st == 'refused') return (_t('Refused', 'नाकारले'), 'x', '${_t('Refused', 'नाकारले')}: ${_note(q)}');
  if (st == 'cancelled') return (_t('Taken back', 'मागे घेतले'), 's', reason);
  final wf = q['flow'] is Map ? '${(q['flow'] as Map)['waits'] ?? ''}' : ''; // (3.186.0) on its Approval Workflow: "Approval – (name)"
  if (wf.isNotEmpty) return (_t('Waiting', 'प्रलंबित'), 'w', [if (reason.isNotEmpty) reason, _t('waits for $wf', '$wf कडे थांबले आहे')].join(' · '));
  return (_t('Waiting', 'प्रलंबित'), 'w', [if (reason.isNotEmpty) reason, q['level'] == 1 ? _t('waits for reporting person', 'reporting person कडे') : _t('waits for HR office', 'HR office कडे')].join(' · '));
}

/// (3.204.0, rcl-hr of 09-12-2026 – his words: "REGULARIZATION LIMIT HAWAY EMPLOYEE 3 … 3 NANTRCHE DIRECT HEAD OFFICE HR KADE"; "jo parynt
/// salary paid hot nahi to prynt regularization on asel tya month sathi") what the server says of the day's month (myMonth `reg`): the month
/// is closed – his salary of it is paid, or the HO HR approved it – or this request goes past the month's limit straight to the person
/// chosen. An HR server of before says nothing: nothing is shown. In the words of the web's My HR.
String regClosedWords(Map reg) => '${reg['why']}' == 'paid'
    ? _t('Your salary of this month is paid – a day of it can no longer be set right. Ask the HR office.', 'या महिन्याचा पगार झाला आहे – त्या महिन्यातील दिवस आता Regularize करता येत नाही. HR office ला विचारा.')
    : _t('The attendance of this month is approved by the HO HR – ask the HR office.', 'या महिन्याची हजेरी HO HR ने मंजूर केली आहे – HR office ला विचारा.');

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
        label: m.Text(_t('Technical failure or unavoidable reason? Ask HR with proof', 'तांत्रिक अडचण किंवा अपरिहार्य कारण? पुराव्यासह HR ला विचारा'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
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
  Map one = const {}; // (3.251.0) the day itself as the server said it: `reg_until`, `reg_open` – the 24 hours of rcl-hr lib/attpolicy.js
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
    tin.dispose();
    tout.dispose();
    why.dispose();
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
    if (busy) return;
    if (day.isEmpty) {
      setState(() => err = _t('Choose the day first.', 'आधी दिवस निवडा.'));
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask({'action': 'regAsk', 'day': day, 'in_time': tin.text.trim(), 'out_time': tout.text.trim(), 'out_next_day': next, 'reason': why.text.trim()});
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          if (isNoFlowError(e)) reg = {...reg, 'flow': {'ok': false, 'words': (e as ApiError).data['words'] ?? const {}}};      // (3.236.0) refused: nobody set
          err = isNoFlowError(e) ? '' : e is ApiError ? e.message : 'Something went wrong – please try again.';
        });
      }
    }
  }

  String get _now {
    const names = {'P': 'present', 'HD': 'half day', 'A': 'absent', 'WO': 'weekly off', 'H': 'holiday', 'WOP': 'worked on off', 'HP': 'worked on holiday', 'MIS': 'no OUT', 'L': 'leave'};
    final t = [if (inNow.isNotEmpty) 'IN $inNow', if (outNow.isNotEmpty) 'OUT $outNow'].join(' · ');
    return '${t.isEmpty ? 'no punch' : t}${names[code] == null ? '' : ' – ${names[code]}'}';
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse('${day}T00:00:00Z');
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
      appBar: hrHead(context, sky: kAskSky, title: 'Regularize a day', mr: 'दिवस Regularize करा', height: 64),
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
                Expanded(child: Text('OUT was on the next day (night)', mr: 'OUT दुसऱ्या दिवशी (रात्रपाळी)', style: TextStyle(fontSize: 13.5, color: sk.muted))),
              ]),
            ),
          ),
          hrField('Reason', 'कारण', TextField(key: const Key('reg-why'), controller: why, maxLines: 3, minLines: 3, maxLength: 200, style: const TextStyle(fontSize: 15), decoration: hrInput(hint: _t('What happened', 'काय झाले')).copyWith(counterText: ''))),
          const SizedBox(height: 12),
          // (3.251.0) till when this day can be asked for; after it: no Send – a late correction with proof
          if (one['reg_until'] != null && reg['closed'] != true)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: one['reg_open'] == false ? regEnded(context, widget.ask, day, '${one['reg_until']}') : hrNote(_t('Send before ${one['reg_until']}.', '${one['reg_until']} पूर्वी पाठवा.'), key: const Key('reg-until'))),
          // (3.204.0) a closed month: said, no Send; past the month's limit: where this one goes – before he sends
          if (reg['closed'] == true)
            regRedNote(regClosedWords(reg), key: const Key('reg-closed'))
          // (3.236.0, rcl-hr lib/wfroute.js) nobody is set to decide it on his site: the words, no Send
          else if (isNoFlow(reg['flow']))
            NoFlowCard((reg['flow'] as Map)['words'], key: const Key('reg-noflow'), margin: EdgeInsets.zero)
          else if (regOverWords(reg).isNotEmpty)
            regRedNote(regOverWords(reg), key: const Key('reg-over'))
          else
            hrNote(_t('Goes for approval – your reporting person (when you have one), then the HR office.', 'मंजुरीसाठी जाते – reporting person (असल्यास), मग HR office.')),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err, key: const Key('reg-err'), style: const TextStyle(color: C.red, fontSize: 13.5, height: 1.35))),
          if (reg['closed'] != true && !isNoFlow(reg['flow']) && one['reg_open'] != false) ...[
            const SizedBox(height: 14),
            hrButton('Send', 'पाठवा', key: const Key('reg-send'), onTap: _send, busy: busy),
          ],
        ]),
      ),
    );
  }
}

/// REQUESTS: his own requests to set a day right, the newest first – and what waits for him of the people who report to him.
class AttendRegsScreen extends StatefulWidget {
  const AttendRegsScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<AttendRegsScreen> createState() => _AttendRegsScreenState();
}

class _AttendRegsScreenState extends State<AttendRegsScreen> {
  List<Map> rows = [], team = [], teamLeave = [];
  int people = 0;
  String err = '';
  bool loading = true, busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map> _rows(Map<String, dynamic> j) => [for (final x in (j['rows'] as List? ?? const []).whereType<Map>()) x];

  Future<void> _load() async {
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
      return;
    }
    // his team's – asked quietly: a server without them, or a person nobody reports to, simply shows nothing
    try {
      final t = await widget.ask({'action': 'teamRegs', 'h3': 'this'}); // (3.216.0) with each person's attendance – (3.241.0) this month
      if (!mounted) return;
      setState(() {
        people = t['team'] is num ? (t['team'] as num).toInt() : 0;
        team = _rows(t);
      });
      if (people > 0) {
        final l = await widget.ask({'action': 'teamLeaves', 'h3': 'this'});
        if (mounted) setState(() => teamLeave = _rows(l));
      }
    } catch (_) {/* nothing to show */}
  }

  Future<void> _new() async {
    final ok = await askRegularize(context, widget.ask, '');
    if (!ok || !mounted) return;
    donePop(context, _t('Request sent', 'विनंती पाठवली'), detail: _t('It counts when it is approved.', 'मंजूर झाल्यावर धरले जाईल.'));
    _load();
  }

  Future<void> _decide(Map q, bool yes, {bool leave = false}) async {
    if (busy) return;
    var note = '';
    if (!yes) {
      final n = await askNote(context, _t('Reject this request', 'ही विनंती नाकारा'), label: _t('Why', 'का'), ok: _t('Reject', 'नाकारा'), danger: true, max: 200);
      if (n == null) return;
      note = n;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final j = await widget.ask({'action': leave ? 'teamLeaveDecide' : 'teamRegDecide', 'id': q['id'], 'decision': yes ? 'approved' : 'refused', 'note': note});
      if (!mounted) return;
      setState(() {
        if (leave) {
          teamLeave = _rows(j);
        } else {
          team = _rows(j);
        }
        busy = false;
      });
      if (yes) {
        donePop(context, _t('Passed to the HR office', 'HR office कडे पाठवले'));
      } else {
        toast(context, _t('Rejected.', 'नाकारले.'));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  /// (3.218.0) Send back with a question – it keeps waiting with him; the employee answers in My Requests. true = sent
  Future<bool> _back(Map q, {bool leave = false, String? note}) async {
    if (busy) return false;
    final n = note ?? await askSendBack(context, '${q['name'] ?? ''}');
    if (n == null || !mounted) return false;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final j = await widget.ask({'action': leave ? 'teamLeaveDecide' : 'teamRegDecide', 'id': q['id'], 'decision': 'back', 'note': n});
      if (!mounted) return true;
      setState(() {
        if (leave) {
          teamLeave = _rows(j);
        } else {
          team = _rows(j);
        }
        busy = false;
      });
      toast(context, _t('Sent back with your question.', 'तुमचा प्रश्न विचारून परत पाठवले.'));
      return true;
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
      return false;
    }
  }

  /// (3.262.0) approve a leave of his team with the days he gives – his Approve with `from`, `to` and why; a refusal is shown on that page
  Future<bool> _give(Map q, String from, String to, String why) async {
    final j = await widget.ask({'action': 'teamLeaveDecide', 'id': q['id'], 'decision': 'approved', 'from': from, 'to': to, 'note': why});
    if (!mounted) return true;
    setState(() => teamLeave = _rows(j));
    donePop(context, _t('Approved with the days you gave', 'तुम्ही दिलेल्या दिवसांसह मंजूर'));
    return true;
  }

  /// (3.216.0) a request of his team opened with the person's last 1–3 months: decided there as on its card
  Future<void> _history(Map q, {bool leave = false}) => Navigator.of(context).push<bool>(hrRoute<bool>(TeamHistoryScreen(
        ask: widget.ask,
        id: q['employee_id'],
        name: '${q['name'] ?? ''}',
        code: '${q['code'] ?? ''}',
        request: q,
        leave: leave,
        decide: (yes) async {
          await _decide(q, yes, leave: leave);
          return !(leave ? teamLeave : team).any((x) => x['id'] == q['id']);
        },
        sendBack: (note) => _back(q, leave: leave, note: note),
        give: leave ? (f, t, w) => _give(q, f, t, w) : null,
      )));

  /// the part of the page that is open: (3.241.0) 0 his waiting, 1 approved, 2 rejected, 3 what waits for him of his team
  int part = 0;

  @override
  Widget build(BuildContext context) {
    final wait = team.length + teamLeave.length, open = people > 0 || part < 3 ? part : 0;
    int n(String st) => rows.where((q) => (st == 'pending' ? '${q['status']}' != 'approved' && '${q['status']}' != 'refused' && '${q['status']}' != 'cancelled' : '${q['status']}' == st)).length;
    // (3.241.0 – his words: "fkt request approved and rejected as thew") his requests in three tabs – a deleted one under Rejected, said so
    bool inTab(Map q, int t) => t == 1 ? '${q['status']}' == 'approved' && q['deleted'] == null : t == 2 ? '${q['status']}' == 'refused' || '${q['status']}' == 'cancelled' || q['deleted'] != null : '${q['status']}' == 'pending';
    final shown = [for (final q in rows) if (inTab(q, open)) q];
    const gold = Color(0xFFDDAD40);
    Widget stat(String key, int v, String en, String mr) => Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            m.Text('$v', key: Key('regs-n-$key'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFF7DE8E), height: 1.15)),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EE)))),
          ]),
        );
    Widget bar() => Container(width: 1, height: 30, color: const Color(0x33FFFFFF));
    Widget tab(int i, String key, String en, String mr, int count) => Expanded(
          child: GestureDetector(
            key: Key('regs-t-$key'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => part = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: open == i ? sk.blank : Colors.transparent, borderRadius: BorderRadius.circular(99), border: Border.all(color: open == i ? gold.withValues(alpha: .75) : Colors.transparent, width: 1.2)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: open == i ? sk.ink : sk.faint)),
                  if (count > 0) Padding(padding: const EdgeInsets.only(left: 5), child: m.Text('$count', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: sk.link))),
                ]),
              ),
            ),
          ),
        );
    Widget why(String text) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12)),
          child: m.Text(text, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.3)),
        );
    // a request of his team: who, what he asked, why – Reject / Approve
    Widget mine(Map q, String p, String asked, {bool leave = false}) => Container(
          key: Key('${leave ? 'lv' : 'reg'}-${q['id']}'),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: sk.box(radius: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              roadFace('${q['name'] ?? ''}', size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  m.Text('${q['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink)),
                  m.Text(['${q['code'] ?? ''}', leave ? _t('Leave', 'रजा') : dayName('${q['day']}', week: true)].where((x) => x.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted)),
                ]),
              ),
            ]),
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
              decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(15)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('Asked', mr: 'मागितले', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: sk.muted)),
                const SizedBox(height: 2),
                m.Text(asked, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25)),
              ]),
            ),
            if ('${q['reason'] ?? ''}'.isNotEmpty) why('${q['reason']}'),
            if (leave && GivenCard.of(q)) GivenCard(given: q['given'], waiting: true),
            if (leave) leavePapersChip(context, widget.ask, q, key: Key('$p-papers-${q['id']}')),      // (3.235.0) his leave's papers – to look
            // (3.218.0) Send back: what was asked and answered
            if (talkOf(q).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: TalkView(key: Key('$p-talk-${q['id']}'), talk: talkOf(q), ask: askOf(q), fold: true)),
            // (3.216.0 – his words of 15-12-2026: "approval detana ek tya employee chi histry bghta yeil") his last 3 months, and all of it
            teamStrip(q['h3'] as Map?, key: Key('$p-hist-${q['id']}'), period: '${q['h3p'] ?? '3'}', onOpen: () => _history(q, leave: leave)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                flex: 10,
                child: FilledButton.icon(
                  key: Key('$p-no-${q['id']}'),
                  onPressed: busy ? null : () => _decide(q, false, leave: leave),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), elevation: 0, backgroundColor: sk.dark ? const Color(0xFF2A1C1C) : const Color(0xFFFBE4E1), foregroundColor: sk.dark ? const Color(0xFFFF7A70) : C.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: const Text('Reject', mr: 'नाकारा', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 13,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(16)),
                  child: FilledButton.icon(
                    key: Key('$p-yes-${q['id']}'),
                    onPressed: busy ? null : () => _decide(q, true, leave: leave),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), elevation: 0, backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Sk.goldInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text('Approve', mr: 'मंजूर करा', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ]),
            if (leave && mayGive(q)) giveButton(context, key: Key('$p-give-${q['id']}'), ask: widget.ask, id: q['id'], name: '${q['name'] ?? ''}', code: '${q['code'] ?? ''}', busy: busy, quiet: true, send: (f, t, w) => _give(q, f, t, w)),
            // (3.218.0) Send back with a question
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(key: Key('$p-back-${q['id']}'), onPressed: busy ? null : () => _back(q, leave: leave), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), icon: const Icon(Icons.reply_rounded, size: 17), label: const Text('Send back with a question', mr: 'प्रश्न विचारून परत पाठवा', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
            ),
          ]),
        );
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Regularization', mr: 'Regularization', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('regs-page'), padding: const EdgeInsets.fromLTRB(16, 6, 16, 40), children: [
                leaveHero(
                  key: const Key('regs-hero'),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          const Text('Attendance', mr: 'हजेरी', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EE))),
                          ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBEBB5), Color(0xFFE6B94E), Color(0xFFB8860B)], stops: <double>[0, .6, 1]).createShader(r),
                            child: const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Regularization', mr: 'Regularization', maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, height: 1.25))),
                          ),
                          const Text('Forgot IN or OUT? It counts only when approved.', mr: 'IN किंवा OUT राहिले? मंजूर झाल्यावरच धरले जाते.', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFF3D889), height: 1.3)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        key: const Key('regs-new'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _new,
                        child: Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(21), boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 14, offset: Offset(0, 7))]),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.add_rounded, size: 19, color: Sk.goldInk),
                            SizedBox(width: 4),
                            Text('New', mr: 'नवीन', style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, fontWeight: FontWeight.w800, color: Sk.goldInk)),
                          ]),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                      decoration: BoxDecoration(color: const Color(0x17FFFFFF), borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0x29FFFFFF))),
                      child: Row(children: [stat('wait', n('pending'), 'Waiting', 'प्रलंबित'), bar(), stat('ok', n('approved'), 'Approved', 'मंजूर'), bar(), stat('no', n('refused'), 'Rejected', 'नाकारले')]),
                    ),
                  ]),
                ),
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(err, bad: true, help: false)),
                Container(
                  margin: const EdgeInsets.only(top: 16, bottom: 12),
                  padding: const EdgeInsets.all(5),
                  decoration: sk.box(radius: 99),
                  child: Row(children: [
                    tab(0, 'mine', 'Waiting', 'प्रलंबित', rows.where((q) => inTab(q, 0)).length),
                    tab(1, 'ok', 'Approved', 'मंजूर', rows.where((q) => inTab(q, 1)).length),
                    tab(2, 'no', 'Rejected', 'नाकारले', rows.where((q) => inTab(q, 2)).length),
                    if (people > 0) tab(3, 'team', 'To approve', 'मंजुरीसाठी', wait),
                  ]),
                ),
                if (open < 3)
                  Column(key: const Key('regs-mine'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (shown.isEmpty) hrCard([Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: m.Text(open == 1 ? _t('No approved request.', 'मंजूर विनंती नाही.') : open == 2 ? _t('Nothing rejected.', 'नाकारलेले काही नाही.') : _t('Nothing is waiting.', 'काही प्रलंबित नाही.'), style: TextStyle(fontSize: 13.5, color: sk.faint)))]),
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
                if (open == 3)
                  Column(key: const Key('regs-team'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (wait == 0) hrCard([Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('Nothing is waiting.', mr: 'काही प्रलंबित नाही.', style: TextStyle(fontSize: 13.5, color: sk.faint)))]),
                    for (final q in team) mine(q, 'team', _times(q)),
                    for (final q in teamLeave) mine(q, 'tl', '${_t('Leave', 'रजा')} · ${leaveDays(q)}', leave: true),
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
  final rp = mgr.isNotEmpty ? mgr : _t('Reporting person', 'Reporting person'), hr = _t('HR office', 'HR office');
  // (in a sentence: "with Amit Patil", "with the HR office")
  String the(String who) => who == mgr && mgr.isNotEmpty ? who : _t('the ${who == hr ? 'HR office' : 'reporting person'}', who);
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
      return LeaveRoad([sent, step(false, hr, 'todo', '')], _t('Taken back', 'मागे घेतले'), '', 's', '');
    default:
      final onFlow = flowRoad(q, sent); // (3.186.0) on its Approval Workflow: every step with its person's name
      if (onFlow != null) return onFlow;
      if (q['level'] == 1) {
        return LeaveRoad([sent, step(true, rp, 'now', _t('Waiting', 'प्रलंबित')), step(false, hr, 'todo', _t('After verification', 'Verification नंतर'))], _t('In verification', 'Verification मध्ये'), _t('with ${the(rp)}', '$rp कडे'), 'w', rp);
      }
      return LeaveRoad([sent, if (verDone != null) verDone, step(false, hr, 'now', _t('Waiting', 'प्रलंबित'))], _t('Pending approval', 'मंजुरीसाठी प्रलंबित'), _t('with ${the(hr)}', '$hr कडे'), 'w', hr);
  }
}

Widget _dateTile(String day) {
  final d = DateTime.tryParse('${day}T00:00:00Z');
  const mon = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  return Container(
    width: 46,
    height: 50,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFDDAD40).withValues(alpha: .45))),
    child: d == null
        ? Icon(Icons.event_rounded, size: 20, color: sk.link)
        : Column(mainAxisSize: MainAxisSize.min, children: [
            m.Text(d.day.toString().padLeft(2, '0'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink, height: 1)),
            const SizedBox(height: 2),
            m.Text(mon[d.month - 1], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: .5, color: sk.link, height: 1)),
          ]),
  );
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
        _dateTile('${q['day']}'),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(dayName('${q['day']}', week: true), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink)),
            m.Text(_times(q), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted)),
          ]),
        ),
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
    if (!await ask(context, appr ? _t('Delete this approved request?', 'ही मंजूर विनंती Delete करायची?') : _t('Delete this request?', 'ही विनंती Delete करायची?'),
            '${dayName('${q['day']}', week: true)} · ${_times(q)}${appr ? '\n\n${_t('The day goes back to your punches as they came. Only while the month is open.', 'तो दिवस तुमच्या punch प्रमाणे परत धरला जातो. Month open असेपर्यंतच.')}' : ''}',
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
      if (mounted) Navigator.of(context).pop(_t('Request deleted', 'विनंती Delete केली'));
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
      appBar: hrHead(context, sky: kAskSky, title: 'Regularization', mr: 'Regularization', pill: headPill(dayName('${q['day']}', week: true)), height: 96),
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
          reqRow(key: const Key('regd-times'), main: _times(q), small: _t('The times asked', 'मागितलेल्या वेळा'), chips: const [], last: '${q['reason'] ?? ''}'.isEmpty),
          if ('${q['reason'] ?? ''}'.isNotEmpty) reqRow(key: const Key('regd-why'), main: '${q['reason']}', small: _t('Reason', 'कारण'), chips: const [], last: true),
        ]),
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
            label: const Text('Delete this request', mr: 'ही विनंती Delete करा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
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
