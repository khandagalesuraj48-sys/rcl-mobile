/// THE CIRCLE OF IN / OUT on Home (3.265.0 – his approved picture of 28-12-2026: "attendance card small kr jyat punch in out aahe"): a GREEN disc marks IN, a RED one OUT (3.266.0 – his words of 29-12-2026: "Punch in and out green and red adhi hota tasch thew"), a plain one says there is nothing to mark; the thin
/// gold ring – how far his shift has gone. Only a drawing: what a touch does is Home's (it replaces the big dial of 3.153.0).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'hr_skin.dart';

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
    final on = tone != null, k = size / 106;
    final fill = tone == 'in' ? const [Color(0xFF45DE8F), Color(0xFF1FB36B), Color(0xFF128A4E)] : tone == 'out' ? const [Color(0xFFFF7A6E), Color(0xFFE5392F), Color(0xFFB9221C)] : sk.dark ? const [Color(0xFF3A3A40), Color(0xFF1E1E22)] : const [Colors.white, Color(0xFFE6E9F4)];
    final ink = on ? Colors.white : sk.ink;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _Ring(dim ? null : now, sk.dark ? const Color(0xFF2E2E33) : const Color(0xFFE6E9F3)),
        child: Center(
          child: Container(
            width: size - 18 * k,
            height: size - 18 * k,
            padding: EdgeInsets.all(10 * k),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(center: const Alignment(-.3, -.5), radius: 1, colors: fill),
              boxShadow: [BoxShadow(color: (on ? fill.last : const Color(0xFF0F1F3D)).withValues(alpha: on ? .4 : .14), blurRadius: 12, offset: const Offset(0, 5))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(big, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, fontWeight: FontWeight.w800, height: 1.2, color: ink)),
                const SizedBox(height: 2),
                Text(under, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, height: 1.2, color: on ? ink : sk.muted)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.now, this.track);
  final double? now;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(3), p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    final n = now;
    if (n != null && n > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * n, false, p..color = const Color(0xFFDDAD40));
  }

  @override
  bool shouldRepaint(_Ring o) => o.now != now || o.track != track;
}
