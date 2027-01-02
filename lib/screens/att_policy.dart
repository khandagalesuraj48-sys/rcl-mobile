/// (3.251.0 – the owner's instruction of 25-12-2026 "LEAVE & ATTENDANCE POLICY", rcl-hr `lib/attpolicy.js` / `lib/act_attpolicy.js`) What the
/// server decides, shown before he fills anything – never decided here:
///  · [LeaveCal] – the booking calendar of a leave: today and the next days (myLeave `notice`) grey, never chosen; a grey day pressed says when a
///    leave can begin; it opens on the first day that can be chosen.
///  · [SpecialAskScreen] – a medical / unavoidable emergency leave, or a late correction of a day with proof: a request of its own, decided only by
///    the HO HR (`mySpecialAsk`); [specialCard] – such a request, taken back while it waits.
///  · [uaNote] – "Unauthorised absence – Actual 1, Recorded 2" of a day; [AttPolicyScreen] – the policy in Marathi and English (`attPolicyMine`).
/// An HR server of before sends none of it: every screen is as it was.
library;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/api.dart' show ApiError;
import '../core/lang.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import 'leave_give.dart' show GivenCard;
import 'attend_reqs.dart' show HrAsk, hm12, pickHm;
import 'leave.dart' show LeavePaper, leavePaperBox, pickLeavePaper, sendLeavePapers;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(String ymd) => ymd.length >= 10 ? '${ymd.substring(8, 10)}-${ymd.substring(5, 7)}-${ymd.substring(0, 4)}' : ymd;
String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime _day(String ymd) => DateTime.parse('${ymd}T00:00:00Z');

/// the first day a leave can be asked for ('' = no such rule)
String leaveFirst(Object? notice) => notice is Map && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch('${notice['earliest']}') ? '${notice['earliest']}' : '';

/// The words of a blocked day – both languages, always (the owner's own words come from the server).
Widget bothWords(Object? words, {Key? key}) {
  final w = words is Map ? words : const {}, ink = C.gold;
  return Container(
    key: key,
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: BoxDecoration(color: C.inset, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if ('${w['mr'] ?? ''}'.isNotEmpty) m.Text('${w['mr']}', style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w600, color: ink)),
      if ('${w['en'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: m.Text('${w['en']}', style: TextStyle(fontSize: 14, height: 1.4, color: ink))),
    ]),
  );
}

/// THE BOOKING CALENDAR. The first press = From, a later day after it = To (a half day: one day).
class LeaveCal extends StatefulWidget {
  const LeaveCal({super.key, required this.first, required this.today, required this.from, required this.to, required this.one, required this.onPick, required this.onBlocked});
  final String first, today, from, to;

  /// a half day – one day only
  final bool one;
  final void Function(String from, String to) onPick;
  final VoidCallback onBlocked;
  @override
  State<LeaveCal> createState() => _LeaveCalState();
}

class _LeaveCalState extends State<LeaveCal> {
  late DateTime month = DateTime.utc(_day(widget.first).year, _day(widget.first).month);
  static const _mon = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  void _press(String d, String last) {
    if (d.compareTo(widget.first) < 0) return widget.onBlocked();
    if (d.compareTo(last) > 0) return;
    if (widget.one || widget.from.isEmpty || widget.to != widget.from || d.compareTo(widget.from) < 0) return widget.onPick(d, d);
    widget.onPick(widget.from, d);
  }

  @override
  Widget build(BuildContext context) {
    final last = _ymd(_day(widget.today).add(const Duration(days: 366))), lead = month.weekday - 1, days = DateTime.utc(month.year, month.month + 1, 0).day;
    final now = _day(widget.today), prev = month.isAfter(DateTime.utc(now.year, now.month)), next = _ymd(DateTime.utc(month.year, month.month + 1)).compareTo(last) <= 0;
    Widget arrow(String key, IconData icon, bool on, int by) => IconButton(key: Key(key), onPressed: on ? () => setState(() => month = DateTime.utc(month.year, month.month + by)) : null, icon: Icon(icon, color: on ? sk.ink : sk.faint));
    Widget cell(int n) {
      if (n < 1 || n > days) return const SizedBox(height: 46);
      final d = _ymd(DateTime.utc(month.year, month.month, n)), off = d.compareTo(widget.first) < 0 || d.compareTo(last) > 0;
      final on = widget.from.isNotEmpty && d.compareTo(widget.from) >= 0 && d.compareTo(widget.to) <= 0;
      return Semantics(
        button: true,
        selected: on,
        label: '${_dmy(d)}${off ? ' – ${_t('not available', 'उपलब्ध नाही')}' : ''}',
        excludeSemantics: true,
        child: GestureDetector(
          key: Key('lcal-$d'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _press(d, last),
          child: Container(
            height: 42,
            margin: const EdgeInsets.all(2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: on ? sk.fill : null,
              color: on ? null : off ? sk.line.withValues(alpha: .45) : fillOf(sk.card),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: on || off ? Colors.transparent : sk.line),
            ),
            child: m.Text('$n', style: TextStyle(fontSize: 14, fontWeight: off ? FontWeight.w400 : FontWeight.w600, color: on ? Sk.goldInk : off ? sk.faint : sk.ink, decoration: off ? TextDecoration.lineThrough : null)),
          ),
        ),
      );
    }

    return Container(
      key: const Key('leave-cal'),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      decoration: sk.box(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          arrow('lcal-prev', Icons.chevron_left_rounded, prev, -1),
          Expanded(child: m.Text('${_mon[month.month - 1]} ${month.year}', key: const Key('lcal-month'), textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink))),
          arrow('lcal-next', Icons.chevron_right_rounded, next, 1),
        ]),
        Row(children: [for (final w in const ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Expanded(child: m.Text(w, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)))]),
        for (var r = 0; r * 7 < lead + days; r++) Row(children: [for (var c = 0; c < 7; c++) Expanded(child: cell(r * 7 + c - lead + 1))]),
        const SizedBox(height: 8),
        m.Text('Earliest available leave date: ${_dmy(widget.first)}', key: const Key('lcal-first'), textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.ink)),
        m.Text('${_dmy(widget.first)} पासून रजा उपलब्ध', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: sk.muted)),
      ]),
    );
  }
}

/// "Medical or unavoidable emergency?" – the way to the special request, under the calendar and under a refusal
Widget emergencyLink(BuildContext context, HrAsk ask, String today, {Key key = const Key('leave-emergency'), VoidCallback? done}) => TextButton.icon(
      key: key,
      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: sk.link),
      onPressed: () async {
        final ok = await askSpecial(context, ask, kind: 'leave', today: today);
        if (ok) done?.call();
      },
      icon: const Icon(Icons.medical_services_outlined, size: 19),
      label: m.Text(_t('Medical or unavoidable emergency? Ask HR', 'वैद्यकीय किंवा तातडीचे कारण? HR ला विचारा'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );

/// The form of a special request ([kind] 'leave' / 'day'); true = sent.
Future<bool> askSpecial(BuildContext context, HrAsk ask, {required String kind, required String today, String day = ''}) async {
  final ok = await Navigator.of(context).push<bool>(hrRoute<bool>(SpecialAskScreen(ask: ask, kind: kind, today: today, day: day))) ?? false;
  if (ok && context.mounted) donePop(context, _t('Sent to HR', 'HR कडे पाठवले'), detail: _t('Pending – not approved until HR decides.', 'प्रलंबित – HR मंजूर करेपर्यंत मंजूर नाही.'));
  return ok;
}

class SpecialAskScreen extends StatefulWidget {
  const SpecialAskScreen({super.key, required this.ask, required this.kind, required this.today, this.day = '', this.edit});
  final HrAsk ask;
  final String kind, today, day;

  /// (3.278.0) his own emergency leave that waits (a row of myLeave with `edit`): the same form with what he wrote – saved by `leaveChange`.
  final Map? edit;
  @override
  State<SpecialAskScreen> createState() => _SpecialAskScreenState();
}

class _SpecialAskScreenState extends State<SpecialAskScreen> {
  bool get _isDay => widget.kind == 'day';
  late String from = widget.day.isNotEmpty ? widget.day : _isDay ? _ymd(_day(widget.today).subtract(const Duration(days: 1))) : widget.today, to = from;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    if (e == null) return;
    from = '${e['from']}';
    to = '${e['to'] ?? e['from']}';
    why.text = '${_was['reason'] ?? ''}';
  }

  Map get _was => widget.edit?['edit'] is Map ? widget.edit!['edit'] as Map : const {};
  bool get _isEdit => widget.edit != null;
  late String cause = '${_was['cause'] ?? ''}', part = '${widget.edit?['part'] ?? 'full'}';
  String err = '', tin = '', tout = '';
  bool busy = false, next = false;
  final why = TextEditingController();
  final papers = <LeavePaper>[];

  @override
  void dispose() {
    why.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isFrom) async {
    final t = DateTime.parse('${widget.today}T00:00:00'), f = DateTime.parse('${from}T00:00:00');
    final d = await showDatePicker(
        context: context,
        initialDate: DateTime.parse('${isFrom ? from : to}T00:00:00'),
        firstDate: isFrom ? t.subtract(const Duration(days: 366)) : f,
        lastDate: _isDay ? t.subtract(const Duration(days: 1)) : t.add(const Duration(days: 366)));
    if (d == null || !mounted) return;
    setState(() {
      if (isFrom) {
        from = _ymd(d);
        if (_isDay || part != 'full' || to.compareTo(from) < 0) to = from;
      } else {
        to = _ymd(d);
      }
    });
  }

  Future<void> _add() async {
    if (busy || papers.length >= 5) return;
    try {
      final p = await pickLeavePaper(context);
      if (p != null && mounted) setState(() => papers.add(p));
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _send() async {
    if (busy) return;
    final bad = cause.isEmpty
        ? _t('Choose the cause.', 'कारणाचा प्रकार निवडा.')
        : why.text.trim().length < 5
            ? _t('Reason: write what happened (at least 5 letters).', 'कारण: काय झाले ते लिहा (किमान 5 अक्षरे).')
            : _isDay && tin.isEmpty && tout.isEmpty
                ? _t('Give the IN time, the OUT time, or both.', 'IN, OUT किंवा दोन्ही वेळा द्या.')
                : _isDay && papers.isEmpty
                    ? _t('Attach the proof (a photo or a PDF).', 'पुरावा जोडा (photo किंवा PDF).')
                    : '';
    setState(() {
      err = bad;
      busy = bad.isEmpty;
    });
    if (bad.isNotEmpty) return;
    try {
      if (_isEdit) {
        await widget.ask({'action': 'leaveChange', 'id': widget.edit!['id'], 'edit': true, 'from': from, 'to': part == 'full' ? to : from, 'part': part, 'cause': cause, 'reason': why.text.trim()});
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      final files = await sendLeavePapers(context, widget.ask, papers, action: 'mySpecialFileUrl');
      await widget.ask({
        'action': 'mySpecialAsk', 'kind': widget.kind, 'cause': cause, 'reason': why.text.trim(), 'files': files,
        if (_isDay) ...{'day': from, 'in_time': tin, 'out_time': tout, 'out_next_day': next} else ...{'from': from, 'to': part == 'full' ? to : from, 'part': part},
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = e is ApiError ? e.message : _t('Something went wrong – please try again.', 'काहीतरी चुकले – पुन्हा प्रयत्न करा.');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget chip(String key, String text, bool on, VoidCallback tap) => GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : () => setState(tap),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(color: on ? fillOf(sk.blank) : fillOf(sk.card), borderRadius: BorderRadius.circular(14), border: Border.all(color: on ? C.brandInk : sk.line, width: on ? 1.4 : 1)),
            child: m.Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: on ? sk.ink : sk.muted)),
          ),
        );
    Widget box(String key, String text, IconData icon, VoidCallback tap) => GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : tap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(color: fillOf(sk.card), borderRadius: BorderRadius.circular(14), border: Border.all(color: sk.line)),
            child: Row(children: [Expanded(child: m.Text(text, style: TextStyle(fontSize: 16, color: sk.ink))), Icon(icon, size: 19, color: sk.faint)]),
          ),
        );
    Future<void> time(bool isIn) async {
      final v = await pickHm(context, title: isIn ? _t('IN time', 'IN ची वेळ') : _t('OUT time', 'OUT ची वेळ'), now: isIn ? tin : tout, start: isIn ? '09:00' : '18:00');
      if (v != null && mounted) setState(() => isIn ? tin = v : tout = v);
    }

    final causes = _isDay
        ? [('technical', _t('Technical failure', 'तांत्रिक अडचण')), ('unavoidable', _t('Unavoidable reason', 'अपरिहार्य कारण'))]
        : [('medical', _t('Medical', 'वैद्यकीय')), ('unavoidable', _t('Unavoidable emergency', 'अपरिहार्य कारण'))];
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: _isEdit ? 'Edit leave' : _isDay ? 'Late correction' : 'Emergency leave', mr: _isEdit ? 'रजा बदला' : _isDay ? 'उशिरा दुरुस्ती' : 'तातडीची रजा', height: 64),
      body: SingleChildScrollView(
        key: const Key('sp-page'),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 40 + MediaQuery.paddingOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          hrNote(
              _isEdit
                  ? _t('Change what is wrong. The approval starts again from the first step with the new details. Your documents and answers remain.', 'जे चुकले ते बदला. नव्या माहितीसह मंजुरी पहिल्या टप्प्यापासून पुन्हा सुरू होते. तुमचे कागद आणि उत्तरे तशीच राहतात.')
                  : _isDay
                  ? _t('Only for a technical failure or an unavoidable reason, with proof. HR gives a special approval.', 'फक्त तांत्रिक अडचण किंवा अपरिहार्य कारणासाठी, पुराव्यासह. HR विशेष मंजुरी देते.')
                  : _t('For a medical or unavoidable emergency, for today or a past date. HR gives special approval. Medical documents are visible only to them.', 'वैद्यकीय किंवा अपरिहार्य कारणासाठी – आज किंवा गेलेल्या दिवसासाठीही. HR विशेष मंजुरी देते. वैद्यकीय कागद फक्त HR पाहते.'),
              key: const Key('sp-note')),
          gap,
          hrField('Cause', 'कारणाचा प्रकार', Row(children: [for (final (i, c) in causes.indexed) Expanded(child: Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : 8), child: chip('sp-c-${c.$1}', c.$2, cause == c.$1, () => cause = c.$1)))])),
          gap,
          if (_isDay) ...[
            hrField('Day', 'दिवस', box('sp-from', _dmy(from), Icons.calendar_month_outlined, () => _pick(true))),
            gap,
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: hrField('IN', '', box('sp-in', tin.isEmpty ? _t('Select', 'निवडा') : hm12(tin), Icons.expand_more_rounded, () => time(true)))),
              const SizedBox(width: 10),
              Expanded(child: hrField('OUT', '', box('sp-out', tout.isEmpty ? _t('Select', 'निवडा') : hm12(tout), Icons.expand_more_rounded, () => time(false)))),
            ]),
            GestureDetector(
              key: const Key('sp-next'),
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => next = !next),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(children: [
                  Icon(next ? Icons.check_box_outlined : Icons.check_box_outline_blank_outlined, size: 22, color: next ? sk.accent : sk.faint),
                  const SizedBox(width: 8),
                  Expanded(child: m.Text(_t('OUT on the next day (night shift)', 'OUT दुसऱ्या दिवशी (रात्रपाळी)'), style: TextStyle(fontSize: 14, color: sk.muted))),
                ]),
              ),
            ),
          ] else ...[
            Row(children: [
              for (final (i, p) in [('full', _t('Full day', 'पूर्ण दिवस')), ('first', _t('First half', 'पहिला अर्धा')), ('second', _t('Second half', 'दुसरा अर्धा'))].indexed)
                Expanded(
                    child: Padding(
                        padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                        child: chip('sp-p-${p.$1}', p.$2, part == p.$1, () {
                          part = p.$1;
                          if (part != 'full') to = from;
                        }))),
            ]),
            gap,
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: hrField('From', 'पासून', box('sp-from', _dmy(from), Icons.calendar_month_outlined, () => _pick(true)))),
              if (part == 'full') ...[const SizedBox(width: 10), Expanded(child: hrField('To', 'पर्यंत', box('sp-to', _dmy(to), Icons.calendar_month_outlined, () => _pick(false))))],
            ]),
            gap,
          ],
          hrField('Reason', 'कारण', TextField(key: const Key('sp-why'), controller: why, maxLines: 4, minLines: 3, maxLength: 500, style: const TextStyle(fontSize: 16), decoration: hrInput(hint: _t('What happened', 'काय झाले')).copyWith(counterText: ''))),
          gap,
          if (!_isEdit) leavePaperBox(papers: papers, busy: busy, onAdd: _add, onRemove: (i) => setState(() => papers.removeAt(i)), needed: _isDay, special: true),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: m.Text(err, key: const Key('sp-err'), style: const TextStyle(color: C.red, fontSize: 14, height: 1.35))),
          gap,
          hrButton(_isEdit ? 'Save changes' : 'Send to HR', _isEdit ? 'बदल save करा' : 'HR कडे पाठवा', key: const Key('sp-send'), onTap: _send, busy: busy),
        ]),
      ),
    );
  }
}

/// One special request of his: what, its state, HR's words; "Take back" while it waits.
Widget specialCard(BuildContext context, HrAsk ask, Map q, VoidCallback changed) {
  final st = '${q['status']}', from = '${q['from'] ?? ''}', to = '${q['to'] ?? from}';
  final (word, tone) = switch (st) {
    'approved' => (_t('Approved', 'मंजूर'), 'a'),
    'refused' => (_t('Not approved', 'मंजूर नाही'), 'x'),
    'cancelled' => (_t('Withdrawn', 'मागे घेतली'), 's'),
    _ => (_t('Pending approval', 'प्रलंबित – मंजूर नाही'), 'w'),
  };
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: hrCard(key: Key('sp-${q['id']}'), [
      m.Text('${'${q['kind']}' == 'day' ? _t('Late correction', 'उशिरा दुरुस्ती') : _t('Emergency leave', 'तातडीची रजा')} · ${_dmy(from)}${to != from && to.isNotEmpty ? ' – ${_dmy(to)}' : ''}',
          style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
      const SizedBox(height: 4),
      m.Text('${q['reason'] ?? ''}', style: TextStyle(fontSize: 13, height: 1.35, color: sk.muted)),
      if (st != 'pending' && '${q['note'] ?? ''}'.isNotEmpty) m.Text('HR: ${q['note']}', style: TextStyle(fontSize: 13, height: 1.35, color: sk.muted)),
      // (3.270.0) the days given instead of the days asked
      if (GivenCard.of(q) && st != 'cancelled') GivenCard(given: q['given'], waiting: st == 'pending'),
      // (3.263.0 – "kona kade pending ahe te kahich samjena") whom it waits for, by name; the step of its Approval Workflow
      if (st == 'pending' && '${q['waits'] ?? ''}'.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: m.Text(
              '${_t('Pending with', 'यांच्याकडे प्रलंबित')}: ${'${q['waits']}'.replaceFirst('the HO HR', 'HO HR')}${q['flow'] is Map && ((q['flow'] as Map)['of'] as num? ?? 1) > 1 ? ' · ${_t('step', 'step')} ${((q['flow'] as Map)['step'] as num? ?? 0).toInt() + 1} / ${(q['flow'] as Map)['of']}' : ''}',
              key: Key('sp-waits-${q['id']}'),
              style: TextStyle(fontSize: 13, height: 1.35, fontWeight: FontWeight.w600, color: sk.ink)),
        ),
      const SizedBox(height: 8),
      Row(children: [
        Flexible(child: stateChip(word, tone)),
        const Spacer(),
        if (st == 'pending')
          TextButton(
            key: Key('sp-back-${q['id']}'),
            onPressed: () async {
              if (!await askYes(context)) return;
              try {
                await ask({'action': 'mySpecialCancel', 'id': q['id']});
                changed();
              } catch (e) {
                if (context.mounted) toast(context, errText(e), bad: true);
              }
            },
            child: m.Text(_t('Take back', 'मागे घ्या'), style: TextStyle(fontWeight: FontWeight.w600, color: sk.link)),
          ),
      ]),
    ]),
  );
}

Future<bool> askYes(BuildContext context) => ask(context, _t('Take back this request?', 'ही विनंती मागे घ्यायची?'), _t('It will not be decided any more.', 'त्यावर निर्णय होणार नाही.'), yes: _t('Take back', 'मागे घ्या'), no: _t('No', 'नको'));

/// A day without an approval (rcl-hr `ua`): what is recorded, till when he can still ask; null = nothing to say.
Widget? uaNote(Object? ua) {
  if (ua is! Map) return null;
  final st = '${ua['state']}', red = st == 'recorded';
  final text = switch (st) {
    'recorded' => _t('Unauthorised Absence – Actual ${ua['actual']}, Recorded ${ua['recorded']}', 'विनापरवानगी गैरहजेरी – प्रत्यक्ष ${ua['actual']}, नोंद ${ua['recorded']}'),
    'open' => _t('Not approved. Ask before ${ua['until']}, or it is recorded as an unauthorised absence.', 'मंजूर नाही. ${ua['until']} पूर्वी अर्ज करा, नाहीतर विनापरवानगी गैरहजेरी नोंदली जाईल.'),
    'waiting' => _t('A request for this day waits – nothing is recorded yet.', 'या दिवसाची विनंती प्रलंबित आहे – अजून नोंद नाही.'),
    'review' => _t('HR decides about this day.', 'या दिवसाबद्दल HR निर्णय घेईल.'),
    'excused' => _t('Not an unauthorised absence – excused by HR.', 'विनापरवानगी गैरहजेरी नाही – HR ने सूट दिली.'),
    _ => '',
  };
  if (text.isEmpty) return null;
  final tone = red ? C.bad : C.gold;
  return Container(
    key: const Key('att-ua'),
    width: double.infinity,
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: tone.withValues(alpha: sk.dark ? .18 : .09), borderRadius: BorderRadius.circular(13), border: Border.all(color: tone.withValues(alpha: .4))),
    child: m.Text(text, style: TextStyle(fontSize: 13, height: 1.35, fontWeight: FontWeight.w600, color: red ? (C.bad) : sk.ink)),
  );
}

/// THE POLICY – Marathi and English, as the HR office's settings of today say it.
class AttPolicyScreen extends StatefulWidget {
  const AttPolicyScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<AttPolicyScreen> createState() => _AttPolicyScreenState();
}

class _AttPolicyScreenState extends State<AttPolicyScreen> {
  List<Map>? list;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = await widget.ask({'action': 'attPolicyMine'});
      if (mounted) {
        setState(() {
          list = [for (final x in (j['policy'] as List? ?? const []).whereType<Map>()) x];
          err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> lines(Object? l, String lang, Color c) => [
          for (final x in ((l is Map ? l[lang] : null) as List? ?? const []))
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 7, right: 9), child: Container(width: 5, height: 5, decoration: const BoxDecoration(color: C.mark, shape: BoxShape.circle))),
                Expanded(child: m.Text('$x', style: TextStyle(fontSize: 14, height: 1.42, color: c))),
              ]),
            ),
        ];
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Leave & attendance policy', mr: 'रजा व हजेरी नियम', height: 64),
      body: list == null && err.isEmpty
          ? const SkeletonList(tiles: 0, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('policy-page'), padding: EdgeInsets.fromLTRB(16, 12, 16, 40 + MediaQuery.paddingOf(context).bottom), children: [
                if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('policy-err')),
                for (final p in list ?? const <Map>[])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: hrCard(key: Key('policy-${p['key']}'), [
                      m.Text('${(p['title'] as Map?)?['mr'] ?? ''}', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                      m.Text('${(p['title'] as Map?)?['en'] ?? ''}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
                      if ('${p['from'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: stateChip('${_dmy('${p['from']}')} पासून · From', 'w')),
                      ...lines(p['lines'], 'mr', sk.ink),
                      const SizedBox(height: 8),
                      Divider(height: 1, color: sk.line),
                      ...lines(p['lines'], 'en', sk.muted),
                    ]),
                  ),
              ]),
            ),
    );
  }
}
