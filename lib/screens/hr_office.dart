/* (3.160.0, rcl-hr step 21 – the pictures he approved on 21-11-2026) THE HR THINGS OF STEP 21 IN THE APP – the app's own screens,
 * the same server actions, checks and access as the web:
 *   OUR TEAM (teamAll)            – every employee of every site: name, photo, designation, site, mobile, e-mail, the birthday with the
 *                                   age (never the year); today's and the coming week's birthdays on top. For everybody.
 *   APPROVALS (flowList …)        – what waits for ME, what I approved, what I rejected: a punch from outside (how far, the reason, his
 *                                   voice, the photos) and a new employee; Verify / Approve / Reject (a reject asks for the reason).
 *   A PUNCH FROM OUTSIDE          – the reason spoken (the phone writes it, he corrects it; his voice is kept where the phone gives the
 *                                   microphone to both) or typed, and at least one photo TAKEN BY THE CAMERA with the time and the place
 *                                   written on it (no gallery). attendance.dart sends the punch with them; it waits for his steps.
 *   RELEASE PHONE (devList …)     – who may: the phone of a person of his site, with the reason.
 *   TRANSFERS (transferList …)    – who may: send a person to any site (some days / permanent); the new site accepts (from which day,
 *                                   all / selected places) or rejects with the reason.
 * Nothing is kept on the phone; a thing the person may not do is refused by the server with its own words. */
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart' show ApiError;
import '../core/hr_cats.dart';
import '../core/kept_pic.dart';
import '../core/photo.dart';
import '../core/vl_voice.dart';
import '../core/voice.dart';
import '../core/site_show.dart';      // (3.189.0) a site's short name (VTR) where its code (S1) was shown
import '../ui/design.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/royal_kit.dart';
import '../core/ds.dart';
import '../ui/scope.dart';
import '../ui/set_list.dart' show under;
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk, RegKind, leaveDays;
import 'leave.dart' show leavePapersChip, stepLabel;
import 'team_hist.dart' show TeamHistoryScreen, teamStrip;
import 'hr_me.dart' show kMeSky;
import 'hr_shell.dart' show initials;
import 'messages.dart' show ChatFiles;
import 'leave_give.dart' show GivenCard, giveButton, mayGive;      // (3.262.0) approve a leave with other days
import 'my_money.dart' show MoneyOneScreen;
import 'my_docs.dart' show FileViewer, ViewFile;      // (3.263.0) a paper of an emergency leave
import 'my_loans.dart' show LoanOneScreen;
import 'req_talk.dart' show AsksForMe, TalkView, kFileKinds, askOf, askSendBack, talkOf;      // (3.218.0) Send back with a question
import 'smart_onboard.dart' show SmartOpenScreen;      // (3.201.0) a Smart Onboarding from Approvals opens its steps
import '../ui/tokens.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(Object? d) {
  final t = '${d ?? ''}';
  return t.length >= 10 ? '${t.substring(8, 10)}-${t.substring(5, 7)}-${t.substring(0, 4)}' : t;
}

/// "13:42" of a moment the server gave (India time).
String _hm(Object? iso) {
  final t = DateTime.tryParse('${iso ?? ''}');
  if (t == null) return '';
  final i = t.toUtc().add(const Duration(hours: 5, minutes: 30));
  return '${two(i.hour)}:${two(i.minute)}';
}

/// A card whose rows can be pressed (ListTile, check boxes): the rows get their own Material inside the card's box.
Widget _tapCard(List<Widget> children, {Key? key}) => hrCard(key: key, [Material(type: MaterialType.transparency, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children))]);


Widget _face(Map p, {double size = 48}) {
  final url = '${p['photo'] ?? ''}';
  return Container(
    width: size,
    height: size,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(shape: BoxShape.circle, color: C.inset),
    alignment: Alignment.center,
    child: url.isEmpty
        ? m.Text(initials('${p['name'] ?? ''}'), style: TextStyle(fontFamily: 'Inter', fontSize: size * .32, fontWeight: FontWeight.w600, color: C.muted))
        : Image(image: KeptPic(url), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => m.Text(initials('${p['name'] ?? ''}'), style: TextStyle(fontSize: size * .32, fontWeight: FontWeight.w600, color: C.muted))),
  );
}

Widget _title(String en, String mr) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Text(en, mr: mr, style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
    );

/// The three parts of a page: Waiting · Approved · Rejected (or any others).
Widget _tabs(List<(String, String, String)> tabs, String on, void Function(String) pick) => rkSeg([for (final t in tabs) (t.$1, null, _t(t.$2, t.$3))], on, pick, prefix: 'tab-');

/// why it is rejected (also on the pop-up cards)
Future<String?> askRejectReason(BuildContext context) => _askReason(context, 'Why do you reject it?', 'नाकारण्याचे कारण?', yesEn: 'Reject', yesMr: 'नाकारा');

/// A reason asked in a small window; null = he went back. [must]: it cannot be empty.
Future<String?> _askReason(BuildContext context, String en, String mr, {bool must = true, String yesEn = 'OK', String yesMr = 'ठीक'}) async {
  final c = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(en, mr: mr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      content: TextField(key: const Key('reason-box'), controller: c, autofocus: true, maxLength: 300, minLines: 1, maxLines: 3, decoration: InputDecoration(hintText: _t('Reason', 'कारण'))),
      actions: [
        TextButton(key: const Key('reason-no'), onPressed: () => Navigator.pop(d, false), child: const Text('Cancel', mr: 'रद्द')),
        FilledButton(key: const Key('reason-yes'), onPressed: () => Navigator.pop(d, true), child: Text(yesEn, mr: yesMr)),
      ],
    ),
  );
  final v = c.text.trim();
  if (ok != true) return null;
  if (must && v.length < 3) {
    if (context.mounted) toast(context, _t('Please enter the reason.', 'कारण लिहा.'), bad: true);
    return null;
  }
  return v;
}

/* ───────────────────────── OUR TEAM ───────────────────────── */
class OurTeamScreen extends StatefulWidget {
  const OurTeamScreen({super.key, required this.ask, this.lead});
  final HrAsk ask;

  /// (3.261.0) My team | Our team – over the list, when it is opened inside My team
  final Widget? lead;
  @override
  State<OurTeamScreen> createState() => _OurTeamScreenState();
}

class _OurTeamScreenState extends State<OurTeamScreen> {
  Map j = const {};
  bool loading = true;
  String err = '', q = '', site = '';
  Timer? wait;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    wait?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'teamAll', 'q': q, 'site': site});
      if (!mounted) return;
      setState(() {
        j = r;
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

  void _typed(String v) {
    wait?.cancel();
    wait = Timer(const Duration(milliseconds: 350), () {
      q = v.trim();
      _load();
    });
  }

  Future<void> _go(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _round(Key key, IconData icon, VoidCallback onTap) => GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(color: C.inset, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 18, color: sk.ink),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final people = (j['people'] as List? ?? const []).whereType<Map>().toList(), sites = (j['sites'] as List? ?? const []).whereType<Map>().toList();
    final days = (j['birthdays'] as List? ?? const []).whereType<Map>().toList();
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Our team', mr: 'आपली टीम', height: 64),
      body: under(widget.lead, loading
          ? const SkeletonList(tiles: 0, rows: 5)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('ourteam-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                TextField(
                  key: const Key('ourteam-q'),
                  onChanged: _typed,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(hintText: _t('Search name, mobile, site', 'नाव, mobile, site शोधा'), prefixIcon: const Icon(Icons.search_rounded), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)), isDense: true),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    Padding(padding: const EdgeInsets.only(right: 6), child: stateChip(_t('All sites · ${j['total'] ?? 0}', 'सगळ्या site · ${j['total'] ?? 0}'), site.isEmpty ? 'w' : '', key: const Key('ourteam-site-all'), onTap: () => setState(() { site = ''; _load(); }))),
                    for (final s in sites)
                      Padding(padding: const EdgeInsets.only(right: 6), child: stateChip('${s['code']} · ${s['count']}', site == '${s['code']}' ? 'w' : '', key: Key('ourteam-site-${s['code']}'), onTap: () => setState(() { site = '${s['code']}'; _load(); }))),
                  ]),
                ),
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(err, bad: true, help: false, key: const Key('ourteam-err'))),
                if (days.isNotEmpty && q.isEmpty) ...[
                  _title('Birthdays', 'वाढदिवस'),
                  hrCard(key: const Key('ourteam-bdays'), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), [
                    for (final (i, b) in days.take(8).indexed)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: C.line))),
                        child: Row(children: [
                          _face(b, size: 40),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              m.Text('${b['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                              m.Text(['${b['designation'] ?? ''}', siteShow(b['site'])].where((x) => x.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted)),
                            ]),
                          ),
                          stateChip(b['today'] == true ? _t('Today', 'आज') : '${b['day'] ?? ''}', b['today'] == true ? 'a' : ''),
                        ]),
                      ),
                  ]),
                ],
                _title('People', 'लोक'),
                if (people.isEmpty && err.isEmpty) InfoLine(_t('Nobody found.', 'कोणी सापडले नाही.'), help: false, key: const Key('ourteam-none')),
                for (final p in people)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: hrCard(key: Key('ourteam-${p['id']}'), padding: const EdgeInsets.fromLTRB(14, 12, 12, 8), [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _face(p, size: 54),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            m.Text('${p['name'] ?? ''}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                            m.Text(['${p['designation'] ?? ''}', HrCats.name('${p['category'] ?? ''}')].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                            m.Text([siteShow(p['site']), '${p['department'] ?? ''}'].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.ink, height: 1.35)),
                            if ('${p['mobile'] ?? ''}'.isNotEmpty) m.Text('${p['mobile']}', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                            if ('${p['email'] ?? ''}'.isNotEmpty) m.Text('${p['email']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                            if ('${p['birthday'] ?? ''}'.isNotEmpty)
                              m.Text(_t('Birthday ${p['birthday']}', 'वाढदिवस ${p['birthday']}') + (p['age'] is num ? _t(' · ${p['age']} years', ' · ${p['age']} वर्षं') : ''), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                          ]),
                        ),
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          if ('${p['mobile'] ?? ''}'.isNotEmpty) _round(Key('ourteam-call-${p['id']}'), Icons.call_outlined, () => _go('tel:${p['mobile']}')),
                          if ('${p['email'] ?? ''}'.isNotEmpty) _round(Key('ourteam-mail-${p['id']}'), Icons.mail_outlined, () => _go('mailto:${p['email']}')),
                        ]),
                      ]),
                    ]),
                  ),
                if (j['more'] == true) InfoLine(_t('To see more people, search by name or select a site.', 'अजून लोक आहेत: नावाने शोधा किंवा site निवडा.'), help: false),
              ]),
            )),
    );
  }
}

/// (3.198.0 – his brief "… DYNAMIC ACCESS CONTROL": "if access is removed while the user is on a restricted screen, exit it safely") the
/// server refused the page because what he may do was taken away (403): the page closes and says so. true = closed.
bool leaveIfRefused(BuildContext context, Object e) {
  if (e is! ApiError || e.status != 403 || !context.mounted) return false;
  final nav = Navigator.of(context);
  if (!nav.canPop()) return false;
  toast(context, _t('You no longer have access to this page.', 'या page चा access आता तुमच्याकडे नाही.'), bad: true);
  nav.pop();
  return true;
}

/* ───────────────────────── APPROVALS ───────────────────────── */
/// The kind of a request, as people say it.
String apKind(String k, [String what = '']) => switch (k) {
      'leave' => _t('Leave', 'रजा'),
      'regularize' => _t('Regularization', 'Regularization'),
      'outside_punch' => _t('Outside punch', 'बाहेरून punch'),
      'new_employee' => _t('New employee', 'नवीन employee'),
      'special' => _t('Emergency leave', 'तातडीची रजा'),
      'pay_adjust' => _t('Salary adjustment', 'पगारातला बदल'),
      'recovery' => _t('Change of a recovery', 'हप्त्यातील बदल'),
      'loan' => 'Loan',
      'advance' => _t('Salary advance', 'पगार advance'),
      'overtime' => 'Overtime',
      'compoff' => 'Comp-off',
      'salary' => _t('Salary', 'पगार'),
      'transfer' => _t('Transfer', 'बदली'),
      _ => what.isEmpty ? _t('Request', 'विनंती') : what
    };

/// the photos and PDFs sent with a request to regularize (rcl-hr `papers`)
List<Map> papersOf(Map q) => [for (final x in (q['papers'] as List? ?? const []).whereType<Map>()) if (x['t'] != null) x];

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  String tab = 'waiting', err = '';
  List<Map> rows = const [];
  bool loading = true;

  /// (3.186.0 – HR's Approval Workflow) the requests whose STEP waits for him – leave, a day to set right, overtime, comp-off, extra
  /// leave, a salary, a bank change, a joining link, a transfer, full & final: approved / refused right here.
  List<Map> steps = const [];
  String busy = '';

  /// (3.198.0 – Approvals on HR Home's Quick actions) the requests of the people who report to him that are NOT on an Approval
  /// Workflow (those come as its steps above): his team's leave and "set a day right" – Approve / Refuse right here
  List<Map> teamLeave = const [], teamReg = const [];

  /// (3.239.0 – his words of 18-12-2026: "app madhe approvals madhe waiting diste but approved and rejected madhe je kel te disat nahi … adhi je
  /// approved kel asel tr approved madhe and reject kel asel tr tyat ghe") what HE decided – Approved / Rejected: a leave, a day set right and every
  /// other thing of the Approval Workflow whose step he decided that way, the ones of before too (rcl-hr `myDecided`); an HR server of before: none
  List<Map> decided = const [];

  Future<void> _teamDecide(Map q, bool ok, {required bool leave}) async {
    var note = '';
    if (!ok) {
      final r = await _askReason(context, 'Why do you reject it?', 'नाकारण्याचे कारण?', yesEn: 'Reject', yesMr: 'नाकारा');
      if (r == null) return;
      note = r;
    }
    if (!mounted) return;
    setState(() => busy = '${leave ? 'tl' : 'tr'}:${q['id']}');
    try {
      await widget.ask({'action': leave ? 'teamLeaveDecide' : 'teamRegDecide', 'id': q['id'], 'decision': ok ? 'approved' : 'refused', 'note': note});
      if (!mounted) return;
      toast(context, ok ? _t('Approved.', 'मंजूर.') : _t('Rejected.', 'नाकारले.'));
      busy = '';
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = '';
          err = errText(e);
        });
      }
    }
  }

  /// (3.218.0) Send back with a question – his team's request (teamLeaveDecide / teamRegDecide 'back') or a step of an Approval Workflow
  /// (wfDecide back: true). It keeps waiting with him; the employee answers in My Requests. true = sent
  Future<bool> _back(Map q, {bool? leave, String? note}) async {
    final n = note ?? await askSendBack(context, '${q['name'] ?? ''}', files: leave != null || kFileKinds.contains('${q['kind']}'), colleagues: q['kind'] == 'new_employee');
    if (n == null || !mounted) return false;
    final id = leave == null ? '${q['kind']}:${q['ref']}' : '${leave ? 'tl' : 'tr'}:${q['id']}';
    setState(() => busy = id);
    try {
      final r = leave == null
          ? await widget.ask({'action': 'wfDecide', 'kind': q['kind'], 'ref': q['ref'], 'back': true, 'note': n})
          : await widget.ask({'action': leave ? 'teamLeaveDecide' : 'teamRegDecide', 'id': q['id'], 'decision': 'back', 'note': n});
      if (!mounted) return true;
      toast(context, _t('Your question is sent.', 'तुमचा प्रश्न विचारून परत पाठवले.'));
      if (leave == null) {
        setState(() {
          busy = '';
          err = '';
          steps = [for (final x in (r['rows'] as List? ?? const []).whereType<Map>()) if (x['flow'] != true) x];
        });
      } else {
        busy = '';
        await _load();
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = '';
          err = errText(e);
        });
      }
      return false;
    }
  }

  /// (3.262.0 – "I should be able to give the leave from 1st till 6th") approve a leave with the days he gives – the same action as his Approve, with
  /// `from`, `to` and why; a refusal of the server is shown on that page (nothing was decided). true = done
  Future<bool> _give(Map q, String from, String to, String why, {required bool step}) async {
    final r = await widget.ask(step ? {'action': 'wfDecide', 'kind': q['kind'], 'ref': q['ref'], 'ok': true, 'from': from, 'to': to, 'note': why} : {'action': 'teamLeaveDecide', 'id': q['id'], 'decision': 'approved', 'from': from, 'to': to, 'note': why});
    if (!mounted) return true;
    toast(context, !step ? _t('Approved for the selected days.', 'तुम्ही दिलेल्या दिवसांसह मंजूर.') : r['final'] == true ? _t('Approved.', 'मंजूर.') : _t('Approved. It has moved to the next step.', 'मंजूर. पुढच्या step कडे गेले.'));
    if (step) {
      setState(() {
        err = '';
        steps = [for (final x in (r['rows'] as List? ?? const []).whereType<Map>()) if (x['flow'] != true) x];
      });
    } else {
      await _load();
    }
    return true;
  }

  /// Reject · Ask · Approve in one row (3.267.0 – his approved picture Final_3)
  Widget _three(String id, {required String pre, required VoidCallback no, VoidCallback? back, required VoidCallback yes, String yesText = ''}) => Padding(
        padding: const EdgeInsets.only(top: DS.s3),
        child: Row(children: [
          Expanded(child: rkButton(_t('Reject', 'नाकारा'), key: Key('$pre-no-$id'), kind: RK.red, height: 44, size: 14, onTap: busy.isNotEmpty ? null : no)),
          const SizedBox(width: DS.s2),
          if (back != null) ...[Expanded(child: rkButton(_t('Ask', 'विचारा'), key: Key('$pre-back-$id'), kind: RK.line, height: 44, size: 14, onTap: busy.isNotEmpty ? null : back)), const SizedBox(width: DS.s2)],
          Expanded(child: rkButton(yesText.isEmpty ? _t('Approve', 'मंजूर') : yesText, key: Key('$pre-yes-$id'), height: 44, size: 14, busy: busy == id, onTap: busy.isNotEmpty ? null : yes)),
        ]),
      );

  /// whose, what, why – with the kind on the right
  Widget _who(Map q, String line, {String photo = '', String tag = '', String sub = ''}) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        rkFace('${q['name'] ?? ''}', photo),
        const SizedBox(width: DS.s3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text('${q['name'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3)),
            m.Text(line, style: TextStyle(fontSize: 13, color: sk.ink, height: 1.4)),
            if (q['official'] is! Map && '${q['reason'] ?? ''}'.isNotEmpty) m.Text('${_t('Reason', 'कारण')}: ${q['reason']}', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.4)),
            if ('${q['code'] ?? ''}'.isNotEmpty || sub.isNotEmpty) m.Text([if ('${q['code'] ?? ''}'.isNotEmpty) '${q['code']}', if (sub.isNotEmpty) sub].join('  •  '), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.45)),
          ]),
        ),
        if (tag.isNotEmpty) ...[const SizedBox(width: DS.s2), rkTag(tag, 'b')],
      ]);

  Widget _teamCard(Map q, {required bool leave}) {
    final id = '${leave ? 'tl' : 'tr'}:${q['id']}';
    final what = leave ? leaveDays(q) : '${dayName('${q['day']}', week: true)}${'${q['in_time'] ?? ''}'.isEmpty ? '' : ' • IN ${q['in_time']}'}${'${q['out_time'] ?? ''}'.isEmpty ? '' : ' • OUT ${q['out_time']}'}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: hrCard(key: Key('team-$id'), padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), [
        _who(q, what, tag: apKind(leave ? 'leave' : 'regularize')),
        if (leave) leavePapersChip(context, widget.ask, q, key: Key('team-papers-$id')),      // (3.235.0) his leave's papers – to look
        // (3.216.0 – his words of 15-12-2026: "approval detana ek tya employee chi histry bghta yeil") his last 3 months, and all of it
        // (3.218.0) Send back: what was asked and answered
        if (talkOf(q).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: TalkView(key: Key('team-talk-$id'), talk: talkOf(q), ask: askOf(q), fold: true)),
        teamStrip(q['h3'] as Map?, key: Key('team-hist-$id'), period: '${q['h3p'] ?? '3'}', onOpen: () => _history(q, leave: leave, decide: (yes) => _teamDecide(q, yes, leave: leave), back: (note) => _back(q, leave: leave, note: note), gone: () => !(leave ? teamLeave : teamReg).any((x) => x['id'] == q['id']), give: (f, t, w) => _give(q, f, t, w, step: false))),
        if (leave && GivenCard.of(q)) GivenCard(given: q['given'], waiting: true),
        if (!leave) RegKind(key: Key('team-kind-$id'), ask: widget.ask, q: q, id: q['id'] as Object), // (3.268.0) Personal / Official
        if (!leave && papersOf(q).isNotEmpty) ChatFiles(papersOf(q)),
        _three(id, pre: 'team', no: () => _teamDecide(q, false, leave: leave), back: () => _back(q, leave: leave), yes: () => _teamDecide(q, true, leave: leave)),
        if (leave && mayGive(q)) giveButton(context, key: Key('team-give-$id'), ask: widget.ask, id: q['id'], name: '${q['name'] ?? ''}', code: '${q['code'] ?? ''}', busy: busy.isNotEmpty, quiet: true, send: (f, t, w) => _give(q, f, t, w, step: false)),
      ]),
    );
  }

  /// (3.216.0) a leave / regularize request opened with its person's attendance of a period – decided there as on its card
  Future<void> _history(Map q, {required bool leave, required Future<void> Function(bool yes) decide, Future<bool> Function(String note)? back, required bool Function() gone, Future<bool> Function(String from, String to, String why)? give}) => Navigator.of(context).push<bool>(hrRoute<bool>(TeamHistoryScreen(
        ask: widget.ask,
        id: q['employee_id'],
        name: '${q['name'] ?? ''}',
        code: '${q['code'] ?? ''}',
        request: q,
        leave: leave,
        decide: (yes) async {
          await decide(yes);
          return gone();
        },
        sendBack: back,
        give: give,
      )));

  Future<void> _stepDecide(Map q, bool ok) async {
    var note = '';
    if (!ok) {
      final r = await _askReason(context, 'Why do you reject it?', 'नाकारण्याचे कारण?', yesEn: 'Reject', yesMr: 'नाकारा');
      if (r == null) return;
      note = r;
    }
    if (!mounted) return;
    setState(() => busy = '${q['kind']}:${q['ref']}');
    try {
      final r = await widget.ask({'action': 'wfDecide', 'kind': q['kind'], 'ref': q['ref'], 'ok': ok, 'note': note});
      if (!mounted) return;
      toast(context, r['rejected'] == true ? _t('Rejected.', 'नाकारले.') : r['final'] == true ? _t('Approved.', 'मंजूर.') : _t('Approved. It has moved to the next step.', 'मंजूर. पुढच्या step कडे गेले.'));
      setState(() {
        busy = '';
        err = '';
        steps = [for (final x in (r['rows'] as List? ?? const []).whereType<Map>()) if (x['flow'] != true) x];
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = '';
          err = errText(e);
        });
      }
    }
  }

  Widget _stepCard(Map q) {
    final id = '${q['kind']}:${q['ref']}', n = (q['step'] as num? ?? 0).toInt() + 1, of = q['of'] ?? 1;
    // (3.237.0) each step with what it is ("Verification + Final approval" – one action), and who is told at the end
    final fy = [for (final x in (q['fyi'] as List? ?? const [])) '$x'].where((x) => x.isNotEmpty).toList();
    final next = [for (final c in (q['chain'] as List? ?? const []).whereType<Map>()) if (c['done'] != true && c['here'] != true) '${c['name'] ?? ''}${stepLabel(c).isEmpty ? '' : ' (${stepLabel(c)})'}'].join(', ');
    final chain = [if (next.isNotEmpty) _t('then $next', 'नंतर $next'), if (fy.isNotEmpty) _t('told at the end: ${fy.join(', ')}', 'शेवटी कळवले: ${fy.join(', ')}')].join('  •  ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: hrCard(key: Key('wf-$id'), padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), [
        _who(q, '${q['text'] ?? ''}', tag: apKind('${q['kind']}', '${q['what'] ?? ''}'), sub: [if (of != 1) _t('Step $n of $of', 'Step $n / $of'), if (chain.isNotEmpty) chain].join('  •  ')),
        if (q['kind'] == 'leave') leavePapersChip(context, widget.ask, q, id: q['ref'], key: Key('wf-papers-$id')),      // (3.235.0) the leave's papers – to look
        // (3.263.0, rcl-hr step 47) an emergency leave / a late correction: its papers – only for the person whose step it is (spPaper), opened in the app
        if (q['kind'] == 'special')
          for (final f in (q['papers'] as List? ?? const []).whereType<Map>())
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: stateChip('${_t('Paper', 'कागद')}: ${f['name'] ?? ''}', 'w', key: Key('wf-sp-$id-${f['n']}'), onTap: () {
                final name = '${f['name'] ?? ''}';
                Navigator.of(context).push<void>(MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => FileViewer(title: '${q['name'] ?? ''}', files: [
                    ViewFile(name: name, mime: name.toLowerCase().endsWith('.pdf') ? 'application/pdf' : 'image/jpeg', sub: '', link: () async => '${(await widget.ask({'action': 'spPaper', 'id': q['ref'], 'n': f['n']}))['url']}'),
                  ]),
                ));
              }),
            ),
        // (3.258.0) a loan / a salary advance: the checks of the company's rules, the months, his papers – to look
        if (q['loan'] == true)
          Padding(padding: const EdgeInsets.only(top: 6), child: stateChip((q['files'] is num ? (q['files'] as num).toInt() : 0) > 0 ? _t('Checks · documents ${q['files']}', 'तपासणी · कागद ${q['files']}') : _t('Checks', 'तपासणी'), 'w', key: Key('wf-loan-$id'), onTap: () => Navigator.of(context).push<void>(hrRoute(LoanOneScreen(ask: widget.ask, id: q['ref']))))),
        // (3.275.0, rcl-hr step 57) a salary adjustment, a change of a recovery: before → after, its papers – to look
        if (q['kind'] == 'pay_adjust' || q['kind'] == 'recovery')
          Padding(padding: const EdgeInsets.only(top: 6), child: stateChip((q['files'] is num ? (q['files'] as num).toInt() : 0) > 0 ? _t('Details · documents ${q['files']}', 'माहिती · कागद ${q['files']}') : _t('Details', 'माहिती'), 'w', key: Key('wf-money-$id'), onTap: () => Navigator.of(context).push<void>(hrRoute(MoneyOneScreen(ask: widget.ask, kind: '${q['kind']}', id: q['ref']))))),
        if ((q['kind'] == 'leave' || q['kind'] == 'regularize') && q['employee_id'] != null)
          teamStrip(q['h3'] as Map?, key: Key('wf-hist-$id'), period: '${q['h3p'] ?? '3'}', onOpen: () => _history(q, leave: q['kind'] == 'leave', decide: (yes) => _stepDecide(q, yes), back: q['back'] == true ? (note) => _back(q, note: note) : null, gone: () => !steps.any((x) => '${x['kind']}:${x['ref']}' == id), give: (f, t, w) => _give(q, f, t, w, step: true))),
        if ((q['kind'] == 'leave' || q['kind'] == 'special') && GivenCard.of(q)) GivenCard(given: q['given'], waiting: true),
        // (3.274.0) a bank change whose IFSC is another bank's – seen before it is approved
        if ('${q['bank_right'] ?? ''}'.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: m.Text(_t('Check: this IFSC is of ${q['bank_right']}, not of the bank written. See the passbook before you approve.', 'तपासा: हा IFSC ${q['bank_right']} चा आहे, लिहिलेल्या bank चा नाही. मंजूर करण्यापूर्वी passbook पाहा.'), key: Key('wf-ifsc-$id'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: lateInk(), height: 1.35)),
          ),
        // (3.218.0) Send back: what was asked and answered
        if (talkOf(q).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: TalkView(key: Key('wf-talk-$id'), talk: talkOf(q), ask: askOf(q), fold: true)),
        if (q['kind'] == 'regularize' && q['ref'] != null) RegKind(key: Key('wf-kind-$id'), ask: widget.ask, q: q, id: q['ref'] as Object), // (3.268.0) Personal / Official
        if (papersOf(q).isNotEmpty) ChatFiles(papersOf(q)),
        _three(id, pre: 'wf', no: () => _stepDecide(q, false), back: q['back'] == true ? () => _back(q) : null, yes: () => _stepDecide(q, true)),
        if ((q['kind'] == 'leave' || q['kind'] == 'special') && mayGive(q)) giveButton(context, special: q['kind'] == 'special', key: Key('wf-give-$id'), ask: widget.ask, id: q['ref'], name: '${q['name'] ?? ''}', code: '${q['code'] ?? ''}', busy: busy.isNotEmpty, quiet: true, send: (f, t, w) => _give(q, f, t, w, step: true)),
      ]),
    );
  }

  /// (3.239.0) one thing he decided: whose, what, his decision (when, as which step, his note) and where it stands now
  Widget _doneCard(Map q) {
    final id = '${q['kind']}:${q['ref']}', mine = (q['mine'] as Map?) ?? const {}, ok = mine['decision'] == 'approved', now = '${q['now'] ?? ''}';
    final at = DateTime.tryParse('${mine['at'] ?? ''}')?.toUtc().add(const Duration(hours: 5, minutes: 30));
    final when = at == null ? '' : '${two(at.day)}-${two(at.month)}-${at.year} ${two(at.hour)}:${two(at.minute)}';
    final as = '${mine['as'] ?? ''}', note = '${mine['note'] ?? ''}';
    final you = ok ? _t('You approved', 'तुम्ही मंजूर केले') : _t('You rejected', 'तुम्ही नाकारले');
    final (String chip, String tone) = now == 'approved'
        ? (_t('Approved', 'मंजूर'), 'a')
        : now == 'refused'
            ? (_t('Rejected', 'नाकारले'), 'x')
            : now == 'cancelled'
                ? (_t('Deleted', 'Delete केले'), '')
                : (_t('Pending', 'बाकी'), 'w');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: hrCard(key: Key('done-$id'), padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          rkFace('${q['name'] ?? ''}', '', size: 42),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text([q['name'], q['code']].where((v) => '${v ?? ''}'.isNotEmpty).join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
              m.Text('${q['what'] ?? ''}: ${q['text'] ?? ''}', style: TextStyle(fontSize: 13, color: sk.ink, height: 1.35)),
              if ('${q['reason'] ?? ''}'.isNotEmpty) m.Text('${_t('Reason', 'कारण')}: ${q['reason']}', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
              m.Text([you + (when.isEmpty ? '' : ' • $when'), if (as.isNotEmpty) _t('as $as', '$as म्हणून')].join(' • '),
                  key: Key('done-mine-$id'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ok ? C.ink : C.bad, height: 1.4)),
              if (note.isNotEmpty) m.Text('“$note”', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35, fontStyle: FontStyle.italic)),
              if (now == 'pending' && '${q['waits'] ?? ''}'.isNotEmpty) m.Text(_t('Now pending with ${q['waits']}', 'आता थांबले: ${q['waits']}'), key: Key('done-waits-$id'), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
            ]),
          ),
          const SizedBox(width: 8),
          stateChip(chip, tone, key: Key('done-now-$id')),
        ]),
        if (q['kind'] == 'leave') leavePapersChip(context, widget.ask, q, id: q['ref'], key: Key('done-papers-$id')),      // its papers – to look
        // (3.241.0 – his answers: the HR office too, "Month open asepryant") an approved leave / day set right the HR office may still delete (the server says del)
        if (q['del'] == true && now == 'approved')
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(alignment: Alignment.centerLeft, child: stateChip(_t('Delete…', 'Delete…'), 'x', key: Key('done-del-$id'), onTap: () => _doneDelete(q))),
          ),
      ]),
    );
  }

  // (3.241.0) Delete with the reason – leaveRemove / regRemove (their own checks: never his own, the month open); he is told
  Future<void> _doneDelete(Map q) async {
    final leave = q['kind'] == 'leave', who = '${q['name'] ?? ''}';
    final why = await askNote(context, leave ? _t('Delete $who\'s leave?', '$who यांची रजा Delete करायची?') : _t('Delete $who\'s request?', '$who यांची विनंती Delete करायची?'),
        label: _t('Reason for cancelling', 'का Delete करता?'), ok: _t('Delete', 'Delete करा'), danger: true, max: 200, neededMsg: _t('Please enter the reason for cancelling.', 'का Delete करता ते लिहा.'),
        body: [m.Text(leave ? _t('Approved · ${q['text'] ?? ''}. His days then count by his punches; he is told. Only while the month is open.', 'मंजूर · ${q['text'] ?? ''}. त्याचे दिवस मग punch प्रमाणे धरले जातात; त्याला कळवले जाते. Month open असेपर्यंतच.')
            : _t('Approved · ${q['text'] ?? ''}. The day goes back to what counted before it; he is told. Only while the month is open.', 'मंजूर · ${q['text'] ?? ''}. तो दिवस आधी जसा होता तसा धरला जातो; त्याला कळवले जाते. Month open असेपर्यंतच.'), style: TextStyle(fontSize: 14, color: sk.muted, height: 1.4))]);
    if (why == null || !mounted) return;
    try {
      await widget.ask({'action': leave ? 'leaveRemove' : 'regRemove', 'id': q['ref'], 'reason': why});
      if (!mounted) return;
      toast(context, leave ? _t('The leave is cancelled and the employee is informed.', 'रजा Delete केली – त्याला कळवले.') : _t('The request is cancelled and the employee is informed.', 'विनंती Delete केली – त्याला कळवले.'));
      _load();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // (3.186.0) the steps of HR's Approval Workflow that wait for him – a server of before does not know it: nothing of it then
      final w = tab == 'waiting' ? await widget.ask({'action': 'wfMine', 'h3': 'this'}).catchError((Object _) => <String, dynamic>{}) : <String, dynamic>{};      // (3.216.0) h3: a leave / regularize request's person – his last 3 months
      final r = await widget.ask({'action': 'flowList', 'tab': tab});
      // (3.198.0) his team's – asked quietly: a person nobody reports to (or a server of before) has none
      final tl = tab == 'waiting' ? await widget.ask({'action': 'teamLeaves', 'h3': 'this'}).catchError((Object _) => <String, dynamic>{}) : <String, dynamic>{};
      final tr2 = tab == 'waiting' ? await widget.ask({'action': 'teamRegs', 'h3': 'this'}).catchError((Object _) => <String, dynamic>{}) : <String, dynamic>{};
      final dd = tab != 'waiting' ? await widget.ask({'action': 'myDecided', 'tab': tab}).catchError((Object _) => <String, dynamic>{}) : <String, dynamic>{};      // (3.239.0) what he decided
      if (!mounted) return;
      setState(() {
        decided = [for (final x in (dd['rows'] as List? ?? const []).whereType<Map>()) x];
        teamLeave = [for (final x in (tl['rows'] as List? ?? const []).whereType<Map>()) if (x['flow'] == null) x];
        teamReg = [for (final x in (tr2['rows'] as List? ?? const []).whereType<Map>()) if (x['flow'] == null) x];
        steps = [for (final x in (w['rows'] as List? ?? const []).whereType<Map>()) if (x['flow'] != true) x];
        rows = (r['rows'] as List? ?? const []).whereType<Map>().toList();
        loading = false;
        err = '';
      });
    } catch (e) {
      if (leaveIfRefused(context, e)) return;
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  void _pick(String t) {
    setState(() {
      tab = t;
      loading = true;
    });
    _load();
  }

  /// (3.267.0) a punch from outside decided on its card (its proof opens with a touch) – flowDecide, the server's checks as on its own page
  Future<void> _flow(Map f, String how) async {
    var note = '';
    if (how != 'yes') {
      final r = how == 'back' ? await askSendBack(context, '${f['name'] ?? ''}', colleagues: f['kind'] == 'new_employee') : await _askReason(context, 'Why do you reject it?', 'नाकारण्याचे कारण?', yesEn: 'Reject', yesMr: 'नाकारा');
      if (r == null || !mounted) return;
      note = r;
    }
    setState(() => busy = 'fl:${f['id']}');
    try {
      await widget.ask({'action': 'flowDecide', 'id': f['id'], if (how == 'back') 'back': true else 'ok': how == 'yes', 'note': note});
      if (!mounted) return;
      toast(context, how == 'back' ? _t('Your question is sent.', 'तुमचा प्रश्न पाठवला.') : how == 'yes' ? _t('Approved.', 'मंजूर.') : _t('Rejected.', 'नाकारले.'));
      busy = '';
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = '';
          err = errText(e);
        });
      }
    }
  }

  /// the kinds that are pending, each with how many (the chips)
  String kind = '';
  Map<String, int> get _kinds {
    final n = <String, int>{};
    void one(String k) => n[k] = (n[k] ?? 0) + 1;
    for (final q in steps) {
      one('${q['kind']}');
    }
    for (final _ in teamLeave) {
      one('leave');
    }
    for (final _ in teamReg) {
      one('regularize');
    }
    for (final q in rows) {
      one('${q['kind']}');
    }
    return n;
  }

  String _what(Map f) => f['kind'] == 'outside_punch'
      ? _t('${f['punch'] == 'out' ? 'PUNCH OUT' : 'PUNCH IN'} from outside · ${_dmy(f['day'])} ${_hm(f['at'])}${'${f['distance'] ?? ''}'.isEmpty ? '' : ' · ${f['distance']} from ${f['place']}'}',
          'बाहेरून ${f['punch'] == 'out' ? 'PUNCH OUT' : 'PUNCH IN'} · ${_dmy(f['day'])} ${_hm(f['at'])}${'${f['distance'] ?? ''}'.isEmpty ? '' : ' · ${f['place']} पासून ${f['distance']}'}')
      : _t('New employee · added by ${f['asked_by']}', 'नवीन employee · ${f['asked_by']} ने जोडला');

  @override
  Widget build(BuildContext context) {
    final kinds = tab == 'waiting' && !loading ? _kinds : const <String, int>{}, total = kinds.values.fold(0, (a, b) => a + b);
    if (!kinds.containsKey(kind)) kind = '';
    bool on(String k) => kind.isEmpty || kind == k;
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: _t('Approvals', 'Approvals'), sub: _t('Everything waiting for you, in one place', 'तुमच्याकडे थांबलेले सगळे एका ठिकाणी')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('appr-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          _tabs([('waiting', total > 0 ? 'Pending $total' : 'Pending', total > 0 ? 'बाकी $total' : 'बाकी'), ('approved', 'Approved', 'मंजूर'), ('rejected', 'Rejected', 'नाकारलेले')], tab, _pick),
          if (kinds.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: DS.s2),
              child: rkChips([('', '${_t('All', 'सगळे')} $total'), for (final e in kinds.entries) (e.key, '${apKind(e.key, _whatOf(e.key))} ${e.value}')], kind, (k) => setState(() => kind = k), prefix: 'apk-'),
            ),
          const SizedBox(height: DS.s3),
          if (tab == 'waiting') AsksForMe(ask: widget.ask, newEmployee: true), // (3.274.0) a question about a new employee he started or checked
          if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('appr-err')),
          if (loading) const SkeletonList(tiles: 0, rows: 3), // (3.203.0) a tab's first look – a pull to refresh keeps what is shown
          if (!loading && tab == 'waiting') ...[
            for (final q in steps) if (on('${q['kind']}')) _stepCard(q),
            if (on('leave')) for (final q in teamLeave) _teamCard(q, leave: true),
            if (on('regularize')) for (final q in teamReg) _teamCard(q, leave: false),
          ],
          if (!loading && tab != 'waiting') for (final q in decided) _doneCard(q), // (3.239.0) what he decided – newest first
          if (!loading && rows.isEmpty && err.isEmpty && (tab != 'waiting' ? decided.isEmpty : steps.isEmpty && teamLeave.isEmpty && teamReg.isEmpty))
            rkEmpty(Icons.fact_check_outlined, tab == 'waiting' ? _t('Nothing is pending', 'काही बाकी नाही') : _t('Nothing here yet', 'इथे अजून काही नाही'),
                tab == 'waiting' ? _t('Requests of your team that need your approval come here.', 'तुमच्या मंजुरीसाठी आलेल्या विनंत्या इथे दिसतात.') : _t('What you decide is listed here.', 'तुम्ही घेतलेले निर्णय इथे दिसतात.'), key: const Key('appr-none')),
          if (!loading) for (final f in rows) if (on('${f['kind']}') || tab != 'waiting') _flowCard(f),
        ]),
      ),
    );
  }

  String _whatOf(String k) => '${steps.where((q) => q['kind'] == k).firstOrNull?['what'] ?? ''}';

  Widget _flowCard(Map f) {
    final out = f['kind'] == 'outside_punch', id = 'fl:${f['id']}', st = '${f['status']}', n = (f['step'] as num? ?? 0).toInt() + 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        key: Key('appr-${f['id']}'),
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          // (3.201.0 – his step-by-step pictures) a Smart Onboarding opens its steps (Papers · Work · Salary · Approve) – the server
          // refuses an approval past a step not done; a person who may not open the steps gets this screen as before
          final smart = '${f['smart'] ?? ''}';
          if (smart.isNotEmpty) {
            await Navigator.of(context).push<void>(hrRoute(SmartOpenScreen(ask: widget.ask, id: smart, refused: () => ApprovalOpenScreen(ask: widget.ask, id: '${f['id']}'))));
            _load();
            return;
          }
          final changed = await Navigator.of(context).push<bool>(hrRoute(ApprovalOpenScreen(ask: widget.ask, id: '${f['id']}')));
          if (changed == true) _load();
        },
        child: hrCard(padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), [
          _who({'name': f['name'], 'code': f['code'], 'reason': f['reason']}, _what(f), photo: '${f['photo'] ?? ''}', tag: apKind('${f['kind']}'), sub: st == 'pending' ? [if ((f['of'] ?? 1) != 1) _t('Step $n of ${f['of']}', 'Step $n / ${f['of']}'), if ('${f['waits'] ?? ''}'.isNotEmpty) '${f['waits']}'].join('  •  ') : ''),
          if ('${f['note'] ?? ''}'.isNotEmpty) m.Text('${f['note']}', style: TextStyle(fontSize: 13, color: lateInk(), height: 1.35)),
          if (st != 'pending') Padding(padding: const EdgeInsets.only(top: DS.s2), child: st == 'approved' ? rkTag(_t('Approved', 'मंजूर'), 'g') : rkTag(_t('Rejected', 'नाकारले'), 'r')),
          if (talkOf(f).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: TalkView(talk: talkOf(f), ask: askOf(f), fold: true)),
          if (st == 'pending' && f['can'] == true && out) ...[
            Padding(padding: const EdgeInsets.only(top: DS.s2), child: Row(children: [Icon(Icons.photo_camera_outlined, size: 17, color: waitInk()), const SizedBox(width: 6), m.Text(_t('Photo and place • View', 'Photo आणि जागा • पहा'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: waitInk()))])),
            _three(id, pre: 'appr', no: () => _flow(f, 'no'), back: f['back'] == true ? () => _flow(f, 'back') : null, yes: () => _flow(f, 'yes')),
          ] else if (st == 'pending' && f['can'] == true)
            Padding(padding: const EdgeInsets.only(top: DS.s2), child: Align(alignment: Alignment.centerRight, child: m.Text(_t('Open and review ›', 'उघडून तपासा ›'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: waitInk())))),
        ]),
      ),
    );
  }
}

/// One thing with its proof and the decision of the person it waits for. Pops true when something was decided.
class ApprovalOpenScreen extends StatefulWidget {
  const ApprovalOpenScreen({super.key, required this.ask, required this.id});
  final HrAsk ask;
  final String id;
  @override
  State<ApprovalOpenScreen> createState() => _ApprovalOpenScreenState();
}

class _ApprovalOpenScreenState extends State<ApprovalOpenScreen> {
  Map f = const {};
  bool loading = true, busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'flowOpen', 'id': widget.id});
      if (!mounted) return;
      setState(() {
        f = (r['flow'] as Map?) ?? const {};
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

  Future<void> _decide(bool ok) async {
    var note = '';
    if (!ok) {
      final r = await _askReason(context, 'Why do you reject it?', 'नाकारण्याचे कारण?', yesEn: 'Reject', yesMr: 'Reject');
      if (r == null) return;
      note = r;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      final r = await widget.ask({'action': 'flowDecide', 'id': widget.id, 'ok': ok, 'note': note});
      if (!mounted) return;
      final st = '${(r['flow'] as Map?)?['status'] ?? ''}';
      toast(context, st == 'approved' ? _t('Approved.', 'Approve झाले.') : st == 'rejected' ? _t('Rejected.', 'Reject झाले.') : _t('Done. Sent to the next step.', 'झाले – पुढच्या step कडे गेले.'));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  /* (3.240.0, rcl-hr #278 – his words: "chat pn krta yawa") a punch from outside: Send back with a question – it keeps waiting at its step (nothing is
   * approved or refused by it); he answers in My Requests; the question and his answer are shown here */
  Future<void> _sendBack() async {
    final n = await askSendBack(context, '${f['name'] ?? ''}', colleagues: f['kind'] == 'new_employee');
    if (n == null || !mounted) return;
    setState(() => busy = true);
    try {
      final r = await widget.ask({'action': 'flowDecide', 'id': widget.id, 'back': true, 'note': n});
      if (!mounted) return;
      toast(context, _t('Your question is sent.', 'तुमचा प्रश्न विचारून परत पाठवले.'));
      setState(() {
        busy = false;
        err = '';
        if (r['flow'] is Map) f = {...f, ...(r['flow'] as Map)};
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  Future<void> _go(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final near = (f['near'] as List? ?? const []).whereType<Map>().toList(), photos = (f['photo_list'] as List? ?? const []).whereType<Map>().toList(), chain = (f['chain'] as List? ?? const []).whereType<Map>().toList();
    final steps = (f['steps'] as List? ?? const []).whereType<Map>().toList(), outside = f['kind'] == 'outside_punch', can = f['can'] == true;
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: outside ? 'Outside punch' : 'New employee', mr: outside ? 'बाहेरून punch' : 'नवीन employee', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 4)
          : ListView(key: const Key('appr-open'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
              if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('appr-open-err')),
              hrCard([
                Row(children: [
                  _face(f, size: 46),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      m.Text('${f['name'] ?? ''}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                      m.Text(outside ? '${f['punch'] == 'out' ? 'PUNCH OUT' : 'PUNCH IN'} · ${_dmy(f['day'])} ${_hm(f['at'])} · ${siteShow(f['site'])}' : _t('Added by ${f['asked_by'] ?? ''} · ${siteShow(f['site'])}', '${f['asked_by'] ?? ''} ने जोडला · ${siteShow(f['site'])}'), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                    ]),
                  ),
                ]),
              ]),
              if (outside) ...[
                const SizedBox(height: 10),
                hrCard(key: const Key('appr-where'), [
                  Text('Where he was', mr: 'तो कुठे होता', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                  const SizedBox(height: 6),
                  for (final (i, n) in near.indexed)
                    m.Text(i == 0 ? _t('Nearest work location: ${n['name']} – ${n['distance']} away', 'जवळची work place: ${n['name']} – ${n['distance']} लांब') : _t('Next: ${n['name']} – ${n['distance']}', 'पुढची: ${n['name']} – ${n['distance']}'),
                        style: TextStyle(fontSize: 13, height: 1.4, fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400, color: i == 0 ? C.bad : sk.muted)),
                  if (near.isEmpty && '${f['place'] ?? ''}'.isNotEmpty) m.Text(_t('Nearest work location: ${f['place']} – ${f['distance']} away', 'जवळची work place: ${f['place']} – ${f['distance']} लांब'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.bad)),
                  if (f['lat'] is num && f['lng'] is num)
                    Align(alignment: Alignment.centerLeft, child: TextButton.icon(key: const Key('appr-map'), onPressed: () => _go('https://www.google.com/maps?q=${f['lat']},${f['lng']}'), icon: const Icon(Icons.map_outlined, size: 18), label: const Text('Open the place on the map', mr: 'नकाशावर जागा उघडा'))),
                ]),
                const SizedBox(height: 10),
                hrCard(key: const Key('appr-reason'), [
                  Text('Reason', mr: 'कारण', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                  const SizedBox(height: 6),
                  m.Text('${f['reason'] ?? ''}', style: TextStyle(fontSize: 14, height: 1.4, color: sk.ink)),
                  if ('${f['voice_url'] ?? ''}'.isNotEmpty)
                    Align(alignment: Alignment.centerLeft, child: TextButton.icon(key: const Key('appr-voice'), onPressed: () => _go('${f['voice_url']}'), icon: const Icon(Icons.play_circle_outlined, size: 20), label: const Text('Hear his voice', mr: 'त्याचा आवाज ऐका'))),
                ]),
                const SizedBox(height: 10),
                hrCard(key: const Key('appr-photos'), [
                  Text('Proof photos (camera)', mr: 'Proof photo (camera)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final p in photos)
                      if ('${p['url'] ?? ''}'.isNotEmpty) GestureDetector(onTap: () => _go('${p['url']}'), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network('${p['url']}', width: 104, height: 104, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 104, height: 104, color: C.inset, alignment: Alignment.center, child: const Icon(Icons.image_outlined))))),
                    if ('${f['selfie_url'] ?? ''}'.isNotEmpty) GestureDetector(onTap: () => _go('${f['selfie_url']}'), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network('${f['selfie_url']}', width: 104, height: 104, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 104, height: 104, color: C.inset, alignment: Alignment.center, child: const Icon(Icons.person_outlined))))),
                  ]),
                ]),
              ],
              if (!outside) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(_t('The full form and documents are on the web: HR › Employees › New employees › Waiting for me.', 'त्याचा पूर्ण form आणि कागद web वर आहेत: HR › Employees › New employees › Waiting for me.'), help: false, key: const Key('appr-web'))),
              const SizedBox(height: 10),
              hrCard(key: const Key('appr-steps'), [
                Text('Step by step', mr: 'Step by step', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                const SizedBox(height: 6),
                for (final (i, c) in chain.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      stateChip('Step ${i + 1}', i < steps.length ? (steps[i]['ok'] == true ? 'a' : 'x') : c['here'] == true ? 'w' : ''),
                      const SizedBox(width: 8),
                      Expanded(child: m.Text('${c['label'] != null ? stepLabel(c) : c['stage'] == 'verify' ? 'Verify' : 'Approve'} – ${c['name'] ?? ''}${i < steps.length ? ' · ${steps[i]['ok'] == true ? 'done' : 'rejected'}${'${steps[i]['note'] ?? ''}'.isEmpty ? '' : ' · ${steps[i]['note']}'}' : c['here'] == true ? ' · waiting' : ''}', style: TextStyle(fontSize: 13, color: sk.ink, height: 1.35))),
                    ]),
                  ),
              ]),
              // (3.240.0) Send back: what was asked and answered
              if (talkOf(f).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: hrCard(key: const Key('appr-talk'), [TalkView(talk: talkOf(f), ask: askOf(f))])),
              if (can) ...[
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: rkButton(_t('Reject', 'नाकारा'), key: const Key('appr-no'), kind: RK.red, onTap: busy ? null : () => _decide(false))),
                  const SizedBox(width: DS.s2),
                  if (f['back'] == true) ...[Expanded(child: rkButton(_t('Ask', 'विचारा'), key: const Key('appr-back'), kind: RK.line, onTap: busy ? null : _sendBack)), const SizedBox(width: DS.s2)],
                  Expanded(child: rkButton(f['stage'] == 'verify' ? 'Verify' : _t('Approve', 'मंजूर'), key: const Key('appr-yes'), busy: busy, onTap: () => _decide(true))),
                ]),
              ],
            ]),
    );
  }
}

/* ───────────────────────── A PUNCH FROM OUTSIDE: THE REASON AND THE PROOF ───────────────────────── */
/// What he gave: his words, his voice (may be null) and the photos of the camera (each with its moment and place).
class OutsideProof {
  OutsideProof(this.reason, this.voice, this.photos);
  final String reason;
  final Uint8List? voice;
  final List<TakenPhoto> photos;

  /// (3.255.0) kept with the punch on the phone (sealed – AttendStore.add) until HR has it
  Map<String, Object?> toJson() => {'reason': reason, if (voice != null) 'voice': base64Encode(voice!), 'photos': [for (final x in photos) {'jpg': base64Encode(x.jpg), 'at': x.at.toUtc().toIso8601String(), 'lat': x.spot.lat, 'lng': x.spot.lng, 'acc': x.spot.acc}]};
  static OutsideProof fromJson(Map j) => OutsideProof('${j['reason'] ?? ''}', j['voice'] is String ? base64Decode(j['voice'] as String) : null, [
        for (final x in (j['photos'] as List? ?? const []).whereType<Map>())
          TakenPhoto(base64Decode('${x['jpg']}'), DateTime.parse('${x['at']}'), Spot((x['lat'] as num).toDouble(), (x['lng'] as num).toDouble(), (x['acc'] as num).toDouble())),
      ]);
}

/// Sends the proof to its place (rcl-hr proofUrl) and gives the punch's "outside" part. [put]: the upload (api.hrFile). [sent] (3.255.0): what already
/// arrived, by its place in the proof – tried again after HR was busy, it is not sent twice.
Future<Map<String, dynamic>> sendOutsideProof(HrAsk ask, Future<void> Function(String url, List<int> bytes, String type) put, OutsideProof p, [Map<String, String>? sent]) async {
  final had = sent ?? <String, String>{};
  final photos = <Map<String, dynamic>>[];
  for (final (i, x) in p.photos.indexed) {
    if (had['p$i'] == null) {
      final u = await ask({'action': 'proofUrl', 'kind': 'photo'});
      await put('${u['url']}', x.jpg, 'image/jpeg');
      had['p$i'] = '${u['path']}';
    }
    photos.add({'path': had['p$i'], 'at': x.at.toUtc().toIso8601String(), 'lat': x.spot.lat, 'lng': x.spot.lng});
  }
  String? voice = had['v'];
  if (p.voice != null && voice == null) {
    try {
      final u = await ask({'action': 'proofUrl', 'kind': 'voice', 'ext': 'm4a'});
      await put('${u['url']}', p.voice!, 'audio/mp4');
      voice = had['v'] = '${u['path']}';
    } on ApiError catch (e) {
      if (e.code == 'net' || e.code == 'busy' || e.code == 'later' || e.status >= 502) rethrow; // (HR busy, no answer: sent again – his voice is not dropped for that)
      voice = null;
    } catch (_) {
      voice = null; // the voice could not be kept: his words and the photos are enough
    }
  }
  return {'reason': p.reason, if (voice != null) 'voice': voice, 'photos': photos};
}

class OutsideReasonScreen extends StatefulWidget {
  const OutsideReasonScreen({super.key, required this.kind, required this.place, required this.distance});

  /// 'in' / 'out'
  final String kind, place;
  final int distance;
  @override
  State<OutsideReasonScreen> createState() => _OutsideReasonScreenState();
}

class _OutsideReasonScreenState extends State<OutsideReasonScreen> {
  final words = TextEditingController();
  final photos = <TakenPhoto>[];
  Uint8List? voice;
  bool listening = false, busy = false;
  String err = '';

  @override
  void dispose() {
    words.dispose();
    super.dispose();
  }

  String get _far => widget.distance >= 1000 ? '${(widget.distance / 100).round() / 10} km' : '${widget.distance} m';

  Future<void> _listen() async {
    if (listening) {
      await stopListening();
      return;
    }
    setState(() {
      listening = true;
      err = '';
    });
    final keep = SessionScope.read(context).api.keep, rec = await VlVoice.i.allowed(keep);
    if (rec) await VlVoice.i.start(); // his voice is kept while the phone listens – where the phone gives both the microphone
    try {
      final lang = const ['mr', 'hi', 'en'].contains(Lang.i.code) ? Lang.i.code : 'mr';
      final w = await listenOnce(lang, (x) {
        if (mounted) setState(() => words.text = x);
      });
      final v = rec ? await VlVoice.i.stop() : null;
      if (v != null) voice = v;
      if (!mounted) return;
      if (w.trim().isNotEmpty) {
        words.text = w.trim();
      } else if (v != null && words.text.trim().isEmpty) {
        await VlVoice.i.notBoth(keep);
        if (mounted) setState(() => err = _t('No voice was detected. Press the mic and speak again, or type the reason.', 'काहीच ऐकू आले नाही – mic पुन्हा दाबा आणि सांगा, किंवा कारण टाइप करा.'));
      }
    } catch (_) {
      if (rec) await VlVoice.i.stop();
      if (mounted) setState(() => err = _t('The phone could not record your voice. Please type the reason.', 'फोन ऐकू शकला नाही – कारण टाइप करा.'));
    } finally {
      if (mounted) setState(() => listening = false);
    }
  }

  Future<void> _photo() async {
    if (photos.length >= 4 || busy) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      // the camera only (photo.dart cameraShot – never the gallery on a phone); the time and the place are written on the photo
      final p = await cameraShot('${widget.kind == 'out' ? 'PUNCH OUT' : 'PUNCH IN'} from outside', '$_far from ${widget.place}');
      if (p != null && mounted) setState(() => photos.add(p));
    } on PhotoProblem catch (e) {
      if (mounted) setState(() => err = '$e');
    } catch (_) {
      if (mounted) setState(() => err = _t('The photo could not be taken. Please try again.', 'Photo काढता आला नाही – पुन्हा करा.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _done() {
    final r = words.text.trim();
    if (r.length < 10) {
      setState(() => err = _t('Speak or type the reason for marking attendance from outside your work location.', 'कारण सांगा किंवा लिहा – work place च्या बाहेरून हजेरी का लावत आहात.'));
      return;
    }
    if (photos.isEmpty) {
      setState(() => err = _t('Please take at least one photo with the camera as proof.', 'Proof म्हणून किमान एक photo काढा – camera ने, आत्ता.'));
      return;
    }
    Navigator.of(context).pop(OutsideProof(r, voice, List.of(photos)));
  }

  @override
  Widget build(BuildContext context) {
    final out = widget.kind == 'out';
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: out ? 'Punch out – outside' : 'Punch in – outside', mr: out ? 'Punch out – बाहेरून' : 'Punch in – बाहेरून', height: 64),
      body: ListView(key: const Key('outside-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        InfoLine(_t('You are $_far from ${widget.place}. This punch is pending approval. It counts after approval.', 'तुम्ही ${widget.place} पासून $_far लांब आहात. हा punch approval साठी थांबेल – approve झाल्यावरच मोजला जाईल.'), help: false, key: const Key('outside-far')),
        const SizedBox(height: 10),
        hrCard(key: const Key('outside-reason'), [
          Text('1 · Say the reason', mr: '1 · कारण सांगा', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
          const SizedBox(height: 10),
          Center(
            child: GestureDetector(
              key: const Key('outside-mic'),
              onTap: _listen,
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(shape: BoxShape.circle, color: listening ? C.badFill : C.brand, boxShadow: [BoxShadow(color: (listening ? C.shadowDeep : C.shadowDeep).withValues(alpha: .18), spreadRadius: 9)]),
                child: Icon(listening ? Icons.stop_outlined : Icons.mic_outlined, color: C.goldOnBrand, size: 34),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(child: Text(listening ? 'Listening… press to stop' : 'Press and speak – or type below', mr: listening ? 'ऐकत आहे… थांबवायला दाबा' : 'दाबा आणि बोला – किंवा खाली टाइप करा', style: TextStyle(fontSize: 13, color: sk.muted))),
          const SizedBox(height: 10),
          TextField(key: const Key('outside-words'), controller: words, minLines: 2, maxLines: 5, maxLength: 600, decoration: InputDecoration(labelText: _t('What you said (you can correct it)', 'तुम्ही काय सांगितलं (दुरुस्त करू शकता)'), border: const OutlineInputBorder())),
          if (voice != null) Row(children: [const Icon(Icons.graphic_eq_outlined, size: 18, color: C.brandInk), const SizedBox(width: 6), Text('Your voice is kept', mr: 'तुमचा आवाज ठेवला आहे', key: const Key('outside-voice'), style: const TextStyle(fontSize: 13, color: C.brandInk, fontWeight: FontWeight.w600))]),
        ]),
        const SizedBox(height: 10),
        hrCard(key: const Key('outside-photos'), [
          Text('2 · Proof photo', mr: '2 · Proof photo', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
          const SizedBox(height: 4),
          Text('Camera only. The time and location are printed on the photo.', mr: 'फक्त camera – gallery नाही. Photo वर वेळ आणि ठिकाण लिहिले जाते.', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (i, p) in photos.indexed)
              Stack(children: [
                ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(p.jpg, key: Key('outside-photo-$i'), width: 96, height: 96, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 96, height: 96, color: C.brandLift))),
                Positioned(right: 2, top: 2, child: GestureDetector(key: Key('outside-photo-x-$i'), onTap: () => setState(() => photos.removeAt(i)), child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close_rounded, size: 14, color: Colors.white)))),
              ]),
            if (photos.length < 4)
              GestureDetector(
                key: const Key('outside-camera'),
                onTap: _photo,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: C.brandInk, width: 1.5)),
                  alignment: Alignment.center,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.photo_camera_outlined, color: C.muted), const SizedBox(height: 4), Text('Camera', mr: 'Camera', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.muted))]),
                ),
              ),
          ]),
        ]),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(err, bad: true, help: false, key: const Key('outside-err'))),
        const SizedBox(height: 14),
        FilledButton(key: const Key('outside-send'), onPressed: busy ? null : _done, style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)), child: Text(out ? 'Punch out & send' : 'Punch in & send', mr: out ? 'Punch out करा आणि पाठवा' : 'Punch in करा आणि पाठवा')),
      ]),
    );
  }
}

/* ───────────────────────── RELEASE PHONE ───────────────────────── */
class ReleasePhoneScreen extends StatefulWidget {
  const ReleasePhoneScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<ReleasePhoneScreen> createState() => _ReleasePhoneScreenState();
}

class _ReleasePhoneScreenState extends State<ReleasePhoneScreen> {
  List<Map> rows = const [];
  bool loading = true;
  String err = '', q = '';
  /// (05-12-2026) phone binding ON / OFF for everybody – said here; only the Super Admin switches it (bind['may'])
  Map bind = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'devList'});
      if (!mounted) return;
      setState(() {
        rows = (r['devices'] as List? ?? const []).whereType<Map>().where((d) => d['active'] == true).toList();
        bind = (r['bind'] as Map?) ?? const {};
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

  Future<void> _release(Map d) async {
    final why = await _askReason(context, 'Release the phone of ${d['name']}?', '${d['name']} चा phone release करायचा?', yesEn: 'Yes, release', yesMr: 'हो, release करा');
    if (why == null || !mounted) return;
    try {
      await widget.ask({'action': 'devRelease', 'id': d['id'], 'reason': why});
      if (!mounted) return;
      toast(context, _t('Released. The next phone used to sign in will be registered for attendance.', 'Release झाला – पुढच्या sign-in ला हजेरी नवीन phone शी जोडली जाईल.'));
      await _load();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  /// (05-12-2026, his words: "mobile binding … on off kru shakel … off asel tr device binding off asel saglech all user che") the Super Admin's switch
  Future<void> _bindSet(bool on) async {
    final why = await _askReason(context, on ? 'Switch phone binding ON for everybody?' : 'Switch phone binding OFF for everybody?', on ? 'सगळ्यांसाठी phone binding ON करायचे?' : 'सगळ्यांसाठी phone binding OFF करायचे?',
        yesEn: on ? 'Switch ON' : 'Switch OFF', yesMr: on ? 'ON करा' : 'OFF करा');
    if (why == null || !mounted) return;
    try {
      await widget.ask({'action': 'phoneBindSet', 'on': on, 'reason': why});
      if (!mounted) return;
      toast(context, on ? _t('Phone binding is ON for all employees.', 'सगळ्यांसाठी phone binding ON.') : _t('Phone binding is OFF for all employees.', 'सगळ्यांसाठी phone binding OFF.'));
      await _load();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final show = rows.where((d) => q.isEmpty || '${d['name']} ${d['code']}'.toLowerCase().contains(q.toLowerCase())).toList();
    final bindOn = bind['on'] != false;
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Release phone', mr: 'Phone release', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 5)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('phones-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                TextField(key: const Key('phones-q'), onChanged: (v) => setState(() => q = v.trim()), decoration: InputDecoration(hintText: _t('Search employee', 'Employee शोधा'), prefixIcon: const Icon(Icons.search_rounded), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)), isDense: true)),
                const SizedBox(height: 10),
                // (05-12-2026) phone binding ON / OFF – said for everybody; the Super Admin's switch
                if (bind.isNotEmpty)
                  InfoLine(
                      bindOn
                          ? _t('Phone binding is ON. Each employee marks attendance only from the registered phone.', 'Phone binding ON – प्रत्येक जण स्वतःच्या जोडलेल्या phone वरूनच हजेरी लावतो.')
                          : _t('Phone binding is OFF. Attendance can be marked from any phone.', 'सगळ्यांसाठी phone binding OFF – कोणत्याही phone वरून हजेरी; बंद असताना काहीही जोडले / release होत नाही.'),
                      bad: !bindOn,
                      help: false,
                      key: const Key('phones-bind')),
                if (bind['may'] == true)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                        key: const Key('phones-bind-switch'),
                        onPressed: () => _bindSet(!bindOn),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 14)),
                        child: Text(bindOn ? 'Switch OFF for everybody' : 'Switch ON for everybody', mr: bindOn ? 'सगळ्यांसाठी OFF करा' : 'सगळ्यांसाठी ON करा')),
                  ),
                if (bind.isNotEmpty) const SizedBox(height: 10),
                if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('phones-err')),
                if (show.isEmpty && err.isEmpty) InfoLine(_t('No phone is registered for attendance here.', 'इथे हजेरीला जोडलेला phone नाही.'), help: false, key: const Key('phones-none')),
                if (show.isNotEmpty)
                  hrCard(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), [
                    for (final (i, d) in show.indexed)
                      Container(
                        key: Key('phone-${d['id']}'),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: C.line))),
                        child: Row(children: [
                          _face(d, size: 42),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              m.Text('${d['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                              m.Text(['${d['code'] ?? ''}', '${d['model'] ?? ''}', _t('since ${_dmy(d['bound_at'])}', '${_dmy(d['bound_at'])} पासून')].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                            ]),
                          ),
                          OutlinedButton(key: Key('phone-release-${d['id']}'), onPressed: () => _release(d), style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 14)), child: const Text('Release', mr: 'Release')),      // (the app's buttons are as wide as their place: in a row it has its own size)
                        ]),
                      ),
                  ]),
                const SizedBox(height: 10),
                InfoLine(_t('Only employees of this site. Every release is recorded.', 'फक्त या site चे लोक. कोणी, कधी आणि का release केला ते ठेवले जाते.'), help: false),
              ]),
            ),
    );
  }
}

/* ───────────────────────── TRANSFERS ───────────────────────── */
class TransfersScreen extends StatefulWidget {
  const TransfersScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  String tab = 'in', err = '';
  Map setup = const {};
  List<Map> rows = const [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await widget.ask({'action': 'transferSetup'}), r = await widget.ask({'action': 'transferList', 'dir': tab});
      if (!mounted) return;
      setState(() {
        setup = s;
        rows = (r['rows'] as List? ?? const []).whereType<Map>().toList();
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

  void _pick(String t) {
    setState(() {
      tab = t;
      loading = true;
    });
    _load();
  }

  static const _st = {'sent': ('Waiting', 'थांबलेले', 'w'), 'accepted': ('Accepted', 'Accepted', 'a'), 'rejected': ('Rejected', 'Rejected', 'x'), 'cancelled': ('Withdrawn', 'परत घेतले', ''), 'returned': ('Back', 'परत आला', '')};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: hrHead(context, sky: kMeSky, title: 'Transfers', mr: 'Transfers', height: 64),
        body: RefreshIndicator(
          onRefresh: _load,
          child: ListView(key: const Key('tr-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
            _tabs([('in', 'Coming here${(setup['coming'] as num? ?? 0) > 0 ? ' · ${setup['coming']}' : ''}', 'इथे येणारे${(setup['coming'] as num? ?? 0) > 0 ? ' · ${setup['coming']}' : ''}'), ('out', 'Sent from here', 'इथून पाठवलेले')], tab, _pick),
            const SizedBox(height: 12),
            if (setup['may'] == true)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FilledButton.icon(
                  key: const Key('tr-new'),
                  onPressed: () async {
                    final ok = await Navigator.of(context).push<bool>(hrRoute(TransferSendScreen(ask: widget.ask, setup: setup)));
                    if (ok == true) _pick('out');
                  },
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Transfer an employee', mr: 'Employee transfer करा'),
                ),
              ),
            if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('tr-err')),
            if (loading) const SkeletonList(tiles: 0, rows: 3),      // (3.203.0) a tab's first look
            if (!loading && rows.isEmpty && err.isEmpty) InfoLine(tab == 'in' ? _t('No incoming transfers for this site.', 'या site ला कोणी येत नाही.') : _t('Nothing here yet.', 'इथे अजून काही नाही.'), help: false, key: const Key('tr-none')),
            if (!loading)
              for (final t in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    key: Key('tr-${t['id']}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      final ok = await Navigator.of(context).push<bool>(hrRoute(TransferOpenScreen(ask: widget.ask, id: '${t['id']}')));
                      if (ok == true) _load();
                    },
                    child: hrCard(padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), [
                      Row(children: [
                        _face((t['employee'] as Map?) ?? const {}, size: 44),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            m.Text('${(t['employee'] as Map?)?['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                            m.Text('${siteShow(t['from_site'])} › ${siteShow(t['to_site'])} · ${t['mode'] == 'days' ? _t('up to ${_dmy(t['to_day'])}', '${_dmy(t['to_day'])} पर्यंत') : _t('permanent', 'permanent')} · ${_dmy(t['from_day'])}', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                            if (t['status'] == 'sent' && t['travel'] == true) Text('In transit. Can punch at any site.', mr: 'वाटेत आहे – कुठल्याही site वर punch करू शकतो', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                            if ('${t['reject_reason'] ?? ''}'.isNotEmpty) m.Text('${t['reject_reason']}', style: const TextStyle(fontSize: 13, color: C.bad, height: 1.35)),
                          ]),
                        ),
                        () {
                          final s = _st['${t['status']}'] ?? _st['sent']!;
                          return stateChip(_t(s.$1, s.$2), s.$3);
                        }(),
                      ]),
                    ]),
                  ),
                ),
          ]),
        ),
      );
}

/// A small search of people (rcl-hr apprPick): [here] – only of this site. Returns the person chosen, or null.
Future<Map?> _pickPerson(BuildContext context, HrAsk ask, {bool here = false}) => showSheet<Map>(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        List<Map> found = const [];
        Timer? wait;
        return StatefulBuilder(
          builder: (c, set) => SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 14 + MediaQuery.viewInsetsOf(c).bottom),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  key: const Key('pick-q'),
                  autofocus: true,
                  decoration: InputDecoration(hintText: _t('Search employee', 'व्यक्ती शोधा'), prefixIcon: const Icon(Icons.search_rounded), border: const OutlineInputBorder()),
                  onChanged: (v) {
                    wait?.cancel();
                    wait = Timer(const Duration(milliseconds: 300), () async {
                      if (v.trim().length < 2) return;
                      try {
                        final r = await ask({'action': 'apprPick', 'q': v.trim(), if (here) 'here': 1 else 'any': 1});
                        set(() => found = (r['people'] as List? ?? const []).whereType<Map>().take(12).toList());
                      } catch (_) {}
                    });
                  },
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: ListView(shrinkWrap: true, children: [
                    for (final p in found) ListTile(key: Key('pick-${p['id']}'), dense: true, title: m.Text('${p['name']}'), subtitle: m.Text('${p['code']} · ${siteShow(p['site'])}'), onTap: () => Navigator.pop(c, p)),
                  ]),
                ),
              ]),
            ),
          ),
        );
      },
    );

class TransferSendScreen extends StatefulWidget {
  const TransferSendScreen({super.key, required this.ask, required this.setup});
  final HrAsk ask;
  final Map setup;
  @override
  State<TransferSendScreen> createState() => _TransferSendScreenState();
}

class _TransferSendScreenState extends State<TransferSendScreen> {
  Map? who;
  String to = '', mode = 'permanent', toDay = '', err = '';
  final why = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    why.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (who == null) {
      setState(() => err = _t('Please select an employee.', 'Employee निवडा.'));
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask({'action': 'transferSend', 'id': who!['id'], 'to_site': to, 'mode': mode, 'to_day': toDay, 'reason': why.text.trim()});
      if (!mounted) return;
      toast(context, _t('Transfer sent. Pending with the new site.', 'Transfer पाठवला – नवीन site च्या accept ची वाट.'));
      Navigator.of(context).pop(true);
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
    final sites = (widget.setup['sites'] as List? ?? const []).whereType<Map>().toList();
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Transfer employee', mr: 'Employee transfer', height: 64),
      body: ListView(key: const Key('trs-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        _tapCard([
          ListTile(
            key: const Key('trs-who'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_outlined),
            title: who == null ? const Text('Select employee', mr: 'Employee निवडा') : m.Text('${who!['name']}'),
            subtitle: who == null ? null : m.Text('${who!['code']} · ${siteShow(widget.setup['site'])}'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final p = await _pickPerson(context, widget.ask, here: true);
              if (p != null && mounted) setState(() => who = p);
            },
          ),
        ]),
        const SizedBox(height: 10),
        _tapCard([
          DropdownButtonFormField<String>(
            key: const Key('trs-to'),
            initialValue: to.isEmpty ? null : to,
            decoration: InputDecoration(labelText: _t('To site', 'कोणत्या site ला (सगळ्या site)'), border: const OutlineInputBorder()),
            items: [for (final s in sites) DropdownMenuItem(value: '${s['code']}', child: m.Text('${s['code']}'))],
            onChanged: (v) => setState(() => to = v ?? ''),
          ),
          const SizedBox(height: 12),
          _tabs(const [('permanent', 'Permanent', 'Permanent'), ('days', 'Some days', 'काही दिवस')], mode, (v) => setState(() => mode = v)),
          if (mode == 'days')
            ListTile(
              key: const Key('trs-today'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: const Text('Last day at the new site', mr: 'नवीन site वरचा शेवटचा दिवस'),
              subtitle: m.Text(toDay.isEmpty ? '–' : _dmy(toDay)),
              onTap: () async {
                final now = DateTime.now(), d = await showDatePicker(context: context, initialDate: now.add(const Duration(days: 1)), firstDate: now, lastDate: now.add(const Duration(days: 365)));
                if (d != null && mounted) setState(() => toDay = '${d.year}-${two(d.month)}-${two(d.day)}');
              },
            ),
          const SizedBox(height: 12),
          TextField(key: const Key('trs-why'), controller: why, maxLength: 300, decoration: InputDecoration(labelText: _t('Reason', 'कारण'), border: const OutlineInputBorder())),
        ]),
        const SizedBox(height: 10),
        InfoLine(_t('He leaves now. Until the new site\'s HR accepts, he may punch at a work place of any site – the travel day is not lost.', 'तो आत्ता निघतो. नवीन site चा HR accept करेपर्यंत तो कुठल्याही site च्या work place वर punch करू शकतो – प्रवासाचा दिवस जात नाही.'), help: false),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(err, bad: true, help: false, key: const Key('trs-err'))),
        const SizedBox(height: 14),
        FilledButton(key: const Key('trs-send'), onPressed: busy ? null : _send, style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)), child: const Text('Send transfer', mr: 'Transfer पाठवा')),
      ]),
    );
  }
}

class TransferOpenScreen extends StatefulWidget {
  const TransferOpenScreen({super.key, required this.ask, required this.id});
  final HrAsk ask;
  final String id;
  @override
  State<TransferOpenScreen> createState() => _TransferOpenScreenState();
}

class _TransferOpenScreenState extends State<TransferOpenScreen> {
  Map j = const {};
  bool loading = true, busy = false, selected = false;
  String err = '', start = '';
  final picked = <String>{};
  final rep = <Map>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'transferOpen', 'id': widget.id});
      if (!mounted) return;
      setState(() {
        j = r;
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

  Future<void> _run(Map<String, dynamic> body, String en, String mr) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await widget.ask(body);
      if (!mounted) return;
      toast(context, _t(en, mr));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  Future<void> _go(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final t = (j['transfer'] as Map?) ?? const {}, p = (j['person'] as Map?) ?? const {}, papers = (j['papers'] as List? ?? const []).whereType<Map>().toList(), places = (j['places'] as List? ?? const []).whereType<Map>().toList();
    final accept = j['may_accept'] == true, cancel = j['may_cancel'] == true;
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Transfer', mr: 'Transfer', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 4)
          : ListView(key: const Key('tro-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
              if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('tro-err')),
              hrCard(key: const Key('tro-person'), [
                Row(children: [
                  _face(p, size: 54),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      m.Text('${p['name'] ?? ''}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                      m.Text(['${p['code'] ?? ''}', '${p['designation'] ?? ''}', HrCats.name('${p['category'] ?? ''}')].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                      m.Text('${siteShow(t['from_site'])} › ${siteShow(t['to_site'])} · ${t['mode'] == 'days' ? _t('up to ${_dmy(t['to_day'])}', '${_dmy(t['to_day'])} पर्यंत') : 'permanent'}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.ink, height: 1.35)),
                      m.Text(_t('Left ${_dmy(t['from_day'])} ${_hm(t['leaves_at'])} · sent by ${t['sent_by'] ?? ''}', '${_dmy(t['from_day'])} ${_hm(t['leaves_at'])} ला निघाला · ${t['sent_by'] ?? ''} ने पाठवला'), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                      if ('${p['mobile'] ?? ''}'.isNotEmpty) m.Text('${p['mobile']}', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 8),
                m.Text('${t['reason'] ?? ''}', style: TextStyle(fontSize: 14, color: sk.ink, height: 1.4)),
              ]),
              const SizedBox(height: 10),
              hrCard(key: const Key('tro-papers'), [
                Text('Attachments (${papers.length})', mr: 'कागदपत्रं (${papers.length})', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
                const SizedBox(height: 6),
                if (papers.isEmpty) Text('No attachment.', mr: 'कागद जोडलेला नाही.', style: TextStyle(fontSize: 13, color: sk.muted)),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final d in papers) stateChip('${d['name']}', 'w', key: Key('tro-paper-${d['id']}'), onTap: () => _go('${d['url']}'))]),
              ]),
              if (accept) ...[
                const SizedBox(height: 10),
                _tapCard(key: const Key('tro-accept'), [
                  ListTile(
                    key: const Key('tro-start'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: Text('At ${siteShow(t['to_site'])} from', mr: '${siteShow(t['to_site'])} वर कधीपासून'),
                    subtitle: m.Text(start.isEmpty ? _t('Today', 'आज') : _dmy(start)),
                    onTap: () async {
                      final now = DateTime.now(), d = await showDatePicker(context: context, initialDate: now, firstDate: now.subtract(const Duration(days: 3)), lastDate: now.add(const Duration(days: 30)));
                      if (d != null && mounted) setState(() => start = '${d.year}-${two(d.month)}-${two(d.day)}');
                    },
                  ),
                  Text('Where can the employee punch?', mr: 'तो कुठे punch करू शकतो?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
                  const SizedBox(height: 6),
                  _tabs([('all', 'All places of ${siteShow(t['to_site'])}', '${siteShow(t['to_site'])} ची सगळी ठिकाणं'), ('sel', 'Selected', 'निवडलेली')], selected ? 'sel' : 'all', (v) => setState(() => selected = v == 'sel')),
                  if (selected)
                    for (final x in places)
                      CheckboxListTile(key: Key('tro-place-${x['id']}'), dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: picked.contains('${x['id']}'), title: m.Text('${x['name']}'), onChanged: (v) => setState(() => v == true ? picked.add('${x['id']}') : picked.remove('${x['id']}'))),
                  const SizedBox(height: 8),
                  Text('Reporting managers', mr: 'Reporting managers', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final (i, r) in rep.indexed) stateChip('${i + 1}. ${r['name']}  ×', '', key: Key('tro-rep-$i'), onTap: () => setState(() => rep.removeAt(i))),
                    if (rep.length < 5)
                      stateChip(_t('+ Add', '+ जोडा'), 'w', key: const Key('tro-rep-add'), onTap: () async {
                        final x = await _pickPerson(context, widget.ask);
                        if (x != null && mounted && !rep.any((y) => y['id'] == x['id'])) setState(() => rep.add(x));
                      }),
                  ]),
                ]),
                const SizedBox(height: 10),
                InfoLine(_t('On "Accept" he is ${siteShow(t['to_site'])}\'s employee from that day and the HO HR is told.', '"Accept" केल्यावर तो त्या दिवसापासून ${siteShow(t['to_site'])} चा employee होतो आणि HO HR ला कळवले जाते.'), help: false),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('tro-no'),
                      onPressed: busy
                          ? null
                          : () async {
                              final why = await _askReason(context, 'Why do you reject it?', 'नाकारण्याचे कारण?', yesEn: 'Reject', yesMr: 'Reject');
                              if (why != null && mounted) await _run({'action': 'transferReject', 'id': widget.id, 'reason': why}, 'Rejected – he stays where he was.', 'Reject झाले – तो होता तिथेच राहतो.');
                            },
                      style: OutlinedButton.styleFrom(foregroundColor: C.bad, padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('Reject', mr: 'Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('tro-yes'),
                      onPressed: busy ? null : () => _run({'action': 'transferAccept', 'id': widget.id, 'start_day': start, 'places_mode': selected ? 'selected' : 'all', 'place_ids': picked.toList(), 'reporting': [for (final r in rep) r['id']]}, 'Accepted – the HO HR is told.', 'Accept झाले – HO HR ला कळवले.'),
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('Accept', mr: 'Accept'),
                    ),
                  ),
                ]),
              ],
              if (cancel && !accept) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const Key('tro-cancel'),
                  onPressed: busy
                      ? null
                      : () async {
                          final why = await _askReason(context, 'Reason for withdrawing', 'परत का घेताय?', yesEn: 'Take back', yesMr: 'परत घ्या');
                          if (why != null && mounted) await _run({'action': 'transferReject', 'id': widget.id, 'reason': why, 'cancel': 1}, 'Withdrawn. The employee stays at this site.', 'परत घेतले – तो इथेच राहतो.');
                        },
                  style: OutlinedButton.styleFrom(foregroundColor: C.bad),
                  child: const Text('Take back', mr: 'परत घ्या'),
                ),
              ],
            ]),
    );
  }
}
