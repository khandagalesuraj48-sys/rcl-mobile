/* ENTRIES – (3.1.8, asked 15-10-2026: "side la ek mekache te nko eka khali ek ashi list … jyala jo access aahe tyala tech
 * disel") first a list, one under the other, of the pages of entries he may open: 1. Diesel Issue 2. Diesel Inward 3. Transfer
 * 4. Log Book. A tap opens that page: a strip of the last days, the day's count and litres, search and a filter by place, a card
 * per entry with its picture, and "New Entry" for those who may add (picture 2, 14-10-2026). Back = the list again. */
import 'package:flutter/material.dart' hide Text;

import '../core/format.dart';
import '../core/kinds.dart';
import '../core/session.dart';
import '../ui/float_bar.dart';
import '../ui/scope.dart';
import '../ui/design.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'diesel_photos.dart';
import 'entry_more.dart';
import 'forms.dart';
import 'fuel_cards.dart' show FuelCardsScreen;
import 'maintenance.dart' show MaintScreen;
import 'vehicle_booking.dart' show BookingScreen;
import 'slb_admin.dart' show VehicleAllocationScreen, LiveTrackingScreen;
import 'smart_logbook.dart' show openLogBook, openSmartLogBook, oldLbFor, smartLbFor;
import 'vehicle_expenses.dart' show VexpScreen;
import 'logbook.dart';
import 'breakdown.dart';
import 'store.dart';
import 'search.dart';
import 'assistant.dart' show shellEntries, shellReports;
import '../ui/ask_bot.dart';
import 'super_delete.dart';
import '../ui/t.dart';
import '../ui/help.dart' show showGuide;
import '../ui/live.dart';

class EntriesTab extends StatefulWidget {
  const EntriesTab({super.key, this.kind = '', this.open = 0, this.active = true});
  final String kind;

  /// (update-155) Entries is the tab on the screen (the shell says so): only then it loads after others' changes
  final bool active;

  /// Home asked to open [kind] (counted, so the same page can be asked again after going back to the list).
  final int open;
  @override
  State<EntriesTab> createState() => _EntriesTabState();
}

/// (3.31.0) Back of the phone on the Entries tab: a diesel page goes back to the list (true = done here). Set by the tab itself.
bool Function()? entriesBack;

/// Kept while the app is open: a day already seen shows at once (then it is read again).
final _entriesCache = <String, List<Map<String, dynamic>>>{};
void _entriesForget() => _entriesCache.clear(); // (update-155) emptied at sign-out and at another site (Session.clearMemory)

class _EntriesTabState extends State<EntriesTab> with LiveWhenSeen<EntriesTab> {
  String kind = '', day = '', q = '', place = '';
  bool loading = false;

  /// (3.106.0, asked 12-11-2026: "first asel ek all … te select asel tya all madhe all entry yetil … date wise pahaych asel tr
  /// user date war click krun bghu shakel") ALL DATES is the first choice of the days and the one chosen when the page opens: the
  /// newest entries of every date (as many as the server gives at once), under their dates. A tap on a day: that day only.
  bool all = true;
  int count = 0; // how many there are in all (the server's count) – more than are shown when the list is long
  String err = '';
  List<Map<String, dynamic>> rows = [];
  int seq = 0;

  /// (3.31.0) the page was opened from elsewhere (Home, the +, the assistant): Back goes back there, not to the list
  bool _direct = false;
  String group = '';

  bool _back() {
    if (kind.isEmpty) return false;
    final direct = _direct;
    setState(() {
      kind = '';
      _direct = false;
    });
    return !direct;
  }

  @override
  void initState() {
    super.initState();
    entriesBack = _back;
  }

  @override
  void didUpdateWidget(covariant EntriesTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) liveMaybe();
    if (widget.kind.isNotEmpty && (widget.kind != old.kind || widget.open != old.open)) {
      kind = widget.kind;
      _direct = true;
      _load();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = SessionScope.read(context);
    if (day.isEmpty) day = s.today.isNotEmpty ? s.today : dateKey(DateTime.now());
    if (kind.isEmpty && widget.kind.isNotEmpty && !_opened) {
      _opened = true;
      kind = widget.kind;
      _direct = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Session? _ls;
  // (3.1.7) live: an entry added or changed elsewhere (the web, another phone, an approval) – the list loads again by itself
  // (update-155) only when the tab is seen – else when it is seen again (lib/ui/live.dart)
  void _live() {
    if (mounted && kind.isNotEmpty && (_ls?.lastChanged.any((g) => g == 'stock' || g == 'master' || g == 'flow') ?? true)) liveChanged();
  }

  @override
  bool get liveActive => widget.active;
  @override
  void liveReload() {
    if (kind.isNotEmpty) _load();
  }

  @override
  void dispose() {
    if (entriesBack == _back) entriesBack = null;
    _ls?.dataTick.removeListener(_live);
    super.dispose();
  }

  Future<void> _load() async {
    final s = SessionScope.read(context), k = kindOf(kind), my = ++seq, ck = '${s.site?.code}|$kind|${all ? 'all' : day}';
    _ls ??= s..dataTick.addListener(_live);
    Session.memoryClears.add(_entriesForget);
    setState(() {
      rows = _entriesCache[ck] ?? [];
      loading = rows.isEmpty;
      err = '';
    });
    try {
      final r = (await s.api.call(k.list, [all ? {'from': '', 'to': ''} : {'from': day, 'to': day, 'all': true}]) as Map).cast<String, dynamic>();
      if (my != seq || !mounted) return;
      if (r['stock'] != null) s.setStock(r['stock']);
      setState(() {
        rows = (r['rows'] as List? ?? []).whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
        count = (asNum(r['count']) ?? rows.length).toInt();
        _entriesCache[ck] = rows;
        loading = false;
      });
    } catch (e) {
      if (my != seq || !mounted) return;
      setState(() {
        err = errText(e);
        loading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final s = SessionScope.read(context);
    final last = s.today.isNotEmpty ? parseKey(s.today) : DateTime.now();
    final d = await showDatePicker(context: context, initialDate: parseKey(day), firstDate: DateTime(2024), lastDate: last);
    if (d != null) {
      all = false;
      day = dateKey(d);
      _load();
    }
  }

  String _placeOf(Map<String, dynamic> r) => (r['source'] ?? r['location'] ?? r['from'] ?? '').toString();

  List<Map<String, dynamic>> get _shown {
    final words = q.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return rows.where((r) {
      // (3.38.0 – Mechanical update-159, asked 25-10-2026) a transfer: only those sent FROM the place, as the web's list
      if (place.isNotEmpty && _placeOf(r) != place) return false;
      if (words.isEmpty) return true;
      final t = r.values.map((v) => '$v').join(' ').toLowerCase();
      return words.every(t.contains);
    }).toList();
  }

  Future<void> _filter() async {
    final s = SessionScope.read(context);
    final v = await showSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Align(alignment: Alignment.centerLeft, child: TwoLang('Filter by place', 'ठिकाणानुसार', size: 19, weight: FontWeight.w600))),
          for (final l in ['', ...s.locations])
            ListTile(
              leading: Icon(place == l ? Icons.radio_button_checked_outlined : Icons.radio_button_off_outlined, color: C.green),
              title: Text(l.isEmpty ? 'All places' : l, style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(c, l),
            ),
          const SizedBox(height: 12),
        ]),
      ),
    );
    if (v != null) setState(() => place = v);
  }

  bool _opened = false;

  /// (3.1.8) the list of his pages of entries, one under the other.
  /// (3.31.0, his picture) "Your Entries": the groups on top (All · Diesel · Machinery · Log Book · Store), each page a card with
  /// what it is for; the search of the app and the robot at the top.
  Widget _menu(Session s) {
    final tankers = s.canSee('Log Book') && s.machines.any((m) => m.onSite(s.today) && m.waterTanker);
    final subs = {'issue': s.cardSite ? 'Fill a car – by its card or Cash' : 'Issue diesel to machinery/vehicle', 'inward': 'Record diesel inward at site', 'transfer': 'Transfer between store/dispensers'};
    final items = <(String, String, String, String, Color, String, VoidCallback)>[
      // (3.45.0, Mechanical update-164) a site on fuel cards keeps no stock: no Inward, no Transfer – and its page Fuel Cards
      for (final k in kKinds.where((k) => s.canSee(k.module) && !(s.cardSite && k.key != 'issue')))
        (k.en, k.key == 'transfer' ? 'Diesel Transfer' : k.en, k.mr, subs[k.key] ?? '', k.soft, 'Diesel', () {
          setState(() {
            kind = k.key;
            _direct = false;
            rows = [];
          });
          _load();
        }),
      if (s.cardSite && s.canSee('Fuel Cards')) ('Fuel Cards', 'Fuel Cards', 'फ्युएल कार्ड', 'The cards, their balance, payments and statement', C.amberSoft, 'Diesel', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FuelCardsScreen()))),
      // (3.46.0, Mechanical update-165) the bills of the cars at a site on fuel cards – its page Maintenance
      if (s.canSee('Maintenance')) ('Maintenance', 'Maintenance', 'मेंटेनन्स', 'The bills of a machinery, their files, its log book', C.blueSoft, 'Diesel', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MaintScreen()))),
      // (3.91.0, Mechanical update-216) Vehicle Booking (asked; decided by those given "Vehicle Booking – approve"), Vehicle Expenses
      if (s.canSee('Vehicle Booking') || s.canSee('Booking Approve')) ('Vehicle Booking', 'Vehicle Booking', 'गाडी बुकिंग', 'Ask for a vehicle; who approves gives it', C.greenSoft, 'Machinery', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BookingScreen()))),
      if (s.canSee('Vehicle Expenses')) ('Vehicle Expenses', 'Vehicle Expenses', 'गाडी खर्च', 'Toll, parking – typed or the FASTag statement', C.blueSoft, 'Machinery', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const VexpScreen()))),
      // (3.142.0, asked 18-11-2026) the two Log Book entries – each for whom it is given (smart_logbook.dart oldLbFor / smartLbFor)
      if (oldLbFor(s)) ('Log Book', 'Log Book', 'लॉग बुक', 'Daily running & working hours', C.purpleSoft, 'Log Book', () => openLogBook(context)),
      if (smartLbFor(s)) ('Smart Log Book', 'Smart Log Book', 'स्मार्ट लॉगबुक', 'One vehicle: take it, opening, closing, hand over', C.purpleSoft, 'Log Book', () => openSmartLogBook(context)),
      // (3.132.0, Mechanical update-263) the Smart Log Book's office pages – each its own access
      if (s.canSee('Vehicle Allocation')) ('Vehicle Allocation', 'Vehicle Allocation', 'गाडी वाटप', 'Who has which vehicle now; give, release', C.purpleSoft, 'Log Book', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const VehicleAllocationScreen()))),
      if (s.canSee('Live Tracking')) ('Live Tracking', 'Live Tracking', 'लाइव्ह ट्रॅकिंग', 'Every vehicle on duty on the map; the route of a day', C.blueSoft, 'Log Book', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LiveTrackingScreen()))),
      if (s.canSee('Breakdown')) ('Breakdown', 'Breakdown', 'ब्रेकडाऊन', 'Machinery working / breakdown', C.orangeSoft, 'Machinery', () => openBreakdown(context)),
      if (tankers) ('Tanker Trips', 'Tanker Trips', 'टँकर फेऱ्या', 'Water tanker trips & challans', C.blueSoft, 'Log Book', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TankerScreen(date: s.today)))),
      // (3.174.0) where the site home has the Store, Vehicle's Entries have only vehicle entries
      if (s.hasModule('store') && !s.siteHome) ('Store', 'Store', 'स्टोअर', 'Items inward / outward', C.amberSoft, 'Store', () => openStore(context)),
    ];
    const pics = {'Log Book': 'notebook', 'Smart Log Book': 'pickup_truck', 'Breakdown': 'wrench', 'Tanker Trips': 'delivery_truck', 'Store': 'package', 'Fuel Cards': 'ledger', 'Maintenance': 'wrench', 'Vehicle Booking': 'calendar', 'Vehicle Expenses': 'receipt', 'Vehicle Allocation': 'articulated_lorry', 'Live Tracking': 'round_pushpin'};
    final groups = ['Diesel', 'Machinery', 'Log Book', 'Store'].where((g) => items.any((x) => x.$6 == g)).toList();
    final shown = group.isEmpty || !groups.contains(group) ? items : items.where((x) => x.$6 == group).toList();
    Widget chip(String g, String label) {
      final on = group == g;
      return ChoiceChip(
        key: Key('eg-${g.isEmpty ? 'all' : g}'),
        label: Text(label),
        selected: on,
        showCheckmark: false,
        onSelected: (_) => setState(() => group = g),
        selectedColor: C.brand,
        labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: on ? Colors.white : C.ink),
        side: BorderSide(color: on ? C.buttonEdge : C.track),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      );
    }

    return Scaffold(
      body: SafeArea(
        // (3.99.0) "Your Entries" and its buttons stay at the top while the list scrolls
        child: PinTop(
          padding: const EdgeInsets.fromLTRB(Sp.edge, 8, Sp.edge, 8),
          top: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Your Entries', mr: 'तुमच्या एन्ट्री', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                Row(children: [
                  Expanded(child: Text(s.siteName, style: const TextStyle(fontSize: 14, color: C.muted, fontWeight: FontWeight.w500))),
                  const SizedBox(width: 8),
                ]),
              ]),
            ),
            IconButton(
              key: const Key('entries-search'),
              tooltip: tr('Search'),
              style: IconButton.styleFrom(backgroundColor: C.card, side: const BorderSide(color: C.line), fixedSize: const Size(40, 40)),
              onPressed: () => openSearch(context, entries: shellEntries ?? (_) {}, reports: shellReports ?? () {}),
              icon: const Icon(Icons.search_rounded, size: 22),
            ),
            const SizedBox(width: 6),
            const AskBot(size: 40),
          ]),
          child: ListView(padding: const EdgeInsets.fromLTRB(Sp.edge, 6, Sp.edge, 30), children: [
          if (items.isEmpty) const EmptyState('No pages of entries', 'Ask the Admin for access to Diesel Issue, Inward, Transfer or Log Book.', pic: 'locked_with_key'),
          if (groups.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                chip('', 'All'),
                for (final g in groups) ...[const SizedBox(width: 8), chip(g, g)],
              ]),
            ),
          if (groups.length > 1) const SizedBox(height: 14),
          for (final x in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: Sp.chips),
              child: Press(
                key: Key('entries-${x.$1}'),
                onTap: x.$7,
                radius: 18,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: fillOf(x.$5), borderRadius: BorderRadius.circular(15)),
                    alignment: Alignment.center,
                    child: Pic(pics[x.$1] ?? kKinds.firstWhere((k) => k.en == x.$1, orElse: () => kKinds.first).pic, size: 34),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(x.$2, mr: x.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(x.$4, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.muted)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: C.faint),
                ]),
              ),
            ),
        ])),
      ),
    );
  }

  Future<void> _add() async {
    if (await newEntry(context, kindOf(kind))) _load();
  }

  /// (3.11.0) The rest of the web's page: all dates & Export, multiple entries, Import from Excel, Download template.
  Future<void> _more(String v) async {
    final k = kindOf(kind);
    switch (v) {
      case 'find':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryFindScreen(kind: k)));
      case 'many':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => k.key == 'issue' ? const IssueManyScreen() : const TransferManyScreen()));
      case 'import':
        await importEntries(context, k);
      case 'template':
        await downloadTemplate(context, k);
        return;
      case 'guide':
        await showGuide(context, k.key == 'issue' ? 'diesel' : k.key); // (3.16.0) the web's "?" of the page
        return;
      case 'sdel':      // (3.25.0, Mechanical update-134) the Super Admin deletes entries and brings them back
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SuperDeleteScreen()));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    if (kind.isEmpty || !s.canSee(kindOf(kind).module) || (s.cardSite && kind != 'issue')) return _menu(s);
    final k = kindOf(kind);
    final list = _shown;
    final total = list.fold<num>(0, (a, r) => a + (asNum(r['qty']) ?? 0));
    // (3.44.0, Mechanical update-163) a site with more than one fuel: the day's total of each fuel – never added together
    final byFuel = <String, num>{};
    if (s.multiFuel) {
      for (final r in list) {
        final f = s.placeFuel('${k.key == 'issue' ? r['source'] : k.key == 'inward' ? r['location'] : r['from']}');
        byFuel[f] = (byFuel[f] ?? 0) + (asNum(r['qty']) ?? 0);
      }
    }
    // (3.45.0, Mechanical update-164) a site on fuel cards: a fill's fuel is its car's; the ₹ of the day too
    if (s.cardSite && k.key == 'issue') {
      byFuel.clear();
      for (final r in list) {
        final f = s.machine('${r['no'] ?? ''}')?.fuel ?? 'Diesel';
        byFuel[f] = (byFuel[f] ?? 0) + (asNum(r['qty']) ?? 0);
      }
    }
    final rupees = s.cardSite && k.key == 'issue' ? ' · ₹ ${fmtNum(list.fold<num>(0, (a, r) => a + (asNum(r['amount']) ?? 0)))}' : '';
    final totalText = (s.multiFuel ? [for (final e in byFuel.entries) '${e.key} ${fmtNum(e.value)} ${e.key == 'CNG' ? 'kg' : 'L'}'].join(' · ') : '${fmtNum(total)} L') + rupees;
    final today = s.today.isNotEmpty ? parseKey(s.today) : DateTime.now();
    final days = [for (var i = 0; i < 14; i++) today.subtract(Duration(days: i))];
    return Scaffold(
      // (3.31.0) above the + of the bar (UI V3: above the whole floating bar)
      floatingActionButton: s.canEdit(k.module)
          ? Padding(
              padding: EdgeInsets.only(bottom: FloatBar.over(context)),
              child: FloatingActionButton.extended(
              onPressed: _add,
              backgroundColor: C.brand,
              foregroundColor: Colors.white,
              elevation: 3,
              shape: const StadiumBorder(),
              icon: const Icon(Icons.add_rounded, size: 26),
              label: const Text('New Entry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ))
          : null,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: C.green,
          onRefresh: _load,
          child: CustomScrollView(slivers: [
            // (3.99.0) the page's name, the date and the menu stay at the top while the entries scroll
            PinnedHeaderSliver(
              child: ColoredBox(color: C.bg, child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                child: Row(children: [
                  IconButton(tooltip: tr('All entries'), icon: const Icon(Icons.arrow_back_rounded), onPressed: () => setState(() {
                        kind = '';
                        _direct = false;
                      })),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(k.en, maxLines: 1, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600))),
                      Row(children: [
                        Flexible(child: Text(s.siteName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, color: C.muted, fontWeight: FontWeight.w600))),
                        const SizedBox(width: 6),
                      ]),
                    ]),
                  ),
                  IconButton.filledTonal(
                    tooltip: tr('Pick a date'),
                    style: IconButton.styleFrom(backgroundColor: fillOf(C.greenSoft), foregroundColor: C.brandInk, fixedSize: const Size(50, 50)),
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                  ),
                  const SizedBox(width: 6),
                  const AskBot(size: 40),
                  PopupMenuButton<String>(
                    key: const Key('en-more'),
                    tooltip: tr('More'),
                    icon: const Icon(Icons.more_vert_rounded),
                    onSelected: _more,
                    itemBuilder: (_) => [
                      PopupMenuItem(key: const Key('en-guide'), value: 'guide', child: Text('About this page')),
                      PopupMenuItem(key: const Key('en-find'), value: 'find', child: Text('All dates & Export')),
                      if (s.superAdmin && k.key == 'issue') PopupMenuItem(key: const Key('en-sdel'), value: 'sdel', child: Text('Delete entries – Super Admin')),
                      // (3.45.0) a site on fuel cards: one fill at a time (its card and ₹) – no many at once, no Excel
                      if (s.canEdit(k.module) && k.key != 'inward' && !s.cardSite) PopupMenuItem(key: const Key('en-many'), value: 'many', child: Text('Multiple entries')),
                      if (s.canEdit(k.module) && !s.cardSite) PopupMenuItem(key: const Key('en-import'), value: 'import', child: Text('Import from Excel')),
                      if (s.canEdit(k.module) && !s.cardSite) PopupMenuItem(key: const Key('en-template'), value: 'template', child: Text('Download template')),
                    ],
                  ),
                ]),
              )),
            ),
            // the days
            SliverToBoxAdapter(
              child: SizedBox(
                height: 26 + MediaQuery.textScalerOf(context).scale(63), // (big letters: a taller strip)
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  itemCount: days.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      // (3.106.0) all dates – the first choice
                      return GestureDetector(
                        key: const Key('day-all'),
                        onTap: () {
                          if (all) return;
                          setState(() => all = true);
                          _load();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 64,
                          decoration: BoxDecoration(color: all ? fillOf(k.color) : C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: all ? k.color : C.line)),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            MrLine('सर्व', style: TextStyle(fontFamily: 'NotoDeva', fontSize: 13, color: all ? Colors.white : C.muted)),
                            Text('All', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: all ? Colors.white : C.ink)),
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
                        });
                        _load();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 58,
                        decoration: BoxDecoration(color: on ? fillOf(k.color) : C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: on ? k.color : C.line)),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(weekDays[d.weekday - 1], style: TextStyle(fontSize: 13, color: on ? Colors.white : C.muted, fontWeight: FontWeight.w500)),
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
                padding: const EdgeInsets.fromLTRB(Sp.edge, 8, Sp.edge, 8),
                child: Row(children: [
                  Expanded(child: all ? const TwoLang('All dates', 'सर्व तारखा', key: Key('en-all-head'), size: 17, weight: FontWeight.w600) : Text('${showDate(day)}, ${weekDays[parseKey(day).weekday - 1]}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
                  if (!loading) Flexible(child: Text('${list.length} ${list.length == 1 ? 'entry' : 'entries'}${totalText.isEmpty ? '' : ' · $totalText'}', textAlign: TextAlign.right, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: k.color))),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => q = v),
                      decoration: InputDecoration(hintText: tr(kind == 'issue' ? 'Search vehicle, operator, issue ID…' : 'Search…'), prefixIcon: const Icon(Icons.search_rounded), contentPadding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Press(
                    onTap: _filter,
                    radius: 18,
                    shadow: false,
                    border: place.isEmpty ? C.line : k.color,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    child: Row(children: [
                      Icon(Icons.filter_alt_outlined, color: place.isEmpty ? C.ink : k.color),
                      const SizedBox(width: 6),
                      Text(place.isEmpty ? 'Filter' : place, style: TextStyle(fontWeight: FontWeight.w600, color: place.isEmpty ? C.ink : k.color)),
                    ]),
                  ),
                ]),
              ),
            ),
            if (loading)
              SliverList.separated(itemCount: 4, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (_, __) => const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Shimmer(height: 104)))
            else if (err.isNotEmpty)
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: InfoLine(err, bad: true)))
            else if (list.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(rows.isEmpty ? (all ? 'No ${k.en.toLowerCase()} yet' : 'No ${k.en.toLowerCase()} on this day') : 'Nothing matches', rows.isEmpty ? (all ? 'Add a new entry.' : 'Pick another day, or add a new entry.') : 'Change the search or the filter.', pic: k.pic,
                    action: rows.isEmpty && s.canEdit(k.module) ? 'New Entry' : null, onAction: _add),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 110),
                sliver: SliverList.separated(
                  itemCount: list.length + (all && count > rows.length ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    // (3.106.0) the list is long: said at its end – the rest is under "All dates & Export" (the ⋮ menu) or a day
                    if (i >= list.length) return InfoLine(bi('The newest ${rows.length} of $count are shown. For the older ones pick a day, or use ⋮ → All dates & Export.', 'सर्वात नवीन ${rows.length} (एकूण $count) दाखवल्या आहेत. जुन्या नोंदींसाठी तारीख निवडा किंवा ⋮ → All dates & Export.', '\n'), key: const Key('en-all-more'), help: false);
                    final card = EntryCard(kind: k, r: list[i], onChanged: _load);
                    // (3.106.0) all dates: each date once, above its entries
                    final d = '${list[i]['date'] ?? ''}';
                    if (!all || d.length < 10 || (i > 0 && '${list[i - 1]['date'] ?? ''}' == d)) return card;
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Padding(padding: EdgeInsets.fromLTRB(4, i == 0 ? 0 : 6, 4, 8), child: Text('${showDate(d)}, ${weekDays[parseKey(d).weekday - 1]}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: k.color))),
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

/// (3.44.0, Mechanical update-163) the unit of an entry: kg at a CNG place, L at the others (the place: the issue's source, the
/// inward's location, the transfer's From)
String unitOfEntry(Session s, String kindKey, Map r) => s.cardSite && kindKey == 'issue'      // (3.45.0) a site on fuel cards: the car's fuel
    ? (s.machine('${r['no'] ?? ''}')?.fuel == 'CNG' ? 'kg' : 'L')
    : s.placeUnit('${kindKey == 'issue' ? r['source'] : kindKey == 'inward' ? r['location'] : r['from']}') == 'kg' ? 'kg' : 'L';

/// (3.123.0) "09:42 AM" from the server's 'yyyy-MM-dd HH:mm' (the site's clock; Mechanical update-246) – and the day too when the
/// entry was saved on another day than its own date ("06:30 PM · 14-11-2026"). Anything else: ''.
String savedTime(String at, String date) {
  final m = RegExp(r'^(\d{4})-(\d\d)-(\d\d) (\d\d):(\d\d)$').firstMatch(at.trim());
  if (m == null) return '';
  final h = int.parse(m.group(4)!);
  final t = '${(h % 12 == 0 ? 12 : h % 12).toString().padLeft(2, '0')}:${m.group(5)} ${h < 12 ? 'AM' : 'PM'}';
  return at.trim().substring(0, 10) == date.trim() ? t : '$t · ${m.group(3)}-${m.group(2)}-${m.group(1)}';
}

/// One entry as a card (picture 2).
class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.kind, required this.r, this.onChanged, this.note = ''});
  final Kind kind;
  final Map<String, dynamic> r;

  /// (3.11.0) a small line under the litres (the list of all dates: the date, its % of the total)
  final String note;

  /// After a change or a delete (the list loads again).
  final VoidCallback? onChanged;

  String get _title => switch (kind.key) {
        'issue' => (r['no'] ?? '').toString(),
        'inward' => (r['pump'] ?? '').toString().isEmpty ? (r['open'] == true ? 'Opening stock' : 'Diesel received') : r['pump'].toString(),
        _ => '${r['from'] ?? ''} › ${r['to'] ?? ''}',
      };

  String get _pic => kind.key == 'issue' ? picOfType('${r['type'] ?? ''}') : kind.pic;

  List<(IconData, String)> get _lines => switch (kind.key) {
        'issue' => [
            (Icons.receipt_long_outlined, '${r['id'] ?? ''}'),
            (Icons.local_shipping_outlined, [r['type'], if (asNum(r['amount']) != null) 'Paid by ${r['source']}' else r['source']].where((e) => '${e ?? ''}'.isNotEmpty).join('  |  ')),
            if ('${r['driver'] ?? ''}'.isNotEmpty) (Icons.person_outlined, 'Operator: ${r['driver']}'),
          ],
        'inward' => [
            (Icons.receipt_long_outlined, '${r['id'] ?? ''}'),
            (Icons.place_outlined, 'Received at ${r['location'] ?? ''}'),
            if ('${r['billNo'] ?? ''}'.isNotEmpty) (Icons.description_outlined, 'Bill ${r['billNo']}${'${r['billDate'] ?? ''}'.isNotEmpty ? ' · ${showDate('${r['billDate']}')}' : ''}'),
          ],
        _ => [
            (Icons.receipt_long_outlined, '${r['id'] ?? ''}'),
            if ('${r['remark'] ?? ''}'.isNotEmpty) (Icons.notes_outlined, '${r['remark']}'),
          ],
      };

  @override
  Widget build(BuildContext context) => Press(
        onTap: () => _details(context),
        padding: const EdgeInsets.all(12),
        child: note.isEmpty && _savedAt.isEmpty && _by.isEmpty ? _main(_unit(context)) : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _main(_unit(context)),
          if (_savedAt.isNotEmpty || _by.isNotEmpty) _saved(),
          if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text(note, style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600))),
        ]),
      );

  /// (3.123.0, Mechanical update-246, asked 14-11-2026: "kiti wajta issue zalel aahe … koni entry keley … first view madhe te patkn
  /// disayla haway" – his choice: the line under the card) WHEN the entry was saved and WHO saved it – seen in the list itself, without
  /// opening the entry: the time on the left, the person on the right.
  String get _savedAt => savedTime('${r['at'] ?? ''}', '${r['date'] ?? ''}');
  String get _by => '${r['enteredBy'] ?? ''}'.trim();

  Widget _saved() => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(children: [
          const Divider(height: 1, thickness: 1, color: C.line),
          const SizedBox(height: 7),
          Row(children: [
            if (_savedAt.isNotEmpty) ...[
              const Icon(Icons.schedule_outlined, size: 16, color: C.muted),
              const SizedBox(width: 5),
              Text(_savedAt, key: const Key('entry_saved_at'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(width: 10),
            if (_by.isNotEmpty)
              Expanded(
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  const Icon(Icons.edit_note_outlined, size: 17, color: C.muted),
                  const SizedBox(width: 4),
                  Flexible(child: Text('Entry: $_by', key: const Key('entry_saved_by'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                ]),
              ),
          ]),
        ]),
      );

  /// (3.44.0, Mechanical update-163) kg for an entry of a CNG place, L for the others
  String _unit(BuildContext context) => unitOfEntry(SessionScope.read(context), kind.key, r);

  /// (UI V3) the machinery's name and the quantity on the first line – the number always whole; what the entry says under it
  Widget _main(String u) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 52, height: 52, decoration: BoxDecoration(color: kind.soft.withValues(alpha: .6), borderRadius: BorderRadius.circular(16)), alignment: Alignment.center, child: Pic(_pic, size: 40)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(_title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w600))),
                const SizedBox(width: 8),
                Pill('${fmtNum(asNum(r['qty']))} $u', color: kind.color, bg: kind.soft, big: true),
              ]),
              const SizedBox(height: 2),
              for (final (i, l) in _lines.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(children: [
                    Icon(l.$1, size: 15, color: C.faint),
                    const SizedBox(width: 6),
                    Expanded(child: Text(l.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: C.muted))),
                    if (i == 0 && '${r['shift'] ?? ''}'.isNotEmpty) Text('${r['shift']} shift', style: const TextStyle(fontSize: 13, color: C.muted)),
                  ]),
                ),
              if ((kind.key == 'inward' || kind.key == 'issue') && asNum(r['amount']) != null)
                Padding(padding: const EdgeInsets.only(top: 2), child: Text('₹ ${fmtNum(asNum(r['amount']))}', textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, color: C.muted))), // (3.45.0: a card / cash fill too)
            ]),
          ),
        ]);

  void _details(BuildContext context) {
    final u = _unit(context);
    final rowsOf = <(String, String)>[
      ('Entry', '${r['id'] ?? ''}'),
      ('Date', '${showDate('${r['date'] ?? ''}')}${'${r['shift'] ?? ''}'.isNotEmpty ? ' · ${r['shift']} shift' : ''}'),
      if (kind.key == 'issue') ...[
        ('Machinery', '${r['no'] ?? ''}'),
        ('Type / Owner', [r['type'], r['owner']].where((e) => '${e ?? ''}'.isNotEmpty).join(' · ')),
        (asNum(r['amount']) != null ? 'Paid by' : 'Diesel from', '${r['source'] ?? ''}'),
        ('Amount', asNum(r['amount']) != null ? '₹ ${fmtNum(asNum(r['amount']))}${asNum(r['rate']) != null ? ' (₹ ${fmtNum(asNum(r['rate']))} / $u)' : ''}' : ''),      // (3.45.0)
        ('Reading', [asNum(r['kmReading']) != null ? '${fmtNum(asNum(r['kmReading']))} km' : '', asNum(r['hrReading']) != null ? '${fmtNum(asNum(r['hrReading']))} hr' : '', '${r['meter'] ?? ''}'].where((e) => e.isNotEmpty).join(' · ')),
        ('Operator', '${r['driver'] ?? ''}'),
        ('Photos', (asNum(r['ph']) ?? 0) > 0 ? '${fmtNum(asNum(r['ph']))} of 4' : ''),
        ('Stock after', asNum(r['balance']) != null ? '${fmtNum(asNum(r['balance']))} $u' : ''),
      ],
      if (kind.key == 'inward') ...[
        ('Pump', '${r['pump'] ?? ''}'),
        ('Received at', '${r['location'] ?? ''}'),
        ('Rate', asNum(r['rate']) != null ? '₹ ${fmtNum(asNum(r['rate']))} / $u' : ''),
        ('Amount', asNum(r['amount']) != null ? '₹ ${fmtNum(asNum(r['amount']))}' : ''),
        ('Bill', [r['billNo'], showDate('${r['billDate'] ?? ''}')].where((e) => '${e ?? ''}'.isNotEmpty).join(' · ')),
        ('Bill copy', (asNum(r['ph']) ?? 0) == 1 ? '1 photo' : (asNum(r['ph']) ?? 0) > 1 ? '${fmtNum(asNum(r['ph']))} photos' : ''),      // (3.1.13, update-120)
      ],
      if (kind.key == 'transfer') ...[('From', '${r['from'] ?? ''}'), ('To', '${r['to'] ?? ''}'), ('Photos', (asNum(r['ph']) ?? 0) > 0 ? fmtNum(asNum(r['ph'])) : '')],
      (u == 'kg' ? 'Kg' : 'Litres', '${fmtNum(asNum(r['qty']))} $u'),
      ('Remark', '${r['remark'] ?? ''}'),
      ('Entered by', [r['enteredBy'], if ('${r['updatedBy'] ?? ''}'.isNotEmpty) 'changed by ${r['updatedBy']}'].where((e) => '${e ?? ''}'.isNotEmpty).join(' · ')),
    ].where((x) => x.$2.trim().isNotEmpty).toList();
    showSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 60, height: 60, decoration: BoxDecoration(color: fillOf(kind.soft), borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: Pic(_pic, size: 46)),
              const SizedBox(width: 14),
              Expanded(child: TwoLang(_title, kind.en, size: 20, weight: FontWeight.w600)),
              Pill('${fmtNum(asNum(r['qty']))} $u', color: kind.color, bg: kind.soft, big: true),
            ]),
            const SizedBox(height: 16),
            for (final x in rowsOf)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 120, child: Text(x.$1, style: const TextStyle(color: C.muted, fontSize: 14))),
                  Expanded(child: Text(x.$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
                ]),
              ),
            // (3.14.0) the photos of a fill – the web's 📷 in its list (phView)
            if ((kind.key == 'issue' || kind.key == 'transfer') && (asNum(r['ph']) ?? 0) > 0) // (3.274.0, Mechanical update-396) a transfer's too
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(key: const Key('ed-photos'), onPressed: () => kind.key == 'transfer' ? openTransferPhotos(context, '${r['id']}') : openDieselPhotos(context, '${r['id']}'), icon: const Icon(Icons.photo_library_outlined), label: Text('See the photos (${fmtNum(asNum(r['ph']))})')),
              ),
            // (14-10-2026) an entry of a submitted bill: the Super Admin changes it; anybody else sends the change for his approval
            if (r['lk'] != null) InfoLine(SessionScope.read(context).superAdmin ? 'This entry is in a saved bill – you are the Super Admin: your change is saved; the difference comes in the next bill.' : bi('This entry is in a saved bill – a change goes to the Super Admin for approval.', 'बिलमध्ये आहे – बदल Super Admin च्या मंजुरीने.'), icon: Icons.lock_outlined),
            // (3.33.0 – Mechanical update-152) approved in verification: locked as well
            if (r['lk'] == null && r['ap'] is Map) InfoLine(SessionScope.read(context).superAdmin ? 'This entry was approved – you are the Super Admin: your change asks for the reason, kept with its history.' : bi('This entry was approved – a change goes to the Super Admin for approval.', 'Approve झालेली entry – बदल Super Admin च्या मंजुरीने.'), icon: Icons.verified_outlined),
            if (SessionScope.read(context).canEdit(kind.module) && r['open'] != true) ...[
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: C.bad, side: const BorderSide(color: C.redSoft)),
                    onPressed: () async {
                      final s = SessionScope.read(context);
                      if (!await ask(c, 'Delete ${r['id']}?', '$_title – ${fmtNum(asNum(r['qty']))} L, ${showDate('${r['date'] ?? ''}')}. ${bi('This cannot be undone.', 'हे परत आणता येणार नाही.')}', yes: 'Delete', danger: true)) return;
                      try {
                        await s.api.call(deleteOf(kind.key), [r['id'], if ('${r['ver'] ?? ''}'.isNotEmpty) '${r['ver']}'], true); // (Mechanical update-145; update-156: every kind)
                        if (c.mounted) Navigator.pop(c);
                        if (context.mounted) toast(context, '${r['id']} deleted.');
                        onChanged?.call();
                      } catch (e) {
                        if (c.mounted) toast(c, errText(e), bad: true);
                      }
                    },
                    icon: const Icon(Icons.delete_outlined),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: fillOf(kind.color), minimumSize: const Size.fromHeight(52)),
                    onPressed: () async {
                      Navigator.pop(c);
                      if (await changeEntry(context, kind, r)) onChanged?.call();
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
}
