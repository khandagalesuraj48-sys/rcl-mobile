// (3.185.0) "what is new": told once when an update has come, kept as a list – core/whats_new.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart' show MemoryKeep;
import 'package:rcl_mobile/core/whats_new.dart';

void main() {
  test('the list: the newest first, every entry with its own number, a day and lines in both languages', () {
    expect(kNews, isNotEmpty);
    for (var i = 0; i < kNews.length; i++) {
      final n = kNews[i];
      if (i > 0) expect(n.id, lessThan(kNews[i - 1].id), reason: 'newest first');
      expect(RegExp(r'^\d{2}-\d{2}-\d{4}$').hasMatch(n.day), isTrue);
      expect(n.en, isNotEmpty);
      expect(n.mr.length, n.en.length, reason: 'every line in both languages');
    }
  });

  testWidgets('an update that has come is told ONCE – OK closes it; then never again until a newer entry', (t) async {
    final keep = MemoryKeep();
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold(body: SizedBox());
    })));
    // the tests of the whole app: nothing is shown, the entry is only noted
    await offerNews(ctx, MemoryKeep());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('news-pop')), findsNothing);
    // a phone: shown, the entry noted at once
    final shown = offerNews(ctx, keep, force: true);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('news-pop')), findsOneWidget);
    expect(find.textContaining(kNews.first.day), findsOneWidget);
    expect(find.text(kNews.first.en.first), findsOneWidget);
    expect(await keep.read(kNewsSeen), '${kNews.first.id}');
    await t.tap(find.byKey(const Key('news-ok')));
    await t.pumpAndSettle();
    await shown;
    expect(find.byKey(const Key('news-pop')), findsNothing);
    await offerNews(ctx, keep, force: true);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('news-pop')), findsNothing, reason: 'not twice');
    // an older entry was the last one shown: the newest comes
    await keep.write(kNewsSeen, '${kNews.first.id - 1}');
    final again = offerNews(ctx, keep, force: true);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('news-pop')), findsOneWidget);
    await t.tap(find.byKey(const Key('news-ok')));
    await t.pumpAndSettle();
    await again;
  });

  testWidgets('"Last update": the newest entry on top, every earlier one below', (t) async {
    await t.binding.setSurfaceSize(const Size(800, 27000)); // (the whole list at once – the list is longer with every update; 3.218.0: 12000; 3.234.0: 16000; 3.235.0: 20000; 3.236.0: 22000; 3.243.0: 25000; 3.244.0: 27000)
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(const MaterialApp(home: NewsScreen()));
    await t.pumpAndSettle();
    expect(find.textContaining('Last update · ${kNews.first.day}'), findsOneWidget);
    for (final n in kNews) {
      expect(find.byKey(Key('news-${n.id}')), findsOneWidget);
    }
    if (kNews.length > 1) expect(find.text('Earlier updates'), findsOneWidget);
  });
}
