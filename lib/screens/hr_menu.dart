/* THE MENU OF HR (☰) AND ITS SETTINGS (3.261.0, 27-12-2026 – his words: "ata he 2 page redesign kr he khup heavy watat aahe"; "card systeam banaw iphone setting page kas aahe tas"; "ha app madhe ekach gost 2
 * thikani nasu nko"; "Site and modual mala setting madhe nko aahe home screen la haway"; "my team madhech our team haway"): two light pages of cards (ui/set_list.dart). It replaces the menu of 3.214.0; every page it
 * opens, every check and every server action is as before.
 *   ONE THING, ONE PLACE – what stands elsewhere is not here: My team (Home's tab; Our team is inside it – here only for a person nobody reports to), New employees where he has Smart Onboarding on Home, the site and the
 *   modules (Home, under his name), his designation · code · site (Home), his photo (My details), the leave & attendance policy (inside Company policies). **A NEW row** first asks: is it already on another page?
 *   HrMeTab          the menu – his card (My details), his papers, policies and assets, the team / office pages he may open, Ask Lion, Settings
 *   HrSettingsScreen language, attendance alerts, e-mail & password, privacy, app update, sign out
 *   AppUpdateScreen  the version, what came with it, check now, Google Play's auto-update */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../core/attend_remind.dart' show AttendRemind;
import '../core/ds.dart';
import '../core/hr_cache.dart';
import '../core/hr_track.dart' show HrTrack;
import '../core/iphone.dart' show onIphone;
import '../core/play_update.dart' show PlayHas, onPlay, playLook;
import '../core/update.dart';
import '../core/whats_new.dart' show NewsScreen, newsList;
import '../ui/hr_skin.dart';
import '../ui/scope.dart';
import '../ui/set_list.dart';
import '../ui/sys_bars.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_alerts.dart' show AttendAlertsScreen;
import 'attend_reqs.dart' show HrAsk;
import 'attendance.dart' show hrModule;
import 'consent_gate.dart' show showConsent;
import 'hr_me.dart' show AccountScreen, CompanyPoliciesScreen, LanguageScreen, MyDetailsScreen, hrFace;
import 'hr_more.dart' show NewEmployeesScreen, kHrOut;
import 'hr_office.dart' show OurTeamScreen, ReleasePhoneScreen, TransfersScreen;
import 'lion_ask.dart' show LionAskRow;
import 'my_assets.dart' show MyAssetsScreen;
import 'my_work.dart' show MyWorkScreen;
import 'play_rows.dart';
import 'small_mobile.dart' show SmallMobileScreen;

String _t(String en, String mr) => Lang.i.pair(en, mr);

class HrMeTab extends StatelessWidget {
  const HrMeTab({super.key, required this.mine, required this.day, required this.ask, required this.onDocs, required this.onPhoto, required this.reload, this.inErp = false, this.docsLine = '', this.docsGood = true, this.small = const {}, this.work = const {}, this.onboards = false});

  /// (3.115.0) inside the full app: what belongs to the whole app stays in the ERP's own Me
  final bool inErp;
  final Map<String, dynamic>? mine, day;
  final HrAsk ask;
  final VoidCallback onDocs;

  /// he takes or chooses his photo (in My details); true when a new one was set
  final Future<bool> Function() onPhoto;
  final Future<void> Function() reload;

  /// (3.214.0) where his papers stand, in Home's own words ("All verified", "2 to verify", "1 missing") – and whether that is all well
  final String docsLine;
  final bool docsGood;

  /// (3.258.0) rcl-hr myQuick `small`: { may, mark } – who fills the attendance of the people without the app; {} = an HR server of before / not his
  final Map small;

  /// (3.262.0) rcl-hr myWork { brief }: something is asked of him, or he has a team whose work is asked, or the morning's page is his; {} = nothing of it
  final Map work;

  /// he has Smart Onboarding on Home (rcl-hr myQuick): a new employee is started there, not here too
  final bool onboards;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context), e = (mine?['employee'] as Map?) ?? (day?['employee'] as Map?) ?? const {};
    LangScope.of(context);
    final name = '${e['name'] ?? s.name}';
    final team = mine?['team'] is num && (mine!['team'] as num) > 0, office = hrModule(s)?.key == 'hr';
    final pend = (mine?['policies'] as Map?)?['pending'], pol = pend is num && pend > 0 ? pend.toInt() : 0;
    void open(Widget page) => Navigator.of(context).push(hrRoute<void>(page));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SysBars.on(darkTop: sk.dark, darkBottom: sk.dark),
      child: SetPage(listKey: const Key('me-page'), title: 'Menu', mr: 'Menu', onRefresh: reload, children: [
        // WHO HE IS – pressed: My details (his photo is changed there)
        SetCard(key: const Key('me-card'), children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const Key('me-details'),
              onTap: () => open(MyDetailsScreen(mine: mine, day: day, onPhoto: onPhoto, ask: ask)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, DS.s3, DS.s3, DS.s3),
                child: Row(children: [
                  hrFace(name, '${mine?['photo'] ?? ''}', size: 56, radius: 28, bg: sk.dark ? const Color(0xFF2E2E33) : const Color(0xFF14224A), ink: const Color(0xFFF3D889), letters: 19),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      m.Text(name, key: const Key('me-name'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: sk.ink, height: 1.2)),
                      const SizedBox(height: 3),
                      Text('My details and photo', mr: 'माझी माहिती आणि photo', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: SetC.quiet)),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 21, color: SetC.arrow),
                ]),
              ),
            ),
          ),
        ]),
        // HIS OWN
        SetCard(children: [
          SetRow('me-docs', Icons.folder_outlined, SetC.blue, 'My documents', 'माझी कागदपत्रे', value: docsLine, tone: docsGood ? 1 : 2, onTap: onDocs),
          // (3.135.0, rcl-hr step 15) the company's policies: he reads and accepts the version in force himself
          SetRow('me-policies', Icons.verified_user_outlined, SetC.green, 'Company policies', 'Company policies', value: pol > 0 ? _t('$pol to accept', '$pol accept करायच्या') : _t('All accepted', 'सर्व accept'), tone: pol > 0 ? 2 : 1, onTap: () async {
            await Navigator.of(context).push(hrRoute<void>(CompanyPoliciesScreen(ask: ask)));
            await reload();
          }),
          if (work['ready'] == true && (work['on'] == true || (work['may'] is Map && ((work['may'] as Map)['work'] == true || (work['may'] as Map)['summary'] == true)))) SetRow('me-work', Icons.assignment_outlined, SetC.orange, 'My Work', 'माझे काम', value: _workLine, tone: _workLeft == 0 ? 1 : 2, onTap: () => open(MyWorkScreen(ask: ask))), // (3.262.0)
          SetRow('me-assets', Icons.laptop_mac_outlined, SetC.slate, 'My assets', 'माझ्या वस्तू', onTap: () => open(MyAssetsScreen(ask: ask))), // (3.258.0) the company's things with him
        ]),
        // THE TEAM AND THE OFFICE – only what he may open ((3.160.0, rcl-hr step 21) the server refuses what he may not do)
        SetCard(children: [
          if (!team) SetRow('me-ourteam', Icons.groups_2_outlined, SetC.violet, 'Our team', 'आपली टीम', onTap: () => open(OurTeamScreen(ask: ask))), // (people report to him: inside Home's My team)
          if (small['may'] == true) SetRow('me-small', Icons.phone_android_rounded, SetC.teal, 'Small mobile', 'Small mobile', onTap: () => open(SmallMobileScreen(ask: ask, canMark: small['mark'] == true))),
          if (office && !onboards) SetRow('me-newemp', Icons.person_add_alt_1_outlined, SetC.blue, 'New employees', 'नवीन employees', onTap: () => open(NewEmployeesScreen(ask: ask))),
          if (office) SetRow('me-transfers', Icons.swap_horiz_rounded, SetC.orange, 'Transfers', 'Transfers', onTap: () => open(TransfersScreen(ask: ask))),
          if (office) SetRow('me-phones', Icons.phonelink_lock_outlined, SetC.red, 'Release phone', 'Phone release', onTap: () => open(ReleasePhoneScreen(ask: ask))),
        ]),
        SetCard(lines: false, children: [
          // (3.215.0) Ask Lion – only when the Portal says Lion Ask is on for him (lion_ask.dart)
          LionAskRow(row: (tap) => Column(mainAxisSize: MainAxisSize.min, children: [SetRow('me-ask', Icons.auto_awesome_outlined, SetC.gold, 'Ask Lion', 'Lion ला विचारा', onTap: tap), const SetLine()])),
          SetRow('me-settings', Icons.settings_outlined, SetC.grey, 'Settings', 'Settings', onTap: () async {
            final out = await Navigator.of(context).push(hrRoute<bool>(HrSettingsScreen(inErp: inErp)));
            if (out == true && context.mounted) await _out(context);
          }),
        ]),
      ]),
    );
  }

  int get _workLeft => work['n'] is Map && (work['n'] as Map)['left'] is num ? ((work['n'] as Map)['left'] as num).toInt() : 0;
  String get _workLine => work['on'] != true || work['n'] is! Map || (work['n'] as Map)['all'] == 0 ? '' : _workLeft == 0 ? _t('All done', 'सगळे झाले') : Lang.i.code == 'hi' ? '$_workLeft बाकी' : _t('$_workLeft left', '$_workLeft बाकी');

  /// He said yes in Settings (which is closed by then). (3.161.0, asked: "hr madhun sign out mhanje hr only") a person with the ERP and HR: HR's own sign-out – the HR sign-in ends, the ERP stays; HR opens again only
  /// with his password or a code (hr_more.dart HrSignIn). (3.197.0) his place for HR stops first – Android's mark goes at once; what waits stays on the phone under his name.
  Future<void> _out(BuildContext context) async {
    final s = SessionScope.read(context);
    if (!inErp) return s.signOut();
    try {
      await HrTrack.i.stop(send: false).timeout(const Duration(seconds: 4));
      await AttendRemind.none().timeout(const Duration(seconds: 2)); // (3.256.0) his reminders too
    } catch (_) {/* signing out never waits for it */}
    final mod = hrModule(s);
    if (mod != null) await s.api.hrEnd(mod.url);
    await s.api.keep.write(kHrOut, '1');
    HrCache.clear();
    if (context.mounted) Navigator.of(context).pop();
  }
}

/// SETTINGS: the app's own. Sign out is asked here; [true] = he said yes (the menu does it – this page is closed first).
class HrSettingsScreen extends StatelessWidget {
  const HrSettingsScreen({super.key, this.inErp = false});
  final bool inErp;

  @override
  Widget build(BuildContext context) {
    final lang = switch (LangScope.of(context).code) { 'mr' => 'मराठी', 'hi' => 'हिन्दी', _ => 'English' };
    void open(Widget page) => Navigator.of(context).push(hrRoute<void>(page));
    Future<void> out() async {
      final yes = inErp
          ? await ask(context, 'Sign out of HR?', _t('Only HR is closed – the ERP stays open. To open HR again you give your password or a code.', 'फक्त HR बंद होईल – ERP चालू राहील. HR परत उघडायला password किंवा code द्यावा लागेल.'), yes: 'Sign out of HR', danger: true)
          : await ask(context, 'Sign out?', _t('You will be signed out of the app.', 'App मधून sign out होईल.'), yes: 'Sign out', danger: true);
      if (yes && context.mounted) Navigator.of(context).pop(true);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SysBars.on(darkTop: sk.dark, darkBottom: sk.dark),
      child: SetPage(listKey: const Key('set-page'), title: 'Settings', mr: 'Settings', back: 'Menu', backMr: 'Menu', children: [
        SetCard(children: [
          SetRow('me-lang', Icons.language_rounded, SetC.blue, 'Language', 'भाषा', value: lang, onTap: () => open(const LanguageScreen())),
          if (AttendRemind.alerts) SetRow('me-alerts', Icons.notifications_active_outlined, SetC.orange, 'Attendance alerts', 'हजेरीची आठवण', onTap: () => open(const AttendAlertsScreen())), // (3.256.0) only where HR switched the reminder ON
        ]),
        SetCard(children: [
          if (!inErp) SetRow('me-account', Icons.lock_outline_rounded, SetC.slate, 'E-mail & password', 'E-mail व password', onTap: () => open(const AccountScreen())),
          // (20-11-2026) the app's terms / location notice and the Privacy Policy – always reachable; "Allow" again from here
          SetRow('me-privacy', Icons.shield_outlined, SetC.green, 'Privacy', 'Privacy', onTap: () => showConsent(context)),
        ]),
        const SetCard(children: [UpdateRow()]),
        inErp ? SetButton('me-hr-out', 'Sign out of HR', 'HR मधून sign out', danger: true, onTap: out) : SetButton('me-out', 'Sign out', 'Sign out', danger: true, onTap: out),
      ]),
    );
  }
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
    if (onIphone()) return toast(context, _t('The App Store brings the updates of this app by itself.', 'या app चे updates App Store मधून आपोआप येतात.'));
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

/// Settings' row "App update" – where it stands; pressed: the page.
class UpdateRow extends StatefulWidget {
  const UpdateRow({super.key});
  @override
  State<UpdateRow> createState() => _UpdateRowState();
}

class _UpdateRowState extends State<UpdateRow> with _Update {
  @override
  Widget build(BuildContext context) => SetRow('me-update', Icons.system_update_outlined, SetC.violet, 'App update', 'App update', value: state.$1, tone: state.$2, onTap: () async {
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
        child: SetPage(listKey: const Key('upd-page'), title: 'App update', mr: 'App update', back: 'Settings', backMr: 'Settings', children: [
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
