/* (3.265.0, 28-12-2026 – his words: "ani ha app madhe other colours nko aahet, keep all blue and gold only ase hawet, mix astil tari chalel") BLUE AND GOLD ONLY – the whole app. The names of before stay (C.green is a navy
 * blue now); RED only for a fault, Delete, Absent and a count not read. **A NEW colour** is a blue or a gold – test/blue_gold_test.dart refuses any other.
 * THE APP'S LOOK – premium phone design (asked 14-10-2026, with three pictures): white cards on a soft green-white page, deep
 * green for the main things, a soft colour for each kind of work (diesel green, store amber, machines blue, Log Book purple,
 * maintenance orange), 3D pictures, Rubik with Marathi under the English.
 * (3.31.0, asked 20-10-2026 with his picture: "HE BGH SAME AS IT IS HAW AAHE" – "TAS DARK EKDAM NKO") a forest green that is not
 * too dark, a warm cream page, gold for the + and the links; one spacing for every screen (Sp).
 * (3.31.1, asked 20-10-2026: "COLOUR THODE DIM DISAT AAHE APP THODI ENHANCE KR") the same colours a little brighter and fuller: the
 * greens and the gold stronger, the cream page lighter, the soft tiles fuller, the grey words darker (easier to read). */
import 'package:flutter/material.dart';

import 'motion.dart';

class C {
  static const bg = Color(0xFFF5F6FB);
  static const card = Colors.white;
  static const ink = Color(0xFF0F1B33);
  static const muted = Color(0xFF56607A);
  static const faint = Color(0xFF8A93A8);
  static const line = Color(0xFFE3E7F1);
  static const green = Color(0xFF1E3162);
  static const greenDark = Color(0xFF172446);
  static const greenDeep = Color(0xFF131D38);
  static const greenSoft = Color(0xFFDCE2F2);
  static const greenChip = Color(0xFFCAD3EA);
  static const blue = Color(0xFF1E63D6);
  static const blueSoft = Color(0xFFE1EBFB);
  static const purple = Color(0xFF408FCF);
  static const purpleSoft = Color(0xFFE3EFF8);
  static const amber = Color(0xFFB66A00);
  static const amberSoft = Color(0xFFFDEFD5);
  static const orange = Color(0xFFE0592A);
  static const orangeSoft = Color(0xFFFDF3DD);
  static const slate = Color(0xFF475467);
  static const slateSoft = Color(0xFFEAEEF4);
  static const red = Color(0xFFC62828);
  static const redSoft = Color(0xFFFCE4E0);
  static const brandRed = Color(0xFFE30613); // the red of the Rachana mark
  // (3.31.0) his picture: the lighter green, gold and the green of the bar at the bottom
  static const greenLight = Color(0xFF2B417E);
  static const gold = Color(0xFFD99E39);
  static const goldLight = Color(0xFFECBF62);
  static const goldSoft = Color(0xFFFDEFD5);
  static const bar = Color(0xFF1E2E5A);
  static const barDeep = Color(0xFF1A284E);
  // (3.31.1) the green at the end of the green cards (Home's stock, Me's top) and of the Sign in button
  static const greenEnd = Color(0xFF1A2A57);
  static const greenBright = Color(0xFF17295C);
  // (3.31.1) gold for words (View All, Forgot password?, the count on Me): deeper than the + so it is easy to read on the cream page
  static const goldInk = Color(0xFFB07A1E);
}

/// (3.97.0, his design 2 of 11-11-2026 – "all designs approved") EACH MODULE'S OWN COLOUR: the band at the top of its screens
/// ([a] → [b]) and its tile on Home ([soft]) – a screen tells at a glance which module it is.
class Tone {
  const Tone(this.a, this.b, this.soft);
  final Color a, b, soft;
  // (3.265.0 – his words of 28-12-2026: "other colours nko aahet, keep all blue and gold only") every module blue or gold – which one it is, its name and its sign say
  static const machinery = Tone(Color(0xFF24408A), Color(0xFF14275C), C.blueSoft);
  static const logbook = Tone(Color(0xFFC79A34), Color(0xFF94701A), C.goldSoft);
  static const diesel = Tone(Color(0xFF2B57B8), Color(0xFF173A86), C.blueSoft);
  static const store = Tone(Color(0xFFC79A34), Color(0xFF94701A), C.goldSoft);
  static const engineering = Tone(Color(0xFF2F6FC4), Color(0xFF1B4688), C.blueSoft);
  static const purchase = Tone(Color(0xFF24408A), Color(0xFF14275C), C.blueSoft);
  static const hr = Tone(Color(0xFF24408A), Color(0xFF0E1C44), C.blueSoft);
  static const maintenance = Tone(Color(0xFFB98A26), Color(0xFF7F5F14), C.goldSoft);
  static const billing = Tone(Color(0xFF2B57B8), Color(0xFF173A86), C.blueSoft);
  static const reports = Tone(Color(0xFF3A4F80), Color(0xFF1F2F57), C.slateSoft);
  static const admin = Tone(Color(0xFF3A4F80), Color(0xFF1F2F57), C.slateSoft);
}

/// (3.31.0, asked 20-10-2026: "kuthe kuthe tabs button che pudhe maghe space aahe") one spacing for every screen: the page's edge,
/// a name and its box, one part and the next, buttons side by side and their rows.
class Sp {
  static const edge = 16.0; // from the side of the screen
  static const label = 8.0; // a name and its box
  static const block = 16.0; // one part and the next
  static const chips = 10.0; // buttons side by side, and their rows
}

const kFonts = ['NotoDeva']; // Marathi / Hindi letters come from Noto Sans Devanagari

/// A soft shadow under the white cards.
List<BoxShadow> softShadow([double a = .07]) => [BoxShadow(color: const Color(0xFF3A3020).withValues(alpha: a), blurRadius: 22, offset: const Offset(0, 8))];

/// The app's look. [site]: (3.97.0, his design 12) SITE MODE – for the sun at a site: thicker lines round the boxes, bigger
/// buttons and chips (the letters are made bigger in main.dart, on top of his "Size of the text").
ThemeData appTheme({bool site = false}) {
  final base = ThemeData(useMaterial3: true, fontFamily: 'Rubik', colorScheme: ColorScheme.fromSeed(seedColor: C.green, surface: C.bg, primary: C.green));
  TextStyle t(double s, FontWeight w, [Color c = C.ink]) => TextStyle(fontFamily: 'Rubik', fontFamilyFallback: kFonts, fontSize: s, fontWeight: w, color: c, height: 1.25);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: appPageTransitions,      // (3.96.0) every new screen: zoom in / out on Android, the iPhone's own slide
    textTheme: base.textTheme.copyWith(
      headlineMedium: t(26, FontWeight.w700),
      headlineSmall: t(22, FontWeight.w700),
      titleLarge: t(19, FontWeight.w600),
      titleMedium: t(16, FontWeight.w600),
      bodyLarge: t(16, FontWeight.w400),
      bodyMedium: t(14.5, FontWeight.w400),
      bodySmall: t(12.5, FontWeight.w400, C.muted),
      labelLarge: t(15, FontWeight.w600),
    ),
    // (3.31.0) a thin line under the bar while the page goes under it (the page no longer looks cut)
    appBarTheme: AppBarTheme(backgroundColor: C.bg, surfaceTintColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 1, shadowColor: const Color(0x33000000), foregroundColor: C.ink, titleTextStyle: t(21, FontWeight.w700), centerTitle: false),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: site ? 21 : 17),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: site ? BorderSide(color: C.ink.withValues(alpha: .6), width: 2) : const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: C.green, width: site ? 3 : 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.red)),
      labelStyle: t(15, FontWeight.w400, C.muted),
      hintStyle: t(15, FontWeight.w400, C.faint),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.white, minimumSize: Size.fromHeight(site ? 68 : 58), shape: const StadiumBorder(), textStyle: t(site ? 19 : 17, site ? FontWeight.w700 : FontWeight.w600, Colors.white)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: C.ink, minimumSize: Size.fromHeight(site ? 60 : 52), shape: const StadiumBorder(), side: site ? BorderSide(color: C.ink.withValues(alpha: .55), width: 2) : const BorderSide(color: C.line), textStyle: t(site ? 17 : 16, site ? FontWeight.w700 : FontWeight.w600)),
    ),
    // (3.31.0) every chip the same pill, the same height – side by side and in rows the same gap (Sp.chips)
    chipTheme: ChipThemeData(
      shape: StadiumBorder(side: site ? BorderSide(color: C.ink.withValues(alpha: .5), width: 2) : const BorderSide(color: C.line)),
      side: site ? BorderSide(color: C.ink.withValues(alpha: .5), width: 2) : const BorderSide(color: C.line),
      backgroundColor: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: site ? 14 : 10, vertical: site ? 12 : 9),
      labelStyle: t(site ? 15.5 : 14, site ? FontWeight.w700 : FontWeight.w600),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.ink, contentTextStyle: t(14.5, FontWeight.w500, Colors.white), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, showDragHandle: true, shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
    dialogTheme: DialogThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
    datePickerTheme: DatePickerThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: C.greenChip,
      surfaceTintColor: Colors.transparent,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => t(12.5, s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500, s.contains(WidgetState.selected) ? C.greenDark : C.muted)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(size: 26, color: s.contains(WidgetState.selected) ? C.greenDark : C.muted)),
    ),
  );
}
