// (3.175.0) Runs before every test file of this folder. The screen tests written before Vehicle's Home in three (Fuel · Logbook ·
// Maintenance) walk the Home of before – still the Home of a person of one work only – so it is kept for them here;
// three_test.dart switches the three on again for itself.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/dictate.dart';
import 'package:rcl_mobile/screens/home.dart' show homeThree, vehicleSection;

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    homeThree = false;
    // (3.178.0) speak to type by a recording is the server's switch: off for the tests of before (the phone's own listening – theirs);
    // its own test switches it on
    Dictate.force = false;
    Dictate.fake = null;
    vehicleSection.value = '';
  });
  await testMain();
}
