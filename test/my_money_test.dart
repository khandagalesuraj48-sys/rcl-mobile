// (3.275.0, rcl-hr step 57) WHAT HR ENTERED FOR HIS SALARY – made-up numbers of a made-up person: his own yes with an OTP (a wrong one said, nothing agreed), "I do not agree" with why; "This is not right" and
// HR's answer; the list; the way in on the Salary page only where the server has it; the approver's details; the lines of My salary.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/screens/hr_me.dart' show SalarySlipsScreen;
import 'package:rcl_mobile/screens/my_money.dart';
import 'package:rcl_mobile/screens/pay_live.dart' show MySalaryScreen;
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'screens_test.dart' show loadFonts, pics;
import 'team_pay_test.dart' show livePay;

Future<void> settle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

final sign = {'what': 'loan', 'id': 4, 'kind': 'loan', 'title': 'Loan of ₹ 12,000', 'text': '6 instalments of ₹ 2,000, from the salary of February 2027', 'reason': 'He asked on paper', 'by': 'Demo HR'};
Map<String, dynamic> adj(int id, String kind, num amount, String status, {List talk = const [], num? days}) => {
      'id': id, 'no': 'ADJ-0000$id', 'kind': kind, 'what': kind, 'ded': kind.startsWith('ded'), 'amount': amount, 'days': days, 'rate': days == null ? null : amount / days, 'month': '2026-12', 'ref_month': '2026-11', 'status': status,
      'ground_name': 'Absent days that were paid', 'reason': 'Absent 3 to 7', 'waits': status == 'pending' ? 'Demo Manager' : '', 'talk': talk, 'files': const [], 'by': 'Demo HR', 'at': '2027-01-01T05:00:00Z', //
    };
Map<String, dynamic> money({List s = const [], List a = const [], bool ready = true}) => {
      'ready': ready, 'sign': s, 'adjustments': a, 'changes': const [], 'now': const {'loan': 0, 'advance': 0, 'to_take': 5000, 'to_give': 0},
      'ledger': a.isEmpty ? const [] : const [{'k': 'salary', 'month': '2026-11', 'on': '2026-12-05', 'no': 'PAY-1', 'text': 'Salary of November 2026', 'give': 30000, 'take': 0, 'left': null}, {'k': 'adjust', 'month': '2026-12', 'on': '', 'no': 'ADJ-00001', 'text': 'Days deducted (5)', 'give': 0, 'take': 5000, 'left': null}], //
    };

void main() {
  final sent = <Map<String, dynamic>>[];
  setUp(sent.clear);
  void sms(WidgetTester t) => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('sl/sms'), (c) async => c.method == 'hash' ? 'abcdefghijk' : null);
  void phone(WidgetTester t, {double w = 390, double h = 844}) {
    sms(t);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(w, h);
    addTearDown(t.view.reset);
  }

  Widget app(Object Function(Map<String, dynamic>) on, {Widget Function(Future<Map<String, dynamic>> Function(Map<String, dynamic>))? page}) {
    Future<Map<String, dynamic>> ask(Map<String, dynamic> b) async {
      sent.add(b);
      final r = on(b);
      if (r is ApiError) throw r;
      return Map<String, dynamic>.from(r as Map);
    }

    return MaterialApp(home: HrLook(child: page == null ? MyMoneyScreen(key: UniqueKey(), ask: ask) : page(ask)));
  }

  Future<void> press(WidgetTester t, String k) async {
    await t.ensureVisible(find.byKey(Key(k)));
    await settle(t, 200);
    await t.tap(find.byKey(Key(k)));
    await settle(t, 900);
  }

  testWidgets('his own yes: the OTP goes when he asks, a wrong one is said, the right one agrees; nothing is agreed by itself', (t) async {
    phone(t);
    var signed = false;
    await t.pumpWidget(app((b) => switch (b['action']) {
          'moneyOtp' => {'sent': true, 'via': 'sms', 'to': '••••1234', 'wait': 60, 'minutes': 10},
          'moneySign' => b['code'] == '123456' ? (() { signed = true; return money(); })() : ApiError('The OTP is wrong or has expired. 4 tries left.', code: 'wrong'),
          _ => money(s: signed ? const [] : [sign]),
        }));
    await settle(t, 600);
    expect(find.text('Loan of ₹ 12,000'), findsOneWidget);
    expect(sent.map((b) => b['action']), ['myMoney']);
    await press(t, 'mn-agree-4');
    expect(sent.last['action'], 'moneyOtp');
    expect(find.textContaining('••••1234'), findsOneWidget);
    await t.enterText(find.byKey(const Key('mn-code')), '111111');
    await settle(t, 900);
    expect(find.byKey(const Key('mn-otp-err')), findsOneWidget);
    expect(signed, isFalse);
    await t.enterText(find.byKey(const Key('mn-code')), '123456');
    await settle(t, 1200);
    expect(signed, isTrue);
    expect(find.byKey(const Key('mn-otp')), findsNothing);
    expect(find.byKey(const Key('mn-none')), findsOneWidget);
    await settle(t, 5000);
  });

  testWidgets('"I do not agree" needs why; "This is not right" goes to HR and the answer stands there; seen once', (t) async {
    phone(t);
    final a = adj(1, 'ded_days', 5000, 'approved', days: 5);
    await t.pumpWidget(app((b) => switch (b['action']) {
          'moneyNo' => money(a: [a]),
          'myMoneySay' => b['seen'] == true ? money(a: [adj(1, 'ded_days', 5000, 'approved', days: 5, talk: [{'k': 'seen'}])]) : money(a: [adj(1, 'ded_days', 5000, 'approved', days: 5, talk: [{'k': 'wrong', 'name': 'Demo', 'text': b['text']}, {'k': 'answer', 'name': 'Demo HR', 'text': 'The register is attached'}])]),
          _ => money(s: [sign], a: [a, adj(2, 'arr_amount', 1200, 'pending')]),
        }));
    await settle(t, 600);
    expect(find.text('− ₹ 5,000'), findsWidgets);
    expect(find.textContaining('Pending with Demo Manager'), findsOneWidget);
    await press(t, 'mn-no-4');
    expect(t.widget<FilledButton>(find.byKey(const Key('mn-words-go'))).onPressed, isNull);
    await t.enterText(find.byKey(const Key('mn-words')), 'I did not ask');
    await settle(t, 200);
    await press(t, 'mn-words-go');
    expect(sent.last, {'action': 'moneyNo', 'what': 'loan', 'id': 4, 'why': 'I did not ask'});
    await settle(t, 4000);
    await press(t, 'mn-wrong-1');
    await t.enterText(find.byKey(const Key('mn-words')), 'I was on leave');
    await settle(t, 200);
    await press(t, 'mn-words-go');
    expect(find.text('You: I was on leave'), findsOneWidget);
    expect(find.text('Demo HR: The register is attached'), findsOneWidget);
    await settle(t, 4000);
    await press(t, 'mn-seen-1');
    expect(find.byKey(const Key('mn-seen-1')), findsNothing);
    await settle(t, 5000);
  });

  testWidgets('the way in on the Salary page: only where the server has it; his yes said in red', (t) async {
    phone(t);
    for (final ready in [false, true]) {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(app((b) => b['action'] == 'myMoney' ? money(s: [sign], ready: ready) : {'on': false, 'slips': const []}, page: (ask) => SalarySlipsScreen(key: UniqueKey(), ask: ask)));
      await settle(t, 800);
      expect(find.byKey(const Key('slips-money')), ready ? findsOneWidget : findsNothing);
      expect(find.byKey(const Key('slips-money-wait')), ready ? findsOneWidget : findsNothing);
    }
    await press(t, 'slips-money');
    expect(find.byKey(const Key('mn-page')), findsOneWidget);
  });

  testWidgets('the approver: before → after and the papers, nothing to press; My salary shows the lines', (t) async {
    phone(t);
    final one = {...adj(1, 'ded_days', 5000, 'pending', days: 5), 'emp': {'name': 'Demo Person'}, 'files': [{'id': 'f', 'name': 'Letter.pdf', 'mime': 'application/pdf'}],
      'effect': {'before': {'present': 31, 'payable': 31, 'gross': 31000, 'deductions': 0, 'net': 31000}, 'after': {'present': 31, 'payable': 26, 'gross': 26000, 'deductions': 0, 'net': 26000}, 'capped': 0, 'wait': 0}};
    await t.pumpWidget(app((b) => one, page: (ask) => MoneyOneScreen(ask: ask, kind: 'pay_adjust', id: 1)));
    await settle(t, 600);
    expect(sent.single, {'action': 'adjOpen', 'id': 1});
    expect(find.text('31 → 31'), findsOneWidget);
    expect(find.text('31 → 26'), findsOneWidget);
    expect(find.byKey(const Key('mo-files')), findsOneWidget);
    final p = livePay();
    p['now'] = <String, dynamic>{...(p['now'] as Map), ...<String, dynamic>{'adj_days_ded': 2000, 'adj_ded': 300, 'adjs': [{'id': 1, 'no': 'ADJ-00001', 'kind': 'ded_days', 'name': 'Absent days that were paid', 'days': 2, 'amount': 2000}, {'id': 2, 'no': 'ADJ-00002', 'kind': 'ded_amount', 'name': 'Loss of property', 'amount': 300}]}};
    await t.pumpWidget(MaterialApp(home: MySalaryScreen(key: UniqueKey(), pay: p)));
    await settle(t, 500);
    expect(find.text('Absent days that were paid'), findsOneWidget);
    expect(find.text('Loss of property'), findsOneWidget);
  });

  testWidgets('(3.275.0) every width, big letters, मराठी', (t) async {
    final a = [adj(1, 'ded_days', 5000, 'approved', days: 5), adj(2, 'arr_amount', 1200, 'pending')];
    for (final w in [280.0, 390.0, 820.0]) {
      phone(t, w: w);
      t.platformDispatcher.textScaleFactorTestValue = w == 280 ? 1.6 : 1;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(app((b) => money(s: [sign], a: a)));
      await settle(t, 600);
      expect(t.takeException(), isNull, reason: '$w');
    }
    Lang.i.code = 'mr';
    addTearDown(() => Lang.i.code = 'en');
    await t.pumpWidget(app((b) => money(s: [sign], a: a)));
    await settle(t, 600);
    expect(find.text('तुमची संमती हवी आहे'), findsOneWidget);
  });

  testWidgets('pictures', (t) async {
    await loadFonts();
    phone(t, h: 1100);
    await t.pumpWidget(app((b) => b['action'] == 'moneyOtp' ? {'sent': true, 'via': 'sms', 'to': '••••1234', 'wait': 60} : money(s: [sign], a: [adj(1, 'ded_days', 5000, 'approved', days: 5), adj(2, 'arr_amount', 1200, 'pending')])));
    await settle(t, 900);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s275_money.png'));
    await press(t, 'mn-agree-4');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s275_otp.png'));
    await settle(t, 500);
  }, tags: 'golden');
}
