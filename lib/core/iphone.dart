/* THE IPHONE APP (24-12-2026, his words when the Apple Developer account came: "ata sagle kahi banwayla chalu kr … aplela apple store warun
 * apli app return reject kahich zale nahi pahije"). What Apple's App Review asks that Google Play does not – in ONE place, so that the
 * Android app stays exactly as it is:
 *   – no word of another phone system or its shop on a screen (App Review 2.3.10): [phoneWords] turns the way through the phone's settings
 *     into the iPhone's; What's new leaves such lines out ([androidWords]); the update of the app by a file / Google Play is not offered;
 *   – before anything of a person goes to an outside AI service he is told WHICH one and says yes (5.1.2 – screens/consent_gate.dart lionMay);
 *   – nothing is sold and nobody is led to pay outside the App Store (3.1.1 / 3.1.3 – screens/module_home.dart PayScreen);
 *   – he can ask for his account to be deleted IN the app (5.1.1 v – screens/account_delete.dart).
 * A NEW screen that names Android, Google Play or an APK asks [onIphone] first (test/iphone_test.dart looks for such words). */
import 'dart:io' show Platform;

import 'package:flutter/services.dart' show PlatformException;

/// The app runs on an iPhone / iPad. A test puts its own here.
bool Function() onIphone = () => Platform.isIOS;

/// Words that name the other phone system or its shop – never on an iPhone's screen.
final androidWords = RegExp(r'Android|Google Play|Play Store|\bAPK\b', caseSensitive: false);

/// The way to the app's permissions, as THIS phone's own menus name it.
String phoneWords(String s) => onIphone() ? s.replaceAll('Settings › Apps › Sketchline › Permissions', 'Settings › Apps › Sketchline') : s;

/// An iPhone's "no" to the camera (image_picker, camera): said in words with the way to allow it – never the plugin's own error.
bool cameraRefused(Object e) => e is PlatformException && e.code.toLowerCase().contains('camera') && e.code.toLowerCase().contains('denied');
