/* GREETINGS AFTER IN / OUT, BIRTHDAYS, A MESSAGE TO EVERYBODY (3.265.0, 28-12-2026; rcl-hr lib/act_cheer.js `cheerHome` – ONE quiet question after Home, at most once in 20 minutes).
 * IN / OUT NEVER WAITS FOR IT: the greeting shown is one the phone has already (kept with HR's answers); none yet: the page of before. [pick]: the list in an order of his own, one a day, none again until all were shown. */
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'attend.dart' show AttendKit;
import 'hr_cache.dart';
import 'net.dart' show w3;

class Greeting {
  const Greeting(this.title, this.text, this.scene, this.pic);
  final String title, text, scene, pic;
}

class Cheer extends ChangeNotifier {
  Cheer._();
  static final i = Cheer._();
  static const _key = 'cheerHome', every = 20 * 60000;
  Map<String, dynamic>? _j;
  int _at = 0;

  /// his work of today as Home read it (My Work) – two small numbers on the greeting
  Map? work;
  String _who = '';

  Map<String, dynamic> get j {
    if (_who != HrCache.who) {
      _who = HrCache.who;
      _j = null;
      work = null;
      _at = 0;
    }
    return _j ??= HrCache.now(_key) ?? const {};
  }

  bool get on => j['on'] == true;
  bool get mayPost => j['may_post'] == true;
  Map? get bday => j['bday'] is Map ? j['bday'] as Map : null;
  List<Map> _l(String k) => [for (final x in (j[k] as List? ?? const []).whereType<Map>()) x];
  List<Map> get near => _l('near');
  List<Map> get today => [for (final x in near) if (x['in'] == 0) x];
  List<Map> get posts => _l('posts');
  List<Map> get thanks => _l('thanks');

  /// From the phone's store (the app just opened): the greetings are there before the server answers.
  Future<void> warm() async {
    if (_j == null || _j!.isEmpty) {
      final k = await HrCache.read(_key);
      if (k != null && (_j == null || _j!.isEmpty)) _j = {...k, 'posts': const [], 'thanks': const [], 'bday': null};
    }
  }

  Future<void> load(Future<Map<String, dynamic>> Function(Map<String, dynamic>) ask, {bool now = false}) async {
    final t = AttendKit.kit.now(), who = HrCache.who;
    j; // (another person: from the start)
    if (!now && _at > 0 && t - _at < every) return;
    _at = t;
    try {
      final r = await ask({'action': 'cheerHome'});
      if (who != HrCache.who) return;
      _j = r;
      HrCache.put(_key, r);
      notifyListeners();
    } catch (_) {/* an HR server of before, no network: what was there stays */}
  }

  /// a notification of it was pressed: Home asks at once
  static final wake = ValueNotifier<int>(0);
  void again() {
    _at = 0;
    wake.value++;
  }

  @visibleForTesting
  void reset() {
    _j = null;
    _at = 0;
    _who = '';
    work = null;
  }

  void drop(String k, Object? id) {
    _j = {...j, k: [for (final x in _l(k)) if (x['id'] != id) x]};
    notifyListeners();
  }

  void set(String k, Object? v) {
    _j = {...j, k: v};
    notifyListeners();
  }

  /// today's greeting for [side] ('in' | 'out' | 'bday'); null: there is none on this phone
  Greeting? pick(String side, {String name = '', DateTime? day}) {
    final l = [for (final g in _l('greets')) if (g['side'] == side && g['words'] is Map) g]..sort((a, b) => (a['id'] as num).compareTo(b['id'] as num));
    if (l.isEmpty) return null;
    final d = day ?? DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now()), n = d.toUtc().add(const Duration(hours: 5, minutes: 30)).millisecondsSinceEpoch ~/ 86400000;
    final g = l[orderOf(HrCache.who, side, l.length, n ~/ l.length)[n % l.length]], w = g['words'] as Map;
    List two(String k) => w[k] is List && (w[k] as List).length > 1 && '${(w[k] as List)[0]}'.isNotEmpty ? w[k] as List : (w['en'] as List? ?? const ['', '']);
    final v = switch (w3('en', 'mr', 'hi')) { 'mr' => two('mr'), 'hi' => two('hi'), _ => two('en') };
    final who = name.isNotEmpty ? name : '${j['first'] ?? ''}';
    String put(Object? t) => who.isEmpty ? '$t'.replaceAll(RegExp(r'[,\s]*\{name\}'), '').trim() : '$t'.replaceAll('{name}', who);
    return Greeting(put(v[0]), put(v[1]), '${g['scene']}', '${g['pic'] ?? ''}');
  }

  /// His own order of one round: the last of a round is never the first of the next.
  @visibleForTesting
  static List<int> orderOf(String who, String side, int n, int round) {
    List<int> one(int r) {
      var h = 17;
      for (final c in '$who|$side'.codeUnits) {
        h = (h * 31 + c) & 0x3fffffff;
      }
      return [for (var i = 0; i < n; i++) i]..shuffle(math.Random(h + r * 7919));
    }

    final o = one(round);
    if (n > 2 && round > 0 && one(round - 1).last == o.first) {
      final t = o[0];
      o[0] = o[1];
      o[1] = t;
    }
    return o;
  }
}

/// THE APP'S OWN SOUNDS (his pick: "santoor sound mast aahe") – IN goes up, OUT comes down, a birthday; the phone's media volume counts. A fault = no sound.
class LionSound {
  LionSound._();
  @visibleForTesting
  static void Function(String name)? fake;
  static VideoPlayerController? _c;
  static Future<void> play(String name) async {
    if (fake != null) return fake!(name);
    try {
      await _c?.dispose();
      final c = _c = VideoPlayerController.asset('assets/sound/$name.mp3', videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
      await c.initialize().timeout(const Duration(seconds: 4));
      await c.play();
    } catch (_) {/* no sound – never a fault of the page */}
  }
}
