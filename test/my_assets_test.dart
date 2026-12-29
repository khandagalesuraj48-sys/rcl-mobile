// (3.258.0 – his words of 26-12-2026 for the employees' assets and his picture 8, final) MY ASSETS – made-up things of a made-up person:
//   1. a new thing on top with its details: "Yes, received" sends the answer; "No" asks first and tells the HR office; the others under it;
//   2. all answered: how many and their value; an insurance that ends said in red; a rent said as a rent;
//   3. one thing: its details, its papers, "Lost or damaged? Tell HR" – what happened must be written; Back brings the list as it is now;
//   4. nothing with him / the server not reached: said plainly; opened from its notification: that one stands on top.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/screens/my_assets.dart';
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'screens_test.dart' show loadFonts, pics;

Future<void> settle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Map<String, dynamic> thing(int n, String type, String name, {num? value, num? rent, String answer = 'yes', String ends = '', Map? told, List lines = const [], List files = const [], String short = '', String back = '', String state = ''}) => {
      'give': n, 'code': 'A-000$n', 'type': type, 'type_name': type, 'name': name, 'short': short, 'value': value, 'rent': rent, 'since': '2026-12-01', 'by': 'Demo HR', 'lines': lines, 'ends': ends, 'answer': answer, 'told': told, 'files': files, 'back_on': back, 'back_state': state,
    };
Map<String, dynamic> all(List<Map<String, dynamic>> rows, {List<Map<String, dynamic>> before = const []}) => {
      'ok': true, 'rows': rows, 'before': before, 'count': rows.length, 'value': rows.fold<num>(0, (a, r) => a + ((r['value'] as num?) ?? 0)), 'waits': rows.where((r) => r['answer'] == '').length,
    };

final laptop = thing(1, 'laptop', 'Dell Latitude 5440', value: 72000, answer: '', short: 'DEMO123', lines: const [
  {'k': 'serial', 'n': 'Serial number', 'v': 'DEMO123'}, {'k': 'ram', 'n': 'RAM', 'v': '16 GB'}, {'k': 'charger', 'n': 'Charger given', 'v': 'Yes'}
]);
final mobile = thing(2, 'mobile', 'Samsung M14', value: 13500, short: '350000000000001');
final bike = thing(3, 'bike', 'Hero Splendor', value: 82000, short: 'MH 00 AA 0000', ends: 'Insurance ends 09-01-2027', lines: const [
  {'k': 'vehicle', 'n': 'Vehicle number', 'v': 'MH 00 AA 0000'}, {'k': 'insurance', 'n': 'Insurance till', 'v': '09-01-2027', 'end': true}
], files: const [{'id': 'f1', 'k': 'bill', 'n': 'Bill', 'name': 'bill.pdf', 'mime': 'application/pdf'}, {'id': 'f2', 'k': 'insurance', 'n': 'Insurance paper', 'name': 'ins.pdf', 'mime': 'application/pdf'}]);
final sim = thing(4, 'sim', 'Jio SIM', rent: 299, short: '90000 00000');
final old = thing(5, 'laptop', 'HP 240', value: 40000, back: '2026-11-30', state: 'ok');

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

  Widget app(Map<String, dynamic> Function(Map<String, dynamic>) f, {String give = ''}) => MaterialApp(home: MyAssetsScreen(key: UniqueKey(), openGive: give, ask: (b) async {
        sent.add(b);
        return f(b);
      }));

  testWidgets('a new thing on top: its details, Yes sends the answer – then how many and their value', (t) async {
    phone(t);
    var yes = false;
    await t.pumpWidget(app((b) {
      if (b['action'] == 'myAssetAnswer') yes = true;
      return all([yes ? ({...laptop, 'answer': 'yes'}) : laptop, mobile, bike, sim], before: [old]);
    }));
    await settle(t, 800);
    expect(find.byKey(const Key('ma-wait-1')), findsOneWidget);
    expect(find.text('16 GB'), findsOneWidget);
    expect(find.text('Given to you on 01-12-2026'), findsOneWidget);
    expect(find.text('₹ 72,000'), findsOneWidget);
    expect(find.byKey(const Key('ma-total')), findsNothing, reason: 'the question stands on top');
    expect(find.byKey(const Key('ma-row-2')), findsOneWidget);
    expect(find.byKey(const Key('ma-row-1')), findsNothing, reason: 'never twice');
    await press(t, 'ma-yes-1');
    expect(sent.last, {'action': 'myAssetAnswer', 'give': 1, 'ok': true, 'note': ''});
    await settle(t, 2600);
    expect((t.widget(find.byKey(const Key('ma-n'))) as Text).data, '4');
    expect((t.widget(find.byKey(const Key('ma-value'))) as Text).data, '₹ 1,67,500');
    expect(find.byKey(const Key('ma-wait-1')), findsNothing);
    expect(find.text('Insurance ends 09-01-2027'), findsOneWidget);
    expect(find.text('₹ 299 a month'), findsOneWidget);
    // what he gave back before
    await press(t, 'ma-before');
    expect(find.text('01-12-2026 – 30-11-2026, in order'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('No asks first; Cancel sends nothing; sent = the HR office is told', (t) async {
    phone(t);
    var no = false;
    await t.pumpWidget(app((b) {
      if (b['action'] == 'myAssetAnswer') no = true;
      return all([no ? ({...laptop, 'answer': 'no'}) : laptop]);
    }));
    await settle(t, 800);
    await press(t, 'ma-no-1');
    await t.tap(find.text('Cancel'));
    await settle(t, 500);
    expect(sent.where((b) => b['action'] == 'myAssetAnswer'), isEmpty);
    await press(t, 'ma-no-1');
    await t.enterText(find.byKey(const Key('ma-text')), 'Not given to me');
    await press(t, 'ma-send');
    expect(sent.last, {'action': 'myAssetAnswer', 'give': 1, 'ok': false, 'note': 'Not given to me'});
    await settle(t, 2600);
    expect(find.text('Not received. HR has been informed.'), findsOneWidget);
  });

  testWidgets('one thing: its papers, Lost – what happened must be written; Back brings the list as it is now', (t) async {
    phone(t);
    Map<String, dynamic> now = bike;
    await t.pumpWidget(app((b) {
      if (b['action'] == 'myAssetTellSave') now = {...bike, 'told': {'kind': b['kind'], 'text': b['text']}};
      return all([now, mobile]);
    }));
    await settle(t, 800);
    await press(t, 'ma-row-3');
    expect(find.byKey(const Key('ma-one')), findsOneWidget);
    expect(find.text('Bill · Insurance document'), findsOneWidget);
    expect(find.text('Vehicle number'), findsOneWidget);
    await press(t, 'ma-tell');
    await press(t, 'ma-lost');
    expect(t.widget<FilledButton>(find.byKey(const Key('ma-send'))).onPressed, isNull, reason: 'what happened must be written');
    await t.enterText(find.byKey(const Key('ma-text')), 'Taken at the bus stand');
    await settle(t, 100);
    await press(t, 'ma-send');
    expect(sent.last, {'action': 'myAssetTellSave', 'give': 3, 'kind': 'lost', 'text': 'Taken at the bus stand'});
    await settle(t, 2600);
    expect(find.text('Lost. HR has been informed.'), findsOneWidget);
    expect(find.text('Taken at the bus stand'), findsOneWidget);
    final n = sent.length;
    await t.binding.handlePopRoute();
    await settle(t, 800);
    expect(find.byKey(const Key('ma-page')), findsOneWidget);
    expect(find.text('Lost. HR has been informed.'), findsOneWidget);
    expect(sent.length, n, reason: 'the answer of the save is the list – not asked again');
  });

  testWidgets('nothing with him; the server not reached; opened from its notification', (t) async {
    phone(t);
    await t.pumpWidget(app((b) => all([])));
    await settle(t, 800);
    expect(find.byKey(const Key('ma-none')), findsOneWidget);
    await t.pumpWidget(app((b) => throw Exception('x')));
    await settle(t, 800);
    expect(find.byKey(const Key('ma-err')), findsOneWidget);
    expect(find.byKey(const Key('ma-none')), findsNothing, reason: 'never "nothing" when it could not be read');
    await t.pumpWidget(app((b) => all([laptop, {...sim, 'answer': ''}]), give: '4'));
    await settle(t, 800);
    expect(find.byKey(const Key('ma-wait-4')), findsOneWidget);
    expect(find.byKey(const Key('ma-row-1')), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
  });

  test('₹ the Indian way', () {
    expect([rupees(0), rupees(299), rupees(13500), rupees(167500), rupees(12345678), rupees(99.5)], ['₹ 0', '₹ 299', '₹ 13,500', '₹ 1,67,500', '₹ 1,23,45,678', '₹ 99.50']);
  });

  testWidgets('pictures', (t) async {
    await loadFonts();
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.runAsync(() => Lang.i.set('mr'));
    Future<void> shot(String n) async {
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s258_$n.png'));
    }

    Widget w(Widget x, {double text = 1}) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Noto', fontFamilyFallback: const ['NotoDeva']), builder: (c, ch) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: ch!), home: HrLook(key: UniqueKey(), child: x));
    for (final (name, size, text, dark) in [('', const Size(390, 844), 1.0, false), ('_dark', const Size(390, 844), 1.0, true), ('_280', const Size(280, 700), 1.3, false)]) {
      t.view.physicalSize = size * 2;
      t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(w(MyAssetsScreen(key: UniqueKey(), ask: (b) async => all([laptop, mobile, bike, sim], before: [old])), text: text));
      await settle(t, 900);
      await shot('assets_new$name');
      await t.pumpWidget(w(MyAssetsScreen(key: UniqueKey(), ask: (b) async => all([{...laptop, 'answer': 'yes'}, mobile, bike, sim], before: [old])), text: text));
      await settle(t, 900);
      await shot('assets_list$name');
      await press(t, 'ma-row-3');
      await shot('assets_one$name');
      if (name != '_280') {
        await press(t, 'ma-tell');
        await shot('assets_tell$name');
        await press(t, 'ma-damaged');
        await shot('assets_say$name');
      }
      expect(t.takeException(), isNull);
    }
    t.platformDispatcher.clearPlatformBrightnessTestValue();
    await t.runAsync(() => Lang.i.set('en'));
  }, tags: 'golden');
}
