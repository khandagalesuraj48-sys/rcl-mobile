/* (3.258.0 – his words of 26-12-2026: "advance baddal loan policy read kr loan amount salary tun deduct hoil"; his picture 10, final) ADVANCE & LOAN. Salary › Advance & loan.
 *   MyLoansScreen – what is still to pay on top (how many are cut, the next one); Salary advance and Loan – open, or locked with why; his requests.
 *   LoanAskScreen – how much he may ask, the amount, what for, the instalments, what is cut from each month's salary, his papers.
 *   LoanOneScreen – one request: its facts, step by step with names, the money, a question and his answer, "Take it back". Opened by a person of its steps (Approvals): the checks of the company's rules and the
 *                   months instead – to look; the decision stands on the card in Approvals.
 * rcl-hr lib/act_loan.js: myLoans · loanAsk · myLoanCancel · myLoanFileUrl · loanOpen · loanFileLink. Every number and every "why" is the server's; nothing of it is kept on the phone. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';

import '../core/ds.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart' show popDialog;
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'leave.dart' show LeavePaper, leaveHero, leavePaperBox, pickLeavePaper, sendLeavePapers, stepLabel;
import 'my_assets.dart' show rupees;
import 'my_docs.dart' show FileViewer, ViewFile;
import 'req_talk.dart' show AnswerBox, TalkView, askOf, talkOf;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(Object? v) {
  final d = '${v ?? ''}';
  return d.length >= 10 ? '${d.substring(8, 10)}-${d.substring(5, 7)}-${d.substring(0, 4)}' : d;
}

/// a moment of the server → the day in India
String _day(Object? iso) {
  final t = DateTime.tryParse('${iso ?? ''}');
  return t == null ? '' : _dmy(t.toUtc().add(const Duration(minutes: 330)).toIso8601String());
}

num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;

/// the server's words { en, mr, hi } in his language
String _words(Object? w) {
  if (w is! Map) return '';
  final own = '${w[Lang.i.code] ?? ''}';
  return own.isNotEmpty ? own : '${w['en'] ?? ''}';
}

const _en = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _mr = ['जानेवारी', 'फेब्रुवारी', 'मार्च', 'एप्रिल', 'मे', 'जून', 'जुलै', 'ऑगस्ट', 'सप्टेंबर', 'ऑक्टोबर', 'नोव्हेंबर', 'डिसेंबर'];
int _mi(Object? month) => (int.tryParse('${month ?? ''}'.length >= 7 ? '$month'.substring(5, 7) : '') ?? 1).clamp(1, 12) - 1;
String _short(Object? month) => '${_t(_en[_mi(month)].substring(0, 3), _mr[_mi(month)])} ${'$month'.length >= 4 ? '$month'.substring(2, 4) : ''}';

String _purpose(Map q) => switch ('${q['purpose'] ?? ''}') {
      'education' => _t('Education', 'शिक्षण'),
      'marriage' => _t('Marriage', 'लग्न'),
      'home' => _t('Own home', 'स्वतःचे घर'),
      'medical' => _t('Medical', 'उपचार'),
      _ => '${q['purpose_text'] ?? ''}',
    };
String _what(Object? kind) => '$kind' == 'loan' ? 'Loan' : _t('Advance', 'Advance');
String _inst(num n) => _t('${n.toInt()} ${n == 1 ? 'instalment' : 'instalments'}', '${n.toInt()} हप्ते');

/// Waiting · Approved · Paid · Repaid · Refused · Taken back
Widget _chip(Map q, {bool repaid = false, Key? key}) {
  final (String text, Color bg, Color ink) = switch ('${q['status']}') {
    'approved' => (_t('Approved', 'मंजूर'), const Color(0xFFDDE3F3), const Color(0xFF101D42)),
    'paid' => repaid ? (_t('Repaid', 'फेडले'), const Color(0xFFDDE3F3), const Color(0xFF101D42)) : (_t('Money paid', 'पैसे दिले'), const Color(0xFFDCE7FD), const Color(0xFF1B4DB3)),
    'refused' => (_t('Rejected', 'नाकारले'), const Color(0xFFFDE2E0), const Color(0xFFA3211A)),
    'cancelled' => (_t('Closed', 'बंद'), const Color(0xFFEEF1F7), const Color(0xFF3A4356)),
    _ => askOf(q) != null ? (_t('Answer needed', 'उत्तर द्या'), const Color(0xFFFDE2E0), const Color(0xFFA3211A)) : (_t('Waiting', 'थांबले आहे'), const Color(0xFFFFF0CC), const Color(0xFF7A5200)),
  };
  return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: sk.dark ? ink.withValues(alpha: .28) : bg, borderRadius: BorderRadius.circular(99)),
      child: m.Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sk.dark ? Color.lerp(ink, Colors.white, .6) : ink)));
}

/// a running one – how much is left, how many are cut, the next cut (navy, as his salary's card)
Widget loanHero(Map a, {Key? key, VoidCallback? onTap}) {
  final left = _n(a['left']), amount = _n(a['amount']), next = a['next'] as Map?, on = '${a['status']}' == 'active';
  final hero = leaveHero(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      // a narrow phone / big letters: the count goes under the name
      Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
        m.Text(on ? ('${a['kind']}' == 'loan' ? _t('Loan balance to repay', 'तुमचे loan, अजून फेडायचे') : _t('Advance balance to repay', 'तुमचा advance, अजून फेडायचा')) : _t('Fully repaid', 'पूर्ण फेडले'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EA))),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(color: const Color(0x2EFFFFFF), borderRadius: BorderRadius.circular(99)),
            child: m.Text(_t('${a['paid'] ?? 0} of ${a['of'] ?? 0} paid', '${a['of'] ?? 0} पैकी ${a['paid'] ?? 0} फेडले'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white))),
      ]),
      const SizedBox(height: 4),
      Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: m.Text(rupees(on ? left : amount), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFFF2CC62))))),
      const SizedBox(height: 12),
      ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: amount > 0 ? ((amount - left) / amount).clamp(0.0, 1.0).toDouble() : 0, minHeight: 8, backgroundColor: const Color(0x33FFFFFF), color: const Color(0xFFF2CC62))),
      if (on && next != null) ...[
        const SizedBox(height: 12),
        m.Text(_t('Next ${rupees(_n(next['amount']))} from ${_en[_mi(next['month'])]}\'s salary', 'पुढचे ${rupees(_n(next['amount']))} ${_mr[_mi(next['month'])]}च्या पगारातून'), style: const TextStyle(fontSize: 14, color: Color(0xFFDDE5F6))),
      ],
      if (a['late'] is Map) ...[
        const SizedBox(height: 6),
        m.Text(_t('Late: ${rupees(_n((a['late'] as Map)['amount']))} should have been paid by now', 'उशीर: ${rupees(_n((a['late'] as Map)['amount']))} आत्तापर्यंत फेडायला हवे होते'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFFFFB4A9))),
      ],
    ]),
  );
  return onTap == null ? KeyedSubtree(key: key, child: hero) : GestureDetector(key: key, onTap: onTap, child: hero);
}

class MyLoansScreen extends StatefulWidget {
  const MyLoansScreen({super.key, required this.ask, this.openId = ''});
  final HrAsk ask;

  /// opened from its notification: this request opens
  final String openId;
  @override
  State<MyLoansScreen> createState() => _MyLoansScreenState();
}

class _MyLoansScreenState extends State<MyLoansScreen> {
  Map<String, dynamic>? j;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load().then((_) {
      final id = int.tryParse(widget.openId);
      if (mounted && id != null && _list('rows').any((q) => q['id'] == id)) _open(id);
    });
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'myLoans'});
      if (mounted) {
        setState(() {
          j = r;
          err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  List<Map> _list(String k) => (j?[k] as List? ?? const []).whereType<Map>().toList();

  Future<void> _open(Object? id) async {
    await Navigator.of(context).push(hrRoute<void>(LoanOneScreen(ask: widget.ask, id: id)));
    if (mounted) _load();
  }

  Future<void> _apply(String kind, Map may) async {
    final r = await Navigator.of(context).push(hrRoute<Map<String, dynamic>>(LoanAskScreen(ask: widget.ask, kind: kind, may: may)));
    if (!mounted || r == null) return;
    setState(() => j = r);
    donePop(context, _t('Sent', 'पाठवले'), detail: _t('You can see here with whom it is pending.', 'ती कोणाकडे आहे ते इथे दिसेल.'));
  }

  // Salary advance / Loan – open (›), or locked with why
  Widget _kind(String kind, String en, String mr, String sub, String subMr, IconData icon, Color bg, Color ink) {
    final may = ((j?['may'] as Map?)?[kind] as Map?) ?? const {}, ok = may['ok'] == true, why = _words(may['why']);
    final card = Ink(
      decoration: sk.box(),
      padding: const EdgeInsets.all(15),
      child: Row(children: [
        Container(width: 46, height: 46, decoration: BoxDecoration(color: ok ? (sk.dark ? Color.alphaBlend(bg.withValues(alpha: .16), sk.card) : bg) : sk.blank, borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 25, color: ok ? (sk.dark ? Color.lerp(ink, Colors.white, .55) : ink) : sk.faint)),
        const SizedBox(width: 13),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(en, mr: mr, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: ok ? sk.ink : sk.muted)),
          m.Text(ok ? _t(sub, subMr) : why, key: Key('ln-why-$kind'), style: TextStyle(fontSize: 14, height: 1.35, color: sk.muted)),
        ])),
        const SizedBox(width: 8),
        Icon(ok ? Icons.chevron_right_rounded : Icons.lock_outline_rounded, color: sk.faint, size: ok ? 26 : 22, semanticLabel: ok ? null : _t('Not open', 'बंद')),
      ]),
    );
    return Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: Material(color: Colors.transparent, child: ok ? InkWell(key: Key('ln-$kind'), borderRadius: BorderRadius.circular(18), onTap: () => _apply(kind, may), child: card) : card));
  }

  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), rows = _list('rows'), running = _list('running'), over = {for (final a in _list('done')) a['id']};
    // one that runs without a request in the app (given by hand): its card opens nothing
    Object? reqOf(Map a) => rows.where((q) => q['advance_id'] != null && q['advance_id'] == a['id']).firstOrNull?['id'];
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Advance & loan', mr: 'Advance आणि loan', height: 64),
      body: j == null && err.isEmpty
          ? const SkeletonList(tiles: 1, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(key: const Key('ln-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, 8, pad, 28), children: [
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('ln-err')),
                    if (j != null && j!['ready'] != true) hrCard([Text('Advance and loan are not open in the app yet.', mr: 'Advance आणि loan अजून app मध्ये सुरू नाही.', key: const Key('ln-notready'), style: TextStyle(fontSize: 15, color: sk.ink))]),
                    for (final a in running) Padding(padding: const EdgeInsets.only(bottom: DS.s4), child: loanHero(a, key: Key('ln-run-${a['kind']}'), onTap: reqOf(a) == null ? null : () => _open(reqOf(a)))),
                    if (j?['ready'] == true) ...[
                      _kind('advance', 'Salary advance', 'पगार advance', 'A small amount, cut from the next salaries', 'थोडी रक्कम, पुढच्या पगारातून कापली जाते', Icons.payments_outlined, const Color(0xFFDDE3F3), const Color(0xFF13214A)),
                      _kind('loan', 'Loan', 'Loan', 'Cut from your salary every month. No interest.', 'दर महिन्याच्या पगारातून कापले जाते. व्याज नाही.', Icons.savings_outlined, const Color(0xFFE0E9FC), const Color(0xFF1F55C4)),
                    ],
                    if (rows.isNotEmpty) ...[
                      const SizedBox(height: DS.s2),
                      hrTitle('My requests', 'माझ्या requests'),
                      for (final q in rows)
                        Padding(
                          padding: const EdgeInsets.only(bottom: DS.s3),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: Key('ln-req-${q['id']}'),
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _open(q['id']),
                              child: Ink(
                                decoration: sk.box(),
                                padding: const EdgeInsets.all(15),
                                child: Row(children: [
                                  Expanded(
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    m.Text('${_what(q['kind'])} ${rupees(_n(q['amount']))}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: sk.ink)),
                                    m.Text('${_inst(_n(q['months']))} • ${_day(q['at'])}', style: TextStyle(fontSize: 14, color: sk.muted)),
                                  ])),
                                  const SizedBox(width: 8),
                                  _chip(q, repaid: over.contains(q['advance_id']), key: Key('ln-st-${q['id']}')),
                                ]),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ]),
                ),
              ),
            ),
    );
  }
}

/// APPLY – for a loan or a salary advance; [may]: the server's limits. Closed with myLoans' answer when it was sent.
class LoanAskScreen extends StatefulWidget {
  const LoanAskScreen({super.key, required this.ask, required this.kind, required this.may});
  final HrAsk ask;
  final String kind;
  final Map may;
  @override
  State<LoanAskScreen> createState() => _LoanAskScreenState();
}

/// the instalments offered: all of them up to four; more – four, evenly (6 · 8 · 10 · 12)
List<int> loanSteps(int min, int max) {
  if (max - min < 4) return [for (var i = min; i <= max; i++) i];
  final step = ((max - min) / 3).ceil(), out = <int>[for (var i = min; i < max; i += step) i];
  return [...out, max];
}

class _LoanAskScreenState extends State<LoanAskScreen> {
  final amount = TextEditingController(), why = TextEditingController();
  final papers = <LeavePaper>[];
  String purpose = '', err = '';
  bool busy = false;
  late final List<int> steps = loanSteps(_n(widget.may['min_months']).toInt(), _n(widget.may['max_months']).toInt());
  late int months = steps.last;

  bool get loan => widget.kind == 'loan';
  int get _rs => int.tryParse(amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  int get _each => _rs <= 0 ? 0 : (_rs / months).ceil();
  List<Map> get _for => (widget.may['purposes'] as List? ?? const []).whereType<Map>().toList();

  @override
  void dispose() {
    amount.dispose();
    why.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    try {
      final p = await pickLeavePaper(context);
      if (p != null && mounted) setState(() => papers.add(p));
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _send() async {
    final max = _n(widget.may['max']);
    final bad = _rs <= 0
        ? _t('Please enter the amount.', 'रक्कम लिहा.')
        : _rs > max
            ? _t('Amount: at most ${rupees(max)}.', 'रक्कम: जास्तीत जास्त ${rupees(max)}.')
            : loan && _for.isNotEmpty && purpose.isEmpty
                ? _t('Please select the purpose.', 'कशासाठी ते निवडा.')
                : !loan && why.text.trim().length < 3
                    ? _t('Please enter why you need it.', 'कशासाठी हवे ते लिहा.')
                    : '';
    setState(() {
      err = bad;
      busy = bad.isEmpty;
    });
    if (bad.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    try {
      final files = papers.isEmpty ? const <Map<String, dynamic>>[] : await sendLeavePapers(context, widget.ask, papers, action: 'myLoanFileUrl');
      final r = await widget.ask({'action': 'loanAsk', 'kind': widget.kind, 'amount': _rs, 'months': months, 'purpose': purpose, 'reason': why.text.trim(), 'files': files});
      if (mounted) Navigator.of(context).pop(r);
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
    final pad = DS.page(MediaQuery.sizeOf(context).width), max = _n(widget.may['max']), gross = _n(widget.may['gross']), times = _n(widget.may['times']), pct = _n(widget.may['pct']);
    String num0(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';
    final (green, greenBg) = sk.tint(const Color(0xFF101D42), const Color(0xFFEAF0FF));
    final (gold, goldBg) = sk.tint(const Color(0xFF6B4A00), const Color(0xFFFFF5DC));
    Widget box(String text, bool on, VoidCallback tap, {required Key key, bool wide = false}) => Material(
          color: Colors.transparent,
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(wide ? 99 : 14),
            onTap: busy ? null : tap,
            child: Ink(
              height: wide ? 44 : 52,
              padding: EdgeInsets.symmetric(horizontal: wide ? 18 : 4),
              decoration: BoxDecoration(color: on ? (sk.dark ? const Color(0xFFF2CC62) : const Color(0xFF10203F)) : sk.card, borderRadius: BorderRadius.circular(wide ? 99 : 14), border: Border.all(color: on ? Colors.transparent : sk.line)),
              child: Center(widthFactor: 1, child: m.Text(text, style: TextStyle(fontSize: wide ? 14.5 : 17, fontWeight: FontWeight.w700, color: on ? (sk.dark ? Sk.goldInk : (wide ? Colors.white : const Color(0xFFF2CC62))) : sk.ink))),
            ),
          ),
        );
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: loan ? 'Apply for a loan' : 'Ask for an advance', mr: loan ? 'Loan साठी अर्ज' : 'Advance साठी अर्ज', height: 64),
      // what is wrong stands just above Send – seen wherever the page is scrolled
      bottomNavigationBar: SafeArea(
          child: Padding(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: InfoLine(err, bad: true, help: false, key: const Key('ln-form-err'))),
                hrButton('Send', 'पाठवा', key: const Key('ln-send'), busy: busy, onTap: _send),
              ]))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(key: const Key('ln-form'), padding: EdgeInsets.fromLTRB(pad, 8, pad, 24), children: [
            Container(
              key: const Key('ln-may'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: greenBg, borderRadius: BorderRadius.circular(18), border: Border.all(color: sk.dark ? Colors.transparent : const Color(0xFFC4CDE5))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                m.Text(_t('You may ask up to ${rupees(max)}', 'तुम्ही ${rupees(max)} पर्यंत मागू शकता'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: green)),
                m.Text(
                    loan
                        ? _t('${num0(times)} times your gross salary of ${rupees(gross)}. No interest.', 'तुमच्या ${rupees(gross)} gross पगाराच्या ${num0(times)} पट. व्याज नाही.')
                        : _t('${num0(pct)} % of your gross salary of ${rupees(gross)}. No interest.', 'तुमच्या ${rupees(gross)} gross पगाराच्या ${num0(pct)} %. व्याज नाही.'),
                    style: TextStyle(fontSize: 14, height: 1.4, color: green)),
              ]),
            ),
            const SizedBox(height: DS.s4),
            hrField(
                'Amount',
                'रक्कम',
                TextField(
                  key: const Key('ln-amount'),
                  controller: amount,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8), const _Rupees()],
                  onChanged: (_) => setState(() => err = ''),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: sk.ink),
                  decoration: hrInput(hint: '₹ 0'),
                )),
            if (loan && _for.isNotEmpty) ...[
              const SizedBox(height: DS.s4),
              hrField(
                  'For',
                  'कशासाठी',
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final p in _for) box(_words(p['n']), purpose == '${p['k']}', () => setState(() => purpose = '${p['k']}'), key: Key('ln-for-${p['k']}'), wide: true),
                  ])),
            ],
            const SizedBox(height: DS.s4),
            hrField(
                'Instalments',
                'हप्ते',
                Row(children: [
                  for (final (i, n) in steps.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: box('$n', months == n, () => setState(() => months = n), key: Key('ln-m-$n')))],
                ])),
            const SizedBox(height: DS.s4),
            Container(
              key: const Key('ln-each'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: goldBg, borderRadius: BorderRadius.circular(18), border: Border.all(color: sk.dark ? Colors.transparent : const Color(0xFFF0D691))),
              child: Row(children: [
                Expanded(child: Text('Cut from each month\'s salary', mr: 'दर महिन्याच्या पगारातून', style: TextStyle(fontSize: 14, color: gold))),
                const SizedBox(width: 10),
                m.Text(rupees(_each), style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: sk.ink)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: m.Text(
                  [
                    if ('${widget.may['first'] ?? ''}'.isNotEmpty) _t('First from ${_en[_mi(widget.may['first'])]}\'s salary, if the money comes this month.', 'पैसे याच महिन्यात मिळाले तर पहिला हप्ता ${_mr[_mi(widget.may['first'])]}च्या पगारातून.'),
                    if (widget.may['cheque'] == true) _t('A signed security cheque is required before payment. It is returned after the last instalment.', 'पैशांआधी सही केलेला security cheque द्यावा लागतो; शेवटच्या हप्त्यानंतर तो परत मिळतो.'),
                  ].join(' '),
                  key: const Key('ln-first'),
                  style: TextStyle(fontSize: 13, height: 1.4, color: sk.muted)),
            ),
            if (!loan) ...[
              const SizedBox(height: DS.s4),
              hrField('Why you need it', 'कशासाठी हवे', TextField(key: const Key('ln-why'), controller: why, enabled: !busy, minLines: 2, maxLines: 5, maxLength: 300, onChanged: (_) => setState(() => err = ''), decoration: hrInput())),
            ],
            const SizedBox(height: DS.s4),
            _papers(),
          ]),
        ),
      ),
    );
  }

  // the leave form's own paper box – here never "needed"
  Widget _papers() => leavePaperBox(papers: papers, busy: busy, needed: false, special: true, onAdd: _add, onRemove: (i) => setState(() => papers.removeAt(i)));
}

/// "60000" → "₹ 60,000" while he types
class _Rupees extends TextInputFormatter {
  const _Rupees();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue a, TextEditingValue b) {
    final n = int.tryParse(b.text), s = n == null || n == 0 ? '' : rupees(n);
    return TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
  }
}

/// ONE REQUEST – his own; or, for a person of its steps / the HO HR (from Approvals), to look: the checks and the months.
class LoanOneScreen extends StatefulWidget {
  const LoanOneScreen({super.key, required this.ask, required this.id});
  final HrAsk ask;
  final Object? id;
  @override
  State<LoanOneScreen> createState() => _LoanOneScreenState();
}

class _LoanOneScreenState extends State<LoanOneScreen> {
  Map<String, dynamic>? o;
  String err = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'loanOpen', 'id': widget.id});
      if (mounted) {
        setState(() {
          o = r;
          err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  List<Map> _l(Object? v) => (v as List? ?? const []).whereType<Map>().toList();

  Future<void> _take() async {
    final yes = await popDialog<bool>(
      context: context,
      builder: (_) => HrLook(child: Builder(
        builder: (c) => AlertDialog(
          title: Text('Take it back?', mr: 'परत घ्यायची?'),
          content: Text('The request is closed. You can apply again later.', mr: 'ही request बंद होईल. नंतर पुन्हा मागता येईल.', style: const TextStyle(fontSize: 15, height: 1.4)),
          actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text('No', mr: 'नको')), FilledButton(key: const Key('ln-take-yes'), onPressed: () => Navigator.pop(c, true), child: Text('Take it back', mr: 'परत घ्या'))],
        ),
      )),
    );
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.ask({'action': 'myLoanCancel', 'id': widget.id});
      await _load();
      if (mounted) toast(context, _t('Withdrawn.', 'परत घेतली.'));
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  void _view(List<Map> l) => Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => FileViewer(title: _t('Documents', 'कागद'), files: [
            for (final (i, f) in l.indexed)
              ViewFile(name: '${f['name'] ?? ''}'.isEmpty ? _t('Attachment ${i + 1}', 'कागद ${i + 1}') : '${f['name']}', mime: '${f['mime'] ?? ''}', sub: '', link: () async => '${(await widget.ask({'action': 'loanFileLink', 'id': widget.id, 'file': f['id']}))['url']}'),
          ])));

  Widget _fact(String en, String mr, String v) => v.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(en, mr: mr, style: TextStyle(fontSize: 14.5, color: sk.muted))),
            const SizedBox(width: 12),
            Flexible(flex: 2, child: m.Text(v, textAlign: TextAlign.end, style: TextStyle(fontSize: 14.5, height: 1.3, fontWeight: FontWeight.w700, color: sk.ink))),
          ]),
        );

  // one step of the road: done (✓ green) · now (gold) · still to come (grey) · no (red)
  Widget _step(String title, String sub, String state, {bool last = false, Key? key}) {
    final (Color bg, Color ink, IconData icon) = switch (state) {
      'done' => (const Color(0xFF182B60), Colors.white, Icons.check_rounded),
      'now' => (sk.dark ? const Color(0x55DDAD40) : const Color(0xFFFFF0CC), sk.dark ? const Color(0xFFF3D98F) : const Color(0xFF7A5200), Icons.hourglass_bottom_rounded),
      'no' => (sk.dark ? const Color(0x66C22A1B) : const Color(0xFFFDE2E0), sk.dark ? const Color(0xFFFFB4A9) : const Color(0xFFA3211A), Icons.close_rounded),
      _ => (sk.blank, sk.faint, Icons.schedule_rounded),
    };
    return IntrinsicHeight(
      key: key,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(width: 30, height: 30, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, size: 17, color: ink)),
          if (!last) Expanded(child: Container(width: 2, constraints: const BoxConstraints(minHeight: 14), color: sk.line)),
        ]),
        const SizedBox(width: 13),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 3, bottom: last ? 2 : 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink)),
              if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: 14, height: 1.35, color: sk.muted)),
            ]),
          ),
        ),
      ]),
    );
  }

  List<Widget> _road(Map q, bool own) {
    final chain = _l((q['flow'] as Map?)?['chain']), hist = _l(q['history']), st = '${q['status']}', no = q['refused'] as Map?;
    // the steps already decided carry their day and their note
    Map? told(Map c) => hist.where((h) => '${h['name']}' == '${c['name']}').lastOrNull;
    String sub(Map c) {
      final h = told(c), who = '${c['name'] ?? ''}';
      if (c['done'] == true) return [who, h == null ? _t('approved', 'मंजूर') : '${_t('approved', 'मंजूर')} ${_day(h['at'])}', if ('${h?['note'] ?? ''}'.isNotEmpty) '${h!['note']}'].join(' • ');
      if (c['here'] == true && st == 'pending') return _t('With $who now', 'आता $who यांच्याकडे');
      return who;
    }

    final paid = st == 'paid', refused = st == 'refused', gone = st == 'cancelled';
    return [
      _step(_t('Sent', 'पाठवली'), '${own ? _t('You', 'तुम्ही') : '${(q['emp'] as Map?)?['name'] ?? ''}'} • ${_day(q['at'])}', 'done'),
      for (final (i, c) in chain.indexed)
        if (!(refused && c['done'] != true)) _step(stepLabel(c), sub(c), c['done'] == true ? 'done' : c['here'] == true && st == 'pending' ? 'now' : 'todo', key: Key('ln-step-$i')),
      if (refused) _step(_t('Rejected', 'नाकारले'), [if (no != null) ...['${no['name'] ?? ''} ${_day(no['at'])}', '${no['note'] ?? ''}']].where((x) => x.trim().isNotEmpty).join(' • '), 'no', last: true, key: const Key('ln-refused')),
      if (gone) _step(_t('Closed: withdrawn or rejected', 'बंद – परत घेतली किंवा दिले नाही'), '', 'no', last: true),
      if (!refused && !gone)
        _step(_t('Money paid', 'पैसे दिले'), paid ? _dmy(q['paid_on']) : st == 'approved' ? _t('Payment by Head Office', 'आता Head Office पैसे देईल') : '', paid ? 'done' : st == 'approved' ? 'now' : 'todo', last: true, key: const Key('ln-paid')),
    ];
  }

  // to look, for who decides: the rules of the company, one a line
  Widget _check(Map c) {
    final ok = c['ok'] == true;
    return Padding(
      key: Key('ln-c-${c['k']}'),
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 26, height: 26, decoration: BoxDecoration(color: ok ? const Color(0xFF182B60) : const Color(0xFFB97A00), shape: BoxShape.circle), child: Icon(ok ? Icons.check_rounded : Icons.priority_high_rounded, size: 16, color: Colors.white)),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          m.Text('${c['t']}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
          m.Text('${c['d']}', style: TextStyle(fontSize: 13.5, height: 1.35, color: sk.muted)),
        ])),
      ]),
    );
  }

  Widget _months(List<({String month, num amount, bool cut})> l) => LayoutBuilder(
        builder: (_, b) {
          final n = b.maxWidth >= 520 ? 6 : b.maxWidth >= 300 ? 4 : 3, w = (b.maxWidth - 8 * (n - 1)) / n - .01;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (final x in l)
              Container(
                width: w,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: BoxDecoration(color: x.cut ? (sk.dark ? const Color(0x33294697) : const Color(0xFFE4E8F4)) : sk.blank, borderRadius: BorderRadius.circular(11)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FittedBox(fit: BoxFit.scaleDown, child: m.Text('${x.cut ? '✓ ' : ''}${_short(x.month)}', style: TextStyle(fontSize: 12.5, color: sk.muted))),
                  FittedBox(fit: BoxFit.scaleDown, child: m.Text(rupees(x.amount), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink))),
                ]),
              ),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), q = o, own = '${q?['as']}' == 'own', can = (q?['can'] as Map?) ?? const {}, stand = q?['stand'] as Map?, files = _l(q?['files']), checks = _l(q?['checks']), ask = q == null ? null : askOf(q), talk = q == null ? const <Map>[] : talkOf(q);
    final title = q == null ? 'Advance & loan' : '${_what(q['kind'])} ${rupees(_n(q['amount']))}', was = q?['asked'] as Map?;
    final months = <({String month, num amount, bool cut})>[
      for (final x in _l(stand?['cuts'])) (month: '${x['month']}', amount: _n(x['amount']), cut: true),
      for (final x in _l(stand?['plan'] ?? q?['plan'])) (month: '${x['month']}', amount: _n(x['amount']), cut: false),
    ];
    final live = !const ['refused', 'cancelled'].contains('${q?['status']}');
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: title, mr: title, height: 64),
      bottomNavigationBar: own && can['cancel'] == true
          ? SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                      key: const Key('ln-take'),
                      style: OutlinedButton.styleFrom(backgroundColor: sk.card, side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: busy ? null : _take,
                      child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4)) : Text('Take it back', mr: 'परत घ्या', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink))),
                ),
              ),
            )
          : null,
      body: q == null && err.isEmpty
          ? const SkeletonList(tiles: 0, rows: 5)
          : RefreshIndicator(
              onRefresh: _load,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(key: const Key('ln-one'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, 8, pad, 24), children: [
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('ln-one-err')),
                    if (q != null) ...[
                      // his to answer: first
                      if (talk.isNotEmpty) ...[
                        hrCard(key: const Key('ln-talk'), [
                          TalkView(talk: talk, ask: ask, mine: own),
                          if (own && ask != null) AnswerBox(ask: widget.ask, kind: '${q['kind']}', id: q['id'], asker: '${ask['name'] ?? ''}', onSent: (_) => _load()),
                        ]),
                        const SizedBox(height: DS.s4),
                      ],
                      if (stand != null) ...[loanHero(stand, key: const Key('ln-hero')), const SizedBox(height: DS.s4)],
                      hrCard(padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), [
                        if (!own) _fact('Employee', 'कर्मचारी', ['${(q['emp'] as Map?)?['name'] ?? ''}', '${(q['emp'] as Map?)?['code'] ?? ''}'].where((x) => x.isNotEmpty).join(' · ')),
                        _fact('For', 'कशासाठी', _purpose(q)),
                        _fact('Why', 'कारण', '${q['reason'] ?? ''}'),
                        _fact('Instalments', 'हप्ते', _t('${q['months']} of ${rupees(_n(q['monthly']))}', '${rupees(_n(q['monthly']))} चे ${q['months']}')),
                        if (was != null) _fact('You asked', 'तुम्ही मागितले', _t('${rupees(_n(was['amount']))} in ${was['months']}', '${rupees(_n(was['amount']))}, ${was['months']} हप्ते')),
                        if (was != null) _fact('Changed by', 'कोणी बदलले', [for (final c in _l(q['changes']).reversed.take(1)) '${c['name'] ?? ''}: ${c['why'] ?? ''}'].join()),
                        _fact('Sent on', 'कधी पाठवली', _day(q['at'])),
                        if (stand != null) _fact('Given on', 'कधी दिले', _dmy(stand['given_on'])),
                      ]),
                      if (files.isNotEmpty) ...[
                        const SizedBox(height: DS.s4),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: const Key('ln-papers'),
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _view(files),
                            child: Ink(
                              decoration: sk.box(),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              child: Row(children: [Icon(Icons.attach_file_rounded, size: 20, color: sk.muted), const SizedBox(width: 10), Expanded(child: m.Text(_t('Attachments (${files.length})', 'कागद (${files.length})'), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink))), Icon(Icons.chevron_right_rounded, color: sk.faint)]),
                            ),
                          ),
                        ),
                      ],
                      if (checks.isNotEmpty && live && stand == null) ...[const SizedBox(height: DS.s4), hrCard(key: const Key('ln-checks'), [hrTitle('The company\'s rules', 'कंपनीचे नियम'), for (final c in checks) _check(c)])],
                      if (months.isNotEmpty && live && (!own || stand != null)) ...[
                        const SizedBox(height: DS.s4),
                        hrCard(key: const Key('ln-months'), [hrTitle(own ? 'Month by month' : 'How it is cut from his salary', own ? 'महिन्यानुसार' : 'पगारातून असे कापले जाईल'), _months(months), const SizedBox(height: 4)]),
                      ],
                      const SizedBox(height: DS.s4),
                      hrCard([hrTitle('Step by step', 'एकेक step'), ..._road(q, own)]),
                    ],
                  ]),
                ),
              ),
            ),
    );
  }
}
