/// THE ERP DESIGN SYSTEM v1 (04-12-2026, his brief: "One ERP. One Design System … every existing and future module, every
/// page and every supported device") – the app's side of the tokens of the web's `erp-design.css` (the same numbers; the
/// web's block is checked letter for letter in every module, this file by `test/ds_test.dart`).
///
/// A NEW screen takes its spacing, paddings and heights from here – never a number of its own. The screens of before keep
/// their look (the build draws and compares them); they move to these tokens when they are next worked on.
library;

import 'package:flutter/widgets.dart';

abstract final class DS {
  // the spacing scale (logical pixels)
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 20, s6 = 24, s8 = 32;

  // the widths at which the layout changes: a phone · a tablet / an unfolded phone · a computer (the Windows app)
  static const double tablet = 600, desktop = 1001;

  // corners
  static const double rCard = 14, rCtl = 10;

  // a control: 44 for a finger (a phone, a tablet), 38 with a mouse (the Windows app); the small one 40 / 32
  static const double ctlTouch = 44, ctlMouse = 38, ctlSmTouch = 40, ctlSmMouse = 32, ctlPad = 14;

  // text
  static const double fs = 15, fsSm = 13, fsH2 = 16;
  static double fsH1(double width) => width >= desktop ? 22 : 20;
  static double fsKpi(double width) => width >= desktop ? 24 : 22;

  /// the page's padding for the width there is: 14 · 18 · 22
  static double page(double width) => width >= desktop ? 22 : width >= tablet ? 18 : 14;

  /// a card's padding: 13 · 15 · 18
  static double card(double width) => width >= desktop ? 18 : width >= tablet ? 15 : 13;

  /// the gap between cards: 10 · 14 · 14
  static double gap(double width) => width >= tablet ? 14 : 10;

  /// a button's / an input's height: [mouse] = a pointer that hovers (the Windows app, a tablet with a mouse)
  static double ctl({bool mouse = false}) => mouse ? ctlMouse : ctlTouch;
  static double ctlSm({bool mouse = false}) => mouse ? ctlSmMouse : ctlSmTouch;

  /// how many columns of cards of at least [min] wide fit – never fewer than one (a folded phone's cover: 280)
  static int columns(double width, {double min = 160}) {
    final inner = width - 2 * page(width);
    final n = ((inner + gap(width)) / (min + gap(width))).floor();
    return n < 1 ? 1 : n;
  }

  /// the page's padding as insets, the safe area (a notch, a hinge, the system's bars) added
  static EdgeInsets pageInsets(BuildContext context) {
    final mq = MediaQuery.of(context), p = page(mq.size.width);
    return EdgeInsets.fromLTRB(p + mq.padding.left, p, p + mq.padding.right, p + mq.padding.bottom);
  }
}
