/* (3.224.0, Mechanical update-355 – his words: "ASE NKO AHE EK EK NKO LOG BOKK MADHECH ENTRY KRTA YAWI EK KAM KR ASSET MADEHCH OVERTIME ASA OPTION DE";
 * his pick: the tick in Asset Master, the rate the BOQ's) "Overtime – Paid per hour": who may have its hours typed on a KM entry (the web's otOn),
 * the change list of an edit, Edit selected as Yes / No. Made-up machinery only. */
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/assets.dart';
import 'package:rcl_mobile/core/session.dart';

void main() {
  Map<String, dynamic> car({bool? ot, List<String> modes = const ['KM'], String fmt = 'A'}) =>
      {'id': 'OTX-1', 'no': 'OTX-1', 'type': 'Car', 'modes': modes, 'worksOn': modes, 'unit': modes.first, 'lbFormat': fmt, if (ot != null) 'overtime': ot};

  test('otOn: ticked, by KM, a KM meter, not a water tanker – else as before', () {
    expect(Machine(car(ot: true)).otOn('KM'), true);
    expect(Machine(car()).otOn('KM'), false, reason: 'not ticked (an app of before, a server of before): nothing changes');
    expect(Machine(car(ot: false)).otOn('KM'), false);
    expect([for (final w in ['Hrs', 'KM + Hrs', 'Time', 'Trip', 'Idle', 'Holiday', 'Breakdown']) Machine(car(ot: true, modes: ['KM', 'Hrs', 'KM + Hrs'])).otOn(w)], everyElement(false));
    expect(Machine(car(ot: true, modes: ['Hrs'])).otOn('KM'), false, reason: 'no KM meter');
    expect(Machine(car(ot: true, modes: ['Trip'], fmt: 'I')).otOn('KM'), false, reason: 'a water tanker');
  });

  test('an edit: "Overtime" No → Yes shown first; not sent (an app of before) – not a change', () {
    final before = car();
    expect(masterChanges(before, {...before, 'overtime': 'Yes'}).where((c) => c.$1 == 'Overtime').toList(), [('Overtime', 'No', 'Yes')]);
    expect(masterChanges({...before, 'overtime': true}, {...before, 'overtime': 'No'}).where((c) => c.$1 == 'Overtime').toList(), [('Overtime', 'Yes', 'No')]);
    expect(masterChanges({...before, 'overtime': true}, {...before, 'overtime': 'Yes'}).where((c) => c.$1 == 'Overtime'), isEmpty);
    final noKey = {...before}..remove('overtime');
    expect(masterChanges({...before, 'overtime': true}, noKey).where((c) => c.$1 == 'Overtime'), isEmpty);
  });

  test('Edit selected: Overtime as Yes / No – the same: shown; different: kept unless picked; only a real change is sent', () {
    final a = car(ot: true), b = {...car(), 'id': 'OTX-2', 'no': 'OTX-2'};
    expect(kMeFields.any((f) => f.key == 'overtime' && f.kind == 'pick' && f.options.join('/') == 'Yes/No'), true);
    final same = meCommon([a, {...a, 'id': 'OTX-3'}]);
    expect(same['overtime'], (same: true, v: 'Yes'));
    expect(meChanges(same, {'overtime': 'Yes'}, '2026-12-16').containsKey('overtime'), false);
    expect(meChanges(same, {'overtime': 'No'}, '2026-12-16')['overtime'], 'No');
    final mixed = meCommon([a, b]);
    expect(mixed['overtime'], (same: false, v: ''));
    expect(meChanges(mixed, {'overtime': ''}, '2026-12-16').containsKey('overtime'), false, reason: 'different – each keeps its own');
    expect(meChanges(mixed, {'overtime': 'Yes'}, '2026-12-16')['overtime'], 'Yes');
  });
}
