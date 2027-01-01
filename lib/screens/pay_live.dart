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
 * own after "Taken from your pay", with "In hand" at its end. The figures are the server's; only where they are shown changed.
 * (3.233.0 – his words of 17-12-2026: "salary madeh salary dakhwat aahot t eas proper nahi samjat … ekdam simple"; "ekach card madeh ctc asel tyache
 * khali employeer pf employeer esic nantr mg ek amount yete ti nantr basaic hra other … nantr pf tds tax je asel te nantr last net in hand ani ha
 * ekhadela pf nahi tax nahi tr not applicable dakhaw ani ha cut nahi deduction bol"; his picture My_salary_one_card: "ok aahe he asach banaw")
 *   – MY SALARY is ONE card: the month and its days paid on top; CTC (for the days paid – the month's CTC under it) − PF – employer − ESIC –
 *     employer = Gross salary, its parts (Basic, HRA …); DEDUCTIONS – PF, ESIC, Professional Tax, TDS (each "Not applicable" when it is not
 *     his – rcl-hr `applies`, else when it has no amount), LWF / the fixed charges / an advance / another deduction when there; Total
 *     deductions; Net in hand. The CTC of the days is the Gross + the company's PF and ESIC as the server counted them – nothing else is counted
 *     by the app. The 3.228.0 – 3.229.0 parts (paid days, how the earned came, taken from your pay, fixed charges, the company pays, a full
 *     month) are replaced by it.
 *   – the Salary page's card (`payTop`): Net in hand (so far), the days paid, Gross · Deductions, "Final after HR approval", "See how ›". */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/attend_pdf.dart' show pdfAmount;
import '../core/ds.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/blue.dart';
import 'attend_reqs.dart' show HrAsk;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _rs(Object? v) => '₹ ${pdfAmount((v is num ? v : num.tryParse('${v ?? ''}') ?? 0).round())}';
num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String _days(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';
const _monFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _monShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _goldText = C.goldOnBrand, _soft = C.onBrandSoft, _green = C.onBrandSoft;

/// The month's own name ("December") and "05-12-2026"
String _mName(String ym) => ym.length >= 7 ? _monFull[(int.tryParse(ym.substring(5, 7)) ?? 1) - 1] : ym;
String _dmy(String ymd) => ymd.length >= 10 ? '${ymd.substring(8, 10)}-${ymd.substring(5, 7)}-${ymd.substring(0, 4)}' : ymd;

/// (3.276.0) a month that is over but not saved by HR yet: its whole month is counted – nothing is "live" or "so far", and it is not final
bool _over(Map pay) => pay['state'] != 'saved' && '${pay['upto'] ?? ''}'.length >= 10 && '${pay['today'] ?? ''}'.length >= 7 && '${pay['today']}'.substring(0, 7).compareTo('${pay['month'] ?? ''}') > 0;

/// Is his salary of the month there to be shown?
bool payOn(Map pay) => pay['on'] == true && pay['now'] is Map;

/// (UI V3) the amount on the blue: plain white – a colour run through the figures made them hard to read
Widget _goldAmount(String v, {required Key key, double size = 30}) => m.Text(v, key: key, maxLines: 1, style: TextStyle(fontFamily: 'Inter', fontSize: px(size), fontWeight: FontWeight.w600, color: Colors.white, height: 1.1));

Widget _stateChip(bool saved, {Key? key, bool over = false}) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: saved || over ? _goldText : _green)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (!saved && !over) Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 5), decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
        m.Text(saved ? _t('SAVED', 'SAVED') : over ? _t('NOT FINAL', 'अंतिम नाही') : _t('LIVE', 'LIVE'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: saved || over ? _goldText : C.onBrandSoft)),
      ]),
    );

/// The Salary page's card: Net in hand (so far), the days paid, Gross · Deductions, "See how ›" (3.233.0 – his approved picture).
/// null when there is nothing to show.
Widget? payTop(BuildContext context, Map pay, {required VoidCallback onOpen}) {
  if (!payOn(pay)) return null;
  final n = pay['now'] as Map, saved = pay['state'] == 'saved', month = '${pay['month'] ?? ''}', md = _n(pay['month_days']), pd = _n(n['pay_days']), upto = '${pay['upto'] ?? ''}';
  final till = !saved && !_over(pay) && upto.length >= 10 ? ' · ${_t('TILL', 'पर्यंत')} ${int.parse(upto.substring(8, 10))} ${_monShort[(int.tryParse(month.substring(5, 7)) ?? 1) - 1].toUpperCase()}' : '';
  Widget fig(String en, String mr, String v, Key key, Color c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(en, mr: mr, maxLines: 1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _soft)),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(v, key: key, style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, color: c))),
      ]);
  return Semantics(
    button: true,
    label: _t('My salary – open how it is counted', 'माझा पगार – कसा मोजला ते उघडा'),
    child: InkWell(
      key: const Key('pl-top'),
      onTap: onOpen,
      borderRadius: BorderRadius.circular(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
              child: m.Text(_t('${_mName(month).toUpperCase()} SALARY$till', '${_mName(month).toUpperCase()} चा पगार$till'),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: .6, color: _soft))),
          const SizedBox(width: 6),
          _stateChip(saved, over: _over(pay), key: const Key('pl-state')),
        ]),
        const SizedBox(height: 8),
        Text(saved || _over(pay) ? 'Net in hand' : 'Net in hand so far', mr: saved || _over(pay) ? 'हातात येणारा पगार' : 'आतापर्यंत हातात येणारा पगार', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _soft)),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _goldAmount(_rs(n['net']), key: const Key('pl-net'), size: 34)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(value: md > 0 ? (pd / md).clamp(0.0, 1.0).toDouble() : 0, minHeight: 6, backgroundColor: const Color(0x24FFFFFF), color: C.goldOnBrand),
        ),
        const SizedBox(height: 6),
        m.Text(_t('${_days(pd)} of ${_days(md)} days paid', '${_days(md)} पैकी ${_days(pd)} पगारी दिवस'), key: const Key('pl-sub'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 10),
        Container(height: 1, color: const Color(0x1FFFFFFF)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: fig('Gross', 'Gross', _rs(n['gross']), const Key('pl-gross'), Colors.white)),
          Container(width: 1, height: 34, color: const Color(0x26FFFFFF), margin: const EdgeInsets.only(right: 12)),
          Expanded(child: fig('Deductions', 'कपात', '− ${_rs(n['deductions'])}', const Key('pl-ded'), C.badOnBrand)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: saved
                  ? const SizedBox.shrink()
                  : const Text('Final after HR approval', mr: 'HR मंजुरीनंतर अंतिम', key: Key('pl-subject'), maxLines: 1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _soft))),
          Container(
            key: const Key('pl-see'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: C.brandLift, borderRadius: BorderRadius.circular(99)),
            child: const Text('See how ›', mr: 'कसा मोजला ›', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.goldOnBrand)),
          ),
        ]),
      ]),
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

  // (3.233.0) ONE card – CTC − the company's PF / ESIC = Gross, its parts, the deductions ("Not applicable" when not his), Net in hand
  List<Widget> _parts() {
    final n = (pay['now'] as Map?) ?? const {};
    final saved = pay['state'] == 'saved', month = '${pay['month'] ?? ''}', md = _n(pay['month_days']), pd = _n(n['pay_days']), upto = '${pay['upto'] ?? ''}';
    final ap = pay['applies'] is Map ? pay['applies'] as Map : null, ctc = pay['ctc'], er = (n['employer'] as Map?) ?? const {};
    final parts = ((n['parts'] as List?) ?? const []).whereType<Map>().toList(), fixed = ((n['fixed'] as List?) ?? const []).whereType<Map>().where((x) => _n(x['amount']) > 0).toList();
    final erPf = _n(er['pf']) + _n(er['edli']) + _n(er['pf_admin']), erEsic = _n(er['esic']), earned = _n(n['earned']) > 0 ? _n(n['earned']) : _n(n['gross']);
    // does it apply to him? – the server's word (rcl-hr `applies`); a server / payslip that does not say: when it has an amount
    bool on(String k, num v) => ap != null && ap[k] is bool ? ap[k] == true : v > 0;
    final pfOn = on('pf', _n(n['pf']) + _n(n['vpf']) + erPf), esicOn = on('esic', _n(n['esic']) + erEsic), ptOn = on('pt', _n(n['pt']));
    /* (3.235.0 – his words: "sujit sir new regimi dilay tr tyana not applicable yete te pn bghayla lagel"; his answer "आधी कारण शोधा, मग शब्द बरोबर करा")
     * TDS by the server's reason (rcl-hr `applies.tds_why`): off – "Not applicable" (the company's switch); noset – "Not set by HR yet" (no income-tax
     * rules for the month); zero – "₹ 0" with "nothing due this month"; an amount / the HR office's own – the amount. A server of before: as 3.233.0. */
    final tdsWhy = ap != null && ap['tds_why'] is String ? ap['tds_why'] as String : null;
    final tdsOn = tdsWhy == null ? _n(n['tds']) > 0 : tdsWhy != 'off' && tdsWhy != 'noset';
    final year = month.length >= 4 ? month.substring(0, 4) : '', extra = _n(n['extra']) + _n(n['overtime']) + _n(n['other_earn']), adjs = ((n['adjs'] as List?) ?? const []).whereType<Map>().toList(); // (3.275.0, rcl-hr step 57) adjs: his salary adjustments
    final till = !saved && !_over(pay) && upto.length >= 10 ? ' · ${_t('TILL', 'पर्यंत')} ${int.parse(upto.substring(8, 10))} ${_monShort[(int.tryParse(month.substring(5, 7)) ?? 1) - 1].toUpperCase()}' : '';
    final red = sk.tint(C.red, C.redSoft).$1;
    String minus(Object? v) => '− ${_rs(v)}';

    Widget na([String en = 'Not applicable', String mr = 'लागू नाही']) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: fillOf(sk.tint(C.slate, C.slateSoft).$2), borderRadius: BorderRadius.circular(99)),
          child: Text(en, mr: mr, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.tint(C.slate, C.slateSoft).$1)),
        );
    Widget row(String key, String en, String mr, {String v = '', bool naOn = false, Widget? chip, String sub = '', Color? color, bool indent = false, bool last = false}) => Container(
          key: Key('ms-$key'),
          padding: EdgeInsets.fromLTRB(indent ? 14 : 0, 9, 0, 9),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(en, mr: mr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: indent ? sk.muted : sk.ink)),
                if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
              ]),
            ),
            const SizedBox(width: 10),
            if (chip != null) chip else if (naOn) na() else m.Text(v, style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: color ?? sk.ink)),
          ]),
        );
    Widget band(String key, String en, String mr, String v, (Color, Color) tone, {double size = 16}) => Container(
          key: Key('ms-$key'),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          color: fillOf(tone.$2),
          child: Row(children: [
            Expanded(child: Text(en, mr: mr, style: TextStyle(fontFamily: 'Inter', fontSize: px(size), fontWeight: FontWeight.w600, color: tone.$1))),
            m.Text(v, style: TextStyle(fontFamily: 'Inter', fontSize: px(size + 1), fontWeight: FontWeight.w600, color: tone.$1)),
          ]),
        );
    final body = <Widget>[
      // the CTC of his days and the company's PF / ESIC out of it (none for a day's rate – it has no CTC)
      if (ctc != null) ...[
        Container(
          key: const Key('ms-ctc'),
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 9),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                m.Text('CTC', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                m.Text(pd >= md ? _t('${_rs(ctc)} a month', 'महिन्याला ${_rs(ctc)}') : _t('${_rs(ctc)} a month · for ${_days(pd)} days', 'महिन्याला ${_rs(ctc)} · ${_days(pd)} दिवसांचा'),
                    key: const Key('ms-ctc-month'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
              ]),
            ),
            m.Text(_rs(earned + erPf + erEsic), style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, color: sk.ink)),
          ]),
        ),
        row('er-pf', 'PF – employer', 'PF – कंपनी', v: minus(erPf), naOn: !pfOn, color: red),
        row('er-esic', 'ESIC – employer', 'ESIC – कंपनी', v: minus(erEsic), naOn: !esicOn, color: red, last: true),
      ],
      band('gross', 'Gross salary', 'Gross पगार', _rs(earned), sk.tint(C.gold, C.inset)),
      for (final (i, p) in parts.indexed) row('part-$i', '${p['name']}', '${p['name']}', v: _rs(p['amount']), indent: true, last: i == parts.length - 1 && extra <= 0 && _n(n['adj_add']) <= 0 && _n(n['adj_days_ded']) <= 0),
      if (extra > 0 || _n(n['adj_add']) > 0 || _n(n['adj_days_ded']) > 0) ...[
        if (_n(n['extra']) > 0) row('extra', 'Extra days', 'जादा दिवस', v: '+ ${_rs(n['extra'])}'),
        if (_n(n['overtime']) > 0) row('ot', 'Overtime', 'Overtime', v: '+ ${_rs(n['overtime'])}'),
        if (_n(n['other_earn']) > 0) row('other-earn', 'Other earning', 'इतर कमाई', v: '+ ${_rs(n['other_earn'])}'),
        for (final (i, a) in adjs.indexed)
          if ('${a['kind']}' != 'ded_amount') row('adj-$i', '${a['name']}', '${a['name']}', v: '${a['kind'] == 'ded_days' ? '−' : '+'} ${_rs(a['amount'])}', sub: '${a['no'] ?? ''}${_n(a['days']) > 0 ? _t(' · ${a['days']} days', ' · ${a['days']} दिवस') : ''}', color: a['kind'] == 'ded_days' ? red : null),
        band('total-earned', 'Total earned', 'एकूण कमाई', _rs(n['gross']), sk.tint(C.gold, C.inset), size: 15),
      ],
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 2),
        child: Text('DEDUCTIONS', mr: 'कपात', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: .8, color: sk.muted)),
      ),
      row('pf', 'PF – employee', 'PF – कर्मचारी', v: minus(_n(n['pf']) + _n(n['vpf'])), naOn: !pfOn, color: red),
      row('esic', 'ESIC – employee', 'ESIC – कर्मचारी', v: minus(n['esic']), naOn: !esicOn, color: red),
      row('pt', 'Professional Tax', 'Professional Tax', v: minus(n['pt']), naOn: !ptOn, color: red),
      if (_n(n['lwf']) > 0) row('lwf', 'LWF', 'LWF', v: minus(n['lwf']), color: red),
      row('tds', 'TDS (income tax)', 'TDS (income tax)', v: tdsWhy == 'zero' ? _rs(0) : minus(n['tds']), naOn: !tdsOn, color: tdsWhy == 'zero' ? sk.ink : red,
          chip: tdsWhy == 'noset' ? KeyedSubtree(key: const Key('ms-tds-noset'), child: na('Not set by HR yet', 'HR ने अजून set केले नाही')) : null,
          sub: tdsWhy == 'zero' ? _t('Nothing due this month', 'या महिन्यात काही कापले जात नाही') : ''),
      for (final (i, x) in fixed.indexed) row('fx-$i', '${x['name']}', '${x['name']}', v: minus(x['amount']), sub: _t('fixed – every month', 'ठरलेले – दर महिन्याला'), color: red),
      for (final (i, a) in adjs.indexed)
        if ('${a['kind']}' == 'ded_amount') row('adjd-$i', '${a['name']}', '${a['name']}', v: minus(a['amount']), sub: '${a['no'] ?? ''}', color: red),
      if (_n(n['advance']) > 0)
        row('adv', 'Salary advance', 'पगार advance', v: minus(n['advance']), sub: '${n['advance_on'] ?? ''}'.isEmpty ? '' : _t('given on ${_dmy('${n['advance_on']}')}', '${_dmy('${n['advance_on']}')} ला दिला'), color: red),
      if (_n(n['loan']) > 0) // (3.258.0 – "loan amount salary tun deduct hoil")
        row('loan', 'Loan', 'Loan', v: minus(n['loan']), sub: '${n['loan_on'] ?? ''}'.isEmpty ? '' : _t('given on ${_dmy('${n['loan_on']}')}', '${_dmy('${n['loan_on']}')} ला दिले'), color: red),
      if (_n(n['other_ded']) > 0) row('oth', 'Other deduction', 'इतर कपात', v: minus(n['other_ded']), color: red),
      band('ded', 'Total deductions', 'एकूण कपात', minus(n['deductions']), sk.tint(C.red, C.redSoft), size: 15.5),
    ];
    return [
      Container(
        key: const Key('ms-card'),
        clipBehavior: Clip.antiAlias,
        decoration: sk.box(radius: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          // the month, LIVE / SAVED and the days paid
          Container(
            key: const Key('ms-hero'),
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
            decoration: BoxDecoration(
              gradient: sk.dark
                  ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.card, C.inset])
                  : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.brand, C.brandLift]),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                    child: m.Text('${_t(_mName(month).toUpperCase(), _mName(month).toUpperCase())} $year$till',
                        key: const Key('ms-month'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: .7, color: _soft))),
                const SizedBox(width: 6),
                _stateChip(saved, over: _over(pay), key: const Key('ms-state')),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: md > 0 ? (pd / md).clamp(0.0, 1.0).toDouble() : 0, minHeight: 6, backgroundColor: const Color(0x24FFFFFF), color: C.goldOnBrand),
              ),
              const SizedBox(height: 6),
              m.Text(_t('${_days(pd)} of ${_days(md)} days paid', '${_days(md)} पैकी ${_days(pd)} पगारी दिवस'), key: const Key('ms-sub'), style: const TextStyle(fontSize: 14, color: Colors.white)),
            ]),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body)),
          // Net in hand
          Container(
            key: const Key('ms-net-row'),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            color: C.brand,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Net in hand', mr: 'हातात येणारा पगार', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                  m.Text('${pdfAmount(_n(n['gross']).round())} − ${pdfAmount(_n(n['deductions']).round())}${saved || _over(pay) ? '' : _t(' · so far', ' · आतापर्यंत')}',
                      key: const Key('ms-net-how'), style: const TextStyle(fontSize: 13, color: _soft)),
                ]),
              ),
              FittedBox(fit: BoxFit.scaleDown, child: _goldAmount(_rs(n['net']), key: const Key('ms-net'), size: 28)),
            ]),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, DS.s3, 4, 0),
        child: m.Text(
            saved
                ? _t('The salary HR saved for ${_mName(month)}.', 'HR ने ${_mName(month)} साठी save केलेला पगार.')
                : _over(pay)
                    ? _t('Final after HR approval. Extra days are added by HR when the month is verified.', 'HR मंजुरीनंतर अंतिम. महिना verify करताना जादा दिवस HR जोडते.')
                : _t('Final after HR approval at the month end. Extra days are added by HR when the month is verified.', 'महिन्याच्या शेवटी HR मंजुरीनंतर अंतिम. जादा दिवस HR महिना verify करताना जोडते.'),
            key: const Key('ms-note'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.45, color: sk.muted)),
      ),
    ];
  }
}
