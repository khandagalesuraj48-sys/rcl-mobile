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

  /// (3.197.0) the phone's ringer – 0 silent, 1 vibrate, 2 normal – and the notification volume (null: not said)
  int? get ringer => (raw['ringer'] as num?)?.toInt();
  int? get notifVol => (raw['notif_vol'] as num?)?.toInt();

  /// (3.197.0) a channel that would be quiet or hidden: switched off (0) or below "default" (no sound, no banner) – null: not read
  bool? channelQuiet(String id) {
    final imp = (channel(id)?['importance'] as num?)?.toInt();
    return imp == null ? null : imp < 3;
  }

  /// (3.197.0 – "verify the correctness of the Sound verification status") the URGENT channel RINGS: the channel with sound and at least
  /// "default", the phone not on silent / vibrate, the notification volume above 0. True / false only when ALL of it was read; null:
  /// some part Android did not say – never shown as fine.
  bool? get rings {
    final c = channel('sl_urgent');
    if (c == null) return null;
    final imp = (c['importance'] as num?)?.toInt() ?? 0;
    if (imp < 3 || c['sound'] != true) return false;
    final r = ringer, v = notifVol;
    if (r != null && r != 2) return false;
    if (v != null && v <= 0) return false;
    return r == null || v == null ? null : true;
  }

  /// (3.197.0 – "verify the correctness of the Lock Screen verification status") an app can read only whether ITS channel is set to hide
  /// everything on the lock screen (-1 "secret") – never the phone's own "notifications on the lock screen". False: hidden (verified);
  /// null: not inspectable. Never true.
  bool? get lockShown {
    final l = (channel('sl_urgent')?['lock'] as num?)?.toInt(), a = (channel('sl_approvals')?['lock'] as num?)?.toInt();
    return l == -1 || a == -1 ? false : null;
  }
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

/// (3.197.0) the makers that stop apps in the background more than Android itself (the battery step is offered only on them)
bool batteryHard(String maker) {
  final m = maker.toLowerCase();
  return const ['xiaomi', 'redmi', 'poco', 'vivo', 'iqoo', 'oppo', 'realme', 'oneplus', 'samsung', 'huawei', 'honor', 'asus', 'tecno', 'infinix', 'itel', 'lava']
      .any(m.contains);
}

/// (3.197.0) the makers with an "auto start" page of their own (NoteKit.kt autostart) – the step is offered only on them
bool makerStart(String maker) {
  final m = maker.toLowerCase();
  return const ['xiaomi', 'redmi', 'poco', 'vivo', 'iqoo', 'oppo', 'realme', 'oneplus', 'huawei', 'honor', 'asus'].any(m.contains);
}

/// (3.197.0) the short way on the phone's own screens, as boxes to follow (the phone's menus are in its own words – shown as they are)
List<List<String>> makerPath(String maker, String step) {
  final m = maker.toLowerCase();
  if (step == 'battery') {
    if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) return [['App info', 'Battery saver', 'No restrictions']];
    if (m.contains('samsung')) return [['App info', 'Battery', 'Unrestricted']];
    if (m.contains('vivo') || m.contains('iqoo')) return [['App info', 'Battery', 'Allow background activity']];
    if (m.contains('oppo') || m.contains('realme') || m.contains('oneplus')) return [['App info', 'Battery usage', 'Allow background activity']];
    if (m.contains('huawei') || m.contains('honor')) return [['App info', 'Battery', 'App launch', 'Manage manually']];
    return [['App info', 'App battery usage', 'Unrestricted']];
  }
  if (step == 'maker') {
    if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) return [['Autostart', 'Sketchline Lion', 'ON']];
    if (m.contains('vivo') || m.contains('iqoo')) return [['Background startup', 'Sketchline Lion', 'ON']];
    if (m.contains('oppo') || m.contains('realme') || m.contains('oneplus')) return [['Auto launch', 'Sketchline Lion', 'ON']];
    if (m.contains('huawei') || m.contains('honor')) return [['App launch', 'Sketchline Lion', 'Manage manually: all ON']];
    return [['Auto-start', 'Sketchline Lion', 'ON']];
  }
  if (step == 'types') return [['Notifications', 'Urgent actions', 'Allow · Sound']];
  if (step == 'background') return [['App info', 'Battery', 'Allow background usage']];
  if (step == 'auto') return [['Play Store page', 'Menu (top right)', 'Enable auto update']];
  return const [];
}

/* (3.197.0 – his brief "SKETCHLINE LION – URGENT PRODUCTION IMPROVEMENTS" §1) THE SET-UP'S STEPS FOR THIS PHONE, in order – only what is
 * still to do: by what Android says NOW (verified) and what the person said or passed before (kept on the phone – never "verified"):
 *   perm        notifications allowed for the app (Android 13+: its own dialog) – required
 *   types       the urgent / approvals channels switched off or made quiet by the person – required
 *   background  Android "restricted" the app in the background (Android 9+) – required
 *   battery     the battery saver – offered only on the makers that stop apps hard, and once
 *   maker       the maker's own auto-start page – only where the phone has one, and once
 *   auto        Google Play's automatic updates – only when the app came from Google Play, until he says it is on
 *   test        a test notification to this phone – always last */
List<String> setupSteps(NoteHealth h, {bool play = false, Set<String> passed = const {}}) => [
      if (h.notifications == false) 'perm', // (read as OFF – a phone that does not say: not asked here)
      if (h.channelQuiet('sl_urgent') == true || h.channelQuiet('sl_approvals') == true) 'types',
      if (h.bgRestricted == true) 'background',
      if (batteryHard(h.maker) && h.batteryFree == false && !passed.contains('battery')) 'battery',
      if (makerStart(h.maker) && !passed.contains('maker')) 'maker',
      if (play && !passed.contains('auto')) 'auto',
      'test',
    ];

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
