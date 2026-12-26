/* (3.256.0 – his order of 26-12-2026, "Smart Attendance Reminder"; his approved pictures) THE PHONE'S OWN SIDE of the attendance reminder (android/…/RemindKit.kt, channel "sl/remind"): the plan given
 * to Android's alarm clock, what Android says of the settings it needs, Android's own page of each, a test now. Only Android; anywhere else nothing (the quiet notification of before).
 * What Android does not let an app read (the maker's "auto start") is said as such – never shown as fine. */
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import 'note_kit.dart' show batteryHard;

/// One setting the reminder needs. [ok]: true fine · false off · null not said by this Android.
class RemindNeed {
  const RemindNeed(this.key, this.en, this.mr, this.ok, this.goodEn, this.goodMr, this.badEn, this.badMr);
  final String key, en, mr, goodEn, goodMr, badEn, badMr;
  final bool? ok;
}

class RemindHealth {
  const RemindHealth(this.raw);
  final Map<String, dynamic> raw;
  bool? _b(String k) => raw[k] is bool ? raw[k] as bool : null;
  String get maker => '${raw['maker'] ?? ''}';

  /// the battery: stopped in the background by the person / Android – off; "optimised" (every app's normal) – off only on the makers that stop apps hard
  bool? get battery => _b('restricted') == true ? false : (batteryHard(maker) ? _b('battery') : (_b('battery') == null ? null : true));
  List<RemindNeed> get needs => [
        RemindNeed('notifications', 'Notifications', 'Notifications', _b('notifications'), 'Allowed', 'चालू आहेत', 'Switched off for this app', 'या app साठी बंद आहेत'),
        RemindNeed('sound', 'Sound and vibration', 'आवाज आणि vibration', _b('sound'), 'The reminder rings', 'आठवण वाजते', 'The reminder is silent', 'आठवण वाजत नाही'),
        RemindNeed('exact', 'Exact time', 'अचूक वेळ', _b('exact'), 'Alarms & reminders is allowed', 'Alarms & reminders चालू आहे', 'Alarms & reminders is off', 'Alarms & reminders बंद आहे'),
        RemindNeed('full', 'Show on locked screen', 'Lock screen वर दिसणे', _b('full'), 'Allowed', 'चालू आहे', 'It stays small on the locked phone', 'Lock असताना फक्त छोटी सूचना येते'),
        RemindNeed('over', 'Show over other apps', 'दुसऱ्या app वर दिसणे', _b('over'), 'Allowed', 'चालू आहे', 'No popup over another app', 'दुसऱ्या app वर popup येत नाही'),
        RemindNeed('battery', 'Battery saver', 'Battery saver', battery, 'It lets the app work', 'App ला थांबवत नाही', 'It may stop the app', 'App ला थांबवू शकतो'),
        RemindNeed('location', 'Location', 'Location', _b('location'), 'Allowed while using the app', 'App वापरताना चालू', 'Off – IN / OUT cannot be marked', 'बंद – IN / OUT लागणार नाही'),
      ];
  List<RemindNeed> get off => [for (final n in needs) if (n.ok == false) n];

  /// (3.257.0 – his test of 26-12-2026: "pop up nahi fkt notification yete ani sound yeto" – on his phone both settings of the popup were off, and the app had not asked for them by itself) what is off, in the
  /// order it is switched on: the popup first. The location is asked where IN / OUT is marked – not here.
  static const _order = ['notifications', 'sound', 'over', 'full', 'exact', 'battery'];
  List<RemindNeed> get steps => [for (final k in _order) for (final n in off) if (n.key == k) n];

  /// to HR's "Attendance alerts" page, with the phone (the Portal's health – plain yes / no only)
  Map<String, dynamic> get forServer => raw.isEmpty
      ? const {}
      : {'att': 1, 'att_sound': _b('sound'), 'att_exact': _b('exact'), 'att_full': _b('full'), 'att_over': _b('over'), 'att_batt': battery, 'att_loc': _b('location')};
}

class RemindKit {
  /// a test puts its own here
  static RemindKit kit = RemindKit();
  static const _ch = MethodChannel('sl/remind');

  /// is this a phone that makes the reminder itself?
  bool get there => Platform.isAndroid;

  /// the whole plan (JSON); '' = none – everything of it goes
  Future<bool> set(String plan) async => await _ask<bool>('set', {'plan': plan}) ?? false;
  Future<RemindHealth> health() async {
    if (!there) return const RemindHealth({});
    try {
      return RemindHealth(await _ch.invokeMapMethod<String, dynamic>('health') ?? const {});
    } catch (_) {
      return const RemindHealth({});
    }
  }

  /// Android's own page of one setting
  Future<bool> open(String what) async => await _ask<bool>('open', {'what': what}) ?? false;

  /// the reminder now, marked TEST, after [wait]
  Future<bool> test(Map<String, String> words, {Duration wait = Duration.zero}) async => await _ask<bool>('test', {...words, 'wait': '${wait.inMilliseconds}'}) ?? false;

  /// "Mark Attendance" was pressed: {kind, test} – once; null: nothing
  Future<Map<String, dynamic>?> opened() async {
    if (!there) return null;
    try {
      return await _ch.invokeMapMethod<String, dynamic>('opened');
    } catch (_) {
      return null;
    }
  }

  /// said while the app runs: something was pressed – ask [opened]
  void listen(void Function() pressed) {
    if (!there) return;
    _ch.setMethodCallHandler((c) async {
      if (c.method == 'open') pressed();
    });
  }

  Future<T?> _ask<T>(String m, Map<String, dynamic> a) async {
    if (!there) return null;
    try {
      return await _ch.invokeMethod<T>(m, a);
    } catch (_) {
      return null; // (no reminder, never more)
    }
  }
}
