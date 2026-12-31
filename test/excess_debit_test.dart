/* (3.244.0, Mechanical update-364 – his words: "MI FKT CONTRACTOR BASIC TYACHI GST HE 2 NCH TAKEL OK SYSYTEAM TE BGHUN AUTO KAREL … BILL FINAL
 * SYSYTEAM MADHE JO DATA AAHE TYACH PRAMANE HOIL MG JR CONTRACTER NE JAST BILL DILE AMOUNT H TR SYSTEAM JE BAROBAR AE TE DEBIT KREL"; his answers: less –
 * "Bill submit होऊ नये", "Invoice No आणि तारीख पण", "CGST आणि SGST वेगळे") THE CONTRACTOR'S INVOICE in the app's bill as the web's: the figures against the
 * web's own mbTotals / mbXd / mbPay (test/fixtures/bill/web_xd.json – made by the web's test/excess-debit.test.js on made-up bills), the papers (the
 * Abstract, his Tax Invoice, the Excess Debit Note after the diesel's), and the bill screen – typed, less (red), sent. Made-up figures only. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/bill.dart';
import 'package:rcl_mobile/core/bill_reports.dart' show vlPart;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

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
  t.view.physicalSize = const Size(1080, 6600);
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

/// The app's own fonts (the vendors' sheet is laid out with them – with the test's square letters it does not fit a phone).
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

String words(String h) => h.replaceAll(RegExp(r'<style>[\s\S]*?</style>'), '').replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll('&amp;', '&').replaceAll('&nbsp;', ' ').replaceAll(RegExp(r'\s+'), ' ');

Map<String, dynamic> deep(Object? m) => (jsonDecode(jsonEncode(m)) as Map).cast<String, dynamic>();

void main() {
  setUpAll(loadFonts);
  final fx = (jsonDecode(File('test/fixtures/bill/web_xd.json').readAsStringSync()) as Map)['cases'] as Map;
  Map<String, dynamic> app(String k) => mbTotals(deep((fx[k] as Map)['input']));

  test('the app\'s figures = the web\'s (mbTotals, mbXd, mbPay): RA 63, the diesel too, less, less in its GST, the same, no date, "Without the debit" ignored, notes, paise, five empty boxes', () {
    for (final k in fx.keys) {
      final w = fx[k] as Map, b = app('$k');
      for (final f in ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K']) {
        expect(b[f], w[f], reason: '$k: $f');
      }
      expect(b['pFull'] == true, w['pFull'], reason: '$k: pFull');
      expect(billXdOn(b), w['on'], reason: '$k: on');
      expect(billPay(b), w['pay'], reason: '$k: pay');
      if (w['xd'] == null) {
        expect(b.containsKey('xd'), isFalse, reason: '$k: nothing typed');
      } else {
        final x = b['xd'] as Map, wx = w['xd'] as Map;
        for (final f in wx.keys) {
          expect(x[f], wx[f], reason: '$k: xd.$f');
        }
      }
    }
    final r = app('ra63'), x = r['xd'] as Map;
    expect([r['D'], r['H'], r['I'], x['X'], x['I'], billPay(r)], [111050, 2221, 128819, 348, 128818, 128818], reason: 'his RA 63: Excess Debit ₹348 (its TDS ₹6 off), Net Payable ₹1,28,818');
    expect(billXdWord(app('less')), contains('is LESS than this bill as per the system'));
    expect(billXdWord(app('noDate')), 'type its Invoice No, date, Basic, CGST and SGST – or leave all five empty.');
    expect(billXdWord(app('ra63')), '');
  });

  test('the papers: the Abstract (A – D as today, then S, E, F, G, H on D, X, I, the check line), his Tax Invoice, the Excess Debit Note after the diesel\'s', () {
    final b = app('ra63'), t = words(billHtml(b));
    for (final s in [
      'A Workdone amount >>> 1,11,050',
      'D Net Work Done Amount D=(A-B-C) >>> 1,11,050',
      'S Contractor\'s Basic >>> as per Contractor\'s Invoice No 42/A dated 30.11.2026 1,11,350.00',
      'E Add CGST >>> as on his invoice 9% 10,021.50',
      'F Add SGST >>> as on his invoice 9% 10,021.50',
      'G Total Amount with GST (G=S+E+F) 1,31,393.00',
      'H Less TDS >>> 2% on S – the Contractor\'s Basic ₹ 1,11,350.00, the same amount as the GST 2% − 2,227.00',
      'X Less – Excess Debit (Debit Note) >>> Excess ₹ 300.00 + CGST ₹ 27.00 + SGST ₹ 27.00 − TDS ₹ 6.00 – see the Excess Debit Note − 348.00',
      'I Net Payable Amt I = (G-H-X) >>>> 1,28,818.00',
      'Check: Net Work Done (D) ₹ 1,11,050.00 + GST 18% ₹ 19,989.00 − TDS ₹ 2,221.00 (2,227.00 − 6.00 in the Debit Note) = ₹ 1,28,818.00 – the bill is paid as per the data in the system.',
      'In Word (Net Payable): Rupees One Lakh Twenty Eight Thousand Eight Hundred Eighteen Only',
    ]) {
      expect(t, contains(s));
    }
    expect(t.contains('Total Amount (G=D+E+F)'), isFalse, reason: 'the system\'s E – I give way to his invoice\'s');
    final tx = words(taxInvoiceHtml(b));
    expect(tx, contains('INVOICE NO: 42/A'));
    expect(tx, contains('INVOICE DATE: 30.11.2026'));
    expect(tx, contains('BILLED ABOVE THE LOG BOOK & BOQ FOR THE MONTH OF NOVEMBER 2026 300.00 27.00 27.00 354.00'));
    expect(tx, contains('Basic Value 1,11,350.00'));
    expect(tx, contains('Total Billing Amt 1,31,393.00'));
    final n = words(xdNoteHtml(b));
    for (final s in [
      'DEBIT NOTE – EXCESS CLAIM (BILL DIFFERENCE)',
      'Debit Note No (given when the bill is submitted)',
      'Contractor\'s Invoice No 42/A dated 30.11.2026',
      'Net Work Done (D) – as per the system 1,11,050.00',
      'Contractor\'s Invoice No 42/A dated 30.11.2026 1,11,350.00 10,021.50 10,021.50 1,31,393.00 − 2,227.00 1,29,166.00',
      'As per the system – RA Bill No 63, line D (Log Book & BOQ) 1,11,050.00 9,994.50 9,994.50 1,31,039.00',
      'Excess – debited by this note 300.00 27.00 27.00 354.00 − 6.00 348.00',
      'Total debit (with GST, less TDS) : ₹ 348.00 In Word : Rupees Three Hundred Forty Eight Only',
      'line X of the Abstract of Bill, "Less – Excess Debit", after GST and TDS',
    ]) {
      expect(n, contains(s));
    }
    // the diesel too: its own Debit Note (line B), then the Excess Debit Note – and the note says so
    final d = app('diesel'), sh = billSheets(d, ''), dn = sh.indexOf('DEBIT NOTE – DIESEL'), xn = sh.indexOf('DEBIT NOTE – EXCESS CLAIM');
    expect(dn > -1 && xn > dn, isTrue, reason: 'the diesel\'s Debit Note, then the Excess Debit Note');
    expect(words(xdNoteHtml(d)), contains('The diesel is debited by its own Debit Note – Diesel (line B), not by this one.'));
    // a saved bill: the numbers kept with it
    final saved = deep(d)
      ..['dnNo'] = 'T/DN-001'
      ..['xd'] = {...(d['xd'] as Map), 'dnNo': 'T/DN-002'};
    expect(words(xdNoteHtml(saved)), contains('Debit Note No T/DN-002'));
    // (Mechanical update-381) the remark: on its Debit Note; typed first, it waits for his invoice
    final rm = <String, dynamic>{...saved, 'xd': {...(saved['xd'] as Map), 'rem': 'Hydra hours billed twice <2>'}};
    expect(words(xdNoteHtml(rm)), contains('Remark: Hydra hours billed twice'));
    expect(xdNoteHtml(saved), isNot(contains('Remark:')));
    final first = <String, dynamic>{'D': 100, 'gstPct': 18, 'H': 2, 'xd': <String, dynamic>{'no': '', 'rem': 'Hours'}};
    billXd(first);
    expect(first['xd'], {'rem': 'Hours'});
    expect(words(billHtml(saved)), contains('see the Excess Debit Note T/DN-002'));
    // less / the same / nothing typed: no Excess Debit Note, the system's Tax Invoice
    for (final k in ['less', 'same', 'empty']) {
      final z = app(k);
      expect(xdNoteHtml(z), '', reason: k);
    }
    expect(words(taxInvoiceHtml(app('less'))).contains('BILLED ABOVE'), isFalse);
    expect(words(billHtml(app('less'))), contains('I Net Payable Amt I = (G-H) >>>> 1,28,819'), reason: 'less: the bill as the system makes it');
  });

  test('(Mechanical update-382) his RA 65: GST and TDS on the work done, no line B, X = the excess with GST + the diesel without it; the papers = the web\'s, word for word', () {
    final b = app('ra65'), x = b['xd'] as Map;
    expect([b['D'], b['H'], x['dsl'], x['X'], billXdEx(x), billPay(b)], [214500, 4290, 5948, 8732, 2784, 242872]);
    for (final k in fx.keys.where((k) => (fx[k] as Map)['papers'] != null)) {
      final z = app('$k'), w = ((fx[k] as Map)['papers'] as List).cast<String>(), mine = [billHtml(z), taxInvoiceHtml(z), debitNoteHtml(z), xdNoteHtml(z)].map(words).toList();
      for (var i = 0; i < 4; i++) {
        expect(mine[i].trim(), w[i].trim(), reason: '$k: paper $i');
      }
    }
    // a bill saved before (no 'dsl'): line B, its figures as they were
    final o = deep(app('dslCut'))..['xd'] = {'no': '41/A', 'date': '2026-11-30', 'S': 216900, 'cE': 19521, 'cF': 19521, 'full': true, 'less': false, 'aHalf': 18769.68, 'aG': 246091.36, 'G': 255942, 'exB': 8348, 'exC': 751.32, 'exS': 751.32, 'X': 9850.64, 'I': 241920.36};
    expect(words(billHtml(o)), allOf(contains('B Less- Diesel Deduction'), contains('− 9,850.64'), contains('2,41,920.36')));
    expect(billPay(o), 241920.36);
  });

  test('the vendor ledger: the bill at its Net Payable after the Excess Debit, and says it (the server\'s xdebit / xdInv)', () {
    final p = vlPart({'kind': 'bill', 'billNo': '63', 'rev': 0, 'from': '2026-11-01', 'to': '2026-11-30', 'basic': 111050, 'diesel': 0, 'other': 0, 'gst': 19990, 'tds': 2221, 'xdebit': 354, 'xdInv': '42/A', 'bill': 128818});
    expect(p.$2, 'Basic 1,11,050.00 · GST + 19,990.00 · TDS − 2,221.00 · Excess Debit − 354.00 (contractor\'s invoice 42/A) · Net 1,28,818.00');
    expect(vlPart({'kind': 'bill', 'billNo': '62', 'basic': 100, 'bill': 100}).$2.contains('Excess'), isFalse, reason: 'a bill without it: as before');
  });

  testWidgets('the bill screen: his invoice typed – the Excess Debit and the Net Payable after it; less – red; the bill sent with his invoice and the net after it', (t) async {
    phone(t);
    final srv = FakeServer()..billing = true;
    srv.perms.addAll({'Machinery Billing': 'Edit'});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Billing'));
    await net(t);
    await tapK(t, 'bh-Machinery Billing');
    await net(t);
    await tapK(t, 'mb-vendors');
    await settle(t, 600);
    await t.tap(find.descendant(of: find.byKey(const Key('mbv-I E Enterprises')), matching: find.byType(Checkbox)));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('mbv-done')));
    await settle(t, 600);
    await tapK(t, 'mb-build');
    await net(t);
    final list = find.descendant(of: find.byKey(const Key('mb-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('mb-xd-0')), 300, scrollable: list);
    expect(find.descendant(of: find.byKey(const Key('mb-xd-0')), matching: find.text("Contractor's invoice")), findsOneWidget);
    // the bill of the screens test: A 9,000 − B 3,458 = D 5,542, no GST, TDS 2 % 111 – his invoice ₹100 above it
    await t.enterText(find.byKey(const Key('mb-xno-0')), 'INV-9');
    await settle(t, 300);
    await tapK(t, 'mb-xdt-0');
    await settle(t, 600);
    await t.tap(find.text('OK'));
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('mb-xs-0')), '5642');
    await t.enterText(find.byKey(const Key('mb-xc-0')), '0');
    await t.enterText(find.byKey(const Key('mb-xg-0')), '0');
    await settle(t, 600);
    expect(find.byKey(const Key('mb-xd-ok-0')), findsOneWidget);
    expect(find.textContaining('His invoice is more by ₹98.00'), findsOneWidget);
    expect(find.byKey(const Key('mb-xd-ex-0')), findsOneWidget, reason: 'his invoice, the system\'s and the excess');
    expect(find.byKey(const Key('mb-pf-0')), findsNothing, reason: '"Without the debit" is not used with his invoice');
    await t.scrollUntilVisible(find.byKey(const Key('mb-xd-net-0')), 300, scrollable: list);
    expect(find.descendant(of: find.byKey(const Key('mb-xd-net-0')), matching: find.text('5,431')), findsOneWidget, reason: 'G 5,642 − H 113 − X 98');
    expect(find.text('Excess debit – Debit Note (X)'), findsOneWidget);
    // less: red, the bill pays as the system made it
    await t.scrollUntilVisible(find.byKey(const Key('mb-xs-0')), -300, scrollable: list);
    await t.enterText(find.byKey(const Key('mb-xs-0')), '5500');
    await settle(t, 600);
    expect(find.byKey(const Key('mb-xd-bad-0')), findsOneWidget);
    expect(find.textContaining('is LESS than this bill as per the system'), findsOneWidget);
    expect(find.byKey(const Key('mb-xd-net-0')), findsNothing);
    // above it again; Verify & Submit: sent with his invoice, the net after the Excess Debit
    await t.enterText(find.byKey(const Key('mb-xs-0')), '5642');
    await settle(t, 600);
    await t.scrollUntilVisible(find.byKey(const Key('mb-idle-0')), 300, scrollable: list);
    await tapK(t, 'mb-idle-0');
    await settle(t, 600);
    await t.tap(find.text('Paid').last);
    await settle(t, 600);
    await tapK(t, 'mb-submit');
    await net(t);
    final vb = (srv.billSent.firstWhere((c) => c['fn'] == 'verifyBills')['bills'] as List).single as Map, vx = vb['xd'] as Map;
    expect([vx['no'], vx['S'], vx['cE'], vx['cF'], vx['X'], vx['I'], vx['full'], vx['less']], ['INV-9', 5642, 0, 0, 98, 5431, true, false]);
    expect('${vx['date']}'.length, 10, reason: 'the date picked');
    expect(find.text('Verification – 1 of 1 bill ready'), findsOneWidget);
    await t.tap(find.byKey(const Key('vf-ok')));
    await net(t);
    final x = srv.billSent.firstWhere((c) => c['fn'] == 'submitBills')['x'] as Map, b = ((x['bills'] as List).single as Map);
    expect([b['net'], ((b['data'] as Map)['xd'] as Map)['X'], (b['data'] as Map)['I']], [5431, 98, 5431]);
  });
}
