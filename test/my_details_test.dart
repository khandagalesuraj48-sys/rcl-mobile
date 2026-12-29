// (3.200.0 – his words of 06-12-2026) My details: he fills his own and saves – only his parts have Edit; "I don't know" / "I don't have it";
// the bank goes for approval; the office's details locked, "Pending from HR". Made-up data. Pictures: my_details_*.png (tag golden).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/screens/my_details.dart';

import 'screens_test.dart' show loadFonts, settle;

Map<String, dynamic> f(String key, String label, String type, {String value = '', String shown = '', bool needed = false, bool dk = false, bool na = true, String? list, bool bank = false}) =>
    {'key': key, 'label': label, 'type': type, 'value': value, 'shown': shown, 'needed': needed, 'dk': dk, 'na': na, 'list': list, 'bank': bank};

Map<String, dynamic> view({bool saved = false}) => {
      'groups': [
        {
          'key': 'profile',
          'name': 'My profile',
          'fields': [
            f('prefix', 'Prefix', 'list', list: 'prefix', na: false, value: saved ? 'p1' : '', shown: saved ? 'Mr.' : '', needed: !saved),
            f('father_name', 'Father\'s / husband\'s name', 'text', value: saved ? 'Demo Father' : '', shown: saved ? 'Demo Father' : '', needed: !saved),
            f('blood', 'Blood group', 'list', list: 'blood', na: false, dk: true),
            f('name_aadhaar', 'Name as on Aadhaar', 'text', needed: true),
            f('emergency_mobile', 'Emergency contact – mobile', 'mobile', value: '9000000045', shown: '9000000045'),
          ],
        },
        {
          'key': 'secret',
          'name': 'PF, ESIC & bank',
          'fields': [
            f('uan', 'UAN number', 'digits', needed: !saved, value: saved ? 'XXXX0012' : '', shown: saved ? 'XXXX0012' : ''),
            f('bank_name', 'Bank', 'text', na: false, bank: true, value: 'Demo Bank', shown: 'Demo Bank'),
            f('bank_account', 'Bank account number', 'digits', na: false, bank: true, value: 'XXXX9012', shown: 'XXXX9012'),
          ],
        },
      ],
      'hr': [
        {'label': 'Employee type', 'value': 'Permanent', 'group': 'Job'},
        {'label': 'Current project', 'value': '', 'pending': true, 'group': 'Job'},
        {'label': 'PF number', 'value': '', 'pending': true, 'group': 'Statutory & bank'},
      ],
      'rows': {
        'family': saved ? [{'id': 'r1', 'data': {'name': 'Demo Wife', 'relation': 'w', 'nominee': true}, 'mine': true}] : [],
        'education': [{'id': 'r2', 'data': {'qualification': 'q1', 'year': 2019}, 'mine': false}],
        'experience': [],
        'skill': [],
      },
      'rowDefs': [
        {'key': 'family', 'name': 'Family', 'one': 'family member', 'fields': [{'key': 'name', 'label': 'Name', 'type': 'text', 'need': true}, {'key': 'relation', 'label': 'Relation', 'type': 'list', 'list': 'relation'}, {'key': 'nominee', 'label': 'Nominee', 'type': 'yesno'}]},
        {'key': 'education', 'name': 'Education', 'one': 'qualification', 'fields': [{'key': 'qualification', 'label': 'Qualification', 'type': 'list', 'list': 'qualification', 'need': true}, {'key': 'year', 'label': 'Year of passing', 'type': 'int'}]},
      ],
      'lists': {
        'prefix': [{'id': 'p1', 'name': 'Mr.'}, {'id': 'p2', 'name': 'Mrs.'}],
        'blood': [{'id': 'b1', 'name': 'A+'}, {'id': 'b2', 'name': 'B+'}, {'id': 'b3', 'name': 'O+'}],
        'relation': [{'id': 'w', 'name': 'Wife'}],
        'qualification': [{'id': 'q1', 'name': 'B.E. Civil'}],
      },
      'complete': {'pct': saved ? 88 : 64, 'mine': saved ? ['Name as on Aadhaar'] : ['Prefix', 'Father\'s / husband\'s name', 'Name as on Aadhaar', 'UAN number', 'Family (at least one)'], 'hr': ['Current project', 'PF number']},
      if (saved) 'bank_wait': {'id': 'w1', 'account': 'XXXX9012', 'can': false},
    };

void main() {
  setUpAll(loadFonts);
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  testWidgets('My details: his parts with Edit, the office\'s locked and "Pending from HR"; his form: "I don\'t know", "I don\'t have it", only his keys sent', (t) async {
    phone(t);
    final sent = <Map<String, dynamic>>[];
    var saved = false;
    Future<Map<String, dynamic>> call(Map<String, dynamic> b) async {
      sent.add(b);
      if (b['action'] == 'myProfileSave') {
        saved = true;
        return {...view(saved: true), 'bank': {'waiting': 0}};
      }
      return view(saved: saved);
    }

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Poppins'),
      home: Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [MyProfileSection(call: call, employee: const [{'label': 'Code', 'value': 'E00012'}, {'label': 'Department', 'value': 'Engineering'}, {'label': 'Designation', 'value': 'Site Engineer'}, {'label': 'Active from', 'value': '01-11-2026'}])])),
    ));
    await settle(t, 600);
    expect(find.text('5 details still needed from you'), findsOneWidget);
    expect(find.text('2 pending from the HR office'), findsOneWidget);
    expect(find.text('Pending from HR'), findsNWidgets(2), reason: 'the office\'s compulsory details still empty');
    expect(find.text('HR will fill'), findsOneWidget, reason: 'blood group – he said he does not know');
    expect(find.byKey(const Key('det-edit-profile')), findsOneWidget);
    expect(find.byKey(const Key('det-edit-Job')), findsNothing, reason: 'nothing of the office has Edit');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/my_details_view.png'));

    // his form: Fill now opens the part with something of his empty
    await t.tap(find.byKey(const Key('det-fill')));
    await settle(t, 900);
    expect(find.byKey(const Key('pf-page')), findsOneWidget);
    expect(find.byKey(const Key('pf-chip-blood')), findsOneWidget, reason: 'blood group: "I don\'t know – HR will fill it"');
    await t.enterText(find.byKey(const Key('pf-father_name')), 'Demo Father');
    await t.tap(find.byKey(const Key('pf-na-name_aadhaar')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('pf-prefix')));
    await settle(t, 600);
    expect(find.byKey(const Key('pick-dk')), findsOneWidget, reason: 'a list: its values, and "I don\'t know"');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/my_details_pick.png'));
    await t.tap(find.byKey(const Key('pick-p1')));
    await settle(t, 600);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/my_details_form.png'));
    await t.tap(find.byKey(const Key('pf-save')));
    await settle(t, 900);
    final s = sent.lastWhere((b) => b['action'] == 'myProfileSave');
    expect(s['group'], 'profile');
    expect((s['data'] as Map)['father_name'], 'Demo Father');
    expect((s['data'] as Map)['name_aadhaar'], 'NA', reason: '"I don\'t have it"');
    expect((s['data'] as Map)['prefix'], 'p1');
    expect(s['dk'], ['blood']);
    expect((s['data'] as Map).keys.toSet(), {'prefix', 'father_name', 'name_aadhaar', 'emergency_mobile'}, reason: 'only his own keys – the office\'s are never sent');
    expect(find.byKey(const Key('pf-page')), findsNothing, reason: 'saved: back on My details');
    expect(find.text('1 details still needed from you'), findsOneWidget);
    expect(find.byKey(const Key('det-bank-wait')), findsOneWidget, reason: 'the bank waits for the HR office');
    await t.pump(const Duration(seconds: 4));
  }, tags: ['golden']);
}
