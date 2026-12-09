/* (3.203.0 – his brief "Android Compatibility आणि Skeleton Loading") THE SKELETON itself (lib/ui/skeleton.dart): one shine a block that
 * moves; still when the phone asks for less motion and after 30 seconds; the bones of a dark screen dark; read by TalkBack as one
 * "Loading"; LoadSwap puts the data in the bones' place. */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/ui/skeleton.dart';

Widget _app(Widget child, {bool still = false, ThemeData? theme}) => MaterialApp(
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(size: const Size(390, 844), disableAnimations: still),
        child: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child)),
      ),
    );

Color _boneColor(WidgetTester t) {
  final box = t.widgetList<DecoratedBox>(find.descendant(of: find.byType(Bone), matching: find.byType(DecoratedBox))).first;
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  for (final (name, w) in <(String, Widget)>[
    ('list', Skeleton.list(rows: 4)),
    ('cards', Skeleton.cards()),
    ('table', Skeleton.table(cols: 5)),
    ('dashboard', Skeleton.dashboard()),
    ('profile', Skeleton.profile()),
    ('form', Skeleton.form()),
    ('detail', Skeleton.detail()),
    ('tiles', Skeleton.tiles()),
  ]) {
    testWidgets('the $name bones draw at a phone\'s width and at a computer\'s without an overflow', (t) async {
      for (final size in const [Size(280, 640), Size(390, 844), Size(1440, 900)]) {
        await t.binding.setSurfaceSize(size);
        await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: w))));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull, reason: '$name at ${size.width}');
        expect(find.byType(Bone), findsWidgets);
      }
      await t.binding.setSurfaceSize(null);
    });
  }

  testWidgets('one shine that moves; TalkBack reads one "Loading"', (t) async {
    final sem = t.ensureSemantics();
    await t.pumpWidget(_app(Skeleton.list(rows: 3)));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.hasRunningAnimations, isTrue, reason: 'the shine moves');
    expect(find.byType(ShaderMask), findsWidgets);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('less motion asked (Accessibility → Remove animations): still bones, no shine', (t) async {
    await t.pumpWidget(_app(Skeleton.list(rows: 3), still: true));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.hasRunningAnimations, isFalse);
    expect(find.byType(ShaderMask), findsNothing);
  });

  testWidgets('after 30 seconds the bones stand still by themselves (a request that never answers does not keep the phone busy)', (t) async {
    await t.pumpWidget(_app(Skeleton.cards(count: 2)));
    await t.pump(const Duration(seconds: 29));
    expect(t.hasRunningAnimations, isTrue);
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('a dark screen gets dark bones, a light one light bones', (t) async {
    await t.pumpWidget(_app(Skeleton.list(rows: 2), still: true));
    expect(_boneColor(t), SkelTone.light.base);
    await t.pumpWidget(_app(Skeleton.list(rows: 2), still: true, theme: ThemeData(brightness: Brightness.dark)));
    await t.pumpAndSettle();      // (MaterialApp moves from one theme to the other in 200 ms)
    expect(_boneColor(t), SkelTone.dark.base);
  });

  testWidgets('LoadSwap: the bones while there is nothing, then the data in their place', (t) async {
    var loading = true;
    late StateSetter set;
    await t.pumpWidget(_app(StatefulBuilder(builder: (_, s) {
      set = s;
      return LoadSwap(loading: loading, skeleton: Skeleton.list(rows: 2), child: const Text('The data', key: Key('data')));
    })));
    expect(find.byType(Skeleton), findsOneWidget);
    expect(find.byKey(const Key('data')), findsNothing);
    set(() => loading = false);
    await t.pump();      // (the fade starts on this frame)
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('data')), findsOneWidget);
    expect(find.byType(Skeleton), findsNothing);
  });
}
