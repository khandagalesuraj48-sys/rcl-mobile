// (05-12-2026) a mobile number box takes 10 digits – the 11th typed is not taken; +91 / 0 pasted in front keeps the 10 digits.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/ui/mobile_ten.dart';

TextEditingValue _v(String t) => TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
String _f(MobileTen m, String from, String to) => m.formatEditUpdate(_v(from), _v(to)).text;

void main() {
  test('a mobile number box: 10 digits, the 11th typed is not taken', () {
    const m = MobileTen();
    expect(_f(m, '987654321', '9876543210'), '9876543210');
    expect(_f(m, '9876543210', '98765432101'), '9876543210', reason: 'the 11th digit is not taken');
    expect(_f(m, '9876543210', '98765432109'), '9876543210');
    expect(_f(m, '98765', '98765a'), '98765', reason: 'only digits');
    expect(_f(m, '', '+91 98765 43210'), '9876543210', reason: 'pasted with +91: its 10 digits');
    expect(_f(m, '', '09876543210'), '9876543210', reason: 'pasted with a 0 in front');
    expect(_f(m, '', '919876543210'), '9876543210');
    expect(_f(m, '', '1234567890123'), '1234567890', reason: 'something longer pasted: its first 10 digits');
    expect(_f(m, '0987654321', '09876543210'), '9876543210', reason: 'a 0 typed in front: the 10 digits after it');
  });

  test('an e-mail or mobile box: a number has 10 digits, an e-mail is as typed', () {
    const m = MobileTen(mixed: true);
    expect(_f(m, '9876543210', '98765432101'), '9876543210');
    expect(_f(m, '', '98765 43210'), '9876543210');
    expect(_f(m, 'sujit', 'sujit@'), 'sujit@');
    expect(_f(m, '', 'name.12345678901@rcl.test'), 'name.12345678901@rcl.test', reason: 'an e-mail is never cut');
    expect(_f(m, '12345678901@rc', '12345678901@rcl'), '12345678901@rcl');
  });
}
