/* THE APP AFTER SIGN-IN: four tabs at the bottom – Home · Entries · Reports · Me (picture 1–3). The tabs keep their place when
 * switched.
 * (3.31.0, asked 20-10-2026 with his picture) the bar at the bottom: green, rounded, the chosen tab in its own pill (Reports in
 * gold), the gold + in the middle – a new entry (only the ones he may add).
 * (3.31.0, asked 20-10-2026: "jewa mi entry madhun diesel issue sathi jatoy tewa back dabale ki entry madhe yeyla haw … ek back
 * mhanje ekach back ek step madhe") Back goes one step back, to where he came from: the Entries list from a diesel page, the tab
 * he came from; on Home a second Back within 3 s leaves the app (as before). */

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../core/kinds.dart';
import '../core/session.dart';
import '../ui/motion.dart';
import '../ui/push_back.dart';
import '../ui/scope.dart';
import '../ui/theme.dart';
import '../ui/float_bar.dart';
import '../ui/widgets.dart';
import 'breakdown.dart';
import 'entries.dart';
import 'forms.dart' show newEntry;
import 'home.dart';
import 'logbook.dart';
import 'me.dart';
import 'reports.dart';
import 'store.dart';
import 'assistant.dart' show shellEntries, shellReports;
import 'start_page.dart';
import '../ui/t.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  String tab = 'home';
  final _pb = GlobalKey<PushBackState>();

  /// (3.31.0) the tabs he came from – Back goes to them, one at a time
  final hist = <String>[];
  Session? _s;
  String entriesKind = '';
  int entriesOpen = 0;
  DateTime? lastBack;
  bool plusOpen = false; // (3.122.0) the gold + is turned to × while its list is open

  void _to(String t) {
    if (t == tab) return;
    hist.remove(t);
    hist.add(tab);
    tab = t;
    _s?.showing(t); // (update-155) the live sync's rhythm follows the tab on the screen
  }

  /// The Entries tab of a diesel page (issue / inward / transfer).
  void _entries(String k) {
    final s = _s ?? SessionScope.read(context);
    final diesel = kKinds.any((x) => s.canSee(x.module)) || s.canSee('Log Book');
    setState(() {
      entriesKind = k;
      entriesOpen++;
      if (diesel) _to('entries');
    });
  }

  @override
  void initState() {
    super.initState();
    shellEntries = _entries; // (3.16.0) the assistant opened from a help card can open the Entries tab too
    shellReports = () {
      if (mounted && reportsOf(SessionScope.read(context)).isNotEmpty) _go('reports');
    };
    // (3.1.7) live: while the app is on the screen it hears what changed (Session.liveTick) and sends what is kept on the phone
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _s = SessionScope.read(context)
        ..keptNote.addListener(_note)
        ..startLive();
      _start();
    });
  }

  @override
  void dispose() {
    if (shellEntries == _entries) shellEntries = null;
    shellReports = null;
    WidgetsBinding.instance.removeObserver(this);
    _s?.keptNote.removeListener(_note);
    _s?.stopLive();
    _s?.rtcOff(); // (3.26.0) another site / signed out: the call ends
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _s?.startLive();
      _s?.modsFresh(); // (3.190.2) a module taken offline / made live in the Portal – the list as the Portal has it now
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _s?.stopLive();
    }
  }

  void _note() {
    final m = _s?.keptNote.value ?? '';
    if (m.isEmpty || !mounted) return;
    toast(context, m, bad: m.contains('not saved'));
    _s!.keptNote.value = '';
  }

  /// (3.14.0) His start page (Settings → "Page to open after sign-in"), once his settings have come.
  Future<void> _start() async {
    final s = _s;
    if (s == null) return;
    await s.prefsReady;
    if (!mounted) return;
    await s.checkBrief(); // (3.15.0) the daily summary, once a day – a red dot on the robot (Ask)
    if (!mounted) return;
    // (3.173.0) his start page once for an opening of the site – not again each time Vehicle is opened from the site home
    if (s.startPageDone) return;
    s.startPageDone = true;
    await openStartPage(context, s, s.pref('start'), entries: _entries);
  }

  void _go(String t) {
    if (t == tab) {
      if (t == 'home') homeBack?.call();      // (3.175.0) Home pressed inside Fuel / Logbook / Maintenance: back to the three options
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _to(t));
  }

  /// (3.31.0) the gold + : the new entries he may add – one tap opens its form
  Future<void> _plus() async {
    final s = SessionScope.read(context);
    HapticFeedback.selectionClick();
    final tankers = s.machines.any((m) => m.onSite(s.today) && m.waterTanker);
    // (3.175.0, Vehicle in three) inside Fuel / Logbook / Maintenance on Home the + offers only that work's entries (the last word of
    // each line); one entry only: it opens at once. On the three options and on the other tabs: all of them, as before.
    final all = <(String, String, String, Color, Future<void> Function(), String)>[
      for (final k in kKinds.where((k) => s.canEdit(k.module)))
        (k.en, k.mr, k.pic, k.soft, () async {
          if (await newEntry(context, k)) _entries(k.key);
        }, 'fuel'),
      if (s.canEdit('Log Book')) ('Log Book entry', 'लॉग बुक नोंद', 'notebook', C.purpleSoft, () => Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LogForm())), 'log'),
      if (s.canEdit('Log Book') && tankers) ('Tanker trip', 'टँकर फेरी', 'delivery_truck', C.blueSoft, () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => TankerScreen(date: s.today))), 'log'),
      if (s.canEdit('Breakdown')) ('Breakdown', 'ब्रेकडाऊन', 'wrench', C.orangeSoft, () => openBreakdown(context), 'maint'),
      // (3.174.0) where the site home has the Store, Vehicle's + has only vehicle entries
      if (s.hasModule('store') && !s.siteHome) ('Store', 'स्टोअर', 'package', C.amberSoft, () => openStore(context), ''),
    ];
    final sec = tab == 'home' ? vehicleSection.value : '', mine = sec.isEmpty ? all : all.where((x) => x.$6 == sec).toList();
    final items = mine.isEmpty ? all : mine;
    if (sec.isNotEmpty && mine.length == 1) {
      await mine.first.$5();
      return;
    }
    if (items.isEmpty) {
      toast(context, bi('You may not add entries. Ask the Admin for access.', 'तुम्हाला एंट्री करायची परवानगी नाही. Admin ला विचारा.'));
      return;
    }
    setState(() => plusOpen = true);
    final pick = await showSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, Sp.edge),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const TwoLang('New entry', 'नवीन एन्ट्री', size: 20, weight: FontWeight.w600),
            const SizedBox(height: 12),
            EvenGrid(
columns: 3, gap: Sp.chips,
              children: [
                for (final (i, x) in items.indexed)
                  Rise(order: i, child: Press(
                    key: Key('plus-${x.$1}'),
                    onTap: () => Navigator.pop(c, i),
                    color: x.$4,
                    border: x.$4,
                    shadow: false,
                    radius: 18,
                    padding: const EdgeInsets.all(8),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Pic(x.$3, size: 38),
                      const SizedBox(height: 6),
                      Text(x.$1, mr: x.$2, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.15)),
                    ]),
                  )),
              ],
            ),
          ]),
        ),
      ),
    );
    if (mounted) setState(() => plusOpen = false);
    if (pick != null && mounted) await items[pick].$5();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final diesel = kKinds.any((k) => s.canSee(k.module)) || s.canSee('Log Book');      // (3.1.8) Entries: diesel pages and the Log Book
    final reports = reportsOf(s).isNotEmpty;
    // (update-155) the tab on the screen (as "cur" below): Home and Entries load after others' changes only when they are seen
    final seen = (tab == 'entries' && diesel) || (tab == 'reports' && reports) || tab == 'me' ? tab : 'home';
    final pages = <String, Widget>{
      'home': HomeTab(onOpenEntries: _entries, onOpenReports: () => _go(reports ? 'reports' : 'home'), active: seen == 'home'),
      if (diesel) 'entries': EntriesTab(kind: entriesKind, open: entriesOpen, active: tab == 'entries'),
      if (reports) 'reports': ReportsTab(active: tab == 'reports'),
      'me': const MeTab(),
    };
    final keys = pages.keys.toList();
    final cur = pages.containsKey(tab) ? tab : 'home';
    final meCount = s.crForMe + s.keptBad;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // (3.83.0) the menu behind the page is open: Back closes it first
        final pb = _pb.currentState;
        if (pb != null && pb.isOpen) {
          pb.close();
          return;
        }
        // (3.31.0) one step back: a diesel page goes back to the Entries list first
        if (cur == 'entries' && (entriesBack?.call() ?? false)) return;
        if (cur == 'home' && (homeBack?.call() ?? false)) return;      // (3.175.0) inside Fuel / Logbook / Maintenance: the three options first
        while (hist.isNotEmpty) {
          final t = hist.removeLast();
          if (pages.containsKey(t) && t != cur) {
            setState(() => tab = t);
            return;
          }
        }
        if (cur != 'home') {
          setState(() => tab = 'home');
          return;
        }
        // (3.173.0) Back on Vehicle's Home goes to the site home (his modules at this site)
        if (s.siteHome) {
          s.pickModule(null);
          return;
        }
        final now = DateTime.now();
        if (lastBack != null && now.difference(lastBack!) < const Duration(seconds: 3)) {
          SystemNavigator.pop();
          return;
        }
        lastBack = now;
        toast(context, 'Press Back again to leave the app.');
      },
      // (3.83.0) the whole screen – the page and the bar – shrinks back for Home's menu (ui/push_back.dart)
      child: PushBack(
        key: _pb,
        child: Scaffold(
          extendBody: true, // (UI V3) the bar floats over the page; a list's end stands clear of it
          // (3.122.0) the page of the tab chosen slides in from that tab's side
          body: TabSlide(index: keys.indexOf(cur), child: IndexedStack(index: keys.indexOf(cur), children: [for (final k in keys) pages[k]!])),
          bottomNavigationBar: _Bar(
            tab: cur,
            tabs: keys,
            meCount: meCount,
            onTab: _go,
            onPlus: _plus,
            plusOpen: plusOpen,
          ),
        ),
      ),
    );
  }
}

/// (3.98.0, his pick of 11-11-2026 from the pictures: "1 number kru pill type ch") THE PILL TAB BAR: a white floating pill with the
/// tabs – the chosen one opens into a soft green pill with its name, the others are their pictures only – and the gold + as its own
/// round button on the right. The same tabs, taps and + as before (look only).
class _Bar extends StatelessWidget {
  const _Bar({required this.tab, required this.tabs, required this.meCount, required this.onTab, required this.onPlus, this.plusOpen = false});
  final bool plusOpen;
  final String tab;
  final List<String> tabs;
  final int meCount;
  final ValueChanged<String> onTab;
  final VoidCallback onPlus;

  static const _info = {
    'home': ('Home', Icons.home_outlined, Icons.home_outlined),
    'entries': ('Entries', Icons.list_alt_outlined, Icons.list_alt_outlined),
    'reports': ('Reports', Icons.bar_chart_outlined, Icons.bar_chart_outlined),
    'me': ('Me', Icons.person_outlined, Icons.person_outlined),
  };

  @override
  Widget build(BuildContext context) => FloatBar(
        end: Semantics(
          button: true,
          label: tr('New entry'),
          child: Material(
            key: const Key('tab-plus'),
            shape: const CircleBorder(side: BorderSide(color: C.buttonEdge)),
            elevation: 3,
            shadowColor: C.shadowDeep,
            color: C.brand,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPlus,
              child: SizedBox(width: 60, height: 60, child: Turn(on: plusOpen, child: const Icon(Icons.add_rounded, color: C.goldOnBrand, size: 28))),
            ),
          ),
        ),
        child: Row(key: const Key('tab-bar-pill'), children: [
          for (final k in tabs)
            Expanded(
              child: FloatItem(
                key: Key('tab-$k'),
                on: k == tab,
                label: k == 'me' && meCount > 0 ? '${tr(_info[k]!.$1)}, $meCount' : tr(_info[k]!.$1),
                name: tr(_info[k]!.$1),
                onTap: () => onTab(k),
                sign: k == 'me' && meCount > 0 ? Badge(label: Text('$meCount'), child: Icon(_info[k]!.$2, size: 24, color: k == tab ? C.goldOnBrand : C.muted)) : Icon(_info[k]!.$2, size: 24, color: k == tab ? C.goldOnBrand : C.muted),
              ),
            ),
        ]),
      );
}
