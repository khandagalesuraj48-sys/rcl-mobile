/* THE PERSON ON THIS PHONE: signed in on the Portal or not, his sites (and the modules he has there), the site open, what he
 * may open on it (the same Edit / View / None as on the web – set by the site's Admin) and the site's lists the screens need
 * (machinery, drivers, pumps, locations, stock). Every number comes from Mechanical, as on the web. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'alerts.dart';
import 'api.dart';
import 'live_chan.dart';
import 'net_cfg.dart'; // (06-12-2026) the network settings of the Portal's step 25
import 'app_kind.dart';
import 'code_words.dart';
import 'meet.dart';
import 'rtc.dart';
import 'format.dart';
import 'fuel.dart';
import 'attend.dart' show AttendStore;
import 'attend_remind.dart' show AttendRemind;
import 'hr_cache.dart';
import 'kept_pic.dart' show KeptPic;
import 'hr_track.dart';
import 'lang.dart';
import 'safe_keep.dart';
import 'site_show.dart';
import 'sitewords.dart';
export 'site_show.dart';      // (3.189.0) siteShow – a site's short name where its code was shown
export 'fuel.dart';      // (3.44.0) kFuels, fuelUnit, fuelText – for every screen that has the session

enum Stage { starting, signedOut, setPassword, pickSite, opening, ready, waiting }

class Module {
  Module(this.key, this.name, this.url, {this.driver = false});
  final String key, name, url;

  /// (3.142.0) Mechanical given as a DRIVER from the Driver Master (the Portal's api/driverlogin – his access line marked
  /// pages = { driver: "Yes" }): his Log Book is the Smart Log Book (smart_logbook.dart oldLbFor)
  final bool driver;
  Map<String, Object> toJson() => {'key': key, 'name': name, 'url': url, if (driver) 'driver': true};      // (3.85.0) kept on the phone for opening with no network
}

/// (3.204.0) Mechanical refused a site: it has no database for it ("This site is not set up (TSP)." – a site made for HR only), or the Portal
/// gives him no Mechanical there ("noaccess").
bool mechNotThere(ApiError e) => e.message.startsWith('This site is not set up') || e.code == 'noaccess';

/// (3.204.0) …and he has nothing else at that site: why, in plain words.
String mechNotThereWords(String site) => bi('$site has no Mechanical yet – only Sketchline sets up its database, and you have no HR there. Ask the Super Admin; your other sites open as before.',
    '$site साठी Mechanical अजून set up झालेले नाही – त्याचा database फक्त Sketchline बनवते, आणि तिथे तुम्हाला HR नाही. Super Admin ला सांगा; तुमच्या बाकी sites नेहमीसारख्या उघडतात.');

class SiteChoice {
  SiteChoice(this.code, this.name, this.company, this.modules, {this.companyId = '', this.short = ''});
  final String code, name, company;

  /// (3.189.0) the site's short name of the Portal (S1 → "VTR") – SHOWN in place of [code]; the code stays inside
  final String short;
  String get show => short.trim().isNotEmpty ? short.trim() : code;

  /// (3.124.0) the company's id in the Portal – its own logo is asked for with it (ui/brand.dart ClientMark)
  final String companyId;
  final List<Module> modules;
  Map<String, Object> toJson() => {'code': code, 'name': name, 'company': company, 'companyId': companyId, if (short.isNotEmpty) 'short': short, 'modules': [for (final m in modules) m.toJson()]};
  static SiteChoice? fromJson(Object? j) {
    if (j is! Map || '${j['code'] ?? ''}'.isEmpty) return null;
    return SiteChoice('${j['code']}', '${j['name'] ?? j['code']}', '${j['company'] ?? ''}', [
      for (final m in (j['modules'] as List? ?? const []).whereType<Map>())
        if ('${m['url'] ?? ''}'.startsWith('https://')) Module('${m['key'] ?? ''}', '${m['name'] ?? ''}', '${m['url']}', driver: m['driver'] == true)
    ], companyId: '${j['companyId'] ?? ''}', short: '${j['short'] ?? ''}');
  }
  Module? module(String key) {
    for (final m in modules) {
      if (m.key == key) return m;
    }
    return null;
  }
}

/// (3.45.0, Mechanical update-164) "Cash": a fill at a site on fuel cards paid without a card
const kCash = 'Cash';

/// (3.45.0, Mechanical update-164) a fuel card of a site on fuel cards, with its balance now
class FuelCard {
  FuelCard(this.m);
  final Map<String, dynamic> m;
  String get name => '${m['name'] ?? ''}';
  String get last4 => '${m['last4'] ?? ''}';
  String get type => '${m['type'] ?? 'Fuel card'}';
  List<String> get cars => [for (final x in (m['cars'] as List? ?? const [])) '$x'];
  num get opening => m['opening'] is num ? m['opening'] as num : 0;
  String get openDate => '${m['openDate'] ?? ''}';
  bool get active => m['active'] != false;
  num get paid => m['paid'] is num ? m['paid'] as num : 0;
  num get spent => m['spent'] is num ? m['spent'] as num : 0;
  num get balance => m['balance'] is num ? m['balance'] as num : 0;
  String get lastFill => '${m['lastFill'] ?? ''}';
  bool get used => m['used'] == true;
  // (3.47.0, Mechanical update-166) its details – the number itself is never kept (only its last 4 digits)
  String get issuer => '${m['issuer'] ?? ''}';
  String get holder => '${m['holder'] ?? ''}';
  /// its expiry month, yyyy-MM ('' = not given)
  String get expiry => '${m['expiry'] ?? ''}';
  String get custId => '${m['custId'] ?? ''}';
  /// the days to its last good day (the end of its expiry month) – the server's; null = no expiry; below 0 = expired
  int? get expDays => m['expDays'] is num ? (m['expDays'] as num).toInt() : null;
  /// (3.88.0, Mechanical update-213) "Alert below ₹" – null = no alert; low = Active and its balance below it
  num? get lowAt => m['lowAt'] is num && (m['lowAt'] as num) > 0 ? m['lowAt'] as num : null;
  bool get low => active && lowAt != null && balance < lowAt!;
  /// 08/2029
  String get expiryMY => RegExp(r'^\d{4}-\d{2}$').hasMatch(expiry) ? '${expiry.substring(5)}/${expiry.substring(0, 4)}' : '';
  /// (3.129.0, Mechanical update-258) its fuel account ('' = a card on its own, as before) – the account holds the balance
  String get account => '${m['account'] ?? ''}';
  /// (3.129.0, Mechanical update-258) a fuel card's whole number ('' = not given / a bank card)
  String get cardNo => '${m['cardNo'] ?? ''}';
}

/// (3.129.0, Mechanical update-258, asked 16-11-2026: "fuel card balance mhannje account balance aahe") a fuel ACCOUNT (BPCL
/// SmartFleet …): the payments go onto it, its cards (one a vehicle) spend it – every card of it shows this one balance.
class FuelAccount {
  FuelAccount(this.m);
  final Map<String, dynamic> m;
  String get name => '${m['name'] ?? ''}';
  String get company => '${m['company'] ?? ''}';
  bool get active => m['active'] != false;
  num get balance => m['balance'] is num ? m['balance'] as num : 0;
  num? get lowAt => m['lowAt'] is num && (m['lowAt'] as num) > 0 ? m['lowAt'] as num : null;
  bool get low => active && lowAt != null && balance < lowAt!;
}

/// (Mechanical update-380, 31-12-2026 – his words: "ethe nay samajat he kay aahe farana aahe ki hydra ahe ki other kay") WHICH machinery it is, in words: its Type, and its Machinery Name when that says more – "50 MT CRANE",
/// "EXCAVATOR – Tata 210", "JCB 3DX"; the same words never twice (the web's mKind). For the screens – the printed papers keep the Type.
String machineKind(Map? m) {
  if (m == null) return '';
  String s(Object? v) => '${v ?? ''}'.trim();
  String k(String v) => v.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9\u0900-\u097F]+'), ' ').trim();
  final t = s(m['type']), n = s(m['name']), a = ' ${k(t)} ', b = ' ${k(n)} ', id = s(m['id'] ?? m['no']);
  if (b.trim().isEmpty || k(n) == k(id) || a.contains(b)) return t;
  return a.trim().isEmpty || b.contains(a) ? n : '$t – $n';
}

/// (3.277.0, Mechanical update-398) the ways of an entry whose overtime stands apart from its own hours (the web's OT_APART).
const kOtApart = ['Hrs', 'KM + Hrs', 'Time', 'Trip', 'Day'];

/// The overtime hours kept apart on a saved entry (its works' "_otx"), 0 = none – the web's otApart.
num otApart(Map r) {
  final w = r['itemWork'], v = w is Map ? asNum(w['_otx']) : null;
  return v != null && v > 0 ? v : 0;
}

class Machine {
  Machine(this.m);
  final Map<String, dynamic> m;
  String get id => (m['id'] ?? '').toString();
  String get name => (m['name'] ?? '').toString();
  String get type => (m['type'] ?? '').toString();
  /// Its type and name in words – what a screen says ([machineKind]).
  String get kind => machineKind(m);
  String get owner => (m['owner'] ?? '').toString();
  String get ownership => (m['ownership'] ?? '').toString();
  String get status => (m['status'] ?? 'Active').toString();
  bool get active => status != 'Inactive';
  /// (15-10-2026, update-115) On the site on [dk] (yyyy-mm-dd): from its "Active From" until the day BEFORE its "Inactive
  /// From" – the same rule as the server's check of an entry. From that date it is not offered where an entry is made.
  /// (3.1.12, Mechanical update-119) A machinery may be on a site several times: its EARLIER periods (it left and came back –
  /// Mechanical's "earlier": [{from, until}], until = the first day away) count too.
  bool onSite(String dk) {
    String d(String k) { final v = '${m[k] ?? ''}'; return v.length >= 10 ? v.substring(0, 10) : v; }
    final af = d('activeFrom'), inf = d('inactiveFrom');
    if (dk.isEmpty) return active;
    for (final p in (m['earlier'] as List? ?? const []).whereType<Map>()) {
      final f = '${p['from'] ?? ''}', u = '${p['until'] ?? ''}';
      if (u.isNotEmpty && (f.isEmpty || f.compareTo(dk) <= 0) && dk.compareTo(u) < 0) return true;
    }
    if (af.isNotEmpty && af.compareTo(dk) > 0) return false;
    if (status == 'Inactive' && (inf.isEmpty || inf.compareTo(dk) <= 0)) return false;
    return true;
  }
  bool get debit => (m['supply'] ?? '') == 'Debit Basis'; // no readings are kept for diesel on Debit Basis
  /// (3.44.0, Mechanical update-163) its fuel – Asset Master → Fuel: Diesel / Petrol / CNG / Electric (none = Diesel)
  String get fuel => kFuels.contains('${m['fuel'] ?? ''}') ? '${m['fuel']}' : 'Diesel';
  List<String> _list(String k) => (m[k] is List) ? (m[k] as List).map((e) => e.toString()).toList() : <String>[];
  String get lbFormat => (m['lbFormat'] ?? 'A').toString();

  /// Its own Log Book format fixes its ways (as the web: LB_FMT_MODES).
  static const fmtModes = {'B': ['KM', 'Hrs', 'KM + Hrs', 'Trip'], 'C': ['KM'], 'D': ['Hrs'], 'E': ['Hrs'], 'F': ['Time'], 'G': ['Time'], 'H': ['Trip'], 'I': ['Trip']};
  List<String> get _base {
    final f = fmtModes[lbFormat];
    if (f != null) return f;
    final md = _list('modes');
    if (md.isNotEmpty) return md;
    final w = _list('worksOn'), o = <String>[];
    if (w.contains('KM')) o.add('KM');
    if (w.contains('Hrs')) o.add('Hrs');
    if (w.contains('KM + Hrs') || (w.contains('KM') && w.contains('Hrs'))) o.add('KM + Hrs');
    for (final x in ['Time', 'Trip', 'Day']) {
      if (w.contains(x)) o.add(x);
    }
    return o;
  }

  /// A machinery on hours may also have a day on Time (its meter gave no reading) – as the web (update-76).
  static List<String> _timeX(List<String> l) => l.any(hasHr) && !l.contains('Time') ? ['Time'] : [];

  /// Every way it may be measured by (Asset Master "Measured by", its format).
  List<String> get modes => [..._base, ..._timeX(_base)];

  /// The ways picked only on a special day (Time: the hour meter gave no reading).
  List<String> get modesX => m['modesX'] is List ? _list('modesX') : _timeX(_base);
  List<String> get modesMain => modes.where((w) => !modesX.contains(w)).toList();

  /// The way picked by itself: when there is only one usual way (as on the web).
  String get wayAuto => modesMain.length == 1 ? modesMain.first : '';

  /// (3.1.9, asked 16-10-2026: "vehicle select kel ki auto tyach km km+hrs trip je kay asel te auto select") THE LOG BOOK: the
  /// way is picked by itself, as on the web – the way of its last entry ([last], from the server), else its Asset Master unit,
  /// else its first way. It can still be changed (Idle, Holiday, Breakdown, a day on Time …).
  String logWay([String last = '']) {
    final main = modesMain, u = '${m['unit'] ?? ''}';
    if (last.isNotEmpty && main.contains(last)) return last;
    if (main.contains(u)) return u;
    return main.isNotEmpty ? main.first : '';
  }

  /// (3.1.8, Mechanical update-116) A DIESEL FILL: KM / Hrs / KM + Hrs by itself from the Asset Master – the readings its meters
  /// give; nothing to pick (only "No reading" when its meter is broken). '' = no meter (no reading).
  String get dieselWay {
    final md = modes, unit = '${m['unit'] ?? ''}';
    if (const ['KM', 'Hrs', 'KM + Hrs'].contains(unit) && md.contains(unit)) return unit;
    final k = md.any(hasKm), h = md.any(hasHr);
    return k && h && md.contains('KM + Hrs') ? 'KM + Hrs' : k ? 'KM' : h ? 'Hrs' : '';
  }
  bool get waterTanker => lbFormat == 'I';

  /// (3.224.0, Mechanical update-355 – his words: "ASSET MADEHCH OVERTIME ASA OPTION DE"; his pick: the tick in Asset Master, the rate the BOQ's)
  /// Asset Master → "Overtime – Paid per hour": its overtime hours are typed on its KM entry, in its BOQ's work per hour.
  bool get overtime => m['overtime'] == true;

  /// The hours of an entry by [way] are the overtime typed on it (the web's otOn): ticked, by KM, a KM meter, not a water tanker.
  bool otOn(String way) => overtime && way == 'KM' && modes.any(hasKm) && !waterTanker;

  /// (3.277.0, Mechanical update-398 – his words: "asset madhe jr on asel tr extra takaycha option haa aahe all machinery") every other way – Hrs,
  /// KM + Hrs, Time, Trip, Day: its overtime stands APART from the entry's own hours ("_otx"; total, diesel, average as they are); not where the
  /// BOQ of that date pays per hour ([boqHr] – the server says it): paid already. The web's otApartOn.
  bool otApartOn(String way, bool boqHr) => overtime && kOtApart.contains(way) && !boqHr && !waterTanker;

  /// (3.225.0, Mechanical update-357) its Overtime rate of Asset Master, ₹ an hour (0 = not set) – the bill's line "Overtime" where its BOQ
  /// pays no hour.
  num get otRate => (asNum(m['otRate']) ?? 0) > 0 ? asNum(m['otRate'])! : 0;

  /// (3.242.0, Mechanical update-361) Asset Master → "Minimum First Hour Billing": ON (as saved, else its owner's default – the server's), saved
  /// by hand ([mfhOwn]), and the default of its owner ([mfhDef] – which owners give ON is the server's, never named in the app).
  bool get mfh => m['mfh'] == true;
  bool get mfhOwn => m['mfhOwn'] == true;
  bool get mfhDef => m['mfhDef'] == true;
  bool get hasMeter => modes.any((w) => hasKm(w) || hasHr(w));
  num? get tankCap => asNum(m['tankCap']);
  String get label => [id, if (name.isNotEmpty && name != id) name, type].where((s) => s.isNotEmpty).join(' · ');
  bool matches(String q) {
    final words = q.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final text = [id, name, type, owner, (m['no'] ?? '').toString()].join(' ').toLowerCase();
    final flat = text.replaceAll(RegExp(r'[^a-z0-9]'), '');
    return words.every((w) => text.contains(w) || flat.contains(w.replaceAll(RegExp(r'[^a-z0-9]'), '')));
  }
}

/// "No reading": the meter is not working – a fill without a reading (as on the web: METER_OFF).
const kNoReading = 'No reading';
/// (3.148.0, Mechanical update-269) a fill on a new meter: its Remark begins "Meter changed" (then " – " and what was typed) – as the server
/// (Code.gs meterChOf_); the app shows it as the tick and the Remark without it
final kMeterCh = RegExp(r'^Meter changed(?:\s*[–-]\s*|\s*$)', caseSensitive: false);
bool hasKm(String w) => w == 'KM' || w == 'KM + Hrs';
bool hasHr(String w) => w == 'Hrs' || w == 'KM + Hrs';

class Session extends ChangeNotifier {
  Session(this.api, {this.langRead}) {
    api.onHrPaused = (d) => hrPaused.value = d; // (3.173.0) HR's subscription not paid: the "Pay" screen over HR's pages
    api.onSignInGone = () => unawaited(_gone()); // (3.200.0) relieved / deleted in HR: signed out at the next question of the Portal
  }

  // (3.200.0 – his words of 06-12-2026: "employee la jewa releive kel jate or delet kela jato tewa app amdhun auto sign out hoyla pahije tyala
  // app access rahilach nko") the Portal switches off the sign-in of a person who left (rcl-portal api/hr-left.js): the app asks again when it
  // comes back to the front (at most once a minute) and when it asks for a ticket – a sign-in that is gone: signed out, the sign-in screen.
  DateTime _stillAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _going = false;
  Future<void> stillSignedIn() async {
    if (stage != Stage.ready || email.isEmpty || !api.hasPortal) return;
    final now = DateTime.now();
    if (now.difference(_stillAt).inSeconds < 60) return;
    _stillAt = now;
    try {
      final me = await api.auth({'action': 'me'});
      if (me['signedIn'] != true) await _gone();
    } on ApiError catch (e) {
      if (e.needsSignIn || e.status == 401) await _gone();
    } catch (_) {/* no network: as it is – the next question decides */}
  }

  Future<void> _gone() async {
    if (_going || stage == Stage.signedOut || email.isEmpty) return;
    _going = true;
    try {
      await signOut(bi('Your sign-in has ended – please sign in again.', 'तुमचे sign-in संपले आहे – पुन्हा sign in करा.'));
    } finally {
      _going = false;
    }
  }
  final Api api;

  /// (15-10-2026) how the language files are read (the app's files; the tests give their own)
  final Future<String> Function(String path)? langRead;
  static const kLang = 'app_lang';

  /// (3.108.0) at a site where he has HR only (no Mechanical): the app's own pages for attendance – Home, Attendance, Leave, Me.
  /// (27-11-2026) ELEPHANT – HR's own app: always the attendance app's pages, whatever else he has at the site.
  bool get hrOnly => site != null && (isElephant || site!.module('mechanical') == null);

  /* (3.173.0, the approved design "LION – Modules & Subscription", his words of 27-11-2026: "ekach app asel lion wali tyache madhe tab
   * astil modual che … VTR madhe gel ki ek mast greting ani ek unique ui madhe modual distil … Mechanical la name apan ata VEHICLE
   * … 18 B LA JRI GELO TITH PN SELCT MODUAL ASEL HR MADHE JAYCHE KI VEHICLE ANI TYA NANTR MG TYA TYA MODUAL CHA DASHBORD") THE SITE
   * HOME: at a site where he has Vehicle (Mechanical) – with HR (the office's or "My HR") or without it – the site opens on the greeting
   * and his modules; the one he taps opens its own pages as before; Back there and another site bring him back to it. (Later the same
   * day, his words with a tester's phone: "new page fkt head officela apply zal vtr and 18 b la nahi te kr" – at first it showed only
   * where he had both; now also where Vehicle is his one module.) A site with HR only – an employee's "My HR" – opens his attendance at
   * once, as before (not asked). ELEPHANT (HR's own app) never shows it. */
  /// The site's modules of the site home, in the design's order: 'mechanical' (Vehicle), 'hr'.
  List<String> get siteMods => site == null ? const [] : [if (site!.module('mechanical') != null) 'mechanical', if (site!.module('hr') != null || site!.module('hrme') != null) 'hr'];

  /// At this site the module is chosen on the site home (a site with Vehicle; LION only).
  bool get siteHome => !isElephant && site?.module('mechanical') != null;

  /// The module he chose on the site home ('mechanical' / 'hr'); null – the site home itself (a new site: null again).
  String? modPick;

  /// The site home is on the screen.
  bool get moduleHome => siteHome && modPick == null;

  /// His start page (Settings) was opened for this opening of the site (screens/shell.dart) – once, not at every return to Vehicle.
  bool startPageDone = false;

  /// HR's own pages are on the screen (a site with HR only, ELEPHANT, or HR chosen on the site home).
  bool get showHr => hrOnly || (siteHome && modPick == 'hr');

  void pickModule(String? m) {
    if (modPick == m) return;
    modPick = m;
    notifyListeners();
  }

  /// (3.173.0, HR's subscription – the Portal's step 16) HR said "paused" (not paid): what it said (`pay`, `words`); the HR pages
  /// show the "Pay" screen over them (screens/module_home.dart PayGate). Null – HR as always.
  final hrPaused = ValueNotifier<Map<String, dynamic>?>(null);

  /// (3.173.0, his words: "app login krayche adhi company code vichrel nantr logn page yeil") the company code typed on this phone
  /// ('' – the sign-in screen asks it first). Kept on the phone; "Change company" forgets it.
  static const kCompany = 'company_code';
  String companyCode = '';

  /// Checks [code] at the ERP (api/company): '' – it is a company of this app, kept; otherwise what to tell him.
  Future<String> setCompany(String code) async {
    final c = code.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{2,20}$').hasMatch(c)) return bi('Type your company code (letters and numbers).', 'तुमचा company code टाका (अक्षरे आणि अंक).');
    final Map<String, dynamic> j;
    try {
      j = await api.company(c);
    } on ApiError catch (e) {
      return e.noConnection ? bi('No network – connect and try again.', 'नेटवर्क नाही – जोडून पुन्हा प्रयत्न करा.') : e.toString();
    }
    if (j['ok'] != true) return bi('This company code is not known. Check it with your company.', 'हा company code सापडला नाही. तुमच्या कंपनीकडून तपासा.');
    // each company has its own sign-in (rclerp api/company.js): this app signs in at its own Portal – another company's address is not opened here yet
    final url = '${j['url'] ?? ''}'.trim(), at = (url.startsWith('/') ? api.mainUrl + url : url).replaceFirst(RegExp(r'/+$'), '');
    if (at != api.portalUrl.replaceFirst(RegExp(r'/+$'), '')) return bi('This company signs in at its own address – it is not in this app yet.', 'या कंपनीचे sign-in तिच्या स्वतःच्या पत्त्यावर आहे – ते अजून या app मध्ये नाही.');
    companyCode = '${j['code'] ?? c}';
    await api.keep.write(kCompany, companyCode);
    error = '';
    notifyListeners();
    return '';
  }

  /// "Change company": the code is asked again.
  Future<void> forgetCompany() async {
    companyCode = '';
    await api.keep.write(kCompany, null);
    error = '';
    notifyListeners();
  }

  /// (3.142.0) at this site he has Mechanical as a driver of the Driver Master (Log Book – Edit only): his Log Book is the Smart Log Book
  bool get mechDriver => site?.module('mechanical')?.driver ?? false;

  /// (3.108.0) Me → Language: with his account at Mechanical it is kept there (the same on the web and at all his sites); a
  /// person with HR only has no settings there – his choice is kept on this phone.
  Future<void> chooseLanguage(String c) => hrOnly ? pickLanguageHere(c) : setLanguage(c);

  /// The language of the app: his choice (kept with his account, the same at all his sites and on the web); on this phone
  /// the last one is kept, so the sign-in screen is in it too.
  Future<void> _lang(String c) async {
    await Lang.i.set(c, read: langRead);
    await api.keep.write(kLang, Lang.i.code);
  }

  /// (3.31.0) the language picked on the sign-in screen, before he signs in: kept on this phone; his account's choice (My settings)
  /// comes after the sign-in as before.
  Future<void> pickLanguageHere(String c) async {
    await _lang(c);
    notifyListeners();
  }

  /// Settings → App language: '' / 'en' / 'mr' / 'hi' – the help of the web follows it.
  Future<void> setLanguage(String c) => savePrefs({'appLang': c, 'lang': c == 'mr' || c == 'hi' ? c : 'en'});

  Stage stage = Stage.starting;
  String error = '';

  /// (25-11-2026, his words: "login with otp krtan given password nko aahe new set kru shakel") signed in with a code (e-mail or
  /// WhatsApp) just now: "Set your own password" asks only the new one – the Portal takes it without the given one for 30 minutes.
  bool byCode = false;

  /// (25-11-2026) the Portal's `left` of the last code asked for – the codes he may still ask for, then 15 minutes (null: not said).
  int? codesLeft;

  /// (3.37.0) How far the opening is, 0 – 1 – the start screen's bar (screens/splash.dart). Each value is set when that step is
  /// really done: the sign-in kept on this phone read, the sites from the Portal, the site's sign-in, the site's lists.
  double boot = 0;
  void _boot(double v) {
    boot = v;
    notifyListeners();
  }

  /* (3.194.0, 05-12-2026 – his words: "nehmi site change krtana main screen yete landing wali ani tikde adkte screen"; "change site kel ki
   * load ghetey site alwakr change hot nahi adkun baste screen") A SITE THAT IS BEING OPENED NEVER HOLDS THE SCREEN: each opening has its
   * own number ([_openNo]); after [slowAfter] the opening screen says the site is taking longer and offers "Back to sites" ([openingSlow],
   * [backToSites]); an opening left that way – or overtaken by another site – changes nothing when its answers come later (Api.keepSite's
   * own count keeps its sign-in out); a fault of any kind takes him back to his sites with the reason – never the opening screen forever. */
  int _openNo = 0;
  Timer? _slowT;
  static const slowAfter = Duration(seconds: 8);

  /// The site whose opening takes longer than [slowAfter] (its name) – null: none (the opening screen shows its bar only).
  final openingSlow = ValueNotifier<String?>(null);

  /// "Back to sites" on the opening screen: the opening of now is left (its answers change nothing), the list of his sites.
  void backToSites() {
    if (stage != Stage.opening || sites.length < 2) return;
    _openNo++;
    _slowEnd();
    api.leaveOpening();
    _go(Stage.pickSite);
  }

  void _slowEnd() {
    _slowT?.cancel();
    _slowT = null;
    openingSlow.value = null;
  }
  String name = '', email = '';
  bool admin = false;
  /// (14-10-2026) the Super Admin (his Portal ticket says so): he changes entries of a submitted bill; others send them for approval.
  bool superAdmin = false;

  /// (02-11-2026) a TESTER (ticked in the Portal): the beta versions of the app (update.dart) and of the web (the Portal gives him
  /// the beta links); everybody else the stable ones
  bool tester = false;
  /// (20-11-2026) the version of the app's terms / location notice the user still needs to accept (the Portal's "me" consent.need);
  /// empty = nothing to accept (in force). See lib/core/app_consent.dart.
  String consentNeed = '';
  Map<String, String> perms = {};

  /// (3.64.0, Mechanical update-189) the pages where he is Admin (a page with a date): Edit, and their entries of an earlier day
  List<String> pageAdmin = [];
  /// (3.189.0) his sites; setting them also tells [SiteShow] their short names (what is shown in place of a code)
  List<SiteChoice> get sites => _sites;
  set sites(List<SiteChoice> v) {
    _sites = v;
    SiteShow.take([for (final x in v) (code: x.code, short: x.short)]);
  }

  List<SiteChoice> _sites = [];
  SiteChoice? site;
  String siteName = '';

  /// His default site (the Portal's "start": 'mechanical|S1'), '' = none.
  String startItem = '';

  /// His own settings, kept with his account in Mechanical (the web's Settings page): usual shift, usual diesel place, the
  /// usual way of the Log Book entry, text size, mobile number, photo …
  Map<String, dynamic> prefs = {};
  String pref(String k) => '${prefs[k] ?? ''}';

  /// (14-10-2026) Day or Night by the time (the site's hours), as on the web – a new entry starts with it; it can be changed by hand.
  String autoShift([DateTime? at]) {
    int m(String s) { final p = s.split(':'); return (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p.length > 1 ? p[1] : '0') ?? 0); }
    final a = m(dayFrom), b = m(nightFrom), t = at ?? clock(), now = t.hour * 60 + t.minute;
    return (a < b ? now >= a && now < b : now >= a || now < b) ? 'Day' : 'Night';
  }

  /// His own "usual shift" (Settings) when he set one, else [autoShift]; [allowed] = the shifts the form has.
  String myShift(List<String> allowed) {
    final p = pref('shift');
    return allowed.contains(p) ? p : autoShift();
  }
  String get defaultSite => startItem.startsWith('mechanical|') ? startItem.substring(11) : '';

  /// The app's text a little larger (Settings → Size of the text).
  double get textScale => switch (pref('text')) { 'large' => 1.1, 'xlarge' => 1.2, _ => 1.0 };

  /// (3.97.0, his design 12 of 11-11-2026) SITE MODE – for the sun at a site: bigger letters, bigger buttons, thicker lines
  /// (main.dart, ui/theme.dart). This phone only (My settings) – kept on the phone, not with his account.
  static const kSiteMode = 'site_mode';
  final siteMode = ValueNotifier<bool>(false);

  /// (3.97.0, his designs 3 and 4) Home reads what waits in the other modules (Store, Engineering, Purchase) – on in the app
  /// (main.dart); the tests of the other screens keep their calls as they were.
  static bool moduleCounts = false;
  Future<void> setSiteMode(bool on) async {
    siteMode.value = on;
    notifyListeners();
    await api.keep.write(kSiteMode, on ? '1' : null);
  }

  // the site's lists (getInit)
  String today = '', company = '', closedUpto = '';
  /// (3.2.0) the site's "Company & site" (web Settings): the customer, the site's name, the names bills are made in
  Map<String, dynamic> org = {};
  /// The name a report / Log Book print is headed with – the company first, then the other bill names (as the web).
  List<String> get printNames {
    final names = (org['billNames'] is List ? (org['billNames'] as List).map((e) => '$e').where((e) => e.isNotEmpty).toList() : <String>[]);
    final cust = '${org['customer'] ?? company}';
    final list = [if (names.contains(cust) || names.isEmpty) cust, ...names.where((n) => n != cust)];
    return list.where((n) => n.isNotEmpty).toList().isEmpty ? ['Rachana Construction Limited'] : list.where((n) => n.isNotEmpty).toList();
  }
  /// The site as printed on every report (web: SITE_NAME).
  String get siteLabel => '${org['site'] ?? ''}'.isNotEmpty ? '${org['site']}' : siteName;
  /// (14-10-2026) the site's shift hours (Settings → Rules of the site on the web): Day from [dayFrom] to [nightFrom], Night the rest.
  String dayFrom = '08:00', nightFrom = '20:00';
  /// (3.9.0) the rules of the site as the server gave them (backDays, announce, dayFrom, nightFrom) – Administration shows them
  Map<String, dynamic> siteRules = {};

  /// (3.62.1, Mechanical update-187 – 29-10-2026: "admin ani super admin fkt back dated entry kru shakto baki konich nahi … jo entry
  /// user karayla jail tyala auto aajchi date select aasel tyala date change krta yenar nahi"; the Log Book "kal + aaj") the first day
  /// this person may date an entry: the Admin and the Super Admin – any day (null); a user – today, a Log Book entry also yesterday (the
  /// site's own rule, Rules of the site, only stricter). The server refuses any other day.
  /// (3.64.0, Mechanical update-189 – "pratek kam madhe edit no access view ani admin") [page]: the entry's page – its Admin, any day too
  DateTime? entryFirst({bool log = false, String page = ''}) {
    if (admin || superAdmin || today.isEmpty || (page.isNotEmpty && pageAdmin.contains(page))) return null;
    final own = log ? 1 : 0, lim = int.tryParse('${siteRules['backDays'] ?? ''}');
    final n = lim == null || lim < 0 || lim > own ? own : lim, t = parseKey(today);
    return DateTime(t.year, t.month, t.day - n);
  }

  /// (3.62.1) [day] (yyyy-mm-dd) is one this person may date an entry with
  bool entryDayOk(String day, {bool log = false, String page = ''}) {
    final f = entryFirst(log: log, page: page);
    return f == null || day.length != 10 || !parseKey(day).isBefore(f);
  }
  /// The clock (a test sets its own time).
  DateTime Function() clock = DateTime.now;
  List<Machine> machines = [];
  List<String> drivers = [], pumps = [], locations = [];
  /// (3.43.0, Mechanical update-162) the diesel sources the Super Admin gave him (Portal → Users & Access → Pages): {page: places}
  /// – 'Diesel Issue' (its source) and 'Diesel Transfer' (its From). A page not there = every place (as before; an Admin always).
  Map<String, List<String>> dsrc = {};
  /// The places he may give diesel FROM on [page], in the site's order. The server refuses any other, whatever the app sends.
  List<String> mySources(String page) {
    final l = dsrc[page];
    return l == null ? locations : locations.where(l.contains).toList();
  }

  /// Only some places for [page] (then even one is shown, so he sees where the diesel comes from).
  bool ownSources(String page) => dsrc.containsKey(page);
  bool _dsrc(dynamic u) {
    final d = u is Map ? u['dsrc'] : null, was = dsrc.toString();
    dsrc = d is Map ? {for (final e in d.entries) if (e.value is List) '${e.key}': [for (final x in e.value as List) '$x']} : {};
    return dsrc.toString() != was;
  }
  /// (3.44.0, Mechanical update-163) the fuel each diesel place holds (Diesel / Petrol / CNG – Portal → Sites → Diesel places)
  Map<String, String> placeFuels = {};
  String placeFuel(String place) => placeFuels[place] ?? 'Diesel';
  String placeUnit(String place) => fuelUnit(placeFuel(place));
  /// The fuels of this site's places, in their order (one = a site as before: VTR, 18B); (3.45.0) a site on fuel cards: its machinery's
  List<String> get siteFuels {
    if (cardSite && serverFuels.isNotEmpty) return serverFuels;
    final o = <String>[]; for (final l in locations) { final f = placeFuel(l); if (!o.contains(f)) o.add(f); } return o;
  }
  /// (3.45.0, Mechanical update-164) a site on FUEL CARDS (HO – the Super Admin, Portal → Sites → Diesel places): no diesel stock; a
  /// fill is paid by a card or in Cash with its ₹; the cards and their balances come with the stock (getStock / a save's answer)
  String fuelMode = '';
  bool get cardSite => fuelMode == 'card';
  List<String> serverFuels = [];
  List<FuelCard> cards = [];
  FuelCard? card(String name) { final k = name.trim().toUpperCase(); for (final c in cards) { if (c.name.toUpperCase() == k) return c; } return null; }
  /// (3.129.0, Mechanical update-258) the fuel accounts with their balances (with the stock, a save's answer, the dashboard)
  List<FuelAccount> accounts = [];
  /// The account of [c] (null: a card on its own)
  FuelAccount? accountOf(FuelCard? c) { final k = (c?.account ?? '').trim().toUpperCase(); if (k.isEmpty) return null; for (final a in accounts) { if (a.name.toUpperCase() == k) return a; } return null; }
  /// The cards that may pay for [m] (Active; its cars – none = every car), then Cash
  List<String> payFor(Machine? m) => [for (final c in cards) if (c.active && (c.cars.isEmpty || (m != null && c.cars.any((x) => _nk(x) == _nk(m.id))))) c.name, kCash];
  static String _nk(String v) => v.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  bool get multiFuel => siteFuels.length > 1;
  /// A site with more than one fuel, or a machinery that is not Diesel: the fuel is checked on the phone too
  bool get fuelChecks => multiFuel || machines.any((m) => m.fuel != 'Diesel');
  /// The places a fill of [m] may come from, of [list] – those of its fuel (none of that fuel / Electric: all – the check says why)
  List<String> fuelPlaces(List<String> list, Machine? m) {
    if (m == null || !multiFuel || m.fuel == 'Electric') return list;
    final f = m.fuel, l = list.where((x) => placeFuel(x) == f).toList();
    return l.isEmpty ? list : l;
  }
  /// A fill of [m] from [place]: '' = fine; else what is wrong (the server's words)
  String fuelProblem(Machine? m, String place) {
    if (m == null || !fuelChecks) return '';
    if (m.fuel == 'Electric') return '${m.id} runs on Electric – no fuel is issued to it (Asset Master → Fuel).';
    if (cardSite) return '';      // (3.45.0) a site on fuel cards: paid by a card or Cash – not a place of a fuel
    final pf = placeFuel(place);
    return pf == m.fuel ? '' : '$place holds $pf and ${m.id} runs on ${m.fuel} – pick a ${m.fuel} place (Asset Master → Fuel).';
  }
  /// The To of a transfer from [from]: the places of its fuel
  List<String> transferTos(String from) {
    if (!multiFuel) return locations;
    final f = placeFuel(from);
    return locations.where((l) => placeFuel(l) == f).toList();
  }
  num? stockTotal;
  Map<String, num> stockByLoc = {};
  /// (3.85.0, Mechanical update-211) what waits at each place – already taken out of [stockByLoc]: {place: {wait, short}}
  Map<String, Map<String, num>> stockHeld = {};
  /// (3.85.0) the litres kept on THIS phone (no network) to go out of [place] – not in the server's figures yet
  num keptAt(String place) {
    var q = 0.0;
    for (final x in kept) {
      if (x['site'] != (site?.code ?? '') || x['state'] == 'refused') continue;
      final fn = '${x['fn']}', a = (x['args'] as List?) ?? const [], d = a.isNotEmpty && a[0] is Map ? a[0] as Map : const {};
      if (fn == 'saveDieselIssue' && '${d['source'] ?? ''}' == place) q += asNum(d['qty'])?.toDouble() ?? 0;
      if (fn == 'saveTransfer' && '${d['from'] ?? ''}' == place) q += asNum(d['qty'])?.toDouble() ?? 0;
    }
    return q;
  }
  /// "50 L waiting for verification, 20 L stock short" ('' = nothing waits there)
  String heldWords(String place, [String u = 'L']) {
    final h = stockHeld[place] ?? const {}, w = h['wait'] ?? 0, k = h['short'] ?? 0, p = keptAt(place);
    return [if (w > 0) '${fmtNum(w)} $u waiting for verification', if (k > 0) '${fmtNum(k)} $u stock short', if (p > 0) '${fmtNum(p)} $u on this phone'].join(', ');
  }

  /// May open the page (View or Edit) – as canSee on the web.
  bool canSee(String module) => admin || perms[module] == 'Edit' || perms[module] == 'View';

  /// May add / change (Edit) – as canEdit on the web.
  bool canEdit(String module) => admin || perms[module] == 'Edit';

  /// (3.143.0, Mechanical update-268) the Smart Log Book's own access (Portal → Users & Access → Pages: "Smart Log Book" beside "Log
  /// Book"); a Mechanical before update-268 sends none – then Log Book's, as 3.142.0. Edit: the phone's Smart Log Book.
  bool get canSmartLb => admin || (perms.containsKey('Smart Log Book') ? perms['Smart Log Book'] == 'Edit' : perms['Log Book'] == 'Edit');

  /// He has this module of the Portal on the site open (the Store …).
  bool hasModule(String key) => site?.module(key) != null;

  Machine? machine(String id) {
    final k = id.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    for (final m in machines) {
      if (m.id.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '') == k) return m;
    }
    return null;
  }

  void _go(Stage s, [String err = '']) {
    if (s != Stage.waiting) _again?.cancel();
    final was = stage;
    stage = s;
    error = err;
    notifyListeners();
    // (3.42.0) at a site: this phone is given for the notifications (core/push.dart – once a day; the app is not kept waiting)
    final f = onReady;
    if (s == Stage.ready && was != Stage.ready && f != null && !hrOnly) unawaited(f(this).catchError((Object _) {}));
  }

  /// (3.42.0) the app's notifications through Firebase (main.dart sets these on the phone; none in the tests unless a test sets them):
  /// at a site – the phone is given; signing out – taken off first (while the sign-in still works).
  static Future<void> Function(Session s)? onReady;
  static Future<void> Function(Session s)? onSignOut;

  /// (3.171.0 patch 2) more that ends with the sign-out (FALCON's sign-in made ready behind this app – screens/falcon_inside.dart)
  static final List<Future<void> Function()> signOutAlso = [];

  /* (3.20.1, asked 18-10-2026: "app madhun pn auto log out nko aahe") The sign-in kept on this phone could not be checked, or the
   * site could not be opened, because there is NO NETWORK or the server did not answer: the person is NOT signed out. Before,
   * he was shown the sign-in (his kept sign-in stayed, but it looked like a log-out). Now the app waits – Stage.waiting: "No
   * connection – you are still signed in" – and tries again by itself every [retryEvery], or at once with "Try again". Only the
   * Portal saying it does not know him any more (and his own Sign out) shows the sign-in. */
  static bool notReached(ApiError e) => e.noConnection || e.status == 502 || e.status == 503 || e.status == 504; // no network / the server not reached now

  /* (3.85.0, asked 04-11-2026: "jewa network naste tewa user app madhun entry kru shakt nahi … user network aso naso entry kru shakel")
   * NO NETWORK – THE APP STILL OPENS. Every time a site's lists come (getInit) they are kept on this phone with his sites (_keepSnap).
   * When the app opens – or a site is opened – with no network, and this phone has the lists of THAT site of THAT person, the app
   * opens from them ([offline]: a line on Home says so): Diesel Issue (with its photos), Inward and Transfer are kept on the phone and
   * sent by themselves when the network is back (sendKept – the server's stamp and "stock short" go with them). Every live tick tries
   * the Portal and the site again; when they answer, the lists are the server's again (nothing changes on the screen). Signing out
   * removes what was kept. Without those lists (the first opening on this phone): the waiting screen, as before (3.20.1). */
  bool offline = false;
  static const kSnap = 'snap_v1', kStamp = 'stamp_v1';

  /* (3.236.0 – his words of 17-12-2026: "app opening slow aahe chek kr te pn fast hoyla haw") AN HR SITE OPENS AT ONCE. A site with HR only
   * (My HR – most employees) waited every time for the Portal's "is he still signed in, which sites" before the first screen. Now its
   * sites, kept when it was opened ([kHrSnap] – his e-mail, name, sites; no HR data – HR's own screens show what HrCache kept), open it at
   * once while the Portal is asked in the same moment ([_confirmKept]): signed out / switched off → the sign-in; the site no longer his, or
   * it has Mechanical now → it is opened the normal way; no network → it stays (HR's screens say so). Signing out removes it. */
  static const kHrSnap = 'hrsnap_v1';
  Future<void> _keepHrSnap() async {
    final c = site?.code ?? '';
    if (c.isEmpty || email.isEmpty || !hrOnly) return;
    try {
      await api.keep.write(kHrSnap, jsonEncode({'email': email, 'name': name, 'tester': tester, 'consent': consentNeed, 'site': c, 'sites': [for (final x in sites) x.toJson()], 'company': companyCode}));
    } catch (_) {/* only for opening faster */}
  }

  /// opens the HR-only site [code] from what this phone kept; false = nothing kept for it
  Future<bool> _openHrKept(String code) async {
    if (code.isEmpty || !api.hasPortal) return false; // (an HR-only person has no Mechanical token – the Portal's sign-in is what counts)
    Map? j;
    try {
      final v = await api.keep.read(kHrSnap);
      final x = v == null ? null : jsonDecode(v);
      j = x is Map ? x : null;
    } catch (_) {
      j = null;
    }
    if (j == null || j['site'] != code || '${j['email'] ?? ''}'.isEmpty) return false;
    final list = [for (final x in (j['sites'] as List? ?? const [])) SiteChoice.fromJson(x)].whereType<SiteChoice>().toList();
    final sc = list.where((x) => x.code == code).firstOrNull;
    if (sc == null || (sc.module('hr') == null && sc.module('hrme') == null) || (!isElephant && sc.module('mechanical') != null)) return false;
    if (site?.code != code) clearMemory();
    sites = list;
    site = sc;
    siteName = sc.name;
    api.mechUrl = '';
    email = '${j['email']}';
    if ('${j['name'] ?? ''}'.isNotEmpty) name = '${j['name']}';
    tester = j['tester'] == true;
    consentNeed = '${j['consent'] ?? ''}';
    modPick = null;
    hrPaused.value = null;
    startPageDone = false;
    offline = false;
    boot = 1;
    _go(Stage.ready);
    return true;
  }

  /// the Portal's answer for an opening from [kHrSnap]: what it says now wins
  Future<void> _confirmKept(Future<Map<String, dynamic>> meF, String code) async {
    final no = _openNo;
    try {
      await _loadSites(meF);
      if (no != _openNo) return; // another site was opened meanwhile
      final s = sites.where((x) => x.code == code).firstOrNull;
      if (s != null && (s.module('hr') != null || s.module('hrme') != null) && (isElephant || s.module('mechanical') == null)) {
        site = s;
        siteName = s.name;
        await _keepHrSnap();
        notifyListeners();
        return;
      }
      // the site is not his any more, or it is not an HR-only site now: opened the normal way
      if (s != null) return await chooseSite(code);
      if (sites.length == 1) return await chooseSite(sites.first.code);
      _go(Stage.pickSite);
    } on ApiError catch (e) {
      if (e.code == 'mustchange') return _go(Stage.setPassword);
      if (e.needsSignIn || e.status == 401) {
        await api.forget();
        await api.keep.write(kSnap, null);
        await api.keep.write(kHrSnap, null);
        return _go(Stage.signedOut);
      }
      if (notReached(e)) return; // no network: it stays open – HR's screens say what they could not read
      _go(Stage.signedOut, e.toString());
    } catch (_) {/* an answer of another shape: it stays as it is – the next opening asks again */}
  }
  Future<void> _keepSnap(Map<String, dynamic> d) async {
    final c = site?.code ?? '';
    if (c.isEmpty || email.isEmpty) return;
    try {
      await api.keep.write(kSnap, jsonEncode({'email': email, 'name': name, 'tester': tester, 'consent': consentNeed, 'site': c, 'sites': [for (final x in sites) x.toJson()], 'init': d, 'at': clock().toUtc().toIso8601String(), 'stamp': api.stamp}));
    } catch (_) {/* only for opening with no network */}
  }

  /// the ERP's day on this phone's clock (the site's "next day starts at" – Mechanical update-203): only while the server is not reached
  String phoneToday() {
    final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch('${siteRules['dayStart'] ?? ''}');
    final mins = m == null ? 360 : int.parse(m[1]!) * 60 + int.parse(m[2]!);
    return dateKey(clock().subtract(Duration(minutes: mins)));
  }

  /// opens [code] from what this phone kept; false = nothing kept for it (or not this person's)
  Future<bool> _openKept(String code) async {
    if (code.isEmpty || (api.token ?? '').isEmpty || !api.hasPortal) return false;
    Map? j;
    try {
      final v = await api.keep.read(kSnap);
      final x = v == null ? null : jsonDecode(v);
      j = x is Map ? x : null;
    } catch (_) {
      j = null;
    }
    if (j == null || j['site'] != code || j['init'] is! Map || '${j['email'] ?? ''}'.isEmpty || (email.isNotEmpty && email.toLowerCase() != '${j['email']}'.toLowerCase())) return false;
    final list = [for (final x in (j['sites'] as List? ?? const [])) SiteChoice.fromJson(x)].whereType<SiteChoice>().toList();
    final sc = list.where((x) => x.code == code).firstOrNull, mech = sc?.module('mechanical');
    if (sc == null || mech == null || isElephant) return false; // (27-11-2026) ELEPHANT keeps nothing of Mechanical
    if (site?.code != code) clearMemory();
    sites = list;
    site = sc;
    siteName = sc.name;
    api.mechUrl = mech.url;
    email = '${j['email']}';
    if ('${j['name'] ?? ''}'.isNotEmpty) name = '${j['name']}';
    tester = j['tester'] == true;
    consentNeed = '${j['consent'] ?? ''}'; // (20-11-2026) the notice still to accept, as the Portal last said
    if (api.stamp.isEmpty && '${j['stamp'] ?? ''}'.isNotEmpty) api.stamp = '${j['stamp']}';
    _applyInit((j['init'] as Map).cast<String, dynamic>());
    today = phoneToday();
    offline = true;
    versions = {};
    boot = 1;
    _go(Stage.ready);
    await loadKept();
    return true;
  }

  /// (3.190.2, 05-12-2026 – his picture of Store, Engineering and Purchase still shown after he took them offline: "offline krun pn ethe ka
  /// distet te modual") back to the front, at most once a minute: the Portal's list asked again, quietly, and this site's OTHER modules
  /// become what the Portal has now – one taken offline leaves the screens, one made live comes back. Mechanical (and HR when he is in
  /// HR only) is not taken from under him: it follows at the next opening, as before. No network / no answer: the list as it is.
  DateTime _modsAt = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> modsFresh({bool now = false}) async {
    final s0 = site;
    if (s0 == null || offline || !api.hasPortal || (!now && DateTime.now().difference(_modsAt) < const Duration(minutes: 1))) return;
    _modsAt = DateTime.now();
    try {
      final me = await api.auth({'action': 'me'});
      if (me['signedIn'] != true) return;
      final fixed = {'mechanical', if (hrOnly) ...['hr', 'hrme']};
      final now = <Module>[];
      for (final x in (me['items'] as List? ?? []).whereType<Map>()) {
        final url = (x['url'] ?? '').toString().replaceAll(RegExp(r'/+$'), ''), key = (x['module'] ?? '').toString();
        if ((x['site'] ?? '').toString() != s0.code || !url.startsWith('https://') || fixed.contains(key)) continue;
        now.add(Module(key, (x['moduleName'] ?? '').toString(), url, driver: x['pages'] is Map && '${(x['pages'] as Map)['driver'] ?? ''}' == 'Yes'));
      }
      final was = s0.modules.where((m) => !fixed.contains(m.key)).map((m) => '${m.key}|${m.url}').join(','), will = now.map((m) => '${m.key}|${m.url}').join(',');
      if (was == will || site != s0) return;
      s0.modules
        ..removeWhere((m) => !fixed.contains(m.key))
        ..addAll(now);
      notifyListeners();
    } catch (_) {/* the list as it is */}
  }

  /// the network is back (a live tick): the Portal and the site asked again, quietly – the screen stays as it is
  bool _reconnecting = false;
  Future<void> _backOnline() async {
    if (_reconnecting || !offline) return;
    _reconnecting = true;
    try {
      final code = site?.code ?? '';
      await _loadSites();
      final sc = sites.where((x) => x.code == code).firstOrNull, mech = sc?.module('mechanical');
      if (sc == null || mech == null) {
        offline = false;
        _go(sites.length > 1 ? Stage.pickSite : Stage.signedOut, 'This site is not given to you any more.');
        return;
      }
      site = sc;
      siteName = sc.name;
      api.mechUrl = mech.url;
      await loadInit();
      offline = false;
      versions = {};
      prefsReady = loadPrefs();
      notifyListeners();
    } on ApiError catch (e) {
      if (e.code == 'mustchange') {
        offline = false;
        _go(Stage.setPassword);
      } else if (e.code == 'signin' || e.needsSignIn || e.status == 401) {
        offline = false;
        await api.forget();
        await api.keep.write(kSnap, null);
        await api.keep.write(kHrSnap, null); // (3.236.0)
        _go(Stage.signedOut, 'Your sign-in has ended – please sign in again.');
      } // else: still no network – it stays as it is
    } finally {
      _reconnecting = false;
    }
  }

  /// (3.85.0) the server's signed time of its last answer (getInit / sync) – in memory always, on the phone at most every 10 minutes
  DateTime _stampKeptAt = DateTime.fromMillisecondsSinceEpoch(0);
  void _stampSet(Object? v) {
    final t = '${v ?? ''}';
    if (!RegExp(r'^\d{13}\.[0-9a-f]{32}$').hasMatch(t)) return;
    api.stamp = t;
    if (DateTime.now().difference(_stampKeptAt) < const Duration(minutes: 10)) return;
    _stampKeptAt = DateTime.now();
    unawaited(api.keep.write(kStamp, t).catchError((_) {}));
  }
  Duration retryEvery = const Duration(seconds: 10);
  Timer? _again;
  Future<void> Function()? _retry;
  bool retrying = false;
  void _wait(String msg, Future<void> Function() again) {
    _retry = again;
    retrying = false;
    _go(Stage.waiting, msg);
    _again?.cancel();
    _again = Timer(retryEvery, () {
      if (stage == Stage.waiting) tryAgain();
    });
  }

  /// "Try again" on the waiting screen (and the timer): the same step again – the kept sign-in, or opening the site.
  Future<void> tryAgain() async {
    final f = _retry;
    if (f == null || stage != Stage.waiting || retrying) return;
    _again?.cancel();
    retrying = true;
    notifyListeners();
    try {
      await f();
    } finally {
      retrying = false;
      if (stage == Stage.waiting) notifyListeners();
    }
  }

  @override
  void dispose() {
    _again?.cancel();
    super.dispose();
  }

  /// The app opens: the sign-in kept on this phone is used – nothing to type while the Portal still knows the person.
  Future<void> start() async {
    boot = .05;
    // (25-12-2026 – his words of a OnePlus Nord CE4: "preparing your workspace 5 percentage che pudhe nahi jat") whatever goes wrong while the
    // phone's own keeping is read: never the opening screen for ever – the sign-in
    try {
      await _start();
    } catch (_) {
      if (stage == Stage.starting) _go(Stage.signedOut, safeWords);
    }
  }

  /// The phone's safe did not answer (core/safe_keep.dart): said on the sign-in.
  static String get safeWords => bi('This phone could not read your saved sign-in. Please sign in. If it happens every time, switch the phone off and on once.',
      'या phone ला तुमचा जतन केलेला sign-in वाचता आला नाही. कृपया sign in करा. प्रत्येक वेळी असे झाले तर phone एकदा बंद करून परत चालू करा.');

  Future<void> _start() async {
    await api.load();
    if (api.stamp.isEmpty) api.stamp = await api.keep.read(kStamp) ?? ''; // (3.85.0)
    // (3.39.0, asked 25-10-2026: "app opening slow zal aahe … ultra fast") with the sign-in kept on this phone, the Portal ("is he
    // still signed in, which sites") and the kept site's first lists (getInit) are asked AT THE SAME TIME – one wait, not two – and
    // the language is read meanwhile. Nothing of the site's answer is used before the Portal says he is still signed in and still
    // has that site at that address; otherwise it is dropped (and asked the normal way).
    final meF = api.hasPortal ? _quiet(api.auth({'action': 'me'})) : null;
    _keptMech = await api.keep.read(kMechUrl) ?? '';
    final keptSite = api.site ?? '';
    Future<dynamic>? early;
    if (meF != null && (api.token ?? '').isNotEmpty && keptSite.isNotEmpty && _keptMech.startsWith('https://')) {
      api.mechUrl = _keptMech;
      early = _quiet(api.callOnce('getInit'));
    }
    await Lang.i.set(await api.keep.read(kLang) ?? '', read: langRead);
    siteMode.value = await api.keep.read(kSiteMode) == '1';      // (3.97.0)
    companyCode = await api.keep.read(kCompany) ?? ''; // (3.173.0) the company code typed on this phone
    if (!api.hasPortal) return _go(Stage.signedOut, api.keep is SoftKeep && (api.keep as SoftKeep).lost ? safeWords : '');
    // (3.236.0) an HR-only site opened before: at once, the Portal confirms it meanwhile
    if (meF != null && await _openHrKept(keptSite)) return _confirmKept(meF, keptSite);
    _boot(.15);
    try {
      await _loadSites(meF);
      _boot(.4);
      final kept = api.site ?? '';
      if (sites.any((x) => x.code == kept)) {
        final at = sites.firstWhere((x) => x.code == kept).module('mechanical')?.url ?? '';
        await chooseSite(kept, early: kept == keptSite && at == _keptMech ? early : null);
      } else if (sites.length == 1) {
        await chooseSite(sites.first.code);
      } else {
        _go(Stage.pickSite);
      }
    } on ApiError catch (e) {
      if (e.code == 'mustchange') return _go(Stage.setPassword);
      if (e.needsSignIn || e.status == 401) {
        await api.forget();
        await api.keep.write(kSnap, null);
        await api.keep.write(kHrSnap, null); // (3.236.0) // (3.85.0) not his any more: not opened with no network either
        return _go(Stage.signedOut);
      }
      if (notReached(e)) {
        if (await _openKept(api.site ?? '')) return; // (3.85.0) the site opened before: from what this phone kept – entries kept here
        return _wait(e.toString(), start); // (3.20.1) no network: still signed in – it tries again
      }
      _go(Stage.signedOut, e.toString());
    }
  }

  /// [meF]: the Portal's answer already asked (Session.start).
  Future<void> _loadSites([Future<Map<String, dynamic>>? meF]) async {
    final me = await (meF ?? api.auth({'action': 'me'}));
    if (me['signedIn'] != true) throw ApiError('Please sign in.', code: 'signin');
    NetCfg.i.fromMe(me); // (06-12-2026, the Portal's step 25) the network settings, whether he is a tester, may he see the diagnostics
    // (15-10-2026) still on the password the Super Admin gave: he sets his own first (here in the app)
    byCode = me['byCode'] == true; // (25-11-2026) still in his 30 minutes after a code: the given password is not asked
    if (me['mustChange'] == true) throw ApiError('Set your own password first.', code: 'mustchange');
    final u = (me['user'] as Map?)?.cast<String, dynamic>() ?? {};
    // (14-10-2026) the Super Admin opens every module of every site too (the Portal lists them all for him, as Admin)
    final by = <String, SiteChoice>{};
    for (final x in (me['items'] as List? ?? []).whereType<Map>()) {
      final code = (x['site'] ?? '').toString(), url = (x['url'] ?? '').toString().replaceAll(RegExp(r'/+$'), '');
      if (code.isEmpty || !url.startsWith('https://')) continue;
      by.putIfAbsent(code, () => SiteChoice(code, (x['siteName'] ?? code).toString(), (x['company'] ?? '').toString(), [], companyId: (x['companyId'] ?? '').toString(), short: (x['siteShort'] ?? '').toString())).modules.add(Module((x['module'] ?? '').toString(), (x['moduleName'] ?? '').toString(), url,
          driver: x['pages'] is Map && '${(x['pages'] as Map)['driver'] ?? ''}' == 'Yes'));      // (3.142.0) a driver of the Driver Master
    }
    /* (3.141.0, his problem of 18-11-2026: "HO madhe aahet but ERP use nahit krt HO chi … HO cha access dyawa lagto mg tyana te
     * mechanical … sagle diste … acess nahi dila tr HO nighunch jate") EVERY SITE OF HIS: one with Mechanical opens the ERP, one with
     * HR only ("My HR" – his attendance at Head Office, say) opens the attendance pages only (screens/hr_shell.dart – Session.hrOnly),
     * nothing of Mechanical. Before, a person with Mechanical anywhere did not see his HR-only sites at all – so he was given
     * Mechanical there too, and saw its vehicles. (3.108.0) a person with no Mechanical at all: his HR sites, as before. */
    sites = by.values.where((s) => s.module('mechanical') != null || s.module('hr') != null || s.module('hrme') != null).toList();
    // (27-11-2026) ELEPHANT – HR's own app: only the sites where he has HR; none – his work is in LION
    if (isElephant) sites = sites.where((s) => s.module('hr') != null || s.module('hrme') != null).toList();
    if (sites.isEmpty && isElephant) {
      throw ApiError('This app is for HR – you have no HR at any site yet. Your other work is in Sketchline Lion; ask the Super Admin for HR.', code: 'nosite');
    }
    if (sites.isEmpty) throw ApiError('You have no site with Mechanical or HR yet – ask the Super Admin.', code: 'nosite');
    name = (u['name'] ?? '').toString();
    email = (u['email'] ?? '').toString();
    tester = u['tester'] == true; // (02-11-2026) the Portal's "me" – the beta channel
    consentNeed = ((me['consent'] as Map?)?['need'] ?? '').toString(); // (20-11-2026) the app's terms / location notice, if still to accept
    startItem = (me['start'] ?? '').toString();
    mail = (me['email'] as Map?)?.cast<String, dynamic>(); // (3.104.0) his e-mail at the Portal: verified or not
    waBot = me['waBot'] == true; // (3.167.0) the Portal's WhatsApp assistant is switched on: "Connect WhatsApp" is shown
  }

  /* (3.167.0, the Portal's step 15 – his decisions of 22-11-2026: "whats app pahilenda app and web 2 ni sathi asel … user verify zala ki
   * chalu zal … whats app war persoal details kyc bank details sensitive data janr nahi") THE WHATSAPP ASSISTANT: he gets a 6-digit code
   * here and sends it from HIS OWN WhatsApp (the number on his sign-in) to the assistant – that verifies it for 10 days (the Super
   * Admin: 1 day). The Portal keeps and checks everything; the app only asks. */
  bool waBot = false;

  /// Verified or not, until when, from which number (hidden), the assistant's number; whether a mobile number is on his sign-in.
  Future<Map<String, dynamic>> waState() async => api.auth({'action': 'waState'});

  /// "Get my code": { code, minutes, number, from, link } – the link opens WhatsApp with "LINK 123456" typed.
  Future<Map<String, dynamic>> waCode() async => api.auth({'action': 'waCode'});

  /// "Disconnect": his WhatsApp session ends now.
  Future<void> waUnlink() async => api.auth({'action': 'waUnlink'});

  /// The Super Admin's own mobile number (Users & Access does not change his account).
  Future<void> waMyMobile(String mobile) async => api.admin({'action': 'waMyMobile', 'mobile': mobile.trim()});

  /* (3.104.0, the Portal's steps 10 / 11 – his rules of 12-11-2026) TWO WAYS TO SIGN IN: the password, as before – or a code sent
   * to his e-mail. And "verify my e-mail": he types his OWN address, the code goes there; typed right, that e-mail is the one he
   * signs in with (his user ID – the e-mail he was made with – stays the name every module knows him by). The Portal keeps and
   * checks everything (the code, the limits, who may get one); the app only asks. An unverified e-mail gets a reminder – nothing
   * is ever closed for it. */

  /// What the Portal says of his e-mail (its "me"): null = not asked of him (the Super Admin) or not set up there.
  Map<String, dynamic>? mail;
  bool get mailKnown => mail != null;
  bool get mailVerified => mail?['verified'] == true;
  bool get mailCanVerify => mail != null && !mailVerified && mail?['canVerify'] == true;
  bool get mailRemind => mail != null && !mailVerified && mail?['remind'] == true;

  /// The e-mail he signs in with, once verified.
  String get mailLogin => mailVerified ? '${mail?['login'] ?? email}' : '';

  /// Is "Login with Email OTP" switched on at the Portal? (asked by the sign-in screen; no answer = no)
  Future<bool> otpOffered() async => (await signInWays()).otp;

  /// (3.166.0) The ways in the Portal has switched on beside the password: the code by e-mail ([otp]) and the code by WhatsApp
  /// ([wa]); (3.192.0) the code by SMS – "Login with mobile number" ([sms]). No answer = none (the password sign-in as before).
  Future<({bool otp, bool wa, bool sms})> signInWays() async {
    try {
      final r = await api.auth({'action': 'options'});
      NetCfg.i.take(r['net']); // (06-12-2026) the network settings before anybody signs in – no person in them
      return (otp: r['otp'] == true, wa: r['wa'] == true, sms: r['sms'] == true);
    } catch (_) {
      return (otp: false, wa: false, sms: false);
    }
  }

  /* (3.192.0, the Portal's "Login with mobile number" of 05-12-2026 – his words: "msg91 kadhun apan otp systeam ghetoy … email login ata
   * jas chalu aahe te main aasel login with mobile number ha option de mobile takla ki otp yeil systeam madhe jr mobile number nasel tr
   * otp nahi janar") A CODE BY SMS (MSG91): the Portal sends it ONLY to a mobile number on an active user (never the Super Admin) – the
   * same code rules as the e-mail code; a number it does not know gets nothing and the answer says so (ApiError "sendfailed"). */

  /// "Send OTP" / "Send again" → the seconds until another may be asked.
  /// (3.202.0) [app] – this install's 11-letter hash (core/sms_code.dart): the Portal puts it in the SMS only with a template that has it,
  /// and then says so ([smsByHash]) – the phone hands that SMS to the app with no tap.
  Future<int> smsSend(String mobile, {String app = ''}) async => _sent(_smsAuto(await api.auth({'action': 'smsSend', 'mobile': mobile.trim(), if (app.isNotEmpty) 'app': app})));

  /// (3.202.0) the last SMS code carries this app's hash (the Portal's `auto: 'hash'`).
  bool smsByHash = false;
  Map<String, dynamic> _smsAuto(Map<String, dynamic> r) {
    smsByHash = r['auto'] == 'hash';
    return r;
  }

  /// The six digits typed (checked by themselves): right → true when he must set his own password first; wrong → [ApiError].
  Future<bool> smsCheck(String mobile, String code) async {
    error = '';
    final r = await api.auth({'action': 'smsLogin', 'mobile': mobile.trim(), 'code': code.trim()});
    byCode = r['byCode'] == true;
    return r['mustChange'] == true;
  }

  /* (3.166.0, the Portal's "Login with WhatsApp OTP" of 22-11-2026 – his words: "web and app doni sathi … otp takla auto verify sign
   * in button dabayla lagu naye") A CODE BY WHATSAPP: the Portal sends the code ONLY to a mobile number that is on an active user
   * (never the Super Admin) – the same code rules as the e-mail code (10 minutes, once, 60 seconds between two; 25-11-2026: 6 codes / 6 wrong codes, then 15 minutes). The
   * app only asks; the answer to "send" is the same whoever asks. */

  /// "Send code on WhatsApp" / "Send again" → the seconds until another may be asked.
  Future<int> waSend(String mobile) async => _sent(await api.auth({'action': 'waSend', 'mobile': mobile.trim()}));

  /// The six digits typed (checked by themselves – no button): right → true when he must set his own password first; wrong →
  /// [ApiError] for the card to show itself (the card shakes and clears; nothing else changes).
  Future<bool> waCheck(String mobile, String code) async {
    error = '';
    final r = await api.auth({'action': 'waLogin', 'mobile': mobile.trim(), 'code': code.trim()});
    byCode = r['byCode'] == true;
    return r['mustChange'] == true;
  }

  /// After "Verified ✓": the same sign-in as with the password (his own password first if [mustChange]).
  Future<void> waFinish(bool mustChange) async {
    if (mustChange) return _go(Stage.setPassword);
    freshSignIn?.call(); // the code typed just now: the app lock does not ask again
    try {
      await _afterSignIn();
    } on ApiError catch (e) {
      _go(Stage.signedOut, e.toString());
    }
  }

  /// "Send code" of the sign-in. → the seconds until another may be asked.
  /// (3.193.0, his words of 05-12-2026: "kharach otp pathwala asel trch otp sent asa dakhwaw nahi tr khote otp sent yeu naye … kahi error ala
  /// konta pan asu de user la dakhwayla hawa") asked with `confirmSend`: the Portal answers `sent` only when the code really went – else an
  /// [ApiError] ("Unable to send a code…", "wait", "rate") the card shows.
  Future<int> otpSend(String address) async => _sent(await api.auth({'action': 'otpSend', 'email': address.trim(), 'confirmSend': true}));

  /* (25-11-2026, his words: "forgot kru shkel email la otp yeil forgat krun new set kru shakel … verification purn verified asel"; his
   * answer: everybody but the Super Admin) "FORGOT PASSWORD?": a code to his e-mail (the same code and limits as the sign-in; its
   * e-mail says "Set a new password"), then the code and the new password in one step – the Portal checks the code first, sets the
   * password (its rules, never the one he has), ends every other sign-in of his and signs him in here. */

  /// "Send code" of "Forgot password?" → the seconds until another may be asked. (3.193.0) `confirmSend`: "sent" only when it went.
  Future<int> resetSend(String address) async => _sent(await api.auth({'action': 'otpSend', 'email': address.trim(), 'reset': true, 'confirmSend': true}));

  /* (3.193.0, his words of 05-12-2026: "ata password forgot reset pn otp ne krta yaw") "FORGOT PASSWORD?" BY THE MOBILE NUMBER: the code by
   * SMS (smsSend, reset: true – never for the Super Admin), then the code and the new password in one step (smsReset) – as by e-mail. */

  /// "Send code" of "Forgot password?" with a mobile number → the seconds until another may be asked.
  Future<int> smsResetSend(String mobile, {String app = ''}) async =>
      _sent(_smsAuto(await api.auth({'action': 'smsSend', 'mobile': mobile.trim(), 'reset': true, if (app.isNotEmpty) 'app': app})));

  /// The SMS code and the new password: right → the app opens as after a sign-in; wrong → [ApiError] for the card (codeError).
  Future<void> resetPasswordBySms(String mobile, String code, String now) async {
    error = '';
    await api.auth({'action': 'smsReset', 'mobile': mobile.trim(), 'code': code.trim(), 'password': now});
    byCode = false;
    freshSignIn?.call(); // the code typed just now: the app lock does not ask again
    try {
      await _afterSignIn();
    } on ApiError catch (e) {
      _go(Stage.signedOut, e.toString());
    }
  }

  /// The code and the new password: right → the app opens as after a sign-in; wrong → [ApiError] for the card (codeError).
  Future<void> resetPassword(String address, String code, String now) async {
    error = '';
    await api.auth({'action': 'otpReset', 'email': address.trim(), 'code': code.trim(), 'password': now});
    byCode = false;
    freshSignIn?.call(); // the code typed just now: the app lock does not ask again
    try {
      await _afterSignIn();
    } on ApiError catch (e) {
      _go(Stage.signedOut, e.toString());
    }
  }

  /// The code typed: the same sign-in as with the password.
  Future<void> otpSignIn(String address, String code) async {
    error = '';
    try {
      final r = await api.auth({'action': 'otpLogin', 'email': address.trim(), 'code': code.trim()});
      byCode = r['byCode'] == true;
      if (r['mustChange'] == true) return _go(Stage.setPassword);
      freshSignIn?.call(); // the code typed just now: the app lock does not ask again
      await _afterSignIn();
    } on ApiError catch (e) {
      _go(Stage.signedOut, codeError(e)); // (25-11-2026) a wrong code: the tries left; blocked: the minutes to wait
    }
  }

  /// "Verify my e-mail", step 1: a code to [address] (his own). → the seconds until another may be asked; -1 = already verified.
  Future<int> verifySend(String address) async {
    final r = await api.auth({'action': 'verifySend', 'email': address.trim()});
    codesLeft = r['left'] is num ? (r['left'] as num).toInt() : null;
    if (r['verified'] == true) {
      _verified('${r['login'] ?? address.trim()}');
      return -1;
    }
    return _secs(r['wait']);
  }

  /// Step 2: the code. → the e-mail he signs in with from now on.
  Future<String> verifyCheck(String code, String address) async {
    final r = await api.auth({'action': 'verifyCheck', 'code': code.trim()});
    final login = '${r['login'] ?? address.trim()}';
    _verified(login);
    return login;
  }

  void _verified(String login) {
    mail = {...?mail, 'verified': true, 'login': login};
    notifyListeners();
  }

  /// The reminder "verify your e-mail": asked of the Portal (it counts it at most once an hour). → show it now?
  Future<bool> mailAlert() async {
    if (!mailRemind) return false;
    try {
      final r = await api.auth({'action': 'emailAlert'});
      if (r['verified'] == true) _verified('${mail?['login'] ?? email}');
      return r['show'] == true;
    } catch (_) {
      return false; // not reached: asked again later
    }
  }

  static int _secs(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 60;

  /// A code asked for: [codesLeft] kept, → the seconds until another may be asked.
  int _sent(Map<String, dynamic> r) {
    codesLeft = r['left'] is num ? (r['left'] as num).toInt() : null;
    return _secs(r['wait']);
  }

  /// Email + password of the Portal (one password for every module).
  Future<void> signIn(String mail, String password) async {
    error = '';
    try {
      final r = await api.auth({'action': 'login', 'email': mail.trim(), 'password': password});
      byCode = false;
      // (15-10-2026) a new user, or a one-time password of the Super Admin: he sets his own password here in the app
      if (r['mustChange'] == true) return _go(Stage.setPassword);
      freshSignIn?.call(); // (3.27.0) the password typed just now: the app lock does not ask again
      await _afterSignIn();
    } on ApiError catch (e) {
      _go(Stage.signedOut, e.toString());
    }
  }

  /// (3.27.0) A sign-in typed just now (the app lock – applock.dart – then does not ask the fingerprint again).
  void Function()? freshSignIn;

  Future<void> _afterSignIn() async {
    await _loadSites();
    final def = defaultSite;
    if (def.isNotEmpty && sites.any((x) => x.code == def)) {
      await chooseSite(def); // his default site opens at once (Settings)
    } else if (sites.length == 1) {
      await chooseSite(sites.first.code);
    } else {
      _go(Stage.pickSite);
    }
  }

  /// (15-10-2026) The first sign-in with the password the Super Admin gave (or a one-time password): his own password is set
  /// here – [given] is the password he was given. The Portal checks it and its rules; then the app opens as after a sign-in.
  Future<void> setOwnPassword(String given, String now) async {
    error = '';
    try {
      await api.auth({'action': 'changePassword', 'old': given, 'password': now});
    } on ApiError catch (e) {
      // (25-11-2026) signed in with a code more than 30 minutes ago: the given password is asked again (or a new code)
      if (byCode && e.code == 'oldpw') {
        byCode = false;
        return _go(Stage.setPassword, bi('The 30 minutes after your code are over – type the password you were given, or sign in again with a new code.',
            'Code नंतरची 30 मिनिटे संपली – दिलेला password टाका, किंवा नवीन code ने पुन्हा sign in करा.', '\n'));
      }
      if (e.needsSignIn || e.status == 401) {
        await api.forget();
        return _go(Stage.signedOut, 'Please sign in again with the password you were given.');
      }
      return _go(Stage.setPassword, e.toString());
    }
    freshSignIn?.call(); // (3.27.0) his own password set just now: not asked again
    try {
      await _afterSignIn();
    } on ApiError catch (e) {
      _go(Stage.signedOut, e.toString());
    }
  }

  /// Back to the sign-in (the password is not set now).
  Future<void> leaveSetPassword() async {
    await api.signOut();
    _go(Stage.signedOut);
  }

  /// Opens a site: Mechanical's sign-in (a kept one, else a new ticket), the person's access and the site's lists.
  /// The kept address of the site's Mechanical (written only when it changes).
  String _keptMech = '';

  /// (3.39.0) A future asked ahead whose fault is taken up later (where it is awaited) – never an "unhandled" error meanwhile.
  static Future<T> _quiet<T>(Future<T> f) {
    f.then<void>((_) {}, onError: (Object _) {});
    return f;
  }

  /// [early]: the site's first lists already asked (Session.start) – used when they came; else they are asked here.
  Future<void> chooseSite(String code, {Future<dynamic>? early}) async {
    final s = sites.where((x) => x.code == code).firstOrNull;
    if (s == null) return _go(sites.length > 1 ? Stage.pickSite : Stage.signedOut, bi('This site is not given to you any more.', 'ही site आता तुम्हाला दिलेली नाही.'));
    final no = ++_openNo; // (3.194.0) this opening's own number
    bool still() => no == _openNo;
    _slowEnd();
    if (site?.code != code) clearMemory(); // (update-155) another site: nothing the screens kept of the one before
    modPick = null; // (3.173.0) every site opens on its site home (where he has two modules)
    hrPaused.value = null;
    startPageDone = false;
    site = s;
    siteName = s.name;
    // (3.108.0) a site with HR only: nothing of Mechanical is asked – its lists, his settings, the notifications are Mechanical's
    // (27-11-2026) ELEPHANT – HR's own app: the same at every site, also where he has Mechanical (that is LION's)
    if (isElephant || s.module('mechanical') == null) {
      api.mechUrl = '';
      offline = false;
      await api.keepSite(code);
      boot = 1;
      _go(Stage.ready);
      return _keepHrSnap(); // (3.236.0) the next opening of this site is at once
    }
    api.mechUrl = s.module('mechanical')!.url;
    await api.keepSite(code);
    if (!still()) return;
    boot = .5; // (3.37.0) signed in, his sites known: the site is opened now
    _go(Stage.opening);
    // (3.194.0) taking longer than 8 seconds: the opening screen says so and offers "Back to sites" (he has more than one)
    _slowT = Timer(slowAfter, () {
      if (still() && stage == Stage.opening) openingSlow.value = s.name.isNotEmpty ? s.name : code;
    });
    try {
      if ((api.token ?? '').isEmpty) {
        final r = await api.openSite(code);
        if (!still()) return;
        _user(r);
      }
      if (_keptMech != api.mechUrl) {
        await api.keep.write(kMechUrl, api.mechUrl);      // (3.1.8) for the notifications with the app closed
        _keptMech = api.mechUrl;
      }
      if (!still()) return;
      _boot(.7);
      await loadInit(early, still);
      if (!still()) return;
      _slowEnd();
      versions = {};
      boot = 1;
      _go(Stage.ready);
      prefsReady = loadPrefs(); // his settings – the screens use them as soon as they come
      await loadKept();
    } on ApiError catch (e) {
      if (!still() || e.code == 'left') return; // (3.194.0) an opening left or overtaken: nothing of it is shown
      _slowEnd();
      if (e.needsSignIn) {
        await api.forget();
        await api.keep.write(kSnap, null);
        await api.keep.write(kHrSnap, null); // (3.236.0) // (3.85.0)
        return _go(Stage.signedOut, 'Your sign-in has ended – please sign in again.');
      }
      if (notReached(e)) {
        if (await _openKept(code)) return; // (3.85.0) from what this phone kept
        return _wait(e.toString(), () => chooseSite(code)); // (3.20.1) no network: still signed in
      }
      /* (3.204.0 – his words of 09-12-2026 with a picture of "This site is not set up (TSP)": "jr tya site la mechanical nahi tr mg tith mechanical hr
       * as don ka option yetey ani ha error nkoy je modual chalu aahe tyat gheun jaude … error ale tr ka ale he pn samjaw … web warun site open hote
       * HR madhun mg app amdhe pn hoyla haw") a site with no Mechanical database (made for HR only) or Mechanical no longer his there: the site
       * opens in what it has – HR – as on the web; Mechanical (and the Store, in the same database) are left out of it for this sign-in. Nothing
       * else: why, in plain words. (The Portal of 09-12-2026 does not list them there at all – this is for a list kept from before.) */
      if (mechNotThere(e) && s.module('mechanical') != null) {
        final rest = SiteChoice(s.code, s.name, s.company, [for (final m in s.modules) if (m.key != 'mechanical' && m.key != 'store') m], companyId: s.companyId, short: s.short);
        sites = [for (final x in sites) x.code == code ? rest : x];
        if (rest.module('hr') != null || rest.module('hrme') != null) return chooseSite(code);
        sites = [for (final x in sites) if (x.code != code) x];
        return _go(sites.isNotEmpty ? Stage.pickSite : Stage.signedOut, mechNotThereWords(s.name.isNotEmpty ? s.name : code));
      }
      _go(sites.length > 1 ? Stage.pickSite : Stage.signedOut, e.toString());
    } catch (e) {
      // (3.194.0) any other fault (an answer of another shape …): never the opening screen forever – his sites, with the reason
      if (!still()) return;
      _slowEnd();
      if (stage == Stage.ready) return; // (the site is open – what failed after it is the screens' own)
      _go(sites.length > 1 ? Stage.pickSite : Stage.signedOut, bi('The site could not be opened – try again.', 'Site उघडली नाही – पुन्हा प्रयत्न करा.'));
    }
  }

  /// (3.64.0) his pages with Admin as the server says them – true when they changed (the live sync: the forms at once)
  bool _pageAdmin(Map u) {
    final n = u['pageAdmin'] is List ? [for (final x in u['pageAdmin'] as List) '$x'] : <String>[];
    if (n.join('|') == pageAdmin.join('|')) return false;
    pageAdmin = n;
    return true;
  }

  void _user(Map<String, dynamic> r) {
    final u = (r['user'] as Map?)?.cast<String, dynamic>();
    if (u == null) return;
    if ((u['name'] ?? '').toString().isNotEmpty) name = u['name'].toString();
    email = (u['email'] ?? email).toString();
    admin = u['admin'] == true;
    superAdmin = u['super'] == true;
    final p = u['perms'];
    perms = p is Map ? p.map((k, v) => MapEntry(k.toString(), v.toString())) : {};
    _pageAdmin(u); // (3.64.0, update-189)
    _dsrc(u);
    if ((r['siteName'] ?? '').toString().isNotEmpty) siteName = r['siteName'].toString();
  }

  /// [early]: getInit already asked (Session.start); if it failed, it is asked again the normal way.
  Future<void> loadInit([Future<dynamic>? early, bool Function()? still]) async {
    dynamic got;
    if (early != null) {
      try {
        got = await early;
      } catch (_) {
        got = null; // (an ended sign-in, no network …: the normal call below renews, tries again and says what is wrong)
      }
    }
    final d = ((got is Map ? got : await api.call('getInit')) as Map).cast<String, dynamic>();
    if (still != null && !still()) return; // (3.194.0) an opening left or overtaken: its lists are not put in
    _applyInit(d);
    unawaited(_keepSnap(d)); // (3.85.0) kept on the phone: the app opens from it with no network
  }

  void _applyInit(Map<String, dynamic> d) {
    _stampSet(d['stamp']);
    final u = d['user'];
    if (u is Map) _user({'user': u});
    today = (d['today'] ?? '').toString();
    company = (d['company'] ?? '').toString();
    org = (d['org'] is Map) ? (d['org'] as Map).cast<String, dynamic>() : <String, dynamic>{};
    closedUpto = (d['closedUpto'] ?? '').toString();
    final rules = d['rules'];
    if (rules is Map) {
      siteRules = rules.cast<String, dynamic>();
      dayFrom = RegExp(r'^\d{2}:\d{2}$').hasMatch('${rules['dayFrom']}') ? '${rules['dayFrom']}' : '08:00';
      nightFrom = RegExp(r'^\d{2}:\d{2}$').hasMatch('${rules['nightFrom']}') ? '${rules['nightFrom']}' : '20:00';
    }
    machines = (d['master'] as List? ?? []).whereType<Map>().map((m) => Machine(m.cast<String, dynamic>())).toList();
    drivers = (d['drivers'] as List? ?? []).map((e) => e.toString()).toList();
    pumps = (d['pumps'] as List? ?? []).map((e) => e.toString()).toList();
    locations = (d['locations'] as List? ?? []).map((e) => e.toString()).toList();
    placeFuels = d['placeFuels'] is Map ? {for (final e in (d['placeFuels'] as Map).entries) '${e.key}': '${e.value}'} : {};      // (3.44.0)
    fuelMode = '${d['fuelMode'] ?? ''}';      // (3.45.0) a site on fuel cards
    serverFuels = d['siteFuels'] is List ? [for (final f in d['siteFuels'] as List) '$f'] : [];
    aiOn = d['ai'] is Map && (d['ai'] as Map)['on'] == true;
    _flow(d['flow']);
    _admin(d);
    setStock(d['stock']);
    unawaited(loadVoiceWords(force: true)); // (3.74.0) the site's own words for voice typing
  }

  /// (3.74.0, Mechanical update-201) the site's own words for voice typing (sitewords.dart – the web's same): read after sign-in and
  /// when a site is opened, again after 30 minutes when the microphone is used; a spoken word corrected by hand is kept for the site.
  Map<String, dynamic> voiceWords = {};
  DateTime? _vwAt;
  Future<void> loadVoiceWords({bool force = false}) async {
    SiteWords.i.onLearn = (h, f) => unawaited(Future<void>(() async {
          try {
            await api.call('saveVoiceFix', [
              {'heard': h, 'fixed': f}
            ]);
          } catch (_) {/* only for the next time */}
        }));
    if (!force && _vwAt != null && DateTime.now().difference(_vwAt!) < const Duration(minutes: 30)) return;
    try {
      final d = await api.call('getVoiceWords');
      if (d is Map) {
        voiceWords = d.cast<String, dynamic>();
        _vwAt = DateTime.now();
        SiteWords.i.set(voiceWords);
      }
    } catch (_) {/* voice typing as before */}
  }

  /// (3.14.0) A fault of the app's own code (an exception) is sent to the server – the Admin's "Faults of the app" lists it, as the
  /// web reports a fault of its page (reportError). The same fault once in 10 minutes, at most 12 in a run; only when signed in.
  final _faultSeen = <String, DateTime>{};
  int _faultSent = 0;
  void reportFault(String msg, String detail) {
    final m = msg.length > 300 ? msg.substring(0, 300) : msg;
    if (m.trim().isEmpty || stage != Stage.ready || (api.token ?? '').isEmpty) return;
    if (RegExp(r'SESSION_EXPIRED|No connection|SocketException|ClientException|HandshakeException|TimeoutException').hasMatch(m)) return;
    final now = DateTime.now(), was = _faultSeen[m];
    if (was != null && now.difference(was).inMinutes < 10) return;
    _faultSeen[m] = now;
    if (++_faultSent > 12) return;
    api.call('reportError', [{'where': 'phone app', 'msg': m, 'detail': detail.length > 1500 ? detail.substring(0, 1500) : detail}]).catchError((_) => null);
  }

  /// (3.14.0) For the Admin: the Google Sheet backup's state and today's faults of the app (getInit / the live sync).
  Map<String, dynamic> backup = {}, faults = {};
  void _admin(Map d) {
    if (d['backup'] is Map) backup = (d['backup'] as Map).cast<String, dynamic>();
    if (d['faults'] is Map) faults = (d['faults'] as Map).cast<String, dynamic>();
  }

  /// (3.4.0) The machinery list the server sent back after a change in Asset Master (saveMaster … : "master") – every screen
  /// of the app has it at once, as the web's setMaster.
  void setMaster(dynamic list) {
    if (list is! List) return;
    machines = list.whereType<Map>().map((m) => Machine(m.cast<String, dynamic>())).toList()..sort((a, b) => a.id.compareTo(b.id));
    lastChanged = {'master'};
    dataTick.value++;
    notifyListeners();
  }

  /// (3.45.0) the cards as the server sent them (with the stock, a save of a card / a payment, the dashboard)
  void setCards(dynamic l) {
    if (l is! List) return;
    cards = [for (final x in l.whereType<Map>()) FuelCard(x.cast<String, dynamic>())];
  }

  /// (3.129.0, Mechanical update-258) the accounts as the server sent them (with the stock and with the cards)
  void setAccounts(dynamic l) {
    if (l is! List) return;
    accounts = [for (final x in l.whereType<Map>()) FuelAccount(x.cast<String, dynamic>())];
  }

  void setStock(dynamic s) {
    if (s is! Map) return;
    final t = s['stock'];
    if (t is num) stockTotal = t;
    final by = s['byLoc'];
    if (by is Map) stockByLoc = by.map((k, v) => MapEntry(k.toString(), (v is num) ? v : 0));
    final hd = s['held'];      // (3.85.0) what waits at each place (already taken out of byLoc)
    if (hd is Map) stockHeld = {for (final e in hd.entries) if (e.value is Map) '${e.key}': {for (final x in (e.value as Map).entries) if (x.value is num) '${x.key}': x.value as num}};
    if (by is Map && hd == null) stockHeld = {};
    setCards(s['cards']);      // (3.45.0) a site on fuel cards: the cards' balances
    setAccounts(s['accounts']);      // (3.129.0, Mechanical update-258) and the accounts' – the balance every card of one shows
    notifyListeners();
  }

  /// (3.14.0) His settings have come (the start page waits for them); his last sign-ins (Settings shows them).
  Future<void>? prefsReady;
  List<String> logins = [];

  /// (3.15.0) The AI service is set up on the server (getInit → ai.on): a typed question can go to it.
  bool aiOn = false;

  /// (3.15.0) The daily summary waits on the Ask button (a red dot) – once a day, as the web's aiBriefAuto on a phone.
  final ValueNotifier<bool> briefDue = ValueNotifier<bool>(false);

  /// Once a day (kept on this phone for him), unless his settings say no ("brief": false): the summary waits on the Ask button.
  Future<void> checkBrief() async {
    if (prefs['brief'] == false || email.isEmpty || today.isEmpty) return;
    final k = 'oc_brief_${email.toLowerCase()}';
    try {
      if (await api.keep.read(k) == today) return;
      await api.keep.write(k, today);
    } catch (_) {
      return;
    }
    briefDue.value = true;
  }

  Future<void> loadPrefs() async {
    try {
      final r = (await api.call('getMyPrefs') as Map).cast<String, dynamic>();
      prefs = ((r['prefs'] as Map?) ?? {}).cast<String, dynamic>();
      logins = [for (final x in (r['logins'] as List? ?? const [])) '$x'];
      if (r['rules'] is Map) siteRules = (r['rules'] as Map).cast<String, dynamic>(); // the notice of the site on Home
      if (prefs.containsKey('appLang')) await _lang('${prefs['appLang']}');
      notifyListeners();
    } catch (_) {/* the app works with the usual settings */}
  }

  /// Saves some of his settings (only the ones given change).
  Future<void> savePrefs(Map<String, dynamic> x) async {
    final r = (await api.call('saveMyPrefs', [x], true) as Map).cast<String, dynamic>();
    prefs = ((r['prefs'] as Map?) ?? prefs).cast<String, dynamic>();
    if (prefs.containsKey('appLang')) await _lang('${prefs['appLang']}');
    notifyListeners();
  }

  /// His default site – it opens straight after the sign-in ('' = ask / the last one).
  Future<void> setDefaultSite(String code) async {
    final r = await api.auth({'action': 'setStart', 'module': code.isEmpty ? '' : 'mechanical', 'site': code});
    startItem = (r['start'] ?? '').toString();
    notifyListeners();
  }

  /// His password (the Portal's – one password for every module). The Portal ends his other sign-ins.
  Future<void> changePassword(String old, String now) async {
    await api.auth({'action': 'changePassword', 'old': old, 'password': now});
  }

  /// A page of the web ERP opened inside the app (a module not yet made for the phone): its address, signed in with a fresh
  /// ticket – the web opens straight on that page.
  Future<String> webUrl(String page) async {
    final s = site!, m = s.module('mechanical')!;
    try {
      final t = await api.ticket(s.code);
      return '${m.url}/#sso=$t${page.isEmpty ? '' : '&page=${Uri.encodeComponent(page)}'}';
    } on ApiError catch (e) {
      if (e.needsSignIn) {
        await api.forget();
        _go(Stage.signedOut, 'Your sign-in has ended – please sign in again.');
      }
      rethrow;
    }
  }

  /// Another site opened from inside the web ("Change site"): it opens next time (the screen is not rebuilt).
  Future<void> rememberSite(String code) async {
    if (!sites.any((x) => x.code == code) || site?.code == code) return;
    await api.keepSite(code);
  }

  /* ---------------- LIVE (3.1.7, asked 15-10-2026: "app madhe live sync haway, app refresh kraychi kahich garaj nahi") ----------------
   * While the app is on the screen it asks Mechanical what changed (the same light "sync" as the web page). When the machinery,
   * the stock, the Log Book or the diesel entries change – also by another person, on the web or another phone – the screens
   * load again by themselves ([dataTick]); a verification request ("flow") updates the Approvals count. In the background nothing
   * is asked; coming back asks at once.
   * (update-155 of Mechanical, asked 24-10-2026: "User A ने Data Save केला की User B ला सक्रिय Screen वर शक्यतो 2 सेकंदांत Update
   * दिसला पाहिजे … Web, Android, iPhone आणि Windows") – the same rhythm as the web page (was every 15 seconds): Home and Entries
   * (the screens that show others' entries) every 2 seconds, Reports and Me every 5, after 5 minutes without a touch every 15;
   * the first touch after a quiet spell asks at once. Each answer is "the same" in a few bytes when nothing changed (answers.dart). */
  Map<String, String> versions = {};
  final ValueNotifier<int> dataTick = ValueNotifier<int>(0);
  Set<String> lastChanged = {};
  Timer? _live;
  bool _ticking = false, _liveOn = false;
  static const liveEvery = Duration(seconds: 15), liveFast = Duration(seconds: 2), liveOther = Duration(seconds: 5);
  static const liveTabs = {'home', 'entries'};

  /// the tab on the screen (set by the shell)
  String screen = 'home';
  DateTime _touched = DateTime.now();

  /// (3.68.0) the last touch of the screen – the Store's lists ask every 2 s until 5 quiet minutes, as this heartbeat
  DateTime get touchedAt => _touched;

  /// how long until the next "what changed?"
  Duration liveGap() {
    if (DateTime.now().difference(_touched) > const Duration(minutes: 5)) return liveEvery;
    return liveTabs.contains(screen) ? liveFast : liveOther;
  }

  /// a touch of the screen (main.dart): the quick rhythm stays; the first touch after a quiet spell asks at once
  void touch() {
    final quiet = DateTime.now().difference(_touched) > const Duration(seconds: 30);
    _touched = DateTime.now();
    if (quiet && _liveOn) _liveLoop();
  }

  /// another tab: a live one asks at once
  void showing(String tab) {
    if (tab == screen) return;
    screen = tab;
    if (_liveOn && liveTabs.contains(tab)) _liveLoop();
  }

  void _liveNext() {
    _live?.cancel();
    _live = _liveOn ? Timer(liveGap(), _liveLoop) : null;
  }

  Future<void> _liveLoop() async {
    _live?.cancel();
    await liveTick();
    _liveNext();
  }

  void startLive() {
    _liveOn = true;
    _touched = DateTime.now();
    _rtcOn();
    _liveLoop();
  }

  /* (3.26.0) CALLS with the web (lib/core/rtc.dart): the phone's media come from [callKit] (main.dart gives flutter_webrtc on Android;
   * the tests give a pretend one; none = no calls here). The notes of a call come with this same heartbeat ({r} – as the web's). */
  static RtcKit Function()? callKit;
  Rtc? rtc;
  void _rtcOn() {
    if (rtc != null || callKit == null || stage != Stage.ready) return;
    rtc = Rtc((fn, args) => api.call(fn, args), callKit!(), onBeat: liveTick);
    notifyListeners();
    _meetOn();
  }

  /// Another site / signed out: a call ends, nothing rings any more.
  void rtcOff() {
    meetOff();
    final r = rtc;
    if (r == null) return;
    rtc = null;
    r.close();
  }

  /* (3.216.0) LION MEET (core/meet.dart): the Portal's calls – on only when the Portal says so for him (Nobody / Testers / Everybody); its own
   * media kit (the same flutter_webrtc). Started with the old calls; ended with them. */
  LionMeet? meet;
  void _meetOn() {
    if (meet != null || callKit == null || stage != Stage.ready || !api.hasPortal) return;
    final m = LionMeet((act, body) => api.meet(act, body), callKit!());
    meet = m;
    LionMeet.i = m;
    m.start().then((on) {
      if (!on && meet == m) {
        meet = null;
        if (LionMeet.i == m) LionMeet.i = null;
      }
      notifyListeners();
    });
  }

  void meetOff() {
    final m = meet;
    if (m == null) return;
    meet = null;
    if (LionMeet.i == m) LionMeet.i = null;
    final c = m.call;
    if (c != null) m.hangup(c);
    m.sock?.close();
    m.dispose();
  }

  void stopLive() {
    _liveOn = false;
    _live?.cancel();
    _live = null;
  }

  /* (update-155) WHAT THE SCREENS KEEP IN MEMORY (a day's list, the pending list …) is emptied at sign-out and at another site, with
   * the server answers kept by the Api (answers.dart): a screen registers its own clean-up here the first time it keeps something. */
  static final memoryClears = <void Function()>{};
  void clearMemory() {
    for (final f in memoryClears.toList()) {
      try {
        f();
      } catch (_) {/* the others are still emptied */}
    }
    api.answers.clear();
  }

  /// (update-155) the app is open and asking (kept on the phone at most once a minute): the Android alarm does not ask then
  DateTime _liveMark = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> _markLive() async {
    if (DateTime.now().difference(_liveMark) < const Duration(minutes: 1)) return;
    _liveMark = DateTime.now();
    try {
      await api.keep.write(kLiveAt, '${_liveMark.millisecondsSinceEpoch}');
    } catch (_) {/* the alarm asks as before */}
  }

  /// (3.222.0) the heartbeat is the app's own question – never counted for the screen on top (core/live_chan.dart)
  Future<void> liveTick() => LiveChan.quietly(_liveTickNow);

  Future<void> _liveTickNow() async {
    if (stage != Stage.ready || _ticking) return;
    _ticking = true;
    try {
      if (offline) {      // (3.85.0) opened with no network: first the Portal and the site again
        await _backOnline();
        if (offline || stage != Stage.ready) return;
      }
      final r = await api.call('sync', [rtc?.beatArg() ?? <String, dynamic>{}]);
      if (r is Map) _stampSet(r['stamp']);      // (3.85.0)
      unawaited(_markLive());
      if (r is Map && r['rtc'] != null) rtc?.inbox(r['rtc']); // (3.26.0) the notes of a call
      if (r is Map) _admin(r);
      // (3.62.1) the app left open past midnight: "today" moves on with the server's (a user's entry dates – Mechanical update-187)
      final dayNew = r is Map && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch('${r['today'] ?? ''}') && '${r['today']}' != today;
      if (dayNew) today = '${r['today']}';
      final dsNew = r is Map && r['user'] is Map && _dsrc(r['user']); // (3.43.0) his diesel sources changed in the Portal: the forms at once
      final paNew = r is Map && r['user'] is Map && _pageAdmin(r['user'] as Map); // (3.64.0) his pages with Admin changed
      final v = (r is Map && r['versions'] is Map) ? (r['versions'] as Map).map((k, x) => MapEntry('$k', '$x')) : <String, String>{};
      final first = versions.isEmpty;
      final changed = first ? <String>{} : v.keys.where((k) => versions[k] != v[k]).toSet();
      versions = v;
      if (first) {
        await loadApprovals();
      } else if (changed.isNotEmpty) {
        if (changed.contains('master')) {
          await loadInit();
        } else if (changed.contains('stock') || changed.contains('flow')) {      // (3.85.0) an entry waits / was decided: the stock shown is less what waits
          try {
            setStock(await api.call('getStock'));
          } catch (_) {/* the stock only */}
        }
        if (changed.contains('flow')) await loadApprovals();
        lastChanged = changed;
        dataTick.value++;
        notifyListeners();
      } else if (dsNew || dayNew || paNew) {
        notifyListeners();
      }
      // (3.1.8) an entry sent back to him: asked again every 10 minutes (its notification every 30 – alerts.dart)
      if (crBack > 0 && DateTime.now().difference(_apprAt).inMinutes >= 10) await loadApprovals();
      await sendKept();
    } catch (_) {/* the next tick tries again */} finally {
      _ticking = false;
    }
  }

  /// (update-114) Approvals: [crWaiting] = waiting in his list (what he sent, what waits for him); [crForMe] = for him to decide.
  int crWaiting = 0, crForMe = 0, crBack = 0;
  /// (3.85.0, Mechanical update-211) entries kept as stock short (in his list) – saved by themselves when the stock comes
  int crShort = 0;

  /// (3.1.8) notifications on the phone (the tests switch them off)
  bool notify = true;

  /// (3.1.8, update-116) his works under verification (Mechanical's getInit "flow" / Approvals "mine"): {page: {daysBack, qtyAbove, to}}
  Map<String, Map<String, dynamic>> flowMine = {};
  void _flow(dynamic f) {
    if (f is! Map) return;
    flowMine = f.map((k, v) => MapEntry('$k', v is Map ? v.cast<String, dynamic>() : <String, dynamic>{}));
  }

  /// Does a save of [module] (dated [dates], [qty] litres) go to verification? Then its button says "Send to verification".
  bool flowWill(String module, {List<String> dates = const [], num qty = 0}) {
    final r = flowMine[module];
    if (r == null) return false;
    final db = num.tryParse('${r['daysBack'] ?? ''}'), qa = num.tryParse('${r['qtyAbove'] ?? ''}');
    if (db == null && qa == null) return true;
    if (db != null) {
      final t = today.isNotEmpty ? DateTime.tryParse(today) ?? clock() : clock();
      final lim = t.subtract(Duration(days: db.toInt()));
      final limKey = '${lim.year.toString().padLeft(4, '0')}-${lim.month.toString().padLeft(2, '0')}-${lim.day.toString().padLeft(2, '0')}';
      if (dates.any((d) => d.length == 10 && d.compareTo(limKey) < 0)) return true;
    }
    return qa != null && qty > qa;
  }
  String flowTo(String module) => ((flowMine[module]?['to'] as List?) ?? const []).join(', ');
  DateTime _apprAt = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> loadApprovals() async {
    _apprAt = DateTime.now();
    try {
      final d = await api.call('getChangeRequests', [<String, dynamic>{}]);
      if (d is! Map) return;
      takeApprovals(d);
      if (notify) await tellAlerts(d, api.keep);      // (3.1.8) waiting for him / sent back to him: a notification; (3.1.11) a reminder
    } catch (_) {/* the count only */}
  }

  /// (3.2.0) The Approvals answer [d] taken: the counts, his works under verification, his entries (the Approvals screen gives
  /// every answer of a decision here too).
  void takeApprovals(Map d) {
    crWaiting = ((d['pending'] is num) ? (d['pending'] as num).toInt() : 0) + ((d['short'] is num) ? (d['short'] as num).toInt() : 0);      // (3.85.0) and kept as stock short
    crShort = (d['short'] is num) ? (d['short'] as num).toInt() : 0;
    crForMe = (d['forMe'] is num) ? (d['forMe'] as num).toInt() : 0;
    crBack = (d['backToMe'] is num) ? (d['backToMe'] as num).toInt() : 0;
    _flow(d['mine']);
    crMine = mineOf(d);
    notifyListeners();
  }

  /* (3.1.11, Mechanical update-118, asked 16-10-2026: "jyan verification sathi pathwale aahe to pn direct entry wise or all send
   * reminder dable ki … approval krnar aahe tyala samjel patkan") HIS ENTRIES IN VERIFICATION – the ones he sent (Mechanical's
   * Approvals list): Home and the entry forms show them – waiting (at whom), sent back, approved, not saved – and "Remind" tells the
   * approver now (one entry, or all that wait). The same entry once in 5 minutes (Mechanical says when). */
  List<Map<String, dynamic>> crMine = [];

  /// His entries of the Approvals answer [d]: waiting and sent back always, the decided ones of the last [days] days.
  static List<Map<String, dynamic>> mineOf(Map d, {int days = 7, DateTime? now}) {
    final since = (now ?? DateTime.now()).subtract(Duration(days: days));
    return (d['requests'] as List? ?? []).whereType<Map>().map((r) => r.cast<String, dynamic>()).where((r) {
      if (r['kind'] != 'Flow' || r['mine'] != true) return false;
      final st = '${r['status'] ?? ''}';
      if (st == 'Pending' || st == 'Reverted') return true;
      final at = DateTime.tryParse('${r['decidedAt'] ?? ''}') ?? DateTime.tryParse('${r['at'] ?? ''}');
      return at != null && at.isAfter(since);
    }).toList();
  }

  /// His entries of one page ([module] = Mechanical's page, e.g. "Diesel Issue"); all pages when empty.
  List<Map<String, dynamic>> mineFor(String module, {int days = 7}) {
    final since = DateTime.now().subtract(Duration(days: days));
    return crMine.where((r) {
      if (module.isNotEmpty && r['m'] != module) return false;
      final st = '${r['status'] ?? ''}';
      if (st == 'Pending' || st == 'Reverted') return true;
      final at = DateTime.tryParse('${r['decidedAt'] ?? ''}') ?? DateTime.tryParse('${r['at'] ?? ''}');
      return at != null && at.isAfter(since);
    }).toList();
  }

  /// "Remind": the approver of each entry is told now. Returns Mechanical's answer (reminded, later: [{id, at, next}]).
  Future<Map<String, dynamic>> remindFlow({List<String> ids = const [], bool all = false}) async {
    final r = await api.call('remindFlow', [all ? <String, dynamic>{'all': true} : <String, dynamic>{'ids': ids}]);
    final m = r is Map ? r.cast<String, dynamic>() : <String, dynamic>{};
    if (m['list'] is Map) takeApprovals(m['list'] as Map);
    return m;
  }

  /// (3.21.1, Mechanical update-128) "Send again": his rejected / returned entries go to verification again exactly as they were sent
  /// (the same lines and photos), with his remark – nothing typed again. Mechanical checks each as a save first; one that would be
  /// refused again is told and stays as it is. Returns Mechanical's answer (done: [{id, level, levels}], failed: [{id, error, warn}]).
  /// (Mechanical update-131) no "anyway": what the save refuses is corrected first.
  Future<Map<String, dynamic>> resendFlow(List<String> ids, String note) async {
    final r = await api.call('resendFlow', [ids.length == 1 ? <String, dynamic>{'id': ids.first, 'note': note} : <String, dynamic>{'ids': ids, 'note': note}], true);
    final m = r is Map ? r.cast<String, dynamic>() : <String, dynamic>{};
    if (m['list'] is Map) takeApprovals(m['list'] as Map);
    return m;
  }

  /// (3.22.0, Mechanical update-130) "Open & correct": his rejected / returned entry as it was sent, the form it opens in, and what
  /// the save says of it now ({id, fn, form, args, status, result, decidedBy, note, check}).
  Future<Map<String, dynamic>> openFlow(String id) async {
    final r = await api.call('openFlow', [<String, dynamic>{'id': id}]);
    return r is Map ? r.cast<String, dynamic>() : <String, dynamic>{};
  }

  /// …corrected: Mechanical checks it as a save – its own answer when it refuses (errors / warnings / warning: nothing sent), else
  /// sent again, corrected ({ok, id, level, levels, changes, list}).
  Future<Map<String, dynamic>> editFlow(String id, String note, List<Object?> args) async {
    final r = await api.call('editFlow', [<String, dynamic>{'id': id, 'note': note, 'args': args}], true);
    final m = r is Map ? r.cast<String, dynamic>() : <String, dynamic>{};
    if (m['list'] is Map) takeApprovals(m['list'] as Map);
    return m;
  }

  /* ---------------- KEPT ON THIS PHONE (3.1.7): an entry saved with no network ----------------
   * The person may keep it on the phone; it is sent by itself when the network is back (every live tick, and when the app comes
   * back), with the SAME save number – the server saves it once, also when the first try had reached it. What the server then
   * refuses stays here with its words ("Waiting on this phone" in Me) until he deletes it; nothing is ever changed by the app. */
  List<Map<String, dynamic>> kept = [];
  /// Kept entries of the site open that the server did not save (they wait for the person).
  int get keptBad => kept.where((x) => x['state'] == 'refused' && x['site'] == (site?.code ?? '')).length;
  String get _keptKey => 'kept_${email.toLowerCase()}';
  bool _sending = false;
  /// Something the person should hear about the kept entries (the screen shows it once).
  final ValueNotifier<String> keptNote = ValueNotifier<String>('');

  Future<void> loadKept() async {
    try {
      final j = jsonDecode(await api.keep.read(_keptKey) ?? '[]');
      kept = j is List ? j.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList() : [];
    } catch (_) {
      kept = [];
    }
    notifyListeners();
  }

  Future<void> _saveKept() async {
    await api.keep.write(_keptKey, kept.isEmpty ? null : jsonEncode(kept));
    notifyListeners();
  }

  /// Keeps a save that got no answer ([rid] = its number) to send it later. (3.85.0) It carries the server's last stamp (its day is the
  /// user's date rule then – Mechanical update-211) and [photos] taken with no network: each {kind, jpg, lat, lng, acc, at, no} – kept
  /// as files on this phone, sent with the entry.
  Future<void> keepEntry(String fn, List<dynamic> args, String rid, String label, {List<Map<String, dynamic>> photos = const []}) async {
    final local = <Map<String, dynamic>>[];
    for (final (i, p) in photos.indexed) {
      final jpg = p['jpg'];
      if (jpg is! Uint8List) continue;
      try {
        final f = File('${(await keptDir()).path}/kept_${rid.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_')}_$i.jpg');
        await f.parent.create(recursive: true);
        await f.writeAsBytes(jpg, flush: true);
        local.add({for (final e in p.entries) if (e.key != 'jpg') e.key: e.value, 'file': f.path});
      } catch (_) {/* this photo is not kept: the entry goes without it */}
    }
    kept.add({'rid': rid, 'fn': fn, 'args': args, 'label': label, 'site': site?.code ?? '', 'at': DateTime.now().toIso8601String(), 'state': 'waiting', 'msg': '',
      if (api.stamp.isNotEmpty) 'made': api.stamp, if (local.isNotEmpty) 'local': local});
    await _saveKept();
  }

  /// (3.85.0) where the photos of entries kept on this phone are (the app's own folder – not a cache the phone may empty)
  static Future<Directory> Function() keptDir = () async {
    try {
      return Directory('${(await getApplicationSupportDirectory()).path}/kept');
    } catch (_) {
      return Directory('${Directory.systemTemp.path}/rcl_kept');
    }
  };

  Future<void> dropKept(String rid) async {
    for (final x in kept.where((x) => x['rid'] == rid)) {
      dropKeptFiles(x);
    }
    kept.removeWhere((x) => x['rid'] == rid);
    await _saveKept();
  }

  static void dropKeptFiles(Map<String, dynamic> x) {
    for (final p in (x['local'] as List? ?? const []).whereType<Map>()) {
      try {
        File('${p['file']}').deleteSync();
      } catch (_) {/* gone already */}
    }
  }

  /// (3.85.0) a kept entry's photos sent first (the server remembers a photo 6 hours: sent again when older than 5): its args with
  /// them; null = no network now (it waits); a refused photo throws its words
  static Future<List<dynamic>?> _keptArgs(Api api, Map<String, dynamic> x) async {
    final args = [...((x['args'] as List?) ?? const [])];
    final local = (x['local'] as List? ?? const []).whereType<Map>().toList();
    if (local.isEmpty || args.isEmpty || args[0] is! Map) return args;
    final up = x['up'] is Map ? x['up'] as Map : null, upAt = DateTime.tryParse('${up?['at'] ?? ''}');
    List<dynamic>? list = up != null && upAt != null && DateTime.now().difference(upAt) < const Duration(hours: 5) ? up['list'] as List? : null;
    if (list == null) {
      final got = <Map<String, dynamic>>[];
      for (final p in local) {
        List<int> b;
        try {
          b = File('${p['file']}').readAsBytesSync();
        } catch (_) {
          continue; // its file is gone: the entry goes without it
        }
        try {
          final r = await api.call('dieselPhoto', [{'kind': p['kind'], 'data': 'data:image/jpeg;base64,${base64Encode(b)}', 'lat': p['lat'], 'lng': p['lng'], 'acc': p['acc'], 'at': p['at'], 'no': p['no']}], true);
          if (r is Map && '${r['path'] ?? ''}'.isNotEmpty) got.add({'k': '${p['kind']}', 'p': '${r['path']}'});
        } on ApiError catch (e) {
          if (e.noConnection) return null;
          rethrow;
        }
      }
      list = got;
      x['up'] = {'at': DateTime.now().toIso8601String(), 'list': got};
    }
    args[0] = {...(args[0] as Map), if (list.isNotEmpty) 'photos': list};
    return args;
  }

  /// (3.171.0 patch 4) ONE kept entry sent – the same for the app open ([sendKept]) and the app closed ([sendKeptInBackground]):
  /// ('sent', the server's own words when it was sent for verification), ('refused', '') – the server's words in x['msg'], or
  /// ('wait', '') – no network now. [background]: with the app closed nothing is decided for him – anything but the server's own
  /// "not saved" waits for the app to open (it asks him there, as before).
  static Future<(String, String)> sendOneKept(Api api, Map<String, dynamic> x, {bool background = false}) async {
    try {
      final args = await _keptArgs(api, x); // (3.85.0) its photos first
      if (args == null) return ('wait', ''); // no network now
      // (3.85.0, Mechanical update-211) the day it was made (the server's stamp); a diesel issue / transfer the stock cannot cover:
      // kept on the server as stock short – saved by itself when the stock comes (he chose this for entries made with no network)
      final with0 = <String, dynamic>{if ('${x['made'] ?? ''}'.isNotEmpty) 'made': '${x['made']}', if (Api.shortFns.contains('${x['fn']}')) 'short': true};
      final r = await api.call('${x['fn']}', args, true, '${x['rid']}', with0);
      if (r is Map && (r['ok'] == false || (r['errors'] is List && (r['errors'] as List).isNotEmpty))) {
        final errs = (r['errors'] as List? ?? []).map((e) => e is Map ? '${e['msg'] ?? ''}' : '$e').where((e) => e.isNotEmpty).toList();
        x['state'] = 'refused';
        x['msg'] = errs.isEmpty ? '${r['error'] ?? r['warning'] ?? 'Not saved.'}' : errs.join(' | ');
        return ('refused', '');
      }
      return ('sent', '');
    } on ApiError catch (e) {
      if (e.noConnection) return ('wait', '');
      if (e.code == 'sent') return ('sent', e.message);
      if (background) return ('wait', '');
      x['state'] = 'refused';
      x['msg'] = e.toString();
      return ('refused', '');
    }
  }

  /// Sends what is kept for the site open (in the order kept); stops at the first "no network".
  Future<void> sendKept({bool again = false}) async {
    if (_sending || stage != Stage.ready) return;
    final mine = kept.where((x) => x['site'] == (site?.code ?? '') && (x['state'] == 'waiting' || (again && x['state'] == 'refused'))).toList();
    if (mine.isEmpty) return;
    _sending = true;
    var sent = 0, told = '';      // (3.85.0) told: the server's own words (kept as stock short / sent for verification)
    try {
      for (final x in mine) {
        final (what, words) = await sendOneKept(api, x);
        if (what == 'wait') break; // no network now
        if (what == 'sent') {
          dropKeptFiles(x);
          kept.removeWhere((y) => y['rid'] == x['rid']);
          sent++;
          if (words.isNotEmpty) told = words;
        }
      }
    } finally {
      _sending = false;
      await _saveKept();
    }
    if (sent > 0) {
      keptNote.value = told.isNotEmpty && sent == 1 ? told : bi('Entries kept on this phone sent: $sent', 'फोनवर ठेवलेल्या एन्ट्री पाठवल्या: $sent') + (told.isNotEmpty ? '\n$told' : '');
      dataTick.value++;
    }
    if (kept.any((x) => x['state'] == 'refused' && x['site'] == (site?.code ?? ''))) keptNote.value = bi('An entry kept on this phone was not saved – see Me → Waiting on this phone.', 'फोनवर ठेवलेली एक एन्ट्री सेव्ह झाली नाही – Me पहा.');
  }

  /// Back to the list of sites (another site).
  void pickAnotherSite() {
    if (sites.length > 1) _go(Stage.pickSite);
  }

  Future<void> signOut([String msg = '']) async {
    _openNo++; // (3.194.0) an opening on its way changes nothing any more
    NetCfg.i.forgetPerson(); // (06-12-2026) nothing of him stays: tester / diagnostics (the numbers are nobody's)
    _slowEnd();
    final off = onSignOut;
    if (off != null) {
      try {
        await off(this).timeout(const Duration(seconds: 4));
      } catch (_) {/* signing out never waits for it */}
    }
    for (final f in List.of(signOutAlso)) {
      try {
        await f().timeout(const Duration(seconds: 4));
      } catch (_) {/* signing out never waits for it */}
    }
    // (3.149.0, rcl-hr step 20) his place for HR stops at sign-out (what waits is sent once more – never waits long)
    try {
      await HrTrack.i.stop().timeout(const Duration(seconds: 4));
    } catch (_) {/* signing out never waits for it */}
    stopLive();
    rtcOff();
    clearMemory(); // (update-155) nothing the screens kept stays after sign-out
    mail = null;
    offline = false;
    try {
      await api.keep.write(kSnap, null);
        await api.keep.write(kHrSnap, null); // (3.236.0) // (3.85.0) what was kept for opening with no network
      await api.keep.write('hr_signed_out', null); // (3.161.0) the main sign-out: "signed out of HR" (hr_more.dart kHrOut) is forgotten with it
      await api.keep.write(kStamp, null);
    } catch (_) {/* signing out never waits for it */}
    api.stamp = '';
    HrCache.clear(); // (3.154.0) what the HR pages kept in memory
    // (3.187.0 – security audit M-02) what was only READ for him is removed from the phone too; his punches and places NOT SENT YET
    // stay (sealed) under his name and go when he signs in again
    final was = email;
    try {
      // (3.256.0) what was kept of HR, the small faces, his last day – side by side, at most 3 seconds in all
      await Future.wait([HrCache.forget(was), KeptPic.forget(), AttendStore.forgetRead(was), AttendRemind.none()]).timeout(const Duration(seconds: 3));
    } catch (_) {/* signing out never waits for it – the 30 days remove what is left */}
    await api.signOut();
    site = null;
    machines = [];
    perms = {};
    pageAdmin = [];
    dsrc = {};
    placeFuels = {};
    fuelMode = '';
    serverFuels = [];
    cards = [];
    accounts = [];
    admin = false;
    superAdmin = false;
    tester = false;
    consentNeed = '';
    modPick = null;
    hrPaused.value = null;
    _go(Stage.signedOut, msg);
  }
}

/* (3.171.0 patch 4, his words of 25-11-2026: "entry save asel user la stock minus disel ani jas network connect hoil app close keli purn
 * tri lagech app swata server la data deil"; his pick: "Patch – 15 minutes") WITH THE APP CLOSED: the entries kept on this phone with no
 * network (Diesel Issue / Inward / Transfer with their photos, Log Book – 3.85.0) are sent by the Android alarm that already runs about
 * every 15 minutes (main.dart alertsInBackground) – the same sending as with the app open (Session.sendOneKept, the same number: saved
 * ONCE on the server). Nothing when the app was open in the last 150 s (it sends them itself, at once). Only the site open on this
 * phone (its Mechanical address and sign-in are kept); another site's entries wait for that site. What the server refuses keeps its
 * words for "Me → Waiting on this phone"; anything else waits for the app (it asks him there). Gives how many were sent. */
Future<int> sendKeptInBackground(Api api) async {
  await api.load();
  api.mechUrl = await api.keep.read(kMechUrl) ?? '';
  final site = api.site ?? '';
  if (api.mechUrl.isEmpty || (api.token ?? '').isEmpty || site.isEmpty) return 0;
  final at = int.tryParse(await api.keep.read(kLiveAt) ?? '') ?? 0;
  if (DateTime.now().millisecondsSinceEpoch - at < 150000) return 0;
  var email = '';
  try {
    final j = jsonDecode(await api.keep.read(Session.kSnap) ?? '{}');
    if (j is Map) email = '${j['email'] ?? ''}';
  } catch (_) {/* nothing kept: nothing to send */}
  if (email.isEmpty) return 0;
  final key = 'kept_${email.toLowerCase()}';
  Future<List<Map<String, dynamic>>> read() async {
    try {
      final j = jsonDecode(await api.keep.read(key) ?? '[]');
      return j is List ? j.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList() : [];
    } catch (_) {
      return [];
    }
  }

  final mine = (await read()).where((x) => x['site'] == site && x['state'] == 'waiting').toList();
  if (mine.isEmpty) return 0;
  final sent = <String>{}, done = <Map<String, dynamic>>[];
  for (final x in mine) {
    final (what, _) = await Session.sendOneKept(api, x, background: true);
    done.add(x); // (its photos sent already are remembered with it, also when it waits)
    if (what == 'wait') break;
    if (what == 'sent') {
      Session.dropKeptFiles(x);
      sent.add('${x['rid']}');
    }
  }
  // the list as it is on the phone NOW (the app may have been opened meanwhile): what was sent leaves it; a refused one gets its words
  final now = await read();
  for (final x in done) {
    final i = now.indexWhere((y) => y['rid'] == x['rid']);
    if (i >= 0 && !sent.contains('${x['rid']}')) now[i] = x;
  }
  now.removeWhere((y) => sent.contains('${y['rid']}'));
  await api.keep.write(key, now.isEmpty ? null : jsonEncode(now));
  return sent.length;
}
