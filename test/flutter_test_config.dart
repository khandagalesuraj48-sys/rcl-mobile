// (3.175.0) Runs before every test file of this folder. The screen tests written before Vehicle's Home in three (Fuel · Logbook ·
// Maintenance) walk the Home of before – still the Home of a person of one work only – so it is kept for them here;
// three_test.dart switches the three on again for itself.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, FileMode, Platform;
import 'dart:math' as math;
import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui;
import 'dart:ui' show Brightness;

import 'package:crypto/crypto.dart';
import 'package:flutter/gestures.dart' show HitTestResult;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/applock.dart';
import 'package:rcl_mobile/core/caps.dart';
import 'package:rcl_mobile/core/dictate.dart';
import 'package:rcl_mobile/screens/home.dart' show homeThree, vehicleSection;

/// (UI V3) SHOT_DIR=<folder>: the pictures of the screens go there (test/goldens is not touched); SHOT_DARK=1: the phone is in dark mode where a test does not choose.
class _Shots extends GoldenFileComparator {
  _Shots(this.dir);
  final String dir;
  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    await update(golden, imageBytes);
    return true;
  }

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {
    File('$dir/${golden.pathSegments.last}')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(imageBytes);
    if (Platform.environment['SHOT_CONTRAST'] == '1') contrastOf(imageBytes, golden.pathSegments.last, File('$dir.contrast'));
  }
}

/// (UI V3) SHOT_CONTRAST=1: every word on the picture against what is really painted behind it – under 4.5:1 (3:1 from 18.6 px semibold / 24 px) goes to <SHOT_DIR>.contrast
void contrastOf(Uint8List png, String name, File out) {
  final im = img.decodePng(png), root = WidgetsBinding.instance.rootElement;
  if (im == null || root == null) return;
  final view = WidgetsBinding.instance.platformDispatcher.views.first, screen = view.physicalSize / view.devicePixelRatio, k = im.width / screen.width;
  if ((im.height / screen.height - k).abs() > .02) return; // (a picture of a part)
  double lum(num r, num g, num b) {
    double f(num v) => (v /= 255) <= .03928 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
    return .2126 * f(r) + .7152 * f(g) + .0722 * f(b);
  }

  void see(RenderParagraph p) {
    if (!p.attached || !p.hasSize || p.size.isEmpty) return;
    final words = p.text.toPlainText().trim();
    final st = p.text.style ?? (p.text is TextSpan ? ((p.text as TextSpan).children?.whereType<TextSpan>().firstOrNull?.style) : null);
    if (words.length < 2 || st == null || (st.fontFamily ?? '').contains('Icons')) return;
    final r = MatrixUtils.transformRect(p.getTransformTo(null), Offset.zero & p.size).intersect(Offset.zero & screen);
    if (r.width < 4 || r.height < 4) return;
    final res = HitTestResult(); // on top there? (a page under a sheet is not judged)
    WidgetsBinding.instance.hitTestInView(res, r.center, view.viewId);
    final top = res.path.map((e) => e.target).whereType<RenderObject>().firstOrNull; // (a letter itself – a TextSpan – comes first)
    if (top == null || !_under(p, top)) return;
    final seen = <int, int>{};
    for (var y = (r.top * k).ceil(); y < (r.bottom * k).floor() && y < im.height; y++) {
      for (var x = (r.left * k).ceil(); x < (r.right * k).floor() && x < im.width; x++) {
        final c = im.getPixel(x, y), q = (c.r.toInt() >> 2) << 16 | (c.g.toInt() >> 2) << 8 | (c.b.toInt() >> 2);
        seen[q] = (seen[q] ?? 0) + 1;
      }
    }
    if (seen.isEmpty) return;
    final g = seen.entries.reduce((a, b) => a.value >= b.value ? a : b).key, gl = lum((g >> 16) << 2, ((g >> 8) & 63) << 2, (g & 63) << 2);
    final all = seen.values.fold(0, (a, b) => a + b);
    var best = 1.0; // the ink as painted: the strongest contrast that at least a few dots have
    for (final e in seen.entries) {
      if (e.value * 700 < all && e.value < 6) continue;
      final l = lum((e.key >> 16) << 2, ((e.key >> 8) & 63) << 2, (e.key & 63) << 2), c = (math.max(l, gl) + .05) / (math.min(l, gl) + .05);
      if (c > best) best = c;
    }
    final size = p.textScaler.scale(st.fontSize ?? 14), big = size >= 24 || (size >= 18.6 && (st.fontWeight?.value ?? 400) >= 600);
    if (best < (big ? 2.9 : 4.3)) out.writeAsStringSync('$name\t${best.toStringAsFixed(2)}\t${size.toStringAsFixed(0)}\t${words.replaceAll('\n', ' ')}\n', mode: FileMode.append);
  }

  void walk(Element e) {
    final o = e is RenderObjectElement ? e.renderObject : null;
    if (o is RenderParagraph) see(o);
    e.visitChildren(walk);
  }

  walk(root);
}

/// is [t] the words themselves or what they stand in?
bool _under(RenderObject p, RenderObject t) {
  RenderObject? a = p;
  for (var i = 0; i < 90 && a != null; i++, a = a.parent) {
    if (identical(a, t)) return true;
  }
  return false;
}

/// the shades under the cards as a phone draws them (the test's own way is a hard edge)
class _Phone extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
  @override
  late final TestPlatformDispatcher platformDispatcher = _Mode(platformDispatcher: ui.PlatformDispatcher.instance);
}

/// SHOT_DARK=1 / 0: every picture in the dark / the light mode, whatever its test chose – the same screen, size and people twice
class _Mode extends TestPlatformDispatcher {
  _Mode({required super.platformDispatcher});
  @override
  Brightness get platformBrightness => switch (Platform.environment['SHOT_DARK']) { '1' => Brightness.dark, '0' => Brightness.light, _ => super.platformBrightness };
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final shots = Platform.environment['SHOT_DIR'] ?? '';
  if (shots.isNotEmpty) _Phone();
  setUp(() {
    if (shots.isNotEmpty) goldenFileComparator = _Shots(shots);
    Caps.on = Platform.environment['CAPS'] == '1'; // (3.270.0) every word's first letter capital: caps_test.dart switches it on for itself
    homeThree = false;
    // (3.178.0) speak to type by a recording is the server's switch: off for the tests of before (the phone's own listening – theirs);
    // its own test switches it on
    Dictate.force = false;
    Dictate.fake = null;
    vehicleSection.value = '';
    // (3.187.0) the app lock's PIN / password is Argon2id – worked out off the screen's thread, which never ends inside a widget
    // test's own clock: the screen tests take a quick stand-in; lock_secure_test.dart / lock_test.dart put the real one back
    AppLock.kdf = (salt, code) async => base64Url.encode(sha256.convert(utf8.encode('test|$salt|$code')).bytes);
  });
  await testMain();
}
