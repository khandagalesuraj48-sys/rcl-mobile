/* HOME (picture 1, 14-10-2026): the site's picture with "Namaskar" and the site; the diesel stock (total and each place), the
 * machinery working today and today's Log Book entries; the modules he may open; today's diesel work. Every number is the
 * server's, read now.
 *
 * (3.31.0, asked 20-10-2026 with his picture: "HE BGH SAME AS IT IS HAW AAHE") ≡ (every page he may open, and Call), the Rachana
 * mark and RCL ERP, search, the bell (approvals, missed calls, entries kept on the phone, a new version), the robot (Ask); his
 * site's photo with "Good Morning, Sujit 👋"; the site and Scan; the green stock card – the change since the start of the day and
 * the stock of each place in one bar; the four tiles; Modules (View All); no Rachana logo at the bottom any more. */
import 'dart:math' as math;

import 'avg_actions.dart' show offerVendorEmails;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../core/app_consent.dart';
import '../core/app_share.dart';
import '../core/device.dart';
import '../core/format.dart';
import '../core/kinds.dart';
import '../core/push.dart' show pushUpdateTick;
import '../core/session.dart';
import '../core/update.dart';
import '../core/whats_new.dart' show offerNews;
import '../ui/advert.dart';
import '../ui/mess_card.dart';
import '../ui/brand.dart' show ClientLogo, ProductBlock;
import '../ui/motion.dart';
import '../ui/net_chip.dart' show NetChip;
import '../ui/mail_strip.dart';
import '../ui/ask_bot.dart';
import '../ui/push_back.dart';
import '../ui/help.dart' show showGuide;
import 'approvals.dart';
import 'me.dart' show KeptSheet;
import 'settings.dart';
import '../ui/scope.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'assistant.dart';
import 'label_scan.dart';
import 'search.dart';
import 'admin.dart';
import 'billing.dart';
import 'breakdown.dart';
import 'call.dart';
import 'fuel_cards.dart' show FuelCardsScreen, rupees;
import 'ho_fleet.dart';
import 'veh_alerts.dart' show openVehAlerts;
import '../core/veh_alerts.dart';
import 'verify.dart';
import 'logbook.dart';
import 'smart_logbook.dart' show MyVehicleCard, SmartLogBookScreen, slbSince, openLogBook, openSmartLogBook, oldLbFor, smartLbFor, slbSiteOn;
import '../core/vl_gps.dart';
import 'store.dart';
import 'engineering.dart';
import 'attendance.dart';
import 'purchase.dart';
import 'masters.dart';
import 'compliance.dart' show openCompliance;
import 'maintenance.dart' show MaintScreen;
import 'slb_admin.dart' show openDriverMaster, openVehicleAllocation, openLiveTracking;
import 'tank_check.dart' show openTankCheck;
import 'vehicle_booking.dart' show BookingScreen;
import 'vehicle_expenses.dart' show VexpScreen;
import '../core/notes.dart' show Notes;
import 'notes_screens.dart' show NotesScreen, NoteWaitCard;
import '../ui/t.dart';
import '../ui/live.dart';
import '../ui/sys_bars.dart';

/// (3.175.0, his pictures of 29-11-2026 – "here it should give 3 options 1. Fuel 2. Logbook 3. Maintenance … fuel madhe gelo aat fuel
/// disel logbook madhe fkt log book maintenance madhe maintenance"; "pratekach swatacha ek dashboard asel nantr je kam aahet te sagle")
/// VEHICLE'S HOME IN THREE: Fuel · Logbook · Maintenance – each opens its own dashboard and every page of its work, nothing of the
/// other two. Which of the three is open ('' = the three options) – the gold + reads it (screens/shell.dart): only that work's entries.
final vehicleSection = ValueNotifier<String>('');

/// Back inside one of the three: to the three options first (screens/shell.dart asks before its own steps).
bool Function()? homeBack;

/// On for everybody. The screen tests written before 3.175.0 walk the Home of before (still the Home of a person of one work only) –
/// test/flutter_test_config.dart switches it off for them; test/three_test.dart walks the three.
bool homeThree = true;

/// One page of work inside Fuel / Logbook / Maintenance: its key, names, picture, colour and what opens.
typedef VehWork = (String, String, String, String, Color, VoidCallback);

/// A module tile of Home: where it goes and who may see it.
class ModuleTile {
  const ModuleTile(this.en, this.mr, this.pic, this.color, this.soft, {this.page = '', this.native = '', this.perm = '', this.module = '', this.admin = false});
  final String en, mr, pic, page, native, perm, module;
  final Color color, soft;
  final bool admin;
  bool visible(Session s) {
    if (admin) return s.admin;
    if (module.isNotEmpty) return s.hasModule(module);
    if (native == 'diesel') return kKinds.any((k) => s.canSee(k.module));
    if (native == 'reports') return reportsOf(s).isNotEmpty;
    if (native == 'masters') return mastersOf(s).isNotEmpty;
    if (native == 'billing') return seesBilling(s);
    if (native == 'hr') return hrModule(s) != null;
    if (native == 'slb') return smartLbFor(s);      // (3.142.0) the two Log Book entries – each for whom it is given
    if (native == 'logbook') return oldLbFor(s);
    return perm.isEmpty || s.canSee(perm);
  }
}

/// (3.174.0, his words of 27-11-2026: "vehicless war click kel ki fkt vehicle related asel hr store purchase he as kahi nahi disnar … menu
/// madhun pn other disnar nahi") the other modules of the site – opened from the site home (screens/module_home.dart), never from Vehicle.
const kNotVehicle = {'store', 'purchase', 'engineering', 'hr'};

/// The modules of Vehicle's Home – its tiles, "View All" and ≡ – that he may open: only Vehicle's own where the site home has the
/// others (a site with Vehicle in LION); all of them otherwise, as before.
List<ModuleTile> vehicleMods(Session s) => [for (final m in kModules) if (m.visible(s) && !(s.siteHome && kNotVehicle.contains(m.native))) m];

// (3.97.0, his design 2) each module's tile in the module's own colour – the same as the band at the top of its screens
const kModules = [
  ModuleTile('Machinery', 'यंत्रे', 'tractor', Color(0xFF1E5A40), C.greenSoft, native: 'masters'), // (3.4.0) the app's own Master screens
  ModuleTile('Logbook', 'लॉगबुक', 'notebook', Color(0xFF5E2BAA), C.purpleSoft, native: 'logbook', perm: 'Log Book'), // (3.142.0) the Log Book entry (old)
  ModuleTile('Smart Log Book', 'स्मार्ट लॉगबुक', 'pickup_truck', Color(0xFF6D2FD0), Color(0xFFEFE7FB), native: 'slb', perm: 'Log Book'), // (3.142.0) the Smart Log Book (new)
  ModuleTile('Diesel', 'डिझेल', 'fuel_pump', Color(0xFFA61E1E), C.redSoft, native: 'diesel'),
  ModuleTile('Maintenance', 'देखभाल', 'wrench', Color(0xFFC0461A), C.orangeSoft, native: 'breakdown', perm: 'Breakdown'), // (3.7.0) the app's own Breakdown
  ModuleTile('Billing', 'बिलिंग', 'receipt', Color(0xFF4535B0), Color(0xFFE8E5FB), native: 'billing'), // (3.8.0) the app's own Billing screens
  ModuleTile('Store', 'स्टोअर', 'package', Color(0xFFA65E00), C.amberSoft, native: 'store', module: 'store'), // (3.10.0) the app's own Store screens
  ModuleTile('Purchase', 'खरेदी', 'inbox_tray', Color(0xFF1A4FB0), C.blueSoft, native: 'purchase', module: 'purchase'), // (3.72.0) the Purchase Department (rcl-purchase)
  ModuleTile('Engineering', 'अभियांत्रिकी', 'building_construction', Color(0xFF0B6870), Color(0xFFDDF2F3), native: 'engineering', module: 'engineering'), // (3.93.0) RFI, Hindrances, PPC (rcl-engineering)
  ModuleTile('HR', 'हजेरी', 'calendar', Color(0xFF9C1F55), Color(0xFFFCE4EE), native: 'hr'), // (3.103.0) HR – my attendance (rcl-hr): 'hr' or "My HR" ('hrme')
  ModuleTile('Reports', 'रिपोर्ट्स', 'bar_chart', Color(0xFF344054), C.slateSoft, native: 'reports'),
  ModuleTile('Administration', 'प्रशासन', 'gear', C.slate, C.slateSoft, native: 'admin', admin: true), // (3.9.0) the app's own Admin screens
];

/// The reports of the web he may open – (3.1.8) every report of the web, one under the other, by his access.
List<(String, String, String, String)> reportsOf(Session s) => [
      if (s.canSee('Dashboard')) ('Dashboard', 'डॅशबोर्ड', 'dash', 'bar_chart'),
      if (s.canSee('Reports')) ...[
        if (!s.cardSite) ('Daily Inward & Issue', 'दैनिक आवक व वाटप', 'rdaily', 'calendar'),      // (3.45.0) not at a site on fuel cards (no stock) – as the web
        ('Monthly Diesel Issue', 'मासिक डिझेल वाटप', 'rmonthly', 'fuel_pump'),
        ('Monthly Diesel & Average', 'मासिक डिझेल व सरासरी', 'ravg', 'clipboard'),
        ('Actual vs Standard Average', 'प्रत्यक्ष व standard सरासरी', 'rp-average', 'bar_chart'),
        ('Machinery Diesel Ledger', 'यंत्राचे डिझेल खाते', 'rp-ledger', 'ledger'),
        if (!s.cardSite) ...[('Stock Register', 'स्टॉक रजिस्टर', 'rp-stock', 'oil_drum'), ('Diesel Purchase Register', 'डिझेल खरेदी रजिस्टर', 'rp-purchase', 'receipt')],
        ('Diesel Cost Report', 'डिझेल खर्च', 'rp-cost', 'receipt'),
        ('Machinery Cost Sheet', 'यंत्र खर्च', 'rp-mcost', 'tractor'),
        ('Driver-wise Report', 'ड्रायव्हर नुसार', 'rp-driver', 'sport_utility_vehicle'),      // (3.89.0, Mechanical update-214)
        ('Owner / Vendor-wise Summary', 'मालक / vendor नुसार', 'rp-owner', 'office_building'),
        ('Type-wise Summary', 'प्रकारानुसार', 'rp-type', 'articulated_lorry'),
        ('Month vs Month', 'महिना विरुद्ध महिना', 'rp-compare', 'calendar'),
        ('Diesel Watch – signs of loss', 'डिझेल वॉच – गळतीची चिन्हे', 'rp-watch', 'shield'),
        ('Tank Check – System vs Physical', 'टँक तपासणी', 'rp-tank', 'oil_drum'),
        ('Debit Recovery Statement', 'डेबिट वसुली', 'rp-debit', 'receipt'),
        ('Log Book Debit Statement', 'Log Book डेबिट', 'rp-ldebit', 'receipt'), // (3.31.7, update-149)
      ],
      if (s.canSee('Average Control')) ('Average Control', 'Average Control', 'avgctl', 'shield'),      // (3.181.0, Mechanical update-304) its own page, its own access
      if (s.canSee('Bill Summary')) ('Bill Summary', 'बिल सारांश', 'breg', 'receipt'),
      if (s.canSee('Vendor Ledger')) ('Vendor Ledger', 'vendor खाते', 'vled', 'ledger'),
      if (s.canSee('Vendor Outstanding')) ('Vendor Outstanding', 'vendor बाकी', 'vout', 'ledger'),
    ];

class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.onOpenEntries, required this.onOpenReports, this.active = true});
  final ValueChanged<String> onOpenEntries;
  final VoidCallback onOpenReports;

  /// (update-155) Home is the tab on the screen (the shell says so): only then it loads after others' changes
  final bool active;
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _Act {
  _Act(this.kind, this.r);
  final Kind kind;
  final Map<String, dynamic> r;
}

class _HomeTabState extends State<HomeTab> with LiveWhenSeen<HomeTab> {
  bool loading = true;
  DateTime? at;
  int? logEntries, running;
  num? opening; // (3.31.0) the stock at the start of today (the Dashboard's opening) – for the change on the stock card
  /// (3.97.0, his designs 3 and 4) what waits: the Log Book entries pending (the Dashboard's "pending"), his Store work and the
  /// items below their minimum, Purchase's lines to order, the RFIs waiting for the IE – null = not known (no access / not read)
  int? lbPend, stMine, stBelow, purFree, rfiWait;
  DateTime? _countsAt;
  /// (3.97.0, his design 5) the page's scroll – past the site's picture the small green bar shows at the top
  final _sc = ScrollController();
  List<_Act> acts = [];
  AppUpdate? update;
  /// (3.87.0) HO's My Fleet reads its cars again with each load of Home
  int fleetTick = 0;
  /// (3.132.0, Mechanical update-263) the Smart Log Book of a person with Log Book (Edit): his vehicle now, today's opening … (vlMe);
  /// null = not for him / the site's database step is not run – Home as before
  Map<String, dynamic>? slb;
  int _slbPage = 0;

  /// (3.175.0) Maintenance's own figures – read only when Maintenance is opened: the machinery in breakdown today, this month's bills
  /// and their amount (the same calls as the pages Breakdown and Maintenance); null = not read / not his page
  int? bdOpen, mnCount;
  num? mnTotal;

  String get _sec => vehicleSection.value;
  void _open3(String sec) {
    HapticFeedback.selectionClick();
    setState(() => vehicleSection.value = sec);
    if (_sc.hasClients) _sc.jumpTo(0);
    if (sec == 'maint') _loadMaint();
  }

  bool _back3() {
    if (_sec.isEmpty || !mounted) return false;
    _open3('');
    return true;
  }

  Future<void> _loadMaint() async {
    final s = SessionScope.read(context), day = s.today;
    int? bd, mc;
    num? mt;
    final jobs = <Future<void>>[
      if (s.canSee('Breakdown'))
        s.api.call('getBreakdowns', [{'date': day}]).then((r) {
          bd = ((r as Map)['onDate'] as List? ?? []).whereType<Map>().where((x) => '${x['status']}' == 'Breakdown').length;
        }).catchError((_) {}),
      if (s.canSee('Maintenance') && day.length >= 8)
        s.api.call('getMaint', [{'from': '${day.substring(0, 8)}01', 'to': day, 'no': ''}]).then((r) {
          if ((r as Map)['missing'] == true) return;
          mc = asNum(r['count'])?.toInt();
          mt = asNum(r['total']);
        }).catchError((_) {}),
    ];
    await Future.wait(jobs);
    if (!mounted) return;
    setState(() {
      bdOpen = bd;
      mnCount = mc;
      mnTotal = mt;
    });
  }

  /// The pages of one of the three that HE may open – each by its own access, exactly as the Entries list and ≡ give them.
  List<VehWork> _works(Session s, String sec) {
    void go(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w)).then((_) {
          if (mounted) _load(quiet: true);
        });
    Future<void> then(Future<void> f) async {
      await f;
      if (mounted) _load(quiet: true);
    }
    if (sec == 'fuel') {
      const names = {'issue': ('Fuel Issue', 'फ्युएल देणे'), 'inward': ('Fuel Inward', 'फ्युएल आले'), 'transfer': ('Fuel Transfer', 'फ्युएल पाठवले')};
      final l = <VehWork>[
        for (final k in kKinds.where((k) => s.canSee(k.module) && !(s.cardSite && k.key != 'issue'))) (k.key, names[k.key]!.$1, names[k.key]!.$2, k.pic, k.soft, () => widget.onOpenEntries(k.key)),
        if (s.cardSite && s.canSee('Fuel Cards')) ('cards', 'Fuel Cards', 'फ्युएल कार्ड', 'ledger', C.amberSoft, () => go(const FuelCardsScreen())),
        if (!s.cardSite && s.canSee('Log Book')) ('tank', 'Tank Check', 'टँक तपासणी', 'oil_drum', C.blueSoft, () => then(openTankCheck(context))),
      ];
      if (l.isNotEmpty && reportsOf(s).isNotEmpty) l.add(('reports', 'Fuel reports', 'फ्युएल रिपोर्ट्स', 'bar_chart', C.slateSoft, widget.onOpenReports));
      return l;
    }
    if (sec == 'log') {
      final tankers = s.canSee('Log Book') && s.machines.any((m) => m.onSite(s.today) && m.waterTanker);
      return [
        if (oldLbFor(s)) ('logbook', 'Log Book', 'लॉग बुक', 'notebook', C.purpleSoft, () => then(openLogBook(context))),
        if (smartLbFor(s)) ('slb', 'Smart Log Book', 'स्मार्ट लॉगबुक', 'pickup_truck', const Color(0xFFEFE7FB), () => then(openSmartLogBook(context))),
        if (s.canSee('Vehicle Allocation')) ('valloc', 'Vehicle Allocation', 'गाडी वाटप', 'articulated_lorry', C.purpleSoft, () => then(openVehicleAllocation(context))),
        if (s.canSee('Driver Master')) ('drivers', 'Driver Master', 'ड्रायव्हर मास्टर', 'sport_utility_vehicle', C.greenSoft, () => then(openDriverMaster(context))),
        if (s.canSee('Live Tracking')) ('vtrack', 'Live Tracking', 'लाइव्ह ट्रॅकिंग', 'round_pushpin', C.blueSoft, () => then(openLiveTracking(context))),
        if (s.canSee('Vehicle Booking') || s.canSee('Booking Approve')) ('vbook', 'Vehicle Booking', 'गाडी बुकिंग', 'calendar', C.greenSoft, () => go(const BookingScreen())),
        if (tankers) ('tanker', 'Tanker Trips', 'टँकर फेऱ्या', 'delivery_truck', C.blueSoft, () => go(TankerScreen(date: s.today))),
      ];
    }
    return [
      if (s.canSee('Maintenance')) ('mnt', 'Maintenance', 'मेंटेनन्स', 'wrench', C.orangeSoft, () => go(const MaintScreen())),
      if (s.canSee('Breakdown')) ('brk', 'Breakdown', 'ब्रेकडाऊन', 'wrench', C.orangeSoft, () => then(openBreakdown(context))),
      if (s.canSee('Vehicle Compliance')) ('comp', 'Vehicle Compliance', 'गाडीची कागदपत्रे', 'shield', C.redSoft, () => then(openCompliance(context))),
      if (s.canSee('Vehicle Expenses')) ('vexp', 'Vehicle Expenses', 'गाडी खर्च', 'receipt', C.blueSoft, () => go(const VexpScreen())),
    ];
  }

  Session? _ls;
  // (3.1.7) live: something changed on the server (another person, the web) – the figures load again by themselves
  // (update-155) only for what Home shows (diesel and stock, the Log Book, the machinery), and only when Home is seen – else
  // when it is seen again (lib/ui/live.dart)
  void _live() {
    if (mounted && (_ls?.lastChanged.any((g) => g == 'stock' || g == 'log' || g == 'master') ?? true)) liveChanged();
  }

  @override
  bool get liveActive => widget.active;
  @override
  void liveReload() => _load(quiet: true);

  @override
  void didUpdateWidget(covariant HomeTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) liveMaybe();
  }

  @override
  void dispose() {
    _ls?.dataTick.removeListener(_live);
    pushUpdateTick.removeListener(_newVersion);
    if (homeBack == _back3) homeBack = null;
    _sc.dispose();
    super.dispose();
  }

  /* (3.145.0, asked 19-11-2026: "jewa jewa app open krel to pop up yeil updet cha … close ch option pn de") a newer version: its
   * Update on Home, and "Update to …?" (Update / Close) once in every opening – never a screen that stops the work */
  void _offer(Session s) {
    if (movePlay()) {
      offerMove(context); // (27-11-2026) the app given by its file: the Play Store's app instead – no file of ours any more
      return;
    }
    // (3.185.0) first what came with the update he already has (once, information only) – then a newer one is offered as before
    offerNews(context, s.api.keep).whenComplete(() {
      if (!mounted) return;
      checkUpdate(s.api, beta: s.tester).then((u) {
        if (!mounted || u == null) return;
        setState(() => update = u);
        offerUpdate(context, u);
      });
    });
  }

  // (3.42.0) a new version was told (Firebase – core/push.dart): its Update on Home now, not at the next opening
  void _newVersion() {
    if (!mounted) return;
    final s = SessionScope.read(context);
    checkUpdate(s.api, beta: s.tester).then((u) {
      if (mounted && u != null) setState(() => update = u);
    });
  }

  @override
  void initState() {
    super.initState();
    vehicleSection.value = '';      // (3.175.0) Vehicle opens on its three options
    homeBack = _back3;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      final s = SessionScope.read(context);
      _ls = s..dataTick.addListener(_live);
      _offer(s);
      // (3.145.0) back after a while: offered again
      updateOfferAgain = () {
        if (mounted) _offer(SessionScope.read(context));
      };
      pushUpdateTick.addListener(_newVersion);
    });
  }

  Future<void> _load({bool init = false, bool quiet = false}) async {
    final s = SessionScope.read(context);
    if (!quiet) setState(() => loading = true);
    try {
      if (init) await s.loadInit();
      final day = s.today;
      final jobs = <Future<void>>[];
      final got = <_Act>[];
      final ho = s.cardSite;      // (3.87.0) HO's Home shows no tiles and no Today's Activity – nothing of them is read there
      VehAlerts.i.load(s);      // (3.88.0, Mechanical update-213) the vehicle alerts – the bell, the Dashboard, HO's cars
      if (mounted) offerVendorEmails(context, s).ignore();      // (3.179.0, Mechanical update-302) the owners without an e-mail – once at a sign-in, for a person who may change Vendor Master
      for (final k in kKinds.where((k) => !ho && s.canSee(k.module))) {
        jobs.add(s.api.call(k.list, [{'from': day, 'to': day, 'all': true}]).then((r) {
          for (final x in ((r as Map)['rows'] as List? ?? []).whereType<Map>()) {
            got.add(_Act(k, x.cast<String, dynamic>()));
          }
        }).catchError((_) {}));
      }
      int? le, run;
      if (!ho && s.canSee('Log Book')) {
        jobs.add(s.api.call('getLogBookList', [{'from': day, 'to': day, 'all': true}]).then((r) {
          final rows = ((r as Map)['rows'] as List? ?? []).whereType<Map>().toList();
          le = rows.length;
          const off = ['Idle', 'Holiday', 'Breakdown'];
          run = rows.where((x) => !off.contains('${x['mode'] ?? x['unit'] ?? ''}')).map((x) => '${x['no']}').toSet().length;
        }).catchError((_) {}));
      }
      // (3.132.0, Mechanical update-263) the Smart Log Book: what he has now – a person with Log Book Edit (3.132.1: the Admin too – his
      // Log Book button opens it; his Home shows "My vehicle" only while a vehicle is with him or handed to him)
      Map<String, dynamic>? me;
      final slbAsk = s.canSmartLb;      // (3.143.0) the Smart Log Book's own access
      if (slbAsk) {
        jobs.add(s.api.call('vlMe').then((r) {
          if (r is Map && r['on'] == true) me = r.cast<String, dynamic>();
        }).catchError((_) {}));
      }
      num? open;
      int? lp;
      if (!ho && s.canSee('Dashboard')) {
        // (3.97.0) "lite" (Mechanical update-220): the pending Log Book entries as their count only – Home reads only the opening
        // stock and that count, the list itself is not sent
        jobs.add(s.api.call('getDashboard', [{'from': day, 'to': day, 'lite': 1}]).then((r) {
          final locs = ((r as Map)['locations'] as List? ?? []).whereType<Map>().toList();
          if (locs.isNotEmpty) open = locs.fold<num>(0, (a, x) => a + (asNum(x['opening']) ?? 0));
          final p = r['pending'];
          if (p is Map && s.canSee('Log Book')) lp = asNum(p['total'])?.toInt();
        }).catchError((_) {}));
      }
      await Future.wait(jobs);
      got.sort((a, b) => '${b.r['id']}'.compareTo('${a.r['id']}'));
      if (!mounted) return;
      setState(() {
        acts = got;
        logEntries = le;
        running = run;
        opening = open;
        lbPend = lp;
        slb = me != null && (!s.admin || me!['session'] is Map || ((me!['handoverIn'] as List?)?.isNotEmpty ?? false)) ? me : null;
        if (slbAsk) slbSiteOn = me != null;      // (3.132.1) the site's Smart Log Book is on: the Log Book button opens it
        if (at != null) fleetTick++;      // (a load again – not the first: My Fleet reads its own at its start)
        at = DateTime.now();
        loading = false;
      });
      if (!quiet) _counts(force: init);
      if (_sec == 'maint') _loadMaint();
      final ss = me?['session'];
      if (ss is Map) {
        if (AppConsent.ok(s)) VlGps.i.start(s.api, '${ss['id']}', '${ss['no']}');      // (3.132.0) the GPS of the vehicle with him – (20-11-2026) only with the app's location notice allowed
      } else if (me != null && VlGps.i.on) {
        VlGps.i.stop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      if (!quiet) toast(context, errText(e), bad: true);
    }
  }

  /// (3.97.0, his designs 3 and 4) what waits in his other modules of this site – each module's own figures (the same calls as its
  /// own screen), read after Home's own and never in its way; at most every 2 minutes (a pull down reads them again).
  Future<void> _counts({bool force = false}) async {
    if (!Session.moduleCounts || !mounted) return;
    final s = SessionScope.read(context), site = s.site;
    // (3.174.0) where the site home has the other modules their figures are on their tiles there – Vehicle's Home asks nothing of them
    if (site == null || s.cardSite || s.today.isEmpty || s.siteHome) return;
    final now = DateTime.now();
    if (!force && _countsAt != null && now.difference(_countsAt!) < const Duration(minutes: 2)) return;
    _countsAt = now;
    int n(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    Map mp(Object? v) => v is Map ? v : const {};
    List ls(Object? v) => v is List ? v : const [];
    final st = site.module('store'), en = site.module('engineering'), pu = site.module('purchase');
    await Future.wait([
      if (st != null)
        s.api.store(site.code, st.url, {'action': 'dash'}, path: 'work').then((d) {
          final wf = mp(d['wf']);
          if (mounted) {
            setState(() {
              stMine = n(mp(d['req'])['mine']) + n(wf['po']) + n(wf['grn']) + n(wf['issue']) + n(wf['ret']);
              stBelow = n(mp(d['stock'])['below']);
            });
          }
        }).catchError((_) {}),
      if (en != null)
        s.api.eng(site.code, en.url, {'action': 'rfiList', 'from': dateKey(parseKey(s.today).subtract(const Duration(days: 89))), 'to': s.today, 'status': 'Pending'}).then((r) {
          if (mounted) setState(() => rfiWait = ls(r['rows']).length);
        }).catchError((_) {}),
      if (pu != null)
        s.api.pur(site.code, pu.url, {'action': 'inbox'}).then((r) {
          final free = <String>{};
          for (final x in ls(r['sites'])) {
            for (final q in ls(mp(x)['reqs'])) {
              for (final l in ls(mp(q)['lines'])) {
                if (mp(l)['taken'] == null) free.add('${mp(x)['site']}:${mp(q)['no']}:${mp(l)['line']}');
              }
            }
          }
          if (mounted) setState(() => purFree = free.length);
        }).catchError((_) {}),
    ]);
  }

  /// (3.97.0, his design 4) the red badge on a module's tile: what waits there
  int _badge(ModuleTile m) => switch (m.native) {
        'logbook' => lbPend ?? 0,
        'store' => stMine ?? 0,
        'purchase' => purFree ?? 0,
        'engineering' => rfiWait ?? 0,
        _ => 0,
      };

  Future<void> _module(ModuleTile m) async {
    HapticFeedback.selectionClick();
    if (m.native == 'diesel') {
      widget.onOpenEntries('');
      return;
    }
    if (m.native == 'logbook' || m.native == 'slb') {
      // (3.142.0, asked 18-11-2026) two Log Book entries: "Logbook" – the Log Book as before; "Smart Log Book" – the new one
      await (m.native == 'slb' ? openSmartLogBook(context) : openLogBook(context));
      if (mounted) _load(quiet: true);
      return;
    }
    if (m.native == 'reports') {
      widget.onOpenReports();
      return;
    }
    if (m.native == 'masters') {
      await openMasters(context);
      return;
    }
    if (m.native == 'breakdown') {
      await openBreakdown(context);
      return;
    }
    if (m.native == 'billing') {
      await openBilling(context);
      return;
    }
    if (m.native == 'admin') {
      await openAdmin(context);
      return;
    }
    if (m.native == 'store') {
      await openStore(context);
      return;
    }
    if (m.native == 'purchase') {
      await openPurchase(context);
      return;
    }
    if (m.native == 'hr') {
      await openAttendance(context);
      return;
    }
    if (m.native == 'engineering') {
      await openEngineering(context);
    }
    // (3.18.0) every module is the app's own screens – no web page in the app
  }

  Future<void> _site() async {
    final s = SessionScope.read(context);
    if (s.sites.length < 2) {
      toast(context, 'You have one site: ${s.siteName}.');
      return;
    }
    if (await ask(context, 'Change site?', bi('Open another of your sites.', 'दुसरी site उघडायची?'), yes: 'Change')) s.pickAnotherSite();
  }

  String get _hello {
    final h = SessionScope.read(context).clock().hour;
    return h < 12 ? 'Good Morning,' : (h < 17 ? 'Good Afternoon,' : 'Good Evening,');
  }

  /// (3.31.0) the bell: what waits for him – approvals, missed calls, entries kept on the phone, a new version
  Future<void> _bell() async {
    final s = SessionScope.read(context);
    final miss = s.rtc?.missN ?? 0;
    final rows = <(String, String, String, Color, Future<void> Function())>[
      if (s.crForMe > 0) ('Approvals', bi('${s.crForMe} waiting for you to approve', '${s.crForMe} तुमच्या मंजुरीसाठी थांबले आहेत'), 'clipboard', C.amberSoft, () async {
        await openApprovals(context);
        s.loadApprovals();
      }),
      if (miss > 0) ('Missed calls', bi('$miss missed – call back', '$miss चुकलेले कॉल – परत कॉल करा'), 'mobile_phone', C.greenSoft, () => openCallPick(context)),
      if (s.kept.isNotEmpty) ('Waiting on this phone', s.keptBad > 0 ? bi('${s.keptBad} not saved – open to see why', '${s.keptBad} सेव्ह झाल्या नाहीत – कारण पहा') : bi('${s.kept.length} to send when the network is back', 'नेटवर्क आल्यावर ${s.kept.length} पाठवायच्या'), 'calendar', s.keptBad > 0 ? C.redSoft : C.amberSoft, () => showSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const KeptSheet())),
      if (update != null) ('New version ${update!.version}', bi('Update the app', 'ॲप update करा'), 'mobile_phone', C.blueSoft, () => runUpdate(context, update!)),
      // (3.88.0, Mechanical update-213) papers, service, more diesel, a fuel card low
      if (VehAlerts.i.n > 0) ('Vehicle alerts', bi('${VehAlerts.i.n} to look at – papers, service, diesel', '${VehAlerts.i.n} पाहायचे – कागदपत्रे, service, डिझेल'), 'shield', C.redSoft, () => openVehAlerts(context)),
      // (3.196.0) the one notification engine: every module's notifications
      if (Notes.i.unread > 0) ('Notifications', bi('${Notes.i.unread} unread', '${Notes.i.unread} न वाचलेल्या'), 'inbox_tray', C.blueSoft, () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen()))),
    ];
    final pick = await showSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, Sp.edge),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const TwoLang('For you', 'तुमच्यासाठी', size: 20, weight: FontWeight.w700),
            const SizedBox(height: 12),
            if (rows.isEmpty) const EmptyState('Nothing new', 'Approvals, missed calls and entries waiting on this phone show here.', pic: 'bell'),
            for (final (i, x) in rows.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: Sp.chips),
                child: Press(
                  onTap: () => Navigator.pop(c, i),
                  radius: 18,
                  shadow: false,
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Container(width: 46, height: 46, decoration: BoxDecoration(color: x.$4, borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Pic(x.$3, size: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(x.$1, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                        Text(x.$2, style: const TextStyle(fontSize: 13, color: C.muted)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: C.faint),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
    if (pick != null && mounted) await rows[pick].$5();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final top = MediaQuery.of(context).padding.top;
    final first = s.name.split(' ').first;
    // (3.87.0, asked 08-11-2026 – "Premium Mobile App Redesign", his answer "fakt HO") HO's own Home: no site picture (a clean
    // header), no tiles, no Modules grid (they stay in ≡), no Today's Activity – My Fleet, the cars with their photos
    final ho = s.cardSite;
    final mods = vehicleMods(s);
    final locs = s.stockByLoc.entries.toList();
    // (3.132.0, Mechanical update-263, his picture "Home – Log Book only") a driver with the Log Book only: his own four figures
    final dieselHere = kKinds.any((k) => s.canSee(k.module)), sess = slb?['session'] is Map ? (slb!['session'] as Map) : null;
    final slbTiles = slb == null || dieselHere ? null : <Widget>[
      _MiniTile(pic: 'notebook', en: sess == null ? 'Today' : 'On duty', mr: sess == null ? 'आज' : 'काम सुरू', value: sess == null ? '${logEntries ?? 0}' : slbSince(sess['since'], s.clock()), color: C.purpleSoft),
      _MiniTile(pic: 'clipboard', en: 'Pending', mr: 'बाकी', value: lbPend == null ? '–' : '$lbPend', color: C.greenSoft),
      _MiniTile(pic: 'round_pushpin', en: 'GPS km', mr: 'GPS km', value: sess == null ? '–' : fmtNum(asNum((sess['gps'] as Map?)?['km']) ?? 0), color: C.blueSoft),
      _MiniTile(pic: 'calendar', en: 'This month', mr: 'या महिन्यात', value: '${slb?['month'] ?? 0}', color: C.amberSoft),
    ];
    final tiles = slbTiles ?? <Widget>[
      for (final (i, l) in locs.indexed)
        _MiniTile(pic: i == 0 ? 'fuel_pump' : 'oil_drum', en: l.key, mr: placeMr(l.key), value: '${fmtNum(l.value)} ${s.placeUnit(l.key) == 'kg' ? 'kg' : 'L'}', color: i == 0 ? C.redSoft : C.blueSoft),
      if (s.canSee('Log Book')) ...[
        _MiniTile(pic: 'tractor', en: 'Running', mr: 'चालू यंत्रे', value: running == null ? '–' : '$running / ${s.machines.where((m) => m.onSite(s.today)).length}', color: C.greenSoft),
        _MiniTile(pic: 'notebook', en: 'Logbook', mr: 'नोंदी (आज)', value: logEntries == null ? '–' : '$logEntries', color: C.purpleSoft),
      ],
    ];
    // (3.44.0, Mechanical update-163) a site with more than one fuel: each fuel's stock on its own – the first in big, the others under it
    final multi = s.multiFuel, f0 = multi ? s.siteFuels.first : 'Diesel', byFuel = <String, num>{};
    for (final l in locs) {
      byFuel[s.placeFuel(l.key)] = (byFuel[s.placeFuel(l.key)] ?? 0) + l.value;
    }
    final total = multi ? byFuel[f0] : s.stockTotal;
    final pct = (!multi && total != null && opening != null && opening! > 0) ? ((total - opening!) / opening! * 100) : null;
    final picH = 236 + top;
    // (3.175.0) Vehicle in three – Fuel · Logbook · Maintenance: for a person with pages in at least two of them (a person of one
    // work only – a driver with his Log Book, a diesel clerk – keeps his Home as it was)
    final w3 = {'fuel': _works(s, 'fuel'), 'log': _works(s, 'log'), 'maint': _works(s, 'maint')};
    final three = homeThree && w3.values.where((w) => w.isNotEmpty).length >= 2;
    final sec = three && (w3[_sec]?.isNotEmpty ?? false) ? _sec : '';
    // ---------- the stock card (green) – (3.132.0) its own height when it swipes with "My vehicle" ----------
    Widget stockBox(double? h) => Container(
                  height: h,
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.greenLight, C.green, C.greenEnd]),
                    boxShadow: [BoxShadow(color: C.green.withValues(alpha: .3), blurRadius: 22, offset: const Offset(0, 10))],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .1), border: Border.all(color: Colors.white.withValues(alpha: .45), width: 1.5)),
                        alignment: Alignment.center,
                        child: const Icon(Icons.local_gas_station_outlined, color: Colors.white, size: 30),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          multi
                              ? Text('$f0 stock', mr: '$f0 साठा', style: const TextStyle(fontSize: 14, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w500))
                              : const Text('Total Diesel Stock', mr: 'डिझेल साठा (एकूण)', style: TextStyle(fontSize: 14, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w500)),
                          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: total == null
                                    ? Text('–', key: const Key('home-stock'), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, height: 1.15))
                                    // (3.122.0) the stock counts up to its value
                                    : CountUp(value: total, textKey: const Key('home-stock'), text: (v) => '${fmtNum(v)} ${f0 == 'CNG' ? 'kg' : 'L'}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, height: 1.15)),
                              ),
                            ),
                            if (pct != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                key: const Key('home-pct'),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(pct >= 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 13, color: Colors.white),
                                  const SizedBox(width: 2),
                                  Text('${pct >= 0 ? '+' : '−'}${fmtNum((pct.abs() * 10).round() / 10)}%', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                                ]),
                              ),
                            ],
                          ]),
                        ]),
                      ),
                      IconButton(
                        tooltip: tr('Refresh'),
                        style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .14), fixedSize: const Size(40, 40)),
                        onPressed: () => _load(init: true),
                        icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
                      ),
                    ]),
                    if (multi)      // the other fuels, never added to it
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(spacing: 8, runSpacing: 6, children: [
                          for (final f in s.siteFuels.skip(1))
                            Container(
                              key: Key('home-fuel-$f'),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
                              child: Text('$f ${fmtNum(byFuel[f] ?? 0)} ${f == 'CNG' ? 'kg' : 'L'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                            ),
                        ]),
                      ),
                    if (!multi && locs.isNotEmpty && (total ?? 0) > 0) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: SizedBox(
                          height: 8,
                          child: Row(children: [
                            for (final (i, l) in locs.indexed)
                              if (l.value > 0) Expanded(flex: (l.value * 1000 ~/ total!).clamp(1, 1000), child: ColoredBox(color: _locTone[i % _locTone.length])),
                          ]),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      for (final (i, l) in locs.indexed)
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: _locTone[i % _locTone.length], shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          Text('${l.key} ${fmtNum(l.value)} ${s.placeUnit(l.key) == 'kg' ? 'kg' : 'L'}', style: const TextStyle(fontSize: 11.5, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w500)),
                        ]),
                      if (at != null)
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.schedule_rounded, size: 13, color: Color(0xCCFFFFFF)),
                          const SizedBox(width: 4),
                          Text('Updated ${at!.hour % 12 == 0 ? 12 : at!.hour % 12}:${at!.minute.toString().padLeft(2, '0')} ${at!.hour < 12 ? 'AM' : 'PM'}', style: const TextStyle(fontSize: 11.5, color: Color(0xCCFFFFFF))),
                        ]),
                    ]),
                  ]),
                );
    // (3.83.0) ≡ – the menu BEHIND the page (ui/push_back.dart); a drawer over it only where the app has no push back
    final pb = PushBack.maybeOf(context);
    Widget menu({bool behind = true}) => _HomeMenu(mods: mods, onModule: _module, onHelp: () => openHelp(context), behind: behind);
    return Scaffold(
      backgroundColor: C.bg,
      drawer: pb == null ? menu(behind: false) : null,
      body: _EdgeOpen(
        pb: pb,
        menu: menu,
        child: Builder(
        builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SysBars.lightTop(context), // (3.203.0) ui/sys_bars.dart
          child: Stack(children: [
          RefreshIndicator(
            color: C.green,
            edgeOffset: top,
            onRefresh: () => _load(init: true),
            child: ListView(controller: _sc, padding: EdgeInsets.zero, children: [
              // ---------- his site's photo, the bar, "Good Morning, Sujit", the site ----------
              Stack(children: [
                if (ho)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: picH,
                    child: const DecoratedBox(
                      key: Key('home-ho-head'),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE3F1E8), C.bg]),
                      ),
                    ),
                  )
                else ...[
                Positioned(
                  left: 70,
                  right: 0,
                  top: 0,
                  height: picH,
                  child: Image.asset('assets/brand/site_home.jpg', fit: BoxFit.cover, alignment: const Alignment(.35, .1), filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: picH,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [C.bg, Color(0xE6FAF8F2), Color(0x00FAF8F2)], stops: [.22, .45, .78]),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: picH,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xCCFAF8F2), Color(0x00FAF8F2), Color(0x00FAF8F2), C.bg], stops: [0, .28, .7, 1]),
                    ),
                  ),
                ),
                ],
                Padding(
                  padding: EdgeInsets.fromLTRB(6, top + 6, 12, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      IconButton(key: const Key('home-menu'), tooltip: tr('Menu'), visualDensity: VisualDensity.compact, onPressed: () => pb == null ? Scaffold.of(context).openDrawer() : pb.open(menu()), icon: const Icon(Icons.menu_rounded, size: 26, color: C.ink)),
                      // (3.127.0, asked 15-11-2026: "home screen la … only client name and logo asel") only the client: his own mark and
                      // his name (the Portal's "Company & site") – the product's lion and name are in the ≡ menu
                      const Spacer(),
                      // (3.14.0) the search of the whole app (the web's Ctrl + K)
                      _RoundBtn(key: const Key('home-search'), icon: Icons.search_rounded, tip: 'Search', onTap: () => openSearch(context, entries: widget.onOpenEntries, reports: widget.onOpenReports)),
                      const SizedBox(width: 6),
                      ListenableBuilder(
                        listenable: Listenable.merge([s.rtc ?? ValueNotifier(0), VehAlerts.i, Notes.i]),
                        builder: (_, __) {
                          final n = s.crForMe + (s.rtc?.missN ?? 0) + s.keptBad + (update == null ? 0 : 1) + (VehAlerts.i.n > 0 ? 1 : 0) + (Notes.i.unread > 0 ? 1 : 0);
                          return Badge(
                          isLabelVisible: n > 0,
                          label: Text('$n'),
                          child: _RoundBtn(key: const Key('home-bell'), icon: Icons.notifications_none_rounded, tip: 'For you', onTap: _bell),
                        );
                        },
                      ),
                      const SizedBox(width: 6),
                      const AskBot(key: Key('home-ask'), size: 38),
                    ]),
                    // (04-12-2026, his words: "purn logo haway … pratek thikani … small pn nahi disla pahije … screen size nusar perfect")
                    // the client's FULL logo on its own line under the buttons – as wide as the screen lets it be (a phone: up to 260, an
                    // unfolded phone / tablet / computer: up to 340), never cut or stretched. It carries the company's name, so the name
                    // is not written a second time.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 0, 0),
                      child: LayoutBuilder(
                        builder: (_, box) => Semantics(
                          key: const Key('home-company'),
                          label: s.company.isEmpty ? 'Rachana Construction Limited' : s.company,
                          child: ClientLogo(key: const Key('home-client'), companyId: s.site?.companyId ?? '', height: ClientLogo.sized(box.maxWidth, ClientLogo.homePhone, ClientLogo.homeWide, min: 46)),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 14, 0, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        // (3.171.0 patch 4 – SNI picture 1, option A) on Home the network's chip sits at the end of the greeting line
                        Row(children: [
                          Expanded(child: Text(_hello, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: C.greenDark))),
                          const Padding(padding: EdgeInsets.only(right: 6), child: IntrinsicWidth(child: SizedBox(height: 20, child: OverflowBox(maxHeight: 26, child: NetChip(dark: false, pad: false))))),
                        ]),
                        Row(children: [
                          Flexible(child: Text(first.isEmpty ? 'Namaskar' : first, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15))),
                          const SizedBox(width: 6),
                          const Text('👋', style: TextStyle(fontSize: 24)),
                        ]),
                        const Text('Have a productive day!', style: TextStyle(fontSize: 13, color: C.muted)),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Row(children: [
                        Expanded(
                          child: Press(
                            onTap: _site,
                            radius: 18,
                            padding: const EdgeInsets.fromLTRB(10, 9, 6, 9), // (3.121.0) smaller: the attendance tile stands beside it
                            child: Row(children: [
                              const Icon(Icons.location_on_rounded, color: C.green, size: 22),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(s.siteName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                                  Text(s.sites.length > 1 ? bi('Change site', 'साइट बदला') : (s.site?.show ?? ''),      // (3.189.0) its short name (VTR), not its code (S1)
                                       maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: C.muted)),
                                ]),
                              ),
                              if (s.sites.length > 1) const Icon(Icons.chevron_right_rounded, color: C.faint, size: 20),
                            ]),
                          ),
                        ),
                        // (3.121.0) attendance for a person who has HR on this site: a small tile left of Scan – (3.174.0) now the site
                        // home's card (ui/attend_strip.dart): Vehicle keeps only vehicle things
                        // (3.14.0) a machinery's QR label: Diesel Issue / Log Book entry / its diesel ledger for it
                        // (3.19.0) the phone's live camera – not on a computer
                        if (!onComputer) ...[
                          const SizedBox(width: 8),
                          Press(
                            key: const Key('home-scan'),
                            onTap: () => scanMachineLabel(context, onSaved: () => _load()),
                            radius: 18,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            child: const Column(children: [
                              Icon(Icons.qr_code_scanner_rounded, color: C.greenDark, size: 24),
                              Text('Scan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.greenDark)),
                            ]),
                          ),
                        ],
                      ]),
                    ),
                    // (23-11-2026, picture N7, his word: "erp sathi pn jas apan attendance sathi keley te ethe pn ek asel") FALCON's Mess under
                    // the site and Mark IN – only for a person who has HR here and only when FALCON has a mess for his site.
                    // (3.174.0, his pick of 27-11-2026: "Site home वर") on the site home where there is one – not in Vehicle
                    if (!s.siteHome) const MessStrip(),
                  ]),
                ),
              ]),
              // (3.85.0) no network / entries kept on this phone / entries kept as stock short – said at once
              _PhoneLine(onApprovals: () async {
                await openApprovals(context);
                s.loadApprovals();
              }),
              // (3.104.0) the Portal's reminder "verify your e-mail" – a small strip; nothing when he is verified or it is switched off
              const MailStrip(),
              // ---------- (3.100.0) the Advertise Corner: the Portal's posts for this site (nothing when there is none) ----------
              AdCorner(active: widget.active),
              // ---------- the stock card (green) ----------
              // (3.45.0, Mechanical update-164) a site on fuel cards (HO) keeps no stock: the cards' balances in its place
              if (three) ..._top3(s, sec, stockBox) else
              if (s.cardSite) ...[
                _HomeCards(at: at, onRefresh: () => _load(init: true)),
                if (slb != null) Padding(padding: const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 0), child: MyVehicleCard(me: slb!, onDone: () => _load(quiet: true))),      // (3.132.0)
              ] else if (slb != null && !dieselHere)
                // (3.132.0) a driver with the Log Book only: "My vehicle" in the place of the stock
                Rise(order: 1, child: Padding(padding: const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 0), child: MyVehicleCard(me: slb!, onDone: () => _load(quiet: true))))
              else if (slb != null)
                // (3.132.0, asked 16-11-2026: "diesel and log book access asel tr … card style … slide kel ki diesel ch disel slide kel ki log
                // book ch disel … card size te same") the Diesel card and the Log Book card, the same size – slide from one to the other
                Rise(order: 1, child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(children: [
                    SizedBox(
                      height: _kSwipeH,
                      child: PageView(
                        key: const Key('home-swipe'),
                        onPageChanged: (i) => setState(() => _slbPage = i),
                        children: [
                          Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.edge), child: stockBox(_kSwipeH)),
                          Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.edge), child: MyVehicleCard(me: slb!, height: _kSwipeH, onDone: () => _load(quiet: true))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (final i in [0, 1])
                        AnimatedContainer(
                          key: Key('home-dot-$i'),
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _slbPage == i ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(color: _slbPage == i ? (i == 0 ? C.green : const Color(0xFF6D2FD0)) : C.line, borderRadius: BorderRadius.circular(4)),
                        ),
                    ]),
                  ]),
                ))
              else
              Rise(order: 1, child: Padding(
                padding: const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 0),
                child: stockBox(null),
              )),
              // ---------- the four tiles ----------
              if (!ho && !three)
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 0),
                child: tiles.length <= 4
                    ? Row(children: [for (final (i, t) in tiles.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: t)]])
                    : SizedBox(height: 96, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: tiles.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, i) => SizedBox(width: 80, child: tiles[i]))),
              ),
              const SizedBox(height: Sp.block),
              if (update != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, Sp.block),
                  child: Press(
                    onTap: () => runUpdate(context, update!),
                    color: C.greenDeep,
                    border: C.greenDeep,
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const Icon(Icons.system_update_rounded, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(child: TwoLang('New version ${update!.version} – Update', 'नवीन version आली आहे', color: Colors.white, size: 15.5)),
                      const Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ]),
                  ),
                ),
              // (3.14.0) the notice of the site (Admin → Rules of this site), shown to everybody – as the web's line at the top
              if ('${s.siteRules['announce'] ?? ''}'.trim().isNotEmpty)
                Container(
                  key: const Key('home-notice'),
                  margin: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, Sp.block),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(color: C.amberSoft, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.amber.withValues(alpha: .35))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.campaign_rounded, color: C.amber),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${s.siteRules['announce']}'.trim(), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.35))),
                  ]),
                ),
              // (3.196.0) the Pending Action Centre: what waits for him in every module (urgent first) – hidden when nothing waits
              const Padding(padding: EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, 0), child: NoteWaitCard()),
              // (3.1.11, update-118) his entries in verification: waiting / sent back / approved – tap: each, with "Remind"
              const VerifyStrip(days: 1, margin: EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, Sp.block)),
              // ---------- (3.87.0) HO: My Fleet ----------
              if (three) ..._bottom3(s, sec, w3) else
              if (ho)
                Padding(padding: const EdgeInsets.fromLTRB(Sp.edge, 4, Sp.edge, 28), child: HoFleet(tick: fleetTick))
              else
              // ---------- the modules ----------
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const Expanded(child: TwoLang('Modules', 'विभाग', size: 19, weight: FontWeight.w800)),
                    TextButton(
                      key: const Key('home-all'),
                      onPressed: () => pb == null ? Scaffold.of(context).openDrawer() : pb.open(menu()),
                      style: TextButton.styleFrom(foregroundColor: C.goldInk, padding: const EdgeInsets.symmetric(horizontal: 6)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [Text('View All', style: const TextStyle(fontWeight: FontWeight.w700, color: C.goldInk)), const Icon(Icons.arrow_forward_rounded, size: 18)]),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  // (04-12-2026, "durust kr") a tile is as tall as its width asks (as before: width ÷ .95), but never shorter than its
                  // picture and name need (a folded phone's cover, a small phone – they overflowed) and never a tall empty box (a computer)
                  LayoutBuilder(
                    builder: (_, box) => GridView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        mainAxisExtent: (((box.maxWidth - 3 * 8) / 4) / .95).clamp(76.0, 112.0).toDouble(),
                      ),
                      children: [for (final (i, m) in mods.indexed) Rise(order: 2 + i, child: _ModuleCard(m: m, badge: _badge(m), onTap: () => _module(m)))], // (3.122.0) one after the other
                    ),
                  ),
                  // ---------- (3.97.0, his design 3) "Today's work · आज काय बाकी" – what waits for him, in one card. Under the tiles: the
                  // tiles never move under the finger when the other modules' figures come a moment later ----------
                  _todayCard(s),
                  const SizedBox(height: 22),
                  // ---------- today's work ----------
                  if (kKinds.any((k) => s.canSee(k.module)))
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        SectionTitle("Today's Activity", mr: 'आजची कामे · ${showDate(s.today)}', action: 'View All', onAction: () => widget.onOpenEntries('')),
                        if (loading && acts.isEmpty)
                          ...List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: Shimmer(height: 70)))
                        else if (acts.isEmpty)
                          s.cardSite
                              ? const EmptyState('No fill today yet', 'The fills of today (card or Cash) show here.', pic: 'fuel_pump')
                              : const EmptyState('No diesel entry today yet', 'Issue, Inward and Transfer of today show here.', pic: 'fuel_pump')
                        else
                          for (final a in acts.take(6)) _ActRow(a: a, onTap: () => widget.onOpenEntries(a.kind.key)),
                      ]),
                    ),
                  const SizedBox(height: 28),
                ]),
              ),
            ]),
          ),
          // (3.97.0, his design 5) past the site's picture: the small green bar at the top (the site, search, the bell, Ask)
          _MiniBar(sc: _sc, after: picH - 70, onSite: _site, onSearch: () => openSearch(context, entries: widget.onOpenEntries, reports: widget.onOpenReports), onBell: _bell, bell: () => s.crForMe + (s.rtc?.missN ?? 0) + s.keptBad + (update == null ? 0 : 1) + (VehAlerts.i.n > 0 ? 1 : 0)),
          ]),
        ),
      )),
    );
  }

  // ---------- (3.175.0) Vehicle in three: the top of one of the three – its name with Back, and its own dashboard ----------
  static const _names3 = {'fuel': ('Fuel', 'फ्युएल'), 'log': ('Logbook', 'लॉगबुक'), 'maint': ('Maintenance', 'देखभाल')};
  List<Widget> _top3(Session s, String sec, Widget Function(double? h) stockBox) {
    if (sec.isEmpty) return const [];
    Widget row(List<Widget> t) => Padding(
          padding: const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 0),
          child: Row(children: [for (final (i, x) in t.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: x)]]),
        );
    num sum(String kind) => acts.where((a) => a.kind.key == kind).fold<num>(0, (t, a) => t + (asNum(a.r['qty']) ?? 0));
    final unit = s.multiFuel ? '' : ' L';
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, Sp.edge, 0),
        child: Row(children: [
          IconButton(key: const Key('three-back'), tooltip: tr('Back'), onPressed: _back3, icon: const Icon(Icons.arrow_back_rounded, color: C.greenDark)),
          Expanded(child: Text(_names3[sec]!.$1, mr: _names3[sec]!.$2, key: Key('three-title-$sec'), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800))),
        ]),
      ),
      if (sec == 'fuel') ...[
        if (s.cardSite) _HomeCards(at: at, onRefresh: () => _load(init: true)) else Padding(padding: const EdgeInsets.fromLTRB(Sp.edge, 6, Sp.edge, 0), child: stockBox(null)),
        if (!s.cardSite)
          row([
            if (s.canSee('Diesel Inward')) _MiniTile(pic: 'inbox_tray', en: 'Inward today', mr: 'आज आले', value: loading && acts.isEmpty ? '–' : '${fmtNum(sum('inward'))}$unit', color: C.blueSoft),
            if (s.canSee('Diesel Issue')) _MiniTile(pic: 'fuel_pump', en: 'Issue today', mr: 'आज दिले', value: loading && acts.isEmpty ? '–' : '${fmtNum(sum('issue'))}$unit', color: C.greenSoft),
            if (s.canSee('Diesel Transfer')) _MiniTile(pic: 'left-right_arrow', en: 'Transfer today', mr: 'आज पाठवले', value: loading && acts.isEmpty ? '–' : '${fmtNum(sum('transfer'))}$unit', color: C.purpleSoft),
          ]),
      ],
      if (sec == 'log') ...[
        if (slb != null) Padding(padding: const EdgeInsets.fromLTRB(Sp.edge, 6, Sp.edge, 0), child: MyVehicleCard(me: slb!, onDone: () => _load(quiet: true))),
        if (!s.cardSite && s.canSee('Log Book'))
          row([
            _MiniTile(pic: 'tractor', en: 'Running', mr: 'चालू यंत्रे', value: running == null ? '–' : '$running / ${s.machines.where((m) => m.onSite(s.today)).length}', color: C.greenSoft),
            _MiniTile(pic: 'notebook', en: 'Entries today', mr: 'नोंदी (आज)', value: logEntries == null ? '–' : '$logEntries', color: C.purpleSoft),
            _MiniTile(pic: 'clipboard', en: 'Pending', mr: 'बाकी', value: lbPend == null ? '–' : '$lbPend', color: C.amberSoft),
          ]),
      ],
      if (sec == 'maint')
        row([
          if (s.canSee('Breakdown')) _MiniTile(pic: 'wrench', en: 'In breakdown', mr: 'ब्रेकडाऊन मध्ये', value: bdOpen == null ? '–' : '$bdOpen', color: C.orangeSoft),
          if (s.canSee('Maintenance')) _MiniTile(pic: 'receipt', en: 'Bills this month', mr: 'या महिन्यात bills', value: mnCount == null ? '–' : '$mnCount', color: C.blueSoft),
          if (s.canSee('Maintenance')) _MiniTile(pic: 'ledger', en: 'Spent this month', mr: 'या महिन्यात खर्च', value: mnTotal == null ? '–' : rupees(mnTotal!), color: C.amberSoft),
          _MiniTile(pic: 'shield', en: 'Alerts', mr: 'सूचना', value: '${VehAlerts.i.n}', color: C.redSoft),
        ]),
    ];
  }

  // ---------- (3.175.0) Vehicle in three: the three options – or, inside one of them, every page of its work ----------
  List<Widget> _bottom3(Session s, String sec, Map<String, List<VehWork>> w3) {
    if (sec.isEmpty) {
      final total = s.multiFuel ? null : s.stockTotal;
      final lines = {
        'fuel': s.cardSite ? ('Fuel cards and fills', 'फ्युएल कार्ड आणि भरणे') : (total == null ? ('Stock, inward, issue, transfer', 'साठा, आले, दिले, पाठवले') : ('Stock ${fmtNum(total)} L', 'साठा ${fmtNum(total)} L')),
        'log': logEntries == null ? ('Log book of the vehicles', 'गाड्यांची लॉग बुक') : ('Today $logEntries entries${lbPend == null ? '' : ' · $lbPend pending'}', 'आज $logEntries नोंदी${lbPend == null ? '' : ' · $lbPend बाकी'}'),
        'maint': VehAlerts.i.n > 0 ? ('${VehAlerts.i.n} alerts to look at', '${VehAlerts.i.n} सूचना पाहायच्या') : ('Bills, breakdown, papers', 'Bills, ब्रेकडाऊन, कागदपत्रे'),
      };
      const looks = {'fuel': ('fuel_pump', C.greenLight, C.greenEnd), 'log': ('notebook', Color(0xFF8A4FDC), Color(0xFF5E2BAA)), 'maint': ('wrench', Color(0xFFEA6A3C), Color(0xFFC0461A))};
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, k) in ['fuel', 'log', 'maint'].where((k) => w3[k]!.isNotEmpty).indexed)
              Rise(order: 1 + i, child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _Opt3(key: Key('three-$k'), pic: looks[k]!.$1, a: looks[k]!.$2, b: looks[k]!.$3, en: _names3[k]!.$1, mr: _names3[k]!.$2, line: bi(lines[k]!.$1, lines[k]!.$2), onTap: () => _open3(k)),
              )),
          ]),
        ),
      ];
    }
    final works = w3[sec]!;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const TwoLang('Work', 'कामे', size: 19, weight: FontWeight.w800),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.05,
            children: [
              for (final (i, x) in works.indexed)
                Rise(order: 1 + i, child: Press(
                  key: Key('work-${x.$1}'),
                  onTap: x.$6,
                  color: x.$5,
                  border: x.$5,
                  shadow: false,
                  radius: 18,
                  padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Pic(x.$4, size: 32),
                    Text(x.$2, mr: x.$3, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.15)),
                  ]),
                )),
            ],
          ),
          const SizedBox(height: 22),
          // Fuel: today's fuel entries – as Home's "Today's Activity" before
          if (sec == 'fuel' && kKinds.any((k) => s.canSee(k.module)))
            Container(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SectionTitle("Today's Activity", mr: 'आजची कामे · ${showDate(s.today)}', action: 'View All', onAction: () => widget.onOpenEntries('')),
                if (loading && acts.isEmpty)
                  ...List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: Shimmer(height: 70)))
                else if (acts.isEmpty)
                  s.cardSite
                      ? const EmptyState('No fill today yet', 'The fills of today (card or Cash) show here.', pic: 'fuel_pump')
                      : const EmptyState('No diesel entry today yet', 'Issue, Inward and Transfer of today show here.', pic: 'fuel_pump')
                else
                  for (final a in acts.take(6)) _ActRow(a: a, onTap: () => widget.onOpenEntries(a.kind.key)),
              ]),
            ),
          // Logbook at a site of cars (HO): My Fleet – the cars with their photos
          if (sec == 'log' && s.cardSite) HoFleet(tick: fleetTick),
          const SizedBox(height: 28),
        ]),
      ),
    ];
  }

  /// (3.97.0, his design 3) "Today's work · आज काय बाकी": what waits for him now – approvals, the Log Book entries pending, his
  /// Store work and the items below their minimum, Purchase's lines to order, the RFIs waiting for the IE, entries kept on this
  /// phone, vehicle alerts. A row: tap → that work. Nothing waiting: said so.
  /// (3.132.0) the Smart Log Book opened on one of its steps; Home reads again when it closes
  Future<void> _slb(String start) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SmartLogBookScreen(start: start)));
    if (mounted) _load(quiet: true);
  }

  Widget _todayCard(Session s) {
    // (3.132.0, Mechanical update-263, his picture "Home – Log Book only": "To do") the Smart Log Book's own work
    final me = slb, ss = me?['session'] is Map ? me!['session'] as Map : null, inn = (me?['handoverIn'] as List? ?? const []).length, asks = (me?['asks'] as List? ?? const []).length;
    final rows = <(String, String, String, String, int, Color, Color, Future<void> Function())>[
      if (inn > 0) ('slb-in', 'A vehicle is handed to you – accept it', 'तुम्हाला गाडी दिली आहे – स्वीकारा', 'left-right_arrow', inn, C.purple, C.purpleSoft, () => _slb('')),
      if (ss != null && me?['opening'] == null) ('slb-open', 'Opening photo of today', 'आजचा opening फोटो', 'camera', 1, C.purple, C.purpleSoft, () => _slb('')),
      if (ss != null && me?['opening'] != null) ('slb-close', "Close today's ${ss['shift'] ?? ''} shift – photo + say the work", 'आजची shift बंद करा – फोटो आणि कामाचे वर्णन', 'notebook', 1, C.purple, C.purpleSoft, () => _slb('close')),
      if (asks > 0) ('slb-ask', 'Smart Log Book – asked about', 'Smart Log Book – विचारले आहे', 'clipboard', asks, C.amber, C.amberSoft, () => _slb('')),
      if (s.crForMe > 0) ('appr', 'Approvals waiting for you', 'तुमच्या मंजुरीला थांबलेले', 'clipboard', s.crForMe, C.red, C.redSoft, () async {
        await openApprovals(context);
        s.loadApprovals();
      }),
      if ((lbPend ?? 0) > 0) ('log', 'Log Book entries pending', 'बाकी Log Book नोंदी', 'notebook', lbPend!, Tone.logbook.b, Tone.logbook.soft, () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LogBookScreen()))),
      if ((stMine ?? 0) > 0) ('store', 'Store – waiting for you', 'स्टोअर – तुमच्यासाठी थांबलेले', 'package', stMine!, Tone.store.b, Tone.store.soft, () => openStore(context)),
      if ((stBelow ?? 0) > 0) ('below', 'Store – below minimum', 'किमान साठ्याखालील item', 'bell', stBelow!, Tone.store.b, Tone.store.soft, () => openStore(context)),
      if ((purFree ?? 0) > 0) ('pur', 'Purchase – lines to order', 'खरेदी – मागवायचे', 'inbox_tray', purFree!, Tone.purchase.b, Tone.purchase.soft, () => openPurchase(context)),
      if ((rfiWait ?? 0) > 0) ('rfi', 'RFI waiting for the IE', 'RFI मंजुरी बाकी', 'building_construction', rfiWait!, Tone.engineering.b, Tone.engineering.soft, () => openEngineering(context)),
      if (s.kept.isNotEmpty) ('kept', 'Entries waiting on this phone', 'या फोनवर थांबलेल्या नोंदी', 'mobile_phone', s.kept.length, C.amber, C.amberSoft, () => showSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const KeptSheet())),
      if (VehAlerts.i.n > 0) ('veh', 'Vehicle alerts to look at', 'पाहायच्या वाहन सूचना', 'shield', VehAlerts.i.n, C.red, C.redSoft, () => openVehAlerts(context)),
    ];
    if (rows.isEmpty && loading) return const SizedBox.shrink();
    final total = rows.fold<int>(0, (a, r) => a + r.$5);
    return Container(
      key: const Key('home-today'),
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: softShadow(.06)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text("Today's work", mr: 'आज काय बाकी', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          if (total > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(color: const Color(0xFFE5322D), borderRadius: BorderRadius.circular(30)),
              child: Text('$total', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          const SizedBox(width: 4),
        ]),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
            child: Row(children: [
              const Icon(Icons.check_circle_rounded, color: C.green, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('Nothing waiting – all clear.', mr: 'काहीच बाकी नाही.', style: const TextStyle(fontSize: 14, color: C.greenDark, fontWeight: FontWeight.w600))),
            ]),
          ),
        for (final (i, r) in rows.indexed)
          InkWell(
            key: Key('today-${r.$1}'),
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              r.$8();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFFF1ECE1)))),
              child: Row(children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(color: r.$7, borderRadius: BorderRadius.circular(12)), alignment: Alignment.center, child: Pic(r.$4, size: 26)),
                const SizedBox(width: 12),
                Expanded(child: TwoLang(r.$2, r.$3, size: 14.5, weight: FontWeight.w600)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(color: r.$6, borderRadius: BorderRadius.circular(30)),
                  child: Text('${r.$5}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
                const Icon(Icons.chevron_right_rounded, color: C.faint),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// (3.97.0, his design 5) Home scrolled past the site's picture: a small green bar at the top – the Rachana mark, RCL ERP and the
/// site (tap: change it), search, the bell with its count, Ask. (3.99.0) It stays the whole time the site's picture is scrolled away.
class _MiniBar extends StatefulWidget {
  const _MiniBar({required this.sc, required this.after, required this.onSite, required this.onSearch, required this.onBell, required this.bell});
  final ScrollController sc;
  final double after;
  final VoidCallback onSite, onSearch, onBell;
  final int Function() bell;
  @override
  State<_MiniBar> createState() => _MiniBarState();
}

class _MiniBarState extends State<_MiniBar> {
  bool show = false;
  ScrollController get sc => widget.sc;
  double get after => widget.after;
  VoidCallback get onSite => widget.onSite;
  VoidCallback get onSearch => widget.onSearch;
  VoidCallback get onBell => widget.onBell;
  int Function() get bell => widget.bell;

  @override
  void initState() {
    super.initState();
    sc.addListener(_moved);
  }

  @override
  void dispose() {
    sc.removeListener(_moved);
    super.dispose();
  }

  void _moved() {
    if (!sc.hasClients) return;
    final p = sc.position;
    // (3.99.0, asked 11-11-2026: "je top la asel te frzz kar") there the whole time the site's picture is gone – scrolling up or down
    final now = p.pixels > after;
    if (now != show) setState(() => show = now);
  }

  @override
  Widget build(BuildContext context) => Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: Builder(
          builder: (context) {
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, -.25), end: Offset.zero).animate(a), child: c)),
              child: !show
                  ? const SizedBox.shrink()
                  : AnnotatedRegion<SystemUiOverlayStyle>(
                      key: const Key('home-mini'),
                      value: SysBars.darkTop(context), // (3.203.0) ui/sys_bars.dart
                      child: Container(
                        padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 6, 8, 10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.greenLight, C.green, C.greenEnd]),
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
                          boxShadow: [BoxShadow(color: C.greenDeep.withValues(alpha: .25), blurRadius: 14, offset: const Offset(0, 5))],
                        ),
                        // (04-12-2026, "purn logo … pratek thikani … small pn nahi") his FULL logo, as wide as the bar lets it be; the site's
                        // name under it (a tap changes the site, as before). A narrow screen (a folded phone's cover, a small phone): the logo
                        // has its own line beside the assistant, the site with search and the bell under it – the logo is never squeezed small.
                        child: Builder(builder: (context) {
                          final narrow = MediaQuery.sizeOf(context).width < 340;
                          final site = SessionScope.of(context).siteName;
                          Widget logo(double max) => LayoutBuilder(
                                builder: (_, box) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: ClientLogo(key: const Key('home-mini-client'), companyId: SessionScope.of(context).site?.companyId ?? '', height: ClientLogo.fit(math.min(box.maxWidth, 280), min: 40, max: max), radius: 11),
                                ),
                              );
                          final siteLine = Text('$site ▾', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xF2FFFFFF)));
                          final search = IconButton(tooltip: tr('Search'), onPressed: onSearch, icon: const Icon(Icons.search_rounded, color: Colors.white));
                          final bellBtn = Badge(isLabelVisible: bell() > 0, label: Text('${bell()}'), child: IconButton(tooltip: tr('For you'), onPressed: onBell, icon: const Icon(Icons.notifications_none_rounded, color: Colors.white)));
                          if (narrow) {
                            return Column(mainAxisSize: MainAxisSize.min, children: [
                              Row(children: [Expanded(child: InkWell(onTap: onSite, child: logo(ClientLogo.barNarrowMax))), const SizedBox(width: 6), const AskBot(size: 36)]),
                              Row(children: [Expanded(child: InkWell(onTap: onSite, child: siteLine)), search, bellBtn]),
                            ]);
                          }
                          return Row(children: [
                            Expanded(
                              child: InkWell(
                                onTap: onSite,
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [logo(ClientLogo.barMax), const SizedBox(height: 3), siteLine]),
                              ),
                            ),
                            search,
                            bellBtn,
                            const SizedBox(width: 2),
                            const AskBot(size: 36),
                          ]);
                        }),
                      ),
                    ),
            );
          },
        ),
      );
}

/// (3.83.0) Home's left edge: a swipe from it brings the page back over the menu behind it, as the drawer opened by a swipe.
class _EdgeOpen extends StatelessWidget {
  const _EdgeOpen({required this.pb, required this.menu, required this.child});
  final PushBackState? pb;
  final Widget Function({bool behind}) menu;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final pb = this.pb;
    if (pb == null) return child;
    return Stack(children: [
      Positioned.fill(child: child),
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: 18,
        child: GestureDetector(
          key: const Key('home-edge'),
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (d) => pb.drag(menu(), d.delta.dx),
          onHorizontalDragEnd: (d) => pb.dragEnd(d.primaryVelocity ?? 0),
        ),
      ),
    ]);
  }
}

/// (3.31.0) the colours of the places in the stock bar (gold, light green, …)
const _locTone = [C.goldLight, Color(0xFF90D7AE), Color(0xFFACC0F5), Color(0xFFECAA98)];

/// (3.31.0) ≡ – every module he may open, Call, Approvals, My settings, Help.
class _HomeMenu extends StatelessWidget {
  const _HomeMenu({required this.mods, required this.onModule, required this.onHelp, this.behind = false});
  final List<ModuleTile> mods;
  final Future<void> Function(ModuleTile m) onModule;

  /// (3.83.0) behind the page (push back) – else the drawer over it, as before
  final bool behind;

  /// Help opens from Home (the menu closes first).
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    Widget row(String key, String pic, String en, String mr, Color soft, VoidCallback onTap, {Widget? trailing}) => ListTile(
          key: Key(key),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(13)), alignment: Alignment.center, child: Pic(pic, size: 28)),
          title: Text(en, mr: mr, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
          trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: C.faint),
          onTap: () {
            final pb = behind ? PushBack.maybeOf(context) : null;
            if (pb != null) {
              pb.close();
            } else {
              Navigator.pop(context);
            }
            onTap();
          },
        );
    final list = SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(8, 12, 8, 24), children: [
          // (3.127.0, asked 15-11-2026: "three line la click kela natr … Sketchline logo lion cha, tyach khali name Sketchline, tyach
          // khali small madhe Version Lion – je mi Portal madhe save kru shakel") the product: its logo, its name and its line – all
          // three from the Portal's Branding (the built-in ones until then)
          const Padding(padding: EdgeInsets.fromLTRB(8, 6, 8, 0), child: ProductBlock(key: Key('menu-brand'))),
          const Divider(height: 20, indent: 12, endIndent: 12, color: C.line),
          const Padding(padding: EdgeInsets.fromLTRB(12, 4, 12, 6), child: Text('Modules', mr: 'विभाग', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.muted))),
          for (final m in mods) row('menu-${m.en}', m.pic, m.en, m.mr, m.soft, () => onModule(m)),
          const Divider(height: 24, indent: 12, endIndent: 12),
          // (3.26.0) a call with a web or app user (Android) – the number of missed calls on it
          if (s.rtc != null)
            row('home-call', 'mobile_phone', 'Call', 'कॉल', C.greenSoft, () => openCallPick(context),
                trailing: (s.rtc?.missN ?? 0) > 0 ? Badge(label: Text('${s.rtc!.missN}'), child: const Icon(Icons.chevron_right_rounded, color: C.faint)) : null),
          row('menu-approvals', 'clipboard', 'Approvals', 'मंजुरी', C.amberSoft, () async {
            await openApprovals(context);
            s.loadApprovals();
          }, trailing: s.crForMe > 0 ? Badge(label: Text('${s.crForMe}'), child: const Icon(Icons.chevron_right_rounded, color: C.faint)) : null),
          row('menu-settings', 'gear', 'My settings', 'माझ्या सेटिंग्ज', C.slateSoft, () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()))),
          // (3.84.0) the app's link to another person – the latest version, he installs it and signs in (core/app_share.dart)
          if (canShareApp()) // (24-12-2026) an iPhone: when its App Store page is known
          row('menu-share', 'outbox_tray', 'Share app', 'App share करा', C.goldSoft, () async {
            final nav = Navigator.of(context, rootNavigator: true); // (the menu is gone when the share comes back)
            final shared = await appShare(appShareText());
            if (!shared && nav.mounted) toast(nav.context, 'The app\'s link is copied – paste it in WhatsApp or a message.');
          }),
          row('menu-help', 'robot', 'Help & Support', 'मदत', C.blueSoft, onHelp),
        ]),
      );
    // (3.83.0) behind the page (push back): the menu on the ground behind it; else the drawer over the page, as before
    return behind ? Material(type: MaterialType.transparency, child: list) : Drawer(backgroundColor: C.bg, child: list);
  }
}

/// (3.31.0) Help & Support: ask the robot, or the guide of a page (the web's "?").
Future<void> openHelp(BuildContext context) async {
  final s = SessionScope.read(context);
  // (3.45.0) a site on fuel cards has no Inward / Transfer – its page Fuel Cards instead
  final pages = [
    ('diesel', 'Diesel Issue', 'fuel_pump'),
    if (!s.cardSite) ...[('inward', 'Diesel Inward', 'inbox_tray'), ('transfer', 'Diesel Transfer', 'left-right_arrow')],
    if (s.cardSite && s.canSee('Fuel Cards')) ('cards', 'Fuel Cards', 'ledger'),
    if (s.canSee('Maintenance')) ('mnt', 'Maintenance', 'wrench'),      // (3.46.0; 3.50.0: at every site)
    ('log', 'Log Book', 'notebook'), ('brk', 'Breakdown', 'wrench'), ('approvals', 'Approvals', 'clipboard'), ('settings', 'My settings', 'gear'),
  ];
  final pick = await showSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => SafeArea(
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(Sp.edge, 0, Sp.edge, Sp.edge), children: [
        const TwoLang('Help & Support', 'मदत', size: 20, weight: FontWeight.w700),
        const SizedBox(height: 12),
        Press(
          key: const Key('help-ask'),
          onTap: () => Navigator.pop(c, '_ask'),
          radius: 18,
          shadow: false,
          color: C.greenSoft,
          border: C.greenSoft,
          padding: const EdgeInsets.all(12),
          child: const Row(children: [
            Pic('robot', size: 36),
            SizedBox(width: 12),
            Expanded(child: TwoLang('Ask the app', 'ॲपला विचारा', size: 16, weight: FontWeight.w700)),
            Icon(Icons.chevron_right_rounded, color: C.faint),
          ]),
        ),
        const SizedBox(height: 14),
        const Text('Guides', mr: 'मार्गदर्शन', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.muted)),
        const SizedBox(height: 6),
        for (final p in pages)
          ListTile(
            key: Key('help-${p.$1}'),
            contentPadding: EdgeInsets.zero,
            leading: Pic(p.$3, size: 30),
            title: Text(p.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.chevron_right_rounded, color: C.faint),
            onTap: () => Navigator.pop(c, p.$1),
          ),
      ]),
    ),
  );
  if (pick == null || !context.mounted) return;
  if (pick == '_ask') {
    await openAssistant(context);
  } else {
    await showGuide(context, pick);
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({super.key, required this.icon, required this.tip, required this.onTap});
  final IconData icon;
  final String tip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(side: BorderSide(color: C.line)),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: Padding(padding: const EdgeInsets.all(7), child: Icon(icon, color: C.greenDark, size: 22))),
        ),
      );
}

/* (3.85.0, asked 04-11-2026) A LINE ON HOME: no network – the app works from this phone (Diesel Issue, Inward, Transfer are kept here and
 * sent by themselves); entries kept on this phone; entries kept as stock short on the server (saved by themselves when the stock comes);
 * the stock shown is less the diesel that waits. Nothing to say: nothing shown. */
class _PhoneLine extends StatelessWidget {
  const _PhoneLine({required this.onApprovals});
  final VoidCallback onApprovals;
  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context), site = s.site?.code ?? '';
    final wait = s.kept.where((x) => x['site'] == site && x['state'] != 'refused').length, bad = s.keptBad;
    num held = 0;
    for (final h in s.stockHeld.values) {
      held += (h['wait'] ?? 0) + (h['short'] ?? 0);
    }
    final lines = <(String, Color, VoidCallback?)>[
      if (s.offline) (bi('No network – working from this phone. Diesel Issue, Inward and Transfer are kept here and sent by themselves when the network is back.', 'नेटवर्क नाही – ॲप फोनवरून चालू आहे. Diesel Issue, Inward आणि Transfer इथे ठेवले जातात आणि नेटवर्क आल्यावर आपोआप पाठवले जातात.'), C.amberSoft, null),
      if (wait > 0) (bi('$wait ${wait == 1 ? 'entry' : 'entries'} on this phone – sent by themselves when the network is back', '$wait entry फोनवर – नेटवर्क आल्यावर आपोआप जातील'), C.amberSoft, () => showSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const KeptSheet())),
      if (bad > 0) (bi('$bad kept on this phone not saved – open to see why', '$bad फोनवरच्या entry सेव्ह झाल्या नाहीत – कारण पहा'), C.redSoft, () => showSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const KeptSheet())),
      if (s.crShort > 0) (bi('${s.crShort} stock short – saved by themselves when the stock comes (Approvals)', '${s.crShort} stock कमी – stock आल्यावर आपोआप save होतील (Approvals)'), C.amberSoft, onApprovals),
      if (held > 0 && !s.cardSite) (bi('Stock shown is less ${fmtNum(held)} L that waits (verification / stock short) – already given', 'दाखवलेला stock: थांबलेले ${fmtNum(held)} L (verification / stock कमी) आधीच वजा'), C.blueSoft, onApprovals),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: const Key('home-phone-line'),
      padding: const EdgeInsets.fromLTRB(Sp.edge, 10, Sp.edge, 0),
      child: Column(children: [
        for (final (t, bg, tap) in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: tap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
                  child: Row(children: [
                    Expanded(child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.3))),
                    if (tap != null) const Icon(Icons.chevron_right_rounded, color: C.muted),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// (3.132.0) the Diesel card and the "My vehicle" card side by side: the same height
const double _kSwipeH = 228;

class _MiniTile extends StatelessWidget {
  const _MiniTile({required this.pic, required this.en, required this.mr, required this.value, required this.color});
  final String pic, en, mr, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        height: 96,
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Pic(pic, size: 30),
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, style: const TextStyle(fontSize: 10.5, color: C.muted, fontWeight: FontWeight.w500))),
        ]),
      );
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.m, required this.onTap, this.badge = 0});
  final ModuleTile m;
  final VoidCallback onTap;
  /// (3.97.0, his design 4) what waits in that module – a red badge on its tile
  final int badge;
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(
          child: Press(
            onTap: onTap,
            radius: 18,
            color: m.soft,
            border: m.soft,
            shadow: false,
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Pic(m.pic, size: 34),
              const SizedBox(height: 6),
              SizedBox(
                height: 16,
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(m.en, mr: m.mr, maxLines: 1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color.lerp(m.color, C.ink, .45)))),
              ),
            ]),
          ),
        ),
        if (badge > 0)
          Positioned(
            top: 4,
            right: 4,
            child: IgnorePointer(
              child: Container(
                key: Key('mod-badge-${m.native}'),
                constraints: const BoxConstraints(minWidth: 22),
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(color: const Color(0xFFE5322D), borderRadius: BorderRadius.circular(11), border: Border.all(color: Colors.white, width: 2)),
                alignment: Alignment.center,
                child: Text(badge > 99 ? '99+' : '$badge', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
              ),
            ),
          ),
      ]);
}

class _ActRow extends StatelessWidget {
  const _ActRow({required this.a, required this.onTap});
  final _Act a;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final r = a.r, k = a.kind;
    final title = switch (k.key) {
      'issue' => '${r['no'] ?? ''}  •  ${fmtNum(asNum(r['qty']))} L',
      'inward' => '${'${r['pump'] ?? ''}'.isEmpty ? 'Received' : r['pump']}  •  ${fmtNum(asNum(r['qty']))} L',
      _ => '${r['from'] ?? ''} › ${r['to'] ?? ''}  •  ${fmtNum(asNum(r['qty']))} L',
    };
    final sub = switch (k.key) {
      'issue' => '${r['driver'] ?? ''}'.isNotEmpty ? 'Operator: ${r['driver']}' : '${r['type'] ?? ''} · ${r['source'] ?? ''}',
      'inward' => 'Received at ${r['location'] ?? ''}',
      _ => '${r['remark'] ?? ''}'.isNotEmpty ? '${r['remark']}' : 'By: ${r['enteredBy'] ?? ''}',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Press(
        onTap: onTap,
        radius: 18,
        shadow: false,
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          Container(width: 52, height: 52, decoration: BoxDecoration(color: k.soft, borderRadius: BorderRadius.circular(15)), alignment: Alignment.center, child: Pic(k.key == 'issue' ? picOfType('${r['type'] ?? ''}') : k.pic, size: 36)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k.en, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: C.muted)),
            ]),
          ),
          if ('${r['shift'] ?? ''}'.isNotEmpty) Pill('${r['shift']}', color: k.color, bg: k.soft),
          const Icon(Icons.chevron_right_rounded, color: C.faint),
        ]),
      ),
    );
  }
}

/// (3.45.0, Mechanical update-164) Home at a site on fuel cards (HO): every card's balance now (opening + payments − fills), the total
/// of the Active cards in big; a card short of money in red. Tap: the page Fuel Cards (when he may open it).
class _HomeCards extends StatelessWidget {
  const _HomeCards({required this.at, required this.onRefresh});
  final DateTime? at;
  final VoidCallback onRefresh;
  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    // (3.129.0, Mechanical update-258, asked 16-11-2026: "fuel card balance mhannje account balance aahe … ethe account balance disayla
    // haw") the cards of a fuel account all show that ONE balance: the account is counted once – never its cards added up; a card on
    // its own (no account) with its own balance, as before
    final accts = s.accounts.where((a) => a.active).toList();
    final act = s.cards.where((c) => c.active && s.accountOf(c) == null).toList();
    final total = accts.fold<num>(0, (a, x) => a + x.balance) + act.fold<num>(0, (a, c) => a + c.balance);
    final none = accts.isEmpty && act.isEmpty;
    final open = s.canSee('Fuel Cards') ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FuelCardsScreen())) : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.edge, 12, Sp.edge, 0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('home-cards'),
          borderRadius: BorderRadius.circular(24),
          onTap: open,
          child: Ink(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.greenLight, C.green, C.greenEnd]),
              boxShadow: [BoxShadow(color: C.green.withValues(alpha: .3), blurRadius: 22, offset: const Offset(0, 10))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .1), border: Border.all(color: Colors.white.withValues(alpha: .45), width: 1.5)),
                  alignment: Alignment.center,
                  child: const Icon(Icons.credit_card_rounded, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    accts.isNotEmpty
                        ? const Text('Fuel account – balance', mr: 'फ्युएल account – शिल्लक', key: Key('home-acct-title'), style: TextStyle(fontSize: 14, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w500))
                        : const Text('Fuel cards – balance', mr: 'फ्युएल कार्ड – शिल्लक', style: TextStyle(fontSize: 14, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w500)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(none ? '–' : rupees(total), key: const Key('home-cards-total'), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, height: 1.15)),
                    ),
                  ]),
                ),
                IconButton(
                  tooltip: tr('Refresh'),
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .14), fixedSize: const Size(40, 40)),
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
                ),
              ]),
              const SizedBox(height: 8),
              if (none)
                const Text('No fuel card yet – add them in Fuel Cards.', mr: 'अजून fuel card नाही – Fuel Cards मध्ये भरा.', style: TextStyle(fontSize: 12.5, color: Color(0xE6FFFFFF)))
              else
                Wrap(spacing: 8, runSpacing: 6, children: [
                  // (3.129.0) each account once, with its balance (red under its "Alert below ₹" or below 0)
                  for (final a in accts)
                    Container(
                      key: Key('home-acct-${a.name}'),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: a.balance < 0 || a.low ? C.red : Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (a.low) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.warning_amber_rounded, size: 15, color: Colors.white)),
                        Text('${a.name}  ${rupees(a.balance)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                      ]),
                    ),
                  for (final c in act)
                    Container(
                      key: Key('home-card-${c.name}'),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      // (3.88.0, Mechanical update-213) below its "Alert below ₹": red, with a mark
                      decoration: BoxDecoration(color: c.balance < 0 || c.low ? C.red : Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (c.low) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.warning_amber_rounded, size: 15, color: Colors.white)),
                        Text('${c.name}${c.last4.isEmpty ? '' : ' ••${c.last4}'}  ${rupees(c.balance)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                      ]),
                    ),
                ]),
              if (at != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    const Icon(Icons.schedule_rounded, size: 13, color: Color(0xCCFFFFFF)),
                    const SizedBox(width: 4),
                    Text('Updated ${at!.hour % 12 == 0 ? 12 : at!.hour % 12}:${at!.minute.toString().padLeft(2, '0')} ${at!.hour < 12 ? 'AM' : 'PM'}', style: const TextStyle(fontSize: 11.5, color: Color(0xCCFFFFFF))),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// (3.175.0, his pictures of 29-11-2026) one of Vehicle's three options: its picture, its name and one line of today – in its own colour.
class _Opt3 extends StatelessWidget {
  const _Opt3({super.key, required this.pic, required this.a, required this.b, required this.en, required this.mr, required this.line, required this.onTap});
  final String pic, en, mr, line;
  final Color a, b;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b]),
              boxShadow: [BoxShadow(color: b.withValues(alpha: .28), blurRadius: 20, offset: const Offset(0, 9))],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 10, 18),
                child: Row(children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .16), border: Border.all(color: Colors.white.withValues(alpha: .45), width: 1.5)),
                    alignment: Alignment.center,
                    child: Pic(pic, size: 32),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(en, mr: mr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, height: 1.15)),
                      const SizedBox(height: 3),
                      Text(line, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w500)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 30),
                ]),
              ),
            ),
          ),
        ),
      );
}
