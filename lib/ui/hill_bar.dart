/// THE BAR AT THE FOOT – "THE HILL" (3.265.0, 28-12-2026 – his words: "app madhe tab bar khup normal aahe … 3 line right la ch astil, kahi mobile la navigation button astat tyat apla tab bar kasa asel"; of the pictures his pick
/// "4"): a white bar over the whole width with a gold edge that rises under the page that is open, its sign in a navy circle on the hill; another one pressed: the hill glides there. ☰ last, on the right (✕ while the menu
/// is open). The phone's own buttons or line stand BELOW it on the bar's own colour – the bar never lies under them. "Remove animations" of the phone: the hill is there at once.
library;

import 'package:flutter/material.dart';

import 'hr_skin.dart';
import 'motion.dart';

class HillItem {
  const HillItem(this.key, this.icon, this.name, {this.pic, this.dot = false, this.dotKey, this.count = 0});
  final String key, name;
  final IconData icon;

  /// (3.269.0) a round picture in place of the sign (the Lion)
  final String? pic;
  final bool dot;

  /// how many are unread (shown on its sign)
  final int count;
  final String? dotKey;
}

class HillBar extends StatelessWidget {
  const HillBar({super.key, required this.items, required this.at, required this.onTap});
  final List<HillItem> items;
  final int at;
  final void Function(int) onTap;

  /// the hill's height over the bar, and the bar's own
  static const up = 14.0, bar = 54.0; // (3.267.0 – his words: "tab bar chi size normal kami kar")

  static Widget _face(String pic, double size, double line) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF0B0D14), border: line == 0 ? null : Border.all(color: const Color(0xFFD9A93F), width: line)),
        child: ClipOval(child: Transform.scale(scale: 1.22, child: Image.asset(pic, fit: BoxFit.cover, alignment: const Alignment(-.12, -.06)))),
      );

  static Widget _count(HillItem x, bool dark) => Container(
        constraints: const BoxConstraints(minWidth: 19),
        height: 19,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: const Color(0xFFD93025), borderRadius: BorderRadius.circular(10), border: Border.all(color: dark ? const Color(0xFF1E1E21) : Colors.white, width: 1.5)),
        child: Text(x.count > 99 ? '99+' : '${x.count}', key: Key('${x.key}-n'), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1)),
      );

  @override
  Widget build(BuildContext context) {
    final foot = MediaQuery.paddingOf(context).bottom, dark = sk.dark;
    final face = dark ? const Color(0xFF1E1E21) : Colors.white, mute = dark ? const Color(0xFFA5A5AE) : const Color(0xFF5A6685), gold = dark ? const Color(0xFFC8A664) : const Color(0xFFE0B24A);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: SizedBox(
        height: up + bar + foot,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, one = w / items.length;
          return TweenAnimationBuilder<double>(
            tween: Tween(end: at.toDouble()),
            duration: Mo.still(context) ? Duration.zero : const Duration(milliseconds: 420),
            curve: Curves.easeInOutCubic,
            builder: (context, t, _) {
              final c = one * (t + .5), near = t.round().clamp(0, items.length - 1), off = (t - near).abs(); // half way between two the sign changes
              return Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: CustomPaint(painter: _Hill(c, face, gold, dark))),
                for (var i = 0; i < items.length; i++)
                  Positioned(
                    left: one * i,
                    width: one,
                    top: up,
                    height: bar,
                    child: Semantics(
                      button: true,
                      selected: i == at,
                      label: items[i].count > 0 ? '${items[i].name}, ${items[i].count}' : items[i].name,
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: Key(items[i].key),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                        child: () {
                          final on = (1 - (t - i).abs()).clamp(0.0, 1.0);
                          return Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                            Opacity(
                              opacity: 1 - on,
                              child: Stack(clipBehavior: Clip.none, children: [
                                if (items[i].pic != null) _face(items[i].pic!, 27, 1.4) else Icon(items[i].icon, size: 23, color: mute),
                                if (items[i].dot) Positioned(right: -3, top: -2, child: Container(key: items[i].dotKey == null ? null : Key(items[i].dotKey!), width: 10, height: 10, decoration: BoxDecoration(color: const Color(0xFFE5484D), shape: BoxShape.circle, border: Border.all(color: face, width: 2)))),
                                if (items[i].count > 0) Positioned(left: 13, top: -7, child: _count(items[i], dark)),
                              ]),
                            ),
                            const SizedBox(height: 3),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(3, 0, 3, 6),
                              child: FittedBox(fit: BoxFit.scaleDown, child: Text(items[i].name, maxLines: 1, style: TextStyle(fontSize: 11.5, fontWeight: i == at ? FontWeight.w700 : FontWeight.w500, height: 1.2, color: i == at ? sk.ink : mute))),
                            ),
                          ]);
                        }(),
                      ),
                    ),
                  ),
                Positioned(
                  left: c - 20,
                  top: 5,
                  child: IgnorePointer(
                    child: Transform.scale(
                      scale: 1 - off * .5,
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: dark ? const [Color(0xFF3A3A41), Color(0xFF26262B)] : const [Color(0xFF14275C), Color(0xFF2A4DB5)]),
                          border: dark ? Border.all(color: const Color(0x8CC8A664)) : null,
                          boxShadow: [BoxShadow(color: dark ? const Color(0x99000000) : const Color(0x5914275C), blurRadius: 12, offset: const Offset(0, 5))],
                        ),
                        child: items[near].pic != null ? _face(items[near].pic!, 38, 0) : Icon(items[near].icon, size: 21, color: const Color(0xFFF1D27A)),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          );
        }),
      ),
    );
  }
}

class _Hill extends CustomPainter {
  const _Hill(this.c, this.face, this.gold, this.dark);
  final double c;
  final Color face, gold;
  final bool dark;
  @override
  void paint(Canvas canvas, Size z) {
    const up = HillBar.up;
    final edge = Path()
      ..moveTo(-4, up)
      ..lineTo(c - 62, up)
      ..cubicTo(c - 35, up, c - 33, 1.5, c, 1.5)
      ..cubicTo(c + 33, 1.5, c + 35, up, c + 62, up)
      ..lineTo(z.width + 4, up);
    final all = Path.from(edge)
      ..lineTo(z.width + 4, z.height + 4)
      ..lineTo(-4, z.height + 4)
      ..close();
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, -30, z.width, z.height));
    canvas.drawPath(all.shift(const Offset(0, -3)), Paint()
      ..color = dark ? const Color(0x80000000) : const Color(0x240F1F3D)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    canvas.drawPath(all, Paint()..color = face);
    canvas.drawPath(edge, Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Hill o) => o.c != c || o.face != face || o.gold != gold;
}
