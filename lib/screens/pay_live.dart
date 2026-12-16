/* (3.226.0 – his words of 16-12-2026: "ajun aplela attendace madehch employee la live tyachi salary disat rahil with all pf asel tr pt te sagle";
 * his picture Salary_live approved: "yess he asach haway") MY SALARY – THIS MONTH SO FAR, on top of the month in Attendance:
 *   – what comes in hand for the days paid so far, the days paid of the month, what he earned, PF, ESIC, Professional Tax (LWF, TDS, an advance,
 *     another deduction – when there are), in hand so far; "How it is counted" – his monthly CTC, the Gross of a month, each part × days paid ÷
 *     the month's days, each deduction with how, the company's PF / ESIC beside it (never from his pay), a full month's salary;
 *   – a month whose salary is saved: its payslip ("Saved").
 * rcl-hr `myPayLive` { month } – his own, read only, counted by the server's own salary rules; `on: false` (no Payroll settings in force, no
 * approved salary) = no card. Nothing is kept on the phone.
 * (3.228.0 – his words of 16-12-2026: "ata he fix set krta yawe ani he pratekaceh pagaratun deduct oil") a fixed deduction of the company's Salary
 *   structure (e.g. Other Charges) – `fixed` [{ name, amount }] – is a line of its own by its name, after TDS. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/attend_pdf.dart' show pdfAmount;
import '../ui/hr_look.dart' show monthName;
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'leave.dart' show leaveHero;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _rs(Object? v) => '₹ ${pdfAmount((v is num ? v : num.tryParse('${v ?? ''}') ?? 0).round())}';
num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String _days(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';
const _monFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _monShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// The month's own name ("December"), and "1 – 15 Dec"
String _mName(String ym) => ym.length >= 7 ? _monFull[(int.tryParse(ym.substring(5, 7)) ?? 1) - 1] : ym;
String _span(String ym, String upto) => upto.length >= 10 ? '1 – ${int.parse(upto.substring(8, 10))} ${_monShort[(int.tryParse(ym.substring(5, 7)) ?? 1) - 1]}' : '';

/// The card; null when there is nothing to show.
Widget? payLiveCard(BuildContext context, Map pay) {
  if (pay['on'] != true || pay['now'] is! Map) return null;
  final n = pay['now'] as Map, saved = pay['state'] == 'saved', month = '${pay['month'] ?? ''}', md = _n(pay['month_days']), pd = _n(n['pay_days']);
  final upto = '${pay['upto'] ?? ''}', live = !saved && upto.isNotEmpty && upto == '${pay['today'] ?? ''}';
  const goldText = Color(0xFFF3D889), soft = Color(0xFFC9D3EE);
  Widget line(String key, String en, String mr, String v, {bool tot = false, Color? c}) => Padding(
        key: Key('pl-$key'),
        padding: EdgeInsets.only(top: tot ? 9 : 5),
        child: Row(children: [
          Expanded(child: Text(en, mr: mr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: tot ? 14.5 : 13.5, fontWeight: tot ? FontWeight.w800 : FontWeight.w500, color: tot ? goldText : Colors.white))),
          m.Text(v, style: TextStyle(fontSize: tot ? 15 : 13.5, fontWeight: tot ? FontWeight.w800 : FontWeight.w600, color: c ?? (tot ? goldText : Colors.white))),
        ]),
      );
  String minus(Object? v) => _n(v) > 0 ? '− ${_rs(v)}' : _rs(0);
  final pf = _n(n['pf']) + _n(n['vpf']);
  return leaveHero(
    key: const Key('pl-card'),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Expanded(
          child: m.Text(
              saved ? _t('MY SALARY – ${_mName(month).toUpperCase()}', 'माझा पगार – ${_mName(month).toUpperCase()}') : live ? _t('MY SALARY – ${_mName(month).toUpperCase()} SO FAR', 'माझा पगार – ${_mName(month).toUpperCase()} आतापर्यंत') : _t('MY SALARY – ${_mName(month).toUpperCase()}', 'माझा पगार – ${_mName(month).toUpperCase()}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .6, color: soft)),
        ),
        Container(
          key: const Key('pl-state'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: saved ? goldText : const Color(0xFF58D68D))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (!saved) Container(width: 7, height: 7, margin: const EdgeInsets.only(right: 5), decoration: const BoxDecoration(color: Color(0xFF58D68D), shape: BoxShape.circle)),
            m.Text(saved ? _t('SAVED', 'SAVED') : _t('LIVE', 'LIVE'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: saved ? goldText : const Color(0xFF7BE3A7))),
          ]),
        ),
      ]),
      const SizedBox(height: 6),
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBEBB5), Color(0xFFE6B94E), Color(0xFFB8860B)], stops: <double>[0, .6, 1]).createShader(r),
        child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(_rs(n['net']), key: const Key('pl-net'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1))),
      ),
      const SizedBox(height: 4),
      m.Text(
          saved
              ? _t('in hand – ${_days(pd)} paid days of ${_days(md)}', 'हातात – ${_days(md)} पैकी ${_days(pd)} पगारी दिवस')
              : live
                  ? _t('in hand for ${_days(pd)} of ${_days(md)} days paid so far (${_span(month, upto)})', 'आतापर्यंतच्या ${_days(md)} पैकी ${_days(pd)} पगारी दिवसांचे हातात (${_span(month, upto)})')
                  : _t('in hand for ${_days(pd)} of ${_days(md)} days paid – not saved yet', '${_days(md)} पैकी ${_days(pd)} पगारी दिवसांचे हातात – अजून save नाही'),
          key: const Key('pl-sub'),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: soft)),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(value: md > 0 ? (pd / md).clamp(0.0, 1.0).toDouble() : 0, minHeight: 6, backgroundColor: const Color(0x24FFFFFF), color: const Color(0xFFF2CC62)),
      ),
      const SizedBox(height: 6),
      line('gross', 'Earned (gross)', 'कमावलेला (gross)', _rs(n['gross'])),
      line('pf', 'PF (you)', 'PF (तुमचा)', minus(pf)),
      line('esic', 'ESIC', 'ESIC', _n(n['esic']) > 0 ? minus(n['esic']) : _t('not for you', 'लागू नाही'), c: _n(n['esic']) > 0 ? null : soft),
      line('pt', 'Professional Tax', 'Professional Tax', minus(n['pt'])),
      if (_n(n['lwf']) > 0) line('lwf', 'LWF', 'LWF', minus(n['lwf'])),
      if (_n(n['tds']) > 0) line('tds', 'TDS (income tax)', 'TDS (income tax)', minus(n['tds'])),
      for (final (i, x) in ((n['fixed'] as List?) ?? const []).whereType<Map>().indexed)
        if (_n(x['amount']) > 0) line('fx-$i', '${x['name']}', '${x['name']}', minus(x['amount'])),
      if (_n(n['advance']) > 0) line('adv', 'Salary advance', 'पगार advance', minus(n['advance'])),
      if (_n(n['other_ded']) > 0) line('oth', 'Other deduction', 'इतर कपात', minus(n['other_ded'])),
      Container(margin: const EdgeInsets.only(top: 8), height: 1, color: const Color(0x29FFFFFF)),
      line('in', saved ? 'In hand' : 'In hand so far', saved ? 'हातात' : 'आतापर्यंत हातात', _rs(n['net']), tot: true),
      const SizedBox(height: 4),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          key: const Key('pl-how'),
          onPressed: () => showPayHow(context, pay),
          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 44), foregroundColor: goldText),
          child: const Text('How it is counted ›', mr: 'कसा मोजला ›', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: goldText)),
        ),
      ),
    ]),
  );
}

/// "How it is counted" – the whole working, in a sheet
Future<void> showPayHow(BuildContext context, Map pay) => showSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => _PayHow(pay: pay),
    );

class _PayHow extends StatelessWidget {
  const _PayHow({required this.pay});
  final Map pay;

  @override
  Widget build(BuildContext context) {
    final n = (pay['now'] as Map?) ?? const {}, f = pay['full'] is Map ? pay['full'] as Map : null, how = (pay['how'] as Map?) ?? const {};
    final saved = pay['state'] == 'saved', month = '${pay['month'] ?? ''}', md = _n(pay['month_days']), pd = _n(n['pay_days']), upto = '${pay['upto'] ?? ''}';
    final live = !saved && upto == '${pay['today'] ?? ''}', ctc = pay['ctc'];
    final fe = (f?['employer'] as Map?) ?? const {}, ne = (n['employer'] as Map?) ?? const {};
    Widget head(String en, String mr) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Text(en, mr: mr, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: .5, color: sk.ink)),
        );
    Widget row(String key, String en, String mr, String v, {String sub = '', bool neg = false, bool tot = false}) => Container(
          key: Key('ph-$key'),
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: tot ? 8 : 0),
          decoration: BoxDecoration(color: tot ? sk.link.withValues(alpha: .1) : null, border: tot ? null : Border(bottom: BorderSide(color: sk.hair))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(en, mr: mr, style: TextStyle(fontSize: 14.5, fontWeight: tot ? FontWeight.w800 : FontWeight.w500, color: sk.ink)),
                if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: 12, color: sk.muted, height: 1.35)),
              ]),
            ),
            const SizedBox(width: 10),
            m.Text(v, style: TextStyle(fontSize: 14.5, fontWeight: tot ? FontWeight.w800 : FontWeight.w700, color: neg ? C.red : sk.ink)),
          ]),
        );
    String minus(Object? v) => _n(v) > 0 ? '− ${_rs(v)}' : _rs(0);
    final full = {for (final p in ((f?['parts'] as List?) ?? const []).whereType<Map>()) '${p['name']}': p['amount']};
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .92),
      child: ListView(key: const Key('ph-sheet'), shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [ // (the sheet's own handle is above it)
        m.Text(saved ? _t('${_mName(month)} – how it was counted', '${_mName(month)} – कसा मोजला') : live ? _t('${_mName(month)} so far – how it is counted', '${_mName(month)} आतापर्यंत – कसा मोजला') : _t('${monthName(month)} – how it is counted', '${monthName(month)} – कसा मोजला'),
            style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: sk.ink)),
        const SizedBox(height: 4),
        m.Text(
            saved
                ? _t('Your saved salary · ${_days(pd)} paid days of ${_days(md)}', 'तुमचा save झालेला पगार · ${_days(md)} पैकी ${_days(pd)} पगारी दिवस')
                : _t('By your attendance of ${_span(month, upto)} · ${_days(pd)} paid days of ${_days(md)}', '${_span(month, upto)} च्या हजेरीप्रमाणे · ${_days(md)} पैकी ${_days(pd)} पगारी दिवस'),
            style: TextStyle(fontSize: 13, color: sk.muted)),
        if (ctc != null && f != null) ...[
          head('YOUR SALARY (A MONTH)', 'तुमचा पगार (एक महिना)'),
          row('ctc', 'Monthly CTC', 'महिन्याचा CTC', _rs(ctc)),
          row('gross-month', 'Gross a month', 'महिन्याचा gross', _rs(f['gross']),
              sub: [
                'CTC',
                if (_n(fe['pf']) > 0) _t('the company\'s PF ${_rs(fe['pf'])}', 'कंपनीचा PF ${_rs(fe['pf'])}'),
                if (_n(fe['esic']) > 0) _t('the company\'s ESIC ${_rs(fe['esic'])}', 'कंपनीचा ESIC ${_rs(fe['esic'])}'),
              ].join(' − ')),
        ],
        head(saved ? 'EARNED – ${_days(pd)} / ${_days(md)} DAYS' : 'EARNED SO FAR – ${_days(pd)} / ${_days(md)} DAYS', saved ? 'कमावलेला – ${_days(pd)} / ${_days(md)} दिवस' : 'आतापर्यंत कमावलेला – ${_days(pd)} / ${_days(md)} दिवस'),
        for (final (i, p) in ((n['parts'] as List?) ?? const []).whereType<Map>().indexed)
          row('part-$i', '${p['name']}', '${p['name']}', _rs(p['amount']), sub: full['${p['name']}'] == null || saved ? '' : '${_rs(full['${p['name']}'])} × ${_days(pd)} / ${_days(md)}'),
        if (((n['parts'] as List?) ?? const []).isEmpty) row('earned', 'Earned for the days', 'दिवसांचा पगार', _rs(n['earned'])),
        if (_n(n['extra']) > 0) row('extra', 'Extra days', 'जादा दिवस', _rs(n['extra'])),
        if (_n(n['overtime']) > 0) row('ot', 'Overtime', 'Overtime', _rs(n['overtime'])),
        if (_n(n['other_earn']) > 0) row('other-earn', 'Other earning', 'इतर कमाई', _rs(n['other_earn'])),
        row('gross', 'Earned (gross)', 'कमावलेला (gross)', _rs(n['gross']), tot: true),
        head('TAKEN FROM IT', 'त्यातून कापले'),
        row('pf', 'PF – you', 'PF – तुमचा', minus(_n(n['pf']) + _n(n['vpf'])), sub: '${how['pf'] ?? ''}', neg: _n(n['pf']) > 0),
        row('esic', 'ESIC', 'ESIC', minus(n['esic']), sub: '${how['esic'] ?? ''}', neg: _n(n['esic']) > 0),
        row('pt', 'Professional Tax', 'Professional Tax', minus(n['pt']), sub: '${how['pt'] ?? ''}', neg: _n(n['pt']) > 0),
        if (_n(n['lwf']) > 0) row('lwf', 'LWF', 'LWF', minus(n['lwf']), neg: true),
        row('tds', 'TDS', 'TDS', minus(n['tds']), sub: '${how['tds'] ?? ''}', neg: _n(n['tds']) > 0),
        for (final (i, x) in ((n['fixed'] as List?) ?? const []).whereType<Map>().indexed)
          if (_n(x['amount']) > 0) row('fx-$i', '${x['name']}', '${x['name']}', minus(x['amount']), sub: _t('a fixed deduction every month', 'दर महिन्याची ठराविक कपात'), neg: true),
        if (_n(n['advance']) > 0) row('adv', 'Salary advance', 'पगार advance', minus(n['advance']), neg: true),
        if (_n(n['other_ded']) > 0) row('oth', 'Other deduction', 'इतर कपात', minus(n['other_ded']), neg: true),
        row('net', saved ? 'In hand' : 'In hand so far', saved ? 'हातात' : 'आतापर्यंत हातात', _rs(n['net']), tot: true),
        if (_n(ne['pf']) > 0 || _n(ne['esic']) > 0) ...[
          head('THE COMPANY PAYS (NOT FROM YOUR PAY)', 'कंपनी भरते (तुमच्या पगारातून नाही)'),
          if (_n(ne['pf']) > 0) row('er-pf', 'PF – company', 'PF – कंपनी', _rs(ne['pf'])),
          if (_n(ne['esic']) > 0) row('er-esic', 'ESIC – company', 'ESIC – कंपनी', _rs(ne['esic'])),
        ],
        const SizedBox(height: 12),
        m.Text(
            saved
                ? _t('This is your saved salary of the month (its payslip).', 'हा या महिन्याचा save झालेला पगार आहे (त्याची salary slip).')
                : [
                    if (f != null) _t('If every day to ${md.round()} ${_monShort[(int.tryParse(month.substring(5, 7)) ?? 1) - 1]} is paid: gross ${_rs(f['gross'])}, in hand ${_rs(f['net'])}.', 'महिन्याचे सगळे दिवस पगारी झाले तर: gross ${_rs(f['gross'])}, हातात ${_rs(f['net'])}.'),
                    _t('Worked out live from your attendance – extra days are added by the HR office when the month is verified; the final salary is the one HR saves at the end of the month.',
                        'तुमच्या हजेरीवरून live मोजलेला – जादा दिवस HR office महिना verify करताना जोडते; अंतिम पगार HR महिन्याच्या शेवटी save करते तोच.'),
                  ].join(' '),
            key: const Key('ph-note'),
            style: TextStyle(fontSize: 12.5, height: 1.45, color: sk.muted)),
      ]),
    );
  }
}
