/* The colours of the app are ONE since UI V3 (ui/tokens.dart) – a page that asked for HR's own blue here gets the same ones; a day present is green, wherever attendance is marked (kPresent). */
import 'package:flutter/material.dart';

import 'hr_skin.dart';
import 'tokens.dart';

export 'theme.dart' show royalBar;
export 'tokens.dart';

const kPresent = C.ok, kPresentSoft = C.okSoft, kPresentOnBlue = C.okOnBrand, kPresentBar = C.okFill;

/// A page of nobody's module (the choice of a module, the notifications, the lock) in the royal look – also when it is opened over Vehicle.
class RoyalPage extends StatelessWidget {
  const RoyalPage({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => HrSkin.i.on ? child : Theme(data: hrTheme(Sk.pearl, Theme.of(context)), child: child);
}
