/* LOG BOOK – the phone's own screens (asked 14-10-2026: "log book war click kel tr loading screen, errors, web UI … mobile UI
 * web peksha wegla, sagle web sarkhe 100% chalel"). The same server actions, checks and access as the web page:
 *   the day's entries (getLogBookList), the machinery still without a Log Book that day (logPending),
 *   a new entry – one machinery, one date + shift (getLogRowPrefill → saveLogRows): every way (KM, Hrs, KM + Hrs, Time with
 *   split timings and break, Trip, Day, Idle, Holiday, Breakdown, No reading with the estimate, a new meter), ½ day, the
 *   machinery's Log Book format (challan, particular, chainage, trips with time), Item-wise BOQ (pick or split), Debit to,
 *   opening diesel of a first entry;
 *   change an entry (getLogEntry → updateLogRow) and delete it (deleteLogRow) – a later entry follows by itself (server);
 *   a water tanker trip by trip (getTankerTrips / saveTankerTrips / deleteTankerTrip).
 * "One date – many machinery" and "One machinery – many dates" of the web: after a save, "Next machinery" (same date) or
 * "Next date" (same machinery) – the usual one first, as set in My settings. */
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/kinds.dart';
import '../core/session.dart';
import '../ui/scope.dart';
import '../ui/design.dart';
import '../ui/royal.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'forms.dart' show MachinePicker, DraftLine;
import '../core/attach.dart';
import 'attach_box.dart';
import '../core/draft.dart';
import '../core/start_gap.dart';
import '../ui/start_gap_ask.dart';
import 'log_edit.dart';
import 'log_more.dart';
import 'log_print.dart';
import 'pend_print.dart' show openPendPrint;
import 'tank_check.dart';
import 'verify.dart';
import '../ui/t.dart';
import '../ui/help.dart' show GuideButton, showGuide;
import '../ui/ask_bot.dart';
import '../ui/sys_bars.dart';

const kDayStatus = ['Idle', 'Holiday', 'Breakdown'];
const kLogShifts = ['Full Day', 'Day', 'Night'];

/// What a machinery's Log Book format asks for besides the readings (as the web: LB_FMT_NEEDS).
class FmtNeeds {
  const FmtNeeds({this.challan = false, this.part = false, this.noCh = false, this.tripTime = false, this.tripAll = false});
  final bool challan, part, noCh, tripTime, tripAll;
}

FmtNeeds needsOf(String f) => switch (f) {
      'B' => const FmtNeeds(tripAll: true),
      'C' => const FmtNeeds(noCh: true),
      'E' || 'F' || 'G' => const FmtNeeds(challan: true, part: true),
      'H' || 'I' => const FmtNeeds(challan: true, tripTime: true),
      _ => const FmtNeeds(),
    };

String itemKind(String basis) => basis == 'Per Hour' ? 'hr' : basis == 'Per KM' ? 'km' : basis == 'Per Trip' ? 'trip' : 'day';
const kItemWord = {'hr': 'hr', 'km': 'km', 'trip': 'trips'};

int? _min(String t) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(t);
  return m == null ? null : int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
}

/// Hours of one From – To (a To not after its From runs past midnight).
num? slotHrs(String a, String b) {
  final x = _min(a), y = _min(b);
  if (x == null || y == null) return null;
  var d = y - x;
  if (d <= 0) d += 1440;
  return (d / 60 * 100).round() / 100;
}

/// Hours of all the From – To of an entry less the break (minutes) – as the web (slotsHrs).
num? slotsHrs(List<List<String>> sl, String brk) {
  if (sl.isEmpty) return null;
  var mins = 0;
  for (final x in sl) {
    final a = _min(x[0]), b = _min(x[1]);
    if (a == null || b == null) return null;
    var d = b - a;
    if (d <= 0) d += 1440;
    mins += d;
  }
  mins -= (num.tryParse(brk) ?? 0).clamp(0, 100000).toInt();
  return mins > 0 ? (mins / 60 * 100).round() / 100 : 0;
}

String _two(int n) => n.toString().padLeft(2, '0');

// =====================================================================================================================
//  THE DAY'S LOG BOOK
// =====================================================================================================================
class LogBookScreen extends StatefulWidget {
  const LogBookScreen({super.key});
  @override
  State<LogBookScreen> createState() => _LogBookScreenState();
}

/// Kept while the app is open: the Log Book opens at once with what it showed last (then it is read again).
final _logCache = <String, List<Map<String, dynamic>>>{};
Map<String, dynamic>? _pendCache;
DateTime? _pendAt;
String? _pendSite; // (update-155) the site the pending list is of: another site asks again
void _logForget() { // (update-155) emptied at sign-out and at another site (Session.clearMemory)
  _logCache.clear();
  _pendCache = null;
  _pendAt = null;
  _pendSite = null;
}

class _LogBookScreenState extends State<LogBookScreen> {
  String day = '', q = '';
  bool loading = false;

  /// (3.106.0, asked 12-11-2026 – as the diesel pages) ALL DATES is the first choice of the days and the one chosen when the page
  /// opens: the newest entries of every date (as many as the server gives at once), under their dates. A tap on a day: that day.
  bool all = true;
  int count = 0;
  String get _ck => all ? 'all' : day;
  String err = '';
  List<Map<String, dynamic>> rows = [];
  int seq = 0;
  /// (3.148.0, Mechanical update-269) the entries ticked – to move them to another machinery: ⋮ → "Move entries to another machinery"
  /// (then a tap ticks), or an entry held
  final sel = <String>{};
  bool picking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (day.isEmpty) {
      final s = SessionScope.read(context);
      day = s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
      rows = _logCache['${s.site?.code}|$_ck'] ?? [];
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Session? _ls;
  // (3.1.7) live: a Log Book entry made elsewhere (the web, another phone, an approval) – the day and the pending list load again
  void _live() {
    if (mounted && (_ls?.lastChanged.any((g) => g == 'log' || g == 'master' || g == 'flow') ?? true)) _load(pend: true);
  }

  @override
  void dispose() {
    _ls?.dataTick.removeListener(_live);
    super.dispose();
  }

  Future<void> _load({bool pend = false}) async {
    final s = SessionScope.read(context), my = ++seq, key = '${s.site?.code}|$_ck', wasAll = all;
    _ls ??= s..dataTick.addListener(_live);
    Session.memoryClears.add(_logForget);
    setState(() {
      loading = rows.isEmpty;
      err = '';
    });
    try {
      final jobs = <Future<void>>[
        s.api.call('getLogBookList', [wasAll ? {'from': '', 'to': ''} : {'from': day, 'to': day, 'all': true}]).then((r) {
          final list = ((r as Map)['rows'] as List? ?? []).whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
          // a day: by machinery; all dates: the newest date first, by machinery within it
          list.sort((a, b) {
            final d = wasAll ? '${b['date'] ?? ''}'.compareTo('${a['date'] ?? ''}') : 0;
            return d != 0 ? d : '${a['no']}'.compareTo('${b['no']}');
          });
          _logCache[key] = list;
          if (my == seq) {
            rows = list;
            count = (asNum(r['count']) ?? list.length).toInt();
          }
        }),
      ];
      if (pend || _pendCache == null || _pendAt == null || _pendSite != s.site?.code || DateTime.now().difference(_pendAt!) > const Duration(minutes: 1)) {
        final ps = s.site?.code;
        jobs.add(s.api.call('logPending').then((r) {
          _pendCache = (r as Map).cast<String, dynamic>();
          _pendAt = DateTime.now();
          _pendSite = ps;
        }).catchError((_) {}));
      }
      await Future.wait(jobs);
      if (my != seq || !mounted) return;
      setState(() => loading = false);
    } catch (e) {
      if (my != seq || !mounted) return;
      setState(() {
        err = errText(e);
        loading = false;
      });
    }
  }

  /// (3.106.0) the oldest and the newest date of the entries shown (all dates)
  (String, String) get _span {
    final ds = [for (final r in rows) if ('${r['date'] ?? ''}'.length >= 10) '${r['date']}']..sort();
    return ds.isEmpty ? (day, day) : (ds.first, ds.last);
  }

  List<String> get _pendingToday => [for (final x in (_pendCache?['items'] as List? ?? [])) if (x is List && x.length > 1 && '${x[1]}' == day) '${x[0]}']..sort();

  Future<void> _new({String no = ''}) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => LogForm(date: day, no: no)));
    if (saved == true) _load(pend: true);
  }

  Future<void> _showPending() async {
    final s = SessionScope.read(context), list = _pendingToday;
    final pick = await showSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * .75),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 10),
              child: Row(children: [
                Expanded(child: TwoLang('No Log Book yet – ${showDate(day)}', '${list.length} यंत्रांची नोंद बाकी', size: 18, weight: FontWeight.w600)),
                // (3.54.0, Mechanical update-179) Print – this date's pending machinery; another date, a month or a period can be picked there
                TextButton.icon(
                  key: const Key('lb-pend-print'),
                  onPressed: () {
                    Navigator.pop(c);
                    openPendPrint(context, entry: true, kind: 'date', date: day);
                  },
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: Text('Print'),
                ),
              ]),
            ),
            Flexible(
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
                for (final no in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Press(
                      onTap: s.canEdit('Log Book') ? () => Navigator.pop(c, no) : null,
                      radius: 16,
                      shadow: false,
                      padding: const EdgeInsets.all(10),
                      child: Row(children: [
                        Pic(picOfType(s.machine(no)?.type ?? ''), size: 34),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(no, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text([s.machine(no)?.kind ?? '', s.machine(no)?.owner ?? ''].where((e) => e.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 13, color: C.muted)),
                          ]),
                        ),
                        if (s.canEdit('Log Book')) const Pill('Add', icon: Icons.add_rounded),
                      ]),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
    if (pick != null && mounted) _new(no: pick);
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final today = s.today.isNotEmpty ? parseKey(s.today) : DateTime.now();
    final days = [for (var i = 0; i < 21; i++) today.subtract(Duration(days: i))];
    final words = q.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    // a water tanker's entry: one card per trip (as the web's list, update-105) – each with its own Change / Delete
    final view = [
      for (final r in rows)
        if (tripsOfRow(s, r) case final ts?)
          for (final (i, t) in ts.indexed) {...r, '_t': t, '_n': i + 1, if (i > 0) 'qty': null}
        else
          r
    ];
    final list = view.where((r) => words.isEmpty || words.every(r.values.map((v) => '$v').join(' ').toLowerCase().contains)).toList();
    final worked = rows.where((r) => !kDayStatus.contains('${r['mode'] ?? r['unit']}')).length;
    final pend = _pendingToday;
    final tankers = s.machines.any((m) => m.onSite(day) && m.waterTanker);
    // (3.148.0) ticked: only entries still in the list; an entry can be ticked when it can be moved (not a water tanker's trip)
    sel.removeWhere((k) => !rows.any((r) => '${r['key'] ?? ''}' == k));
    bool canPick(Map<String, dynamic> r) => s.canEdit('Log Book') && '${r['key'] ?? ''}'.isNotEmpty && r['_t'] == null && !(s.machine('${r['no'] ?? ''}')?.waterTanker ?? false);
    void flip(Map<String, dynamic> r) => setState(() {
          final k = '${r['key']}';
          if (!sel.remove(k)) sel.add(k);
        });
    return Scaffold(
      // (3.148.0) entries ticked: what to do with them, at the bottom
      bottomNavigationBar: sel.isEmpty && !picking
          ? null
          : SafeArea(
              child: Container(
                key: const Key('lb-selbar'),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(color: C.amberSoft, border: Border(top: BorderSide(color: C.line))),
                child: Row(children: [
                  Expanded(
                      child: sel.isEmpty
                          ? const TwoLang('Tap the entries to tick them', 'नोंदींवर दाबून निवडा', size: 15, weight: FontWeight.w600)
                          : TwoLang('${sel.length} ${sel.length == 1 ? 'entry' : 'entries'} ticked', '${sel.length} नोंदी निवडल्या', size: 15, weight: FontWeight.w600)),
                  TextButton(key: const Key('lb-selclear'), onPressed: () => setState(() { sel.clear(); picking = false; }), child: Text(tr(sel.isEmpty ? 'Cancel' : 'Clear'))),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    key: const Key('lb-move'),
                    style: FilledButton.styleFrom(backgroundColor: C.brand, minimumSize: const Size(0, 46)),
                    onPressed: sel.isEmpty ? null : () async {
                      final picked = [for (final r in rows) if (sel.contains('${r['key'] ?? ''}')) r];
                      final d0 = picked.isEmpty ? '' : '${picked.first['date'] ?? ''}';
                      final to = await showSheet<Machine>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => MachinePicker(date: d0.length >= 10 ? d0 : day));
                      if (to == null || !context.mounted) return;
                      if (await moveLogEntries(context, picked, to)) {
                        setState(() { sel.clear(); picking = false; });
                        _load(pend: true);
                      }
                    },
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: Text(tr('Move')),
                  ),
                ]),
              ),
            ),
      floatingActionButton: sel.isEmpty && !picking && s.canEdit('Log Book')
          ? FloatingActionButton.extended(
              onPressed: () => _new(),
              backgroundColor: Royal.flat,      // (3.97.0, his design 2) the Log Book's own colour
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              icon: const Icon(Icons.add_rounded, size: 26),
              label: const Text('New Entry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            )
          : null,
      // (3.97.0, his design 2) the Log Book's own band (purple) at the top, under the phone's status bar too
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: Royal.flat,
          onRefresh: () => _load(pend: true),
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SysBars.darkTop(context), // (3.203.0) ui/sys_bars.dart
              child: Container(
                key: const Key('lb-band'),
                decoration: bandBox(Tone.logbook),
                padding: EdgeInsets.fromLTRB(6, MediaQuery.paddingOf(context).top + 6, 12, 12),
                child: Theme(
                data: bandTheme(Theme.of(context)),
                child: IconTheme(
                data: const IconThemeData(color: Colors.white),
                child: Row(children: [
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
                  Container(width: 44, height: 44, decoration: BoxDecoration(color: C.glass, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.glassLine)), alignment: Alignment.center, child: const Pic('notebook', size: 30, color: C.goldOnBrand)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Log Book', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white)),
                      Text(s.siteName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w600)),
                    ]),
                  ),
                  if (tankers && s.canSee('Log Book'))
                    IconButton.filledTonal(
                      tooltip: tr('Water tanker – trip by trip'),
                      style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .18), foregroundColor: Colors.white, fixedSize: const Size(48, 48)),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TankerScreen(date: day))).then((_) => _load()),
                      icon: const Icon(Icons.water_drop_outlined),
                    ),
                  const SizedBox(width: 6),
                  IconButton.filledTonal(
                    tooltip: tr('Pick a date'),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .18), foregroundColor: Colors.white, fixedSize: const Size(48, 48)),
                    onPressed: () async {
                      final d = await showDatePicker(context: context, initialDate: parseKey(day), firstDate: DateTime(2024), lastDate: today);
                      if (d != null) {
                        setState(() {
                          all = false;
                          day = dateKey(d);
                          rows = _logCache['${s.site?.code}|$day'] ?? [];
                        });
                        _load();
                      }
                    },
                    icon: const Icon(Icons.calendar_month_outlined),
                  ),
                  // (3.5.0) the rest of the web's Log Book group, as the app's own screens
                  PopupMenuButton<String>(
                    key: const Key('lb-menu'),
                    icon: const Icon(Icons.more_vert_rounded),
                    padding: EdgeInsets.zero,
                    onSelected: (k) async {
                      if (k == 'edit') openLogEdit(context);
                      if (k == 'print') printLogBook(context, SessionScope.read(context), rows: rows, from: all && rows.isNotEmpty ? _span.$1 : day, to: all && rows.isNotEmpty ? _span.$2 : day);      // (3.6.0) the entries shown
                      if (k == 'tank') openTankCheck(context);
                      if (k == 'move') setState(() => picking = true);      // (3.148.0) a tap now ticks an entry
                      if (k == 'guide') showGuide(context, 'log'); // (3.16.0) the web's "?" of the page
                      // (3.12.0) the rest of the web's Log Book page: its list of all dates with the exports, Import from Excel, the templates
                      if (k == 'find') await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LogFindScreen()));
                      if (k == 'import') await importLog(context);
                      if (k == 'tpl-date' || k == 'tpl-mach') await logTemplate(context, k == 'tpl-date' ? 'date' : 'mach');
                      if ((k == 'find' || k == 'import') && mounted) _load();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(key: const Key('lb-guide'), value: 'guide', child: Text('About this page')),
                      PopupMenuItem(key: const Key('lb-find'), value: 'find', child: Text('All dates & Export')),
                      PopupMenuItem(key: const Key('lb-edit'), value: 'edit', child: Text('Edit Log Book')),
                      PopupMenuItem(key: const Key('lb-print'), value: 'print', child: Text('Print Log Book')),
                      PopupMenuItem(value: 'tank', child: Text('Tank Check')),
                      if (SessionScope.read(context).canEdit('Log Book')) ...[
                        PopupMenuItem(key: const Key('lb-move-start'), value: 'move', child: Text('Move entries to another machinery')),
                        PopupMenuItem(key: const Key('lb-import'), value: 'import', child: Text('Import from Excel')),
                        PopupMenuItem(key: const Key('lb-tpl-date'), value: 'tpl-date', child: Text('Template: one date – many machinery')),
                        PopupMenuItem(key: const Key('lb-tpl-mach'), value: 'tpl-mach', child: Text('Template: one machinery – many dates')),
                      ],
                    ],
                  ),
                ]),
              ),      // IconTheme
              ),      // Theme
              ),      // Container (the band)
              ),      // AnnotatedRegion
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 20 + MediaQuery.textScalerOf(context).scale(63), // (big letters: a taller strip)
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  itemCount: days.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      // (3.106.0) all dates – the first choice
                      return GestureDetector(
                        key: const Key('day-all'),
                        onTap: () {
                          if (all) return;
                          setState(() {
                            all = true;
                            rows = _logCache['${s.site?.code}|all'] ?? [];
                          });
                          _load();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 62,
                          decoration: BoxDecoration(color: all ? C.brand : C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: all ? C.blue : C.line)),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            MrLine('सर्व', style: TextStyle(fontFamily: 'NotoDeva', fontSize: 13, color: all ? Colors.white : C.muted)),
                            Text('All', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: all ? Colors.white : C.ink)),
                          ]),
                        ),
                      );
                    }
                    final d = days[i - 1], key = dateKey(d), on = !all && key == day;
                    return GestureDetector(
                      key: Key('day-$key'),
                      onTap: () {
                        setState(() {
                          all = false;
                          day = key;
                          rows = _logCache['${s.site?.code}|$day'] ?? [];
                        });
                        _load();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 56,
                        decoration: BoxDecoration(color: on ? C.brand : C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: on ? C.blue : C.line)),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(weekDays[d.weekday - 1], style: TextStyle(fontSize: 13, color: on ? Colors.white : C.muted)),
                          Text('${d.day}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: on ? Colors.white : C.ink)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(children: [
                  Expanded(child: all ? const TwoLang('All dates', 'सर्व तारखा', key: Key('lb-all-head'), size: 17, weight: FontWeight.w600) : Text('${showDate(day)}, ${weekDays[parseKey(day).weekday - 1]}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
                  Text('${rows.length} ${rows.length == 1 ? 'entry' : 'entries'} · $worked worked', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.blue)),
                ]),
              ),
            ),
            if (pend.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Press(
                    onTap: _showPending,
                    color: C.amberSoft,
                    border: C.line,
                    shadow: false,
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      const Icon(Icons.pending_actions_outlined, color: C.amber),
                      const SizedBox(width: 10),
                      Expanded(child: TwoLang('${pend.length} machinery without Log Book', 'नोंद बाकी – पाहा', size: 15, color: C.amber)),
                      const Icon(Icons.chevron_right_rounded, color: C.amber),
                    ]),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(hintText: tr('Search machinery, work, chainage…'), prefixIcon: Icon(Icons.search_rounded), contentPadding: EdgeInsets.symmetric(vertical: 14))),
              ),
            ),
            if (loading)
              SliverList.separated(itemCount: 4, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (_, __) => const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Shimmer(height: 100)))
            else if (err.isNotEmpty)
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: InfoLine(err, bad: true)))
            else if (list.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(rows.isEmpty ? (all ? 'No Log Book entry yet' : 'No Log Book entry on this day') : 'Nothing matches', rows.isEmpty ? (all ? 'Add a new entry.' : 'Pick another day, or add a new entry.') : 'Change the search.', pic: 'notebook',
                    action: rows.isEmpty && s.canEdit('Log Book') ? 'New Entry' : null, onAction: () => _new()),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 110),
                sliver: SliverList.separated(
                  itemCount: list.length + (all && count > rows.length ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    // (3.106.0) the list is long: said at its end
                    if (i >= list.length) return InfoLine(bi('The newest ${rows.length} of $count are shown. For the older ones pick a day.', 'सर्वात नवीन ${rows.length} (एकूण $count) दाखवल्या आहेत. जुन्या नोंदींसाठी तारीख निवडा.', '\n'), key: const Key('lb-all-more'), help: false);
                    final r = list[i], pickable = canPick(r);
                    final card = GestureDetector(
                      key: Key('lb-row-${r['key'] ?? i}'),
                      onLongPress: pickable ? () { HapticFeedback.selectionClick(); flip(r); } : null,
                      child: LogCard(r: r, onChanged: () => _load(pend: true), selected: sel.contains('${r['key'] ?? ''}'), onPick: (sel.isNotEmpty || picking) && pickable ? () => flip(r) : null),
                    );
                    // (3.106.0) all dates: each date once, above its entries
                    final d = '${list[i]['date'] ?? ''}';
                    if (!all || d.length < 10 || (i > 0 && '${list[i - 1]['date'] ?? ''}' == d)) return card;
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Padding(padding: EdgeInsets.fromLTRB(4, i == 0 ? 0 : 6, 4, 8), child: Text('${showDate(d)}, ${weekDays[parseKey(d).weekday - 1]}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.blue))),
                      card,
                    ]);
                  },
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// What an entry measured, as one line: "60 km", "8 hr", "3 trips", "Idle" …
String workText(Map<String, dynamic> r) {
  final u = '${r['mode'] ?? r['unit'] ?? ''}';
  if (kDayStatus.contains(u)) return u;
  final parts = <String>[
    if (asNum(r['wkm']) != null) '${fmtNum(asNum(r['wkm']))} km',
    if (asNum(r['whr']) != null) '${fmtNum(asNum(r['whr']))} hr',
    if (u == 'Time' && asNum(r['tHrs']) != null && asNum(r['whr']) == null) '${fmtNum(asNum(r['tHrs']))} hr',
    if ((asNum(r['trip']) ?? 0) > 0) '${fmtNum(asNum(r['trip']))} trips',
    if (u == 'Day') 'worked',
    if (otApart(r) > 0) '+ ${fmtNum(otApart(r))} hr OT',      // (3.277.0, update-398)
  ];
  return parts.isEmpty ? u : parts.join(' · ');
}

/// The trips of a water tanker's entry (Log Book Format I), for the list: its saved trips; an older entry (made before trip by trip)
/// read the way the server reads it – its Trip count and challan nos, its time when it is one trip. null = not a tanker's trip entry.
List<Map<String, dynamic>>? tripsOfRow(Session s, Map<String, dynamic> r) {
  final m = s.machine('${r['no'] ?? ''}');
  if (m == null || !m.waterTanker || '${r['unit'] ?? r['mode'] ?? ''}' != 'Trip') return null;
  final tripsRaw = (r['itemWork'] as Map?)?['_trips'];
  if (tripsRaw is List && tripsRaw.isNotEmpty) {
    return [for (final t in tripsRaw.whereType<Map>()) {'c': '${t['c'] ?? ''}', 'a': '${t['a'] ?? ''}', 'b': '${t['b'] ?? ''}', 'ch': '${t['ch'] ?? ''}', 'u': '${t['u'] ?? ''}'}];
  }
  final n = ((asNum(r['trip']) ?? 0).round()).clamp(1, 999);
  final list = '${r['challan'] ?? ''}'.split(RegExp(r'\s*[,;]\s*')).where((x) => x.isNotEmpty).toList();
  final cnt = n > list.length ? n : list.length;
  final ch = '${r['chainage'] ?? ''}'.isNotEmpty ? '${r['chainage']}' : ['${r['chFrom'] ?? ''}', '${r['chTo'] ?? ''}'].where((x) => x.isNotEmpty).join(' – ');
  return [
    for (var i = 0; i < cnt; i++)
      {'c': i < list.length ? list[i] : '', 'a': cnt == 1 ? '${r['tStart'] ?? ''}' : '', 'b': cnt == 1 ? '${r['tEnd'] ?? ''}' : '', 'ch': ch, 'u': '${r['work'] ?? ''}', 'old': true},
  ];
}

class LogCard extends StatelessWidget {
  const LogCard({super.key, required this.r, this.onChanged, this.selected = false, this.onPick});
  final Map<String, dynamic> r;
  final VoidCallback? onChanged;
  /// (3.148.0) ticked in the list; [onPick]: while entries are being ticked, a tap ticks / unticks (instead of opening it)
  final bool selected;
  final VoidCallback? onPick;

  String get _way => '${r['mode'] ?? r['unit'] ?? ''}';

  String get _reads {
    String two(dynamic a, dynamic b, String u) => asNum(a) == null && asNum(b) == null ? '' : '${fmtNum(asNum(a))} – ${fmtNum(asNum(b))} $u';
    return [two(r['okm'], r['ckm'], 'km'), two(r['ohr'], r['chr'], 'hr'), if ('${r['tStart'] ?? ''}'.isNotEmpty) '${r['tStart']} – ${r['tEnd'] ?? ''}'].where((e) => e.isNotEmpty).join('   ');
  }

  Map<String, dynamic>? get _t => (r['_t'] as Map?)?.cast<String, dynamic>();

  /// One trip of a water tanker (update-105): its own card – trip no, challan, dispatch–unload, chainage, use for.
  Widget _tripCard(BuildContext context, Map<String, dynamic> t) {
    final time = '${t['a']}'.isNotEmpty ? '${t['a']} – ${t['b']}' : '';
    return Press(
      onTap: () => _tripDetails(context, t),
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        Container(width: 64, height: 64, decoration: BoxDecoration(color: C.blueSoft.withValues(alpha: .7), borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: Pic(picOfType('${r['type'] ?? ''}'), size: 48)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r['no'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text('${t['c']}'.isNotEmpty ? 'Challan ${t['c']}' : 'No challan', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            if (time.isNotEmpty) Text(time, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.blue)),
            if ('${t['ch']}${t['u']}'.isNotEmpty) Text([t['ch'], t['u']].where((e) => '$e'.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.muted)),
            if (t['old'] == true) const Text('entered before trip by trip', style: TextStyle(fontSize: 13, color: C.muted)),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Pill('Trip ${r['_n']}', color: C.blue, bg: C.blueSoft),
          const SizedBox(height: 6),
          Text('${r['shift'] ?? ''}', style: const TextStyle(fontSize: 13, color: C.muted)),
          if ((asNum(r['qty']) ?? 0) > 0) Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.local_gas_station_outlined, size: 14, color: C.green), Text(' ${fmtNum(asNum(r['qty']))} L', style: const TextStyle(fontSize: 13, color: C.green, fontWeight: FontWeight.w600))]),
        ]),
      ]),
    );
  }

  Future<void> _tripDetails(BuildContext context, Map<String, dynamic> t) async {
    final s = SessionScope.read(context);
    final rowsOf = <(String, String)>[
      ('Date', '${showDate('${r['date'] ?? ''}')} · ${r['shift'] ?? ''}'),
      ('Machinery', '${r['no'] ?? ''}'),
      ('Trip', '${r['_n']}${t['old'] == true ? '  (entered before trip by trip)' : ''}'),
      ('Challan', '${t['c']}'),
      ('Dispatch – Unload', '${t['a']}'.isEmpty ? '' : '${t['a']} – ${t['b']}'),
      ('Chainage', '${t['ch']}'),
      ('Use for', '${t['u']}'),
      ('Entered by', [r['enteredBy'], if ('${r['updatedBy'] ?? ''}'.isNotEmpty) 'changed by ${r['updatedBy']}'].where((e) => '${e ?? ''}'.isNotEmpty).join(' · ')),
      // (3.33.0) approved in verification: locked – only the Super Admin changes it
      if (r['ap'] is Map) ('Approved', [if ('${(r['ap'] as Map)['by'] ?? ''}'.isNotEmpty) 'by ${(r['ap'] as Map)['by']}', if ('${(r['ap'] as Map)['at'] ?? ''}'.length >= 10) 'on ${showDate('${(r['ap'] as Map)['at']}'.substring(0, 10))}', '${(r['ap'] as Map)['ref'] ?? ''}', '– only the Super Admin changes it'].where((e) => e.isNotEmpty).join(' ')),
    ].where((x) => x.$2.trim().isNotEmpty).toList();
    await showSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 58, height: 58, decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: Pic(picOfType('${r['type'] ?? ''}'), size: 44)),
              const SizedBox(width: 14),
              Expanded(child: TwoLang('${r['no'] ?? ''}', 'टँकर फेरी', size: 20, weight: FontWeight.w600)),
              Pill('Trip ${r['_n']}', color: C.blue, bg: C.blueSoft, big: true),
            ]),
            const SizedBox(height: 14),
            for (final x in rowsOf)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 130, child: Text(x.$1, style: const TextStyle(color: C.muted, fontSize: 14))),
                  Expanded(child: Text(x.$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
                ]),
              ),
            if (s.canEdit('Log Book')) ...[
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: C.bad, side: const BorderSide(color: C.redSoft)),
                    onPressed: () async {
                      Navigator.pop(c);
                      if (await deleteTrip(context, '${r['no']}', '${r['date']}', '${r['shift']}', r['_n'] as int, t)) onChanged?.call();
                    },
                    icon: const Icon(Icons.delete_outlined),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: C.brand, minimumSize: const Size.fromHeight(52)),
                    onPressed: () async {
                      Navigator.pop(c);
                      await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => TankerScreen(date: '${r['date']}', no: '${r['no']}', editShift: '${r['shift']}', editN: r['_n'] as int)));
                      onChanged?.call();
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Change'),
                  ),
                ),
              ]),
            ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_t case final t?) return _tripCard(context, t);
    final st = kDayStatus.contains(_way);
    final color = st ? (_way == 'Idle' ? C.amber : C.red) : C.blue, soft = st ? (_way == 'Idle' ? C.amberSoft : C.redSoft) : C.blueSoft;
    return Press(
      onTap: onPick ?? () => _details(context),
      padding: const EdgeInsets.all(12),
      color: selected ? C.amberSoft : C.card,
      border: selected ? C.amber : null,
      child: Row(children: [
        if (selected) const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.check_circle_outlined, color: C.amber, key: Key('lc-ticked'))),
        Container(width: 64, height: 64, decoration: BoxDecoration(color: soft.withValues(alpha: .7), borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: Pic(picOfType('${r['type'] ?? ''}'), size: 48)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r['no'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text([r['type'], r['owner']].where((e) => '${e ?? ''}'.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.muted)),
            if (_reads.isNotEmpty) Text(_reads, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.muted)),
            if ('${r['work'] ?? ''}'.isNotEmpty || '${r['chFrom'] ?? ''}'.isNotEmpty)
              Text([if ('${r['chFrom'] ?? ''}'.isNotEmpty) 'Ch ${r['chFrom']}–${r['chTo'] ?? ''}', '${r['work'] ?? ''}'].where((e) => e.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.muted)),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Pill(workText(r), color: color, bg: soft),
          const SizedBox(height: 6),
          Text('${r['shift'] ?? ''}${r['half'] == true ? ' · ½' : ''}', style: const TextStyle(fontSize: 13, color: C.muted)),
          if (r['ap'] is Map) Padding(padding: const EdgeInsets.only(top: 3), child: Pill('✔ Approved', color: C.greenDark, bg: C.greenSoft)), // (3.33.0) approved in verification: locked
          if ((r['att'] as List?)?.isNotEmpty == true) Padding(padding: const EdgeInsets.only(top: 3), child: Pill('📎 ${(r['att'] as List).length}', color: C.blue, bg: C.blueSoft)), // (3.34.0) its photos / PDF
          if ((asNum(r['qty']) ?? 0) > 0) Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.local_gas_station_outlined, size: 14, color: C.green), Text(' ${fmtNum(asNum(r['qty']))} L', style: const TextStyle(fontSize: 13, color: C.green, fontWeight: FontWeight.w600))]),
        ]),
      ]),
    );
  }

  Future<void> _details(BuildContext context) async {
    final s = SessionScope.read(context);
    final rowsOf = <(String, String)>[
      ('Date', '${showDate('${r['date'] ?? ''}')} · ${r['shift'] ?? ''}${r['half'] == true ? ' · ½ day' : ''}'),
      ('Machinery', '${r['no'] ?? ''}'),
      ('Type / Owner', [r['type'], r['owner']].where((e) => '${e ?? ''}'.isNotEmpty).join(' · ')),
      ('Measured by', _way),
      ('Readings', _reads),
      ('Work', workText(r)),
      ('Challan', '${r['challan'] ?? ''}'),
      ('Chainage', '${r['chFrom'] ?? ''}'.isEmpty ? '' : '${r['chFrom']} – ${r['chTo'] ?? ''}'),
      ('Work done', '${r['work'] ?? ''}'),
      ('Particular', '${r['remark'] ?? ''}'),
      ('Meter', '${r['meter'] ?? ''}'),
      ('Items', [for (final x in (r['itemQty'] as List? ?? []).whereType<Map>()) '${x['n']} ${fmtNum(asNum(x['q']))} ${kItemWord[x['k']] ?? ''}'].join(', ')),
      ('Debit to', '${r['debitTo'] ?? ''}'.isEmpty ? '' : '${r['debitTo']}${asNum(r['debitRate']) != null ? ' @ ₹${fmtNum(asNum(r['debitRate']))}' : ''}'),
      ('Diesel issued', (asNum(r['qty']) ?? 0) > 0 ? '${fmtNum(asNum(r['qty']))} L' : ''),
      ('Entered by', [r['enteredBy'], if ('${r['updatedBy'] ?? ''}'.isNotEmpty) 'changed by ${r['updatedBy']}'].where((e) => '${e ?? ''}'.isNotEmpty).join(' · ')),
      // (3.33.0) approved in verification: locked – only the Super Admin changes it
      if (r['ap'] is Map) ('Approved', [if ('${(r['ap'] as Map)['by'] ?? ''}'.isNotEmpty) 'by ${(r['ap'] as Map)['by']}', if ('${(r['ap'] as Map)['at'] ?? ''}'.length >= 10) 'on ${showDate('${(r['ap'] as Map)['at']}'.substring(0, 10))}', '${(r['ap'] as Map)['ref'] ?? ''}', '– only the Super Admin changes it'].where((e) => e.isNotEmpty).join(' ')),
    ].where((x) => x.$2.trim().isNotEmpty).toList();
    await showSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 58, height: 58, decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: Pic(picOfType('${r['type'] ?? ''}'), size: 44)),
              const SizedBox(width: 14),
              Expanded(child: TwoLang('${r['no'] ?? ''}', 'Log Book', size: 20, weight: FontWeight.w600)),
              Pill(workText(r), color: C.blue, bg: C.blueSoft, big: true),
            ]),
            const SizedBox(height: 14),
            for (final x in rowsOf)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 118, child: Text(x.$1, style: const TextStyle(color: C.muted, fontSize: 14))),
                  Expanded(child: Text(x.$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
                ]),
              ),
            // (3.34.0, Mechanical update-153) its photos / PDF: opened from their 15-minute links
            if ((r['att'] as List?)?.isNotEmpty == true && '${r['key'] ?? ''}'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  key: const Key('lc-att'),
                  onPressed: () => openLogAttachments(context, '${r['key']}'),
                  icon: const Icon(Icons.attach_file_outlined),
                  label: Text('Attachments (${(r['att'] as List).length})'),
                ),
              ),
            if (s.canEdit('Log Book') && '${r['key'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: C.bad, side: const BorderSide(color: C.redSoft)),
                    onPressed: () async {
                      Navigator.pop(c);
                      if (await deleteLog(context, '${r['key']}')) onChanged?.call();
                    },
                    icon: const Icon(Icons.delete_outlined),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: C.brand, minimumSize: const Size.fromHeight(52)),
                    onPressed: () async {
                      Navigator.pop(c);
                      final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => LogForm(editKey: '${r['key']}')));
                      if (ok == true) onChanged?.call();
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Change'),
                  ),
                ),
              ]),
              // (3.148.0) made on the wrong machinery: only this Log Book entry goes to the right one (its diesel stays)
              if (!(s.machine('${r['no'] ?? ''}')?.waterTanker ?? false)) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('lc-move'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () async {
                    final d0 = '${r['date'] ?? ''}';
                    final to = await showSheet<Machine>(context: c, isScrollControlled: true, useSafeArea: true, builder: (_) => MachinePicker(date: d0.length >= 10 ? d0 : s.today));
                    if (to == null || !c.mounted) return;
                    Navigator.pop(c);
                    if (!context.mounted) return;
                    if (await moveLogEntries(context, [r], to)) onChanged?.call();
                  },
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(tr('Move to another machinery')),
                ),
              ],
            ],
          ]),
        ),
      ),
    );
  }
}

/// (3.148.0, Mechanical update-269 – asked 19-11-2026: "edit kel ki vehicle number change krta yet nahi … 10 or 20 entry … ek ek kel
/// tri ani bulk madhe kel tri … fkt log book transfer hotana diesel transfer nahi") Log Book entries made on the WRONG machinery go to
/// the right one ([to]) – one (its Change screen, its details) or many (ticked in the list). Only the Log Book moves: the diesel stays
/// with the machinery it was issued to. The server checks every one first (moveLogRows): one does not fit → nothing moves, the reason
/// is said. true = moved.
Future<bool> moveLogEntries(BuildContext context, List<Map<String, dynamic>> rows, Machine to) async {
  final s = SessionScope.read(context);
  final list = rows.where((r) => '${r['no'] ?? ''}' != to.id).toList();
  if (list.isEmpty) {
    toast(context, rows.length == 1 ? tr('This entry is already on ${to.id}.') : tr('These entries are already on ${to.id}.'), bad: true);
    return false;
  }
  if (to.waterTanker) {
    toast(context, tr('${to.id} is a water tanker – its trips are entered in "Water tanker – trip by trip".'), bad: true);
    return false;
  }
  final from = <String>{for (final r in list) '${r['no'] ?? ''}'}.toList();
  final dsl = list.fold<double>(0, (a, r) => a + (asNum(r['qty']) ?? 0).toDouble());
  final lines = [for (final r in list.take(10)) '${r['no']} – ${showDate('${r['date'] ?? ''}')} (${r['shift'] ?? ''})', if (list.length > 10) '… ${list.length - 10} more'];
  final body = [
    lines.join('\n'),
    bi('Only the Log Book ${list.length == 1 ? 'entry moves' : 'entries move'} to ${to.id}. The diesel${dsl > 0 ? ' (${fmtNum(dsl)} L)' : ''} issued to ${from.join(', ')} stays with ${from.length == 1 ? 'it' : 'them'} – ${to.id} shows its own diesel of ${list.length == 1 ? 'that day' : 'those days'}.',
        'फक्त Log Book ${to.id} वर जाते. ${from.join(', ')} ला दिलेले diesel तिथेच राहते.', '\n'),
    bi('No other entry is changed. Every entry is checked first: if one does not fit ${to.id}, nothing is moved.', 'दुसरी कोणतीही entry बदलत नाही. एक जुळली नाही तर काहीच हलत नाही.', '\n'),
  ].join('\n\n');
  if (!await ask(context, tr(list.length == 1 ? 'Move this entry to ${to.id}?' : 'Move ${list.length} entries to ${to.id}?'), body, yes: tr('Move'))) return false;
  try {
    // (Mechanical update-317) the Start readings the move would leave different from the Close before them (old and new machinery):
    // listed, the reason asked, moved only with it
    final body2 = <String, dynamic>{'to': to.id, 'startAware': true, 'rows': [for (final r in list) {'key': '${r['key'] ?? ''}', 'no': '${r['no'] ?? ''}', 'date': '${r['date'] ?? ''}', 'shift': '${r['shift'] ?? ''}', 'ver': '${r['ver'] ?? ''}'}]};
    if (!context.mounted) return false;
    final res0 = await startSave(context, () async => ((await s.api.call('moveLogRows', [body2], true)) as Map).cast<String, dynamic>(), (o, need) => body2.addAll(o));
    if (res0 == null) return false;
    final res = res0;
    if (!context.mounted) return false;
    if (res['ok'] == false) {
      final errs = [for (final e in (res['errors'] as List? ?? const []).whereType<Map>()) '${list.length > 1 && (asNum(e['row']) ?? 0) > 0 ? 'Entry ${e['row']}: ' : ''}${'${e['msg'] ?? ''}'.replaceFirst(RegExp(r'^Error:\s*'), '')}'];
      await ask(context, tr('Nothing was moved'), errs.join('\n\n'), yes: 'OK', no: tr('Close'));
      return false;
    }
    HapticFeedback.lightImpact();
    toast(context, tr('${(asNum(res['moved']) ?? list.length) == 1 ? 'Log Book entry' : '${fmtNum(asNum(res['moved']) ?? list.length)} Log Book entries'} moved to ${to.id} – the diesel stays with ${from.join(', ')}.'));
    _logCache.clear();
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errText(e), bad: !isSent(e));      // (sent for verification / to the Super Admin: nothing moved yet – said in green)
    return isSent(e);
  }
}

/// (3.34.0, Mechanical update-153) the photos / PDF of a saved entry, big (getLogAttachments – links that work for 15 minutes).
Future<void> openLogAttachments(BuildContext context, String key) async {
  final s = SessionScope.read(context);
  try {
    final r = ((await s.api.call('getLogAttachments', [{'key': key}])) as Map).cast<String, dynamic>();
    final fs = attList(r['files']);
    if (!context.mounted) return;
    if (fs.isEmpty) {
      toast(context, 'This entry has no attachments now.');
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AttViewer(files: fs)));
  } catch (e) {
    if (context.mounted) toast(context, errText(e), bad: true);
  }
}

/// Deletes one trip of a water tanker (the other trips of its entry stay; the last trip takes its entry with it).
Future<bool> deleteTrip(BuildContext context, String no, String date, String shift, int n, Map<String, dynamic> t) async {
  final s = SessionScope.read(context);
  final what = '$no – ${showDate(date)} ($shift): trip $n${'${t['c']}'.isNotEmpty ? ', challan ${t['c']}' : ''}${'${t['a']}'.isNotEmpty ? ', ${t['a']}–${t['b']}' : ''}.';
  if (!await ask(context, 'Delete this trip?', '$what\n\n${bi('The other trips of that entry stay.', 'बाकी फेऱ्या राहतील.')}', yes: 'Delete', danger: true)) return false;
  try {
    await s.api.call('deleteTankerTrip', [{'no': no, 'date': date, 'shift': shift, 'c': t['c']}], true);
    if (context.mounted) toast(context, 'Trip deleted.');
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errText(e), bad: true);
    return false;
  }
}

/// Deletes a Log Book entry (as the web: the next entry then starts from the one before; a billed entry is locked).
Future<bool> deleteLog(BuildContext context, String key) async {
  final s = SessionScope.read(context);
  try {
    final e = ((await s.api.call('getLogEntry', [key])) as Map).cast<String, dynamic>();
    if (!context.mounted) return false;
    // (14-10-2026) an entry of a submitted bill: the Super Admin deletes it; anybody else may send the delete for his approval
    if (e['lock'] != null && !s.superAdmin &&
        !await ask(context, 'In a submitted bill', bi('This entry is in a saved bill. You can delete it: on "Delete" it goes to the Super Admin for approval and is deleted only when he approves.', 'बिलमध्ये आहे – Super Admin च्या मंजुरीने.'), yes: 'Go on')) {
      return false;
    }
    // (3.33.0 – Mechanical update-152) an approved entry: the same – only the Super Admin deletes it
    if (e['lock'] == null && e['ap'] is Map && !s.superAdmin &&
        !await ask(context, 'This entry was approved', bi('This entry was approved in verification. You can delete it: on "Delete" it goes to the Super Admin for approval and is deleted only when he approves.', 'Approve झालेली entry – Super Admin च्या मंजुरीने.'), yes: 'Go on')) {
      return false;
    }
    if (!context.mounted) return false;
    final km = hasKm('${e['unit']}'), hr = hasHr('${e['unit']}');
    String rd(dynamic k, dynamic h) => [if (km && asNum(k) != null) '${fmtNum(asNum(k))} km', if (hr && asNum(h) != null) '${fmtNum(asNum(h))} hr'].join(' / ');
    final next = e['next'] as Map?, prev = e['prev'] as Map?;
    final body = [
      '${e['no']} – ${showDate('${e['date']}')} (${e['shift']})',
      if (rd(e['okm'], e['ohr']).isNotEmpty) 'Start ${rd(e['okm'], e['ohr'])}  –  Close ${rd(e['ckm'], e['chr'])}',
      if (next != null) 'The next entry ${showDate('${next['date']}')} (${next['shift']}) will start from ${prev != null ? 'the Close of ${showDate('${prev['date']}')}' : 'its own Start'}; later entries update by themselves.',
      bi('This cannot be undone.', 'हे परत आणता येणार नाही.'),
    ].join('\n\n');
    if (!await ask(context, 'Delete Log Book entry?', body, yes: 'Delete', danger: true)) return false;
    // (Mechanical update-316) a later entry the delete would change: shown and confirmed first – or nothing is deleted
    final opt = <String, dynamic>{'startAware': true};
    if (!context.mounted) return false;
    final rs = await startSave(context, () async {
      final r = await s.api.call('deleteLogRow', [key, '${e['ver'] ?? ''}', opt], true); // (Mechanical update-145: changed by someone else since it was opened → refused)
      return r is Map ? r.cast<String, dynamic>() : <String, dynamic>{'ok': true};
    }, (o, need) => opt.addAll(o));
    if (rs == null) return false;
    if (rs['ok'] == false) {
      if (context.mounted) toast(context, '${rs['msg'] ?? 'Not deleted.'}', bad: true);
      return false;
    }
    if (context.mounted) toast(context, 'Log Book entry deleted${next != null ? ' – later entries updated' : ''}.');
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errText(e), bad: true);
    return false;
  }
}

// =====================================================================================================================
//  ONE ENTRY – new, or a change of a saved one
// =====================================================================================================================
class LogForm extends StatefulWidget {
  const LogForm({super.key, this.date = '', this.no = '', this.editKey = ''});
  final String date, no, editKey;
  @override
  State<LogForm> createState() => _LogFormState();
}

class _Item {
  _Item(this.name, this.basis, this.qty);
  final String name, basis, qty; // qty: 'rest' = gets what the others leave
  String get kind => itemKind(basis);
  bool get rest => qty == 'rest';
}

class _LogFormState extends State<LogForm> {
  String date = '', shift = 'Full Day', way = '';
  bool half = false, newMeter = false, busy = false, loadingP = false, savedOne = false;
  Machine? machine;
  Map<String, dynamic>? p; // the server's figures for this machinery, date and shift (or the saved entry when changing)
  /* (3.31.2, with Mechanical update-143 – asked 23-10-2026: "1 day madhe multiple entry ghet nahi … multiple entry hou de; jar same data
   * bharat asel tr te duplicate hoil") THIS DATE AND SHIFT IS ALREADY SAVED: the server adds this entry to the saved one as its next
   * work (addTo: { rows, kind, mode, closeKm, closeHr, stock, lastWork, sameOk }). Its Start is the saved Close (the server's figure);
   * the diesel of the shift and the ½ day stay on the saved entry; one work per row (no Split). The same work twice is refused there. */
  Map<String, dynamic>? get addTo => !editing && p?['addTo'] is Map ? (p!['addTo'] as Map).cast<String, dynamic>() : null;
  num lastAdded = 0;
  String err = '', pErr = '';
  int pSeq = 0;
  final c = <String, TextEditingController>{};
  List<List<String>> slots = [
    ['', ''],
  ];
  final pick = <String, String>{}; // kind → item name / '_split' / ''
  String dayItem = '';

  bool get editing => widget.editKey.isNotEmpty;
  /// (3.31.0) a new entry: what is typed is kept on the phone (draft.dart); [draftAt] = it was brought back (typed then)
  Draft? _draft;
  bool _draftReady = false;
  String draftAt = '';
  TextEditingController t(String k) => c.putIfAbsent(k, TextEditingController.new);
  String v(String k) => t(k).text.trim();
  num? n(String k) => asNum(v(k));
  List<_Item> get items => [for (final x in (p?['boqItems'] as List? ?? []).whereType<Map>()) _Item('${x['name']}', '${x['basis']}', '${x['qty']}')];

  /// (Mechanical update-349, 15-12-2026 – a car on KM whose BOQ pays "Over time" per hour; his words: "km pn haw aste ani time pn haw aste … 2 ni
  /// pn save krta yaw") Time is offered for this entry (its overtime) without Time ticked in Asset Master – the server's otTimeOk_: read in KM,
  /// the BOQ of this date pays a work per hour and fewer than two per KM. The overtime saved on a KM day becomes a row of that day's entry.
  bool get _otTime {
    final m = machine;
    if (m == null || m.lbFormat == 'I' || !m.modes.contains('KM') || m.modes.contains('Time')) return false;
    final its = items;
    return its.any((i) => i.kind == 'hr') && its.where((i) => i.kind == 'km').length < 2;
  }
  FmtNeeds get needs => needsOf(machine?.lbFormat ?? 'A');
  bool get status => kDayStatus.contains(way);
  bool get off => way == kNoReading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (date.isNotEmpty) return;
    final s = SessionScope.read(context);
    date = widget.date.isNotEmpty ? widget.date : (s.today.isNotEmpty ? s.today : dateKey(DateTime.now()));
    shift = s.myShift(kLogShifts); // (14-10-2026) his usual shift, else Day / Night by the time
    if (editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openEdit());
    } else if (widget.no.isNotEmpty) {
      machine = s.machine(widget.no);
      WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
    } else {
      _draft = Draft(s.api.keep, '${s.site?.code ?? ''}|${s.email}|log');
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
    }
  }

  /// (3.31.0) the half-filled entry, brought back: its machinery's figures read again, then what he had typed
  Future<void> _restore() async {
    final dr = _draft;
    if (dr == null) return;
    final d = await dr.read();
    if (!mounted) return;
    if (d != null && machine == null) {
      final s = SessionScope.read(context);
      String g(String k) => '${d[k] ?? ''}';
      setState(() {
        // (3.62.1) its date only when it was typed today – one of an earlier day: today's date (not its old day, unseen)
        final sameDay = draftToday(g('at'), s.clock());
        if (g('date').isNotEmpty && sameDay && s.entryDayOk(g('date'), log: true, page: 'Log Book')) date = g('date');
        if (kLogShifts.contains(g('shift')) && sameDay) shift = g('shift');
        half = d['half'] == true;
        machine = g('no').isEmpty ? null : s.machine(g('no'));
        draftAt = g('at');
      });
      if (machine != null) await _prefill();
      if (!mounted) return;
      setState(() {
        if (g('way').isNotEmpty) way = g('way');
        newMeter = d['newMeter'] == true;
        dayItem = g('dayItem');
        final pk = d['pick'];
        if (pk is Map) pick.addAll({for (final e in pk.entries) '${e.key}': '${e.value}'});
        final sl = d['slots'];
        if (sl is List) {
          final got = [for (final x in sl) if (x is List && x.length == 2) ['${x[0]}', '${x[1]}']];
          if (got.isNotEmpty) slots = got;
        }
        final cc = d['c'];
        if (cc is Map) {
          for (final e in cc.entries) {
            t('${e.key}').text = '${e.value}';
          }
        }
      });
    }
    _draftReady = true;
  }

  /// What is typed now (null = nothing yet).
  Map<String, dynamic>? _snap() {
    final typed = {for (final e in c.entries) if (e.value.text.trim().isNotEmpty) e.key: e.value.text};
    if (machine == null && typed.isEmpty) return null;
    return {
      'date': date,
      'shift': shift,
      'half': half,
      'newMeter': newMeter,
      'way': way,
      'no': machine?.id ?? '',
      'dayItem': dayItem,
      'pick': pick,
      'slots': slots,
      'c': typed,
    };
  }

  /// "Start new": the boxes emptied, the kept entry gone.
  void _startNew() {
    setState(() {
      draftAt = '';
      machine = null;
      p = null;
      way = '';
      half = false;
      _clearFigures();
      for (final x in c.values) {
        x.clear();
      }
    });
    _draft?.clear();
  }

  @override
  void dispose() {
    _draft?.close();
    for (final x in c.values) {
      x.dispose();
    }
    super.dispose();
  }

  void _clearFigures() {
    for (final k in ['okm', 'ckm', 'ohr', 'chr', 'brk', 'trip', 'challan', 'part', 'estKm', 'estHr', 'meterNote', 'odsl', 'otA', 'otB']) {
      t(k).clear();
    }
    otOpen = false;
    for (final k in c.keys.where((k) => k.startsWith('it:'))) {
      c[k]!.clear();
    }
    slots = [
      ['', ''],
    ];
    pick.clear();
    dayItem = '';
    newMeter = false;
  }

  /// The server's figures for the picked machinery, date and shift: Start readings, diesel issued, BOQ items, its average.
  Future<void> _prefill() async {
    final m = machine;
    if (m == null || editing) return;
    final s = SessionScope.read(context), my = ++pSeq;
    setState(() {
      loadingP = true;
      pErr = '';
    });
    try {
      final r = ((await s.api.call('getLogRowPrefill', [m.id, date, shift, {'add': 1}])) as Map).cast<String, dynamic>();      // (3.31.2: a saved shift answered as "add to it")
      if (my != pSeq || !mounted) return;
      setState(() {
        final changed = p == null || '${p!['machine']?['id']}' != m.id;
        p = r;
        loadingP = false;
        if (changed) {
          _clearFigures();
          way = m.logWay('${r['lastMode'] ?? ''}');      // (3.1.9) by itself: its last entry's way, else the Asset Master's
        }
        _startReadings();
      });
    } catch (e) {
      if (my != pSeq || !mounted) return;
      setState(() {
        loadingP = false;
        pErr = errText(e);
      });
    }
  }

  /// The Start comes from the previous entry (the server's answer); typed over, it is the person's.
  void _startReadings() {
    final r = p;
    if (r == null) return;
    if (hasKm(way) && v('okm').isEmpty && asNum(r['openingKm']) != null) t('okm').text = fmtNum(asNum(r['openingKm'])).replaceAll(',', '');
    if (hasHr(way) && v('ohr').isEmpty && asNum(r['openingHr']) != null) t('ohr').text = fmtNum(asNum(r['openingHr'])).replaceAll(',', '');
    if (off) {
      final a = (r['avgWork'] as Map?) ?? {};
      if (_canK && v('estKm').isEmpty && asNum(a['km']) != null) t('estKm').text = '${asNum(a['km'])!.round()}';
      if (_canH && v('estHr').isEmpty && asNum(a['hr']) != null) t('estHr').text = '${(asNum(a['hr'])! * 2).round() / 2}';
    }
  }

  bool get _canK => machine != null && machine!.modes.any(hasKm);
  bool get _canH => machine != null && machine!.modes.any(hasHr);

  /// A saved entry to change (getLogEntry): its values in the boxes; its machinery, date, shift and way stay.
  Future<void> _openEdit() async {
    final s = SessionScope.read(context);
    setState(() => loadingP = true);
    try {
      final e = ((await s.api.call('getLogEntry', [widget.editKey])) as Map).cast<String, dynamic>();
      if (!mounted) return;
      String g(String k) => '${e[k] ?? ''}';
      setState(() {
        p = e;
        _ver = g('ver'); // (Mechanical update-145) the entry as it was opened – sent back with the change
        loadingP = false;
        date = g('date');
        shift = g('shift');
        half = e['half'] == true;
        machine = s.machine(g('no'));
        way = g('unit');
        t('okm').text = g('okm');
        t('ckm').text = g('ckm');
        t('ohr').text = g('ohr');
        t('chr').text = g('chr');
        t('trip').text = g('trip');
        t('challan').text = g('challan');
        t('chFrom').text = g('chFrom');
        t('chTo').text = g('chTo');
        t('work').text = g('work').isNotEmpty ? g('work') : g('remark');
        t('debitTo').text = g('debitTo');
        t('debitRate').text = g('debitRate');
        t('odsl').text = g('odsl');
        if (off) {
          t('estKm').text = g('wkm');
          t('estHr').text = g('whr');
          t('meterNote').text = g('meter').replaceFirst(RegExp(r'^No reading – '), '');
        }
        if (way == 'Time') {
          final sp = RegExp(r'(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})').allMatches(g('tSlots')).map((m) => [m.group(1)!, m.group(2)!]).toList();
          slots = sp.isNotEmpty ? sp : [[g('tStart'), g('tEnd')]];
          // the Break box holds the break typed (a split's saved break also holds the gaps between its times)
          final brk = asNum(e['tBrk']);
          t('brk').text = brk == null ? '' : '${(brk - _gaps(slots)).clamp(0, 100000)}'.replaceAll(RegExp(r'\.0$'), '');
          if (t('brk').text == '0' && slots.length > 1) t('brk').clear();
        } else {
          slots = [[g('tStart'), g('tEnd')]];
        }
        final iw = (e['itemWork'] as Map?) ?? {};
        for (final it in items) {
          if (!it.rest && asNum(iw[it.name]) != null) t('it:${it.name}').text = '${asNum(iw[it.name])}';
        }
        final ot = '${iw['_otT'] ?? ''}'.split('-');      // (3.225.0, update-357) its overtime From – To
        if (ot.length == 2 && ot[0].isNotEmpty) {
          t('otA').text = ot[0];
          t('otB').text = ot[1];
          otOpen = true;
        }
        dayItem = '${iw['_day'] ?? ''}';
        _pickFromTyped();
        atts
          ..clear()
          ..addAll(attList(e['att']));
        att0 = attShas(atts);
      });
      _was = jsonEncode(_change());      // (3.148.0)
      if (atts.isNotEmpty) _attLinks();
    } catch (e) {
      if (mounted) {
        setState(() {
          loadingP = false;
          pErr = errText(e);
        });
      }
    }
  }

  /// (3.34.0) the links of the entry's files (15 minutes), for their pictures
  Future<void> _attLinks() async {
    try {
      final r = ((await SessionScope.read(context).api.call('getLogAttachments', [{'key': widget.editKey}])) as Map).cast<String, dynamic>();
      final urls = {for (final f in attList(r['files'])) f.sha: f.url};
      if (!mounted) return;
      setState(() {
        for (final f in atts) {
          if ((urls[f.sha] ?? '').isNotEmpty) f.url = urls[f.sha]!;
        }
      });
    } catch (_) {/* the tiles show without their pictures */}
  }

  /// Minutes between the times of a split (as the web: slotsGap).
  int _gaps(List<List<String>> sl) {
    int? cur;
    int? first;
    var mins = 0;
    for (final x in sl) {
      final a = _min(x[0]), b = _min(x[1]);
      if (a == null || b == null) return 0;
      var d = b - a;
      if (d <= 0) d += 1440;
      var at = a;
      if (cur != null) {
        while (at < cur) {
          at += 1440;
        }
      }
      first ??= at;
      cur = at + d;
      mins += d;
    }
    return first == null ? 0 : (cur! - first) - mins;
  }

  // ---------- the totals of the entry ----------
  num? get workKm => hasKm(way) && n('ckm') != null && n('okm') != null ? ((n('ckm')! - n('okm')!) * 100).round() / 100 : (off ? n('estKm') : null);
  num? get workHr => hasHr(way) && n('chr') != null && n('ohr') != null ? ((n('chr')! - n('ohr')!) * 100).round() / 100 : (off ? n('estHr') : null);
  num? get timeHrs => way == 'Time' ? slotsHrs(slots, v('brk')) : null;
  /// (3.224.0, Mechanical update-355) a vehicle with "Overtime" ticked in Asset Master, by KM, alone in its shift (not added to a saved entry,
  /// not one of several rows, a reading): the hours of the entry are the overtime typed in its BOQ's works per hour – the web's otOn.
  bool get _ot => (machine?.otOn(way) ?? false) && addTo == null && !off && !_multi;
  /// (3.277.0, Mechanical update-398) every other way (Hrs, Time, trips, day): its overtime apart from the entry's own hours.
  bool get _otAp => (machine?.otApartOn(way, p?['boqHr'] == true) ?? false) && addTo == null && !off && !_multi;
  bool get _multi => editing && (p?['itemParts'] as List?) != null && (p!['itemParts'] as List).length > 1;
  num get _otTyped => ((_of('hr').where((i) => !i.rest).fold<num>(0, (a, i) => a + ((asNum(v('it:${i.name}')) ?? 0) > 0 ? asNum(v('it:${i.name}'))! : 0))) * 100).round() / 100;

  /* (3.225.0, Mechanical update-357 – his words: "over time user fkt time fill krel baki tr auto asel"; his approved picture Overtime_5) ITS
   * OVERTIME AS ITS FROM – TO: "+ Overtime" under the KM reading – only its From and To are typed (past midnight = the next day); the hours
   * are worked out, its BOQ's ONLY work per hour takes them by itself (shown, not typed); sent as "_otT" with its works – the server works
   * the hours out again (otByTime_). An entry saved before with its hours typed (update-355) keeps them typed until a From – To is given. */
  bool otOpen = false;
  bool get _otShown => (_ot || _otAp) && (otOpen || v('otA').isNotEmpty || v('otB').isNotEmpty);
  Map get _iw => editing ? ((p?['itemWork'] as Map?) ?? const {}) : const {};
  bool get _otOld => editing && (asNum(_iw['_ot']) ?? 0) > 0 && '${_iw['_otT'] ?? ''}'.isEmpty;
  bool get _hadOtT => editing && '${_iw['_otT'] ?? ''}'.isNotEmpty;
  /// its From – To as the server takes it ("19:30-22:30"), '' = none (or not both / the same)
  String get _otT => _otShown && v('otA').isNotEmpty && v('otB').isNotEmpty && v('otA') != v('otB') ? '${v('otA')}-${v('otB')}' : '';
  num get _otH => _otT.isEmpty ? 0 : (slotHrs(v('otA'), v('otB')) ?? 0);
  /// the hours of this entry by KM: its From – To; an entry of before: what was typed
  num get _otHrs => _otT.isNotEmpty ? _otH : (_otOld ? _otTyped : 0);
  /// its ONLY work per hour fills by itself (several: typed as shares; an entry of before: typed until a From – To is given)
  bool get _otAuto => _ot && !(_otOld && _otT.isEmpty) && _of('hr').where((i) => !i.rest).length == 1;
  String? _otProblem() {
    if (!_otShown) return null;
    final a = v('otA'), b = v('otB');
    if (a.isEmpty && b.isEmpty) return null;
    if (a.isEmpty || b.isEmpty) return 'Overtime: type both its From and its To (or press × – no overtime).';
    if (a == b) return 'Overtime: its From and To are the same – type when it ended.';
    return null;
  }

  Future<void> _pickOtTime(String k) async {
    final cur = _min(v(k));
    final tm = await showTimePicker(context: context, initialTime: cur == null ? TimeOfDay(hour: k == 'otA' ? 18 : 20, minute: 0) : TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (tm != null && mounted) setState(() => t(k).text = '${_two(tm.hour)}:${_two(tm.minute)}');
  }

  num total(String kind) => switch (kind) {
        'hr' => _ot ? _otHrs : (way == 'Time' ? timeHrs : workHr) ?? 0,
        'km' => workKm ?? 0,
        _ => way == 'Trip' || needs.tripAll ? (n('trip') ?? 0) : (asNum(p?['trip']) ?? 0),
      };

  // ---------- Item-wise BOQ (pick one work for the whole entry, or split it) ----------
  List<_Item> _of(String kind) => items.where((i) => i.kind == kind).toList();

  void _pickFromTyped() {
    for (final k in ['hr', 'km', 'trip']) {
      final its = _of(k);
      if (its.length < 2 || (k == 'hr' && _ot)) continue;
      final typed = its.where((i) => !i.rest && (asNum(v('it:${i.name}')) ?? 0) > 0).toList();
      final tot = total(k);
      final rest = its.where((i) => i.rest).toList();
      pick[k] = typed.isEmpty ? (rest.isNotEmpty ? rest.first.name : '_split') : typed.length == 1 && tot > 0 && (asNum(v('it:${typed.first.name}'))! - tot).abs() < .005 ? typed.first.name : '_split';
    }
  }

  Map<String, dynamic>? _itemsOut() {
    if (items.isEmpty) return (_ot || _otAp) && (_otT.isNotEmpty || _hadOtT) ? {if (_otT.isNotEmpty) '_otT': _otT} : null;      // (3.225.0, update-357) a BOQ with no items: its From – To alone ({} = taken off)
    if (way == 'Holiday' || way == 'Breakdown') return null;
    final o = <String, dynamic>{};
    for (final k in ['hr', 'km', 'trip']) {
      final its = _of(k);
      if (its.isEmpty || way == 'Idle') continue;
      final pk = pick[k] ?? '', tot = total(k);
      for (final it in its.where((i) => !i.rest)) {
        if (k == 'hr' && _otAuto) {
          o[it.name] = _otH > 0 ? _otH : '';      // (update-357) by itself, from its From – To
        } else if (its.length > 1 && pk != '_split' && !(k == 'hr' && _ot)) {
          o[it.name] = pk == it.name && tot > 0 ? tot : '';
        } else {
          o[it.name] = asNum(v('it:${it.name}')) ?? '';
        }
      }
    }
    final days = _of('day');
    if (days.length > 1) o['_day'] = dayItem.isNotEmpty ? dayItem : days.first.name;
    if (_otT.isNotEmpty) o['_otT'] = _otT;      // (3.225.0, update-357) its overtime From – To
    return o;
  }

  String? _itemProblem() {
    if (items.isEmpty || way == 'Holiday' || way == 'Breakdown' || way == 'Idle') return null;
    for (final k in ['hr', 'km', 'trip']) {
      final its = _of(k);
      if (k == 'hr' && _ot) continue; // (update-355) its overtime: typed, no work to pick
      if (its.length > 1 && (pick[k] ?? '').isEmpty && !editing) return 'Pick the work of this entry (${its.map((i) => i.name).join(' / ')})${addTo == null ? ' – or Split' : ''}.';
      final add = addTo;
      if (add != null && its.length > 1 && '${add['kind']}' == k) {
        if (pick[k] == '_split') return 'This entry is added to the saved one as its next work – it is ONE work: press ${its.map((i) => i.name).join(' / ')} (not Split).';
        if (add['sameOk'] != true && '${add['lastWork'] ?? ''}'.isNotEmpty && pick[k] == '${add['lastWork']}') return 'Same work as the saved entry\'s last work (${add['lastWork']}) – press the other work, or change the saved entry in Edit Log Book.';
      }
      if (its.length > 1 && pick[k] == '_split') {
        final sum = its.where((i) => !i.rest).fold<num>(0, (a, i) => a + (asNum(v('it:${i.name}')) ?? 0));
        if (sum > total(k) + .005) return 'The works typed (${fmtNum(sum)} ${kItemWord[k]}) are more than the entry (${fmtNum(total(k))} ${kItemWord[k]}).';
      }
    }
    return null;
  }

  // ---------- pickers ----------
  Future<void> _pickDate() async {
    final s = SessionScope.read(context);
    // (3.62.1, update-187) a user: today or yesterday – the Admin and the Super Admin any day
    final low = s.entryFirst(log: true, page: 'Log Book') ?? DateTime(2024), top = s.today.isNotEmpty ? parseKey(s.today) : DateTime.now(), at = parseKey(date);
    final d = await showDatePicker(context: context, initialDate: at.isBefore(low) ? low : (at.isAfter(top) ? top : at), firstDate: low, lastDate: top);
    if (d == null) return;
    setState(() => date = dateKey(d));
    _prefill();
  }

  Future<void> _pickMachine() async {
    final m = await showSheet<Machine>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => MachinePicker(date: date));
    if (m == null || !mounted) return;
    if (m.waterTanker) {
      toast(context, '${m.id} is a water tanker – its trips are entered in "Water tanker – trip by trip".', bad: true);
      return;
    }
    setState(() {
      machine = m;
      p = null;
      way = m.logWay();      // (3.1.9) by itself (the last entry's way follows with the server's figures)
      _clearFigures();
    });
    _prefill();
  }

  Future<void> _time(int i, int j) async {
    final cur = _min(slots[i][j]);
    final tm = await showTimePicker(context: context, initialTime: cur == null ? const TimeOfDay(hour: 8, minute: 0) : TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (tm != null) setState(() => slots[i][j] = '${_two(tm.hour)}:${_two(tm.minute)}');
  }

  // ---------- save ----------
  String? _check() {
    if (machine == null) return 'Pick the machinery.';
    if (p == null) return pErr.isNotEmpty ? pErr : 'Wait – the figures of this machinery are being read.';
    if (way.isEmpty) return 'Pick "Measured by" (KM / Hrs / Time / Trip / Day / Idle / Holiday / Breakdown).';
    if (hasKm(way) && v('ckm').isEmpty) return 'Enter the Close KM reading.';
    if (hasHr(way) && v('chr').isEmpty) return 'Enter the Close hour meter reading.';
    if ((workKm ?? 0) < 0 || (workHr ?? 0) < 0) return 'Close is less than Start.';
    if (way == 'Time' && slots.any((x) => x[0].isEmpty || x[1].isEmpty)) return 'Enter the From and To time${slots.length > 1 ? ' in every time line' : ''}.';
    if (way == 'Trip' && !((n('trip') ?? 0) > 0)) return 'Enter the number of trips.';
    if (off && v('meterNote').isEmpty) return 'Say why there is no reading (e.g. meter not working).';
    if (newMeter && v('meterNote').isEmpty) return 'Say why the meter is new (e.g. meter changed).';
    return _otProblem() ?? _itemProblem();
  }

  num? _num(String k) => v(k).isEmpty ? null : asNum(v(k));

  Map<String, dynamic> _row() {
    final tripOn = way == 'Trip' || (needs.tripAll && !status);
    return {
      'date': date, 'shift': shift, 'half': half && addTo == null, 'no': machine!.id, 'mode': way, if (addTo != null) 'add': 1,
      'openingKm': hasKm(way) ? (_num('okm') ?? '') : '', 'closingKm': hasKm(way) ? (_num('ckm') ?? '') : '',
      'openingHr': hasHr(way) ? (_num('ohr') ?? '') : '', 'closingHr': hasHr(way) ? (_num('chr') ?? '') : '',
      'tStart': way == 'Time' || (way == 'Trip' && needs.tripTime) ? slots.first[0] : '',
      'tEnd': way == 'Time' ? slots.last[1] : (way == 'Trip' && needs.tripTime ? slots.first[1] : ''),
      if (way == 'Time') 'tSlots': slots,
      'tBreak': way == 'Time' ? (_num('brk') ?? '') : '',
      'trip': tripOn ? (_num('trip') ?? '') : '',
      'challan': way.isNotEmpty && !status ? v('challan') : '',
      'remark': v('part'),
      'openingDiesel': p?['first'] == true ? (_num('odsl') ?? '') : '',
      'chFrom': v('chFrom'), 'chTo': v('chTo'), 'work': v('work'), 'debitTo': v('debitTo'), 'debitRate': v('debitRate'),
      'estKm': off ? v('estKm') : '', 'estHr': off ? v('estHr') : '', 'meterNote': off || newMeter ? v('meterNote') : '', 'meter': newMeter ? 'new' : '',
      if (_itemsOut() != null) 'items': _itemsOut(),
      if (atts.isNotEmpty) 'attachments': [for (final f in atts) f.ref],      // (3.34.0) added to what the entry has
    };
  }

  /// (Mechanical update-145) the version of the entry when it was opened for a change.
  String _ver = '';
  String _was = ''; // (3.148.0) the change as it was opened – another machinery is picked only with nothing else changed

  /// (3.148.0, Mechanical update-269) a change of the entry: another machinery picked = the entry moves there (by itself – the other
  /// changes are made on the moved entry); only the Log Book moves, its diesel stays.
  Future<void> _moveTo() async {
    if (jsonEncode(_change()) != _was) {
      setState(() => err = tr('Change the machinery number by itself: save or undo the other changes first, then pick the right machinery.'));
      return;
    }
    final to = await showSheet<Machine>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => MachinePicker(date: date));
    if (to == null || !mounted || to.id == machine?.id) return;
    final e = p ?? {};
    if (await moveLogEntries(context, [{...e, 'key': widget.editKey, 'no': machine?.id ?? '${e['no'] ?? ''}', 'date': date, 'shift': shift, 'ver': _ver}], to) && mounted) Navigator.pop(context, true);
  }

  /// (3.34.0, Mechanical update-153) the entry's photos / PDFs (sent when it is saved) and – a change – what it had when opened
  final List<AttFile> atts = [];
  List<String> att0 = [];
  bool get _attChanged => attShas(atts).join(',') != att0.join(',');

  Map<String, dynamic> _change() {
    final km = hasKm(way), hr = hasHr(way);
    return {
      if (_ver.isNotEmpty) 'ver': _ver,
      'openingKm': km ? (_num('okm') ?? '') : '', 'closingKm': km ? (_num('ckm') ?? '') : '', 'openingHr': hr ? (_num('ohr') ?? '') : '', 'closingHr': hr ? (_num('chr') ?? '') : '',
      'openingDiesel': p?['first'] == true ? (_num('odsl') ?? '') : '',
      'chFrom': v('chFrom'), 'chTo': v('chTo'), 'work': v('work'), 'debitTo': v('debitTo'), 'debitRate': v('debitRate'),
      if (off) ...{'estKm': v('estKm'), 'estHr': v('estHr'), 'meterNote': v('meterNote')},
      'tStart': way == 'Time' ? slots.first[0] : '', 'tEnd': way == 'Time' ? slots.last[1] : '',
      if (way == 'Time') 'tSlots': slots,
      'tTimes': way == 'Time' ? slots.map((x) => '${x[0]} – ${x[1]}').join(', ') : '',
      'tBreak': way == 'Time' ? v('brk') : '', 'trip': way == 'Trip' ? v('trip') : '', 'challan': status ? '' : v('challan'),
      if (_itemsOut() != null) 'items': _itemsOut(),
      // (3.34.0) the files changed: the whole list, and what it had when it was opened (changed by someone else since → refused)
      if (_attChanged) ...{'attachments': [for (final f in atts) f.ref], 'attWas': att0},
    };
  }

  Future<void> _save() async {
    final bad = _check();
    if (bad != null) {
      setState(() => err = bad);
      HapticFeedback.mediumImpact();
      return;
    }
    final s = SessionScope.read(context);
    FocusScope.of(context).unfocus();
    if (atts.any((f) => f.state == 'make')) {
      setState(() => err = 'Wait a moment – a photo is being made ready.');
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    // (3.34.0) the files not sent yet go first (each kept once by the server); the entry is saved only when all are kept
    if (atts.any((f) => f.state != 'ok')) {
      final bad = await attSendAll(s.api, atts, () {
        if (mounted) setState(() {});
      });
      if (bad.isNotEmpty) {
        if (mounted) {
          setState(() {
            busy = false;
            err = bad;
          });
        }
        return;
      }
    }
    Map<String, dynamic>? keepBody;
    try {
      if (!mounted) return;
      if (editing) {
        // (Mechanical update-315) a Start changed above the Close before it: its reason; a later entry's Start: confirmed first
        final ch = _change()..['startAware'] = true;
        final rs = await startSave(context, () async {
          final r = await s.api.call('updateLogRow', [widget.editKey, ch], true);
          return r is Map ? r.cast<String, dynamic>() : <String, dynamic>{'ok': true};
        }, (o, need) => ch.addAll(o));
        if (!mounted) return;
        if (rs == null || rs['ok'] == false) {
          setState(() {
            busy = false;
            err = rs == null ? 'Not saved.' : '${rs['msg'] ?? 'Not saved.'}';
          });
          return;
        }
        toast(context, bi(tr('Log Book of ${machine?.id} (${showDate(date)}) updated.'), 'बदल जतन झाला.'));
        Navigator.pop(context, true);
        return;
      }
      // (Mechanical update-315) the Start typed above the Close the form was opened with: its reason first – the entry carries it
      // (also when it is kept on the phone); then the server's own questions, if it has any
      final row = _row();
      final body = <String, dynamic>{'rows': [row], 'startAware': true};
      final gp = addTo != null || p?['startOpen'] == true || p?['startFree'] == true // (Mechanical update-370 / 356) the server takes this Start as typed
          ? const <Map<String, dynamic>>[]
          : startGapOf(newMeter: newMeter, lastKm: hasKm(way) ? asNum(p?['openingKm']) : null, startKm: hasKm(way) ? _num('okm') : null, lastHr: hasHr(way) ? asNum(p?['openingHr']) : null, startHr: hasHr(way) ? _num('ohr') : null,
              prevDate: '${p?['prevDate'] ?? ''}', prevShift: '${p?['prevShift'] ?? ''}');
      if (gp.isNotEmpty) {
        final a = await askStartReason(context, gp);
        if (!mounted) return;
        if (a == null) {
          setState(() => busy = false);
          return;
        }
        row.addAll(a);
      }
      keepBody = body;
      final res0 = await startSave(context, () async => ((await s.api.call('saveLogRows', [body], true)) as Map).cast<String, dynamic>(), (o, need) {
        if (o['moveNext'] == true) {
          body.addAll(o);
        } else {
          row.addAll(o);
        }
      });
      if (!mounted) return;
      if (res0 == null) {
        setState(() => busy = false);
        return;
      }
      final res = res0;
      if (res['ok'] == false) {
        final errs = (res['errors'] as List? ?? []).whereType<Map>().map((x) => '${x['msg'] ?? ''}'.replaceFirst(RegExp(r'^Error:\s*'), '')).where((x) => x.isNotEmpty).toList();
        setState(() {
          busy = false;
          err = 'Nothing saved – ${errs.isEmpty ? 'check the entry' : errs.join('\n')}';
        });
        return;
      }
      savedOne = true;
      lastAdded = asNum(res['added']) ?? 0;
      _pendAt = null;
      _draft?.clear();
      draftAt = '';
      HapticFeedback.lightImpact();
      setState(() => busy = false);
      await _savedSheet();
    } catch (e) {
      // (3.1.7) no network: a NEW entry may be kept on the phone and sent by itself later (with the same save number)
      if (mounted && !editing && e is ApiError && await offerKeep(context, e)) {
        _draft?.clear();
        await s.keepEntry('saveLogRows', [keepBody ?? {'rows': [_row()]}], e.rid, '${tr('Log Book')} · ${showDate(date)} · ${machine?.id ?? ''} · ${tr(shift)}');
        if (!mounted) return;
        toast(context, Api.keptMsg);
        Navigator.pop(context, true);
        return;
      }
      if (mounted && isSent(e)) {
        // (update-114) sent for verification: nothing saved yet – told in green; the form closes
        HapticFeedback.lightImpact();
        _draft?.clear();
        toast(context, errText(e));
        Navigator.pop(context, true);
        return;
      }
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  Future<void> _savedSheet() async {
    final s = SessionScope.read(context), byMachine = s.pref('lbMode') == 'mach', m = machine!;
    final next = await showSheet<String>(
      context: context,
      showDragHandle: false,
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (_, x, ch) => Transform.scale(scale: x, child: ch),
              child: Container(width: 74, height: 74, decoration: const BoxDecoration(color: C.blueSoft, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: C.blue, size: 44)),
            ),
          ),
          const SizedBox(height: 12),
          const TwoLang('Log Book saved', 'नोंद झाली', size: 21, weight: FontWeight.w600, align: CrossAxisAlignment.center),
          const SizedBox(height: 6),
          Text('${m.id} · ${showDate(date)} · $shift · ${workText({'mode': way, 'wkm': workKm, 'whr': way == 'Time' ? timeHrs : _ot && _otHrs > 0 ? _otHrs : workHr, 'trip': n('trip')})}', textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontWeight: FontWeight.w500)),
          // (3.31.2 – update-143) it went into the entry already saved for this shift, as its next work
          if (lastAdded > 0) ...[
            const SizedBox(height: 6),
            const TwoLang('Added to the entry already saved for this shift', 'या shift च्या आधीच्या entry मध्ये जोडली', size: 13.5, color: C.blue, align: CrossAxisAlignment.center),
          ],
          const SizedBox(height: 20),
          for (final o in byMachine ? ['date', 'machine'] : ['machine', 'date'])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: o == 'machine'
                  ? FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: C.brand, minimumSize: const Size.fromHeight(52)), onPressed: () => Navigator.pop(c, 'machine'), icon: const Icon(Icons.add_rounded), label: Text('Next machinery – ${showDate(date)}'))
                  : OutlinedButton.icon(onPressed: () => Navigator.pop(c, 'date'), icon: const Icon(Icons.skip_next_outlined), label: Text('Next date – ${m.id}')),
            ),
          TextButton(onPressed: () => Navigator.pop(c, 'done'), child: const Text('Done')),
        ]),
      ),
    );
    if (!mounted) return;
    if (next == 'machine') {
      setState(() {
        machine = null;
        p = null;
        way = '';
        half = false;
        _clearFigures();
        for (final k in ['chFrom', 'chTo', 'work', 'debitTo', 'debitRate']) {
          t(k).clear();
        }
      });
    } else if (next == 'date') {
      // one machinery: next shift / next date (as the web)
      final today = s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
      var d = date, sh = shift;
      if (shift == 'Day') {
        sh = 'Night';
      } else {
        d = dateKey(parseKey(date).add(const Duration(days: 1)));
        if (shift == 'Night') sh = 'Day';
      }
      if (d.compareTo(today) > 0) {
        toast(context, 'Log Book can be filled only up to today (${showDate(today)}).', bad: true);
        Navigator.pop(context, true);
        return;
      }
      setState(() {
        date = d;
        shift = sh;
        half = false;
        p = null;
        _clearFigures();
        for (final k in ['work', 'debitTo', 'debitRate']) {
          t(k).clear();
        }
      });
      _prefill();
    } else {
      Navigator.pop(context, true);
    }
  }

  // ---------- the screen ----------
  Widget _label(String en, [String mr = '']) => Padding(
        padding: const EdgeInsets.only(top: Sp.block, bottom: Sp.label, left: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Flexible(child: Text(en, mr: mr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          if (mr.isNotEmpty) MrLine('  $mr', style: const TextStyle(fontFamily: 'NotoDeva', fontSize: 13, color: C.muted)),
        ]),
      );

  Widget _chips(List<String> items, String value, ValueChanged<String> onPick, {bool enabled = true, List<Widget> extra = const []}) => Wrap(spacing: Sp.chips, runSpacing: 4, children: [
        for (final it in items)
          ChoiceChip(
            label: Text(it),
            selected: it == value,
            onSelected: enabled ? (_) => onPick(it) : null,
            showCheckmark: false,
            labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: it == value ? Colors.white : C.ink),
            selectedColor: it == 'Breakdown' ? C.badFill : C.brand,
            disabledColor: it == value ? C.brand : C.bg,
            backgroundColor: C.card,
            side: BorderSide(color: it == value ? Colors.transparent : C.line),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          ),
        ...extra,
      ]);

  Widget _num2(String a, String la, String b, String lb, {String unit = ''}) => Row(children: [
        Expanded(child: TextField(controller: t(a), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr(la), suffixText: unit))),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward_rounded, color: C.faint)),
        Expanded(child: TextField(controller: t(b), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr(lb), suffixText: unit))),
      ]);

  Widget _field(String k, String hint, {TextInputType? kb, IconData? icon}) => TextField(controller: t(k), keyboardType: kb, onChanged: (_) => setState(() {}), decoration: InputDecoration(hintText: tr(hint), prefixIcon: icon == null ? null : Icon(icon)));

  Widget _timeBox(int i, int j) => Expanded(
        child: AmPm(Press(
          onTap: () => _time(i, j),
          radius: 16,
          shadow: false,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(children: [
            Icon(j == 0 ? Icons.play_circle_outlined : Icons.stop_circle_outlined, color: C.blue, size: 20),
            const SizedBox(width: 8),
            Text(slots[i][j].isEmpty ? (j == 0 ? 'From' : 'To') : slots[i][j], style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: slots[i][j].isEmpty ? C.faint : C.ink)),
          ]),
        ), slots[i][j]),      // (3.209.0) 01:30 PM under it
      );

  /// (3.225.0, Mechanical update-357 – picture Overtime_5) "+ Overtime" → From | To (each with its AM / PM), "= 4 hr", ×.
  Widget _otBlock() {
    Widget box(String k, String lb) => Expanded(
          child: AmPm(Press(
            key: Key('lg-ot-$k'),
            onTap: () => _pickOtTime(k),
            radius: 16,
            shadow: false,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(children: [
              Icon(k == 'otA' ? Icons.play_circle_outlined : Icons.stop_circle_outlined, color: C.blue, size: 20),
              const SizedBox(width: 8),
              Flexible(child: Text(v(k).isEmpty ? lb : v(k), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: v(k).isEmpty ? C.faint : C.ink))),
            ]),
          ), v(k)),
        );
    if (!_otShown) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(key: const Key('lg-ot-add'), onPressed: () => setState(() => otOpen = true), icon: const Icon(Icons.add_rounded), label: const Text('Overtime')),
        ),
      );
    }
    final bad = _otProblem();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _label('Overtime', 'ओव्हरटाइम'),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        box('otA', 'From'),
        const SizedBox(width: 8),
        box('otB', 'To'),
        IconButton(
          key: const Key('lg-ot-rem'),
          tooltip: tr('No overtime on this entry'),
          onPressed: () => setState(() {
            t('otA').clear();
            t('otB').clear();
            otOpen = false;
          }),
          icon: const Icon(Icons.close_rounded, color: C.muted),
        ),
      ]),
      if (_otH > 0) Padding(padding: const EdgeInsets.only(top: 6, left: 2), child: Text('= ${fmtNum(_otH)} hr overtime', key: const Key('lg-ot-h'), style: const TextStyle(fontWeight: FontWeight.w600, color: C.amber))),
      if (bad != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(bad, style: const TextStyle(fontSize: 13, color: C.red))),
    ]);
  }

  Widget _items() {
    if (items.isEmpty || way.isEmpty || way == 'Holiday' || way == 'Breakdown') return const SizedBox.shrink();
    final out = <Widget>[];
    if (way != 'Idle') {
      for (final k in ['hr', 'km', 'trip']) {
        final its = _of(k);
        if (its.isEmpty) continue;
        final ot = k == 'hr' && _ot; // (update-355) its overtime: a box for each work per hour, nothing to pick
        final pk = ot ? '_split' : pick[k] ?? '';
        if (its.length > 1 && !ot) {
          out.add(Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Work (${kItemWord[k]}) – ${fmtNum(total(k))} ${kItemWord[k]}', style: const TextStyle(fontSize: 13, color: C.muted))));
          out.add(_chips([...its.map((i) => i.name), if (addTo == null) 'Split'], pk == '_split' ? 'Split' : pk, (x) => setState(() => pick[k] = x == 'Split' ? '_split' : x), enabled: true));
        }
        if (its.length == 1 || pk == '_split') {
          for (final it in its.where((i) => !i.rest)) {
            if (ot && _otAuto) {      // (3.225.0, update-357) by itself, from its From – To – not typed
              out.add(Padding(
                padding: const EdgeInsets.only(top: 8),
                child: InputDecorator(
                  key: Key('lg-ot-auto-${it.name}'),
                  decoration: InputDecoration(labelText: tr(it.name), suffixText: kItemWord[k], helperText: tr('From the overtime From – To – not typed'), filled: true),
                  child: Text(_otH > 0 ? fmtNum(_otH) : '–', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ));
              continue;
            }
            out.add(Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextField(controller: t('it:${it.name}'), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr(it.name), suffixText: kItemWord[k])),
            ));
          }
          final rest = its.where((i) => i.rest).toList();
          if (ot && _otHrs > 0) out.add(_work('${fmtNum(_otHrs)} hr OT'));
          if (rest.isNotEmpty && pk == '_split' && !ot) {
            final typed = its.where((i) => !i.rest).fold<num>(0, (a, i) => a + (asNum(v('it:${i.name}')) ?? 0));
            out.add(Padding(padding: const EdgeInsets.only(top: 6), child: Text('${rest.first.name}: ${fmtNum((total(k) - typed).clamp(0, 1e9))} ${kItemWord[k]} (the rest)', style: const TextStyle(fontSize: 13, color: C.muted))));
          }
        }
        out.add(const SizedBox(height: 10));
      }
    }
    final days = _of('day');
    if (days.length > 1) {
      out.add(const Text('Day item', style: TextStyle(fontSize: 13, color: C.muted)));
      out.add(const SizedBox(height: 6));
      out.add(_chips(days.map((i) => i.name).toList(), dayItem.isNotEmpty ? dayItem : days.first.name, (x) => setState(() => dayItem = x)));
    }
    if (out.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_label('Items (BOQ)', 'कामे'), ...out]);
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final m = machine;
    final fmt = needs;
    final ways = m == null ? <String>[] : [...m.modes, if (_otTime) 'Time', ...kDayStatus, if (m.modes.any((w) => hasKm(w) || hasHr(w))) kNoReading];      // (update-349: Time for its overtime)
    final canNewMeter = !editing && p != null && !off && (hasKm(way) || hasHr(way)) && !((hasKm(way) && p!['firstKm'] == true) || (hasHr(way) && !hasKm(way) && p!['firstHr'] == true));
    final multiRows = editing && (p?['itemParts'] as List?) != null && (p!['itemParts'] as List).length > 1;
    if (_draftReady) _draft?.put(_snap());
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, savedOne);
      },
      child: Scaffold(
        // (3.97.0, his design 2) the Log Book's own colour on its entry form
        appBar: toneBar(Tone.logbook, actions: withAsk(),
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context, savedOne)),
          titleSpacing: 0,
          title: Row(children: [
            const PicDisc('notebook'),
            const SizedBox(width: 10),
            Expanded(child: TwoLang(editing ? 'Change Log Book' : 'New Log Book entry', 'लॉगबुक नोंद', size: 19, weight: FontWeight.w600, color: Colors.white)),
          ]),
        ),
        // (3.99.0) the steps stay at the top while the form scrolls
        body: PinTop(
          top: editing
                    ? null : Builder(builder: (_) {
                  final read = m != null && way.isNotEmpty && (status || off || ((!hasKm(way) || t('ckm').text.trim().isNotEmpty) && (!hasHr(way) || t('chr').text.trim().isNotEmpty)));
                  final ok = [m != null, read, status || t('work').text.trim().isNotEmpty];
                  var done = 0;
                  while (done < ok.length && ok[done]) {
                    done++;
                  }
                  return StepBar(steps: const [('Machinery', 'यंत्र'), ('Reading', 'रीडिंग'), ('Work', 'काम'), ('Save', 'सेव्ह')], done: done, color: Tone.logbook.b);
                }),
          child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (editing && loadingP && p == null) ...[const SizedBox(height: 20), const Shimmer(height: 300)],
            if (!editing) const VerifyStrip(module: 'Log Book', margin: EdgeInsets.only(top: 12)),      // (3.1.11, update-118)
            // (3.31.0) the half-filled entry brought back
            if (!editing && draftAt.isNotEmpty && m != null) DraftLine(at: draftAt, onNew: _startNew),
            if (!editing || p != null) ...[
              _label('Date', 'तारीख'),
              Press(
                onTap: editing ? null : _pickDate,
                radius: 18,
                shadow: false,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  const Icon(Icons.calendar_month_outlined, color: C.blue),
                  const SizedBox(width: 12),
                  Expanded(child: Text(showDate(date), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                  if (date == s.today) const Pill('Today', color: C.blue, bg: C.blueSoft),
                ]),
              ),
              _label('Shift', 'पाळी'),
              // (3.31.0) ½ day in the same row of chips, the same gap and shape
              _chips(kLogShifts, shift, (x) {
                setState(() => shift = x);
                _prefill();
              }, enabled: !editing, extra: [
                FilterChip(
                  label: const Text('½ day'),
                  selected: half && addTo == null,
                  onSelected: editing || addTo != null ? null : (x) => setState(() => half = x),
                  selectedColor: C.brand,
                  checkmarkColor: Colors.white,
                  shape: const StadiumBorder(),
                  side: const BorderSide(color: C.track),
                  labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: chipWord),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                ),
              ]),
              _label('Machinery', 'यंत्र'),
              Press(
                key: const Key('lf-machine'),
                onTap: editing ? (p == null || (m?.waterTanker ?? false) ? null : _moveTo) : _pickMachine,      // (3.148.0) a change: another machinery = the entry moves
                radius: 18,
                shadow: false,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(width: 52, height: 52, decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(16)), alignment: Alignment.center, child: m == null ? const Icon(Icons.search_rounded, color: C.blue) : Pic(picOfType(m.type), size: 40)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: m == null
                        ? const TwoLang('Pick the machinery', 'यंत्र निवडा', color: C.muted)
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(m.id, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                            Text([m.kind, m.owner, if (m.lbFormat != 'A') 'Format ${m.lbFormat}'].where((e) => e.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13)),
                          ]),
                  ),
                  if (!editing) const Icon(Icons.unfold_more_rounded, color: C.muted),
                  if (editing && p != null && !(m?.waterTanker ?? false)) const Icon(Icons.swap_horiz_rounded, color: C.muted),
                ]),
              ),
              if (editing && p != null && !(m?.waterTanker ?? false))
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(bi('Made on the wrong machinery? Tap it and pick the right one – only this Log Book entry moves; its diesel stays.', 'चुकीच्या machinery वर केली? त्यावर दाबून बरोबर निवडा – फक्त ही Log Book नोंद जाते; diesel तिथेच राहते.', '\n'),
                      key: const Key('lf-move-note'), style: const TextStyle(fontSize: 13, color: C.muted, height: 1.3)),
                ),
              if (loadingP) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(minHeight: 3, color: C.tick, backgroundColor: C.blueSoft)),
              if (pErr.isNotEmpty) InfoLine(pErr, bad: true),
              if (p != null && !editing) ...[
                if ('${p!['problem'] ?? ''}'.isNotEmpty) InfoLine('${p!['problem']}', bad: true),
                if (addTo != null)      // (Mechanical update-362: a work added to a saved shift – the same date, machinery and work at another time – no "already saved" line; the web's "work N of this day")
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Text('Work ${(asNum(addTo!['rows']) ?? 1) + 1} of this ${shift == 'Night' ? 'night' : 'day'}',
                        key: const Key('lf-addto'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.blue)),
                  ),
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: C.blueSoft.withValues(alpha: .6), borderRadius: BorderRadius.circular(16)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p!['first'] == true ? 'First entry of this machinery' : 'Last entry: ${showDate('${p!['lastDate'] ?? ''}')} (${p!['lastShift'] ?? ''})', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.blue)),
                    Text('Diesel issued this ${shift == 'Full Day' ? 'date' : 'shift'}: ${fmtNum(asNum(p!['diesel']) ?? 0)} L${'${p!['dieselText'] ?? ''}'.isNotEmpty ? ' (${p!['dieselText']})' : ''}${addTo != null ? ' – already on the saved entry' : ''}', style: const TextStyle(fontSize: 13, color: C.blue)),
                  ]),
                ),
              ],
              if (m != null && (p != null)) ...[
                _label('Measured by', 'मोजणी'),
                _chips(ways, way, (x) {
                  setState(() {
                    way = x;
                    if (x == kNoReading) newMeter = false;
                    _startReadings();
                  });
                }, enabled: !editing),
              ],
              if (multiRows) const InfoLine('This shift has a row for each work – change its readings and works on the web (Edit Log Book).', icon: Icons.info_outlined),
              // ---------- the figures of the way picked ----------
              if (way.isNotEmpty && !multiRows) ...[
                if (hasKm(way)) ...[_label('KM reading', 'KM'), _num2('okm', 'Start', 'ckm', 'Close', unit: 'km'), if (workKm != null) _work('${fmtNum(workKm)} km')],
                if (_ot) _otBlock(),      // (3.225.0, Mechanical update-357) its overtime From – To
                if (hasHr(way)) ...[_label('Hour meter', 'तास'), _num2('ohr', 'Start', 'chr', 'Close', unit: 'hr'), if (workHr != null) _work('${fmtNum(workHr)} hr')],
                if (_otAp) _otBlock(),      // (3.277.0, Mechanical update-398) its overtime From – To, apart from its hours
                if (canNewMeter)
                  CheckboxListTile(
                    value: newMeter,
                    onChanged: (x) => setState(() {
                      newMeter = x == true;
                      if (newMeter) {
                        t('okm').clear();
                        t('ohr').clear();
                      } else {
                        _startReadings();
                      }
                    }),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('A NEW meter was fitted – its Start is typed here', style: TextStyle(fontSize: 14)),
                  ),
                if (way == 'Time') ...[
                  _label('Time', 'वेळ'),
                  for (var i = 0; i < slots.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        _timeBox(i, 0),
                        const SizedBox(width: 8),
                        _timeBox(i, 1),
                        SizedBox(width: 56, child: Text(slotHrs(slots[i][0], slots[i][1]) == null ? '' : '${fmtNum(slotHrs(slots[i][0], slots[i][1]))} hr', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, color: C.blue))),
                        if (slots.length > 1) IconButton(onPressed: () => setState(() => slots.removeAt(i)), icon: const Icon(Icons.close_rounded, color: C.red)),
                      ]),
                    ),
                  Row(children: [
                    TextButton.icon(
                      onPressed: () {
                        if (slots.last.any((x) => x.isEmpty)) {
                          toast(context, 'Fill the From and To above first, then add the next time.', bad: true);
                          return;
                        }
                        setState(() => slots.add(['', '']));
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add time (worked in parts)'),
                    ),
                    const Spacer(),
                    SizedBox(width: 120, child: TextField(controller: t('brk'), keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr('Break'), suffixText: 'min'))),
                  ]),
                  if (timeHrs != null) _work('${fmtNum(timeHrs)} hr in all'),
                ],
                if (way == 'Trip' || (fmt.tripAll && !status)) ...[_label('Trips', 'फेऱ्या'), _field('trip', 'Number of trips', kb: TextInputType.number, icon: Icons.repeat_outlined)],
                if (way == 'Trip' && fmt.tripTime) ...[
                  _label('In / Out time', 'वेळ'),
                  Row(children: [_timeBox(0, 0), const SizedBox(width: 8), _timeBox(0, 1)]),
                ],
                if (!status && (fmt.challan || way == 'Trip')) ...[_label('Challan No', 'चलन'), _field('challan', 'Challan No', icon: Icons.receipt_outlined)],
                if (fmt.part && !status) ...[_label('Particular', 'तपशील'), _field('part', 'Particular')],
                if (way == 'Day') const InfoLine('Worked – the day is counted (nothing to type).', icon: Icons.check_circle_outlined),
                if (status) InfoLine(way == 'Idle' ? 'Idle – no work (paid or not is chosen in the bill).' : '$way – not paid.', icon: Icons.info_outlined, bad: way != 'Idle'),
                if (off) ...[
                  _label('Estimated work of the day', 'अंदाजे काम'),
                  Row(children: [
                    if (_canK) Expanded(child: TextField(controller: t('estKm'), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr('est. km'), suffixText: 'km'))),
                    if (_canK && _canH) const SizedBox(width: 10),
                    if (_canH) Expanded(child: TextField(controller: t('estHr'), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr('est. hr'), suffixText: 'hr'))),
                  ]),
                  if (p?['avgWork'] is Map)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 2),
                      child: Text(
                          (p!['avgWork'] as Map)['src'] == 'own'
                              ? 'Proposed: its own average.'
                              : (p!['avgWork'] as Map)['src'] == 'type'
                                  ? 'No entry yet – proposed: the average of other ${machine?.type ?? 'machinery of its type'}.'
                                  : 'No history – type the work of the day.',
                          style: const TextStyle(fontSize: 13, color: C.muted)),
                    ),
                ],
                if (off || newMeter) ...[_label(off ? 'Why no reading?' : 'Why a new meter?', 'कारण'), _field('meterNote', off ? 'e.g. meter not working' : 'e.g. meter changed')],
                if (p?['first'] == true) ...[_label('Opening diesel (first entry)', 'सुरुवातीचे डिझेल'), _field('odsl', 'Litres in the tank at the start', kb: const TextInputType.numberWithOptions(decimal: true), icon: Icons.local_gas_station_outlined)],
                _items(),
                if (!fmt.noCh) ...[
                  // (3.177.0, 30-11-2026: "old log book madhe pn from to kadhun tak fkt ho sathi") a site of cars (Head Office): no chainage
                  if (!SessionScope.read(context).cardSite) ...[
                    _label('Chainage', 'चेनेज'),
                    Row(children: [Expanded(child: _field('chFrom', 'From')), const SizedBox(width: 10), Expanded(child: _field('chTo', 'To'))]),
                  ],
                ],
                _label('Work done', 'केलेले काम'),
                _field('work', 'Work done', icon: Icons.construction_outlined),
                _label('Debit to (party) – if charged to someone', 'डेबिट'),
                Row(children: [
                  Expanded(flex: 3, child: _field('debitTo', 'Party (leave empty if none)')),
                  const SizedBox(width: 10),
                  Expanded(flex: 2, child: TextField(controller: t('debitRate'), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(hintText: tr('Rate'), prefixText: '₹ '))),
                ]),
                // (3.34.0, Mechanical update-153) photos / PDF of the entry – sent and kept with it when it is saved
                _label('Attachments – photos or PDF', 'फोटो / PDF'),
                AttachStrip(files: atts, max: attMaxOf(s.siteRules), enabled: !busy, onChanged: () => setState(() {})),
              ],
              if (err.isNotEmpty) InfoLine(err, bad: true),
            ],
          ]),
        )),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(color: C.bg, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 12, offset: const Offset(0, -4))]),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: C.brand),
              onPressed: busy || multiRows ? null : _save,
              icon: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)) : const Icon(Icons.check_circle_outlined),
              label: Text(busy ? 'Saving…' : SessionScope.read(context).flowWill('Log Book', dates: [date]) ? 'Send to verification' : editing ? 'Save the change' : 'Save Log Book'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _work(String text) => Padding(
        padding: const EdgeInsets.only(top: 8, left: 2),
        child: Row(children: [const Icon(Icons.trending_up_outlined, size: 18, color: C.blue), const SizedBox(width: 6), Text('Work: $text', style: const TextStyle(fontWeight: FontWeight.w600, color: C.blue))]),
      );
}

// =====================================================================================================================
//  WATER TANKER – TRIP BY TRIP (Log Book Format I)
// =====================================================================================================================
class TankerScreen extends StatefulWidget {
  const TankerScreen({super.key, required this.date, this.no = '', this.editShift = '', this.editN = 0});
  final String date, no, editShift;
  final int editN; // a saved trip to change at once (from the Log Book list)
  @override
  State<TankerScreen> createState() => _TankerScreenState();
}

class _Trip {
  final c = TextEditingController(), ch = TextEditingController(), u = TextEditingController();
  String a = '', b = '';
  void dispose() {
    c.dispose();
    ch.dispose();
    u.dispose();
  }
}

class _TankerScreenState extends State<TankerScreen> {
  String date = '', shift = 'Day', info = '', err = '';
  Machine? tanker;
  Map<String, dynamic>? got; // getTankerTrips
  final trips = <_Trip>[_Trip()];
  bool busy = false;
  Map? editing; // (update-105) the saved trip being changed – its shift and n

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (date.isEmpty) {
      date = widget.date;
      shift = SessionScope.read(context).myShift(const ['Day', 'Night']); // (14-10-2026) Day / Night by the time; a saved trip opened to change keeps its own
      if (widget.no.isNotEmpty) {
        tanker = SessionScope.read(context).machine(widget.no);
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          await _load();
          if (!mounted || widget.editN <= 0) return;
          final t = (got?['trips'] as List? ?? []).whereType<Map>().where((x) => x['shift'] == widget.editShift && asNum(x['n']) == widget.editN).firstOrNull;
          if (t != null) _edit(t);
        });
      }
    }
  }

  /// A saved trip into the box above, to be changed (its shift too); Save changes only that trip.
  void _edit(Map t) {
    for (final x in trips) {
      x.dispose();
    }
    final n = _Trip();
    n.c.text = '${t['c'] ?? ''}';
    n.ch.text = '${t['ch'] ?? ''}';
    n.u.text = '${t['u'] ?? ''}';
    n.a = '${t['a'] ?? ''}';
    n.b = '${t['b'] ?? ''}';
    setState(() {
      editing = t;
      shift = t['shift'] == 'Night' ? 'Night' : 'Day';
      trips
        ..clear()
        ..add(n);
      err = '';
    });
  }

  void _editEnd() {
    for (final x in trips) {
      x.dispose();
    }
    setState(() {
      editing = null;
      trips
        ..clear()
        ..add(_Trip());
    });
  }

  @override
  void dispose() {
    for (final x in trips) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final m = tanker;
    if (m == null) return;
    final s = SessionScope.read(context);
    try {
      final r = ((await s.api.call('getTankerTrips', [m.id, date])) as Map).cast<String, dynamic>();
      if (!mounted) return;
      setState(() {
        got = r;
        info = ['Agency: ${(r['machine'] as Map?)?['owner'] ?? '–'}', '${r['problem'] ?? ''}', '${r['other'] ?? ''}'].where((e) => e.isNotEmpty).join('  |  ');
      });
    } catch (e) {
      if (mounted) setState(() => info = errText(e));
    }
  }

  Future<void> _time(_Trip t, bool first) async {
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (tm != null) setState(() => first ? t.a = '${_two(tm.hour)}:${_two(tm.minute)}' : t.b = '${_two(tm.hour)}:${_two(tm.minute)}');
  }

  Future<void> _save() async {
    final s = SessionScope.read(context), m = tanker;
    if (m == null) {
      setState(() => err = 'Pick the water tanker.');
      return;
    }
    final list = trips.where((t) => t.c.text.trim().isNotEmpty || t.a.isNotEmpty || t.b.isNotEmpty).toList();
    if (list.isEmpty) {
      setState(() => err = 'Type at least one trip.');
      return;
    }
    for (var i = 0; i < list.length; i++) {
      final t = list[i];
      if (t.c.text.trim().isEmpty || t.a.isEmpty || t.b.isEmpty) {
        setState(() => err = 'Trip ${i + 1}: enter the Challan No, the Dispatch and the Unload time.');
        return;
      }
      if (t.a == t.b) {
        setState(() => err = 'Trip ${i + 1}: the Dispatch and Unload time are the same.');
        return;
      }
    }
    setState(() {
      busy = true;
      err = '';
    });
    final ed = editing;
    if (ed != null) {
      final t = list.first;
      try {
        final r = ((await s.api.call('updateTankerTrip', [
          {'no': m.id, 'date': date, 'shift': ed['shift'], 'n': ed['n'], 'c': ed['c'], 'trip': {'c': t.c.text.trim(), 'a': t.a, 'b': t.b, 'ch': t.ch.text.trim(), 'u': t.u.text.trim()}, 'to': shift},
        ], true)) as Map).cast<String, dynamic>();
        if (!mounted) return;
        setState(() {
          got = r;
          busy = false;
        });
        _editEnd();
        toast(context, 'Trip changed – ${m.id}, ${showDate(date)} ($shift).');
      } catch (e) {
        if (mounted) {
          setState(() {
            busy = false;
            err = '${errText(e)}\nNothing was saved.';
          });
        }
      }
      return;
    }
    try {
      final r = ((await s.api.call('saveTankerTrips', [{'no': m.id, 'date': date, 'shift': shift, 'trips': [for (final t in list) {'c': t.c.text.trim(), 'a': t.a, 'b': t.b, 'ch': t.ch.text.trim(), 'u': t.u.text.trim()}]}], true)) as Map).cast<String, dynamic>();
      if (!mounted) return;
      for (final x in trips) {
        x.dispose();
      }
      setState(() {
        got = r;
        trips
          ..clear()
          ..add(_Trip());
        busy = false;
      });
      toast(context, '${r['added']} trip${r['added'] == 1 ? '' : 's'} saved – ${m.id}, ${showDate(date)} (${r['shift'] ?? shift}).');
    } catch (e) {
      if (mounted && isSent(e)) {
        // (update-114) sent for verification: the trips are emptied, the message in green
        for (final x in trips) {
          x.dispose();
        }
        setState(() {
          busy = false;
          err = errText(e);
          trips
            ..clear()
            ..add(_Trip());
        });
        return;
      }
      if (mounted) {
        setState(() {
          busy = false;
          err = '${errText(e)}\nNothing was saved.';
        });
      }
    }
  }

  Future<void> _delete(Map t) async {
    final s = SessionScope.read(context), m = tanker!;
    if (!await ask(context, 'Delete this trip?', '${m.id}, ${showDate(date)} (${t['shift']}): challan ${t['c']}${'${t['a']}'.isNotEmpty ? ', ${t['a']}–${t['b']}' : ''}.', yes: 'Delete', danger: true)) return;
    try {
      final r = ((await s.api.call('deleteTankerTrip', [{'no': m.id, 'date': date, 'shift': t['shift'], 'c': t['c']}], true)) as Map).cast<String, dynamic>();
      if (mounted) setState(() => got = r);
      if (editing != null && mounted) _editEnd();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final tankers = s.machines.where((m) => m.onSite(date) && m.waterTanker).toList();
    final saved = (got?['trips'] as List? ?? []).whereType<Map>().toList();
    final canEdit = s.canEdit('Log Book');
    return Scaffold(
      appBar: toneBar(Tone.logbook, titleSpacing: 0, title: const Row(children: [PicDisc('delivery_truck'), SizedBox(width: 10), Expanded(child: TwoLang('Water tanker – trips', 'टँकर – फेऱ्या', size: 19, weight: FontWeight.w600, color: Colors.white))]), actions: withAsk([const GuideButton('log')])),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 120), children: [
        const SizedBox(height: 8),
        const VerifyStrip(module: 'Log Book', margin: EdgeInsets.only(bottom: 8)),      // (3.1.11, update-118)
        Row(children: [
          Expanded(
            child: Press(
              onTap: () async {
                final low = s.entryFirst(log: true, page: 'Log Book') ?? DateTime(2024), at = parseKey(date);      // (3.62.1, update-187) a user: today or yesterday
                final d = await showDatePicker(context: context, initialDate: at.isBefore(low) ? low : at, firstDate: low, lastDate: parseKey(s.today));
                if (d != null) {
                  setState(() => date = dateKey(d));
                  if (editing != null) _editEnd();
                  _load();
                }
              },
              radius: 16,
              shadow: false,
              padding: const EdgeInsets.all(14),
              child: Row(children: [const Icon(Icons.calendar_month_outlined, color: C.blue), const SizedBox(width: 10), Text(showDate(date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))]),
            ),
          ),
          const SizedBox(width: 10),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'Day', label: Text('Day')), ButtonSegment(value: 'Night', label: Text('Night'))],
            selected: {shift},
            onSelectionChanged: (x) => setState(() => shift = x.first),
            showSelectedIcon: false,
          ),
        ]),
        const SizedBox(height: 12),
        if (tankers.isEmpty) const InfoLine('No water tanker yet – set a tanker\'s Log Book format to "Format I – Water tanker" (Master → Log Book Format).', bad: true),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in tankers)
            ChoiceChip(
              label: Text(m.id),
              selected: tanker?.id == m.id,
              onSelected: (_) {
                setState(() {
                  tanker = m;
                  got = null;
                });
                if (editing != null) _editEnd();
                _load();
              },
              selectedColor: C.brand,
              labelStyle: TextStyle(color: tanker?.id == m.id ? Colors.white : C.ink, fontWeight: FontWeight.w600),
              showCheckmark: false,
              shape: const StadiumBorder(),
            ),
        ]),
        if (info.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(info, style: const TextStyle(color: C.muted))),
        if (tanker != null) ...[
          const SizedBox(height: 16),
          SectionTitle('Saved trips – ${showDate(date)}', mr: 'जतन फेऱ्या'),
          if (saved.isEmpty) const Text('No trip saved for this date yet.', style: TextStyle(color: C.muted)),
          for (final (i, t) in saved.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Press(
                shadow: false,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  CircleAvatar(radius: 15, backgroundColor: C.blueSoft, child: Text('${i + 1}', style: const TextStyle(color: C.blue, fontWeight: FontWeight.w600, fontSize: 13))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(['${t['c'] ?? ''}'.isNotEmpty ? 'Challan ${t['c']}' : 'No challan', if ('${t['a'] ?? ''}'.isNotEmpty) '${t['a']}–${t['b']}'].join(' · '), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text([t['shift'], t['ch'], t['u'], if (t['old'] == 1 || t['old'] == true) 'entered before trip by trip'].where((e) => '${e ?? ''}'.isNotEmpty).join(' · '), style: const TextStyle(color: C.muted, fontSize: 13)),
                    ]),
                  ),
                  if (canEdit) IconButton(tooltip: tr('Change'), onPressed: () => _edit(t), icon: const Icon(Icons.edit_outlined, color: C.blue)),
                  if (canEdit) IconButton(tooltip: tr('Delete'), onPressed: () => _delete(t), icon: const Icon(Icons.delete_outlined, color: C.red)),
                ]),
              ),
            ),
          if (saved.isNotEmpty)
            Text('Day trips: ${saved.where((t) => t['shift'] != 'Night').length} · Night trips: ${saved.where((t) => t['shift'] == 'Night').length} · Total: ${saved.length}', style: const TextStyle(fontWeight: FontWeight.w600, color: C.blue)),
          if (canEdit) ...[
            const SizedBox(height: 18),
            if (editing case final ed?)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                decoration: BoxDecoration(color: C.amberSoft, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                child: Row(children: [
                  Expanded(child: Text('Changing trip ${ed['n']} of ${ed['shift']}${'${ed['c'] ?? ''}'.isNotEmpty ? ' – challan ${ed['c']}' : ''}', style: const TextStyle(fontWeight: FontWeight.w600))),
                  TextButton(onPressed: _editEnd, child: const Text('Cancel')),
                ]),
              )
            else
              const SectionTitle('New trips', mr: 'नवीन फेऱ्या'),
            for (final (i, t) in trips.indexed)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
                child: Column(children: [
                  Row(children: [
                    Text('Trip ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    if (trips.length > 1)
                      IconButton(
                        onPressed: () => setState(() {
                          trips.removeAt(i).dispose();
                        }),
                        icon: const Icon(Icons.close_rounded, color: C.red),
                      ),
                  ]),
                  const SizedBox(height: 8),
                  TextField(controller: t.c, decoration: InputDecoration(labelText: tr('Challan No'))),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: AmPm(OutlinedButton.icon(onPressed: () => _time(t, true), icon: const Icon(Icons.schedule_outlined), label: Text(t.a.isEmpty ? 'Dispatch' : t.a)), t.a)),
                    const SizedBox(width: 8),
                    Expanded(child: AmPm(OutlinedButton.icon(onPressed: () => _time(t, false), icon: const Icon(Icons.schedule_outlined), label: Text(t.b.isEmpty ? 'Unload' : t.b)), t.b)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: t.ch, decoration: InputDecoration(labelText: tr('Chainage'), hintText: tr('e.g. 12+500')))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: t.u, decoration: InputDecoration(labelText: tr('Use for'), hintText: tr('e.g. Curing')))),
                  ]),
                ]),
              ),
            if (editing == null) TextButton.icon(onPressed: () => setState(() => trips.add(_Trip())), icon: const Icon(Icons.add_rounded), label: const Text('Add a trip')),
          ],
        ],
        if (err.isNotEmpty) InfoLine(err, bad: true),
      ]),
      bottomNavigationBar: canEdit && tanker != null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: C.brand),
                  onPressed: busy ? null : _save,
                  icon: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)) : const Icon(Icons.check_circle_outlined),
                  label: Text(busy ? 'Saving…' : SessionScope.read(context).flowWill('Log Book', dates: [date]) ? 'Send to verification' : editing != null ? 'Save change' : 'Save trips'),
                ),
              ),
            )
          : null,
    );
  }
}
