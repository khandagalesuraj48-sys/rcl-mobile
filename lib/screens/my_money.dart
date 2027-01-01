/* (3.275.0, rcl-hr step 57 – his brief of 01-01-2027 "Complete Salary Adjustment, Arrears, Loan & Advance Management System"; his approved pictures) WHAT HR ENTERED FOR HIS SALARY. Salary › Salary changes.
 *   MyMoneyScreen  – first what waits for HIS OWN yes (a loan / an advance HR entered, a change that cuts more a month): an OTP to his own number, or "I do not agree";
 *                    then every adjustment (taken / given) – why, where it stands, "I have seen it", "This is not right" and HR's answer; then his money in one list.
 *   MoneyOneScreen – one of them for the person whose step it is (Approvals): what it is, before → after, its papers – to look; the decision stands on the card.
 * rcl-hr lib/act_adjust.js: myMoney · moneyOtp · moneySign · moneyNo · myMoneySay · adjOpen · recOpen · moneyFile. Every number is the server's; nothing of it is kept on the phone. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';

import '../core/api.dart' show ApiError;
import '../core/ds.dart';
import '../core/sms_code.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/tokens.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'my_assets.dart' show rupees;
import 'my_docs.dart' show FileViewer, ViewFile;

String _t(String en, String mr) => Lang.i.pair(en, mr);
num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
List<Map> _l(Object? v) => (v as List? ?? const []).whereType<Map>().toList();
String _dmy(Object? v) {
  final d = '${v ?? ''}';
  return d.length >= 10 ? '${d.substring(8, 10)}-${d.substring(5, 7)}-${d.substring(0, 4)}' : d;
}

String _day(Object? iso) {
  final t = DateTime.tryParse('${iso ?? ''}');
  return t == null ? '' : _dmy(t.toUtc().add(const Duration(minutes: 330)).toIso8601String());
}

const _en = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _mr = ['जानेवारी', 'फेब्रुवारी', 'मार्च', 'एप्रिल', 'मे', 'जून', 'जुलै', 'ऑगस्ट', 'सप्टेंबर', 'ऑक्टोबर', 'नोव्हेंबर', 'डिसेंबर'];
String _month(Object? v) {
  final s = '${v ?? ''}';
  if (s.length < 7) return s;
  final i = (int.tryParse(s.substring(5, 7)) ?? 1).clamp(1, 12) - 1;
  return '${_t(_en[i], _mr[i])} ${s.substring(0, 4)}';
}

String _kind(Map a) => switch ('${a['kind']}') {
      'ded_days' => _t('Days deducted', 'दिवस कापले'),
      'ded_amount' => _t('Amount deducted', 'रक्कम कापली'),
      'arr_days' => _t('Arrears – days', 'थकीत पगार – दिवस'),
      'arr_amount' => _t('Arrears – amount', 'थकीत पगार – रक्कम'),
      _ => '${a['what'] ?? ''}',
    };
String _state(Map a) => switch ('${a['status']}') {
      'pending' => _t('Waiting for approval', 'मंजुरीसाठी थांबले आहे'),
      'approved' => _t('Approved', 'मंजूर'),
      'done' => _t('Done', 'झाले'),
      'refused' => _t('Rejected', 'नाकारले'),
      _ => _t('Closed', 'बंद'),
    };
TextStyle _ink([double size = 14, FontWeight w = FontWeight.w400]) => TextStyle(fontSize: size, height: 1.35, fontWeight: w, color: sk.ink);
TextStyle get _quiet => TextStyle(fontSize: 14, height: 1.35, color: sk.muted);
Color get _red => sk.tint(C.red, C.redSoft).$1;

Widget _fact(String en, String mr, String v) => v.isEmpty
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(en, mr: mr, style: _quiet)),
          const SizedBox(width: DS.s3),
          Flexible(flex: 2, child: m.Text(v, textAlign: TextAlign.end, style: _ink(14, FontWeight.w600))),
        ]),
      );

/// Salary page: the way in – only where the server has it; red words while something waits for his own yes
class MoneyEntry extends StatefulWidget {
  const MoneyEntry({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MoneyEntry> createState() => _MoneyEntryState();
}

class _MoneyEntryState extends State<MoneyEntry> {
  Map<String, dynamic>? j;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'myMoney'});
      if (mounted) setState(() => j = r);
    } catch (_) {/* an HR server of before, or not reached: no row */}
  }

  @override
  Widget build(BuildContext context) {
    if (j?['ready'] != true) return const SizedBox.shrink();
    final wait = _l(j!['sign']).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('slips-money'),
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await Navigator.of(context).push(hrRoute<void>(MyMoneyScreen(ask: widget.ask)));
            if (mounted) unawaited(_load());
          },
          child: Ink(
            decoration: sk.box(),
            padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: 14),
            child: Row(children: [
              Icon(Icons.swap_vert_rounded, size: 22, color: sk.link),
              const SizedBox(width: DS.s3),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Salary changes', mr: 'पगारातले बदल', style: _ink(16, FontWeight.w600)),
                if (wait > 0) Text('Your approval is needed', mr: 'तुमची संमती हवी आहे', key: const Key('slips-money-wait'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _red)),
              ])),
              Icon(Icons.chevron_right_rounded, color: sk.faint),
            ]),
          ),
        ),
      ),
    );
  }
}

class MyMoneyScreen extends StatefulWidget {
  const MyMoneyScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MyMoneyScreen> createState() => _MyMoneyScreenState();
}

class _MyMoneyScreenState extends State<MyMoneyScreen> {
  Map<String, dynamic>? j;
  String err = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _take(Map<String, dynamic> r) => setState(() {
        j = r;
        err = '';
      });

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'myMoney'});
      if (mounted) _take(r);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _do(Map<String, dynamic> b, String en, String mr) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final r = await widget.ask(b);
      if (mounted) {
        _take(r);
        toast(context, _t(en, mr));
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _agree(Map q) async {
    final r = await showSheet<Map<String, dynamic>>(context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: sk.card, builder: (_) => HrLook(child: _OtpSheet(ask: widget.ask, q: q)));
    if (r != null && mounted) {
      _take(r);
      toast(context, _t('You have agreed.', 'तुम्ही संमती दिली.'));
    }
  }

  Future<String?> _words(String en, String mr, String hint, String go) => showSheet<String>(context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: sk.card, builder: (_) => HrLook(child: _WordsSheet(title: _t(en, mr), hint: hint, go: go)));

  Widget _sign(Map q) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s3),
        child: hrCard(key: Key('mn-sign-${q['what']}-${q['id']}'), [
          Text('Your approval is needed', mr: 'तुमची संमती हवी आहे', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _red)),
          const SizedBox(height: DS.s1),
          m.Text('${q['title'] ?? ''}', style: _ink(18, FontWeight.w600)),
          m.Text('${q['text'] ?? ''}', style: _ink()),
          const SizedBox(height: DS.s2),
          m.Text('${_t('Entered by', 'टाकणारे')} ${q['by'] ?? 'HR'}: ${q['reason'] ?? ''}', style: _quiet),
          const SizedBox(height: DS.s3),
          hrButton('I agree – get OTP', 'मान्य आहे – OTP मागवा', key: Key('mn-agree-${q['id']}'), onTap: () => _agree(q), busy: busy),
          Center(
              child: TextButton(
                  key: Key('mn-no-${q['id']}'),
                  onPressed: busy
                      ? null
                      : () async {
                          final w = await _words('Why do you not agree?', 'का मान्य नाही?', _t('HR will read this', 'HR हे वाचेल'), _t('I do not agree', 'मान्य नाही'));
                          if (w != null) await _do({'action': 'moneyNo', 'what': q['what'], 'id': q['id'], 'why': w}, 'HR is informed.', 'HR ला कळवले.');
                        },
                  child: Text('I do not agree', mr: 'मान्य नाही', style: TextStyle(color: _red)))),
        ]),
      );

  Widget _adj(Map a) {
    final ded = a['ded'] == true, talk = _l(a['talk']), seen = talk.any((t) => t['k'] == 'seen'), open = '${a['status']}' == 'pending' || '${a['status']}' == 'approved' || '${a['status']}' == 'done';
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: hrCard(key: Key('mn-adj-${a['id']}'), [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: m.Text(_kind(a), style: _ink(16, FontWeight.w600))),
          const SizedBox(width: DS.s2),
          m.Text('${ded ? '− ' : '+ '}${rupees(_n(a['amount']))}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: ded ? _red : sk.ink)),
        ]),
        m.Text('${a['no']} • ${_t('Salary of ${_month(a['month'])}', '${_month(a['month'])}चा पगार')} • ${_state(a)}', style: _quiet),
        const SizedBox(height: DS.s1),
        m.Text('${a['ground_name'] ?? ''}: ${a['reason'] ?? ''}', style: _ink()),
        if (_n(a['days']) > 0) m.Text('${_n(a['days'])} ${_t(_n(a['days']) == 1 ? 'day' : 'days', 'दिवस')} × ${rupees(_n(a['rate']))} • ${_month(a['ref_month'])}', style: _quiet),
        if ('${a['waits'] ?? ''}'.isNotEmpty) m.Text(_t('Pending with ${a['waits']}', '${a['waits']} यांच्याकडे आहे'), style: _quiet),
        for (final t in talk)
          if (t['k'] != 'seen')
            Padding(
              padding: const EdgeInsets.only(top: DS.s2),
              child: m.Text('${t['k'] == 'wrong' ? _t('You', 'तुम्ही') : '${t['name'] ?? 'HR'}'}: ${t['text'] ?? ''}', style: _ink(14, FontWeight.w600)),
            ),
        if (open)
          Wrap(alignment: WrapAlignment.end, spacing: DS.s2, children: [
            TextButton(
                key: Key('mn-wrong-${a['id']}'),
                onPressed: busy
                    ? null
                    : () async {
                        final w = await _words('What is not right?', 'काय बरोबर नाही?', _t('HR will answer you here', 'HR इथेच उत्तर देईल'), _t('Send to HR', 'HR ला पाठवा'));
                        if (w != null) await _do({'action': 'myMoneySay', 'id': a['id'], 'text': w}, 'Sent to HR.', 'HR ला पाठवले.');
                      },
                child: Text('This is not right', mr: 'हे बरोबर नाही')),
            if (!seen) TextButton(key: Key('mn-seen-${a['id']}'), onPressed: busy ? null : () => _do({'action': 'myMoneySay', 'id': a['id'], 'seen': true}, 'Noted.', 'नोंद झाली.'), child: Text('I have seen it', mr: 'मी पाहिले')),
          ]),
      ]),
    );
  }

  Widget _line(Map r) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            m.Text('${r['text'] ?? ''}', style: _ink()),
            m.Text([_dmy(r['on']).isEmpty ? _month(r['month']) : _dmy(r['on']), if (r['left'] != null) _t('${rupees(_n(r['left']))} left', '${rupees(_n(r['left']))} बाकी')].join(' • '), style: TextStyle(fontSize: 13, color: sk.muted)),
          ])),
          const SizedBox(width: DS.s2),
          if (_n(r['give']) > 0) m.Text('+ ${rupees(_n(r['give']))}', style: _ink(14, FontWeight.w600)) else if (_n(r['take']) > 0) m.Text('− ${rupees(_n(r['take']))}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _red)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), sign = _l(j?['sign']), adj = _l(j?['adjustments']), led = _l(j?['ledger']).reversed.toList();
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Salary changes', mr: 'पगारातले बदल', height: 64),
      body: j == null && err.isEmpty
          ? const SkeletonList(tiles: 0, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(key: const Key('mn-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, 10, pad, 28), children: [
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('mn-err')),
                    for (final q in sign) _sign(q),
                    if (adj.isNotEmpty) hrTitle('Adjustments', 'बदल'),
                    for (final a in adj) _adj(a),
                    if (led.isNotEmpty) ...[hrTitle('All entries', 'सगळ्या नोंदी'), hrCard(key: const Key('mn-ledger'), [for (final r in led.take(120)) _line(r)])],
                    if (j != null && sign.isEmpty && adj.isEmpty && led.isEmpty) hrCard([Text('No change in your salary yet.', mr: 'तुमच्या पगारात अजून काही बदल नाही.', key: const Key('mn-none'), style: _ink(16))]),
                  ]),
                ),
              ),
            ),
    );
  }
}

/// his own yes: the OTP of his own number (or his e-mail when no SMS could go); the SMS read by itself as at the sign-in
class _OtpSheet extends StatefulWidget {
  const _OtpSheet({required this.ask, required this.q});
  final HrAsk ask;
  final Map q;
  @override
  State<_OtpSheet> createState() => _OtpSheetState();
}

class _OtpSheetState extends State<_OtpSheet> {
  final code = TextEditingController();
  StreamSubscription<String>? _sms;
  Timer? _tick;
  String to = '', err = '', via = 'sms';
  bool busy = true, sent = false;
  int wait = 0;

  @override
  void initState() {
    super.initState();
    _send('sms');
  }

  @override
  void dispose() {
    _tick?.cancel();
    if (_sms != null) {
      unawaited(_sms!.cancel());
      unawaited(SmsCode.i.stop());
    }
    code.dispose();
    super.dispose();
  }

  void _count(int s) {
    _tick?.cancel();
    wait = s;
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || wait <= 0) return t.cancel();
      setState(() => wait--);
    });
  }

  Map<String, dynamic> _b(String action) => {'action': action, 'what': widget.q['what'], 'id': widget.q['id']};

  Future<void> _send(String how) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({..._b('moneyOtp'), 'via': how, 'app': await SmsCode.i.hash()});
      if (!mounted) return;
      if (r['already'] == true) return Navigator.pop(context, await widget.ask({'action': 'myMoney'}));
      setState(() {
        sent = true;
        via = '${r['via'] ?? how}';
        to = '${r['to'] ?? ''}';
        _count((r['wait'] as num?)?.toInt() ?? 60);
      });
      if (via == 'sms') {
        _sms ??= SmsCode.i.codes.listen((c) {
          if (!mounted || busy) return;
          code.text = c;
          _check();
        });
        unawaited(SmsCode.i.listen(byHash: r['auto'] == 'hash'));
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'sendfailed' && how == 'sms' && e.data['mail'] == true) return _send('mail');
      setState(() => err = e.message);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _check() async {
    if (busy || code.text.length != 6) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({..._b('moneySign'), 'code': code.text});
      if (mounted) return Navigator.pop(context, r);
    } catch (e) {
      if (mounted) {
        code.clear();
        setState(() => err = errText(e));
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Enter the OTP to agree', mr: 'मान्य असल्यास OTP टाका', key: const Key('mn-otp'), style: _ink(20, FontWeight.w600)),
            const SizedBox(height: DS.s2),
            m.Text('${widget.q['title'] ?? ''}. ${widget.q['text'] ?? ''}', style: _ink()),
            const SizedBox(height: DS.s2),
            m.Text(sent ? _t('The OTP is sent to $to.', 'OTP $to वर पाठवला आहे.') : busy ? _t('Sending the OTP…', 'OTP पाठवत आहे…') : '', style: _quiet),
            const SizedBox(height: DS.s3),
            TextField(
              key: const Key('mn-code'),
              controller: code,
              enabled: sent && !busy,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              textAlign: TextAlign.center,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(fontSize: 24, letterSpacing: 10, fontWeight: FontWeight.w600, color: sk.ink),
              decoration: const InputDecoration(counterText: ''),
              onChanged: (v) {
                setState(() {});
                if (v.length == 6) _check();
              },
            ),
            if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(err, key: const Key('mn-otp-err'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _red))),
            const SizedBox(height: DS.s3),
            hrButton('I agree', 'मान्य आहे', key: const Key('mn-otp-go'), onTap: code.text.length == 6 ? _check : null, busy: busy),
            TextButton(key: const Key('mn-otp-again'), onPressed: busy || wait > 0 ? null : () => _send(via), child: m.Text(wait > 0 ? _t('Send again in $wait s', '$wait सेकंदांनी पुन्हा पाठवा') : _t('Send the OTP again', 'OTP पुन्हा पाठवा'))),
          ]),
        ),
      );
}

class _WordsSheet extends StatefulWidget {
  const _WordsSheet({required this.title, required this.hint, required this.go});
  final String title, hint, go;
  @override
  State<_WordsSheet> createState() => _WordsSheetState();
}

class _WordsSheetState extends State<_WordsSheet> {
  final c = TextEditingController();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          m.Text(widget.title, style: _ink(20, FontWeight.w600)),
          const SizedBox(height: DS.s3),
          TextField(key: const Key('mn-words'), controller: c, autofocus: true, minLines: 2, maxLines: 5, maxLength: 1000, decoration: InputDecoration(hintText: widget.hint, counterText: ''), onChanged: (_) => setState(() {})),
          const SizedBox(height: DS.s3),
          SizedBox(height: 48, child: FilledButton(key: const Key('mn-words-go'), onPressed: c.text.trim().length < 3 ? null : () => Navigator.pop(context, c.text.trim()), child: m.Text(widget.go))),
        ]),
      );
}

/// ONE OF THEM for the person whose step it is – to look (Approvals); [kind]: pay_adjust · recovery
class MoneyOneScreen extends StatefulWidget {
  const MoneyOneScreen({super.key, required this.ask, required this.kind, required this.id});
  final HrAsk ask;
  final String kind;
  final Object? id;
  @override
  State<MoneyOneScreen> createState() => _MoneyOneScreenState();
}

class _MoneyOneScreenState extends State<MoneyOneScreen> {
  Map<String, dynamic>? o;
  String err = '';
  bool get rec => widget.kind == 'recovery';
  @override
  void initState() {
    super.initState();
    widget.ask({'action': rec ? 'recOpen' : 'adjOpen', 'id': widget.id}).then((r) {
      if (mounted) setState(() => o = r);
    }, onError: (Object e) {
      if (mounted) setState(() => err = errText(e));
    });
  }

  Widget _plan(Object? p) => Column(children: [
        for (final x in _l((p as Map?)?['plan']).take(12)) _fact(_month(x['month']), _month(x['month']), _n(x['amount']) > 0 ? rupees(_n(x['amount'])) : _t('Skipped', 'नाही')),
      ]);

  Widget _effect(Map e) {
    final b = e['before'] as Map? ?? const {}, a = e['after'] as Map? ?? const {};
    String two(String k, {bool money = true}) => money ? '${rupees(_n(b[k]))} → ${rupees(_n(a[k]))}' : '${b[k]} → ${a[k]}';
    return Column(key: const Key('mo-effect'), children: [
      _fact('Days present', 'हजर दिवस', two('present', money: false)),
      _fact('Days paid', 'पगाराचे दिवस', two('payable', money: false)),
      _fact('Gross', 'एकूण', two('gross')),
      _fact('Deductions', 'कपात', two('deductions')),
      _fact('Net in hand', 'हातात', two('net')),
      if (_n(e['wait']) > 0) m.Text(_t('At most ${e['capped']}% of a month\'s pay may be cut. ${rupees(_n(e['wait']))} waits for the next month.', 'एका महिन्यात जास्तीत जास्त ${e['capped']}% कपात होते. ${rupees(_n(e['wait']))} पुढच्या महिन्यात.'), style: _quiet),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final q = o ?? const <String, dynamic>{}, files = _l(q['files']), loan = q['loan'] as Map?;
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: rec ? 'Change of a recovery' : 'Salary adjustment', mr: rec ? 'हप्त्यातील बदल' : 'पगारातला बदल', height: 64),
      body: o == null && err.isEmpty
          ? const SkeletonList(tiles: 0, rows: 4)
          : ListView(key: const Key('mo-page'), padding: EdgeInsets.fromLTRB(DS.page(MediaQuery.sizeOf(context).width), 10, DS.page(MediaQuery.sizeOf(context).width), 28), children: [
              if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('mo-err')),
              if (o != null)
                hrCard([
                  m.Text('${(q['emp'] as Map?)?['name'] ?? ''}', style: _ink(18, FontWeight.w600)),
                  _fact('What', 'काय', rec ? '${q['what'] ?? ''}' : _kind(q)),
                  _fact('Amount', 'रक्कम', q['amount'] == null ? '' : rupees(_n(q['amount']))),
                  _fact('In the salary of', 'कोणत्या पगारात', '${q['month'] ?? ''}'.isEmpty ? '' : _month(q['month'])),
                  if (!rec) _fact('About', 'कशाबद्दल', '${_month(q['ref_month'])}${_n(q['days']) > 0 ? ' • ${q['days']} × ${rupees(_n(q['rate']))}' : ''}'),
                  if (!rec) _fact('Ground', 'आधार', '${q['ground_name'] ?? ''}'),
                  if (loan != null) _fact('Left to repay', 'फेडायचे बाकी', rupees(_n(loan['left']))),
                  _fact('Reason', 'कारण', '${q['reason'] ?? ''}'),
                  _fact('Entered by', 'टाकणारे', '${q['by'] ?? ''} • ${_day(q['at'])}'),
                  if (rec && q['need_consent'] == true) _fact('Employee\'s approval', 'कर्मचाऱ्याची संमती', q['consent'] != null ? _t('Given', 'दिली') : _t('Not given yet', 'अजून नाही')),
                ]),
              if (q['effect'] is Map) ...[const SizedBox(height: DS.s3), hrTitle('His salary: before → after', 'पगार: आधी → नंतर'), hrCard([_effect(q['effect'] as Map)])],
              if (rec && o != null) ...[const SizedBox(height: DS.s3), hrTitle('Before', 'आधी'), hrCard([_plan(q['was'])]), const SizedBox(height: DS.s3), hrTitle('After', 'नंतर'), hrCard([_plan(q['now'])])],
              if (files.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: DS.s3),
                  child: hrButton('Documents (${files.length})', 'कागद (${files.length})',
                      key: const Key('mo-files'),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) => FileViewer(title: _t('Documents', 'कागद'), files: [
                                for (final (i, f) in files.indexed)
                                  ViewFile(name: '${f['name'] ?? ''}'.isEmpty ? _t('Attachment ${i + 1}', 'कागद ${i + 1}') : '${f['name']}', mime: '${f['mime'] ?? ''}', sub: '', link: () async => '${(await widget.ask({'action': 'moneyFile', 'what': rec ? 'rec' : 'adj', 'id': widget.id, 'file': f['id']}))['url']}'),
                              ])))),
                ),
            ]),
    );
  }
}
