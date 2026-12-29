// (3.263.0, 28-12-2026) "in kel ki 2 hours nantr out krta yeil tyahe adhi nahi" (rcl-hr min_shift) – said on the page and before a selfie; "emergency leave … kona kade pending ahe te kahich samjena" – whom it waits
// for, by name, and its papers for the person of its step (rcl-hr step 47); the punch carries HR's sealed time of the press; My Team: one person's amount is not shown.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show attendSelfieForTest;
import 'package:rcl_mobile/screens/hr_office.dart';
import 'package:rcl_mobile/screens/leave.dart';
import 'package:rcl_mobile/screens/my_docs.dart' show FileViewer;
import 'package:rcl_mobile/screens/team_tv_kit.dart' show tvEst;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show attPage, clearOfBar, loadFonts, net, ready, settle;

void main() {
  setUpAll(loadFonts);

  Future<(FakeServer, FakeAttendKit, List<int>)> start(WidgetTester t, void Function(FakeServer) set) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    final kit = FakeAttendKit(), selfies = <int>[];
    AttendKit.kit = kit;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async {
      selfies.add(1);
      await Future<void>.delayed(const Duration(seconds: 1)); // (a selfie takes a moment)
      return jpg;
    };
    addTearDown(() {
      t.view.reset();
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()..hrSite = true;
    set(srv);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await attPage(t);
    return (srv, kit, selfies);
  }

  Future<void> press(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('att-punch')));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(const Key('att-punch')));
    await t.tap(find.byKey(const Key('att-punch')));
    await t.pump();
    await net(t);
  }

  List<Map> sent(FakeServer srv) => [for (final x in srv.hrSent) if (x['action'] == 'punch') x];

  testWidgets('OUT too soon after IN: the time stands on the page; pressed – said before a selfie, nothing sent; the time has come – marked', (t) async {
    final (srv, _, selfies) = await start(t, (s) => s.hrOutAfter = '12:30');
    expect(find.byKey(const Key('att-out-after')), findsNothing, reason: 'before IN nothing is said');
    await press(t); // IN
    expect(srv.hrPunches.length, 1);
    await net(t);
    expect(selfies.length, 1);
    await press(t); // OUT – too soon
    expect(find.textContaining('OUT can be marked after 12:30'), findsWidgets);
    expect([srv.hrPunches.length, selfies.length, sent(srv).length], [1, 1, 1], reason: 'no selfie, nothing sent');
    expect(find.byKey(const Key('att-out-after')), findsOneWidget);
    srv.hrOutAfter = null; // the two hours are over – the page is not read again by hand
    await press(t);
    expect(srv.hrPunches.length, 2);
    expect(srv.hrPunches.last['kind'], 'out');
    expect(find.byKey(const Key('att-out-after')), findsNothing);
  });

  testWidgets('a punch cut on its way goes with HR\'s sealed time of the press, not the page\'s older one', (t) async {
    final (srv, kit, _) = await start(t, (s) => s
      ..hrSeal = 1791954000123
      ..hrPunch500 = 6);
    await press(t);
    for (var i = 0; i < 80 && srv.hrPunches.isEmpty; i++) {
      await net(t, 8000);
    }
    expect(srv.hrPunches.length, 1);
    final last = sent(srv).last;
    expect(last['offline'], true);
    expect([last['anchor_server'], last['anchor_sig']], [1791954000123, 'fresh-seal']);
    expect(last['anchor_elapsed'], isNotNull);
    expect(kit.files.keys.where((k) => k.contains('_q_')), isEmpty);
  });

  testWidgets('an emergency leave: whom it waits for, by name and step; for the person of its step its papers', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: LeaveScreen(ask: (b) async => {
          'ok': true, 'month': {'credit': 0, 'added': 0, 'used': 0}, 'ledger': const [], 'requests': const [], 'ask': {'ok': true},
          'special': [
            {'id': 5, 'kind': 'leave', 'from': '2026-12-26', 'to': '2026-12-26', 'status': 'pending', 'reason': 'Fever', 'files': const [], 'waits': 'Demo Manager', 'flow': {'step': 0, 'of': 2}},
            {'id': 6, 'kind': 'leave', 'from': '2026-12-27', 'to': '2026-12-27', 'status': 'pending', 'reason': 'Fever', 'files': const [], 'waits': 'the HO HR: Demo HR'},
          ],
        })));
    await settle(t, 1500);
    expect(find.text('Pending with: Demo Manager · step 1 / 2'), findsOneWidget);
    expect(find.text('Pending with: HO HR: Demo HR'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    final asked = <Map>[];
    await t.pumpWidget(MaterialApp(
        home: ApprovalsScreen(ask: (b) async {
      asked.add(b);
      return switch (b['action']) {
        'wfMine' => {'ok': true, 'rows': [
          {'kind': 'special', 'what': 'Emergency leave & late correction', 'ref': 5, 'code': 'DEMO01', 'name': 'Demo Person D', 'site': 'HO', 'text': 'Emergency leave · 26-12-2026', 'reason': 'Medical – Fever', 'since': '2026-12-26T05:00:00Z', 'employee_id': 1, 'special': true, 'papers': [{'n': 0, 'name': 'Doctor.jpg'}], 'step': 0, 'of': 2, 'chain': const []},
        ]},
        'spPaper' => {'ok': true, 'url': 'https://files.test/sp.jpg'},
        _ => {'ok': true, 'rows': [], 'flows': []},
      };
    })));
    await settle(t, 1200);
    expect(find.textContaining('Medical – Fever'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('wf-sp-special:5-0')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('wf-sp-special:5-0')));
    await settle(t, 900);
    expect(find.byType(FileViewer), findsOneWidget);
    expect(asked.any((b) => b['action'] == 'spPaper' && b['id'] == 5 && b['n'] == 0), true);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('My Team: an amount that would be one person\'s is not shown', (t) async {
    await t.pumpWidget(MaterialApp(home: Column(children: [tvEst('off', hidden: true), tvEst('off')])));
    expect(find.text('One person – not shown'), findsOneWidget);
    expect(find.text('Not counted'), findsOneWidget);
  });
}
