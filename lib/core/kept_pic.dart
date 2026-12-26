/* (3.256.0 – his order of 26-12-2026: "आधी आलेली सुरक्षित माहिती cache मध्ये ठेव … बदल झाल्यावरच संबंधित माहिती update कर", "अनावश्यक … कमी कर") A FACE IS FETCHED ONCE.
 * HR gives the same photo a new link (its token) at every reading, so a phone fetched the whole photo (≈330 KB) again and again – 765 MB a day for all. The photo's PLACE
 * (the link without its token) is the same until he sets another photo – then its place is new too. So the picture is kept by its place: in memory while the app runs, and
 * on the phone as a small picture (256 px), sealed like everything else of HR (core/hr_vault.dart); no key = not kept. Gone at sign-out. Only the
 * small round faces use it; a paper, a punch's photo or a proof is never kept on the phone. */
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:image/image.dart' as img;

import 'attend.dart' show AttendKit;
import 'hr_vault.dart';

/// a small copy of the photo – a face of 52 points needs no more
Uint8List? _small(Uint8List full) {
  final p = img.decodeImage(full);
  if (p == null) return null;
  final t = img.bakeOrientation(p), s = t.width <= 256 && t.height <= 256 ? t : (t.width >= t.height ? img.copyResize(t, height: 256) : img.copyResize(t, width: 256));
  return Uint8List.fromList(img.encodeJpg(s, quality: 82));
}

@immutable
class KeptPic extends ImageProvider<KeptPic> {
  const KeptPic(this.url, {this.keep = true});
  final String url;

  /// (3.258.0) false: a punch's photo – known by its place like a face (a new link of the same photo fetches nothing), but in memory only, never on the phone
  final bool keep;

  /// its place – the link without the token: the same photo, whatever link came with it
  String get place => url.split('?').first;
  static const _pre = 'hrp_';
  static String file(String place) => '$_pre${place.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_').split('_').reversed.take(14).toList().reversed.join('_')}.jpg';

  @override
  Future<KeptPic> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(KeptPic key, ImageDecoderCallback decode) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1, debugLabel: 'a face');

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final name = file(place);
    try {
      final raw = keep ? await AttendKit.kit.readBytes(name) : null;
      final b = raw == null || !HrVault.sealedBytes(raw) ? null : await HrVault.openBytes(name, raw);
      if (b != null && b.isNotEmpty) return await decode(await ui.ImmutableBuffer.fromUint8List(b));
    } catch (_) {/* not kept, or not to be opened now: fetched */}
    final c = HttpClient();
    try {
      final r = await (await c.getUrl(Uri.parse(url))).close();
      if (r.statusCode != 200) {
        await r.drain<void>();
        throw NetworkImageLoadException(statusCode: r.statusCode, uri: Uri.parse(place));
      }
      final full = await consolidateHttpClientResponseBytes(r);
      if (keep) unawaited(_keep(name, full));
      return await decode(await ui.ImmutableBuffer.fromUint8List(full));
    } catch (_) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this)); // (asked again at the next drawing, with the link of then)
      rethrow;
    } finally {
      c.close();
    }
  }

  static Future<void> _keep(String name, Uint8List full) async {
    try {
      final s = await compute(_small, full), sealed = s == null ? null : await HrVault.sealBytes(name, s);
      if (sealed != null && HrVault.sealedBytes(sealed)) await AttendKit.kit.writeBytes(name, sealed);
    } catch (_) {/* not kept: fetched again next time */}
  }

  /// Signed out (or his own photo changed): the kept faces go.
  static Future<int> forget() async {
    var n = 0;
    try {
      for (final f in await AttendKit.kit.names()) {
        if (!f.startsWith(_pre)) continue;
        await AttendKit.kit.delete(f);
        n++;
      }
    } catch (_) {/* they are sealed; the next sign-out tries again */}
    return n;
  }

  @override
  bool operator ==(Object other) => other is KeptPic && other.place == place;
  @override
  int get hashCode => place.hashCode;
  @override
  String toString() => 'KeptPic($place)';
}
