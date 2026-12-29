/* (3.266.0, 29-12-2026 – his words: "tula fkt hr modual che changes sangitlel, mechanical adhi jas hot tasach hawa aahe") THE ROYAL BLUE AND GOLD IS HR's – and of what everybody passes through (the lock, the choice of a site and a
 * module, the notifications). Vehicle, Store, Purchase and Engineering keep the app's own colours (ui/theme.dart), exactly as before 3.265.0.
 * A page of HR says `import '../ui/theme.dart' hide C; import '../ui/blue.dart';` – its C.green is then a navy blue. RED only for a fault, Delete, Absent and a count not read; GREEN only for attendance (kPresent, PUNCH IN).
 */
import 'package:flutter/material.dart';

import 'hr_skin.dart';
import 'royal.dart';
import 'sys_bars.dart';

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

/// (3.266.0 – his words of 29-12-2026: "attendance page war je date te hotya te green hvya … agodar jasa attendance tab hota same tasach rahude") A DAY PRESENT IS GREEN again, wherever a day of attendance is marked (his month, his
/// team's) – the one green of the app; everything else is blue and gold.
const kPresent = Color(0xFF146C2E), kPresentSoft = Color(0xFFDDF3E4), kPresentOnBlue = Color(0xFF7BE3A7), kPresentBar = Color(0xFF1FA566);

/// (3.266.0) the AppBar of every page: the royal blue, white words and signs, the gold edge (ui/royal.dart)
AppBarTheme royalBar(TextStyle title, {bool dark = false}) => AppBarTheme(
      backgroundColor: dark ? Royal.flatDark : Royal.flat,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: Colors.white,
      iconTheme: const IconThemeData(color: Colors.white),
      actionsIconTheme: IconThemeData(color: dark ? Royal.goldDark : Royal.gold),
      titleTextStyle: title,
      centerTitle: false,
      shape: RoyalEdge(dark: dark),
      systemOverlayStyle: SysBars.on(darkTop: true, darkBottom: dark),
    );

/// A page of nobody's module (the choice of a module, the notifications, the lock) in the royal look – also when it is opened over Vehicle.
class RoyalPage extends StatelessWidget {
  const RoyalPage({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => HrSkin.i.on ? child : Theme(data: hrTheme(Sk.pearl, Theme.of(context)), child: child);
}
