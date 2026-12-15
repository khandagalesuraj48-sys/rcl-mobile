/* LION MEET – THE APP'S SIDE (3.216.0, 15-12-2026 – his brief "LION MEET – COMPLETE ENTERPRISE REAL-TIME COMMUNICATION SYSTEM"):
 * the same calls as the web (rcl-portal public/meet/core.js), through the Portal (api/meet): his inbox and each call's own topic on the
 * live channel (Supabase Realtime – Phoenix over ONE WebSocket), every message sealed (AES-256-GCM: {v:1, iv, d} – the Portal's lib/meet.js
 * and WebCrypto alike). Ring first: the offer goes WITH the ring (no wait for the network's paths); the paths follow one by one (trickle);
 * "Ringing" only when his device said so; a slow side asks again ('sync' / 'hello'). The phone with the app closed is rung by Firebase
 * (a data message 'meet' – push_fcm.dart) and picks the call up here ('state' → the call's topic → 'hello' → the offer again).
 * The media and the connections are the app's [RtcKit] (flutter_webrtc; a pretend one in the tests). Off for him: nothing of it is shown.
 * (3.221.0 – his words of 15-12-2026: "call lge jato but connection screen share krtana problem ani baki adhani khup aahet sagle kahi fix kr
 * ekdach") every call has a voice line AND a picture line from its start (a voice call too) – a camera or a screen (Android) later only puts
 * its track on the picture line: no new connection, never "Reconnecting". A line the other side did not offer: the one called asks 'reneg'
 * and the caller makes a PLAIN new offer ('offer' with a higher number). His screen / camera is shown when he says so ('share' / 'state'). */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import 'rtc.dart';

/// AES-256-GCM as the Portal and the web seal: d = the sealed words + their 16-byte tag, iv 12 bytes, all base64.
class MeetSeal {
  static final _alg = AesGcm.with256bits();
  static Future<Map<String, dynamic>> seal(List<int> key, Map<String, dynamic> obj) async {
    final iv = _alg.newNonce();
    final b = await _alg.encrypt(utf8.encode(jsonEncode(obj)), secretKey: SecretKey(key), nonce: iv);
    return {'v': 1, 'iv': base64Encode(iv), 'd': base64Encode([...b.cipherText, ...b.mac.bytes])};
  }

  static Future<Map<String, dynamic>?> open(List<int> key, Object? box) async {
    if (box is! Map || box['v'] != 1) return null;
    try {
      final iv = base64Decode('${box['iv']}'), d = base64Decode('${box['d']}');
      if (d.length < 17) return null;
      final clear = await _alg.decrypt(SecretBox(d.sublist(0, d.length - 16), nonce: iv, mac: Mac(d.sublist(d.length - 16))), secretKey: SecretKey(key));
      final j = jsonDecode(utf8.decode(clear));
      return j is Map<String, dynamic> ? j : null;
    } catch (_) {
      return null;
    }
  }
}

/// One WebSocket (the tests give a pretend one).
abstract class MeetWire {
  Stream<String> get incoming;
  void send(String text);
  Future<void> close();
}

class _IoWire implements MeetWire {
  _IoWire(this._ws);
  final WebSocket _ws;
  @override
  Stream<String> get incoming => _ws.where((x) => x is String).cast<String>();
  @override
  void send(String text) => _ws.add(text);
  @override
  Future<void> close() => _ws.close();
}

Future<MeetWire> meetConnect(String url) async => _IoWire(await WebSocket.connect(url).timeout(const Duration(seconds: 10)));

/// The live channel (Phoenix 1.0 frames – the web's Sock): channels by topic, the heartbeat, joining again after a drop.
class MeetSock {
  MeetSock(this.url, {Future<MeetWire> Function(String url)? connect}) : _connect = connect ?? meetConnect;
  final String url;
  final Future<MeetWire> Function(String url) _connect;
  final Map<String, MeetChan> chans = {};
  MeetWire? _w;
  StreamSubscription<String>? _sub;
  Timer? _hb;
  int _ref = 0, _tries = 0;
  bool up = false, closed = false;
  final List<String> _queue = [];
  void Function(bool up)? onUp;

  String ref() => '${++_ref}';
  void sendFrame(Map<String, dynamic> f) {
    final s = jsonEncode(f);
    if (up && _w != null) {
      _w!.send(s);
    } else {
      _queue.add(s);
    }
  }

  Future<void> start() async {
    if (closed) return;
    try {
      _w = await _connect(url);
    } catch (_) {
      return _retry();
    }
    up = true;
    _tries = 0;
    onUp?.call(true);
    for (final c in chans.values) {
      c.join();
    }
    for (final s in _queue.toList()) {
      _w!.send(s);
    }
    _queue.clear();
    _hb?.cancel();
    _hb = Timer.periodic(const Duration(seconds: 25), (_) => sendFrame({'topic': 'phoenix', 'event': 'heartbeat', 'payload': {}, 'ref': ref()}));
    _sub = _w!.incoming.listen((t) {
      Map<String, dynamic> x;
      try {
        x = jsonDecode(t) as Map<String, dynamic>;
      } catch (_) {
        return;
      }
      chans['${x['topic']}']?._onFrame(x);
    }, onDone: _down, onError: (_) => _down(), cancelOnError: true);
  }

  void _down() {
    if (!up && _w == null) return;
    up = false;
    _hb?.cancel();
    _sub?.cancel();
    _w = null;
    for (final c in chans.values) {
      c.joined = false;
    }
    onUp?.call(false);
    _retry();
  }

  void _retry() {
    if (closed) return;
    final ms = min(15000, 300 * pow(2, _tries++).toInt()) + Random().nextInt(300);
    Timer(Duration(milliseconds: ms), start);
  }

  MeetChan channel(String topic, {String presenceKey = ''}) {
    final c = MeetChan._(this, 'realtime:$topic', presenceKey);
    chans[c.topic] = c;
    if (up) c.join();
    return c;
  }

  Future<void> close() async {
    closed = true;
    _hb?.cancel();
    await _sub?.cancel();
    await _w?.close();
  }
}

class MeetChan {
  MeetChan._(this.s, this.topic, this.presenceKey);
  final MeetSock s;
  final String topic, presenceKey;
  bool joined = false;
  String joinRef = '';
  final Map<String, void Function(Object? payload)> on = {};
  final List<Completer<void>> _waiters = [];

  void join() {
    joinRef = s.ref();
    s.sendFrame({
      'topic': topic, 'event': 'phx_join', 'ref': joinRef, 'join_ref': joinRef,
      'payload': {'config': {'broadcast': {'self': false, 'ack': false}, 'presence': {'key': presenceKey}, 'private': false}},
    });
  }

  void _onFrame(Map<String, dynamic> x) {
    if (x['event'] == 'phx_reply' && x['ref'] == joinRef) {
      joined = (x['payload'] is Map) && x['payload']['status'] == 'ok';
      for (final w in _waiters) {
        if (!w.isCompleted) w.complete();
      }
      _waiters.clear();
      return;
    }
    if (x['event'] == 'broadcast' && x['payload'] is Map) on['${x['payload']['event']}']?.call(x['payload']['payload']);
  }

  /// joined – or 4 s (what is sent then waits in the socket's queue)
  Future<void> ready() {
    if (joined) return Future.value();
    final c = Completer<void>();
    _waiters.add(c);
    return c.future.timeout(const Duration(seconds: 4), onTimeout: () {});
  }

  void send(String event, Object payload) => s.sendFrame({
        'topic': topic, 'event': 'broadcast', 'ref': s.ref(), 'join_ref': joinRef,
        'payload': {'type': 'broadcast', 'event': event, 'payload': payload},
      });

  void leave() {
    s.sendFrame({'topic': topic, 'event': 'phx_leave', 'payload': {}, 'ref': s.ref(), 'join_ref': joinRef});
    s.chans.remove(topic);
  }
}

/// A person of his company (the Portal's directory).
class MeetPerson {
  MeetPerson(this.uid, this.email, this.name, this.sites);
  final String uid, email, name;
  final List<String> sites;
  factory MeetPerson.of(Map m) =>
      MeetPerson('${m['uid'] ?? ''}', '${m['email'] ?? ''}', '${m['name'] ?? m['email'] ?? ''}', [for (final s in (m['sites'] as List? ?? const [])) if (s is Map) '${s['name'] ?? s['code'] ?? ''}']);
}

/// One call (his or the other's).
class MeetCall {
  MeetCall(this.id, this.role, this.kind, this.peer);
  final String id, role, kind; // role: caller / callee · kind: audio / video
  final MeetPerson peer;
  String state = 'calling'; // calling · ringing · connecting · connected · reconnecting · ended · cancelled · declined · busy · missed · failed …
  bool accepted = false, ended = false, muted = false, camOff = false, speaker = false, gotIce = false;
  String? endWhy, error, offerSdp, remoteOffer, answerDev, lastAnswer;
  bool hasRemote = false; // his offer / answer is set: his paths can be taken in
  int ov = 0, rov = 0;
  final int t0 = DateTime.now().millisecondsSinceEpoch;
  int? connAt;
  List<int>? ckey;
  MeetChan? chan;
  RtcPc? pc;
  RtcLocal? mic, cam;
  final List<RtcIn> remote = [];
  final List<Map<String, dynamic>> cands = [], pendIce = [];
  final List<Map<String, dynamic>> outQ = [];
  Timer? ringT, aliveT;
  Completer<void>? accepting;
  /* (3.221.0) the picture: his own screen ([screen], Android) while [sharing]; the other side's picture ([video]) – shown while he shares
   * ([peerShare]) or his camera is on ([peerCam]; a video call: until he says it is off); [pcState] the connection's own state; [note] a word
   * for the screen ('noline' – his app / browser cannot take a picture in a voice call; 'camera'; 'screen') */
  RtcLocal? screen;
  bool sharing = false, peerShare = false, negBusy = false, negAgain = false;
  bool? peerCam;
  RtcIn? video;
  String pcState = 'new', note = '';
  Completer<bool>? lineWait;
  bool get seesPicture => video != null && state == 'connected' && (peerShare || peerCam == true || (kind == 'video' && peerCam != false));
}

/// The engine – one a phone ([LionMeet.i]); the screens listen to it.
class LionMeet extends ChangeNotifier {
  LionMeet(this.call_, this.kit, {Future<MeetWire> Function(String url)? connect, String? device})
      : _connect = connect,
        dev = device ?? 'a-${_rnd(10)}';
  static LionMeet? i;

  /// POST / GET <portal>/api/meet (Api.meet): act null = GET (boot)
  final Future<Map<String, dynamic>> Function(String? act, Map<String, dynamic> body) call_;
  final RtcKit kit;
  final Future<MeetWire> Function(String url)? _connect;
  final String dev;
  Map<String, dynamic>? boot;
  List<int>? _ukey;
  MeetSock? sock;
  MeetChan? _inbox;
  MeetCall? call;
  final Map<String, MeetCall> rings = {};
  final Set<String> _seen = {};
  List<MeetPerson> people = [];
  final List<MeetCall> missed = [];
  bool get on => boot != null;
  String get myUid => '${boot?['me']?['uid'] ?? ''}';

  static String _rnd(int n) {
    final r = Random.secure();
    const a = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(n, (_) => a[r.nextInt(a.length)]).join();
  }

  /// The Portal says whether it is on for him; on: the live channel and his inbox.
  Future<bool> start() async {
    if (on) return true;
    Map<String, dynamic> b;
    try {
      b = await call_(null, const {});
    } catch (_) {
      return false;
    }
    if (b['on'] != true) return false;
    boot = b;
    _ukey = base64Decode('${b['ukey']}');
    final rt = b['rt'];
    if (rt is Map && rt['ws'] != null) {
      sock = MeetSock('${rt['ws']}?apikey=${Uri.encodeQueryComponent('${rt['key']}')}&vsn=1.0.0', connect: _connect);
      _inbox = sock!.channel('${b['inbox']}');
      _inbox!.on['m'] = (box) async {
        final m = await MeetSeal.open(_ukey!, box);
        if (m != null) await _onInbox(m);
      };
      unawaited(sock!.start());
    }
    notifyListeners();
    unawaited(recover());
    return true;
  }

  Future<List<MeetPerson>> loadPeople() async {
    final r = await call_('people', const {});
    people = [for (final p in (r['people'] as List? ?? const [])) if (p is Map && p['uid'] != myUid) MeetPerson.of(p)];
    notifyListeners();
    return people;
  }

  /* ---------------- his inbox ---------------- */
  Future<void> _onInbox(Map<String, dynamic> m) async {
    final t = '${m['t']}';
    if (t == 'invite') return _incoming(m);
    final id = '${m['call'] ?? ''}';
    final c = call != null && call!.id == id ? call : rings[id];
    if (t == 'delivered' && c != null && c.role == 'caller') return _delivered(c);
    if (t == 'accepted' && c != null && c.role == 'caller' && (c.state == 'calling' || c.state == 'ringing')) return _set(c, 'connecting');
    if ((t == 'declined' || t == 'busy') && c != null && c.role == 'caller') return _finish(c, t, remote: true);
    if (t == 'taken') {
      final r = rings[id];
      if (r != null && m['device'] != dev) _stopRing(r, 'taken');
      return;
    }
    if (t == 'cancelled') {
      final r = rings[id];
      if (r != null) _stopRing(r, m['reason'] == 'missed' ? 'missed' : 'cancelled');
      if (call != null && call!.id == id && call!.state != 'connected') _finish(call!, 'cancelled', remote: true);
      return;
    }
    if (t == 'ended' && call != null && call!.id == id) return _finish(call!, 'ended', remote: true);
  }

  /* ---------------- one call ---------------- */
  void _set(MeetCall c, String s) {
    if (c.state == s) return;
    c.state = s;
    if (s == 'connected') c.connAt ??= DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
  }

  Future<void> _sendC(MeetCall c, Map<String, dynamic> m) async {
    if (c.chan == null || c.ckey == null) {
      c.outQ.add(m);
      return;
    }
    final box = await MeetSeal.seal(c.ckey!, {'f': myUid, 'dev': dev, ...m});
    await c.chan!.ready();
    c.chan!.send('m', box);
  }

  Future<void> _openTopic(MeetCall c, String ctopic, String key) async {
    c.ckey = base64Decode(key);
    c.chan = sock?.channel(ctopic);
    c.chan?.on['m'] = (box) async {
      final m = await MeetSeal.open(c.ckey!, box);
      if (m != null && m['f'] != myUid) await _onPeer(c, m);
    };
    final q = c.outQ.toList();
    c.outQ.clear();
    for (final m in q) {
      await _sendC(c, m);
    }
  }

  List<Map<String, dynamic>> get _ice => [for (final s in (boot?['ice'] as List? ?? const [])) if (s is Map) Map<String, dynamic>.from(s)];

  Future<RtcPc> _newPc(MeetCall c) async {
    final pc = await kit.peer(_ice);
    c.pc = pc;
    pc.onIce = (cand) {
      c.cands.add(cand);
      _sendC(c, {'t': 'ice', 'c': cand});
    };
    pc.onTrack = (kind, media) {
      c.remote.add(media);
      if (kind == 'video') c.video = media;
      notifyListeners();
    };
    pc.onState = (s) {
      c.pcState = s;
      if (s == 'connected') {
        _set(c, 'connected');
        _alive(c);
        unawaited(_keep(c)); // (3.221.0) the caller's call too: "Call is on" keeps his microphone while another app is open
      } else if ((s == 'disconnected' || s == 'failed') && !c.ended) {
        _set(c, 'reconnecting');
        if (c.role == 'caller') _restart(c);
      }
    };
    return pc;
  }

  /// Call [p] – the screen at once, nothing waits for the network.
  Future<MeetCall> dial(MeetPerson p, String kind) async {
    if (call != null && !call!.ended) return call!;
    final c = MeetCall('c${_rnd(19)}', 'caller', kind == 'video' ? 'video' : 'audio', p);
    call = c;
    notifyListeners();
    final pc = await _newPc(c);
    c.mic = await kit.mic();
    if (c.mic != null) {
      await pc.add(c.mic!);
    } else {
      await pc.recvAudio();
    }
    if (c.kind == 'video') {
      try {
        c.cam = await kit.camera('user');
        await pc.add(c.cam!);
      } catch (_) {
        c.camOff = true;
      }
    }
    await pc.addLine('video'); // (3.221.0) a voice call too: a camera / screen later needs no new connection
    final o = await pc.offer();
    c.offerSdp = '${o['sdp']}';
    c.ov = 1;
    Map<String, dynamic> r;
    try {
      r = await call_('ring', {'id': c.id, 'to': [p.email], 'kind': c.kind, 'device': dev, 'sdp': c.offerSdp});
    } catch (e) {
      c.error = '$e';
      _finish(c, 'failed', remote: true);
      return c;
    }
    if (c.ended) {
      unawaited(call_('act', {'call': c.id, 'step': 'cancel', 'device': dev}).catchError((Object _) => <String, dynamic>{}));
      return c;
    }
    if (r['busy'] == true) {
      _finish(c, 'busy', remote: true);
      return c;
    }
    if (r['self'] == true || r['crossed'] != null) {
      c.error = '${r['why'] ?? ''}';
      _finish(c, 'failed', remote: true);
      return c;
    }
    await _openTopic(c, '${r['ctopic']}', '${r['key']}');
    unawaited(_sendC(c, {'t': 'sync'})); // a slow network: he may have answered before this side was on the topic
    c.ringT = Timer(Duration(seconds: (boot?['cfg']?['ring_s'] as num?)?.toInt() ?? 45), () {
      if (c.state == 'calling' || c.state == 'ringing') {
        unawaited(call_('act', {'call': c.id, 'step': 'cancel', 'device': dev, 'reason': 'noanswer'}).catchError((Object _) => <String, dynamic>{}));
        _finish(c, 'unanswered', remote: true);
      }
    });
    return c;
  }

  Future<void> _remote(MeetCall c, String type, String sdp) async {
    await c.pc!.remote({'type': type, 'sdp': sdp});
    c.hasRemote = true;
    for (final x in c.pendIce.toList()) {
      await c.pc!.addIce(x);
    }
    c.pendIce.clear();
  }

  void _delivered(MeetCall c) {
    if (c.state == 'calling') _set(c, 'ringing');
  }

  Future<void> _onPeer(MeetCall c, Map<String, dynamic> m) async {
    final t = '${m['t']}';
    if (t == 'hello' && c.role == 'caller' && c.offerSdp != null) {
      await _sendC(c, {'t': 'offer', 'sdp': c.offerSdp, 'ov': c.ov});
      for (final x in c.cands) {
        await _sendC(c, {'t': 'ice', 'c': x});
      }
      return;
    }
    if (t == 'ringing' && c.role == 'caller') {
      for (final x in c.cands) {
        await _sendC(c, {'t': 'ice', 'c': x});
      }
      return _delivered(c);
    }
    if (t == 'answer' && c.role == 'caller') {
      if (c.answerDev != null && c.answerDev != m['dev']) return;
      c.answerDev = '${m['dev']}';
      if (c.state != 'connected' && c.pcState != 'connected') _set(c, 'connecting');
      if (c.pc != null && c.pc!.signaling == 'have-local-offer') await _remote(c, 'answer', '${m['sdp']}');
      if (c.pcState == 'connected' && c.state != 'connected') _set(c, 'connected');
      if (c.negAgain) await _negotiate(c);
      return;
    }
    if (t == 'offer' && c.role == 'callee') {
      final v = (m['ov'] as num?)?.toInt() ?? 1;
      if (v <= c.rov || m['sdp'] == c.remoteOffer) return;
      c.rov = v;
      c.remoteOffer = '${m['sdp']}';
      if (c.accepting != null) await c.accepting!.future;
      if (c.pc == null) return;
      await _remote(c, 'offer', c.remoteOffer!);
      if (c.accepted) {
        await c.pc!.openLines();
        final a = await c.pc!.answer();
        c.lastAnswer = '${a['sdp']}';
        await _sendC(c, {'t': 'answer', 'sdp': c.lastAnswer});
      }
      final w = c.lineWait;
      c.lineWait = null;
      if (w != null && !w.isCompleted) w.complete(true);
      return;
    }
    if (t == 'reneg' && c.role == 'caller' && c.pc != null) {
      await c.pc!.addLine('video');
      return _negotiate(c);
    }
    if (t == 'share') {
      c.peerShare = m['on'] == true;
      notifyListeners();
      return;
    }
    if (t == 'state') {
      if (m['cam'] is bool) c.peerCam = m['cam'] as bool;
      notifyListeners();
      return;
    }
    if (t == 'sync' && c.role == 'callee') {
      if (c.accepted && c.lastAnswer != null) {
        await _sendC(c, {'t': 'answer', 'sdp': c.lastAnswer});
      } else if (!c.accepted) {
        await _sendC(c, {'t': 'ringing'});
      }
      for (final x in c.cands) {
        await _sendC(c, {'t': 'ice', 'c': x});
      }
      return;
    }
    if (t == 'restart' && c.role == 'callee' && m['sdp'] != null) return _onPeer(c, {'t': 'offer', 'sdp': m['sdp'], 'ov': m['ov']});
    if (t == 'rejoin' && c.role == 'caller') return _restart(c);
    if (t == 'ice') {
      if (c.role == 'caller' && c.answerDev != null && m['dev'] != c.answerDev) return;
      c.gotIce = true;
      final x = Map<String, dynamic>.from(m['c'] as Map);
      if (c.pc == null || !c.hasRemote) {
        c.pendIce.add(x);
        return;
      }
      await c.pc!.addIce(x);
      return;
    }
    if (t == 'bye') return _finish(c, c.state == 'connected' ? 'ended' : 'cancelled', remote: true);
  }

  Future<void> _restart(MeetCall c) async {
    if (c.ended || c.pc == null || c.role != 'caller') return;
    final o = await c.pc!.offer(restart: true);
    c.hasRemote = false;
    c.ov += 1;
    c.offerSdp = '${o['sdp']}';
    await _sendC(c, {'t': 'restart', 'sdp': c.offerSdp, 'ov': c.ov});
  }

  /* ---- the one who is called ---- */
  Future<void> _incoming(Map<String, dynamic> m) async {
    final id = '${m['call']}';
    if (_seen.contains(id) || rings.containsKey(id)) return;
    _seen.add(id);
    final from = m['from'] is Map ? m['from'] as Map : const {};
    final r = MeetCall(id, 'callee', m['kind'] == 'video' ? 'video' : 'audio', MeetPerson.of(from));
    r.state = 'ringing';
    r.offerSdp = m['sdp'] as String?;
    rings[id] = r;
    await _openTopic(r, '${m['ctopic']}', '${m['key']}');
    notifyListeners();
    unawaited(kit.ring(true, title: r.peer.name, text: r.kind == 'video' ? 'Video call' : 'Voice call'));
    unawaited(r.chan?.ready().then((_) {
      _sendC(r, {'t': 'ringing'});
      if (r.offerSdp == null) _sendC(r, {'t': 'hello'}); // (picked up from a push: the offer is asked for again)
    }));
    unawaited(call_('act', {'call': id, 'step': 'ack', 'device': dev}).catchError((Object _) => <String, dynamic>{}));
    await _newPc(r);
    if (r.offerSdp != null) {
      r.remoteOffer = r.offerSdp;
      r.rov = 1;
      try {
        await _remote(r, 'offer', r.offerSdp!);
      } catch (_) {/* the hello brings it again */}
    }
    r.ringT = Timer(Duration(seconds: ((m['ring_s'] as num?)?.toInt() ?? 45) + 5), () {
      if (rings[id] == r) _stopRing(r, 'missed');
    });
  }

  Future<void> accept(MeetCall r) async {
    if (r.accepted || r.ended) return;
    if (call != null && !call!.ended) await hangup(call!);
    r.accepted = true;
    r.ringT?.cancel();
    rings.remove(r.id);
    r.accepting = Completer<void>();
    call = r;
    unawaited(kit.ring(false));
    _set(r, 'connecting');
    unawaited(call_('act', {'call': r.id, 'step': 'accept', 'device': dev}).catchError((Object _) => <String, dynamic>{}));
    try {
      r.mic = await kit.mic();
      if (r.mic != null) await r.pc?.add(r.mic!);
      if (r.kind == 'video') {
        try {
          r.cam = await kit.camera('user');
          await r.pc?.add(r.cam!);
        } catch (_) {
          r.camOff = true;
        }
      }
      if (r.pc != null && r.pc!.signaling == 'have-remote-offer') {
        await r.pc!.openLines(); // (3.221.0) his camera / screen later goes on the picture line – no new offer
        final a = await r.pc!.answer();
        r.lastAnswer = '${a['sdp']}';
        await _sendC(r, {'t': 'answer', 'sdp': r.lastAnswer});
      }
    } finally {
      r.accepting!.complete();
    }
    unawaited(kit.keep(true, mic: r.mic != null, cam: r.cam != null, title: r.peer.name, text: 'Lion Meet – tap to go back to the call'));
  }

  Future<void> decline(MeetCall r) async {
    if (r.ended) return;
    await _sendC(r, {'t': 'bye'});
    _stopRing(r, 'declined');
    unawaited(call_('act', {'call': r.id, 'step': 'decline', 'device': dev}).catchError((Object _) => <String, dynamic>{}));
  }

  void _alive(MeetCall c) {
    c.aliveT?.cancel();
    c.aliveT = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (c.ended) return c.aliveT?.cancel();
      try {
        final r = await call_('act', {'call': c.id, 'step': 'alive', 'device': dev});
        if (r['why'] == 'gone') _finish(c, 'ended', remote: true);
      } catch (_) {}
    });
  }

  Future<void> hangup(MeetCall c) async {
    if (c.ended) return;
    unawaited(_sendC(c, {'t': 'bye'}));
    final cancel = (c.state == 'calling' || c.state == 'ringing') && c.role == 'caller';
    unawaited(call_('act', {'call': c.id, 'step': cancel ? 'cancel' : 'end', 'device': dev}).catchError((Object _) => <String, dynamic>{}));
    _finish(c, cancel ? 'cancelled' : 'ended', remote: false);
  }

  void _stopRing(MeetCall r, String why) {
    r.ringT?.cancel();
    rings.remove(r.id);
    unawaited(kit.ring(false));
    if (why == 'missed' || why == 'cancelled') missed.insert(0, r);
    r.state = why;
    r.ended = true;
    r.chan?.leave();
    unawaited(r.pc?.close());
    notifyListeners();
  }

  void _finish(MeetCall c, String why, {required bool remote}) {
    if (c.ended) return;
    c.ended = true;
    c.endWhy = why;
    c.ringT?.cancel();
    c.aliveT?.cancel();
    unawaited(c.mic?.stop());
    unawaited(c.cam?.stop());
    unawaited(c.screen?.stop());
    c.sharing = false;
    final w = c.lineWait;
    c.lineWait = null;
    if (w != null && !w.isCompleted) w.complete(false);
    unawaited(c.pc?.close());
    c.chan?.leave();
    if (call == c) call = null;
    rings.remove(c.id);
    unawaited(kit.keep(false));
    unawaited(kit.ring(false));
    c.state = why;
    notifyListeners();
  }

  Future<void> mute(MeetCall c, bool on) async {
    c.muted = on;
    await c.mic?.enable(!on);
    await _sendC(c, {'t': 'state', 'mic': !on, 'cam': !c.camOff});
    notifyListeners();
  }

  /// His camera on / off – also in a voice call (3.221.0): it goes on the picture line; while his screen is shared the line keeps the screen.
  Future<void> camera(MeetCall c, bool on) async {
    if (on && c.cam == null) {
      try {
        c.cam = await kit.camera('user');
      } catch (_) {
        c.note = 'camera';
        notifyListeners();
        return;
      }
    }
    c.camOff = !on;
    await c.cam?.enable(on);
    if (!c.sharing) await _putPicture(c);
    await _sendC(c, {'t': 'state', 'mic': !c.muted, 'cam': on});
    unawaited(_keep(c));
    notifyListeners();
  }

  /// His phone's screen (Android – Android asks him first) on the picture line; off: his camera again, or nothing.
  Future<void> share(MeetCall c, bool on) async {
    if (c.ended || c.pc == null) return;
    if (!on) {
      final s = c.screen;
      c.screen = null;
      c.sharing = false;
      await _putPicture(c);
      await s?.stop();
      await _sendC(c, {'t': 'share', 'on': false});
      unawaited(_keep(c));
      notifyListeners();
      return;
    }
    if (c.sharing || !kit.canScreen) return;
    RtcLocal? s;
    try {
      s = await kit.screen();
    } catch (_) {
      s = null;
    }
    if (s == null) return; // he said no – never shared without his yes
    if (c.ended) return s.stop();
    c.screen = s;
    c.sharing = true;
    notifyListeners();
    if (!await _putPicture(c)) {
      c.sharing = false;
      c.screen = null;
      await s.stop();
      await _putPicture(c);
      notifyListeners();
      return;
    }
    await _sendC(c, {'t': 'share', 'on': true, 'tab': false});
    unawaited(_keep(c));
    notifyListeners();
  }

  Future<void> _keep(MeetCall c) => kit.keep(!c.ended, mic: c.mic != null, cam: c.cam != null && !c.camOff, screen: c.sharing, title: c.peer.name, text: 'Lion Meet – tap to go back to the call');

  RtcLocal? _picture(MeetCall c) => c.sharing && c.screen != null ? c.screen : (c.cam != null && !c.camOff ? c.cam : null);

  /// The picture line carries what it should; a line that cannot send yet: a new offer (the caller) or asked for (the one called) –
  /// never a new connection.
  Future<bool> _putPicture(MeetCall c) async {
    final pc = c.pc;
    if (pc == null) return false;
    final m = _picture(c);
    if (!await pc.hasLine('video')) {
      if (m == null) return true;
      if (c.role == 'caller') {
        await pc.addLine('video');
      } else {
        await _askLine(c);
        if (!await pc.hasLine('video')) {
          c.note = 'noline';
          notifyListeners();
          return false;
        }
      }
    }
    final sending = await pc.putOn('video', m);
    if (m != null && !sending) {
      if (c.role == 'caller') {
        await _negotiate(c);
      } else {
        await _askLine(c);
      }
    }
    return true;
  }

  /// The caller: a PLAIN new offer on the same connection (no ICE restart), one at a time.
  Future<void> _negotiate(MeetCall c) async {
    final pc = c.pc;
    if (pc == null || c.ended) return;
    if (c.negBusy || pc.signaling != 'stable') {
      c.negAgain = true;
      return;
    }
    c.negBusy = true;
    c.negAgain = false;
    try {
      final o = await pc.offer();
      c.offerSdp = '${o['sdp']}';
      c.ov += 1;
      await _sendC(c, {'t': 'offer', 'sdp': c.offerSdp, 'ov': c.ov});
    } catch (_) {
      c.note = 'screen';
    } finally {
      c.negBusy = false;
    }
  }

  /// The one called: the caller offers again ('reneg' – a web / app of now; 'rejoin' after 2.5 s – one of before: its offer again).
  Future<bool> _askLine(MeetCall c) {
    final w0 = c.lineWait;
    if (w0 != null) return w0.future;
    final w = Completer<bool>();
    c.lineWait = w;
    unawaited(_sendC(c, {'t': 'reneg'}));
    Timer(const Duration(milliseconds: 2500), () {
      if (c.lineWait == w) unawaited(_sendC(c, {'t': 'rejoin'}));
    });
    return w.future.timeout(const Duration(seconds: 9), onTimeout: () {
      if (c.lineWait == w) c.lineWait = null;
      return false;
    });
  }

  Future<void> speaker(MeetCall c, bool on) async {
    c.speaker = on;
    await kit.speaker(on);
    notifyListeners();
  }

  /// The app opened (or came back) – a call that rang while it was closed (Firebase) or one that was on: picked up again.
  Future<void> recover() async {
    if (!on) return;
    Map<String, dynamic> s;
    try {
      s = await call_('state', const {});
    } catch (_) {
      return;
    }
    for (final x in (s['calls'] as List? ?? const [])) {
      if (x is! Map) continue;
      final id = '${x['call']}';
      final me = x['me'] is Map ? x['me'] as Map : const {};
      if (me['role'] != 'callee' || x['state'] == 'accepted' || x['state'] == 'connected' || _seen.contains(id)) continue;
      final caller = [for (final p in (x['members'] as List? ?? const [])) if (p is Map && p['role'] == 'caller') p];
      await _incoming({'call': id, 'kind': x['kind'], 'from': caller.isEmpty ? const {} : caller.first, 'ctopic': x['ctopic'], 'key': x['key']});
    }
  }
}
