/* THE HEAD OF HR HOME (3.266.0, 29-12-2026 – his words: "home screen je aahe good morning war gele, notification bell te war aahe, te fkt connected dakhwaych aahe"): the greeting, Messages and the bell stand ON the blue card – one royal
 * ground from the phone's clock down to his code · department · manager, with the card's own shades, fine gold lines and gold foot (ui/royal.dart). It paints a little above itself, under the clock. Only a drawing. */
import 'package:flutter/material.dart';

import 'crest.dart' show CrestLines;
import 'royal.dart';

class HomeHead extends CustomPainter {
  const HomeHead({required this.dark});
  final bool dark;
  static const _over = 160.0, _round = 38.0;

  @override
  void paint(Canvas canvas, Size z) {
    final all = Rect.fromLTRB(0, -_over, z.width, z.height), seen = Rect.fromLTRB(0, -40, z.width, z.height);
    final body = RRect.fromRectAndCorners(all, bottomLeft: const Radius.circular(_round), bottomRight: const Radius.circular(_round));
    canvas.drawRRect(body.shift(const Offset(0, 6)), Paint()
      ..color = dark ? const Color(0x80000000) : const Color(0x330F1F3D)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRect(all, Paint()..shader = (dark ? Royal.graphite : Royal.blue).createShader(seen));
    canvas.translate(0, -60);
    CrestLines(eddy: Offset(z.width * .86, 120), ring: 110, color: dark ? const Color(0x24C8A664) : const Color(0x3DE6B94E), depth: 1).paint(canvas, Size(z.width, z.height + 60));
    canvas.restore();
    Royal.line(canvas, seen, dark: dark, radius: _round);
  }

  @override
  bool shouldRepaint(HomeHead o) => o.dark != dark;
}
