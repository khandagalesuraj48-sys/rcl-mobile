/* SKETCHLINE – ONE VISUAL SYSTEM (UI V3, 31-12-2026 – his brief "Sketchline mobile app V3.0"): every colour of the app, for Light and Dark, for EVERY module – HR, Vehicle, Store, Purchase, Engineering, the sign-in. A page asks for a
 * colour by what it is FOR (C.card, C.ink, C.gold …), never by a number of its own; Light and Dark are the same page, only these change. The mode is the phone's own (as before).
 *  - blue is the brand: the head of a page, a main button, a chosen item. It is the same blue in both modes – the blue of the first Salary card (its own three shades and places: ui/royal.dart);
 *  - gold is a thin accent: the line of a sign, ONE amount of a summary. Never a filled tile, a button or a glow;
 *  - green and red only for what they mean (a day present, PUNCH IN; a fault, a refusal, PUNCH OUT) – always with a word beside them. Look only. */
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// A colour with its Light and its Dark value. It is read when it is drawn, so `const` pages follow the phone's mode too. [fill]: the same meaning as a GROUND under white words (a button, a chosen chip) – the ink of a word is
/// light in the dark mode, its ground never is.
class Tok extends Color {
  const Tok(this.light, this.dark, {this.fill}) : super(light);
  final int light, dark;
  final int? fill;

  static bool get isDark => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  int get _now => isDark ? dark : light;
  @override
  double get a => (_now >>> 24) / 255;
  @override
  double get r => (_now >>> 16 & 0xFF) / 255;
  @override
  double get g => (_now >>> 8 & 0xFF) / 255;
  @override
  double get b => (_now & 0xFF) / 255;
}

/// A colour given to a small piece as "its colour", used there as the GROUND under white: its fill.
Color fillOf(Color c) => c is Tok && c.fill != null ? Color(c.fill!) : c;

/// A colour that is itself what is read – a dot, a bar, a part of a chart, its square in the legend: the brand's blue is lifted on a dark card (navy on navy is not seen).
Color markOf(Color c) => c == C.brand || c == C.brandLift || identical(c, C.brandInk) ? C.mark : c;

/// The type scale for a size worked out while the page runs (12 is the smallest; ui/type.dart).
double px(double v) => v < 11 ? 12 : v < 13.4 ? 13 : v < 14.9 ? 14 : v < 17 ? 16 : v < 19 ? 18 : v < 23 ? 20 : v < 27 ? 24 : v < 31 ? 28 : v < 36 ? 32 : v;

class C {
  // ---- grounds
  static const bg = Tok(0xFFF4F6FB, 0xFF0B1325);
  /// the page's ground over a picture (Home of Vehicle)
  static const veil = Tok(0xE0F4F6FB, 0xE00B1325), veilOff = Tok(0x00F4F6FB, 0x000B1325);
  static const card = Tok(0xFFFFFFFF, 0xFF15223B);
  static const inset = Tok(0xFFEDF1F8, 0xFF1C2C48);
  static const line = Tok(0xFFDCE2EC, 0xFF2B3C5C);
  static const shadow = Tok(0x120A112C, 0x33000000);
  static const shadowDeep = Tok(0x260A112C, 0x66000000);

  /// a card's own edge: only a dark one needs it
  static const cardEdge = Tok(0x00FFFFFF, 0x14FFFFFF);
  static const track = Tok(0xFFD5DCE9, 0xFF33466A);

  // ---- words
  static const ink = Tok(0xFF101B34, 0xFFF5F8FF, fill: 0xFF0A112C);
  static const muted = Tok(0xFF59657A, 0xFFB7C4DB, fill: 0xFF213B80);
  static const faint = Tok(0xFF5E6A80, 0xFF9DABC4, fill: 0xFF33466A);

  // ---- the brand's blue: [brandInk] a word / a sign on a card, [brand] the ground under white
  static const brandInk = Tok(0xFF14265B, 0xFFF5F8FF, fill: 0xFF14265B);
  static const brand = Color(0xFF14265B);
  static const scrim = Color(0x8F060E20); // what lies behind a box or a sheet, light and dark alike
  static const tick = Tok(0xFF14265B, 0xFF3E62B8); // a ticked box: seen on a dark card too
  static const brandDeep = Color(0xFF0A112C);
  static const brandLift = Color(0xFF213B80);

  /// the thin edge of a blue button on a dark card (none on a light one)
  static const buttonEdge = Tok(0x00FFFFFF, 0x2EFFFFFF);
  static const onBrand = Colors.white;
  static const onBrandSoft = Color(0xFFDCE5FA);
  static const onBrandMid = Color(0xFF9DB2E4), onBrandLow = Color(0xFF6C82B8); // parts of a drawing on the blue (a ring, bars) – never a word

  /// a box ON the blue head: a soft white, its edge
  static const glass = Color(0x1AFFFFFF);
  static const glassLine = Color(0x38FFFFFF);

  // ---- gold: on a card / on the blue
  static const gold = Tok(0xFF896519, 0xFFF1CC78, fill: 0xFF14265B);
  static const goldOnBrand = Color(0xFFF1CC78);

  // ---- parts of a chart, told apart in both modes: the first, the second, the one in question
  static const mark = Tok(0xFF14265B, 0xFF8FA8E8), mark2 = Tok(0xFFB98A2E, 0xFFF1CC78), mark3 = Tok(0xFF0E7A50, 0xFF7BE3A7);

  // ---- what a colour MEANS
  static const ok = Tok(0xFF0B6B45, 0xFF7BE3A7, fill: 0xFF0E7A50);
  static const okSoft = Tok(0xFFE0F3E9, 0xFF16382F);
  static const okFill = Color(0xFF0E7A50);
  static const okOnBrand = Color(0xFF7BE3A7);
  static const bad = Tok(0xFFB3261E, 0xFFFFA8A0, fill: 0xFFC0332B);
  static const badSoft = Tok(0xFFFCE9E7, 0xFF40242F);
  static const badFill = Color(0xFFC0332B);
  static const badOnBrand = Color(0xFFFFA8A0);

  // ---- the names the pages have used until now (their meaning is above; a NEW page uses the ones above)
  static const green = brandInk, greenDark = brandInk, greenDeep = brandInk, greenLight = brandInk, greenEnd = brandInk, greenBright = brandInk, bar = brandInk, barDeep = brandInk;
  static const greenSoft = inset, greenChip = inset;
  static const blue = brandInk, blueSoft = inset, purple = brandInk, purpleSoft = inset, slate = muted, slateSoft = inset;
  static const amber = gold, amberSoft = inset, orange = gold, orangeSoft = inset, goldLight = gold, goldSoft = inset, goldInk = gold;
  static const red = bad, redSoft = badSoft, brandRed = bad;
}

/// The phone went dark / light while the app is open: everything on the screen is drawn again – what he typed, chose and scrolled stays (nothing is made anew).
void repaintAll(BuildContext context) {
  void element(Element e) {
    e.markNeedsBuild();
    e.visitChildren(element);
  }

  void box(RenderObject o) {
    // (a paragraph keeps its letters painted, a box its colour: both are asked to do it again)
    // ignore: invalid_use_of_protected_member
    if (o is RelayoutWhenSystemFontsChangeMixin) o.systemFontsDidChange();
    if (o is RenderDecoratedBox) {
      final d = o.decoration;
      o
        ..decoration = const BoxDecoration()
        ..decoration = d;
    }
    o.markNeedsPaint();
    o.visitChildren(box);
  }

  (context as Element).visitChildren(element);
  final top = context.findRenderObject();
  if (top != null) box(top);
}
