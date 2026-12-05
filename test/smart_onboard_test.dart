// (3.190.0, rcl-hr step 30) SMART ONBOARDING in the app: the employee's own screens (his joining, his details, waiting, sent back,
// approved) and the office's one onboarding (the checks, approve; who started it sees the name and where it waits). A made-up person.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/screens/smart_onboard.dart';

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
Future<void> openOn(WidgetTester t, Widget page, {bool again = false}) async {
  if (!again) await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => Open.page!)), child: const Text('open'))))));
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
    expect(find.text('Your papers are with Priya Kulkarni'), findsOneWidget);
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
    expect(find.textContaining('never the papers'), findsOneWidget);
    expect(find.byKey(const Key('so-approve')), findsNothing);
    expect(find.byKey(const Key('so-checks')), findsNothing);
  });
}
