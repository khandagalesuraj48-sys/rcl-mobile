// (3.251.0 – the owner's instruction of 25-12-2026, rcl-hr lib/attpolicy.js) LEAVE & ATTENDANCE POLICY in the app:
//   1. the booking calendar: it opens on the first day that can be asked for; a grey day pressed says when, in both languages, and is not chosen; From – To;
//   2. a refusal of the server ('notice') – the words, the way of an emergency; the emergency request is sent with its paper;
//   3. "Regularize a day": till when; after it no Send, the way of a late correction with proof;
//   4. what a day without an approval says; the policy in Marathi and English; a special request taken back;
//   5. an HR server of before: the two dates as before;  6. "Update available": Later, Open Play Store, Update now.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/play_update.dart';
import 'package:rcl_mobile/screens/att_policy.dart';
import 'package:rcl_mobile/screens/attach_box.dart' show pickAttFiles;
import 'package:rcl_mobile/screens/attend_reqs.dart';
import 'package:rcl_mobile/screens/leave.dart';
import 'package:rcl_mobile/screens/play_rows.dart';
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'screens_test.dart' show loadFonts, pics;

Future<void> settle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

const words = {
  'mr': 'रजेचा अर्ज किमान ५ दिवस अगोदर करणे आवश्यक आहे. तुम्ही 01-01-2027 पासूनची रजा निवडू शकता.',
  'en': 'Leave must be applied for at least 5 days in advance. You can select leave from 01-01-2027 onward.',
};

Map<String, dynamic> leave({bool rule = true, List special = const []}) => {
      'ok': true, 'today': '2026-12-26', 'paper': true, 'book': false, 'policy': null, 'balance': 0, 'paid': 0, 'comp': 0, 'booked': 0, 'pending': 0, 'available': 0,
      'month': {'credit': 0, 'added': 0, 'used': 0}, 'ledger': const [], 'requests': const [], 'ask': {'ok': true}, 'special': special,
      'notice': rule ? {'days': 5, 'today': '2026-12-26', 'earliest': '2027-01-01', 'renew_at': 0, 'words': words} : null,
    };

void main() {
  final sent = <Map<String, dynamic>>[];
  final uploads = <String>[];
  setUp(() {
    sent.clear();
    uploads.clear();
    leaveUploadForTest = (url, bytes, type) async => uploads.add(url);
    pickAttFiles = (how, room) async => [(name: 'note.pdf', bytes: Uint8List.fromList('%PDF-1.4 a note'.codeUnits))];
  });
  tearDown(() => leaveUploadForTest = null);

  Future<void> paper(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('lp-add')));
    await t.tap(find.byKey(const Key('lp-add')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('att-pdf')));
    await settle(t, 600);
  }

  Future<void> press(WidgetTester t, String key) async {
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 100);
    await t.tap(find.byKey(Key(key)));
    await settle(t, 500);
  }

  testWidgets('the calendar: opens on the first free day; a grey day says when; From – To is sent', (t) async {
    await t.pumpWidget(MaterialApp(home: LeaveScreen(ask: (b) async {
      sent.add(b);
      return switch ('${b['action']}') { 'myLeavePaperUrl' => {'ok': true, 'path': 'leave/x.pdf', 'url': 'https://files.test/up'}, _ => leave() };
    })));
    await settle(t, 1500);
    // (3.258.0) the rule is said first, on opening Leave
    expect(find.byKey(const Key('lr-box')), findsOneWidget);
    await press(t, 'lr-ok');
    await press(t, 'leave-new');
    expect(find.byKey(const Key('leave-cal')), findsOneWidget);
    expect(find.byKey(const Key('leave-from')), findsNothing, reason: 'no date box that would offer a blocked day');
    expect(find.text('January 2027'), findsOneWidget);
    expect(find.text('Earliest available leave date: 01-01-2027'), findsOneWidget);
    await press(t, 'lcal-prev');
    await press(t, 'lcal-2026-12-31');
    expect(find.text(words['mr']!), findsOneWidget);
    expect(find.text(words['en']!), findsOneWidget);
    expect(find.text('Press the first day, then the last day.'), findsOneWidget, reason: 'the grey day is not chosen');
    expect(find.byKey(const Key('leave-emergency')), findsOneWidget);
    await press(t, 'leave-send');
    expect(sent.where((b) => b['action'] == 'leaveAsk'), isEmpty, reason: 'nothing chosen: nothing sent');
    await press(t, 'lcal-next');
    await press(t, 'lcal-2027-01-01');
    await press(t, 'lcal-2027-01-03');
    expect(find.textContaining('01-01-2027 – 03-01-2027'), findsOneWidget);
    expect(find.byKey(const Key('leave-said')), findsNothing);
    await t.enterText(find.byKey(const Key('leave-why')), 'Family');
    await paper(t);
    await press(t, 'leave-send');
    await settle(t, 1200);
    final ask = sent.lastWhere((b) => b['action'] == 'leaveAsk');
    expect([ask['from'], ask['to'], ask['part']], ['2027-01-01', '2027-01-03', 'full']);
    await settle(t, 3500);
  });

  testWidgets('the server refuses the days (its midnight passed): the words in both languages', (t) async {
    await t.pumpWidget(MaterialApp(home: LeaveAskScreen(today: '2026-12-26', notice: leave()['notice'], ask: (b) async => throw ApiError('late', status: 409, code: 'notice', data: {'words': words}))));
    await settle(t, 600);
    await press(t, 'lcal-2027-01-01');
    await t.enterText(find.byKey(const Key('leave-why')), 'Family');
    await press(t, 'leave-send');
    expect(find.byKey(const Key('leave-said')), findsOneWidget);
    expect(find.text(words['mr']!), findsOneWidget);
  });

  testWidgets('no such rule (OFF, an HR server of before): the two dates as before', (t) async {
    await t.pumpWidget(MaterialApp(home: LeaveAskScreen(today: '2026-12-26', ask: (b) async => leave(rule: false))));
    await settle(t, 600);
    expect(find.byKey(const Key('leave-cal')), findsNothing);
    expect(find.byKey(const Key('leave-from')), findsOneWidget);
    expect(find.byKey(const Key('leave-emergency')), findsNothing);
  });

  testWidgets('an emergency: the cause and the reason are needed; sent with its paper', (t) async {
    await t.pumpWidget(MaterialApp(home: SpecialAskScreen(kind: 'leave', today: '2026-12-26', ask: (b) async {
      sent.add(b);
      return b['action'] == 'mySpecialFileUrl' ? {'ok': true, 'path': 'special/x.pdf', 'url': 'https://files.test/sp'} : {'ok': true, 'special': const []};
    })));
    await settle(t, 600);
    await press(t, 'sp-send');
    expect(find.byKey(const Key('sp-err')), findsOneWidget);
    expect(sent, isEmpty);
    await press(t, 'sp-c-medical');
    await t.enterText(find.byKey(const Key('sp-why')), 'Fever since the night');
    await paper(t);
    await press(t, 'sp-send');
    await settle(t, 600);
    final x = sent.lastWhere((b) => b['action'] == 'mySpecialAsk');
    expect([x['kind'], x['cause'], x['from'], x['to'], x['part'], (x['files'] as List).length], ['leave', 'medical', '2026-12-26', '2026-12-26', 'full', 1]);
    expect(uploads, ['https://files.test/sp']);
  });

  testWidgets('a late correction: not without the times and the proof', (t) async {
    await t.pumpWidget(MaterialApp(home: SpecialAskScreen(kind: 'day', today: '2026-12-28', day: '2026-12-26', ask: (b) async {
      sent.add(b);
      return {'ok': true};
    })));
    await settle(t, 600);
    await press(t, 'sp-c-technical');
    await t.enterText(find.byKey(const Key('sp-why')), 'The phone was broken');
    await press(t, 'sp-send');
    expect(find.textContaining('Give the IN time'), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('Regularize: till when; after it no Send – a late correction with proof', (t) async {
    Map<String, dynamic> month(bool open) => {'ok': true, 'reg': {'closed': false, 'count': 0, 'flow': {'ok': true}}, 'all': [{'day': '2026-12-26', 'code': 'A', 'in': '', 'out': '', 'reg_until': '27-12-2026 06:00 PM', 'reg_open': open}]};
    await t.pumpWidget(MaterialApp(home: RegAskScreen(key: const Key('a'), day: '2026-12-26', known: true, ask: (b) async => month(true))));
    await settle(t, 600);
    expect(find.byKey(const Key('reg-until')), findsOneWidget);
    expect(find.byKey(const Key('reg-send')), findsOneWidget);
    await t.pumpWidget(MaterialApp(home: RegAskScreen(key: const Key('b'), day: '2026-12-26', known: true, ask: (b) async => month(false))));
    await settle(t, 600);
    expect(find.byKey(const Key('reg-ended')), findsOneWidget);
    expect(find.byKey(const Key('reg-special')), findsOneWidget);
    expect(find.byKey(const Key('reg-send')), findsNothing);
  });

  testWidgets('a day without an approval; the policy in both languages; a special request taken back', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: uaNote({'state': 'recorded', 'actual': 1, 'recorded': 2}))));
    expect(find.text('Unauthorised Absence – Actual 1, Recorded 2'), findsOneWidget);
    expect(uaNote(null), isNull);
    await t.pumpWidget(MaterialApp(home: AttPolicyScreen(ask: (b) async => {'ok': true, 'policy': [{'key': 'daily', 'from': '', 'title': {'mr': 'रोज हजेरी तपासा', 'en': 'Check your attendance daily'}, 'lines': {'mr': ['रोज तपासा.'], 'en': ['Check it every day.']}}]})));
    await settle(t, 600);
    expect(find.text('रोज तपासा.'), findsOneWidget);
    expect(find.text('Check it every day.'), findsOneWidget);
    await t.pumpWidget(MaterialApp(home: LeaveScreen(ask: (b) async {
      sent.add(b);
      return leave(special: [{'id': 5, 'kind': 'leave', 'from': '2026-12-26', 'to': '2026-12-26', 'status': 'pending', 'reason': 'Fever', 'files': const []}]);
    })));
    await settle(t, 1500);
    await press(t, 'lr-ok');
    expect(find.byKey(const Key('sp-5')), findsOneWidget);
    expect(find.text('Pending – not approved'), findsOneWidget);
    await press(t, 'sp-back-5');
    await t.tap(find.widgetWithText(FilledButton, 'Take back'));
    await settle(t, 900);
    expect(sent.any((b) => b['action'] == 'mySpecialCancel' && b['id'] == 5), true);
  });

  testWidgets('"Update available": Later, Open Play Store, Update now – closed by a touch outside', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    for (final (key, want) in [('play-later', PlayPick.later), ('play-store', PlayPick.store), ('play-now', PlayPick.now)]) {
      final f = showUpdateThere(ctx);
      await settle(t, 500);
      await t.tap(find.byKey(Key(key)));
      await settle(t, 500);
      expect(await f, want);
    }
    final f = showUpdateThere(ctx);
    await settle(t, 500);
    await t.tapAt(const Offset(5, 5));
    await settle(t, 500);
    expect(await f, isNull);
  });

  testWidgets('pictures: the calendar with a grey day pressed, the emergency form, the policy', (t) async {
    t.view.physicalSize = const Size(390 * 2, 900 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await loadFonts();
    Future<void> shot(Widget w, String name, [Future<void> Function()? then]) async {
      await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, home: HrLook(key: Key(name), child: w)));
      await settle(t, 900);
      if (then != null) await then();
      await pics(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s251_$name.png'));
    }

    await shot(LeaveAskScreen(today: '2026-12-26', notice: leave()['notice'], paper: true, ask: (b) async => leave()), 'calendar', () async {
      await press(t, 'lcal-prev');
      await press(t, 'lcal-2026-12-31');
    });
    await shot(SpecialAskScreen(kind: 'leave', today: '2026-12-26', ask: (b) async => {'ok': true}), 'emergency');
    await shot(AttPolicyScreen(ask: (b) async => {'ok': true, 'policy': [for (final k in ['daily', 'leave']) {'key': k, 'from': k == 'leave' ? '2026-12-26' : '', 'title': {'mr': 'रजेचा अर्ज', 'en': 'Applying for leave'}, 'lines': {'mr': [words['mr']], 'en': [words['en']]}}]}), 'policy');
  }, tags: ['golden']);

  test('the box before Google\'s sheet: Later is quiet for the day; the store is opened; now = the download', () async {
    final play = _Play();
    resetPlayUpdate();
    addTearDown(resetPlayUpdate);
    PlayKit.kit = play;
    onPlay = () => true;
    PlayPick? say = PlayPick.later;
    var asked = 0;
    playAsk = () async {
      asked++;
      return say;
    };
    final t0 = DateTime(2026, 12, 26, 9);
    await playWatch(now: t0);
    await playWatch(now: t0.add(const Duration(hours: 2)));
    expect([asked, play.calls.contains('fetch')], [1, false]);
    say = PlayPick.store;
    await playWatch(now: t0.add(const Duration(hours: 21)));
    expect([asked, play.calls.last], [2, 'store']);
    say = PlayPick.now;
    await playWatch(now: t0.add(const Duration(hours: 42)));
    expect([asked, play.calls.contains('fetch')], [3, true]);
  });
}

class _Play extends PlayKit {
  final calls = <String>[];
  @override
  Future<PlayHas> look() async => PlayHas.there;
  @override
  Future<bool> fetch() async {
    calls.add('fetch');
    return false;
  }

  @override
  Future<bool> openStore() async {
    calls.add('store');
    return true;
  }
}
