/* (3.178.0, his words of 30-11-2026: "suchna konalach nahi pn allow magaych, mgach allow krayclach lagel") THE APP MAY RUN IN THE
 * BACKGROUND: Android's own question "Let the app always run in the background?" (the battery's "no restrictions"). Without it many
 * phones close the app after some minutes and the vehicle's place stops coming. No screen of ours explains it – the phone's own
 * question is asked, and a vehicle is taken only when it was allowed. An iPhone, a computer, a phone that cannot be asked: allowed. */
import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

/// (a test) the answer instead of the phone's
Future<bool> Function()? bgAllowForTest;

/// Is the app let run in the background? [ask]: the phone's own question is shown when it is not.
Future<bool> bgAllowed({bool ask = true}) async {
  final t = bgAllowForTest;
  if (t != null) return t();
  try {
    if (!Platform.isAndroid) return true;
    var st = await Permission.ignoreBatteryOptimizations.status;
    if (st.isGranted || !ask) return st.isGranted;
    st = await Permission.ignoreBatteryOptimizations.request();
    return st.isGranted;
  } catch (_) {
    return true;      // it cannot be asked on this phone: never a reason to stop the work
  }
}
