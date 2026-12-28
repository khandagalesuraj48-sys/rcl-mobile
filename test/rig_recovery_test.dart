// (3.262.1 – his order of 28-12-2026, point 5: "Test 10 consecutive HTTP 500 errors, app restart, camera-off network interruption and lost response after HR commit. Recovery must
// produce exactly one HR record with the original time.") THE APP'S OWN SENDER AND PHONE FILES AGAINST HR'S OWN CODE AND A REAL DATABASE (local, made-up people). Run by rcl-hr
// test/rig/punch_recovery.js, which starts that HR with faults on order (HR_SHIM = its address). Not given (GitHub, a plain `flutter test`): skipped – punch_never_lost_test.dart and
// attend_send_test.dart test the same with a stand-in.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rcl_mobile/core/api.dart' show ApiError, MemoryKeep;
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/attend_send.dart';

import 'fake_attend.dart';

void main() {
  final shim = Platform.environment['HR_SHIM'] ?? '';
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // the real network (this computer only)

  final keep = MemoryKeep(), jpg = Uint8List.fromList(List.filled(900, 7));
  late FakeAttendKit kit;
  late AttendStore store;
  late String who;

  Future<http.Response> net(Future<http.Response> Function() go) async {
    try {
      return await go().timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiError('No internet', code: 'net');
    }
  }

  Future<Map<String, dynamic>> post(String path, Map body) async {
    final r = await net(() => http.post(Uri.parse('$shim$path'), body: jsonEncode(body)));
    final j = (jsonDecode(r.body) as Map).cast<String, dynamic>();
    if (r.statusCode >= 400) throw ApiError('${j['error']}', status: r.statusCode, code: '${j['code'] ?? ''}', data: j);
    return j;
  }

  Future<Map<String, dynamic>> ctl(Map body) => post('/ctl', body);
  Future<Map<String, dynamic>> ask(Map<String, dynamic> b) => post('/hr?who=$who', b);

  AttendSender sender() => AttendSender(
      ask: ask,
      face: (b) async => {},
      put: (u, j) async {
        final r = await net(() => http.put(Uri.parse(u), body: j));
        if (r.statusCode >= 400) throw ApiError('photo', status: r.statusCode, code: 'photo');
      },
      keep: keep,
      store: store);

  /// the app closed and opened again: nothing remembered but the phone's files
  void again() {
    AttendSender.going.clear();
    AttendSync.i = AttendSync();
    store = AttendStore('$who@rig|S');
  }

  /// his press: his day read (the server's sealed time), the punch written on the phone first, then sent – as attendance.dart does
  Future<(KeptPunch, ApiError?)> press(String name, {bool camera = true}) async {
    who = name;
    await ctl({'person': who});
    if (!camera) await ctl({'camera': who});
    kit = FakeAttendKit()..clock = DateTime.now().millisecondsSinceEpoch;
    AttendKit.kit = kit;
    again();
    final j = await ask({'action': 'myAttend', 'device_id': 'and-test-phone-$who'});
    expect(j['camera_off'] is Map, !camera);
    await store.keep(j, await kit.elapsed());
    kit.clock += 1000;
    kit.counter = kit.counter! + 1000;
    final last = (await store.last())!;
    final p = KeptPunch(
        cid: newPunchId(),
        kind: 'in',
        lat: kit.lat,
        lng: kit.lng,
        acc: 12,
        atDevice: DateTime.fromMillisecondsSinceEpoch(kit.now(), isUtc: true).toIso8601String(),
        place: 'Office',
        elapsed: await kit.elapsed(),
        anchorServer: (last['now'] as num).toInt(),
        anchorElapsed: (last['anchor_elapsed'] as num).toInt(),
        anchorSig: '${last['anchor_sig'] ?? ''}',
        deviceId: 'and-test-phone-$who',
        model: 'Rig phone',
        os: 'Android');
    await store.add(p, camera ? jpg : null);
    return (p, null);
  }

  Future<ApiError?> live(KeptPunch p, {bool photo = true}) async {
    try {
      await sender().send(p, live: true, photo: photo);
      return null;
    } on ApiError catch (e) {
      expect(punchRefused(e, live: true), false, reason: 'not a refusal: it stays on the phone');
      return e;
    }
  }

  /// what waits goes by itself (AttendSync) – the app opened again before every second try
  Future<int> recover({int max = 12}) async {
    for (var i = 1; i <= max; i++) {
      if (i.isEven) again();
      await AttendSync.i.run(sender());
      expect(await store.refusals(), isEmpty);
      if ((await store.kept()).isEmpty) return i;
    }
    return 0;
  }

  Future<Map> one(KeptPunch p, String what, {required bool live, int photos = 1}) async {
    final r = await ctl({'rows': who}), l = (r['rows'] as List).cast<Map>();
    expect(l.length, 1, reason: 'exactly one record of HR');
    final x = l.single, off = DateTime.parse('${x['at']}').difference(DateTime.parse(p.atDevice)).inMilliseconds;
    expect([x['client_id'], x['kind'], x['status'], x['offline']], [p.cid, 'in', 'ok', !live]);
    expect(DateTime.parse('${x['at_device']}').isAtSameMomentAs(DateTime.parse(p.atDevice)), true);
    expect(off.abs() < 2500, true, reason: 'the time of his press, not of the recovery ($off ms)');
    expect(r['photos'], photos);
    expect(kit.files.keys.where((k) => k.contains('_q_')), isEmpty, reason: 'nothing left on the phone');
    // ignore: avoid_print
    print('RIG $what: ${r['hits']} sendings, 1 record, pressed ${p.atDevice.substring(11, 19)}, HR says ${'${x['at']}'.substring(11, 19)}, received ${'${x['received_at']}'.substring(11, 19)}');
    return x;
  }

  test('ten times HTTP 500, the app opened again in between', () async {
    final (p, _) = await press('w500');
    await ctl({'plan': {'kind': '500', 'n': 10}});
    expect((await live(p))!.status, 500);
    expect((await store.kept()).single.cid, p.cid);
    expect(await recover(), greaterThan(0));
    await one(p, 'ten times HTTP 500 + app restart', live: false);
  }, skip: shim.isEmpty, timeout: const Timeout(Duration(minutes: 2)));

  test('every action of HR answers HTTP 500, then the photo\'s place too', () async {
    final (p, _) = await press('wall');
    await ctl({'plan': {'kind': 'all500', 'n': 9}});
    expect((await live(p))!.status, 500);
    await recover(max: 2);
    expect((await store.kept()).length, 1);
    await ctl({'plan': {'kind': 'photo500', 'n': 9}});
    expect(await recover(), greaterThan(0));
    await one(p, 'HR and the photo\'s place at fault', live: false);
  }, skip: shim.isEmpty, timeout: const Timeout(Duration(minutes: 3)));

  test('his camera is switched off and the network is cut on the way', () async {
    final (p, _) = await press('wcam', camera: false);
    await ctl({'plan': {'kind': 'cut', 'n': 6}});
    expect((await live(p, photo: false))!.code, 'net');
    again();
    expect((await store.kept()).length, 1);
    expect(await recover(), greaterThan(0));
    final x = await one(p, 'camera off + network cut + app restart', live: false, photos: 0);
    expect([x['selfie_path'], (x['flags'] as Map)['nocam']], ['', true]);
  }, skip: shim.isEmpty, timeout: const Timeout(Duration(minutes: 2)));

  for (final camera in [true, false]) {
    test('HR saved it and its answer was lost${camera ? '' : ' (camera off)'}', () async {
      final (p, _) = await press(camera ? 'wlost' : 'wlostcam', camera: camera);
      await ctl({'plan': {'kind': 'lost', 'n': 5}});
      expect((await live(p, photo: camera))!.code, 'net');
      expect((await store.kept()).length, 1, reason: 'not confirmed: it stays');
      expect(await recover(), greaterThan(0));
      await one(p, 'saved by HR, the answer lost 5 times${camera ? '' : ' (camera off)'}', live: true, photos: camera ? 1 : 0);
    }, skip: shim.isEmpty, timeout: const Timeout(Duration(minutes: 2)));
  }
}
