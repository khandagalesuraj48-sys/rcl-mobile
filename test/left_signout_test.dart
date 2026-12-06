// (3.200.0 – his words of 06-12-2026: "employee la jewa releive kel jate or delet kela jato tewa app amdhun auto sign out hoyla pahije tyala app
// access rahilach nko") the Portal switched his sign-in off (relieved / deleted in HR): the app signs him out when it comes back to the front,
// and when it asks for a ticket. Still signed in: nothing changes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart' show ApiError;
import 'package:rcl_mobile/core/session.dart';

import 'fake_server.dart';
import 'screens_test.dart' show ready;

void main() {
  testWidgets('back to the front: still signed in – nothing; the Portal ended it – signed out, the sign-in screen', (t) async {
    final srv = FakeServer();
    final s = await ready(t, srv);
    expect(s.stage, Stage.ready);
    await t.runAsync(s.stillSignedIn);
    expect(s.stage, Stage.ready, reason: 'still his: nothing changes');
    srv.portalSignedIn = false; // HR relieved him – the Portal switched him off and ended his sign-ins
    await t.runAsync(s.stillSignedIn);
    expect(s.stage, Stage.ready, reason: 'asked at most once a minute');
    final s2 = await ready(t, srv..portalSignedIn = true);
    srv.portalSignedIn = false;
    await t.runAsync(s2.stillSignedIn);
    expect(s2.stage, Stage.signedOut, reason: 'signed out – the app is his no more');
    expect(s2.error, contains('sign-in has ended'));
  });

  testWidgets('a ticket refused because the sign-in is gone: signed out', (t) async {
    final srv = FakeServer();
    final s = await ready(t, srv);
    srv.portalSignedIn = false;
    Object? err;
    await t.runAsync(() async {
      try {
        await s.api.ticket('S1', 'hrme');
      } catch (e) {
        err = e;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    expect(err, isA<ApiError>());
    expect(s.stage, Stage.signedOut);
  });
}
