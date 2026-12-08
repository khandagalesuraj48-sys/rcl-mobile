/* (3.203.0 – his brief "Android Compatibility आणि Skeleton Loading", part 1) EDGE-TO-EDGE: the bars are transparent and no colour is given
 * to them (Window.setStatusBarColor / setNavigationBarColor are deprecated from Android 15); every sheet keeps its content clear of the
 * navigation bar (gesture line or three buttons) – showSheet. */
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/ui/sys_bars.dart';
import 'package:rcl_mobile/ui/widgets.dart' show showSheet;

void main() {
  test('the bars: transparent, the icons by what is under them, the three buttons\' own soft backing kept', () {
    expect(SysBars.start.statusBarColor, Colors.transparent);
    expect(SysBars.start.systemNavigationBarColor, Colors.transparent);
    expect(SysBars.start.systemNavigationBarDividerColor, Colors.transparent);
    expect(SysBars.start.systemNavigationBarContrastEnforced, isTrue);
    final dark = SysBars.on(darkTop: true, darkBottom: true), light = SysBars.on(darkTop: false, darkBottom: false);
    expect([dark.statusBarIconBrightness, dark.systemNavigationBarIconBrightness, dark.statusBarColor], [Brightness.light, Brightness.light, Colors.transparent]);
    expect([light.statusBarIconBrightness, light.systemNavigationBarIconBrightness, light.systemNavigationBarColor], [Brightness.dark, Brightness.dark, Colors.transparent]);
  });

  for (final (name, bottom) in const [('gesture line', 24.0), ('three buttons', 48.0), ('no bar (an older phone)', 0.0)]) {
    testWidgets('a sheet stays above the navigation bar – $name', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 844));
      await t.pumpWidget(MaterialApp(
        // (above the Navigator: the sheet's route reads the bars from here, as on a phone)
        builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(padding: EdgeInsets.only(top: 32, bottom: bottom), viewPadding: EdgeInsets.only(top: 32, bottom: bottom)), child: child!),
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(child: TextButton(onPressed: () => showSheet<void>(context: c, builder: (_) => const SizedBox(key: Key('sheet-body'), height: 120, width: double.infinity)), child: const Text('open'))),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final r = t.getRect(find.byKey(const Key('sheet-body')));
      expect(r.bottom, lessThanOrEqualTo(844 - bottom + 0.01), reason: 'the content ends above the bar');
      expect(r.bottom, greaterThan(844 - bottom - 2), reason: 'and sits right on it (the sheet itself is drawn to the edge)');
      await t.binding.setSurfaceSize(null);
    });
  }

  testWidgets('the system style a screen asks for is passed through (no colour, only the icons)', (t) async {
    await t.pumpWidget(AnnotatedRegion<SystemUiOverlayStyle>(value: SysBars.on(darkTop: true, darkBottom: false), child: const SizedBox()));
    expect(t.widget<AnnotatedRegion<SystemUiOverlayStyle>>(find.byType(AnnotatedRegion<SystemUiOverlayStyle>)).value.statusBarColor, Colors.transparent);
  });
}
