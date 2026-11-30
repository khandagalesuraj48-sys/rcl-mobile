/* (3.178.0, Mechanical update-296 – asked 30-11-2026 with the picture of the mic he wants: "2 mick disatat ek pn proper work krt nahi first
 * ek bip hot bolat astana auto prt bip aawaj krte band hote time khup ghete he as nkoy perfect"; his answer "1") SPEAK TO TYPE BY A
 * RECORDING. The phone's own listening (speech_to_text) beeps when it starts, ends by itself at a pause and beeps again. Here the
 * phone only RECORDS (package record: AAC in .m4a, one channel, 32 kbps) while he speaks – no beep, a pause ends nothing – until ✓;
 * then the recording goes to Mechanical (speechText – Google Cloud Speech-to-Text there) and the words come back.
 *   • the recording is cut in pieces of under a minute (the service reads at most a minute at once): after 40 seconds at the first
 *     quiet moment, at 52 seconds whatever is said; at most 5 minutes in all;
 *   • the loudness of now, eight times a second – the waves of the bar (ui/dictate_bar.dart);
 *   • the server says whether it is switched on (SPEECH_TEXT in Vercel); off, no sign-in of Mechanical, or no answer: [ready] is false
 *     and the screen listens the way it did before (core/voice.dart). */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'api.dart';

/// The server says speak to type is not switched on (any more).
class DictateOff implements Exception {}

class Dictate {
  Dictate._();
  static final i = Dictate._();

  /// (a test) on / off without asking the server; null = ask it
  @visibleForTesting
  static bool? force;

  /// (a test) no microphone on a test computer – the pieces [stop] gives instead
  @visibleForTesting
  static List<Uint8List> Function()? fake;

  static const _soft = Duration(seconds: 40), _hard = Duration(seconds: 52);
  static const kMax = Duration(minutes: 5);

  bool? _on;
  DateTime _asked = DateTime.fromMillisecondsSinceEpoch(0);

  /// Is speak to type by a recording there for this sign-in? (asked once in 10 minutes; a server that did not answer: asked again
  /// after a minute)
  Future<bool> ready(Api api) async {
    if (force != null) return force!;
    if ((api.token ?? '').isEmpty) return false;
    final on = _on;
    if (on != null && DateTime.now().difference(_asked) < const Duration(minutes: 10)) return on;
    try {
      final r = await api.call('speechText', [
        {'ask': 1}
      ]).timeout(const Duration(seconds: 6));
      _on = r is Map && r['on'] == true;
      _asked = DateTime.now();
    } catch (_) {
      _on = false;
      _asked = DateTime.now().subtract(const Duration(minutes: 9));
    }
    return _on!;
  }

  /// (a test) what the server said is forgotten: it is asked again
  @visibleForTesting
  void forget() => _on = null;

  /// The loudness of the last moments, each 0 … 1 (the newest last) – the waves.
  final ValueNotifier<List<double>> level = ValueNotifier(const []);

  /// How long he has been speaking.
  final ValueNotifier<Duration> time = ValueNotifier(Duration.zero);

  /// Five minutes are over: the screen ends it as if ✓ was pressed.
  VoidCallback? onMax;

  AudioRecorder? _r;
  String? _path;
  DateTime _t0 = DateTime.now(), _p0 = DateTime.now();
  Timer? _tick;
  final List<Uint8List> _pieces = [];
  bool recording = false;
  bool _turning = false, _beating = false, _maxed = false;

  /// Starts recording; false = the microphone is not allowed or this device cannot record.
  Future<bool> start() async {
    if (recording) return true;
    _pieces.clear();
    level.value = const [];
    time.value = Duration.zero;
    _maxed = false;
    _t0 = DateTime.now();
    if (fake != null) {
      recording = true;
      return true;
    }
    try {
      final r = _r ??= AudioRecorder();
      if (!await r.hasPermission()) return false;
      await _begin(r);
      recording = true;
      _tick = Timer.periodic(const Duration(milliseconds: 125), (_) => _beat());
      return true;
    } catch (_) {
      recording = false;
      return false;
    }
  }

  Future<void> _begin(AudioRecorder r) async {
    final d = await getTemporaryDirectory();
    _path = '${d.path}/dictate_${DateTime.now().microsecondsSinceEpoch}.m4a';
    await r.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 32000, sampleRate: 16000, numChannels: 1), path: _path!);
    _p0 = DateTime.now();
  }

  Future<void> _beat() async {
    final r = _r;
    if (r == null || !recording || _turning || _beating) return;
    _beating = true;
    try {
      var db = -60.0;
      try {
        db = (await r.getAmplitude()).current;
      } catch (_) {}
      if (db.isNaN) db = -60;
      final v = ((db + 50) / 50).clamp(0.0, 1.0).toDouble();
      final was = level.value;
      level.value = [...(was.length >= 48 ? was.sublist(was.length - 47) : was), v];
      final now = DateTime.now();
      time.value = now.difference(_t0);
      if (!recording) return;
      final age = now.difference(_p0);
      if (age >= _hard || (age >= _soft && v < .2)) await _turn();
      if (!_maxed && now.difference(_t0) >= kMax) {
        _maxed = true;
        onMax?.call();
      }
    } finally {
      _beating = false;
    }
  }

  // one piece is closed and the next begun (a blink of the recording – at a quiet moment where there is one)
  Future<void> _turn() async {
    final r = _r;
    if (r == null || _turning) return;
    _turning = true;
    try {
      await _take(r);
      if (recording) await _begin(r);
    } catch (_) {/* the piece of now is lost; the next one goes on */} finally {
      _turning = false;
    }
  }

  Future<void> _take(AudioRecorder r) async {
    final p = await r.stop() ?? _path;
    _path = null;
    if (p == null) return;
    final f = File(p);
    try {
      final b = await f.readAsBytes();
      if (b.length > 600) _pieces.add(b);
    } catch (_) {}
    try {
      await f.delete();
    } catch (_) {}
  }

  Future<void> _wait() async {
    for (var n = 0; (_turning || _beating) && n < 60; n++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  /// Ends the recording and gives its pieces (none: nothing was recorded).
  Future<List<Uint8List>> stop() async {
    if (!recording) return const [];
    recording = false;
    _tick?.cancel();
    _tick = null;
    if (fake != null) return fake!();
    await _wait();
    final r = _r;
    if (r != null) {
      try {
        await _take(r);
      } catch (_) {}
    }
    final out = List<Uint8List>.of(_pieces);
    _pieces.clear();
    return out;
  }

  /// Ends the recording; nothing of it is kept.
  Future<void> cancel() async {
    final f = fake;
    fake = null;
    try {
      await stop();
    } catch (_) {} finally {
      fake = f;
    }
    recording = false;
  }

  /// The words of the pieces, in order (the server's speech service). An [ApiError] says in words why not; [DictateOff]: it is not
  /// switched on any more.
  Future<String> words(Api api, List<Uint8List> pieces, String lang) async {
    final out = <String>[];
    for (final p in pieces) {
      final r = await api.call('speechText', [
        {'data': 'data:audio/mp4;base64,${base64Encode(p)}', 'lang': lang}
      ]);
      if (r is Map && r['off'] == true) {
        _on = false;
        _asked = DateTime.now();
        throw DictateOff();
      }
      final t = r is Map ? '${r['text'] ?? ''}'.trim() : '';
      if (t.isNotEmpty) out.add(t);
    }
    return out.join(' ');
  }
}
