/* MY TEAM – THE WHOLE CHAIN (27-12-2026 – his Final Plan and the 16 pictures: "Existing My Team मध्येच सर्व Features तयार कर. App आणि Web दोन्ही पूर्ण कर"): what its pages share without a screen –
 * the words in three languages (tv_words.dart – the web's own), the days, the amounts, the groups, what the list is narrowed to. Nothing is counted here: every number is rcl-hr's (lib/act_tv.js). */
import 'package:flutter/material.dart' show Color, IconData, Icons;

import 'caps.dart';
import 'lang.dart';
import 'tv_words.dart';

/// A word of these pages in the app's language: [en] is its English text; {0}, {1} … filled from [v].
String tv(String en, [List<Object?> v = const []]) {
  final hit = kTvWords[en];
  var s = hit == null
      ? en
      : Lang.i.code == 'mr'
          ? hit.$1
          : Lang.i.code == 'hi'
              ? hit.$2
              : en;
  for (var i = 0; i < v.length; i++) {
    s = s.replaceAll('{$i}', '${v[i] ?? ''}');
  }
  return Lang.i.turning ? s : Caps.of(s);
}

num tvN(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
int tvI(Object? v) => tvN(v).round();
Map tvM(Object? v) => v is Map ? v : const {};
List<Map> tvL(Object? v) => v is List ? v.whereType<Map>().toList() : const [];
String tvS(Object? v) => v == null ? '' : '$v';

/// 1,234,567 → 12,34,567
String tvGroup(num n) {
  final neg = n < 0, s = n.abs().round().toString();
  if (s.length <= 3) return '${neg ? '-' : ''}$s';
  var head = s.substring(0, s.length - 3);
  final tail = s.substring(s.length - 3), parts = <String>[];
  while (head.length > 2) {
    parts.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) parts.insert(0, head);
  return '${neg ? '-' : ''}${parts.join(',')},$tail';
}

String tvInr(Object? v) => '₹ ${tvGroup(tvN(v))}';

/// a count of days: 21 or 21.5
String tvNum(Object? v) {
  final n = (tvN(v) * 10).round() / 10;
  return n == n.roundToDouble() ? tvGroup(n) : '${tvGroup(n.truncate())}.${((n.abs() * 10).round() % 10)}';
}

String tvLakh(num n) => tvNum(n / 100000);

/// minutes → "10 h 24"
String tvHrs(Object? min) {
  final m = tvI(min);
  if (m < 60) return tv('{0} min', [m]);
  final r = m % 60;
  return r == 0 ? tv('{0} h', [tvGroup(m ~/ 60)]) : tv('{0} h {1}', [tvGroup(m ~/ 60), '$r'.padLeft(2, '0')]);
}

String tvHrs0(Object? min) => tv('{0} h', [tvGroup((tvN(min) / 60).round())]);

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monF = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _wd = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

DateTime? tvDate(String d) => d.length < 10 ? null : DateTime.tryParse('${d.substring(0, 10)}T00:00:00Z');
int tvDayNo(String d) => d.length < 10 ? 0 : int.tryParse(d.substring(8, 10)) ?? 0;
int _mi(String m) => m.length < 7 ? 0 : (int.tryParse(m.substring(5, 7)) ?? 1) - 1;
String tvMonth(String m) => tv(_monF[_mi(m)]);
String tvMon(String m) => tv(_mon[_mi(m)]);
String tvDm(String d) => '${tvDayNo(d)} ${tvMon(d)}';
String tvWeek(String d) {
  final x = tvDate(d);
  return x == null ? '' : tv(_wd[x.weekday - 1]);
}

String tvWeek3(String d) {
  final x = tvDate(d);
  return x == null ? '' : tv(_wd[x.weekday - 1].substring(0, 3));
}

String tvDay(String d) => '${tvWeek(d)}, ${tvDm(d)}';
String tvDmy(String d) => d.length < 10 ? d : '${d.substring(8, 10)}-${d.substring(5, 7)}-${d.substring(0, 4)}';
String tvAdd(String d, int n) => tvDate(d)?.add(Duration(days: n)).toIso8601String().substring(0, 10) ?? d;
int tvLast(String m) => DateTime.utc(int.parse(m.substring(0, 4)), _mi(m) + 2, 0).day;
String tvMonthAdd(String m, int n) => DateTime.utc(int.parse(m.substring(0, 4)), _mi(m) + 1 + n, 1).toIso8601String().substring(0, 7);
String tvSpan(String a, String b) => a == b
    ? tvDm(a)
    : a.substring(0, 7) == b.substring(0, 7)
        ? '${tvDayNo(a)} – ${tvDm(b)}'
        : '${tvDm(a)} – ${tvDm(b)}';

/// an instant of the server in India's time: "27-12-2026 18:40"
String tvAt(Object? iso) {
  final x = DateTime.tryParse(tvS(iso));
  if (x == null) return '–';
  final s = x.toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String();
  return '${tvDmy(s)} ${s.substring(11, 16)}';
}

String tvPeople(int n) => n == 1 ? tv('1 person') : tv('{0} people', [n]);
String tvDays(Object? n) => tvN(n) == 1 ? tv('1 day') : tv('{0} days', [tvNum(n)]);

/// A tone: its colour and its soft tile (light look – the dark one is made from it).
class Tone {
  const Tone(this.c, this.soft);
  final Color c, soft;
}

const tvTones = <String, Tone>{
  'g': Tone(Color(0xFF0B7A45), Color(0xFFE4F5EC)),
  'o': Tone(Color(0xFFB47E0B), Color(0xFFFDF4DF)),
  'r': Tone(Color(0xFFC22A1B), Color(0xFFFDE9E6)),
  'y': Tone(Color(0xFF8A5F00), Color(0xFFFBF1D6)),
  'b': Tone(Color(0xFF2563C9), Color(0xFFE5EEFC)),
  's': Tone(Color(0xFF59647E), Color(0xFFEDF0F5)),
  'p': Tone(Color(0xFF4F8FC4), Color(0xFFEBF3FA)),
  'h': Tone(Color(0xFF8F5B0F), Color(0xFFFBF0DC)),
  'n': Tone(Color(0xFF1B2C55), Color(0xFFE9EEF9)),
};

/// A group of people: its tone, its sign, its words (on a tile · as the heading of its list).
class TvGroup {
  const TvGroup(this.key, this.tone, this.icon, this.name, this.head);
  final String key, tone, name, head;
  final IconData icon;
}

const tvGroups = <String, TvGroup>{
  'all': TvGroup('all', 'n', Icons.groups_rounded, 'All', 'Everybody'),
  'in': TvGroup('in', 'g', Icons.login_rounded, 'Currently IN', 'IN – at work now'),
  'out': TvGroup('out', 'o', Icons.logout_rounded, 'Already OUT', 'OUT – gone for the day'),
  'absent': TvGroup('absent', 'r', Icons.person_off_rounded, 'Absent', 'Absent'),
  'not': TvGroup('not', 'y', Icons.help_outline_rounded, 'Not marked', 'Not marked yet'),
  'leave': TvGroup('leave', 'b', Icons.event_available_rounded, 'Paid leave', 'On paid leave'),
  'unpaid': TvGroup('unpaid', 'r', Icons.event_busy_rounded, 'Unpaid leave', 'On unpaid leave'),
  'off': TvGroup('off', 's', Icons.weekend_rounded, 'Weekly off', 'Weekly off'),
  'holiday': TvGroup('holiday', 'p', Icons.celebration_rounded, 'Holiday', 'Holiday'),
  'half': TvGroup('half', 'h', Icons.timelapse_rounded, 'Half day', 'Half day'),
  'late': TvGroup('late', 'y', Icons.schedule_rounded, 'Late coming', 'Came late'),
  'early': TvGroup('early', 'o', Icons.directions_run_rounded, 'Early going', 'Went early'),
  'miss': TvGroup('miss', 'r', Icons.error_outline_rounded, 'Missing OUT', 'IN without OUT'),
  'outside': TvGroup('outside', 'p', Icons.wrong_location_rounded, 'Outside location', 'Outside location'),
  'wait': TvGroup('wait', 'y', Icons.hourglass_bottom_rounded, 'Waits for approval', 'Waits for approval'),
};

/// how a person stands: the word and its tone
(String, String) tvState(String k) => switch (k) {
      'in' => (tv('IN now'), 'g'),
      'out' => ('OUT', 'o'),
      'absent' => (tv('Absent'), 'r'),
      'not' => (tv('Not marked'), 'y'),
      'leave' => (tv('On leave'), 'b'),
      'unpaid' => (tv('Unpaid leave'), 'r'),
      'off' => (tv('Weekly off'), 's'),
      'holiday' => (tv('Holiday'), 'p'),
      'miss' => (tv('Missing OUT'), 'r'),
      _ => ('–', 's'),
    };

/// a day's letter of the kept month (rcl-hr lib/teammonth.js): what stands in the calendar, its tone
(String, String) tvLetter(String l) => switch (l) {
      'P' || 'X' => ('P', 'g'),
      'H' => ('HD', 'h'),
      'A' || 'M' || 'U' => ('A', 'r'),
      'L' => ('L', 'b'),
      'W' => ('WO', 's'),
      'O' => ('H', 'p'),
      _ => ('', ''),
    };

/// Why he is not here – in words.
String tvWhy(Map p) {
  final l = p['leave'] is Map ? p['leave'] as Map : null, k = tvS(p['k']), small = p['small'] == true;
  if (p['order'] == true) return tv('Absent by order');
  if (k == 'not') {
    final sh = p['shift'];
    if (small) return tv('Small mobile – his day is filled by hand');
    return sh is List && sh.length > 1 && tvS(sh[0]).isNotEmpty ? tv('Shift from {0} to {1}', [sh[0], sh[1]]) : tv('No IN yet');
  }
  if (k == 'absent') {
    if (small) return tv('Small mobile – his day is filled by hand');
    return switch (l == null ? '' : tvS(l['status'])) {
      '' => tv('No leave asked'),
      'pending' => tv('Leave asked – not decided yet'),
      'refused' => tv('Leave refused'),
      _ => tv('Leave approved'),
    };
  }
  if (k == 'leave' || k == 'unpaid') {
    if (l != null) return '${tvSpan(tvS(l['from']), tvS(l['to']))} · ${tvS(l['part']).isNotEmpty && l['part'] != 'full' ? tv('Half day') : tvDays(l['days'])}';
    return k == 'unpaid' ? tv('No balance left') : '';
  }
  return '';
}

/// The server's words of a place ("Outside – 640 m from …") in his language.
String tvPlace(String t) {
  final m = RegExp(r'^Outside – (.+?) from (.+)$').firstMatch(t);
  if (m != null) return tv('Outside – {0} from {1}', [m[1], m[2]]);
  final n = RegExp(r'^Outside – (.+)$').firstMatch(t);
  return n != null
      ? tv('Outside – {0}', [n[1]])
      : t == 'Outside'
          ? tv('Outside')
          : t;
}

/// What the pages are narrowed to: a site, departments, one manager's team – and, for a list, today's groups and more.
class TvScope {
  const TvScope({this.site = '', this.siteName = '', this.depts = const [], this.boss = '', this.bossName = '', this.groups = const [], this.flags = const [], this.pct = 0});
  final String site, siteName, boss, bossName;
  final List<String> depts, groups, flags;
  final int pct;

  TvScope copy({String? site, String? siteName, List<String>? depts, String? boss, String? bossName, List<String>? groups, List<String>? flags, int? pct}) => TvScope(
      site: site ?? this.site, siteName: siteName ?? this.siteName, depts: depts ?? this.depts, boss: boss ?? this.boss, bossName: bossName ?? this.bossName, groups: groups ?? this.groups, flags: flags ?? this.flags, pct: pct ?? this.pct);

  /// what every question carries
  Map<String, dynamic> get q => {
        if (site.isNotEmpty) 'site': site,
        if (depts.isNotEmpty) 'depts': depts,
        if (boss.isNotEmpty) 'boss': boss,
      };

  /// … and a list's
  Map<String, dynamic> get lq => {
        ...q,
        if (groups.isNotEmpty) 'groups': groups,
        if (flags.isNotEmpty) 'flags': flags,
        if (pct > 0) 'pct_below': pct,
      };
  int get count => depts.length + groups.length + flags.length + (site.isEmpty ? 0 : 1) + (boss.isEmpty ? 0 : 1) + (pct > 0 ? 1 : 0);
  String get name => bossName.isNotEmpty
      ? bossName
      : siteName.isNotEmpty
          ? siteName
          : tv('My team');
}
