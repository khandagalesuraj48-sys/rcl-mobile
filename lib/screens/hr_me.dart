/* "ME" OF A PERSON WITH HR ONLY, and the pages behind it (3.108.0 – the screens he sent back on 12-11-2026; asked: "me madhe
 * employee details astil document upload astil salary slips ani baki je required ahe te … me madhun user lanuadge setting kru
 * shakel marathi ki hindi ki english"):
 *   Me            – who he is (name, code, designation, site), how complete his profile is
 *   My details    – his record to READ: he changes nothing here, the HR office does (PF / bank numbers come masked)
 *   My documents  – the papers expected of him: which are there, which are missing; he attaches one himself (camera, gallery,
 *                   a PDF) and opens his own
 *   Salary slips  – they come here when the HR office starts payroll (nothing is made up before)
 *   My phone      – the phone his attendance is tied to
 *   Language      – English / मराठी / हिन्दी: the whole app in one language
 *   E-mail and password – verify my e-mail, change my password (the Portal's – one for everything)
 * The server (rcl-hr, lib/act_self.js) gives only the record of the employee the sign-in is. */
import 'dart:async' show unawaited;
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:image/image.dart' as img;

import '../core/api.dart' show ApiError;
import '../core/attend_pdf.dart' show payslipPdf;
import '../core/hr_cache.dart';
import '../core/hr_cats.dart';
import '../core/kept_pic.dart';
import '../core/hr_track.dart' show HrTrack;
import '../core/play_update.dart' show onPlay, playLook, PlayHas;
import '../core/update.dart';
import '../core/iphone.dart' show onIphone;
import '../core/whats_new.dart' show NewsScreen, newsList;
import 'play_rows.dart';
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart';
import '../ui/scope.dart';
import '../ui/skeleton.dart' show Skeleton;
import '../ui/sys_bars.dart';
import '../ui/t.dart';
import '../ui/design.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../core/attend_remind.dart' show AttendRemind;
import 'att_policy.dart' show AttPolicyScreen;
import 'attend_alerts.dart' show AttendAlertsScreen;
import 'attach_box.dart' show pickAttFiles;
import 'consent_gate.dart' show lionMay, lionNoWords, showConsent;
import 'attend_reqs.dart' show HrAsk;
import 'attendance.dart' show attendPdfLogo, attendPdfOut, hrModule, hrSite;
import 'email_verify.dart';
import 'team_boss.dart' show changeReportingPerson;
import 'team_tv.dart' show TeamTv, TeamTvHome;
import 'wa_connect.dart';
import 'hr_more.dart';
import 'hr_office.dart';
import 'hr_shell.dart' show initials;
import 'lion_ask.dart' show LionAskRow;
import 'lion_check.dart';
import 'my_docs.dart' show FileViewer, ViewFile, verifyOrAdd;
import 'my_details.dart' show MyProfileSection;
import 'leave.dart' show leaveHero, roadFace;
import 'pay_live.dart' show openMySalary, payTop;
import 'policy_gate.dart' show CompanyPoliciesScreen;
import 'my_assets.dart' show MyAssetsScreen; // (3.258.0)
import 'my_loans.dart' show MyLoansScreen;
import 'small_mobile.dart' show SmallMobileScreen;
import 'team_hist.dart' show TeamHistoryScreen;
export 'my_docs.dart' show MyDocsScreen;
export 'policy_gate.dart' show CompanyPoliciesScreen, PolicyReadScreen;

String _t(String en, String mr) => Lang.i.pair(en, mr);
const kMeSky = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF184833), Color(0xFF277E55), Color(0xFF59B585)], stops: <double>[0, .7, 1]);

/// One line of a list card: a sign in its tile, the title, a small line, › (or nothing).
Widget _li({required Key key, required String sign, IconData? icon, required Color c, required Color soft, required String en, required String mr, String sub = '', Color? ink, bool arrow = true, bool last = false, VoidCallback? onTap}) {
  final (Color fg, Color bg) = sk.tint(c, soft);
  return GestureDetector(
    key: key,
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
      child: Row(children: [
        Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)), child: icon != null ? Icon(icon, size: 19, color: fg) : m.Text(sign, style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w800, color: fg))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(en, mr: mr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ink ?? sk.ink)),
            if (sub.isNotEmpty) m.Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: sk.muted, height: 1.25)),
          ]),
        ),
        if (arrow) Icon(Icons.chevron_right_rounded, size: 20, color: sk.blankInk),
      ]),
    ),
  );
}

/// (3.214.0) THE MENU – what was "Me" – opened by the bar's ☰ (his pick "G" of 14-12-2026, then his own picture: "ha three line war click
/// kel ki same as it is ani ajun normal premium krta yeil ka" → Menu_premium, approved: "yess"). Full screen: a navy head (graphite in the
/// dark) with a bridge drawn in thin gold lines, his photo, name, designation · code and site, "My details"; My documents and Company
/// policies as two cards over the head's edge; Company as round signs of one size; Settings as rows; Sign out. Every page it opens, every
/// check and every server action as before – only the look. Gone from it (his picture): the profile's % bar and the person he reports to.
class HrMeTab extends StatelessWidget {
  const HrMeTab({super.key, required this.mine, required this.day, required this.ask, required this.onDocs, required this.onPhoto, required this.reload, this.inErp = false, this.onClose, this.docsLine = '', this.docsGood = true, this.small = const {}});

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

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context), e = (mine?['employee'] as Map?) ?? (day?['employee'] as Map?) ?? const {};
    final name = '${e['name'] ?? s.name}', role = '${e['designation'] ?? ''}'.isNotEmpty ? '${e['designation']}' : HrCats.name('${e['category'] ?? ''}');
    final miss = ((mine?['docs'] as Map?)?['missing'] as List? ?? const []).length;
    final team = mine?['team'] is num && (mine!['team'] as num) > 0, code = '${e['code'] ?? ''}';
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
      if (team)
        _round('me-team', Icons.groups_outlined, false, 'My team / Our team', 'माझी / आपली टीम', () async {
          final w = await _whichTeam(context);
          if (w == 'mine') open(MyTeamScreen(ask: ask));
          if (w == 'all') open(OurTeamScreen(ask: ask));
        })
      else
        _round('me-ourteam', Icons.groups_outlined, false, 'Our team', 'आपली टीम', () => open(OurTeamScreen(ask: ask))),
      _round('me-assets', Icons.devices_other_rounded, false, 'My assets', 'माझ्या वस्तू', () => open(MyAssetsScreen(ask: ask))), // (3.258.0) the company's things with him
      if (small['may'] == true) _round('me-small', Icons.phone_android_rounded, true, 'Small mobile', 'Small mobile', () => open(SmallMobileScreen(ask: ask, canMark: small['mark'] == true))),
      if (office) _round('me-newemp', Icons.person_add_alt_1_outlined, true, 'New employees', 'नवीन employees', () => open(NewEmployeesScreen(ask: ask))),
      if (office) _round('me-transfers', Icons.swap_horiz_rounded, false, 'Transfers', 'Transfers', () => open(TransfersScreen(ask: ask))),
      if (office) _round('me-phones', Icons.phonelink_lock_outlined, true, 'Release phone', 'Phone release', () => open(ReleasePhoneScreen(ask: ask))),
    ];

    // ---- SETTINGS: one card of rows
    final rows = <Widget>[
      _row('me-attpolicy', Icons.rule_rounded, 'Leave & attendance policy', 'रजा व हजेरी नियम', onTap: () => open(AttPolicyScreen(ask: ask))),      // (3.251.0)
      if (AttendRemind.alerts) _row('me-alerts', Icons.notifications_active_outlined, 'Attendance alerts', 'हजेरीची आठवण', onTap: () => open(const AttendAlertsScreen())), // (3.256.0) only where HR switched the reminder ON
      _row('me-lang', Icons.language_rounded, 'Language', 'भाषा', value: lang, onTap: () => open(const LanguageScreen())),
      if (!inErp) _row('me-account', Icons.lock_outline_rounded, 'E-mail & password', 'E-mail व password', onTap: () => open(const AccountScreen())),
      // (20-11-2026) the app's terms / location notice and the Privacy Policy – always reachable; "Allow" again from here
      _row('me-privacy', Icons.shield_outlined, 'Privacy', 'Privacy', onTap: () => showConsent(context)),
      if (!inErp && s.siteHome) _row('me-mods', Icons.grid_view_rounded, 'Your modules', 'तुमचे modules', value: 'Vehicle · HR', onTap: () => s.pickModule(null)), // (3.173.0) back to the site home
      if (!inErp && s.sites.length > 1) _row('me-site', Icons.swap_horiz_rounded, 'Change site', 'Site बदला', value: s.siteName, onTap: s.pickAnotherSite),
      // (3.200.0 – "check update last update he ekatch kr") the version, the last update, the check – one row now
      _UpdateCard(look: sk.name),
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
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final w in co) Expanded(child: w),
                for (var i = co.length; i < 4; i++) const Expanded(child: SizedBox()), // (one size: a sign is a quarter of the card, however many)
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
                      if (!await _askHrOut(context)) return;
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
                      if (await _askSignOut(context)) await s.signOut();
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
  final green = dark ? const Color(0xFF58D68D) : const Color(0xFF12803F), amber = dark ? const Color(0xFFE0B25A) : const Color(0xFFB7791F);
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
Widget _round(String key, IconData icon, bool gold, String en, String mr, VoidCallback onTap) {
  final dark = sk.dark;
  return GestureDetector(
    key: Key(key),
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Bounce(
      to: .94,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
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

Future<bool> _askHrOut(BuildContext context) => ask(context, 'Sign out of HR?', _t('Only HR is closed – the ERP stays open. To open HR again you give your password or a code.', 'फक्त HR बंद होईल – ERP चालू राहील. HR परत उघडायला password किंवा code द्यावा लागेल.'), yes: 'Sign out of HR', danger: true);

Future<bool> _askSignOut(BuildContext context) => ask(context, 'Sign out?', _t('You will be signed out of the app.', 'App मधून sign out होईल.'), yes: 'Sign out', danger: true);

/// MY DETAILS – read only. (3.153.0, asked 20-11-2026: "my photo my details he weg wegle aahe he ektr kr … my phone he my details
/// madhech ghe") his photo (he takes or chooses it here) on top, then what the HR office has of him, then his phone of attendance.
class MyDetailsScreen extends StatefulWidget {
  const MyDetailsScreen({super.key, required this.mine, this.day, this.onPhoto, this.ask});
  final Map<String, dynamic>? mine, day;
  final Future<bool> Function()? onPhoto;

  /// (3.200.0) HR's own call: his details he fills himself (screens/my_details.dart); null – read only, as before
  final HrAsk? ask;
  @override
  State<MyDetailsScreen> createState() => _MyDetailsScreenState();
}

class _MyDetailsScreenState extends State<MyDetailsScreen> {
  bool _old = false; // an HR server of before (no myProfile): read only, as before

  @override
  Widget build(BuildContext context) {
    final mine = widget.mine, day = widget.day, onPhoto = widget.onPhoto, fill = widget.ask != null && !_old;
    final groups = [for (final g in (mine?['details'] as List? ?? const []).whereType<Map>()) g];
    final missing = [for (final x in ((mine?['complete'] as Map?)?['missing'] as List? ?? const [])) '$x'];
    final e = (mine?['employee'] as Map?) ?? const {}, name = '${e['name'] ?? SessionScope.of(context).name}', has = '${mine?['photo'] ?? ''}'.isNotEmpty;
    final phone = (mine?['phone'] as Map?) ?? const {}, bound = phone['bound'] == true, here = '${day?['phone'] ?? ''}';
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'My details', mr: 'माझी माहिती', height: 100, below: [
        fill
            ? Text('Fill in your details and save them. Code, joining date, department, designation and site – only the HR office.', mr: 'तुमची माहिती भरून Save करा. Code, joining date, department, designation व site – फक्त HR office.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.3, color: sk.onHeadSoft))
            : Text('What the HR office has of you. To change a detail, ask the HR office.', mr: 'HR office कडे तुमची असलेली माहिती. बदलासाठी HR office ला सांगा.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.3, color: sk.onHeadSoft)),
      ]),
      body: ListView(key: const Key('det-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        if (onPhoto != null) ...[
          hrCard(key: const Key('det-photo'), [
            Row(children: [
              hrFace(name, '${mine?['photo'] ?? ''}', size: 64, radius: 32, bg: sk.dark ? sk.blank : const Color(0xFF0F1F3D), border: const Color(0xFFDDAD40), ink: sk.dark ? sk.accent : Colors.white, letters: 21),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('My photo', mr: 'माझा photo', style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
                  m.Text(has ? _t('Shown on your profile', 'तुमच्या profile वर दिसतो') : _t('Take or choose – shown on your profile', 'काढा किंवा निवडा – profile वर दिसेल'), style: TextStyle(fontSize: 12, color: sk.muted, height: 1.3)),
                ]),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                key: const Key('me-photo'),
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  // a new photo: back to Me, where it shows
                  if (await onPhoto() && context.mounted) Navigator.of(context).maybePop();
                },
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), decoration: BoxDecoration(color: sk.accent, borderRadius: BorderRadius.circular(99)), child: m.Text(has ? _t('Change', 'बदला') : _t('Set', 'ठेवा'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: sk.onAccent))),
              ),
            ]),
          ]),
          const SizedBox(height: 12),
        ],
        if (mine == null) hrNote(_t('Your details could not be read – pull down on Me to try again.', 'माहिती वाचता आली नाही – Me वर खाली ओढून पुन्हा करा.')),
        // (3.200.0) he fills his own: what is still his to fill, his parts with Edit, the office's locked / "Pending from HR"
        if (fill && mine != null)
          MyProfileSection(
            call: widget.ask!,
            employee: [for (final r in ((groups.isEmpty ? const {} : groups.first)['rows'] as List? ?? const []).whereType<Map>()) r],
            failed: () {
              if (mounted) setState(() => _old = true);
            },
          ),
        if (!fill && missing.isNotEmpty) ...[hrNote('${_t('Still needed', 'अजून हवे')}: ${missing.join(', ')}', key: const Key('det-missing')), const SizedBox(height: 12)],
        if (!fill) for (final g in groups) ...[
          hrCard(key: Key('det-${g['name']}'), [
            m.Text(tr('${g['name']}'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(height: 6),
            for (final r in (g['rows'] as List? ?? const []).whereType<Map>())
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 5, child: m.Text(tr('${r['label']}'), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.3))),
                  const SizedBox(width: 10),
                  Expanded(flex: 6, child: m.Text('${r['value']}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3))),
                ]),
              ),
          ]),
          const SizedBox(height: 12),
        ],
        if (onPhoto != null)
          hrCard(key: const Key('me-phone'), [
            hrTitle('My phone', 'माझा phone'),
            m.Text(bound ? _t('Registered for attendance', 'हजेरीसाठी नोंदलेला') : _t('No phone registered yet', 'अजून phone नोंदलेला नाही'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.ink)),
            if (bound && '${phone['model'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: m.Text('${phone['model']}', key: const Key('phone-model'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink))),
            if (here == 'this') Padding(padding: const EdgeInsets.only(top: 8), child: stateChip('This phone', 'a')) else if (here == 'other') Padding(padding: const EdgeInsets.only(top: 8), child: stateChip('Another phone', 'x')),
            const SizedBox(height: 8),
            Text(
                bound
                    ? 'Your attendance is marked only from this one phone. Another phone works only after the HR Admin releases this one.'
                    : 'The phone you mark your first attendance with becomes your phone. Afterwards another phone works only after the HR Admin releases it.',
                mr: bound ? 'तुमची हजेरी फक्त या एका phone वरून लागते. HR Admin ने हा सोडल्यावरच दुसरा phone चालतो.' : 'ज्या phone वरून पहिली हजेरी लावाल तो तुमचा phone होतो. नंतर HR Admin ने सोडल्यावरच दुसरा phone चालतो.',
                style: TextStyle(fontSize: 13, color: sk.muted, height: 1.5)),
          ]),
      ]),
    );
  }
}

/// MY DOCUMENTS – (3.198.0) verified by Lion before they are saved: screens/my_docs.dart.

/// (3.137.0, rcl-hr step 17) MY NOTIFICATIONS – what the HR office sent him (the same message may also have gone by WhatsApp or
/// e-mail); the new ones are marked; opening the list marks them seen.
class MyNoticesScreen extends StatefulWidget {
  const MyNoticesScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MyNoticesScreen> createState() => _MyNoticesScreenState();
}

class _MyNoticesScreenState extends State<MyNoticesScreen> {
  List<Map> rows = const [];
  bool loading = true;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = await widget.ask({'action': 'myNotices'});
      if (!mounted) return;
      setState(() {
        rows = (j['rows'] as List? ?? const []).whereType<Map>().toList();
        loading = false;
        err = '';
      });
      if (rows.any((r) => r['seen_at'] == null)) {
        try {
          await widget.ask({'action': 'myNoticeSeen'});
        } catch (_) {/* they stay "new" – nothing else is lost */}
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Notifications', mr: 'सूचना', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('notices-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('notices-err')),
                if (err.isEmpty && rows.isEmpty) InfoLine(_t('No message yet.', 'अजून कोणताही संदेश नाही.'), key: const Key('notices-none')),
                if (rows.isNotEmpty)
                  hrCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), [
                    for (final (i, r) in rows.indexed)
                      Container(
                        key: Key('notice-${r['id']}'),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFFF3F5FA)))),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Padding(padding: const EdgeInsets.only(top: 5, right: 10), child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: r['seen_at'] == null ? const Color(0xFFC22A1B) : Colors.transparent))),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              m.Text('${r['title'] ?? ''}', style: TextStyle(fontSize: 14.5, fontWeight: r['seen_at'] == null ? FontWeight.w700 : FontWeight.w600, color: sk.ink, height: 1.3)),
                              if ('${r['body'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: m.Text('${r['body']}', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.4))),
                              Padding(padding: const EdgeInsets.only(top: 4), child: m.Text(dayName('${r['created_at'] ?? ''}'.length >= 10 ? '${r['created_at']}'.substring(0, 10) : ''), style: TextStyle(fontSize: 11.5, color: sk.faint))),
                            ]),
                          ),
                        ]),
                      ),
                  ]),
              ]),
            ),
    );
  }
}

/// (3.139.0, rcl-hr Phase 6) MY TEAM – a reporting manager's own team (read only): today (in, late, on leave, not marked, off), what
/// waits for him (attendance corrections, leave – approved on their own screens), this month's counts, papers still missing.
/// (3.216.0 – his words of 15-12-2026: "reporting manager … tyanche team che daily attendace baghta yaw") any DAY he chooses
/// (‹ › and the date – never a day to come): each person's IN and OUT with where, late by how much, the day's mark; a count tapped
/// shows only those people; a person tapped opens his last 1, 2 or 3 months (team_hist.dart). rcl-hr `myTeam` { day }.
/// (27-12-2026, rcl-hr step 44) THE DOOR of My team: everybody under him – direct and below – where rcl-hr says the new page is on for him (team_tv.dart); else, and with an HR server of before, the My team of before.
class MyTeamScreen extends StatefulWidget {
  const MyTeamScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MyTeamScreen> createState() => _MyTeamDoorState();
}

class _MyTeamDoorState extends State<MyTeamScreen> {
  late bool old = TeamTv.on == false;
  @override
  Widget build(BuildContext context) => old
      ? MyTeamListScreen(ask: widget.ask)
      : TeamTvHome(
          ask: widget.ask,
          top: true,
          first: HrCache.now('tvHome'),
          whenOff: () {
            if (mounted) setState(() => old = true);
          },
        );
}

/// My team as it was before the chain: who reports to him directly, one day.
class MyTeamListScreen extends StatefulWidget {
  const MyTeamListScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MyTeamListScreen> createState() => _MyTeamListScreenState();
}

class _MyTeamListScreenState extends State<MyTeamListScreen> {
  Map j = const {};
  bool loading = true;
  String err = '', day = '', only = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final of = day, r = await widget.ask({'action': 'myTeam', if (day.isNotEmpty) 'day': day, 'photos': true});
      if (!mounted || of != day) return; // (another day was chosen meanwhile: its own answer comes)
      setState(() {
        j = r;
        day = '${r['day'] ?? r['today'] ?? day}';
        loading = false;
        err = '';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  void _go(String d) {
    final today = '${j['today'] ?? ''}';
    if (d.isEmpty || (today.isNotEmpty && d.compareTo(today) > 0)) return;
    setState(() {
      day = d;
      only = '';
    });
    _load();
  }

  String _shift(int n) {
    final d = DateTime.tryParse('${day}T00:00:00Z');
    return d == null ? '' : d.add(Duration(days: n)).toIso8601String().substring(0, 10);
  }

  Future<void> _pick() async {
    final today = DateTime.tryParse('${j['today'] ?? ''}T00:00:00') ?? DateTime.now(), at = DateTime.tryParse('${day}T00:00:00') ?? today;
    final d = await showDatePicker(context: context, initialDate: at, firstDate: today.subtract(const Duration(days: 366)), lastDate: today);
    if (d != null) _go(d.toIso8601String().substring(0, 10));
  }

  static const _now = {
    'in': ('In', 'आत', 'a'),
    'present': ('Present', 'हजर', 'a'),
    'late': ('Late', 'उशीर', 'w'),
    'half': ('Half day', 'अर्धा दिवस', 'w'),
    'leave': ('On leave', 'रजेवर', 'i'),
    'off': ('Off', 'सुट्टी', 's'),
    'absent': ('Absent', 'गैरहजर', 'x'),
    'not': ('Not marked', 'हजेरी नाही', 'x'),
  };

  Widget _count(String key, String en, String mr, Object? n, Color c) {
    final on = only == key;
    return Expanded(
      child: GestureDetector(
        key: Key('team-count-$key'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => only = on ? '' : key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(color: c.withValues(alpha: on ? .18 : .08), borderRadius: BorderRadius.circular(14), border: Border.all(color: on ? c.withValues(alpha: .7) : Colors.transparent, width: 1.4)),
          child: Column(children: [
            m.Text('${n ?? 0}', style: TextStyle(fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.w800, color: c)),
            FittedBox(fit: BoxFit.scaleDown, child: m.Text(_t(en, mr), maxLines: 1, style: TextStyle(fontSize: 11.5, color: sk.muted))),
          ]),
        ),
      ),
    );
  }

  Widget _dayBar() {
    final today = '${j['today'] ?? ''}', isToday = day == today, d = DateTime.tryParse('${day}T00:00:00Z');
    const wd = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'], wdMr = ['सोमवार', 'मंगळवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार'];
    const mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    Widget arrow(String key, IconData icon, bool can, VoidCallback go) => IconButton(
          key: Key(key),
          onPressed: can ? go : null,
          icon: Icon(icon, size: 26),
          color: sk.ink,
          disabledColor: sk.blankInk,
          style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
        );
    return Container(
      key: const Key('team-daybar'),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: sk.box(radius: 20),
      child: Row(children: [
        arrow('team-day-prev', Icons.chevron_left_rounded, true, () => _go(_shift(-1))),
        Expanded(
          child: GestureDetector(
            key: const Key('team-day'),
            behavior: HitTestBehavior.opaque,
            onTap: _pick,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              m.Text(d == null ? day : '${_t(wd[d.weekday - 1], wdMr[d.weekday - 1])}, ${d.day} ${mon[d.month - 1]} ${d.year}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.calendar_month_rounded, size: 14, color: sk.link),
                const SizedBox(width: 4),
                Text(isToday ? 'Today · choose a day' : 'Choose a day', mr: isToday ? 'आज · दिवस निवडा' : 'दिवस निवडा', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sk.link)),
              ]),
            ]),
          ),
        ),
        if (!isToday)
          TextButton(key: const Key('team-day-today'), onPressed: () => _go(today), child: Text('Today', mr: 'आज', style: TextStyle(fontWeight: FontWeight.w700, color: sk.link))),
        arrow('team-day-next', Icons.chevron_right_rounded, !isToday, () => _go(_shift(1))),
      ]),
    );
  }

  /// (3.258.0 – his words of 26-12-2026: "app madhe in jyani kel tyanche photo pn disu de … out kelel pn photo disu de … previous date che pn bghta yaw") the photo of his IN / of his OUT beside its
  /// time, on every day of the bar above; pressed – full screen, both. No photo (HR's own entry, the camera off for him, older than 90 days, an HR server of before): the time alone, as before.
  Widget _punch(Map p, String k) {
    final url = '${p['${k}_photo'] ?? ''}', c = k == 'in' ? (sk.dark ? const Color(0xFF58D68D) : const Color(0xFF0F7A45)) : (sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFC22A1B));
    final none = Icon(Icons.person_outline_rounded, size: 22, color: sk.faint);
    final time = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      m.Text(k == 'in' ? 'IN' : 'OUT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c, height: 1.2)),
      m.Text('${p[k]}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25)),
    ]);
    if (url.isEmpty) return KeyedSubtree(key: Key('team-$k-${p['code']}'), child: time);
    return GestureDetector(
      key: Key('team-photo-$k-${p['code']}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _photos(p, k),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48,
          height: 48,
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(13)),
          foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: c, width: 1.6)),
          child: Image(image: ResizeImage.resizeIfNeeded(180, null, KeptPic(url, keep: false)), width: 48, height: 48, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => none, frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : none),
        ),
        const SizedBox(width: 7),
        time,
      ]),
    );
  }

  void _photos(Map p, String k) {
    final d = DateTime.tryParse('${day}T00:00:00Z'), on = d == null ? day : '${'${d.day}'.padLeft(2, '0')}-${'${d.month}'.padLeft(2, '0')}-${d.year}';
    final of = [for (final x in const ['in', 'out']) if ('${p['${x}_photo'] ?? ''}'.isNotEmpty) x];
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => FileViewer(
        title: '${p['name'] ?? ''}',
        start: of.indexOf(k) < 0 ? 0 : of.indexOf(k),
        files: [for (final x in of) ViewFile(name: '${x == 'in' ? 'IN' : 'OUT'} ${p[x]}', mime: 'image/jpeg', sub: on, link: () async => '${p['${x}_photo']}')],
      ),
    ));
  }

  Widget _person(Map p, bool last) {
    final small = p['small'] == true && '${p['now']}' == 'not'; // (3.258.0) no app: his day is filled by hand – Menu › Small mobile
    final n = small ? ('Not filled yet', 'अजून भरले नाही', 'w') : _now['${p['now']}'] ?? _now['not']!, late = (p['late_min'] as num?) ?? 0;
    final shots = '${p['in_photo'] ?? ''}${p['out_photo'] ?? ''}'.isNotEmpty;
    final times = [
      if ('${p['in'] ?? ''}'.isNotEmpty) 'IN ${p['in']}',
      if ('${p['out'] ?? ''}'.isNotEmpty) 'OUT ${p['out']}',
    ].join('  ·  ');
    final lateChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: sk.tint(C.amber, C.amberSoft).$2, borderRadius: BorderRadius.circular(8)),
      child: m.Text(_t('$late min late', '$late मि. उशीर'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: sk.tint(C.amber, C.amberSoft).$1)),
    );
    final mo = (p['month'] as Map?) ?? const {};
    return InkWell(
      key: Key('team-${p['code']}'),
      onTap: () => _history(p),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          roadFace('${p['name'] ?? ''}', size: 40),
          const SizedBox(width: 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: m.Text('${p['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink))),
                stateChip(_t(n.$1, n.$2), n.$3),
              ]),
              m.Text(['${p['code'] ?? ''}', '${p['designation'] ?? ''}', if (p['small'] == true) 'Small mobile'].where((x) => x.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: sk.muted)),
              SizedBox(height: shots ? 6 : 5),
              if (shots)
                Wrap(spacing: 14, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if ('${p['in'] ?? ''}'.isNotEmpty) _punch(p, 'in'),
                  if ('${p['out'] ?? ''}'.isNotEmpty) _punch(p, 'out'),
                  if (late > 0) lateChip,
                ])
              else
                Row(children: [
                  Icon(Icons.schedule_rounded, size: 14, color: times.isEmpty ? sk.faint : sk.ink),
                  const SizedBox(width: 5),
                  Flexible(
                    child: m.Text(times.isEmpty ? _t('No IN', 'IN नाही') : times,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: times.isEmpty ? sk.faint : sk.ink)),
                  ),
                  if (late > 0) Padding(padding: const EdgeInsets.only(left: 6), child: lateChip),
                ]),
              if ('${p['place'] ?? ''}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(children: [
                    Icon(Icons.place_rounded, size: 14, color: p['outside'] == true ? C.red : sk.muted),
                    const SizedBox(width: 5),
                    Expanded(child: m.Text('${p['place']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: p['outside'] == true ? C.red : sk.muted))),
                  ]),
                ),
              if ('${p['why'] ?? ''}'.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 3), child: m.Text('${p['why']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted))),
              const SizedBox(height: 4),
              m.Text(
                  _t('this month: ${mo['present'] ?? 0} present · ${mo['absent'] ?? 0} absent · ${mo['late'] ?? 0} late', 'या महिन्यात: ${mo['present'] ?? 0} हजर · ${mo['absent'] ?? 0} गैरहजर · ${mo['late'] ?? 0} उशीर'),
                  style: TextStyle(fontSize: 11.5, color: sk.faint)),
            ]),
          ),
          // (3.226.0 – his words of 16-12-2026, his picture Team_1) ⋮ – Change reporting person · His attendance (history)
          PopupMenuButton<String>(
            key: Key('team-more-${p['code']}'),
            tooltip: _t('More', 'अधिक'),
            icon: Icon(Icons.more_vert_rounded, color: sk.muted),
            color: sk.card,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 220),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (v) => v == 'boss' ? _boss(p) : _history(p),
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                value: 'boss',
                key: Key('team-boss-${p['code']}'),
                child: Row(children: [
                  Icon(Icons.swap_horiz_rounded, size: 20, color: sk.ink),
                  const SizedBox(width: 10),
                  Text('Change reporting person', mr: 'Reporting person बदला', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink)),
                ]),
              ),
              PopupMenuItem<String>(
                value: 'hist',
                key: Key('team-hist-${p['code']}'),
                child: Row(children: [
                  Icon(Icons.calendar_month_rounded, size: 20, color: sk.ink),
                  const SizedBox(width: 10),
                  Text('His attendance (history)', mr: 'त्याची हजेरी (history)', style: TextStyle(fontSize: 14.5, color: sk.ink)),
                ]),
              ),
            ],
          ),
        ]),
      ),
    );
  }

  void _history(Map p) => Navigator.of(context).push(hrRoute<void>(TeamHistoryScreen(ask: widget.ask, id: p['id'], name: '${p['name'] ?? ''}', code: '${p['code'] ?? ''}')));

  /// (3.226.0) his reporting person changed – no approval; he leaves this list at once (rcl-hr teamBossSet; both told by the server)
  Future<void> _boss(Map p) async {
    final r = await changeReportingPerson(context, ask: widget.ask, person: p);
    if (r == null || !mounted) return;
    final to = '${(r['manager'] as Map?)?['name'] ?? ''}';
    donePop(context, _t('Reporting person changed', 'Reporting person बदलला'), detail: _t('${p['name']} now reports to $to – from today.', '${p['name']} आता $to कडे report करतो – आजपासून.'));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final all = (j['people'] as List? ?? const []).whereType<Map>().toList(), c = (j['counts'] as Map?) ?? const {}, w = (j['waiting'] as Map?) ?? const {};
    final isToday = day == '${j['today'] ?? ''}';
    final waits = ((w['attendance'] as num?) ?? 0) + ((w['leave'] as num?) ?? 0);
    final byHand = all.where((p) => p['small'] == true && '${p['now']}' == 'not').length; // (3.258.0) not "Not marked": filled by hand
    num n(String k) => ((c[k] as num?) ?? 0) - (k == 'not' ? byHand : 0);
    // a count tapped: only those people ('in' – everybody who came, late too; 'not' – not marked today, absent on a day gone)
    bool shown(Map p) {
      final s = '${p['now']}';
      return switch (only) { '' => true, 'in' => s == 'in' || s == 'late' || s == 'present' || s == 'half', 'not' => (s == 'not' && p['small'] != true) || s == 'absent', _ => s == only };
    }

    final people = all.where(shown).toList();
    final label = {'in': ('In', 'आत'), 'late': ('Late', 'उशीर'), 'leave': ('On leave', 'रजेवर'), 'not': isToday ? ('Not marked', 'हजेरी नाही') : ('Absent', 'गैरहजर'), 'off': ('Off', 'सुट्टी')}[only];
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'My team', mr: 'माझी टीम', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              // (3.258.0) row by row as he scrolls: a photo is fetched when its row comes, never a whole team's at once
              child: CustomScrollView(key: const Key('team-page'), physics: const AlwaysScrollableScrollPhysics(), slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  sliver: SliverList.list(children: [
                if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('team-err')),
                if (err.isEmpty) ...[
                  _dayBar(),
                  const SizedBox(height: 12),
                  Row(children: [
                    _count('in', isToday ? 'In' : 'Present', isToday ? 'आत' : 'हजर', n('in') + n('late') + n('present') + n('half'), const Color(0xFF0F7A45)),
                    _count('late', 'Late', 'उशीर', n('late'), const Color(0xFF8A5A00)),
                    _count('leave', 'On leave', 'रजेवर', n('leave'), const Color(0xFF1F5FBF)),
                    _count('not', isToday ? 'Not marked' : 'Absent', isToday ? 'हजेरी नाही' : 'गैरहजर', n('not') + n('absent'), const Color(0xFFC22A1B)),
                    _count('off', 'Off', 'सुट्टी', n('off'), const Color(0xFF59647E)),
                  ]),
                  const SizedBox(height: 10),
                  if (label != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Expanded(child: m.Text(_t('Showing: ${label.$1} (${people.length})', 'दाखवत आहे: ${label.$2} (${people.length})'), key: const Key('team-only'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.ink))),
                        TextButton(key: const Key('team-only-x'), onPressed: () => setState(() => only = ''), child: Text('Show all', mr: 'सगळे दाखवा', style: TextStyle(fontWeight: FontWeight.w700, color: sk.link))),
                      ]),
                    ),
                  if (waits > 0 && only.isEmpty)
                    InfoLine(_t('$waits requests of your team wait for your decision.', 'तुमच्या टीमच्या $waits विनंत्या तुमच्या निर्णयाची वाट बघत आहेत.'), key: const Key('team-waiting')),
                  if ((j['papers_missing'] as num? ?? 0) > 0 && only.isEmpty)
                    InfoLine(_t('${j['papers_missing']} of your team still have papers missing.', 'तुमच्या टीममधल्या ${j['papers_missing']} जणांची कागदपत्रं अजून बाकी.'), key: const Key('team-papers')),
                  const SizedBox(height: 4),
                ],
                  ]),
                ),
                if (err.isEmpty) ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: DecoratedSliver(
                      decoration: sk.box(),
                      sliver: SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                        sliver: SliverList.builder(
                          itemCount: people.isEmpty ? 1 : people.length,
                          itemBuilder: (_, i) => people.isEmpty
                              ? Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text('Nobody here.', mr: 'इथे कोणी नाही.', style: TextStyle(fontSize: 13.5, color: sk.faint)))
                              : _person(people[i], i == people.length - 1),
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 16, 40),
                    sliver: SliverToBoxAdapter(
                      child: Text('Tap a person to see his last 1, 2 or 3 months; his three dots – change his reporting person.', mr: 'त्याचे मागचे 1, 2 किंवा 3 महिने पाहण्यासाठी नावावर टॅप करा; त्याचे तीन ठिपके – त्याचा reporting person बदला.', style: TextStyle(fontSize: 12, color: sk.faint)),
                    ),
                  ),
                ],
              ]),
            ),
    );
  }
}

/// (3.136.0, rcl-hr step 16) MY WORK LOCATIONS – "Employee can Sign In / Sign Out at the following locations": the places that count
/// for him today (IN / OUT), and a place given to him that does not count today with why (the HR office's dates, switched off).
class MyPlacesScreen extends StatefulWidget {
  const MyPlacesScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MyPlacesScreen> createState() => _MyPlacesScreenState();
}

class _MyPlacesScreenState extends State<MyPlacesScreen> {
  List<Map> rows = const [];
  bool loading = true;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = await widget.ask({'action': 'myPlaces'});
      if (!mounted) return;
      setState(() {
        rows = (j['places'] as List? ?? const []).whereType<Map>().toList();
        loading = false;
        err = '';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = rows.where((r) => r['counts'] == true).toList(), later = rows.where((r) => r['counts'] != true).toList();
    Widget line(Map r, int i, int n) => Container(
          key: Key('place-${r['id']}'),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: i == n - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFFF3F5FA)))),
          child: Row(children: [
            Icon(Icons.place_rounded, size: 20, color: r['counts'] == true ? const Color(0xFF0F7A45) : sk.faint),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text('${r['name']}', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)),
                if ('${r['why'] ?? ''}'.isNotEmpty) m.Text(_t('Not today – ${r['why']}', 'आज नाही – ${r['why']}'), style: TextStyle(fontSize: 12.5, color: sk.muted)),
              ]),
            ),
            if (r['can_in'] == true) Padding(padding: const EdgeInsets.only(left: 6), child: stateChip('IN', r['counts'] == true ? 'a' : '')),
            if (r['can_out'] == true) Padding(padding: const EdgeInsets.only(left: 6), child: stateChip('OUT', r['counts'] == true ? 'a' : '')),
          ]),
        );
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'My work locations', mr: 'माझी कामाची ठिकाणं', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 3)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('places-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('places-err')),
                if (err.isEmpty && now.isEmpty) InfoLine(_t('No work place counts for you today – ask the HR office.', 'आज तुमच्यासाठी कोणतंही work place नाही – HR office ला सांगा.'), bad: true, key: const Key('places-none')),
                if (now.isNotEmpty) hrCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), [
                  hrTitle('You can sign in / out at', 'येथे sign in / out करता येतं'),
                  for (final (i, r) in now.indexed) line(r, i, now.length),
                ]),
                if (later.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  hrCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), [
                    hrTitle('Given to you – not today', 'तुम्हाला दिलेली – आज नाही'),
                    for (final (i, r) in later.indexed) line(r, i, later.length),
                  ]),
                ],
              ]),
            ),
    );
  }
}

/// SALARY SLIPS – they come from payroll, which the HR office has not started yet: nothing is shown before.
class SalarySlipsScreen extends StatefulWidget {
  const SalarySlipsScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<SalarySlipsScreen> createState() => _SalarySlipsScreenState();
}

/// (3.112.0, rcl-hr step 12) his own salary slips: one card a locked month, the newest first – what was earned, what was
/// deducted, the net pay. Read only; made by the HO HR on the web.
/// (3.232.0 – his words of 17-12-2026: "SALARY CHE APAN ATTENDACE MADEH SHOW KEL AAHE TYALA TITHE NAKO … TE SALARY SLIP AAHE N TYAT GHE ANI SALARY
/// SLIP CH NAME FKT SALARY DE") the page is "Salary": on top his salary of this month so far (rcl-hr myPayLive – the card of 3.228.0, pressed → My
/// salary), then his slips. No salary counted for him (or an HR server of before): the slips as before.
class _SalarySlipsScreenState extends State<SalarySlipsScreen> {
  List<Map> slips = const [];
  Map pay = const {}; // his salary of this month so far – never kept on the phone
  bool payOn = true; // it is being asked (nothing shown yet: its shape)
  Map who = const {}; // (3.119.0) his name and code, as the server says them – the PDF's head
  int making = -1; // which slip's PDF is being made
  bool loading = true;
  String err = '';

  static String get _month => DateTime.now().toUtc().add(const Duration(minutes: 330)).toIso8601String().substring(0, 7);

  @override
  void initState() {
    super.initState();
    // (3.256.0 – his order of 26-12-2026: "Salary फक्त Salary page उघडल्यावर load कर") asked HERE only; opened again in the same opening of the app, what was
    // read is shown at once (memory only) and read again behind
    final p = HrCache.now('payLive'), sl = HrCache.now('mySlips');
    if (p != null) pay = p;
    if (sl != null) _slipsOf(sl);
    _load();
  }

  void _slipsOf(Map<String, dynamic> j) {
    slips = (j['slips'] as List? ?? const []).whereType<Map>().toList();
    who = j['employee'] is Map ? j['employee'] as Map : const {};
    loading = false;
    err = '';
  }

  // (3.232.0) this month's salary so far – asked beside the slips; a fault or an HR server of before: no card (what was shown stays – 3.235.0)
  Future<void> _pay() async {
    try {
      final now = _month, j = await widget.ask({'action': 'myPayLive', 'month': now});
      HrCache.putMem('payLive', j);
      if (mounted) setState(() => pay = j);
    } catch (_) {
      // (an HR server without it, or a fault: no card – what was shown stays)
    } finally {
      if (mounted) setState(() => payOn = false);
    }
  }

  Future<void> _load() async {
    unawaited(_pay());
    final had = slips.isNotEmpty || !loading;
    try {
      final j = await widget.ask({'action': 'mySlips'});
      HrCache.putMem('mySlips', j);
      if (!mounted) return;
      setState(() => _slipsOf(j));
    } on ApiError catch (e) {
      if (mounted && !had) {
        setState(() {
          loading = false;
          err = e.message;
        });
      }
    } catch (_) {
      if (mounted && !had) {
        setState(() {
          loading = false;
          err = 'Something went wrong – please try again.';
        });
      }
    }
  }

  /// (3.119.0, asked 13-11-2026: "Salary slip che Download PDF") this month's slip as a PDF – the slip as the server locked it,
  /// with the company's name and logo, his name, ID and site. Handed to the phone's own "save / share".
  Future<void> _pdf(Map s, int i) async {
    if (making >= 0) return;
    setState(() => making = i);
    try {
      final ses = SessionScope.read(context), name = '${who['name'] ?? ''}'.trim().isEmpty ? ses.name : '${who['name']}'.trim(), code = '${who['code'] ?? ''}'.trim();
      final hs = hrSite(ses) ?? ses.site, company = (hs?.company ?? '').isNotEmpty ? hs!.company : (ses.company.isNotEmpty ? ses.company : 'Salary slip');
      final now = DateTime.now().toUtc().add(const Duration(minutes: 330)).toIso8601String();
      final bytes = await payslipPdf(company: company, site: hs?.name ?? ses.siteName, name: name, code: code, slip: s, logo: await attendPdfLogo(company), made: '${now.substring(8, 10)}/${now.substring(5, 7)}/${now.substring(0, 4)} ${now.substring(11, 16)}');
      await attendPdfOut(bytes, 'Salary_slip_${code.isEmpty ? name : code}_${s['month']}.pdf');
    } catch (_) {
      if (mounted) toast(context, _t('The PDF could not be made – try again.', 'PDF बनली नाही – पुन्हा करा.'));
    }
    if (mounted) setState(() => making = -1);
  }

  static String _rs(Object? v) {
    final n = v is num ? v : num.tryParse('$v') ?? 0, neg = n < 0, t = n.abs().toStringAsFixed(n == n.roundToDouble() ? 0 : 2), p = t.split('.');
    var a = p[0];
    // (the Indian way: 1,23,456)
    if (a.length > 3) {
      final last = a.substring(a.length - 3);
      var rest = a.substring(0, a.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      a = '${parts.join(',')},$last';
    }
    return '${neg ? '−' : ''}₹ $a${p.length > 1 ? '.${p[1]}' : ''}';
  }

  Widget _line(String label, Object? amount, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: m.Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: bold ? sk.ink : sk.muted))),
          m.Text(_rs(amount), style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: color ?? sk.ink)),
        ]),
      );

  Widget _slip(Map s, int i) {
    final good = sk.tint(const Color(0xFF0F7A45), const Color(0xFFE3F7EC)).$1, bad = sk.tint(C.red, C.redSoft).$1;
    final earn = (s['earnings'] as List? ?? const []).whereType<Map>().toList(), ded = (s['deductions'] as List? ?? const []).whereType<Map>().toList();
    // (3.138.0, rcl-hr step 18) the parts of his earned pay (his salary structure) and what the company pays beside it – only when there
    final parts = (s['components'] as List? ?? const []).whereType<Map>().toList(), er = (s['employer'] as List? ?? const []).whereType<Map>().toList();
    Widget small(String en, String mr) => Padding(padding: const EdgeInsets.only(top: 6, bottom: 2), child: m.Text(_t(en, mr), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sk.muted)));
    final daily = '${s['pay_type']}' == 'daily', extra = s['extra_days'] is num ? s['extra_days'] as num : 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: hrCard(key: Key('slip-$i'), [
        Row(children: [
          Expanded(child: m.Text(monthName('${s['month']}'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink))),
          m.Text(_rs(s['net']), key: Key('slip-net-$i'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: good)),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          child: m.Text(
              [
                daily ? _t('${_rs(s['rate'])} a day', 'दिवसाला ${_rs(s['rate'])}') : _t('${_rs(s['rate'])} a month', 'महिन्याला ${_rs(s['rate'])}'),
                _t('${s['pay_days']} days paid', '${s['pay_days']} दिवसांचा पगार'),
                if (extra > 0) _t('$extra extra', '$extra extra'),
              ].join(' · '),
              style: TextStyle(fontSize: 12.5, color: sk.muted)),
        ),
        for (final l in earn) _line('${l['label']}', l['amount']),
        _line(_t('Gross', 'एकूण'), s['gross'], bold: true),
        if (parts.isNotEmpty) ...[
          small('Parts of the earned pay', 'कमावलेल्या पगाराचे भाग'),
          for (final l in parts) _line('${l['label']}', l['amount']),
        ],
        if (ded.isNotEmpty) Divider(height: 14, color: sk.hair),
        for (final l in ded) _line('${l['label']}', l['amount'], color: bad),
        if (ded.isNotEmpty) _line(_t('Total deductions', 'एकूण कपात'), s['total_deductions'], bold: true, color: bad),
        Divider(height: 14, color: sk.hair),
        _line(_t('Net pay', 'हातात येणारा पगार'), s['net'], bold: true, color: good),
        if (er.isNotEmpty) ...[
          Divider(height: 14, color: sk.hair),
          small('Paid by the company beside your pay', 'तुमच्या पगाराशिवाय कंपनीने भरलेले'),
          for (final l in er) _line('${l['label']}', l['amount']),
          if (s['ctc'] is num) _line(_t('Cost to the company', 'कंपनीचा एकूण खर्च (CTC)'), s['ctc'], bold: true),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: Key('slip-pdf-$i'),
            onPressed: making >= 0 ? null : () => _pdf(s, i),
            icon: making == i ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: m.Text(_t('Download PDF', 'PDF घ्या')),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: hrHead(context, sky: kMeSky, title: 'Salary', mr: 'पगार', height: 64),
        body: loading
            ? const SkeletonList(tiles: 0, rows: 4)      // (3.203.0) the shape of the slips while they come
            : ListView(key: const Key('slips-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                if (pay.isEmpty && payOn) ...[Skeleton.box(key: const Key('slips-pay-wait'), height: 150), const SizedBox(height: 16)],
                if (payTop(context, pay, onOpen: () => openMySalary(context, pay, ask: widget.ask)) case final top?) ...[
                  leaveHero(key: const Key('slips-pay'), child: top),
                  const SizedBox(height: 16),
                  if (slips.isNotEmpty) hrTitle('Salary slips', 'पगार पावत्या'),
                ],
                // (3.258.0 – his picture 10: "Salary › Advance & loan")
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const Key('slips-loan'),
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(hrRoute<void>(MyLoansScreen(ask: widget.ask))),
                      child: Ink(
                        decoration: sk.box(),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(children: [Icon(Icons.savings_outlined, size: 22, color: sk.link), const SizedBox(width: 12), Expanded(child: Text('Advance & loan', mr: 'Advance आणि loan', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink))), Icon(Icons.chevron_right_rounded, color: sk.faint)]),
                      ),
                    ),
                  ),
                ),
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [hrNote(err, key: const Key('slips-err')), RetryLink(onRetry: _load)])),
                if (slips.isEmpty && err.isEmpty)
                  hrCard([
                    hrTitle('No salary slip yet', 'अजून पगार पावती नाही'),
                    Text('Your salary slip of a month comes here when the head office has made and locked that month\'s pay.', mr: 'Head office ने त्या महिन्याचा पगार काढून lock केल्यावर तुमची पगार पावती इथे येते.', style: TextStyle(fontSize: 13.5, height: 1.4, color: sk.muted)),
                  ]),
                for (var i = 0; i < slips.length; i++) _slip(slips[i], i),
              ]),
      );
}

/// LANGUAGE – the whole app in one language.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late String pick = Lang.i.code == 'mr' || Lang.i.code == 'hi' ? Lang.i.code : 'en';
  bool busy = false;
  String err = '';

  Future<void> _save() async {
    if (busy) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await SessionScope.read(context).chooseLanguage(pick);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget radio(String code, String own, String en) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            key: Key('lang-$code'),
            behavior: HitTestBehavior.opaque,
            onTap: busy ? null : () => setState(() => pick = code),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: pick == code ? sk.accent : (sk.cardLine ?? Colors.transparent), width: 2), boxShadow: sk.shadow),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    m.Text(own, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)),
                    m.Text(en, style: TextStyle(fontSize: 12, color: sk.muted)),
                  ]),
                ),
                Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: pick == code ? sk.accent : sk.line, width: pick == code ? 7 : 2))),
              ]),
            ),
          ),
        );
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Language', mr: 'भाषा', height: 96, below: [
        Text('The whole app is shown in one language.', mr: 'संपूर्ण app एका भाषेत दिसते.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: sk.onHeadSoft)),
      ]),
      body: ListView(key: const Key('lang-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        radio('en', 'English', 'English'),
        radio('mr', 'मराठी', 'Marathi'),
        radio('hi', 'हिन्दी', 'Hindi'),
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
        const SizedBox(height: 4),
        hrButton('Save', 'Save करा', key: const Key('lang-save'), onTap: _save, busy: busy),
      ]),
    );
  }
}

/// E-MAIL AND PASSWORD – the Portal's: one sign-in for everything.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  Future<void> _password() async {
    final old = TextEditingController(), now = TextEditingController(), again = TextEditingController();
    final ok = await popDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Change password'),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(key: const Key('pw-old'), controller: old, obscureText: true, decoration: InputDecoration(labelText: tr('Current password'))),
          const SizedBox(height: 10),
          TextField(key: const Key('pw-new'), controller: now, obscureText: true, decoration: InputDecoration(labelText: tr('New password'))),
          const SizedBox(height: 10),
          TextField(key: const Key('pw-again'), controller: again, obscureText: true, decoration: InputDecoration(labelText: tr('New password again'))),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(key: const Key('pw-ok'), style: FilledButton.styleFrom(minimumSize: const Size(110, 46)), onPressed: () => Navigator.pop(c, true), child: const Text('Change'))],
      ),
    );
    if (ok != true || !mounted) return;
    if (now.text != again.text) {
      toast(context, 'The two new passwords are not the same.', bad: true);
      return;
    }
    try {
      await SessionScope.read(context).changePassword(old.text, now.text);
      if (mounted) donePop(context, 'Password changed');
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'E-mail and password', mr: 'E-mail आणि password', height: 64),
      body: ListView(key: const Key('acc-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        hrCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), [
          _li(key: const Key('acc-id'), sign: '@', c: sk.accent, soft: const Color(0xFFEEF1F7), en: 'User ID', mr: 'User ID', sub: s.email, arrow: false),
          if (s.mailVerified) _li(key: const Key('acc-verified'), sign: '✓', c: const Color(0xFF0F7A45), soft: const Color(0xFFE3F7EC), en: 'E-mail verified', mr: 'E-mail verify झाला', sub: s.mailLogin, arrow: false),
          if (s.mailCanVerify)
            _li(key: const Key('acc-verify'), sign: '!', c: const Color(0xFF8A5A00), soft: const Color(0xFFFFF3D1), en: 'Verify my e-mail', mr: 'माझा e-mail verify करा', sub: _t('Then you can also sign in with a code by e-mail', 'मग e-mail वरील code ने सुद्धा sign in करता येईल'), onTap: () async {
              await openVerifyEmail(context);
              if (mounted) setState(() {});
            }),
          // (3.167.0) the Portal's WhatsApp assistant – "My HR" people ask about their own attendance there
          if (s.waBot) _li(key: const Key('acc-wa'), sign: 'W', c: const Color(0xFF0F7A45), soft: const Color(0xFFE3F7EC), en: 'Connect WhatsApp', mr: 'WhatsApp जोडा', sub: _t('Ask about your ERP on WhatsApp', 'WhatsApp वर ERP बद्दल विचारा'), onTap: () => openWaConnect(context)),
          _li(key: const Key('acc-pw'), sign: 'P', c: sk.accent, soft: const Color(0xFFEEF1F7), en: 'Change password', mr: 'Password बदला', sub: _t('One password for everything', 'सगळ्यासाठी एकच password'), last: true, onTap: _password),
        ]),
      ]),
    );
  }
}

/// The file as it is sent: a PDF as it is; a photo turned upright, at most 2000 points on its long side, a JPEG.
(Uint8List, String)? docReady(String name, Uint8List raw) {
  if (name.toLowerCase().endsWith('.pdf') || (raw.length > 4 && raw[0] == 0x25 && raw[1] == 0x50 && raw[2] == 0x44 && raw[3] == 0x46)) return (raw, 'application/pdf');
  final im = img.decodeImage(raw);
  if (im == null) return null;
  final up = img.bakeOrientation(im), big = up.width > up.height ? up.width : up.height;
  final fit = big > 2000 ? img.copyResize(up, width: up.width >= up.height ? 2000 : null, height: up.height > up.width ? 2000 : null) : up;
  return (Uint8List.fromList(img.encodeJpg(fit, quality: 85)), 'image/jpeg');
}

/// (3.109.0, asked 12-11-2026: "user swatacha photo pn set karu shakel profile picture") MY PHOTO: he takes or chooses a picture
/// of himself – it is kept as his paper "Photo" (the HR office sees it on his page and in its list). true = set.
Future<bool> setMyPhoto(BuildContext context, HrAsk ask) async {
  final how = await showSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 6), child: Align(alignment: Alignment.centerLeft, child: Text('My photo', mr: 'माझा photo', style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink)))),
        ListTile(key: const Key('photo-camera'), leading: const Icon(Icons.photo_camera_rounded), title: const Text('Take a photo', mr: 'Photo काढा'), onTap: () => Navigator.pop(c, 'camera')),
        ListTile(key: const Key('photo-gallery'), leading: const Icon(Icons.photo_library_rounded), title: const Text('Choose a photo', mr: 'Photo निवडा'), onTap: () => Navigator.pop(c, 'gallery')),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (how == null || !context.mounted) return false;
  try {
    final got = await pickAttFiles(how, 1);
    if (got.isEmpty) return false;
    final f = docReady(got.first.name, got.first.bytes);
    if (f == null || f.$2 != 'image/jpeg') throw ApiError('This is not a picture – take or choose a photo.');
    if (!context.mounted) return false;
    // (24-12-2026) an iPhone: asked once before his photo goes to Lion (it only looks whether it is a photo of a person)
    if (!await lionMay(context)) throw ApiError(lionNoWords(), code: 'nolion');
    final u = await ask({'action': 'myDocUploadUrl', 'kind': 'photo', 'type': f.$2, 'bytes': f.$1.length});
    if (!context.mounted) return false;
    await SessionScope.read(context).api.hrFile('${u['url']}', f.$1, f.$2);
    // (3.198.0) his photo is a paper like the others: Lion verifies it first – not a photo of a person: nothing saved, said at once
    try {
      await verifyOrAdd(ask, {'kind': 'photo', 'path': u['path'], 'bytes': f.$1.length});
    } on ApiError catch (e) {
      if (e.code != 'lion' || e.data['lion'] is! Map) rethrow;
      throw ApiError(lionWord(e.data['lion']), status: e.status, code: 'lion');
    }
    hrFaceForget();
    if (context.mounted) donePop(context, _t('Your photo is set', 'तुमचा photo ठेवला'));
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errText(e), bad: true);
    return false;
  }
}

/// His face: his photo when he has set one (a link of the HR server), else the first letters of his name.
Widget hrFace(String name, String url, {required double size, required double radius, Color bg = const Color(0xFF0F1F3D), Color? border, Color ink = Colors.white, double letters = 15}) {
  final abc = m.Text(initials(name), style: TextStyle(fontFamily: 'Montserrat', fontSize: letters, fontWeight: FontWeight.w800, color: ink));
  // (3.153.0, asked 20-11-2026: "user cha jo image aahe to sarkha blink krt asto … stable nahi rahat, proper circle madhe disat
  // nahi") The HR server gives a NEW link to the same picture at every reading (good for ten minutes): the picture was fetched
  // again each time and the letters showed meanwhile – the blink. The first link of a picture is kept while the app runs, so the
  // picture already on the phone is shown and nothing is fetched twice; a link that no longer works is forgotten (the next
  // reading's link is used). The picture fills the whole circle; the gold ring is drawn over its edge.
  // (3.256.0) kept by its place (core/kept_pic.dart): fetched once, small and sealed on the phone – a new link of the same photo fetches nothing
  return Container(
    width: size,
    height: size,
    foregroundDecoration: border == null ? null : BoxDecoration(borderRadius: BorderRadius.circular(radius), border: Border.all(color: border, width: 2)),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        color: bg,
        alignment: Alignment.center,
        child: url.isEmpty
            ? abc
            : Image(image: KeptPic(url), key: const Key('face-pic'), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => abc, frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : abc),
      ),
    ),
  );
}

/// A new photo was set: the kept faces are let go (the new one has a place of its own).
void hrFaceForget() => unawaited(KeptPic.forget());

/// (3.112.0, asked 12-11-2026: "attendance app madhe app update check update as kahi nahiye te banaw") the app's version and its
/// update. (3.200.0 – his picture of Me: "check update last update he ekatch kr tyat sagle asaw") ONE card: the version, the day of
/// the last update (a touch: what came with it – NewsScreen), whether a newer one is there, "Check now"; the Play Store's app: Google
/// Play is asked, and its auto-update help is in the card too.
class _UpdateCard extends StatefulWidget {
  const _UpdateCard({required this.look});
  final String look;
  @override
  State<_UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends State<_UpdateCard> {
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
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
      final s = SessionScope.read(context), u = await checkUpdate(s.api, beta: s.tester);
      if (mounted) {
        setState(() {
          found = u;
          known = true;
        });
      }
    });
  }

  bool get newer => found != null || play == PlayHas.there || play == PlayHas.ready;

  Future<void> _check() async {
    if (checking) return;
    // (24-12-2026) an iPhone: the App Store updates the app – nothing is asked here, so nothing is said to be "up to date"
    if (onIphone()) return toast(context, _t('The App Store brings the updates of this app by itself.', 'या app चे updates App Store मधून आपोआप येतात.'));
    final s = SessionScope.read(context);
    setState(() => checking = true);
    if (onPlay()) {
      // (3.165.0) the Play Store's app: Google Play is asked, never a file of ours
      await playCheckNow(context);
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

  @override
  Widget build(BuildContext context) {
    // (3.214.0 – the menu of his picture) ONE row of Settings: "App update", under it the version and the last update (a touch: what came
    // with it); at its end where it stands – a touch of the row checks now, and updates when a newer one is there
    final dark = sk.dark, gold = dark ? const Color(0xFFD9BE7E) : const Color(0xFFA9741A), green = dark ? const Color(0xFF58D68D) : const Color(0xFF12803F);
    final (String, Color)? st = checking
        ? (_t('Checking…', 'तपासत आहे…'), sk.muted)
        : newer
            ? (found != null ? _t('New version ${found!.version}', 'नवीन version ${found!.version}') : _t('New version', 'नवीन version'), gold)
            : known
                ? (_t('Up to date', 'Up to date'), green)
                : null;
    final small = TextStyle(fontSize: 11.5, color: sk.faint, height: 1.3);
    return KeyedSubtree(
      key: const Key('me-update-card'),
      child: GestureDetector(
        key: const Key('me-update'),
        behavior: HitTestBehavior.opaque,
        onTap: _check,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.fromLTRB(16, 9, 14, 9),
          child: Row(children: [
            Icon(Icons.download_rounded, size: 20, color: dark ? const Color(0xFFC9CDD6) : const Color(0xFF0F1F3D)),
            const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('App update', mr: 'App update', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: sk.ink)),
                GestureDetector(
                  key: const Key('me-news'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).push(hrRoute<void>(const NewsScreen())),
                  child: m.Text([if (version.isNotEmpty) 'v$version', _t('Last update: ${newsList.first.day}', 'शेवटचे update: ${newsList.first.day}')].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
                ),
                // the Play Store's app: Google Play's own auto-update – the help is here
                if (onPlay())
                  GestureDetector(
                    key: const Key('me-auto'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => playAutoHelp(context),
                    child: m.Text(_t('Auto update in the Play Store ›', 'Play Store मध्ये auto update ›'), style: small.copyWith(color: gold, fontWeight: FontWeight.w600)),
                  ),
              ]),
            ),
            if (st != null) ...[
              const SizedBox(width: 8),
              if (checking)
                Padding(padding: const EdgeInsets.only(right: 6), child: SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: sk.muted)))
              else if (!newer)
                Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.check_circle_outline_rounded, size: 14, color: st.$2))
              else
                Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.download_for_offline_outlined, size: 15, color: st.$2)),
              Flexible(child: m.Text(st.$1, key: const Key('me-update-st'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: st.$2))),
            ],
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 18, color: dark ? const Color(0xFF6F6F78) : const Color(0xFFB3B9C9)),
          ]),
        ),
      ),
    );
  }
}

/// (3.200.0 – his picture) "My team / Our team": which of the two
Future<String?> _whichTeam(BuildContext context) => showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (k, icon, en, mr, sen, smr) in const [
              ('mine', Icons.groups_outlined, 'My team', 'माझी टीम', 'The people who report to you – today', 'तुम्हाला report करणारे – आज'),
              ('all', Icons.groups_2_outlined, 'Our team', 'आपली टीम', 'Everybody of every site', 'प्रत्येक site चे सगळे'),
            ])
              ListTile(
                key: Key('me-team-$k'),
                leading: Icon(icon, color: sk.dark ? const Color(0xFFD9BE7E) : const Color(0xFFA9741A)),
                title: Text(en, mr: mr, style: TextStyle(fontWeight: FontWeight.w700, color: sk.ink)),
                subtitle: Text(sen, mr: smr, style: TextStyle(color: sk.muted)),
                onTap: () => Navigator.of(c).pop(k),
              ),
          ]),
        ),
      ),
    );
