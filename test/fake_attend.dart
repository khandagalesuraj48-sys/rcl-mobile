// (3.103.0) The phone's own part of HR attendance for the tests: its number, Developer Options, its counter since switch-on, where
// it is, its clock and its files (kept in memory).
import 'dart:typed_data';

import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/attend_send.dart';

class FakeAttendKit extends AttendKit {
  /// (3.255.0) a new phone: nothing of an earlier test is being sent or waits
  FakeAttendKit() {
    AttendSender.going.clear();
    AttendSync.i = AttendSync();
  }

  bool dev = false, mocked = false;
  double lat = 18.52, lng = 73.8567, acc = 12;
  int? counter = 5000000;
  int clock = DateTime.utc(2026, 10, 14, 5).millisecondsSinceEpoch; // 10:30 in India
  String phone = 'and-test-phone-1';
  /// (27-11-2026, rcl-hr step 22) the phone's DRM number (SHA-256 hex) – '' = none, as an app of before
  String hw = '';
  final files = <String, Object>{};

  @override
  Future<Map<String, String>> info() async => {'id': phone, 'model': 'Test Phone', 'os': 'Android 15', if (hw.isNotEmpty) 'hw': hw};
  @override
  Future<bool> devOptions() async => dev;
  /// (3.136.0) the phone's Play Integrity token it gives ('' = none) and what it was asked: [project, hash]
  String proof = 'play-proof-token';
  final proofAsked = <List<Object>>[];
  @override
  Future<String> integrity(int project, String hash) async {
    proofAsked.add([project, hash]);
    return proof;
  }

  /// (3.117.0) the phone's location switched on / off; how often the app asked to switch it on
  bool gps = true;
  int gpsAsked = 0;
  @override
  Future<bool> gpsOn() async => gps;
  @override
  Future<bool> gpsTurnOn() async {
    gpsAsked++;
    gps = true;
    return true;
  }
  @override
  Future<int?> elapsed() async => counter;
  /// (3.171.0 patch 1) each reading of the phone: the "exact to … m" asked for (0 – the first reading it gives)
  final wants = <double>[];
  @override
  Future<AttendFix> where({double want = 0}) async {
    wants.add(want);
    return AttendFix(lat, lng, acc, mocked: mocked);
  }
  @override
  int now() => clock;
  @override
  Future<String?> readText(String name) async => files[name] is String ? files[name] as String : null;
  @override
  Future<void> writeText(String name, String v) async {
    files[name] = v;
  }
  @override
  Future<Uint8List?> readBytes(String name) async => files[name] is Uint8List ? files[name] as Uint8List : null;
  @override
  Future<void> writeBytes(String name, Uint8List b) async {
    files[name] = b;
  }
  @override
  Future<void> delete(String name) async {
    files.remove(name);
  }
  @override
  Future<List<String>> names() async => files.keys.toList();
}
