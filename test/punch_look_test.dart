// (3.200.0 – his pictures of 06-12-2026) the punch's own look: only a face that fills the oval is taken, and only the face is kept;
// the waiting of a one-press punch shows its steps. The pictures: punch_wait_0…3, selfie_none / small / ok / free (tag golden).
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rcl_mobile/screens/punch_look.dart';

import 'screens_test.dart' show loadFonts, pics;

/// a made-up photo (no person): a wall, and a pale oval where a face would be – [w] × [h]
Uint8List photo({int w = 480, int h = 640}) {
  final im = img.Image(width: w, height: h);
  img.fill(im, color: img.ColorRgb8(206, 198, 184));
  img.fillCircle(im, x: w ~/ 2, y: (h * .45).round(), radius: (w * .2).round(), color: img.ColorRgb8(196, 140, 108));
  return Uint8List.fromList(img.encodeJpg(im, quality: 90));
}

Widget room() => Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE9E4DA), Color(0xFFBFB5A3)])),
      child: const Align(alignment: Alignment(0, -.05), child: SizedBox(width: 150, height: 196, child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFFC48C6C), borderRadius: BorderRadius.all(Radius.elliptical(75, 98)))))),
    );

void main() {
  group('a face that fills the oval – nothing else', () {
    const W = 480.0, H = 640.0;
    test('no face, two faces, too small, not in the middle, turned away – none of them is taken', () {
      expect(selfieFit(faces: const [], w: W, h: H), SelfieFit.none, reason: 'an object, a ceiling, a room');
      expect(selfieFit(faces: const [Rect.fromLTWH(140, 160, 200, 250), Rect.fromLTWH(10, 20, 150, 190)], w: W, h: H), SelfieFit.many);
      expect(selfieFit(faces: const [Rect.fromLTWH(140, 160, 200, 250), Rect.fromLTWH(10, 20, 30, 40)], w: W, h: H), SelfieFit.ok, reason: 'a small face far behind does not count');
      expect(selfieFit(faces: const [Rect.fromLTWH(200, 240, 90, 110)], w: W, h: H), SelfieFit.small, reason: 'the whole person far away: come closer');
      expect(selfieFit(faces: const [Rect.fromLTWH(0, 300, 200, 250)], w: W, h: H), SelfieFit.off);
      expect(selfieFit(faces: const [Rect.fromLTWH(140, 160, 200, 250)], w: W, h: H, yaw: 40), SelfieFit.turned);
      expect(selfieFit(faces: const [Rect.fromLTWH(140, 160, 200, 250)], w: W, h: H), SelfieFit.ok);
      expect(selfieFit(faces: const [Rect.fromLTWH(170, 200, 140, 175)], w: W, h: H, still: true), SelfieFit.ok, reason: 'a photo is taken a little wider');
    });

    test('the photo kept is the face with a little around it – 3 : 4, inside the picture, never the room', () {
      final (f, out) = selfieFromPhoto(photo(), const [Rect.fromLTWH(140, 170, 200, 240)]);
      expect(f, SelfieFit.ok);
      final im = img.decodeJpg(out!)!;
      expect((im.width / im.height - .75).abs() < .02, true, reason: '${im.width} × ${im.height}');
      expect(im.width < 480 && im.height < 640, true, reason: 'cut – not the whole photo');
      // a face at the edge: the cut moves in, never out of the picture
      final (f2, out2) = selfieFromPhoto(photo(), const [Rect.fromLTWH(150, 120, 190, 230)]);
      expect([f2, out2 != null], [SelfieFit.ok, true]);
      // no face in the photo: nothing
      final (f3, out3) = selfieFromPhoto(photo(), const []);
      expect([f3, out3], [SelfieFit.none, null]);
      // not a picture
      expect(selfieFromPhoto(Uint8List.fromList([1, 2, 3]), const [Rect.fromLTWH(140, 170, 200, 240)]).$2, null);
    });
  });

  group('the pictures', () {
    setUpAll(loadFonts);
    void phone(WidgetTester t) {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
    }

    testWidgets('the waiting of a one-press punch: day → place → camera → marking', (t) async {
      phone(t);
      final face = selfieFromPhoto(photo(), const [Rect.fromLTWH(140, 170, 200, 240)]).$2!;
      for (final st in [0, 1, 2, 3]) {
        await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Poppins'), home: PunchWait(stage: st, kind: 'in', place: 'Site office', face: st == 3 ? face : null)));
        await t.pump(const Duration(milliseconds: 900));
        await pics(t);
        expect(find.byKey(const Key('att-auto-radar')), st < 2 ? findsOneWidget : findsNothing);
        if (st == 2) expect(find.text('You are at Site office'), findsOneWidget);
        if (st == 3) expect(find.byKey(const Key('att-auto-face')), findsOneWidget);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/punch_wait_$st.png'));
      }
      await t.pumpWidget(const SizedBox());
    }, tags: ['golden']);

    testWidgets('the selfie: no face – off; too far – off; a face – on, taken by itself; no face finder – the button as before', (t) async {
      phone(t);
      for (final (name, fit, hold, free) in const [('none', SelfieFit.none, 0.0, false), ('small', SelfieFit.small, 0.0, false), ('ok', SelfieFit.ok, .65, false), ('free', SelfieFit.waiting, 0.0, true)]) {
        var taken = 0;
        await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Poppins'), home: SelfieView(preview: room(), fit: fit, hold: hold, free: free, stamp: 'IN · 14-10-2026 · Site office', onTake: () => taken++)));
        await t.pump();
        await t.tap(find.byKey(const Key('selfie-take')), warnIfMissed: false);
        expect(taken, fit == SelfieFit.ok || free ? 1 : 0, reason: '$name: the button is on only for a face that fills the oval (or with no face finder)');
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/selfie_$name.png'));
      }
    }, tags: ['golden']);
  });
}
