// (3.236.0 – his words of 17-12-2026: "ekhada employee leave apply krayla gela ani workflow setch nahi tya site cha tr tyala apply ch krta ale nahi
// pahije direct message screen la disel he set nahi ahe HR la contact kra … app opening slow aahe … leave madhe gelo app madhe lagech apply button yet
// nahi … HR modual adkt aahe fast kam krtana")
//   1. leave not set up on his site (rcl-hr lib/wfroute.js – myLeave `ask`): the words on the page; Apply shows them – no form;
//   2. Apply at once on what was read before; the form takes the live balance when it comes;
//   3. "Set a day right" not set up (myMonth `reg.flow`): the words, no Send; a refusal of the server (code 'noflow') puts them in place of Send;
//   4. an HR-only site opens at once from what the phone kept; the Portal says he is signed out → the sign-in; no network → it stays open;
//   5. HR's sign-in is kept for the next opening (no new ticket) and forgotten at sign-out.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/hr_cache.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart';
import 'package:rcl_mobile/screens/leave.dart';
import 'package:rcl_mobile/ui/no_flow.dart';

import 'fake_server.dart';

Future<void> settle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

const words = {
  'en': 'Leave is not set up for your site yet – nobody is there to approve it. Contact the HR office.',
  'mr': 'रजा तुमच्या site साठी अजून set केलेली नाही – approve करणारे कोणी नाही. HR office शी संपर्क करा.',
  'hi': 'छुट्टी आपकी site के लिए अभी set नहीं है – approve करने वाला कोई नहीं है। HR office से संपर्क करें।',
};

Map<String, dynamic> leave({Object? available = 1, Map? ask}) => {
      'ok': true, 'today': '2026-10-14', 'paper': true, 'book': false, 'policy': null, 'balance': 6, 'paid': 6, 'comp': 0, 'booked': 2, 'pending': 3, 'available': available,
      'month': {'credit': 1, 'added': 0, 'used': 0}, 'ledger': const [], 'requests': const [], if (ask != null) 'ask': ask,
    };

String textOf(WidgetTester t, String key) => '${(t.widget(find.byKey(Key(key))) as dynamic).data}';

void main() {
  test('the words: the server\'s in his language; a server of before – the app\'s own', () {
    expect(isNoFlow({'ok': false}), true);
    expect(isNoFlow({'ok': true}), false);
    expect(isNoFlow(null), false, reason: 'an HR server of before says nothing: as before');
    expect(noFlowText(words), contains('Contact the HR office'));
    expect(noFlowText(null), contains('contact HR'));
    expect(isNoFlowError(ApiError('x', code: 'noflow')), true);
  });

  testWidgets('leave not set up on his site: the words on the page, Apply shows them – no form', (t) async {
    await t.pumpWidget(MaterialApp(home: LeaveScreen(ask: (b) async => leave(ask: {'ok': false, 'words': words}))));
    await settle(t, 1500);
    expect(find.byKey(const Key('leave-noflow')), findsOneWidget);
    await t.tap(find.byKey(const Key('leave-new')));
    await settle(t, 900);
    expect(find.byKey(const Key('noflow-sheet')), findsOneWidget, reason: 'Apply: the words, at once');
    expect(find.byKey(const Key('leave-ask-page')), findsNothing, reason: 'no form that cannot be sent');
  });

  testWidgets('Apply at once on what was read before; the form takes the live balance when it comes', (t) async {
    HrCache.who = 'asha@rcl.test|RCL|S1';
    HrCache.putMem('myLeave', leave(available: 1));
    addTearDown(() => HrCache.who = '');
    final live = Completer<Map<String, dynamic>>();
    await t.pumpWidget(MaterialApp(home: LeaveScreen(ask: (b) => '${b['action']}' == 'myLeave' ? live.future : Future.value(<String, dynamic>{'ok': true}))));
    await settle(t, 600);
    expect(live.isCompleted, false, reason: 'the server has not answered yet');
    await t.tap(find.byKey(const Key('leave-new')));
    await settle(t, 900);
    expect(find.byKey(const Key('leave-ask-page')), findsOneWidget, reason: 'Apply opens the form at once – before the server answered');
    expect(textOf(t, 'la-after'), '0 days');
    live.complete(leave(available: 4));
    await settle(t, 900);
    expect(textOf(t, 'la-after'), '3 days', reason: 'the live balance when it comes');
  });

  Future<void> regForm(WidgetTester t, bool flow) async {
    Future<Map<String, dynamic>> ask(Map<String, dynamic> b) async {
      if ('${b['action']}' == 'myMonth') return {'ok': true, 'all': const [], 'reg': {'closed': false, 'count': 0, 'limit': null, 'flow': flow ? {'ok': true} : {'ok': false, 'words': words}}};
      if ('${b['action']}' == 'regAsk') throw ApiError(words['en']!, status: 409, code: 'noflow', data: {'code': 'noflow', 'words': words});
      return {'ok': true};
    }

    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(key: const Key('open'), onPressed: () => askRegularize(c, ask, '2026-10-12', code: 'A'), child: const Text('open')))));
    await t.tap(find.byKey(const Key('open')));
    await settle(t, 1200);
  }

  testWidgets('"Set a day right" not set up: the words, no Send', (t) async {
    await regForm(t, false);
    expect(find.byKey(const Key('reg-noflow')), findsOneWidget);
    expect(find.byKey(const Key('reg-send')), findsNothing);
  });

  testWidgets('"Set a day right": the server refuses it at Send (not set up meanwhile) – the words in place of Send', (t) async {
    await regForm(t, true);
    expect(find.byKey(const Key('reg-send')), findsOneWidget);
    await t.enterText(find.byKey(const Key('reg-why')), 'Punch was missed');
    await t.ensureVisible(find.byKey(const Key('reg-send')));
    await t.tap(find.byKey(const Key('reg-send')));
    await settle(t, 900);
    expect(find.byKey(const Key('reg-noflow')), findsOneWidget);
    expect(find.byKey(const Key('reg-send')), findsNothing);
  });

  group('an HR-only site opens at once; HR\'s sign-in kept', () {
    Session sessionOn(FakeServer srv, MemoryKeep keep) => Session(Api(portalUrl: 'https://erp.test/portal', keep: keep, client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);

    testWidgets('opened again: from what the phone kept – no network still opens; signed out at the Portal → the sign-in', (t) async {
      final srv = FakeServer()
        ..hrSite = true
        ..hrKey = 'hrme'
        ..hrOnlyUser = true;
      final keep = MemoryKeep();
      await t.runAsync(() async {
        await keep.write(Session.kCompany, 'RCL');
        final s = sessionOn(srv, keep);
        await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
        expect(s.stage, Stage.ready);
        expect(keep.data[Session.kHrSnap], isNotNull, reason: 'its sites kept for the next opening');
        // the next opening with no network to the Portal: it opens (before: the waiting screen)
        srv.portalDown = true;
        final s2 = sessionOn(srv, keep);
        await s2.start();
        expect(s2.stage, Stage.ready);
        expect(s2.site?.code, 'S1');
        expect(s2.hrOnly, true);
        // the Portal ended his sign-in: the opening from what was kept goes to the sign-in, and nothing stays kept
        srv
          ..portalDown = false
          ..portalSignedIn = false;
        final s3 = sessionOn(srv, keep);
        await s3.start();
        expect(s3.stage, Stage.signedOut);
        expect(keep.data[Session.kHrSnap], isNull);
      });
    });

    testWidgets('HR\'s sign-in kept: the next opening asks no new ticket; sign-out forgets it', (t) async {
      final srv = FakeServer()
        ..hrSite = true
        ..hrKey = 'hrme'
        ..hrOnlyUser = true;
      final keep = MemoryKeep();
      await t.runAsync(() async {
        await keep.write(Session.kCompany, 'RCL');
        final s = sessionOn(srv, keep);
        await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
        await s.api.hr('S1', 'https://erp.test/hr', 'hrme', {'action': 'myLeave'});
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final sso = srv.hrSent.where((x) => x['fn'] == 'sso').length;
        expect(sso, 1);
        expect(keep.data[Api.kHrCookie], contains('rcl_hr='));
        final s2 = sessionOn(srv, keep);
        await s2.start();
        await s2.api.hr('S1', 'https://erp.test/hr', 'hrme', {'action': 'myLeave'});
        expect(srv.hrSent.where((x) => x['fn'] == 'sso').length, sso, reason: 'opened again within minutes: HR\'s sign-in of before – no new ticket');
        await s2.signOut();
        expect(keep.data[Api.kHrCookie], isNull, reason: 'signed out: forgotten on the phone');
        await s2.signIn('sujit@rcl.test', 'Nashik#Road848!');
        await s2.api.hr('S1', 'https://erp.test/hr', 'hrme', {'action': 'myLeave'});
        expect(srv.hrSent.where((x) => x['fn'] == 'sso').length, sso + 1, reason: 'and in memory: a new sign-in made');
      });
    });
  });
}
