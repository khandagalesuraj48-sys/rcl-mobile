// (3.258.0 – his words of 26-12-2026 and his pictures 3 and 5, final)
//   1. Small mobile: the day – P / A in one press, a person's times and work place, "OUT later", "All the rest present", Save sends exactly that; what the server refused stands under the name;
//   2. who has no app: "No punch in 14 days", ticks, marked; "Marked" pressed = he has the app now;
//   3. the leave pop-up: only where the rule is ON, once an opening, only OK closes it – then Apply; "Sick or a sudden problem?" opens the special request;
//   4. the menu's sign only for who may fill.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/screens/leave.dart';
import 'package:rcl_mobile/screens/small_mobile.dart';
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'screens_test.dart' show loadFonts, pics;

Future<void> settle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Map<String, dynamic> person(String x, String state, {Map? shift = const {'in': '08:00', 'out': '18:00', 'next': false}, String i = '', String o = '', bool noOut = false, String by = '', String place = ''}) => {
      'id': 'id-$x', 'code': 'RCL900$x', 'name': 'Demo Person $x', 'category': 'labour', 'designation': 'Helper', 'site': 'S1', 'state': state, 'in': i, 'out': o, 'out_next': false, 'shift': shift, 'by': by, 'at': '', 'no_out': noOut, 'place': place,
    };
Map<String, dynamic> dayOf(List<Map<String, dynamic>> p, {int saved = 0, List failed = const [], String day = '2026-12-26'}) => {'ok': true, 'day': day, 'today': '2026-12-26', 'from': '2026-11-26', 'people': p, 'count': const {}, 'places': {'S1': const ['Batching plant', 'Site office']}, 'saved': saved, 'failed': failed};

void main() {
  final sent = <Map<String, dynamic>>[];
  setUp(sent.clear);
  final four = [person('A', 'P', i: '08:00', o: '18:00', by: 'Rig Boss'), person('B', ''), person('C', ''), person('D', '', shift: null), person('E', 'self', i: '08:05')];

  Future<void> press(WidgetTester t, String key) async {
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 100);
    await t.tap(find.byKey(Key(key)));
    await settle(t, 500);
  }

  void phone(WidgetTester t) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
  }

  String line(WidgetTester t, String x) => (t.widget(find.byKey(Key('sm-line-RCL900$x'))) as Text).data ?? '';

  testWidgets('the day: P and A in one press, his times and work place, "OUT later", all the rest present – exactly that is sent', (t) async {
    phone(t);
    await t.pumpWidget(MaterialApp(home: SmallMobileScreen(ask: (b) async {
      sent.add(b);
      return b['action'] == 'smallDaySave'
          ? dayOf([person('A', 'P', i: '08:00', o: '18:00'), person('B', 'A'), person('C', 'P', i: '08:10', noOut: true, place: 'Site office'), person('D', '', shift: null), four[4]], saved: 2, failed: [
              {'id': 'id-D', 'why': 'The time to set this day right is over.'}
            ])
          : dayOf(four);
    })));
    await settle(t, 800);
    expect((t.widget(find.byKey(const Key('sm-n-p'))) as Text).data, '2');
    expect((t.widget(find.byKey(const Key('sm-n-0'))) as Text).data, '3');
    expect(line(t, 'A'), '08:00 AM – 06:00 PM');
    expect(find.text('Filled by Rig Boss'), findsOneWidget);
    expect(find.byKey(const Key('sm-P-RCL900E')), findsNothing, reason: 'he marked it himself');
    expect(line(t, 'E'), startsWith('Marked by himself'));
    await press(t, 'sm-A-RCL900B');
    expect(line(t, 'B'), 'Absent');
    // the times of one person
    await press(t, 'sm-row-RCL900C');
    expect(find.byKey(const Key('sm-in')), findsOneWidget);
    await press(t, 'sm-out');
    await t.tap(find.byKey(const Key('tm-clear')));
    await settle(t, 600);
    expect(find.byKey(const Key('sm-later')), findsOneWidget, reason: 'OUT later: said that it must be given');
    await t.tap(find.byKey(const Key('sm-place')));
    await settle(t, 500);
    await t.tap(find.text('Site office').last);
    await settle(t, 500);
    await press(t, 'sm-present');
    // his sheet saves him alone; what was chosen for the others waits for "Save"
    expect(sent.last['rows'], [
      {'id': 'id-C', 'mark': 'P', 'in_time': '08:00', 'out_time': '', 'place': 'Site office'}
    ]);
    expect(sent.last['day'], '2026-12-26');
    expect(line(t, 'C'), '08:10 AM – OUT later · Site office', reason: 'as the server kept it');
    expect(line(t, 'B'), 'Absent');
    expect(find.text('Save (1)'), findsOneWidget);
    await settle(t, 4000);
    // no shift: P asks the times
    await press(t, 'sm-P-RCL900D');
    expect(find.byKey(const Key('sm-in')), findsOneWidget);
    await press(t, 'sm-present');
    expect(find.byKey(const Key('sm-why-RCL900D')), findsOneWidget, reason: 'what was refused stands under the name');
    await settle(t, 4000);
    await press(t, 'sm-save');
    await settle(t, 800);
    expect(sent.last['rows'], [
      {'id': 'id-B', 'mark': 'A'}
    ]);
    await settle(t, 4000);
    // the rest present: nobody left with a shift and nothing filled
    expect((t.widget(find.byKey(const Key('sm-rest'))) as OutlinedButton).onPressed, isNull);
  });

  testWidgets('"All the rest present": everybody not filled who has a shift – and what is not saved is asked about', (t) async {
    phone(t);
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (c) => TextButton(
                onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => SmallMobileScreen(ask: (b) async => dayOf(four)))), child: const Text('open')))));
    await t.tap(find.text('open'));
    await settle(t, 900);
    await press(t, 'sm-rest');
    expect((t.widget(find.byKey(const Key('sm-n-p'))) as Text).data, '4');
    expect((t.widget(find.byKey(const Key('sm-n-0'))) as Text).data, '1', reason: 'the one without a shift is not filled by itself');
    await t.tap(find.byKey(const Key('hr-back')));
    await settle(t, 500);
    expect(find.text('Leave without saving?'), findsOneWidget);
    await t.tap(find.byKey(const Key('sm-leave')));
    await settle(t, 900);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('who has no app: the quiet ones first, ticked and marked; "Marked" pressed = he has the app now', (t) async {
    phone(t);
    Map<String, dynamic> list(bool a) => {
          'ok': true, 'may': true, 'today': '2026-12-26', 'days': 14, 'done': 1,
          'people': [
            {'id': 'id-A', 'code': 'RCL900A', 'name': 'Demo Person A', 'designation': 'Operator', 'last': '', 'small': a ? {'from': '2026-12-26'} : null},
            {'id': 'id-B', 'code': 'RCL900B', 'name': 'Demo Person B', 'designation': 'Labour', 'last': '', 'small': null},
            {'id': 'id-C', 'code': 'RCL900C', 'name': 'Demo Person C', 'designation': 'Driver', 'last': '2026-12-26T03:00:00Z', 'small': null},
          ]
        };
    await t.pumpWidget(MaterialApp(home: SmallPeopleScreen(ask: (b) async {
      sent.add(b);
      return list(b['action'] == 'smallMarkSave' && b['on'] == true);
    })));
    await settle(t, 800);
    expect(find.text('No punch in 14 days 2'), findsOneWidget);
    expect(find.byKey(const Key('sp-row-RCL900C')), findsNothing, reason: 'he marks IN / OUT himself');
    await press(t, 'sp-all');
    expect(find.byKey(const Key('sp-row-RCL900C')), findsOneWidget);
    await press(t, 'sp-row-RCL900A');
    expect(find.text('Mark 1 as small mobile'), findsOneWidget);
    await press(t, 'sp-mark');
    expect(find.textContaining('no app for these 1'), findsOneWidget);
    await t.tap(find.byKey(const Key('sp-yes')));
    await settle(t, 800);
    expect(sent.last, {'action': 'smallMarkSave', 'ids': ['id-A'], 'on': true, 'reason': 'Keypad phone'});
    expect(find.byKey(const Key('sp-is-RCL900A')), findsOneWidget);
    await settle(t, 4000);
    await press(t, 'sp-row-RCL900A');
    await t.enterText(find.byKey(const Key('sp-why')), 'has a new phone');
    await t.tap(find.byKey(const Key('sp-yes')));
    await settle(t, 800);
    expect(sent.last, {'action': 'smallMarkSave', 'ids': ['id-A'], 'on': false, 'reason': 'has a new phone'});
    await settle(t, 4000);
  });

  Map<String, dynamic> leave({bool rule = true, bool flow = true}) => {
        'ok': true, 'today': '2026-12-26', 'paper': true, 'book': false, 'policy': null, 'balance': 3, 'paid': 3, 'comp': 0, 'booked': 0, 'pending': 0, 'available': 3,
        'month': {'credit': 0, 'added': 0, 'used': 0}, 'ledger': const [], 'requests': const [], 'special': const [],
        'ask': flow ? {'ok': true} : {'ok': false, 'words': const {'en': 'Nobody is set.', 'mr': 'कोणी नाही.'}},
        'notice': rule ? {'days': 5, 'today': '2026-12-26', 'earliest': '2027-01-01', 'renew_at': 0, 'words': const {'en': 'x', 'mr': 'x'}} : null,
      };

  testWidgets('the leave pop-up: today, from which day; only OK closes it, then Apply; not where the rule is OFF', (t) async {
    phone(t);
    await t.pumpWidget(MaterialApp(home: LeaveScreen(ask: (b) async => leave())));
    await settle(t, 1500);
    expect(find.byKey(const Key('lr-box')), findsOneWidget);
    expect(find.text('Ask for leave at least 5 days before'), findsOneWidget);
    expect(find.textContaining('Today is 26-12-2026'), findsOneWidget);
    expect((t.widget(find.byKey(const Key('lr-first'))) as Text).data, '01-01-2027');
    await t.tapAt(const Offset(5, 5));
    await settle(t, 500);
    expect(find.byKey(const Key('lr-box')), findsOneWidget, reason: 'a touch outside does not close it');
    await press(t, 'lr-ok');
    expect(find.byKey(const Key('lr-box')), findsNothing);
    await press(t, 'leave-new');
    expect(find.byKey(const Key('leave-cal')), findsOneWidget);
    // the rule OFF, or nobody set to decide a leave: no pop-up
    for (final j in [leave(rule: false), leave(flow: false)]) {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(MaterialApp(home: LeaveScreen(key: UniqueKey(), ask: (b) async => j)));
      await settle(t, 1500);
      expect(find.byKey(const Key('lr-box')), findsNothing);
    }
    // sick: the special request
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(home: LeaveScreen(key: UniqueKey(), ask: (b) async => leave())));
    await settle(t, 1500);
    await press(t, 'lr-sick');
    await settle(t, 500);
    expect(find.byKey(const Key('lr-box')), findsNothing);
    expect(find.byKey(const Key('sp-send')), findsOneWidget, reason: 'the special request to HR');
  });

  testWidgets('pictures', (t) async {
    await loadFonts();
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    addTearDown(t.view.reset);
    await t.runAsync(() => Lang.i.set('mr'));
    Future<void> shot(String n) async {
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s258_$n.png'));
    }

    Widget app(Widget w) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Noto', fontFamilyFallback: const ['NotoDeva']), home: HrLook(key: UniqueKey(), child: w));
    for (final dark in [false, true]) {
      t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
      final d = dark ? '_dark' : '';
      await t.pumpWidget(app(SmallMobileScreen(canMark: true, ask: (b) async => dayOf(four))));
      await settle(t, 900);
      await press(t, 'sm-A-RCL900B');
      await shot('day$d');
      await press(t, 'sm-row-RCL900C');
      await settle(t, 600);
      await shot('one$d');
      await t.tapAt(const Offset(10, 60));
      await settle(t, 600);
      await t.pumpWidget(app(LeaveScreen(ask: (b) async => leave())));
      await settle(t, 1600);
      await shot('leave$d');
      await press(t, 'lr-ok');
    }
    t.platformDispatcher.clearPlatformBrightnessTestValue();
    await t.pumpWidget(app(SmallPeopleScreen(
        ask: (b) async => {
              'may': true, 'days': 14, 'people': [for (final x in ['A', 'B', 'C', 'E', 'M']) {'id': x, 'code': 'RCL900$x', 'name': 'Demo Person $x', 'designation': 'Operator', 'last': '', 'small': x == 'E' ? {'from': '2026-12-20'} : null}]
            })));
    await settle(t, 900);
    await press(t, 'sp-row-RCL900A');
    await press(t, 'sp-row-RCL900B');
    await shot('people');
    // a folded phone's cover and big letters: nothing overflows
    t.view.physicalSize = const Size(280 * 2, 653 * 2);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    await t.pumpWidget(app(SmallMobileScreen(canMark: true, ask: (b) async => dayOf(four))));
    await settle(t, 900);
    await press(t, 'sm-row-RCL900C');
    await shot('one_small');
    await t.pumpWidget(const SizedBox());
    await settle(t, 200);
    await t.pumpWidget(app(LeaveScreen(ask: (b) async => leave())));
    await settle(t, 1600);
    await shot('leave_small');
    t.platformDispatcher.clearTextScaleFactorTestValue();
    await t.runAsync(() => Lang.i.set(''));
  }, tags: ['golden']);
}
