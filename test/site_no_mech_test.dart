// (3.204.0 – his words of 09-12-2026 with a picture of "This site is not set up (TSP)": "jr tya site la mechanical nahi tr mg tith mechanical hr
// as don ka option yetey ani ha error nkoy je modual chalu aahe tyat gheun jaude … error ale tr ka ale he pn samjaw … web warun site open hote
// HR madhun mg app amdhe pn hoyla haw") a site Mechanical has not set up (made for HR only), listed with Mechanical by a Portal of before:
// the app opens it in HR – no error; with nothing else there – why, in plain words; his other sites as before. Made-up data.
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart' show ApiError;
import 'package:rcl_mobile/core/session.dart';

import 'fake_server.dart';
import 'screens_test.dart' show make;

void main() {
  test('Mechanical refused the site: it opens in HR – Mechanical and the Store left out of it; no error', () async {
    final srv = FakeServer()..tspSite = 'hr';
    final s = make(srv);
    await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
    final tsp = s.sites.firstWhere((x) => x.code == 'TSP');
    expect(tsp.modules.map((m) => m.key).toList(), ['mechanical', 'store', 'hr'], reason: 'as a Portal of before lists it');
    await s.chooseSite('TSP');
    expect(srv.calls.where((c) => c.startsWith('mech:ssoLogin')).length, 1, reason: 'Mechanical was asked once');
    expect(s.stage, Stage.ready);
    expect(s.error, isEmpty, reason: 'no error');
    expect(s.site?.code, 'TSP');
    expect(s.hrOnly, isTrue, reason: 'the site opens in HR');
    expect(s.sites.firstWhere((x) => x.code == 'TSP').modules.map((m) => m.key).toList(), ['hr'], reason: 'its card shows HR only now');
    // his other sites as before
    await s.chooseSite('S1');
    expect([s.stage, s.site?.code, s.hrOnly], [Stage.ready, 'S1', false]);
  });

  test('Mechanical refused the site and he has nothing else there: back to his sites with why, in plain words; the site is off the list', () async {
    final srv = FakeServer()..tspSite = 'mech';
    final s = make(srv);
    await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
    await s.chooseSite('TSP');
    expect(s.stage, Stage.pickSite);
    expect(s.error, contains('Tamalwadi Solar project has no Mechanical yet – only Sketchline sets up its database'));
    expect(s.error, isNot(contains('This site is not set up')), reason: 'not the server\'s bare words');
    expect(s.sites.any((x) => x.code == 'TSP'), isFalse);
  });

  test('which refusals count: Mechanical\'s "not set up", the Portal\'s "noaccess" – no other', () {
    expect(mechNotThere(ApiError('This site is not set up (TSP).')), isTrue);
    expect(mechNotThere(ApiError('This cannot be opened here.', code: 'noaccess')), isTrue);
    expect(mechNotThere(ApiError('Wrong password.')), isFalse);
    expect(mechNotThere(ApiError('No network.', code: 'net')), isFalse);
  });
}
