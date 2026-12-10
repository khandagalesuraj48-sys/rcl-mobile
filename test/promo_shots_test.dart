// (09-12-2026, his request for a 30 s LION promo: "Real Software UI Animations · Mobile and Desktop Mockups · actual software screens";
// "काल्पनिक Software Features किंवा गोपनीय Employee Data दाखवू नकोस") THE APP ITSELF on a computer's width, on the test server's made-up
// data (Rahul Patil – a demo name). Not a check – pictures for the promo (branch screens-win/video-shots, never merged).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/notes_screens.dart' show kNoteSetupDone;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, pics, net;

Future<void> shot(WidgetTester t, String name) async {
  await pics(t);
  final el = find.byType(MaterialApp).evaluate().first;
  final fut = captureImage(el);
  await t.runAsync(() async {
    final im = await fut;
    final bd = await im.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/promo').createSync(recursive: true);
    File('build/promo/$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
    im.dispose();
  });
}

void main() {
  setUpAll(loadFonts);

  for (final mode in ['erp', 'hroffice', 'hrme']) {
    testWidgets('promo desktop – $mode', (t) async {
      t.view.physicalSize = const Size(2880, 1800);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      AttendKit.kit = FakeAttendKit();
      addTearDown(() {
        AttendKit.kit = AttendKit();
        Lang.i.set('');
      });
      final srv = FakeServer()..net = {'rollout': 'all'};
      if (mode != 'erp') {
        srv
          ..hrSite = true
          ..hrKey = mode == 'hroffice' ? 'hr' : 'hrme'
          ..hrOnlyUser = true
          ..hrOnlyOffice = mode == 'hroffice'
          ..hrV198 = true
          ..hrShift = {'name': 'General', 'start': '08:30', 'end': '17:30'}
          ..hrComing = {'papers': [], 'birthday': false, 'work_years': 0}
          ..hrQuick = {'approvals': {'ok': true, 'may': true, 'count': 3}, 'onboarding': {'ok': true, 'may': true, 'count': 2}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 2}};
      }
      final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')
        ..companyCode = 'RCL'
        ..clock = () => DateTime(2026, 10, 14, 10, 30);
      await s.api.keep.write('ai_consent_ok', '1');
      await s.api.keep.write(Session.kCompany, 'RCL');
      await s.api.keep.write(Session.kLang, 'en');
      await s.api.keep.write(kNoteSetupDone, '1');
      await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await net(t);
      if (find.byKey(const Key('gps-on')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const Key('gps-on')));
        await net(t);
      }
      await shot(t, '${mode}_home');
      if (mode == 'erp') {
        if (s.siteHome) {
          s.pickModule('mechanical');
          await net(t);
          await net(t);
          await shot(t, 'erp_mech');
        }
      }
    }, tags: ['golden'], timeout: const Timeout(Duration(minutes: 5)));
  }
}
