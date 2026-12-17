/* (3.226.0 – his words of 16-12-2026: "ajun aplela attendace madehch employee la live tyachi salary disat rahil with all pf asel tr pt te sagle")
 * MY SALARY – THIS MONTH SO FAR. rcl-hr `myPayLive` { month } – his own, read only, counted by the server's own salary rules; `on: false` (no
 * Payroll settings in force, no approved salary) = nothing of it. Nothing is kept on the phone; the app counts nothing itself.
 * (3.228.0 – his words of 16-12-2026: "attendance madhe te khup mothe distey apan option deu ki employe swatachi live salary tithun bghu shakel and ha
 * employeer pf employee pf je kahi aahe sagle bghu shakel if tyala te apply asel salay advance ghetla asel tr disel nahi tr nahi"; "fkt all calculatin
 * proper dakhaw … earn kashi ali"; "apan jo attendance maadeh warti card aahe tyatch salary seltion dakhaw"; "card chi ata ji size aahe tich thew";
 * "te 13 days etke mothe nko … present hald absent he show keley nantr te 94 nko"; his picture Salary_6 – "ok he final aahe fkt subject to final
 * approval as note thew"):
 *   – the top of the attendance card (`payTop`) – where the ring and the big days were, at THEIR height (84): his salary of the month, the days
 *     paid, what he earned, "Subject to final approval"; pressed → MY SALARY. A person whose salary is not counted keeps the card as it was;
 *   – MY SALARY (`MySalaryScreen`): in hand so far, then in order – 1 his paid days, 2 how his earned came (a month's gross ÷ the month's days
 *     × the days paid, each part), 3 what is taken from his pay, 4 what the company pays for him (never from his pay), 5 a full month. A line
 *     shows only when it applies to him (ESIC, LWF, TDS, an advance, a fixed deduction of the Salary structure …).
 *   – a month whose salary is saved: its payslip ("Saved"), no note.
 * (3.229.0 – his words of 17-12-2026: "taken from pay madeh ata 50 aahe bhai he other fix deduction ahe re mg te ethe yat nko n"; his pick "वेगळ्या
 * ओळीत") a FIXED deduction of the Salary structure (Other Charges …) is not in "Taken from pay": the top's "Taken from pay" is PF, ESIC, PT, LWF,
 * TDS, the advance and the other deduction only; the fixed ones stand on a line of their own under it ("Fixed charges"), and in a part of their
 * own after "Taken from your pay", with "In hand" at its end. The figures are the server's; only where they are shown changed. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/attend_pdf.dart' show pdfAmount;
import '../core/ds.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import 'attend_reqs.dart' show HrAsk;
import 'leave.dart' show leaveHero;

String _t(String en, String mr) => Lang.i.pair(en, mr);
/// १ २ ३ … – a part's number in Marathi
String _mrNum(int v) => String.fromCharCodes('$v'.codeUnits.map((u) => u >= 48 && u <= 57 ? 0x0966 + u - 48 : u));
String _rs(Object? v) => '₹ ${pdfAmount((v is num ? v : num.tryParse('${v ?? ''}') ?? 0).round())}';
num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String _days(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';
const _monFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _monShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _goldText = Color(0xFFF3D889), _soft = Color(0xFFC9D3EE), _green = Color(0xFF58D68D);

/// The month's own name ("December"), "1 – 15 Dec", and "05-12-2026"
String _mName(String ym) => ym.length >= 7 ? _monFull[(int.tryParse(ym.substring(5, 7)) ?? 1) - 1] : ym;
String _span(String ym, String upto) => upto.length >= 10 ? '1 – ${int.parse(upto.substring(8, 10))} ${_monShort[(int.tryParse(ym.substring(5, 7)) ?? 1) - 1]}' : '';
/// ₹ 890.32 – a day's pay, to the paisa (as it is divided)
String _paise(num v) {
  final p = (v * 100).round();
  return '₹ ${pdfAmount(p ~/ 100)}.${(p % 100).toString().padLeft(2, '0')}';
}
String _dmy(String ymd) => ymd.length >= 10 ? '${ymd.substring(8, 10)}-${ymd.substring(5, 7)}-${ymd.substring(0, 4)}' : ymd;

/// Is his salary of the month there to be shown?
bool payOn(Map pay) => pay['on'] == true && pay['now'] is Map;

Widget _goldAmount(String v, {required Key key, double size = 30}) => ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBEBB5), Color(0xFFE6B94E), Color(0xFFB8860B)], stops: <double>[0, .6, 1]).createShader(r),
      child: m.Text(v, key: key, maxLines: 1, style: TextStyle(fontFamily: 'Montserrat', fontSize: size, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1)),
    );

Widget _stateChip(bool saved, {Key? key}) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: saved ? _goldText : _green)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (!saved) Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 5), decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
        m.Text(saved ? _t('SAVED', 'SAVED') : _t('LIVE', 'LIVE'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: saved ? _goldText : const Color(0xFF7BE3A7))),
      ]),
    );

/// The top of the attendance card: his salary – at the height of the ring it takes the place of (84), so the card stays its size.
/// null when there is nothing to show (the card keeps its ring and days).
Widget? payTop(BuildContext context, Map pay, {required VoidCallback onOpen}) {
  if (!payOn(pay)) return null;
  final n = pay['now'] as Map, saved = pay['state'] == 'saved', month = '${pay['month'] ?? ''}', md = _n(pay['month_days']), pd = _n(n['pay_days']);
  return Semantics(
    button: true,
    label: _t('My salary – open how it is counted', 'माझा पगार – कसा मोजला ते उघडा'),
    child: InkWell(
      key: const Key('pl-top'),
      onTap: onOpen,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 84),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(
                    child: m.Text(_t('MY SALARY · ${_mName(month).toUpperCase()}', 'माझा पगार · ${_mName(month).toUpperCase()}'),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: .6, color: _soft))),
                const SizedBox(width: 6),
                _stateChip(saved, key: const Key('pl-state')),
              ]),
              const SizedBox(height: 2),
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _goldAmount(_rs(n['net']), key: const Key('pl-net'), size: 28))),
                const SizedBox(width: 8),
                Flexible(child: Text(saved ? 'in hand' : 'in hand so far', mr: saved ? 'हातात' : 'आतापर्यंत हातात', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _soft))),
              ]),
              m.Text(_t('${_days(pd)} of ${_days(md)} days paid · Earned ${_rs(n['gross'])}', '${_days(md)} पैकी ${_days(pd)} पगारी दिवस · कमावले ${_rs(n['gross'])}'),
                  key: const Key('pl-sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _goldText)),
              if (!saved)
                const Text('Subject to final approval', mr: 'अंतिम मंजुरीच्या अधीन', key: Key('pl-subject'), maxLines: 1, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, fontStyle: FontStyle.italic, color: _soft)),
            ]),
          ),
          const SizedBox(width: 10),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x1FF2CC62), border: Border.all(color: const Color(0x66F2CC62))),
            child: const Icon(Icons.chevron_right_rounded, color: _goldText, size: 26),
          ),
        ]),
      ),
    ),
  );
}

/// Opens MY SALARY – the whole working of the month.
void openMySalary(BuildContext context, Map pay, {HrAsk? ask}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MySalaryScreen(pay: pay, ask: ask)));

/// MY SALARY – in hand, then 1 his paid days · 2 how his earned came · 3 taken from his pay · 4 the company pays for him · 5 a full month.
class MySalaryScreen extends StatefulWidget {
  const MySalaryScreen({super.key, required this.pay, this.ask});
  final Map pay;
  final HrAsk? ask; // pulled down: his salary is asked again

  @override
  State<MySalaryScreen> createState() => _MySalaryState();
}

class _MySalaryState extends State<MySalaryScreen> {
  late Map pay = widget.pay;

  Future<void> _again() async {
    final ask = widget.ask;
    if (ask == null) return;
    try {
      final j = await ask({'action': 'myPayLive', 'month': '${pay['month'] ?? ''}'});
      if (mounted && payOn(j)) setState(() => pay = j);
    } catch (_) {/* what is on the screen stays */}
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: hrHead(context, sky: kDaySky, title: 'My salary', mr: 'माझा पगार', height: 64),
      body: RefreshIndicator(
        onRefresh: _again,
        child: ListView(
          key: const Key('ms-page'),
          padding: EdgeInsets.fromLTRB(DS.page(w), DS.s3, DS.page(w), DS.s8 + MediaQuery.paddingOf(context).bottom),
          children: _parts(),
        ),
      ),
    );
  }

  List<Widget> _parts() {
    final n = (pay['now'] as Map?) ?? const {}, f = pay['full'] is Map ? pay['full'] as Map : null, how = (pay['how'] as Map?) ?? const {};
    final c = pay['counts'] is Map ? pay['counts'] as Map : null;
    final saved = pay['state'] == 'saved', month = '${pay['month'] ?? ''}', md = _n(pay['month_days']), pd = _n(n['pay_days']), upto = '${pay['upto'] ?? ''}';
    final ctc = pay['ctc'], ne = (n['employer'] as Map?) ?? const {}, fe = (f?['employer'] as Map?) ?? const {};
    final full = {for (final p in ((f?['parts'] as List?) ?? const []).whereType<Map>()) '${p['name']}': p['amount']};
    final parts = ((n['parts'] as List?) ?? const []).whereType<Map>().toList(), fixed = ((n['fixed'] as List?) ?? const []).whereType<Map>().where((x) => _n(x['amount']) > 0).toList();
    final day = _n(n['day']) > 0 ? _n(n['day']) : (f != null && md > 0 ? _n(f['gross']) / md : 0);
    String minus(Object? v) => '− ${_rs(v)}';
    // (3.229.0) the fixed charges apart from what is taken from his pay (the server's deductions hold both)
    final fixedSum = fixed.fold<num>(0, (a, x) => a + _n(x['amount'])), taken = (_n(n['deductions']) - fixedSum) < 0 ? 0 : _n(n['deductions']) - fixedSum;
    final takenAny = _n(n['pf']) + _n(n['vpf']) + _n(n['esic']) + _n(n['pt']) + _n(n['lwf']) + _n(n['tds']) + _n(n['advance']) + _n(n['other_ded']) > 0;
    var sec = 0;
    String no(String en) => c != null ? '${++sec} · $en' : en;
    String noMr(String mr) => c != null ? '${_mrNum(sec)} · $mr' : mr;

    Widget head(String en, String mr, {String side = ''}) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Expanded(child: Text(en, mr: mr, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: .5, color: sk.ink))),
            if (side.isNotEmpty) m.Text(side, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFB8860B))),
          ]),
        );
    Widget row(String key, String en, String mr, String v, {String sub = '', Color? color, bool tot = false, bool tint = false}) => Container(
          key: Key('ms-$key'),
          margin: EdgeInsets.symmetric(vertical: tot ? 4 : 0),
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: tot || tint ? 10 : 0),
          decoration: BoxDecoration(
            color: tot ? sk.tint(const Color(0xFF8A6A1F), const Color(0xFFF8F3E6)).$2 : (tint ? sk.tint(C.red, C.redSoft).$2.withValues(alpha: .45) : null),
            borderRadius: tot || tint ? BorderRadius.circular(12) : null,
            border: tot || tint ? null : Border(bottom: BorderSide(color: sk.hair)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(en, mr: mr, style: TextStyle(fontSize: 14.5, fontWeight: tot ? FontWeight.w800 : FontWeight.w600, color: sk.ink)),
                if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: 12, color: sk.muted, height: 1.35)),
              ]),
            ),
            const SizedBox(width: 10),
            m.Text(v, style: TextStyle(fontFamily: 'Montserrat', fontSize: tot ? 15.5 : 14.5, fontWeight: FontWeight.w800, color: color ?? sk.ink)),
          ]),
        );
    Widget chip(String key, num v, String en, String mr, (Color, Color) tone) => Container(
          key: Key('ms-d-$key'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: tone.$2, borderRadius: BorderRadius.circular(10)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            m.Text(_days(v), style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w800, color: tone.$1)),
            const SizedBox(width: 5),
            Text(en, mr: mr, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: tone.$1)),
          ]),
        );
    Widget card(String key, List<Widget> kids) => Padding(padding: const EdgeInsets.only(top: DS.s3), child: hrCard(kids, key: Key('ms-$key')));
    const red = C.red, blue = Color(0xFF1D3FA8);

    return [
      // the month and LIVE / SAVED
      Row(children: [
        Expanded(
            child: m.Text(saved ? _t('${_mName(month)} ${month.length >= 4 ? month.substring(0, 4) : ''}', '${_mName(month)} ${month.length >= 4 ? month.substring(0, 4) : ''}') : _t('${_mName(month)} ${month.length >= 4 ? month.substring(0, 4) : ''} · so far', '${_mName(month)} ${month.length >= 4 ? month.substring(0, 4) : ''} · आतापर्यंत'),
                key: const Key('ms-month'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 15.5, fontWeight: FontWeight.w800, color: sk.ink))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: saved ? sk.tint(const Color(0xFF8A6A1F), const Color(0xFFF8F3E6)).$2 : sk.tint(C.greenDark, C.greenSoft).$2, borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (!saved) Container(width: 7, height: 7, margin: const EdgeInsets.only(right: 5), decoration: BoxDecoration(color: C.greenDark, shape: BoxShape.circle)),
            m.Text(saved ? _t('SAVED', 'SAVED') : _t('LIVE', 'LIVE'), key: const Key('ms-state'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: saved ? const Color(0xFF8A6A1F) : C.greenDark)),
          ]),
        ),
      ]),
      const SizedBox(height: DS.s2),
      // in hand
      leaveHero(
        key: const Key('ms-hero'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(saved ? 'IN HAND' : 'IN HAND SO FAR', mr: saved ? 'हातात' : 'आतापर्यंत हातात', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: .8, color: _soft)),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _goldAmount(_rs(n['net']), key: const Key('ms-net'), size: 34)),
          m.Text(saved ? _t('${_days(pd)} of ${_days(md)} days paid', '${_days(md)} पैकी ${_days(pd)} पगारी दिवस') : _t('${_days(pd)} of ${_days(md)} days paid · ${_span(month, upto)}', '${_days(md)} पैकी ${_days(pd)} पगारी दिवस · ${_span(month, upto)}'),
              key: const Key('ms-sub'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _soft)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: md > 0 ? (pd / md).clamp(0.0, 1.0).toDouble() : 0, minHeight: 6, backgroundColor: const Color(0x24FFFFFF), color: const Color(0xFFF2CC62)),
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: const Color(0x1FFFFFFF)),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (i, x) in [
              ('Earned', 'कमावले', _rs(n['gross'])),
              ('Taken from pay', 'पगारातून कापले', _rs(taken)),      // (3.229.0) the fixed charges not in it
              if (f != null) ('A full month', 'पूर्ण महिना', _rs(f['net'])),
            ].indexed)
              Expanded(
                child: Container(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                  decoration: BoxDecoration(border: i == 0 ? null : const Border(left: BorderSide(color: Color(0x1AFFFFFF)))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(x.$1, mr: x.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _soft)),
                    FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(x.$3, key: Key('ms-fig-$i'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white))),
                  ]),
                ),
              ),
          ]),
          if (fixedSum > 0) ...[      // (3.229.0) the fixed charges – a line of their own
            const SizedBox(height: 8),
            Row(key: const Key('ms-fixed-line'), children: [
              Expanded(
                  child: m.Text(_t('Fixed charges · ${fixed.map((x) => '${x['name']}').join(', ')}', 'ठराविक charges · ${fixed.map((x) => '${x['name']}').join(', ')}'),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _soft))),
              const SizedBox(width: 8),
              m.Text(minus(fixedSum), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.white)),
            ]),
          ],
        ]),
      ),
      if (!saved)
        Padding(
          padding: const EdgeInsets.only(top: DS.s2),
          child: Row(children: [
            Icon(Icons.info_outline_rounded, size: 16, color: sk.muted),
            const SizedBox(width: 6),
            Expanded(child: Text('Subject to final approval', mr: 'अंतिम मंजुरीच्या अधीन', key: const Key('ms-subject'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, color: sk.muted))),
          ]),
        ),
      // 1 his paid days (the month's counts – a month that is saved shows its payslip only)
      if (c != null)
        card('days', [
          head(no('YOUR PAID DAYS'), noMr('तुमचे पगारी दिवस'), side: _span(month, upto)),
          Wrap(spacing: 6, runSpacing: 6, children: [
            chip('present', _n(c['present']), 'Present', 'हजर', sk.tint(C.greenDark, C.greenSoft)),
            chip('half', _n(c['half']), 'Half day', 'अर्धा दिवस', sk.tint(C.amber, C.amberSoft)),
            chip('leave', _n(c['leave']), 'Paid leave', 'पगारी रजा', sk.tint(C.blue, C.blueSoft)),
            chip('off', _n(c['week_off']), 'Weekly off', 'साप्ताहिक सुट्टी', sk.tint(C.slate, C.slateSoft)),
            chip('holiday', _n(c['holiday']), 'Holiday', 'सुट्टी', sk.tint(C.slate, C.slateSoft)),
            if (_n(c['absent']) > 0) chip('absent', _n(c['absent']), 'Absent – not paid', 'गैरहजर – पगार नाही', sk.tint(C.red, C.redSoft)),
          ]),
          const SizedBox(height: 6),
          row('paid', 'Paid days', 'पगारी दिवस', _t('${_days(pd)} of ${_days(md)}', '${_days(md)} पैकी ${_days(pd)}'), tot: true),
        ]),
      // 2 how his earned came
      card('earned', [
        head(no('HOW YOUR EARNED CAME'), noMr('कमावलेला पगार कसा आला')),
        if (f != null && _n(f['gross']) > 0) ...[
          row('gross-month', 'Gross a month', 'महिन्याचा gross', _rs(f['gross'])),
          if (day > 0) row('day-rate', '÷ ${_days(md)} days of ${_mName(month)} = a day', '÷ ${_mName(month)} चे ${_days(md)} दिवस = एका दिवसाचा', _paise(day)),
          row('times', '× ${_days(pd)} paid days', '× ${_days(pd)} पगारी दिवस', ''),
        ],
        row('earned', 'Earned for the days', 'दिवसांचा पगार', _rs(n['earned']), tot: true),
        for (final (i, p) in parts.indexed)
          row('part-$i', '${p['name']}', '${p['name']}', _rs(p['amount']), sub: full['${p['name']}'] == null || saved ? '' : _t('${_rs(full['${p['name']}'])} a month × ${_days(pd)} ÷ ${_days(md)}', 'महिन्याचे ${_rs(full['${p['name']}'])} × ${_days(pd)} ÷ ${_days(md)}')),
        if (_n(n['extra']) > 0) row('extra', 'Extra days', 'जादा दिवस', _rs(n['extra'])),
        if (_n(n['overtime']) > 0) row('ot', 'Overtime', 'Overtime', _rs(n['overtime'])),
        if (_n(n['other_earn']) > 0) row('other-earn', 'Other earning', 'इतर कमाई', _rs(n['other_earn'])),
        if (_n(n['gross']) != _n(n['earned'])) row('gross', saved ? 'Earned (gross)' : 'Earned so far (gross)', saved ? 'कमावलेला (gross)' : 'आतापर्यंत कमावलेला (gross)', _rs(n['gross']), tot: true),
      ]),
      // 3 taken from his pay – only what applies to him
      card('taken', [
        head(no('TAKEN FROM YOUR PAY'), noMr('तुमच्या पगारातून कापले')),
        row('t-gross', saved ? 'Earned' : 'Earned so far', saved ? 'कमावलेला' : 'आतापर्यंत कमावलेला', _rs(n['gross'])),
        if (_n(n['pf']) + _n(n['vpf']) > 0) row('pf', 'PF – employee', 'PF – कर्मचारी', minus(_n(n['pf']) + _n(n['vpf'])), sub: '${how['pf'] ?? ''}', color: red),
        if (_n(n['esic']) > 0) row('esic', 'ESIC – employee', 'ESIC – कर्मचारी', minus(n['esic']), sub: '${how['esic'] ?? ''}', color: red),
        if (_n(n['pt']) > 0) row('pt', 'Professional Tax', 'Professional Tax', minus(n['pt']), sub: '${how['pt'] ?? ''}', color: red),
        if (_n(n['lwf']) > 0) row('lwf', 'LWF', 'LWF', minus(n['lwf']), color: red),
        if (_n(n['tds']) > 0) row('tds', 'TDS (income tax)', 'TDS (income tax)', minus(n['tds']), sub: '${how['tds'] ?? ''}', color: red),
        if (_n(n['advance']) > 0)
          row('adv', 'Salary advance', 'पगार advance', minus(n['advance']), sub: '${n['advance_on'] ?? ''}'.isEmpty ? '' : _t('given on ${_dmy('${n['advance_on']}')}', '${_dmy('${n['advance_on']}')} ला दिला'), color: red),
        if (_n(n['other_ded']) > 0) row('oth', 'Other deduction', 'इतर कपात', minus(n['other_ded']), color: red),
        if (!takenAny) row('none', saved ? 'Nothing was taken from your pay' : 'Nothing is taken from your pay so far', saved ? 'पगारातून काहीही कापले नाही' : 'आतापर्यंत पगारातून काहीही कापलेले नाही', _rs(0)),
        if (fixedSum <= 0) row('in', saved ? 'In hand' : 'In hand so far', saved ? 'हातात' : 'आतापर्यंत हातात', _rs(n['net']), tot: true),
      ]),
      // (3.229.0) the fixed charges of the Salary structure – a part of their own, not "taken from your pay"
      if (fixedSum > 0)
        card('fixed', [
          head(no('FIXED CHARGES'), noMr('ठराविक charges'), side: _t('every month', 'दर महिन्याला')),
          for (final (i, x) in fixed.indexed) row('fx-$i', '${x['name']}', '${x['name']}', minus(x['amount']), sub: _t('a fixed charge every month', 'दर महिन्याचा ठराविक charge'), color: red),
          row('in', saved ? 'In hand' : 'In hand so far', saved ? 'हातात' : 'आतापर्यंत हातात', _rs(n['net']), tot: true),
        ]),
      // 4 the company pays for him
      if (_n(ne['pf']) > 0 || _n(ne['esic']) > 0)
        card('company', [
          head(no('THE COMPANY PAYS FOR YOU'), noMr('कंपनी तुमच्यासाठी भरते'), side: _t('not from your pay', 'पगारातून नाही')),
          if (_n(ne['pf']) > 0)
            row('er-pf', 'PF – employer', 'PF – कंपनी', _rs(ne['pf']),
                sub: [if ('${how['pf_er'] ?? ''}'.isNotEmpty) '${how['pf_er']}', if (_n(ne['eps']) > 0) _t('pension ${_rs(ne['eps'])} inside', 'त्यात pension ${_rs(ne['eps'])}')].join(' · '), color: blue),
          if (_n(ne['esic']) > 0) row('er-esic', 'ESIC – employer', 'ESIC – कंपनी', _rs(ne['esic']), sub: '${how['esic_er'] ?? ''}', color: blue),
        ]),
      // 5 a full month
      if (f != null)
        card('full', [
          head(no('YOUR SALARY – A FULL MONTH'), noMr('तुमचा पगार – पूर्ण महिना')),
          if (ctc != null) row('ctc', 'Monthly CTC', 'महिन्याचा CTC', _rs(ctc)),
          row('gross-full', 'Gross a month', 'महिन्याचा gross', _rs(f['gross']),
              sub: ctc == null
                  ? ''
                  : [
                      'CTC ${_rs(ctc)}',
                      if (_n(fe['pf']) > 0) _t('PF – employer ${_rs(fe['pf'])}', 'PF – कंपनी ${_rs(fe['pf'])}'),
                      if (_n(fe['esic']) > 0) _t('ESIC – employer ${_rs(fe['esic'])}', 'ESIC – कंपनी ${_rs(fe['esic'])}'),
                    ].join(' − ')),
          row('full-net', 'In hand – every day paid', 'हातात – सगळे दिवस पगारी', _rs(f['net']),
              sub: [
                _t('Gross', 'Gross'),
                if (_n(f['pf']) > 0) 'PF ${_rs(f['pf'])}',
                if (_n(f['esic']) > 0) 'ESIC ${_rs(f['esic'])}',
                if (_n(f['pt']) > 0) 'PT ${_rs(f['pt'])}',
                if (_n(f['lwf']) > 0) 'LWF ${_rs(f['lwf'])}',
                if (_n(f['tds']) > 0) 'TDS ${_rs(f['tds'])}',
                for (final x in ((f['fixed'] as List?) ?? const []).whereType<Map>()) if (_n(x['amount']) > 0) '${x['name']} ${_rs(x['amount'])}',
                if (_n(f['advance']) > 0) _t('advance ${_rs(f['advance'])}', 'advance ${_rs(f['advance'])}'),
                if (_n(f['other_ded']) > 0) _t('other ${_rs(f['other_ded'])}', 'इतर ${_rs(f['other_ded'])}'),
              ].join(' − ')),
        ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, DS.s3, 4, 0),
        child: m.Text(
            saved
                ? _t('This is your saved salary of the month (its payslip).', 'हा या महिन्याचा save झालेला पगार आहे (त्याची salary slip).')
                : _t('Worked out live from your attendance – subject to final approval. Extra days are added by the HR office when the month is verified; the final salary is the one HR saves at the end of the month.',
                    'तुमच्या हजेरीवरून live मोजलेला – अंतिम मंजुरीच्या अधीन. जादा दिवस HR office महिना verify करताना जोडते; अंतिम पगार HR महिन्याच्या शेवटी save करते तोच.'),
            key: const Key('ms-note'),
            style: TextStyle(fontSize: 12.5, height: 1.45, color: sk.muted)),
      ),
    ];
  }
}
