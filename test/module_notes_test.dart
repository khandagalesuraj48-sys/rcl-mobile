// (3.277.0, 02-01-2027 – his words: "approvals messges ani baki gkati hr che mechanical madhe disatat … ek modual madhle gkati dusre modual madhe nko") each module shows only ITS notifications: the pop-up cards, the list, the counts,
// "Waiting for you", Mark all read and Clear; the app's own in every one; the site home (no module chosen) every module's. Made-up people.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/notes.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'fake_attend.dart';
import 'fake_server.dart';
import 'package:rcl_mobile/core/module_here.dart';
import 'package:rcl_mobile/screens/notes_screens.dart';
import 'package:rcl_mobile/screens/store.dart' show StoreScreen;
import 'royal_look_test.dart' show note;
import 'screens_test.dart' show loadFonts, net;

void main() {
  setUpAll(loadFonts);
  Finder k(String x) => find.byKey(Key(x), skipOffstage: false);
  List<Map<String, dynamic>> four() => [
        note('1', 'wf_regularize', 'Regularization request', 'Vikas Kadam, 13 October.', p: 'approvals', rid: '91', wait: true),
        note('2', 'req_leave', 'Leave approved', 'Your leave is approved.', p: 'requests', rid: '4'),
        note('3', 'approval_waiting', 'Verification – Diesel Issue', 'MH12 AB 1234, 40 L', p: 'approvals', rid: '5', wait: true, mod: 'mechanical'),
        note('4', 'po', 'PO 9 approved', 'Cement', mod: 'store'),
        note('5', 'update', 'A new version is there', 'Update the app', mod: 'app'),
      ];

  Future<(Session, FakeServer)> open(WidgetTester t, String mod, {bool old = false}) async {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = const Size(824, 1736);
    addTearDown(t.view.reset);
    addTearDown(Notes.i.reset);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrV198 = true
      ..noteOld = old
      ..notes = four();
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() async {
      await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
      await s.chooseSite('S1');
    });
    await s.api.keep.write(kNoteSetupDone, '1');
    s.pickModule(mod);
    await t.pumpWidget(RclApp(session: s));
    for (var i = 0; i < 6; i++) {
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
    return (s, srv);
  }

  Future<Set<String>> cards(WidgetTester t) async {
    final seen = <String>{};
    for (var i = 0; i < 6 && k('pop-card').evaluate().isNotEmpty; i++) {
      for (final x in ['Vikas Kadam', 'Leave approved', 'Verification – Diesel Issue', 'PO 9 approved', 'A new version is there', 'Regularization request']) {
        if (find.textContaining(x).hitTestable().evaluate().isNotEmpty) seen.add(x);
      }
      if (k('pop-close').evaluate().isNotEmpty) break;
      await t.drag(k('pop-card'), const Offset(-260, 0));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    }
    return seen;
  }

  Future<void> shut(WidgetTester t) async {
    for (var i = 0; i < 4 && k('pop-card').evaluate().isNotEmpty; i++) {
      await t.binding.handlePopRoute();
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
  }

  List<String> listed() => [for (final i in ['1', '2', '3', '4', '5']) if (k('note-$i').evaluate().isNotEmpty || k('note-swipe-$i').evaluate().isNotEmpty) i];

  Future<void> centre(WidgetTester t) async {
    Navigator.of(t.element(find.byType(Scaffold).last)).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen())).ignore();
    await net(t);
    await t.pump(const Duration(seconds: 1));
  }

  for (final old in [false, true]) {
    testWidgets('Vehicle open${old ? ' (a Portal of before)' : ''}: no card, no count, no row of HR or the Store', (t) async {
      final (_, srv) = await open(t, 'mechanical', old: old);
      expect(ModuleHere.now, 'mechanical');
      Notes.i.changed.value++; // one comes in
      for (var i = 0; i < 5; i++) {
        await net(t);
        await t.pump(const Duration(seconds: 1));
      }
      final c = await cards(t);
      expect(c, isNotEmpty);
      expect(c.difference({'Verification – Diesel Issue', 'A new version is there'}), isEmpty);
      expect(srv.noteSent.where((x) => x['filter'] == 'unread').last['skip'], containsAll(['hr', 'store']));
      await shut(t);
      if (!old) expect([Notes.i.pending, Notes.i.counts['pending']], [1, 2], reason: 'his work here; all of it');
      expect(k('note-wait-1'), findsNothing);
      await centre(t);
      expect(listed(), ['3', '5']);
      await t.tap(k('notes-find'));
      await t.pump(const Duration(milliseconds: 400));
      expect(k('notes-mod'), findsNothing);
      if (!old) {
        await t.runAsync(() async {
          await Notes.i.act('readAll');
          await Notes.i.act('clearAll');
        });
        expect([for (final n in srv.notes!) if (n['cleared_at'] == null) n['id']], ['1', '2', '4'], reason: 'the other modules\' stay');
        expect([for (final n in srv.notes!) if (n['read_at'] == null) n['id']], ['1', '2', '4']);
      }
    });
  }

  testWidgets('HR open: only HR\'s and the app\'s; Vehicle chosen after it: Vehicle\'s own come then – nothing is lost', (t) async {
    final (s, _) = await open(t, 'hr');
    expect(ModuleHere.now, 'hr');
    expect((await cards(t)).intersection({'Verification – Diesel Issue', 'PO 9 approved'}), isEmpty);
    await shut(t);
    expect(Notes.i.pending, 1);
    await centre(t);
    expect(listed(), ['1', '2', '5']);
    await t.binding.handlePopRoute();
    await net(t);
    s.pickModule('mechanical');
    for (var i = 0; i < 6; i++) {
      await net(t);
      await t.pump(const Duration(seconds: 1));
    }
    expect(await cards(t), contains('Verification – Diesel Issue'));
    await shut(t);
    s.pickModule(null);
    await net(t);
    expect([ModuleHere.now, Notes.i.pending], ['', 2], reason: 'the site home: every module\'s');
  });

  testWidgets('the Store opened over the pages is the open module until it is closed', (t) async {
    await open(t, 'mechanical');
    await shut(t);
    Navigator.of(t.element(find.byType(Scaffold).last)).push(MaterialPageRoute<void>(builder: (_) => const StoreScreen())).ignore();
    await net(t);
    expect([ModuleHere.now, Notes.i.shown('mechanical'), Notes.i.shown('store'), Notes.i.shown('app')], ['store', false, true, true]);
    await shut(t);
    Navigator.of(t.element(find.byType(StoreScreen))).pop();
    await net(t);
    await t.pump(const Duration(seconds: 1));
    expect(ModuleHere.now, 'mechanical');
  });
}
