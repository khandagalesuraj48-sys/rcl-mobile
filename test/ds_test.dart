// THE ERP DESIGN SYSTEM: the app's tokens are the web's numbers (erp-design.css, the block between DS-TOKENS-BEGIN / END).
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/ds.dart';

void main() {
  test('the spacing scale, corners and control heights are the web\'s', () {
    expect([DS.s1, DS.s2, DS.s3, DS.s4, DS.s5, DS.s6, DS.s8], [4, 8, 12, 16, 20, 24, 32]);
    expect([DS.rCard, DS.rCtl, DS.ctlPad], [14, 10, 14]);
    expect([DS.ctl(), DS.ctl(mouse: true), DS.ctlSm(), DS.ctlSm(mouse: true)], [44, 38, 40, 32]);
    expect([DS.fs, DS.fsSm, DS.fsH2, DS.fsH1(390), DS.fsH1(1440), DS.fsKpi(390), DS.fsKpi(1440)], [15, 13, 16, 20, 22, 22, 24]);
  });
  test('the page, a card and the gap follow the width: a phone, an unfolded phone / tablet, a computer', () {
    for (final w in [280.0, 360.0, 599.0]) { expect([DS.page(w), DS.card(w), DS.gap(w)], [14, 13, 10], reason: '$w'); }
    for (final w in [600.0, 768.0, 1000.0]) { expect([DS.page(w), DS.card(w), DS.gap(w)], [18, 15, 14], reason: '$w'); }
    for (final w in [1001.0, 1440.0, 2560.0]) { expect([DS.page(w), DS.card(w), DS.gap(w)], [22, 18, 14], reason: '$w'); }
  });
  test('a folded phone\'s cover never gets no column; wide screens get more', () {
    expect(DS.columns(280), 1);
    expect(DS.columns(390), 2);
    expect(DS.columns(820) >= 4, true);
    expect(DS.columns(200, min: 400), 1);
  });
}
