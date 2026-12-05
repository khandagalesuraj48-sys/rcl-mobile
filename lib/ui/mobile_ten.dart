/* (05-12-2026, his words: "mobile number 10 digit asto 11 digit or jast digit takta yeu naye he pn bgh app and web") A MOBILE NUMBER BOX
 * TAKES 10 DIGITS: only digits; the 11th digit typed is not taken. A number pasted or filled with +91 (or a 0) in front keeps its own
 * 10 digits. [mixed]: a box of an e-mail OR a mobile number – it counts only while what is in it is a number (a letter or an @ = an
 * e-mail, as typed). The same rule as the web's sign-in (rcl-portal public/index.html `mobCap`). Nothing else of the box changes. */
import 'package:flutter/services.dart';

class MobileTen extends TextInputFormatter {
  const MobileTen({this.mixed = false});

  /// A box of an e-mail or a mobile number (the sign-in's "Email or mobile number").
  final bool mixed;

  static final _notNumber = RegExp(r'[^\d\s+\-().]');

  /// The digits of [v] with a +91 / 0 in front taken off; null = more than 10 digits even then.
  static String? ten(String v) {
    var d = v.replaceAll(RegExp(r'\D'), '');
    if (d.length == 12 && RegExp(r'^91[6-9]').hasMatch(d)) {
      d = d.substring(2);
    } else if (d.length == 11 && RegExp(r'^0[6-9]').hasMatch(d)) {
      d = d.substring(1);
    }
    return d.length > 10 ? null : d;
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (mixed && _notNumber.hasMatch(newValue.text)) return newValue; // an e-mail – as typed
    final t = ten(newValue.text);
    if (t == null) {
      // more than 10 digits: a digit typed is not taken (the box keeps what it had); something longer pasted: its first 10 digits
      final keep = ten(oldValue.text), typed = newValue.text.length - oldValue.text.length <= 1;
      if (typed && keep != null && !(mixed && _notNumber.hasMatch(oldValue.text))) return TextEditingValue(text: keep, selection: TextSelection.collapsed(offset: keep.length));
      final d = newValue.text.replaceAll(RegExp(r'\D'), '').substring(0, 10);
      return TextEditingValue(text: d, selection: TextSelection.collapsed(offset: d.length));
    }
    if (t == newValue.text) return newValue;
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}
