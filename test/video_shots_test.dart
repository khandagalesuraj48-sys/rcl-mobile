// (09-12-2026, his words: "user sathi vedio banwaych aahet … real images use kr app madhle") the app's REAL screens for the users' videos,
// in English, मराठी and हिंदी: sign in with the mobile number and the code; Home; IN; OUT; Attendance; Regularize a day; Leave. Made-up
// data (the test server's). Not a check of the app – a picture maker (branch screens-win/video-shots, never merged).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attendance.dart' show AttendanceScreen, attendSelfieForTest;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, make, net, pics, settle;

const langs = ['en', 'mr', 'hi'];
final words = <String, String>{};
Future<String> rd(String p) async => words[p.split('/').last] ?? '{}';
const why = {'en': 'Phone battery was dead', 'mr': 'फोनची बॅटरी संपली होती', 'hi': 'फ़ोन की बैटरी खत्म हो गई थी'};
const leaveWhy = {'en': 'Family function', 'mr': 'घरगुती कार्यक्रम', 'hi': 'घर का कार्यक्रम'};

void main() {
  setUpAll(() async {
    await loadFonts();
    for (final l in ['mr', 'hi']) {
      for (final f in ['web', 'app']) {
        words['${f}_$l.json'] = File('assets/i18n/${f}_$l.json').readAsStringSync();
      }
    }
  });
  tearDown(() => Lang.i.set(''));
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<void> shot(WidgetTester t, String name) async {
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    final f = find.byKey(Key(key));
    if (f.evaluate().isEmpty) await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(f);
    await settle(t, 300);
    await clearOfBar(t, f);
    await t.tap(f);
    await net(t);
  }

  for (final l in langs) {
    testWidgets('($l) sign in with the mobile number and the code', (t) async {
      phone(t);
      final srv = FakeServer()
        ..smsOn = true
        ..otpOn = true
        ..waOn = true;
      final s = make(srv);
      await s.api.keep.write(Session.kLang, l);
      await t.runAsync(() => Lang.i.set(l, read: rd));
      await t.runAsync(s.start);
      await t.runAsync(() => Lang.i.set(l, read: rd));
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await shot(t, 'v_${l}_01_number');
      await t.enterText(find.byKey(const Key('login-wa-mobile')), '9876543210');
      await settle(t, 400);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(t, 400);
      await shot(t, 'v_${l}_02_number_typed');
      await t.tap(find.byKey(const Key('login-go')));
      await net(t);
      await t.enterText(find.byKey(const Key('login-wa-code')), '482');
      await settle(t, 600);
      await shot(t, 'v_${l}_03_code');
    }, tags: ['golden']);

    testWidgets('($l) Home, IN, OUT, Attendance, Regularize a day, Leave', (t) async {
      phone(t);
      final kit = FakeAttendKit();
      AttendKit.kit = kit;
      final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
      attendSelfieForTest = (_) async => selfie;
      addTearDown(() {
        attendSelfieForTest = null;
        AttendKit.kit = AttendKit();
      });
      final srv = FakeServer()
        ..hrSite = true
        ..hrKey = 'hrme'
        ..hrOnlyUser = true
        ..hrShift = {'name': 'General', 'start': '08:30', 'end': '17:30'}
        ..hrComing = {'papers': [], 'birthday': false, 'work_years': 0};
      final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: rd)..clock = () => DateTime(2026, 10, 14, 10, 30);
      await s.api.keep.write(Session.kLang, l);
      await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
      await t.runAsync(() => Lang.i.set(l, read: rd));
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await net(t);
      if (find.byKey(const Key('gps-on')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const Key('gps-on')));
        await net(t);
      }
      await shot(t, 'v_${l}_10_home');
      // IN: one press on the dial – its steps, then "IN marked"
      await tapKey(t, 'hh-slide');
      await shot(t, 'v_${l}_11_in_marked');
      await settle(t, 3200);
      await net(t);
      await t.scrollUntilVisible(find.byKey(const Key('hh-slide')), -250, scrollable: find.byType(Scrollable).first);
      await settle(t, 400);
      await shot(t, 'v_${l}_12_home_duty');
      // OUT: asked first
      await tapKey(t, 'hh-slide');
      await shot(t, 'v_${l}_13_out_ask');
      await t.tap(find.byKey(const Key('so-yes')));
      await net(t);
      await shot(t, 'v_${l}_14_out_marked');
      if (find.byKey(const Key('att-ok')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const Key('att-ok')));
        await net(t);
      }
      await t.scrollUntilVisible(find.byKey(const Key('hh-slide')), -250, scrollable: find.byType(Scrollable).first);
      await settle(t, 400);
      await shot(t, 'v_${l}_15_home_done');
      // Attendance: the month, a day, the list
      await tapKey(t, 'nav-att');
      await t.drag(find.byKey(const Key('att-month-page')), const Offset(0, 3000));
      await settle(t, 600);
      await shot(t, 'v_${l}_20_month');
      await tapKey(t, 'att-d-2026-10-13');
      await t.scrollUntilVisible(find.byKey(const Key('att-day')), 250, scrollable: find.descendant(of: find.byKey(const Key('att-month-page')), matching: find.byType(Scrollable)).first);
      await settle(t, 400);
      await shot(t, 'v_${l}_21_day');
      await t.drag(find.byKey(const Key('att-month-page')), const Offset(0, 3000));
      await settle(t, 400);
      await tapKey(t, 'att-v-list');
      await shot(t, 'v_${l}_22_list');
      await tapKey(t, 'att-v-cal');
      // Regularize a day: the absent day → Regularize → the form → Send → his requests
      await tapKey(t, 'att-d-2026-10-12');
      await t.scrollUntilVisible(find.byKey(const Key('att-ask')), 250, scrollable: find.descendant(of: find.byKey(const Key('att-month-page')), matching: find.byType(Scrollable)).first);
      await settle(t, 400);
      await shot(t, 'v_${l}_23_day_absent');
      await tapKey(t, 'att-ask');
      await shot(t, 'v_${l}_24_reg_empty');
      await t.tap(find.byKey(const Key('reg-in')));
      await settle(t, 800);
      await shot(t, 'v_${l}_25_reg_time');
      await t.tap(find.byKey(const Key('tm-done')));
      await settle(t, 600);
      await t.tap(find.byKey(const Key('reg-out')));
      await settle(t, 800);
      await t.tap(find.byKey(const Key('tm-done')));
      await settle(t, 600);
      await t.enterText(find.byKey(const Key('reg-why')), why[l]!);
      await settle(t, 300);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(t, 600);
      await shot(t, 'v_${l}_26_reg_form');
      await t.ensureVisible(find.byKey(const Key('reg-send')));
      await settle(t, 300);
      await t.tap(find.byKey(const Key('reg-send')));
      await net(t);
      await shot(t, 'v_${l}_27_reg_sent');
      await settle(t, 4000);
      await net(t);
      await t.scrollUntilVisible(find.byKey(const Key('att-m-reqs')), 250, scrollable: find.descendant(of: find.byKey(const Key('att-month-page')), matching: find.byType(Scrollable)).first);
      await tapKey(t, 'att-m-reqs');
      await shot(t, 'v_${l}_28_reg_list');
      await t.pageBack();
      await net(t);
      // Leave: the page, + Apply, the form, Send, where it stands
      await tapKey(t, 'nav-leave');
      await shot(t, 'v_${l}_30_leave');
      await tapKey(t, 'leave-new');
      await shot(t, 'v_${l}_31_leave_empty');
      await t.enterText(find.byKey(const Key('leave-why')), leaveWhy[l]!);
      await settle(t, 300);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(t, 600);
      await shot(t, 'v_${l}_32_leave_form');
      await t.tap(find.byKey(const Key('leave-send')));
      await net(t);
      await shot(t, 'v_${l}_33_leave_sent');
      await settle(t, 4000);
      await net(t);
      await tapKey(t, 'lv-open-1');
      await shot(t, 'v_${l}_34_leave_detail');
    }, tags: ['golden']);
  }
}
