/* (3.179.0, Mechanical update-302) FUEL AVERAGE – ACTION: the list, one machinery's actions and history, the mail's settings (the Head
 * Office), the owners without an e-mail offered once at a sign-in – filled or "Later"; a new vendor needs its e-mail. The pretend
 * server (fake_server.dart) answers avgBoard / avgAct / avgMailSet / vendorEmailGaps / vendorEmailsSave. */
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/avg_actions.dart';

import 'fake_server.dart';

Future<void> settle(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> net(WidgetTester t, [int ms = 1000]) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await settle(t, ms);
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await settle(t, 400);
}

Session make(FakeServer srv) => Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client))
  ..api.keep.write('ai_consent_ok', '1')
  ..api.keep.write(Session.kCompany, 'RCL')
  ..companyCode = 'RCL'
  ..clock = () => DateTime(2026, 10, 14, 10, 30);

Future<Session> ready(WidgetTester t, FakeServer srv) async {
  final s = make(srv);
  await t.runAsync(() async {
    await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
    await s.chooseSite('S1');
  });
  if (s.siteHome) s.pickModule('mechanical');
  return s;
}

void phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 6600);      // (a long screen: a list builds only what is on the screen – everything of these screens is)
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

Map<String, dynamic> board({bool head = true}) => {
      'ok': true, 'today': '2026-10-14', 'period': {'from': '2026-09-14', 'to': '2026-10-13'}, 'head': head, 'me': 'sujit@rcl.test', 'pauseMax': 30,
      'found': ['Leakage', 'Injector / pump', 'Meter not working', 'Wrong entry', 'Operator', 'Other'],
      'set': {'on': true, 'at': '08:00', 'when': 'bad', 'own': ['mech@rcl.test'], 'copy': <dynamic>[], 'trial': true},
      'mailMissing': '', 'people': [{'email': 'mech@rcl.test', 'name': 'Site Mechanical'}, {'email': 'ws@rcl.test', 'name': 'Workshop'}], 'staff': [{'email': 'mech@rcl.test', 'name': 'Site Mechanical'}, {'email': 'ws@rcl.test', 'name': 'Workshop'}],
      'rows': [
        {'no': 'DM-TIP-01', 'key': 'DMTIP01', 'type': 'Tipper', 'owner': 'Demo Transport', 'ownership': 'Hired', 'actual': '0.93 km/L', 'standard': '2 km/L', 'pct': 115, 'diff': 516, 'need': 446, 'code': 'bad', 'mailTo': 'owner', 'email': 'owner@demo.test',
          'oKm': 12410, 'cKm': 13301.5, 'oHr': '', 'cHr': '', 'oDate': '2026-09-14', 'cDate': '2026-10-13', 'km': 891.5, 'hr': '', 'fuel': 962, 'fills': 12, 'last': {'date': '2026-10-12', 'qty': 75, 'km': 13262, 'hr': ''}},
        {'no': 'DM-TIP-03', 'key': 'DMTIP03', 'type': 'Tipper', 'owner': 'Demo Earthmovers', 'ownership': 'Hired', 'actual': '1.34 km/L', 'standard': '2 km/L', 'pct': 49, 'diff': 180, 'code': 'bad', 'mailTo': 'none'},
        // (3.182.0) every machinery of the report: one within its standard, one under it
        {'no': 'DM-TIP-08', 'key': 'DMTIP08', 'type': 'Tipper', 'owner': 'Demo Transport', 'ownership': 'Hired', 'actual': '1.94 km/L', 'standard': '2 km/L', 'pct': 3, 'diff': 20, 'need': 620, 'fuel': 640, 'fills': 10, 'code': 'ok', 'mailTo': 'owner', 'email': 'owner@demo.test', 'km': 1240, 'hr': ''},
        {'no': 'DM-GRD-10', 'key': 'DMGRD10', 'type': 'Motor Grader', 'owner': 'Demo Earthmovers', 'ownership': 'Hired', 'actual': '8.17 L/hr', 'standard': '10 L/hr', 'pct': -18, 'diff': -340, 'need': 1860, 'fuel': 1520, 'fills': 11, 'code': 'less', 'mailTo': 'none', 'km': '', 'hr': 186},
      ],
      'acts': <String, dynamic>{
        'DMTIP01': {'st': 'open', 'since': '2026-10-06', 'days': 9, 'to': '', 'toName': '', 'pause': '', 'mails': 2, 'lastMail': '2026-10-14', 'ev': [{'at': '2026-10-06T03:00:00Z', 'k': 'bad', 't': '0.98 km/L against 2 km/L – 104% more fuel', 'by': ''}]},
        'DMTIP03': {'st': 'open', 'since': '2026-10-11', 'days': 4, 'to': '', 'toName': '', 'pause': '', 'mails': 0, 'lastMail': '', 'ev': <dynamic>[]},
      },
    };

/// the app's own fonts (as the other screen tests) – the letters as wide as on the phone
Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest) {
    final loader = FontLoader(f['family'] as String);
    for (final a in f['fonts'] as List) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(loadFonts);
  setUp(forgetVendorEmailsAsked);

  testWidgets('pictures: the list, one machinery, the mail\'s settings, the owners without an e-mail', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final srv = FakeServer()..superAdmin = true;
    final b = board();
    (b['acts'] as Map)['DMTIP01'] = {
      'st': 'checking', 'since': '2026-10-06', 'days': 9, 'to': 'mech@rcl.test', 'toName': 'Site Mechanical', 'pause': '', 'mails': 2, 'lastMail': '2026-10-14',
      'ev': [
        {'at': '2026-10-13T05:30:00Z', 'k': 'remark', 't': 'Injector चे काम सांगितले, 2 दिवसात करून देतो म्हणाले', 'by': 'Site Mechanical'},
        {'at': '2026-10-11T05:30:00Z', 'k': 'assign', 't': 'Site Mechanical', 'by': 'Head Office'},
        {'at': '2026-10-10T02:30:00Z', 'k': 'mail', 't': 'Trial – to our own addresses only: mech@rcl.test', 'by': ''},
        {'at': '2026-10-06T03:00:00Z', 'k': 'bad', 't': '0.98 km/L against 2 km/L – 104% more fuel', 'by': ''},
      ],
    };
    srv.avgBoard = b;
    srv.vendorGaps = [
      {'name': 'Demo Earthmovers', 'machines': 4, 'bad': 2},
      {'name': 'Demo Cranes and Lifting Services Private Limited', 'machines': 1, 'bad': 0},
    ];
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_4_no_email_ask.png'));
    await t.tap(find.text('Fill now'));
    await net(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_5_no_email_fill.png'));
    await t.pageBack();
    await net(t);
    openAvgActions(t.element(find.byType(Scaffold).first)).ignore();
    await net(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_1_list.png'));
    await t.tap(find.byKey(const Key('avg-row-DM-TIP-01')));
    await net(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_2_machine.png'));
    await t.pageBack();
    await net(t);
    await t.tap(find.byKey(const Key('avg-set')));
    await net(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_3_mail_settings.png'));
  }, tags: ['golden']);

  testWidgets('the list (Bad first, what is being done, the mail\'s state), one machinery: a remark, given to a person, checked – what was found, the mail stopped, closed; the history', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    srv.avgBoard = board();
    srv.avgDays = {
      'ok': true, 'no': 'DM-TIP-01', 'unit': 'KM', 'period': {'from': '2026-09-14', 'to': '2026-10-13'}, 'total': {'km': 42, 'hr': 0, 'fuel': 150},
      'days': [{'date': '2026-10-02', 'km': 42, 'hr': 0, 'fuel': 80, 'logs': 1, 'fills': 1, 'flag': ''}, {'date': '2026-10-03', 'km': 0, 'hr': 0, 'fuel': 70, 'logs': 0, 'fills': 1, 'flag': 'nolog'}],
      'logs': [{'date': '2026-10-02', 'shift': 'Full Day', 'oKm': 12410, 'cKm': 12452, 'km': 42, 'oHr': '', 'cHr': '', 'hr': 0, 'driver': 'Demo Driver'}],
      'fills': [{'date': '2026-10-02', 'shift': 'Day', 'qty': 80, 'source': 'Dispenser', 'km': 12415, 'hr': '', 'id': 'DI-1'}],
    };
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    openAvgActions(t.element(find.byType(Scaffold).first)).ignore();
    await net(t);
    expect(find.byKey(const Key('avg-list')), findsOneWidget);
    expect(find.text('2 Bad'), findsOneWidget);
    expect(find.text('1 no e-mail'), findsOneWidget);
    expect(find.text('Daily mail: ON · 08:00 · trial'), findsOneWidget);
    expect(find.byKey(const Key('avg-set')), findsOneWidget, reason: 'the Head Office: the mail\'s settings');
    // (3.180.0) "Send all now": asked first, then the day's mail at once
    await t.tap(find.byKey(const Key('avg-send-all')));
    await settle(t, 600);
    expect(find.text('Send all now'), findsWidgets);
    await t.enterText(find.byKey(const Key('note-box')), 'See it this week');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect([srv.avgNowCalls, srv.avgNowNotes], [1, ['See it this week']], reason: 'his own remark goes with the mail (empty = the usual words)');
    expect(find.text('This report: 14-09-2026 to 13-10-2026 (30 days, up to yesterday)'), findsOneWidget);
    expect(find.text('Standard 2 km/L  ·  Actual 0.93 km/L'), findsOneWidget, reason: 'standard, then actual');
    // (3.182.0) every machinery with its status: extra, normal or less – with the litres
    expect(find.text('All (4)'), findsOneWidget);
    expect(find.text('Normal (1)'), findsOneWidget);
    expect(find.text('Less (1)'), findsOneWidget);
    expect(find.text('Fuel as per standard 446 L · issued 962 L'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-TIP-01')), matching: find.text('Extra 516 L')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-TIP-08')), matching: find.text('Normal')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-GRD-10')), matching: find.text('Less 340 L')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-GRD-10')), matching: find.text('no e-mail')), findsNothing, reason: 'no mail goes for it – nothing to say about its address');
    await t.tap(find.byKey(const Key('avg-tab-ok')));
    await settle(t, 300);
    expect([find.byKey(const Key('avg-row-DM-TIP-08')).evaluate().length, find.byKey(const Key('avg-row-DM-TIP-01')).evaluate().length], [1, 0]);
    await t.tap(find.byKey(const Key('avg-row-DM-TIP-08')));
    await net(t);
    expect([find.byKey(const Key('avg-do-send')).evaluate().length, find.byKey(const Key('avg-do-pause')).evaluate().length, find.byKey(const Key('avg-do-remark')).evaluate().length], [0, 0, 1], reason: 'a machinery within its standard: no mail to send or stop');
    await t.pageBack();
    await net(t);
    await t.tap(find.byKey(const Key('avg-tab-all')));
    await settle(t, 300);
    expect(find.text('Reading 12,410 (14-09-2026) → 13,301.5 (13-10-2026)'), findsOneWidget);
    expect(find.text('Run 891.5 KM · 12 fills'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-TIP-03')), matching: find.text('no e-mail')), findsOneWidget);
    await t.tap(find.byKey(const Key('avg-row-DM-TIP-01')));
    await net(t);
    expect(find.byKey(const Key('avg-one')), findsOneWidget);
    expect(find.text('0.93 km/L'), findsOneWidget);
    expect(find.text('Mail goes to: owner@demo.test'), findsOneWidget);
    // (3.181.0) the owner's e-mail changed from here
    await t.tap(find.byKey(const Key('avg-owner-mail')));
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'New@Demo.test');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.avgOwnerMails, [{'owner': 'Demo Transport', 'email': 'New@Demo.test'}]);
    expect(find.text('Mail goes to: new@demo.test'), findsOneWidget);
    // day by day
    await t.tap(find.byKey(const Key('avg-days')));
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('avg-day-2026-10-03')), matching: find.text('Fuel taken – no Log Book entry')), findsOneWidget);
    await t.tap(find.byKey(const Key('avg-part-fills')));
    await settle(t, 400);
    expect(find.descendant(of: find.byKey(const Key('avg-fill-0')), matching: find.text('80 L · Dispenser · Day')), findsOneWidget);
    await t.pageBack();
    await net(t);
    expect(find.text('9 days'), findsOneWidget);
    expect(find.textContaining('Became Bad – 0.98 km/L against 2 km/L'), findsOneWidget);
    // a remark
    await t.tap(find.byKey(const Key('avg-do-remark')));
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'Owner called');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.avgActs.last, {'no': 'DM-TIP-01', 'k': 'remark', 'text': 'Owner called'});
    expect(find.textContaining('Remark – Owner called'), findsOneWidget);
    // given to a person
    await t.ensureVisible(find.byKey(const Key('avg-do-assign')));
    await t.tap(find.byKey(const Key('avg-do-assign')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('avg-to-mech@rcl.test')));
    await net(t);
    expect(srv.avgActs.last, {'no': 'DM-TIP-01', 'k': 'assign', 'to': 'mech@rcl.test'});
    expect(find.textContaining('Given to Site Mechanical'), findsWidgets);
    expect(find.descendant(of: find.byKey(const Key('avg-state')), matching: find.text('Being checked')), findsOneWidget);
    // checked – what was found
    await t.ensureVisible(find.byKey(const Key('avg-do-checked')));
    await t.tap(find.byKey(const Key('avg-do-checked')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('avg-found-Injector / pump')));
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'two injectors leak');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.avgActs.last, {'no': 'DM-TIP-01', 'k': 'checked', 'found': 'Injector / pump', 'text': 'two injectors leak'});
    // the mail stopped for 7 days – with the reason
    await t.ensureVisible(find.byKey(const Key('avg-do-pause')));
    await t.tap(find.byKey(const Key('avg-do-pause')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('avg-days-7')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('note-ok')));
    await settle(t, 400);
    expect(find.text('Write why the mail is stopped.'), findsOneWidget, reason: 'the reason is needed');
    await t.enterText(find.byKey(const Key('note-box')), 'in the workshop');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.avgActs.last, {'no': 'DM-TIP-01', 'k': 'pause', 'days': 7, 'text': 'in the workshop'});
    expect(find.byKey(const Key('avg-do-resume')), findsOneWidget, reason: 'stopped: it can be started again');
    expect(find.byKey(const Key('avg-do-pause')), findsNothing);
    await t.pageBack();
    await net(t);
    expect(find.byKey(const Key('avg-list')), findsOneWidget);
  });

  testWidgets('a person who is not the Head Office and has no machinery given to him: he sees the list and the history – no action, no settings', (t) async {
    phone(t);
    final srv = FakeServer();
    srv.avgBoard = board(head: false);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(srv.gapCalls, 0, reason: 'he cannot change Vendor Master: the owners without an e-mail are not asked for');
    openAvgActions(t.element(find.byType(Scaffold).first)).ignore();
    await net(t);
    expect(find.byKey(const Key('avg-set')), findsNothing);
    expect(find.byKey(const Key('avg-send-all')), findsNothing);
    await t.tap(find.byKey(const Key('avg-row-DM-TIP-01')));
    await net(t);
    expect(find.byKey(const Key('avg-do-remark')), findsNothing);
    expect(find.textContaining('Only a person with Edit on Average Control'), findsOneWidget);
  });

  testWidgets('the mail\'s settings: saved as typed – one time, the addresses for our own machinery, trial', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    srv.avgBoard = board();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    openAvgActions(t.element(find.byType(Scaffold).first)).ignore();
    await net(t);
    await t.tap(find.byKey(const Key('avg-set')));
    await net(t);
    expect(find.byKey(const Key('avg-mail')), findsOneWidget);
    await t.enterText(find.descendant(of: find.byKey(const Key('avgm-own')), matching: find.byType(TextField)), 'mech@rcl.test, plant@rcl.test');
    // (3.181.0) an employee picked into the copy addresses
    await t.tap(find.byKey(const Key('avgm-copy-add')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('avgm-staff-ws@rcl.test')));
    await settle(t, 600);
    await t.ensureVisible(find.byKey(const Key('avgm-save')));
    await t.tap(find.byKey(const Key('avgm-save')));
    await net(t);
    expect(srv.avgMailSets.last, {'on': true, 'at': '08:00', 'when': 'bad', 'own': 'mech@rcl.test, plant@rcl.test', 'copy': 'ws@rcl.test', 'trial': true, 'text': ''});
    expect(find.byKey(const Key('avg-list')), findsOneWidget, reason: 'back on the list');
  });

  testWidgets('the owners without an e-mail: offered once at a sign-in to a person who may change Vendor Master – "Later" closes it; "Fill now": the e-mails written there are saved', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    srv.vendorGaps = [
      {'name': 'Demo Earthmovers', 'machines': 4, 'bad': 2},
      {'name': 'Demo Cranes', 'machines': 1, 'bad': 0},
    ];
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.text('2 vendors have no e-mail'), findsOneWidget);
    expect(find.textContaining('1 with a Bad machinery.'), findsOneWidget);
    await t.tap(find.text('Later'));
    await net(t);
    expect(find.text('2 vendors have no e-mail'), findsNothing);
    final n = srv.gapCalls;
    await t.runAsync(() => offerVendorEmails(t.element(find.byType(Scaffold).first), s));
    await settle(t, 400);
    expect(srv.gapCalls, n, reason: 'once for a sign-in');
    forgetVendorEmailsAsked();
    offerVendorEmails(t.element(find.byType(Scaffold).first), s).ignore();
    await net(t);
    await t.tap(find.text('Fill now'));
    await net(t);
    expect(find.byKey(const Key('ve-list')), findsOneWidget);
    await t.tap(find.byKey(const Key('ve-save')));
    await settle(t, 400);
    expect(find.text('Write at least one e-mail, or go back.'), findsOneWidget);
    await t.enterText(find.descendant(of: find.byKey(const Key('ve-box-Demo Earthmovers')), matching: find.byType(TextField)), 'owner@demo.test');
    await t.ensureVisible(find.byKey(const Key('ve-save')));
    await t.tap(find.byKey(const Key('ve-save')));
    await net(t);
    expect(srv.vendorEmailsSaved, [{'name': 'Demo Earthmovers', 'email': 'owner@demo.test'}]);
    expect(find.byKey(const Key('ve-row-Demo Earthmovers')), findsNothing, reason: 'filled: it leaves the list');
    expect(find.byKey(const Key('ve-row-Demo Cranes')), findsOneWidget);
  });
  // (3.183.0, Mechanical update-306) his brief: three views with different purposes; why a machinery is Bad; every reminder and whether it arrived
  testWidgets('the three views: Fill to Fill (one line a machinery, measured on its own fills), Period (how it was calculated, an estimate after the last fill), Daily (work, fuel, alerts – no average); one machinery: why, its parts, the mails and their delivery', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    final b = board();
    b['views'] = true;
    b['mailPeriod'] = {'from': '2026-09-14', 'to': '2026-10-13'};
    b['over'] = {'DMTIP01': 'bad'};
    b['counts'] = {'bad': 1, 'checking': 0, 'noemail': 0, 'closed': 0, 'mine': 0};
    (b['acts'] as Map)['DMTIP01']['lastDel'] = 'delivered';
    b['rows'] = [
      {'no': 'DM-TIP-01', 'key': 'DMTIP01', 'type': 'Tipper', 'owner': 'Demo Transport', 'ownership': 'Hired', 'unit': 'KM', 'standard': '2 km/L', 'actual': '0.98 km/L', 'pct': 104, 'diff': 422, 'need': 406, 'fuel': 828, 'km': 812, 'hr': 0, 'code': 'bad', 'tab': 'bad',
        'parts': 4, 'from': '2026-09-17', 'to': '2026-10-11', 'fills': 5, 'issued': 903, 'one': false, 'est': false, 'mailTo': 'owner', 'email': 'owner@demo.test', 'why': ['Fuel on 2 days without a Log Book entry – 528 L', 'Reading gap – 96 KM not written'], 'whyN': 3},
      {'no': 'DM-TIP-03', 'key': 'DMTIP03', 'type': 'Tipper', 'owner': 'Demo Earthmovers', 'ownership': 'Hired', 'unit': 'KM', 'standard': '2 km/L', 'actual': '1.34 km/L', 'pct': 49, 'diff': 59, 'need': 120, 'fuel': 179, 'km': 240, 'hr': 0, 'code': 'bad', 'tab': 'nc',
        'parts': 1, 'from': '2026-10-02', 'to': '2026-10-10', 'fills': 2, 'issued': 239, 'one': true, 'est': false, 'mailTo': 'none', 'note': 'Only 1 part'},
      {'no': 'DM-ROL-12', 'key': 'DMROL12', 'type': 'Tandem Roller', 'owner': 'Demo Company', 'ownership': 'Own', 'unit': 'Hrs', 'standard': '8 L/hr', 'actual': '', 'pct': '', 'diff': '', 'need': '', 'fuel': '', 'km': '', 'hr': '', 'code': 'na', 'tab': 'nc',
        'parts': 0, 'from': '', 'to': '', 'fills': 1, 'issued': 70, 'one': false, 'est': false, 'mailTo': 'own', 'note': 'Only one fill – no part to measure yet'},
    ];
    srv.avgBoard = b;
    srv.avgPeriodRows = {'ok': true, 'period': b['period'], 'rows': [
      {'no': 'DM-TIP-01', 'key': 'DMTIP01', 'type': 'Tipper', 'owner': 'Demo Transport', 'ownership': 'Hired', 'unit': 'KM', 'standard': '2 km/L', 'actual': '0.61 km/L', 'pct': 228.7, 'diff': 148.65, 'need': 65, 'fuel': 213.65, 'km': 130, 'hr': 0, 'code': 'bad', 'tab': 'bad',
        'measured': 100, 'est': false, 'one': false, 'issued': 0, 'fills': 0, 'how': ['Part 28-09 → 05-10: 378 L for 230 KM; 130 KM of it in these days → 213.65 L (the fill of 05-10 is outside the period – it closes the part)']},
      {'no': 'DM-GRD-10', 'key': 'DMGRD10', 'type': 'Motor Grader', 'owner': 'Demo Earthmovers', 'ownership': 'Hired', 'unit': 'Hrs', 'standard': '10 L/hr', 'actual': '8.9 L/hr', 'pct': -11, 'diff': -30, 'need': 280, 'fuel': 250, 'km': 0, 'hr': 28, 'code': 'less', 'tab': 'nc',
        'measured': 43, 'est': true, 'one': false, 'issued': 300, 'fills': 1, 'note': 'Status after the next fill', 'how': ['16 Hrs on 2 days after the fill of 01-10 – there is no next fill yet: taken at its own last 3 parts\' average → about 146 L (estimate)']},
    ]};
    srv.avgDailyRows = {'ok': true, 'period': {'from': '2026-10-07', 'to': '2026-10-13'}, 'counts': {'nolog': 1, 'big': 1}, 'rows': [
      {'no': 'DM-TIP-01', 'key': 'DMTIP01', 'type': 'Tipper', 'owner': 'Demo Transport', 'ownership': 'Hired', 'unit': 'KM', 'standard': '2 km/L', 'km': 60, 'hr': 0, 'fuel': 378, 'need': 30,
        'days': [
          {'date': '2026-10-07', 'km': 38, 'hr': 0, 'logs': 1, 'fuel': 0, 'fills': 0, 'need': 19, 'flags': <dynamic>[]},
          {'date': '2026-10-08', 'km': 0, 'hr': 0, 'logs': 0, 'fuel': 378, 'fills': 1, 'need': '', 'flags': ['nolog', 'big']},
          {'date': '2026-10-09', 'km': 22, 'hr': 0, 'logs': 1, 'fuel': 0, 'fills': 0, 'need': 11, 'flags': ['gap'], 'gap': '96 KM'},
        ],
        'alerts': [{'k': 'nolog', 'lvl': 'bad', 'd': '2026-10-08', 't': 'Fuel, no entry 08-10', 'x': '378 L issued – no Log Book entry of this day'}, {'k': 'big', 'lvl': 'warn', 'd': '2026-10-08', 't': 'Big fill 378 L', 'x': '08-10 – its usual fill is about 75 L'}]},
      {'no': 'DM-EXC-09', 'key': 'DMEXC09', 'type': 'Excavator', 'owner': 'Demo Company', 'ownership': 'Own', 'unit': 'Hrs', 'standard': '10 L/hr', 'km': 0, 'hr': 17, 'fuel': 170, 'need': 170, 'days': [{'date': '2026-10-07', 'km': 0, 'hr': 9, 'logs': 1, 'fuel': 170, 'fills': 1, 'need': 90, 'flags': <dynamic>[]}], 'alerts': <dynamic>[]},
    ]};
    srv.avgOneAnswer = {'ok': true, 'no': 'DM-TIP-01', 'period': b['period'], 'row': (b['rows'] as List)[0],
      'parts': [
        {'from': '2026-09-17', 'to': '2026-09-22', 'days': 5, 'fuel': 120, 'km': 212, 'hr': 0, 'need': 106, 'diff': 14, 'pct': 13.2, 'actual': '1.77 km/L', 'code': 'more', 'src': 'fill', 'odd': ''},
        {'from': '2026-09-28', 'to': '2026-10-05', 'days': 7, 'fuel': 378, 'km': 230, 'hr': 0, 'need': 115, 'diff': 263, 'pct': 228.7, 'actual': '0.61 km/L', 'code': 'bad', 'src': 'log', 'odd': 'A fill has no reading (or it went back)'},
      ],
      'why': [{'k': 'nolog', 'lvl': 'bad', 't': 'Fuel on 2 days without a Log Book entry – 528 L', 'd': '28-09 (378 L) · 05-10 (150 L). The work of these days is not written.'}, {'k': 'before', 'lvl': 'info', 't': 'Also over its standard in the 30 days before (1.1 km/L)', 'd': 'Not sudden.'}],
      'checked': ['the meter moves'],
      'mails': [
        {'at': '2026-10-14T02:30:00Z', 'by': '', 't': '', 'to': ['owner@demo.test'], 'kind': 'daily', 'trial': false, 'note': '', 'del': 'delivered', 'why': ''},
        {'at': '2026-10-13T11:12:00Z', 'by': 'Sujit Mule', 't': '', 'to': ['owner@demo.test'], 'kind': 'now', 'trial': false, 'note': 'Send the mechanic tomorrow', 'del': 'bounced', 'why': 'the address did not take the letter'},
        {'at': '2026-10-12T02:30:00Z', 'by': '', 't': 'Trial – to our own addresses only: mech@rcl.test', 'to': <dynamic>[], 'kind': '', 'trial': true, 'note': '', 'del': 'old', 'why': ''},
      ]};
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    openAvgActions(t.element(find.byType(Scaffold).first)).ignore();
    await net(t);
    // ---- Fill to Fill: the first view; the numbers above are of the mail's own days
    expect(srv.avgBoardAsks.last, <String, dynamic>{}, reason: 'nothing chosen: the server\'s own last 30 days');
    expect(find.byKey(const Key('avg-how-fill')), findsOneWidget);
    expect(find.text('MEASURED'), findsOneWidget);
    expect(find.text('1 Bad'), findsOneWidget);
    expect(find.text('Not complete (2)'), findsOneWidget);
    expect(find.text('Measured on 17-09-2026 to 11-10-2026 · 4 parts'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-TIP-01')), matching: find.text('Extra 422 L')), findsOneWidget);
    expect(find.text('Fuel as per standard 406 L · used 828 L'), findsOneWidget, reason: 'the fuel USED between the fills – not what was issued');
    expect(find.textContaining('Why: Fuel on 2 days without a Log Book entry – 528 L · Reading gap – 96 KM not written'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-TIP-01')), matching: find.text('Delivered')), findsOneWidget, reason: 'the last mail arrived');
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-TIP-03')), matching: find.text('only 1 part – not counted yet')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-row-DM-ROL-12')), matching: find.text('Not complete')), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_6_fill_to_fill.png'));
    // ---- Period: the same days asked of the server; how it was calculated, measured / estimate
    await t.tap(find.byKey(const Key('avg-view-period')));
    await net(t);
    expect(srv.avgViewAsks.last, {'fn': 'avgPeriodView', 'from': '2026-09-14', 'to': '2026-10-13'});
    expect(find.byKey(const Key('avg-how-period')), findsOneWidget);
    expect(find.text('Fuel as per standard 65 L · used 213.65 L'), findsOneWidget);
    expect(find.textContaining('Part 28-09 → 05-10: 378 L for 230 KM; 130 KM of it in these days → 213.65 L'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-prow-DM-TIP-01')), matching: find.text('measured')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-prow-DM-GRD-10')), matching: find.text('estimate')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-prow-DM-GRD-10')), matching: find.text('Not complete')), findsOneWidget, reason: 'an estimate is never a status');
    expect(find.textContaining('Fuel issued in these days: 0 L – information only'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_7_period.png'));
    // ---- Daily: a month of days at most → the last 7 days are asked for; no average anywhere
    await t.tap(find.byKey(const Key('avg-view-daily')));
    await net(t);
    expect(srv.avgBoardAsks.last, {'from': '2026-10-07', 'to': '2026-10-13'}, reason: '30 days are too many for Daily: 7 days');
    expect(srv.avgViewAsks.last['fn'], 'avgDaily');
    expect(find.text('MONITORING ONLY'), findsOneWidget);
    expect(find.byKey(const Key('avg-drow-DM-TIP-01')), findsOneWidget);
    expect(find.byKey(const Key('avg-drow-DM-EXC-09')), findsNothing, reason: 'it opens on the machinery with an alert');
    expect(find.descendant(of: find.byKey(const Key('avg-day-DM-TIP-01-2026-10-08')), matching: find.text('no entry')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-day-DM-TIP-01-2026-10-09')), matching: find.text('gap 96 KM')), findsOneWidget);
    expect(find.text('Fuel, no entry 08-10'), findsOneWidget);
    expect(find.textContaining('km/L'), findsOneWidget, reason: 'only the standard beside the machinery\'s name – no average of a day');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_8_daily.png'));
    await t.tap(find.byKey(const Key('avg-al-all')));
    await settle(t, 300);
    expect(find.byKey(const Key('avg-drow-DM-EXC-09')), findsOneWidget);
    // ---- one machinery: why, its parts, the mails
    await t.tap(find.byKey(const Key('avg-view-fill')));
    await net(t);
    await t.tap(find.byKey(const Key('avg-row-DM-TIP-01')));
    await net(t);
    expect(srv.avgViewAsks.last, {'fn': 'avgOne', 'no': 'DM-TIP-01', 'from': '2026-09-14', 'to': '2026-10-13'});
    expect(find.text('Why (1)'), findsOneWidget);
    expect(find.byKey(const Key('avg-why-nolog')), findsOneWidget);
    expect(find.text('Checked and found in order'), findsOneWidget);
    expect(find.text('Fill to fill (2)'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-part-2026-09-28')), matching: find.textContaining('run from the Log Book – a fill has no reading')), findsOneWidget);
    expect(find.text('Reminders (3)'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-mail-0')), matching: find.text('Delivered')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-mail-1')), matching: find.text('Not delivered')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('avg-mail-1')), matching: find.text('Remark: Send the mechanic tomorrow')), findsOneWidget);
    expect(find.text('An older mail – its delivery was not recorded.'), findsOneWidget);
    expect(find.byKey(const Key('avg-do-send')), findsOneWidget, reason: 'a mail can go for it: over its standard in the mail\'s own days');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/avg_9_one.png'));
  });
}
