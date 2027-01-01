/* THE APP'S THEME (UI V3, 31-12-2026): ONE for every module, Light and Dark – the colours are ui/tokens.dart's, the letters Inter (ui/type.dart), Marathi / Hindi Noto Sans Devanagari. Before: a forest green for Vehicle, Store, Purchase and
 * Engineering, blue for HR, and Vehicle always light. Look only. */
import 'package:flutter/material.dart';

import 'motion.dart';
import 'royal.dart';
import 'sys_bars.dart';
import 'tokens.dart';
import 'type.dart';

export 'tokens.dart';
export 'type.dart';

/// (UI V3) the band of a module: the brand's blue for every one of them – a module is known by its name and its sign, not by a colour of its own.
class Tone {
  const Tone(this.a, this.b, this.soft);
  final Color a, b, soft;
  static const _brand = Tone(C.brandInk, C.brandInk, C.inset);
  static const machinery = _brand, logbook = _brand, diesel = _brand, store = _brand, engineering = _brand, purchase = _brand, hr = _brand, maintenance = _brand, billing = _brand, reports = _brand, admin = _brand;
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

/// A quiet shade under a card – none that glows.
List<BoxShadow> softShadow([double a = .07]) => const [BoxShadow(color: C.shadow, blurRadius: 14, offset: Offset(0, 4))];

/// a heading of a page or a card
TextStyle royal(double size, Color c, {double h = 1.3}) => Ty.t(size < 17 ? 16 : size < 20 ? 18 : size < 24 ? 20 : 24, FontWeight.w600, c, h);

/// The app's look. [site]: (3.97.0, his design 12) SITE MODE – for the sun at a site: thicker lines round the boxes, bigger buttons and chips (the letters are made bigger in main.dart, on top of his "Size of the text").
/// the words of a chip: white on the chosen (navy) one, ink on the others
final chipWord = WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : C.ink);

ThemeData appTheme({bool site = false}) {
  final dark = Tok.isDark;
  const on = Tok(0xFFFFFFFF, 0xFF0B1325); // what is read ON a colour of the words (light in the dark mode)
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: C.brandInk, onPrimary: on, primaryContainer: C.inset, onPrimaryContainer: C.ink, //
    secondary: C.brandInk, onSecondary: on, secondaryContainer: C.inset, onSecondaryContainer: C.ink, //
    tertiary: C.gold, onTertiary: on, tertiaryContainer: C.inset, onTertiaryContainer: C.ink, //
    error: C.bad, onError: on, errorContainer: C.badSoft, onErrorContainer: C.bad, //
    surface: C.card, onSurface: C.ink, onSurfaceVariant: C.muted, surfaceContainerLowest: C.card, surfaceContainerLow: C.card, surfaceContainer: C.card, surfaceContainerHigh: C.card, surfaceContainerHighest: C.inset, //
    outline: C.track, outlineVariant: C.line, shadow: C.shadow, surfaceTint: Colors.transparent, inverseSurface: C.brand, onInverseSurface: Colors.white,
  );
  final base = ThemeData(useMaterial3: true, fontFamily: 'Inter', fontFamilyFallback: kFonts, colorScheme: scheme);
  const t = Ty.t;
  OutlineInputBorder edge(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
  final strong = BorderSide(color: C.ink.withValues(alpha: .55), width: 2);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: appPageTransitions,
    dividerColor: C.line,
    disabledColor: C.faint,
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
    iconTheme: const IconThemeData(color: C.ink, size: 24),
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink).copyWith(
          headlineMedium: Ty.page,
          headlineSmall: Ty.title,
          titleLarge: Ty.title,
          titleMedium: Ty.row,
          titleSmall: Ty.label,
          bodyLarge: Ty.body,
          bodyMedium: Ty.small,
          bodySmall: Ty.foot,
          labelLarge: Ty.action,
          labelMedium: Ty.label,
          labelSmall: Ty.foot,
        ),
    appBarTheme: royalBar(Ty.title.copyWith(color: Colors.white), dark: dark),
    tabBarTheme: const TabBarThemeData(labelColor: Colors.white, unselectedLabelColor: C.onBrandSoft, indicatorColor: C.goldOnBrand, dividerColor: Colors.transparent, labelStyle: Ty.label, unselectedLabelStyle: Ty.label), // (every TabBar stands in the bar)
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: site ? 20 : 16),
      border: edge(C.track),
      enabledBorder: site ? OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: strong) : edge(C.track),
      disabledBorder: edge(C.line),
      focusedBorder: edge(C.brandInk, site ? 3 : 2),
      errorBorder: edge(C.bad),
      focusedErrorBorder: edge(C.bad, 2),
      labelStyle: Ty.body.copyWith(color: C.muted),
      hintStyle: Ty.body.copyWith(color: C.faint),
      helperStyle: Ty.small.copyWith(color: C.muted),
      errorStyle: Ty.small.copyWith(color: C.bad),
      prefixIconColor: C.muted,
      suffixIconColor: C.muted,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(backgroundColor: C.brand, foregroundColor: Colors.white, disabledBackgroundColor: C.inset, disabledForegroundColor: C.faint, minimumSize: Size.fromHeight(site ? 64 : 52), shape: const StadiumBorder(side: BorderSide(color: C.buttonEdge)), textStyle: site ? t(18, FontWeight.w600) : Ty.action),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(backgroundColor: C.brand, foregroundColor: Colors.white, elevation: 0, textStyle: Ty.action)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: C.ink, minimumSize: Size.fromHeight(site ? 60 : 48), shape: const StadiumBorder(), side: site ? strong : const BorderSide(color: C.track), textStyle: site ? t(18, FontWeight.w600) : Ty.action),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: C.brandInk, textStyle: Ty.action)),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: C.brand, foregroundColor: Colors.white, elevation: 2, highlightElevation: 3),
    chipTheme: ChipThemeData(
      shape: StadiumBorder(side: site ? strong : const BorderSide(color: C.track)),
      side: site ? strong : const BorderSide(color: C.track),
      backgroundColor: C.card,
      selectedColor: C.brand,
      checkmarkColor: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: site ? 14 : 10, vertical: site ? 12 : 9),
      labelStyle: (site ? Ty.row : Ty.label).copyWith(color: chipWord),
      secondaryLabelStyle: (site ? Ty.row : Ty.label).copyWith(color: chipWord),
    ),
    checkboxTheme: CheckboxThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.tick : Colors.transparent), checkColor: const WidgetStatePropertyAll(Colors.white), side: const BorderSide(color: C.faint, width: 1.75)),
    radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.brandInk : C.faint)),
    switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : C.faint),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.brandLift : C.inset),
        trackOutlineColor: const WidgetStatePropertyAll(C.track)),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.brandInk, linearTrackColor: C.inset),
    listTileTheme: const ListTileThemeData(iconColor: C.brandInk, textColor: C.ink, titleTextStyle: Ty.row, subtitleTextStyle: Ty.small),
    popupMenuTheme: const PopupMenuThemeData(color: C.card, surfaceTintColor: Colors.transparent, textStyle: Ty.body),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.brand, contentTextStyle: Ty.small.copyWith(color: Colors.white), actionTextColor: C.goldOnBrand, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    bottomSheetTheme: const BottomSheetThemeData(modalBarrierColor: C.scrim, backgroundColor: C.card, modalBackgroundColor: C.card, surfaceTintColor: Colors.transparent, showDragHandle: true, dragHandleColor: C.track, shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
    dialogTheme: DialogThemeData(barrierColor: C.scrim, backgroundColor: C.card, surfaceTintColor: Colors.transparent, titleTextStyle: Ty.sub, contentTextStyle: Ty.body, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    datePickerTheme: DatePickerThemeData(backgroundColor: C.card, surfaceTintColor: Colors.transparent, headerBackgroundColor: C.brand, headerForegroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    timePickerTheme: TimePickerThemeData(backgroundColor: C.card, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    cardTheme: CardThemeData(color: C.card, surfaceTintColor: Colors.transparent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.card,
      indicatorColor: C.brand,
      surfaceTintColor: Colors.transparent,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => Ty.nav.copyWith(color: s.contains(WidgetState.selected) ? C.ink : C.muted)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(size: 24, color: s.contains(WidgetState.selected) ? C.goldOnBrand : C.muted)),
    ),
  );
}

/// The AppBar of every page: the brand's blue with its fine lines (ui/royal.dart), white words, pale gold signs – the same in both modes.
AppBarTheme royalBar(TextStyle title, {bool dark = false}) => AppBarTheme(
      backgroundColor: Royal.flat,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: Colors.white,
      iconTheme: const IconThemeData(color: Colors.white),
      actionsIconTheme: const IconThemeData(color: Royal.gold),
      titleTextStyle: title,
      titleSpacing: 4, // (the page's name has all the room its signs leave)
      centerTitle: false,
      shape: const RoyalEdge(),
      systemOverlayStyle: SysBars.on(darkTop: true, darkBottom: dark),
    );
