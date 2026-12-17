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

  Future<void> myTeam(WidgetTester t) async {
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-team');
    await t.tap(find.byKey(const Key('me-team-mine')));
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
    expect(t.widget<Icon>(find.byKey(const Key('tb-radio-E-0815'))).icon, Icons.radio_button_checked_rounded);
    await t.tap(find.byKey(const Key('tb-change')));
    await settle(t, 600);
    expect(find.byKey(const Key('tb-sure')), findsOneWidget, reason: 'asked once – what happens');
    expect(find.text('Change Suraj Patil\'s reporting person?'), findsOneWidget);
    expect(find.text('Suraj leaves your My Team at once.'), findsOneWidget);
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
    expect(find.text('Reporting person changed'), findsOneWidget);
    await settle(t, 3000);
    expect(find.text('Suraj Patil'), findsNothing, reason: 'he has left My Team at once');
    expect(find.text('Amit Pawar'), findsOneWidget);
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

  // (3.228.0 – his picture Salary_6: "ok he final aahe fkt subject to final approval as note thew") the salary in the top of the attendance card
  Future<double> cardHeight(WidgetTester t) async => t.getSize(find.byKey(const Key('att-hero'))).height;
  String? amount(WidgetTester t, String key) => (t.widget(find.byKey(Key(key))) as Text).data; // (the gold amount – drawn through a shader)

  testWidgets('(3.228.0) Attendance card: his salary where the ring and the big days were – the card the same height; "Subject to final approval"', (t) async {
    phone(t);
    final srv = await start(t, pay: livePay());
    await tapKey(t, 'nav-att');
    await net(t);
    expect(srv.hrPayAsked, isNotEmpty, reason: 'asked with the month');
    expect(find.byKey(const Key('pl-top')), findsOneWidget);
    expect(find.byKey(const Key('att-m-pct')), findsNothing, reason: 'no ring – Present / Half day / Absent / Leave say the days');
    expect(find.byKey(const Key('att-m-paid')), findsNothing, reason: 'no big days');
    expect(find.byKey(const Key('att-m-total')), findsOneWidget, reason: 'the counts stay');
    expect(find.text('MY SALARY · OCTOBER'), findsOneWidget);
    expect(find.text('LIVE'), findsOneWidget);
    expect(amount(t, 'pl-net'), '${_rs}10,619');
    expect(find.text('13 of 31 days paid · Earned ${_rs}11,574'), findsOneWidget);
    expect(find.byKey(const Key('pl-subject')), findsOneWidget);
    expect(find.text('Subject to final approval'), findsOneWidget);
    final withPay = await cardHeight(t);
    // the same month again without his salary (no Payroll settings): the ring and the days come back – the card's height is the same
    srv.hrPayLive = {'ok': true, 'on': false, 'why': 'settings', 'month': '2026-10'};
    await tapKey(t, 'att-m-prev');
    await net(t);
    await tapKey(t, 'att-m-next');
    await net(t);
    expect(find.byKey(const Key('pl-top')), findsNothing);
    expect(find.byKey(const Key('att-m-pct')), findsOneWidget);
    expect((await cardHeight(t)) - withPay, moreOrLessEquals(0, epsilon: .5), reason: 'the card keeps its size: $withPay');
  });

  testWidgets('(3.228.0) the card pressed → My salary: in hand, 1 paid days, 2 how his earned came, 3 taken from his pay, 4 the company pays, 5 a full month', (t) async {
    phone(t);
    await start(t, pay: livePay());
    await tapKey(t, 'nav-att');
    await net(t);
    await tapKey(t, 'pl-top');
    await settle(t, 800);
    phone(t, tall: 2340 * 2.6); // (the whole page on the screen: a list draws only what is on it)
    await settle(t, 600);
    expect(find.byKey(const Key('ms-page')), findsOneWidget);
    expect(find.text('My salary'), findsWidgets);
    expect(find.text('October 2026 · so far'), findsOneWidget);
    expect(amount(t, 'ms-net'), '${_rs}10,619');
    expect(find.text('13 of 31 days paid · 1 – 14 Oct'), findsOneWidget);
    expect(find.byKey(const Key('ms-subject')), findsOneWidget);
    // 1 his paid days
    expect(find.descendant(of: find.byKey(const Key('ms-d-present')), matching: find.text('11')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-d-off')), matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-d-absent')), matching: find.text('Absent – not paid')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-paid')), matching: find.text('13 of 31')), findsOneWidget);
    // 2 how his earned came: a month's gross ÷ the month's days × the days paid, each part
    expect(find.descendant(of: find.byKey(const Key('ms-gross-month')), matching: find.text('${_rs}27,600')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-day-rate')), matching: find.text('${_rs}890.32')), findsOneWidget, reason: '27,600 ÷ 31');
    expect(find.text('× 13 paid days'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-earned')), matching: find.text('${_rs}11,574')), findsOneWidget);
    expect(find.text('${_rs}15,000 a month × 13 ÷ 31'), findsOneWidget);
    // 3 taken from his pay – only what applies to him
    expect(find.descendant(of: find.byKey(const Key('ms-pf')), matching: find.text('− ${_rs}755')), findsOneWidget);
    expect(find.text('12 % of ₹ 6,290 (Basic)'), findsOneWidget, reason: 'how his PF is counted');
    expect(find.byKey(const Key('ms-esic')), findsNothing, reason: 'ESIC not his – no line');
    expect(find.descendant(of: find.byKey(const Key('ms-pt')), matching: find.text('− ${_rs}200')), findsOneWidget);
    expect(find.byKey(const Key('ms-tds')), findsNothing, reason: 'no TDS – no line');
    expect(find.byKey(const Key('ms-adv')), findsNothing, reason: 'no advance – no line');
    expect(find.descendant(of: find.byKey(const Key('ms-in')), matching: find.text('${_rs}10,619')), findsOneWidget);
    // 4 the company pays – never from his pay
    expect(find.descendant(of: find.byKey(const Key('ms-er-pf')), matching: find.text('${_rs}755')), findsOneWidget);
    expect(find.byKey(const Key('ms-er-esic')), findsNothing);
    // 5 a full month
    expect(find.descendant(of: find.byKey(const Key('ms-ctc')), matching: find.text('${_rs}29,400')), findsOneWidget);
    expect(find.text('CTC ${_rs}29,400 − PF – employer ${_rs}1,800'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-full-net')), matching: find.text('${_rs}25,600')), findsOneWidget);
  });

  testWidgets('(3.228.0) ESIC, an advance and Other Charges of the Salary structure apply to him – each its line; the company\'s ESIC and the pension', (t) async {
    phone(t);
    await start(t, pay: withMore());
    await tapKey(t, 'nav-att');
    await net(t);
    expect(amount(t, 'pl-net'), '${_rs}8,509');
    await tapKey(t, 'pl-top');
    await settle(t, 800);
    phone(t, tall: 2340 * 2.8);
    await settle(t, 600);
    expect(find.descendant(of: find.byKey(const Key('ms-esic')), matching: find.text('− ${_rs}60')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-fx-0')), matching: find.text('Other Charges')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-fx-0')), matching: find.text('− ${_rs}50')), findsOneWidget);
    expect(find.text('a fixed charge every month'), findsOneWidget);
    // (3.229.0) the fixed charge is not "Taken from pay": the top's figure is the rest (3,065 − 50); the charge on its own line and in its own part
    expect(amount(t, 'ms-fig-1'), '${_rs}3,015');
    expect(find.descendant(of: find.byKey(const Key('ms-fixed-line')), matching: find.text('Fixed charges · Other Charges')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-fixed-line')), matching: find.text('− ${_rs}50')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-taken')), matching: find.byKey(const Key('ms-fx-0'))), findsNothing, reason: 'not in "Taken from your pay"');
    expect(find.descendant(of: find.byKey(const Key('ms-fixed')), matching: find.byKey(const Key('ms-fx-0'))), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-fixed')), matching: find.byKey(const Key('ms-in'))), findsOneWidget, reason: '"In hand" at the end of the fixed charges');
    expect(find.text('3 · TAKEN FROM YOUR PAY'), findsOneWidget);
    expect(find.text('4 · FIXED CHARGES'), findsOneWidget);
    expect(find.text('5 · THE COMPANY PAYS FOR YOU'), findsOneWidget);
    expect(find.text('6 · YOUR SALARY – A FULL MONTH'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-adv')), matching: find.text('− ${_rs}2,000')), findsOneWidget);
    expect(find.text('given on 05-10-2026'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-er-esic')), matching: find.text('${_rs}260')), findsOneWidget);
    expect(find.text('3.25 % of ₹ 11,574'), findsOneWidget);
    expect(find.text('12 % of ₹ 6,290 (Basic) · pension ${_rs}524 inside'), findsOneWidget);
  });

  testWidgets('(3.229.0) only Other Charges (the advance closed): "Taken from pay" ₹ 0 and "Nothing is taken from your pay so far"; the charge on its own', (t) async {
    phone(t);
    final p = livePay();
    (p['now'] as Map)
      ..['pf'] = 0
      ..['pt'] = 0
      ..['fixed'] = [
        {'name': 'Other Charges', 'amount': 50}
      ]
      ..['deductions'] = 50
      ..['net'] = 11524;
    await start(t, pay: p);
    await tapKey(t, 'nav-att');
    await net(t);
    await tapKey(t, 'pl-top');
    await settle(t, 800);
    phone(t, tall: 2340 * 2.8);
    await settle(t, 600);
    expect(amount(t, 'ms-fig-1'), '${_rs}0');
    expect(find.descendant(of: find.byKey(const Key('ms-none')), matching: find.text('Nothing is taken from your pay so far')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-fixed-line')), matching: find.text('− ${_rs}50')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ms-fixed')), matching: find.text('${_rs}11,524')), findsOneWidget);
    expect(find.byKey(const Key('ms-in')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t229_my_salary_fixed.png'));
  }, tags: ['golden']);

  testWidgets('(3.228.0) no Payroll settings / an HR server of before: the card as it was – the ring and the days', (t) async {
    phone(t);
    await start(t, pay: {'ok': true, 'on': false, 'why': 'settings', 'month': '2026-10'});
    await tapKey(t, 'nav-att');
    await net(t);
    expect(find.byKey(const Key('pl-top')), findsNothing);
    expect(find.byKey(const Key('att-m-pct')), findsOneWidget);
    expect(find.byKey(const Key('att-hero')), findsOneWidget);
  });

  testWidgets('(3.228.0) a saved month: "SAVED", no note of approval; My salary shows its payslip', (t) async {
    phone(t);
    final pay = livePay(state: 'saved')
      ..['full'] = null
      ..['counts'] = null;
    await start(t, pay: pay);
    await tapKey(t, 'nav-att');
    await net(t);
    expect(find.text('SAVED'), findsOneWidget);
    expect(find.byKey(const Key('pl-subject')), findsNothing);
    await tapKey(t, 'pl-top');
    await settle(t, 800);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.byKey(const Key('ms-subject')), findsNothing);
    expect(find.byKey(const Key('ms-days')), findsNothing, reason: 'a payslip – its days are in it, not counted again');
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

  testWidgets('(3.228.0) pictures: the attendance card with his salary; My salary – PF only, and with ESIC, an advance and Other Charges', (t) async {
    phone(t);
    await start(t, pay: livePay());
    await tapKey(t, 'nav-att');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t228_att_card.png'));
    await tapKey(t, 'pl-top');
    await settle(t, 800);
    phone(t, tall: 2340 * 2.6);
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t228_my_salary.png'));
  }, tags: ['golden']);

  testWidgets('(3.228.0) pictures: My salary with ESIC, an advance and Other Charges', (t) async {
    phone(t);
    await start(t, pay: withMore());
    await tapKey(t, 'nav-att');
    await net(t);
    await tapKey(t, 'pl-top');
    await settle(t, 800);
    phone(t, tall: 2340 * 2.8);
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t228_my_salary_more.png'));
  }, tags: ['golden']);
}
