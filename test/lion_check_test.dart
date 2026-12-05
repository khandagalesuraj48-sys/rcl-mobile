// (3.191.0, rcl-hr step 31) LION's check of his papers in the app: the card (why IN / OUT stops – English, मराठी, हिंदी, always all
// three – and "Upload documents"), his ONE warning after an IN / OUT, what Lion said of the paper just attached, where the three stand.
// The screens' part (the attendance card, My documents): screens_test.dart. Made-up words only.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/screens/lion_check.dart';

const words = {
  'en': 'LION – warning: PAN card (not uploaded). Upload them now: My HR → Documents. From your next IN / OUT, IN / OUT stops until they are right.',
  'mr': 'LION – सूचना: PAN कार्ड (upload केलेले नाही). आत्ताच upload करा: My HR → Documents.',
  'hi': 'LION – चेतावनी: PAN कार्ड (upload नहीं किया). अभी upload करें: My HR → Documents.',
};

Future<void> phone(WidgetTester t) async {
  t.view.physicalSize = const Size(360 * 3, 740 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('(3.191.0) the card: the three languages and "Upload documents"', (t) async {
    await phone(t);
    var up = 0;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: [LionCard(words: words, onUpload: () => up++)]))));
    expect(find.text('LION – IN / OUT stopped'), findsOneWidget);
    for (final k in ['en', 'mr', 'hi']) {
      expect(find.text(words[k]!), findsOneWidget, reason: k);
    }
    await t.tap(find.byKey(const Key('lion-upload')));
    expect(up, 1);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: const [LionCard(words: words, stop: false)]))));
    expect(find.text('LION – warning'), findsOneWidget);
    expect(find.byKey(const Key('lion-upload')), findsNothing, reason: 'no button when there is nowhere to go');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.191.0) his ONE warning after an IN / OUT: "Upload documents" or "Later"', (t) async {
    await phone(t);
    bool? got;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(onPressed: () async => got = await lionWarnDialog(c, words), child: const Text('go')))));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lion-warn')), findsOneWidget);
    expect(find.text(words['hi']!), findsOneWidget);
    await t.tap(find.byKey(const Key('lion-warn-upload')));
    await t.pumpAndSettle();
    expect(got, true);
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lion-warn-ok')));
    await t.pumpAndSettle();
    expect(got, false);
  });

  test('(3.191.0) what Lion said of the paper just attached', () {
    const pan = {'en': 'PAN card', 'mr': 'PAN कार्ड', 'hi': 'PAN कार्ड'};
    expect(lionSaid(null), ('', true), reason: 'a server of before / not one of the three papers: nothing to say');
    expect(lionSaid({'state': 'ok', 'name': pan, 'held': false}), ('LION: PAN card is right ✓ – your IN / OUT is open.', true));
    expect(lionSaid({'state': 'ok', 'name': pan, 'held': true}), ('LION: PAN card is right ✓ – the other papers are still needed.', true));
    expect(lionSaid({'state': 'wrong', 'name': pan, 'reason': {'en': 'its number is not right', 'mr': 'त्याचा नंबर बरोबर नाही', 'hi': 'इसका नंबर सही नहीं है'}}), ('LION: PAN card – its number is not right', false));
  });

  testWidgets('(3.191.0) where the three papers stand', (t) async {
    await phone(t);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: LionPapers(check: {
      'papers': [
        {'kind': 'aadhaar', 'name': {'en': 'Aadhaar card'}, 'state': 'ok'},
        {'kind': 'pan', 'name': {'en': 'PAN card'}, 'state': 'wrong', 'reason': {'en': 'its number is not right'}},
        {'kind': 'bank_passbook', 'name': {'en': 'bank passbook / cancelled cheque'}, 'state': 'unsure', 'reason': {'en': 'HR is checking it'}},
      ]
    }))));
    expect(find.byKey(const Key('lion-papers')), findsOneWidget);
    expect(find.text('Right'), findsOneWidget);
    expect(find.text('its number is not right'), findsOneWidget);
    expect(find.text('HR is checking it'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
