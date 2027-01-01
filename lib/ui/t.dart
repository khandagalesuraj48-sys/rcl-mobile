/* (15-10-2026) The app's Text, in the chosen language (lib/core/lang.dart). Every screen imports material without its Text and
 * uses this one: the same arguments; what it shows is turned into मराठी / हिंदी when one is chosen. [mr] = the app's own
 * Marathi words for this English text (used as they are when Marathi is chosen). A text typed by a person or coming from the
 * data is turned only when it is a known word ("Day", "Working"), never changed otherwise. MrLine: the Marathi second line
 * under an English title – shown only while no language is chosen (as before). */
import 'package:flutter/material.dart' as m;
import 'package:flutter/widgets.dart';

import '../core/fuel.dart';
import '../core/lang.dart';
export '../core/lang.dart' show tr, bi, Lang, hasDeva;

/// (3.44.0, Mechanical update-163) the words of ONE fuel under it – a Petrol / CNG dashboard or report: "Diesel" → its name, for
/// CNG the litres → kg (core/fuel.dart fuelText). Diesel / none: the words as they are.
class FuelScope extends InheritedWidget {
  const FuelScope({super.key, required this.fuel, required super.child});
  final String fuel;
  static String of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<FuelScope>()?.fuel ?? '';
  @override
  bool updateShouldNotify(FuelScope oldWidget) => oldWidget.fuel != fuel;
}

/// Rebuilds what shows words when the language changes.
class LangScope extends InheritedNotifier<Lang> {
  LangScope({super.key, required super.child}) : super(notifier: Lang.i);
  static Lang of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LangScope>()?.notifier ?? Lang.i;
}

class Text extends StatelessWidget {
  const Text(this.data,
      {super.key,
      this.mr = '',
      this.style,
      this.strutStyle,
      this.textAlign,
      this.textDirection,
      this.locale,
      this.softWrap,
      this.overflow,
      this.textScaler,
      this.maxLines,
      this.semanticsLabel,
      this.textWidthBasis,
      this.textHeightBehavior,
      this.selectionColor});
  final String data, mr;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) {
    final l = LangScope.of(context), f = FuelScope.of(context);
    final s0 = mr.isNotEmpty ? l.pair(data, mr) : l.tr(data), s = f.isEmpty ? s0 : fuelText(s0, f);
    // (UI V3) the name of a page in its bar: on two lines rather than cut (a bar says "one line, no wrap" to its title)
    final bar = style == null && maxLines == null && overflow == null && softWrap == null && !DefaultTextStyle.of(context).softWrap && s.length > 14;
    if (bar) {
      return m.Text(s, softWrap: true, maxLines: 2, overflow: TextOverflow.ellipsis, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15), style: DefaultTextStyle.of(context).style.copyWith(fontSize: 17, height: 1.2));
    }
    return m.Text(s,
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        selectionColor: selectionColor);
  }
}

/// The Marathi line under an English title: shown as before while no language is chosen; once one is, the title itself is in it.
/// (20-11-2026, his decision: "app language default english asel … english madhe marathi mix as ny disnar") the Marathi second
/// line under an English title is GONE – the app is English by itself; मराठी / हिंदी are chosen in My settings and then the title
/// itself is in that language. So this never draws anything now (kept so the many call sites need no change).
class MrLine extends StatelessWidget {
  const MrLine(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow});
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
