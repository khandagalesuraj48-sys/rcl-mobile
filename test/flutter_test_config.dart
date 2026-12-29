// (3.175.0) Runs before every test file of this folder. The screen tests written before Vehicle's Home in three (Fuel · Logbook ·
// Maintenance) walk the Home of before – still the Home of a person of one work only – so it is kept for them here;
// three_test.dart switches the three on again for itself.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:crypto/crypto.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/applock.dart';
import 'package:rcl_mobile/core/caps.dart';
import 'package:rcl_mobile/core/dictate.dart';
import 'package:rcl_mobile/screens/home.dart' show homeThree, vehicleSection;

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    Caps.on = Platform.environment['CAPS'] == '1'; // (3.270.0) every word's first letter capital: caps_test.dart switches it on for itself
    homeThree = false;
    // (3.178.0) speak to type by a recording is the server's switch: off for the tests of before (the phone's own listening – theirs);
    // its own test switches it on
    Dictate.force = false;
    Dictate.fake = null;
    vehicleSection.value = '';
    // (3.187.0) the app lock's PIN / password is Argon2id – worked out off the screen's thread, which never ends inside a widget
    // test's own clock: the screen tests take a quick stand-in; lock_secure_test.dart / lock_test.dart put the real one back
    AppLock.kdf = (salt, code) async => base64Url.encode(sha256.convert(utf8.encode('test|$salt|$code')).bytes);
  });
  await testMain();
}
