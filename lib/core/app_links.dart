/* (3.223.0, his brief "AUTOMATIC APP LINK PERMISSION DETECTION", 15-12-2026) DO THE ERP'S LINKS OPEN IN THIS APP? – the "Scan with Mobile"
 * QR (https://oneclicksolution-erp.vercel.app/scan) opened by the phone's camera, Google Lens or any message. Read from Android
 * (android/…/AppLinkKit.kt, channel "sl/links"); nothing here switches a setting – the person does it on Android's "Open by default" page.
 *   Android 12+: isLinkHandlingAllowed + each host verified / selected / none (DomainVerificationManager) – enabled = allowed AND every
 *                host verified or selected
 *   before 12:   which app Android opens the link with now – this one (enabled), the chooser or another app (not enabled)
 *   not readable (an iPhone, a computer, a test, Android did not say): null – never asked then. */
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// What Android says now.
class AppLinkState {
  const AppLinkState(this.raw);
  final Map<String, dynamic> raw;

  static const unknown = AppLinkState({});

  /// true: the links open in the app · false: they do not · null: not readable – the app never asks then
  bool? get enabled => raw['enabled'] as bool?;

  /// Android 12+: "Open supported links" (null before 12)
  bool? get allowed => raw['allowed'] as bool?;

  /// Android 12+: host → verified · selected · none
  Map<String, String> get hosts => raw['hosts'] is Map ? (raw['hosts'] as Map).map((k, v) => MapEntry('$k', '$v')) : const {};

  /// 'dvm' (Android 12+) or 'resolve' (before 12) – '' not read
  String get how => '${raw['how'] ?? ''}';
  int get sdk => (raw['sdk'] as num?)?.toInt() ?? 0;

  /// What is still off – for the one line of help in the box.
  ///   'allow' – "Open supported links" is off (Android 12+)
  ///   'add'   – the link is neither verified nor added (Android 12+)
  ///   'old'   – before Android 12: "Open by default" → "Open in this app"
  String get missing {
    if (how == 'dvm') return allowed == false ? 'allow' : 'add';
    return 'old';
  }
}

/// How long "Not now" keeps the box away: a day (the app's rule for its other reminders – 3.197.0 – at most once a day).
const kAppLinkQuiet = Duration(hours: 24);
const kAppLinkLater = 'applink_later';

/// Should the box be shown now? Only when Android SAYS the links do not open in the app, and "Not now" was not pressed in the last day.
bool appLinkAsk(AppLinkState st, {required int laterAt, required DateTime now}) {
  if (st.enabled != false) return false;
  return now.millisecondsSinceEpoch - laterAt >= kAppLinkQuiet.inMilliseconds;
}

/// The native side (a test puts its own in [AppLinkKit.kit]).
class AppLinkKit {
  static AppLinkKit kit = AppLinkKit();
  static const _ch = MethodChannel('sl/links');

  Future<AppLinkState> state() async {
    if (!Platform.isAndroid) return AppLinkState.unknown;
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('state');
      return AppLinkState(m ?? const {});
    } catch (_) {
      return AppLinkState.unknown;
    }
  }

  /// Android's "Open by default" page of this app (or the app's page / Android's settings where a phone has not it).
  /// The page that opened: 'default' · 'app' · 'settings' · '' (none).
  Future<String> open() async {
    if (!Platform.isAndroid) return '';
    try {
      return await _ch.invokeMethod<String>('open') ?? '';
    } catch (_) {
      return '';
    }
  }
}
