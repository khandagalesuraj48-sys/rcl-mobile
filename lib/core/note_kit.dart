/* (3.196.0, his brief "SKETCHLINE LION – FINAL PRODUCTION UPGRADE" §4, §5, §12) WHAT ANDROID LETS THE APP READ about its notifications,
 * and Android's own settings pages (android/…/NoteKit.kt, channel "sl/notes"). Nothing here switches a setting on or off – Android
 * decides; the person decides. Every value is either VERIFIED (read from Android now) or NOT INSPECTABLE (Android does not let an app
 * read it – said plainly as such, never shown as fine).
 *   · the channels of the one engine (the Portal's step 24): six, by importance – made at the start (Notes.channels)
 *   · where the app came from: Google Play / a file (APK) / another store / not known – guidance only, never a security check */
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// The six channels of the one engine (the Portal's lib/notify.js PRI) – id, name, what it carries.
const kNoteChannels = <(String, String, String)>[
  ('sl_urgent', 'Urgent actions', 'Work that cannot wait – approvals waiting too long, urgent tasks'),
  ('sl_approvals', 'Important approvals', 'Approvals and verifications that wait for you'),
  ('sl_tasks', 'Assigned tasks', 'Work given to you – a vehicle, papers, policies to accept'),
  ('sl_reminders', 'Pending reminders', 'Reminders of what still waits'),
  ('sl_general', 'General updates', 'What happened to your requests and entries'),
  ('sl_announce', 'Announcements', 'News for everybody of your company or site'),
];

/// What the phone says of the app's notifications now. Null fields: Android did not say (an old Android, a computer, a test).
class NoteHealth {
  NoteHealth(this.raw);
  final Map<String, dynamic> raw;
  bool? get notifications => raw['notifications'] as bool?;
  bool? get batteryFree => raw['battery_free'] as bool?;
  bool? get bgRestricted => raw['bg_restricted'] as bool?;
  int? get dnd => (raw['dnd'] as num?)?.toInt();
  String get maker => '${raw['maker'] ?? ''}';
  String get model => '${raw['model'] ?? ''}';
  String get installer => '${raw['installer'] ?? ''}';
  String get package => '${raw['package'] ?? ''}';
  int get sdk => (raw['sdk'] as num?)?.toInt() ?? 0;

  /// a channel: its importance (0 = switched off by the person; 4 = high), sound, vibration, lock-screen visibility – null: not made yet
  Map<String, dynamic>? channel(String id) {
    final c = raw['channels'];
    return c is Map && c[id] is Map ? (c[id] as Map).cast<String, dynamic>() : null;
  }

  /// The channels the person switched OFF (importance 0) – their notifications never show.
  List<String> get channelsOff => [for (final c in kNoteChannels) if ((channel(c.$1)?['importance'] as num?)?.toInt() == 0) c.$1];

  /// Where the app came from (Android's installer of this package).
  String get source => installSource(installer, package);

  /// Sent to the Portal with the phone (the admin's view) – plain values only.
  Map<String, dynamic> get forServer => {
        'notifications': notifications,
        'battery_free': batteryFree,
        'bg_restricted': bgRestricted,
        'dnd': dnd,
        'channels_off': channelsOff.length,
        'maker': maker.length > 30 ? maker.substring(0, 30) : maker,
        'sdk': sdk,
      };
}

/// Google Play / an APK / another store / not known – from the installer's package name and this app's own package.
String installSource(String installer, String package) {
  const play = {'com.android.vending', 'com.google.android.feedback'};
  const files = {'com.google.android.packageinstaller', 'com.android.packageinstaller', 'com.samsung.android.packageinstaller', 'com.miui.packageinstaller', 'com.android.shell'};
  if (play.contains(installer)) return 'play';
  if (package == 'in.rachana.rcl.rcl_mobile') return 'apk'; // the app given by its file (its own package – never on Google Play)
  if (installer.isEmpty || files.contains(installer) || installer.startsWith('com.google.android.apps.nbu.files') || installer.contains('fileexplorer') || installer.contains('filemanager')) {
    return installer.isEmpty ? 'unknown' : 'apk';
  }
  return 'other';
}

/// The native side (a test puts its own in [NoteKit.kit]).
class NoteKit {
  static NoteKit kit = NoteKit();
  static const _ch = MethodChannel('sl/notes');

  Future<NoteHealth> health() async {
    if (!Platform.isAndroid) return NoteHealth(const {});
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('health');
      return NoteHealth(m ?? const {});
    } catch (_) {
      return NoteHealth(const {});
    }
  }

  /// One of Android's settings pages: notifications · channel:<id> · battery · dnd · autostart · app. True: it opened.
  Future<bool> open(String what) async {
    if (!Platform.isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('open', {'what': what}) ?? false;
    } catch (_) {
      return false;
    }
  }
}

/// The maker's own words for keeping notifications coming (shown in the set-up and the Health Centre's "Troubleshoot").
/// Only what the person can do himself – nothing here is checked by the app (Android does not let it).
(String, String) makerHelp(String maker) {
  final m = maker.toLowerCase();
  if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) {
    return ('Xiaomi / Redmi / POCO: Settings → Apps → Manage apps → Sketchline Lion → Autostart ON; Battery saver → No restrictions; Notifications → Lock screen notifications → Show.',
        'Xiaomi / Redmi / POCO: Settings → Apps → Manage apps → Sketchline Lion → Autostart ON; Battery saver → No restrictions; Notifications → Lock screen → Show.');
  }
  if (m.contains('samsung')) {
    return ('Samsung: Settings → Battery → Background usage limits → Never sleeping apps → add Sketchline Lion; Apps → Sketchline Lion → Battery → Unrestricted.',
        'Samsung: Settings → Battery → Background usage limits → Never sleeping apps → Sketchline Lion जोडा; Apps → Sketchline Lion → Battery → Unrestricted.');
  }
  if (m.contains('vivo') || m.contains('iqoo')) {
    return ('Vivo / iQOO: Settings → Battery → Background power consumption → Sketchline Lion → Allow; i Manager → App manager → Autostart → ON.',
        'Vivo / iQOO: Settings → Battery → Background power consumption → Sketchline Lion → Allow; i Manager → Autostart → ON.');
  }
  if (m.contains('oppo') || m.contains('realme') || m.contains('oneplus')) {
    return ('Oppo / Realme / OnePlus: Settings → Battery → Sketchline Lion → Allow background activity; Apps → Auto launch → ON.',
        'Oppo / Realme / OnePlus: Settings → Battery → Sketchline Lion → Allow background activity; Apps → Auto launch → ON.');
  }
  if (m.contains('motorola') || m.contains('moto')) {
    return ('Motorola: Settings → Apps → Sketchline Lion → Battery → Unrestricted.', 'Motorola: Settings → Apps → Sketchline Lion → Battery → Unrestricted.');
  }
  if (m.contains('huawei') || m.contains('honor')) {
    return ('Huawei / Honor: Settings → Battery → App launch → Sketchline Lion → Manage manually: all three ON.', 'Huawei / Honor: Settings → Battery → App launch → Sketchline Lion → Manually: तिन्ही ON.');
  }
  return ('Settings → Apps → Sketchline Lion → Battery → Unrestricted (or "Don\'t optimise"); Notifications → Allowed, on the lock screen too.',
      'Settings → Apps → Sketchline Lion → Battery → Unrestricted; Notifications → Allowed, lock screen वर पण.');
}
