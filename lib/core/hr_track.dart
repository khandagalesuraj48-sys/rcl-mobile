/* (3.149.0, rcl-hr step 20 – asked 20-11-2026: "saglet main location tracking pratek employee ch karaych aahe … bydefault saglenche on
 * asel"; his answer: "duety in zzal ki out prynt track aasel tya nantr nahi") HIS LOCATION, SHARED WITH HR WHILE HE IS ON DUTY.
 *   – Only from his IN to his OUT: HR's server says when (myTrack – on duty and not switched off for him today); Home asks it after
 *     every IN / OUT and whenever it is opened. The server keeps a point only inside a duty time – a point of before IN or after OUT is
 *     thrown away there too.
 *   – A point every 5 minutes; they wait on the phone (also with no network – a file of the app) and go in one call about every 5
 *     minutes (trackSend; each with its own number – sent twice, kept once).
 *   – NOTHING is shown inside the app (his decision of 20-11-2026: "user la samjle nahi pahije ki tyachi location track keli jatey …
 *     app madhe he samjnarach nahi … fkt ho hr and super admin la web warun disel") – no box, no card. But the PHONE ITSELF shows an
 *     indicator that the system does not let an app hide: Android a foreground-service notification (its words are plain "Attendance",
 *     no mention of HR or sharing) keeps the place coming while the app is in the background; an iPhone the "location" background mode
 *     (iOS shows its blue bar). This is why option 1 was chosen knowing the phone's own mark stays.
 *   – A driver with a vehicle (the Smart Log Book's GPS – vl_gps.dart – running): no second GPS; its places are used (the phone
 *     gives ONE stream of places to the whole app – ours lets go before the vehicle's starts, VlGps.before), and – as the vehicle's
 *     GPS sends only when the vehicle moves – a standing vehicle's place is asked once in 5 minutes.
 *   – Kept 30 days by HR, then deleted; never in a backup. Stopped at OUT, at sign-out, or when HR switches it off for him.
 *   – (3.197.0 – his brief "SKETCHLINE LION – URGENT PRODUCTION IMPROVEMENTS" §2: Android's "Attendance" mark showed without an IN) it runs
 *     ONLY while HR's server says he is on duty by the attendance page's own measure (rcl-hr myTrack – the same IN, shift, auto-out and
 *     20 hours as myAttend) and stops BY ITSELF at the end the server gave (`until`) – also with no network. The app opened again asks the
 *     server first; only with no network does what the phone kept count – and never after its end, another person's, or a day closed by
 *     its shift. A sign-in that ended (401), HR taken away (403 / none), "Sign out of HR", sign-out: stopped at once – the GPS first, then
 *     what waits is sent (his places stay on the phone under his name).
 *   – (3.271.0 – his words of 31-12-2026: "app chalu aso ki band aso, background madhe aso ki lock aso … location alich pahije") ON ANDROID THE PHONE'S OWN SERVICE
 *     DOES IT (track_kit.dart, TrackKit.kt) as soon as HR gives a key for the duty (`key` of myTrack): nothing of the GPS runs here then – this file only starts it, gives it
 *     the new end and stops it. Its notification says plainly that the location is on until OUT. No key / not started: the way of before, below. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';

import 'api.dart';
import 'hr_vault.dart';
import 'live_chan.dart';
import 'track_kit.dart';
import 'vl_gps.dart';

/// The HR call of his sign-in (hr_shell's hrCall): { action, … } → the answer.
typedef HrAsk = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

/// One point as HR's server takes it (rcl-hr trackSend).
Map<String, dynamic> trackPoint(Position p) => {
      'seq': p.timestamp.millisecondsSinceEpoch ~/ 1000,
      't': p.timestamp.toUtc().toIso8601String(),
      'lat': p.latitude,
      'lng': p.longitude,
      'acc': p.accuracy.isFinite ? double.parse(p.accuracy.toStringAsFixed(1)) : null,
      'speed': p.speed.isFinite && p.speed >= 0 ? double.parse(p.speed.toStringAsFixed(2)) : null,
      'mock': p.isMocked,
    };

/// Kept or not: one point in [every] (a little less, so that a point that comes a second early is not lost).
bool trackKeep(DateTime? lastKept, DateTime now, {Duration every = const Duration(minutes: 5)}) =>
    lastKept == null || now.difference(lastKept) >= every - const Duration(seconds: 15);

/// (3.187.0 – the security audit of 04-12-2026, M-07; his words: "preserve every pending … location record under its original
/// owner") WHOSE ARE THE PLACES NOT SENT YET? [file]: what the phone kept ({who, points}); [parked]: places put aside for their
/// owners ({who: [points]}); [who]: the person and site starting now. His own (and those of an app of before, which says nobody)
/// are his to send; ANOTHER person's are put aside under his name – never sent as this person's, never removed – and what was put
/// aside for THIS person before comes back to him.
({List<Map<String, dynamic>> mine, Map<String, dynamic> parked, bool changed}) trackSplit(Map file, Map parked, String who) {
  final pts = [for (final p in (file['points'] as List? ?? const [])) if (p is Map) p.cast<String, dynamic>()];
  final was = '${file['who'] ?? ''}', out = <String, dynamic>{for (final e in parked.entries) '${e.key}': e.value};
  var mine = pts, changed = false;
  if (was.isNotEmpty && who.isNotEmpty && was != who && pts.isNotEmpty) {
    final had = [for (final p in (out[was] as List? ?? const [])) if (p is Map) p.cast<String, dynamic>()];
    final all = [...had, ...pts];
    out[was] = all.length > 2000 ? all.sublist(all.length - 2000) : all;
    mine = [];
    changed = true;
  } else if (was.isNotEmpty && who.isNotEmpty && was != who) {
    mine = [];
  }
  if (who.isNotEmpty && out[who] is List) {
    mine = [for (final p in (out[who] as List)) if (p is Map) p.cast<String, dynamic>(), ...mine];
    out.remove(who);
    changed = true;
  }
  return (mine: mine, parked: out, changed: changed);
}

class HrTrack extends ChangeNotifier {
  HrTrack._();
  static final i = HrTrack._();

  /// (a test) no real GPS on a test computer: nothing is started, nothing is kept in a file
  @visibleForTesting
  static bool off = false;

  HrAsk? _ask;

  /// (3.187.0) the person and the site ("e-mail|site") whose places these are – written into the file with them
  String who = '';
  StreamSubscription<Position>? _sub;
  Timer? _send, _tick;
  DateTime? _lastKept;
  final List<Map<String, dynamic>> _q = [];
  bool _sending = false, _asked = false;

  /// (3.271.0) the phone's own service does it now; the key of this duty and HR's address (Android only)
  bool own = false;
  String _key = '', _url = '';
  Duration every = const Duration(minutes: 5);

  /// (3.197.0) when his duty ends by itself (HR's server: the shift's auto-out, or the IN's day / 20 hours) – the phone stops then
  DateTime? until;
  Timer? _end;

  /// (a test) the clock
  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  /// What Home shows: shared now or not; the last time places were sent; how many wait on the phone
  bool on = false;
  String state = 'off'; // off · on · no-permission · gps-off
  DateTime? sentAt;
  int waiting = 0;

  Future<File?> _file() async {
    if (off) return null;
    try {
      final d = await getApplicationSupportDirectory();
      return File('${d.path}/hr_track_queue.json');
    } catch (_) {
      return null;
    }
  }

  Future<void> _save() async {
    waiting = _q.length;
    notifyListeners();
    final f = await _file();
    if (f == null) return;
    try {
      // (3.187.0 – M-02 / M-07) sealed, and with whose they are; the phone's safe gives a fault: as before (plain) – never lost
      await f.writeAsString((await HrVault.sealText(_name, jsonEncode({'on': on, 'every_min': every.inMinutes, 'who': who, 'until': until?.millisecondsSinceEpoch, 'points': _q}), must: true))!);
    } catch (_) {/* the points stay in memory */}
  }

  Future<Map> _read() async {
    final f = await _file();
    if (f == null || !await f.exists()) return const {};
    try {
      final t = await HrVault.openText(_name, await f.readAsString());
      return t == null ? const {} : jsonDecode(t) as Map; // (sealed and not to be opened now: left as it is)
    } catch (_) {
      return const {};
    }
  }

  static const _name = 'hr_track_queue.json', _parkName = 'hr_track_parked.json';
  Future<File?> _parkFile() async {
    final f = await _file();
    return f == null ? null : File('${f.parent.path}/$_parkName');
  }

  Future<void> _load() async {
    final j = await _read(), pf = await _parkFile();
    Map parked = const {};
    try {
      if (pf != null && await pf.exists()) {
        final t = await HrVault.openText(_parkName, await pf.readAsString());
        if (t != null) parked = jsonDecode(t) as Map;
      }
    } catch (_) {/* nothing put aside is readable now: left as it is */}
    final r = trackSplit(j, parked, who);
    _q.addAll(r.mine);
    if (r.changed && pf != null) {
      try {
        await pf.writeAsString((await HrVault.sealText(_parkName, jsonEncode(r.parked), must: true))!);
      } catch (_) {
        // could not be put aside: another person's places are NOT taken over and NOT written over – this start keeps nothing new on file
      }
    }
  }

  /// The app opened again on the ERP's Home while he is on duty (by what this phone knows – ui/attend_strip.dart). (3.197.0) HR's server
  /// is asked first (sync); only when it cannot be reached does what was kept count – sharing that was on when the app was closed goes
  /// on, never after its end (`until`), never another person's.
  Future<void> resume(HrAsk ask, {String who = '', String url = ''}) async {
    if (on) {
      _ask = ask;
      return;
    }
    final j = await _read();
    if (j['on'] != true || on) return;
    // (3.187.0) it was ANOTHER person's sharing that was on when the app was closed: not his to go on with
    if (who.isNotEmpty && '${j['who'] ?? ''}'.isNotEmpty && '${j['who']}' != who) return;
    final u = j['until'] is num ? DateTime.fromMillisecondsSinceEpoch((j['until'] as num).toInt()) : null;
    if (u != null && !now().isBefore(u)) return; // (its duty ended by itself – also when the server cannot be asked)
    final said = await sync(ask, who: who, url: url);
    if (said != 'unknown' || on) return;
    if (who.isNotEmpty) this.who = who;
    _ask = ask;
    final m = j['every_min'];
    if (m is num && m >= 1) every = Duration(minutes: m.toInt());
    until = u;
    if (TrackKit.kit.there && await TrackKit.kit.running()) own = true; // (it went on by itself while the app was closed)
    await _start();
  }

  /// Asks HR whether his place is to be shared now (on duty by the attendance page's measure, not switched off for him today) – and
  /// starts or stops. 'on' / 'off' – what the server said; 'unknown' – no network (a phone already sharing goes on keeping the points
  /// until its end; they go when the network is back).
  Future<String> sync(HrAsk ask, {String who = '', String url = ''}) async {
    _ask = ask;
    if (url.isNotEmpty) _url = url;
    if (who.isNotEmpty && who != this.who) {
      if (on) await stop(send: false); // (another person's sharing still on in memory: ended – his places stay on file under his name)
      this.who = who;
    }
    Map<String, dynamic> r;
    try {
      r = await ask({'action': 'myTrack'});
    } catch (e) {
      if (_gone(e)) {
        await stop(send: false); // (his sign-in ended / HR taken away: nothing can say he is on duty – stopped; his places stay)
        return 'off';
      }
      _endCheck();
      return 'unknown';
    }
    final m = r['every_min'];
    if (m is num && m >= 1) every = Duration(minutes: m.toInt());
    if (r['ready'] == true && r['on'] == true) {
      _until(r['until']);
      if (until != null && !now().isBefore(until!)) {
        await stop();
        return 'off';
      }
      _key = '${r['key'] ?? ''}';
      await _startOwn();
      await _start();
      _endAt();
      return 'on';
    }
    if (!on && TrackKit.kit.there) unawaited(TrackKit.kit.stop()); // (the app opened anew: a service of before that has not heard it yet)
    await stop();
    return 'off';
  }

  /// the server's word that can never become true by waiting: the sign-in ended (401), HR not his here (403, 404), no HR (none)
  static bool _gone(Object e) => e is StateError || (e is ApiError && !e.noConnection && const {401, 403, 404}.contains(e.status));

  void _until(Object? v) {
    final ms = v is num ? v.toInt() : int.tryParse('${v ?? ''}');
    until = ms == null || ms <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// stops by itself at its end – also with no network (the server's word is not needed for that)
  void _endAt() {
    _end?.cancel();
    _end = null;
    final u = until;
    if (!on || u == null) return;
    final d = u.difference(now());
    _end = Timer(d.isNegative ? Duration.zero : d, () => unawaited(stop()));
  }

  void _endCheck() {
    final u = until;
    if (on && u != null && !now().isBefore(u)) unawaited(stop());
  }

  /// (3.271.0) the phone's own service – also when it runs already (the new key and end). It could not start: the way of before.
  Future<void> _startOwn() async {
    final u = until;
    if (off && identical(TrackKit.kit.runtimeType, TrackKit)) return;
    if (!TrackKit.kit.there || _key.isEmpty || _url.isEmpty || u == null) return;
    if (!off && !await _mayPlace()) return;
    final ok = await TrackKit.kit.start(key: _key, url: '$_url/api/track', until: u, every: every.inMinutes);
    if (ok && on && !own) {
      // (it ran the way of before in this opening: that one lets go)
      VlGps.taps.remove(_got);
      VlGps.before.remove(_yield);
      await _yield();
      _tick?.cancel();
      _tick = null;
    }
    final had = own;
    own = ok || (own && await TrackKit.kit.running());
    if (had && !own && on) on = false; // (the phone's service is not to be had any more: the way of before starts, below)
  }

  /// the location allowed for the app (asked once a duty, as before)
  Future<bool> _mayPlace() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied && !_asked) {
        _asked = true;
        p = await Geolocator.requestPermission();
      }
      return p == LocationPermission.always || p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  Future<void> _start() async {
    if (on) return;
    on = true;
    _q.clear();
    await _load();
    await _save(); // (kept: on – for the app opened again, resume)
    if (off || own) {
      state = 'on';
      if (own && _q.isNotEmpty) unawaited(flush()); // (what waited from the way of before)
      notifyListeners();
      return;
    }
    VlGps.taps.add(_got); // (a driver with a vehicle: the Smart Log Book's GPS gives the places)
    VlGps.before.add(_yield);
    if (!VlGps.i.on) await _stream();
    _send = Timer.periodic(every, (_) => flush());
    // every minute: the vehicle's GPS started / ended – no second GPS, or ours again
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _check());
    _endAt();
    notifyListeners();
  }

  Future<void> _check() async {
    _endCheck(); // (3.197.0) its end passed (the phone was asleep): stopped
    if (!on || off) return;
    if (VlGps.i.on) {
      await _yield();
      // the vehicle's GPS sends a place only when the vehicle moves (10 m): standing still, his place is asked once in 5 minutes
      final l = _lastKept;
      if (l == null || DateTime.now().difference(l) >= every - const Duration(seconds: 15)) {
        try {
          _got(await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 30))));
        } catch (_) {/* no place now: asked again in a minute */}
      }
    } else if (_sub == null || (state == 'gps-off' && await _gpsOn())) {
      // ours again (the vehicle's ended; the location was not allowed; the phone's location switched on again)
      await _yield();
      await _stream();
    }
  }

  Future<bool> _gpsOn() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Our own GPS lets go (the vehicle's starts – VlGps.before; or it runs already)
  Future<void> _yield() async {
    final x = _sub;
    _sub = null;
    await x?.cancel();
  }

  Future<void> _stream() async {
    try {
      final gps = await Geolocator.isLocationServiceEnabled();
      var p = await Geolocator.checkPermission();
      // (asked once a duty – not again every minute; allowed later in the phone's settings: found at the next minute)
      if (p == LocationPermission.denied && !_asked) {
        _asked = true;
        p = await Geolocator.requestPermission();
      }
      state = gps ? 'on' : 'gps-off';
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        state = 'no-permission';
        notifyListeners();
        return;
      }
      final LocationSettings ls = Platform.isAndroid
          ? AndroidSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 0,
              intervalDuration: every,
              // (his decision of 20-11-2026) the system forces a notification for a background-location service; its words are made
              // plain "Attendance" with no mention of HR, location-sharing or tracking, so it tells the employee nothing
              foregroundNotificationConfig: const ForegroundNotificationConfig(
                notificationTitle: 'Attendance',
                notificationText: 'Your attendance for today is on.',
                notificationChannelName: 'Attendance',
                enableWakeLock: false,
                setOngoing: true,
              ),
            )
          : Platform.isIOS
              ? AppleSettings(accuracy: LocationAccuracy.high, distanceFilter: 0, activityType: ActivityType.other, pauseLocationUpdatesAutomatically: false, allowBackgroundLocationUpdates: true, showBackgroundLocationIndicator: true)
              : const LocationSettings(accuracy: LocationAccuracy.high);
      _sub = Geolocator.getPositionStream(locationSettings: ls).listen(_got, onError: (_) {
        state = 'gps-off';
        notifyListeners();
      });
    } catch (_) {
      state = 'gps-off';
    }
    notifyListeners();
  }

  void _got(Position p) {
    if (!on) return;
    if (state != 'on') {
      state = 'on';
      notifyListeners();
    }
    if (!trackKeep(_lastKept, p.timestamp, every: every)) return;
    _lastKept = p.timestamp;
    _q.add(trackPoint(p));
    if (_q.length > 2000) _q.removeRange(0, _q.length - 2000); // (a phone off the network for days: the newest kept)
    _save();
  }

  /// (a test) a place from the phone, as the GPS would give it
  @visibleForTesting
  void take(Position p) => _got(p);

  /// Sends what waits (one call; at most 500 points – the rest at the next one). Nothing sent: kept for later.
  /// (3.222.0) the app's own sending – never counted for the screen on top (core/live_chan.dart)
  Future<void> flush() => LiveChan.quietly(_flushNow);

  Future<void> _flushNow() async {
    final ask = _ask;
    if (ask == null || _sending || _q.isEmpty) return;
    _sending = true;
    final pts = _q.take(500).toList();
    try {
      final r = await ask({'action': 'trackSend', 'points': pts});
      _q.removeRange(0, pts.length);
      sentAt = DateTime.now();
      await _save();
      if (r['on'] == false) {
        await stop(send: false); // OUT marked (elsewhere), its day closed by itself, or HR switched it off for him today
      } else if (on && r.containsKey('until')) {
        _until(r['until']);
        _endAt();
      }
    } catch (e) {
      // no network / too many: they wait; the server refused them for good (not his any more): let go
      if (e is ApiError && !e.noConnection && e.status >= 400 && e.status < 500 && !const {401, 408, 429}.contains(e.status)) {
        _q.clear();
        await _save();
      }
      // (3.197.0) his sign-in ended or HR is not his any more: the GPS stops – what waits stays on the phone under his name
      if (_gone(e) && on) {
        _sending = false;
        await stop(send: false);
      }
      _endCheck();
    } finally {
      _sending = false;
    }
  }

  /// OUT, sign-out, or switched off: (3.197.0) the GPS stops FIRST – Android's mark goes at once, a slow network never keeps it – then
  /// what waits is sent once more.
  Future<void> stop({bool send = true}) async {
    if (own) await TrackKit.kit.stop(send: true); // (each place goes with the key of its own duty – never as another person's)
    own = false;
    _key = '';
    if (!on && _q.isEmpty) return;
    VlGps.taps.remove(_got);
    VlGps.before.remove(_yield);
    await _yield();
    _send?.cancel();
    _tick?.cancel();
    _end?.cancel();
    _send = null;
    _tick = null;
    _end = null;
    _lastKept = null;
    _asked = false;
    final was = on;
    on = false;
    until = null;
    state = 'off';
    if (was) notifyListeners();
    if (send) await flush();
    await _save(); // (kept: off; what could not be sent waits for the next duty)
  }
}
