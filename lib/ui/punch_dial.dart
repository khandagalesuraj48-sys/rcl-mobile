/// THE CIRCLE OF IN / OUT on Home (UI V3: one flat colour, no glow) (3.265.0 – his approved picture of 28-12-2026: "attendance card small kr jyat punch in out aahe"): a GREEN disc marks IN, a RED one OUT (3.266.0 – his words of 29-12-2026: "Punch in and out green and red adhi hota tasch thew"), a plain one says there is nothing to mark; the thin
/// gold ring – how far his shift has gone. Only a drawing: what a touch does is Home's (it replaces the big dial of 3.153.0).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tokens.dart';
import 'type.dart';

class PunchDial extends StatelessWidget {
  const PunchDial({super.key, required this.size, required this.now, required this.big, required this.under, this.dim = false, this.tone});
  final double size;

  /// where "now" stands between his shift's start and end, 0 to 1 (null: not known)
  final double? now;
  final String big, under;

  /// it cannot be marked / today is done: no gold on the ring
  final bool dim;

  /// 'in' – green, 'out' – red, null – the plain disc
  final String? tone;

  @override
  Widget build(BuildContext context) {
    final on = tone != null;
    final fill = tone == 'in' ? C.okFill : tone == 'out' ? C.badFill : C.inset, ink = on ? Colors.white : C.ink;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _Ring(dim ? null : now),
        child: Center(
          child: Container(
            width: size - 18,
            height: size - 18,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(shape: BoxShape.circle, color: fillOf(fill)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(big, style: Ty.action.copyWith(fontWeight: FontWeight.w600, color: ink, height: 1.25)),
                const SizedBox(height: 2),
                Text(under, style: Ty.nav.copyWith(color: on ? ink : C.muted, height: 1.3)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.now);
  final double? now;
  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(3), p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = C.inset);
    final n = now;
    if (n != null && n > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * n, false, p..color = C.gold);
  }

  @override
  bool shouldRepaint(_Ring o) => o.now != now;
}
