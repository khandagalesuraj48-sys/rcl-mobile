/* (3.197.0 – his brief "SKETCHLINE LION – URGENT PRODUCTION IMPROVEMENTS" §1) the set-up's steps for a phone, and what may be called
 * "verified": only what Android lets an app read – never the phone's own lock-screen setting, the sound only with the ringer and the
 * volume read. The screens: screens_test.dart "(3.197.0) the set-up …". */
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/note_kit.dart';

NoteHealth phone({bool? notif = true, bool? battery = false, bool? bg = false, String maker = 'Google', int urgent = 4, int approvals = 4, int lock = 0, bool sound = true, int? ringer, int? vol}) =>
    NoteHealth({
      'notifications': notif, 'battery_free': battery, 'bg_restricted': bg, 'maker': maker, 'ringer': ringer, 'notif_vol': vol,
      'channels': {
        for (final c in kNoteChannels) c.$1: {'importance': c.$1 == 'sl_urgent' ? urgent : c.$1 == 'sl_approvals' ? approvals : 3, 'sound': sound, 'vibrate': true, 'lock': c.$1 == 'sl_urgent' ? lock : 0},
      },
    });

void main() {
  test('only what this phone still needs, in order; the test always last', () {
    expect(setupSteps(phone()), ['test'], reason: 'a Pixel with everything allowed: nothing to set');
    expect(setupSteps(phone(notif: false)), ['perm', 'test']);
    expect(setupSteps(phone(notif: null)), ['test'], reason: 'a phone that does not say: not asked (never guessed)');
    expect(setupSteps(phone(urgent: 0)), ['types', 'test'], reason: 'he switched Urgent off');
    expect(setupSteps(phone(approvals: 2)), ['types', 'test'], reason: 'Approvals made silent');
    expect(setupSteps(phone(bg: true)), ['background', 'test']);
    expect(setupSteps(phone(maker: 'Google', battery: false)), ['test'], reason: 'the battery step only on the makers that stop apps');
    expect(setupSteps(phone(maker: 'Xiaomi', battery: false)), ['battery', 'maker', 'test']);
    expect(setupSteps(phone(maker: 'samsung', battery: false)), ['battery', 'test'], reason: 'Samsung has no auto-start page of its own');
    expect(setupSteps(phone(maker: 'Xiaomi', battery: true)), ['maker', 'test']);
    expect(setupSteps(phone(maker: 'vivo', battery: false), passed: {'battery', 'maker'}), ['test'], reason: 'passed before: not asked again');
    expect(setupSteps(phone(), play: true), ['auto', 'test']);
    expect(setupSteps(phone(), play: true, passed: {'auto'}), ['test'], reason: 'he said it is on');
    expect(setupSteps(phone(notif: false, bg: true, maker: 'OPPO', battery: false), play: true), ['perm', 'background', 'battery', 'maker', 'auto', 'test']);
  });

  test('the lock screen is never "verified": only hidden by the channel can be read', () {
    expect(phone().lockShown, isNull, reason: 'the phone\'s own lock-screen setting is not readable');
    expect(phone(lock: -1).lockShown, false, reason: 'the channel hides everything there');
  });

  test('the sound is "verified" only with the channel, the ringer and the volume read', () {
    expect(phone().rings, isNull, reason: 'the ringer was not read');
    expect(phone(ringer: 2, vol: 4).rings, true);
    expect(phone(ringer: 0, vol: 4).rings, false, reason: 'silent');
    expect(phone(ringer: 1, vol: 4).rings, false, reason: 'vibrate');
    expect(phone(ringer: 2, vol: 0).rings, false, reason: 'volume 0');
    expect(phone(ringer: 2, vol: 4, urgent: 2).rings, false, reason: 'the Urgent type made silent');
    expect(phone(ringer: 2, vol: 4, sound: false).rings, false, reason: 'no sound on the channel');
    expect(NoteHealth(const {}).rings, isNull);
  });

  test('the visual steps name the phone\'s own menus; nothing for a step that has none', () {
    expect(makerPath('Xiaomi', 'maker').first, ['Autostart', 'Sketchline Lion', 'ON']);
    expect(makerPath('samsung', 'battery').first, ['App info', 'Battery', 'Unrestricted']);
    expect(makerPath('Google', 'battery').first.last, 'Unrestricted');
    expect(makerPath('Google', 'perm'), isEmpty);
    expect(makerPath('Google', 'test'), isEmpty);
  });
}
