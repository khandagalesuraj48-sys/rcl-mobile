// (3.175.0, his pictures of 29-11-2026: "here it should give 3 options 1. Fuel 2. Logbook 3. Maintenance … fuel madhe gelo aat fuel
// disel logbook madhe fkt log book maintenance madhe maintenance"; "pratekach swatacha ek dashboard asel nantr je kam aahet te sagle")
// VEHICLE'S HOME IN THREE: the three options; inside one of them its own dashboard and only its own pages; Back and Home lead to
// the three again; the + offers only that work's entries.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/home.dart' show homeThree, vehicleSection;

import 'computer_test.dart' show pics;
import 'design_test.dart' show ready, phone, net, settle, loadFonts;
import 'fake_server.dart';

/// a person with pages in all three (the pretend server's usual person has no page of Maintenance and no Diesel Transfer)
const _all = {'Diesel Issue': 'Edit', 'Diesel Inward': 'Edit', 'Diesel Transfer': 'Edit', 'Dashboard': 'View', 'Log Book': 'Edit', 'Reports': 'View', 'Master': 'View', 'Breakdown': 'Edit', 'Maintenance': 'Edit', 'Vehicle Compliance': 'View', 'Vehicle Expenses': 'View'};

void main() {
  setUp(() => homeThree = true);
  tearDown(() => vehicleSection.value = '');

  testWidgets('Vehicle opens on three options – Fuel, Logbook, Maintenance; nothing of the Home of before', (t) async {
    phone(t);
    final srv = FakeServer()..perms = Map.of(_all);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    for (final k in ['fuel', 'log', 'maint']) {
      expect(find.byKey(Key('three-$k')), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('home-stock')), findsNothing, reason: 'the stock is inside Fuel');
    expect(find.byKey(const Key('home-all')), findsNothing, reason: 'no Modules grid – the other pages stay in the menu');
    expect(find.byKey(const Key('home-today')), findsNothing);
    expect(find.text("Today's Activity"), findsNothing);
    expect(find.byKey(const Key('home-menu')), findsOneWidget);
    expect(find.byKey(const Key('tab-plus')), findsOneWidget);
  });

  testWidgets('Fuel: its dashboard and only fuel pages; Back – the three options again', (t) async {
    phone(t);
    final srv = FakeServer()..perms = Map.of(_all);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await t.ensureVisible(find.byKey(const Key('three-fuel')));
    await t.tap(find.byKey(const Key('three-fuel')));
    await settle(t, 900);
    expect(vehicleSection.value, 'fuel');
    expect(find.byKey(const Key('three-title-fuel')), findsOneWidget);
    expect(find.byKey(const Key('home-stock')), findsOneWidget, reason: 'Fuel\'s dashboard: the stock');
    for (final k in ['issue', 'inward', 'transfer']) {
      expect(find.byKey(Key('work-$k')), findsOneWidget, reason: k);
    }
    for (final k in ['logbook', 'slb', 'mnt', 'brk', 'comp', 'vexp', 'valloc']) {
      expect(find.byKey(Key('work-$k')), findsNothing, reason: 'not a fuel page: $k');
    }
    expect(find.byKey(const Key('three-log')), findsNothing);
    await t.tap(find.byKey(const Key('three-back')));
    await settle(t, 900);
    expect(vehicleSection.value, '');
    expect(find.byKey(const Key('three-fuel')), findsOneWidget);
    expect(find.byKey(const Key('three-maint')), findsOneWidget);
  });

  testWidgets('Logbook and Maintenance: each only its own pages; the phone\'s Back leads to the three options', (t) async {
    phone(t);
    final srv = FakeServer()..perms = Map.of(_all);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await t.ensureVisible(find.byKey(const Key('three-log')));
    await t.tap(find.byKey(const Key('three-log')));
    await settle(t, 900);
    expect(find.byKey(const Key('three-title-log')), findsOneWidget);
    expect(find.byKey(const Key('work-logbook')), findsOneWidget);
    for (final k in ['issue', 'inward', 'transfer', 'mnt', 'brk']) {
      expect(find.byKey(Key('work-$k')), findsNothing, reason: 'not a log book page: $k');
    }
    expect(find.byKey(const Key('home-stock')), findsNothing, reason: 'no fuel inside Logbook');
    await t.binding.handlePopRoute();
    await settle(t, 900);
    expect(vehicleSection.value, '', reason: 'Back: the three options, not out of the app');
    await t.ensureVisible(find.byKey(const Key('three-maint')));
    await t.tap(find.byKey(const Key('three-maint')));
    await net(t);
    expect(find.byKey(const Key('three-title-maint')), findsOneWidget);
    expect(find.byKey(const Key('work-brk')), findsOneWidget);
    for (final k in ['issue', 'inward', 'transfer', 'logbook', 'slb']) {
      expect(find.byKey(Key('work-$k')), findsNothing, reason: 'not a maintenance page: $k');
    }
    expect(find.byKey(const Key('home-stock')), findsNothing, reason: 'no fuel inside Maintenance');
    // Home in the bar, pressed inside Maintenance: the three options
    await t.tap(find.byKey(const Key('tab-home')));
    await settle(t, 900);
    expect(vehicleSection.value, '');
    expect(find.byKey(const Key('three-fuel')), findsOneWidget);
  });

  testWidgets('the + inside Fuel offers only the fuel entries', (t) async {
    phone(t);
    final srv = FakeServer()..perms = Map.of(_all);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await t.ensureVisible(find.byKey(const Key('three-fuel')));
    await t.tap(find.byKey(const Key('three-fuel')));
    await settle(t, 900);
    await t.tap(find.byKey(const Key('tab-plus')));
    await settle(t, 900);
    expect(find.byKey(const Key('plus-Diesel Issue')), findsOneWidget);
    expect(find.byKey(const Key('plus-Log Book entry')), findsNothing);
    expect(find.byKey(const Key('plus-Breakdown')), findsNothing);
  });

  testWidgets('each by his own access: no page of Maintenance – no Maintenance option; Diesel Transfer not given – not inside Fuel', (t) async {
    phone(t);
    final srv = FakeServer();      // Diesel Issue Edit, Inward View, Transfer None, Log Book View – nothing of Maintenance
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('three-fuel')), findsOneWidget);
    expect(find.byKey(const Key('three-log')), findsOneWidget);
    expect(find.byKey(const Key('three-maint')), findsNothing, reason: 'no page of Maintenance is his');
    await t.ensureVisible(find.byKey(const Key('three-fuel')));
    await t.tap(find.byKey(const Key('three-fuel')));
    await settle(t, 900);
    expect(find.byKey(const Key('work-issue')), findsOneWidget);
    expect(find.byKey(const Key('work-inward')), findsOneWidget);
    expect(find.byKey(const Key('work-transfer')), findsNothing, reason: 'Diesel Transfer is not given to him');
  });

  // the pictures of the build (screens/<branch>): the three options, and inside each of them
  testWidgets('pictures: the three options, Fuel, Logbook, Maintenance', (t) async {
    await t.runAsync(loadFonts);
    phone(t);
    final srv = FakeServer()..perms = Map.of(_all);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await pics(t);
    await settle(t, 600);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/three_0_options.png'));
    for (final (i, k) in ['fuel', 'log', 'maint'].indexed) {
      await t.ensureVisible(find.byKey(Key('three-$k')));
      await t.tap(find.byKey(Key('three-$k')));
      await net(t);
      await pics(t);
      await settle(t, 600);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/three_${i + 1}_$k.png'));
      await t.tap(find.byKey(const Key('three-back')));
      await settle(t, 900);
    }
  }, tags: ['golden']);
}
