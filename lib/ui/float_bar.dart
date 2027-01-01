/* THE ONE FLOATING MATERIAL (UI V3): a tinted glass that lets a little of the page through, a fine light edge, a soft shade under it – for what floats over a page (the bar at the foot) and nothing else; cards, forms, tables and maps stay
 * solid. "Remove animations" / high contrast of the phone, or an old phone: the same shape, opaque. Its words are always on enough tint to be read, also over a map. */
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'tokens.dart';
import 'type.dart';

class FloatGlass extends StatelessWidget {
  const FloatGlass({super.key, required this.child, this.radius = 32});
  final Widget child;
  final double radius;

  /// a phone that asked for less (or a test): no blur behind, an opaque ground
  static bool? plain;

  static const _tint = Tok(0xE6FFFFFF, 0xE61C2C48), _solid = Tok(0xFFFFFFFF, 0xFF1C2C48);
  static const _edge = Tok(0xFFFFFFFF, 0x33FFFFFF), _line = Tok(0x1F14265B, 0x26FFFFFF);

  @override
  Widget build(BuildContext context) {
    final still = plain ?? (Mo.still(context) || MediaQuery.highContrastOf(context));
    final box = BorderRadius.circular(radius);
    final face = DecoratedBox(
      decoration: BoxDecoration(color: still ? _solid : _tint, borderRadius: box, border: Border.all(color: _line)),
      child: Stack(children: [
        // the light on its upper edge
        Positioned(left: radius * .7, right: radius * .7, top: 0, child: const SizedBox(height: 1, child: ColoredBox(color: _edge))),
        child,
      ]),
    );
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: box, boxShadow: const [BoxShadow(color: C.shadowDeep, blurRadius: 20, offset: Offset(0, 6))]),
      child: ClipRRect(borderRadius: box, child: still ? face : BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: face)),
    );
  }
}

/// The bar at the foot: one capsule, clear of the sides and of the phone's own buttons.
class FloatBar extends StatelessWidget {
  const FloatBar({super.key, required this.child, this.end});
  final Widget child;

  /// a round button beside it (Vehicle's +)
  final Widget? end;
  static const height = 64.0, gap = 10.0;

  /// How much a page's own button must stand higher to be clear of the bar – 0 on a page without the bar.
  static double over(BuildContext c) => (MediaQuery.paddingOf(c).bottom - MediaQuery.viewPaddingOf(c).bottom).clamp(0.0, 200.0);

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, gap, 16, gap),
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Row(children: [
                  Expanded(child: FloatGlass(child: Padding(padding: const EdgeInsets.all(6), child: ConstrainedBox(constraints: const BoxConstraints(minHeight: height - 14), child: child)))),
                  if (end != null) ...[const SizedBox(width: 12), end!],
                ]),
              ),
            ),
          ),
        ),
      );
}

/// One place of the bar: its sign over its name; the open one on a navy pill, pale gold and white.
class FloatItem extends StatelessWidget {
  const FloatItem({super.key, required this.on, required this.label, required this.onTap, required this.sign, required this.name, this.nameKey});
  final bool on;
  final String label, name;
  final Widget sign;
  final VoidCallback onTap;
  final Key? nameKey;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: Mo.still(context) ? Duration.zero : const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(color: on ? C.brand : const Color(0x000A112C), borderRadius: BorderRadius.circular(26), border: Border.all(color: on ? C.buttonEdge : const Color(0x00FFFFFF))),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
              SizedBox(height: 26, child: sign),
              FittedBox(fit: BoxFit.scaleDown, child: Text(name, key: nameKey, maxLines: 1, style: Ty.nav.copyWith(color: on ? Colors.white : C.muted, height: 1.25))),
            ]),
          ),
        ),
      );
}
