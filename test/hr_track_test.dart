/* (3.149.0, rcl-hr step 20) his location for HR while he is on duty: one point in 5 minutes, and a point as HR's server takes it
 * (trackSend). The screens' part (only from IN to OUT, told once, Home's card, the points sent, stopped at OUT): screens_test.dart. */
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:rcl_mobile/core/api.dart' show ApiError;
import 'package:rcl_mobile/core/attend.dart' show closedByShift;
import 'package:rcl_mobile/core/hr_track.dart';
import 'package:rcl_mobile/core/track_kit.dart';

/// (3.271.0) the phone's own service, without a phone
class _Kit extends TrackKit {
  final calls = <String>[];
  bool ok = true, runs = false;
  Map<String, Object?> last = {};
  @override
  bool get there => true;
  @override
  Future<bool> start({required String key, required String url, required DateTime until, required int every}) async {
    calls.add('start');
    last = {'key': key, 'url': url, 'until': until, 'every': every};
    return runs = ok;
  }

  @override
  Future<void> stop({bool send = true}) async {
    calls.add('stop');
    runs = false;
  }

  @override
  Future<bool> running() async => runs;
}

void main() {
  test('(3.149.0) one point in 5 minutes – one that comes a few seconds early is not lost', () {
    final t0 = DateTime.utc(2026, 11, 20, 5);
    expect(trackKeep(null, t0), true, reason: 'the first one');
    expect(trackKeep(t0, t0.add(const Duration(minutes: 2))), false);
    expect(trackKeep(t0, t0.add(const Duration(minutes: 4, seconds: 50))), true);
    expect(trackKeep(t0, t0.add(const Duration(minutes: 5))), true);
    expect(trackKeep(t0, t0.add(const Duration(minutes: 1)), every: const Duration(minutes: 1)), true, reason: 'HR\'s own "every" is used');
  });

  test('(3.149.0) a point as HR takes it: its own number (the second), the time, the place, how exact, the speed, a made-up place', () {
    final at = DateTime.utc(2026, 11, 20, 5);
    final p = Position.fromMap({'latitude': 18.52, 'longitude': 73.85, 'timestamp': at.millisecondsSinceEpoch, 'accuracy': 7.26, 'speed': -1.0, 'is_mocked': true});
    final m = trackPoint(p);
    expect(m['seq'], at.millisecondsSinceEpoch ~/ 1000);
    expect(m['t'], '2026-11-20T05:00:00.000Z');
    expect([m['lat'], m['lng'], m['acc'], m['speed'], m['mock']], [18.52, 73.85, 7.3, null, true], reason: 'no speed known: none sent');
  });

  /* (3.197.0 – his brief "SKETCHLINE LION – URGENT PRODUCTION IMPROVEMENTS" §2: Android's "Attendance" mark showed without an IN) the
   * phone shares ONLY while HR's server says he is on duty (the attendance page's measure) and stops by itself at its end. */
  group('(3.197.0) "Attendance is ON" only while on duty', () {
    late DateTime now;
    late Map<String, dynamic> answer;
    Object? fail;
    final asked = <String>[];
    Future<Map<String, dynamic>> ask(Map<String, dynamic> b) async {
      asked.add('${b['action']}');
      if (fail != null) throw fail!;
      return answer;
    }

    Position at(DateTime t) => Position.fromMap({'latitude': 18.52, 'longitude': 73.85, 'timestamp': t.millisecondsSinceEpoch, 'accuracy': 8.0, 'speed': 0.0});
    setUp(() async {
      HrTrack.off = true; // (no GPS, no file on a test computer – the rules only)
      now = DateTime(2026, 12, 6, 9, 0);
      HrTrack.now = () => now;
      fail = null;
      asked.clear();
      answer = {'ready': true, 'on': false, 'duty': false, 'every_min': 5};
    });
    tearDown(() async {
      fail = null;
      await HrTrack.i.stop(send: false);
      HrTrack.off = false;
      HrTrack.now = DateTime.now;
    });

    test('not on duty (no IN, a fresh install, a sign-in, a permission given): nothing starts', () async {
      expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'off');
      expect([HrTrack.i.on, HrTrack.i.state], [false, 'off']);
      expect(asked, ['myTrack'], reason: 'the server is asked – the phone never decides by itself');
    });

    test('on duty: started with its end; an end already passed: not started; the server says off: stopped at once', () async {
      answer = {'ready': true, 'on': true, 'duty': true, 'until': now.add(const Duration(hours: 10)).millisecondsSinceEpoch};
      expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'on');
      expect([HrTrack.i.on, HrTrack.i.until], [true, now.add(const Duration(hours: 10))]);
      expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'on', reason: 'asked again: still one – never a second');
      answer = {'ready': true, 'on': false, 'duty': false};
      expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'off');
      expect(HrTrack.i.on, false);
      answer = {'ready': true, 'on': true, 'until': now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch};
      expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'off', reason: 'its end has passed by the phone\'s clock');
      expect(HrTrack.i.on, false);
    });

    test('no network: what was on goes on – until its end, then it stops by itself (no false session offline)', () async {
      answer = {'ready': true, 'on': true, 'until': now.add(const Duration(hours: 2)).millisecondsSinceEpoch};
      await HrTrack.i.sync(ask, who: 'a@rcl.test|S1');
      fail = ApiError('No network', code: 'net');
      expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'unknown');
      expect(HrTrack.i.on, true);
      now = now.add(const Duration(hours: 3));
      expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'unknown');
      await Future<void>.delayed(Duration.zero);
      expect(HrTrack.i.on, false, reason: 'its end passed with no network: stopped');
    });

    test('its end comes while it runs: the timer stops it (also with no network)', () async {
      HrTrack.now = DateTime.now;
      answer = {'ready': true, 'on': true, 'until': DateTime.now().add(const Duration(milliseconds: 80)).millisecondsSinceEpoch};
      await HrTrack.i.sync(ask, who: 'a@rcl.test|S1');
      expect(HrTrack.i.on, true);
      fail = ApiError('No network', code: 'net');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(HrTrack.i.on, false);
    });

    test('his sign-in ended (401), HR not his any more (403 / none): stopped at once – his places stay on the phone', () async {
      for (final e in <Object>[ApiError('Sign in again.', status: 401, code: 'session'), ApiError('Not in the Employee Master', status: 403, code: 'noemployee'), StateError('none')]) {
        fail = null;
        answer = {'ready': true, 'on': true, 'until': now.add(const Duration(hours: 5)).millisecondsSinceEpoch};
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1');
        expect(HrTrack.i.on, true);
        fail = e;
        expect(await HrTrack.i.sync(ask, who: 'a@rcl.test|S1'), 'off', reason: '$e');
        expect(HrTrack.i.on, false, reason: '$e');
      }
      // the 5-minute send refused with 401: stopped, what waits kept for him
      fail = null;
      answer = {'ready': true, 'on': true, 'until': now.add(const Duration(hours: 5)).millisecondsSinceEpoch};
      await HrTrack.i.sync(ask, who: 'a@rcl.test|S1');
      HrTrack.i.take(at(now));
      expect(HrTrack.i.waiting, 1);
      fail = ApiError('Sign in again.', status: 401, code: 'session');
      await HrTrack.i.flush();
      expect([HrTrack.i.on, HrTrack.i.waiting], [false, 1]);
    });

    test('the send says OUT / closed by itself (on: false): stopped; another person signs in: the first one\'s sharing ends', () async {
      answer = {'ready': true, 'on': true, 'until': now.add(const Duration(hours: 5)).millisecondsSinceEpoch};
      await HrTrack.i.sync(ask, who: 'a@rcl.test|S1');
      HrTrack.i.take(at(now));
      answer = {'kept': 1, 'dropped': 0, 'on': false};
      await HrTrack.i.flush();
      expect([HrTrack.i.on, HrTrack.i.waiting], [false, 0]);
      answer = {'ready': true, 'on': true, 'until': now.add(const Duration(hours: 5)).millisecondsSinceEpoch};
      await HrTrack.i.sync(ask, who: 'a@rcl.test|S1');
      answer = {'ready': true, 'on': false};
      expect(await HrTrack.i.sync(ask, who: 'b@rcl.test|S1'), 'off');
      expect([HrTrack.i.on, HrTrack.i.who], [false, 'b@rcl.test|S1']);
    });

    group('(3.271.0) the phone\'s own service, IN to OUT', () {
      late _Kit kit;
      setUp(() {
        kit = _Kit();
        TrackKit.kit = kit;
        answer = {'ready': true, 'on': true, 'duty': true, 'every_min': 5, 'until': DateTime(2026, 12, 6, 18, 0).millisecondsSinceEpoch, 'key': 'K1'};
      });
      tearDown(() => TrackKit.kit = TrackKit());

      test('on duty with a key: it is started with the key, HR\'s address, the end; OUT: stopped', () async {
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        expect([HrTrack.i.on, HrTrack.i.own], [true, true]);
        expect([kit.last['key'], kit.last['url'], kit.last['every']], ['K1', 'https://hr.test/hr/api/track', 5]);
        expect((kit.last['until'] as DateTime).isAtSameMomentAs(DateTime(2026, 12, 6, 18, 0)), true);
        answer = {...answer, 'key': 'K2'};
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        expect(kit.last['key'], 'K2', reason: 'the new key while it runs');
        answer = {'ready': true, 'on': false, 'duty': false, 'every_min': 5};
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        expect([HrTrack.i.on, HrTrack.i.own, kit.runs], [false, false, false]);
      });

      test('no key (an HR server of before), or the phone does not start it: the way of before', () async {
        answer = {...answer}..remove('key');
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        expect([HrTrack.i.on, HrTrack.i.own, kit.calls.contains('start')], [true, false, false]);
        answer = {...answer, 'key': 'K1'};
        kit.ok = false;
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        expect([HrTrack.i.on, HrTrack.i.own], [true, false]);
      });

      test('no network: the service goes on; not on duty when the app is opened: a service left over is stopped', () async {
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        fail = ApiError('no network', code: 'net');
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        expect([HrTrack.i.on, kit.runs], [true, true]);
        fail = null;
        await HrTrack.i.stop(send: false);
        kit.runs = true;
        answer = {'ready': true, 'on': false, 'duty': false, 'every_min': 5};
        await HrTrack.i.sync(ask, who: 'a@rcl.test|S1', url: 'https://hr.test/hr');
        expect(kit.runs, false);
      });
    });

    test('the phone\'s door: a fault never comes out of it; an iPhone: not used', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('sl/track'), (c) async => throw PlatformException(code: 'x'));
      expect(await TrackKit().start(key: 'K', url: 'https://x', until: DateTime.now(), every: 5), false);
      expect(await TrackKit().running(), false);
      await TrackKit().stop();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(TrackKit().there, false);
      debugDefaultTargetPlatformOverride = null;
    });

    test('a day closed by its shift\'s auto-out (rcl-hr day.js) – by what the phone kept', () {
      int ms(String hm) => DateTime.parse('2026-12-06T$hm:00+05:30').millisecondsSinceEpoch;
      const day = {'start': '09:00', 'auto_out': '19:00'};
      expect(closedByShift(day, '09:05', ms('18:59')), false);
      expect(closedByShift(day, '09:05', ms('19:00')), true);
      expect(closedByShift(day, '19:30', ms('21:00')), false, reason: 'an IN after the auto-out is not closed by it');
      expect(closedByShift(const {'start': '21:00', 'auto_out': '07:00'}, '21:10', ms('23:30')), false, reason: 'a night shift closes the next day');
      expect(closedByShift(const {'start': '09:00'}, '09:05', ms('23:00')), false, reason: 'no auto-out: the server decides');
      expect(closedByShift(const {}, '', ms('23:00')), false);
    });
  });
}
