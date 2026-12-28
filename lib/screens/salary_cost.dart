/// (3.262.0 – his words of 28-12-2026: "The list of assets and its values should be attached. Also if accommodation is given the rent should also be added …
/// If driver is given then salary of that driver should be added. Direct salary = the one company pays directly into accounts. Indirect salary =
/// accommodation + cars + driver + add any of any"; his approved picture 1; "ho swatachi swatala disu de") DIRECT + INDIRECT SALARY AND THE ASSETS WITH HIM
/// – counted by rcl-hr (`lib/indirect.js`), nothing of it by the app, nothing of it kept on the phone. It is never a part of the pay, the payslip or the CTC.
///  · [CostScreen] – the picture: Total cost a month (direct | indirect as one bar), Direct salary (in his bank account · PF, ESIC, tax), Indirect salary
///    (accommodation, car, driver … each with its why), the assets with him and their value (one-time – never added to the month);
///  · [costCard] – its short card: My team › a person › Salary (`tvPayOne` `cost`), and the employee's own Salary page ([ownCost]: `myPayLive` `direct` +
///    `myCost`). An HR server of before, nothing given to him: no card.
library;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import 'hr_me.dart' show kMeSky;
import 'my_assets.dart' show assetLook, rupees;

String _t(String en, String mr) => Lang.i.pair(en, mr);
num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String _s(Object? v) => '${v ?? ''}';
String _rs(Object? v) => rupees(_n(v).round());
String _dmy(Object? v) => _s(v).length >= 10 ? '${_s(v).substring(8, 10)}-${_s(v).substring(5, 7)}-${_s(v).substring(0, 4)}' : _s(v);
Map _m(Object? v) => v is Map ? v : const {};
List<Map> _l(Object? v) => [for (final x in (v as List? ?? const []).whereType<Map>()) x];
const _mon = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
String _month(Object? ym) => _s(ym).length >= 7 ? '${_mon[(int.tryParse(_s(ym).substring(5, 7)) ?? 1) - 1]} ${_s(ym).substring(0, 4)}' : '';
const _blue = Color(0xFF7FA6F5), _gold = Color(0xFFE6B94E), _goldInk = Color(0xFFF2C75C), _soft = Color(0xFFC9D3EE);

/// Is there anything beside the salary itself – something given to him, or an asset with him?
bool hasCost(Object? cost) => cost is Map && (_n(_m(cost['indirect'])['total']) > 0 || _l(_m(cost['indirect'])['list']).isNotEmpty || _l(_m(cost['assets'])['list']).isNotEmpty);

/// The employee's own: his direct salary as his pay says it ([pay] = `myPayLive`) and what `myCost` says. Null: nothing of it is shown.
Map? ownCost(Map pay, Map mine) {
  if (mine['ok'] != true) return null;
  final d = pay['direct'] is Map ? pay['direct'] as Map : null, c = {'month': mine['month'], 'direct': d, 'indirect': _m(mine['indirect']), 'assets': _m(mine['assets']), 'total': _n(d?['total']) + _n(_m(mine['indirect'])['total'])};
  return hasCost(c) ? c : null;
}

(IconData, Color, Color) _look(String kind) => switch (kind) {
      'house' => (Icons.home_work_rounded, const Color(0xFFE0E9FC), const Color(0xFF1F55C4)),
      'car' => (Icons.directions_car_rounded, const Color(0xFFFFF0CC), const Color(0xFF8A5A00)),
      'driver' => (Icons.person_rounded, const Color(0xFFDDE3F3), const Color(0xFF13214A)),
      'rent' => (Icons.sim_card_rounded, const Color(0xFFE4EEF7), const Color(0xFF3F74A0)),
      _ => (Icons.add_box_rounded, const Color(0xFFE6E8EE), const Color(0xFF3A4356)),
    };

Widget _sign((IconData, Color, Color) k, {double size = 42}) {
  final (i, bg, ink) = k;
  final dark = sk.dark;
  return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: dark ? Color.alphaBlend(bg.withValues(alpha: .16), sk.card) : bg, borderRadius: BorderRadius.circular(size * .3)),
      child: Icon(i, size: size * .54, color: dark ? Color.lerp(ink, Colors.white, .55) : ink));
}

String _what(Map r) => switch (_s(r['kind'])) {
      'house' => _t('Accommodation', 'घर'),
      'car' => _t('Car', 'गाडी'),
      'driver' => _t('Driver', 'Driver'),
      'rent' => _s(r['what']),
      _ => _s(r['name']).isEmpty ? _t('Other', 'इतर') : _s(r['name']),
    };

/// what stands under a line: the house, the car – and why the amount is what it is
String _why(Map r) {
  final d = _m(r['driver']), shared = _n(r['shared']).round(), kind = _s(r['kind']), whole = _rs(r['whole']).replaceAll(' ', '\u00A0');
  return [
    if (kind == 'driver' && d.isNotEmpty) '${d['name']} (${d['code']})' else if (kind != 'other' && _s(r['name']).isNotEmpty) _s(r['name']),
    if (shared > 1) _t('$whole shared by $shared people', '$whole – $shared जणांत वाटून'),
    if (kind == 'driver' && _s(r['why']).isEmpty) _t('his salary', 'त्याचा पगार'),
    if (kind == 'rent') _t('from Assets', 'Assets मधून'),
    if (_s(r['why']).isNotEmpty) _t('no salary in HR yet', 'HR मध्ये पगार नाही'),
  ].join(' · ');
}

/// one bar: direct (blue) and indirect (gold)
Widget _bar(num a, num b) => ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
          height: 9,
          child: Row(children: [
            if (a > 0) Expanded(flex: a.round(), child: const ColoredBox(color: _blue, child: SizedBox.expand())),
            if (b > 0) Expanded(flex: b.round(), child: const ColoredBox(color: _gold, child: SizedBox.expand())),
          ])),
    );

/// The short card – pressed: all of it.
Widget costCard(BuildContext context, Map cost, {required Key key, required String name, bool mine = false}) {
  final d = _m(cost['direct']), i = _m(cost['indirect']), list = _l(_m(cost['assets'])['list']);
  Widget part(Color c, String t, Object? v) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        m.Text('$t ${_rs(v)}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted)),
      ]);
  return Material(
    color: Colors.transparent,
    child: InkWell(
      key: key,
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.of(context).push(hrRoute<void>(CostScreen(cost: cost, name: name, mine: mine))),
      child: Ink(
        decoration: sk.box(),
        padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3 + 2, DS.s4, DS.s3 + 2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text(mine ? 'Direct + indirect salary, a month' : 'Total cost a month', mr: mine ? 'Direct + indirect पगार, महिन्याला' : 'महिन्याचा एकूण खर्च', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted))),
            Icon(Icons.chevron_right_rounded, size: 20, color: sk.link),
          ]),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(_rs(cost['total']), key: const Key('cost-total'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 22, fontWeight: FontWeight.w800, color: sk.ink))),
          const SizedBox(height: DS.s2),
          _bar(_n(d['total']), _n(i['total'])),
          const SizedBox(height: DS.s2),
          Wrap(spacing: DS.s4, runSpacing: 4, children: [if (d.isNotEmpty) part(_blue, 'Direct', d['total']), part(_gold, 'Indirect', i['total'])]),
          if (list.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(_t('Assets: ${list.length} · ${_rs(_m(cost['assets'])['total'])}', 'Assets: ${list.length} · ${_rs(_m(cost['assets'])['total'])}'), style: TextStyle(fontSize: 12.5, color: sk.muted))),
        ]),
      ),
    ),
  );
}

class CostScreen extends StatelessWidget {
  const CostScreen({super.key, required this.cost, required this.name, this.mine = false});
  final Map cost;
  final String name;

  /// his own page (My salary) – "you", not "he"
  final bool mine;

  Widget _head(IconData i, Color c, String en, String mr, [String end = '']) => Padding(
        padding: const EdgeInsets.only(top: DS.s2, bottom: DS.s1),
        child: Row(children: [
          Icon(i, size: 21, color: c),
          const SizedBox(width: DS.s2 + 2),
          Expanded(child: Text(en, mr: mr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink))),
          if (end.isNotEmpty) m.Text(end, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink)),
        ]),
      );

  Widget _line(Widget? lead, String a, String b, String v, {Key? key, bool last = false, bool red = false}) => Container(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [
          if (lead != null) ...[lead, const SizedBox(width: DS.s3)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(a, style: TextStyle(fontSize: 14, fontWeight: lead == null ? FontWeight.w500 : FontWeight.w700, color: lead == null ? sk.muted : sk.ink, height: 1.25)),
              if (b.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(b, style: TextStyle(fontSize: 12.5, color: red ? (sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E)) : sk.muted, height: 1.3))),
            ]),
          ),
          const SizedBox(width: DS.s3),
          m.Text(v, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), d = _m(cost['direct']), i = _m(cost['indirect']), a = _m(cost['assets']), lines = _l(i['list']), things = _l(a['list']);
    final split = d['bank'] != null, blueInk = sk.dark ? _blue : const Color(0xFF1F55C4), goldInk = sk.dark ? _goldInk : const Color(0xFF8A5A00);
    Widget dot(Color c, String t, Object? v) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          m.Text('$t ${_rs(v)}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c == _gold ? _goldInk : Colors.white)),
        ]);
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: mine ? 'Direct + indirect' : name, mr: mine ? 'Direct + indirect' : name, height: 64),
      body: ListView(key: const Key('cost-page'), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        Container(
          padding: const EdgeInsets.fromLTRB(DS.s5, DS.s4, DS.s5, DS.s4),
          decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0C1533), Color(0xFF1D3478)]), borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: m.Text(mine ? _t('Direct + indirect, a month', 'Direct + indirect, महिन्याला') : _t('Total cost a month', 'महिन्याचा एकूण खर्च'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _soft))),
              m.Text(_month(cost['month']), style: const TextStyle(fontSize: 12.5, color: _soft)),
            ]),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(_rs(cost['total']), key: const Key('cost-all'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 27, fontWeight: FontWeight.w800, color: _goldInk))),
            const SizedBox(height: DS.s3),
            _bar(_n(d['total']), _n(i['total'])),
            const SizedBox(height: DS.s2 + 2),
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: DS.s4, runSpacing: 4, children: [if (d.isNotEmpty) dot(_blue, 'Direct', d['total']), dot(_gold, 'Indirect', i['total'])]),
          ]),
        ),
        const SizedBox(height: DS.s3),
        hrCard(key: const Key('cost-direct'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s2), [
          _head(Icons.account_balance_rounded, blueInk, 'Direct salary', 'Direct पगार', d.isEmpty ? '' : _rs(d['total'])),
          if (d.isEmpty)
            _line(null, _t('No salary in HR yet, so no amount.', 'HR मध्ये अजून पगार नाही, म्हणून रक्कम नाही.'), '', '–', last: true)
          else if (!split)
            _line(null, _t('Salary of a month', 'महिन्याचा पगार'), '', _rs(d['total']), last: true)
          else ...[
            _line(null, mine ? _t('In your bank account', 'तुमच्या bank खात्यात') : _t('In his bank account', 'त्याच्या bank खात्यात'), '', _rs(d['bank']), key: const Key('cost-bank')),
            _line(null, 'PF, ESIC, tax', '', _rs(d['gov']), key: const Key('cost-gov'), last: true),
          ],
          Padding(padding: const EdgeInsets.only(bottom: DS.s1), child: Text('A full month. The salary slip says what is paid.', mr: 'पूर्ण महिन्याचा. प्रत्यक्ष पगार salary slip मध्ये असतो.', style: TextStyle(fontSize: 12, color: sk.faint, height: 1.35))),
        ]),
        const SizedBox(height: DS.s3),
        hrCard(key: const Key('cost-indirect'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s2), [
          _head(Icons.home_work_rounded, goldInk, 'Indirect salary', 'Indirect पगार', _rs(i['total'])),
          if (lines.isEmpty) _line(null, _t('Nothing is given.', 'काही दिलेले नाही.'), '', '–', last: true),
          for (final (k, r) in lines.indexed) _line(_sign(_look(_s(r['kind']))), _what(r), _why(r), _rs(r['amount']), key: Key('cost-i-$k'), last: k == lines.length - 1, red: _s(r['why']).isNotEmpty),
        ]),
        const SizedBox(height: DS.s3),
        hrCard(key: const Key('cost-assets'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s2), [
          _head(Icons.devices_rounded, sk.link, mine ? 'Assets with you' : 'Assets with him', mine ? 'तुमच्याकडचे assets' : 'त्याच्याकडचे assets', things.isEmpty ? '' : _rs(a['total'])),
          if (things.isEmpty) _line(null, _t('Nothing is given.', 'काही दिलेले नाही.'), '', '–', last: true),
          for (final (k, x) in things.indexed)
            _line(_sign(assetLook(_s(x['type']))), _s(x['name']).isEmpty ? _s(x['type_name']) : _s(x['name']), [_s(x['about']), if (_s(x['given_on']).isNotEmpty) _t('given ${_dmy(x['given_on'])}', '${_dmy(x['given_on'])} ला दिले')].where((v) => v.isNotEmpty).join(' · '),
                x['value'] == null ? '–' : _rs(x['value']), key: Key('cost-a-$k'), last: k == things.length - 1),
          if (things.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s1), child: Text('The value is one-time – it is not added to the month.', mr: 'ही एकदाची किंमत आहे – महिन्यात मिळवलेली नाही.', style: TextStyle(fontSize: 12, color: sk.faint, height: 1.35))),
        ]),
      ]),
    );
  }
}
