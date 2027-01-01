/* (3.230.0, Mechanical update-359 – his brief "Monthly Diesel & Average Report Enhancement" and his words: "all machinery all site sathi … share
 * pdf kel ki te auto whats app war jayla haw mg text asla tri jas bad diley tas good ani ajun kay asel tr te pn de saglet adhi all asel tyat bad
 * warti helthy or good bvery good as step by step") Monthly Diesel & Average in the app as on the web: the cards on top are filters; every view in
 * parts – Bad · More diesel · Good · Very good · Check reading · No status – highest % first; the table, the print, the Excel (the doc's
 * blocks), the PDF and the WhatsApp message carry the SAME machinery in the SAME order. Made-up machinery only (test/fixtures/reports/avg359.json
 * – the same eight as the web's test/browser/avg359.js). Nothing is shared by the test: shareFileOut / shareSend / shareDownload replaced. */
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/rdoc.dart';
import 'package:rcl_mobile/core/report_defs.dart';
import 'package:rcl_mobile/core/report_pdf.dart';
import 'package:rcl_mobile/core/report_share.dart';
import 'package:rcl_mobile/core/rprint.dart';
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

Map<String, dynamic> fx() => (jsonDecode(File('test/fixtures/reports/avg359.json').readAsStringSync()) as Map).cast<String, dynamic>();

/// The table's lines: a part's heading as "## <text>", a machinery by its number, a total by its words.
List<String> lines(RDoc d) {
  final t = d.blocks.whereType<RTable>().first;
  return [
    for (final r in t.rows)
      switch (r.kind) { RKind.group => '## ${r.cells.first.text}', RKind.sub => r.cells.first.text, _ => r.cells[1].text.split('\n').first },
    for (final r in t.foot) '= ${r.cells.first.text} ${r.cells.where((c) => c.n).last.text}',
  ];
}

void main() {
  setUpAll(loadFonts);

  test('All: in parts – Bad first, highest % first in each – then each ownership\'s total and the day total; every card counted', () {
    final d = monthlyDoc(fx(), true, site: 'VTR');
    expect(lines(d), [
      '## Bad (over 30% more diesel) – 3', 'U359-B1', 'U359-B2', 'U359-H1',
      '## More diesel (10–30%) – 1', 'U359-M1',
      '## Good – 1', 'U359-G1',
      '## Very good – 1', 'U359-V1',
      '## Check reading / Invalid data – 1', 'U359-C1',
      '## No status (no readings) – 1', 'U359-N1',
      'Own total', 'Rental total',
      '= Day total – all machinery 341',
    ]);
    expect(d.kpis.map((k) => k.$2).toList(), ['341 Ltr', '8', '3', '1', '2', '1', '0', '1']);
    expect(d.kpiKeys, ['all', 'all', 'bad', 'more', 'good', 'check', 'est', 'na']);
    expect(d.picked, 'all');
    expect(d.shown, startsWith('Showing All – All 8 machinery – Bad first'));
    expect(d.file, 'RCL_Diesel_Average_2026-11-01_to_2026-11-30', reason: 'the file of before for All');
  });

  test('(Mechanical update-375) the unit once, KM over Hrs; the readings without a unit, the date under each in words', () {
    final row = {'id': 'TM-1', 'name': 'TM-1', 'type': 'TM', 'owner': 'RCL', 'unit': 'KM + Hrs', 'oKm': 124002, 'oHr': 5245, 'cKm': 125219.6, 'cHr': 5426.4, 'tKm': 1217.6, 'tHr': 181.4, 'oDate': '2026-12-01', 'cDate': '2026-12-23', 'days': [0], 'total': 490, 'statusCode': 'ok', 'status': 'Good'};
    final d = monthlyDoc({'days': [{'d': 1, 'dow': 'Tu'}], 'filters': {}, 'dayTotals': [0], 'total': 490, 'groups': [{'ownership': 'Own', 'rows': [row], 'dayTotals': [0], 'total': 490}]}, true);
    final cells = [for (final b in d.blocks.whereType<RTable>()) for (final r in b.rows) if (r.cells.length > 6 && r.cells[1].text.startsWith('TM-1')) r.cells].first;
    expect([for (final i in [3, 4, 5, 6]) cells[i].text], ['KM\nHrs', '1,24,002\n5,245\n01 Dec', '1,25,219.6\n5,426.4\n23 Dec', '1,217.6\n181.4']);
  });

  test('a card: only its machinery, its own total; Good = Good and Very good; the file and what is shown say which', () {
    final bad = monthlyDoc(fx(), true, sel: 'bad');
    expect(lines(bad), ['## Bad (over 30% more diesel) – 3', 'U359-B1', 'U359-B2', 'U359-H1', '= Total of these 3 machinery 230']);
    expect(bad.picked, 'bad');
    expect(bad.shown, 'Showing Bad (over 30% more diesel) – 3 of 8 machinery · highest % first');
    expect(bad.file, 'RCL_Diesel_Average_Bad_2026-11-01_to_2026-11-30');
    expect(bad.kpis[2].$2, '3', reason: 'the cards still count the whole report');
    expect(lines(monthlyDoc(fx(), true, sel: 'good')), ['## Good – 1', 'U359-G1', '## Very good – 1', 'U359-V1', '= Total of these 2 machinery 46']);
    expect(lines(monthlyDoc(fx(), true, sel: 'check')), ['## Check reading / Invalid data – 1', 'U359-C1', '= Total of these 1 machinery 15']);
    expect(lines(monthlyDoc(fx(), true, sel: 'nothing')).first, '## Bad (over 30% more diesel) – 3', reason: 'an unknown card = All');
  });

  test('Share: the PDF\'s lines and the WhatsApp message – the same machinery in the same order, in parts', () {
    final all = monthlyDoc(fx(), true, site: 'VTR').share!;
    expect(all.file, 'Diesel_Average_All_01-11-2026_to_30-11-2026.pdf');
    expect(all.short, 'Monthly Diesel & Average – All – VTR – 01-11-2026 to 30-11-2026');
    expect([for (final r in all.rows) if (r.kind == 'row') r.cells[1]], ['U359-B1', 'U359-B2', 'U359-H1', 'U359-M1', 'U359-G1', 'U359-V1', 'U359-C1', 'U359-N1']);
    expect(all.rows.last.cells.first, 'Total – all 8 machinery');
    final txt = all.text.split('\n');
    expect(txt.first, '*Monthly Diesel & Average – All*');
    expect(txt[1], 'Rachana Construction Limited · Site: VTR · 01-11-2026 to 30-11-2026');
    final heads = [for (final l in txt) if (l.startsWith('*') && l.contains(' – ') && !l.startsWith('*Monthly')) l];
    expect(heads, ['*Bad (over 30% more diesel) – 3*', '*More diesel (10–30%) – 1*', '*Good – 1*', '*Very good – 1*', '*Check reading / Invalid data – 1*', '*No status (no readings) – 1*']);
    expect(txt, contains('1. *U359-B1* (Tipper) – Actual 2 km/L · Std 4 km/L – *Bad – 100% more diesel*'));
    expect(txt, contains('5. *U359-G1* (Tipper) – Actual 4 km/L · Std 4 km/L – Good'));
    expect(txt, contains('Total diesel of these: 341 Ltr'));
    final bad = monthlyDoc(fx(), true, sel: 'bad').share!;
    expect(bad.file, 'Diesel_Average_Bad_01-11-2026_to_30-11-2026.pdf');
    expect(bad.chips.take(3).toList(), ['Showing: Bad (over 30% more diesel)', '3 of 8 machinery', 'Highest % first']);
    expect(bad.text.split('\n'), contains('Total diesel of these: 230 Ltr'));
    expect(bad.text.contains('U359-M1'), false);
    expect(bad.rows.last.cells.take(4).toList(), ['Total of these 3 machinery', '', '', '230']);
    expect(monthlyDoc(fx(), false).share, isNull, reason: 'Monthly Diesel Issue: no Share');
  });

  test('the PDF: a real PDF, its lines in order; many machinery – as many pages as it takes, the heading row on each', () {
    final sh = monthlyDoc(fx(), true, sel: 'bad').share!;
    final b = reportSharePdf(sh), s = latin1.decode(b);
    expect(s, startsWith('%PDF-1.4'));
    expect(s, endsWith('%%EOF\n'));
    expect(s.indexOf('(U359-B1) Tj') < s.indexOf('(U359-B2) Tj') && s.indexOf('(U359-B2) Tj') < s.indexOf('(U359-H1) Tj'), true);
    expect(s.contains('(U359-M1) Tj'), false);
    expect(s, contains('/Count 1 '));
    final many = fx();
    final g = (many['groups'] as List).first as Map;
    g['rows'] = [for (var i = 0; i < 90; i++) {...((g['rows'] as List).first as Map), 'id': 'U359-X${i + 1}', 'statusCode': 'bad', 'status': 'Bad', 'pct': 200 - i}];
    final big = latin1.decode(reportSharePdf(monthlyDoc(many, true, sel: 'bad').share!));
    final pages = RegExp(r'/Count (\d+) ').firstMatch(big)!.group(1)!;
    expect(int.parse(pages), greaterThan(1));
    expect(RegExp(r'\(Actual average\) Tj').allMatches(big).length, int.parse(pages), reason: 'the heading row on every page');
    expect(big, contains('Page $pages of $pages'));
  });

  test('the print: "Showing: …" under the heading; Monthly Diesel Issue as before', () {
    final h = reportHtml(monthlyDoc(fx(), true, sel: 'bad'), company: 'Sketchline Industries', site: 'VTR', printed: '17-12-2026 01:30');
    expect(h, contains('Showing: Bad (over 30% more diesel) – 3 of 8 machinery'));
    expect(h.contains('U359-M1'), false);
    final issue = monthlyDoc(fx(), false);
    expect(lines(issue).first, '## Own machinery – 6');
    expect(issue.shown, '');
    expect(issue.kpiKeys, isEmpty);
  });

  testWidgets('the screen: a card pressed shows only its machinery – again or "Show all": all; Share: the PDF and the message straight to WhatsApp, the PDF in Downloads', (t) async {
    phone(t);
    final srv = FakeServer()..avgReportFile = 'avg359';
    final sent = <(String?, String, String)>[];
    final made = <String>[];
    Uint8List? saved;
    final wasOut = shareFileOut, wasSend = shareSend, wasDown = shareDownload;
    shareFileOut = (bytes, name) async {
      made.add(name);
      return '/cache/share/$name';
    };
    shareSend = (path, text, title) async {
      sent.add((path, text, title));
      return 'whatsapp';
    };
    shareDownload = (bytes, name, note) async {
      saved = bytes;
      return true;
    };
    addTearDown(() {
      shareFileOut = wasOut;
      shareSend = wasSend;
      shareDownload = wasDown;
    });
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    await t.tap(find.text('Monthly Diesel & Average'));
    await net(t);
    await tapK(t, 'rep-go');
    await net(t);
    expect(srv.reportAsked.single['fn'], 'getMonthlyAvgReport');
    expect(find.textContaining('Showing All – All 8 machinery'), findsOneWidget);
    expect(find.byKey(const Key('rep-showall')), findsNothing);
    for (final id in ['U359-B1', 'U359-M1', 'U359-G1', 'U359-N1']) {
      expect(find.textContaining(id), findsWidgets, reason: id);
    }
    await tapK(t, 'kpi-tap-bad-2');
    await net(t, 400);
    expect(find.textContaining('Showing Bad (over 30% more diesel) – 3 of 8 machinery'), findsOneWidget);
    expect(find.textContaining('U359-H1'), findsWidgets);
    expect(find.textContaining('U359-M1'), findsNothing);
    expect(find.textContaining('U359-G1'), findsNothing);
    expect(srv.reportAsked.length, 1, reason: 'a card asks the server nothing');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s230_avg_bad.png'));
    // Share → the PDF straight to WhatsApp (the short line with it)
    await tapK(t, 'rep-share');
    expect(find.byKey(const Key('sh-head')), findsOneWidget);
    expect(find.textContaining('Only what is shown: Bad (over 30% more diesel) · 3 of 8 machinery'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s230_avg_share.png'));
    await t.tap(find.byKey(const Key('sh-pdf')));
    await net(t, 600);
    expect(made, ['Diesel_Average_Bad_01-11-2026_to_30-11-2026.pdf']);
    expect(sent.last.$1, '/cache/share/Diesel_Average_Bad_01-11-2026_to_30-11-2026.pdf');
    expect(sent.last.$2, startsWith('Monthly Diesel & Average – Bad (over 30% more diesel) – '));
    // the message
    await tapK(t, 'rep-share');
    await t.tap(find.byKey(const Key('sh-text')));
    await net(t, 600);
    expect(sent.last.$1, isNull);
    expect(sent.last.$2, startsWith('*Monthly Diesel & Average – Bad (over 30% more diesel)*'));
    expect(sent.last.$2.contains('U359-M1'), false);
    // Download
    await tapK(t, 'rep-share');
    await t.tap(find.byKey(const Key('sh-save')));
    await net(t, 600);
    expect(latin1.decode(saved!).startsWith('%PDF-1.4'), true);
    expect(find.textContaining('Saved in Downloads'), findsOneWidget);
    // the same card again: all
    await settle(t, 4000);
    await tapK(t, 'kpi-tap-bad-2');
    await net(t, 400);
    expect(find.textContaining('Showing All'), findsOneWidget);
    expect(find.textContaining('U359-M1'), findsWidgets);
    // another card, then "Show all"
    await tapK(t, 'kpi-tap-good-4');
    await net(t, 400);
    expect(find.textContaining('Showing Good / Very good – 2 of 8 machinery'), findsOneWidget);
    await tapK(t, 'rep-showall');
    await net(t, 400);
    expect(find.textContaining('Showing All'), findsOneWidget);
    expect(srv.reportAsked.length, 1);
  }, tags: ['golden']);
}
