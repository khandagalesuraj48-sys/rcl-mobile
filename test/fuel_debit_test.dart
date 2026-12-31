/* (3.271.0, Mechanical update-393 / 394 / 395) the Fuel Debit Check, the earlier diesel in a new bill, the net payable machinery wise – against the server's own answers
 * (test/fixtures/bill/web_fdc.json, made by Mechanical's in-memory test copy; made-up parties and machinery). */
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/bill_reports.dart' show mpyDoc;
import 'package:rcl_mobile/core/fuel_debit.dart';
import 'package:rcl_mobile/core/rdoc.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_server.dart';

Map<String, dynamic> get fx => (jsonDecode(File('test/fixtures/bill/web_fdc.json').readAsStringSync()) as Map).cast<String, dynamic>();
const V = 'FD Made Up Cranes', W = 'FD Made Up Movers';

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
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

Future<void> tapK(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await settle(t, 300);
  await t.tap(f);
  await settle(t, 600);
}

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

/// a picture for looking at, only when asked: SHOTS=<folder>
Future<void> shot(WidgetTester t, String name) async {
  final dir = Platform.environment['SHOTS'] ?? '';
  if (dir.isEmpty) return;
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('$dir/$name.png'));
}

Future<void> openBilling(WidgetTester t, FakeServer srv, String page) async {
  final s = await ready(t, srv);
  await t.pumpWidget(RclApp(session: s));
  await net(t);
  await t.tap(find.text('Billing'));
  await net(t);
  await t.ensureVisible(find.byKey(Key('bh-$page')));
  await tapK(t, 'bh-$page');
  await net(t);
}

void main() {
  setUpAll(loadFonts);
  test('the easy view: one line a party, the biggest first; the month running apart; a machinery on company diesel only waits for its bill', () {
    final e = FdEasy(mapsOf(fx['check']['rows']));
    expect([for (final z in e.debit) (z.party, z.names, z.sort)], [(V, 'FD-A, FD-B', 52539), (W, 'FD-D', 39652)]);
    expect([for (final z in e.bill) (z.party, z.names, z.sort)], [(V, 'FD-C', 40)]);
    expect([for (final z in e.month) (z.party, z.sort)], [(V, 5948)]);
    expect([fdR(52539), fdL(530), fdWork({'days': 1, 'hr': 10, 'km': 0}), fdWork({'days': 2, 'noLog': 2})], ['₹52,539', '530 L', '10 hr', 'diesel on 2 days, no Log Book entry']);
  });

  test('the boxes of a party, before and after a bill', () {
    (String, String, String) at(String k, String no, String m) => fdBox(((mapsOf(fx[k]['machines']).firstWhere((x) => x['no'] == no)['cells'] as Map)[m]) as Map?, m, '${fx[k]['now']}');
    expect(at('party', 'FD-A', '2026-11'), ('bad', '200 L pending', 'No bill'));
    expect(at('party', 'FD-A', '2026-12'), ('low', '60 L', 'Month running'));
    expect(at('party', 'FD-A', '2026-10'), ('na', '–', 'No diesel'));
    expect(at('party', 'FD-C', '2026-11'), ('low', '40 L', 'Bill pending'));
    expect(at('partyAfter', 'FD-A', '2026-11'), ('ok', '200 L', 'Debited · RA 70'));
    expect(at('partyAfter', 'FD-C', '2026-11'), ('ok', '40 L', 'Company diesel · RA 70'));
    expect(at('partyAfter', 'FD-B', '2026-10'), ('bad', '150 L pending', 'No bill'));
    expect(at('outside', 'FD-D', '2026-11'), ('ok', '400 L', 'Debited · Outside PI/9'));
  });

  test('an outside bill: its money laid on the ticked months in their order; less = partial, more = said', () {
    final l = fdOutList(fx['party'], '');
    expect([for (final x in l) (x['key'], x['q'], x['amt'])], [('FD-B|2026-10', 150, 14870), ('FD-A|2026-11', 200, 19826), ('FD-B|2026-11', 180, 17843), ('FD-A|2026-12', 60, 5948)]);
    final on = {'FD-B|2026-10', 'FD-A|2026-11'};
    var s = fdOutSplit(l, on, 20000);
    expect([s.by, s.over, s.due, s.rest], [{'FD-B|2026-10': 14870, 'FD-A|2026-11': 5130}, 0, 34696, 14696]);
    s = fdOutSplit(l, on, 35000);
    expect([s.over, s.rest], [304, -304]);
    expect(fdOutList(fx['outside'], 'OB-0001').single, {'key': 'FD-D|2026-11', 'no': 'FD-D', 'm': '2026-11', 'q': 400, 'amt': 39652}, reason: 'a correction: with what that bill holds now');
  });

  test('Report 3: never an empty cell; each party and the grand total; the Excel gets numbers', () {
    final d = mpyDoc(fx['payable'], ''), tb = d.tables.single;
    expect(tb.head, ['Sr No', 'Owner / Party', 'Machinery', 'Oct-26', 'Nov-26', 'Dec-26', 'Total']);
    for (final r in tb.rows) {
      for (final c in r.cells.skip(3)) {
        expect(c.text.trim().isNotEmpty && c.text != '–', true, reason: r.cells[2].text);
      }
    }
    final b = tb.rows.first.cells;
    expect([b[1].text, b[2].text, b[3].text, b[4].text, b[4].value, b[6].value], [V, 'FD-B\nCrane', 'Bill not prepared\nDiesel 150 L · 1 day work', '95,302.13\nRA 70', 95302.13, 95302.13]);
    final sub = tb.rows.firstWhere((r) => r.kind == RKind.sub).cells;
    expect([sub[2].text, sub[3].text, sub[4].value, sub[5].text], ['Total – $V', 'Bill not prepared', 281104, 'Month running']);
    expect(tb.foot.single.cells.last.value, 281104);
    expect(mpyDoc(fx['payable'], W).tables.single.rows.single.cells.last.text, 'No bill yet');
  });

  testWidgets('Fuel Debit Check: the figure, a party, its month; debited in an outside bill – what is sent', (t) async {
    phone(t);
    final srv = FakeServer()
      ..billing = true
      ..fdc = {'fuelDebitCheck': fx['check'], 'fuelDebitParty': fx['party']};
    srv.perms.addAll({'Machinery Billing': 'Edit'});
    await openBilling(t, srv, 'Fuel Debit Check');
    expect(find.text('₹92,191 of diesel is not debited yet'), findsOneWidget);
    expect(find.text('930 L · 2 parties'), findsOneWidget);
    await shot(t, 's271_fuel_debit');
    await tapK(t, 'fd-p-$V');
    await net(t);
    expect(find.text('₹52,539 is not debited yet'), findsOneWidget);
    await shot(t, 's271_fuel_debit_party');
    await t.ensureVisible(find.byKey(const Key('fd-c-FD-A-2026-11')));
    await tapK(t, 'fd-c-FD-A-2026-11');
    await settle(t, 600);
    expect(find.textContaining('DI-000001'), findsOneWidget);
    expect(find.byKey(const Key('fd-skip')), findsNothing, reason: 'the Super Admin\'s alone');
    await tapK(t, 'fd-out');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('fdo-co')));
    await settle(t, 600);
    await t.tap(find.text('Sketchline Industries').last);
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('fdo-no')), 'PI/9');
    await t.enterText(find.byKey(const Key('fdo-basic')), '100000');
    await t.enterText(find.byKey(const Key('fdo-gst')), '18000');
    await t.enterText(find.byKey(const Key('fdo-amt')), '10000');
    await settle(t, 300);
    await t.drag(find.byType(ListView).last, const Offset(0, -900));
    await settle(t, 600);
    expect(find.textContaining('Partial debit – ₹9,826 is still pending'), findsOneWidget);
    await tapK(t, 'fdo-save');
    await net(t);
    final x = srv.billSent.firstWhere((c) => c['fn'] == 'saveOutsideDebit')['x'] as Map;
    expect([x['vendor'], x['company'], x['no'], x['basic'], x['gst'], x['amount'], x['lines']], [V, 'Sketchline Industries', 'PI/9', '100000', '18000', '10000', [{'no': 'FD-A', 'm': '2026-11'}]]);
  });

  testWidgets('a new bill: the earlier diesel ticked by itself and off after the net payable; a machinery left out must be chosen – kept with the reason; sent as chosen', (t) async {
    phone(t);
    final srv = FakeServer()
      ..billing = true
      ..fdc = {'fuelDebitFor': fx['need']};
    srv.perms.addAll({'Machinery Billing': 'Edit'});
    await openBilling(t, srv, 'Machinery Billing');
    await tapK(t, 'mb-vendors');
    await settle(t, 600);
    await t.tap(find.descendant(of: find.byKey(const Key('mbv-I E Enterprises')), matching: find.byType(Checkbox)));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('mbv-done')));
    await settle(t, 600);
    await tapK(t, 'mb-build');
    await net(t);
    final list = find.descendant(of: find.byKey(const Key('mb-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('mb-od-0')), 300, scrollable: list);
    expect(find.text('FD-B · Oct 2026'), findsOneWidget);
    expect(find.text('₹ 14,870'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('mb-odask-0-FDA|2026-11')), 200, scrollable: list);
    expect(find.textContaining('FD-A – not in this bill (10 hr of work). Its 200 L of Nov 2026 (₹19,826) will stay undebited.'), findsOneWidget);
    expect(find.byKey(const Key('mb-odskip-0-FDA|2026-11')), findsNothing);
    await t.ensureVisible(find.byKey(const Key('mb-od-0')));
    await settle(t, 300);
    await shot(t, 's271_bill_earlier_diesel');
    await t.scrollUntilVisible(find.byKey(const Key('mb-odall-0')), 200, scrollable: list);
    await tapK(t, 'mb-odall-0');
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'their own bill comes later');
    await tapK(t, 'note-ok');
    await settle(t, 600);
    // the litres changed: 100 of 150
    await t.scrollUntilVisible(find.byKey(const Key('mb-od-qty-0-FDB|2026-10')), -200, scrollable: list);
    await t.enterText(find.byKey(const Key('mb-od-qty-0-FDB|2026-10')), '100');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t, 600);
    expect(find.text('₹ 9,913'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('mb-idle-0')), 300, scrollable: list);
    await tapK(t, 'mb-idle-0');
    await settle(t, 600);
    await t.tap(find.text('Paid').last);
    await settle(t, 600);
    await tapK(t, 'mb-submit');
    await net(t);
    final b = (srv.billSent.firstWhere((c) => c['fn'] == 'verifyBills')['bills'] as List).single as Map;
    expect([b['O'], b['J'], b['I'], b['K']], [9913, 9913, 5431, -4482], reason: 'the diesel as it is, after the net payable');
    expect({for (final l in (b['odl'] as List).cast<Map>()) l['key']: (l['do'], l['qty'], l['why'])}, {'FDA|2026-11': ('keep', 200, 'their own bill comes later'), 'FDB|2026-10': ('take', 100, null), 'FDC|work': ('keep', 0, 'their own bill comes later')});
  });

  testWidgets('Bill Summary → Machinery wise', (t) async {
    phone(t);
    final srv = FakeServer()
      ..billing = true
      ..fdc = {'machinePayable': fx['payable']};
    srv.perms.addAll({'Bill Summary': 'View'});
    await openBilling(t, srv, 'Bill Summary');
    await t.tap(find.text('Machinery wise'));
    await net(t);
    expect(srv.billSent.last['args'], [{}], reason: 'first opened: every month there is');
    expect(find.text('2 parties · 5 machinery'), findsOneWidget);
    expect(find.byKey(const Key('br-co')), findsNothing);
    await shot(t, 's271_machinery_wise');
  });
}
