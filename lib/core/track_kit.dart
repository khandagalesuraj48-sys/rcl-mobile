/* (3.271.0 – his words of 31-12-2026: "app chalu aso ki band aso, background madhe aso ki lock aso … location alich pahije") The door to the phone's OWN location service (Android – TrackKit.kt, channel "sl/track"):
 * started with the key HR gave for this duty (rcl-hr myTrack `key` → api/track.js), it takes and sends the places by itself – also with the app closed or the phone locked – and ends by itself at OUT.
 * No key (an HR server of before), an iPhone, a computer: not used – hr_track.dart as before. A fault never comes out of here. */
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'net.dart';

class TrackKit {
  TrackKit();
  static TrackKit kit = TrackKit();
  static const _ch = MethodChannel('sl/track');

  bool get there => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// false = the phone did not start it (the location not allowed, Android's own rule)
  Future<bool> start({required String key, required String url, required DateTime until, required int every}) async {
    try {
      return await _ch.invokeMethod<bool>('start', {
            'key': key, 'url': url, 'until': until.millisecondsSinceEpoch, 'every': every,
            'title': w3('Attendance is on', 'हजेरी सुरू आहे', 'हाज़िरी चालू है'),
            'text': w3('Your location is on until you mark OUT', 'OUT करेपर्यंत तुमचे location सुरू आहे', 'OUT करने तक आपका location चालू है'),
            'tapTitle': w3('Attendance: location stopped', 'हजेरी: location बंद झाले', 'हाज़िरी: location बंद हुआ'),
            'tapText': w3('Tap once – it starts again', 'एकदा दाबा – परत सुरू होईल', 'एक बार दबाएँ – फिर चालू होगा'),
          }).timeout(const Duration(seconds: 6)) ==
          true;
    } catch (_) {
      return false;
    }
  }

  /// [send]: what waits goes once more – with its own key (nothing of the sign-in is needed)
  Future<void> stop({bool send = true}) async {
    try {
      await _ch.invokeMethod('stop', {'send': send}).timeout(const Duration(seconds: 4));
    } catch (_) {/* not running */}
  }

  Future<bool> running() async {
    try {
      final r = await _ch.invokeMethod<Map>('status').timeout(const Duration(seconds: 4));
      return r?['on'] == true;
    } catch (_) {
      return false;
    }
  }
}
