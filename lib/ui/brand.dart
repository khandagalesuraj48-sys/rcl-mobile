/* THE LOOK OF THE APP'S OWN SCREENS – asked 14-10-2026: "login page interesting banaw, animations de, clean UI sobat beautiful pn
 * watel": the RCL mark, the logo, the picture at the top of Home and Me, things that come in softly. (3.39.0, asked 25-10-2026:
 * "old screen purn pn remove kr") the old moving green background of the opening, the lock, "No connection" and Which site is
 * gone – those screens are on the approved design now (screens/splash.dart: SplashScene, SplashBackdrop). */
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/product_brand.dart';

/* (3.124.0, asked 14-11-2026: "aple app ch name change kraych aahe ani logo pn – Sketchline Lion … RCL ha Sketchline cha client aasel,
 * login zale nantr Sketchline Lion ha logo pn asel ani client cha logo pn") THE PRODUCT AND ITS CLIENT. The app is the product
 * "Sketchline" (its name, its line, its logo – here, in one place); Rachana Construction Limited is the client whose sites it
 * runs: after the sign-in both marks are shown – the product's lion and the client's own mark. What is printed (bills, reports, the
 * Log Book) stays the client's alone. */
class Product {
  /// (the name, the line and the logo as the Portal's "Branding" keeps them – core/product_brand.dart; the built-in ones until then)
  static String get first => ProductBrand.i.first;
  static String get second => ProductBrand.i.second;
  static String get name => ProductBrand.i.name;
  static String get line => ProductBrand.i.line;
  static const logo = 'assets/brand/sketchline_lion.png';
  static const gold = Color(0xFFE9B94A), goldDeep = Color(0xFFC28A1E);
}

/// The product's logo on its own black tile – the Portal's one when it has one, the built-in Sketchline lion otherwise.
class ProductMark extends StatelessWidget {
  const ProductMark({super.key, this.size = 84, this.radius});
  final double size;
  final double? radius;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ProductBrand.i,
        builder: (_, __) {
          final b = ProductBrand.i.logo;
          return Container(
            width: size,
            height: size,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(radius ?? size * .28)),
            child: b == null
                ? Image.asset(Product.logo, fit: BoxFit.cover, filterQuality: FilterQuality.medium, semanticLabel: Product.name)
                : Image.memory(b, fit: BoxFit.cover, filterQuality: FilterQuality.medium, gaplessPlayback: true, semanticLabel: Product.name,
                    errorBuilder: (_, __, ___) => Image.asset(Product.logo, fit: BoxFit.cover)),
          );
        },
      );
}

/// The product's name (or, [line]: the line under it) as text – written again when the Portal's "Branding" changes it.
/// (3.219.0, 15-12-2026 – his words: "Use Cormorant Garamond for the SKETCHLINE brand name, matching the approved font weight, letter
/// spacing and capitalisation. Apply it consistently across all existing websites, applications and systems, including future
/// developments … Change only the brand name typography") THE BRAND NAME'S TYPE – the approved wordmark: Cormorant Garamond 500,
/// capitals, letter-spacing .08 of its size (the web's `.sl-word`). [brandWord] keeps the spot's own size, colour, height and shadows;
/// [brandText] writes the name in capitals. A NEW spot of the brand name uses both – never a font of its own. The name inside a
/// sentence is not changed.
const kBrandFont = 'CormorantGaramond';
TextStyle brandWord(TextStyle style) =>
    style.copyWith(fontFamily: kBrandFont, fontWeight: FontWeight.w500, fontStyle: FontStyle.normal, letterSpacing: (style.fontSize ?? 14) * .08);
String brandText(String name) => name.toUpperCase();

class ProductName extends StatelessWidget {
  const ProductName({super.key, this.style, this.line = false, this.upper = false, this.prefix = '', this.suffix = ''});
  final TextStyle? style;
  final bool line, upper;
  final String prefix, suffix;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ProductBrand.i,
        builder: (_, __) => Text(upper ? '$prefix${line ? Product.line : Product.name}$suffix'.toUpperCase() : '$prefix${line ? Product.line : Product.name}$suffix', maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      );
}

/// (3.127.0, asked 15-11-2026) The product in the ≡ menu: the lion, under it the name, under it – small – its line ("Version Lion"),
/// each as the Portal's "Branding" keeps it.
class ProductBlock extends StatelessWidget {
  const ProductBlock({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ProductBrand.i,
        builder: (_, __) {
          final line = Product.line.trim();
          return Column(children: [
            Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 22, offset: const Offset(0, 10))]),
              child: const ProductMark(size: 88, radius: 26),
            ),
            const SizedBox(height: 12),
            Text(brandText(Product.name), key: const Key('brand-name'), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: brandWord(const TextStyle(fontSize: 25, color: Color(0xFF111111)))),
            if (line.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 16, height: 1, color: const Color(0xFFD4AF37)),
                  const SizedBox(width: 7),
                  // (a long line is made smaller to fit – never cut)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(line.toUpperCase(), key: const Key('brand-line'), maxLines: 1, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 11, letterSpacing: 3, color: Color(0xFFA8821F))),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(width: 16, height: 1, color: const Color(0xFFD4AF37)),
                ]),
              ),
          ]);
        },
      );
}

/// The client company's own mark on a white tile, beside the product's: the logo the Portal keeps for the company ([companyId]),
/// the built-in Rachana "R" until there is one.
class ClientMark extends StatelessWidget {
  const ClientMark({super.key, required this.companyId, this.size = 40, this.radius = 12, this.pad = 6, this.border = true});
  final String companyId;
  final double size, radius, pad;
  final bool border;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ProductBrand.i,
        builder: (_, __) {
          final b = ProductBrand.i.client(companyId);
          return Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(pad),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius), border: border ? Border.all(color: const Color(0xFFECE6D9)) : null),
            child: b == null
                ? Image.asset('assets/brand/rachana_mark.png', fit: BoxFit.contain)
                : Image.memory(b, fit: BoxFit.contain, gaplessPlayback: true, errorBuilder: (_, __, ___) => Image.asset('assets/brand/rachana_mark.png', fit: BoxFit.contain)),
          );
        },
      );
}

/// (04-12-2026, his words: "purn logo haway … pratek thikani … small pn nahi disla pahije … screen size nusar perfect … foldable phones,
/// mothi screen, small screen mobile sagle sathi perfect ani visible") THE CLIENT'S FULL LOGO, SHOWN WHOLE – never the small "R" alone,
/// never cut, never stretched (BoxFit.contain), on a white tile so it reads on a photo, the green bar and the navy screen alike.
/// [height] is the tile's height; the width follows the picture (the Rachana artwork is 1200 × 307, as he gave it – the same file as
/// the web's) and never passes the room it is given. The logo the Portal keeps for the company ([companyId]) comes first.
class ClientLogo extends StatelessWidget {
  const ClientLogo({super.key, required this.companyId, required this.height, this.radius = 12});
  final String companyId;
  final double height, radius;

  /// The Rachana artwork's shape (width ÷ height).
  static const ratio = 1200 / 307;

  /* THE LOGO'S SIZES – ONE PLACE (04-12-2026, his words: "nantr tula size kami jast krta yawi … jast mothe pn nhi jast lahan pn nahi"):
   * the widest the logo's tile may be on each screen, a phone and a wide screen (an unfolded phone, a tablet, a computer – 560 or
   * wider); the logo's height follows its own shape. To make it bigger or smaller everywhere, change only these numbers. */
  static const homePhone = 230.0, homeWide = 280.0;      // Home, under the buttons (a picture about 54 / 67 tall)
  static const sitesPhone = 240.0, sitesWide = 290.0;    // the site screen (about 57 / 70 tall)
  static const barMax = 56.0, barNarrowMax = 64.0;       // Home scrolled: the green bar's tile at most this tall (a narrow screen: its own line)
  static const wideFrom = 560.0;

  /// The tile's height for a place: [phone] / [wide] the widest it may be, [room] the width there is.
  static double sized(double room, double phone, double wide, {double min = 40, double max = 120}) => fit(room < phone ? room : (room >= wideFrom ? (room < wide ? room : wide) : phone), min: min, max: max);

  /// The tile's height for the room there is: as tall as the whole logo fits in [room] (the width left for it), between [min] and [max].
  static double fit(double room, {double min = 40, double max = 60}) => (((room - 2 * _padX) / ratio) + 2 * _padY).clamp(min, max).toDouble();
  static const double _padX = 9, _padY = 6;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ProductBrand.i,
        builder: (_, __) {
          final b = ProductBrand.i.client(companyId);
          const own = 'assets/brand/rachana_logo.png';
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: _padX, vertical: _padY),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius), border: Border.all(color: const Color(0xFFECE6D9))),
            child: SizedBox(
              height: height - 2 * _padY,
              child: b == null
                  ? Image.asset(own, fit: BoxFit.contain, filterQuality: FilterQuality.medium, semanticLabel: 'Rachana Construction Limited')
                  : Image.memory(b, fit: BoxFit.contain, filterQuality: FilterQuality.medium, gaplessPlayback: true, errorBuilder: (_, __, ___) => Image.asset(own, fit: BoxFit.contain)),
            ),
          );
        },
      );
}

/// The Rachana "R" on a white tile (the client company's own mark).
class Mark extends StatelessWidget {
  const Mark({super.key, this.size = 84});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * .3),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: size * .35, offset: Offset(0, size * .12))],
        ),
        child: Image.asset('assets/brand/rachana_mark.png', fit: BoxFit.contain, filterQuality: FilterQuality.medium),
      );
}

/// The full "Rachana Construction Ltd." logo (see-through background – for a white surface).
class RachanaLogo extends StatelessWidget {
  const RachanaLogo({super.key, this.height = 52});
  final double height;
  @override
  Widget build(BuildContext context) => Image.asset('assets/brand/rachana_logo.png', height: height, fit: BoxFit.contain, filterQuality: FilterQuality.medium, semanticLabel: 'Rachana Construction Limited');
}

/// The picture at the top of Home and Me: a site at dawn – sky, hills, the road – with a crane, a lorry and a tractor (3D).
class HeroScene extends StatelessWidget {
  const HeroScene({super.key, required this.height, this.child, this.machines = true});
  final double height;
  final Widget? child;
  final bool machines;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          const CustomPaint(painter: _Scene()),
          if (machines) ...[
            Positioned(right: 6, bottom: height * .16, child: Image.asset('assets/icons3d/building_construction.png', height: height * .5)),
            Positioned(right: height * .42, bottom: height * .12, child: Image.asset('assets/icons3d/articulated_lorry.png', height: height * .27)),
            Positioned(right: height * .1, bottom: height * .05, child: Image.asset('assets/icons3d/tractor.png', height: height * .25)),
          ],
          if (child != null) child!,
        ]),
      );
}

class _Scene extends CustomPainter {
  const _Scene();
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0B4A24), Color(0xFF17803D), Color(0xFF6DBE7E)], stops: [0, .55, 1]).createShader(r));
    // the sun's glow
    final sun = Offset(s.width * .78, s.height * .3);
    c.drawCircle(sun, s.width * .5, Paint()..shader = RadialGradient(colors: [const Color(0x55FFE8A3), const Color(0x00FFE8A3)]).createShader(Rect.fromCircle(center: sun, radius: s.width * .5)));
    Path hill(double y0, double amp, double ph) {
      final p = Path()..moveTo(0, s.height);
      for (double x = 0; x <= s.width; x += 6) {
        p.lineTo(x, s.height * y0 - amp * s.height * (0.5 + 0.5 * math.sin(x / s.width * math.pi * 2.2 + ph)));
      }
      return p
        ..lineTo(s.width, s.height)
        ..close();
    }

    c.drawPath(hill(.62, .16, .6), Paint()..color = const Color(0x33FFFFFF));
    c.drawPath(hill(.74, .12, 2.4), Paint()..color = const Color(0x40114A26));
    c.drawPath(hill(.86, .08, 4.1), Paint()..color = const Color(0x660A3D1E));
    // fine diagonal lines like a site plan
    final g = Paint()
      ..color = Colors.white.withValues(alpha: .05)
      ..strokeWidth = 1;
    for (double x = -s.height; x < s.width; x += 34) {
      c.drawLine(Offset(x, 0), Offset(x + s.height, s.height), g);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Something that comes in a little after the screen opens: it rises and becomes clear ([at] = 0…1 of the opening).
class Arrive extends StatelessWidget {
  const Arrive({super.key, required this.anim, required this.at, required this.child, this.rise = 26, this.scale = false});
  final Animation<double> anim;
  final double at, rise;
  final bool scale;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = CurvedAnimation(parent: anim, curve: Interval(at, math.min(1, at + .45), curve: scale ? Curves.elasticOut : Curves.easeOutCubic));
    final f = CurvedAnimation(parent: anim, curve: Interval(at, math.min(1, at + .3), curve: Curves.easeOut));
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (_, ch) => Opacity(
        opacity: f.value.clamp(0, 1),
        child: scale ? Transform.scale(scale: .6 + .4 * c.value, child: ch) : Transform.translate(offset: Offset(0, rise * (1 - c.value)), child: ch),
      ),
    );
  }
}
