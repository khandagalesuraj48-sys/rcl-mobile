/* (3.215.0, 14-12-2026) LION ASK – THE PORTAL'S ONE DOOR in the app: Api.askOn / Api.askStream (GET / POST <portal>/api/ask – the Portal's
 * sign-in only; lines of JSON read as they come; askoff = the assistant as before), Mechanical's assistant (AiChat) through the door when it
 * is on (no line of where the answer came from; its own four look-ups – prepare an entry, the memory notes – run here with the door's steps
 * before them; askoff → the way of before at once), and HR's Ask Lion screen (LionAskScreen). Made-up data. */
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rcl_mobile/core/ai_chat.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/assistant.dart';
import 'package:rcl_mobile/screens/lion_ask.dart';

typedef Line = Map<String, dynamic>;

http.StreamedResponse ndjson(List<Line> lines) =>
    http.StreamedResponse(Stream.value(utf8.encode(lines.map(jsonEncode).join('\n'))), 200, headers: {'content-type': 'application/x-ndjson; charset=utf-8'});

Future<Api> apiOf(http.Client c, {bool signedIn = true}) async {
  final k = MemoryKeep();
  if (signedIn) await k.write(Api.kCookie, 'rcl_portal=abc');
  final a = Api(portalUrl: 'https://erp.test/portal', keep: k, client: c);
  await a.load();
  return a;
}

void main() {
  group('Api – the one door', () {
    test('askOn: GET <portal>/api/ask with the Portal\'s sign-in → on; not signed in to the Portal → off without asking', () async {
      final seen = <http.BaseRequest>[];
      final c = MockClient((r) async {
        seen.add(r);
        return http.Response(jsonEncode({'ok': true, 'on': true}), 200);
      });
      expect(await (await apiOf(c)).askOn(), true);
      expect([seen.single.method, seen.single.url.toString(), seen.single.headers['Cookie'], seen.single.headers['X-RCL']], ['GET', 'https://erp.test/portal/api/ask', 'rcl_portal=abc', '1']);
      expect(await (await apiOf(c, signedIn: false)).askOn(), false);
      expect(seen.length, 1, reason: 'not signed in: not asked');
      final off = MockClient((r) async => http.Response(jsonEncode({'ok': true, 'on': false}), 200));
      expect(await (await apiOf(off)).askOn(), false);
      final gone = MockClient((r) async => http.Response('{"error":"not found"}', 404));
      expect(await (await apiOf(gone)).askOn(), false, reason: 'a Portal of before: off');
    });

    test('askStream: each line to onLine as it comes, the last one back; 409 askoff → ApiError askoff; a refusal in the Portal\'s words', () async {
      Map<String, dynamic>? body;
      final c = MockClient.streaming((r, s) async {
        body = jsonDecode(await s.bytesToString()) as Map<String, dynamic>;
        return ndjson([
          {'t': 'd', 'x': 'One '},
          {'t': 'clear'},
          {'t': 'look'},
          {'t': 'd', 'x': 'Two.'},
          {'t': 'end', 'parts': [{'text': 'Two.'}], 'turns': []},
          {'t': 'd', 'x': 'after the end'},
        ]);
      });
      final got = <Line>[];
      final end = await (await apiOf(c)).askStream({'contents': const [], 'context': const {'platform': 'app'}, 'client': const <String>[]}, got.add);
      expect(body!['stream'], true);
      expect(got.map((l) => l['t']).toList(), ['d', 'clear', 'look', 'd', 'end'], reason: 'nothing after the last line');
      expect(end!['parts'], [{'text': 'Two.'}]);
      final off = MockClient.streaming((r, s) async =>
          http.StreamedResponse(Stream.value(utf8.encode(jsonEncode({'error': 'Lion Ask is not switched on for you yet.', 'code': 'askoff'}))), 409, headers: {'content-type': 'application/json'}));
      await expectLater((await apiOf(off)).askStream({}, (_) {}), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'askoff')));
      final busy = MockClient.streaming((r, s) async =>
          http.StreamedResponse(Stream.value(utf8.encode(jsonEncode({'error': 'Lion has answered many questions this month.', 'code': 'month'}))), 429, headers: {'content-type': 'application/json'}));
      await expectLater((await apiOf(busy)).askStream({}, (_) {}), throwsA(isA<ApiError>().having((e) => e.message, 'words', 'Lion has answered many questions this month.')));
      await expectLater((await apiOf(c, signedIn: false)).askStream({}, (_) {}), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'askoff')));
    });
  });

  group('AiChat – through the one door', () {
    final calls = <List<Object?>>[];
    Future<dynamic> call(String fn, List<dynamic> args, {bool save = false}) async {
      calls.add([fn, ...args]);
      if (fn == 'getAiReply') return {'parts': [{'text': 'In one piece.'}]};
      if (fn == 'aiLookup') {
        final x = args.first as Map, a = x['args'] as Map? ?? const {};
        if (x['name'] == 'remember') return {'remembered': true, 'id': 9, 'note': '${a['note']}'};
      }
      return <String, dynamic>{};
    }

    AiChat chat(Future<Map<String, dynamic>?> Function(Map<String, dynamic> b, void Function(Line l) on) door, {bool aiOn = false}) {
      final c = AiChat(
        Assistant(call: call, today: '2026-12-14', master: const [], canEdit: (_) => false, helpLang: 'en', now: () => DateTime(2026, 12, 14, 9, 30)),
        aiOn: aiOn,
        admin: true,
      );
      c
        ..doorState = (() async => true)
        ..doorAsk = door
        ..doorContext = () => {'platform': 'app', 'module': 'mechanical', 'page': 'dash', 'site': 'S1'};
      return c;
    }

    test('on for him: the greeting without ⚡; the words as they come; the answer with no line of where it came from; the screen goes with it; the Mechanical service not asked', () async {
      calls.clear();
      Map<String, dynamic>? sent;
      final c = chat((b, on) async {
        sent = b;
        on({'t': 'd', 'x': 'Let me '});
        on({'t': 'clear'});
        on({'t': 'look'});
        expect(c0.msgs.last.text, 'Looking up…');
        on({'t': 'd', 'x': 'Your leave: **3 days** left.'});
        final e = {'t': 'end', 'parts': [{'text': 'Your leave: **3 days** left.'}], 'turns': []};
        on(e);
        return e;
      });
      c0 = c;
      c.reset();
      await c.doorCheck();
      expect(c.doorOn, true);
      expect(c.msgs.single.text, startsWith('Ask me anything about the ERP'), reason: 'no ⚡ words with the door');
      await c.ask('how many leave days do I have', onlyAi: true);
      expect(c.msgs.last.kind, AiKind.bot);
      expect(c.msgs.last.text, 'Your leave: **3 days** left.');
      expect(c.msgs.where((m) => m.kind == AiKind.src), isEmpty, reason: 'nothing of the service behind Lion is shown');
      expect((sent!['context'] as Map)['module'], 'mechanical');
      expect(sent!['client'], kAiClient);
      expect((sent!['contents'] as List).last, {'role': 'user', 'parts': [{'text': 'how many leave days do I have'}]});
      expect(calls.where((x) => x[0] == 'getAiReply'), isEmpty);
    });

    test('a turn handed back for one of its own four (remember): the door\'s steps before it are kept, it runs here, the door is asked again with all of it', () async {
      calls.clear();
      final bodies = <List>[];
      final c = chat((b, on) async {
        bodies.add(List.of(b['contents'] as List));
        if (bodies.length == 1) {
          return {
            't': 'end',
            'parts': [{'functionCall': {'name': 'remember', 'args': {'note': 'He wants short answers.'}}}],
            'turns': [
              {'role': 'model', 'parts': [{'functionCall': {'name': 'hr_my_leave', 'args': {}}}]},
              {'role': 'user', 'parts': [{'functionResponse': {'name': 'hr_my_leave', 'response': {'paid': 3}}}]},
            ],
          };
        }
        return {'t': 'end', 'parts': [{'text': 'Kept. You have 3 days.'}], 'turns': []};
      });
      await c.doorCheck();
      await c.ask('remember I want short answers; my leave?', onlyAi: true);
      expect(bodies.length, 2);
      final second = bodies[1];
      expect((second[1] as Map)['parts'], [{'functionCall': {'name': 'hr_my_leave', 'args': {}}}], reason: 'the door\'s own steps, in order');
      expect(((second[3] as Map)['parts'] as List).single, {'functionCall': {'name': 'remember', 'args': {'note': 'He wants short answers.'}}});
      expect((((second[4] as Map)['parts'] as List).single as Map)['functionResponse']['name'], 'remember');
      expect(calls.where((x) => x[0] == 'aiLookup').length, 1, reason: 'remember runs here (Mechanical\'s memory)');
      expect(c.msgs.where((m) => m.kind == AiKind.bot).last.text, 'Kept. You have 3 days.');
    });

    test('askoff: the way of before at once (the Mechanical service, in one piece); the door is off for the rest', () async {
      calls.clear();
      final c = chat((b, on) async => throw ApiError('Lion Ask is not switched on for you yet.', status: 409, code: 'askoff'), aiOn: true);
      await c.doorCheck();
      await c.ask('diesel today', onlyAi: true);
      expect(c.doorOn, false);
      expect(calls.where((x) => x[0] == 'getAiReply').length, 1);
      expect(c.msgs.where((m) => m.kind == AiKind.bot).last.text, 'In one piece.');
    });

    test('the door\'s own refusal is said as it is – nothing asked of the old service', () async {
      calls.clear();
      final c = chat((b, on) async => {'t': 'err', 'e': 'Lion has answered many questions this hour – ask again in a little while.', 'code': 'hour'}, aiOn: true);
      await c.doorCheck();
      await c.ask('a question', onlyAi: true);
      expect(calls.where((x) => x[0] == 'getAiReply'), isEmpty);
      expect(c.msgs.any((m) => m.text.contains('many questions this hour')), true);
    });
  });

  testWidgets('HR\'s Ask Lion: his question, the words as they come, the answer (a page by its name); the screen goes with it; a refusal in its words', (t) async {
    forgetLionChat();
    final sent = <Map<String, dynamic>>[];
    var refuse = false;
    final way = LionAskWay(
      key: 'me|S1',
      consent: (_) async => true,
      lang: () => 'en',
      context: () => {'platform': 'app', 'module': 'hrme', 'site': 'S1'},
      ask: (b, on) async {
        sent.add(b);
        if (refuse) throw ApiError('Lion has answered many questions this month.', code: 'month');
        on({'t': 'look'});
        on({'t': 'd', 'x': 'You have **3 days** of paid leave. '});
        on({'t': 'd', 'x': 'Ask in [[open:hr:leave|Leave]].'});
        return {'t': 'end', 'parts': [{'text': 'You have **3 days** of paid leave. Ask in [[open:hr:leave|Leave]].'}], 'turns': []};
      },
    );
    await t.pumpWidget(MaterialApp(home: LionAskScreen(way: way, page: 'home', title: 'HR Home')));
    expect(find.byKey(const Key('la-hello')), findsOneWidget);
    await t.enterText(find.byKey(const Key('la-in')), 'how many leave days do I have');
    await t.tap(find.byKey(const Key('la-send')));
    await t.pumpAndSettle();
    expect(sent.single['context'], {'platform': 'app', 'module': 'hrme', 'site': 'S1', 'page': 'home', 'page_title': 'HR Home'});
    expect(sent.single['client'], isEmpty, reason: 'nothing runs on the phone in HR');
    expect(find.textContaining('You have 3 days of paid leave. Ask in Leave.', findRichText: true), findsOneWidget);
    expect(find.textContaining('[[open', findRichText: true), findsNothing);
    refuse = true;
    await t.enterText(find.byKey(const Key('la-in')), 'and next month?');
    await t.tap(find.byKey(const Key('la-send')));
    await t.pumpAndSettle();
    expect(find.textContaining('many questions this month', findRichText: true), findsOneWidget);
    expect((sent.last['contents'] as List).length, 3, reason: 'the first question and its answer go with the second');
    await t.tap(find.byKey(const Key('la-new')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('la-hello')), findsOneWidget, reason: 'New chat');
  });
}

late AiChat c0;
