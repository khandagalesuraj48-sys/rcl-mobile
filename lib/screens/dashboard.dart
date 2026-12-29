/* DASHBOARD – the app's own screen (3.5.0, part 4 of the whole web in the app). The web's Dashboard, its two tabs:
 *   DIESEL – the dates (Today, Yesterday, This month, Last month, All dates or From – To), the Daily report (one day on one page),
 *     opening / received / issued / closing / stock now, issued today, machines fuelled, entries, average; the tanks (live, or the
 *     closing of the last date) with their size (Tank size); issued by ownership (tap: machine-wise, with Print); Own vehicle
 *     compliance; the stock of each place and combined; in & out by day; top machines; the day-wise stock (a place or all).
 *   LOG BOOK – the dates, ownership, vendor; machinery at work, work done, diesel, Log Book pending; machine-wise work (All, Idle,
 *     Diesel high, Worked less than half the days); pending Log Book by machinery with its dates – a date opens its new entry.
 * Server: getDashboard, getStockLedger, saveTankSettings, getOwnershipDetail, getCompliance, logDashboard, pendingLog (and for the
 * Daily report getDieselIssues, getInwards, getLogBookList, getBreakdowns) – the same as the web. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../core/dash.dart';
import '../core/format.dart';
import '../core/rdoc.dart' show fuelDoc;
import '../core/session.dart';
import '../ui/fields.dart';
import '../ui/outputs.dart';
import '../ui/report_view.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../web/print_view.dart';
import '../core/car_photos.dart' show CarPhotos;
import 'car_detail.dart' show CarGalleryCard, carMatches, openCar, setCarPhoto;
import 'compliance.dart' show openCompliance;
import 'veh_alerts.dart' show openVehAlerts;
import '../core/veh_alerts.dart';
import 'fuel_cards.dart' show CardTile, FuelCardsScreen, rupees;
import 'logbook.dart' show LogForm;
import 'pend_print.dart' show openPendPrint;
import '../ui/help.dart' show GuideButton;
import '../ui/ask_bot.dart';
import '../ui/motion.dart';
import '../ui/skeleton.dart';

Future<void> openDashboard(BuildContext context, {int tab = 0}) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DashboardScreen(tab: tab)));

const kLbPendFrom = '2026-09-01';
Color ownColor(String o) => Color(kOwnTone[o] ?? 0xFF7A8791);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.tab = 0});
  final int tab;
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // diesel
  String from = '', to = '', ledLoc = '';
  /// (3.44.0, Mechanical update-163) a site with more than one fuel: the dashboard of ONE fuel at a time ('' = a site of one fuel)
  String fuel = '';
  Map<String, dynamic>? d, led, cp;
  /// (3.45.0, Mechanical update-164) a site on fuel cards: its own dashboard – the cards' balances, each car (getCardDash)
  Map<String, dynamic>? cd;
  /// (3.86.0, Mechanical update-212) the cars as a gallery (their photos) or the list as before; the search
  bool gal = true;
  String cq = '';
  bool loading = true, daily = false;
  String err = '';
  int _seq = 0;
  // log book
  String lFrom = '', lTo = '', lOwn = '', pOwn = '', lVendor = '', lChip = 'all', lQuick = 'month';
  Map<String, dynamic>? ld, pend;
  String pFrom = kLbPendFrom, pTo = '', pChip = 'all', pQ = '';
  bool lLoading = false;
  Session? _ls;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = SessionScope.read(context);
      _ls = s..dataTick.addListener(_live);
      CarPhotos.i.addListener(_photos);      // (3.86.0) a car's photo set / removed: its card at once
      VehAlerts.i.addListener(_alerts);      // (3.88.0) the vehicle alerts' line
      VehAlerts.i.load(s);
      from = to = s.today; // (as the web: the Dashboard opens on Today)
      if (s.cardSite) from = '${s.today.substring(0, 8)}01';      // (3.45.0) a site on fuel cards: this month to start with
      fuel = s.multiFuel ? s.siteFuels.first : '';
      final r = lbRange('month', s.today);
      lFrom = r.$1;
      lTo = r.$2;
      pTo = s.today;
      _load();
      if (s.canSee('Vehicle Compliance')) _loadCp();
      if (widget.tab == 1) _loadLog();
    });
  }

  @override
  void dispose() {
    _ls?.dataTick.removeListener(_live);
    CarPhotos.i.removeListener(_photos);
    VehAlerts.i.removeListener(_alerts);
    super.dispose();
  }

  void _alerts() {
    if (mounted) setState(() {});
  }

  /// (3.88.0, Mechanical update-213) as the web's "⚠ Vehicle alerts" at the top of the Dashboard: how many, a tap opens them
  Widget _alertsLine() {
    final v = VehAlerts.i;
    if (v.n == 0) return const SizedBox.shrink();
    final parts = [('papers', v.count['paper'] ?? 0), ('service', v.count['svc'] ?? 0), ('more diesel', v.count['avg'] ?? 0), ('fuel card low', v.count['card'] ?? 0)].where((x) => x.$2 > 0).map((x) => '${fmtNum(x.$2)} ${tr(x.$1)}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: C.amberSoft,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: const Key('dash-va'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => openVehAlerts(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: C.red),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Vehicle alerts', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  Text(parts.join(' · '), style: const TextStyle(fontSize: 12.5, color: C.ink)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: C.faint),
            ]),
          ),
        ),
      ),
    );
  }

  void _photos() {
    if (mounted && cd != null) setState(() {});
  }

  // another person saved something (the live sync): the figures again, quietly
  void _live() {
    if (!mounted) return;
    final g = _ls?.lastChanged ?? {};
    if (g.contains('stock') || g.contains('master')) _load(quiet: true);
    if (ld != null && (g.contains('log') || g.contains('master'))) _loadLog(quiet: true);
  }

  Future<void> _load({bool quiet = false}) async {
    final s = SessionScope.read(context), seq = ++_seq;
    if (!quiet) setState(() => loading = true);
    if (s.cardSite) return _loadCards(seq, quiet);
    try {
      final r = (await s.api.call('getDashboard', [_fv({'from': from, 'to': to})]) as Map).cast<String, dynamic>();
      final l = (await s.api.call('getStockLedger', [_fv({'from': from, 'to': to, 'location': ledLoc})]) as Map).cast<String, dynamic>();
      if (!mounted || seq != _seq) return;
      if (r['stock'] is Map && fuel.isEmpty) s.setStock(r['stock']);      // (a fuel's stock is not the whole site's)
      setState(() {
        d = r;
        led = l;
        loading = false;
        err = '';
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        loading = false;
        if (!quiet) err = errText(e);
      });
    }
  }

  /// (3.45.0) a site on fuel cards: the cards and the cars of the dates
  Future<void> _loadCards(int seq, bool quiet) async {
    final s = SessionScope.read(context);
    try {
      final r = (await s.api.call('getCardDash', [{'from': from, 'to': to}]) as Map).cast<String, dynamic>();
      if (!mounted || seq != _seq) return;
      s.setCards(r['cards']);
      s.setAccounts(r['accounts']);      // (3.129.0, Mechanical update-258)
      CarPhotos.i.putAll([for (final c in (r['cars'] as List? ?? const []).whereType<Map>()) c.cast<String, dynamic>()]);      // (3.86.0) their photos
      setState(() {
        cd = r;
        loading = false;
        err = '';
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        loading = false;
        if (!quiet) err = errText(e);
      });
    }
  }

  /// the filter with the fuel shown (a site with more than one fuel)
  Map<String, dynamic> _fv(Map<String, dynamic> f) => {...f, if (fuel.isNotEmpty) 'fuel': fuel};
  /// the places of the fuel shown
  List<String> _places(Session s) => fuel.isEmpty ? s.locations : s.locations.where((l) => s.placeFuel(l) == fuel).toList();

  Future<void> _loadLedger() async {
    final s = SessionScope.read(context);
    try {
      final l = (await s.api.call('getStockLedger', [_fv({'from': from, 'to': to, 'location': ledLoc})]) as Map).cast<String, dynamic>();
      if (mounted) setState(() => led = l);
    } catch (e) {
      if (mounted) toast(context, tr(errText(e)), bad: true);
    }
  }

  Future<void> _loadCp() async {
    try {
      final r = (await SessionScope.read(context).api.call('getCompliance') as Map).cast<String, dynamic>();
      if (mounted) setState(() => cp = r);
    } catch (_) {/* the panel only */}
  }

  Future<void> _loadLog({bool quiet = false}) async {
    final s = SessionScope.read(context);
    if (!quiet) setState(() => lLoading = true);
    try {
      final r = (await s.api.call('logDashboard', [{'from': lFrom, 'to': lTo, 'vendor': lVendor, 'ownerships': lOwn.isEmpty ? <String>[] : lOwn.split(',')}]) as Map).cast<String, dynamic>();
      final p = (await s.api.call('pendingLog', [{'from': pFrom, 'to': pTo}]) as Map).cast<String, dynamic>();
      if (!mounted) return;
      setState(() {
        ld = r;
        pend = p;
        lLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => lLoading = false);
      if (!quiet) toast(context, tr(errText(e)), bad: true);
    }
  }

  Future<void> _loadPend() async {
    try {
      final p = (await SessionScope.read(context).api.call('pendingLog', [{'from': pFrom, 'to': pTo}]) as Map).cast<String, dynamic>();
      if (mounted) setState(() => pend = p);
    } catch (e) {
      if (mounted) toast(context, tr(errText(e)), bad: true);
    }
  }

  /// (3.97.0, his design 8 – "tarkheche chips eka olit") the dates in ONE row: Today | Yesterday | This month | 📅 – the 📅 opens the
  /// rest (Last month, All dates, From – To). The same ranges and the same reading as the chips and boxes before.
  Widget _dateRow(String which, {bool clear = true}) {
    final custom = !const ['today', 'yesterday', 'month'].contains(which);
    Widget seg(String key, String label, bool on, VoidCallback tap, {Widget? icon, int flex = 3}) => Expanded(
          flex: flex,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(color: on ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(12), boxShadow: on ? softShadow(.08) : null),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: Key(key),
                borderRadius: BorderRadius.circular(12),
                onTap: tap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Center(child: icon ?? FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: TextStyle(fontSize: 14, fontWeight: on ? FontWeight.w700 : FontWeight.w600, color: on ? C.greenDark : C.muted)))),
                ),
              ),
            ),
          ),
        );
    return Container(
      key: const Key('d-dates'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFEFEBE1), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        seg('dq-today', 'Today', which == 'today', () => _range('today')),
        seg('dq-yesterday', 'Yesterday', which == 'yesterday', () => _range('yesterday'), flex: 4),
        seg('dq-month', 'This month', which == 'month', () => _range('month'), flex: 4),
        seg('dq-pick', '', custom, () => _pickDates(clear: clear), flex: 2, icon: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.calendar_month_rounded, size: 19, color: custom ? C.greenDark : C.muted),
          Icon(Icons.arrow_drop_down_rounded, size: 19, color: custom ? C.greenDark : C.muted),
        ])),
      ]),
    );
  }

  /// (3.97.0) the 📅 of the date row: Last month, All dates, or From – To (each read at once, as before)
  Future<void> _pickDates({bool clear = true}) => showSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (c) => StatefulBuilder(builder: (c, setS) {
          final which = dashWhich(from, to, SessionScope.read(context).today);
          return Padding(
            padding: EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, Sp.edge + MediaQuery.viewInsetsOf(c).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const TwoLang('Dates', 'तारखा', size: 19, weight: FontWeight.w700),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final q in const [('lastmonth', 'Last month'), ('all', 'All dates')])
                  ChoiceChip(
                    key: Key('dq-${q.$1}'),
                    selected: which == q.$1,
                    label: Text(q.$2),
                    onSelected: (_) {
                      _range(q.$1);
                      Navigator.pop(c);
                    },
                  ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: DateField(key: const Key('d-from'), label: 'From', value: from, clear: clear, onChanged: (v) {
                  setState(() => from = v);
                  setS(() {});
                  _load();
                })),
                const SizedBox(width: 8),
                Expanded(child: DateField(key: const Key('d-to'), label: 'To', value: to, clear: clear, onChanged: (v) {
                  setState(() => to = v);
                  setS(() {});
                  _load();
                })),
              ]),
              const SizedBox(height: 14),
              FilledButton(key: const Key('d-dates-done'), onPressed: () => Navigator.pop(c), child: const Text('Done')),
            ]),
          );
        }),
      );

  void _range(String k) {
    final s = SessionScope.read(context);
    final r = dashRange(k, s.today);
    setState(() {
      from = r.$1;
      to = r.$2;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final pendN = (asNum(pend?['total']) ?? asNum((d?['pending'] as Map?)?['total']) ?? 0).toInt();
    return DefaultTabController(
      length: 2,
      initialIndex: widget.tab,
      child: Scaffold(
        appBar: AppBar(
          title: const TwoLang('Dashboard', 'डॅशबोर्ड', size: 20, weight: FontWeight.w700),
          actions: withAsk([const GuideButton('dash'), 
            IconButton(
              tooltip: tr('Refresh'),
              onPressed: () {
                _load();
                if (ld != null) _loadLog();
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ]),
          bottom: TabBar(
            onTap: (i) {
              if (i == 1 && ld == null && !lLoading) _loadLog();
            },
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            tabs: [
              Tab(key: const Key('dt-diesel'), child: Text(s.cardSite ? 'Fuel cards & cars' : 'Diesel')),
              Tab(
                key: const Key('dt-log'),
                child: Row(mainAxisSize: MainAxisSize.min, children: [Text('Log Book'), if (pendN > 0) ...[const SizedBox(width: 6), Badge(label: Text('$pendN'))]]),
              ),
            ],
          ),
        ),
        body: TabBarView(children: [_diesel(s), _log(s)]),
      ),
    );
  }

  /* ================= (3.45.0, Mechanical update-164) A SITE ON FUEL CARDS ================= *
   * Every card's balance now (red when short); for the dates (this month to start with) each car: the KM of its Log Book, the fuel
   * filled (its unit) and its ₹ (by card / in cash), the fills, the average and the last fill – and the totals of each fuel. */
  Widget _cards(Session s) {
    final x = cd, which = dashWhich(from, to, s.today);
    final cars = [for (final c in (x?['cars'] as List? ?? const []).whereType<Map>()) c.cast<String, dynamic>()];
    final t = (x?['total'] as Map?)?.cast<String, dynamic>() ?? const {}, bf = (t['byFuel'] as Map?)?.cast<String, dynamic>() ?? const {};
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(key: const Key('dash-cards'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        _alertsLine(),
        Row(children: [
          Expanded(child: Text('Fuel cards and cars', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          Pill(rangeText(from, to), color: C.blue, bg: C.blueSoft),
        ]),
        const SizedBox(height: 10),
        _dateRow(which, clear: false),      // (3.97.0, his design 8)
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: InfoLine(err, bad: true)),
        FormHead('Card balance now'),
        if (s.cards.isEmpty) Text('No fuel card yet – add them in Fuel Cards.', style: const TextStyle(color: C.muted)),
        for (final c in s.cards) Padding(padding: const EdgeInsets.only(bottom: 8), child: CardTile(c, onTap: s.canSee('Fuel Cards') ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FuelCardsScreen())) : null)),
        if (x != null)
          Container(
            key: const Key('cd-total'),
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(14)),
            child: Text('Fuel ${bf.isEmpty ? '0' : [for (final e in bf.entries) '${e.key} ${fmtNum(asNum(e.value))} ${e.key == 'CNG' ? 'kg' : 'L'}'].join(' · ')} · ${rupees(asNum(t['amount']))} (by card ${rupees(asNum(t['card']))}, cash ${rupees(asNum(t['cash']))}) · ${fmtNum(asNum(t['fills']))} fills · ${fmtNum(asNum(t['km']))} km',
                style: const TextStyle(fontWeight: FontWeight.w600, color: C.blue, height: 1.35)),
          ),
        FormHead('Cars'),
        // (3.86.0, Mechanical update-212) the search (number, make, model) and Gallery / List – the list as before
        if (cars.isNotEmpty)
          Row(children: [
            Expanded(
              child: TextField(
                key: const Key('cg-q'),
                onChanged: (v) => setState(() => cq = v),
                decoration: InputDecoration(isDense: true, prefixIcon: const Icon(Icons.search_rounded, size: 20), hintText: tr('Number, make or model'), filled: true, fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line))),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(color: const Color(0xFFEFEADF), borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.all(3),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final v in const [(true, Icons.grid_view_rounded, 'Gallery'), (false, Icons.view_list_rounded, 'List')])
                  Material(
                    color: gal == v.$1 ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      key: Key(v.$1 ? 'cg-view-gal' : 'cg-view-list'),
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => setState(() => gal = v.$1),
                      child: Tooltip(message: tr(v.$3), child: Padding(padding: const EdgeInsets.all(7), child: Icon(v.$2, size: 20, color: gal == v.$1 ? C.ink : C.muted))),
                    ),
                  ),
              ]),
            ),
          ]),
        if (cars.isNotEmpty) const SizedBox(height: 10),
        if (loading && x == null) Skeleton.dashboard(tiles: 4),
        if (x != null && cars.isEmpty) Text('No car on this site in these dates.', style: const TextStyle(color: C.muted)),
        if (cars.isNotEmpty && !cars.any((c) => carMatches(c, cq))) Text('No car matches "${cq.trim()}".', style: const TextStyle(color: C.muted)),
        if (gal)
          LayoutBuilder(builder: (_, bc) {
            final shown = cars.where((c) => carMatches(c, cq)).toList(), n = (bc.maxWidth / 190).floor().clamp(2, 4), w = (bc.maxWidth - 12 * (n - 1)) / n;
            return Wrap(spacing: 12, runSpacing: 12, children: [
              for (final c in shown)
                SizedBox(
                  width: w,
                  child: CarGalleryCard(c,
                      key: Key('cd-car-${c['no']}'),
                      onTap: () => openCar(context, '${c['no']}', from, to),
                      onAdd: s.admin ? () => setCarPhoto(context, '${c['no']}') : null),
                ),
            ]);
          }),
        for (final c in gal ? const <Map<String, dynamic>>[] : cars.where((c) => carMatches(c, cq)))
          GestureDetector(onTap: () => openCar(context, '${c['no']}', from, to), child: Container(      // (3.86.0) a car opens from the list too
            key: Key('cd-car-${c['no']}'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text('${c['no']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                Pill('${c['fuel']}', color: C.greenDark, bg: C.greenSoft),
              ]),
              if ('${c['name'] ?? ''}'.isNotEmpty) Text('${c['name']}', style: const TextStyle(fontSize: 12.5, color: C.muted)),
              const SizedBox(height: 6),
              Wrap(spacing: 14, runSpacing: 4, children: [
                Text('${fmtNum(asNum(c['qty']))} ${c['unit'] == 'kg' ? 'kg' : 'L'}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(rupees(asNum(c['amount'])), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${fmtNum(asNum(c['km']))} km'),
                Text('${fmtNum(asNum(c['fills']))} fills'),
                if (asNum(c['avg']) != null) Text('${fmtNum(asNum(c['avg']))} km/${c['unit'] == 'kg' ? 'kg' : 'L'}${asNum(c['std']) != null ? ' (standard ${fmtNum(asNum(c['std']))})' : ''}'),
              ]),
              if ((asNum(c['card']) ?? 0) > 0 || (asNum(c['cash']) ?? 0) > 0) Text('By card ${rupees(asNum(c['card']))} · cash ${rupees(asNum(c['cash']))}', style: const TextStyle(fontSize: 12.5, color: C.muted)),
              if (c['last'] is Map) Builder(builder: (_) {
                final l = (c['last'] as Map).cast<String, dynamic>();
                return Text('Last fill ${showDate('${l['date']}')} · ${fmtNum(asNum(l['qty']))} ${c['unit'] == 'kg' ? 'kg' : 'L'} · ${rupees(asNum(l['amount']))} · ${l['paidBy']}${asNum(l['km']) != null ? ' · ${fmtNum(asNum(l['km']))} km' : ''}',
                    style: const TextStyle(fontSize: 12.5, color: C.muted));
              }),
            ]),
          )),
      ]),
    );
  }

  /* ================= DIESEL ================= */
  Widget _diesel(Session s) {
    if (s.cardSite) return _cards(s);      // (3.45.0) a site on fuel cards
    final dd = d;
    final which = dashWhich(from, to, s.today);
    return RefreshIndicator(
      onRefresh: _load,
      child: FuelScope(fuel: fuel, child: ListView(key: const Key('dash-diesel'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        _alertsLine(),
        Row(children: [
          Expanded(child: Text('Diesel summary – all locations', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          Pill(rangeText(from, to), color: C.blue, bg: C.blueSoft),
        ]),
        const SizedBox(height: 10),
        _dateRow(which),      // (3.97.0, his design 8)
        // (3.44.0, update-163) a site with more than one fuel: the fuel shown (the chips keep their own names)
        if (s.multiFuel) ...[
          const SizedBox(height: 8),
          FuelScope(
            fuel: '',
            child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('Fuel', style: const TextStyle(fontWeight: FontWeight.w700, color: C.muted)),
              for (final f in s.siteFuels)
                ChoiceChip(key: Key('dfuel-$f'), selected: fuel == f, label: Text(f), onSelected: (_) {
                  setState(() {
                    fuel = f;
                    if (ledLoc.isNotEmpty && s.placeFuel(ledLoc) != f) ledLoc = '';
                  });
                  _load();
                }),
            ]),
          ),
        ],
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('d-daily'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: daily ? null : () => _daily(s),
          icon: const Icon(Icons.description_outlined),
          label: Text(daily ? 'Making…' : 'Daily report'),
        ),
        if (err.isNotEmpty) InfoLine(err, bad: true),
        const SizedBox(height: 12),
        if (loading && dd == null)
          ...List.generate(4, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: Shimmer(height: 110)))
        else if (dd != null) ...[
          _kpis(s, dd),
          const SizedBox(height: 14),
          _tanks(s, dd),
          const SizedBox(height: 14),
          _ownership(dd),
          if (s.canSee('Vehicle Compliance')) ...[const SizedBox(height: 14), _ownPapers()],
          const SizedBox(height: 14),
          _locations(s, dd),
          const SizedBox(height: 14),
          _chart(dd),
          const SizedBox(height: 14),
          _top(dd),
          const SizedBox(height: 14),
          _ledger(s),
        ],
      ])),
    );
  }

  Widget _panel(String title, List<Widget> kids, {Widget? trailing, Key? key, String note = ''}) => Container(
        key: key,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.line), boxShadow: softShadow(.04)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))), if (trailing != null) trailing]),
          if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(note, style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.3))),
          const SizedBox(height: 10),
          ...kids,
        ]),
      );

  Widget _kpis(Session s, Map<String, dynamic> dd) {
    final locs = mapsOf(dd['locations']);
    num sumL(String k) => r2n(locs.fold<num>(0, (a, x) => a + (asNum(x[k]) ?? 0)));
    final total = (dd['total'] as Map?) ?? const {}, inward = (dd['inward'] as Map?) ?? const {}, stock = (dd['stock'] as Map?) ?? const {};
    final entries = asNum(total['entries']) ?? 0;
    // (3.21.0, Mechanical update-126) a tap on a number: the entries behind it, in a big sheet – only shown
    Widget card(String key, String label, String value, String sub, Color fg, Color bg) => Material(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: Key(key),
            borderRadius: BorderRadius.circular(18),
            onTap: () => _numSheet(_kdKind[key]!, dd, fg),
            child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(label, style: TextStyle(fontSize: 12.5, color: fg, fontWeight: FontWeight.w700))),
              Icon(Icons.chevron_right_rounded, size: 18, color: fg.withValues(alpha: .7)),
            ]),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: TextStyle(fontSize: 22, color: fg, fontWeight: FontWeight.w800))),
            if (sub.isNotEmpty) Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: fg.withValues(alpha: .85))),
          ]),
            ),
          ),
        );
    final byLoc = (stock['byLoc'] as Map?) ?? const {};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.55,
        children: [
          card('k-open', 'Opening stock', '${fmtNum(sumL('opening'))} Ltr', from.isNotEmpty ? 'as on start of ${showDate(from)}' : 'at the very start', C.slate, C.slateSoft),
          card('k-in', 'Received (inward)', '${fmtNum(asNum(inward['qty']))} Ltr', inward.isEmpty ? '' : '₹${fmtNum(asNum(inward['amount']))}, ${inward['entries']} bills', C.greenDark, C.greenSoft),
          card('k-out', 'Issued to machinery', '${fmtNum(asNum(total['qty']))} Ltr', '${fmtNum(entries)} entries', C.orange, C.orangeSoft),
          card('k-close', 'Closing stock', '${fmtNum(sumL('closing'))} Ltr', 'as on end of ${to.isNotEmpty ? showDate(to) : 'today'}', C.blue, C.blueSoft),
        ],
      ),
      const SizedBox(height: 8),
      card('k-now', 'Stock now (live)', '${fmtNum(asNum(stock['stock']))} Ltr', byLoc.entries.map((e) => '${e.key} ${fmtNum(asNum(e.value))}').join(', '), C.purple, C.purpleSoft),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final x in [
          ('today', 'Issued today', '${fmtNum(asNum(total['todayQty']))} Ltr'),
          ('machines', 'Machines fuelled', fmtNum(asNum(total['machines']))),
          ('entries', 'Issue entries', fmtNum(entries)),
          ('avg', 'Average per entry', entries > 0 ? '${fmtNum(r2n((asNum(total['qty']) ?? 0) / entries))} Ltr' : '–'),
        ])
          SizedBox(
            width: (MediaQuery.of(context).size.width - 32 - 8) / 2,
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.line)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: Key('k-${x.$1}'),
                onTap: () => _numSheet(x.$1, dd, C.blue),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(x.$2, style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
                        Text(x.$3, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 18, color: C.faint),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    ]);
  }

  Widget _tanks(Session s, Map<String, dynamic> dd) {
    final endsToday = to.isEmpty || to.compareTo(s.today) >= 0;
    final locs = mapsOf(dd['locations']);
    final stock = (dd['stock'] as Map?)?.cast<String, dynamic>() ?? const {};
    final byLoc = endsToday ? ((stock['byLoc'] as Map?)?.cast<String, dynamic>() ?? const {}) : {for (final x in locs) '${x['loc']}': asNum(x['closing']) ?? 0};
    final tanks = (dd['tanks'] as Map?)?.cast<String, dynamic>() ?? const {};
    final caps = (tanks['caps'] as Map?) ?? const {};
    final places = s.locations.isNotEmpty ? _places(s) : [for (final k in caps.keys) '$k'];      // (3.44.0) the tanks of the fuel shown
    return _panel(
      endsToday ? 'Diesel tank – live stock (today)' : 'Diesel tank – closing stock on ${showDate(to)} (end of day)',
      note: endsToday ? '' : 'Live now: ${fmtNum(asNum(stock['stock']))} Ltr',
      key: const Key('d-tanks'),
      trailing: s.canEdit('Master') ? TextButton(key: const Key('tank-set'), onPressed: () => _tankSize(tanks), child: Text('Tank size')) : null,
      [
        for (final (i, l) in places.indexed)
          (() {
            final t = tankOf(byLoc, tanks, l, i);
            final fg = t.low ? C.red : t.p >= .5 ? C.greenDark : C.amber;
            return Container(
              key: Key('tank-$l'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: t.low ? C.redSoft : C.bg, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                // the tank: filled to its level
                Container(
                  width: 46,
                  height: 86,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line, width: 2)),
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.antiAlias,
                  child: FractionallySizedBox(
                    heightFactor: t.p,
                    widthFactor: 1,
                    child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: t.low ? const [Color(0xFFFCA5A5), Color(0xFFDC2626)] : const [Color(0xFFFCD34D), Color(0xFFD97706)]))),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text(l, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))), Pill(t.chip, color: fg, bg: Colors.white)]),
                    Text('${fmtNum(t.qty)} Ltr', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
                    Text('${(t.p * 100).round()}% of ${fmtNum(t.cap)} Ltr', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                    Text(t.note, style: TextStyle(fontSize: 12, color: t.low ? C.red : C.faint)),
                  ]),
                ),
              ]),
            );
          })(),
      ],
    );
  }

  Future<void> _tankSize(Map<String, dynamic> t) async {
    final s = SessionScope.read(context);
    final caps = ((t['caps'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', TextEditingController(text: '${v ?? ''}')));
    final low = TextEditingController(text: '${t['low'] ?? 1000}');
    final ok = await popDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Tank size'),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('How much each tank holds, and the level below which it turns red.', style: const TextStyle(color: C.muted)),
          for (final e in caps.entries) Padding(padding: const EdgeInsets.only(top: 10), child: TextBox(key: Key('tcap-${e.key}'), label: '${e.key} tank size (Ltr)', controller: e.value, kb: TextInputType.number)),
          Padding(padding: const EdgeInsets.only(top: 10), child: TextBox(key: const Key('tcap-low'), label: 'Low stock below (Ltr)', controller: low, kb: TextInputType.number)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(key: const Key('tcap-save'), style: FilledButton.styleFrom(minimumSize: const Size(110, 46)), onPressed: () => Navigator.pop(c, true), child: Text('Save')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await s.api.call('saveTankSettings', [{'caps': {for (final e in caps.entries) e.key: num.tryParse(e.value.text.trim()) ?? 0}, 'low': num.tryParse(low.text.trim()) ?? 0}], true);
      if (!mounted) return;
      toast(context, 'Tank size saved.');
      _load(quiet: true);
    } catch (e) {
      if (mounted) toast(context, tr(errText(e)), bad: true);
    }
  }

  Widget _ownership(Map<String, dynamic> dd) {
    final groups = mapsOf(dd['byOwnership']);
    final total = asNum((dd['total'] as Map?)?['qty']) ?? 0;
    final filled = [...groups.where((g) => (asNum(g['qty']) ?? 0) > 0)]..sort((a, b) => (asNum(b['qty']) ?? 0).compareTo(asNum(a['qty']) ?? 0));
    return _panel('Issued by ownership', key: const Key('d-own'), [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 30,
          child: filled.isEmpty
              ? Container(color: C.slateSoft, alignment: Alignment.center, child: Text('No diesel issued in this period', style: const TextStyle(fontSize: 12.5, color: C.muted)))
              : Row(children: [
                  for (final g in filled)
                    Expanded(
                      flex: (((asNum(g['qty']) ?? 0) / total) * 1000).round().clamp(1, 1000).toInt(),
                      child: Container(color: ownColor('${g['ownership']}'), alignment: Alignment.center, child: ((asNum(g['qty']) ?? 0) / total) >= .09 ? Text('${g['ownership']} ${((asNum(g['qty']) ?? 0) / total * 100).round()}%', maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)) : null),
                    ),
                ]),
        ),
      ),
      const SizedBox(height: 10),
      for (final g in groups)
        InkWell(
          key: Key('own-${g['ownership']}'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _ownDetail('${g['ownership']}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            child: Row(children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: ownColor('${g['ownership']}'), shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${g['ownership']}  ${total > 0 ? ((asNum(g['qty']) ?? 0) / total * 100).round() : 0}%', style: TextStyle(fontWeight: FontWeight.w700, color: (asNum(g['qty']) ?? 0) > 0 ? C.ink : C.faint)),
                  Text('${g['machines']} machines, ${g['entries']} entries', style: const TextStyle(fontSize: 12, color: C.muted)),
                ]),
              ),
              Text('${fmtNum(asNum(g['qty']))} Ltr', style: const TextStyle(fontWeight: FontWeight.w800)),
              const Icon(Icons.chevron_right_rounded, color: C.faint),
            ]),
          ),
        ),
    ]);
  }

  static const _kdKind = {'k-open': 'open', 'k-in': 'in', 'k-out': 'issued', 'k-close': 'close', 'k-now': 'now'};

  /// (3.21.0, with Mechanical update-126, asked 19-10-2026: "… kuth hi click kel ki tyanchi entryies open hotil ek mast motha
  /// dialogbox … fkt show hotil") A number of the Diesel dashboard → one big sheet with the entries behind it (numDetail in
  /// core/dash.dart – the same as the web's box). Only shown: nothing in it can be changed. The big number is the card's.
  Future<void> _numSheet(String kind, Map<String, dynamic> dd, Color tone) {
    final s = SessionScope.read(context);
    final fut = numDetail(kind, dd, from, to, s.today, (fn, args) => s.api.call(fn, args), fuel: fuel), fu = fuel;
    return showSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => FuelScope(fuel: fu, child: SizedBox(
        key: const Key('num-sheet'),
        height: MediaQuery.of(c).size.height * .92,
        child: FutureBuilder<NumDetail>(
          future: fut,
          builder: (c, snap) {
            final x = snap.data;
            Widget head(String title, String when, String big, String bigSub) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 8, 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        Text(when, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                        if (big.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(big, key: const Key('num-big'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: tone)),
                          if (bigSub.isNotEmpty) Text(bigSub, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                        ],
                      ]),
                    ),
                    IconButton(tooltip: tr('Close'), onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded)),
                  ]),
                );
            if (x == null) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                head(kNumTitles[kind] ?? kind, '', '', ''),
                Expanded(
                  child: Center(
                    child: snap.hasError
                        ? Padding(padding: const EdgeInsets.all(24), child: Text('${snap.error}', key: const Key('num-err'), textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 15)))
                        : Padding(padding: const EdgeInsets.all(16), child: Skeleton.list(rows: 4, lead: false)),
                  ),
                ),
              ]);
            }
            Widget lineCard(NumLine l, {bool total = false}) => Container(
                  margin: EdgeInsets.only(bottom: total ? 0 : 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: total ? C.amberSoft : C.bg,
                    borderRadius: BorderRadius.circular(16),
                    border: total ? Border.all(color: tone, width: 1.6) : null,
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                          if (l.sub.isNotEmpty) Text(l.sub, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                        ]),
                      ),
                      if (l.value.isNotEmpty) Text(l.value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: total ? tone : C.ink)),
                    ]),
                    for (final (k, v) in l.lines)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(k, style: const TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 12),
                          Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12.5))),
                        ]),
                      ),
                  ]),
                );
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              head(x.title, x.when, x.big, x.bigSub),
              Expanded(
                child: x.rows.isEmpty
                    ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(x.none, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 15))))
                    : ListView(key: const Key('num-list'), padding: const EdgeInsets.fromLTRB(16, 4, 16, 12), children: [
                        if (x.note.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: C.slateSoft, borderRadius: BorderRadius.circular(12)),
                            child: Text(x.note, style: const TextStyle(fontSize: 12.5, color: C.slate)),
                          ),
                        for (final l in x.rows) lineCard(l),
                      ]),
              ),
              if (x.total != null) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: lineCard(x.total!, total: true)),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text('Only shown here – nothing is changed. An entry is changed on its own page.', style: TextStyle(fontSize: 11.5, color: C.faint)),
              ),
            ]);
          },
        ),
      )),
    );
  }

  Future<void> _ownDetail(String own) async {
    final s = SessionScope.read(context);
    try {
      final r = (await s.api.call('getOwnershipDetail', [own, _fv({'from': from, 'to': to})]) as Map).cast<String, dynamic>();
      if (!mounted) return;
      final rows = mapsOf(r['rows']), tot = (r['total'] as Map?) ?? const {}, fu = fuel;
      await showSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (c) => FuelScope(fuel: fu, child: SizedBox(
          height: MediaQuery.of(c).size.height * .85,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$own – Diesel issued', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text('${rangeText('${r['from'] ?? ''}', '${r['to'] ?? ''}')}, ${rows.length} machines, ${tot['entries'] ?? 0} entries', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                  ]),
                ),
                IconButton(key: const Key('own-print'), tooltip: tr('Print'), onPressed: rows.isEmpty ? null : () => printDoc(c, s, fuelDoc(ownershipDoc(r), fu)), icon: const Icon(Icons.print_rounded)),
              ]),
            ),
            Expanded(
              child: rows.isEmpty
                  ? Center(child: Text('No diesel issued to $own machinery in this period.', style: const TextStyle(color: C.muted)))
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
                      for (final (i, x) in rows.indexed)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${i + 1}. ${x['no']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text([x['type'], x['owner']].where((y) => '${y ?? ''}'.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted)),
                                Text('${x['entries']} entries · ${showDate('${x['first']}')} – ${showDate('${x['last']}')}', style: const TextStyle(fontSize: 12, color: C.faint)),
                              ]),
                            ),
                            Text('${fmtNum(asNum(x['qty']))} L', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ]),
                        ),
                      Padding(padding: const EdgeInsets.only(top: 4), child: Text('Total: ${fmtNum(asNum(tot['qty']))} Ltr', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800))),
                    ]),
            ),
          ]),
        )),
      );
    } catch (e) {
      if (mounted) toast(context, tr(errText(e)), bad: true);
    }
  }

  Widget _ownPapers() {
    final c = cp;
    final l = c == null ? const <Map<String, dynamic>>[] : ownPapersDue(c);
    final ex = l.where((x) => x['s'] == 'expired').length;
    return _panel('Own vehicle compliance', key: const Key('d-cp'), trailing: TextButton(onPressed: () => openCompliance(context), child: Text('Open Vehicle Compliance')), [
      if (c == null)
        Text('Loading…', style: const TextStyle(color: C.muted))
      else ...[
        Row(children: [
          Expanded(child: _mini('Expired', '$ex', C.red, C.redSoft)),
          const SizedBox(width: 8),
          Expanded(child: _mini('Expiring in 30 days', '${l.length - ex}', C.amber, C.amberSoft)),
        ]),
        const SizedBox(height: 8),
        if (l.isEmpty) Text('No Own vehicle paper is expired or expiring in the next 30 days.', style: const TextStyle(color: C.greenDark, fontWeight: FontWeight.w600)),
        for (final x in l.take(9))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text('${x['no']} · ${x['doc']}', style: const TextStyle(fontWeight: FontWeight.w700))),
              Text(
                '${x['s'] == 'expired' ? 'Expired on' : 'Expires on'} ${showDate('${x['v']}')} (${x['s'] == 'expired' ? '${-(x['days'] as num)} day${x['days'] == -1 ? '' : 's'} ago' : x['days'] == 0 ? 'today' : 'in ${x['days']} day${x['days'] == 1 ? '' : 's'}'})',
                style: TextStyle(fontSize: 12.5, color: x['s'] == 'expired' ? C.red : C.amber),
              ),
            ]),
          ),
        if (l.length > 9) TextButton(onPressed: () => openCompliance(context), child: Text('+ ${l.length - 9} more – open Vehicle Compliance')),
      ],
    ]);
  }

  Widget _mini(String label, String n, Color fg, Color bg) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)), Text(label, style: TextStyle(fontSize: 12, color: fg))]),
      );

  Widget _locations(Session s, Map<String, dynamic> dd) {
    final cards = locationCards(mapsOf(dd['locations']), from, to, _places(s));
    return _panel('Diesel stock – combined and by location', key: const Key('d-locs'), note: 'Period: ${rangeText(from, to)}. "Stock now" is the live stock after every entry saved till now.', [
      for (final c in cards)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: c.title.startsWith('Combined') ? C.greenSoft : C.bg, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(c.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
              Text('Stock now ', style: const TextStyle(fontSize: 12, color: C.muted)),
              Text('${fmtNum(c.now)} Ltr', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 6),
            for (final l in c.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(l.$1, style: TextStyle(fontSize: l.$3 == 'note' ? 11.5 : 13, color: l.$3 == 'note' ? C.muted : C.ink, fontWeight: l.$3 == 'tot' ? FontWeight.w800 : FontWeight.w400))),
                  Text('${fmtNum(l.$2)}${l.$3 == 'tot' ? ' Ltr' : ''}', style: TextStyle(fontSize: 13, fontWeight: l.$3 == 'tot' ? FontWeight.w800 : FontWeight.w600, color: l.$3 == 'plus' ? C.greenDark : l.$3 == 'minus' ? C.red : l.$3 == 'note' ? C.muted : C.ink)),
                ]),
              ),
            const SizedBox(height: 4),
            Text('${c.ok ? '✓ ' : ''}${c.check}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.ok ? C.greenDark : C.red)),
          ]),
        ),
    ]);
  }

  Widget _chart(Map<String, dynamic> dd) {
    final days = mapsOf(dd['daily']), today = '${dd['today'] ?? ''}';
    final mx = days.fold<num>(0, (m, x) => [m, asNum(x['qty']) ?? 0, asNum(x['inQty']) ?? 0].reduce((a, b) => a > b ? a : b));
    double h(dynamic v) => mx > 0 && (asNum(v) ?? 0) > 0 ? ((asNum(v)! / mx) * 120).clamp(3, 120).toDouble() : 0;
    return _panel('Diesel in & out by day', key: const Key('d-chart'), note: days.isEmpty ? '' : '${showDate('${days.first['date']}')} to ${showDate('${days.last['date']}')}${mx > 0 ? ', highest ${fmtNum(mx)} Ltr in a day' : ''}', [
      Row(children: [
        _legend('Inward', C.greenDark),
        const SizedBox(width: 12),
        _legend('Issued', C.orange),
        const SizedBox(width: 12),
        _legend('Today', C.blue),
      ]),
      const SizedBox(height: 8),
      SizedBox(
        height: 132,
        child: ListView(scrollDirection: Axis.horizontal, reverse: true, children: [
          for (final x in days.reversed)
            Tooltip(
              message: '${showDate('${x['date']}')}\nInward: ${fmtNum(asNum(x['inQty']) ?? 0)} Ltr\nIssued: ${fmtNum(asNum(x['qty']))} Ltr\nClosing stock: ${fmtNum(asNum(x['closing']))} Ltr',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Container(width: 7, height: h(x['inQty']), decoration: BoxDecoration(color: C.greenDark, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 1),
                  Container(width: 7, height: h(x['qty']), decoration: BoxDecoration(color: x['date'] == today ? C.blue : C.orange, borderRadius: BorderRadius.circular(3))),
                ]),
              ),
            ),
        ]),
      ),
      if (days.isNotEmpty)
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(showDate('${days.first['date']}'), style: const TextStyle(fontSize: 11, color: C.muted)),
          Text(showDate('${days.last['date']}'), style: const TextStyle(fontSize: 11, color: C.muted)),
        ]),
    ]);
  }

  Widget _legend(String t, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 4), Text(t, style: const TextStyle(fontSize: 12, color: C.muted))]);

  Widget _top(Map<String, dynamic> dd) {
    final top = mapsOf(dd['top']);
    final mx = top.isEmpty ? 0 : asNum(top.first['qty']) ?? 0;
    return _panel('Top machines', key: const Key('d-top'), note: 'by diesel in this period', [
      if (top.isEmpty) Text('No diesel issued in this period.', style: const TextStyle(color: C.muted)),
      for (final m in top)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [Expanded(child: Text('${m['no']}', style: const TextStyle(fontWeight: FontWeight.w700))), Text('${fmtNum(asNum(m['qty']))} Ltr', style: const TextStyle(fontWeight: FontWeight.w800))]),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: mx > 0 ? ((asNum(m['qty']) ?? 0) / mx).toDouble() : 0.0, minHeight: 8, backgroundColor: C.slateSoft, color: ownColor('${m['ownership']}')),
            ),
          ]),
        ),
    ]);
  }

  Widget _ledger(Session s) {
    final l = led;
    return _panel('Day-wise diesel stock', key: const Key('d-ledger'), note: l == null ? '' : '${showDate('${l['from']}')} to ${showDate('${l['to']}')}', [
      PickField(key: const Key('lg-loc'), label: 'Location', value: ledLoc, items: _places(s), blank: 'All locations', onChanged: (v) {
        setState(() => ledLoc = v);
        _loadLedger();
      }),
      const SizedBox(height: 6),
      Text(ledgerHelp(ledLoc, _places(s)), style: const TextStyle(fontSize: 12, color: C.muted, height: 1.3)),
      const SizedBox(height: 8),
      if (l != null) RTableView(ledgerTable(l, ledLoc, _places(s))),
    ]);
  }

  /* ---------------- the Daily report ---------------- */
  Future<void> _daily(Session s) async {
    setState(() => daily = true);
    try {
      final day = from.isNotEmpty && to.isNotEmpty && from == to ? to : s.today;
      // (3.44.0, update-163) a site with more than one fuel: the Dashboard of each fuel – its stock, received and issued on its own
      final fuels = s.multiFuel ? s.siteFuels : const <String>[];
      final fd = await Future.wait([for (final f in fuels) s.api.call('getDashboard', [{'from': day, 'to': day, 'fuel': f}])]);
      final res = await Future.wait([
        s.api.call('getDashboard', [{'from': day, 'to': day}]),
        s.api.call('getDieselIssues', [{'from': day, 'to': day, 'all': true}]),
        s.api.call('getInwards', [{'from': day, 'to': day, 'all': true}]),
        s.api.call('getLogBookList', [{'from': day, 'to': day, 'all': true}]),
        s.api.call('getBreakdowns', [{'date': day}]).catchError((_) => <String, dynamic>{}),
      ]);
      Map<String, dynamic> m(dynamic x) => x is Map ? x.cast<String, dynamic>() : <String, dynamic>{};
      final html = dailyReportHtml(
        day: day,
        company: s.company.isNotEmpty ? s.company : 'Rachana Construction Limited',
        site: s.siteLabel,
        madeAt: whenText(DateTime.now().toIso8601String()),
        madeBy: s.name,
        dash: m(res[0]),
        issues: mapsOf(m(res[1])['rows']),
        inwards: mapsOf(m(res[2])['rows']),
        logs: mapsOf(m(res[3])['rows']),
        breakdowns: m(res[4]),
        activeMachines: [for (final x in s.machines) if (x.onSite(day) && needsLogBook(x.m)) x.m],
        fuelDash: {for (final (i, f) in fuels.indexed) f: m(fd[i])},
        placeFuels: s.placeFuels,
      );
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PrintView(html: html, title: 'Daily Report ${showDate(day)}')));
    } catch (e) {
      if (mounted) toast(context, tr(errText(e)), bad: true);
    } finally {
      if (mounted) setState(() => daily = false);
    }
  }

  /* ================= LOG BOOK ================= */
  Widget _log(Session s) {
    final dd = ld;
    return RefreshIndicator(
      onRefresh: _loadLog,
      child: ListView(key: const Key('dash-log'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        Row(children: [
          Expanded(child: Text('Log Book – work of the machinery', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          if (dd != null) Pill('${showDate('${dd['from']}')} – ${showDate('${dd['to']}')}', color: C.blue, bg: C.blueSoft),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [
          for (final q in const [('month', 'This month'), ('lastmonth', 'Last month'), ('7', 'Last 7 days')])
            ChoiceChip(
              key: Key('lq-${q.$1}'),
              selected: lQuick == q.$1,
              onSelected: (_) {
                final r = lbRange(q.$1, s.today);
                setState(() {
                  lQuick = q.$1;
                  lFrom = r.$1;
                  lTo = r.$2;
                });
                _loadLog();
              },
              label: Text(q.$2),
            ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DateField(label: 'From', value: lFrom, clear: false, onChanged: (v) {
            setState(() {
              lFrom = v;
              lQuick = '';
            });
            _loadLog();
          })),
          const SizedBox(width: 8),
          Expanded(child: DateField(label: 'To', value: lTo, clear: false, onChanged: (v) {
            setState(() {
              lTo = v;
              lQuick = '';
            });
            _loadLog();
          })),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: PickField(label: 'Ownership', value: lOwn, items: const ['Own', 'Rental,Hired'], blank: 'All machinery', onChanged: (v) {
              setState(() => lOwn = pOwn = v); // (Mechanical update-377) the one on top sets the pending list too
              _loadLog();
            }),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PickField(label: 'Vendor', value: lVendor, items: [for (final v in (dd?['vendors'] as List? ?? const [])) '$v'], blank: 'All vendors', onChanged: (v) {
              setState(() => lVendor = v);
              _loadLog();
            }),
          ),
        ]),
        const SizedBox(height: 12),
        if (lLoading && dd == null)
          ...List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: Shimmer(height: 110)))
        else if (dd != null) ...[
          _lbCards(dd),
          const SizedBox(height: 14),
          _lbMachines(dd),
          const SizedBox(height: 14),
          _lbPending(s),
        ],
      ]),
    );
  }

  Widget _lbCards(Map<String, dynamic> dd) {
    final k = (dd['kpi'] as Map?)?.cast<String, dynamic>() ?? const {}, p = (dd['prev'] as Map?)?.cast<String, dynamic>() ?? const {};
    final ms = mapsOf(dd['machines']).where((m) => (asNum(m['avail']) ?? 0) > 0).toList();
    final avgDays = ms.isEmpty ? 0 : ms.fold<num>(0, (a, m) => a + (asNum(m['util']) ?? 0)) / ms.length;
    final pendN = (asNum(pend?['total']) ?? asNum(k['pendingDays']) ?? 0).toInt();
    final work = [if ((asNum(k['hrs']) ?? 0) > 0) '${lbN(k['hrs'])} hrs', if ((asNum(k['km']) ?? 0) > 0) '${lbN(k['km'])} km', if ((asNum(k['trips']) ?? 0) > 0) '${lbN(k['trips'])} trips'].join(' · ');
    Widget card(String key, String label, String big, String small, (String, bool) cmp, {bool warn = false}) => Container(
          key: Key(key),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: warn ? C.amberSoft : Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: warn ? C.amber.withValues(alpha: .3) : C.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: warn ? C.amber : C.muted)),
            const SizedBox(height: 2),
            Text(big, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(small, style: const TextStyle(fontSize: 12, color: C.muted, height: 1.3)),
            if (cmp.$1.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(cmp.$1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cmp.$2 ? C.greenDark : C.red))),
          ]),
        );
    final extra = asNum(k['extra']) ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      card('lc-1', 'Machinery at work', '${k['worked'] ?? 0} of ${k['machines'] ?? 0}', 'on average each machinery worked ${lbN(avgDays)}% of its days', lbCmp(k['util'], p['util'], true)),
      const SizedBox(height: 8),
      card('lc-2', 'Work done', work.isEmpty ? 'no work' : work, 'from all Log Book entries of these dates', lbCmp((asNum(k['hrs']) ?? 0) + (asNum(k['km']) ?? 0), (asNum(p['hrs']) ?? 0) + (asNum(p['km']) ?? 0), true)),
      const SizedBox(height: 8),
      card('lc-3', 'Diesel', '${lbN(k['issued'])} L used',
          (asNum(k['std']) ?? 0) > 0 ? (extra > 0 ? '${lbN(extra)} L more than the standard average allows${(asNum(k['extraAmt']) ?? 0) > 0 ? ' (≈ ₹${lbN(k['extraAmt'])})' : ''}' : 'within the standard average') : 'no standard average set', ('', true),
          warn: extra > 0),
      const SizedBox(height: 8),
      card('lc-4', 'Log Book pending', '$pendN day${pendN == 1 ? '' : 's'}', pendN > 0 ? 'active machinery, Log Book not filled (since 01-09-2026)' : 'every active machinery has its Log Book', ('', true), warn: pendN > 0),
    ]);
  }

  Widget _lbMachines(Map<String, dynamic> dd) {
    final all = mapsOf(dd['machines']).where((m) => (asNum(m['avail']) ?? 0) > 0).toList();
    final list = lbMachines(dd, lChip);
    return _panel('Machine-wise work', key: const Key('lb-mw'), note: 'How many days each machinery worked, how much it did, and whether its diesel is right.', [
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final c in kLbChips)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(key: Key('lbc-${c.$1}'), selected: lChip == c.$1, onSelected: (_) => setState(() => lChip = c.$1), label: Text('${tr(c.$2)} ${all.where((m) => lbChipHas(m, c.$1)).length}')),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      if (list.isEmpty) Text('Nothing here for these filters.', style: const TextStyle(color: C.muted)),
      for (final m in list.take(200))
        (() {
          final st = lbStatus(m), util = (asNum(m['util']) ?? 0).toDouble(), high = lbDieselHigh(m);
          return Container(
            key: Key('lbm-${m['no']}'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text('${m['no']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                Pill(st.$2, color: st.$3 == 'bad' ? C.red : st.$3 == 'warn' ? C.amber : C.greenDark, bg: Colors.white),
              ]),
              Text([m['type'], m['ownership'], m['owner']].where((x) => '${x ?? ''}'.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 12, color: C.muted)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: (util / 100).clamp(0.0, 1.0).toDouble(), minHeight: 8, backgroundColor: Colors.white, color: util >= 75 ? C.greenDark : util >= 50 ? C.amber : C.red),
                  ),
                ),
                const SizedBox(width: 8),
                Text('${m['workDays']} of ${m['avail']} days', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ]),
              if ((asNum(m['nights']) ?? 0) > 0) Text('${m['nights']} night shift${m['nights'] == 1 ? '' : 's'}', style: const TextStyle(fontSize: 11.5, color: C.muted)),
              const SizedBox(height: 6),
              Text('Work done: ${lbWork(m, ' · ').isEmpty ? '–' : lbWork(m, ' · ')} · per working day ${lbPerDay(m)}', style: const TextStyle(fontSize: 12.5)),
              Text(
                (asNum(m['issued']) ?? 0) == 0
                    ? 'no diesel'
                    : (asNum(m['std']) ?? 0) == 0
                        ? '${lbN(m['issued'])} L · no standard set'
                        : '${lbN(m['issued'])} L · ${high ? 'High +${lbN(m['extraPct'])}%' : 'OK'} · average ${lbN(m['actualAvg'], 2)} ${m['avgUnit']} · standard ${lbN(m['stdAvg'], 2)}',
                style: TextStyle(fontSize: 12.5, color: high ? C.red : C.ink, fontWeight: high ? FontWeight.w700 : FontWeight.w400),
              ),
              if ('${m['lastLog'] ?? ''}'.isNotEmpty) Text('last work ${showDate('${m['lastLog']}')}', style: const TextStyle(fontSize: 11.5, color: C.faint)),
            ]),
          );
        })(),
    ]);
  }

  Widget _lbPending(Session s) {
    final p = pend;
    final can = s.canEdit('Log Book');
    final res = p == null ? null : pendingCards(p, own: pOwn, vendor: lVendor, q: pQ, chip: pChip, ownOf: (no) => s.machine(no)?.ownership ?? '');
    return _panel('Pending Log Book', key: const Key('lb-pend'), note: 'Active machinery with no Log Book for the day. Tap a date to fill it. Debit-basis parties and Ownership "Other" are not counted – they need no Log Book.', [
      Row(children: [
        Expanded(child: DateField(label: 'From', value: pFrom, clear: false, onChanged: (v) {
          setState(() => pFrom = v);
          _loadPend();
        })),
        const SizedBox(width: 8),
        Expanded(child: DateField(label: 'To', value: pTo, clear: false, onChanged: (v) {
          setState(() => pTo = v);
          _loadPend();
        })),
      ]),
      Row(children: [
        TextButton(
          onPressed: () {
            setState(() {
              pFrom = kLbPendFrom;
              pTo = s.today;
            });
            _loadPend();
          },
          child: Text('From ${showDate(kLbPendFrom)}'),
        ),
        const Spacer(),
        // (3.54.0, Mechanical update-179) Print – the list's period, its Ownership and Vendor; another can be picked there
        TextButton.icon(key: const Key('lb-pprint'), onPressed: () => openPendPrint(context, kind: 'period', from: pFrom, to: pTo.isEmpty ? s.today : pTo, own: pOwn, vendor: lVendor), icon: const Icon(Icons.print_rounded, size: 18), label: Text('Print')),
      ]),
      TextField(key: const Key('lb-psearch'), onChanged: (v) => setState(() => pQ = v), decoration: InputDecoration(hintText: tr('Search machinery / owner…'), prefixIcon: const Icon(Icons.search_rounded), contentPadding: const EdgeInsets.symmetric(vertical: 12))),
      const SizedBox(height: 8),
      if (res == null)
        Text('Loading…', style: const TextStyle(color: C.muted))
      else ...[
        // (Mechanical update-377, 24-12-2026: "ethe pn mala own rental as krta yaw") Own / Rental in the list itself, each with its days
        Wrap(spacing: 8, children: [
          for (final o in const [('', 'All'), ('Own', 'Own'), ('Rental,Hired', 'Rental')])
            ChoiceChip(key: Key('lbpo-${o.$1.isEmpty ? 'all' : o.$2.toLowerCase()}'), selected: pOwn == o.$1, onSelected: (_) => setState(() => pOwn = o.$1), label: Text('${tr(o.$2)} ${pendingCards(p!, own: o.$1, vendor: lVendor, q: pQ, ownOf: (no) => s.machine(no)?.ownership ?? '').counts['all'] ?? 0}')),
        ]),
        const SizedBox(height: 4),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final c in kPendChips)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(key: Key('lbp-${c.$1}'), selected: pChip == c.$1, onSelected: (_) => setState(() => pChip = c.$1), label: Text('${tr(c.$2)} ${res.counts[c.$1] ?? 0}'))),
          ]),
        ),
        const SizedBox(height: 8),
        if (res.cards.isEmpty) Text('✔ Nothing pending${pChip != 'all' || pQ.isNotEmpty || pOwn.isNotEmpty || lVendor.isNotEmpty ? ' for these filters' : ''}.', style: const TextStyle(color: C.greenDark, fontWeight: FontWeight.w600)),
        for (final c in res.cards.take(150))
          Container(
            key: Key('pc-${c.no}'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.oldest > 7 ? C.redSoft : c.oldest > 1 ? C.amberSoft : C.bg, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.no, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    Text([c.type, c.owner].where((x) => x.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 12, color: C.muted)),
                  ]),
                ),
                Column(children: [Text('${c.dates.length}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)), Text('day${c.dates.length == 1 ? '' : 's'}', style: const TextStyle(fontSize: 11, color: C.muted))]),
              ]),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final dt in c.dates.take(12))
                  ActionChip(
                    key: Key('pf-${c.no}-$dt'),
                    visualDensity: VisualDensity.compact,
                    label: Text(showDate(dt).substring(0, 5)),
                    onPressed: can ? () => _fill(c.no, dt) : null,
                  ),
                if (c.dates.length > 12) Padding(padding: const EdgeInsets.only(top: 8), child: Text('+${c.dates.length - 12} more', style: const TextStyle(fontSize: 12, color: C.muted))),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: Text(c.oldest > 0 ? 'oldest ${c.oldest} day${c.oldest == 1 ? '' : 's'} ago' : 'today', style: const TextStyle(fontSize: 12.5, color: C.muted))),
                if (can) TextButton(key: Key('pfo-${c.no}'), onPressed: () => _fill(c.no, c.dates.first), child: Text('Fill oldest')),
              ]),
            ]),
          ),
      ],
    ]);
  }

  Future<void> _fill(String no, String date) async {
    HapticFeedback.selectionClick();
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => LogForm(date: date, no: no)));
    if (saved == true && mounted) _loadLog(quiet: true);
  }
}
