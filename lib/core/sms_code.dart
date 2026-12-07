/* (3.202.0 – his words of 07-12-2026: "user la otp thoda late yetoy … otp auto fetch banwaych aahe user la otp takaychi garaj lagu naye otp ala ki
 * lagech app auto fetch krel otp fill krel login krel") THE SIGN-IN CODE READ FROM ITS SMS BY ITSELF – Android only (SmsKit.kt, channel
 * "sl/sms"; Google Play services – no SMS permission, no other message ever read):
 *   * the SMS of today: when it comes Android asks "Allow LION to read this message?" – one tap, the code is in the boxes and he is signed
 *     in (SMS User Consent);
 *   * an SMS that carries THIS app's hash (the Portal says `auto: 'hash'` – only with MSG91_HASH_VAR and a DLT template that has it): no tap
 *     at all (SMS Retriever).
 * Each waits for ONE SMS for at most 5 minutes. Anything that fails leaves the boxes exactly as before – he types the code. */
import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

class SmsCode {
  SmsCode._() {
    _ch.setMethodCallHandler((c) async {
      if (c.method != 'code') return null;
      final code = '${(c.arguments as Map?)?['code'] ?? ''}';
      if (RegExp(r'^\d{6}$').hasMatch(code)) _codes.add(code);
      return null;
    });
  }
  static final i = SmsCode._();
  static const _ch = MethodChannel('sl/sms');
  final _codes = StreamController<String>.broadcast();

  /// The six digits read from the SMS (one per SMS).
  Stream<String> get codes => _codes.stream;

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  String? _hash;

  /// This install's 11-letter hash – sent with "Send OTP" (the Portal puts it in the SMS only with a template that has it); '' = none.
  Future<String> hash() async {
    if (!_android) return '';
    if (_hash != null) return _hash!;
    try {
      final h = await _ch.invokeMethod<String>('hash') ?? '';
      return _hash = RegExp(r'^[A-Za-z0-9+/]{11}$').hasMatch(h) ? h : '';
    } catch (_) {
      return _hash = '';
    }
  }

  /// Waits for the next SMS (5 minutes): [byHash] – the Portal said the hash is in it (no tap); else Android asks "Allow". → true when
  /// it listens (the card then says the code fills in by itself).
  Future<bool> listen({required bool byHash}) async {
    if (!_android) return false;
    try {
      return await _ch.invokeMethod<bool>('listen', {'hash': byHash}) == true;
    } catch (_) {
      return false; // an older phone / no Google Play services: typed as before
    }
  }

  Future<void> stop() async {
    if (!_android) return;
    try {
      await _ch.invokeMethod<bool>('stop');
    } catch (_) {/* nothing listening */}
  }
}
