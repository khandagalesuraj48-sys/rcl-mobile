/* THE DRAWN SCENES OF THE GREETINGS (3.265.0, 28-12-2026 – his approved pictures): sunrise and bridge, chai, helmet, road, crane, home at night, moon, sunset, cake – in blue and gold, drawn here (no picture file, no words in them:
 * the same in every language); [Fireworks] – a birthday. "Remove animations" of the phone: fireworks stand still. Look only. */
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';

const _n = Color(0xFF0B1736), _navy = Color(0xFF14275C), _blue = Color(0xFF2A4DB5), _g = Color(0xFFFFD766), _gd = Color(0xFFC08E27), _cream = Color(0xFFFFF1C7);

class Scene extends StatelessWidget {
  const Scene(this.name, {super.key});
  final String name;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(painter: _ScenePaint(name), size: Size.infinite));
}

class _ScenePaint extends CustomPainter {
  const _ScenePaint(this.k);
  final String k;
  static const sky = {
    'bridge': [Color(0xFF1E3F9A), Color(0xFF86A6E6), Color(0xFFFBE0A0), Color(0xFFF1C45C)],
    'chai': [Color(0xFFFCEBC0), Color(0xFFEDBE55)],
    'helmet': [Color(0xFFDCE6FB), Color(0xFF8FB0F7)],
    'road': [Color(0xFF86A6E6), Color(0xFFDDE7FC), Color(0xFFFBE0A0)],
    'crane': [Color(0xFF2A4DB5), Color(0xFFBFD3FF)],
    'home': [Color(0xFF070F26), Color(0xFF1D377F), Color(0xFF6C8BD2)],
    'moon': [Color(0xFF0A1330), Color(0xFF1F3A8C)],
    'sunset': [Color(0xFF14275C), Color(0xFF5D6FB0), Color(0xFFF1C45C), Color(0xFFE0A33A)],
    'cake': [Color(0xFF14275C), Color(0xFF2A4DB5)],
    'team': [Color(0xFF16286A), Color(0xFF5D7BD0), Color(0xFFFBE0A0), Color(0xFFF1C45C)],
    'summit': [Color(0xFF0E1C4E), Color(0xFF3D5DB5), Color(0xFFFBE0A0)],
  };

  @override
  void paint(Canvas c, Size s) {
    final f = math.max(s.width / 372, s.height / 250);
    c.save();
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky[k] ?? sky['bridge']!).createShader(Offset.zero & s));
    c.translate((s.width - 372 * f) / 2, (s.height - 250 * f) / 2);
    c.scale(f);
    Paint fill(Color x) => Paint()..color = x;
    Paint line(Color x, double w, {bool round = true}) => Paint()
      ..color = x
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;
    void rays(double x, double y, Color col) {
      for (var i = 0; i < 22; i++) {
        final a = i / 22 * 2 * math.pi;
        c.drawPath(Path()..moveTo(x, y)..lineTo(x + 420 * math.cos(a - .08), y + 420 * math.sin(a - .08))..lineTo(x + 420 * math.cos(a + .08), y + 420 * math.sin(a + .08))..close(), fill(col));
      }
    }

    void hills(double y, Color col, double up) => c.drawPath(Path()..moveTo(-40, y)..quadraticBezierTo(60, y - up, 140, y - up * .2)..quadraticBezierTo(220, y + up * .2, 290, y - up * .4)..quadraticBezierTo(350, y - up, 412, y - up * .1)..lineTo(412, 300)..lineTo(-40, 300)..close(), fill(col));
    void stars(int n) {
      for (var i = 0; i < n; i++) {
        c.drawCircle(Offset((i * 83.0) % 372, (i * 47.0) % 140), .8 + (i % 3) * .5, fill(const Color(0xFFFFE9B0).withValues(alpha: .4 + (i % 4) * .15)));
      }
    }

    void moon(double x, double y, double r) => c.drawPath(Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)), Path()..addOval(Rect.fromCircle(center: Offset(x + r * .45, y - r * .3), radius: r * .88))), fill(const Color(0xFFFFE39A)));
    switch (k) {
      case 'chai':
        rays(186, 130, const Color(0x40FFFFFF));
        c.drawOval(const Rect.fromLTWH(46, 201, 280, 26), fill(const Color(0x59A87814)));
        c.drawPath(Path()..moveTo(84, 140)..cubicTo(84, 52, 212, 52, 212, 140)..close(), fill(_blue));
        c.drawRRect(RRect.fromLTRBR(136, 72, 160, 140, const Radius.circular(12)), fill(_navy));
        c.drawPath(Path()..moveTo(108, 92)..quadraticBezierTo(96, 108, 95, 138)..moveTo(188, 92)..quadraticBezierTo(200, 108, 201, 138), line(const Color(0xFF6E91E4), 5));
        c.drawRRect(RRect.fromLTRBAndCorners(70, 140, 226, 156, bottomLeft: const Radius.circular(14), bottomRight: const Radius.circular(14)), fill(_navy));
        c.drawCircle(const Offset(124, 174), 6, fill(_navy));
        c.drawCircle(const Offset(172, 174), 6, fill(_navy));
        c.drawPath(Path()..moveTo(124, 188)..quadraticBezierTo(148, 208, 172, 188), line(_navy, 6));
        c.drawPath(Path()..moveTo(242, 134)..lineTo(300, 134)..lineTo(292, 206)..lineTo(250, 206)..close(), fill(const Color(0xFFB9791C)));
        c.drawPath(Path()..moveTo(242, 134)..lineTo(300, 134)..lineTo(299, 143)..lineTo(243, 143)..close(), fill(const Color(0xFFE6B660)));
        c.drawPath(Path()..moveTo(239, 112)..lineTo(303, 112)..lineTo(294, 210)..lineTo(248, 210)..close(), line(Colors.white, 3.5));
        for (final x in [260.0, 281.0]) {
          c.drawPath(Path()..moveTo(x, 100)..quadraticBezierTo(x - 9, 88, x, 78)..quadraticBezierTo(x + 9, 68, x, 58), line(Colors.white, 5));
        }
      case 'helmet':
        rays(186, 130, const Color(0x38FFFFFF));
        c.drawOval(const Rect.fromLTWH(76, 192, 220, 24), fill(const Color(0x40142A66)));
        c.drawPath(Path()..moveTo(94, 178)..cubicTo(94, 44, 278, 44, 278, 178)..close(), fill(const Color(0xFFF1C45C)));
        c.drawRRect(RRect.fromLTRBR(168, 68, 204, 178, const Radius.circular(16)), fill(_gd));
        c.drawPath(Path()..moveTo(130, 104)..quadraticBezierTo(114, 130, 113, 172)..moveTo(242, 104)..quadraticBezierTo(258, 130, 259, 172), line(const Color(0xFFFFF1C7), 6));
        c.drawRRect(RRect.fromLTRBAndCorners(72, 178, 300, 200, bottomLeft: const Radius.circular(20), bottomRight: const Radius.circular(20), topLeft: const Radius.circular(6), topRight: const Radius.circular(6)), fill(_gd));
        c.drawCircle(const Offset(186, 134), 21, fill(_navy));
        c.drawPath(Path()..moveTo(176, 134)..lineTo(184, 142)..lineTo(197, 127), line(_g, 5));
      case 'road':
        c.drawCircle(const Offset(272, 74), 46, fill(const Color(0x66FFF1C7)));
        c.drawCircle(const Offset(272, 74), 30, fill(_g));
        hills(150, const Color(0xFF6E8FDC), 44);
        hills(172, const Color(0xFF2F4F9F), 26);
        c.drawRect(const Rect.fromLTWH(-40, 176, 460, 100), fill(const Color(0xFF1B3475)));
        c.drawPath(Path()..moveTo(172, 168)..lineTo(196, 168)..lineTo(292, 260)..lineTo(70, 260)..close(), fill(_n));
        for (final (y, w, h) in [(174.0, 3.0, 9.0), (190.0, 5.0, 14.0), (214.0, 8.0, 22.0)]) {
          c.drawPath(Path()..moveTo(184 - w / 2, y)..lineTo(184 + w / 2, y)..lineTo(184 + w * .8, y + h)..lineTo(184 - w * .8, y + h)..close(), fill(_g));
        }
        c.drawPath(Path()..moveTo(172, 168)..lineTo(70, 260)..moveTo(196, 168)..lineTo(292, 260), line(_gd, 2.5));
      case 'crane':
        c.drawCircle(const Offset(304, 62), 28, fill(_g));
        hills(196, const Color(0xFF3E63BC), 30);
        for (final (x, y, w) in [(196.0, 120.0, 54.0), (258.0, 144.0, 60.0)]) {
          c.drawRect(Rect.fromLTWH(x, y, w, 110), fill(const Color(0xFF1E3777)));
          for (var a = 0; a < 3; a++) {
            for (var b = 0; b < 4; b++) {
              c.drawRect(Rect.fromLTWH(x + 8 + a * (w - 12) / 3, y + 10 + b * 20, 8, 10), fill((a + b) % 3 == 0 ? _g : const Color(0xFF6E91E4)));
            }
          }
        }
        c.drawRect(const Rect.fromLTWH(96, 52, 15, 170), fill(_n));
        for (var y = 60.0; y < 214; y += 16) {
          c.drawPath(Path()..moveTo(98, y)..lineTo(109, y + 14)..moveTo(109, y)..lineTo(98, y + 14), line(_g, 1.6));
        }
        c.drawPath(Path()..moveTo(104, 26)..lineTo(44, 54)..lineTo(250, 54)..close(), line(_n, 3.5));
        c.drawRect(const Rect.fromLTWH(40, 50, 214, 9), fill(_n));
        c.drawRect(const Rect.fromLTWH(44, 58, 26, 20), fill(_gd));
        c.drawLine(const Offset(218, 58), const Offset(218, 88), line(_n, 2.5));
        c.drawRect(const Rect.fromLTWH(202, 88, 32, 14), fill(const Color(0xFFF1C45C)));
        c.drawRect(const Rect.fromLTWH(-40, 216, 460, 60), fill(_n));
      case 'home':
        stars(46);
        moon(286, 54, 25);
        hills(190, const Color(0xFF122456), 40);
        c.drawCircle(const Offset(140, 176), 74, fill(_g.withValues(alpha: .13)));
        c.drawRect(const Rect.fromLTWH(166, 116, 12, 28), fill(const Color(0xFF27418F)));
        c.drawPath(Path()..moveTo(88, 204)..lineTo(88, 158)..lineTo(139, 118)..lineTo(190, 158)..lineTo(190, 204)..close(), fill(const Color(0xFF27418F)));
        c.drawPath(Path()..moveTo(78, 162)..lineTo(139, 113)..lineTo(200, 162), line(const Color(0xFFE0B24A), 7));
        for (final x in [100.0, 161.0]) {
          c.drawRRect(RRect.fromLTRBR(x, 168, x + 18, 188, const Radius.circular(2)), fill(_g));
          c.drawPath(Path()..moveTo(x + 9, 168)..lineTo(x + 9, 188)..moveTo(x, 178)..lineTo(x + 18, 178), line(const Color(0xFF9A6E12), 1.6, round: false));
        }
        c.drawRRect(RRect.fromLTRBR(128, 166, 151, 206, const Radius.circular(2)), fill(const Color(0xFFFFC94D)));
        c.drawPath(Path()..moveTo(-40, 204)..quadraticBezierTo(150, 192, 412, 206)..lineTo(412, 280)..lineTo(-40, 280)..close(), fill(const Color(0xFF081230)));
        c.drawPath(Path()..moveTo(129, 203)..quadraticBezierTo(142, 226, 250, 256)..lineTo(332, 256)..quadraticBezierTo(192, 226, 151, 203)..close(), fill(const Color(0x8CE9C46E)));
        for (final (x, y, r) in [(222.0, 181.0, 7.0), (243.0, 187.0, 6.0), (260.0, 194.0, 4.6)]) {
          c.drawCircle(Offset(x, y), r, fill(const Color(0xFF7C9AE6)));
          c.drawPath(Path()..moveTo(x - r * 1.5, 213)..quadraticBezierTo(x - r * 1.4, y + r * 1.1, x, y + r * 1.1)..quadraticBezierTo(x + r * 1.4, y + r * 1.1, x + r * 1.5, 213)..close(), fill(const Color(0xFF7C9AE6)));
        }
      case 'moon':
        stars(70);
        c.drawCircle(const Offset(186, 104), 84, fill(const Color(0x14FFE39A)));
        moon(180, 108, 52);
        hills(212, const Color(0xFF1B3475), 34);
        hills(232, const Color(0xFF0B1736), 20);
        for (var x = 30.0; x < 360; x += 46) {
          c.drawRect(Rect.fromLTWH(x, 206 + (x % 3) * 4, 6, 6), fill(_g.withValues(alpha: .85)));
        }
      case 'sunset':
        rays(186, 176, const Color(0x1AFFFFFF));
        c.drawCircle(const Offset(186, 178), 66, fill(const Color(0x66FFF1C7)));
        c.drawCircle(const Offset(186, 178), 46, fill(_g));
        hills(196, const Color(0xFF2F4F9F), 34);
        c.drawRect(const Rect.fromLTWH(-40, 204, 460, 80), fill(_n));
        // an excavator at rest
        c.drawRRect(RRect.fromLTRBR(62, 194, 122, 208, const Radius.circular(7)), fill(_n));
        c.drawRRect(RRect.fromLTRBR(72, 170, 112, 196, const Radius.circular(5)), fill(_n));
        c.drawRect(const Rect.fromLTWH(94, 175, 12, 11), fill(_g));
        c.drawPath(Path()..moveTo(74, 178)..lineTo(40, 146)..lineTo(22, 180), line(_n, 7));
        c.drawPath(Path()..moveTo(12, 178)..lineTo(32, 180)..lineTo(24, 194)..close(), fill(_n));
      // (3.266.0) people side by side before the morning sun, a bridge behind them – team building
      case 'team':
        rays(186, 150, const Color(0x1FFFFFFF));
        c.drawCircle(const Offset(186, 138), 74, fill(const Color(0x59FFF1C7)));
        c.drawCircle(const Offset(186, 138), 54, fill(_g));
        hills(196, const Color(0xFF3E63BC), 30);
        c.drawPath(Path()..moveTo(-20, 190)..quadraticBezierTo(90, 120, 186, 186)..quadraticBezierTo(282, 120, 392, 190), line(const Color(0xFF24408A), 4));
        c.drawRect(const Rect.fromLTWH(-40, 188, 460, 7), fill(const Color(0xFF24408A)));
        for (final (x, y, k, body, hat) in [(74.0, 142.0, .86, Color(0xFF24408A), _g), (298.0, 142.0, .86, Color(0xFF24408A), _g), (130.0, 130.0, .96, _navy, Colors.white), (242.0, 130.0, .96, _navy, Colors.white), (186.0, 116.0, 1.08, _n, Color(0xFFE08A1E))]) {
          c.save();
          c.translate(x, y);
          c.scale(k);
          c.drawPath(Path()..moveTo(-34, 130)..lineTo(-34, 62)..quadraticBezierTo(-34, 32, 0, 32)..quadraticBezierTo(34, 32, 34, 62)..lineTo(34, 130)..close(), fill(body));
          c.drawPath(Path()..moveTo(-9, 32)..lineTo(-15, 130)..moveTo(9, 32)..lineTo(15, 130), line(const Color(0xFFDDAD40), 3.4, round: false));
          c.drawCircle(const Offset(0, 14), 15, fill(const Color(0xFFE9C08F)));
          c.drawPath(Path()..moveTo(-18, 9)..cubicTo(-18, -16, 18, -16, 18, 9)..close(), fill(hat));
          c.drawRRect(RRect.fromLTRBR(-23, 7, 23, 12, const Radius.circular(3)), fill(hat));
          c.restore();
        }
        c.drawRect(const Rect.fromLTWH(-40, 236, 460, 40), fill(_n));
      // the top of the mountain with a gold flag, the path up to it – motivation
      case 'summit':
        stars(26);
        c.drawCircle(const Offset(278, 128), 58, fill(const Color(0x59FFF1C7)));
        c.drawCircle(const Offset(278, 128), 40, fill(_g));
        c.drawPath(Path()..moveTo(170, 260)..lineTo(290, 122)..lineTo(420, 260)..close(), fill(const Color(0xFF3E63BC)));
        c.drawPath(Path()..moveTo(-30, 260)..lineTo(60, 150)..lineTo(150, 260)..close(), fill(const Color(0xFF3E63BC)));
        c.drawPath(Path()..moveTo(18, 260)..lineTo(168, 66)..lineTo(318, 260)..close(), fill(const Color(0xFF1B3475)));
        c.drawPath(Path()..moveTo(168, 66)..lineTo(318, 260)..lineTo(190, 260)..lineTo(150, 170)..close(), fill(const Color(0xFF14275C)));
        c.drawPath(Path()..moveTo(168, 66)..lineTo(134, 110)..lineTo(150, 104)..lineTo(162, 118)..lineTo(176, 102)..lineTo(190, 114)..lineTo(202, 110)..close(), fill(Colors.white));
        c.drawPath(Path()..moveTo(108, 260)..quadraticBezierTo(190, 230, 146, 200)..quadraticBezierTo(116, 178, 166, 150)..quadraticBezierTo(182, 138, 170, 120), line(_g, 3.6));
        c.drawLine(const Offset(168, 68), const Offset(168, 24), line(_cream, 3.2));
        c.drawPath(Path()..moveTo(168, 24)..quadraticBezierTo(186, 16, 204, 28)..quadraticBezierTo(188, 34, 168, 46)..close(), fill(_g));
      case 'cake':
        burst(c, const Offset(76, 78), 56, 1, false);
        burst(c, const Offset(300, 70), 48, 1, true);
        paintCake(c, const Offset(186, 150), 1);
      default: // bridge
        rays(196, 176, const Color(0x18FFFFFF));
        c.drawCircle(const Offset(196, 172), 62, fill(const Color(0x8CFFF1C7)));
        c.drawCircle(const Offset(196, 172), 43, fill(_g));
        hills(186, const Color(0x8C3E63BC), 44);
        const y = 196.0;
        for (final px in [130.0, 262.0]) {
          for (var i = 1; i <= 7; i++) {
            for (final e in [-1, 1]) {
              c.drawLine(Offset(px, y - 92 + i * 7), Offset(px + e * i * 9.3, y), line(const Color(0xCC0E1D47), 1.4));
            }
          }
          c.drawPath(Path()..moveTo(px - 9, y + 44)..lineTo(px - 2, y - 98)..lineTo(px + 2, y - 98)..lineTo(px + 9, y + 44)..close(), fill(const Color(0xFF0E1D47)));
        }
        c.drawRect(const Rect.fromLTWH(-40, y, 460, 8), fill(const Color(0xFF0E1D47)));
        c.drawPath(Path()..moveTo(-40, 222)..quadraticBezierTo(90, 200, 190, 216)..quadraticBezierTo(290, 226, 412, 206)..lineTo(412, 280)..lineTo(-40, 280)..close(), fill(_n));
        for (final (x, yy) in [(60.0, 62.0), (96.0, 88.0), (286.0, 70.0)]) {
          c.drawPath(Path()..moveTo(x, yy)..quadraticBezierTo(x + 8, yy - 8, x + 15, yy)..quadraticBezierTo(x + 23, yy - 8, x + 30, yy), line(Colors.white, 2.4));
        }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_ScenePaint o) => o.k != k;
}

void paintCake(Canvas c, Offset at, double k) {
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(k);
  Paint p(Color x) => Paint()..color = x;
  c.drawOval(const Rect.fromLTWH(-92, 74, 184, 20), p(const Color(0x4D000000)));
  RRect r(double l, double t, double w, double h, double q) => RRect.fromLTRBR(l, t, l + w, t + h, Radius.circular(q));
  c.drawRRect(r(-70, 30, 140, 50, 10), p(const Color(0xFF4C7BEA)));
  c.drawRRect(r(-48, -6, 96, 40, 9), p(const Color(0xFFF1C45C)));
  void icing(double x, double y, double w, int n, Color col) {
    final a = Path()..moveTo(x, y + 8)..quadraticBezierTo(x, y, x + 10, y)..lineTo(x + w - 10, y)..quadraticBezierTo(x + w, y, x + w, y + 8);
    final d = w / n;
    for (var i = 0; i < n; i++) {
      a.quadraticBezierTo(x + w - d * (i + .5), y + 27, x + w - d * (i + 1), y + 14);
    }
    c.drawPath(a..close(), p(col));
  }

  icing(-70, 30, 140, 7, _cream);
  icing(-48, -6, 96, 5, Colors.white);
  for (final x in [-26.0, 0.0, 26.0]) {
    c.drawRRect(r(x - 3, -34, 6, 28, 2), p(const Color(0xFF9DBBFA)));
    c.drawPath(Path()..moveTo(x, -54)..quadraticBezierTo(x + 9, -42, x, -36)..quadraticBezierTo(x - 9, -42, x, -54), p(_g));
  }
  c.restore();
}

/// One firework: [t] 0 → 1 from its centre out, fading at its end.
void burst(Canvas c, Offset o, double r, double t, bool blue) {
  final cols = blue ? const [Color(0xFF7FA6F5), Color(0xFFBFD3FF), Color(0xFF4C7BEA)] : const [_g, Color(0xFFF1C45C), _cream];
  final e = Curves.easeOutCubic.transform(t.clamp(0, 1)), fade = t < .65 ? 1.0 : (1 - (t - .65) / .35).clamp(0.0, 1.0);
  if (fade <= 0) return;
  for (var i = 0; i < 22; i++) {
    final a = i / 22 * 2 * math.pi, q = r * (.82 + .18 * ((i * 7) % 5) / 4) * e, col = cols[i % 3].withValues(alpha: fade), d = Offset(math.cos(a), math.sin(a)), end = o + d * q + Offset(0, r * .12 * e);
    c.drawLine(o + d * (q * (.2 + .45 * t)), end, Paint()
      ..color = col
      ..strokeWidth = r / 34
      ..strokeCap = StrokeCap.round);
    c.drawCircle(end, r / 24, Paint()..color = Colors.white.withValues(alpha: fade));
  }
}

/// Fireworks over whatever is under it – they go on while it is on the screen ([rounds]: how many times; then it stays empty).
class Fireworks extends StatefulWidget {
  const Fireworks({super.key, this.rounds = 6});
  final int rounds;
  @override
  State<Fireworks> createState() => _FireworksState();
}

class _FireworksState extends State<Fireworks> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: 2600 * widget.rounds));
  bool _on = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_on) return;
    _on = true;
    if (Mo.still(context)) {
      _c.value = .5 / widget.rounds;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: ExcludeSemantics(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _Sky(_c, widget.rounds)))));
}

class _Sky extends CustomPainter {
  _Sky(this.a, this.n) : super(repaint: a);
  final Animation<double> a;
  final int n;
  static const at = [(.22, .16, .2, .0), (.78, .12, .17, .16), (.52, .26, .14, .34), (.88, .32, .12, .5), (.1, .36, .11, .62), (.38, .08, .13, .74)];
  @override
  void paint(Canvas c, Size s) {
    if (a.value >= 1) return;
    final t = a.value * n, k = t % 1, round = t.floor();
    for (final (i, x) in at.indexed) {
      final q = (k - x.$4 + 1) % 1; // each in its own time
      if (round == 0 && k < x.$4) continue;
      burst(c, Offset(s.width * ((x.$1 + round * .07) % 1), s.height * x.$2), s.shortestSide * x.$3 * 1.15, (q * 1.7).clamp(0, 1), (i + round).isOdd);
    }
    // the paper pieces falling
    for (var i = 0; i < 34; i++) {
      final v = (a.value * n * .32 + i * .137) % 1, p = Offset((i * 97.0 % 100) / 100 * s.width + 10 * math.sin(v * 9 + i), v * s.height * 1.05 - 12);
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(v * 7 + i);
      c.drawRect(Rect.fromCenter(center: Offset.zero, width: 5.0 + i % 3 * 2, height: 9), Paint()..color = const [Color(0xFFF1C45C), Color(0xFF4C7BEA), _cream, Color(0xFF8FB0F7)][i % 4].withValues(alpha: .8 * (1 - a.value)));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Sky o) => false;
}

/* ───── the cards of a birthday wish – [g…] move ───── */
const wishCards = ['fire', 'cake', 'party', 'star', 'gfire', 'gcake', 'gballoon', 'gconfetti'];

class WishCard extends StatefulWidget {
  const WishCard(this.k, {super.key, this.play = true});
  final String k;
  final bool play;
  @override
  State<WishCard> createState() => _WishCardState();
}

class _WishCardState extends State<WishCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.k.startsWith('g')) return;
    if (widget.play && !Mo.still(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.value = .35;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _CardPaint(widget.k, _c))));
}

class _CardPaint extends CustomPainter {
  _CardPaint(this.k, this.a) : super(repaint: a);
  final String k;
  final Animation<double> a;
  @override
  void paint(Canvas c, Size s) {
    final g = switch (k) { 'fire' || 'gfire' => const [Color(0xFF0A1330), Color(0xFF14275C)], 'cake' => const [Color(0xFFFBE7B0), Color(0xFFF1C45C)], 'party' || 'gballoon' => const [Color(0xFF1F3A8C), Color(0xFF4C7BEA)], 'star' || 'gconfetti' => const [Color(0xFFDCE6FB), Color(0xFFAFC6F8)], _ => const [Color(0xFF14275C), Color(0xFF2A4DB5)] };
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: g).createShader(Offset.zero & s));
    final w = s.width, h = s.height, m = s.shortestSide, t = a.value;
    void balloon(double x, double y, double r, Color col) {
      c.drawLine(Offset(x, y + r * 1.15), Offset(x + r * .2, y + r * 2.6), Paint()..color = Colors.white70..strokeWidth = 1.4);
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: r * 1.8, height: r * 2.2), Paint()..color = col);
      c.drawOval(Rect.fromCenter(center: Offset(x - r * .35, y - r * .45), width: r * .4, height: r * .6), Paint()..color = const Color(0x66FFFFFF));
    }

    switch (k) {
      case 'fire':
        burst(c, Offset(w * .46, h * .5), m * .36, .5, false);
        burst(c, Offset(w * .8, h * .28), m * .2, .5, true);
      case 'gfire':
        burst(c, Offset(w * .3, h * .42), m * .3, (t * 1.5) % 1, false);
        burst(c, Offset(w * .7, h * .34), m * .26, (t * 1.5 + .4) % 1, true);
        burst(c, Offset(w * .52, h * .66), m * .22, (t * 1.5 + .7) % 1, false);
      case 'cake':
        paintCake(c, Offset(w * .5, h * .5), m / 210);
      case 'gcake':
        burst(c, Offset(w * .2, h * .26), m * .2, (t * 1.4) % 1, false);
        burst(c, Offset(w * .82, h * .24), m * .18, (t * 1.4 + .5) % 1, true);
        paintCake(c, Offset(w * .5, h * .56 + 2 * math.sin(t * 2 * math.pi)), m / 220);
      case 'party':
        burst(c, Offset(w * .3, h * .36), m * .24, .5, true);
        balloon(w * .62, h * .36, m * .15, const Color(0xFFF1C45C));
        balloon(w * .82, h * .48, m * .12, const Color(0xFF8FB0F7));
      case 'gballoon':
        for (final (i, x) in const [.18, .4, .62, .84].indexed) {
          balloon(w * x + 5 * math.sin((t + i * .2) * 2 * math.pi), h * (1.3 - ((t + i * .27) % 1) * 1.7), m * (.11 + i % 2 * .03), i.isEven ? const Color(0xFFF1C45C) : const Color(0xFFBFD3FF));
        }
      case 'star' || 'gconfetti':
        paintCake(c, Offset(w * .5, h * .55), m / 260);
        for (var i = 0; i < 26; i++) {
          final v = k == 'star' ? (i * .137) % 1 : (t + i * .137) % 1;
          c.save();
          c.translate((i * 37 % 100) / 100 * w, v * h);
          c.rotate(v * 6 + i);
          c.drawRect(Rect.fromCenter(center: Offset.zero, width: 5, height: 9), Paint()..color = const [Color(0xFFC08E27), Color(0xFF2A4DB5), Color(0xFFF1C45C)][i % 3]);
          c.restore();
        }
    }
  }

  @override
  bool shouldRepaint(_CardPaint o) => o.k != k;
}
