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
}
