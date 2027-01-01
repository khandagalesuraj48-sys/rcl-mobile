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

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:image/image.dart' as img;

import '../core/api.dart' show ApiError;
import '../core/attend.dart';
import '../core/ds.dart';
import '../core/attend_pdf.dart' show payslipPdf;
import '../core/hr_cache.dart';
import '../core/team_tv.dart' show tvI, tvM;
import '../core/kept_pic.dart';
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/royal.dart';
import '../ui/motion.dart';
import '../ui/scope.dart';
import '../ui/set_list.dart' show SetSwitch, under;
import '../ui/skeleton.dart' show Skeleton;
import '../ui/t.dart';
import '../ui/design.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import 'attach_box.dart' show pickAttFiles;
import 'consent_gate.dart' show lionMay, lionNoWords;
import 'attend_reqs.dart' show HrAsk;
import 'attendance.dart' show attendPdfLogo, attendPdfOut, hrSite;
import 'hr_places.dart';
import 'email_verify.dart';
import 'team_boss.dart' show changeReportingPerson;
import 'team_tv.dart' show TeamTv, TeamTvHome;
import 'wa_connect.dart';
import 'hr_office.dart';
import 'messages.dart' show openChat, askAttach;
import 'hr_shell.dart' show initials;
import 'lion_check.dart';
import 'my_docs.dart' show FileViewer, ViewFile, verifyOrAdd;
import 'my_details.dart' show MyProfileSection;
import '../core/cheer.dart';
import 'cheer_screens.dart' show BdaysScreen;
import 'leave.dart' show leaveHero, roadFace;
import 'pay_live.dart' show openMySalary, payTop;
import 'my_loans.dart' show MyLoansScreen;
import 'my_money.dart' show MoneyEntry;
import 'salary_cost.dart' show costCard, ownCost;      // (3.262.0) direct + indirect salary
import 'team_hist.dart' show TeamHistoryScreen;
export 'hr_menu.dart' show HrMeTab;
export 'my_docs.dart' show MyDocsScreen;
export 'policy_gate.dart' show CompanyPoliciesScreen, PolicyReadScreen;

String _t(String en, String mr) => Lang.i.pair(en, mr);
const kMeSky = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.brand, C.brand, C.brandLift], stops: <double>[0, .7, 1]);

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
        Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: fillOf(bg), borderRadius: BorderRadius.circular(12)), child: icon != null ? Icon(icon, size: 19, color: fg) : m.Text(sign, style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: fg))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(en, mr: mr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ink ?? sk.ink)),
            if (sub.isNotEmpty) m.Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.25)),
          ]),
        ),
        if (arrow) Icon(Icons.chevron_right_rounded, size: 20, color: sk.blankInk),
      ]),
    ),
  );
}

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
            ? Text('Fill in your details and save. Code, joining date, department, designation and site can be changed only by HR.', mr: 'तुमची माहिती भरून Save करा. Code, joining date, department, designation व site – फक्त HR office.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.3, color: sk.onHeadSoft))
            : Text('Your details as per HR records. To change any detail, please contact HR.', mr: 'HR office कडे तुमची असलेली माहिती. बदलासाठी HR office ला सांगा.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.3, color: sk.onHeadSoft)),
      ]),
      body: ListView(key: const Key('det-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        if (onPhoto != null) ...[
          hrCard(key: const Key('det-photo'), [
            Row(children: [
              hrFace(name, '${mine?['photo'] ?? ''}', size: 64, radius: 32, bg: C.brand, border: C.gold, ink: Colors.white, letters: 21),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('My photo', mr: 'माझा photo', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                  m.Text(has ? _t('Shown on your profile', 'तुमच्या profile वर दिसतो') : _t('Take or choose a photo for your profile', 'काढा किंवा निवडा – profile वर दिसेल'), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.3)),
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
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), decoration: BoxDecoration(color: fillOf(sk.accent), borderRadius: BorderRadius.circular(99)), child: m.Text(has ? _t('Change', 'बदला') : _t('Set', 'ठेवा'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.onAccent))),
              ),
            ]),
          ]),
          const SizedBox(height: 12),
        ],
        if (mine == null) hrNote(_t('Your details could not be loaded. Pull down to try again.', 'माहिती वाचता आली नाही – Me वर खाली ओढून पुन्हा करा.')),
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
            m.Text(tr('${g['name']}'), style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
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
            m.Text(bound ? _t('Registered for attendance', 'हजेरीसाठी नोंदलेला') : _t('No phone registered yet', 'अजून phone नोंदलेला नाही'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
            if (bound && '${phone['model'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: m.Text('${phone['model']}', key: const Key('phone-model'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink))),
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
                        decoration: BoxDecoration(border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: C.line))),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Padding(padding: const EdgeInsets.only(top: 5, right: 10), child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: r['seen_at'] == null ? C.badFill : Colors.transparent))),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              m.Text('${r['title'] ?? ''}', style: TextStyle(fontSize: 14, fontWeight: r['seen_at'] == null ? FontWeight.w600 : FontWeight.w600, color: sk.ink, height: 1.3)),
                              if ('${r['body'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: m.Text('${r['body']}', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.4))),
                              Padding(padding: const EdgeInsets.only(top: 4), child: m.Text(dayName('${r['created_at'] ?? ''}'.length >= 10 ? '${r['created_at']}'.substring(0, 10) : ''), style: TextStyle(fontSize: 13, color: sk.faint))),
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

  /// (3.261.0 – his words of 27-12-2026: "my team madhech our team haway") the second part: everybody of every site, as the menu's page of before
  String part = 'team-part-mine';

  /// (3.264.0 – his words of 28-12-2026: "my team madhe HO HR la sagle site, Site HR la site che … agodar je banwale te pn ok aahe") the third part, only for the HR office: every site of his / his site – rcl-hr says it, no salary in it
  Map office = tvM(HrCache.now('tvHome')?['office']);
  Future<Map<String, dynamic>> _officeAsk(Map<String, dynamic> q) => widget.ask('${q['action']}'.startsWith('tv') ? {...q, 'scope': 'office'} : q);
  @override
  Widget build(BuildContext context) {
    final alone = office['on'] == true && !(tvI(office['team']) > 0), sites = tvI(office['sites']);
    final parts = [
      if (!alone) ('team-part-mine', 'My team', 'माझी टीम'),
      if (sites > 0 && !old) office['all'] == true ? ('team-part-office', 'All sites', 'सगळ्या साइट') : ('team-part-office', sites == 1 ? 'My site' : 'My sites', sites == 1 ? 'माझी साइट' : 'माझ्या साइट'),
      ('team-part-all', 'Our team', 'आपली टीम'),
      // (3.269.0 – his words of 29-12-2026: "birthday menu tab madhun kadhun my team madhe yeyla hawa, all site konacha pn bday aso")
      if (Cheer.i.on) ('team-part-bday', 'Birthdays', 'वाढदिवस'),
    ];
    final now = parts.indexWhere((p) => p.$1 == part), at = now < 0 ? 0 : now;
    final lead = SetSwitch(key: const Key('team-parts'), counts: {'team-part-bday': Cheer.i.today.length}, at: at, onPick: (i) => setState(() => part = parts[i].$1), parts: parts);
    if (parts[at].$1 == 'team-part-bday') return BdaysScreen(ask: widget.ask, lead: lead);
    if (parts[at].$1 == 'team-part-all') return OurTeamScreen(ask: widget.ask, lead: lead);
    if (old) return MyTeamListScreen(ask: widget.ask, lead: lead);
    final off = parts[at].$1 == 'team-part-office' && !alone; // (alone: the server opens the office by itself)
    return TeamTvHome(
      key: ValueKey(off ? 'tv-office' : 'tv-mine'),
      ask: off ? _officeAsk : widget.ask,
      top: true,
      lead: lead,
      mem: off ? 'tvHomeOffice' : 'tvHome',
      first: HrCache.now(off ? 'tvHomeOffice' : 'tvHome'),
      onOffice: (o) {
        if (mounted && !mapEquals(o, office)) setState(() => office = o);
      },
      whenOff: () {
        if (mounted) setState(() => old = true);
      },
    );
  }
}

/// My team as it was before the chain: who reports to him directly, one day.
class MyTeamListScreen extends StatefulWidget {
  const MyTeamListScreen({super.key, required this.ask, this.lead});
  final HrAsk ask;

  /// My team | Our team – over the list
  final Widget? lead;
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
    'in': ('In', 'आत', 'p'),
    'present': ('Present', 'हजर', 'p'),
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
            m.Text('${n ?? 0}', style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w600, color: c)),
            FittedBox(fit: BoxFit.scaleDown, child: m.Text(_t(en, mr), maxLines: 1, style: TextStyle(fontSize: 13, color: sk.muted))),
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
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.calendar_month_outlined, size: 14, color: sk.link),
                const SizedBox(width: 4),
                Flexible(child: Text(isToday ? 'Today · choose a day' : 'Choose a day', mr: isToday ? 'आज · दिवस निवडा' : 'दिवस निवडा', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.link))),
              ]),
            ]),
          ),
        ),
        if (!isToday)
          TextButton(key: const Key('team-day-today'), onPressed: () => _go(today), child: Text('Today', mr: 'आज', style: TextStyle(fontWeight: FontWeight.w600, color: sk.link))),
        arrow('team-day-next', Icons.chevron_right_rounded, !isToday, () => _go(_shift(1))),
      ]),
    );
  }

  /// (3.258.0 – his words of 26-12-2026: "app madhe in jyani kel tyanche photo pn disu de … out kelel pn photo disu de … previous date che pn bghta yaw") the photo of his IN / of his OUT beside its
  /// time, on every day of the bar above; pressed – full screen, both. No photo (HR's own entry, the camera off for him, older than 90 days, an HR server of before): the time alone, as before.
  Widget _punch(Map p, String k) {
    final url = '${p['${k}_photo'] ?? ''}', c = k == 'in' ? (C.ok) : (C.bad);
    final none = Icon(Icons.person_outlined, size: 22, color: sk.faint);
    final time = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      m.Text(k == 'in' ? 'IN' : 'OUT', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c, height: 1.2)),
      m.Text('${p[k]}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink, height: 1.25)),
    ]);
    if (url.isEmpty) return KeyedSubtree(key: Key('team-$k-${p['code']}'), child: time);
    return GestureDetector(
      key: Key('team-photo-$k-${p['code']}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _photos(p, k),
      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(mainAxisSize: MainAxisSize.min, children: [ // (3.265.0) a folded phone: a little smaller, never over the edge
        Container(
          width: 48,
          height: 48,
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: fillOf(sk.blank), borderRadius: BorderRadius.circular(13)),
          foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: c, width: 1.6)),
          child: Image(image: ResizeImage.resizeIfNeeded(180, null, KeptPic(url, keep: false)), width: 48, height: 48, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => none, frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : none),
        ),
        const SizedBox(width: 7),
        time,
      ])),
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
      decoration: BoxDecoration(color: fillOf(sk.tint(C.amber, C.amberSoft).$2), borderRadius: BorderRadius.circular(8)),
      child: m.Text(_t('$late min late', '$late मि. उशीर'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.tint(C.amber, C.amberSoft).$1)),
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
              // (UI V3) the name is always there: on a narrow phone his state goes under it, never over it
              SizedBox(
                width: double.infinity,
                child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 4, children: [
                  m.Text('${p['name'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                  stateChip(_t(n.$1, n.$2), n.$3),
                ]),
              ),
              m.Text(['${p['code'] ?? ''}', '${p['designation'] ?? ''}', if (p['small'] == true) 'Small mobile'].where((x) => x.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted)),
              SizedBox(height: shots ? 6 : 5),
              if (shots)
                Wrap(spacing: 14, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if ('${p['in'] ?? ''}'.isNotEmpty) _punch(p, 'in'),
                  if ('${p['out'] ?? ''}'.isNotEmpty) _punch(p, 'out'),
                  if (late > 0) lateChip,
                ])
              else
                Row(children: [
                  Icon(Icons.schedule_outlined, size: 14, color: times.isEmpty ? sk.faint : sk.ink),
                  const SizedBox(width: 5),
                  Flexible(
                    child: m.Text(times.isEmpty ? _t('No IN', 'IN नाही') : times,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: times.isEmpty ? sk.faint : sk.ink)),
                  ),
                  if (late > 0) Padding(padding: const EdgeInsets.only(left: 6), child: lateChip),
                ]),
              if ('${p['place'] ?? ''}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(children: [
                    Icon(Icons.place_outlined, size: 14, color: p['outside'] == true ? C.red : sk.muted),
                    const SizedBox(width: 5),
                    Expanded(child: m.Text('${p['place']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: p['outside'] == true ? C.red : sk.muted))),
                  ]),
                ),
              if ('${p['why'] ?? ''}'.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 3), child: m.Text('${p['why']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted))),
              const SizedBox(height: 4),
              m.Text(
                  _t('this month: ${mo['present'] ?? 0} present · ${mo['absent'] ?? 0} absent · ${mo['late'] ?? 0} late', 'या महिन्यात: ${mo['present'] ?? 0} हजर · ${mo['absent'] ?? 0} गैरहजर · ${mo['late'] ?? 0} उशीर'),
                  style: TextStyle(fontSize: 13, color: sk.faint)),
            ]),
          ),
          if ('${p['id'] ?? ''}'.isNotEmpty)
            IconButton(
              key: Key('team-msg-${p['code']}'),
              tooltip: _t('Message', 'Message'),
              style: IconButton.styleFrom(backgroundColor: C.brand, fixedSize: const Size(44, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () => openChat(context, widget.ask, p, about: late > 0 ? {'day': '${j['day'] ?? ''}', 'in': '${p['in'] ?? ''}', 'late': late} : null),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20, color: C.goldOnBrand),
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
                  Text('Change reporting manager', mr: 'Reporting person बदला', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                ]),
              ),
              PopupMenuItem<String>(
                value: 'hist',
                key: Key('team-hist-${p['code']}'),
                child: Row(children: [
                  Icon(Icons.calendar_month_outlined, size: 20, color: sk.ink),
                  const SizedBox(width: 10),
                  Text('Attendance history', mr: 'त्याची हजेरी (history)', style: TextStyle(fontSize: 14, color: sk.ink)),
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
    donePop(context, _t('Reporting manager changed', 'Reporting person बदलला'), detail: _t('${p['name']} now reports to $to – from today.', '${p['name']} आता $to कडे report करतो – आजपासून.'));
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
      body: under(widget.lead, loading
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
                    _count('in', isToday ? 'In' : 'Present', isToday ? 'आत' : 'हजर', n('in') + n('late') + n('present') + n('half'), C.ok),
                    _count('late', 'Late', 'उशीर', n('late'), C.gold),
                    _count('leave', 'On leave', 'रजेवर', n('leave'), C.muted),
                    _count('not', isToday ? 'Not marked' : 'Absent', isToday ? 'हजेरी नाही' : 'गैरहजर', n('not') + n('absent'), C.bad),
                    _count('off', 'Off', 'सुट्टी', n('off'), C.muted),
                  ]),
                  const SizedBox(height: 10),
                  if (label != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Expanded(child: m.Text(_t('Showing: ${label.$1} (${people.length})', 'दाखवत आहे: ${label.$2} (${people.length})'), key: const Key('team-only'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.ink))),
                        TextButton(key: const Key('team-only-x'), onPressed: () => setState(() => only = ''), child: Text('Show all', mr: 'सगळे दाखवा', style: TextStyle(fontWeight: FontWeight.w600, color: sk.link))),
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
                              ? Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text('Nobody here.', mr: 'इथे कोणी नाही.', style: TextStyle(fontSize: 14, color: sk.faint)))
                              : _person(people[i], i == people.length - 1),
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 16, 40),
                    sliver: SliverToBoxAdapter(
                      child: Text('Tap an employee to see the attendance history. Use the three dots to change the reporting manager.', mr: 'त्याचे मागचे 1, 2 किंवा 3 महिने पाहण्यासाठी नावावर टॅप करा; त्याचे तीन ठिपके – त्याचा reporting manager बदला.', style: TextStyle(fontSize: 13, color: sk.faint)),
                    ),
                  ),
                ],
              ]),
            )),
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
    AttendWhere.i.addListener(_moved);
    _load();
  }

  @override
  void dispose() {
    AttendWhere.i.removeListener(_moved);
    super.dispose();
  }

  void _moved() {
    if (mounted) setState(() {});
  }

  /// (3.266.0 – his words of 29-12-2026: "map diaayla hawa my work location madhe") his places on the map, on top of the list: a picture that stays still – pressed, the big map that moves and zooms, with Directions.
  /// Only the places that count today and have a point; "Anywhere" has none.
  Widget _map(List<WorkPlace> places) => Semantics(
        button: true,
        label: _t('Open the map', 'नकाशा उघडा'),
        child: GestureDetector(
          key: const Key('places-map'),
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).push(hrRoute<void>(PlacesMapScreen(places: places))),
          child: Container(
            height: 230,
            margin: const EdgeInsets.only(bottom: DS.s3 + 2),
            clipBehavior: Clip.antiAlias,
            decoration: sk.box(radius: 24),
            foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: C.glassLine, width: 1.4)),
            child: Stack(children: [
              Positioned.fill(child: IgnorePointer(child: PlacesMap(places: places, fix: AttendWhere.i.fix, live: false))),
              Positioned(
                right: DS.s3,
                bottom: DS.s3,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2, vertical: DS.s2 + 1),
                    decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(99), boxShadow: const [BoxShadow(color: C.shadow, blurRadius: 10, offset: Offset(0, 4))]),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.open_in_full_outlined, size: 15, color: Sk.goldInk),
                      const SizedBox(width: 6),
                      Text('Open map', mr: 'नकाशा उघडा', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Sk.goldInk)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );

  /// where he stands of a place, in words – '' while the phone's place is not known
  String _stands(Map r) {
    final f = AttendWhere.i.fix, p = WorkPlace.fromJson(r);
    if (f == null || p == null || p.id == 'anywhere' || placeCentre(p) == null) return '';
    final h = placeCheck(p, f.lat, f.lng);
    return h.inside ? _t('You are here', 'तुम्ही इथे आहात') : awayText(h.distance);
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
    final shown = [for (final p in shownPlaces([for (final r in now) WorkPlace.fromJson(r)].whereType<WorkPlace>())) if (placeCentre(p) != null) p];
    Widget may(String t, bool on) => Container(
          margin: const EdgeInsets.only(left: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: !on ? fillOf(sk.blank) : fillOf((t == 'IN' ? sk.tint(kPresent, kPresentSoft) : sk.tint(C.red, C.redSoft)).$2), borderRadius: BorderRadius.circular(10)),
          child: m.Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: !on ? sk.faint : (t == 'IN' ? sk.tint(kPresent, kPresentSoft) : sk.tint(C.red, C.redSoft)).$1)),
        );
    Widget line(Map r, int i, int n) => Container(
          key: Key('place-${r['id']}'),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: i == n - 1 ? null : Border(bottom: BorderSide(color: sk.hair))),
          child: Row(children: [
            Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(gradient: r['counts'] != true ? null : Royal.blue, color: fillOf(sk.blank), borderRadius: BorderRadius.circular(12)), child: Icon('${r['id']}' == 'anywhere' ? Icons.public_outlined : Icons.place_outlined, size: 20, color: r['counts'] == true ? Royal.gold : sk.faint)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text('${r['name']}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                if (r['counts'] == true && _stands(r).isNotEmpty) m.Text(_stands(r), key: Key('place-at-${r['id']}'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.link)),
                if ('${r['why'] ?? ''}'.isNotEmpty) m.Text(_t('Not today – ${r['why']}', 'आज नाही – ${r['why']}'), style: TextStyle(fontSize: 13, color: sk.muted)),
              ]),
            ),
            if (r['can_in'] == true) may('IN', r['counts'] == true),
            if (r['can_out'] == true) may('OUT', r['counts'] == true),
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
                if (err.isEmpty && now.isEmpty) InfoLine(_t('No work location is assigned to you for today. Please contact HR.', 'आज तुमच्यासाठी कोणतंही work place नाही – HR office ला सांगा.'), bad: true, key: const Key('places-none')),
                if (shown.isNotEmpty) _map(shown),
                if (now.isNotEmpty) hrCard(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), [
                  hrTitle('You can sign in / out at', 'येथे sign in / out करता येतं'),
                  for (final (i, r) in now.indexed) line(r, i, now.length),
                ]),
                if (later.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  hrCard(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), [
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
  const SalarySlipsScreen({super.key, required this.ask, this.tabs});

  /// (3.269.0) it stands in My attendance › Salary: that page's parts, under the head – the page itself is as it was
  final Widget? tabs;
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
  Map cost = const {}; // (3.262.0) his indirect salary and the assets with him (rcl-hr myCost) – memory only, as his salary
  bool payOn = true; // it is being asked (nothing shown yet: its shape)
  // (3.276.0 – his words of 01-01-2027: "user la last and curent month ch pn disayla haw") last month beside this one – asked when he presses it, memory only
  bool lastOn = false, lastBusy = false, lastErr = false;
  Map last = const {};
  Map who = const {}; // (3.119.0) his name and code, as the server says them – the PDF's head
  int making = -1; // which slip's PDF is being made
  bool loading = true;
  String err = '';

  static String get _month => DateTime.now().toUtc().add(const Duration(minutes: 330)).toIso8601String().substring(0, 7);

  static String get _lastMonth {
    final y = int.parse(_month.substring(0, 4)), mo = int.parse(_month.substring(5, 7));
    return mo == 1 ? '${y - 1}-12' : '$y-${'${mo - 1}'.padLeft(2, '0')}';
  }

  Future<void> _payLast() async {
    setState(() {
      lastBusy = true;
      lastErr = false;
    });
    try {
      final j = await widget.ask({'action': 'myPayLive', 'month': _lastMonth});
      if (mounted) setState(() => last = j);
    } catch (_) {
      if (mounted) setState(() => lastErr = last.isEmpty); // (what was shown stays)
    } finally {
      if (mounted) setState(() => lastBusy = false);
    }
  }

  /// This month | last month – only where his salary is counted here at all
  Widget _months() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SegmentedButton<bool>(
          key: const Key('slips-months'),
          showSelectedIcon: false,
          expandedInsets: EdgeInsets.zero,
          style: SegmentedButton.styleFrom(selectedBackgroundColor: C.brand, selectedForegroundColor: C.onBrand),
          segments: [
            ButtonSegment(value: true, label: FittedBox(fit: BoxFit.scaleDown, child: m.Text(monthName(_lastMonth), key: const Key('slips-m-last')))),
            ButtonSegment(value: false, label: FittedBox(fit: BoxFit.scaleDown, child: m.Text(monthName(_month), key: const Key('slips-m-now')))),
          ],
          selected: {lastOn},
          onSelectionChanged: (v) {
            setState(() => lastOn = v.first);
            if (v.first) unawaited(_payLast());
          },
        ),
      );

  Widget _lastNone() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: lastErr
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                hrNote(_t('The salary of ${monthName(_lastMonth)} could not be read.', '${monthName(_lastMonth)} चा पगार वाचता आला नाही.'), key: const Key('slips-last-err')),
                RetryLink(onRetry: _payLast),
              ])
            : hrNote(
                last['why'] == 'joined'
                    ? _t('You joined after ${monthName(_lastMonth)} – there is no salary for that month.', 'तुम्ही ${monthName(_lastMonth)} नंतर रुजू झालात – त्या महिन्याचा पगार नाही.')
                    : _t('The salary of ${monthName(_lastMonth)} is not available. Please contact HR.', '${monthName(_lastMonth)} चा पगार उपलब्ध नाही. कृपया HR शी संपर्क करा.'),
                key: const Key('slips-last-none')),
      );

  @override
  void initState() {
    super.initState();
    // (3.256.0 – his order of 26-12-2026: "Salary फक्त Salary page उघडल्यावर load कर") asked HERE only; opened again in the same opening of the app, what was
    // read is shown at once (memory only) and read again behind
    final p = HrCache.now('payLive'), sl = HrCache.now('mySlips');
    if (p != null) pay = p;
    if (sl != null) _slipsOf(sl);
    if (HrCache.now('myCost') case final c?) cost = c;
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

  // (3.262.0 – "ho swatachi swatala disu de") what is given to him beside his salary; an HR server of before, or a fault: no card
  Future<void> _cost() async {
    try {
      final j = await widget.ask({'action': 'myCost'});
      HrCache.putMem('myCost', j);
      if (mounted) setState(() => cost = j);
    } catch (_) {}
  }

  Future<void> _load() async {
    unawaited(_pay());
    unawaited(_cost());
    if (lastOn) unawaited(_payLast());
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
      // (3.268.0) his OWN site and company, whichever site is open
      final own = who['site'] is Map ? who['site'] as Map : const {}, ownName = '${own['name'] ?? ''}'.trim(), ownCo = '${own['company'] ?? ''}'.trim();
      final hs = hrSite(ses) ?? ses.site, company = ownCo.isNotEmpty ? ownCo : (hs?.company ?? '').isNotEmpty ? hs!.company : (ses.company.isNotEmpty ? ses.company : 'Salary slip');
      final now = DateTime.now().toUtc().add(const Duration(minutes: 330)).toIso8601String();
      final bytes = await payslipPdf(company: company, site: ownName.isNotEmpty ? ownName : hs?.name ?? ses.siteName, name: name, code: code, slip: s, logo: await attendPdfLogo(company), made: '${now.substring(8, 10)}/${now.substring(5, 7)}/${now.substring(0, 4)} ${now.substring(11, 16)}');
      await attendPdfOut(bytes, 'Salary_slip_${code.isEmpty ? name : code}_${s['month']}.pdf');
    } catch (_) {
      if (mounted) toast(context, _t('The PDF could not be created. Please try again.', 'PDF बनली नाही – पुन्हा करा.'));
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
          Expanded(child: m.Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w600 : FontWeight.w500, color: bold ? sk.ink : sk.muted))),
          m.Text(_rs(amount), style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w600 : FontWeight.w600, color: color ?? sk.ink)),
        ]),
      );

  Widget _slip(Map s, int i) {
    final good = sk.tint(C.brandInk, C.inset).$1, bad = sk.tint(C.red, C.redSoft).$1;
    final earn = (s['earnings'] as List? ?? const []).whereType<Map>().toList(), ded = (s['deductions'] as List? ?? const []).whereType<Map>().toList();
    // (3.138.0, rcl-hr step 18) the parts of his earned pay (his salary structure) and what the company pays beside it – only when there
    final parts = (s['components'] as List? ?? const []).whereType<Map>().toList(), er = (s['employer'] as List? ?? const []).whereType<Map>().toList();
    Widget small(String en, String mr) => Padding(padding: const EdgeInsets.only(top: 6, bottom: 2), child: m.Text(_t(en, mr), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)));
    final daily = '${s['pay_type']}' == 'daily', extra = s['extra_days'] is num ? s['extra_days'] as num : 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: hrCard(key: Key('slip-$i'), [
        Row(children: [
          Expanded(child: m.Text(monthName('${s['month']}'), style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink))),
          m.Text(_rs(s['net']), key: Key('slip-net-$i'), style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w600, color: good)),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          child: m.Text(
              [
                daily ? _t('${_rs(s['rate'])} a day', 'दिवसाला ${_rs(s['rate'])}') : _t('${_rs(s['rate'])} a month', 'महिन्याला ${_rs(s['rate'])}'),
                _t('${s['pay_days']} days paid', '${s['pay_days']} दिवसांचा पगार'),
                if (extra > 0) _t('$extra extra', '$extra extra'),
              ].join(' · '),
              style: TextStyle(fontSize: 13, color: sk.muted)),
        ),
        for (final l in earn) _line('${l['label']}', l['amount']),
        for (final l in (s['less'] as List? ?? const []).whereType<Map>()) _line('${l['label']}', -(l['amount'] is num ? l['amount'] as num : 0), color: bad), // (3.275.0) days taken back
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
            icon: making == i ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_outlined, size: 19),
            label: m.Text(_t('Download PDF', 'PDF घ्या')),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: hrHead(context, sky: kMeSky, title: widget.tabs != null ? 'My attendance' : 'Salary', mr: widget.tabs != null ? 'माझी हजेरी' : 'पगार', height: widget.tabs != null ? 74 : 64),
        body: loading
            ? widget.tabs != null ? ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [widget.tabs!, const SkeletonList(tiles: 0, rows: 4)]) : const SkeletonList(tiles: 0, rows: 4)      // (3.203.0) the shape of the slips while they come
            : ListView(key: const Key('slips-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                if (widget.tabs != null) widget.tabs!,
                if (pay.isEmpty && payOn) ...[Skeleton.box(key: const Key('slips-pay-wait'), height: 150), const SizedBox(height: 16)],
                if (pay['on'] == true) _months(),
                if (lastOn && lastBusy && last.isEmpty) ...[Skeleton.box(key: const Key('slips-last-wait'), height: 150), const SizedBox(height: 16)] else if (lastOn && last['on'] != true) _lastNone(),
                if (payTop(context, lastOn ? last : pay, onOpen: () => openMySalary(context, lastOn ? last : pay, ask: widget.ask)) case final top?) ...[
                  leaveHero(key: const Key('slips-pay'), child: top),
                  const SizedBox(height: 16),
                  if (slips.isNotEmpty) hrTitle('Salary slips', 'पगार पावत्या'),
                ],
                if (ownCost(pay, cost) case final c?) Padding(padding: const EdgeInsets.only(bottom: 16), child: costCard(context, c, key: const Key('slips-cost'), name: '', mine: true)),
                MoneyEntry(ask: widget.ask), // (3.275.0) what HR entered for his salary: his own yes, every change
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
                        child: Row(children: [Icon(Icons.savings_outlined, size: 22, color: sk.link), const SizedBox(width: 12), Expanded(child: Text('Advance & loan', mr: 'Advance आणि loan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink))), Icon(Icons.chevron_right_rounded, color: sk.faint)]),
                      ),
                    ),
                  ),
                ),
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [hrNote(err, key: const Key('slips-err')), RetryLink(onRetry: _load)])),
                if (slips.isEmpty && err.isEmpty)
                  hrCard([
                    hrTitle('No salary slip yet', 'अजून पगार पावती नाही'),
                    Text('Your salary slip of a month comes here when the head office has made and locked that month\'s pay.', mr: 'Head office ने त्या महिन्याचा पगार काढून lock केल्यावर तुमची पगार पावती इथे येते.', style: TextStyle(fontSize: 14, height: 1.4, color: sk.muted)),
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
              decoration: BoxDecoration(color: fillOf(sk.card), borderRadius: BorderRadius.circular(16), border: Border.all(color: pick == code ? sk.accent : (sk.cardLine ?? Colors.transparent), width: 2), boxShadow: sk.shadow),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    m.Text(own, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                    m.Text(en, style: TextStyle(fontSize: 13, color: sk.muted)),
                  ]),
                ),
                Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: pick == code ? sk.accent : sk.line, width: pick == code ? 7 : 2))),
              ]),
            ),
          ),
        );
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Language', mr: 'भाषा', height: 96, below: [
        Text('The whole app is shown in one language.', mr: 'संपूर्ण app एका भाषेत दिसते.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: sk.onHeadSoft)),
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
          _li(key: const Key('acc-id'), sign: '@', c: sk.accent, soft: C.inset, en: 'User ID', mr: 'User ID', sub: s.email, arrow: false),
          if (s.mailVerified) _li(key: const Key('acc-verified'), sign: '✓', c: C.brandInk, soft: C.inset, en: 'E-mail verified', mr: 'E-mail verify झाला', sub: s.mailLogin, arrow: false),
          if (s.mailCanVerify)
            _li(key: const Key('acc-verify'), sign: '!', c: C.gold, soft: C.inset, en: 'Verify my e-mail', mr: 'माझा e-mail verify करा', sub: _t('Then you can also sign in with a code by e-mail', 'मग e-mail वरील code ने सुद्धा sign in करता येईल'), onTap: () async {
              await openVerifyEmail(context);
              if (mounted) setState(() {});
            }),
          // (3.167.0) the Portal's WhatsApp assistant – "My HR" people ask about their own attendance there
          if (s.waBot) _li(key: const Key('acc-wa'), sign: 'W', c: C.brandInk, soft: C.inset, en: 'Connect WhatsApp', mr: 'WhatsApp जोडा', sub: _t('Ask about your ERP on WhatsApp', 'WhatsApp वर ERP बद्दल विचारा'), onTap: () => openWaConnect(context)),
          _li(key: const Key('acc-pw'), sign: 'P', c: sk.accent, soft: C.inset, en: 'Change password', mr: 'Password बदला', sub: _t('One password for everything', 'सगळ्यासाठी एकच password'), last: true, onTap: _password),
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
  final how = await askAttach(context, title: _t('My photo', 'माझा photo'), pdf: false);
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
Widget hrFace(String name, String url, {required double size, required double radius, Color bg = C.ink, Color? border, Color ink = Colors.white, double letters = 15}) {
  final abc = m.Text(initials(name), textScaler: TextScaler.noScaling, style: TextStyle(fontFamily: 'Inter', fontSize: px(letters), fontWeight: FontWeight.w600, color: ink));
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
        color: fillOf(bg),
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
