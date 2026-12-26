/* (3.171.0 patch 1, his word of 25-11-2026: "erp aso attendace app aso ki hr app aso … location fetching la time ghetey location on
 * asla tri sudha he khup fast hoyla haw … ha app la user updet kryar nhi") THE PHONE'S PLACE, FAST – for attendance (attend.dart) and
 * the photos of the ERP (photo.dart). Dart only, so it reaches the phones as a Shorebird patch, without a new app file.
 *   1. the phone's own reading of the last [young] seconds (another app or our own reading of a moment ago) is taken AT ONCE;
 *   2. else a new reading, asked EVERY SECOND (the plugin asked once in 5 s when no interval was given – the first answer could
 *      wait for it); on Android 13 and newer the phone may also give its reading of the last [young] seconds at once;
 *   3. [want] > 0 (attendance: the site's "exact to … m"): a reading less exact is not the end – only NEW readings are asked for
 *      until one is exact enough, within the same time limit; at the end the most exact one is given (the caller then says
 *      "not exact enough" as before). A made-up location is given back at once – the caller refuses it as before.
 *   4. (3.254.0 – his picture of 26-12-2026, "Your location could not be found": "location find hot nahiye urgent fix"; that phone had given its place to 6 m seven
 *      minutes before) ANDROID IS ASKED IN THREE WAYS: Google's most exact reading as before; nothing good after [ownAfter] – beside it the GPS and the
 *      network straight from Android (PlaceKit.kt, not through Google Play services); after [easyAfter] also Google's easy reading (Wi-Fi and masts). The
 *      first one that is good enough counts – the same rules for each (never older than [young], as exact as [want], a made-up location said so).
 * A reading is never older than [young]: a punch is still for where he stands now (the read-ahead's own rule is 20 s).
 * Not used for the background places (hr_track.dart, vl_gps.dart): their streams are as before.
 * The pieces that touch the phone are in [FastGps] – a test puts its own in [FastGps.gps]. */
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

class FastGps {
  static FastGps gps = FastGps();

  bool get android => Platform.isAndroid;
  DateTime now() => DateTime.now();
  Future<Position?> last() => Geolocator.getLastKnownPosition();
  Future<Position> current(LocationSettings s) => Geolocator.getCurrentPosition(locationSettings: s);
  Future<void> pause(Duration d) => Future<void>.delayed(d);
  Timer later(Duration d, void Function() f) => Timer(d, f);

  static const ownAfter = Duration(seconds: 4), easyAfter = Duration(seconds: 7);
  static const _ch = MethodChannel('rcl/attend');

  /// Android's own reading (PlaceKit.kt): null – none, or this phone's app does not know it.
  Future<Position?> own(Duration limit, double want, Duration young) async {
    try {
      final m = await _ch.invokeMapMethod<String, Object?>('place', {'limit': limit.inMilliseconds, 'want': want, 'young': young.inMilliseconds});
      if (m == null) return null;
      final age = (m['age'] as num?)?.toInt() ?? 0;
      return Position.fromMap({'latitude': m['latitude'], 'longitude': m['longitude'], 'accuracy': m['accuracy'], 'is_mocked': m['is_mocked'] == true, 'timestamp': now().millisecondsSinceEpoch - age});
    } catch (_) {
      return null;
    }
  }

  void ownStop() {
    _ch.invokeMethod<void>('placeStop').catchError((_) {});
  }

  /// The settings of one reading: Android – every second, and a reading of the last [age] may come at once (Android 13+);
  /// elsewhere as before.
  LocationSettings settings(LocationAccuracy accuracy, Duration limit, Duration age) => android
      ? AndroidSettings(accuracy: accuracy, intervalDuration: const Duration(seconds: 1), maxUpdateAge: age, timeLimit: limit)
      : LocationSettings(accuracy: accuracy, timeLimit: limit);

  /// How old [p] is by the phone's clock (never below 0, never above [young] – a phone whose clock is wrong gets no more).
  Duration age(Position p, Duration young) {
    final a = now().difference(p.timestamp);
    return a.isNegative ? Duration.zero : (a > young ? young : a);
  }

  /// [p] is of the last [young] seconds (a time ahead of the phone's clock by more than 2 s: no).
  bool isYoung(Position p, Duration young) {
    final a = now().difference(p.timestamp);
    return a >= const Duration(seconds: -2) && a <= young;
  }

  /// Where the phone is – fast (above). null: no reading within [limit]. Any other trouble of the phone (location off, not
  /// allowed) is thrown as before, unless a reading is already there.
  Future<Position?> fix({LocationAccuracy accuracy = LocationAccuracy.best, double want = 0, Duration young = const Duration(seconds: 15), Duration limit = const Duration(seconds: 25)}) async {
    bool good(Position p) => p.isMocked || want <= 0 || (p.accuracy >= 0 && p.accuracy <= want);
    Position? best;
    void keep(Position p) {
      final b = best;
      if (b == null || (p.accuracy >= 0 && (b.accuracy < 0 || p.accuracy < b.accuracy))) best = p;
    }

    final end = now().add(limit);
    // 1. the phone's own reading of a moment ago
    try {
      final l = await last();
      if (l != null && isYoung(l, young)) {
        if (good(l)) return l;
        keep(l);
      }
    } catch (_) {/* this phone gives none: a new reading below */}
    // 4. (Android) the two other ways beside it, when nothing good came in the first seconds; the first good one counts
    final won = Completer<Position?>();
    var asked = false;
    void offer(Position? p) {
      if (p == null || won.isCompleted || !(p.isMocked || isYoung(p, young))) return;
      keep(p);
      // (no exactness asked – a photo: the other ways still have to be exact to 100 m; less is only kept for the end)
      if (p.isMocked || (good(p) && (want > 0 || (p.accuracy >= 0 && p.accuracy <= 100)))) won.complete(p);
    }

    final timers = <Timer>[
      if (android) ...[
        later(ownAfter, () {
          asked = true;
          own(end.difference(now()) - const Duration(seconds: 1), want > 0 ? want : 100, young).then(offer).catchError((_) {}); // (its end a second before the whole one)
        }),
        later(easyAfter, () => current(settings(LocationAccuracy.medium, end.difference(now()), young)).then(offer, onError: (_) {})),
      ],
    ];
    try {
      return await Future.any<Position?>([won.future, _new(accuracy, end, young, good, keep, () => best, () => won.isCompleted)]);
    } finally {
      for (final t in timers) {
        t.cancel();
      }
      if (asked) ownStop();
    }
  }

  /// 2. / 3. a new reading – again (only new ones) while it is not exact enough; at the end the most exact one there is ([best] – also of the other ways)
  Future<Position?> _new(LocationAccuracy accuracy, DateTime end, Duration young, bool Function(Position) good, void Function(Position) keep, Position? Function() best, bool Function() over) async {
    var maxAge = young;
    Position? before;
    while (!over()) {
      final left = end.difference(now());
      if (left <= Duration.zero) break;
      try {
        final p = await current(settings(accuracy, left, maxAge));
        if (good(p)) return p;
        keep(p);
        maxAge = Duration.zero;
        // the same reading again (a phone that gives its last one at once): a moment's wait, not a loop that only asks
        if (before != null && p.timestamp == before.timestamp) await pause(const Duration(milliseconds: 700));
        before = p;
      } on TimeoutException {
        break;
      } catch (_) {
        if (best() == null) rethrow;
        break;
      }
    }
    return best();
  }
}
