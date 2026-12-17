/* WHAT THE HR PAGES READ, KEPT ON THE PHONE (3.154.0, asked 21-11-2026: "hr app madhe pn cache data banwayla hawa – new update ala
 * tr new lagech disel, update nasel tr cache data dakhwel, refresh kel ki new yeil … attendance tab nehmi server kadhun data ghetoy
 * … old data disu deu nko"). A page of "My HR" (Home, Attendance, Leave, My documents) shows AT ONCE what it read the last time –
 * no empty page, no turning ring every time a tab is touched – and asks the server in the same moment; the server's answer takes
 * its place as soon as it is there (always – what is kept never wins over the server), and is kept for the next time.
 *   – kept per person and site (the name of the file carries both): one person never sees another's;
 *   – only READS are kept (a month, the leave page, the papers' list, Home's parts). Nothing is ever SENT from here: a punch, a
 *     request, a paper go to the server as before;
 *   – today's own state (IN / OUT) is shown from what is kept only when it is of TODAY – never yesterday's as today's;
 *   – signed out: what is in memory is forgotten.
 * Files: the app's own private folder (AttendKit – the same place as the kept punches).
 * (3.187.0 – the security audit of 04-12-2026, M-02; his words: "encrypt sensitive HR files and strictly isolate all cached data by
 * user, company and site … HR read-cache expiry 30 days … never delete unsynced business data")
 *   – every kept answer is SEALED (core/hr_vault.dart: AES-256-GCM, the key in the phone's safe) and carries inside it WHOSE it is
 *     (person | company | site): one that is not exactly his is not shown, whatever its file is called;
 *   – 30 DAYS: an answer read from the server more than 30 days ago is not shown any more and is removed (sweep – once an opening);
 *   – SIGNED OUT: his kept answers are removed from the phone (forget). Only what was READ is here – a punch or places not sent yet
 *     are other files (attend.dart, hr_track.dart) and are never touched by this. */
import 'dart:convert';

import 'attend.dart' show AttendKit;
import 'hr_vault.dart';

class HrCache {
  HrCache._();
  static final Map<String, Map<String, dynamic>> _mem = {};

  /// (3.171.0 patch 4 – SNI picture 5) when each kept answer came from the server – "Saved 10:12 AM" on the page.
  static final Map<String, DateTime> _at = {};

  /// When what is kept for [key] was read from the server (null: not known – kept by an app of before).
  static DateTime? savedAt(String key) => now(key) == null ? null : _at[key];
  static String _who = '';
  static Object? _kit;

  /// The person and the site whose pages are open ("e-mail|site") – set by the HR pages' shell. Another one: memory is cleared.
  static set who(String v) {
    if (v == _who && identical(_kit, AttendKit.kit)) return;
    _who = v;
    _kit = AttendKit.kit;
    _mem.clear();
    _at.clear();
  }

  static String get who => _who;

  static String _tag(String v) => v.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');
  static String _file(String key) => 'hrc_${_tag('$_who|$key')}.json';

  /// (3.187.0) how long an answer read from the server is kept on the phone
  static const keepFor = Duration(days: 30);
  static bool _old(DateTime? at) => at != null && DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now()).difference(at) > keepFor;

  /// What is kept in memory for [key] – at once, no waiting (null: nothing).
  static Map<String, dynamic>? now(String key) => _who.isEmpty || !identical(_kit, AttendKit.kit) ? null : _mem[key];

  /// What is kept for [key]: memory, else the phone's file (null: nothing, or not readable).
  static Future<Map<String, dynamic>?> read(String key) async {
    final m = now(key);
    if (m != null || _who.isEmpty) return m;
    final who = _who;
    try {
      final f = _file(key), raw = await AttendKit.kit.readText(f);
      if (raw == null || raw.isEmpty || who != _who) return null;
      final t = await HrVault.openText(f, raw);
      if (t == null) return null; // (sealed and not to be opened now: nothing is shown)
      final j = jsonDecode(t);
      if (j is! Map) return null;
      if (_mem[key] != null) return _mem[key]; // (an answer of the server that came meanwhile stays)
      final m = j.cast<String, dynamic>();
      final at = DateTime.tryParse('${m.remove('_savedAt') ?? ''}'), whose = m.remove('_who');
      // (3.187.0) not exactly his (another person / company / site whose name makes the same file name): never shown
      if (whose != null && '$whose' != who) return null;
      if (_old(at)) {
        await AttendKit.kit.delete(f); // 30 days: gone
        return null;
      }
      if (at != null) _at[key] = at.toLocal();
      return _mem[key] = m;
    } catch (_) {
      return null;
    }
  }

  /// The server's answer for [key]: it is what is shown from now on, and what the next opening starts with.
  static void put(String key, Map<String, dynamic> answer) {
    if (_who.isEmpty) return;
    if (!identical(_kit, AttendKit.kit)) {
      _kit = AttendKit.kit;
      _mem.clear();
    }
    _mem[key] = answer;
    final at = DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now());
    _at[key] = at;
    final f = _file(key), who = _who;
    () async {
      try {
        final sealed = await HrVault.sealText(f, jsonEncode({...answer, '_savedAt': at.toUtc().toIso8601String(), '_who': who}));
        if (sealed != null) await AttendKit.kit.writeText(f, sealed); // (no key now: not kept on the phone – never kept plain)
      } catch (_) {/* not kept on the phone: memory still has it */}
    }();
  }

  /// (3.235.0 – his words: "salary show krtana load hote mg yete he salary khup fast yeyela haw"; his answer: asked ahead, in memory only) an
  /// answer kept in MEMORY ONLY – never written on the phone (his salary). Gone with another person / site, sign-out or the app closed.
  static void putMem(String key, Map<String, dynamic> answer) {
    if (_who.isEmpty) return;
    if (!identical(_kit, AttendKit.kit)) {
      _kit = AttendKit.kit;
      _mem.clear();
    }
    _mem[key] = answer;
    _at[key] = DateTime.fromMillisecondsSinceEpoch(AttendKit.kit.now());
  }

  /// Signed out: nothing stays in memory.
  static void clear() {
    _mem.clear();
    _at.clear();
    _who = '';
  }

  /// (3.187.0) SIGNED OUT: the answers kept on the phone for [email] are removed – every site and company of his. Only files of this
  /// cache ("hrc_…"): a punch or places not sent yet are never here.
  static Future<int> forget(String email) async {
    final e = email.trim();
    if (e.isEmpty) return 0;
    final pre = 'hrc_${_tag('$e|')}';
    var n = 0;
    try {
      for (final f in await AttendKit.kit.names()) {
        if (f.startsWith(pre) && f.endsWith('.json')) {
          await AttendKit.kit.delete(f);
          n++;
        }
      }
    } catch (_) {/* what could not be removed now goes with the 30 days */}
    return n;
  }

  /// (3.187.0) ONCE AN OPENING: every kept answer on this phone (whoever's) older than 30 days is removed; one of an app of before
  /// (plain) is sealed, or removed when it carries no day. Only "hrc_…" files.
  static bool _swept = false;
  static Future<int> sweep({bool again = false}) async {
    if (_swept && !again) return 0;
    _swept = true;
    var n = 0;
    try {
      if (!await HrVault.ready()) return 0; // (no key now: nothing is judged)
      for (final f in await AttendKit.kit.names()) {
        if (!f.startsWith('hrc_') || !f.endsWith('.json')) continue;
        final raw = await AttendKit.kit.readText(f);
        if (raw == null) continue;
        final t = await HrVault.openText(f, raw);
        DateTime? at;
        try {
          final j = t == null ? null : jsonDecode(t);
          at = j is Map ? DateTime.tryParse('${j['_savedAt'] ?? ''}') : null;
        } catch (_) {/* not readable: removed below */}
        if (t == null || at == null || _old(at) || !HrVault.sealedText(raw)) {
          // older than 30 days, no day, not to be opened – or plain: a plain one that is still good is kept sealed, never plain
          final good = t != null && at != null && !_old(at), sealed = good ? await HrVault.sealText(f, t) : null;
          if (sealed != null) {
            await AttendKit.kit.writeText(f, sealed);
          } else {
            await AttendKit.kit.delete(f);
            n++;
          }
        }
      }
    } catch (_) {/* the next opening tries again */}
    return n;
  }
}
