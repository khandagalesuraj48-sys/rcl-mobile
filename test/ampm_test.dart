/* (3.209.0, 12-12-2026 – his words with a picture of the web's Log Book: "ya madhe am pn dakhaw time format asel tr am pm yeyla haway"; his
 * answers: the box as it is, the time chosen written under it as 09:30 AM; every time box of the ERP) the app's time boxes: the time under its
 * box as 12 hours – nothing while it is empty; the box keeps the width it was given (in an Expanded) or its own (a button by itself). */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/ui/widgets.dart';

void main() {
  test('ampm: 24 hours → 12 hours with AM / PM', () {
    expect(ampm('00:00'), '12:00 AM');
    expect(ampm('00:15'), '12:15 AM');
    expect(ampm('08:30'), '08:30 AM');
    expect(ampm('11:59'), '11:59 AM');
    expect(ampm('12:00'), '12:00 PM');
    expect(ampm('13:30'), '01:30 PM');
    expect(ampm('23:45'), '11:45 PM');
    expect(ampm('9:05'), '09:05 AM');
    expect(ampm('17:45:00'), '05:45 PM');
    expect(ampm(''), '');
    expect(ampm('–'), '');
    expect(ampm('25:00'), '');
  });

  Widget host(Widget w) => MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 360, child: w))));
  final box = Container(key: const Key('box'), height: 40, color: Colors.blue);

  testWidgets('a time: written under its box; the box keeps the width it was given', (t) async {
    await t.pumpWidget(host(Row(children: [Expanded(child: AmPm(box, '13:30')), const SizedBox(width: 8), Expanded(child: AmPm(Container(height: 40), ''))])));
    expect(find.text('01:30 PM'), findsOneWidget);
    expect(t.getSize(find.byKey(const Key('box'))).width, closeTo((360 - 8) / 2, 0.01));
    expect(t.getTopLeft(find.text('01:30 PM')).dy, greaterThanOrEqualTo(t.getBottomLeft(find.byKey(const Key('box'))).dy));
    expect(find.byKey(const Key('ampm')), findsOneWidget);      // the empty box: nothing under it
  });

  testWidgets('a button by itself keeps its own width', (t) async {
    await t.pumpWidget(host(Column(children: [AmPm(OutlinedButton(key: const Key('b'), onPressed: () {}, child: const Text('06:00')), '06:00', fill: false)])));
    expect(find.text('06:00 AM'), findsOneWidget);
    expect(t.getSize(find.byKey(const Key('b'))).width, lessThan(200));
  });

  testWidgets('emptied: nothing under it any more', (t) async {
    var v = '20:10';
    late StateSetter set;
    await t.pumpWidget(host(StatefulBuilder(builder: (c, s) { set = s; return AmPm(box, v); })));
    expect(find.text('08:10 PM'), findsOneWidget);
    set(() => v = '');
    await t.pump();
    expect(find.byKey(const Key('ampm')), findsNothing);
    expect(find.byKey(const Key('box')), findsOneWidget);
  });
}
