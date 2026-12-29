// (3.190.0, rcl-hr step 30) SMART ONBOARDING in the app: the employee's own screens (his joining, his details, waiting, sent back,
// approved) and the office's one onboarding (the checks, approve; who started it sees the name and where it waits). A made-up person.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/screens/smart_onboard.dart';
import 'package:rcl_mobile/ui/theme.dart' show appTheme;

import 'screens_test.dart' show loadFonts;

Map<String, dynamic> ob({String state = 'in_progress', bool consent = false, Map? returned, List docs = const []}) => {
      'id': 'o1', 'state': state, 'name': 'Ramesh Patil', 'company': 'Rig Company Ltd', 'site': 'S1', 'until': '2026-12-12T08:00:00Z', 'email': 'ramesh@example.com', 'mobile': '9000000001',
      'consent_at': consent ? '2026-12-05T08:00:00Z' : null, 'consent_text': 'I agree that LION reads my papers to fill my form and that Rig Company Ltd keeps them for my employment.', 'lion': true,
      'papers': [
        {'kind': 'aadhaar', 'side': 'front', 'name': 'Aadhaar card – front', 'hint': 'Name, date of birth, number', 'read': true, 'needed': true},
        {'kind': 'aadhaar', 'side': 'back', 'name': 'Aadhaar card – back', 'hint': 'The address side', 'read': true, 'optional': true},
        {'kind': 'pan', 'side': '', 'name': 'PAN card', 'hint': 'Read by LION', 'read': true, 'needed': true},
        {'kind': 'bank_passbook', 'side': '', 'name': 'Bank – passbook or cheque', 'hint': 'The page with the account number and IFSC', 'read': true, 'needed': true},
        {'kind': 'education', 'side': '', 'name': 'Education', 'hint': 'Last passed', 'read': true, 'optional': true},
        {'kind': 'licence', 'side': '', 'name': 'Driving licence', 'hint': 'Only if you have one', 'read': true, 'optional': true},
        {'kind': 'photo', 'side': '', 'name': 'Your photo', 'hint': 'A clear selfie', 'read': false, 'needed': true},
      ],
      'docs': docs, 'na': const {}, 'fixed': const [], 'returned': returned,
      'data': {'name': 'Ramesh Shankar Patil', 'site': 'S1', 'mobile': '9000000001', 'email': 'ramesh@example.com', 'aadhaar': '234567890124'},
      'form': [
        {'key': 'work', 'name': 'Where you will work', 'fields': [
          {'key': 'site', 'label': 'Site', 'type': 'site', 'need': true}, {'key': 'project_id', 'label': 'Project', 'type': 'project', 'need': true},
          {'key': 'department_id', 'label': 'Department', 'type': 'department', 'need': true}, {'key': 'designation_id', 'label': 'Designation', 'type': 'designation', 'need': true},
          {'key': 'joined_on', 'label': 'Joining date', 'type': 'date', 'need': true}]},
        {'key': 'contact', 'name': 'Contact', 'fields': [{'key': 'mobile', 'label': 'Mobile number', 'type': 'mobile', 'need': true}, {'key': 'email', 'label': 'E-mail', 'type': 'email', 'need': true}]},
        {'key': 'ids', 'name': 'Aadhaar, PAN and bank', 'fields': [{'key': 'aadhaar', 'label': 'Aadhaar number', 'type': 'aadhaar', 'need': true}]},
      ],
      'sites': [{'code': 'S1', 'name': 'VTR'}], 'projects': [{'id': 'p1', 'site': 'S1', 'name': 'NH 848'}], 'departments': [{'id': 'd1', 'name': 'Highway'}], 'designations': [{'id': 'g1', 'name': 'Surveyor', 'category': 'staff'}],
      'road': state == 'with_hr'
          ? [
              {'name': 'You', 'what': 'Sent by you', 'done': true, 'at': '2026-12-05T08:10:00Z'},
              {'name': 'Priya Kulkarni', 'what': 'Checks (verification)', 'done': false, 'here': true},
              {'name': 'Neha Deshmukh', 'what': 'Head Office HR approves', 'done': false, 'here': false},
              {'name': '', 'what': 'You can mark attendance', 'done': false, 'here': false},
            ]
          : const [],
      if (state == 'approved') 'result': {'code': 'RCL712', 'site': 'S1', 'project': 'NH 848', 'designation': 'Surveyor', 'places': 'VTR camp office', 'joined_on': '2026-12-08'},
    };

Future<void> phone(WidgetTester t, {double w = 360, double h = 740}) async {
  t.view.physicalSize = Size(w * 3, h * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

/// [page] opened from a page below it (as the app opens it) – its own pop goes back there
Future<void> openOn(WidgetTester t, Widget page, {bool again = false, ThemeData? theme}) async {
  if (!again) await t.pumpWidget(MaterialApp(theme: theme, home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => Open.page!)), child: const Text('open'))))));
  Open.page = page;
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

abstract final class Open {
  static Widget? page;
}

void main() {
  testWidgets('(3.190.1) a welcome that did not go is said in red with the Portal\'s words – never a green tick', (t) async {
    await phone(t);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => smartSorry(c, 'The welcome e-mail did NOT go', 'His sign-in was made, but the e-mail did not go: SMTP refused.'), child: const Text('go'))))));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('so-sorry')), findsOneWidget);
    expect(find.textContaining('did NOT go'), findsOneWidget);
    expect(find.textContaining('SMTP refused'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    await t.tap(find.byKey(const Key('so-sorry-ok')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('so-sorry')), findsNothing);
  });

  testWidgets('his joining: the consent first, his seven papers, how much is done – at a phone\'s width, nothing cut', (t) async {
    await phone(t);
    final asked = <String>[];
    var mine = ob();
    await t.pumpWidget(MaterialApp(home: SmartMeScreen(ask: (b) async {
      asked.add('${b['action']}');
      if (b['action'] == 'onbConsent') mine = ob(consent: true);
      return {'ok': true, 'onboarding': mine};
    }, first: mine, onDone: () {})));
    await t.pumpAndSettle();
    expect(find.text('Welcome, Ramesh'), findsOneWidget);
    expect(find.text('Your joining · 0 of 6 done'), findsOneWidget, reason: 'his consent and five papers (Aadhaar front, PAN, bank, licence or "I don\'t have it", the selfie)');
    expect(find.text('Aadhaar card – front'), findsOneWidget);
    expect(find.text('Your photo'), findsOneWidget);
    // "I agree" without the tick: told, nothing sent
    await t.tap(find.byKey(const Key('so-agree-go')));
    await t.pumpAndSettle();
    expect(asked, isEmpty);
    expect(find.text('Tick it first.'), findsOneWidget);
    await t.tap(find.byKey(const Key('so-agree')));
    await t.pump();
    await t.tap(find.byKey(const Key('so-agree-go')));
    await t.pumpAndSettle();
    expect(asked, ['onbConsent', 'onbMine']);
    expect(find.byKey(const Key('so-agree-go')), findsNothing, reason: 'agreed once – the button goes');
  });

  testWidgets('his details: where he works is chosen from the lists; his e-mail is fixed; Send → it waits, by name', (t) async {
    await phone(t);
    final asked = <Map>[];
    await t.pumpWidget(MaterialApp(home: SmartMeScreen(ask: (b) async {
      asked.add(b);
      if (b['action'] == 'onbSubmit') return {'ok': true, 'onboarding': ob(state: 'with_hr', consent: true)};
      return {'ok': true, 'onboarding': ob(consent: true)};
    }, first: ob(consent: true), onDone: () {})));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('so-details')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('so-details')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('so-d-site')), findsOneWidget);
    expect(find.byKey(const Key('so-d-project_id')), findsOneWidget);
    final email = t.widget<TextField>(find.byKey(const Key('so-d-email')));
    expect(email.enabled, isFalse, reason: 'the e-mail of his sign-in is never changed here');
    await t.ensureVisible(find.byKey(const Key('so-send')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('so-true')));
    await t.pump();
    await t.tap(find.byKey(const Key('so-send')));
    await t.pumpAndSettle();
    expect(asked.map((b) => b['action']).toList(), containsAllInOrder(['onbSave', 'onbSubmit']));
    expect(asked.last['declare'], isTrue);
    expect(asked.firstWhere((b) => b['action'] == 'onbSave')['data']['site'], 'S1', reason: 'one site: chosen by itself');
    expect(find.text('Your documents are with Priya Kulkarni'), findsOneWidget);
    expect(find.byKey(const Key('so-road')), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('one paper sent back: said on top with the reason and who; the paper asks to be taken again; approved: his code', (t) async {
    await phone(t);
    await t.pumpWidget(MaterialApp(home: SmartMeScreen(ask: (b) async => {'ok': true}, first: ob(consent: true, returned: {'paper': 'pan', 'paper_name': 'PAN card', 'reason': 'The photo is blurred', 'name': 'Priya Kulkarni', 'at': '2026-12-05T09:00:00Z'}, docs: [
      {'kind': 'pan', 'side': '', 'name': 'PAN card', 'lion': true, 'at': '2026-12-05T08:00:00Z'},
    ]), onDone: () {})));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('so-back-note')), findsOneWidget);
    expect(find.textContaining('The photo is blurred'), findsWidgets);
    expect(find.text('Take again'), findsOneWidget);
    var done = false;
    await t.pumpWidget(MaterialApp(home: SmartMeScreen(key: const Key('b'), ask: (b) async => {'ok': true}, first: ob(state: 'approved', consent: true), onDone: () => done = true)));
    await t.pumpAndSettle();
    expect(find.text('Welcome aboard, Ramesh'), findsOneWidget);
    expect(find.text('RCL712'), findsOneWidget);
    await t.tap(find.byKey(const Key('so-open-hr')));
    expect(done, isTrue);
  });

  testWidgets('the office: who verifies sees the checks and approves; who started it sees only where it waits', (t) async {
    await phone(t, w: 390);
    final asked = <Map>[];
    final full = {
      'id': 'o1', 'name': 'Ramesh Patil', 'state': 'with_hr', 'state_text': 'With HR', 'mobile': '9000000001', 'email': 'ramesh@example.com', 'started_by': 'pm@example.com', 'started_by_name': 'Suresh Pawar', 'invited_at': '2026-12-05T07:00:00Z',
      'papers': ob()['papers'], 'docs': [{'kind': 'aadhaar', 'side': 'front', 'name': 'Aadhaar card – front', 'url': '', 'mime': 'image/jpeg', 'lion': true, 'saved': {'aadhaar': '234567890124', 'name': 'Ramesh Shankar Patil'}}],
      'na': const {}, 'data': {'aadhaar': '234567890124', 'name': 'Ramesh Shankar Patil', 'site': 'S1'}, 'form': ob()['form'], 'lists': {'sites': [{'code': 'S1', 'name': 'VTR'}]},
      'checks': [{'key': 'names', 'ok': true, 'text': 'Same name on Aadhaar, PAN, bank'}, {'key': 'age', 'ok': true, 'text': '18 or older on the joining date (30 years)'}],
      'road': ob(state: 'with_hr')['road'], 'step': 0, 'of': 2, 'stage': 'verify', 'next': 'Head Office HR · Neha Deshmukh', 'last': false, 'can': true, 'steps': const [],
    };
    await openOn(t, SmartOpenScreen(ask: (b) async {
      asked.add(b);
      return b['action'] == 'onbOpen' ? {'ok': true, 'full': true, 'onboarding': full} : {'ok': true};
    }, id: 'o1'));
    expect(find.text('Same name on Aadhaar, PAN, bank'), findsOneWidget);
    expect(find.text('2345 6789 0124'), findsOneWidget, reason: 'the full Aadhaar number to who verifies (his decision of 05-12-2026)');
    await t.scrollUntilVisible(find.byKey(const Key('so-approve')), 300, scrollable: find.descendant(of: find.byKey(const Key('so-open')), matching: find.byType(Scrollable)).first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('so-approve')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('so-yes')));
    await t.pumpAndSettle();
    expect(asked.last, {'action': 'onbDecide', 'id': 'o1', 'ok': true});
    await t.pump(const Duration(seconds: 3));

    expect(find.text('open'), findsOneWidget, reason: 'approved – the screen closed itself');
    await openOn(t, SmartOpenScreen(key: const Key('pm'), ask: (b) async => {'ok': true, 'full': false, 'onboarding': {'id': 'o1', 'name': 'Ramesh Patil', 'state': 'with_hr', 'state_text': 'With HR', 'waits': 'Site HR · Priya Kulkarni', 'road': ob(state: 'with_hr')['road']}}, id: 'o1'), again: true);
    expect(find.textContaining('not the documents'), findsOneWidget);
    expect(find.byKey(const Key('so-approve')), findsNothing);
    expect(find.byKey(const Key('so-checks')), findsNothing);
  });

  /* (3.198.0 patch – his word "HO BAKI KAM EK SATH CHALU KR", the pictures 01 and 06–14) THE NEW KIND: the start asks site, department
   * (a new one added), designation and the monthly CTC; who verifies works paper by paper, sets the work, sees the summary and sends it */
  testWidgets('(v2) the start: site, department – or a new one –, designation, monthly CTC are sent with the name, mobile, e-mail', (t) async {
    await phone(t, w: 390, h: 900);
    final asked = <Map>[];
    final setup = {'v': 2, 'site': 'S1', 'sites': [{'code': 'S1', 'name': 'VTR'}], 'departments': [{'id': 'd1', 'name': 'Highway'}], 'designations': [{'id': 'g1', 'name': 'Surveyor', 'category': 'staff'}], 'may': {'start': true}};
    await openOn(t, SmartStartScreen(ask: (b) async {
      asked.add(b);
      throw Exception('stop here');
    }, site: 'S1', setup: setup));
    await t.enterText(find.byKey(const Key('so-name')), 'Demo Employee');
    await t.enterText(find.byKey(const Key('so-mobile')), '9000000001');
    await t.enterText(find.byKey(const Key('so-email')), 'demo@example.com');
    await t.tap(find.byKey(const Key('so-dep')));
    await t.pumpAndSettle();
    await t.tap(find.text('+ Add a new department…').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('so-dep-new')), 'Quality');
    await t.tap(find.byKey(const Key('so-des')));
    await t.pumpAndSettle();
    await t.tap(find.text('Surveyor').last);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('so-cat')), findsNothing, reason: 'a designation of the list asks no category');
    await t.enterText(find.byKey(const Key('so-ctc')), '27500');
    await t.scrollUntilVisible(find.byKey(const Key('so-send-welcome')), 150, scrollable: find.descendant(of: find.byKey(const Key('so-start')), matching: find.byType(Scrollable)).first);
    await t.ensureVisible(find.byKey(const Key('so-send-welcome')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('so-send-welcome')));
    await t.pumpAndSettle();
    expect(asked.single, {'action': 'onbStart', 'name': 'Demo Employee', 'mobile': '9000000001', 'email': 'demo@example.com', 'site': 'S1', 'department_id': '', 'department_new': 'Quality', 'designation_id': 'g1', 'designation_new': '', 'category': '', 'ctc': '27500'});
  });

  /* (3.245.0 – his approved pictures 4–6, 22-12-2026) ONE SCREEN. Who verifies: every paper with "✓ Matches"; a paper whose needed box is empty is
   * opened to type it; the work – only the yellow boxes, a NEW project (the site has none); the bar says what is still to do → "Send for
   * approval". Who approves: everything on one screen, one button – what he saw is told to the server by it */
  Future<void> tapKey(WidgetTester t, String k) async {
    await t.scrollUntilVisible(find.byKey(Key(k)), 150, scrollable: find.descendant(of: find.byKey(const Key('so-open')), matching: find.byType(Scrollable)).first);
    await t.ensureVisible(find.byKey(Key(k)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key(k)));
    await t.pumpAndSettle();
  }

  bool goOn(WidgetTester t, [String k = 'sv-go']) => t.widget<InkWell>(find.byKey(Key(k))).onTap != null;
  Future<void> foot(WidgetTester t, String k) async {
    await t.tap(find.byKey(Key(k)));
    await t.pumpAndSettle();
  }

  String todo(WidgetTester t) => t.widget<Text>(find.byKey(const Key('sv-todo'))).data ?? '';

  testWidgets('(v2 one screen) who verifies: Matches, what is missing typed on the own screen of the paper, Undo; the work with a new project; Send', (t) async {
    await phone(t, w: 390, h: 900);
    final asked = <Map>[];
    Map full({bool verified = false, bool work = false}) => {
          'id': 'o2', 'v': 2, 'name': 'Demo Employee', 'state': 'with_hr', 'state_text': 'Pending verification', 'mobile': '9000000001', 'email': 'demo@example.com', 'started_by': 'pm@example.com', 'started_by_name': 'Demo Manager', 'invited_at': '2026-12-05T07:00:00Z', 'site': 'S1',
          'invite': {'site': 'S1', 'department': 'Highway', 'designation': 'Surveyor', 'category': 'staff', 'ctc_hidden': true, 'by': 'Demo Manager'},
          'papers': ob()['papers'], 'docs': [{'kind': 'aadhaar', 'side': 'front', 'name': 'Aadhaar card – front', 'url': '', 'mime': 'image/jpeg', 'lion': true, 'seen': {'kind': 'aadhaar', 'ok': true}, 'saved': {'name': 'Demo Employee'}, 'read': {'name': 'DEMO EMPLOYEE'}}],
          'na': const {}, 'data': {'name': 'Demo Employee', 'dob': '1995-01-01', 'site': 'S1', 'department_id': 'd1', 'designation_id': 'g1', if (verified) 'aadhaar': '234567890124', if (verified) 'gender': 'male', if (work) 'project_id': 'p9', if (work) 'joined_on': '2026-12-08'},
          'form': ob()['form'],
          'lists': {'sites': [{'code': 'S1', 'name': 'VTR'}], 'projects': [if (work) {'id': 'p9', 'site': 'S1', 'name': 'Demo Road'}], 'departments': [{'id': 'd1', 'name': 'Highway'}], 'designations': [{'id': 'g1', 'name': 'Surveyor'}]},
          'ver': {'papers': [{'key': 'aadhaar:front', 'name': 'Aadhaar card – front', 'state': verified ? 'verified' : 'waiting', 'by': verified ? 'Demo Site HR' : '', 'at': '2026-12-06T08:00:00Z', 'fields': const [], 'need': const ['name', 'dob', 'gender', 'aadhaar'], 'empty': verified ? const [] : const ['gender', 'aadhaar']}, {'key': 'licence', 'name': 'Driving licence', 'state': 'skipped', 'need': const []}], 'done': verified ? 1 : 0, 'all': 1, 'complete': verified},
          'work': {'places_mode': 'all', 'place_ids': const [], 'reporting': '', 'head': '', if (work) 'set_by': 'Demo Site HR', if (work) 'set_at': '2026-12-06T08:05:00Z'}, 'places': [{'id': 'pl1', 'name': 'Camp office', 'project_id': 'p9'}], 'people': [{'id': 'e1', 'code': 'E1', 'name': 'Demo Head'}],
          'left': work ? const [] : const ['Project', 'Joining date'], 'todo': work ? const [] : const ['Project', 'Joining date'], 'seen': const {},
          'checks': [{'key': 'names', 'ok': true, 'text': 'Same name on Aadhaar, PAN, bank'}], 'road': ob(state: 'with_hr')['road'], 'step': 0, 'of': 2, 'stage': 'verify', 'next': 'Approval · Demo MD', 'last': false, 'can': true, 'steps': const [], 'log': const [], 'prev_name': '',
        };
    var o = full();
    await openOn(t, SmartOpenScreen(ask: (b) async {
      asked.add(b);
      if (b['action'] == 'onbOpen') return {'ok': true, 'full': true, 'onboarding': o};
      if (b['action'] == 'onbVerify') o = full(verified: b['undo'] != true);
      if (b['action'] == 'onbWork') o = full(verified: true, work: true);
      return {'ok': true, if (b['action'] == 'onbVerify' || b['action'] == 'onbWork') 'onboarding': o};
    }, id: 'o2'));
    expect(find.byKey(const Key('sv-steps')), findsOneWidget);
    expect(find.text('Document 1 of 1'), findsOneWidget, reason: 'the licence he does not have is not a paper to check');
    expect(todo(t), 'Fill in what is missing: Gender, Aadhaar number');
    expect(find.text('Not on the document'), findsNWidgets(2));
    await foot(t, 'sv-s-send');
    expect(todo(t), 'Still to do: 1 document • Joining date');
    expect(goOn(t), isFalse, reason: '"Send for approval" is closed until nothing is left');
    await foot(t, 'sv-s-docs');
    await foot(t, 'sv-ok-aadhaar:front'); // "Fill details" – the paper's own screen
    expect(find.text('Lion: this is an Aadhaar card'), findsOneWidget);
    expect(find.text('Fill in from the original: Gender, Aadhaar number'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('svp-ok'))).onPressed, isNull);
    Future<void> show(String k) => t.scrollUntilVisible(find.byKey(Key(k)), 120, scrollable: find.descendant(of: find.byKey(const Key('svp-list')), matching: find.byType(Scrollable)).first);
    await show('sv-f-aadhaar');
    await t.enterText(find.byKey(const Key('sv-f-aadhaar')), '234567890124');
    await t.ensureVisible(find.byKey(const Key('sv-f-gender')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('sv-f-gender')));
    await t.pumpAndSettle();
    await t.tap(find.text('Male').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('svp-ok')));
    await t.pumpAndSettle();
    expect(asked.where((b) => b['action'] == 'onbVerify').single, {'action': 'onbVerify', 'id': 'o2', 'paper': 'aadhaar:front', 'data': {'aadhaar': '234567890124', 'gender': 'male'}, 'verify': true, 'compared': true}, reason: 'only what he changed is sent');
    expect(asked.where((b) => b['action'] == 'onbOpen').length, 1, reason: 'the answer of the save is shown – not asked again');
    expect(find.byKey(const Key('sv-work')), findsOneWidget, reason: 'every document is verified: the next part opens by itself');
    await foot(t, 'sv-s-docs');
    expect(find.text('Verified by Demo Site HR'), findsOneWidget);
    await foot(t, 'sv-undo-aadhaar:front');
    expect(asked.last, {'action': 'onbVerify', 'id': 'o2', 'paper': 'aadhaar:front', 'undo': true});
    o = full(verified: true);
    unawaited(t.state<RefreshIndicatorState>(find.byType(RefreshIndicator).first).show());
    await t.pumpAndSettle();
    await foot(t, 'sv-s-send');
    expect(todo(t), 'Still to do: Joining date', reason: 'a site with no project: its own name is ready as the project');
    await foot(t, 'sv-s-work');
    expect(find.text('Select a date'), findsOneWidget);
    expect(goOn(t, 'sv-go-on'), isFalse);
    expect(t.widget<TextField>(find.byKey(const Key('sv-w-pnew'), skipOffstage: false)).controller!.text, 'VTR');
    await tapKey(t, 'sv-w-pnew');
    await t.enterText(find.byKey(const Key('sv-w-pnew')), 'Demo Road');
    await t.pumpAndSettle();
    await tapKey(t, 'sv-w-joined');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(goOn(t, 'sv-go-on'), isTrue);
    await foot(t, 'sv-go-on');
    expect(todo(t), 'Everything is verified. It goes to Demo MD for approval.');
    expect(goOn(t), isTrue);
    await t.tap(find.byKey(const Key('sv-go')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('sv-yes')));
    await t.pumpAndSettle();
    final d = DateTime.now(), day = '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
    expect(asked.where((b) => b['action'] == 'onbWork').single,
        {'action': 'onbWork', 'id': 'o2', 'department_id': 'd1', 'designation_id': 'g1', 'project_id': '', 'project_new': 'Demo Road', 'joined_on': day, 'places_mode': 'all', 'place_ids': const <String>[], 'reporting': ''});
    expect(asked.last, {'action': 'onbDecide', 'id': 'o2', 'ok': true});
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('(v2 one screen) who approves: papers, work on one screen; Approve tells the server what he has seen, then approves', (t) async {
    await phone(t, w: 390, h: 900);
    final asked = <Map>[];
    var seen = <String, String>{};
    Map full() => {
          'id': 'o3', 'v': 2, 'name': 'Demo Employee', 'state': 'with_hr', 'state_text': 'Pending approval', 'mobile': '9000000001', 'email': 'demo@example.com', 'started_by': 'pm@example.com', 'started_by_name': 'Demo Manager', 'invited_at': '2026-12-05T07:00:00Z', 'site': 'S1',
          'papers': ob()['papers'], 'docs': [{'kind': 'aadhaar', 'side': 'front', 'name': 'Aadhaar card – front', 'url': '', 'mime': 'image/jpeg'}], 'na': const {},
          'data': {'name': 'Demo Employee', 'site': 'S1', 'project_id': 'p1', 'joined_on': '2026-12-08', 'department_id': 'd1', 'designation_id': 'g1'}, 'form': ob()['form'],
          'lists': {'sites': [{'code': 'S1', 'name': 'VTR'}], 'projects': [{'id': 'p1', 'site': 'S1', 'name': 'NH 848'}], 'departments': [{'id': 'd1', 'name': 'Highway'}], 'designations': [{'id': 'g1', 'name': 'Surveyor'}]},
          'ver': {'papers': [{'key': 'aadhaar:front', 'name': 'Aadhaar card – front', 'state': 'verified', 'by': 'Demo Site HR', 'need': const []}], 'done': 1, 'all': 1, 'complete': true},
          'work': {'places_mode': 'all', 'place_ids': const [], 'reporting': '', 'set_by': 'Demo Site HR'}, 'places': const [], 'people': const [], 'left': const [],
          'todo': [if (seen['papers'] == null) 'see the papers', if (seen['work'] == null) 'see his work'], 'seen': seen,
          'checks': const [], 'road': ob(state: 'with_hr')['road'], 'step': 1, 'of': 2, 'stage': 'approve', 'next': '', 'last': true, 'can': true, 'steps': const [], 'log': const [], 'prev_name': 'Demo Site HR',
        };
    await openOn(t, SmartOpenScreen(ask: (b) async {
      asked.add(b);
      if (b['action'] == 'onbOpen') return {'ok': true, 'full': true, 'onboarding': full()};
      if (b['action'] == 'onbSeen') seen = {...seen, '${b['part']}': '2026-12-06T09:00:00Z'};
      return {'ok': true};
    }, id: 'o3'));
    expect(find.text('Final approval'), findsOneWidget);
    expect(find.text('Approve and add'), findsOneWidget);
    expect(find.text('1 of 1 verified by Demo Site HR'), findsOneWidget);
    expect(todo(t), 'By approving, you confirm that you have seen the documents and work details.');
    expect(goOn(t), isTrue);
    await tapKey(t, 'sv-see-work');
    await t.scrollUntilVisible(find.text('NH 848'), 120, scrollable: find.descendant(of: find.byKey(const Key('so-open')), matching: find.byType(Scrollable)).first);
    expect(find.byKey(const Key('sv-salary')), findsNothing, reason: 'no salary draft for him');
    await t.tap(find.byKey(const Key('sv-go')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('sv-yes')));
    await t.pumpAndSettle();
    expect(asked.where((b) => b['action'] == 'onbSeen').map((b) => b['part']).toList(), ['papers', 'work']);
    expect(asked.last, {'action': 'onbDecide', 'id': 'o3', 'ok': true});
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('(v2) the employee: a PAN in the Aadhaar\'s place – Lion\'s words, nothing to save; after Send the exact sentence', (t) async {
    await phone(t, w: 390, h: 900);
    final w = ob(state: 'with_hr', consent: true);
    w['v'] = 2;
    w['message'] = 'Your documents have been received and initial checks are complete. Your application is awaiting verification.';
    await t.pumpWidget(MaterialApp(home: SmartMeScreen(ask: (b) async => {'ok': true, 'onboarding': w}, first: w, onDone: () {})));
    await t.pumpAndSettle();
    expect(find.text('Your documents have been received and initial checks are complete. Your application is awaiting verification.'), findsOneWidget);
    expect(soErr(Exception('x')), 'Something went wrong – please try again.');
  });

  // (3.245.0) the pictures – who verifies, one paper, who approves. Made-up people.
  Map five({required bool approve}) {
    Map paper(String k, String name, bool ok, [List need = const []]) => {'key': k, 'name': name, 'state': ok ? 'verified' : 'waiting', 'by': ok ? 'Demo Site HR' : '', 'at': ok ? '2026-12-22T15:02:00Z' : null, 'fields': const [], 'need': need, 'empty': const []};
    Map doc(String kind, String side) => {'kind': kind, 'side': side, 'name': kind, 'url': '', 'mime': 'image/jpeg', 'at': '2026-12-22T14:00:00Z', 'lion': true, 'seen': {'ok': true, 'kind': kind}, 'read': const {'name': 'x'}};
    return {
      'id': 'o9', 'v': 2, 'name': 'Demo Employee', 'state': 'with_hr', 'mobile': '9000000001', 'email': 'demo@example.com', 'started_by_name': 'Demo Manager', 'invited_at': '2026-12-22T10:00:00Z', 'site': 'S1', 'papers': const [], 'na': const {}, 'form': const [],
      'docs': [doc('aadhaar', 'front'), doc('aadhaar', 'back'), doc('pan', ''), doc('bank_passbook', ''), doc('photo', '')],
      'data': {'name': 'Demo Employee', 'dob': '1996-06-14', 'gender': 'male', 'aadhaar': '234567890124', 'address_permanent': 'At post Demo Nagar, Dist. Demo', 'pan': 'PQRSX3648K', 'father_name': 'Demo Father', 'bank_holder': 'Demo Employee', 'bank_account': '38922755580', 'bank_ifsc': 'DEMO0001234', 'bank_name': 'Demo Bank', 'site': 'S1', 'department_id': 'd1', 'designation_id': 'g1', if (approve) 'project_id': 'p1', if (approve) 'joined_on': '2026-12-22'},
      'lists': {'sites': [{'code': 'S1', 'name': 'VTR'}], 'projects': [{'id': 'p1', 'site': 'S1', 'name': 'NH 48 – Demo'}], 'departments': [{'id': 'd1', 'name': 'Quality'}], 'designations': [{'id': 'g1', 'name': 'Surveyor'}]},
      'ver': {'papers': [paper('aadhaar:front', 'Aadhaar card – front', true, const ['name', 'dob', 'gender', 'aadhaar']), paper('aadhaar:back', 'Aadhaar card – back', true), paper('pan', 'PAN card', approve, const ['name', 'pan', 'dob', 'father_name']), paper('bank_passbook', 'Bank', approve), paper('photo', 'Photo', approve)], 'complete': approve},
      'work': {'places_mode': 'all', 'place_ids': const [], 'reporting': '', 'head': 'e1'}, 'places': [{'id': 'pl1', 'name': 'Camp office', 'project_id': 'p1'}], 'people': [{'id': 'e1', 'code': 'E1', 'name': 'Demo Head'}],
      if (approve) 'salary': {'ctc': 27500, 'notes': const [], 'flags': const {}},
      'left': const [], 'todo': approve ? const ['see the papers'] : const ['Project', 'Joining date'], 'seen': const {}, 'step': approve ? 1 : 0, 'stage': approve ? 'approve' : 'verify', 'next': approve ? '' : 'Head Office HR · Demo HO', 'last': approve, 'can': true, 'steps': const [], 'log': const [], 'prev_name': 'Site HR',
      'checks': [{'ok': null, 'text': 'The account number and IFSC were read from a passbook – that alone does not prove the account is his. Compare the holder\'s name on the paper with his name.'}, {'ok': true, 'text': 'Same name on Aadhaar, PAN, bank'}, {'ok': true, 'text': '18 or older on the joining date'}],
      'road': [{'what': 'Invitation received', 'done': true}, {'what': 'Submitted – received', 'done': true}, {'name': 'Site HR', 'what': approve ? 'Verification' : 'Verification in progress', 'done': approve, 'here': !approve}, {'name': 'Head Office HR', 'what': approve ? 'Pending approval' : 'Head Office approval', 'done': false, 'here': approve}, {'what': 'Approved', 'done': false}],
    };
  }

  group('pictures', () {
  setUpAll(loadFonts);
  testWidgets('(3.245.0) picture: who verifies, one paper opened, who approves', (t) async {
    await phone(t, w: 390, h: 844);
    await openOn(t, SmartOpenScreen(ask: (b) async => {'ok': true, 'full': true, 'onboarding': five(approve: false)}, id: 'o9'), theme: appTheme());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s245_onb_verify.png'));
    while (find.byKey(const Key('sv-open-pan')).evaluate().isEmpty) {
      final next = find.byKey(const Key('sv-next')), back = t.widget<IconButton>(next).onPressed == null;
      await t.tap(back ? find.byKey(const Key('sv-prev')) : next);
      await t.pumpAndSettle();
    }
    await t.tap(find.byKey(const Key('sv-open-pan')));
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s245_onb_paper.png'));
    await t.tap(find.byKey(const Key('hr-back')));
    await t.pumpAndSettle();
    for (final k in ['work', 'send']) {
      await t.tap(find.byKey(Key('sv-s-$k')));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s267_onb_$k.png'));
    }
  }, tags: ['golden']);
  testWidgets('(3.267.0) picture: the list', (t) async {
    await phone(t, w: 390, h: 844);
    await openOn(t, SmartOfficeScreen(ask: (b) async => b['action'] == 'onbSetup'
        ? {'v': 2, 'site': 'S1', 'sites': [{'code': 'S1', 'name': 'NH 45 Site'}], 'may': {'start': true, 'check': true}}
        : {'rows': [
            {'id': '1', 'name': 'Kiran Desai', 'designation': 'Surveyor', 'department': 'Quality', 'state': 'with_hr', 'stage': 'verification', 'can': true, 'papers': '5 of 5'},
            {'id': '2', 'name': 'Pooja More', 'designation': 'Accountant', 'department': 'Finance', 'state': 'with_hr', 'stage': 'approval', 'can': true, 'papers': '5 of 5'},
            {'id': '3', 'name': 'Anil Sawant', 'designation': 'Driver', 'department': 'Vehicles', 'state': 'in_progress', 'stage': 'documents', 'can': false, 'papers': '2 of 5'},
          ], 'board': {'mine': 2, 'employee': 3, 'verification': 2, 'approval': 1, 'activated': 6, 'correction': 0}}), theme: appTheme());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s267_onb_list.png'));
  }, tags: ['golden']);
  testWidgets('(3.245.0) picture: who approves', (t) async {
    await phone(t, w: 390, h: 1100);
    await openOn(t, SmartOpenScreen(ask: (b) async => {'ok': true, 'full': true, 'onboarding': five(approve: true)}, id: 'o9'), theme: appTheme());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s245_onb_approve.png'));
  }, tags: ['golden']);
  });
}
