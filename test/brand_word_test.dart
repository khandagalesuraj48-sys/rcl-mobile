// (3.219.0, 15-12-2026 – his words: "Use Cormorant Garamond for the SKETCHLINE brand name, matching the approved font weight, letter
// spacing and capitalisation. Apply it consistently across all existing websites, applications and systems, including future
// developments … Change only the brand name typography") THE BRAND NAME'S TYPE: Cormorant Garamond 500, capitals, letter-spacing .08
// of its size – in the ≡ menu, the lock, the sign-in and the opening; each spot keeps its own size and colour.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/ui/brand.dart';
import 'package:rcl_mobile/ui/theme.dart';

void main() {
  test('the font is the app\'s own file, declared once, with its licence', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub, contains('- family: CormorantGaramond'));
    expect(pub, contains('- asset: assets/fonts/CormorantGaramond_500Medium.ttf\n          weight: 500'));
    expect(File('assets/fonts/CormorantGaramond_500Medium.ttf').lengthSync(), greaterThan(20000));
    expect(File('assets/fonts/OFL-CormorantGaramond.txt').readAsStringSync(), contains('SIL Open Font License'));
  });

  test('brandWord: the wordmark\'s font, weight and spacing – the spot\'s own size, colour, height and shadows stay', () {
    const shadow = Shadow(color: Color(0x66000000), blurRadius: 12);
    final s = brandWord(const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w800, fontSize: 25, color: Color(0xFF111111), height: 1.05, letterSpacing: .3, shadows: [shadow]));
    expect(s.fontFamily, kBrandFont);
    expect(kBrandFont, 'CormorantGaramond');
    expect(s.fontWeight, FontWeight.w500);
    expect(s.fontStyle, FontStyle.normal);
    expect(s.letterSpacing, closeTo(2.0, 1e-9), reason: '.08 of 25');
    expect([s.fontSize, s.color, s.height, s.shadows], [25, const Color(0xFF111111), 1.05, [shadow]]);
    expect(brandText('Sketchline'), 'SKETCHLINE');
  });

  testWidgets('the ≡ menu\'s name is drawn as the wordmark', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: ProductBlock()))));
    await t.pump();
    final name = t.widget<Text>(find.byKey(const Key('brand-name')));
    expect(name.data, 'SKETCHLINE');
    expect([name.style?.fontFamily, name.style?.fontWeight, name.style?.fontSize, name.style?.color], [kBrandFont, FontWeight.w500, 24, C.ink]);
    expect(name.style?.letterSpacing, closeTo(24 * .08, 1e-9));
  });

  testWidgets('the sign-in\'s name (ProductName upper) is drawn as the wordmark', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: ProductName(upper: true, style: brandWord(const TextStyle(fontSize: 34, color: Colors.white)))))));
    await t.pump();
    final name = t.widget<Text>(find.text('SKETCHLINE'));
    expect([name.style?.fontFamily, name.style?.fontWeight], [kBrandFont, FontWeight.w500]);
    expect(name.style?.letterSpacing, closeTo(34 * .08, 1e-9));
  });

  test('every spot of the name uses it – the menu, the lock, the sign-in, the opening; the line under the name is not the name', () {
    final brand = File('lib/ui/brand.dart').readAsStringSync(), lock = File('lib/screens/lock.dart').readAsStringSync();
    final login = File('lib/screens/login.dart').readAsStringSync(), splash = File('lib/screens/splash.dart').readAsStringSync();
    expect(brand, contains("Text(brandText(Product.name), key: const Key('brand-name')"));
    expect(lock, contains("Text(brandText(Product.name), key: const Key('lock-name'), style: brandWord("));
    expect(login, contains('ProductName(upper: true, style: brandWord('));
    expect(login, contains("ProductName(line: true, upper: true, style: TextStyle(fontFamily: 'Inter'"), reason: 'the line ("Version Lion") is not the brand name – as before');
    expect(splash, contains('static TextStyle _title(double size, Color c) => brandWord('));
    for (final src in [brand, lock, login, splash]) {
      expect(RegExp(r"Product\.(name|first)[^\n]*fontFamily: 'Montserrat'").hasMatch(src), false, reason: 'no name spot keeps the old font');
    }
  });
}
