/* THE ROYAL HEAD (3.266.0, 29-12-2026 – his words: "purn app chukich colour bharle … royal feel hawa hota golden plus blue cha"; "The gold, shades, shapes, dark blue shading … royal feel app cha nighun gela"): the top of EVERY page –
 * the deep blue of Home's own card with its fine gold lines, white words, its round foot. One place for all: hrHead (HR), AppBar (the theme's [RoyalEdge]), toneBar (the modules' bands), My team, Settings.
 * (UI V3) the same blue in the dark mode; no gold edge. **A NEW page** takes one of these – never a head of its own colour. Look only. */
import 'package:flutter/material.dart';

import 'crest.dart' show CrestLines;

abstract final class Royal {
  static const blue = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF070D24), Color(0xFF16286A), Color(0xFF24408A)], stops: <double>[0, .62, 1]);
  static const graphite = blue; // (UI V3) the head keeps the brand's blue in the dark too

  /// one colour, for a bar that can carry no shades (the theme's AppBar)
  static const flat = Color(0xFF14265B), flatDark = flat;
  static const gold = Color(0xFFF1CC78), goldDark = gold;
  static const soft = Color(0xFFDCE5FA);

  static const round = 24.0;

  /// the fine lines of the survey sheet on the blue: gold at an eighth of its strength (the Salary card's own drawing)
  static const lines = Color(0x26F1CC78);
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
          decoration: BoxDecoration(gradient: Royal.blue),
          child: LayoutBuilder(
            builder: (_, box) => CustomPaint(
              painter: CrestLines(eddy: Offset(box.maxWidth * .86, 40), ring: 96, color: Royal.lines, depth: 1),
              child: RoyalScope(child: child ?? const SizedBox.expand()),
            ),
          ),
        ),
      );
}

/// The foot of the theme's AppBar: its round corners.
class RoyalEdge extends RoundedRectangleBorder {
  const RoyalEdge({bool dark = false}) : super(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Royal.round)));
}

/// (UI V3) what stands behind the words of an AppBar: the same blue and lines as every other head.
class BarGround extends StatelessWidget {
  const BarGround({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(child: RepaintBoundary(child: RoyalGround(dark: false)));
}
