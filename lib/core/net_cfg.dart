/* (06-12-2026 – his decisions after the network analysis: "samanya Employee kiva Manager la Server Slow, Response Time, Milliseconds,
 * Portal Error … disu naye"; "Diagnostics fkt Super Admin ani vishesh Technical Permission asalelya adhikrut Testers na"; "Configuration
 * Portal madhun niyantrit … surakshit Default Values ani yogya maryada"; "prathama Testers") THE APP'S NETWORK SETTINGS – from the
 * Portal (its step 25): the sign-in's `options.net` (before anybody signs in – no person in it) and `me.net` (+ `diag` for him), kept on
 * the phone for the next opening. Every number has the Portal's default and is kept within the same limits here again.
 *   rollout 'off'     – the app exactly as before (the network chip, its lines, the requests as they were) – also when nothing is known;
 *           'testers' – the new behaviour only for the Portal's testers; 'all' – for everybody.
 *   [on]   the new behaviour on THIS phone now; [tech] the network chip and its sheet shown (old behaviour, or he may see diagnostics). */
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'api.dart' show Keep;

class NetCfg extends ChangeNotifier {
  NetCfg();
  static NetCfg i = NetCfg();
  static const kKeep = 'net_cfg';

  // key: [default, lowest, highest] – the Portal's lib/netcfg.js
  static const lim = <String, List<int>>{
    'offline_hold_s': [5, 2, 30],
    'offline_check_s': [5, 3, 30],
    'retries': [2, 0, 4],
    'backoff_ms': [700, 200, 5000],
    'connect_s': [10, 3, 30],
    'timeout_s': [40, 15, 120],
    'fresh_after_s': [30, 5, 600],
    'slow_ms': [1500, 300, 10000],
    'slow_ms_mech': [2500, 300, 10000],
    'probe_s': [60, 0, 600],
    'log_max': [200, 50, 500],
  };

  String rollout = 'off';
  bool tester = false, diagMe = false;
  final Map<String, int> _n = {for (final e in lim.entries) e.key: e.value[0]};
  Keep? keep;

  int n(String k) => _n[k] ?? lim[k]![0];
  int get offlineHoldS => n('offline_hold_s');
  int get offlineCheckS => n('offline_check_s');
  int get retries => n('retries');
  int get backoffMs => n('backoff_ms');
  int get connectS => n('connect_s');
  int get timeoutS => n('timeout_s');
  int get freshAfterS => n('fresh_after_s');
  int get slowMs => n('slow_ms');
  int get slowMsMech => n('slow_ms_mech');
  int get probeS => n('probe_s');
  int get logMax => n('log_max');

  /// The new behaviour on this phone (for him: everybody, or he is a tester while it is for testers). Who sees the diagnostics (a Super
  /// Admin, a person named) has it with the testers too – he checks it with them without being made a tester (which would open the
  /// beta copies of the modules for him).
  bool get on => rollout == 'all' || (rollout == 'testers' && (tester || diagMe));

  /// The network chip, its sheet and its technical lines: as before when the new behaviour is off; with it on only for the Super Admins
  /// and the people the Super Admin named (`me.net.diag`).
  bool get tech => !on || diagMe;

  static int _clamp(String k, Object? v) {
    final l = lim[k]!, x = v is num ? v : num.tryParse('${v ?? ''}');
    if (x == null || !x.isFinite) return l[0];
    final r = x.round();
    return r < l[1] ? l[1] : (r > l[2] ? l[2] : r);
  }

  /// The Portal's numbers (options.net / me.net); a Portal of before (null) changes nothing.
  void take(Object? net, {bool? tester, bool? diag}) {
    var changed = false;
    if (net is Map) {
      final r = '${net['rollout'] ?? ''}';
      if (const ['off', 'testers', 'all'].contains(r) && r != rollout) {
        rollout = r;
        changed = true;
      }
      for (final k in lim.keys) {
        if (!net.containsKey(k)) continue;
        final v = _clamp(k, net[k]);
        if (_n[k] != v) {
          _n[k] = v;
          changed = true;
        }
      }
      if (net.containsKey('diag')) diag ??= net['diag'] == true;
    }
    if (tester != null && tester != this.tester) {
      this.tester = tester;
      changed = true;
    }
    if (diag != null && diag != diagMe) {
      diagMe = diag;
      changed = true;
    }
    if (changed) {
      notifyListeners();
      _save();
    }
  }

  /// The Portal's `me` (signed in): his own numbers, whether he is a tester and whether he may see the diagnostics.
  void fromMe(Map<String, dynamic> me) {
    final u = me['user'] is Map ? me['user'] as Map : const {};
    final net = me['net'];
    take(net, tester: u['tester'] == true, diag: net is Map ? net['diag'] == true : (u['super'] == true));
  }

  /// Signed out: nothing of him stays (the numbers do – they are nobody's).
  void forgetPerson() => take(null, tester: false, diag: false);

  Map<String, Object?> toJson() => {'rollout': rollout, 'tester': tester, 'diag': diagMe, ..._n};

  Future<void> _save() async {
    try {
      await keep?.write(kKeep, jsonEncode(toJson()));
    } catch (_) {/* best effort */}
  }

  /// At the opening, before the first request: what the Portal said last time.
  Future<void> load() async {
    try {
      final s = await keep?.read(kKeep);
      if (s == null || s.isEmpty) return;
      final j = jsonDecode(s);
      if (j is Map) take(j, tester: j['tester'] == true, diag: j['diag'] == true);
    } catch (_) {/* nothing kept */}
  }

  @visibleForTesting
  void reset() {
    rollout = 'off';
    tester = false;
    diagMe = false;
    for (final e in lim.entries) {
      _n[e.key] = e.value[0];
    }
    notifyListeners();
  }
}
