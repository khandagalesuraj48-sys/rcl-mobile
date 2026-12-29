/* THE MENU OF HR (☰) – THE DESIGN OF 3.214.0 AGAIN (3.265.0, 28-12-2026 – his words: "adhi apan app madeh 3 line war clik kel ki design change keli ti adhi hoti tashi return anaychi aahe"): the navy head with the
 * bridge, My documents · Company policies, Company's round signs, Settings, Sign out. It replaces the light cards of 3.261.0.
 *   ONE THING, ONE PLACE stays: My team, his work of today and the module change are on Home; the network's line is only here and only for the Super Admin.
 *   HrMeTab · NetRow · UpdateRow → AppUpdateScreen (the version, what came with it, check now, Google Play's auto-update) */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../core/cheer.dart';
import '../core/attend_remind.dart' show AttendRemind;
import '../core/ds.dart';
import '../core/hr_cache.dart';
import '../core/hr_track.dart' show HrTrack;
import '../core/iphone.dart' show onIphone;
import '../core/play_update.dart' show PlayHas, onPlay, playLook;
import '../core/update.dart';
import '../core/whats_new.dart' show NewsScreen, newsList;
import '../ui/hr_look.dart' show countBadge;
import '../ui/hr_skin.dart';
import '../ui/scope.dart';
import '../ui/set_list.dart';
import '../ui/sys_bars.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import '../ui/widgets.dart' as yes show ask;
import '../ui/motion.dart' show Bounce;
import '../ui/net_chip.dart' show showNetSheet, netRowWords;
import '../core/net.dart' show NetMonitor;
import '../core/hr_cats.dart';
import 'attend_alerts.dart' show AttendAlertsScreen;
import 'attend_reqs.dart' show HrAsk;
import 'attendance.dart' show hrModule, hrSite;
import 'consent_gate.dart' show showConsent;
import 'hr_me.dart' show AccountScreen, CompanyPoliciesScreen, LanguageScreen, MyDetailsScreen, hrFace;
import 'att_policy.dart' show AttPolicyScreen;
import 'hr_more.dart' show NewEmployeesScreen, kHrOut;
import 'hr_office.dart' show OurTeamScreen, ReleasePhoneScreen, TransfersScreen;
import 'lion_ask.dart' show LionAskRow;
import 'my_assets.dart' show MyAssetsScreen;
import 'play_rows.dart';
import 'cheer_screens.dart' show BdaysScreen, PostsScreen;
import 'small_mobile.dart' show SmallMobileScreen;

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// (3.214.0) THE MENU – what was "Me" – opened by the bar's ☰ (his pick "G" of 14-12-2026, then his own picture: "ha three line war click
/// kel ki same as it is ani ajun normal premium krta yeil ka" → Menu_premium, approved: "yess"). Full screen: a navy head (graphite in the
/// dark) with a bridge drawn in thin gold lines, his photo, name, designation · code and site, "My details"; My documents and Company
/// policies as two cards over the head's edge; Company as round signs of one size; Settings as rows; Sign out. Every page it opens, every
/// check and every server action as before – only the look. Gone from it (his picture): the profile's % bar and the person he reports to.
class HrMeTab extends StatelessWidget {
  const HrMeTab({super.key, required this.mine, required this.day, required this.ask, required this.onDocs, required this.onPhoto, required this.reload, this.onboarding, this.onOnboard, this.hasTeam = false, this.inErp = false, this.onClose, this.docsLine = '', this.docsGood = true, this.small = const {}, this.work = const {}});

  /// (3.269.0) rcl-hr myQuick `onboarding` – null: he has nothing to do with it
  final Map? onboarding;
  final VoidCallback? onOnboard;

  /// (3.269.0) people report to him: Birthdays stand in My team, not here
  final bool hasTeam;

  /// (3.115.0) inside the full app: what belongs to the whole app stays in the ERP's own Me
  final bool inErp;
  final Map<String, dynamic>? mine, day;
  final HrAsk ask;
  final VoidCallback onDocs;

  /// he takes or chooses his photo; true when a new one was set
  final Future<bool> Function() onPhoto;
  final Future<void> Function() reload;

  /// (3.214.0) ✕ of the menu – back to the page he was on
  final VoidCallback? onClose;

  /// (3.214.0) where his papers stand, in Home's own words ("All verified", "2 to verify", "1 missing") – and whether that is all well
  final String docsLine;
  final bool docsGood;

  /// (3.258.0) rcl-hr myQuick `small`: { may, mark } – who fills the attendance of the people without the app; {} = an HR server of before / not his
  final Map small;

  /// (3.262.0) rcl-hr myWork { brief }: he has a team whose work is asked, or the morning's page is his – his own work of today stands on Home (My task)
  final Map work;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context), e = (mine?['employee'] as Map?) ?? (day?['employee'] as Map?) ?? const {};
    final name = '${e['name'] ?? s.name}', role = '${e['designation'] ?? ''}'.isNotEmpty ? '${e['designation']}' : HrCats.name('${e['category'] ?? ''}');
    final miss = ((mine?['docs'] as Map?)?['missing'] as List? ?? const []).length;
    final code = '${e['code'] ?? ''}';
    final pend = (mine?['policies'] as Map?)?['pending'], pol = pend is num && pend > 0 ? pend.toInt() : 0;
    final lang = switch (LangScope.of(context).code) { 'mr' => 'मराठी', 'hi' => 'हिन्दी', _ => 'English' };
    void open(Widget page) => Navigator.of(context).push(hrRoute<void>(page));
    final dark = sk.dark, top = MediaQuery.paddingOf(context).top;
    final site = hrSite(s)?.name ?? s.siteName;

    // ---- THE HEAD: navy (graphite in the dark), the bridge, who he is, "My details" – and the two cards over its edge
    final head = Stack(children: [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        bottom: 78, // (the cards stand 34 px over the head's edge)
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
            gradient: RadialGradient(
              center: const Alignment(1, -1),
              radius: 1.3,
              colors: dark ? const [Color(0xFF3A3328), Color(0xFF201F1D), Color(0xFF151517)] : const [Color(0xFF23386A), Color(0xFF14264D), Color(0xFF0C1A36)],
              stops: const [0, .45, 1],
            ),
          ),
          child: Stack(children: [
            Positioned(right: -6, bottom: 6, child: CustomPaint(key: const Key('me-bridge'), size: const Size(210, 190), painter: _Bridge(dark ? const Color(0xFFC8A664) : const Color(0xFFDDAD40), dark ? .55 : .9))),
            Positioned(left: 0, right: 0, bottom: 0, height: 1, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [const Color(0x00DDAD40), (dark ? const Color(0xFFC8A664) : const Color(0xFFDDAD40)).withValues(alpha: .7), const Color(0x00DDAD40)])))),
          ]),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, top + 14, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const SizedBox(width: 4),
            Expanded(child: Text('Menu', mr: 'Menu', style: const TextStyle(fontFamily: 'Montserrat', fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white))),
            if (onClose != null)
              GestureDetector(
                key: const Key('me-close'),
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x1FFFFFFF), border: Border.all(color: const Color(0x2EFFFFFF))),
                  child: Icon(Icons.close_rounded, size: 20, color: Colors.white, semanticLabel: _t('Close the menu', 'Menu बंद करा')),
                ),
              ),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            const SizedBox(width: 4),
            // (3.109.0) his own photo – a touch sets it
            GestureDetector(
              key: const Key('me-face'),
              behavior: HitTestBehavior.opaque,
              onTap: onPhoto,
              child: Container(
                width: 76,
                height: 76,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: dark ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFDCC48E), Color(0xFFC2A162), Color(0xFF93773D)]) : Sk.goldFill,
                  boxShadow: const [BoxShadow(color: Color(0x8C000000), blurRadius: 22, spreadRadius: -8, offset: Offset(0, 10))],
                ),
                child: Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: dark ? const Color(0xFF1D1C1A) : const Color(0xFF0F1F3D), width: 2)),
                  child: hrFace(name, '${mine?['photo'] ?? ''}', size: 67, radius: 34, bg: const Color(0xFF14224A), ink: const Color(0xFFF3D889), letters: 24),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(name, key: const Key('me-name'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white, height: 1.15)),
                if (role.isNotEmpty || code.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(children: [
                      if (role.isNotEmpty) m.Text(role, key: const Key('me-role'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: dark ? const Color(0xFFD2BF8F) : const Color(0xFFD6C38F))),
                      if (role.isNotEmpty && code.isNotEmpty) m.Text(' · ', style: TextStyle(fontSize: 12.5, color: dark ? const Color(0xFFD2BF8F) : const Color(0xFFD6C38F))),
                      if (code.isNotEmpty) m.Text(code, key: const Key('me-code'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: dark ? const Color(0xFFD2BF8F) : const Color(0xFFD6C38F))),
                    ]),
                  ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.fromLTRB(7, 3, 10, 3),
                  decoration: BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(99), border: Border.all(color: const Color(0x1FFFFFFF))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.location_on_rounded, size: 12, color: dark ? const Color(0xFFC8A664) : const Color(0xFFDDAD40)),
                    const SizedBox(width: 4),
                    Flexible(child: m.Text(site, key: const Key('me-site-name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFFC7CEE4)))), // (3.141.0) his HR site
                  ]),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          // MY DETAILS – where he fills what is his (3.200.0)
          Padding(padding: const EdgeInsets.only(left: 4), child: GestureDetector(
            key: const Key('me-details'),
            behavior: HitTestBehavior.opaque,
            onTap: () => open(MyDetailsScreen(mine: mine, day: day, onPhoto: onPhoto, ask: ask)),
            child: Bounce(
              to: .95,
              child: Container(
                height: 44,
                padding: const EdgeInsets.fromLTRB(16, 0, 14, 0),
                decoration: BoxDecoration(
                  gradient: dark ? null : Sk.goldFill,
                  color: dark ? const Color(0x1AC8A664) : null,
                  borderRadius: BorderRadius.circular(22),
                  border: dark ? Border.all(color: const Color(0x8CC8A664)) : null,
                  boxShadow: dark ? null : const [BoxShadow(color: Color(0xB3DDAD40), blurRadius: 20, spreadRadius: -10, offset: Offset(0, 10))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('My details', mr: 'माझी माहिती', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: dark ? const Color(0xFFE9D7A8) : Sk.goldInk)),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 16, color: dark ? const Color(0xFFE9D7A8) : Sk.goldInk),
                ]),
              ),
            ),
          )),
          const SizedBox(height: 26),
          // MY DOCUMENTS · COMPANY POLICIES – one size, over the head's edge; a red count where something waits for him
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: _card(
                  key: 'me-docs',
                  mark: _Mark.docs,
                  en: 'My documents',
                  mr: 'माझी कागदपत्रे',
                  line: docsLine,
                  good: docsGood,
                  count: miss,
                  onTap: onDocs,
                ),
              ),
              const SizedBox(width: 10),
              // (3.135.0, rcl-hr step 15) the company's policies: he reads and accepts the version in force himself
              Expanded(
                child: _card(
                  key: 'me-policies',
                  mark: _Mark.policies,
                  en: 'Company policies',
                  mr: 'Company policies',
                  line: pol > 0 ? _t('$pol to accept', '$pol accept करायच्या') : _t('All accepted', 'सर्व accept'),
                  good: pol == 0,
                  quiet: pol > 0,
                  count: pol,
                  onTap: () async {
                    await Navigator.of(context).push(hrRoute<void>(CompanyPoliciesScreen(ask: ask)));
                    await reload();
                  },
                ),
              ),
            ]),
          ),
        ]),
      ),
    ]);

    // ---- COMPANY: round signs, all of one size and one text size. (3.139.0) "My team / Our team" asks which when people report to him;
    // (3.160.0, rcl-hr step 21) New employees · Transfers · Release phone for who has HR's office (the server refuses what he may not do)
    final office = hrModule(s)?.key == 'hr';
    final co = <Widget>[
      _round('me-ourteam', Icons.groups_outlined, false, 'Our team', 'आपली टीम', () => open(OurTeamScreen(ask: ask))), // (My team: Home)
      _round('me-assets', Icons.devices_other_rounded, false, 'My assets', 'माझ्या वस्तू', () => open(MyAssetsScreen(ask: ask))), // (3.258.0) the company's things with him
      if (small['may'] == true) _round('me-small', Icons.phone_android_rounded, true, 'Small mobile', 'Small mobile', () => open(SmallMobileScreen(ask: ask, canMark: small['mark'] == true))),
      // (3.269.0 – his words: "quick action madhle smart onboarding he menu madhe jail") only for whom rcl-hr myQuick says it
      if (onboarding != null) _round('me-onb', Icons.how_to_reg_outlined, true, 'Smart Onboarding', 'Smart Onboarding', onOnboard ?? () {}, n: onboarding!['count'] is num ? (onboarding!['count'] as num).toInt() : 0),
      if (office) _round('me-newemp', Icons.person_add_alt_1_outlined, true, 'New employees', 'नवीन employees', () => open(NewEmployeesScreen(ask: ask))),
      if (office) _round('me-transfers', Icons.swap_horiz_rounded, false, 'Transfers', 'Transfers', () => open(TransfersScreen(ask: ask))),
      if (office) _round('me-phones', Icons.phonelink_lock_outlined, true, 'Release phone', 'Phone release', () => open(ReleasePhoneScreen(ask: ask))),
    ];

    // ---- SETTINGS: one card of rows
    final rows = <Widget>[
      // (3.265.0 – his words: "jr network ms disnare ek floting aahe … three line madhe ghal te konaalch nahi disnar only super admin") the network – nowhere else in the app
      if (s.superAdmin) const NetRow(),
      if (Cheer.i.on && !hasTeam) _row('me-bdays', Icons.cake_outlined, 'Birthdays', 'वाढदिवस', value: Cheer.i.today.isEmpty ? '' : '${Cheer.i.today.length}', onTap: () => open(BdaysScreen(ask: ask))), // (3.265.0)
      if (Cheer.i.mayPost) _row('me-posts', Icons.campaign_outlined, 'Message to everybody', 'सगळ्यांना संदेश', onTap: () => open(PostsScreen(ask: ask))),
      _row('me-attpolicy', Icons.rule_rounded, 'Leave & attendance policy', 'रजा व हजेरी नियम', onTap: () => open(AttPolicyScreen(ask: ask))),      // (3.251.0)
      if (AttendRemind.alerts) _row('me-alerts', Icons.notifications_active_outlined, 'Attendance alerts', 'हजेरीची आठवण', onTap: () => open(const AttendAlertsScreen())), // (3.256.0) only where HR switched the reminder ON
      _row('me-lang', Icons.language_rounded, 'Language', 'भाषा', value: lang, onTap: () => open(const LanguageScreen())),
      if (!inErp) _row('me-account', Icons.lock_outline_rounded, 'E-mail & password', 'E-mail व password', onTap: () => open(const AccountScreen())),
      // (20-11-2026) the app's terms / location notice and the Privacy Policy – always reachable; "Allow" again from here
      _row('me-privacy', Icons.shield_outlined, 'Privacy', 'Privacy', onTap: () => showConsent(context)),
      // (3.200.0 – "check update last update he ekatch kr") the version, the last update, the check – one row now
      const UpdateRow(),
    ];

    final outRed = dark ? const Color(0xFFFF7A70) : const Color(0xFFC22A1B);
    Widget out(String key, String en, String mr, Future<void> Function() go) => GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: go,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: dark ? const Color(0x55FF7A70) : const Color(0xFFF5CFCB))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.logout_rounded, size: 19, color: outRed),
              const SizedBox(width: 9),
              Text(en, mr: mr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: outRed)),
            ]),
          ),
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SysBars.on(darkTop: true, darkBottom: dark),
      child: Container(
        decoration: BoxDecoration(color: dark ? sk.bg : null, gradient: dark ? null : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF6F7FB), Color(0xFFF1F3F8)])),
        child: RefreshIndicator(
          onRefresh: reload,
          edgeOffset: top,
          child: ListView(key: const Key('me-page'), padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
            KeyedSubtree(key: const Key('me-card'), child: Padding(padding: const EdgeInsets.only(bottom: 0), child: head)),
            _part('Company', 'कंपनी'),
            Container(
              key: const Key('me-company'),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
              decoration: _boxOf(),
              // four signs a line – one size, however many
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var r = 0; r < co.length; r += 4) ...[
                  if (r > 0) const SizedBox(height: DS.s2),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (var i = r; i < r + 4; i++) Expanded(child: i < co.length ? co[i] : const SizedBox())]),
                ],
              ]),
            ),
            _part('Settings', 'Settings'),
            Container(
              key: const Key('me-settings'),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              clipBehavior: Clip.antiAlias,
              decoration: _boxOf(),
              child: Column(children: [
                // (3.215.0, 14-12-2026) Ask Lion – only when the Portal says Lion Ask is on for him (lion_ask.dart)
                LionAskRow(
                    row: (tap) => Column(mainAxisSize: MainAxisSize.min, children: [
                          _row('me-ask', Icons.auto_awesome_outlined, 'Ask Lion', 'Lion ला विचारा', onTap: tap),
                          Divider(height: 1, thickness: 1, color: dark ? const Color(0x0FFFFFFF) : const Color(0xFFECEFF5)),
                        ])),
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: dark ? const Color(0x0FFFFFFF) : const Color(0xFFECEFF5)),
                  rows[i],
                ],
              ]),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              // (3.161.0, asked: "hr madhun sign out mhanje hr only") a person with the ERP and HR: HR's own sign-out – the HR sign-in ends,
              // the ERP stays; HR opens again only with his password or a code (hr_more.dart HrSignIn)
              child: inErp
                  ? out('me-hr-out', 'Sign out of HR', 'HR मधून sign out', () async {
                      if (!await yes.ask(context, 'Sign out of HR?', _t('Only HR is closed – the ERP stays open. To open HR again you give your password or a code.', 'फक्त HR बंद होईल – ERP चालू राहील. HR परत उघडायला password किंवा code द्यावा लागेल.'), yes: 'Sign out of HR', danger: true)) return;
                      // (3.197.0 – "Sign Out must immediately stop the attendance tracking service and remove the notification") his place for
                      // HR stops first (Android's mark goes at once); what waits stays on the phone under his name
                      try {
                        await HrTrack.i.stop(send: false).timeout(const Duration(seconds: 4));
                        await AttendRemind.none().timeout(const Duration(seconds: 2)); // (3.256.0) his reminders too
                      } catch (_) {/* signing out never waits for it */}
                      final mod = hrModule(s);
                      if (mod != null) await s.api.hrEnd(mod.url);
                      await s.api.keep.write(kHrOut, '1');
                      HrCache.clear();
                      if (context.mounted) Navigator.of(context).pop();
                    })
                  : out('me-out', 'Sign out', 'Sign out', () async {
                      if (await yes.ask(context, 'Sign out?', _t('You will be signed out of the app.', 'App मधून sign out होईल.'), yes: 'Sign out', danger: true)) await s.signOut();
                    }),
            ),
          ]),
        ),
      ),
    );
  }
}

/// (3.214.0) the box of a part of the menu – white with a fine line (graphite in the dark)
BoxDecoration _boxOf({double radius = 20}) => BoxDecoration(
      color: sk.card,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: sk.dark ? const Color(0x12FFFFFF) : const Color(0xFFE8EBF3)),
      boxShadow: [BoxShadow(color: sk.dark ? const Color(0x99000000) : const Color(0x590F1F3D), blurRadius: 24, spreadRadius: -18, offset: const Offset(0, 10))],
    );

/// The name of a part of the menu ("Company", "Settings").
Widget _part(String en, String mr) => Padding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 10), child: Text(en, mr: mr, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)));

enum _Mark { docs, policies }

/// (3.214.0) My documents / Company policies: its sign, its name, where it stands; a red count at its corner
Widget _card({required String key, required _Mark mark, required String en, required String mr, required String line, required bool good, bool quiet = false, int count = 0, required VoidCallback onTap}) {
  final dark = sk.dark;
  final green = dark ? const Color(0xFF9DB4F5) : const Color(0xFF17295B), amber = dark ? const Color(0xFFE0B25A) : const Color(0xFFB7791F);
  final c = quiet ? sk.faint : (good ? green : amber);
  return GestureDetector(
    key: Key(key),
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Bounce(
      to: .96,
      child: Container(
        constraints: const BoxConstraints(minHeight: 112),
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
        decoration: _boxOf(),
        child: Stack(clipBehavior: Clip.none, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: 38, height: 34, child: CustomPaint(painter: _MarkPaint(mark, dark))), // (a size of its own: the two cards are measured together)
            const SizedBox(height: 14),
            Text(en, mr: mr, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.2)),
            if (line.isNotEmpty) ...[
              const SizedBox(height: 3),
              Row(children: [
                if (good && !quiet) ...[Icon(Icons.check_circle_outline_rounded, size: 13, color: c), const SizedBox(width: 4)],
                Flexible(child: m.Text(line, key: Key('$key-st'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: c))),
              ]),
            ],
          ]),
          if (count > 0)
            Positioned(
              right: -2,
              top: -4,
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFE5484D), borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x59E5484D), blurRadius: 10, offset: Offset(0, 4))]),
                child: m.Text('$count', key: Key('$key-n'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white, height: 1)),
              ),
            ),
        ]),
      ),
    ),
  );
}

/// (3.214.0) a round sign of Company: one size, one text size, the name on two lines at most
Widget _round(String key, IconData icon, bool gold, String en, String mr, VoidCallback onTap, {int n = 0}) {
  final dark = sk.dark;
  return GestureDetector(
    key: Key(key),
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Bounce(
      to: .94,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: dark
                ? null
                : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gold ? const [Color(0xFFFFFBF0), Color(0xFFFBF1D8)] : const [Color(0xFFF7F9FD), Color(0xFFEAF0FA)]),
            color: dark ? (gold ? const Color(0xFF2B2720) : const Color(0xFF26262A)) : null,
            border: Border.all(color: dark ? (gold ? const Color(0x40C8A664) : const Color(0x14FFFFFF)) : (gold ? const Color(0xFFF3E5BF) : const Color(0xFFE3E9F4))),
          ),
          child: Icon(icon, size: 24, color: dark ? (gold ? const Color(0xFFD9BE7E) : const Color(0xFFC9CDD6)) : (gold ? const Color(0xFFA9741A) : const Color(0xFF0F1F3D))),
        ),
          if (n > 0) Positioned(right: -3, top: -3, child: countBadge(n, key: Key('$key-n'))),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 30, // (two lines of every name: the signs stand in one line, the names of one size)
          child: Text(en, mr: mr, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: sk.ink, height: 1.2)),
        ),
      ]),
    ),
  );
}

/// (3.214.0) a row of Settings: its sign, its name, a small word of where it stands, ›
Widget _row(String key, IconData icon, String en, String mr, {String value = '', VoidCallback? onTap}) {
  final dark = sk.dark;
  return GestureDetector(
    key: Key(key),
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.fromLTRB(16, 8, 14, 8),
      child: Row(children: [
        Icon(icon, size: 20, color: dark ? const Color(0xFFC9CDD6) : const Color(0xFF0F1F3D)),
        const SizedBox(width: 13),
        Expanded(child: Text(en, mr: mr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: sk.ink))),
        if (value.isNotEmpty) ...[
          const SizedBox(width: 8),
          Flexible(child: m.Text(value, key: Key('$key-st'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: sk.faint))),
        ],
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, size: 18, color: dark ? const Color(0xFF6F6F78) : const Color(0xFFB3B9C9)),
      ]),
    ),
  );
}

/// (3.214.0) a cable-stayed bridge in thin gold lines – the company builds roads and bridges (the approved picture's own drawing)
class _Bridge extends CustomPainter {
  const _Bridge(this.c, this.a);
  final Color c;
  final double a;

  @override
  void paint(Canvas canvas, Size size) {
    Paint p(double w, double o) => Paint()
      ..color = c.withValues(alpha: (o * a).clamp(0.0, 1.0))
      ..strokeWidth = w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void l(double x1, double y1, double x2, double y2, Paint q) => canvas.drawLine(Offset(x1, y1), Offset(x2, y2), q);
    l(2, 170, 210, 150, p(1.6, .85)); // the deck
    l(2, 174, 210, 156, p(.8, .55));
    final big = p(2, .95);
    l(150, 22, 142, 168, big); // the big pylon
    l(158, 22, 162, 166, big);
    l(148, 60, 160, 60, p(1.2, .8));
    final small = p(1.5, .8);
    l(88, 82, 84, 174, small); // the small pylon
    l(93, 82, 95, 173, small);
    final cb = p(.7, .75);
    for (final (y, x) in const [(30.0, 104.0), (36.0, 114.0), (42.0, 124.0), (48.0, 133.0)]) {
      l(152, y, x, 162 - (y - 30) / 6, cb);
    }
    for (final (y, x) in const [(30.0, 204.0), (36.0, 196.0), (42.0, 188.0), (48.0, 180.0)]) {
      l(156, y, x, 152 + (y - 30) / 6, cb);
    }
    final cs = p(.6, .6);
    for (final (y, x) in const [(88.0, 56.0), (94.0, 64.0), (100.0, 72.0)]) {
      l(90, y, x, 169 - (y - 88) / 6, cs);
    }
    for (final (y, x) in const [(88.0, 122.0), (94.0, 114.0), (100.0, 107.0)]) {
      l(92, y, x, 162 + (y - 88) / 6, cs);
    }
    final pier = p(.8, .5);
    for (final (x, y) in const [(30.0, 168.0), (50.0, 166.0), (70.0, 164.0), (190.0, 152.0)]) {
      l(x, y, x, y + 14, pier);
    }
    canvas.drawPath(Path()..moveTo(0, 184)..cubicTo(30, 180, 60, 182, 90, 178)..cubicTo(120, 174, 150, 172, 210, 168), p(.6, .35));
  }

  @override
  bool shouldRepaint(_Bridge o) => o.c != c || o.a != a;
}

/// (3.214.0) the two-tone signs of My documents (a folder with a paper) and Company policies (a paper with a shield)
class _MarkPaint extends CustomPainter {
  const _MarkPaint(this.mark, this.dark);
  final _Mark mark;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = dark ? const Color(0xFFC9CDD6) : const Color(0xFF0F1F3D), gold = dark ? const Color(0xFFC8A664) : const Color(0xFFC9960A);
    final paper = dark ? const Color(0xFF26262A) : Colors.white, soft = dark ? const Color(0x33C8A664) : const Color(0xFFFBF1D8);
    Paint st(Color c, double w) => Paint()
      ..color = c
      ..strokeWidth = w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Paint fill(Color c) => Paint()..color = c;
    if (mark == _Mark.docs) {
      final back = Path()..moveTo(12, 20)..lineTo(12, 6)..lineTo(25, 6)..lineTo(30, 11)..lineTo(30, 20);
      canvas.drawPath(back, fill(soft));
      canvas.drawPath(back, st(gold, 1.8));
      canvas.drawLine(const Offset(15, 11), const Offset(24, 11), st(gold, 1.5));
      canvas.drawLine(const Offset(15, 15), const Offset(23, 15), st(gold, 1.5));
      final folder = Path()
        ..moveTo(3, 12)
        ..lineTo(13, 12)
        ..lineTo(16, 15)
        ..lineTo(35, 15)
        ..lineTo(35, 30)
        ..arcToPoint(const Offset(33, 32), radius: const Radius.circular(2))
        ..lineTo(5, 32)
        ..arcToPoint(const Offset(3, 30), radius: const Radius.circular(2))
        ..close();
      canvas.drawPath(folder, fill(paper));
      canvas.drawPath(folder, st(ink, 2));
    } else {
      final r = RRect.fromRectAndRadius(const Rect.fromLTWH(4, 2, 20, 26), const Radius.circular(3));
      canvas.drawRRect(r, fill(paper));
      canvas.drawRRect(r, st(ink, 2));
      for (final (y, x2) in const [(9.0, 19.0), (13.0, 19.0), (17.0, 15.0)]) {
        canvas.drawLine(Offset(9, y), Offset(x2, y), st(ink, 1.8));
      }
      final shield = Path()
        ..moveTo(27, 15)
        ..lineTo(34, 18)
        ..lineTo(34, 23)
        ..cubicTo(34, 27, 31, 29.5, 27, 31)
        ..cubicTo(23, 29.5, 20, 27, 20, 23)
        ..lineTo(20, 18)
        ..close();
      canvas.drawPath(shield, fill(soft));
      canvas.drawPath(shield, st(gold, 1.8));
      canvas.drawPath(Path()..moveTo(24, 23)..lineTo(26, 25)..lineTo(30, 21), st(gold, 1.8));
    }
  }

  @override
  bool shouldRepaint(_MarkPaint o) => o.mark != mark || o.dark != dark;
}

/// (3.265.0) THE NETWORK – the Super Admin's alone: how the servers answer now; pressed: every server measured apart (the sheet of before).
class NetRow extends StatelessWidget {
  const NetRow({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: NetMonitor.i, builder: (_, __) => _row('me-net', Icons.wifi_tethering_rounded, 'Network', 'Network', value: netRowWords(), onTap: () => showNetSheet(context)));
}

/// (3.112.0, asked 12-11-2026: "attendance app madhe app update check update as kahi nahiye te banaw") The app's version and whether a newer one is there: Google Play is asked for the Play Store's app, never a file of
/// ours; an iPhone: the App Store updates by itself – nothing is asked, so nothing is said to be "up to date".
mixin _Update<T extends StatefulWidget> on State<T> {
  String version = '';
  AppUpdate? found;
  PlayHas? play;
  bool checking = false, known = false;

  @override
  void initState() {
    super.initState();
    appVersion().then((v) {
      if (mounted) setState(() => version = v);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  Future<void> _look() async {
    if (!mounted) return;
    if (onPlay()) {
      final h = await playLook();
      if (mounted) {
        setState(() {
          play = h;
          known = true;
        });
      }
      return;
    }
    if (onIphone()) return;
    final s = SessionScope.read(context), u = await checkUpdate(s.api, beta: s.tester);
    if (mounted) {
      setState(() {
        found = u;
        known = true;
      });
    }
  }

  bool get newer => found != null || play == PlayHas.there || play == PlayHas.ready;

  /// where it stands: the words and their tone
  (String, int) get state => checking
      ? (_t('Checking…', 'तपासत आहे…'), 0)
      : newer
          ? (found != null ? _t('New version ${found!.version}', 'नवीन version ${found!.version}') : _t('New version', 'नवीन version'), 2)
          : known
              ? (_t('Up to date', 'Up to date'), 1)
              : ('', 0);

  Future<void> check() async {
    if (checking) return;
    if (onIphone()) return toast(context, _t('The App Store updates this app automatically.', 'या app चे updates App Store मधून आपोआप येतात.'));
    final s = SessionScope.read(context);
    setState(() => checking = true);
    if (onPlay()) {
      await playCheckNow(context); // (3.165.0) the Play Store's app: Google Play is asked, never a file of ours
      final h = await playLook();
      if (mounted) {
        setState(() {
          checking = false;
          play = h;
          known = true;
        });
      }
      return;
    }
    final u = await checkUpdate(s.api, beta: s.tester);
    if (!mounted) return;
    setState(() {
      checking = false;
      found = u;
      known = true;
    });
    if (u == null) {
      toast(context, _t('You have the newest version.', 'नवीनतम version आहे.'));
    } else {
      await runUpdate(context, u);
    }
  }
}

/// The menu's row "App update" – where it stands; pressed: the page.
class UpdateRow extends StatefulWidget {
  const UpdateRow({super.key});
  @override
  State<UpdateRow> createState() => _UpdateRowState();
}

class _UpdateRowState extends State<UpdateRow> with _Update {
  @override
  Widget build(BuildContext context) => _row('me-update', Icons.system_update_outlined, 'App update', 'App update', value: state.$1, onTap: () async {
        await Navigator.of(context).push(hrRoute<void>(const AppUpdateScreen()));
        await _look();
      });
}

/// APP UPDATE: the version, what came with the last update, whether a newer one is there – and the button that asks (or updates).
class AppUpdateScreen extends StatefulWidget {
  const AppUpdateScreen({super.key});
  @override
  State<AppUpdateScreen> createState() => _AppUpdateScreenState();
}

class _AppUpdateScreenState extends State<AppUpdateScreen> with _Update {
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SysBars.on(darkTop: sk.dark, darkBottom: sk.dark),
        child: SetPage(listKey: const Key('upd-page'), title: 'App update', mr: 'App update', back: 'Menu', backMr: 'Menu', children: [
          SetCard(key: const Key('me-update-card'), children: [
            SetRow('upd-now', Icons.system_update_outlined, SetC.violet, 'Version', 'Version', value: version, arrow: false),
            SetRow('upd-state', newer ? Icons.download_for_offline_outlined : Icons.check_circle_outline_rounded, newer ? SetC.orange : SetC.green, 'Update', 'Update', value: state.$1, tone: state.$2, busy: checking, arrow: false),
            SetRow('me-news', Icons.auto_awesome_outlined, SetC.gold, 'What came with it', 'त्यात काय आले', value: newsList.first.day, onTap: () => Navigator.of(context).push(hrRoute<void>(const NewsScreen()))),
            // the Play Store's app: Google Play's own auto-update – the help
            if (onPlay()) SetRow('me-auto', Icons.autorenew_rounded, SetC.blue, 'Auto update in the Play Store', 'Play Store मध्ये auto update', onTap: () => playAutoHelp(context)),
          ]),
          SetButton('upd-check', newer ? 'Update now' : 'Check now', newer ? 'आता update करा' : 'आता तपासा', onTap: check),
        ]),
      );
}
