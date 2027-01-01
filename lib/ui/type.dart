/* THE LETTERS OF THE APP (UI V3 – the approved sheet "Typography, Digital & Print"): Inter for everything a person reads and presses; Cormorant Garamond only for the brand's name and the title of a formal document (a salary slip, a policy).
 * Size / line for the phone at its normal text size; the person's own text size is respected. 600 a heading, 500 an action or a figure, 400 the rest – never heavier. Figures stand under each other (tabular). */
import 'package:flutter/material.dart';

import 'tokens.dart';

abstract final class Ty {
  static const _deva = ['NotoDeva'];
  static const tab = [FontFeature.tabularFigures()];

  static TextStyle t(double s, FontWeight w, [Color c = C.ink, double h = 1.375]) => TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: s, fontWeight: w, color: c, height: h, leadingDistribution: TextLeadingDistribution.even);

  static const page = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 24, fontWeight: FontWeight.w600, color: C.ink, height: 30 / 24);
  static const title = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 20, fontWeight: FontWeight.w600, color: C.ink, height: 26 / 20);
  static const sub = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 18, fontWeight: FontWeight.w600, color: C.ink, height: 24 / 18);
  static const row = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 16, fontWeight: FontWeight.w600, color: C.ink, height: 22 / 16);
  static const body = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 16, fontWeight: FontWeight.w400, color: C.ink, height: 24 / 16);
  static const small = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 14, fontWeight: FontWeight.w400, color: C.ink, height: 20 / 14);
  static const action = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 16, fontWeight: FontWeight.w500, height: 22 / 16);
  static const label = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 14, fontWeight: FontWeight.w500, height: 20 / 14);
  static const nav = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 13, fontWeight: FontWeight.w500, height: 18 / 13);
  static const foot = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 13, fontWeight: FontWeight.w400, color: C.muted, height: 18 / 13);

  /// the one figure of a summary
  static const total = TextStyle(fontFamily: 'Inter', fontFamilyFallback: _deva, fontFeatures: tab, fontSize: 32, fontWeight: FontWeight.w600, height: 38 / 32);

  /// the title INSIDE a formal document (never a page's own name)
  static const document = TextStyle(fontFamily: 'CormorantGaramond', fontFamilyFallback: _deva, fontSize: 32, fontWeight: FontWeight.w500, height: 38 / 32);
}
