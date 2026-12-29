// (3.258.0 – his words of 26-12-2026 and his picture 10, final) ADVANCE & LOAN in the app – made-up numbers of a made-up person:
//   1. the page: what is still to pay, the next cut; a loan locked with why; a request opens;
//   2. applying: how much he may ask, 6 · 8 · 10 · 12, what is cut a month; a wrong amount is said and nothing is sent; sent = the list with it;
//   3. a salary advance asks why; no "For"; its own instalments;
//   4. one request: the steps with names, the question first with his answer, "Take it back" asked first; refused / paid;
//   5. a person of its steps (Approvals): the checks and the months, nothing to press;
//   6. not open yet / the server not reached; opened from its notification.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/screens/hr_me.dart' show SalarySlipsScreen;
import 'package:rcl_mobile/screens/hr_office.dart' show ApprovalsScreen;
import 'package:rcl_mobile/screens/my_loans.dart';
import 'package:rcl_mobile/screens/pay_live.dart' show MySalaryScreen;
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'screens_test.dart' show loadFonts, pics;
import 'team_pay_test.dart' show livePay;

Future<void> settle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

const may = {
  'ok': true, 'max': 105000, 'gross': 35000, 'times': 3, 'pct': null, 'min_months': 6, 'max_months': 12, 'cheque': true, 'late': 5, 'first': '2027-01',
  'purposes': [
    {'k': 'education', 'n': {'en': 'Education', 'mr': 'शिक्षण', 'hi': 'शिक्षा'}}, {'k': 'marriage', 'n': {'en': 'Marriage', 'mr': 'लग्न', 'hi': 'शादी'}},
    {'k': 'home', 'n': {'en': 'Own home', 'mr': 'स्वतःचे घर', 'hi': 'अपना घर'}}, {'k': 'medical', 'n': {'en': 'Medical', 'mr': 'उपचार', 'hi': 'इलाज'}},
  ],
};
const mayAdv = {'ok': true, 'max': 10000, 'gross': 20000, 'times': null, 'pct': 50, 'min_months': 1, 'max_months': 3, 'purposes': [], 'cheque': false, 'late': 0, 'first': '2026-12'};
const locked = {'ok': false, 'code': 'running', 'why': {'en': 'One at a time. Next: 2 years after it is repaid.', 'mr': 'एका वेळी एकच. पुढचे: हे पूर्ण फेडल्यावर 2 वर्षांनी.', 'hi': 'एक समय में एक ही।'}};
final running = {
  'id': 9, 'kind': 'loan', 'amount': 60000, 'monthly': 5000, 'recovered': 20000, 'left': 40000, 'from': '2026-09', 'given_on': '2026-08-20', 'status': 'active', 'paid': 4, 'of': 12, 'late': null, 'log': const [],
  'next': {'month': '2027-01', 'amount': 5000},
  'cuts': [for (final m in ['2026-09', '2026-10', '2026-11', '2026-12']) {'month': m, 'amount': 5000}],
  'plan': [for (var i = 1; i <= 8; i++) {'month': '2027-0$i', 'amount': 5000}],
};
Map<String, dynamic> req(int id, String kind, num amount, int months, String status, {Map? ask, List talk = const [], Map? refused, List? chain, String? paidOn, int? adv, int step = 1}) => {
      'id': id, 'kind': kind, 'what': kind == 'loan' ? 'Loan' : 'Salary advance', 'amount': amount, 'months': months, 'monthly': (amount / months).ceil(), 'purpose': kind == 'loan' ? 'education' : '', 'purpose_text': kind == 'loan' ? 'Education' : '', 'reason': kind == 'loan' ? '' : 'House rent',
      'status': status, 'at': '2026-12-26T05:00:00Z', 'decided_at': null, 'asked': null, 'changes': const [], 'files': const [{'id': 'f1', 'name': 'Fee letter.pdf', 'mime': 'application/pdf', 'at': '2026-12-26T05:00:00Z'}], 'refused': refused, 'ask': ask, 'talk': talk, 'paid_on': paidOn, 'advance_id': adv,
      'flow': {'step': step, 'of': 4, 'status': status == 'pending' ? 'pending' : 'approved', 'chain': chain ?? const [
        {'name': 'Demo Person R', 'what': 'Verification', 'done': true, 'here': false}, {'name': 'Demo HR', 'what': 'Verification', 'done': false, 'here': true}, {'name': 'Demo Accounts', 'what': 'Verification', 'done': false, 'here': false}, {'name': 'Demo Director', 'what': 'Final approval', 'done': false, 'here': false},
      ]},
    };
Map<String, dynamic> opened(Map<String, dynamic> q, {String as = 'own', Map? stand, List checks = const [], Map? can}) => {
      ...q, 'as': as, 'emp': {'id': 'x', 'code': 'DEMO01', 'name': 'Demo Person D', 'site': 'HO', 'designation': 'Site Engineer'}, 'rule': const {}, 'checks': checks, 'stand': stand,
      'plan': stand == null ? [for (var i = 1; i <= (q['months'] as int); i++) {'month': '2027-${'$i'.padLeft(2, '0')}', 'amount': q['monthly']}] : null,
      'history': const [{'what': 'Verification', 'name': 'Demo Person R', 'ok': true, 'note': '', 'at': '2026-12-26T06:00:00Z'}],
      'can': can ?? {'cancel': as == 'own' && (q['status'] == 'pending' || q['status'] == 'approved')},
    };
Map<String, dynamic> list({Map loan = may, Map adv = mayAdv, List rows = const [], List run = const [], List done = const [], bool ready = true}) => {'ok': true, 'ready': ready, 'today': '2026-12-26', 'may': {'loan': loan, 'advance': adv}, 'rows': rows, 'running': run, 'done': done};
const checks = [
  {'k': 'service', 'ok': true, 't': '2 years of service', 'd': 'Joined 11-06-2023 – 3 years 6 months'}, {'k': 'limit', 'ok': true, 't': 'Within the limit', 'd': '3 × gross ₹ 35,000 = ₹ 1,05,000'},
  {'k': 'other', 'ok': true, 't': 'No other loan', 'd': 'Nothing running; the last one: never'}, {'k': 'conduct', 'ok': null, 't': 'No disciplinary action', 'd': 'The HO HR confirms it', 'mark': true},
  {'k': 'months', 'ok': true, 't': '6 to 12 instalments', 'd': '12 chosen'}, {'k': 'cheque', 'ok': null, 't': 'Security cheque', 'd': 'Not received yet', 'mark': true},
];

void main() {
  final sent = <Map<String, dynamic>>[];
  setUp(sent.clear);

  void phone(WidgetTester t) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
  }

  Future<void> press(WidgetTester t, String key) async {
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 100);
    await t.tap(find.byKey(Key(key)));
    await settle(t, 600);
  }

  Widget app(Map<String, dynamic> Function(Map<String, dynamic>) f, {String id = '', Object? one}) {
    Future<Map<String, dynamic>> ask(Map<String, dynamic> b) async {
      sent.add(b);
      return f(b);
    }

    return MaterialApp(home: one != null ? LoanOneScreen(key: UniqueKey(), ask: ask, id: one) : MyLoansScreen(key: UniqueKey(), openId: id, ask: ask));
  }

  test('the instalments offered', () {
    expect([loanSteps(6, 12), loanSteps(1, 3), loanSteps(6, 24), loanSteps(5, 10), loanSteps(2, 2)], [[6, 8, 10, 12], [1, 2, 3], [6, 12, 18, 24], [5, 7, 9, 10], [2]]);
  });

  testWidgets('the page: still to pay, the next cut; the loan locked with why; a request opens', (t) async {
    phone(t);
    final q = req(3, 'advance', 10000, 2, 'pending');
    await t.pumpWidget(app((b) => b['action'] == 'loanOpen' ? opened(q) : list(loan: locked, rows: [q, req(1, 'loan', 60000, 12, 'paid', adv: 9)], run: [running])));
    await settle(t, 800);
    expect(find.text('₹ 40,000'), findsOneWidget);
    expect(find.text('4 of 12 paid'), findsOneWidget);
    expect(find.text('Next ₹ 5,000 from January\'s salary'), findsOneWidget);
    expect(find.text('One at a time. Next: 2 years after it is repaid.'), findsOneWidget);
    expect(find.byKey(const Key('ln-loan')), findsNothing, reason: 'locked: nothing to press');
    expect(find.byKey(const Key('ln-advance')), findsOneWidget);
    expect(find.text('Advance ₹ 10,000'), findsOneWidget);
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.text('Money paid'), findsOneWidget);
    await press(t, 'ln-req-3');
    expect(find.byKey(const Key('ln-one')), findsOneWidget);
    expect(sent.last, {'action': 'loanOpen', 'id': 3});
    expect(t.takeException(), isNull);
  });

  testWidgets('applying for a loan: the limit, the instalments, what is cut; wrong = said, nothing sent; sent = the list with it', (t) async {
    phone(t);
    await t.pumpWidget(app((b) => b['action'] == 'loanAsk' ? {...list(loan: const {'ok': false, 'code': 'waiting', 'why': {'en': 'Your request is on its way – see it below.'}}, rows: [req(5, 'loan', 60000, 10, 'pending')]), 'asked': 5} : list()));
    await settle(t, 800);
    await press(t, 'ln-loan');
    expect(find.text('You may ask up to ₹ 1,05,000'), findsOneWidget);
    expect(find.text('3 times your gross salary of ₹ 35,000. No interest.'), findsOneWidget);
    for (final n in [6, 8, 10, 12]) {
      expect(find.byKey(Key('ln-m-$n')), findsOneWidget);
    }
    await t.enterText(find.byKey(const Key('ln-amount')), '110000');
    await settle(t, 100);
    expect(find.text('₹ 1,10,000'), findsOneWidget);
    await press(t, 'ln-send');
    expect(find.text('Amount: at most ₹ 1,05,000.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('ln-amount')), '60000');
    await press(t, 'ln-send');
    expect(find.text('Please select the purpose.'), findsOneWidget);
    expect(sent.where((b) => b['action'] == 'loanAsk'), isEmpty);
    expect(find.descendant(of: find.byKey(const Key('ln-each')), matching: find.text('₹ 5,000')), findsOneWidget);
    await press(t, 'ln-for-education');
    await press(t, 'ln-m-10');
    expect(find.descendant(of: find.byKey(const Key('ln-each')), matching: find.text('₹ 6,000')), findsOneWidget);
    await press(t, 'ln-send');
    expect(sent.last, {'action': 'loanAsk', 'kind': 'loan', 'amount': 60000, 'months': 10, 'purpose': 'education', 'reason': '', 'files': []});
    await settle(t, 2600);
    expect(find.byKey(const Key('ln-req-5')), findsOneWidget);
    expect(find.text('Your request is on its way – see it below.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a salary advance: why it is needed; 1 · 2 · 3; no "For"', (t) async {
    phone(t);
    await t.pumpWidget(app((b) => list(rows: b['action'] == 'loanAsk' ? [req(6, 'advance', 9000, 2, 'pending')] : const [])));
    await settle(t, 800);
    await press(t, 'ln-advance');
    expect(find.text('50 % of your gross salary of ₹ 20,000. No interest.'), findsOneWidget);
    expect(find.byKey(const Key('ln-for-education')), findsNothing);
    await t.enterText(find.byKey(const Key('ln-amount')), '9000');
    await press(t, 'ln-m-2');
    await press(t, 'ln-send');
    expect(find.text('Please enter why you need it.'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('ln-why')));
    await t.enterText(find.byKey(const Key('ln-why')), 'House rent');
    await press(t, 'ln-send');
    expect(sent.last, {'action': 'loanAsk', 'kind': 'advance', 'amount': 9000, 'months': 2, 'purpose': '', 'reason': 'House rent', 'files': []});
    await settle(t, 2600);
  });

  testWidgets('one request: the steps by name; a question answered; Take it back asks first', (t) async {
    phone(t);
    var q = req(5, 'loan', 60000, 12, 'pending', ask: const {'name': 'Demo HR', 'note': 'Which college?', 'at': '2026-12-26T07:00:00Z'}, talk: const [{'who': 'asked', 'name': 'Demo HR', 'note': 'Which college?', 'at': '2026-12-26T07:00:00Z'}]);
    await t.pumpWidget(app((b) {
      if (b['action'] == 'myReqAnswer') q = req(5, 'loan', 60000, 12, 'pending');
      if (b['action'] == 'myLoanCancel') q = req(5, 'loan', 60000, 12, 'cancelled');
      return opened(q);
    }, one: 5));
    await settle(t, 800);
    expect(find.text('Loan ₹ 60,000'), findsOneWidget);
    expect(find.text('Which college?'), findsOneWidget);
    await t.enterText(find.byKey(const Key('answer-box')), 'Government college');
    await settle(t, 300);
    await t.tap(find.byKey(const Key('answer-send')));
    await settle(t, 600);
    expect(sent.firstWhere((b) => b['action'] == 'myReqAnswer'), {'action': 'myReqAnswer', 'kind': 'loan', 'id': 5, 'text': 'Government college'});
    await settle(t, 600);
    expect(find.text('12 of ₹ 5,000'), findsOneWidget);
    expect(find.text('Demo Person R • approved 26-12-2026'), findsOneWidget);
    expect(find.text('With Demo HR now'), findsOneWidget);
    expect(find.text('Final approval'), findsOneWidget);
    expect(find.byKey(const Key('ln-paid')), findsOneWidget);
    expect(find.byKey(const Key('ln-checks')), findsNothing, reason: 'the office\'s checks are not his page');
    await press(t, 'ln-take');
    expect(sent.where((b) => b['action'] == 'myLoanCancel'), isEmpty);
    await press(t, 'ln-take-yes');
    expect(sent.any((b) => b['action'] == 'myLoanCancel' && b['id'] == 5), isTrue);
    await settle(t, 3200);
    expect(find.byKey(const Key('ln-take')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('refused with why; paid: where it stands, month by month', (t) async {
    phone(t);
    await t.pumpWidget(app((b) => opened(req(5, 'loan', 60000, 12, 'refused', refused: const {'name': 'Demo HR', 'note': 'Not this year', 'at': '2026-12-26T07:00:00Z'})), one: 5));
    await settle(t, 800);
    expect(find.text('Demo HR 26-12-2026 • Not this year'), findsOneWidget);
    expect(find.byKey(const Key('ln-paid')), findsNothing);
    await t.pumpWidget(app((b) => opened(req(5, 'loan', 60000, 12, 'paid', paidOn: '2026-08-20', adv: 9), stand: running), one: 5));
    await settle(t, 800);
    expect(find.byKey(const Key('ln-hero')), findsOneWidget);
    expect(find.text('✓ Sep 26'), findsOneWidget);
    expect(find.text('Aug 27'), findsOneWidget);
    expect(find.byKey(const Key('ln-take')), findsNothing);
  });

  testWidgets('a person of its steps: the checks and the months, nothing to press', (t) async {
    phone(t);
    await t.pumpWidget(app((b) => opened(req(5, 'loan', 60000, 12, 'pending'), as: 'step', checks: checks), one: 5));
    await settle(t, 800);
    expect(find.text('Demo Person D · DEMO01'), findsOneWidget);
    expect(find.byKey(const Key('ln-c-cheque')), findsOneWidget);
    await t.scrollUntilVisible(find.text('Jan 27'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('How it is cut from his salary'), findsOneWidget);
    expect(find.byKey(const Key('ln-take')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('not open yet; the server not reached; opened from its notification', (t) async {
    phone(t);
    await t.pumpWidget(app((b) => list(ready: false)));
    await settle(t, 800);
    expect(find.byKey(const Key('ln-notready')), findsOneWidget);
    expect(find.byKey(const Key('ln-loan')), findsNothing);
    await t.pumpWidget(app((b) => throw Exception('x')));
    await settle(t, 800);
    expect(find.byKey(const Key('ln-err')), findsOneWidget);
    final q = req(7, 'loan', 60000, 12, 'pending');
    await t.pumpWidget(app((b) => b['action'] == 'loanOpen' ? opened(q) : list(rows: [q]), id: '7'));
    await settle(t, 1200);
    expect(find.byKey(const Key('ln-one')), findsOneWidget);
  });

  testWidgets('the ways in: Salary › Advance & loan; the Loan line of My salary only when there is one; the approver\'s card "Checks · papers"', (t) async {
    phone(t);
    await t.pumpWidget(MaterialApp(home: SalarySlipsScreen(key: UniqueKey(), ask: (b) async => b['action'] == 'myLoans' ? list(run: [running], loan: locked) : {'ok': true, 'on': false, 'slips': [], 'rows': []})));
    await settle(t, 800);
    await press(t, 'slips-loan');
    expect(find.byKey(const Key('ln-page')), findsOneWidget);
    expect(find.text('₹ 40,000'), findsOneWidget);
    for (final loan in [0, 5000]) {
      await t.pumpWidget(const SizedBox());
      final p = livePay();
      (p['now'] as Map)
        ..['loan'] = loan
        ..['loan_on'] = loan > 0 ? '2026-08-20' : '';
      await t.pumpWidget(MaterialApp(home: MySalaryScreen(key: UniqueKey(), pay: p)));
      await settle(t, 500);
      expect(find.text('Loan'), loan > 0 ? findsOneWidget : findsNothing);
      expect(find.text('given on 20-08-2026'), loan > 0 ? findsOneWidget : findsNothing);
    }
    final q = req(5, 'loan', 60000, 12, 'pending');
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(
        home: ApprovalsScreen(
            key: UniqueKey(),
            ask: (b) async => switch (b['action']) {
                  'wfMine' => {'ok': true, 'rows': [
                    {'kind': 'loan', 'what': 'Loan', 'ref': 5, 'code': 'DEMO01', 'name': 'Demo Person D', 'site': 'HO', 'text': '₹ 60,000 – 12 instalments of ₹ 5,000 · Education', 'reason': '', 'since': '2026-12-26T05:00:00Z', 'employee_id': 1, 'loan': true, 'files': 1, 'back': true, 'step': 1, 'of': 4, 'chain': (q['flow'] as Map)['chain']},
                  ]},
                  'loanOpen' => opened(q, as: 'step', checks: checks),
                  _ => {'ok': true, 'rows': [], 'flows': []},
                })));
    await settle(t, 1200);
    expect(find.text('Checks · documents 1'), findsOneWidget);
    await press(t, 'wf-loan-loan:5');
    expect(find.byKey(const Key('ln-checks')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('pictures', (t) async {
    await loadFonts();
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    Future<void> shot(String n) async {
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s258_$n.png'));
    }

    Widget w(Widget x, {double text = 1}) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Noto', fontFamilyFallback: const ['NotoDeva']), builder: (c, ch) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: ch!), home: HrLook(key: UniqueKey(), child: x));
    for (final (name, lang, size, text, dark) in [('', 'en', const Size(390, 844), 1.0, false), ('_mr', 'mr', const Size(390, 844), 1.0, false), ('_dark', 'mr', const Size(390, 844), 1.0, true), ('_280', 'mr', const Size(280, 700), 1.3, false)]) {
      await t.runAsync(() => Lang.i.set(lang));
      t.view.physicalSize = size * 2;
      t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
      final q = req(3, 'advance', 10000, 2, 'pending');
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(w(MyLoansScreen(key: UniqueKey(), ask: (b) async => list(loan: locked, rows: [q, req(1, 'loan', 60000, 12, 'paid', adv: 9)], run: [running])), text: text));
      await settle(t, 900);
      await shot('loan_page$name');
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(w(LoanAskScreen(key: UniqueKey(), kind: 'loan', may: may, ask: (b) async => list()), text: text));
      await settle(t, 600);
      await t.enterText(find.byKey(const Key('ln-amount')), '60000');
      await press(t, 'ln-for-education');
      t.testTextInput.hide();
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(t, 300);
      await shot('loan_ask$name');
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(w(LoanOneScreen(key: UniqueKey(), id: 5, ask: (b) async => opened(req(5, 'loan', 60000, 12, 'pending'))), text: text));
      await settle(t, 900);
      await shot('loan_one$name');
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(w(LoanOneScreen(key: UniqueKey(), id: 5, ask: (b) async => opened(req(5, 'loan', 60000, 12, 'pending'), as: 'step', checks: checks)), text: text));
      await settle(t, 900);
      await shot('loan_look$name');
      expect(t.takeException(), isNull);
    }
    t.platformDispatcher.clearPlatformBrightnessTestValue();
    await t.runAsync(() => Lang.i.set('en'));
  }, tags: 'golden');
}
