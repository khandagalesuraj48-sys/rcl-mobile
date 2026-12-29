// (3.270.0, 29-12-2026 – his words: "2 work ek sath asel tr pratek weli word cha first letter cpitalch asel") every word's first letter capital – labels only, the app's own words only.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/caps.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/net.dart' show w3;

void main() {
  setUp(() => Caps.on = true);
  test('a label of two to five words; never a sentence, one word, a unit, an address', () {
    expect(w3('Good afternoon', '', ''), 'Good Afternoon');
    expect(Lang.i.pair('Happy birthday,', 'x'), 'Happy Birthday,');
    expect(Caps.of('Due today'), 'Due Today');
    expect(Caps.of('Apply for leave'), 'Apply For Leave');
    expect(Caps.of('12 km left'), '12 km Left');
    expect(Caps.of("He can't come"), "He Can't Come");
    for (final s in ['Pending', 'day', 'The month is closed.', 'Write what is still to be done', 'someone@rcl.test is new', 'https://a.b c', 'IN 09:22']) {
      expect(Caps.of(s), s);
    }
  });
  test('what a person typed is never changed; a known word of the app is', () async {
    await Caps.learn(read: (p) => File(p).readAsString());
    expect(Lang.i.tr('father is in hospital'), 'father is in hospital');
    expect(Lang.i.tr('Add a line'), 'Add A Line');
    await Lang.i.set('mr', read: (p) => File(p).readAsString());
    expect(Lang.i.pair('Good afternoon', 'नमस्कार'), 'नमस्कार');
    await Lang.i.set('en');
  });
}
