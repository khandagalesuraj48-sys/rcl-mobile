// (3.222.0) LION LIVE in the app (core/live_chan.dart) – his words: "HO APP AMDEH PN SAME … WEB WARUN KEL KI LAGECH APP MADEH REFRESH KRAYCHI
// WELCH ALI NAHI PAHIJE": a word of the Portal's channel (a save of a module at his site) reads the screen on top again by itself – the lists it
// shows, as his pull-to-refresh does; only for a module that screen asked; never its own save; not under a window, not while he types; a tab kept
// under another not; at most once in 4 s. Every request of our servers carries this app's word and is counted for the screen on top.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rcl_mobile/core/live_chan.dart';
import 'package:rcl_mobile/core/net.dart';

/// A list screen with its pull-to-refresh, a box to type in and a button that opens a window.
class _List extends StatelessWidget {
  const _List({required this.onRefresh});
  final RefreshCallback onRefresh;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          const TextField(key: Key('box')),
          TextButton(key: const Key('win'), onPressed: () => showDialog<void>(context: context, builder: (_) => const AlertDialog(content: Text('A window'))), child: const Text('Open')),
          Expanded(child: RefreshIndicator(onRefresh: onRefresh, child: ListView(children: const [ListTile(title: Text('Row'))]))),
        ]),
      );
}

void main() {
  setUp(() => LiveChan.i.reset());
  tearDown(() => LiveChan.i.reset());

  testWidgets('a save of a module the screen asked: its lists read again by themselves – never its own, another site, another module', (t) async {
    var n = 0;
    await t.pumpWidget(MaterialApp(navigatorObservers: [liveNav], home: _List(onRefresh: () async => n++)));
    LiveChan.i.siteOf = () => 'S1';
    LiveChan.i.saw('hr'); // the screen asked HR
    expect(LiveChan.i.usedBy(LiveChan.i.top), {'hr'});

    LiveChan.i.hear({'m': 'hr', 's': 'S1', 'at': 1});
    await t.pump(const Duration(milliseconds: 350));
    expect(n, 1, reason: 'HR saved at his site: read again');

    LiveChan.i.hear({'m': 'store', 's': 'S1'});
    await t.pump(const Duration(seconds: 5));
    expect(n, 1, reason: 'the Store: nothing of this screen');

    LiveChan.i.hear({'m': 'hr', 's': 'T2'});
    await t.pump(const Duration(seconds: 5));
    expect(n, 1, reason: 'another site of his: not this one');

    LiveChan.i.hear({'m': 'hr', 's': 'S1', 'f': LiveChan.id});
    await t.pump(const Duration(seconds: 5));
    expect(n, 1, reason: 'its own save: it has its answer');

    LiveChan.i.paceFree();
    LiveChan.i.hear({'m': 'hr', 's': 'S1'});
    await t.pump(const Duration(milliseconds: 350));
    expect(n, 2);
    LiveChan.i.hear({'m': 'hr', 's': 'S1'});
    await t.pump(const Duration(milliseconds: 350));
    expect(n, 2, reason: 'at most once in 4 s');
    await t.pump(const Duration(seconds: 4));
    expect(n, 3, reason: 'then read again');
  });

  testWidgets('a window over it: when it is closed; a box being typed in: when he has left it', (t) async {
    var n = 0;
    await t.pumpWidget(MaterialApp(navigatorObservers: [liveNav], home: _List(onRefresh: () async => n++)));
    LiveChan.i.saw('store');
    await t.tap(find.byKey(const Key('win')));
    await t.pumpAndSettle();
    LiveChan.i.hear({'m': 'store', 's': ''});
    await t.pump(const Duration(seconds: 5));
    expect(n, 0, reason: 'a window is on top');
    Navigator.of(t.element(find.text('A window'))).pop();
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 350));
    expect(n, 1, reason: 'closed: read now');

    await t.tap(find.byKey(const Key('box')));
    await t.pump();
    LiveChan.i.paceFree();
    LiveChan.i.hear({'m': 'store', 's': ''});
    await t.pump(const Duration(seconds: 3));
    expect(n, 1, reason: 'he types: nothing under him');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump(const Duration(seconds: 3));
    expect(n, 2, reason: 'he left the box: read');
  });

  testWidgets('a tab kept under another (IndexedStack): only the one shown reads again', (t) async {
    var a = 0, b = 0;
    await t.pumpWidget(MaterialApp(
      navigatorObservers: [liveNav],
      home: Scaffold(
        body: IndexedStack(index: 1, children: [
          RefreshIndicator(onRefresh: () async => a++, child: ListView(children: const [Text('A')])),
          RefreshIndicator(onRefresh: () async => b++, child: ListView(children: const [Text('B')])),
        ]),
      ),
    ));
    LiveChan.i.saw('mech');
    var mech = 0;
    LiveChan.i.onMech = () => mech++;
    LiveChan.i.hear({'m': 'mechanical', 's': ''});
    await t.pump(const Duration(milliseconds: 350));
    expect([a, b, mech], [0, 1, 1], reason: 'the tab shown and Mechanical\'s heartbeat');
  });

  test('every request of our servers carries the app\'s word and is counted; the app\'s own background questions are not', () async {
    String? sent;
    final c = NetClient(MockClient((rq) async {
      sent = rq.headers['X-Live-From'];
      return http.Response('{}', 200);
    }), (u) => u.host == 'hr.test' ? 'hr' : '', const Duration(seconds: 5));
    await c.get(Uri.parse('https://hr.test/api/hr'));
    expect(sent, LiveChan.id);
    expect(LiveChan.id, matches(RegExp(r'^[a-z0-9]{14}$')));
    sent = null;
    await c.get(Uri.parse('https://elsewhere.test/file'));
    expect(sent, isNull, reason: 'not our server: nothing added');
    final r = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    LiveChan.i.topIs(r);
    await LiveChan.quietly(() => c.get(Uri.parse('https://hr.test/api/hr')));
    expect(LiveChan.i.usedBy(r), isEmpty, reason: 'the heartbeat / HR\'s location: not the screen\'s');
    await c.get(Uri.parse('https://hr.test/api/hr'));
    expect(LiveChan.i.usedBy(r), {'hr'});
  });
}
