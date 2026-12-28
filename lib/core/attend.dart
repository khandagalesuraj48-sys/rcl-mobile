/* (3.103.0, asked 12-11-2026) HR ATTENDANCE on the phone – what the screen (screens/attendance.dart) stands on. The server
 * (rcl-hr, lib/act_attend.js) decides everything again; the phone only never offers what the server would refuse:
 *   • each person for himself, TODAY only;
 *   • only INSIDE one of his work places ("GEOFENCE BAHER KAHICH NHI HONAR") – a point with its metres, an area, or along the road;
 *   • from ONE phone (this phone's own number goes with every punch);
 *   • not with Developer Options ON, not with a made-up location – only attendance is stopped, the rest of the app works;
 *   • a selfie with every punch – proof only, nothing reads it;
 *   • no network: the punch is KEPT ON THE PHONE exactly as taken (place, the phone's clocks, the photo) and sent when the network
 *     is back, with its own number – sent twice, saved once. The punch is never made again from new readings.
 * The pieces that touch the phone itself (its number, Developer Options, its counter since switch-on, GPS, files) are in AttendKit –
 * a test puts its own in its place. */
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import 'api.dart' show ApiError, Keep;
import 'gps_fast.dart';
import 'hr_vault.dart';
import 'iphone.dart';

const _rad = math.pi / 180, _earth = 6371008.8;

/// Metres between two points.
double geoDist(double aLat, double aLng, double bLat, double bLng) {
  final dLat = (bLat - aLat) * _rad, dLng = (bLng - aLng) * _rad;
  final s = math.pow(math.sin(dLat / 2), 2) + math.cos(aLat * _rad) * math.cos(bLat * _rad) * math.pow(math.sin(dLng / 2), 2);
  return 2 * _earth * math.asin(math.min(1.0, math.sqrt(s)));
}

List<double> _xy(double oLat, double oLng, double lat, double lng) => [(lng - oLng) * _rad * _earth * math.cos(oLat * _rad), (lat - oLat) * _rad * _earth];

/// Metres from a point to the piece of line a–b.
double geoDistSeg(double lat, double lng, List<double> a, List<double> b) {
  final e = _xy(a[0], a[1], b[0], b[1]), p = _xy(a[0], a[1], lat, lng), len = e[0] * e[0] + e[1] * e[1];
  final t = len == 0 ? 0.0 : math.max(0.0, math.min(1.0, (p[0] * e[0] + p[1] * e[1]) / len));
  final dx = p[0] - t * e[0], dy = p[1] - t * e[1];
  return math.sqrt(dx * dx + dy * dy);
}

bool geoInPolygon(double lat, double lng, List<List<double>> pts) {
  var inside = false;
  for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    final yi = pts[i][0], xi = pts[i][1], yj = pts[j][0], xj = pts[j][1];
    if ((yi > lat) != (yj > lat) && lng < (xj - xi) * (lat - yi) / (yj - yi) + xi) inside = !inside;
  }
  return inside;
}

double _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? double.nan;

/// One of his work places, as the server gave it (myAttend).
class WorkPlace {
  WorkPlace(this.id, this.name, this.kind, this.shape, this.lat, this.lng, this.radius, this.points, {this.canIn = true, this.canOut = true});
  final String id, name, kind, shape;
  final double lat, lng, radius;
  final List<List<double>> points;

  /// (3.135.0, rcl-hr step 15) whether he may mark IN / OUT here (a server of before: both)
  final bool canIn, canOut;
  bool may(String kind) => kind == 'out' ? canOut : canIn;

  static WorkPlace? fromJson(Object? j) {
    if (j is! Map || '${j['id'] ?? ''}'.isEmpty) return null;
    final pts = <List<double>>[];
    for (final p in (j['points'] as List? ?? const [])) {
      if (p is List && p.length >= 2) pts.add([_num(p[0]), _num(p[1])]);
    }
    return WorkPlace('${j['id']}', '${j['name'] ?? ''}', '${j['kind'] ?? ''}', '${j['shape'] ?? 'circle'}', _num(j['lat']), _num(j['lng']), _num(j['radius_m']), pts, canIn: j['can_in'] != false, canOut: j['can_out'] != false);
  }

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'kind': kind, 'shape': shape, 'lat': lat.isNaN ? null : lat, 'lng': lng.isNaN ? null : lng, 'radius_m': radius.isNaN ? null : radius, 'points': points, 'can_in': canIn, 'can_out': canOut};
}

/// Where a point is for one place: inside, or how many metres outside its edge.
class PlaceHit {
  PlaceHit(this.place, this.inside, this.distance);
  final WorkPlace place;
  final bool inside;
  final int distance;
}

PlaceHit placeCheck(WorkPlace p, double lat, double lng) {
  if (p.shape == 'circle') {
    final d = geoDist(lat, lng, p.lat, p.lng);
    return PlaceHit(p, d <= p.radius, math.max(0, (d - p.radius).round()));
  }
  if (p.shape == 'polygon') {
    if (p.points.length < 3) return PlaceHit(p, false, 1 << 30);
    if (geoInPolygon(lat, lng, p.points)) return PlaceHit(p, true, 0);
    var m = double.infinity;
    for (var i = 0; i < p.points.length; i++) {
      m = math.min(m, geoDistSeg(lat, lng, p.points[i], p.points[(i + 1) % p.points.length]));
    }
    return PlaceHit(p, false, m.round());
  }
  if (p.points.length < 2) return PlaceHit(p, false, 1 << 30);
  var m = double.infinity;
  for (var i = 0; i + 1 < p.points.length; i++) {
    m = math.min(m, geoDistSeg(lat, lng, p.points[i], p.points[i + 1]));
  }
  return PlaceHit(p, m <= p.radius, math.max(0, (m - p.radius).round()));
}

/// The best of his places: the one he is inside, else the nearest edge; null = he has no place.
PlaceHit? nearestPlace(List<WorkPlace> places, double lat, double lng) {
  PlaceHit? best;
  for (final p in places) {
    final c = placeCheck(p, lat, lng);
    if (best == null || (c.inside && !best.inside) || (c.inside == best.inside && c.distance < best.distance)) best = c;
  }
  return best;
}

/// Where the phone says it is.
class AttendFix {
  AttendFix(this.lat, this.lng, this.acc, {this.mocked = false, this.age = 0});
  final double lat, lng, acc;
  final bool mocked;

  /// (3.171.0 patch 1) how old the reading was when the phone gave it, in ms (the phone's own reading of a moment ago: up to 15 s)
  final int age;
}

/// (3.117.0, his word of 13-11-2026: "app chalu kel kel lagech app fetch krel user location") WHERE HE IS, READ AHEAD: the
/// attendance app reads the phone's place as soon as it opens (and again while its Home is on the screen), so that IN / OUT
/// need not wait for it. A reading is used for a punch only while it is young ([fresh]); an old one is read again. The rules
/// of a punch (inside his work place, exact enough, not a made-up location) are checked on it exactly as on a fresh reading.
class AttendWhere extends ChangeNotifier {
  AttendWhere._();
  static final AttendWhere i = AttendWhere._();

  AttendFix? fix;
  int at = 0; // the phone's clock at the reading

  /// '' – read (or not asked yet); 'off' – the phone's location is switched off; else why it could not be read
  String problem = '';
  bool busy = false;

  /// (3.171.0 patch 1) a reading going on is shared: who asks meanwhile waits for it – no second reading beside it
  Future<void>? _run;
  Future<void> read() => _run ??= _read().whenComplete(() => _run = null);

  Future<void> _read() async {
    busy = true;
    notifyListeners();
    try {
      if (!await AttendKit.kit.gpsOn()) {
        problem = 'off';
        fix = null;
      } else {
        final f = await AttendKit.kit.where();
        fix = f;
        at = AttendKit.kit.now() - f.age; // (3.171.0 patch 1) the time of the reading itself
        problem = '';
      }
    } on AttendProblem catch (e) {
      problem = e.code.isEmpty ? 'gps' : e.code;
      fix = null;
    } catch (_) {
      problem = 'gps';
      fix = null;
    }
    busy = false;
    notifyListeners();
  }

  /// The reading, while it is not older than [ms] (a punch is for where he stands now).
  AttendFix? fresh([int ms = 20000]) {
    final f = fix, age = AttendKit.kit.now() - at;
    return f != null && age >= 0 && age <= ms ? f : null;
  }

  /// The attendance app is closed: nothing of the reading stays.
  void clear() {
    fix = null;
    at = 0;
    problem = '';
    busy = false;
  }
}

/// Why a punch cannot be taken now – said to the person as it is.
class AttendProblem implements Exception {
  AttendProblem(this.en, this.mr, [this.code = '']);
  final String en, mr, code;
  @override
  String toString() => en;
}

/// (3.238.0 – the morning's 504s of 18-12-2026, his words: "attendace sign in and sign out fix kr … most importanat") A PUNCH IS SENT AGAIN BY ITSELF
/// when HR was too busy (503 "busy"), the gateway gave up (502 / 504) or no answer came ('net'): with the SAME punch number – the server keeps a
/// punch with one number once (its answer then says "again"), so it is never marked twice. Never after the server said no (a refusal is final).
bool punchAgain(ApiError e) => e.status == 502 || e.status == 503 || e.status == 504 || e.code == 'net' || e.code == 'busy';

/// How long before the next try: 1.5 s, 3 s, 6 s – each with up to a quarter more by chance, so that many phones do not knock again together.
Duration punchWait(int n, [math.Random? r]) {
  final base = 1500 * (1 << n.clamp(0, 4));
  return Duration(milliseconds: base + (r ?? math.Random()).nextInt(base ~/ 4 + 1));
}

/// At most this many tries more after the first.
const kPunchTries = 3;

/// A punch number of the phone's own (24 letters and digits): the server keeps a punch with the same number once.
String newPunchId([math.Random? r]) {
  final rnd = r ?? math.Random.secure();
  const hex = '0123456789abcdef';
  return [for (var i = 0; i < 24; i++) hex[rnd.nextInt(16)]].join();
}

/// The camera's picture made small for the proof (the longer side 720, a JPEG well under 1 MB). null = not a picture.
Uint8List? smallJpg(Uint8List raw) {
  final im = img.decodeImage(raw);
  if (im == null) return null;
  final up = img.bakeOrientation(im);
  final big = math.max(up.width, up.height);
  final small = big > 720 ? img.copyResize(up, width: up.width >= up.height ? 720 : null, height: up.height > up.width ? 720 : null) : up;
  var out = img.encodeJpg(small, quality: 72);
  if (out.length > 900000) out = img.encodeJpg(small, quality: 45);
  return Uint8List.fromList(out);
}

/// A punch kept on the phone until the server has it (the photo beside it as <cid>.jpg).
class KeptPunch {
  KeptPunch({required this.cid, required this.kind, required this.lat, required this.lng, required this.acc, required this.atDevice, required this.place, this.elapsed, this.anchorServer, this.anchorElapsed, this.anchorSig = '', this.deviceId = '', this.model = '', this.os = ''});
  final String cid, kind, place, atDevice, deviceId, model, os;
  /// (3.134.0, rcl-hr step 14) the server's seal of [anchorServer] – it proves that time is really the server's
  final String anchorSig;
  final double lat, lng, acc;
  final int? elapsed, anchorServer, anchorElapsed;

  Map<String, Object?> toJson() => {'cid': cid, 'kind': kind, 'lat': lat, 'lng': lng, 'acc': acc, 'at_device': atDevice, 'place': place, 'elapsed': elapsed, 'anchor_server': anchorServer, 'anchor_elapsed': anchorElapsed, 'anchor_sig': anchorSig, 'device_id': deviceId, 'model': model, 'os': os};

  static KeptPunch? fromJson(Object? j) {
    if (j is! Map || '${j['cid'] ?? ''}'.length < 16) return null;
    int? n(Object? v) => v is num ? v.toInt() : null;
    return KeptPunch(cid: '${j['cid']}', kind: '${j['kind']}' == 'out' ? 'out' : 'in', lat: _num(j['lat']), lng: _num(j['lng']), acc: _num(j['acc']), atDevice: '${j['at_device'] ?? ''}', place: '${j['place'] ?? ''}',
        elapsed: n(j['elapsed']), anchorServer: n(j['anchor_server']), anchorElapsed: n(j['anchor_elapsed']), anchorSig: '${j['anchor_sig'] ?? ''}', deviceId: '${j['device_id'] ?? ''}', model: '${j['model'] ?? ''}', os: '${j['os'] ?? ''}');
  }

  /// What the server is sent for it. [live]: taken with the network, sent at once – the server's own clock counts; else it was
  /// kept: the phone's clocks go with it and the server works out its moment (or keeps it for the HR Admin to look at).
  /// [key]: the phone's own key (attendKey) – read from the phone's safe when it is sent, never kept in the punch's file.
  /// [proof]: (3.136.0) the phone's Play Integrity token for this punch ('' = none) – asked when it is sent.
  /// [hw]: (27-11-2026) the phone's DRM number (AttendKit.info's `hw`) – the same phone for every app of it ('' = none).
  Map<String, Object?> body({required bool live, String key = '', String proof = '', String hw = ''}) => {
        'action': 'punch',
        'client_id': cid,
        'kind': kind,
        'lat': lat,
        'lng': lng,
        'accuracy_m': acc,
        'device': {'id': deviceId, 'model': model, 'os': os, if (key.isNotEmpty) 'key': key, if (hw.isNotEmpty) 'hw': hw},
        'dev_options': false,
        'mock': false,
        'at_device': atDevice,
        if (!live) ...{'offline': true, 'anchor_server': anchorServer, 'anchor_elapsed': anchorElapsed, 'elapsed': elapsed, if (anchorSig.isNotEmpty) 'anchor_sig': anchorSig},
        if (proof.isNotEmpty) 'integrity_token': proof,
      };
}

/// (3.134.0, rcl-hr step 14 – the audit's "the device id comes from the app") THE PHONE'S OWN KEY for attendance: made once, at
/// random, and kept in the phone's safe (Android Keystore / iOS Keychain – [keep]); it stays when he signs out. The HR server keeps
/// only its fingerprint, so another phone that copies this phone's id has not got it. (Removing the app removes the key: the HR
/// Admin then releases the phone as for a new one – only once the Super Admin has switched the check on.)
const kAttendKey = 'hr_device_key';
Future<String> attendKey(Keep keep, [math.Random? r]) async {
  try {
    final had = (await keep.read(kAttendKey)) ?? '';
    if (had.length >= 43) return had;
    final rnd = r ?? math.Random.secure(), k = base64Url.encode(List<int>.generate(32, (_) => rnd.nextInt(256))).replaceAll('=', '');
    await keep.write(kAttendKey, k);
    return k;
  } catch (_) {
    return ''; // (no safe on this phone: the punch goes without a key, as before)
  }
}

/// The phone's own part. A test puts its own in [AttendKit.kit].
class AttendKit {
  static AttendKit kit = AttendKit();
  static const _ch = MethodChannel('rcl/attend');
  Map<String, String>? _info;

  /// This phone's own number for the app, its make and its system. Android: ANDROID_ID (the same until the phone is reset);
  /// elsewhere a number made once and kept in the app's own files (gone when the app is removed). (27-11-2026, his words: "device tr
  /// same aahe n app play store aso ki apk") Android also gives `hw` – the phone's DRM number (SHA-256), the same for every app of the
  /// phone: HR then knows the Play Store's app and the app given by its file on one phone as ONE phone (rcl-hr step 22).
  Future<Map<String, String>> info() async {
    if (_info != null) return _info!;
    var id = '', model = '', os = '', hw = '';
    if (Platform.isAndroid) {
      try {
        final m = await _ch.invokeMapMethod<String, dynamic>('info');
        id = '${m?['id'] ?? ''}';
        model = '${m?['model'] ?? ''}';
        os = '${m?['os'] ?? ''}';
        hw = '${m?['hw'] ?? ''}'; // (27-11-2026) the phone's DRM number (SHA-256) – the same for the Play Store's app and the APK
      } catch (_) {/* below: the app's own number */}
    }
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hw)) hw = '';
    if (id.length < 8) {
      id = ((await readText('phone.id')) ?? '').trim();
      if (id.length < 8) {
        id = 'app-${newPunchId()}';
        await writeText('phone.id', id);
      }
    } else {
      id = 'and-$id';
    }
    if (model.isEmpty) model = Platform.isIOS ? 'iPhone' : Platform.operatingSystem;
    if (os.isEmpty) os = '${Platform.operatingSystem} ${Platform.operatingSystemVersion}'.trim();
    if (os.length > 40) os = os.substring(0, 40);
    return _info = {'id': id, 'model': model, 'os': os, if (hw.isNotEmpty) 'hw': hw};
  }

  /// (3.153.0, asked 20-11-2026: "pdf … direct phone madhe download hoil … notification madhe … to ghu shakel") A file of the app
  /// put in the phone's DOWNLOADS with a notification that opens it ([text]: its second line). Android 10 and newer; false
  /// anywhere else (iPhone, an older Android, a test) – the caller hands the file to the share sheet as before.
  Future<bool> saveDownload(Uint8List bytes, String name, String mime, String text) async {
    if (!Platform.isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('saveDownload', {'name': name, 'mime': mime, 'bytes': bytes, 'text': text}) == true;
    } catch (_) {
      return false;
    }
  }

  /// (3.136.0, rcl-hr step 16) THE PHONE'S OWN PROOF – Google Play Integrity, asked only when the HR server says so (myAttend's
  /// `integrity.project`): a token bound to this punch ([hash] = "rcl-punch|<punch number>"); the HR server asks Google what it
  /// says. Not Android, Google not reachable, anything wrong: '' – the punch goes as before (the server decides what that means).
  Future<String> integrity(int project, String hash) async {
    if (!Platform.isAndroid || project <= 0) return '';
    try {
      return await _ch.invokeMethod<String>('integrity', {'project': project, 'hash': hash}).timeout(const Duration(seconds: 12)) ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Developer Options switched on (Android). Not known = false: the server still has the last word on everything else.
  Future<bool> devOptions() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('devOptions') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Milliseconds since the phone was switched on – a counter the person cannot set (Android). null = this phone gives none.
  Future<int?> elapsed() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _ch.invokeMethod<int>('elapsed');
    } catch (_) {
      return null;
    }
  }

  /// Where the phone is now – a fresh reading (never an old one: a punch is for where he stands now).
  /// (3.171.0 patch 1, "location fetching … khup fast hoyla haw") fast – gps_fast.dart: the phone's own reading of the last 15 s at
  /// once, else the first new one (asked every second); [want] > 0 – the site's "exact to … m": new readings until one is, within
  /// the same 25 s (the most exact one at the end – the caller says "not exact enough" as before).
  Future<AttendFix> where({double want = 0}) async {
    if (!await Geolocator.isLocationServiceEnabled()) throw AttendProblem('Turn on the location of the phone (GPS), then try again.', 'Phone चे location (GPS) चालू करा, मग पुन्हा करा.', 'gps');
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
      throw AttendProblem(phoneWords('Allow the location for the app (Settings › Apps › Sketchline › Permissions), then try again.'), phoneWords('App ला location ची परवानगी द्या (Settings › Apps › Sketchline › Permissions), मग पुन्हा करा.'), 'gps');
    }
    const young = Duration(seconds: 15);
    final pos = await FastGps.gps.fix(accuracy: LocationAccuracy.best, want: want, young: young);
    // (3.254.0) what helps, step by step – his words of 26-12-2026: "location find hot nahiye"
    if (pos == null) throw AttendProblem('Your phone did not give its location. 1. Switch the battery saver off. 2. Open Google Maps and wait for the blue dot. 3. Come back here at once and try again. Still not: restart the phone.', 'तुमच्या phone ने location दिले नाही. 1. Battery saver बंद करा. 2. Google Maps उघडा आणि निळा ठिपका दिसू द्या. 3. लगेच इथे येऊन पुन्हा करा. तरीही नाही: phone restart करा.', 'gps');
    return AttendFix(pos.latitude, pos.longitude, pos.accuracy, mocked: pos.isMocked, age: FastGps.gps.age(pos, young).inMilliseconds);
  }

  /// (3.117.0) Is the phone's location (GPS) switched on? (a phone that cannot say: yes – the reading itself will tell)
  Future<bool> gpsOn() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return true;
    }
  }

  /// (3.117.0, his word of 13-11-2026: "pop up … turn on location … dabel ki location lagech on app madhunch hoil") asks the
  /// phone to switch its location on: Android shows its own "Turn on location" box IN the app (a reading asked for while it
  /// is off brings it up) – one press there and it is on. Where the phone has no such box (iPhone) or he said no there, the
  /// phone's location settings open. true = it is on now.
  Future<bool> gpsTurnOn() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p != LocationPermission.denied && p != LocationPermission.deniedForever) {
        await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 10)));
      }
    } catch (_) {/* said no, or no reading in time – asked below */}
    if (await gpsOn()) return true;
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
    return gpsOn();
  }

  /// The app's own folder for attendance (what is kept until sent; what was read last).
  Future<Directory> dir() async {
    final d = Directory('${(await getApplicationSupportDirectory()).path}/attend');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  int now() => DateTime.now().millisecondsSinceEpoch;

  // ---- the app's own files of attendance, by name (a test keeps them in memory)
  Future<String?> readText(String name) async {
    try {
      final f = File('${(await dir()).path}/$name');
      return await f.exists() ? await f.readAsString() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeText(String name, String v) async {
    await File('${(await dir()).path}/$name').writeAsString(v, flush: true);
  }

  Future<Uint8List?> readBytes(String name) async {
    try {
      final f = File('${(await dir()).path}/$name');
      return await f.exists() ? await f.readAsBytes() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeBytes(String name, Uint8List b) async {
    await File('${(await dir()).path}/$name').writeAsBytes(b, flush: true);
  }

  Future<void> delete(String name) async {
    try {
      final f = File('${(await dir()).path}/$name');
      if (await f.exists()) await f.delete();
    } catch (_) {/* it is asked again and answered "already saved" */}
  }

  Future<List<String>> names() async {
    final out = <String>[];
    try {
      await for (final e in (await dir()).list()) {
        if (e is File) out.add(e.uri.pathSegments.last);
      }
    } catch (_) {/* nothing kept */}
    return out;
  }
}

/// What the phone keeps for attendance: the answer read last (his places, the day, IN or OUT next, the server's time with the
/// phone's counter at that moment) and the punches not sent yet. One folder a person and a site.
class AttendStore {
  AttendStore(this.who);

  /// the person and the site (a file name's part)
  final String who;

  String get _tag => who.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');

  /* (3.187.0 – the security audit of 04-12-2026, M-02) WHAT IS KEPT HERE IS SEALED (core/hr_vault.dart – AES-256-GCM, the key in
   * the phone's safe; each file sealed with its own name). A file of an app of before (plain) is read as it is and sealed when it is
   * next written – a punch not sent yet at its next reading. NOTHING OF A PUNCH IS EVER REMOVED HERE but by remove() – after the
   * server has it. The phone's safe gives a fault: kept as before (plain), sealed later – a punch must never be lost.
   * A punch carries inside it WHOSE it is: one that is not exactly this person's and site's is left where it is, for its owner. */
  Future<String?> _text(String name) async {
    final raw = await AttendKit.kit.readText(name);
    return raw == null ? null : HrVault.openText(name, raw);
  }

  Future<void> _put(String name, String plain) async => AttendKit.kit.writeText(name, (await HrVault.sealText(name, plain, must: true))!);

  Future<Map<String, dynamic>?> last() async {
    try {
      final t = await _text('${_tag}_last.json');
      if (t == null) return null;
      final j = jsonDecode(t);
      return j is Map ? j.cast<String, dynamic>() : null;
    } catch (_) {
      return null;
    }
  }

  /// The server's answer (myAttend) with the phone's counter at that moment – the anchor of a punch taken without a network.
  Future<void> keep(Map<String, dynamic> answer, int? elapsed) => _put('${_tag}_last.json', jsonEncode({...answer, 'anchor_elapsed': elapsed, 'read_at': AttendKit.kit.now()}));

  /// After a punch the server took: its list of today and what comes next are kept too (the anchor stays as it was read).
  Future<void> patch(Map<String, dynamic> changes) async {
    final l = await last();
    if (l != null) await _put('${_tag}_last.json', jsonEncode({...l, ...changes}));
  }

  Future<List<KeptPunch>> kept() async {
    final out = <KeptPunch>[];
    for (final n in await AttendKit.kit.names()) {
      if (!n.startsWith('${_tag}_q_') || !n.endsWith('.json')) continue;
      try {
        final raw = await AttendKit.kit.readText(n) ?? '', t = await HrVault.openText(n, raw);
        if (t == null) continue; // (sealed and not to be opened now: it stays where it is, for the next time)
        final j = jsonDecode(t);
        if (j is Map && j['owner'] != null && '${j['owner']}' != who) continue; // (another person's: his, left where it is)
        final k = KeptPunch.fromJson(j);
        if (k == null) continue;
        out.add(k);
        // one kept by an app of before (plain): sealed now, with whose it is – the same punch, nothing changed
        if (!HrVault.sealedText(raw) && await HrVault.ready()) await _put(n, jsonEncode({...k.toJson(), 'owner': who}));
      } catch (_) {/* a broken file is left where it is */}
    }
    out.sort((a, b) => a.atDevice.compareTo(b.atDevice));
    return out;
  }

  Future<Uint8List?> photo(String cid) async {
    final n = '${_tag}_q_$cid.jpg', raw = await AttendKit.kit.readBytes(n);
    if (raw == null) return null;
    final b = await HrVault.openBytes(n, raw);
    if (b == null) throw _shut(); // (it IS there – the phone's safe does not open it now: never "gone")
    if (!HrVault.sealedBytes(raw)) {
      final sealed = await HrVault.sealBytes(n, b); // (a photo of before: sealed now)
      if (sealed != null && HrVault.sealedBytes(sealed)) await AttendKit.kit.writeBytes(n, sealed);
    }
    return b;
  }

  /// Written BEFORE anything is sent: whatever happens to the network, the punch as taken is on the phone.
  /// [jpg] null (3.245.0): his camera is switched off by HR – a punch by the place only.
  /// [outside] (3.255.0): a punch from outside his work place – his reason, the photos and the voice are kept with it (OutsideProof.toJson).
  Future<void> add(KeptPunch p, Uint8List? jpg, {Map<String, Object?>? outside}) async {
    final n = '${_tag}_q_${p.cid}.jpg';
    if (jpg != null) await AttendKit.kit.writeBytes(n, (await HrVault.sealBytes(n, jpg, must: true))!);
    if (outside != null) await _put('${_tag}_q_${p.cid}.out', jsonEncode(outside));
    await _put('${_tag}_q_${p.cid}.json', jsonEncode({...p.toJson(), 'owner': who})); // (last: a punch on the phone has everything of it there)
  }

  /// (3.255.0) the proof kept with a punch from outside; null = marked at his work place.
  Future<Map<String, dynamic>?> outside(String cid) async {
    final n = '${_tag}_q_$cid.out', raw = await AttendKit.kit.readText(n);
    if (raw == null) return null;
    final t = await HrVault.openText(n, raw);
    if (t == null) throw _shut();
    final j = jsonDecode(t);
    return j is Map ? j.cast<String, dynamic>() : null;
  }

  static ApiError _shut() => ApiError('The phone could not open what it kept – tried again by itself.', status: 503, code: 'busy');

  Future<void> remove(String cid) async {
    await AttendKit.kit.delete('${_tag}_q_$cid.json');
    await AttendKit.kit.delete('${_tag}_q_$cid.jpg');
    await AttendKit.kit.delete('${_tag}_q_$cid.out');
  }

  /// (3.262.1 – "Persist the rejection reason") A RULE OF HR SAID NO: which punch, when, where and HR's words are written first – sealed, the newest 30 – and only then
  /// the punch leaves. [told]: he read it at his press; else it is said on the attendance page for two days, also after the app was closed.
  Future<void> refuse(KeptPunch p, String why, String code, {bool told = false}) async {
    final l = [for (final x in await refusals()) if ('${x['cid']}' != p.cid) x];
    await _put('${_tag}_refused.json', jsonEncode([{...p.toJson(), 'why': why, 'code': code, 'on': AttendKit.kit.now(), 'told': told}, ...l].take(30).toList()));
    await remove(p.cid);
  }

  /// the newest first
  Future<List<Map<String, dynamic>>> refusals() async {
    try {
      final t = await _text('${_tag}_refused.json'), j = t == null ? null : jsonDecode(t);
      return j is List ? [for (final x in j.whereType<Map>()) x.cast<String, dynamic>()] : [];
    } catch (_) {
      return [];
    }
  }

  Future<List<String>> refusedWords() async {
    final now = AttendKit.kit.now(), today = indiaDay(now);
    return [
      for (final x in await refusals())
        if (x['told'] != true && x['on'] is num && now - (x['on'] as num) < 2 * 86400000)
          '${x['kind'] == 'out' ? 'OUT' : 'IN'} ${_dayOf('${x['at_device']}', today)}${indiaTime('${x['at_device']}')} – ${x['why']}',
    ];
  }

  static String _dayOf(String iso, String today) {
    final d = DateTime.tryParse(iso), day = d == null ? today : indiaDay(d.millisecondsSinceEpoch);
    return day == today || day.length < 10 ? '' : '${day.substring(8, 10)}-${day.substring(5, 7)} ';
  }

  /// (3.187.0) SIGNED OUT: what was READ last for [email] (his places, today's state – "…_last.json") is removed, every site of his.
  /// His punches not sent yet ("…_q_…") are NEVER removed: they wait, sealed, and go when he signs in again.
  static Future<int> forgetRead(String email) async {
    final e = email.trim();
    if (e.isEmpty) return 0;
    final pre = '$e|'.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');
    var n = 0;
    try {
      for (final f in await AttendKit.kit.names()) {
        if (f.startsWith(pre) && f.endsWith('_last.json') && !f.contains('_q_')) {
          await AttendKit.kit.delete(f);
          n++;
        }
      }
    } catch (_) {/* read again from the server at the next sign-in anyway */}
    return n;
  }
}

/// IN or OUT next, from what the server said last and what is still kept on the phone.
String nextKind(String serverNext, List<KeptPunch> kept) => kept.isEmpty ? (serverNext == 'out' ? 'out' : 'in') : (kept.last.kind == 'in' ? 'out' : 'in');

/// The day in India (yyyy-MM-dd) of a moment.
String indiaDay(int ms) => DateTime.fromMillisecondsSinceEpoch(ms + 19800000, isUtc: true).toIso8601String().substring(0, 10);

/// (3.197.0) the clock in India – "HH:MM"
String indiaHm(int ms) => DateTime.fromMillisecondsSinceEpoch(ms + 19800000, isUtc: true).toIso8601String().substring(11, 16);

/// (3.197.0 – his brief "URGENT PRODUCTION IMPROVEMENTS" §2) today's IN was closed BY ITSELF at the shift's auto-out (rcl-hr day.js
/// autoOutAt / stand) – by what the phone kept: [shift] { start, auto_out }, [inAt] the IN's "HH:MM", [nowMs]. A night shift (auto-out at or
/// before its start – the next day) is never closed today by this.
bool closedByShift(Map shift, String inAt, int nowMs) {
  final ao = '${shift['auto_out'] ?? ''}', st = '${shift['start'] ?? ''}', re = RegExp(r'^\d\d:\d\d$');
  if (!re.hasMatch(ao) || !re.hasMatch(st) || ao.compareTo(st) <= 0) return false;
  if (re.hasMatch(inAt) && inAt.compareTo(ao) >= 0) return false; // (an IN after it: not closed by it)
  return indiaHm(nowMs).compareTo(ao) >= 0;
}

/// HH:mm in India of a moment written as the server writes it.
String indiaTime(String iso) {
  final t = DateTime.tryParse(iso);
  if (t == null) return '';
  return t.toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(11, 16);
}
