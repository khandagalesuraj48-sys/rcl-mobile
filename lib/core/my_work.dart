/// (3.262.0 – his words of 28-12-2026: "Build it as a new "My Work" module inside your existing Lion app"; "linked to sign-out … the OUT is still saved";
/// his approved pictures 3 and 4) MY WORK – what the screens share (`screens/my_work.dart`, `screens/work_team.dart`): the words of a duty, the photo made
/// small, the sending of one report (each file once, the same number when it is pressed again), and [WorkOut] – "an OUT was marked a moment ago".
/// Everything is decided by rcl-hr (`lib/work.js`, `lib/act_work.js`); nothing of it is asked, waited for or written by an IN / OUT.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'lang.dart';

typedef WorkAskFn = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);
typedef WorkPut = Future<void> Function(String url, List<int> bytes, String type);

/// [hi]: a short sentence whose pattern ("by …") would turn other screens' words too – its Hindi stands here, not in the list of words
String wt(String en, String mr, [String hi = '']) => Lang.i.code == 'hi' && hi.isNotEmpty ? hi : Lang.i.pair(en, mr);
num wn(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String ws(Object? v) => '${v ?? ''}';
Map wm(Object? v) => v is Map ? v : const {};
List<Map> wl(Object? v) => [for (final x in (v as List? ?? const []).whereType<Map>()) x];
String wq(Object? v) => wn(v) == wn(v).roundToDouble() ? '${wn(v).round()}' : '${wn(v)}';

/// a duty's name in his language (HR may write it in Marathi too)
String dutyName(Map d) => Lang.i.code == 'mr' && ws(d['mr']).isNotEmpty ? ws(d['mr']) : ws(d['name']);

String photosWord(int n) => n == 1 ? wt('1 photo', '1 photo') : wt('$n photos', '$n photo');

/// what a duty needs, in a few words: "Quantity + photo", "3 photos", "Tick by the ERP"
String dutyNeeds(Map d) {
  if (ws(d['auto']).isNotEmpty) return wt('Your entry in the ERP ticks it', 'ERP मध्ये entry केली की स्वतः tick होते');
  final p = wn(d['photos']).round(), u = ws(d['unit']).isNotEmpty;
  if (u && p > 0) return '${wt('Quantity', 'किती झाले')} + ${photosWord(p)}';
  if (u) return wt('Quantity', 'किती झाले');
  return p > 0 ? photosWord(p) : wt('One press', 'एक press');
}

Uint8List _small(Uint8List raw) {
  final im = img.decodeImage(raw);
  if (im == null) return raw;
  final big = math.max(im.width, im.height), s = big > 1280 ? img.copyResize(im, width: im.width >= im.height ? 1280 : null, height: im.height > im.width ? 1280 : null) : im;
  final out = Uint8List.fromList(img.encodeJpg(s, quality: 66));
  return out.length < raw.length ? out : raw;
}

/// (a test: worked out here, not on another isolate)
@visibleForTesting
bool workHere = false;

/// A work photo as it is sent: at most 1280 pixels, about 150 – 200 KB – its time and place stay written on it.
Future<Uint8List> workJpg(Uint8List raw) async {
  try {
    return workHere ? _small(raw) : await compute(_small, raw);
  } catch (_) {
    return raw;
  }
}

/// One report being sent. Pressed again after a fault: the files that arrived are not sent twice, and HR keeps the same number once.
class WorkSend {
  WorkSend(this.ask, this.put);
  final WorkAskFn ask;
  final WorkPut put;
  final String cid = 'w${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${math.Random().nextInt(1 << 30).toRadixString(36)}';
  final Map<Object, String> _sent = Map.identity();

  Future<List<Map<String, Object?>>> files(List<Uint8List> photos, Uint8List? voice, int seconds) async {
    final out = <Map<String, Object?>>[];
    for (final p in photos) {
      out.add({'path': _sent[p] ??= await _one(await workJpg(p), 'photo', 'image/jpeg'), 'kind': 'photo'});
    }
    if (voice != null) out.add({'path': _sent[voice] ??= await _one(voice, 'voice', 'audio/mp4'), 'kind': 'voice', 'seconds': seconds});
    return out;
  }

  Future<String> _one(Uint8List b, String kind, String type) async {
    final u = await ask({'action': 'workFileUrl', 'kind': kind, 'ext': kind == 'voice' ? 'm4a' : 'jpg'});
    await put(ws(u['url']), b, type);
    return ws(u['path']);
  }
}

/// An OUT was just marked (attendance.dart adds one – nothing else is done there): HR Home asks afterwards what is left of his work.
class WorkOut {
  WorkOut._();
  static final marked = ValueNotifier<int>(0);
}
