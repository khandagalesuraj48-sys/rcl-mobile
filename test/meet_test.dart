// (3.216.0) LION MEET in the app (lib/core/meet.dart): the sealing is the Portal's own (a box the Portal sealed opens here), the live
// channel's frames, and a call both ways against a pretend live channel (the Phoenix frames of Supabase Realtime) with the web's side played
// here – ring first, "Ringing" only when the other device said so, the answer, the paths, the late caller ('sync'), Decline, the end.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/meet.dart';
import 'package:rcl_mobile/core/push.dart';
import 'package:rcl_mobile/core/rtc.dart';
import 'package:rcl_mobile/screens/meet_screens.dart';

import 'fake_rtc.dart';

/// The live channel in memory: a topic's broadcast goes to every OTHER joined socket (as Supabase's with self: false).
class Hub {
  final Map<String, Set<FakeWire>> topics = {};
  int delayMs = 0;
  FakeWire connect() => FakeWire(this);
  void frame(FakeWire from, Map<String, dynamic> f) {
    final t = '${f['topic']}';
    if (f['event'] == 'phx_join') {
      topics.putIfAbsent(t, () => {}).add(from);
      from.deliver({'topic': t, 'event': 'phx_reply', 'ref': f['ref'], 'payload': {'status': 'ok', 'response': {}}});
    } else if (f['event'] == 'broadcast') {
      for (final w in (topics[t] ?? <FakeWire>{}).where((w) => w != from)) {
        w.deliver({'topic': t, 'event': 'broadcast', 'payload': f['payload']});
      }
    } else if (f['event'] == 'phx_leave') {
      topics[t]?.remove(from);
    }
  }

  /// what the Portal's server sends (REST broadcast)
  void server(String topic, Map<String, dynamic> payload) {
    for (final w in (topics['realtime:$topic'] ?? <FakeWire>{})) {
      w.deliver({'topic': 'realtime:$topic', 'event': 'broadcast', 'payload': {'type': 'broadcast', 'event': 'm', 'payload': payload}});
    }
  }
}

class FakeWire implements MeetWire {
  FakeWire(this.hub);
  final Hub hub;
  final _c = StreamController<String>();
  final sent = <Map<String, dynamic>>[];
  void deliver(Map<String, dynamic> f) => Timer(Duration(milliseconds: hub.delayMs), () => _c.add(jsonEncode(f)));
  @override
  Stream<String> get incoming => _c.stream;
  @override
  void send(String text) {
    final f = jsonDecode(text) as Map<String, dynamic>;
    sent.add(f);
    hub.frame(this, f);
  }

  @override
  Future<void> close() => _c.close();
}

/// The web's side of a call, played here: joined to the call's topic with the call's key.
class WebSide {
  WebSide(this.hub, this.topic, this.key);
  final Hub hub;
  final String topic;
  final List<int> key;
  late final FakeWire w = hub.connect();
  final got = <Map<String, dynamic>>[];
  StreamSubscription<String>? _s;
  Future<void> join() async {
    _s = w.incoming.listen((t) async {
      final f = jsonDecode(t) as Map<String, dynamic>;
      if (f['event'] == 'broadcast') {
        final m = await MeetSeal.open(key, f['payload']['payload']);
        if (m != null) got.add(m);
      }
    });
    w.send(jsonEncode({'topic': 'realtime:$topic', 'event': 'phx_join', 'ref': '1', 'join_ref': '1', 'payload': {}}));
    await settle();
  }

  Future<void> say(Map<String, dynamic> m) async {
    final box = await MeetSeal.seal(key, {'f': 'webuid', 'dev': 'w-web0000001', ...m});
    w.send(jsonEncode({'topic': 'realtime:$topic', 'event': 'broadcast', 'ref': '2', 'join_ref': '1', 'payload': {'type': 'broadcast', 'event': 'm', 'payload': box}}));
    await settle();
  }

  List<String> get kinds => [for (final m in got) '${m['t']}'];
  Future<void> close() async {
    await _s?.cancel();
  }
}

Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  final ukey = List<int>.generate(32, (i) => i + 1), ckey = List<int>.generate(32, (i) => 200 - i);
  Map<String, dynamic> bootOf() => {
        'ok': true, 'on': true, 'now': 0, 'me': {'uid': 'appuid', 'name': 'App Person', 'email': 'app@rig'},
        'inbox': 'mt-u-app', 'ukey': base64Encode(ukey), 'presence': 'mt-p-co', 'rt': {'ws': 'ws://hub', 'key': 'pub'}, 'ice': [], 'cfg': {'ring_s': 45},
      };

  test('a box the Portal sealed (lib/meet.js) opens here – and a changed byte is refused', () async {
    final f = jsonDecode(File('test/fixtures/meet/sealed_by_portal.json').readAsStringSync()) as Map<String, dynamic>;
    final key = base64Decode('${f['key']}');
    expect(await MeetSeal.open(key, f['box']), f['obj']);
    final d = base64Decode('${f['box']['d']}');
    d[3] ^= 1;
    expect(await MeetSeal.open(key, {'v': 1, 'iv': f['box']['iv'], 'd': base64Encode(d)}), isNull);
    expect(await MeetSeal.open(List<int>.filled(32, 9), f['box']), isNull);
    // and back: what is sealed here opens here (the same layout: 12-byte iv, the tag at the end)
    final b = await MeetSeal.seal(key, {'t': 'ice', 'n': 1});
    expect(base64Decode('${b['iv']}').length, 12);
    expect(await MeetSeal.open(key, b), {'t': 'ice', 'n': 1});
  });

  test('a call comes in (the web calls the app): rings, says "ringing" on the call\'s topic and to the server; Accept → the answer; connected', () async {
    final hub = Hub(), kit = FakeKit(), calls = <String>[];
    final lm = LionMeet((act, body) async {
      calls.add('${act ?? 'boot'}:${body['step'] ?? ''}');
      if (act == null) return bootOf();
      if (act == 'state') return {'calls': []};
      return {'ok': true};
    }, kit, connect: (_) async => hub.connect(), device: 'a-test000001');
    expect(await lm.start(), isTrue);
    await settle();
    final web = WebSide(hub, 'mt-c-call1', ckey);
    await web.join();
    hub.server('mt-u-app', await MeetSeal.seal(ukey, {'t': 'invite', 'call': 'call1', 'kind': 'audio', 'from': {'uid': 'webuid', 'name': 'Web Person'}, 'key': base64Encode(ckey), 'ctopic': 'mt-c-call1', 'sdp': 'v=0 web-offer', 'ring_s': 45}));
    await settle(150);
    expect(lm.rings.keys, ['call1']);
    expect(kit.rings, contains(true));
    expect(web.kinds, contains('ringing'));
    expect(calls, contains('act:ack'));
    expect(kit.pcs.single.remotes.single['sdp'], 'v=0 web-offer'); // ready while it rings
    // the same invite twice (inbox + a rejoin): one ring
    hub.server('mt-u-app', await MeetSeal.seal(ukey, {'t': 'invite', 'call': 'call1', 'kind': 'audio', 'from': {'uid': 'webuid', 'name': 'Web Person'}, 'key': base64Encode(ckey), 'ctopic': 'mt-c-call1'}));
    await settle();
    expect(kit.pcs.length, 1);
    await lm.accept(lm.rings['call1']!);
    await settle(150);
    expect(calls, contains('act:accept'));
    expect(web.kinds, contains('answer'));
    expect(kit.pcs.single.added, ['mic-1']);
    expect(lm.call!.state, 'connecting');
    // a late caller ('sync') gets the answer again
    web.got.clear();
    await web.say({'t': 'sync'});
    await settle();
    expect(web.kinds, contains('answer'));
    kit.pcs.single.onState?.call('connected');
    expect(lm.call!.state, 'connected');
    // the web hangs up
    await web.say({'t': 'bye'});
    await settle();
    expect(lm.call, isNull);
    expect(kit.rings.last, isFalse);
    await lm.sock?.close();
    await web.close();
  });

  test('the app calls: the offer goes WITH the ring; "Ringing" only when his device says so; his paths wait for his answer', () async {
    final hub = Hub(), kit = FakeKit();
    Map<String, dynamic>? ringBody;
    final lm = LionMeet((act, body) async {
      if (act == null) return bootOf();
      if (act == 'state') return {'calls': []};
      if (act == 'ring') {
        ringBody = body;
        return {'ok': true, 'call': body['id'], 'key': base64Encode(ckey), 'ctopic': 'mt-c-out'};
      }
      return {'ok': true};
    }, kit, connect: (_) async => hub.connect(), device: 'a-test000002');
    await lm.start();
    await settle();
    final web = WebSide(hub, 'mt-c-out', ckey);
    await web.join();
    final c = await lm.dial(MeetPerson('webuid', 'web@rig', 'Web Person', const []), 'audio');
    await settle(150);
    expect(ringBody!['sdp'], 'v=0 app-offer');
    expect(ringBody!['to'], ['web@rig']);
    expect(ringBody!['device'], 'a-test000002');
    expect(c.state, 'calling'); // the request alone is not "Ringing"
    expect(web.kinds, contains('sync'));
    await web.say({'t': 'ice', 'c': {'candidate': 'candidate:1 1 udp 1 10.0.0.1 5000 typ host', 'sdpMid': '0', 'sdpMLineIndex': 0}});
    expect(c.pendIce.length, 1); // before his answer: kept
    await web.say({'t': 'ringing'});
    expect(c.state, 'ringing');
    await web.say({'t': 'answer', 'sdp': 'v=0 web-answer'});
    await settle();
    expect(kit.pcs.single.remotes.last, {'type': 'answer', 'sdp': 'v=0 web-answer'});
    expect(c.pendIce, isEmpty); // taken in after the answer
    expect(c.state, 'connecting');
    await lm.hangup(c);
    await settle();
    expect(web.kinds, contains('bye'));
    expect(c.state, 'ended');
    await lm.sock?.close();
    await web.close();
  });

  test('Decline: the caller hears "bye" at once and the server is told; off for him: nothing starts', () async {
    final hub = Hub(), kit = FakeKit(), calls = <String>[];
    final lm = LionMeet((act, body) async {
      calls.add('${act ?? 'boot'}:${body['step'] ?? ''}');
      if (act == null) return bootOf();
      if (act == 'state') return {'calls': []};
      return {'ok': true};
    }, kit, connect: (_) async => hub.connect());
    await lm.start();
    await settle();
    final web = WebSide(hub, 'mt-c-call2', ckey);
    await web.join();
    hub.server('mt-u-app', await MeetSeal.seal(ukey, {'t': 'invite', 'call': 'call2', 'kind': 'video', 'from': {'uid': 'webuid', 'name': 'Web Person'}, 'key': base64Encode(ckey), 'ctopic': 'mt-c-call2', 'sdp': 'v=0 web-offer'}));
    await settle(150);
    await lm.decline(lm.rings['call2']!);
    await settle();
    expect(web.kinds, contains('bye'));
    expect(calls, contains('act:decline'));
    expect(lm.rings, isEmpty);
    await lm.sock?.close();
    await web.close();
    final off = LionMeet((act, body) async => {'ok': true, 'on': false}, FakeKit(), connect: (_) async => hub.connect());
    expect(await off.start(), isFalse);
    expect(off.on, isFalse);
    expect(off.sock, isNull);
  });

  test('the ring with the app closed (Firebase data "meet"): the whole-screen ring with Answer / Decline; a meeting asked now / later', () {
    final r = pushNoteOf({'t': 'meet', 'a': 'ring', 'call': 'call9', 'kind': 'video', 'name': 'Web Person'})!;
    expect(r.ring, isTrue);
    expect(r.channel, 'rcl_calls');
    expect(r.title, 'Web Person is calling');
    final t = PushTap.of(r.payload, 'decline')!;
    expect([t.call, t.ev, t.decline], ['call9', 'meet', true]);
    final m = pushNoteOf({'t': 'meet', 'a': 'meetring', 'code': 'abc-defg-hij', 'title': 'Site review', 'name': 'Web Person'})!;
    expect(m.ring, isFalse);
    expect(m.body, 'Site review');
    expect(pushNoteOf({'t': 'meet', 'a': 'ring'}), isNull); // no call: nothing
  });

  /* (3.221.0 – his words of 15-12-2026: "call lge jato but connection screen share krtana problem ani baki adhani khup aahet sagle kahi fix kr
   * ekdach") a screen / camera never makes a new connection: every call has its picture line from the start */
  Future<(LionMeet, WebSide, FakeKit, MeetCall)> calledBy(Hub hub, String sdp, {String kind = 'audio'}) async {
    final kit = FakeKit();
    final lm = LionMeet((act, body) async {
      if (act == null) return bootOf();
      if (act == 'state') return {'calls': []};
      return {'ok': true};
    }, kit, connect: (_) async => hub.connect(), device: 'a-test000009');
    await lm.start();
    await settle();
    final web = WebSide(hub, 'mt-c-pic', ckey);
    await web.join();
    hub.server('mt-u-app', await MeetSeal.seal(ukey, {'t': 'invite', 'call': 'pic1', 'kind': kind, 'from': {'uid': 'webuid', 'name': 'Web Person'}, 'key': base64Encode(ckey), 'ctopic': 'mt-c-pic', 'sdp': sdp, 'ring_s': 45}));
    await settle(150);
    await lm.accept(lm.rings['pic1']!);
    await settle(100);
    kit.pcs.single.onState?.call('connected');
    return (lm, web, kit, lm.call!);
  }

  test('(3.221.0) the app calls by voice: a picture line from the start; the web asks "reneg" → a PLAIN new offer with a higher number', () async {
    final hub = Hub(), kit = FakeKit();
    final lm = LionMeet((act, body) async {
      if (act == null) return bootOf();
      if (act == 'state') return {'calls': []};
      if (act == 'ring') return {'ok': true, 'call': body['id'], 'key': base64Encode(ckey), 'ctopic': 'mt-c-out2'};
      return {'ok': true};
    }, kit, connect: (_) async => hub.connect(), device: 'a-test000003');
    await lm.start();
    await settle();
    final web = WebSide(hub, 'mt-c-out2', ckey);
    await web.join();
    final c = await lm.dial(MeetPerson('webuid', 'web@rig', 'Web Person', const []), 'audio');
    await settle(150);
    final pc = kit.pcs.single;
    expect(pc.lines.keys.toSet(), {'audio', 'video'}, reason: 'a voice call has its picture line too');
    await web.say({'t': 'answer', 'sdp': 'v=0 web-answer'});
    pc.onState?.call('connected');
    expect(c.state, 'connected');
    web.got.clear();
    await web.say({'t': 'reneg'});
    await settle();
    final o = web.got.where((m) => m['t'] == 'offer').toList();
    expect(o.length, 1);
    expect(o.single['ov'], 2);
    expect('${o.single['sdp']}', isNot(contains('restart')), reason: 'never an ICE restart for a picture');
    expect(c.state, 'connected', reason: 'never "Reconnecting" for a new offer');
    await web.say({'t': 'answer', 'sdp': 'v=0 web-answer2'});
    expect(c.state, 'connected');
    await lm.hangup(c);
    await lm.sock?.close();
    await web.close();
  });

  test('(3.221.0) the one called turns his camera on in a voice call: it goes on the picture line – no offer, no restart; "state" told; off: nothing on it', () async {
    final hub = Hub();
    final (lm, web, kit, c) = await calledBy(hub, 'v=0 web-offer m=audio m=video');
    final pc = kit.pcs.single;
    expect(pc.lines['video'], 'sendrecv', reason: 'every line may send from the answer on');
    web.got.clear();
    await lm.camera(c, true);
    await settle();
    expect(pc.carries['video'], 'cam-1');
    expect(pc.offers, 0);
    expect(web.kinds, isNot(contains('reneg')));
    expect(web.got.lastWhere((m) => m['t'] == 'state')['cam'], true);
    await lm.camera(c, false);
    await settle();
    expect(pc.carries['video'], isNull, reason: 'camera off: nothing on the line (the picture stops)');
    expect(web.got.lastWhere((m) => m['t'] == 'state')['cam'], false);
    await lm.hangup(c);
    await lm.sock?.close();
    await web.close();
  });

  test('(3.221.0) the phone shares its screen: on the picture line, "share" told, "Call is on" with the screen; stopped: off the line', () async {
    final hub = Hub();
    final (lm, web, kit, c) = await calledBy(hub, 'v=0 web-offer m=audio m=video');
    final pc = kit.pcs.single;
    web.got.clear();
    await lm.share(c, true);
    await settle();
    expect(c.sharing, isTrue);
    expect(pc.carries['video'], 'scr-1');
    expect(web.got.lastWhere((m) => m['t'] == 'share')['on'], true);
    expect(kit.keeps.last, contains('screen:true'));
    expect(pc.offers, 0);
    await lm.share(c, false);
    await settle();
    expect(c.sharing, isFalse);
    expect(pc.carries['video'], isNull);
    expect(web.got.lastWhere((m) => m['t'] == 'share')['on'], false);
    expect(kit.keeps.last, contains('screen:false'));
    await lm.hangup(c);
    await lm.sock?.close();
    await web.close();
  });

  test('(3.221.0) no picture line in the caller\'s offer (an app of before): the one called asks "reneg"; the new offer brings the line; the camera goes on it', () async {
    final hub = Hub();
    final (lm, web, kit, c) = await calledBy(hub, 'v=0 old-offer m=audio');
    final pc = kit.pcs.single;
    expect(pc.lines.containsKey('video'), isFalse);
    web.got.clear();
    final on = lm.camera(c, true);
    await settle();
    expect(web.kinds, contains('reneg'));
    await web.say({'t': 'offer', 'sdp': 'v=0 web-offer2 m=audio m=video', 'ov': 2});
    await on;
    await settle();
    expect(pc.lines['video'], 'sendrecv');
    expect(pc.carries['video'], 'cam-1');
    expect(web.kinds, contains('answer'));
    await lm.hangup(c);
    await lm.sock?.close();
    await web.close();
  });

  test('(3.221.0) his screen / camera: shown only while he sends one; his screen shown whole with pinch to zoom', () async {
    final hub = Hub();
    final (lm, web, kit, c) = await calledBy(hub, 'v=0 web-offer m=audio m=video');
    kit.pcs.single.picture('w-out');
    expect(c.video, isNotNull);
    expect(c.seesPicture, isFalse, reason: 'a voice call: nothing until he shares or turns his camera on');
    await web.say({'t': 'share', 'on': true, 'tab': false});
    expect(c.peerShare, isTrue);
    expect(c.seesPicture, isTrue);
    await web.say({'t': 'share', 'on': false});
    expect(c.seesPicture, isFalse);
    await web.say({'t': 'state', 'mic': true, 'cam': true});
    expect(c.seesPicture, isTrue);
    await web.say({'t': 'state', 'mic': true, 'cam': false});
    expect(c.seesPicture, isFalse);
    await lm.hangup(c);
    await lm.sock?.close();
    await web.close();
  });

  testWidgets('(3.221.0) the call screen: his shared screen whole (pinch to zoom); my camera in a voice call; my screen (Android); his old app – a plain word', (t) async {
    final kit = FakeKit();
    final lm = LionMeet((act, body) async => {'ok': true}, kit);
    final c = MeetCall('pic2', 'callee', 'audio', MeetPerson('webuid', 'web@rig', 'Web Person', const []))
      ..state = 'connected'
      ..connAt = DateTime.now().millisecondsSinceEpoch
      ..video = RtcIn('w-out', 't-w-out', 'w-out')
      ..peerShare = true;
    await t.pumpWidget(MaterialApp(home: MeetCallScreen(meet: lm, call: c)));
    await t.pump();
    expect(find.byKey(const Key('meet-peer-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('fake-view-w-out')), findsOneWidget);
    expect(find.byKey(const Key('meet-cam')), findsOneWidget, reason: 'the camera also in a voice call');
    expect(find.byKey(const Key('meet-share')), findsOneWidget, reason: 'the phone\'s screen (Android)');
    c.peerShare = false;
    c.note = 'noline';
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('meet-peer-screen')), findsNothing);
    expect(find.byKey(const Key('meet-note')), findsOneWidget);
    expect(find.textContaining('update LION'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
    expect(find.byKey(const Key('meet-note')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
