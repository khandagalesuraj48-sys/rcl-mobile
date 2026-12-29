// (3.204.0 – rcl-hr of 09-12-2026, his words: "REGULARIZATION LIMIT HAWAY EMPLOYEE 3 REGULARIZATION REPORTING MANAGER KADEH JATEIL 3 NANTRCHE
// DIRECT HEAD OFFICE HR KADE JAIL"; "jo parynt salary paid hot nahi to prynt regularization on asel tya month sathi") the app's own
// Attendance → the month → a day → "Regularize a day": past the month's limit the form says, before Send, where this request goes; a month
// whose salary is paid (or which the HO HR approved) has no "Regularize" and says why; an HR server of before: everything as before.
// Made-up data. Pictures: s204_reg_over, s204_reg_closed (tag golden).
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show regOverWords;
import 'package:rcl_mobile/screens/attendance.dart' show AttendanceScreen, attendSelfieForTest;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, pics, ready, settle;

void main() {
  setUpAll(loadFonts);

  test('the words: the 2nd, 3rd, 4th, 11th, 21st request; no limit or not past it – nothing', () {
    Map<String, dynamic> r(int count) => {'closed': false, 'why': '', 'count': count, 'limit': 3, 'to_name': 'Demo HO HR', 'next_to': count + 1 > 3 ? 'Demo HO HR' : ''};
    expect(regOverWords(r(3)), 'Your 4th request this month. The first 3 go by the usual steps – this one goes to Demo HO HR.');
    expect(regOverWords(r(10)), startsWith('Your 11th request'));
    expect(regOverWords(r(20)), startsWith('Your 21st request'));
    expect(regOverWords({'count': 1, 'limit': 1, 'next_to': 'Demo HO HR'}), startsWith('Your 2nd request'));
    expect(regOverWords({'count': 2, 'limit': 2, 'next_to': 'Demo HO HR'}), startsWith('Your 3rd request'));
    expect(regOverWords(r(1)), '', reason: 'within the limit: the usual steps');
    expect(regOverWords(const {}), '', reason: 'an HR server of before');
  });

  Future<FakeServer> month(WidgetTester t, Map<String, dynamic>? reg) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    attendSelfieForTest = (_) async => Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrReg = reg;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(const AttendanceScreen())).ignore();
    await net(t);
    await tap(t, 'att-month');
    await tap(t, 'att-d-2026-10-12'); // a day gone, absent
    return srv;
  }

  testWidgets('past the month\'s limit: "Your 4th request … goes to (name)" before Send; sent as always', (t) async {
    final srv = await month(t, {'closed': false, 'why': '', 'count': 3, 'limit': 3, 'to_name': 'Demo HO HR', 'next_to': 'Demo HO HR'});
    expect(find.byKey(const Key('att-closed')), findsNothing);
    await tap(t, 'att-ask');
    expect(find.byKey(const Key('reg-over')), findsOneWidget);
    expect(find.text('Your 4th request this month. The first 3 go by the usual steps – this one goes to Demo HO HR.'), findsOneWidget);
    expect(find.textContaining('your reporting manager (when you have one)'), findsNothing, reason: 'not the usual steps');
    await t.enterText(find.byKey(const Key('reg-why')), 'Phone was dead');
    await t.tap(find.byKey(const Key('reg-in')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('tm-done')));
    await settle(t, 600);
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 400);
    await t.ensureVisible(find.byKey(const Key('reg-over')));
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s204_reg_over.png'));
    await tap(t, 'reg-send');
    final rq = srv.hrSent.lastWhere((x) => x['action'] == 'regAsk');
    expect([rq['day'], rq['in_time'], rq['reason']], ['2026-10-12', '09:00', 'Phone was dead'], reason: 'the same request – the server sends it on');
  }, tags: ['golden']);

  testWidgets('within the limit: the usual words', (t) async {
    await month(t, {'closed': false, 'why': '', 'count': 1, 'limit': 3, 'to_name': 'Demo HO HR', 'next_to': ''});
    await tap(t, 'att-ask');
    expect(find.byKey(const Key('reg-over')), findsNothing);
    expect(find.textContaining('Sent to your reporting manager'), findsOneWidget);
  });

  testWidgets('(3.268.0) Personal or Official: office work asks where and for what, is not counted, also past the limit; My regularization shows both numbers', (t) async {
    Map<String, dynamic> reg(int n) => {'closed': false, 'why': '', 'types': true, 'count': n, 'official': 2, 'limit': 3, 'to_name': 'Demo HO HR', 'next_to': n >= 3 ? 'Demo HO HR' : '', 'flow': {'ok': true}, 'flow_official': {'ok': true}};
    final srv = await month(t, reg(2));
    await tap(t, 'att-ask');
    expect(find.byKey(const Key('reg-why')), findsOneWidget);
    expect(find.text('This will be 3 of 3 for this month.'), findsOneWidget);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s268_reg_personal.png'));
    await tap(t, 'reg-official');
    expect(find.byKey(const Key('reg-why')), findsNothing);
    expect(find.text('Not counted. You still have 1 of 3 left.'), findsOneWidget);
    await t.tap(find.byKey(const Key('reg-in')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('tm-done')));
    await settle(t, 600);
    await tap(t, 'reg-send');
    expect(srv.hrSent.where((x) => x['action'] == 'regAsk'), isEmpty, reason: 'where and what must be written');
    expect(find.text('Write where you went.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('reg-place')), 'PWD office');
    await t.enterText(find.byKey(const Key('reg-work')), 'Bill submission');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 400);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s268_reg_official.png'));
    await tap(t, 'reg-send');
    final rq = srv.hrSent.lastWhere((x) => x['action'] == 'regAsk');
    expect([rq['type'], rq['place'], rq['work']], ['official', 'PWD office', 'Bill submission']);
    expect(t.takeException(), isNull);
  });

  testWidgets('an HR server of before (no "reg"): exactly as before', (t) async {
    await month(t, null);
    expect(find.byKey(const Key('att-closed')), findsNothing);
    await tap(t, 'att-ask');
    expect(find.byKey(const Key('reg-over')), findsNothing);
    expect(find.byKey(const Key('reg-closed')), findsNothing);
    expect(find.byKey(const Key('reg-send')), findsOneWidget);
  });

  testWidgets('a month whose salary is paid: no "Regularize" – why, in his words', (t) async {
    await month(t, {'closed': true, 'why': 'paid', 'count': 0, 'limit': null});
    expect(find.byKey(const Key('att-ask')), findsNothing);
    expect(find.text('Salary of this month is already paid, so attendance cannot be regularized. Please contact HR.'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('att-closed')));
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s204_reg_closed.png'));
  }, tags: ['golden']);

  testWidgets('a month the HO HR approved: no "Regularize" – why', (t) async {
    await month(t, {'closed': true, 'why': 'approved', 'count': 0, 'limit': null});
    expect(find.byKey(const Key('att-ask')), findsNothing);
    expect(find.text('Attendance of this month is already approved by HO HR. Please contact HR.'), findsOneWidget);
  });
}

Future<void> tap(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  if (f.evaluate().isEmpty) await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await settle(t, 300);
  await clearOfBar(t, f);
  await t.tap(f);
  await net(t);
}
