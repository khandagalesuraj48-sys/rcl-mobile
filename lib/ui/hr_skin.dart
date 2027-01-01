/* THE TWO LOOKS OF THE ATTENDANCE APP (3.114.0 – his approval of 12-11-2026: "ok he final 2 ni thew user je haw te switch kru
 * shakel"): "Pearl" (light, white and gold) and "Midnight Gold" (dark, glass and gold). (3.153.0, 20-11-2026: the look follows
 * the PHONE's dark / light mode now – nobody chooses it in the app.) Only for a person with HR only (the attendance app – "fkt attendance app che boloty mi baki konache
 * design changes nahit"): everybody else keeps the HR pages exactly as they were ([Sk.classic]).
 * Only the colours and the shapes are here – what may be done is decided where it always was (the HR server). */
import 'dart:async';

import 'package:flutter/material.dart';

import 'royal.dart';
import 'theme.dart';

/// One look: its colours. Every HR page asks [sk] for them.
class Sk {
  const Sk({
    required this.name,
    required this.classic,
    required this.dark,
    required this.bg,
    required this.bgTop,
    required this.card,
    required this.cardLine,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.line,
    required this.hair,
    required this.blank,
    required this.blankInk,
    required this.accent,
    required this.onAccent,
    required this.link,
    required this.shadowColor,
  });
  final String name;
  final bool classic, dark;
  final Color bg, bgTop, card, ink, muted, faint, line, hair, blank, blankInk, accent, onAccent, link, shadowColor;
  final Color? cardLine;

  /// The HR pages as they were before the two looks (a person with the full app).
  static const classicLook = Sk(
    name: 'classic',
    classic: true,
    dark: false,
    bg: C.bg,
    bgTop: C.bg,
    card: C.card,
    cardLine: C.cardEdge,
    ink: C.ink,
    muted: C.muted,
    faint: C.faint,
    line: C.line,
    hair: C.inset,
    blank: C.inset,
    blankInk: C.faint,
    accent: C.brandInk,
    onAccent: Colors.white,
    link: C.gold,
    shadowColor: C.shadow,
  );

  /// (UI V3) the two looks are ONE page – only the mode differs; every colour is ui/tokens.dart's
  static const pearl = Sk(
    name: 'pearl',
    classic: false,
    dark: false,
    bg: C.bg,
    bgTop: C.bg,
    card: C.card,
    cardLine: C.cardEdge,
    ink: C.ink,
    muted: C.muted,
    faint: C.faint,
    line: C.line,
    hair: C.inset,
    blank: C.inset,
    blankInk: C.faint,
    accent: C.brandInk,
    onAccent: Colors.white,
    link: C.gold,
    shadowColor: C.shadow,
  );
  static const gold = Sk(
    name: 'gold',
    classic: false,
    dark: true,
    bg: C.bg,
    bgTop: C.bg,
    card: C.card,
    cardLine: C.cardEdge,
    ink: C.ink,
    muted: C.muted,
    faint: C.faint,
    line: C.line,
    hair: C.inset,
    blank: C.inset,
    blankInk: C.faint,
    accent: C.brandInk,
    onAccent: Colors.white,
    link: C.gold,
    shadowColor: C.shadow,
  );

  /// The ground of a main button: the brand's blue, white words on it ([goldInk] – the name is of before: gold buttons are gone, UI V3).
  static const goldFill = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.brand, C.brandLift]);
  static const redFill = LinearGradient(colors: [C.badFill, C.badFill]);
  static const goldInk = Colors.white;
  static const goldQuiet = goldFill;
  LinearGradient get fill => goldFill;

  List<BoxShadow> get shadow => softShadow();

  /// A card of this look.
  BoxDecoration box({double radius = 20, Color? color}) => BoxDecoration(color: color ?? card, borderRadius: BorderRadius.circular(radius), border: cardLine == null ? null : Border.all(color: cardLine!), boxShadow: shadow);

  /// A coloured sign with its soft tile: as given on a light look; on the dark one the colour is made lighter and its tile is
  /// the same colour, thin.
  (Color, Color) tint(Color c, Color soft) => (c, soft);

  /// What is written on the head of a page: white on the old sky, the page's own ink on the two looks.
  /// (3.266.0) every page's head is the royal one (ui/royal.dart); a tab's own words: headInk (ui/hr_look.dart)
  Color get onHead => Colors.white;
  Color get onHeadSoft => Royal.soft;

  /// A small box on the head (the pill, a balance box).
  Color get headGlass => C.glass;
  Color get headGlassLine => C.glassLine;

  /// The page behind everything: plain on the old pages; a soft glow from the top on the two looks.
  Gradient get pageFill => LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [bgTop, bg, bg], stops: const <double>[0, .42, 1]);
}

/// The look of the HR pages.
Sk get sk => HrSkin.i.now;

/// For a page that is not HR's own (the e-mail check): the look inside the attendance app, the app's own colours elsewhere.
Sk get skApp => HrSkin.i.on ? sk : Sk.classicLook;

/// (3.115.0) An HR page opened in the full app: the look's theme around it (its dialogs, pickers and fields follow), while the
/// rest of the app keeps its own. In the attendance app the whole app already has it.
class HrLook extends StatefulWidget {
  const HrLook({super.key, required this.child});
  final Widget child;
  @override
  State<HrLook> createState() => _HrLookState();
}

class _HrLookState extends State<HrLook> {
  @override
  void initState() {
    super.initState();
    HrSkin.i.addListener(_changed);
    HrSkin.i.load();
  }

  @override
  void dispose() {
    HrSkin.i.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Theme(data: hrTheme(sk, Theme.of(context)), child: widget.child);
}

/// The way to an HR page: always under its look.
MaterialPageRoute<T> hrRoute<T>(Widget page, {String? name}) => MaterialPageRoute<T>(settings: RouteSettings(name: name), builder: (_) => HrLook(child: page));

class HrSkin extends ChangeNotifier with WidgetsBindingObserver {
  HrSkin._();
  static final HrSkin i = HrSkin._();

  /// (3.153.0, his decision of 20-11-2026: "user cha phone dark mode madhe asel tr app purn dark mode premium … light madhe asel
  /// tr purn light – look and feel cha option remove kr") THE LOOK FOLLOWS THE PHONE: its dark mode → Midnight Gold, its light
  /// mode → Pearl. Nobody chooses it in the app any more (Me → Look is gone; what was kept on the phone is not read).
  bool get _dark => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;

  /// 'pearl' or 'gold' – as the phone is now.
  String get look => _dark ? 'gold' : 'pearl';

  /// true while the attendance app (a person with HR only) is on the screen.
  bool get on => _users > 0;
  int _users = 0; // (two for a moment while one site's pages give way to another's)

  Sk get now => _dark ? Sk.gold : Sk.pearl;

  bool _watching = false;
  /// the app is open: the phone's mode is watched for every module
  void watch() => _watch();
  void _watch() {
    if (_watching) return;
    _watching = true;
    WidgetsBinding.instance.addObserver(this);
  }

  /// The phone went dark / light while the app is open: every HR page follows at once.
  @override
  void didChangePlatformBrightness() => notifyListeners();

  /// An HR page of the full app opens: the phone's mode is watched from now on.
  Future<void> load() async => _watch();

  /// The attendance app opens.
  Future<void> enter() async {
    _users++;
    _watch();
    // (said a moment later: this is called while the page is being built)
    await Future<void>.value();
    if (on) notifyListeners();
  }

  /// The attendance app is closed (signed out, or he was given the full app). Said a moment later: never while the pages
  /// are being taken away.
  void leave() {
    if (_users > 0) _users--;
    scheduleMicrotask(notifyListeners);
  }
}

/// The app's theme – ONE for every module (ui/theme.dart); the look only says the mode.
ThemeData hrTheme(Sk s, ThemeData base) => appTheme();
