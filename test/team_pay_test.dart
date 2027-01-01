// (3.226.0 – his words of 16-12-2026: "my team madhe 10 lok aahet ata mala watle suraj mazya team madeh nko aahe tr mi direct without approval change
// reporting person krta yaw … tyaal notification plus tya employee la notification"; "app amdhun attendace pdf download krtana fkt in adn out time
// dakhau nko"; "aplela attendace madehch employee la live tyachi salary disat rahil with all pf asel tr pt te sagle"; his pictures approved) the app's
// own screens: My Team → ⋮ → Change reporting person (the company's list, asked once, no approval – he leaves the list at once); Attendance → My
// salary – this month so far, "How it is counted". Made-up people and amounts. Pictures: t226_* (tag golden).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, pics, settle;

const _rs = '₹ ';

Map<String, dynamic> livePay({String state = 'live'}) => {
      'ok': true,
      'on': true,
      'state': state,
      'month': '2026-10',
      'today': '2026-10-14',
      'upto': '2026-10-14',
      'month_days': 31,
      'pay_type': 'monthly',
      'ctc': 29400,
      'counts': {'present': 11, 'half': 0, 'absent': 1, 'leave': 0, 'week_off': 2, 'holiday': 0, 'open': 0, 'paid': 13},
      'now': {
        'pay_days': 13, 'earned': 11574.19, 'extra': 0, 'other_earn': 0, 'overtime': 0, 'gross': 11574.19,
        'parts': [{'name': 'Basic', 'amount': 6290.32}, {'name': 'HRA', 'amount': 2516.13}, {'name': 'Special allowance', 'amount': 2767.74}],
        'pf': 755, 'vpf': 0, 'esic': 0, 'pt': 200, 'lwf': 0, 'tds': 0, 'advance': 0, 'other_ded': 0, 'deductions': 955, 'net': 10619,
        'employer': {'pf': 755, 'edli': 0, 'pf_admin': 0, 'esic': 0, 'lwf': 0},
      },
      'full': {
        'pay_days': 31, 'gross': 27600, 'parts': [{'name': 'Basic', 'amount': 15000}, {'name': 'HRA', 'amount': 6000}, {'name': 'Special allowance', 'amount': 6600}],
        'pf': 1800, 'esic': 0, 'pt': 200, 'tds': 0, 'deductions': 2000, 'net': 25600, 'employer': {'pf': 1800, 'esic': 0},
      },
      'how': {'pf': '12 % of ₹ 6,290 (Basic)', 'esic': 'Not taken – a full month is above ₹ 21,000', 'pt': 'Maharashtra – slab ₹ 10,001 and above', 'tds': 'New regime – the year\'s tax ₹ 0 − taken ₹ 0, ÷ 6 months left'},
      'problem': '',
    };

/// (3.228.0) ESIC, an advance and Other Charges of the Salary structure apply (made-up amounts – the server's own count stands in)
Map<String, dynamic> withMore() {
  final p = livePay();
  (p['now'] as Map)
    ..['esic'] = 60
    ..['advance'] = 2000
    ..['advance_on'] = '2026-10-05'
    ..['fixed'] = [
      {'name': 'Other Charges', 'amount': 50}
    ]
    ..['deductions'] = 3065
    ..['net'] = 8509
    ..['employer'] = {'pf': 755, 'eps': 524, 'edli': 0, 'pf_admin': 0, 'esic': 260, 'lwf': 0};
  (p['how'] as Map)
    ..['esic'] = '0.75 % of ₹ 11,574'
    ..['pf_er'] = '12 % of ₹ 6,290 (Basic)'
    ..['esic_er'] = '3.25 % of ₹ 11,574';
  return p;
}

void main() {
  setUpAll(loadFonts);

  void phone(WidgetTester t, {double tall = 2340}) {
    t.view.physicalSize = Size(1080, tall);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<FakeServer> start(WidgetTester t, {Map<String, dynamic>? pay}) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrTeamToday = '2026-10-14'
      ..hrPayLive = pay;
    srv.hrTeamPeople = [
      {'id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'designation': 'Site Engineer', 'now': 'in', 'in': '08:52', 'out': '', 'late_min': 0, 'place': 'Km 42 camp office', 'month': {'present': 9, 'absent': 1, 'leave': 0, 'late': 0}, 'papers_missing': 0},
      {'id': 42, 'code': 'E00042', 'name': 'Suraj Patil', 'designation': 'Driver', 'now': 'late', 'in': '09:21', 'out': '', 'late_min': 21, 'place': 'Batching plant', 'month': {'present': 10, 'absent': 0, 'leave': 0, 'late': 3}, 'papers_missing': 0},
      {'id': 55, 'code': 'E00055', 'name': 'Rohit Gaikwad', 'designation': 'Operator', 'now': 'in', 'in': '08:40', 'out': '', 'late_min': 0, 'month': {'present': 11, 'absent': 0, 'leave': 0, 'late': 0}, 'papers_missing': 0},
    ];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return srv;
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await net(t);
  }

  // (3.232.0 – his words of 17-12-2026: "SALARY CHE APAN ATTENDACE MADEH SHOW KEL AAHE TYALA TITHE NAKO … TE SALARY SLIP AAHE N TYAT GHE ANI SALARY
  // SLIP CH NAME FKT SALARY DE") his salary is on HR Home → Salary, not on Attendance
  Future<void> toSalary(WidgetTester t) async {
    await tapKey(t, 'hh-att'); // (3.269.0) his salary: My attendance › Salary
    await tapKey(t, 'att-v-pay');
    await net(t);
  }

  Future<void> myTeam(WidgetTester t) async {
    await tapKey(t, 'hh-team'); // (3.261.0) My team is on HR Home alone
    await net(t);
  }

  Future<void> search(WidgetTester t, String q) async {
    await t.enterText(find.byKey(const Key('tb-q')), q);
    await t.pump(const Duration(milliseconds: 350));
    await net(t);
  }

  testWidgets('(3.226.0) My Team → ⋮ → Change reporting person: the company\'s list, who reports to him cannot be chosen, asked once – he leaves the list at once', (t) async {
    phone(t);
    final srv = await start(t);
    await myTeam(t);
    expect(find.text('Suraj Patil'), findsOneWidget);
    await tapKey(t, 'team-more-E00042');
    expect(find.byKey(const Key('team-boss-E00042')), findsOneWidget, reason: '⋮ – Change reporting person');
    expect(find.byKey(const Key('team-hist-E00042')), findsOneWidget, reason: '⋮ – His attendance (history)');
    await t.tap(find.byKey(const Key('team-boss-E00042')));
    await net(t);
    expect(find.byKey(const Key('tb-sheet')), findsOneWidget);
    expect(find.text('Reports to now: You'), findsOneWidget);
    expect(find.byKey(const Key('tb-from')), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('tb-change'))).onPressed, isNull, reason: 'nobody chosen yet');
    await search(t, 'mah');
    expect(find.text('Mahesh Pawar'), findsOneWidget);
    expect(find.text('Mahesh Deshmukh'), findsOneWidget);
    expect(find.text('Reports to Suraj Patil – cannot be his'), findsOneWidget);
    expect(find.byKey(const Key('tb-radio-E-0990')), findsNothing, reason: 'who reports to Suraj: no choice');
    await t.tap(find.byKey(const Key('tb-p-E-0990')));
    await settle(t, 300);
    expect(t.widget<FilledButton>(find.byKey(const Key('tb-change'))).onPressed, isNull, reason: 'cannot be his: not chosen');
    await t.tap(find.byKey(const Key('tb-p-E-0815')));
    await settle(t, 300);
    expect(t.widget<Icon>(find.byKey(const Key('tb-radio-E-0815'))).icon, Icons.radio_button_checked_outlined);
    await t.tap(find.byKey(const Key('tb-change')));
    await settle(t, 600);
    expect(find.byKey(const Key('tb-sure')), findsOneWidget, reason: 'asked once – what happens');
    expect(find.text('Change Suraj Patil\'s reporting manager?'), findsOneWidget);
    expect(find.text('Suraj does not report to you any more.'), findsOneWidget);
    expect(find.text('No approval is needed.'), findsOneWidget);
    await t.tap(find.byKey(const Key('tb-sure-no')));
    await settle(t, 600);
    expect(srv.hrBossSet, isEmpty, reason: 'Cancel: nothing sent');
    await t.tap(find.byKey(const Key('tb-change')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('tb-sure-yes')));
    await net(t);
    expect(srv.hrBossSet.single['id'], 42);
    expect(srv.hrBossSet.single['manager'], 51);
    expect(find.byKey(const Key('tb-sheet')), findsNothing, reason: 'the sheet closed');
    expect(find.text('Reporting manager changed'), findsOneWidget);
    await settle(t, 3000);
    expect(find.text('Suraj Patil'), findsNothing, reason: 'he has left My Team at once');
    expect(find.text('Amit Pawar'), findsOneWidget);
  });

  testWidgets('(3.266.0 – the MD: "Mahak is reporting to Puja … Mahak should report to me directly") a junior of a manager under me: whom he reports to now is said, I stand first, chosen – he reports to me', (t) async {
    phone(t);
    final srv = await start(t);
    srv.hrBossNow = {'id': 60, 'code': 'E-0060', 'name': 'Puja Shah', 'me': false};
    await myTeam(t);
    await tapKey(t, 'team-more-E00042');
    await t.tap(find.byKey(const Key('team-boss-E00042')));
    await net(t);
    expect(find.text('Reports to now: Puja Shah'), findsOneWidget);
    expect(find.text('Sujit Boss (you)'), findsOneWidget);
    await t.tap(find.byKey(const Key('tb-p-E-0001')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('tb-change')));
    await settle(t, 600);
    expect(find.text('Suraj leaves Puja Shah\'s team at once.'), findsOneWidget);
    expect(find.text('Suraj reports to you directly at once.'), findsOneWidget);
    await t.tap(find.byKey(const Key('tb-sure-yes')));
    await net(t);
    expect(srv.hrBossSet.single['manager'], 50);
    await settle(t, 3000);
  });

  testWidgets('(3.226.0) Change reporting person: a refusal of the server is said in the sheet; nothing found is said', (t) async {
    phone(t);
    final srv = await start(t);
    await myTeam(t);
    await tapKey(t, 'team-more-E00031');
    await t.tap(find.byKey(const Key('team-boss-E00031')));
    await net(t);
    await search(t, 'zzz');
    expect(find.byKey(const Key('tb-none')), findsOneWidget);
    expect(find.text('Nobody of the company is called "zzz".'), findsOneWidget);
    await search(t, 'Mahadev');
    await t.tap(find.byKey(const Key('tb-p-E-0310')));
    await settle(t, 300);
    srv.hrTeamPeople = srv.hrTeamPeople.where((p) => p['id'] != 31).toList(); // (changed meanwhile from somewhere else)
    await t.tap(find.byKey(const Key('tb-change')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('tb-sure-yes')));
    await net(t);
    expect(find.byKey(const Key('tb-err')), findsOneWidget);
    expect(find.textContaining('He does not report to you any more'), findsOneWidget);
    expect(find.byKey(const Key('tb-sheet')), findsOneWidget, reason: 'the sheet stays – he reads why');
  });

  // (3.228.0 – his picture Salary_6: "ok he final aahe fkt subject to final approval as note thew") the salary card – (3.232.0) on the Salary page
  String? amount(WidgetTester t, String key) => (t.widget(find.byKey(Key(key))) as Text).data; // (the gold amount – drawn through a shader)

  // (3.233.0 – his approved picture My_salary_one_card: "ok aahe he asach banaw") the Salary page's card and My salary in ONE card
  String? txt(String key) => find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data).whereType<String>().join(' | ');
  bool na(String key) => find.descendant(of: find.byKey(Key(key)), matching: find.text('Not applicable')).evaluate().isNotEmpty;
  Future<void> mySalary(WidgetTester t, {double tall = 2340 * 1.7}) async {
    await tapKey(t, 'pl-top');
    await settle(t, 800);
    phone(t, tall: tall); // (the whole card on the screen: a list draws only what is on it)
    await settle(t, 600);
  }

  testWidgets('(3.233.0) Salary (HR Home): Net in hand so far, the days paid, Gross · Deductions, "Final after HR approval", See how; the Attendance card has none', (t) async {
    phone(t);
    final srv = await start(t, pay: livePay());
    await toSalary(t);
    expect(srv.hrPayAsked, isNotEmpty, reason: 'asked by the Salary page');
    expect(find.byKey(const Key('slips-pay')), findsOneWidget);
    expect(find.text('OCTOBER SALARY · TILL 14 OCT'), findsOneWidget);
    expect(find.text('LIVE'), findsOneWidget);
    expect(find.text('Net in hand so far'), findsOneWidget);
    expect(amount(t, 'pl-net'), '${_rs}10,619');
    expect(find.text('13 of 31 days paid'), findsOneWidget);
    expect(amount(t, 'pl-gross'), '${_rs}11,574');
    expect(amount(t, 'pl-ded'), '− ${_rs}955', reason: '"Deductions" – never "Cut"');
    expect(find.text('Deductions'), findsOneWidget);
    expect(find.textContaining('Cut'), findsNothing);
    expect(find.text('Final after HR approval'), findsOneWidget);
    expect(find.byKey(const Key('pl-see')), findsOneWidget);
    // the Attendance page: the ring and the days as before, no salary, not asked
    srv.hrPayAsked.clear();
    await tapKey(t, 'att-v-cal');
    await net(t);
    expect(srv.hrPayAsked, isEmpty, reason: 'the attendance page does not ask for his salary');
    expect(find.byKey(const Key('pl-top')), findsNothing);
    expect(find.byKey(const Key('att-m-pct')), findsOneWidget);
  });

  testWidgets('(3.233.0) My salary – ONE card: CTC − PF / ESIC – employer = Gross, its parts, DEDUCTIONS ("Not applicable" when not his), Net in hand', (t) async {
    phone(t);
    await start(t, pay: livePay()); // an HR server that does not say `applies`: a line with no amount is "Not applicable"
    await toSalary(t);
    await mySalary(t);
    expect(find.byKey(const Key('ms-page')), findsOneWidget);
    expect(find.byKey(const Key('ms-card')), findsOneWidget);
    expect(find.text('OCTOBER 2026 · TILL 14 OCT'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-state')), matching: find.text('LIVE')), findsOneWidget);
    expect(find.text('13 of 31 days paid'), findsOneWidget);
    // CTC of his days = Gross 11,574 + the company's PF 755 (+ ESIC 0) – the month's CTC under it
    expect(txt('ms-ctc'), contains('${_rs}12,329'));
    expect(find.text('${_rs}29,400 a month · for 13 days'), findsOneWidget);
    expect(txt('ms-er-pf'), contains('− ${_rs}755'));
    expect(na('ms-er-esic'), isTrue, reason: 'no ESIC of the company: "Not applicable"');
    expect(txt('ms-gross'), contains('${_rs}11,574'));
    expect(find.text('Gross salary'), findsOneWidget);
    expect(txt('ms-part-0'), 'Basic | ${_rs}6,290');
    expect(txt('ms-part-1'), 'HRA | ${_rs}2,516');
    expect(txt('ms-part-2'), 'Special allowance | ${_rs}2,768');
    expect(find.text('DEDUCTIONS'), findsOneWidget);
    expect(txt('ms-pf'), contains('− ${_rs}755'));
    expect(na('ms-esic'), isTrue);
    expect(txt('ms-pt'), contains('− ${_rs}200'));
    expect(na('ms-tds'), isTrue, reason: 'no tax: "Not applicable"');
    expect(find.byKey(const Key('ms-adv')), findsNothing, reason: 'no advance – no line');
    expect(find.byKey(const Key('ms-lwf')), findsNothing);
    expect(txt('ms-ded'), contains('− ${_rs}955'));
    expect(amount(t, 'ms-net'), '${_rs}10,619');
    expect(find.text('11,574 − 955 · so far'), findsOneWidget);
    expect(find.text('Net in hand'), findsOneWidget);
    // in his order, top to bottom
    double y(String k) => t.getTopLeft(find.byKey(Key(k))).dy;
    final order = ['ms-ctc', 'ms-er-pf', 'ms-er-esic', 'ms-gross', 'ms-part-0', 'ms-pf', 'ms-esic', 'ms-pt', 'ms-tds', 'ms-ded', 'ms-net-row'];
    for (var i = 1; i < order.length; i++) {
      expect(y(order[i]) > y(order[i - 1]), isTrue, reason: '${order[i]} under ${order[i - 1]}');
    }
    // the parts of before are gone (paid days, how the earned came, taken from your pay, the company pays, a full month)
    for (final k in ['ms-d-present', 'ms-day-rate', 'ms-taken', 'ms-company', 'ms-full-net', 'ms-fixed-line', 'ms-in']) {
      expect(find.byKey(Key(k)), findsNothing, reason: k);
    }
    expect(find.textContaining('Cut'), findsNothing);
    expect(find.text('Final after HR approval at the month end. Extra days are added by HR when the month is verified.'), findsOneWidget);
  });

  testWidgets('(3.233.0) ESIC, an advance and Other Charges apply – each its line; the company\'s ESIC out of the CTC; Total deductions', (t) async {
    phone(t);
    await start(t, pay: withMore()..['applies'] = {'pf': true, 'esic': true, 'pt': true});
    await toSalary(t);
    expect(amount(t, 'pl-net'), '${_rs}8,509');
    expect(amount(t, 'pl-ded'), '− ${_rs}3,065');
    await mySalary(t, tall: 2340 * 1.9);
    expect(txt('ms-ctc'), contains('${_rs}12,589'), reason: '11,574 + 755 + 260');
    expect(txt('ms-er-pf'), contains('− ${_rs}755'));
    expect(txt('ms-er-esic'), contains('− ${_rs}260'));
    expect(txt('ms-esic'), contains('− ${_rs}60'));
    expect(txt('ms-fx-0'), 'Other Charges | fixed – every month | − ${_rs}50');
    expect(txt('ms-adv'), 'Salary advance | given on 05-10-2026 | − ${_rs}2,000');
    expect(txt('ms-ded'), contains('− ${_rs}3,065'));
    expect(amount(t, 'ms-net'), '${_rs}8,509');
    expect(find.text('11,574 − 3,065 · so far'), findsOneWidget);
  });

  testWidgets('(3.233.0) the server says what applies: PF and ESIC not his → "Not applicable" (also the company\'s); PT his with no amount → ₹ 0', (t) async {
    phone(t);
    final p = livePay()..['applies'] = {'pf': false, 'esic': false, 'pt': true};
    (p['now'] as Map)
      ..['pf'] = 0
      ..['pt'] = 0
      ..['employer'] = {'pf': 0, 'edli': 0, 'pf_admin': 0, 'esic': 0}
      ..['fixed'] = [
        {'name': 'Other Charges', 'amount': 50}
      ]
      ..['deductions'] = 50
      ..['net'] = 11524;
    await start(t, pay: p);
    await toSalary(t);
    await mySalary(t);
    expect(na('ms-er-pf'), isTrue);
    expect(na('ms-er-esic'), isTrue);
    expect(na('ms-pf'), isTrue);
    expect(na('ms-esic'), isTrue);
    expect(na('ms-pt'), isFalse, reason: 'PT is his – ₹ 0 this month');
    expect(txt('ms-pt'), contains('− ${_rs}0'));
    expect(na('ms-tds'), isTrue);
    expect(txt('ms-ctc'), contains('${_rs}11,574'), reason: 'no company PF / ESIC – CTC = Gross');
    expect(txt('ms-fx-0'), contains('− ${_rs}50'));
    expect(amount(t, 'ms-net'), '${_rs}11,524');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t233_my_salary_na.png'));
  }, tags: ['golden']);

  // (3.235.0 – his words: "sujit sir new regimi dilay tr tyana not applicable yete te pn bghayla lagel"; his answer "आधी कारण शोधा, मग शब्द बरोबर करा")
  // TDS by the server's reason (rcl-hr `applies.tds_why`, its PR #250)
  for (final c in [
    ('off', 'Not applicable', 'the company switched TDS off'),
    ('noset', 'Not set by HR yet', 'no income-tax rules for the month'),
    ('zero', 'Nothing due this month', 'counted – nothing due this month'),
  ]) {
    testWidgets('(3.235.0) TDS says why – ${c.$1}: "${c.$2}" (${c.$3})', (t) async {
      phone(t);
      final p = livePay()..['applies'] = {'pf': true, 'esic': false, 'pt': true, 'tds': c.$1 == 'zero', 'tds_why': c.$1};
      (p['now'] as Map)['tds'] = 0;
      await start(t, pay: p);
      await toSalary(t);
      await mySalary(t);
      expect(find.descendant(of: find.byKey(const Key('ms-tds')), matching: find.text(c.$2)), findsOneWidget, reason: c.$3);
      expect(find.byKey(const Key('ms-tds-noset')), c.$1 == 'noset' ? findsOneWidget : findsNothing);
      if (c.$1 == 'zero') expect(txt('ms-tds'), contains('${_rs}0'), reason: 'it applies – ₹ 0 this month, never "Not applicable"');
      if (c.$1 != 'off') expect(na('ms-tds'), isFalse);
    });
  }

  // (3.256.0 – his order of 26-12-2026: "Salary फक्त Salary page उघडल्यावर load कर") HR Home never asks his salary (3.235.0 asked it ahead); the Salary page shows its shape
  // until the answer comes; opened again, what was read stands at once and is read again behind
  testWidgets('(3.256.0) the salary is asked on the Salary page only; its shape first; opened again at once', (t) async {
    phone(t);
    final srv = await start(t, pay: livePay());
    await net(t);
    int asked(String a) => srv.hrSent.where((x) => x['action'] == a).length;
    expect([asked('myPayLive'), asked('mySlips')], [0, 0], reason: 'HR Home does not ask it');
    Future<void> open() async {
      if (find.byKey(const Key('att-v-pay')).evaluate().isEmpty) await tapKey(t, 'hh-att');
      await t.tap(find.byKey(const Key('att-v-pay')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    await open();
    await net(t);
    expect(find.byKey(const Key('pl-top')), findsOneWidget);
    expect([asked('myPayLive'), asked('mySlips')], [1, 1]);
    await t.pageBack();
    await settle(t, 600);
    await open();
    expect(find.byKey(const Key('pl-top')), findsOneWidget, reason: 'the salary is there at once');
    await net(t);
    expect(asked('myPayLive'), 2, reason: 'and read again behind');
  });

  // (3.276.0 – his words of 01-01-2027: "user la last and curent month ch pn disayla haw")
  testWidgets('(3.276.0) Salary: last month | this month – last month asked only when pressed; its working opens; none / a fault are said', (t) async {
    phone(t);
    final dec = livePay()..addAll({'month': '2026-09', 'upto': '2026-09-30', 'today': '2026-10-14'});
    (dec['now'] as Map)['net'] = 24321;
    final srv = await start(t, pay: livePay());
    srv.hrPayLast = dec;
    await toSalary(t);
    expect(srv.hrPayAsked.length, 1, reason: 'last month is not asked by itself');
    expect(amount(t, 'pl-net'), '${_rs}10,619');
    await tapKey(t, 'slips-m-last');
    await net(t);
    final a = srv.hrPayAsked, d = DateTime.parse('${a.first}-01');
    expect(a.last, DateTime(d.year, d.month - 1).toIso8601String().substring(0, 7), reason: 'the month before – also from January to December');
    expect(amount(t, 'pl-net'), '${_rs}24,321');
    expect(find.text('SEPTEMBER SALARY'), findsOneWidget, reason: 'the whole month – no "till"');
    expect([find.text('NOT FINAL').evaluate().length, find.text('LIVE').evaluate().length, find.text('Net in hand so far').evaluate().length], [1, 0, 0]);
    expect(find.text('Final after HR approval'), findsOneWidget);
    await mySalary(t);
    expect(find.byKey(const Key('ms-card')), findsOneWidget);
    expect((t.widget(find.byKey(const Key('ms-month'))) as Text).data, startsWith('SEPTEMBER'));
    await t.pageBack();
    await settle(t, 600);
    await tapKey(t, 'slips-m-now');
    expect(amount(t, 'pl-net'), '${_rs}10,619', reason: 'this month again, at once');
  });

  for (final (why, key) in [({'ok': true, 'on': false, 'why': 'joined', 'month': '2026-09'}, 'slips-last-none'), ({'error': 'HR is very busy right now.', 'code': 'busy'}, 'slips-last-err')]) {
    testWidgets('(3.276.0) Salary: last month – $key', (t) async {
      phone(t);
      final srv = await start(t, pay: livePay());
      srv.hrPayLast = why;
      await toSalary(t);
      await tapKey(t, 'slips-m-last');
      await settle(t, 9000);
      await net(t);
      expect(find.byKey(Key(key)), findsOneWidget);
      expect(find.byKey(const Key('pl-top')), findsNothing, reason: 'never this month\'s amount under last month');
    });
  }

  testWidgets('(3.232.0) no Payroll settings / an HR server of before: Salary shows his slips only – no card', (t) async {
    phone(t);
    await start(t, pay: {'ok': true, 'on': false, 'why': 'settings', 'month': '2026-10'});
    await toSalary(t);
    expect(find.byKey(const Key('slips-page')), findsOneWidget);
    expect(find.byKey(const Key('slips-pay')), findsNothing);
    expect(find.byKey(const Key('pl-top')), findsNothing);
  });

  testWidgets('(3.233.0) a saved month: "SAVED", "Net in hand", no "so far", no note of approval; My salary – the payslip in the one card', (t) async {
    phone(t);
    final pay = livePay(state: 'saved')
      ..['full'] = null
      ..['counts'] = null;
    await start(t, pay: pay);
    await toSalary(t);
    expect(find.text('SAVED'), findsOneWidget);
    expect(find.text('OCTOBER SALARY'), findsOneWidget);
    expect(find.text('Net in hand'), findsOneWidget);
    expect(find.byKey(const Key('pl-subject')), findsNothing);
    await mySalary(t);
    expect(find.text('OCTOBER 2026'), findsOneWidget);
    expect(find.text('11,574 − 955'), findsOneWidget);
    expect(find.text('The salary HR saved for October.'), findsOneWidget);
    expect(amount(t, 'ms-net'), '${_rs}10,619');
  });

  testWidgets('(3.226.0) pictures: My Team ⋮, the sheet, asked once, after', (t) async {
    phone(t);
    await start(t, pay: livePay());
    await myTeam(t);
    await tapKey(t, 'team-more-E00042');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t226_team_menu.png'));
    await t.tap(find.byKey(const Key('team-boss-E00042')));
    await net(t);
    await search(t, 'mah');
    await t.tap(find.byKey(const Key('tb-p-E-0815')));
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t226_change_sheet.png'));
    await t.tap(find.byKey(const Key('tb-change')));
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t226_change_sure.png'));
    await t.tap(find.byKey(const Key('tb-sure-yes')));
    await net(t);
    await settle(t, 3000);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t226_team_after.png'));
  }, tags: ['golden']);

  testWidgets('(3.276.0) picture: Salary – last month chosen', (t) async {
    phone(t);
    final srv = await start(t, pay: livePay());
    final sep = livePay()..addAll({'month': '2026-12', 'upto': '2026-12-31', 'today': '2027-01-01'});
    for (final e in {'net': 24321, 'gross': 26500, 'deductions': 2179, 'pay_days': 29}.entries) {
      (sep['now'] as Map)[e.key] = e.value;
    }
    srv.hrPayLast = sep..['month_days'] = 31;
    await toSalary(t);
    await tapKey(t, 'slips-m-last');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t276_salary_last.png'));
  }, tags: ['golden']);

  testWidgets('(3.233.0) pictures: Salary with this month on top; My salary in one card – PF only', (t) async {
    phone(t);
    await start(t, pay: livePay());
    await toSalary(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t233_salary_page.png'));
    await mySalary(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t233_my_salary.png'));
  }, tags: ['golden']);

  testWidgets('(3.233.0) pictures: My salary in one card with ESIC, an advance and Other Charges', (t) async {
    phone(t);
    await start(t, pay: withMore()..['applies'] = {'pf': true, 'esic': true, 'pt': true});
    await toSalary(t);
    await mySalary(t, tall: 2340 * 1.9);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t233_my_salary_more.png'));
  }, tags: ['golden']);
}
