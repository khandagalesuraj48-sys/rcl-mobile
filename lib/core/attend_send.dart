/* (3.255.0 – his order of 26-12-2026 "PRIORITY 0 — ATTENDANCE IN/OUT PROTECTION": "Duplicate punch आणि punch missing होऊ नये … Internet बंद झाल्यास विद्यमान
 * offline punch सुरक्षित ठेव आणि network आल्यावर automatically sync कर … Server confirmation मिळाल्यावरच Attendance successful दाखव")
 * ONE WAY FOR A PUNCH TO THE SERVER, whichever page it came from, and nothing of it lost on the way:
 *   – every step (the photo's address, the photo, the face, the punch) is sent again by itself when HR was busy or no answer came (punchAgain) – before,
 *     only the punch itself was; always the SAME punch number: HR keeps one number once;
 *   – a punch leaves the phone only when HR has it, or HR refused THIS punch by a rule (punchRefused). HR busy, the gateway's 502 / 504, a fault of the
 *     server, the sign-in ended: it stays, sealed, exactly as taken. Before, a kept punch was removed at any answer but "no network" – so it could be lost;
 *   – a punch from OUTSIDE is kept with its reason, photos and voice (AttendStore.outside) and goes with them – before, it was gone when HR did not answer;
 *   (3.262.1 – his order of 28-12-2026 "Attendance Hotfix": "Never delete a pending punch due to temporary server, network, photo or upload errors … only after
 *     confirmed HR acceptance or a definitive attendance-rule rejection. Persist the rejection reason") NOTHING COUNTS A PUNCH OUT any more: five faults of
 *     the server used to remove it. It goes only when HR's answer CARRIES the punch, or a rule of HR said no – and that no is written on the phone first
 *     (AttendStore.refuse). An answer without HR's own code (a gateway's 403 / 404) says nothing about the punch. No photo on the phone (his camera is
 *     switched off): sent without one – HR decides. One that HR cannot take for hours does not hold his next press (setAside).
 *   – what waits is sent by itself: when the page or HR Home reads, when the app comes back to the front, and every 20 s – a minute while one of them is
 *     open (AttendSync). It is shown as WAITING, never as marked, until HR said so.
 * NOT CHANGED (his decision of 21-11-2026, "offline punch not allow"): no network when he presses = nothing is taken. The rules are the server's. */
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'api.dart' show ApiError, Keep;
import 'attend.dart';
import 'attend_remind.dart' show KeptAlert;
import 'net.dart' show NetMonitor;

typedef HrAsk = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

/// Did HR refuse this very punch by a rule? Only then the phone lets go of it. [live]: his press of this moment – he is told why and presses again when it is
/// put right (his papers, a company policy); a punch that WAITED for the network stays for these two and goes when he has put them right.
bool punchRefused(ApiError e, {bool live = false}) {
  if (e.status < 400 || e.status >= 500 || e.status == 401 || e.status == 402 || e.status == 408 || e.status == 429) return false; // no answer, HR busy, a fault, the sign-in
  if (e.code.isEmpty || _door.contains(e.code)) return false; // (3.262.1) no code: not HR's word about this punch
  return live || !const {'docs', 'policy', 'selfie', 'voice'}.contains(e.code); // (selfie, voice: "did not arrive" – sent again)
}

/// refused at the DOOR (the sign-in, the ticket, HR busy, the photo's place) – nothing said about the punch
const _door = {'net', 'busy', 'later', 'photo', 'file', 'session', 'ticket', 'signin', 'site', 'tabsite', 'off', 'super', 'noaccess', 'mustchange', 'otponly', 'wrong', 'paused'};

/// Everything one sending needs: HR's door, the face check's door, the photo's place, the phone's safe (its own key), the punches kept on the phone.
class AttendSender {
  AttendSender({required this.ask, required this.face, required this.put, required this.keep, required this.store, this.outsideProof});
  final HrAsk ask, face;
  final Future<void> Function(String url, List<int> jpg) put;
  final Keep keep;
  final AttendStore store;

  /// (3.255.0) sends the kept proof of a punch from outside to its place → the punch's "outside" part; [sent]: what already arrived (not sent twice)
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> kept, Map<String, String> sent)? outsideProof;

  /// the numbers being sent this moment (also after the page was left): never a second sending of the same punch beside the first – and no new press meanwhile
  static final Set<String> going = {};

  /// One punch to the server. [live]: just taken, the network was there. [early]: the photo's address, asked while the selfie was taken. [again]: told before
  /// each new try (its number; no answer = the internet, else HR busy). [heard]: HR answered something – his press began with the network. Throws ApiError – punchRefused says whether the punch is to be let go.
  Future<Map<String, dynamic>> send(KeptPunch p, {required bool live, Map? me, bool faceOn = false, bool photo = true, Future<Map<String, dynamic>>? early, void Function(int n, bool noAnswer)? again, void Function()? heard}) async {
    if (!going.add(p.cid)) throw ApiError('This punch is being sent already.', code: 'busy', status: 503);
    var noPhoto = !photo; // (3.262.1) none on the phone and none at HR – his camera is switched off: HR says whether it needs one
    try {
      if (photo) {
        var first = early;
        var dead = false; // no answer to the address asked at his press, and none now: there is no network – said at once, not after four tries
        await _tries(again, stop: () => dead, () async {
          Map<String, dynamic>? u;
          final e = first;
          first = null;
          if (e != null) {
            try {
              u = await e;
            } on ApiError catch (x) {
              dead = x.code == 'net'; // (asked again now)
            }
          }
          u ??= await ask({'action': 'selfieUrl', 'client_id': p.cid});
          heard?.call();
          dead = false;
          if (u['there'] == true) return; // the server has it (also when the answer to the photo was lost)
          final Uint8List? jpg = await store.photo(p.cid);
          if (jpg == null) {
            noPhoto = true;
            return;
          }
          await put('${u['url']}', jpg);
        });
        // (3.111.0) the site asks for the face: this punch's own photo is compared with his registered face – not his: refused here, nothing is saved
        if (faceOn && !noPhoto) await _tries(again, () => face({'action': 'faceCheck', 'client_id': p.cid}));
      }
      // from outside his work place: the reason with its photos and voice, as kept with the punch
      final kept = outsideProof == null ? null : await store.outside(p.cid), sent = <String, String>{};
      final outside = kept == null ? null : await _tries(again, () => outsideProof!(kept, sent));
      // (3.136.0, rcl-hr step 16) the phone's own proof for this very punch – only when the HR server asks for it
      final pj = me?['integrity'] is Map ? (me!['integrity'] as Map)['project'] : null;
      final proof = pj is num && pj > 0 ? await AttendKit.kit.integrity(pj.toInt(), 'rcl-punch|${p.cid}') : '';
      final body = {...p.body(live: live, key: await attendKey(keep), proof: proof, hw: (await AttendKit.kit.info())['hw'] ?? '').cast<String, dynamic>(), if (outside != null) 'outside': outside, 'pol': 1}; // (3.134.0) with the phone's own key; (3.160.0) from outside: the reason and the proof
      var r = <String, dynamic>{};
      try {
        r = await _tries(again, () => ask(body));
      } on ApiError catch (e) {
        // (3.262.1) one that waited, and the face check is asked at his site since: checked now with its own photo – not refused for a check nobody made
        if (live || faceOn || noPhoto || e.code != 'face') rethrow;
        await _tries(again, () => face({'action': 'faceCheck', 'client_id': p.cid}));
        r = await _tries(again, () => ask(body));
      }
      if (r['punch'] is! Map) throw ApiError('HR did not confirm this punch.', status: 503, code: 'busy'); // (3.262.1) only an answer that carries the punch is a yes
      return r;
    } on ApiError catch (e) {
      if (e.status > 0) heard?.call();
      // HR needs its photo and there is none anywhere: a clear no (it can never be sent) – with HR's own words
      if (!live && noPhoto && e.code == 'selfie' && e.status == 400) throw ApiError(e.message, status: 400, code: 'nophoto', data: e.data);
      rethrow;
    } finally {
      going.remove(p.cid);
    }
  }

  // (3.238.0) HR busy / the gateway gave up / no answer: the SAME again, by itself – at most kPunchTries more, longer apart each time
  Future<T> _tries<T>(void Function(int, bool)? again, Future<T> Function() go, {bool Function()? stop}) async {
    for (var n = 0;; n++) {
      try {
        return await go();
      } on ApiError catch (e) {
        if (n >= kPunchTries || (e.code == 'net' && stop != null && stop()) || !(punchAgain(e) || const {'later', 'photo', 'file'}.contains(e.code))) rethrow;
        again?.call(n + 1, e.code == 'net');
        await Future<void>.delayed(punchWait(n));
      }
    }
  }
}

/// WHAT WAITS ON THE PHONE goes by itself. HR Home and the attendance page listen: told when something was settled (they read the day again).
class AttendSync extends ChangeNotifier {
  static AttendSync i = AttendSync();

  /// his punches that HR has not confirmed yet – shown as waiting, never as marked
  List<KeptPunch> waiting = const [];

  /// what HR refused of them, in words – (3.262.1) kept on the phone (AttendStore.refuse): said also after the app was closed, for two days
  List<String> refused = const [];

  /// why the first of them waits when it is not the network: HR's own words (his papers, a policy)
  String why = '';

  AttendSender? _s;
  Map? _me;
  bool _faceOn = false, _on = false;
  Timer? _t;
  int _n = 0;
  final Map<String, int> _faults = {};

  /// (3.262.1) HR could not take this one again and again, for hours (a fault of the server for this very punch): it stays on the phone and is still sent – but it
  /// holds neither the ones after it nor his next press. (Before, it was removed after five faults.) Not sooner: an OUT pressed minutes after an IN helps nobody.
  static const kAsideFaults = 5, kAsideAfter = Duration(hours: 2);
  bool setAside(KeptPunch p) {
    final at = DateTime.tryParse(p.atDevice);
    return (_faults[p.cid] ?? 0) >= kAsideFaults && at != null && AttendKit.kit.now() - at.millisecondsSinceEpoch >= kAsideAfter.inMilliseconds;
  }

  /// does something that waits hold his next press?
  bool holds(List<KeptPunch> kept) => kept.any((p) => !setAside(p));

  /// Sends what waits, in its order. → true when something was settled (HR has it, or refused it).
  Future<bool> run(AttendSender s, {Map? me, bool faceOn = false}) async {
    _s = s;
    _me = me ?? _me;
    _faceOn = faceOn;
    if (_on) return false;
    _on = true;
    var settled = false;
    why = '';
    try {
      for (final p in await s.store.kept()) {
        if (AttendSender.going.contains(p.cid)) continue; // his press of this moment
        try {
          final r = await s.send(p, live: false, me: _me, faceOn: _faceOn);
          await s.store.remove(p.cid);
          await s.store.patch({'punches': r['punches'], 'next': r['next'], 'phone': 'this'});
          _faults.remove(p.cid);
          settled = true;
        } on ApiError catch (e) {
          if (!punchRefused(e)) {
            if (e.status == 500 || const {'photo', 'file', 'selfie', 'voice'}.contains(e.code)) _faults[p.cid] = (_faults[p.cid] ?? 0) + 1; // (only counted – nothing is removed for it)
            if (e.code == 'docs' || e.code == 'policy') why = e.message;
            if (setAside(p)) continue;
            break; // not now: it and the ones after it wait, in their order
          }
          await s.store.refuse(p, e.message, e.code); // the reason first, then it leaves
          _faults.remove(p.cid);
          settled = true;
        }
      }
    } catch (_) {
      // (a file that could not be read: it stays, tried again)
    } finally {
      _on = false;
    }
    await look(s, me: _me, faceOn: _faceOn);
    if (settled) _n = 0;
    if (settled && hasListeners) notifyListeners();
    return settled;
  }

  /// What waits now, read from the phone – and the next try planned while somebody looks.
  Future<List<KeptPunch>> look(AttendSender s, {Map? me, bool faceOn = false}) async {
    _s = s;
    _me = me ?? _me;
    _faceOn = faceOn;
    waiting = [for (final p in await s.store.kept()) if (!AttendSender.going.contains(p.cid)) p];
    refused = await s.store.refusedWords();
    final w = waiting.isEmpty ? null : waiting.first;
    unawaited(KeptAlert.set(w?.cid ?? '', w?.kind ?? '', w == null ? '' : indiaTime(w.atDevice))); // (the app may be closed now: the phone says it)
    _plan();
    return waiting;
  }

  /// (3.262.1) HIS DAY COULD NOT BE READ (HR has a fault, no network – also right after the app was opened again): what waits is shown and its next try planned all
  /// the same, with what HR said last of his site (the face check). Nothing read before: at the next reading.
  Future<void> wait(AttendSender? s, AttendStore store) async {
    if (s == null || (await store.kept()).isEmpty) return;
    final last = await store.last();
    if (last == null) return;
    await look(s, me: last, faceOn: last['face'] == true); // (the listeners are not told: they would read his day again at once, for nothing)
  }

  /// (3.262.1) nothing waits: only what HR refused lately is read from the phone (the page says it also after the app was opened again)
  Future<void> readRefused(AttendStore store) async => refused = await store.refusedWords();

  void _plan([Duration? soon]) {
    _t?.cancel();
    _t = null;
    if (waiting.isEmpty) {
      _n = 0;
      return;
    }
    if (!hasListeners) return;
    final base = const [20, 40, 60][math.min(_n, 2)];
    _t = Timer(soon ?? Duration(milliseconds: base * 1000 + math.Random().nextInt(base * 250)), _tick); // (a little chance: many phones must not knock together)
  }

  Future<void> _tick() async {
    _t = null;
    final s = _s, st = WidgetsBinding.instance.lifecycleState;
    if (s == null || !hasListeners) return;
    if (st != null && st != AppLifecycleState.resumed) return _plan(); // (coming back to the front reads and sends at once)
    await NetMonitor.i.checkInternet(every: const Duration(seconds: 5));
    if (!hasListeners) return;
    if (NetMonitor.i.internetWorks == false) return _plan(const Duration(seconds: 8)); // no internet on this phone: our server is not asked
    _n++;
    await run(s, me: _me, faceOn: _faceOn);
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _t?.cancel();
      _t = null;
    }
  }
}
