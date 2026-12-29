/* THE ROYAL HEAD (3.266.0, 29-12-2026 – his words: "purn app chukich colour bharle … royal feel hawa hota golden plus blue cha"; "The gold, shades, shapes, dark blue shading … royal feel app cha nighun gela"): the top of EVERY page –
 * the deep blue of Home's own card with its fine gold lines, white words, a gold edge along its round foot. One place for all: hrHead (HR), AppBar (the theme's [RoyalEdge]), toneBar (the modules' bands), My team, Settings.
 * On the dark look: graphite with the quiet gold. **A NEW page** takes one of these – never a head of its own colour. Look only. */
import 'package:flutter/material.dart';

import 'crest.dart' show CrestLines;

abstract final class Royal {
  static const blue = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF070D24), Color(0xFF16286A), Color(0xFF24408A)], stops: <double>[0, .62, 1]);
  static const graphite = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF18181B), Color(0xFF242428), Color(0xFF2E2D2A)], stops: <double>[0, .62, 1]);

  /// one colour, for a bar that can carry no shades (the theme's AppBar)
  static const flat = Color(0xFF111F52), flatDark = Color(0xFF1F1F22);
  static const gold = Color(0xFFF1D27A), goldDark = Color(0xFFC8A664);
  static const soft = Color(0xFFC9D3EE);

  /// the gold line along the foot
  static const edge = LinearGradient(colors: [Color(0xFFB07C19), Color(0xFFF7DE8E), Color(0xFFDDAD40), Color(0xFFB07C19)], stops: <double>[0, .35, .7, 1]);
  static const edgeDark = LinearGradient(colors: [Color(0xFF6E5A30), Color(0xFFC8A664), Color(0xFF6E5A30)]);
  static const round = 24.0;

  static void line(Canvas c, Rect r, {required bool dark, double radius = round}) {
    final q = radius.clamp(0.0, r.height / 2).toDouble();
    final p = Path()
      ..moveTo(r.left + .9, r.bottom - q)
      ..arcToPoint(Offset(r.left + q, r.bottom - .9), radius: Radius.circular(q), clockwise: false)
      ..lineTo(r.right - q, r.bottom - .9)
      ..arcToPoint(Offset(r.right - .9, r.bottom - q), radius: Radius.circular(q), clockwise: false);
    c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..shader = (dark ? edgeDark : edge).createShader(r));
  }
}

/// What is inside a royal head: words and signs are white there ([headInk]); a small box is glass (hrIconBox, headPill).
class RoyalScope extends InheritedWidget {
  const RoyalScope({super.key, required super.child});
  static bool of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<RoyalScope>() != null;
  @override
  bool updateShouldNotify(RoyalScope old) => false;
}

/// The head's own ground: its shades, the gold lines, the gold edge – [child] on it.
class RoyalGround extends StatelessWidget {
  const RoyalGround({super.key, required this.dark, this.child, this.card = false});
  final bool dark;

  /// inside a card (its own corners and edge): no foot line, no round foot
  final bool card;
  final Widget? child;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: card ? BorderRadius.zero : const BorderRadius.vertical(bottom: Radius.circular(Royal.round)),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: dark ? Royal.graphite : Royal.blue),
          child: LayoutBuilder(
            builder: (_, box) => CustomPaint(
              painter: CrestLines(eddy: Offset(box.maxWidth * .86, 40), ring: 96, color: dark ? const Color(0x24C8A664) : const Color(0x3DE6B94E), depth: 1),
              foregroundPainter: card ? null : _Foot(dark),
              child: RoyalScope(child: child ?? const SizedBox.expand()),
            ),
          ),
        ),
      );
}

class _Foot extends CustomPainter {
  _Foot(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) => Royal.line(canvas, Offset.zero & size, dark: dark);
  @override
  bool shouldRepaint(_Foot o) => o.dark != dark;
}

/// The same foot for the theme's AppBar: round corners and the gold line.
class RoyalEdge extends RoundedRectangleBorder {
  const RoyalEdge({this.dark = false}) : super(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Royal.round)));
  final bool dark;
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) => Royal.line(canvas, rect, dark: dark);
  @override
  ShapeBorder scale(double t) => this;
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => this;
  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b;
}
