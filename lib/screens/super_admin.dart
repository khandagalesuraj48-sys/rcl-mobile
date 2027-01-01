/* SUPER ADMIN – THE WHOLE SYSTEM (3.17.0): the Portal's own console (the Portal page's "Super Admin", api/admin) in the app's own
 * screens, for the Super Admin only – the same actions, the same checks (the Portal's server does them all), the same words:
 *   – Users & Access: one site at a time – every user with, for every module, No access / User / Admin; a user added (with a
 *     one-time password – at his first sign-in he sets his own), switched off, given a new one-time password; his pages in
 *     Mechanical (Edit / View / No access, kept in Mechanical) and in the Store;
 *   – Sites: name, company, Active / Closed; New site (the checklist the system works through, again and again until Ready – the
 *     SQL copied, the Supabase links); Diesel places (name and tank size); a Closed site deleted with its code typed again (its
 *     data stays in its own database);
 *   – Companies (name, GSTIN, PAN, address, logo) – one no site belongs to can be deleted;
 *   – Modules (name, link, Live / Off) – one that is Off can be deleted with its key typed again (not Mechanical);
 *   – Activity: sign-ins, users, access, sites, companies, modules – the last 200.
 * His own password: My settings → Change password (the same Portal action as the Portal's "My account"). */
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as mt show Text;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/ds.dart';      // (3.213.0) the ERP's sizes for a new screen
import '../core/site_show.dart';      // (3.189.0) a site's short name (VTR) where its code (S1) was shown
import '../ui/fields.dart';
import '../ui/goo_toast.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../ui/ask_bot.dart';
import '../ui/skeleton.dart';
import '../ui/royal.dart';

Future<void> openSuperAdmin(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SuperAdminScreen()));

/// The Marathi line for the Portal's answers people meet most (the Portal page's MR).
const kPortalMr = {
  'nostep': 'यासाठी Portal च्या Supabase मध्ये sql/portal_step2_start.sql एकदा चालवावा लागेल.',
  'wrong': 'Email किंवा password चुकीचा आहे.',
  'locked': 'खूप चुकीचे प्रयत्न झाले – 15 मिनिटांनी पुन्हा प्रयत्न करा.',
  'busy': 'खूप जण एकदम sign in करत आहेत – एक मिनिट थांबा.',
  'policy': 'Password किमान 8 अक्षरांचा, अक्षरे आणि अंक दोन्ही असलेला हवा.',
  'oldpw': 'सध्याचा password चुकीचा आहे.',
  'recovery': 'Email किंवा recovery code चुकीचा आहे.',
  'session': 'तुमचा login संपला आहे – पुन्हा sign in करा.',
};

/// The Portal's msgOf: its words, and the Marathi line when it has one.
String portalMsg(Object e) {
  if (e is! ApiError) return errText(e);
  final mr = kPortalMr[e.code == 'signin' ? 'session' : e.code];
  return '${e.message}${mr != null ? ' · $mr' : ''}';
}

const kRoleWord = {'': 'No access', 'user': 'User', 'admin': 'Admin'};
/// (3.55.0, the Store's step 2) as the Portal's note under the Store's pages – (3.62.0, the Store's step 5) and "Approves purchase orders"
const kStoreExtraNote = 'Verifies …: an entry of that work goes first to one of them (never his own) – verified, it goes to its approval (Workflow shows who does each step of the site). Approves requirements: Level 1 approves first, then Level 2 … (any one person of a level; nobody his own; he sees the Requirements to approve them). Store Purchase: makes the purchase orders of every site. Approves purchase orders: a PO of this site is taken in (GRN) only after one of them approves it (never his own) – his name goes on the PO as "Approved By"; nobody given – a PO is approved when made. Approves GRN / issues & returns: one of them approves each (after its verification); then it goes to Head Office when the site\'s Workflow says so.';
const kPageWord = {'Admin': 'Admin', 'Edit': 'Edit', 'View': 'View', 'None': 'No access', 'L1': 'Level 1', 'L2': 'Level 2', 'L3': 'Level 3', 'L4': 'Level 4', 'L5': 'Level 5', 'Yes': 'Yes'};

/// The Portal's fail(): his sign-in ended – the sign-in screen, with the Marathi line; else false.
bool portalSignInEnded(BuildContext context, Object e) {
  if (e is! ApiError || !(e.needsSignIn || e.status == 401 || e.code == 'session')) return false;
  final s = SessionScope.read(context);
  // (a message still on the screen would be drawn on both the app and the sign-in while one turns into the other)
  ScaffoldMessenger.maybeOf(context)
    ?..clearSnackBars()
    ..removeCurrentSnackBar(); // at once – not with its closing animation
  gooClear(); // (3.83.0) the app's messages are a gooey drop at the top now
  Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  s.signOut(kPortalMr['session']!);
  return true;
}

/// What the console works on (the Portal's overview), loaded again after every save.
class SaData {
  SaData(Map<String, dynamic> d)
      : users = _l(d['users']),
        sites = _l(d['sites']),
        modules = _l(d['modules']),
        companies = _l(d['companies']),
        access = _l(d['access']),
        storePages = _l(d['storePages']),
        hrPages = _l(d['hrPages']);      // (3.144.0) HR's pages for an HR User (a Portal before 19-11-2026: none)
  static List<Map<String, dynamic>> _l(Object? v) => [for (final x in (v is List ? v : const [])) if (x is Map) x.cast<String, dynamic>()];
  final List<Map<String, dynamic>> users, sites, modules, companies, access, storePages, hrPages;

  String roleOf(String email, String site, String module) =>
      '${access.firstWhere((a) => a['email'] == email && a['site'] == site && a['module'] == module, orElse: () => const {})['role'] ?? ''}';
  Map<String, dynamic>? accessOf(String email, String site, String module) => access.where((a) => a['email'] == email && a['site'] == site && a['module'] == module).firstOrNull;
  Map<String, dynamic>? user(String email) => users.where((u) => u['email'] == email).firstOrNull;
  String siteName(String code) => '${sites.where((s) => s['code'] == code).firstOrNull?['name'] ?? code}';
  String companyName(Object? id) => '${companies.where((c) => c['id'] == id).firstOrNull?['name'] ?? ''}';
}

class SuperAdminScreen extends StatefulWidget {
  const SuperAdminScreen({super.key});
  @override
  State<SuperAdminScreen> createState() => SuperAdminState();
}

class SuperAdminState extends State<SuperAdminScreen> {
  SaData? d;
  String err = '', site = '', mod = '';
  bool started = false;
  List<Map<String, dynamic>>? audit;
  String auditErr = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Api get api => SessionScope.read(context).api;

  Future<void> load() async {
    try {
      final r = await api.admin({'action': 'overview'});
      if (!mounted) return;
      setState(() {
        d = SaData(r);
        err = '';
        site = d!.sites.any((s) => s['code'] == site) ? site : '${d!.sites.firstOrNull?['code'] ?? ''}';
        mod = d!.modules.any((m) => m['key'] == mod) ? mod : '';
      });
    } catch (e) {
      if (!mounted || portalSignInEnded(context, e)) return;
      setState(() => err = portalMsg(e));
    }
  }

  /* (3.167.0, the Portal's step 15) THE WHATSAPP ASSISTANT – the web console's "WhatsApp": who is verified on WhatsApp now (the number
   * hidden but its ends), since, until, the last message – "End" makes that person verify again. His own WhatsApp: Me → Connect
   * WhatsApp. */
  Map<String, dynamic>? wa;
  String waErr = '';
  Future<void> loadWa() async {
    setState(() {
      wa = null;
      waErr = '';
    });
    try {
      final r = await api.admin({'action': 'waSessions'});
      if (mounted) setState(() => wa = r);
    } catch (e) {
      if (mounted && !portalSignInEnded(context, e)) setState(() => waErr = portalMsg(e));
    }
  }

  bool auditBusy = false;
  Future<void> loadAudit() async {
    if (auditBusy) return;
    auditBusy = true;
    setState(() {
      audit = null;
      auditErr = '';
    });
    try {
      final r = await api.admin({'action': 'audit'});
      if (mounted) setState(() => audit = SaData._l(r['rows']));
    } catch (e) {
      if (mounted && !portalSignInEnded(context, e)) setState(() => auditErr = portalMsg(e));
    } finally {
      auditBusy = false;
    }
  }

  void say(String t, {bool bad = false}) {
    if (mounted) toast(context, t, bad: bad);
  }

  /// An error in the Portal's words (its sign-in ended: the sign-in screen).
  void failed(Object e) {
    if (mounted && !portalSignInEnded(context, e)) say(portalMsg(e), bad: true);
  }

  /// A save: the Portal's answer, then the overview again; an error in the Portal's words.
  Future<bool> run(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      failed(e);
      await load();
      return false;
    }
    await load();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(flexibleSpace: const BarGround(), 
          title: const TwoLang('Super Admin', 'सुपर ॲडमिन', size: 20, weight: FontWeight.w600),
          actions: withAsk([IconButton(key: const Key('sa-reload'), tooltip: tr('Refresh'), onPressed: load, icon: const Icon(Icons.refresh_rounded))]),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            onTap: (i) {
              if (i == 5 && audit == null) loadAudit();
              if (i == 6 && wa == null) loadWa();
            },
            tabs: [
              Tab(key: const Key('sa-t-users'), text: tr('Users & Access')),
              Tab(key: const Key('sa-t-sites'), text: tr('Sites')),
              Tab(key: const Key('sa-t-wf'), text: tr('Workflow')), // (3.71.0)
              Tab(key: const Key('sa-t-companies'), text: tr('Companies')),
              Tab(key: const Key('sa-t-modules'), text: tr('Modules')),
              Tab(key: const Key('sa-t-audit'), text: tr('Activity')),
              Tab(key: const Key('sa-t-wa'), text: tr('WhatsApp')), // (3.167.0)
            ],
          ),
        ),
        body: d == null
            ? (err.isEmpty ? ListView(padding: const EdgeInsets.all(16), children: [Skeleton.list(rows: 5)]) : ListView(padding: const EdgeInsets.all(16), children: [InfoLine(err, bad: true)]))
            : TabBarView(children: [_users(), _sites(), _workflow(), _companies(), _modules(), _audit(), _wa()]),
      ),
    );
  }

  Widget _note(String t) => Padding(padding: const EdgeInsets.fromLTRB(2, 0, 2, 10), child: Text(t, style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35)));

  Widget _card({required Widget child, VoidCallback? onTap, Key? key, Color color = C.card}) => Padding(
        key: key,
        padding: const EdgeInsets.only(bottom: 10),
        child: Press(onTap: onTap, color: color, padding: const EdgeInsets.fromLTRB(14, 12, 12, 12), child: child),
      );

  Widget _chip(String t, Color c, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: fillOf(bg), borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c)),
      );

  Widget _role(String r) => switch (r) {
        'admin' => _chip('Admin', C.purple, C.purpleSoft),
        'user' => _chip('User', C.greenDark, C.greenSoft),
        _ => _chip('No access', C.faint, C.slateSoft),
      };

  /* ---------------- Users & Access ---------------- */
  List<Map<String, dynamic>> get _mods => [for (final m in d!.modules) if (mod.isEmpty || m['key'] == mod) m];

  Widget _users() {
    final x = d!, people = x.users.where((u) => u['super'] != true).toList();
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(key: const Key('sa-users'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        _note('Pick a site: for every user, which module he may open there – Admin, User or No access. Access is separate on every site. Switched off = cannot sign in.'),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              key: ValueKey('sa-site|$site'),
              initialValue: x.sites.any((s) => s['code'] == site) ? site : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Site')),
              hint: const Text('– no site yet –'),
              items: [for (final s in x.sites) DropdownMenuItem(value: '${s['code']}', child: mt.Text('${s['name']} (${siteShow(s['code'])})${s['status'] == 'closed' ? ' – closed' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => site = v ?? ''),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              key: ValueKey('sa-mod|$mod'),
              initialValue: mod,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Module')),
              items: [
                DropdownMenuItem(value: '', child: Text('All modules')),
                for (final m in x.modules) DropdownMenuItem(value: '${m['key']}', child: mt.Text('${m['name']}${m['status'] != 'live' ? ' – off' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => mod = v ?? ''),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text('${people.length} users · ${people.where((u) => u['active'] == true).length} active', style: const TextStyle(fontSize: 14, color: C.muted, fontWeight: FontWeight.w600))),
          FilledButton(
            key: const Key('sa-u-new'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => _user(null),
            child: const Text('+ Add user'),
          ),
        ]),
        const SizedBox(height: 10),
        for (final u in people)
          _card(
            key: Key('sa-u-${u['email']}'),
            color: u['active'] == true ? C.card : C.slateSoft,
            onTap: () => _user(u),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: mt.Text('${u['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                if (u['active'] != true) _chip('Switched off', C.red, C.redSoft),
              ]),
              mt.Text('${u['email']}${u['mustChange'] == true ? ' · must set password' : ''}${u['noPassword'] == true ? ' · no password yet' : ''}',
                  style: const TextStyle(fontSize: 13, color: C.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final m in _mods)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    mt.Text('${m['name']}: ', style: const TextStyle(fontSize: 13, color: C.muted)),
                    _role(x.roleOf('${u['email']}', site, '${m['key']}')),
                  ]),
              ]),
            ]),
          ),
        _note('A new user gets a one-time password: at his first sign-in he sets his own. A new one-time password ends his sign-ins.'),
      ]),
    );
  }

  Future<void> _user(Map<String, dynamic>? u) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaUserScreen(console: this, user: u, site: site, mods: _mods)));
  }

  /* ---------------- Sites ---------------- */
  Widget _sites() {
    final x = d!;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(key: const Key('sa-sites'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        _note('Every site of every module. Closed = switched off: nobody can open it. A closed site can be deleted – its data stays in its own database.'),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            key: const Key('sa-st-new'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => _newSite(),
            child: const Text('+ New site'),
          ),
        ),
        const SizedBox(height: 12),
        if (x.sites.isEmpty) _note('No site yet.'),
        for (final s in x.sites)
          _card(
            key: Key('sa-st-${s['code']}'),
            color: s['status'] == 'closed' ? C.slateSoft : C.card,
            onTap: () => _site(s),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: C.greenSoft, borderRadius: BorderRadius.circular(14)),
                child: mt.Text(siteShow(s['code']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, color: C.greenDark)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mt.Text('${s['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  mt.Text(x.companyName(s['company_id']).isEmpty ? '–' : x.companyName(s['company_id']), style: const TextStyle(fontSize: 13, color: C.muted)),
                ]),
              ),
              s['status'] == 'closed' ? _chip('Closed', C.red, C.redSoft) : _chip('Active', C.greenDark, C.greenSoft),
            ]),
          ),
      ]),
    );
  }

  Future<void> _site(Map<String, dynamic> s) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaSiteScreen(console: this, site: s)));

  Future<void> _newSite({Map<String, dynamic>? site}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaNewSiteScreen(console: this, site: site)));

  /* ---------------- (3.71.0, the web's 29-10-2026 – "pratek kamamadhe … verification … approval … head office … super admin swatache
   * portel madhun krel"; "konte jail konte nahi jail te super admin tharau shakel") WORKFLOW – a site's Store: for each work who verifies
   * it and who approves it (given per person: Users & Access → the person → Pages in the Store), and whether, once approved, it goes to
   * Head Office (here, Yes / No – the Portal's step 6). Saved – the Store of that site is told at once (rulesSave). ---------------- */
  String wfSite = '';
  Map<String, bool>? wfEdit; // the Head Office choices being changed (null: as saved)
  bool wfBusy = false;
  static const _wfWorks = <(String, String, String, String, String, String)>[
    ('req', 'Material Requirements', 'vreq', '', 'HO Purchase makes its purchase order', 'the site buys it itself (its Store Admin makes the PO)'),
    ('po', 'Purchase Orders', 'vpo', 'poapprove', '', ''),
    ('grn', 'Inward (GRN) – the supplier\'s bill', 'vgrn', 'agrn', 'HO Purchase sees each bill (checked with its PO) and checks it', 'it stays at the site'),
    ('iss', 'Issue & Return', 'viss', 'aiss', 'HO Purchase sees them and checks them', 'they stay at the site'),
  ];

  Widget _workflow() {
    final x = d!;
    if (!x.sites.any((s) => s['code'] == wfSite)) wfSite = x.sites.any((s) => s['code'] == site) ? site : '${x.sites.firstOrNull?['code'] ?? ''}';
    final st = x.sites.where((s) => s['code'] == wfSite).firstOrNull ?? const <String, dynamic>{}, step6 = st['step6'] == true;
    final saved = st['ho'] is Map ? st['ho'] as Map : const {'req': true, 'grn': false, 'iss': false}, ho = wfEdit ?? {for (final k in ['req', 'grn', 'iss']) k: saved[k] == true};
    bool on(String e) => x.user(e)?['active'] != false;
    String nm(String e) => '${x.user(e)?['name'] ?? e}';
    final acc = [for (final a in x.access) if (a['module'] == 'store' && a['site'] == wfSite && on('${a['email']}')) a];
    List<String> who(String k) => [for (final a in acc) if (a['pages'] is Map && (a['pages'] as Map)[k] == 'Yes') nm('${a['email']}')];
    final lv = [for (var n = 1; n <= 5; n++) (n, [for (final a in acc) if (a['pages'] is Map && (a['pages'] as Map)['approve'] == 'L$n') nm('${a['email']}')])].where((l) => l.$2.isNotEmpty).toList();
    Future<void> save() async {
      setState(() => wfBusy = true);
      Map<String, dynamic> r = const {};
      final ok = await run(() async => r = await api.admin({'action': 'rulesSave', 'site': wfSite, 'ho': ho}));
      if (!mounted) return;
      setState(() {
        wfBusy = false;
        if (ok) wfEdit = null;
      });
      if (ok) say('${r['warn'] ?? ''}'.isNotEmpty ? '${r['warn']}' : 'Saved – the Store of $wfSite is told.', bad: '${r['warn'] ?? ''}'.isNotEmpty);
    }

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(key: const Key('sa-wf'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        _note('For each work of a site: who verifies it, who approves it, and whether – once approved – it goes to Head Office. The one who makes an entry never verifies or approves it himself. Nobody given for a step = that step is passed (as before).'),
        PickField(key: const Key('sa-wf-site'), label: 'Site', value: wfSite, items: [for (final s in x.sites) '${s['code']}'], labels: {for (final s in x.sites) '${s['code']}': '${s['name']} (${s['code']})'}, onChanged: (v) => setState(() {
              wfSite = v;
              wfEdit = null;
            })),
        const SizedBox(height: 10),
        if (!x.modules.any((m) => m['key'] == 'store')) _note('No Store module yet (Modules).')
        else ...[
          for (final w in _wfWorks)
            _card(
              key: Key('sa-wf-${w.$1}'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                mt.Text(tr(w.$2), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                mt.Text('${tr('Verifies')}: ${who(w.$3).isEmpty ? tr('nobody – no verification') : who(w.$3).join(', ')}', style: const TextStyle(fontSize: 14)),
                mt.Text('${tr('Approves')}: ${w.$1 == 'req' ? (lv.isEmpty ? tr('nobody – approved when made') : lv.map((l) => 'Level ${l.$1}: ${l.$2.join(', ')}').join(' · ')) : who(w.$4).isEmpty ? tr(w.$1 == 'po' ? 'nobody – approved when made' : 'nobody – no approval') : who(w.$4).join(', ')}', style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 6),
                if (w.$1 == 'po')
                  Text('Once approved → Head Office: made by HO Purchase (a site that buys itself: by its Store Admin)', style: const TextStyle(fontSize: 13, color: C.muted))
                else ...[
                  Text('Once approved → Head Office', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  SegmentedButton<bool>(
                    key: Key('sa-wf-ho-${w.$1}'),
                    showSelectedIcon: false,
                    segments: [ButtonSegment(value: true, label: Text('Yes')), ButtonSegment(value: false, label: Text('No'))],
                    selected: {ho[w.$1] == true},
                    onSelectionChanged: step6 ? (v) => setState(() => wfEdit = {...ho, w.$1: v.first}) : null,
                  ),
                  const SizedBox(height: 2),
                  mt.Text(tr(ho[w.$1] == true ? w.$5 : w.$6), style: const TextStyle(fontSize: 13, color: C.muted)),
                ],
              ]),
            ),
          _note('Who verifies and approves: Users & Access → the person → Pages in the Store ("Verifies …", "Approves …"). The verification of POs, GRNs and issues needs the Store\'s database step 9 at the site (sql/store_step9_workflow.sql – run in that site\'s Supabase).'),
          if (step6)
            FilledButton(key: const Key('sa-wf-save'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: wfBusy ? null : save, child: Text(wfBusy ? 'Saving…' : 'Save – Head Office'))
          else
            InfoLine('The Head Office choices need the Portal\'s database step 6 first: run sql/portal_step6_rules.sql once in the Portal\'s Supabase → SQL Editor.', bad: true),
        ],
      ]),
    );
  }

  /* ---------------- Companies ---------------- */
  Widget _companies() {
    final x = d!;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(key: const Key('sa-companies'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        _note('The companies a site belongs to.'),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('sa-co-new'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => _company(null),
            icon: const Icon(Icons.add_business_rounded),
            label: const Text('Add a company'),
          ),
        ),
        const SizedBox(height: 12),
        if (x.companies.isEmpty) _note('No company yet – add Rachana and Sketchline below.'),
        for (final c in x.companies)
          Builder(builder: (_) {
            final used = [for (final s in x.sites) if (s['company_id'] == c['id']) '${s['code']}'];
            return _card(
              key: Key('sa-co-${c['id']}'),
              onTap: () => _company(c),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                mt.Text('${c['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                InfoRow('GSTIN', '${c['gstin'] ?? ''}'),
                InfoRow('PAN', '${c['pan'] ?? ''}'),
                InfoRow('Address', '${c['address'] ?? ''}'),
                InfoRow('Logo', '${c['logo'] ?? ''}'.isNotEmpty ? 'Yes' : ''),
                InfoRow('Sites', used.map(siteShow).join(', ')),
              ]),
            );
          }),
      ]),
    );
  }

  Future<void> _company(Map<String, dynamic>? c) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaCompanyScreen(console: this, company: c)));

  /* ---------------- Modules ---------------- */
  Widget _modules() {
    final x = d!;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(key: const Key('sa-modules'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        _note('A module shows on the dashboard only when it is Live and has its link. A module that is Off can be deleted (not Mechanical).'),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            key: const Key('sa-m-new'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => _module(null),
            child: const Text('+ Add module'),
          ),
        ),
        const SizedBox(height: 12),
        for (final m in x.modules)
          _card(
            key: Key('sa-m-${m['key']}'),
            onTap: () => _module(m),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mt.Text('${m['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  mt.Text('${m['key']} · ${'${m['url'] ?? ''}'.isEmpty ? 'no link' : m['url']}', style: const TextStyle(fontSize: 13, color: C.muted)),
                ]),
              ),
              m['status'] == 'live' ? _chip('Live', C.greenDark, C.greenSoft) : _chip('Off', C.red, C.redSoft),
            ]),
          ),
      ]),
    );
  }

  Future<void> _module(Map<String, dynamic>? m) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaModuleScreen(console: this, module: m)));

  /* ---------------- (3.167.0) WhatsApp ---------------- */
  Widget _wa() {
    final r = wa, rows = SaData._l(r?['rows']);
    return RefreshIndicator(
      onRefresh: loadWa,
      child: ListView(key: const Key('sa-wa'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        _note('People ask about the ERP on WhatsApp after they verify their number (10 days; you: 1 day). Personal, KYC and bank details are never given there. Your own WhatsApp: Me → Connect WhatsApp.'),
        if (waErr.isNotEmpty) InfoLine(waErr, bad: true),
        if (r == null && waErr.isEmpty)
          Builder(builder: (_) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && wa == null && waErr.isEmpty) loadWa();
            });
            return Padding(padding: const EdgeInsets.all(16), child: Skeleton.list(rows: 4));
          }),
        if (r != null) _note(r['nostep'] == true ? 'Run sql/portal_step15_whatsapp_assistant.sql once in the Portal\'s Supabase first.' : '${r['on'] == true ? 'Switched on (Vercel WA_ASSISTANT).' : 'Switched off – set WA_ASSISTANT=on in Vercel (Portal) to start.'} ${rows.length} verified now.'),
        if (r != null && rows.isEmpty) _note('Nobody is verified on WhatsApp now.'),
        for (final x in rows)
          _card(
            key: Key('sa-wa-${x['id']}'),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mt.Text('${x['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  mt.Text('${x['email']} · ${x['mobile']}', style: const TextStyle(fontSize: 13, color: C.muted)),
                  mt.Text('${tr('Until')} ${whenText('${x['until'] ?? ''}')}${'${x['seen'] ?? ''}'.isNotEmpty ? ' · ${tr('last message')} ${whenText('${x['seen']}')}' : ''}', style: const TextStyle(fontSize: 13, color: C.muted)),
                ]),
              ),
              TextButton(
                key: Key('sa-wa-end-${x['id']}'),
                onPressed: () async {
                  try {
                    await api.admin({'action': 'waEnd', 'id': x['id']});
                    say(tr('Ended – that person verifies again.'));
                  } catch (e) {
                    failed(e);
                  }
                  await loadWa();
                },
                child: const Text('End'),
              ),
            ]),
          ),
      ]),
    );
  }

  /* ---------------- Activity ---------------- */
  Widget _audit() {
    final rows = audit;
    return RefreshIndicator(
      onRefresh: loadAudit,
      child: ListView(key: const Key('sa-audit'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
        _note('Sign-ins, users, access, sites, companies, modules – the last 200.'),
        if (auditErr.isNotEmpty) InfoLine(auditErr, bad: true),
        if (rows == null && auditErr.isEmpty)
          Builder(builder: (_) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && audit == null && auditErr.isEmpty) loadAudit();
            });
            return Padding(padding: const EdgeInsets.all(16), child: Skeleton.list(rows: 4));
          }),
        if (rows != null && rows.isEmpty) _note('Nothing yet.'),
        for (final x in rows ?? const <Map<String, dynamic>>[])
          _card(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: mt.Text('${x['action']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                mt.Text(whenText('${x['at'] ?? ''}'), style: const TextStyle(fontSize: 13, color: C.muted)),
              ]),
              mt.Text('${x['actor']}${'${x['target'] ?? ''}'.isNotEmpty ? ' → ${x['target']}' : ''}', style: const TextStyle(fontSize: 14, color: C.ink)),
              if (x['detail'] != null) mt.Text(jsonEncode(x['detail']), style: const TextStyle(fontSize: 13, color: C.muted)),
            ]),
          ),
      ]),
    );
  }
}

/* ======================================== one user ======================================== */
class SaUserScreen extends StatefulWidget {
  const SaUserScreen({super.key, required this.console, required this.user, required this.site, required this.mods});
  final SuperAdminState console;
  final Map<String, dynamic>? user;
  final String site;
  final List<Map<String, dynamic>> mods;
  @override
  State<SaUserScreen> createState() => _SaUserScreenState();
}

class _SaUserScreenState extends State<SaUserScreen> {
  final email = TextEditingController(), name = TextEditingController(), pw = TextEditingController();
  bool active = true, busy = false;
  final roles = <String, String>{};
  bool get isNew => widget.user == null;
  SaData get d => widget.console.d!;
  String get mail => isNew ? email.text.trim().toLowerCase() : '${widget.user!['email']}';

  @override
  void initState() {
    super.initState();
    active = widget.user?['active'] != false;
    for (final m in widget.mods) {
      roles['${m['key']}'] = isNew ? '' : d.roleOf(mail, widget.site, '${m['key']}');
    }
  }

  Future<void> _save() async {
    final c = widget.console, api = c.api, site = widget.site, e = mail;
    setState(() => busy = true);
    final cur = d.user(e) ?? const {};
    var warn = '';
    final ok = await c.run(() async {
      await api.admin({'action': 'userSave', 'isNew': isNew, 'email': e, 'name': isNew ? name.text : cur['name'], 'active': active, 'newPassword': pw.text});
      for (final m in widget.mods) {
        final k = '${m['key']}', was = d.roleOf(e, site, k);
        if (site.isNotEmpty && roles[k] != was) {
          final r = await api.admin({'action': 'accessSet', 'email': e, 'site': site, 'module': k, 'role': roles[k]});
          if ('${r['warn'] ?? ''}'.isNotEmpty) warn = '${r['warn']}'; // (3.55.0) the Store not told who approves – said
        }
      }
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    c.say(warn.isNotEmpty ? warn : '${isNew ? 'User added: ' : 'Saved: '}$e${pw.text.isNotEmpty ? ' – tell him the one-time password.' : ''}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user, site = widget.site;
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text(isNew ? tr('+ Add user') : '${u!['name']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: FilledButton(key: const Key('sa-u-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : (isNew ? 'Add' : 'Save'))),
        ),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        if (isNew) ...[
          TextField(key: const Key('sa-u-email'), controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: tr('Email'), hintText: 'email')),
          const SizedBox(height: 10),
          TextField(key: const Key('sa-u-name'), controller: name, decoration: InputDecoration(labelText: tr('Name'), hintText: 'name')),
        ] else ...[
          mt.Text('${u!['email']}', style: const TextStyle(fontSize: 16, color: C.muted)),
          if (u['mustChange'] == true || u['noPassword'] == true)
            Text(u['noPassword'] == true ? 'No password yet' : 'Must set password', style: const TextStyle(fontSize: 14, color: C.amber, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 6),
        SwitchListTile(
          key: const Key('sa-u-active'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Active'),
          subtitle: const Text('Switched off = cannot sign in.'),
          value: active,
          onChanged: (v) => setState(() => active = v),
        ),
        TextField(
          key: const Key('sa-u-pw'),
          controller: pw,
          autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(labelText: tr('One-time password'), hintText: isNew ? 'one-time password' : 'new one-time password'),
        ),
        FormHead('Access on ${d.siteName(site)} ($site)', sub: 'Access is separate on every site.'),
        if (site.isEmpty) const Text('– no site yet –', style: TextStyle(color: C.muted)),
        for (final m in widget.mods) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: mt.Text('${m['name']}${m['status'] != 'live' ? ' – off' : ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          SegmentedButton<String>(
            key: Key('sa-role-${m['key']}'),
            showSelectedIcon: false,
            segments: [for (final r in const ['', 'user', 'admin']) ButtonSegment(value: r, label: Text(kRoleWord[r]!))],
            selected: {roles['${m['key']}'] ?? ''},
            onSelectionChanged: site.isEmpty ? null : (v) => setState(() => roles['${m['key']}'] = v.first),
          ),
          // his pages – once he has the module on this site (as the Portal page: after the access is saved)
          if (!isNew && (m['key'] == 'mechanical' || m['key'] == 'store' || (m['key'] == 'hr' && d.hrPages.isNotEmpty)) && d.roleOf(mail, site, '${m['key']}').isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: Key('sa-pages-${m['key']}'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => m['key'] == 'mechanical'
                        ? SaMechPagesScreen(console: widget.console, site: site, email: mail)
                        : m['key'] == 'hr'
                            ? SaHrPagesScreen(console: widget.console, site: site, email: mail)
                            : SaStorePagesScreen(console: widget.console, site: site, email: mail))),
                icon: const Icon(Icons.tune_outlined),
                label: const Text('Pages'),
              ),
            ),
        ],
        const SizedBox(height: 12),
        const Text('A new user gets a one-time password: at his first sign-in he sets his own. A new one-time password ends his sign-ins.', style: TextStyle(fontSize: 13, color: C.muted)),
      ]),
    );
  }
}

/* ======================================== his pages ======================================== */
class SaMechPagesScreen extends StatefulWidget {
  const SaMechPagesScreen({super.key, required this.console, required this.site, required this.email});
  final SuperAdminState console;
  final String site, email;
  @override
  State<SaMechPagesScreen> createState() => _SaMechPagesScreenState();
}

class _SaMechPagesScreenState extends State<SaMechPagesScreen> {
  List<Map<String, dynamic>>? pages;
  Map<String, dynamic>? mu;
  final perms = <String, String>{};
  String err = '';
  bool busy = false, started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final r = await widget.console.api.admin({'action': 'mechPages', 'site': widget.site});
      if (!mounted) return;
      setState(() {
        pages = SaData._l(r['pages']);
        mu = SaData._l(r['users']).where((x) => x['email'] == widget.email).firstOrNull;
        final p = mu?['perms'] is Map ? (mu!['perms'] as Map) : const {};
        for (final x in pages!) {
          perms['${x['key']}'] = jsTruthy(p[x['key']]) ? '${p[x['key']]}' : 'None';
        }
      });
    } catch (e) {
      if (mounted && !portalSignInEnded(context, e)) setState(() => err = portalMsg(e));
    }
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      final r = await widget.console.api.admin({'action': 'mechPagesSave', 'site': widget.site, 'email': widget.email, 'perms': perms});
      if (!mounted) return;
      widget.console.say(jsTruthy(r['changes']) ? 'Pages saved in Mechanical.' : 'Saved – nothing had changed.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        widget.console.failed(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, u = d.user(widget.email) ?? {'name': widget.email}, admin = d.roleOf(widget.email, widget.site, 'mechanical') == 'admin';
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text('${tr('Pages in Mechanical')} – ${u['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
      bottomNavigationBar: pages == null || admin
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('sa-pg-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save pages')))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        Text('${d.siteName(widget.site)} (${siteShow(widget.site)}) · Admin = Edit + entries of an earlier day (a page with a date) · Edit = add / change / delete · View = see and print · No access = page hidden', style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: 10),
        if (admin)
          const Text('Admin has Edit on every page. To give single pages, make him User above and save, then open Pages again.', style: TextStyle(fontSize: 14, height: 1.4))
        else if (err.isNotEmpty)
          InfoLine(err, bad: true)
        else if (pages == null)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('Loading the pages from Mechanical…', style: TextStyle(color: C.muted))))
        else ...[
          if (mu == null) const Text('He has not opened Mechanical on this site yet – the pages saved here are ready for his first sign-in.', style: TextStyle(fontSize: 14, color: C.amber)),
          for (final p in pages!)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                mt.Text('${p['label']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                SegmentedButton<String>(
                  key: Key('sa-pg-${p['key']}'),
                  showSelectedIcon: false,
                  // (3.64.0, Mechanical update-189) a page with a date (dateAdmin) offers Admin too: Edit, and its entries of an earlier day
                  segments: [for (final o in p['dateAdmin'] == true ? const ['Admin', 'Edit', 'View', 'None'] : const ['Edit', 'View', 'None']) ButtonSegment(value: o, label: Text(kPageWord[o]!))],
                  selected: {perms['${p['key']}'] ?? 'None'},
                  onSelectionChanged: (v) => setState(() => perms['${p['key']}'] = v.first),
                ),
              ]),
            ),
        ],
      ]),
    );
  }
}

bool jsTruthy(Object? v) => !(v == null || v == false || v == '' || v == 0);

class SaStorePagesScreen extends StatefulWidget {
  const SaStorePagesScreen({super.key, required this.console, required this.site, required this.email});
  final SuperAdminState console;
  final String site, email;
  @override
  State<SaStorePagesScreen> createState() => _SaStorePagesScreenState();
}

class _SaStorePagesScreenState extends State<SaStorePagesScreen> {
  final pages = <String, String>{};
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final d = widget.console.d!, a = d.accessOf(widget.email, widget.site, 'store'), cur = a?['pages'] is Map ? a!['pages'] as Map : const {};
    for (final p in d.storePages) {
      final opts = [for (final o in (p['opts'] as List? ?? const [])) '$o'];
      pages['${p['key']}'] = '${cur[p['key']] ?? (opts.isEmpty ? 'None' : opts.first)}';
    }
  }

  Future<void> _save() async {
    setState(() => busy = true);
    // (3.55.0, the Store's step 2) a Store Admin: only the pages given to an Admin too (who approves, Store Purchase)
    final admin = widget.console.d!.roleOf(widget.email, widget.site, 'store') == 'admin';
    final send = admin ? {for (final p in widget.console.d!.storePages) if (p['admin'] == true) '${p['key']}': pages['${p['key']}']} : pages;
    Map<String, dynamic> r = const {};
    final ok = await widget.console.run(() async => r = await widget.console.api.admin({'action': 'storePagesSave', 'site': widget.site, 'email': widget.email, 'pages': send}));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    widget.console.say('${r['warn'] ?? ''}'.isNotEmpty ? '${r['warn']}' : 'Store pages saved.');
    Navigator.pop(context);
  }

  /// (3.55.0) one page's choice: a row of buttons; more than three choices (who approves: No access, Level 1 … 5) a pick-list
  Widget _page(Map p) {
    final opts = [for (final o in (p['opts'] as List? ?? const [])) '$o'], k = '${p['key']}';
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        mt.Text(tr('${p['label']}'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        if (opts.length > 3)
          PickField(key: Key('sa-spg-$k'), label: '${p['label']}', value: pages[k] ?? opts.first, items: opts, labels: {for (final o in opts) o: kPageWord[o] ?? o}, onChanged: (v) => setState(() => pages[k] = v))
        else
          SegmentedButton<String>(
            key: Key('sa-spg-$k'),
            showSelectedIcon: false,
            segments: [for (final o in opts) ButtonSegment(value: o, label: Text(kPageWord[o] ?? o))],
            selected: {pages[k] ?? ''},
            onSelectionChanged: (v) => setState(() => pages[k] = v.first),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, u = d.user(widget.email) ?? {'name': widget.email}, admin = d.roleOf(widget.email, widget.site, 'store') == 'admin';
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text('${tr('Pages in the Store')} – ${u['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
      bottomNavigationBar: admin && !d.storePages.any((p) => p['admin'] == true)
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('sa-spg-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save pages')))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        Text('${d.siteName(widget.site)} (${siteShow(widget.site)}) · Item Master: Edit = add items · View = see and export · No access = page hidden', style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: 10),
        if (admin) ...[
          const Text('Store Admin has every page (and changes, deletes, imports items). To give single pages, make him User above and save, then open Pages again.', style: TextStyle(fontSize: 14, height: 1.4)),
          // (3.55.0, the Store's step 2) what an Admin too gets only when given: who approves the requirements, Store Purchase
          if (d.storePages.any((p) => p['admin'] == true)) ...[
            const SizedBox(height: 8),
            const Text(kStoreExtraNote, style: TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
            for (final p in d.storePages) if (p['admin'] == true) _page(p),
            const SizedBox(height: 12),
            const Text('He gets these at his next opening of the Store.', style: TextStyle(fontSize: 13, color: C.muted)),
          ],
        ] else ...[
          if (d.storePages.any((p) => p['admin'] == true)) const Text(kStoreExtraNote, style: TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
          for (final p in d.storePages) _page(p),
          const SizedBox(height: 12),
          const Text('He gets these at his next opening of the Store.', style: TextStyle(fontSize: 13, color: C.muted)),
        ],
      ]),
    );
  }
}

/* (3.144.0, the Portal of 19-11-2026 – asked: "site hr admin nasel ok to user asel ani tyala pages wise access deta yawa") AN HR USER'S
 * PAGES OF HR on one site: Edit / View / No access each, as the Portal's web page (hrPagesSave). An HR Admin has every page. */
class SaHrPagesScreen extends StatefulWidget {
  const SaHrPagesScreen({super.key, required this.console, required this.site, required this.email});
  final SuperAdminState console;
  final String site, email;
  @override
  State<SaHrPagesScreen> createState() => _SaHrPagesScreenState();
}

class _SaHrPagesScreenState extends State<SaHrPagesScreen> {
  final pages = <String, String>{};
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final d = widget.console.d!, a = d.accessOf(widget.email, widget.site, 'hr'), cur = a?['pages'] is Map ? a!['pages'] as Map : const {};
    for (final p in d.hrPages) {
      final opts = [for (final o in (p['opts'] as List? ?? const [])) '$o'];
      final v = '${cur[p['key']] ?? ''}';
      pages['${p['key']}'] = opts.contains(v) ? v : (opts.isEmpty ? 'Edit' : opts.first);
    }
  }

  Future<void> _save() async {
    setState(() => busy = true);
    final ok = await widget.console.run(() async {
      await widget.console.api.admin({'action': 'hrPagesSave', 'site': widget.site, 'email': widget.email, 'pages': pages});
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    widget.console.say('HR pages saved.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, u = d.user(widget.email) ?? {'name': widget.email}, admin = d.roleOf(widget.email, widget.site, 'hr') == 'admin';
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text('${tr('Pages in HR')} – ${u['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
      bottomNavigationBar: admin
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('sa-hpg-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save pages')))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        Text('${d.siteName(widget.site)} (${siteShow(widget.site)}) · Edit = see and change · View = see only · No access = not in his menu, nothing of it', style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: 10),
        if (admin)
          const Text('HR Admin has every page of HR. To give single pages, make him User above and save, then open Pages again.', style: TextStyle(fontSize: 14, height: 1.4))
        else ...[
          for (final p in d.hrPages)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                mt.Text(tr('${p['label']}'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                SegmentedButton<String>(
                  key: Key('sa-hpg-${p['key']}'),
                  showSelectedIcon: false,
                  segments: [for (final o in (p['opts'] as List? ?? const [])) ButtonSegment(value: '$o', label: Text(kPageWord['$o'] ?? '$o'))],
                  selected: {pages['${p['key']}'] ?? ''},
                  onSelectionChanged: (v) => setState(() => pages['${p['key']}'] = v.first),
                ),
              ]),
            ),
          const SizedBox(height: 12),
          const Text('Never set = every page, as before. He gets them within 15 minutes (or when he opens HR again). His own attendance, leave and papers stay his.', style: TextStyle(fontSize: 13, color: C.muted)),
        ],
      ]),
    );
  }
}

/* ======================================== one site ======================================== */
class SaSiteScreen extends StatefulWidget {
  const SaSiteScreen({super.key, required this.console, required this.site});
  final SuperAdminState console;
  final Map<String, dynamic> site;
  @override
  State<SaSiteScreen> createState() => _SaSiteScreenState();
}

class _SaSiteScreenState extends State<SaSiteScreen> {
  late final name = TextEditingController(text: '${widget.site['name'] ?? ''}');
  // (3.70.0, the Portal's 29-10-2026: "site option ahe portal madhe tithech site address and contact number name he option de") the site's
  // address and contact – the Store's papers (the PO's Shipping Address and Site Contact, a requirement's contact)
  late final addr = TextEditingController(text: '${widget.site['address'] ?? ''}'), cName = TextEditingController(text: '${widget.site['contact_name'] ?? ''}'),
      cPhone = TextEditingController(text: '${widget.site['contact_phone'] ?? ''}');
  late String company = '${widget.site['company_id'] ?? ''}', status = widget.site['status'] == 'closed' ? 'closed' : 'active';
  bool busy = false;
  String get code => '${widget.site['code']}';

  @override
  void dispose() {
    name.dispose();
    addr.dispose();
    cName.dispose();
    cPhone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final c = widget.console;
    setState(() => busy = true);
    final ok = await c.run(() => c.api.admin({'action': 'siteSave', 'isNew': false, 'code': code, 'name': name.text, 'company': company, 'status': status, 'address': addr.text, 'contact_name': cName.text, 'contact_phone': cPhone.text}));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    c.say('Site saved.');
    Navigator.pop(context);
  }

  /// Delete a Closed site – its code typed again; its own database (the data) stays as it is.
  Future<void> _delete() async {
    final c = widget.console, d = c.d!, n = d.access.where((a) => a['site'] == code).length;
    final typed = await askNote(context, 'Delete site $code – ${widget.site['name'] ?? ''}?',
        body: [
          Text('It leaves the lists (here and in Mechanical)${n > 0 ? ' and $n access given on it are removed' : ''}.\nIts own database – all its data – is NOT deleted.', style: const TextStyle(fontSize: 14, height: 1.4)),
        ],
        label: 'Type the site code ($code) to delete it:',
        ok: 'Delete',
        danger: true,
        neededMsg: 'Type the site code ($code) to delete it.');
    if (typed == null || !mounted) return;
    setState(() => busy = true);
    Map<String, dynamic> r = const {};
    final ok = await c.run(() async => r = await c.api.admin({'action': 'siteDelete', 'code': code, 'confirm': typed}));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    final gone = (r['accessRemoved'] as num?) ?? 0;
    c.say('Site $code deleted${gone > 0 ? ' ($gone access removed)' : ''}. Its data stays in its own database.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, closed = widget.site['status'] == 'closed';
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text('${widget.site['name']} (${siteShow(code)})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('sa-st-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save')))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        TextField(key: const Key('sa-st-name'), controller: name, maxLength: 80, decoration: InputDecoration(labelText: tr('Name'))),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: const Key('sa-st-comp'),
          initialValue: d.companies.any((c) => c['id'] == company) ? company : '',
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('Company')),
          items: [const DropdownMenuItem(value: '', child: Text('–')), for (final c in d.companies) DropdownMenuItem(value: '${c['id']}', child: mt.Text('${c['name']}'))],
          onChanged: (v) => setState(() => company = v ?? ''),
        ),
        const SizedBox(height: 10),
        TextField(key: const Key('sa-st-addr'), controller: addr, maxLength: 300, minLines: 1, maxLines: 3, decoration: InputDecoration(labelText: tr('Site address'), hintText: tr('e.g. Site office, Valshind, NH 848'))),
        TextField(key: const Key('sa-st-cname'), controller: cName, maxLength: 80, decoration: InputDecoration(labelText: tr('Contact name'))),
        TextField(key: const Key('sa-st-cphone'), controller: cPhone, maxLength: 40, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr('Contact number'))),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          key: const Key('sa-st-status'),
          showSelectedIcon: false,
          segments: const [ButtonSegment(value: 'active', label: Text('Active')), ButtonSegment(value: 'closed', label: Text('Closed'))],
          selected: {status},
          onSelectionChanged: (v) => setState(() => status = v.first),
        ),
        const SizedBox(height: 16),
        if (!closed)
          OutlinedButton.icon(
            key: const Key('sa-st-places'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaPlacesScreen(console: widget.console, site: code))),
            icon: const Icon(Icons.local_gas_station_outlined),
            label: const Text('Diesel places'),
          ),
        if (!closed) ...[      // (3.213.0, Mechanical update-338) each module ON / OFF for this site
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('sa-st-mods'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaSiteModsScreen(console: widget.console, site: code))),
            icon: const Icon(Icons.toggle_on_outlined),
            label: const Text('Modules'),
          ),
        ],
        if (!closed) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(      // (3.76.0, Mechanical update-203)
            key: const Key('sa-st-rules'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SaSiteRulesScreen(console: widget.console, site: code))),
            icon: const Icon(Icons.schedule_outlined),
            label: const Text('Day & tank check'),
          ),
        ],
        if (closed) ...[
          OutlinedButton.icon(
            key: const Key('sa-st-setup'),
            onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => SaNewSiteScreen(console: widget.console, site: widget.site))),
            icon: const Icon(Icons.playlist_add_check_outlined),
            label: const Text('Set up'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('sa-st-del'),
            style: OutlinedButton.styleFrom(foregroundColor: C.bad),
            onPressed: busy ? null : _delete,
            icon: const Icon(Icons.delete_outlined),
            label: const Text('Delete'),
          ),
        ],
        const SizedBox(height: 14),
        const Text('Closed = switched off: nobody can open it. A closed site can be deleted – its data stays in its own database.', style: TextStyle(fontSize: 13, color: C.muted)),
      ]),
    );
  }
}

/* ======================================== diesel places ======================================== */
/// One diesel place being written: its name, tank size, and what Mechanical said of it.
class SaPlace {
  SaPlace([Map<String, dynamic>? p])
      : name = TextEditingController(text: '${p?['name'] ?? ''}'),
        cap = TextEditingController(text: p?['cap'] == null || p?['cap'] == 0 ? '' : '${p?['cap']}'),
        had = '${p?['name'] ?? ''}',
        used = p?['used'] == true,
        stock = p?['stock'];
  final TextEditingController name, cap;
  final String had;
  final bool used;
  final Object? stock;
  Map<String, Object> get value => {'name': name.text.trim(), 'cap': num.tryParse(cap.text.trim()) ?? 0};
}

/// The places as they are sent (the Portal page's placesRead): those with a name or a size.
List<Map<String, Object>> placesOf(List<SaPlace> l) => [for (final p in l) if ((p.value['name'] as String).isNotEmpty || p.value['cap'] != 0) p.value];

/// The rows of diesel places (name · tank size · [live]: stock now · Remove).
class PlacesEditor extends StatelessWidget {
  const PlacesEditor({super.key, required this.rows, required this.live, required this.changed});
  final List<SaPlace> rows;
  final bool live;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, p) in rows.indexed)
          Padding(
            key: ObjectKey(p),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: 3,
                child: TextField(
                  key: Key('pl-name-$i'),
                  controller: p.name,
                  readOnly: p.used,
                  maxLength: 40,
                  decoration: InputDecoration(labelText: tr('Diesel place'), hintText: 'e.g. Camp Pump', helperText: p.used ? tr('has entries – the name stays') : null, counterText: ''),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  key: Key('pl-cap-$i'),
                  controller: p.cap,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: tr('Tank size (Ltr)'), hintText: 'e.g. 18000', helperText: live ? '${tr('Stock now')}: ${p.had.isNotEmpty && p.stock != null ? '${fmtNum(asNum(p.stock), maxDecimals: 3)} Ltr' : '–'}' : null),
                ),
              ),
              SizedBox(
                width: 40,
                child: p.used
                    ? null
                    : IconButton(
                        key: Key('pl-del-$i'),
                        tooltip: tr('Remove'),
                        icon: const Icon(Icons.close_rounded, color: C.red),
                        onPressed: () {
                          rows.removeAt(i);
                          if (rows.isEmpty) rows.add(SaPlace());
                          changed();
                        },
                      ),
              ),
            ]),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('pl-add'),
            onPressed: () {
              rows.add(SaPlace());
              changed();
            },
            child: const Text('+ Add place'),
          ),
        ),
      ]);
}

class SaPlacesScreen extends StatefulWidget {
  const SaPlacesScreen({super.key, required this.console, required this.site});
  final SuperAdminState console;
  final String site;
  @override
  State<SaPlacesScreen> createState() => _SaPlacesScreenState();
}

class _SaPlacesScreenState extends State<SaPlacesScreen> {
  Map<String, dynamic>? r;
  final rows = <SaPlace>[];
  String err = '';
  bool busy = false, started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _take(Map<String, dynamic> x) {
    r = x;
    rows
      ..clear()
      ..addAll([for (final p in SaData._l(x['places'])) SaPlace(p)]);
    if (rows.isEmpty) rows.add(SaPlace());
  }

  Future<void> _load() async {
    try {
      final x = await widget.console.api.admin({'action': 'placesGet', 'site': widget.site});
      if (mounted) setState(() => _take(x));
    } catch (e) {
      if (mounted && !portalSignInEnded(context, e)) setState(() => err = portalMsg(e));
    }
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      final x = await widget.console.api.admin({'action': 'placesSave', 'site': widget.site, 'places': placesOf(rows)});
      if (!mounted) return;
      setState(() {
        busy = false;
        _take({'set': true, ...x});
      });
      toast(context, 'Diesel places of ${widget.site} saved: ${SaData._l(x['places']).map((p) => p['name']).join(', ')}.');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      widget.console.failed(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, x = r;
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text('${tr('Diesel places')} – ${d.siteName(widget.site)} (${siteShow(widget.site)})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
      bottomNavigationBar: x == null
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('pl-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save diesel places')))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        if (err.isNotEmpty)
          InfoLine(err, bad: true)
        else if (x == null)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('Loading the diesel places from Mechanical…', style: TextStyle(color: C.muted))))
        else ...[
          // (the Portal page's words, a sentence a line – each in the chosen language)
          for (final l in [
            'Where diesel is kept on this site, with the tank size. Diesel Inward, Issue and Transfer use these; the first one is chosen first on the forms.',
            if (x['entries'] == true)
              x['firstFixed'] == true
                  ? 'A place that has entries keeps its name and cannot be removed; the first place stays the first (old entries without a place count there).'
                  : 'A place that has entries keeps its name and cannot be removed.',
            if (x['set'] != true) 'Not set yet – this site still has the places of the first site.',
          ])
            Text(l, style: TextStyle(fontSize: 13, color: l.startsWith('Not set') ? C.amber : C.muted, height: 1.35, fontWeight: l.startsWith('Not set') ? FontWeight.w600 : FontWeight.w400)),
          const SizedBox(height: 12),
          PlacesEditor(rows: rows, live: true, changed: () => setState(() {})),
        ],
      ]),
    );
  }
}

/* ======================================== day & tank check ======================================== */
/// (3.76.0, Mechanical update-203 – the Portal's Sites → Day & tank check) the hour the site's day starts (06:00 unless set) and a tank
/// check every N days before diesel: Own / Rental / Hired, and a machinery's own line (compulsory or not, its days) that wins over its
/// group – add / change / delete. Only Active machinery with its Tank Capacity, never Debit Basis (Mechanical says which and why).
class SaRuleLine {
  SaRuleLine([Map? x]) {
    no = '${x?['no'] ?? ''}';
    on = x?['on'] != false;
    days.text = '${x?['days'] ?? ''}';
  }
  String no = '';
  bool on = true;
  final days = TextEditingController();
}

/* ======================================== (3.213.0, Mechanical update-338 – his words of 14-12-2026: "mi kontya hii site sathi mechanical
 * enable kru shaku as baanw pratek weli mi sql run nahi krnar ek setting konte site la konta modual deycha ki nahi only on and off as thew on
 * mhanje chalu of mhanje non actice off kela ki data safe rahil") a site's MODULES: each live module ON or OFF for the site, asked first – the
 * web's Sites → the site → Modules (the Portal's siteModsGet / siteModSet). Mechanical / the Store ON on a site with no database of theirs:
 * Mechanical makes the site's own part in the one database – asked again while it is being made. ======================================== */
class SaSiteModsScreen extends StatefulWidget {
  const SaSiteModsScreen({super.key, required this.console, required this.site});
  final SuperAdminState console;
  final String site;
  @override
  State<SaSiteModsScreen> createState() => _SaSiteModsScreenState();
}

class _SaSiteModsScreenState extends State<SaSiteModsScreen> {
  Map<String, dynamic>? r;
  String err = '', say = '';
  bool busy = false, started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final x = await widget.console.api.admin({'action': 'siteModsGet', 'site': widget.site});
      if (mounted) setState(() => r = x);
    } catch (e) {
      if (mounted && !portalSignInEnded(context, e)) setState(() => err = portalMsg(e));
    }
  }

  Future<void> _switch(Map m, bool on) async {
    final d = widget.console.d!, where = '${d.siteName(widget.site)} (${siteShow(widget.site)})';
    final make = on && m['own'] == true && r?['mechReady'] == false;
    final yes = await ask(context, '${on ? 'Switch ON' : 'Switch OFF'}: ${m['name']}?',
        !on
            ? 'Nobody opens ${m['name']} on $where any more – the Super Admin neither. Nothing is deleted: its data and everybody\'s access stay, and ON brings it back exactly as it was.'
            : make
                ? '$where gets its own part in the one database now: its own tables and files, empty – nothing of another site, and nothing of it is another site\'s. It takes up to a minute.\nNobody gets access by this: give it to people in Users & Roles.'
                : '${m['name']} opens again on $where for the people given it in Users & Roles – with its data as it was.',
        yes: on ? 'Switch ON' : 'Switch OFF', danger: !on);
    if (!yes || !mounted) return;
    setState(() {
      busy = true;
      say = make ? 'Making the site\'s own part in the one database… (up to a minute – keep this screen open)' : 'Switching ${m['name']} ${on ? 'ON' : 'OFF'}…';
    });
    try {
      Map<String, dynamic> x = const {};
      for (var tries = 0;; tries++) {
        x = await widget.console.api.admin({'action': 'siteModSet', 'site': widget.site, 'module': m['key'], 'on': on});
        if (x['ok'] == true || x['pending'] != true || tries >= 5) break;
        if (mounted) setState(() => say = '${x['note'] ?? 'Still being made'} – asking again…');
        await Future<void>.delayed(const Duration(milliseconds: 2500));
      }
      if (!mounted) return;
      if (x['ok'] != true) {
        setState(() {
          busy = false;
          say = '';
          err = '${x['note'] ?? 'It was not switched.'}';
        });
        return;
      }
      toast(context, '${m['name']} is ${on ? 'ON' : 'OFF'} for $where${x['made'] == true ? ' – the site has its own part in the one database now. Give it to people in Users & Roles.' : '.'}');
      setState(() {
        busy = false;
        say = '';
        err = '';
      });
      await widget.console.load();
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        say = '';
      });
      widget.console.failed(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, x = r, w = MediaQuery.sizeOf(context).width;
    final mods = SaData._l(x?['modules']).cast<Map<String, dynamic>>();
    final mk = mods.where((m) => m['key'] == 'mechanical').isNotEmpty;
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text('${tr('Modules')} – ${d.siteName(widget.site)} (${siteShow(widget.site)})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
      body: ListView(padding: EdgeInsets.fromLTRB(DS.page(w), DS.s2, DS.page(w), DS.s8), children: [
        if (x == null && err.isEmpty)
          const Padding(padding: EdgeInsets.all(DS.s8), child: Center(child: Text('Loading the modules of this site…', style: TextStyle(color: C.muted))))
        else ...[
          const Text('Each module ON or OFF for this site. ON: it works here for the people given it in Users & Roles. OFF: nobody opens it on this site – the Super Admin neither; nothing is deleted – its data and everybody\'s access stay, and ON brings it back as it was. "My HR" goes with HR.',
              style: TextStyle(fontSize: DS.fsSm, color: C.muted, height: 1.4)),
          const SizedBox(height: DS.s3),
          if (x != null && x['step6'] == false) const InfoLine('This needs the Portal\'s database step 6 first: run sql/portal_step6_rules.sql once in the Portal\'s Supabase → SQL Editor.', bad: true),
          for (final m in mods)
            Card(
              margin: const EdgeInsets.only(bottom: DS.s2),
              child: SwitchListTile(
                key: Key('sm-${m['key']}'),
                title: mt.Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: mt.Text(m['on'] == true ? 'ON' : 'OFF', style: TextStyle(fontWeight: FontWeight.w600, color: m['on'] == true ? C.green : C.muted)),
                value: m['on'] == true,
                onChanged: busy || x?['step6'] == false ? null : (v) => _switch(m, v),
              ),
            ),
          if (mk && x?['mechReady'] == false)
            const Padding(padding: EdgeInsets.only(top: DS.s2), child: Text('Mechanical is not set up on this site yet. Switching it (or the Store) ON gives the site its own part in the one database – its own tables and files, empty, nothing of another site. It takes up to a minute. No SQL, no new Supabase project.', style: TextStyle(fontSize: DS.fsSm, height: 1.4))),
          if (mk && x != null && x['mechReady'] == null) InfoLine('Mechanical could not be asked now${'${x['mechWhy'] ?? ''}'.isNotEmpty ? ' (${x['mechWhy']})' : ''} – Mechanical and the Store are shown as they were. Try again in a minute.', bad: true),
          if (say.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: mt.Text(say, key: const Key('sm-say'), style: const TextStyle(fontWeight: FontWeight.w600))),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: InfoLine(err, bad: true)),
        ],
      ]),
    );
  }
}

class SaSiteRulesScreen extends StatefulWidget {
  const SaSiteRulesScreen({super.key, required this.console, required this.site});
  final SuperAdminState console;
  final String site;
  @override
  State<SaSiteRulesScreen> createState() => _SaSiteRulesScreenState();
}

class _SaSiteRulesScreenState extends State<SaSiteRulesScreen> {
  Map<String, dynamic>? r;
  String err = '', day = '06:00';
  bool busy = false, started = false;
  final groupOn = <String, bool>{}, groupDays = {for (final k in const ['Own', 'Rental', 'Hired']) k: TextEditingController()};
  final lines = <SaRuleLine>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final c in groupDays.values) {
      c.dispose();
    }
    for (final l in lines) {
      l.days.dispose();
    }
    super.dispose();
  }

  void _take(Map<String, dynamic> x) {
    r = x;
    day = '${x['dayStart'] ?? '06:00'}';
    final t = (x['tank'] as Map?) ?? const {}, g = (t['groups'] as Map?) ?? const {};
    for (final k in groupDays.keys) {
      final v = '${g[k] ?? ''}';
      groupOn[k] = v.isNotEmpty;
      groupDays[k]!.text = v.isNotEmpty ? v : '7';
    }
    lines
      ..clear()
      ..addAll([for (final m in SaData._l(t['machines'])) SaRuleLine(m)]);
  }

  List<Map<String, dynamic>> get _machines => SaData._l(r?['machines']).cast<Map<String, dynamic>>();

  Future<void> _load() async {
    try {
      final x = await widget.console.api.admin({'action': 'siteRulesGet', 'site': widget.site});
      if (mounted) setState(() => _take(x));
    } catch (e) {
      if (mounted && !portalSignInEnded(context, e)) setState(() => err = portalMsg(e));
    }
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      final x = await widget.console.api.admin({
        'action': 'siteRulesSave',
        'site': widget.site,
        'dayStart': day,
        'tank': {
          'groups': {for (final k in groupDays.keys) k: groupOn[k] == true ? groupDays[k]!.text.trim() : ''},
          'machines': [for (final l in lines) if (l.no.isNotEmpty) {'no': l.no, 'on': l.on, 'days': l.days.text.trim()}],
        },
      });
      if (!mounted) return;
      setState(() {
        busy = false;
        _take(x);
      });
      toast(context, 'Day & tank check of ${widget.site} saved: the day starts at ${x['dayStart']}.');
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      widget.console.failed(e);
    }
  }

  Future<void> _pickDay() async {
    final p = day.split(':');
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.tryParse(p[0]) ?? 6, minute: int.tryParse(p.length > 1 ? p[1] : '0') ?? 0));
    if (t == null) return;
    setState(() => day = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
  }

  Future<void> _pickMachine(SaRuleLine l) async {
    final ms = _machines;
    final v = await pickFromList(context, 'Machinery', [for (final m in ms) '${m['no']}${'${m['type'] ?? ''}'.isNotEmpty ? ' · ${m['type']}' : ''} · ${m['ownership'] ?? '–'}${'${m['not'] ?? ''}'.isNotEmpty ? ' – ${m['not']}' : ''}']);
    if (v == null) return;
    setState(() => l.no = v.split(' · ').first.split(' – ').first);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, x = r, t = (x?['tank'] as Map?) ?? const {}, ms = _machines;
    final on = ms.where((m) => (num.tryParse('${m['days'] ?? 0}') ?? 0) > 0).length, why = <String, int>{};
    for (final m in ms) {
      final n = '${m['not'] ?? ''}';
      if (n.isNotEmpty) why[n] = (why[n] ?? 0) + 1;
    }
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text('${tr('Day & tank check')} – ${d.siteName(widget.site)} (${siteShow(widget.site)})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
      bottomNavigationBar: x == null
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('sr-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save')))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        if (err.isNotEmpty)
          InfoLine(err, bad: true)
        else if (x == null)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('Loading from Mechanical…', style: TextStyle(color: C.muted))))
        else ...[
          const Text('The next day starts at', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          AmPm(OutlinedButton.icon(key: const Key('sr-day'), onPressed: _pickDay, icon: const Icon(Icons.schedule_outlined), label: mt.Text(day)), day, fill: false),      // (3.209.0) 06:00 AM under it
          const SizedBox(height: 4),
          const Text('Before this hour the date is still the day before (a night\'s entries go to its day). 06:00 unless set.', style: TextStyle(fontSize: 13, color: C.muted)),
          const SizedBox(height: 16),
          const Text('Tank check before diesel – every how many days', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
              'When the days from the last tank check are over, a fill of that machinery in Diesel Issue first asks the diesel found in its tank (no check → nothing saved). Only Active machinery with its Tank Capacity; never Debit Basis.${'${t['since'] ?? ''}'.isNotEmpty ? ' On since ${showDate('${t['since']}')}.' : ' Off now.'}',
              style: const TextStyle(fontSize: 13, color: C.muted)),
          const SizedBox(height: 8),
          for (final k in groupDays.keys)
            Row(key: Key('sr-g-$k'), children: [
              Checkbox(key: Key('sr-g-$k-on'), value: groupOn[k] == true, onChanged: (v) => setState(() => groupOn[k] = v == true)),
              SizedBox(width: 80, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600))),
              SizedBox(width: 90, child: TextBox(key: Key('sr-g-$k-days'), label: 'Days', controller: groupDays[k]!, kb: TextInputType.number)),
            ]),
          const SizedBox(height: 14),
          const Text('Machinery-wise (its own line wins over its group)', style: TextStyle(fontWeight: FontWeight.w600)),
          for (var i = 0; i < lines.length; i++)
            Container(
              key: Key('sr-m-$i'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: OutlinedButton(key: Key('sr-m-$i-no'), onPressed: () => _pickMachine(lines[i]), child: mt.Text(lines[i].no.isEmpty ? tr('Pick machinery') : lines[i].no))),
                  IconButton(key: Key('sr-m-$i-del'), tooltip: 'Delete', icon: const Icon(Icons.delete_outlined, color: C.red), onPressed: () => setState(() => lines.removeAt(i))),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: SegmentedButton<bool>(
                      key: Key('sr-m-$i-on'),
                      showSelectedIcon: false,
                      segments: const [ButtonSegment(value: true, label: Text('Compulsory')), ButtonSegment(value: false, label: Text('Not'))],
                      selected: {lines[i].on},
                      onSelectionChanged: (v) => setState(() => lines[i].on = v.first),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(width: 100, child: TextBox(key: Key('sr-m-$i-days'), label: 'Days', controller: lines[i].days, kb: TextInputType.number, hint: 'its group')),
                ]),
              ]),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(key: const Key('sr-add'), onPressed: () => setState(() => lines.add(SaRuleLine())), icon: const Icon(Icons.add_rounded), label: const Text('Add machinery')),
          const SizedBox(height: 10),
          Text('Now for $on of ${ms.length} machinery${why.isEmpty ? '' : ' · not for: ${why.entries.map((e) => '${e.value} ${e.key}').join(', ')}'}.', style: const TextStyle(fontSize: 13, color: C.muted)),
        ],
      ]),
    );
  }
}

/* ======================================== New site ======================================== */
const kNsStep = {
  'link': '1. The Supabase project link',
  'key': '2. The secret key – in Vercel, never here',
  'connect': '3. The database answers with that key',
  'tables': '4. Mechanical\'s tables in the new database',
  'company': '5. Company settings (as the first site; the new name)',
  'places': '6. Diesel places (name and tank size)',
  'ready': '7. Ready',
};

class SaNewSiteScreen extends StatefulWidget {
  const SaNewSiteScreen({super.key, required this.console, this.site});
  final SuperAdminState console;

  /// "Set up" of a site in the list (one that is not Ready yet, or to check it again).
  final Map<String, dynamic>? site;
  @override
  State<SaNewSiteScreen> createState() => _SaNewSiteScreenState();
}

class _SaNewSiteScreenState extends State<SaNewSiteScreen> {
  late final code = TextEditingController(text: '${widget.site?['code'] ?? ''}'), name = TextEditingController(text: '${widget.site?['name'] ?? ''}');
  final url = TextEditingController(), sheet = TextEditingController();
  late String company = '${widget.site?['company_id'] ?? ''}';
  final places = <SaPlace>[SaPlace()];
  Map<String, dynamic>? r;
  bool busy = false;
  final stepsKey = GlobalKey();

  Future<void> _check() async {
    final c = widget.console;
    setState(() => busy = true);
    try {
      final x = await c.api.admin(
          {'action': 'siteSetup', 'code': code.text, 'name': name.text, 'company': company, 'url': url.text, 'sheet': sheet.text, 'places': placesOf(places)});
      if (!mounted) return;
      setState(() {
        r = x;
        busy = false;
      });
      // (on the phone) the checklist is brought into view – what is done, and the first step that is not
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final k = stepsKey.currentContext;
        if (k != null && k.mounted) Scrollable.ensureVisible(k, duration: const Duration(milliseconds: 300));
      });
      if (x['ready'] == true) c.say('Site ${siteShow(x['site'])} is ready.');
      await c.load();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      widget.console.failed(e);
    }
  }

  Future<void> _sql() async {
    try {
      final x = await widget.console.api.admin({'action': 'siteSql'});
      final sql = '${x['sql'] ?? ''}';
      await Clipboard.setData(ClipboardData(text: sql));
      if (mounted) toast(context, 'The SQL is copied (${(sql.length / 1024).round()} KB) – paste it in the new project\'s SQL Editor and Run.');
    } catch (e) {
      if (mounted) widget.console.failed(e);
    }
  }

  Widget _link(String label, String href, String key) => OutlinedButton.icon(
        key: Key(key),
        onPressed: () => launchUrl(Uri.parse(href), mode: LaunchMode.externalApplication),
        icon: const Icon(Icons.open_in_new_outlined, size: 18),
        label: Text(label),
      );

  Widget _steps(Map<String, dynamic> x) {
    final done = {for (final s in SaData._l(x['steps'])) '${s['step']}': s};
    const order = ['link', 'key', 'connect', 'tables', 'company', 'places', 'ready'];
    final firstBad = order.where((k) => done[k] != null && done[k]!['ok'] != true).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final k in order)
        Builder(builder: (_) {
          final d = done[k], ok = d?['ok'] == true, note = '${d?['note'] ?? ''}';
          final show = d != null || k == firstBad;
          final more = <Widget>[
            if (show && note.isNotEmpty && (!ok || k == 'company' || k == 'places') && !(k == 'key' && !ok) && !(k == 'tables' && !ok)) Text(note, style: const TextStyle(fontSize: 13, color: C.muted)),
            if (show && k == 'key' && d != null && !ok) ...[
              Text('Vercel → rclerp (Mechanical) → Settings → Environment Variables → add ${x['keyName'] ?? ''} = this project\'s Secret key (Supabase → Project Settings → API Keys → Secret keys) → Save → Deployments → Redeploy. Then press Check & set up again.',
                  style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
              if ('${x['keysLink'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: _link('Open the project\'s API keys', '${x['keysLink']}', 'ns-keys')),
            ],
            if (show && k == 'tables' && d != null && !ok) ...[
              Text('Run Mechanical\'s SQL once in the NEW project: copy it, open its SQL Editor, paste, Run. Then press Check & set up again.${note.isNotEmpty ? '\n$note' : ''}',
                  style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(spacing: 8, runSpacing: 6, children: [
                  FilledButton(key: const Key('ns-sql'), style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), onPressed: _sql, child: const Text('Copy the SQL')),
                  if ('${x['sqlLink'] ?? ''}'.isNotEmpty) _link('Open its SQL Editor', '${x['sqlLink']}', 'ns-sqled'),
                ]),
              ),
            ],
            if (show && k == 'ready' && d != null && ok) ...[
              const Text('The site is Active. Give it to people under Users & Access (pick the site).', style: TextStyle(fontSize: 13, color: C.greenDark, height: 1.35)),
              if ('${x['backupEmail'] ?? ''}'.isNotEmpty && sheet.text.trim().isNotEmpty)
                Text('For its backup, share the Google Sheet with ${x['backupEmail']} as Editor.', style: const TextStyle(fontSize: 13, color: C.greenDark, height: 1.35)),
            ],
          ];
          return Container(
            key: Key('ns-step-$k'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: d == null ? C.slateSoft : (ok ? C.greenSoft : C.redSoft), borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(d == null ? Icons.radio_button_unchecked_outlined : (ok ? Icons.check_circle_outlined : Icons.error_outline_rounded), size: 20, color: d == null ? C.faint : (ok ? C.green : C.red)),
                const SizedBox(width: 8),
                Expanded(child: Text(kNsStep[k]!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
              ]),
              if (more.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6, left: 28), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: more)),
            ]),
          );
        }),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.console.d!, x = r;
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: const Text('New site', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('ns-check'), onPressed: busy ? null : _check, child: Text(busy ? 'Checking…' : 'Check & set up')))),
      body: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Mechanical for a new site – the same app, its own database. Nothing of another site is copied and no user is made; afterwards you give the site to people under Users & Access.',
            style: TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
        const SizedBox(height: 6),
        const Text('Before: make the site\'s Supabase project yourself (Supabase → New project · region Mumbai). Its secret key is never typed here – the steps below say where it goes.',
            style: TextStyle(fontSize: 13, color: C.ink, height: 1.35)),
        const SizedBox(height: 12),
        TextField(key: const Key('ns-code'), controller: code, maxLength: 12, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: tr('Site code'), hintText: 'e.g. 18B', counterText: '')),
        const SizedBox(height: 8),
        TextField(key: const Key('ns-name'), controller: name, maxLength: 80, decoration: InputDecoration(labelText: tr('Site name'), hintText: 'e.g. Kolhapur 18B', counterText: '')),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: const Key('ns-comp'),
          initialValue: d.companies.any((c) => c['id'] == company) ? company : '',
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('Company')),
          items: [const DropdownMenuItem(value: '', child: Text('–')), for (final c in d.companies) DropdownMenuItem(value: '${c['id']}', child: mt.Text('${c['name']}'))],
          onChanged: (v) => setState(() => company = v ?? ''),
        ),
        const SizedBox(height: 8),
        TextField(key: const Key('ns-url'), controller: url, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: tr('Supabase project link'), hintText: 'https://….supabase.co')),
        const SizedBox(height: 8),
        TextField(key: const Key('ns-sheet'), controller: sheet, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: tr('Google Sheet for its backup (can be added later)'), hintText: 'https://docs.google.com/spreadsheets/d/…')),
        const FormHead('Diesel places of this site', sub: 'Where diesel is kept – the pump, each dispenser, a store – with its tank size. Diesel Inward, Issue and Transfer use these. The first one is chosen first on the forms. Later: Sites → Diesel places.'),
        PlacesEditor(rows: places, live: false, changed: () => setState(() {})),
        if (x != null) ...[const SizedBox(height: 12), KeyedSubtree(key: stepsKey, child: _steps(x))],
      ])),
    );
  }
}

/* ======================================== a company ======================================== */
class SaCompanyScreen extends StatefulWidget {
  const SaCompanyScreen({super.key, required this.console, this.company});
  final SuperAdminState console;
  final Map<String, dynamic>? company;
  @override
  State<SaCompanyScreen> createState() => _SaCompanyScreenState();
}

class _SaCompanyScreenState extends State<SaCompanyScreen> {
  late final f = {for (final k in const ['name', 'gstin', 'pan', 'address', 'logo']) k: TextEditingController(text: '${widget.company?[k] ?? ''}')};
  bool busy = false;

  Future<void> _save() async {
    final c = widget.console;
    setState(() => busy = true);
    final ok = await c.run(() => c.api.admin({'action': 'companySave', 'id': widget.company?['id'] ?? '', for (final e in f.entries) e.key: e.value.text}));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    c.say('Company saved.');
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final c = widget.console, co = widget.company!;
    if (!await ask(context, 'Delete the company "${co['name']}"?', 'No site belongs to it.', yes: 'Delete', danger: true) || !mounted) return;
    setState(() => busy = true);
    final ok = await c.run(() => c.api.admin({'action': 'companyDelete', 'id': co['id']}));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    c.say('Company deleted.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final co = widget.company, used = co == null ? const [] : [for (final s in widget.console.d!.sites) if (s['company_id'] == co['id']) s['code']];
    const labels = {'name': 'Name *', 'gstin': 'GSTIN', 'pan': 'PAN', 'address': 'Address', 'logo': 'Logo (https link)'};
    const hints = {'gstin': '27ABCDE1234F1Z5', 'pan': 'ABCDE1234F', 'logo': 'https://…'};
    const max = {'name': 80, 'gstin': 15, 'pan': 10, 'address': 300, 'logo': 300};
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text(co == null ? tr('Add a company') : '${tr('Change')}: ${co['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('co-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save company')))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        for (final k in labels.keys) ...[
          TextField(
            key: Key('co-$k'),
            controller: f[k],
            maxLength: max[k],
            maxLines: k == 'address' ? 3 : 1,
            minLines: 1,
            textCapitalization: k == 'gstin' || k == 'pan' ? TextCapitalization.characters : TextCapitalization.none,
            decoration: InputDecoration(labelText: tr(labels[k]!), hintText: hints[k], counterText: ''),
          ),
          const SizedBox(height: 8),
        ],
        if (co != null && used.isEmpty)
          OutlinedButton.icon(
            key: const Key('co-del'),
            style: OutlinedButton.styleFrom(foregroundColor: C.bad),
            onPressed: busy ? null : _delete,
            icon: const Icon(Icons.delete_outlined),
            label: const Text('Delete'),
          ),
        if (used.isNotEmpty) Text('${tr('Sites')}: ${used.map(siteShow).join(', ')}', style: const TextStyle(fontSize: 13, color: C.muted)),
      ]),
    );
  }
}

/* ======================================== a module ======================================== */
class SaModuleScreen extends StatefulWidget {
  const SaModuleScreen({super.key, required this.console, this.module});
  final SuperAdminState console;
  final Map<String, dynamic>? module;
  @override
  State<SaModuleScreen> createState() => _SaModuleScreenState();
}

class _SaModuleScreenState extends State<SaModuleScreen> {
  late final key = TextEditingController(), name = TextEditingController(text: '${widget.module?['name'] ?? ''}'), url = TextEditingController(text: '${widget.module?['url'] ?? ''}');
  late String status = widget.module?['status'] == 'live' ? 'live' : 'off';
  bool busy = false;
  bool get isNew => widget.module == null;

  Future<void> _save() async {
    final c = widget.console;
    setState(() => busy = true);
    final ok = await c.run(() => c.api.admin({'action': 'moduleSave', 'isNew': isNew, 'key': isNew ? key.text.trim() : widget.module!['key'], 'name': name.text, 'url': url.text.trim(), 'status': status}));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    c.say('Module saved.');
    Navigator.pop(context);
  }

  /// Delete a module that is Off – its key typed again; everybody's access to it goes too.
  Future<void> _delete() async {
    final c = widget.console, m = widget.module!, k = '${m['key']}', n = c.d!.access.where((a) => a['module'] == k).length;
    final typed = await askNote(context, 'Delete the module ${m['name'] ?? k}?',
        body: [Text('It leaves the list${n > 0 ? ' and $n access given to it are removed' : ''}. Its own app and data are not touched.', style: const TextStyle(fontSize: 14, height: 1.4))],
        label: 'Type the module key ($k) to delete it:',
        ok: 'Delete',
        danger: true,
        neededMsg: 'Type the module key ($k) to delete it.');
    if (typed == null || !mounted) return;
    setState(() => busy = true);
    final ok = await c.run(() => c.api.admin({'action': 'moduleDelete', 'key': k, 'confirm': typed}));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    c.say('Module deleted.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    return Scaffold(
      appBar: AppBar(flexibleSpace: const BarGround(), actions: withAsk(), title: mt.Text(isNew ? tr('+ Add module') : '${m!['name']} (${m['key']})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: FilledButton(key: const Key('m-save'), onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : (isNew ? 'Add' : 'Save'))))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
        if (isNew) ...[TextField(key: const Key('m-key'), controller: key, decoration: InputDecoration(labelText: tr('Key'), hintText: 'key, e.g. store')), const SizedBox(height: 8)],
        TextField(key: const Key('m-name'), controller: name, maxLength: 40, decoration: InputDecoration(labelText: tr('Name'), hintText: 'name, e.g. Store', counterText: '')),
        const SizedBox(height: 8),
        TextField(key: const Key('m-url'), controller: url, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: tr('Link'), hintText: 'https://…')),
        const SizedBox(height: 14),
        SegmentedButton<String>(
          key: const Key('m-status'),
          showSelectedIcon: false,
          segments: const [ButtonSegment(value: 'live', label: Text('Live')), ButtonSegment(value: 'off', label: Text('Off'))],
          selected: {status},
          onSelectionChanged: (v) => setState(() => status = v.first),
        ),
        const SizedBox(height: 16),
        if (!isNew && m!['key'] != 'mechanical' && m['status'] != 'live')
          OutlinedButton.icon(
            key: const Key('m-del'),
            style: OutlinedButton.styleFrom(foregroundColor: C.bad),
            onPressed: busy ? null : _delete,
            icon: const Icon(Icons.delete_outlined),
            label: const Text('Delete'),
          ),
        const SizedBox(height: 10),
        const Text('A module shows on the dashboard only when it is Live and has its link. A module that is Off can be deleted (not Mechanical).', style: TextStyle(fontSize: 13, color: C.muted)),
      ]),
    );
  }
}
