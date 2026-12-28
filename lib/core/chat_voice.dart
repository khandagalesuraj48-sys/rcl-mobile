/* A VOICE MESSAGE (3.265.0): recorded with the package record (AAC in .m4a, one channel, 32 kbps – about 240 KB a minute; at most 3 minutes), read into memory, the file let go at once. It is sealed before it leaves the phone (chat_seal.dart). */
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class ChatVoice {
  static const maxSeconds = 180;

  /// (a test) no microphone on a test computer
  @visibleForTesting
  static Uint8List? Function()? fake;
  AudioRecorder? _r;
  String? _path;

  /// false: the microphone was not allowed
  Future<bool> start() async {
    if (fake != null) return true;
    final r = _r ??= AudioRecorder();
    if (!await r.hasPermission()) return false;
    _path = '${(await getTemporaryDirectory()).path}/chat_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await r.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 32000, sampleRate: 16000, numChannels: 1), path: _path!);
    return true;
  }

  Future<Uint8List?> stop() async {
    if (fake != null) return fake!();
    final r = _r, p = _path;
    _path = null;
    if (r == null || p == null) return null;
    final f = File(await r.stop() ?? p);
    if (!await f.exists()) return null;
    final b = await f.readAsBytes();
    await f.delete().catchError((Object _) => f);
    return b.length < 1000 ? null : b;
  }

  Future<void> dispose() async {
    await stop().catchError((_) => null);
    await _r?.dispose();
    _r = null;
  }
}
