/* SMART ONBOARDING IN THE APP (3.190.0 – rcl-hr step 30; his words of 05-12-2026: "smart onbording ya nawane theu … FKT PM NAHI JYANA ACCESS
 * AHE TE KRU SHAKTIL WEB AND APP MADHUN"; the pictures Smart_Onboarding_1–4 he approved). The app's own screens – the same server
 * actions, checks and access as the web (rcl-hr lib/act_smart.js):
 *   THE EMPLOYEE (OnboardGateHost – "My HR" of a person who is not an employee yet): the whole app is his onboarding until Head Office
 *     HR approves it – "I agree", his papers (a photo; Lion reads it, he checks and saves), where he works and his details, "Send for
 *     verification", where it waits by name, one paper sent back, approved (then My HR opens as for everybody).
 *   THE OFFICE (SmartOfficeScreen – Me → Smart Onboarding): onboard an employee (name, mobile, e-mail – the Portal makes his sign-in and
 *     sends the welcome; no secret word anywhere), the lists, one onboarding: who started it sees the name and where it waits; who
 *     verifies / approves sees each paper beside what Lion read, the checks, and verifies / approves, sends one paper back, sends it one
 *     step back or closes it.
 * Nothing is kept on the phone; a thing the person may not do is refused by the server with its own words. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/hr_cats.dart';
import '../core/api.dart' show ApiError;
import '../core/ds.dart';
import '../ui/done_pop.dart' show donePop;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/rejoin.dart';
import '../ui/royal.dart';
import '../ui/royal_kit.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/theme.dart' show royal;
import '../ui/widgets.dart' show errText, showSheet, toast;
import 'attach_box.dart' show pickAttFiles;
import 'hr_office.dart' show leaveIfRefused;
import 'attend_reqs.dart' show HrAsk;
import 'attendance.dart' show hrModule;
import 'consent_gate.dart' show lionMay;
import 'hr_me.dart' show docReady, kMeSky;
import 'hr_shell.dart' show hrAsk;
import 'lion_check.dart' show lionWord;
import 'my_docs.dart' show FileViewer, ViewFile;
import 'req_talk.dart' show TalkView, askOf, askSendBack, talkOf; // (3.274.0)
import '../ui/skeleton.dart';
import '../ui/blue.dart' show kPresentBar;
import '../ui/design.dart' show SkeletonList; // (3.203.0)
import '../ui/tokens.dart';

part 'smart_verify.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(Object? d) {
  final m0 = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch('${d ?? ''}');
  return m0 == null ? '${d ?? ''}' : '${m0.group(3)}-${m0.group(2)}-${m0.group(1)}';
}

String _ymd(String d) {
  final m0 = RegExp(r'^(\d{2})-(\d{2})-(\d{4})$').firstMatch(d.trim());
  return m0 == null ? d.trim() : '${m0.group(3)}-${m0.group(2)}-${m0.group(1)}';
}

String _when(Object? t) {
  final x = DateTime.tryParse('${t ?? ''}');
  if (x == null) return '';
  final i = x.toUtc().add(const Duration(hours: 5, minutes: 30));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(i.day)}-${two(i.month)}-${i.year} ${two(i.hour)}:${two(i.minute)}';
}

const _label = {
  'aadhaar': 'Aadhaar number', 'name': 'Name', 'dob': 'Date of birth', 'gender': 'Gender', 'address_current': 'Current address', 'address_permanent': 'Permanent address',
  'pin': 'PIN code', 'state': 'State', 'city': 'City', 'pan': 'PAN', 'father_name': 'Father\'s / husband\'s name', 'bank_name': 'Bank', 'bank_ifsc': 'IFSC',
  'bank_account': 'Account number', 'bank_holder': 'Name as on bank', 'education': 'Education', 'number': 'Number',
};
String _show(String k, Object? v) {
  final s = '${v ?? ''}';
  if (s.isEmpty) return '–';
  if (k == 'dob' || k == 'joined_on') return _dmy(s);
  if (k == 'gender') return s == 'male' ? 'Male' : s == 'female' ? 'Female' : s;
  if (k == 'aadhaar') return s.replaceAllMapped(RegExp(r'(\d{4})(?=\d)'), (x) => '${x.group(1)} ');
  return s;
}

String _paperKey(Map p) => '${p['kind']}${'${p['side'] ?? ''}'.isEmpty ? '' : ':${p['side']}'}';
/// (3.198.0 patch) the server's words: Lion's in the person's language when it gave them (a wrong paper, the same file twice …)
String soErr(Object e) => e is ApiError && e.data['lion'] is Map ? lionWord(e.data['lion']) : errText(e);
List<Map> _maps(Object? v) => (v as List? ?? const []).whereType<Map>().toList();

/// A rounded card of the app's look.
Widget _card(List<Widget> kids, {Key? key, double? width}) => Container(
      key: key,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: DS.s3),
      padding: EdgeInsets.all(DS.card(width ?? 400)),
      decoration: BoxDecoration(color: fillOf(sk.card), borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: sk.cardLine ?? sk.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids),
    );
Widget _note(String text, {required Color fg, required Color bg, Key? key}) => Container(
      key: key,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: DS.s3),
      padding: const EdgeInsets.all(DS.s3),
      decoration: BoxDecoration(color: fillOf(bg), borderRadius: BorderRadius.circular(DS.rCtl)),
      child: m.Text(text, style: TextStyle(fontSize: DS.fs, color: fg, height: 1.35)),
    );
const _ok = C.ink, _okSoft = C.inset, _warn = C.gold, _warnSoft = C.inset, _bad = C.bad, _badSoft = C.inset, _blue = C.muted, _blueSoft = C.inset;

/// Where it is: one line a step – done ✓, waiting now, still to come.
Widget _road(List<Map> road) => Column(
      key: const Key('so-road'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < road.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: DS.s3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: road[i]['done'] == true ? _okSoft : road[i]['here'] == true ? _warnSoft : fillOf(sk.hair)),
                child: road[i]['done'] == true ? const Icon(Icons.check_rounded, size: 16, color: _ok) : m.Text('${i + 1}', style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w600, color: road[i]['here'] == true ? _warn : sk.muted)),
              ),
              const SizedBox(width: DS.s3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  m.Text('${road[i]['what']}${'${road[i]['name'] ?? ''}'.isNotEmpty && road[i]['name'] != 'You' ? ' · ${road[i]['name']}' : ''}', style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w600, color: sk.ink)),
                  if (road[i]['done'] == true && road[i]['at'] != null) m.Text(_when(road[i]['at']), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
                  if (road[i]['here'] == true) m.Text(_t('Waiting now', 'आता थांबले आहे'), style: const TextStyle(fontSize: DS.fsSm, color: _warn)),
                ]),
              ),
            ]),
          ),
      ],
    );

/* ═════════════ THE EMPLOYEE – the whole app is his onboarding until he is approved ═════════════ */

/// At Stage.ready, before anything else: a person whose HR here is "My HR" and who has a Smart Onboarding not yet approved sees only
/// it. Anybody else – and when HR cannot be reached – the app opens as before.
class OnboardGateHost extends StatefulWidget {
  const OnboardGateHost({super.key, required this.child});
  final Widget child;
  @override
  State<OnboardGateHost> createState() => _OnboardGateHostState();
}

class _OnboardGateHostState extends State<OnboardGateHost> {
  Map? _ob;
  bool _checking = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    if (!mounted) return;
    final s = SessionScope.read(context);
    if (hrModule(s)?.key != 'hrme') return; // HR's people, or no HR here: as before
    setState(() => _checking = true);
    try {
      final r = await hrAsk(s, {'action': 'onbMine'}), ob = r['onboarding'];
      if (mounted && ob is Map && ob['state'] != 'approved') setState(() => _ob = ob);
    } catch (_) {/* no onboarding, or HR not reached: the app opens as before */}
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_ob != null) return SmartMeScreen(ask: (b) => hrAsk(SessionScope.read(context), b), first: _ob!, onDone: () { if (mounted) setState(() => _ob = null); });
    if (_checking) return Scaffold(backgroundColor: sk.bg, body: const SafeArea(child: SkeletonList(tiles: 1, rows: 3)));      // (3.203.0)
    return widget.child;
  }
}

class SmartMeScreen extends StatefulWidget {
  const SmartMeScreen({super.key, required this.ask, required this.first, required this.onDone});
  final HrAsk ask;
  final Map first;
  final VoidCallback onDone;
  @override
  State<SmartMeScreen> createState() => _SmartMeScreenState();
}

class _SmartMeScreenState extends State<SmartMeScreen> {
  late Map ob = widget.first;
  String screen = 'home', paper = '', busy = '', err = '';
  bool agree = false;
  // the paper being checked: what Lion read, the file's place
  Map? read;
  String path = '';
  int bytes = 0;
  final _fields = <String, TextEditingController>{};
  String _gender = '';
  // the details form
  final _form = <String, TextEditingController>{};
  final _pick = <String, String>{};
  bool truth = false;

  @override
  void initState() {
    super.initState();
    if (ob['state'] == 'with_hr') screen = 'wait';
  }

  @override
  void dispose() {
    for (final c in [..._fields.values, ..._form.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final r = await widget.ask({'action': 'onbMine'});
      if (!mounted) return;
      setState(() {
        ob = (r['onboarding'] as Map?) ?? ob;
        err = '';
      });
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _do(String what, Future<void> Function() fn) async {
    if (busy.isNotEmpty) return;
    setState(() {
      busy = what;
      err = '';
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => err = soErr(e));
    } finally {
      if (mounted) setState(() => busy = '');
    }
  }

  Map? _have(Map p) => _maps(ob['docs']).where((d) => d['kind'] == p['kind'] && '${d['side'] ?? ''}' == '${p['side'] ?? ''}').firstOrNull;
  Map get _ret => (ob['returned'] as Map?) ?? const {};
  bool _back(Map p) => _ret['paper'] == _paperKey(p) && _ret['fixed_at'] == null;

  @override
  Widget build(BuildContext context) {
    final st = '${ob['state']}';
    final Widget body;
    String title = 'Smart Onboarding', mr = 'Smart Onboarding';
    if (st == 'approved') {
      body = _done();
      title = 'Approved';
      mr = 'मंजूर';
    } else if (st == 'expired' || st == 'rejected' || st == 'cancelled') {
      body = _note(st == 'expired' ? _t('Your invitation has expired. Please ask the person who invited you to send it again.', 'तुमचे आमंत्रण संपले – ज्यांनी बोलावले त्यांना परत पाठवायला सांगा.') : st == 'rejected' ? _t('Your joining was not approved.', 'तुमचे joining मंजूर झाले नाही.') : _t('This onboarding was cancelled.', 'हे onboarding रद्द झाले.'), fg: _bad, bg: _badSoft, key: const Key('so-end'));
    } else if (st == 'with_hr' || screen == 'wait') {
      body = _wait();
      title = 'Waiting for approval';
      mr = 'मंजुरीची वाट';
    } else if (screen == 'paper') {
      body = _paper();
      final p = _maps(ob['papers']).where((x) => _paperKey(x) == paper).firstOrNull;
      title = '${p?['name'] ?? 'Paper'}';
      mr = title;
    } else if (screen == 'details') {
      body = _details();
      title = 'Check & send';
      mr = 'तपासा व पाठवा';
    } else {
      body = _home();
    }
    final sub = screen == 'home' && st != 'approved' && st != 'with_hr';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && (screen == 'paper' || screen == 'details')) setState(() => screen = 'home');
      },
      child: Scaffold(
        backgroundColor: sk.bg,
        appBar: AppBar(flexibleSpace: const BarGround(), 
          automaticallyImplyLeading: false,
          leading: screen == 'paper' || screen == 'details' ? IconButton(key: const Key('so-back'), icon: const Icon(Icons.arrow_back_rounded), onPressed: () => setState(() => screen = 'home')) : null,
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            m.Text(sub ? _t('Welcome, ${'${ob['name'] ?? ''}'.split(' ').first}', 'स्वागत, ${'${ob['name'] ?? ''}'.split(' ').first}') : _t(title, mr), style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white)),
            m.Text('Smart Onboarding${'${ob['company'] ?? ''}'.isNotEmpty ? ' · ${ob['company']}' : ''}', style: const TextStyle(fontSize: DS.fsSm, color: C.goldOnBrand)),
          ]),
          actions: [
            PopupMenuButton<String>(
              key: const Key('so-menu'),
              onSelected: (v) {
                if (v == 'out') SessionScope.read(context).signOut();
                if (v == 'again') _reload();
              },
              itemBuilder: (c) => [
                PopupMenuItem(value: 'again', child: m.Text(_t('Refresh', 'पुन्हा पाहा'))),
                PopupMenuItem(key: const Key('so-out'), value: 'out', child: m.Text(_t('Sign out', 'Sign out'))),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (c, box) => RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                key: const Key('so-me'),
                padding: EdgeInsets.fromLTRB(DS.page(box.maxWidth), DS.s2, DS.page(box.maxWidth), 40),
                children: [
                  Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (err.isNotEmpty) _note(err, fg: _bad, bg: _badSoft, key: const Key('so-err')), body]))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _home() {
    final papers = _maps(ob['papers']), needed = papers.where((p) => p['optional'] != true || p['kind'] == 'licence').toList(), na = (ob['na'] as Map?) ?? const {};
    final done = needed.where((p) => (_have(p) != null && !_back(p)) || na[p['kind']] != null).length + (ob['consent_at'] != null ? 1 : 0), all = needed.length + 1;
    final consent = ob['consent_at'] != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_ret['reason'] != null && _ret['fixed_at'] == null)
        _note('${_t('One thing to fix', 'एक गोष्ट दुरुस्त करा')} – ${_ret['paper_name']}: "${_ret['reason']}" – ${_ret['name']}. ${(_ret['fields'] as List? ?? const []).isNotEmpty ? '${_t('Give also', 'हे पण द्या')}: ${(_ret['fields'] as List).map((k) => _label['$k'] ?? '$k').join(', ')} (${_t('Review and submit', 'तपासा व पाठवा')}). ' : ''}${_t('All other details remain the same.', 'बाकी सगळे ठेवले आहे.')}', fg: _warn, bg: _warnSoft, key: const Key('so-back-note')),
      if (ob['work'] is Map)
        _card(key: const Key('so-joining-as'), [
          Text('You are joining as', mr: 'तुम्ही रुजू होत आहात', style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
          m.Text([(ob['work'] as Map)['designation'], (ob['work'] as Map)['department'], (ob['work'] as Map)['site']].where((x) => '${x ?? ''}'.isNotEmpty).join(' · '), style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w600, color: sk.ink)),
        ]),
      _card([
        m.Text(_t('Your joining · $done of $all done', 'तुमचे joining · $all पैकी $done झाले'), key: const Key('so-progress'), style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w600, color: sk.ink)),
        const SizedBox(height: DS.s2),
        ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: all == 0 ? 0 : done / all, minHeight: 8, color: C.tick, backgroundColor: sk.hair)),
        const SizedBox(height: DS.s2),
        m.Text(_t('Valid until ${_when(ob['until'])}.', '${_when(ob['until'])} पर्यंत.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      ]),
      _card([
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Checkbox(key: const Key('so-agree'), value: consent || agree, onChanged: consent ? null : (v) => setState(() => agree = v == true)),
          Expanded(child: Padding(padding: const EdgeInsets.only(top: 10), child: m.Text('${ob['consent_text'] ?? ''}', style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w600, color: sk.ink, height: 1.35)))),
        ]),
        if (!consent)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              key: const Key('so-agree-go'),
              style: FilledButton.styleFrom(minimumSize: Size(120, DS.ctl())),
              onPressed: busy.isNotEmpty
                  ? null
                  : () {
                      if (!agree) {
                        setState(() => err = _t('Tick it first.', 'आधी tick करा.'));
                        return;
                      }
                      _do('agree', () async {
                        await widget.ask({'action': 'onbConsent', 'agree': true});
                        await _reload();
                      });
                    },
              child: const Text('I agree', mr: 'मला मान्य आहे'),
            ),
          ),
      ]),
      _card([
        Text('Your documents', mr: 'तुमची कागदपत्रे', style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w600, color: sk.ink)),
        const SizedBox(height: DS.s2),
        for (final p in papers) _paperRow(p, na, consent),
      ]),
      FilledButton(
        key: const Key('so-details'),
        style: FilledButton.styleFrom(minimumSize: Size(double.infinity, DS.ctl())),
        onPressed: () => setState(() => screen = 'details'),
        child: ob['v'] == 2 ? const Text('Review and submit', mr: 'तपासा व पाठवा') : const Text('Review my details and submit', mr: 'माझी माहिती तपासा व पाठवा'),
      ),
    ]);
  }

  Widget _paperRow(Map p, Map na, bool consent) {
    final d = _have(p), back = _back(p), none = na[p['kind']] != null && d == null;
    final icon = {'aadhaar': Icons.badge_outlined, 'pan': Icons.credit_card_outlined, 'bank_passbook': Icons.account_balance_outlined, 'education': Icons.school_outlined, 'licence': Icons.directions_car_outlined, 'photo': Icons.face_outlined}[p['kind']] ?? Icons.description_outlined;
    final key = _paperKey(p);
    return InkWell(
      key: Key('so-paper-$key'),
      onTap: () {
        if (!consent) {
          setState(() => err = _t('Tick "I agree" first.', 'आधी "मला मान्य आहे" tick करा.'));
          return;
        }
        setState(() {
          paper = key;
          screen = 'paper';
          read = null;
          path = '';
          err = '';
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DS.s2),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: back ? _warnSoft : d != null ? _okSoft : fillOf(sk.hair)),
            child: Icon(back ? Icons.priority_high_outlined : d != null ? Icons.check_rounded : icon, size: 20, color: back ? _warn : d != null ? _ok : sk.muted),
          ),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text('${p['name']}', style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w600, color: sk.ink)),
              m.Text(back ? '${_t('Sent back', 'परत आले')}: ${_ret['reason']}' : d != null ? (d['lion'] == true ? _t('Read by LION', 'LION ने वाचले') : _t('Attached', 'जोडले')) : none ? '${_t('Why', 'का')}: ${na[p['kind']]}' : '${p['hint']}',
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: DS.fsSm, color: back ? _warn : sk.muted)),
            ]),
          ),
          const SizedBox(width: DS.s2),
          if (back)
            const _Chip('Take again', 'परत घ्या', _warn, _warnSoft)
          else if (d != null)
            const _Chip('Done', 'झाले', _ok, _okSoft)
          else if (none)
            const _Chip('Don\'t have', 'नाही', _bad, _badSoft)
          else
            _Chip(p['kind'] == 'photo' ? 'Take' : 'Upload', p['kind'] == 'photo' ? 'घ्या' : 'जोडा', _blue, _blueSoft),
        ]),
      ),
    );
  }

  /// One paper: take / choose it; Lion reads it; he checks and saves
  Widget _paper() {
    final p = _maps(ob['papers']).where((x) => _paperKey(x) == paper).firstOrNull;
    if (p == null) return const SizedBox.shrink();
    final d = _have(p), na = ((ob['na'] as Map?) ?? const {})[p['kind']];
    final mayNa = p['kind'] != 'aadhaar' && p['kind'] != 'photo';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card([
        m.Text(p['kind'] == 'photo' ? _t('Take a clear selfie in good light. Only your face should be visible.', 'स्पष्ट selfie – फक्त चेहरा, चांगल्या उजेडात.') : _t('Keep the document flat in good light and take a photo of the whole page. LION reads it and fills your form. Please check the details.', 'संपूर्ण कागदाचा, सरळ, चांगल्या उजेडात photo. LION वाचून form भरेल – तपासा.'),
            style: TextStyle(fontSize: DS.fs, color: sk.muted, height: 1.35)),
        if (d != null) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(_t('You attached it ${_when(d['at'])}.', '${_when(d['at'])} ला जोडले.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
        const SizedBox(height: DS.s3),
        Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          FilledButton.icon(key: const Key('so-camera'), style: FilledButton.styleFrom(minimumSize: Size(140, DS.ctl())), onPressed: busy.isNotEmpty ? null : () => _take(p, 'camera'), icon: const Icon(Icons.photo_camera_outlined), label: Text(p['kind'] == 'photo' ? 'Take the selfie' : 'Take a photo', mr: 'Photo काढा')),
          OutlinedButton.icon(key: const Key('so-gallery'), style: OutlinedButton.styleFrom(minimumSize: Size(140, DS.ctl())), onPressed: busy.isNotEmpty ? null : () => _take(p, 'gallery'), icon: const Icon(Icons.photo_library_outlined), label: const Text('Choose a photo', mr: 'Photo निवडा')),
          if (p['kind'] != 'photo') OutlinedButton.icon(key: const Key('so-pdf'), style: OutlinedButton.styleFrom(minimumSize: Size(120, DS.ctl())), onPressed: busy.isNotEmpty ? null : () => _take(p, 'pdf'), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('A PDF', mr: 'PDF')),
        ]),
        if (busy.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: Row(children: [const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)), const SizedBox(width: DS.s2), m.Text(busy == 'read' ? _t('LION is reading it…', 'LION वाचत आहे…') : _t('Sending…', 'पाठवत आहे…'), style: TextStyle(color: sk.muted))])),
      ]),
      if (read != null) _check(p),
      if (mayNa && read == null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('so-na'),
            onPressed: busy.isNotEmpty ? null : () => na != null ? _do('na', () async { await widget.ask({'action': 'onbDocNa', 'kind': p['kind'], 'na': false}); await _reload(); }) : _naAsk(p),
            child: m.Text(na != null ? _t('Upload this document now', 'माझ्याकडे आहे') : _t('I don\'t have it…', 'माझ्याकडे नाही…')),
          ),
        ),
    ]);
  }

  static const _keysOf = {'aadhaar:front': ['aadhaar', 'name', 'dob', 'gender'], 'aadhaar:back': ['address_current', 'address_permanent', 'city', 'state', 'pin'], 'pan': ['pan', 'name', 'father_name', 'dob'], 'bank_passbook': ['bank_name', 'bank_ifsc', 'bank_account', 'bank_holder'], 'education': ['education']};

  Future<void> _take(Map p, String how) => _do('send', () async {
        final got = await pickAttFiles(how, 1);
        if (got.isEmpty || !mounted) return;
        final f = docReady(got.first.name, got.first.bytes);
        if (f == null) throw StateError('file');
        final u = await widget.ask({'action': 'onbDocUrl', 'type': f.$2, 'bytes': f.$1.length});
        if (!mounted) return;
        await SessionScope.read(context).api.hrFile('${u['url']}', f.$1, f.$2);
        path = '${u['path']}';
        bytes = f.$1.length;
        if (p['kind'] == 'photo') {
          await widget.ask({'action': 'onbDocAdd', 'kind': p['kind'], 'side': p['side'] ?? '', 'path': path, 'bytes': bytes, 'fields': <String, dynamic>{}});
          await _reload();
          if (mounted) {
            donePop(context, _t('Your photo is attached', 'तुमचा photo जोडला'));
            setState(() => screen = 'home');
          }
          return;
        }
        Map r = const {'fields': {}, 'read': null};
        if (ob['lion'] == true && p['read'] == true && (f.$2 != 'application/pdf' || ob['v'] == 2) && await lionMay(context)) { // (24-12-2026) an iPhone: his yes first; no – he fills it by hand
          if (mounted) setState(() => busy = 'read');
          try {
            r = await widget.ask({'action': 'onbRead', 'kind': p['kind'], 'side': p['side'] ?? '', 'path': path});
          } catch (e) {
            // (3.198.0 patch) Lion says it is another paper / the same file again: nothing is saved – the reason, and he takes the right one
            if (e is ApiError && e.code == 'lion') {
              if (mounted) setState(() => err = soErr(e));
              return;
            }
            if (mounted) setState(() => err = '${soErr(e)} ${_t('Please enter it manually.', 'हाताने भरा.')}');
          }
        }
        if (!mounted) return;
        _fields.clear();
        final keys = _keysOf[_paperKey(p)] ?? const <String>[], fields = (r['fields'] as Map?) ?? const {}, data = (ob['data'] as Map?) ?? const {}, fixed = (ob['fixed'] as List? ?? const []).map((x) => '$x').toList();
        for (final k in keys) {
          final v = fixed.contains(k) ? '${data[k] ?? ''}' : '${fields[k] ?? data[k] ?? ''}';
          if (k == 'gender') {
            _gender = v;
          } else {
            _fields[k] = TextEditingController(text: k == 'dob' ? _dmy(v) : v);
          }
        }
        if (p['kind'] == 'licence' || p['kind'] == 'education') _fields['number'] = TextEditingController(text: '${r['number'] ?? ''}');
        if (p['kind'] == 'licence') _fields['expires_on'] = TextEditingController(text: _dmy(r['expires_on'] ?? ''));
        setState(() => read = {'read': r['read'], 'fields': fields, 'readable': r['readable'], 'note': r['note'] ?? ''});
      });

  Widget _check(Map p) {
    final fields = (read!['fields'] as Map?) ?? const {}, fixed = (ob['fixed'] as List? ?? const []).map((x) => '$x').toList(), keys = _keysOf[_paperKey(p)] ?? const <String>[];
    InputDecoration dec(String k) => InputDecoration(
          labelText: k == 'number' ? (p['kind'] == 'licence' ? _t('Licence number', 'Licence number') : _t('Certificate number', 'Certificate number')) : k == 'expires_on' ? _t('Valid up to (DD-MM-YYYY)', 'कधीपर्यंत (DD-MM-YYYY)') : '${_label[k] ?? k}${k == 'dob' ? ' (DD-MM-YYYY)' : ''}',
          helperText: fixed.contains(k) ? _t('Corrected by HR', 'HR ने दुरुस्त केले') : fields[k] != null ? '✓ LION' : null,
          border: const OutlineInputBorder(),
        );
    return _card(key: const Key('so-check'), [
      if (read!['readable'] == false)
        _note(_t('LION could not read it clearly. Take the photo again in good light, or enter the details manually.', 'LION ला स्पष्ट वाचता आले नाही – चांगल्या उजेडात परत photo घ्या किंवा हाताने भरा.'), fg: _warn, bg: _warnSoft)
      else if (read!['read'] != null)
        _note(_t('LION has read this document. Please check every detail and correct any mistake.', 'LION ने हा कागद वाचला – प्रत्येक ओळ तपासा, चूक असेल तर दुरुस्त करा.'), fg: _ok, bg: _okSoft),
      for (final k in keys)
        Padding(
          padding: const EdgeInsets.only(bottom: DS.s3),
          child: k == 'gender'
              ? DropdownButtonFormField<String>(
                  key: const Key('so-f-gender'),
                  initialValue: ['male', 'female', 'other'].contains(_gender) ? _gender : null,
                  decoration: dec('gender'),
                  items: const [DropdownMenuItem(value: 'male', child: m.Text('Male')), DropdownMenuItem(value: 'female', child: m.Text('Female')), DropdownMenuItem(value: 'other', child: m.Text('Other'))],
                  onChanged: fixed.contains('gender') ? null : (v) => _gender = v ?? '',
                )
              : TextField(key: Key('so-f-$k'), controller: _fields[k], enabled: !fixed.contains(k), maxLines: k.startsWith('address') ? 3 : 1, decoration: dec(k)),
        ),
      for (final k in ['number', 'expires_on'])
        if (_fields[k] != null) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: TextField(key: Key('so-f-$k'), controller: _fields[k], decoration: dec(k))),
      FilledButton(
        key: const Key('so-save-paper'),
        style: FilledButton.styleFrom(minimumSize: Size(double.infinity, DS.ctl())),
        onPressed: busy.isNotEmpty
            ? null
            : () => _do('save', () async {
                  final out = <String, dynamic>{};
                  for (final k in keys) {
                    if (fixed.contains(k)) continue;
                    out[k] = k == 'gender' ? _gender : k == 'dob' ? _ymd(_fields[k]!.text) : _fields[k]!.text.trim();
                  }
                  final number = p['kind'] == 'aadhaar' ? '${out['aadhaar'] ?? ''}' : p['kind'] == 'pan' ? '${out['pan'] ?? ''}' : p['kind'] == 'bank_passbook' ? '${out['bank_account'] ?? ''}' : _fields['number']?.text.trim() ?? '';
                  await widget.ask({'action': 'onbDocAdd', 'kind': p['kind'], 'side': p['side'] ?? '', 'path': path, 'bytes': bytes, 'number': number, 'expires_on': _ymd(_fields['expires_on']?.text ?? ''), 'read': read!['read'], 'fields': out});
                  await _reload();
                  if (mounted) {
                    donePop(context, _t('${p['name']} saved', '${p['name']} ठेवले'));
                    setState(() {
                      screen = 'home';
                      read = null;
                    });
                  }
                }),
        child: const Text('Details are correct. Save', mr: 'बरोबर आहे – ठेवा'),
      ),
    ]);
  }

  Future<void> _naAsk(Map p) async {
    final ctrl = TextEditingController();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: m.Text(_t('I don\'t have it – ${p['name']}', '${p['name']} माझ्याकडे नाही')),
        content: TextField(key: const Key('so-na-why'), controller: ctrl, maxLength: 150, decoration: InputDecoration(labelText: _t('Why', 'का'), border: const OutlineInputBorder(), counterText: '')),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel', mr: 'नको')), FilledButton(key: const Key('so-na-ok'), onPressed: () => Navigator.pop(c, true), child: const Text('Save', mr: 'ठेवा'))],
      ),
    );
    final why = ctrl.text.trim();
    ctrl.dispose();
    if (yes != true || !mounted) return;
    await _do('na', () async {
      await widget.ask({'action': 'onbDocNa', 'kind': p['kind'], 'reason': why});
      await _reload();
      if (mounted) setState(() => screen = 'home');
    });
  }

  /// Where he works and his details – what LION filled is marked; then "Send for verification"
  Widget _details() {
    final groups = _maps(ob['form']), data = (ob['data'] as Map?) ?? const {}, fixed = (ob['fixed'] as List? ?? const []).map((x) => '$x').toList();
    final lion = <String>{};
    for (final d in _maps(ob['docs'])) {
      if (d['lion'] == true) lion.addAll(((d['saved'] as Map?) ?? const {}).keys.map((k) => '$k'));
    }
    final sites = _maps(ob['sites']), projects = _maps(ob['projects']), deps = _maps(ob['departments']), des = _maps(ob['designations']);
    if (!_pick.containsKey('site')) {
      for (final k in ['site', 'project_id', 'department_id', 'designation_id', 'gender', 'family_relation']) {
        _pick[k] = '${data[k] ?? ''}';
      }
      if (_pick['site']!.isEmpty && sites.length == 1) _pick['site'] = '${sites.first['code']}';
    }
    TextEditingController ctl(String k) => _form.putIfAbsent(k, () => TextEditingController(text: k == 'dob' || k == 'joined_on' ? _dmy(data[k]) : '${data[k] ?? ''}'));
    Widget drop(String k, String label, List<(String, String)> opts, {bool need = false}) {
      final v = opts.any((o) => o.$1 == _pick[k]) ? _pick[k] : null;
      return DropdownButtonFormField<String>(
        key: Key('so-d-$k'),
        initialValue: v,
        isExpanded: true,
        decoration: InputDecoration(labelText: '$label${need ? ' *' : ''}', border: const OutlineInputBorder()),
        items: [for (final o in opts) DropdownMenuItem(value: o.$1, child: m.Text(o.$2, overflow: TextOverflow.ellipsis))],
        onChanged: (x) => setState(() {
          _pick[k] = x ?? '';
          if (k == 'site') _pick['project_id'] = '';
        }),
      );
    }

    final kids = <Widget>[];
    for (final g in groups) {
      final fs = <Widget>[];
      for (final f in _maps(g['fields'])) {
        final k = '${f['key']}', label = '${f['label']}', need = f['need'] == true, type = '${f['type']}';
        Widget w;
        if (type == 'site') {
          w = drop(k, label, [for (final s in sites) ('${s['code']}', '${s['name']}')], need: need);
        } else if (type == 'project') {
          w = drop(k, label, [for (final p in projects.where((p) => p['site'] == _pick['site'])) ('${p['id']}', '${p['name']}')], need: need);
        } else if (type == 'department' || type == 'designation') {
          w = drop(k, label, [for (final x in type == 'department' ? deps : des) ('${x['id']}', '${x['name']}')], need: need);
        } else if (type == 'gender') {
          w = drop(k, label, const [('male', 'Male'), ('female', 'Female'), ('other', 'Other')], need: need);
        } else if (type == 'relation') {
          w = drop(k, label, const [('father', 'Father'), ('mother', 'Mother'), ('wife', 'Wife'), ('husband', 'Husband'), ('son', 'Son'), ('daughter', 'Daughter'), ('brother', 'Brother'), ('sister', 'Sister'), ('other', 'Other')], need: need);
        } else {
          final locked = k == 'mobile' || k == 'email' || fixed.contains(k);
          w = TextField(
            key: Key('so-d-$k'),
            controller: ctl(k),
            enabled: !locked,
            maxLines: type == 'long' ? 3 : 1,
            keyboardType: type == 'mobile' || type == 'pin' || type == 'aadhaar' || type == 'account' ? TextInputType.number : type == 'email' ? TextInputType.emailAddress : TextInputType.text,
            decoration: InputDecoration(
              labelText: '$label${need ? ' *' : ''}${type == 'date' ? ' (DD-MM-YYYY)' : ''}',
              helperText: fixed.contains(k) ? _t('Corrected by HR', 'HR ने दुरुस्त केले') : lion.contains(k) ? '✓ LION' : null,
              border: const OutlineInputBorder(),
            ),
          );
        }
        fs.add(Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: w));
      }
      kids.add(_card([m.Text('${g['name']}', style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w600, color: sk.ink)), const SizedBox(height: DS.s3), ...fs]));
    }
    Map<String, dynamic> value() {
      final o = <String, dynamic>{};
      _form.forEach((k, c) {
        if (k == 'mobile' || k == 'email' || fixed.contains(k)) return;
        o[k] = k == 'dob' || k == 'joined_on' ? _ymd(c.text) : c.text.trim();
      });
      _pick.forEach((k, v) {
        if (!fixed.contains(k)) o[k] = v;
      });
      return o;
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      m.Text(ob['v'] == 2 ? _t('Add only the details not shown on your documents: an emergency contact, and your current address if it is different from Aadhaar. HR sets your project and joining date.', 'कोणत्याही कागदावर नसलेलेच द्या: emergency contact – आणि Aadhaar वरच्या पत्त्यावर राहत नसाल तरच सध्याचा पत्ता. Project आणि joining date HR ठरवेल.') : _t('Details filled by LION are marked. Select your work location and fill the remaining details.', 'LION ने भरलेले खूण केलेले आहे. कुठे काम कराल ते निवडा आणि रिकामे भरा.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      const SizedBox(height: DS.s3),
      ...kids,
      _card([
        Row(children: [
          Checkbox(key: const Key('so-true'), value: truth, onChanged: (v) => setState(() => truth = v == true)),
          Expanded(child: Text('The information given by me is true.', mr: 'मी दिलेली माहिती खरी आहे.', style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w600, color: sk.ink))),
        ]),
      ]),
      Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
        OutlinedButton(
          key: const Key('so-save'),
          style: OutlinedButton.styleFrom(minimumSize: Size(120, DS.ctl())),
          onPressed: busy.isNotEmpty ? null : () => _do('save', () async { await widget.ask({'action': 'onbSave', 'data': value()}); await _reload(); if (mounted) donePop(context, _t('Saved', 'ठेवले')); }),
          child: const Text('Save', mr: 'ठेवा'),
        ),
        FilledButton(
          key: const Key('so-send'),
          style: FilledButton.styleFrom(minimumSize: Size(200, DS.ctl())),
          onPressed: busy.isNotEmpty
              ? null
              : () => _do('send', () async {
                    await widget.ask({'action': 'onbSave', 'data': value()});
                    final r = await widget.ask({'action': 'onbSubmit', 'declare': truth});
                    if (!mounted) return;
                    setState(() {
                      ob = (r['onboarding'] as Map?) ?? ob;
                      screen = 'wait';
                    });
                    donePop(context, _t('Submitted. HR will review it.', 'पाठवले – आता HR तपासतील'));
                  }),
          child: const Text('Send for verification', mr: 'तपासणीसाठी पाठवा'),
        ),
      ]),
    ]);
  }

  Widget _wait() {
    final road = _maps(ob['road']), here = road.where((r) => r['here'] == true).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(key: const Key('so-wait'), [
        Container(width: 64, height: 64, alignment: Alignment.center, decoration: const BoxDecoration(shape: BoxShape.circle, color: _warnSoft), child: const Icon(Icons.hourglass_top_outlined, color: _warn, size: 30)),
        const SizedBox(height: DS.s3),
        m.Text('${ob['message'] ?? ''}'.isNotEmpty ? '${ob['message']}' : here != null ? _t('Your documents are with ${here['name']}', 'तुमची कागदपत्रे ${here['name']} कडे आहेत') : _t('Your documents are with HR', 'तुमची कागदपत्रे HR कडे आहेत'), key: const Key('so-wait-title'), textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w600, color: sk.ink)),
        if ('${ob['message'] ?? ''}'.isNotEmpty && here != null) m.Text(_t('Now with ${here['name']}.', 'आता ${here['name']} यांच्याकडे.'), textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
        const SizedBox(height: DS.s1),
        m.Text(_t('You will get a message at each step. Attendance starts after approval.', 'प्रत्येक step ला message येईल. मंजुरीनंतर attendance सुरू होईल.'), textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      ]),
      _card([_road(road)]),
    ]);
  }

  Widget _done() {
    final r = (ob['result'] as Map?) ?? const {};
    final rows = [('Employee code', r['code']), ('Site', r['site']), ('Project', r['project']), ('Designation', r['designation']), ('Work place', r['places']), ('Joining date', _dmy(r['joined_on']))].where((x) => '${x.$2 ?? ''}'.isNotEmpty).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(key: const Key('so-approved'), [
        Container(width: 64, height: 64, alignment: Alignment.center, decoration: const BoxDecoration(shape: BoxShape.circle, color: _okSoft), child: const Icon(Icons.check_rounded, color: _ok, size: 32)),
        const SizedBox(height: DS.s3),
        m.Text(_t('Welcome aboard, ${'${ob['name'] ?? ''}'.split(' ').first}', 'स्वागत आहे, ${'${ob['name'] ?? ''}'.split(' ').first}'), textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w600, color: sk.ink)),
        for (final x in rows)
          Padding(
            padding: const EdgeInsets.only(top: DS.s2),
            child: Row(children: [Expanded(child: m.Text(_t(x.$1, x.$1), style: TextStyle(fontSize: DS.fsSm, color: sk.muted))), Expanded(child: m.Text('${x.$2}', style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w600, color: sk.ink)))]),
          ),
      ]),
      FilledButton(key: const Key('so-open-hr'), style: FilledButton.styleFrom(minimumSize: Size(double.infinity, DS.ctl())), onPressed: widget.onDone, child: const Text('Go to attendance', mr: 'Attendance वर जा')),
    ]);
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.en, this.mr, this.fg, this.bg);
  final String en, mr;
  final Color fg, bg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: DS.s2, vertical: DS.s1),
        decoration: BoxDecoration(color: fillOf(bg), borderRadius: BorderRadius.circular(999)),
        child: m.Text(_t(en, mr), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
      );
}

/* ═════════════ THE OFFICE – Me → Smart Onboarding ═════════════ */

class SmartOfficeScreen extends StatefulWidget {
  const SmartOfficeScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<SmartOfficeScreen> createState() => _SmartOfficeScreenState();
}

class _SmartOfficeScreenState extends State<SmartOfficeScreen> {
  Map setup = const {};
  List<Map> rows = const [];
  Map board = const {};
  String tab = 'check', err = '', stage = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({bool first = false}) async {
    try {
      if (first) {
        setup = await widget.ask({'action': 'onbSetup'});
        final may = (setup['may'] as Map?) ?? const {};
        if (may['check'] != true && may['verify'] != true && may['approve'] != true) tab = 'mine';
      }
      final r = await widget.ask({'action': 'onbList', 'tab': tab});
      if (!mounted) return;
      setState(() {
        rows = _maps(r['rows']);
        board = (r['board'] as Map?) ?? const {};
        loading = false;
        err = '';
      });
    } catch (e) {
      if (leaveIfRefused(context, e)) return; // (3.198.0) his access was taken away: the page closes and says so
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
    final may = (setup['may'] as Map?) ?? const {};
    final site = _maps(setup['sites']).where((x) => '${x['code']}' == '${setup['site']}').map((x) => '${x['name']}').firstOrNull ?? '${setup['site'] ?? ''}';
    final tabs = <(String, String)>[('check', _t('Waiting for you', 'तुमच्यासाठी')), if (may['check'] == true) ('site', _t('This site', 'ही site')), ('mine', _t('Invited by me', 'मी सुरू केलेले'))];
    final list = [for (final r in rows) if (smartStageOk(r, stage)) r];
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: 'Smart Onboarding', sub: site),
      body: LayoutBuilder(
        builder: (c, box) => RefreshIndicator(
          onRefresh: _load,
          child: ListView(key: const Key('so-office'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(DS.page(box.maxWidth), DS.s4, DS.page(box.maxWidth), 40), children: [
            _hero(may['start'] == true),
            const SizedBox(height: DS.s3),
            rkChips(tabs, tab, (k) {
              setState(() {
                tab = k;
                stage = '';
                loading = true;
              });
              _load();
            }, prefix: 'so-tab-'),
            const SizedBox(height: DS.s2 + 2),
            if (stage.isNotEmpty) Align(alignment: Alignment.centerLeft, child: TextButton(key: const Key('so-all'), onPressed: () => setState(() => stage = ''), child: const Text('Show all', mr: 'सगळे दाखवा'))),
            if (err.isNotEmpty) _note(err, fg: _bad, bg: _badSoft),
            if (loading && rows.isEmpty) const SkeletonList(tiles: 0, rows: 3),      // (3.203.0) the bones only while there is nothing yet
            if (!loading && list.isEmpty) _note(tab == 'check' ? _t('Nothing is waiting for you.', 'तुमच्यासाठी काही थांबलेले नाही.') : tab == 'mine' ? _t('You have not invited anyone yet.', 'तुम्ही अजून कोणाला आमंत्रण दिले नाही.') : _t('No onboarding on this site.', 'या site वर onboarding नाही.'), fg: sk.muted, bg: sk.hair),
            for (final r in list) _row(r),
          ]),
        ),
      ),
    );
  }

  /// the site's counts – each shows its stage – and "Invite employee"
  Widget _hero(bool start) {
    Widget one(String k, String name) => Expanded(
          child: GestureDetector(
            key: Key('so-count-$k'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                stage = k;
                tab = 'site';
                loading = true;
              });
              _load();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DS.s1),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                m.Text('${board[k] ?? 0}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Royal.gold, height: 1.2)),
                FittedBox(fit: BoxFit.scaleDown, child: m.Text(name, maxLines: 1, style: const TextStyle(fontSize: 13, color: Colors.white))),
              ]),
            ),
          ),
        );
    if (board.isEmpty && !start) return const SizedBox.shrink();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), border: Border.all(color: C.track, width: 1), boxShadow: sk.shadow),
      child: RoyalGround(
        dark: sk.dark,
        card: true,
        child: Padding(
          padding: const EdgeInsets.all(DS.s4),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: board.isEmpty
                    ? m.Text(_t('Add a new employee', 'नवीन employee'), style: royal(17, Royal.gold))
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text('${board['mine'] ?? 0}', key: const Key('so-count-mine'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: Royal.gold, height: 1.1)), m.Text(_t('waiting for you', 'तुमच्यासाठी'), style: const TextStyle(fontSize: 14, color: Colors.white))]),
              ),
              if (start) ...[
                const SizedBox(width: DS.s3),
                Flexible(
                  child: rkButton(_t('Invite employee', 'आमंत्रण द्या'), key: const Key('so-new'), icon: Icons.person_add_alt_1_outlined, height: 52, onTap: () async {
                    final made = await Navigator.of(context).push<bool>(hrRoute<bool>(SmartStartScreen(ask: widget.ask, site: '${setup['site'] ?? ''}', setup: setup)));
                    if (made == true && mounted) {
                      setState(() => tab = 'mine');
                      _load();
                    }
                  }),
                ),
              ],
            ]),
            if (board.isNotEmpty) ...[
              const SizedBox(height: DS.s3),
              Row(children: [one('employee', _t('With employee', 'Employee कडे')), one('verification', _t('Verification', 'तपासणी')), one('approval', _t('Approval', 'मंजुरी')), one('activated', _t('Joined', 'रुजू'))]),
              if ((board['correction'] as num? ?? 0) > 0) Row(children: [one('correction', _t('Re-upload requested', 'दुरुस्ती हवी'))]),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _row(Map r) {
    final st = '${r['state']}', stg = '${r['stage']}', back = (r['back'] as Map?) ?? const {}, turn = r['can'] == true, shut = st == 'expired' || st == 'cancelled' || st == 'rejected';
    final far = st == 'approved' ? 5 : stg == 'approval' ? 4 : stg == 'verification' ? 3 : stg == 'documents' || stg == 'correction' ? 2 : 1;
    final (String word, String tone) = turn
        ? (_t('Your turn', 'तुमची पाळी'), 'y')
        : st == 'approved'
            ? (_t('Joined', 'रुजू'), 'g')
            : shut
                ? ('${r['state_text']}', 'r')
                : stg == 'correction'
                    ? (_t('Re-upload requested', 'दुरुस्ती हवी'), 'y')
                    : stg == 'verification'
                        ? (_t('Verification', 'तपासणी'), 'b')
                        : stg == 'approval'
                            ? (_t('Approval', 'मंजुरी'), 'b')
                            : (_t('With employee', 'Employee कडे'), 'b');
    final said = st == 'approved'
        ? _t('Employee code ${r['code']}', 'Employee code ${r['code']}')
        : shut
            ? '${r['state_text']}'
            : stg == 'correction'
                ? '${back['paper_name'] ?? ''}${'${back['reason'] ?? ''}'.isEmpty ? '' : ' – “${back['reason']}”'}'
                : stg == 'verification'
                    ? (turn ? _t('Documents received. Please verify.', 'कागदपत्रे आली. कृपया तपासा.') : _t('Waiting for ${r['waits']}', '${r['waits']} कडे'))
                    : stg == 'approval'
                        ? (turn ? _t('Verified. Final approval pending.', 'तपासले. अंतिम मंजुरी बाकी.') : _t('Waiting for ${r['waits']}', '${r['waits']} कडे'))
                        : _t('${r['papers'] ?? ''} documents uploaded', 'कागदपत्रे: ${'${r['papers'] ?? ''}'.replaceFirst(' of ', ' / ')}');
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('so-row-${r['id']}'),
          borderRadius: BorderRadius.circular(24),
          onTap: () async {
            await Navigator.of(context).push(hrRoute<void>(SmartOpenScreen(ask: widget.ask, id: '${r['id']}', setup: setup)));
            if (mounted) _load();
          },
          child: Ink(
            decoration: sk.box(radius: 24),
            padding: const EdgeInsets.all(DS.s4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                rkFace('${r['name']}', ''),
                const SizedBox(width: DS.s3),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text('${r['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)), m.Text([r['designation'], r['department']].map((x) => '${x ?? ''}').where((x) => x.isNotEmpty).join(' • '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted))])),
                const SizedBox(width: DS.s2),
                Flexible(flex: 0, child: rkTag(word, tone)),
              ]),
              const SizedBox(height: DS.s3),
              Row(children: [for (var i = 0; i < 5; i++) Expanded(child: Container(height: 7, margin: EdgeInsets.only(right: i < 4 ? 5 : 0), decoration: BoxDecoration(color: i < far && !shut ? C.brandLift : (C.inset), borderRadius: BorderRadius.circular(4))))]),
              const SizedBox(height: DS.s2 + 2),
              Row(children: [Expanded(child: m.Text(said, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: sk.muted, height: 1.3))), Icon(Icons.chevron_right_rounded, size: 21, color: sk.faint)]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The Portal makes his sign-in / sends the welcome; HR keeps only what it answered.
/// (3.190.1, his words of 05-12-2026: "khot confirmation denyat yeu naye kahi error ale tr te tyalach dakhwaw") → made: the Portal made /
/// kept his sign-in; mailed: the e-mail went; closed: HR closed the onboarding because the Portal refused; why: the Portal's own words.
Future<({bool made, bool mailed, bool closed, String why})> smartPortal(BuildContext context, HrAsk ask, String id, Map portal) async {
  final s = SessionScope.read(context);
  Future<bool> keep(String state, bool mailed, String why) async {
    try {
      final k = await ask({'action': 'onbSignin', 'id': id, 'state': state, 'mailed': mailed, 'why': why});
      return k['closed'] == true;
    } catch (_) {
      return false; /* kept the next time */
    }
  }

  try {
    final a = await s.api.hrlogin(Map<String, dynamic>.from(portal));
    await keep('${a['state']}', a['mailed'] == true, '${a['why'] ?? ''}');
    return (made: true, mailed: a['mailed'] == true, closed: false, why: '${a['why'] ?? ''}');
  } catch (e) {
    final closed = await keep('refused', false, errText(e));
    return (made: false, mailed: false, closed: closed, why: errText(e));
  }
}

/// (3.190.1) what went wrong, in red, where he looks – never a green tick for it
Future<void> smartSorry(BuildContext context, String title, String why) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        key: const Key('so-sorry'),
        icon: const Icon(Icons.error_outline_rounded, color: _bad, size: 36),
        title: m.Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w600, color: _bad)),
        content: m.Text(why, style: TextStyle(fontSize: DS.fs, color: sk.ink, height: 1.4)),
        actions: [FilledButton(key: const Key('so-sorry-ok'), style: FilledButton.styleFrom(minimumSize: Size(120, DS.ctl())), onPressed: () => Navigator.of(c).pop(), child: const Text('OK', mr: 'ठीक आहे'))],
      ),
    );

class SmartStartScreen extends StatefulWidget {
  const SmartStartScreen({super.key, required this.ask, required this.site, this.setup = const {}});
  final HrAsk ask;
  final String site;
  final Map setup;
  @override
  State<SmartStartScreen> createState() => _SmartStartScreenState();
}

class _SmartStartScreenState extends State<SmartStartScreen> {
  final name = TextEditingController(), mobile = TextEditingController(), email = TextEditingController(), depNew = TextEditingController(), desNew = TextEditingController(), ctc = TextEditingController();
  bool busy = false;
  String err = '', site = '', dep = '', des = '', cat = 'staff';
  static const _new = '__new';
  bool get v2 => widget.setup['v'] == 2;
  @override
  void initState() {
    super.initState();
    site = widget.site;
  }

  @override
  void dispose() {
    for (final c in [name, mobile, email, depNew, desNew, ctc]) {
      c.dispose();
    }
    super.dispose();
  }

  /// [rejoin]: "Rejoin him?" answered yes – a relieved employee's id (05-12-2026)
  Future<void> _go([String rejoin = '']) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({'action': 'onbStart', 'name': name.text, 'mobile': mobile.text.replaceAll(RegExp(r'\D'), ''), 'email': email.text.trim(), if (rejoin.isNotEmpty) 'rejoin': rejoin,
        if (v2) ...{'site': site, 'department_id': dep == _new ? '' : dep, 'department_new': dep == _new ? depNew.text.trim() : '', 'designation_id': des == _new ? '' : des, 'designation_new': des == _new ? desNew.text.trim() : '', 'category': des == _new ? cat : '', 'ctc': ctc.text.trim()}});
      if (!mounted) return;
      final p = await smartPortal(context, widget.ask, '${r['id']}', (r['portal'] as Map?) ?? const {});
      if (!mounted) return;
      // (3.267.0 – his words: "smart on bording madeh email compulsery nahi thewaycha") no e-mail given: no letter – the SMS code is his way in
      if (p.made && email.text.trim().isEmpty) {
        donePop(context, _t('Invitation created for ${name.text.trim()}', '${name.text.trim()} यांचे आमंत्रण तयार'), detail: _t('Ask the employee to install the app and log in with the mobile number and OTP.', 'App install करून mobile number आणि OTP ने login करायला सांगा.'));
        Navigator.of(context).pop(true);
        return;
      }
      if (p.made && p.mailed) {
        donePop(context, _t('Welcome sent to ${r['email']}', '${r['email']} ला welcome पाठवले'), detail: _t('The employee can log in with the mobile number and OTP.', 'Employee mobile number आणि OTP ने login करू शकतो.'));      // (3.193.0)
        Navigator.of(context).pop(true);
        return;
      }
      if (!p.made) {
        // the Portal refused: nothing was sent – its words here, the form kept to correct (HR closed that onboarding)
        setState(() => err = _t('Not sent – ${p.why}${p.closed ? ' Correct it and press "Send invitation" again.' : ''}', 'काहीही पाठवले नाही – ${p.why}${p.closed ? ' दुरुस्त करून "आमंत्रण पाठवा" परत दाबा.' : ''}'));
        return;
      }
      await smartSorry(context, _t('The welcome e-mail was not sent', 'Welcome e-mail गेला नाही'),
          _t('The login was created, but the e-mail was not sent${p.why.isNotEmpty ? ': ${p.why}' : '.'} Open the employee in the list and press "Send the invitation again".', 'त्याचे sign-in झाले, पण e-mail गेला नाही${p.why.isNotEmpty ? ': ${p.why}' : '.'} यादीत त्याला उघडा आणि "Welcome परत पाठवा" दाबा.'));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      // (05-12-2026) a relieved employee's mobile / e-mail: "Rejoin him?" – yes: started again as his rejoining
      final rj = mounted ? await askRejoin(context, e) : null;
      if (rj != null && rj.isNotEmpty && mounted) return _go(rj);
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// (3.198.0 patch – his word "DEPARTMENT AND DESIGNATION NASEL TR MANUALLY PN ADD KRTA YAWET") site, department, designation – or a new one – and the CTC
  List<Widget> _v2Fields() {
    DropdownButtonFormField<String> drop(String k, String label, String v, List<(String, String)> opts, ValueChanged<String> on) => DropdownButtonFormField<String>(
          key: Key('so-$k'),
          initialValue: opts.any((o) => o.$1 == v) ? v : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          items: [for (final o in opts) DropdownMenuItem(value: o.$1, child: m.Text(o.$2, overflow: TextOverflow.ellipsis))],
          onChanged: (x) => setState(() => on(x ?? '')),
        );
    final sites = _maps(widget.setup['sites']), deps = _maps(widget.setup['departments']), dess = _maps(widget.setup['designations']);
    const gap = SizedBox(height: DS.s3);
    return [
      drop('site', _t('Site *', 'Site *'), site, [for (final s in sites) ('${s['code']}', '${s['name']}${s['name'] != s['code'] ? ' (${s['code']})' : ''}')], (x) => site = x),
      gap,
      drop('dep', _t('Department *', 'Department *'), dep, [for (final d in deps) ('${d['id']}', '${d['name']}'), (_new, _t('+ Add a new department…', '+ नवीन department…'))], (x) => dep = x),
      if (dep == _new) ...[gap, TextField(key: const Key('so-dep-new'), controller: depNew, decoration: InputDecoration(labelText: _t('New department *', 'नवीन department *'), border: const OutlineInputBorder()))],
      gap,
      drop('des', _t('Designation *', 'Designation *'), des, [for (final d in dess) ('${d['id']}', '${d['name']}'), (_new, _t('+ Add a new designation…', '+ नवीन designation…'))], (x) => des = x),
      if (des == _new) ...[
        gap,
        TextField(key: const Key('so-des-new'), controller: desNew, decoration: InputDecoration(labelText: _t('New designation *', 'नवीन designation *'), border: const OutlineInputBorder())),
        gap,
        drop('cat', _t('Category of the new designation *', 'नवीन designation ची category *'), cat, HrCats.choice(), (x) => cat = x.isEmpty ? 'staff' : x),
      ],
      gap,
      TextField(key: const Key('so-ctc'), controller: ctc, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: _t('Monthly CTC (₹) *', 'Monthly CTC (₹) *'), helperText: _t('Visible to HR only. Not shown to the employee.', 'फक्त HR ला दिसेल – employee ला कधीच नाही.'), border: const OutlineInputBorder())),
      gap,
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: hrHead(context, sky: kMeSky, title: 'Invite employee', mr: 'Employee ला आमंत्रण', height: 64),
        body: LayoutBuilder(
          builder: (c, box) => ListView(key: const Key('so-start'), padding: EdgeInsets.fromLTRB(DS.page(box.maxWidth), DS.s3, DS.page(box.maxWidth), 40), children: [
            m.Text(v2 ? _t('Fill in these details. The employee uploads the documents from the phone.', 'Smart Onboarding. ही माहिती द्या; तो फक्त phone वरून कागदपत्रे टाकेल.') : _t('Smart Onboarding – on ${widget.site}. Give three things; he does the rest from his phone.', 'Smart Onboarding – ${widget.site}. तीन गोष्टी द्या; बाकी तो स्वतः phone वरून करेल.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
            const SizedBox(height: DS.s3),
            TextField(key: const Key('so-name'), controller: name, textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: _t('Full name *', 'पूर्ण नाव *'), border: const OutlineInputBorder())),
            const SizedBox(height: DS.s3),
            TextField(key: const Key('so-mobile'), controller: mobile, keyboardType: TextInputType.phone, maxLength: 10, decoration: InputDecoration(labelText: _t('Mobile number *', 'Mobile number *'), prefixText: '+91 ', border: const OutlineInputBorder(), counterText: '')),
            const SizedBox(height: DS.s3),
            TextField(key: const Key('so-email'), controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: _t('E-mail (optional)', 'E-mail (असेल तर)'), border: const OutlineInputBorder())),
            const SizedBox(height: DS.s3),
            if (v2) ..._v2Fields(),
            _note(v2 ? _t('What happens next: the employee logs in to the app with the mobile number and OTP and uploads the documents. Lion reads each document. HR verifies the documents and work details, and then it goes for final approval. If an e-mail is given, a welcome letter with the app link is also sent.', 'पुढे काय: employee mobile number आणि OTP ने app मध्ये login करून कागदपत्रे upload करतो. Lion प्रत्येक कागद वाचतो. HR कागदपत्रे आणि काम तपासते, मग अंतिम मंजुरीसाठी जाते. E-mail दिला असेल तर app च्या link सह welcome पत्र पण जाते.') : _t('What happens next: a welcome message goes to this e-mail with the app link. He signs in with his mobile number and the one-time code by SMS, uploads his papers – LION reads them and fills his form – and sends it. Site HR checks it, Head Office HR approves it.',
                'पुढे काय: या e-mail वर app च्या link सह welcome message जाईल. तो मोबाइल नंबर आणि SMS ने आलेल्या one-time code ने sign in करेल, कागदपत्रे टाकेल – LION वाचून form भरेल – आणि पाठवेल. Site HR तपासेल, Head Office HR मंजूर करेल.'), fg: C.brandInk, bg: _blueSoft),
            if (err.isNotEmpty) _note(err, fg: _bad, bg: _badSoft, key: const Key('so-start-err')),
            FilledButton(key: const Key('so-send-welcome'), style: FilledButton.styleFrom(minimumSize: Size(double.infinity, DS.ctl())), onPressed: busy ? null : _go, child: m.Text(busy ? _t('Sending…', 'पाठवत आहे…') : _t('Send invitation', 'आमंत्रण पाठवा'))),
          ]),
        ),
      );
}

class SmartOpenScreen extends StatefulWidget {
  const SmartOpenScreen({super.key, required this.ask, required this.id, this.setup = const {}, this.refused});
  final HrAsk ask;
  final String id;
  final Map setup;

  /// (3.201.0) opened from Approvals: a person who may not open the onboarding's steps here (a My HR person named on a step) gets the
  /// Approvals' own screen instead
  final Widget Function()? refused;
  @override
  State<SmartOpenScreen> createState() => _SmartOpenScreenState();
}

class _SmartOpenScreenState extends State<SmartOpenScreen> {
  Map o = const {};
  bool full = false, loading = true, busy = false;
  String err = '', sel = '';
  final _foot = ValueNotifier<Widget?>(null);
  final _head = ValueNotifier<String>('');

  @override
  void dispose() {
    _foot.dispose();
    _head.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'onbOpen', 'id': widget.id});
      if (!mounted) return;
      setState(() {
        o = (r['onboarding'] as Map?) ?? const {};
        full = r['full'] == true;
        loading = false;
        err = '';
        if (sel.isEmpty) sel = _keys().firstOrNull ?? 'work';
      });
    } catch (e) {
      if (mounted && widget.refused != null && e is ApiError && e.status == 403 && o.isEmpty) {
        Navigator.of(context).pushReplacement(hrRoute<bool>(widget.refused!()));
        return;
      }
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  List<String> _keys() {
    final docs = _maps(o['docs']), na = (o['na'] as Map?) ?? const {}, out = <String>[];
    for (final p in _maps(o['papers'])) {
      final has = docs.any((d) => d['kind'] == p['kind'] && '${d['side'] ?? ''}' == '${p['side'] ?? ''}');
      if (has || (na[p['kind']] != null && !out.contains('${p['kind']}'))) out.add(_paperKey(p));
    }
    return [...out, 'work'];
  }

  /// (3.274.0) a question to who started it and who checked it before (rcl-hr flowDecide `back`) – nothing is decided by it
  Future<void> _askBack() async {
    final n = await askSendBack(context, '${o['name'] ?? ''}', colleagues: true);
    if (n == null || !mounted) return;
    try {
      await widget.ask({'action': 'flowDecide', 'id': o['flow_id'], 'back': true, 'note': n});
      if (!mounted) return;
      toast(context, _t('Your question is sent.', 'तुमचा प्रश्न पाठवला.'));
      await _load();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _act(Map<String, dynamic> body, String done) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({'action': 'onbDecide', 'id': widget.id, ...body});
      if (!mounted) return;
      final made = r['made'] as Map?;
      // his "My HR" on the site he chose (when it is not the site of the start) – the Portal's own check decides
      if (made != null && '${made['first_site'] ?? ''}'.isNotEmpty && made['first_site'] != made['site']) {
        try {
          await SessionScope.read(context).api.hrlogin({'site': made['site'], 'people': [{'email': made['signin_email'] ?? made['email'], 'mobile': made['mobile'] ?? '', 'name': made['name']}]});
        } catch (_) {/* the HR Admin of that site gives it from his page */}
      }
      if (!mounted) return;
      donePop(context, made != null ? _t('Approved – ${made['name']} is employee ${made['code']}', 'मंजूर – ${made['name']} employee ${made['code']}') : done);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _reason(String title, {List<(String, String)> papers = const [], ValueChanged<String>? onPaper, String first = ''}) async {
    final ctrl = TextEditingController();
    var paper = first;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: m.Text(title),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            if (papers.isNotEmpty)
              DropdownButtonFormField<String>(
                key: const Key('so-back-paper'),
                initialValue: paper,
                isExpanded: true,
                decoration: InputDecoration(labelText: _t('What goes back', 'काय परत जाईल'), border: const OutlineInputBorder()),
                items: [for (final p in papers) DropdownMenuItem(value: p.$1, child: m.Text(p.$2, overflow: TextOverflow.ellipsis))],
                onChanged: (v) => set(() => paper = v ?? ''),
              ),
            const SizedBox(height: DS.s3),
            TextField(key: const Key('so-reason'), controller: ctrl, maxLength: 300, maxLines: 3, decoration: InputDecoration(labelText: _t('Reason *', 'कारण *'), border: const OutlineInputBorder(), counterText: '')),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel', mr: 'नको')), FilledButton(key: const Key('so-reason-ok'), onPressed: () => Navigator.pop(c, true), child: const Text('Send', mr: 'पाठवा'))],
        ),
      ),
    );
    final why = ctrl.text.trim();
    ctrl.dispose();
    if (yes != true) return null;
    onPaper?.call(paper);
    return why;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: sk.bg,
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(_steps ? 132 : 74),
          child: ValueListenableBuilder<String>(
            valueListenable: _head,
            builder: (c, v, _) => RoyalHead(
              title: loading ? 'Smart Onboarding' : o['v'] == 2 && o['can'] == true && o['stage'] != 'verify' ? (o['last'] == true ? _t('Final approval', 'अंतिम मंजुरी') : _t('Approval', 'मंजुरी')) : '${o['name'] ?? ''}',
              sub: loading ? '' : o['v'] == 2 && !(o['can'] == true && o['stage'] != 'verify') ? smartSub(o) : '',
              height: _steps ? 132 : 74,
              below: _steps && v.isNotEmpty ? Padding(padding: const EdgeInsets.only(top: DS.s2), child: smartSteps(v.split('!').first, (i) => _head.value = '${v.split('!').first}!$i')) : null,
            ),
          ),
        ),
        bottomNavigationBar: ValueListenableBuilder<Widget?>(valueListenable: _foot, builder: (c, w, _) => w ?? const SizedBox.shrink()),
        body: loading
            ? ListView(padding: const EdgeInsets.all(DS.s4), children: [Skeleton.profile()])      // (3.203.0) the onboarding's shape while it opens
            : LayoutBuilder(
                builder: (c, box) => RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(key: const Key('so-open'), padding: EdgeInsets.fromLTRB(DS.page(box.maxWidth), DS.s3, DS.page(box.maxWidth), 40), children: [
                    if (err.isNotEmpty) _note(err, fg: _bad, bg: _badSoft, key: const Key('so-open-err')),
                    ..._body(box.maxWidth),
                  ]),
                ),
              ),
      );

  /// who verifies: the four parts stand in the head
  bool get _steps => full && o['v'] == 2 && o['ver'] is Map && o['can'] == true && o['stage'] == 'verify';

  List<Widget> _body(double w) {
    final back = (o['back'] as Map?) ?? const {}, road = _maps(o['road']), st = '${o['state']}';
    final head = _card(width: w, [
      m.Text('${o['name']}', style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w600, color: sk.ink)),
      m.Text(full ? '${o['mobile'] ?? ''} · ${o['email'] ?? ''}' : '${o['state_text']}${'${o['waits'] ?? ''}'.isNotEmpty ? ' · ${o['waits']}' : ''}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      if (full) m.Text(_t('Started by ${o['started_by_name'] ?? o['started_by']} · ${_when(o['invited_at'])}', '${o['started_by_name'] ?? o['started_by']} यांनी सुरू केले · ${_when(o['invited_at'])}'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
    ]);
    final mine = st == 'not_started' || st == 'in_progress' || st == 'sent_back' || st == 'expired';
    final again = Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
      OutlinedButton(key: const Key('so-again'), style: OutlinedButton.styleFrom(minimumSize: Size(160, DS.ctl())), onPressed: busy ? null : () async {
        setState(() => busy = true);
        try {
          final r = await widget.ask({'action': 'onbResend', 'id': widget.id});
          if (!mounted) return;
          final p = await smartPortal(context, widget.ask, widget.id, (r['portal'] as Map?) ?? const {});
          if (mounted && p.made && (p.mailed || '${o['email'] ?? ''}'.isEmpty)) {
            donePop(context, _t('Invitation renewed for 7 days', 'Welcome परत पाठवले – 7 दिवस'));
          } else if (mounted) {
            await smartSorry(context, _t('The invitation was not sent', 'Welcome पाठवले नाही'),
                p.made ? _t('The login is ready, but the e-mail was not sent${p.why.isNotEmpty ? ': ${p.why}' : '.'}', 'त्याचे sign-in आहे, पण e-mail गेला नाही${p.why.isNotEmpty ? ': ${p.why}' : '.'}') : '${p.why}${p.closed ? _t(' (This onboarding was closed – start it again once it is corrected.)', ' (हे onboarding बंद झाले – दुरुस्त करून परत सुरू करा.)') : ''}');
          }
          await _load();
        } catch (e) {
          if (mounted) setState(() => err = errText(e));
        } finally {
          if (mounted) setState(() => busy = false);
        }
      }, child: const Text('Send the invitation again', mr: 'Welcome परत पाठवा')),
      OutlinedButton(key: const Key('so-cancel'), style: OutlinedButton.styleFrom(minimumSize: Size(120, DS.ctl())), onPressed: busy ? null : () async {
        final why = await _reason(_t('Cancel this onboarding', 'हे onboarding रद्द करा'));
        if (why == null || !mounted) return;
        setState(() => busy = true);
        try {
          await widget.ask({'action': 'onbCancel', 'id': widget.id, 'reason': why});
          if (mounted) Navigator.of(context).pop();
        } catch (e) {
          if (mounted) setState(() => err = errText(e));
        } finally {
          if (mounted) setState(() => busy = false);
        }
      }, child: const Text('Cancel…', mr: 'रद्द करा…')),
    ]);
    if (!full) {
      return [
        head,
        if (back['reason'] != null) _note('${back['paper_name']} – ${_t('sent back', 'परत पाठवले')}: "${back['reason']}" – ${back['name']}', fg: _warn, bg: _warnSoft),
        if (road.isNotEmpty) _card(width: w, [Text('Where it is', mr: 'कुठे आहे', style: TextStyle(fontWeight: FontWeight.w600, color: sk.ink)), const SizedBox(height: DS.s2), _road(road)]),
        m.Text(_t('You can see the name and the status, not the documents or bank details.', 'तुम्हाला नाव आणि कुठे थांबले आहे एवढेच दिसते – कागदपत्रे किंवा bank details नाही.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
        const SizedBox(height: DS.s3),
        if (mine) again,
      ];
    }
    if (o['v'] == 2 && o['ver'] is Map) {
      return [
        if (back['reason'] != null) _note('${back['paper_name']} – ${_t('sent back', 'परत पाठवले')}: "${back['reason']}" – ${back['name']}', fg: _warn, bg: _warnSoft),
        // (3.274.0, rcl-hr step 56) a question to who started it and who checked it before – it keeps waiting here; the answer stands here
        if (talkOf(o).isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: hrCard(key: const Key('so-talk'), [TalkView(talk: talkOf(o), ask: askOf(o))])),
        if (o['can_ask'] == true && '${o['flow_id'] ?? ''}'.isNotEmpty)
          Align(alignment: Alignment.centerRight, child: TextButton.icon(key: const Key('so-ask'), onPressed: _askBack, icon: const Icon(Icons.question_answer_outlined, size: 18), label: const Text('Ask a question', mr: 'प्रश्न विचारा'))),
        // (3.245.0) one screen – what he typed stays while a paper is saved; the bar at the foot is the screen's own
        SmartVerifyV2(key: ValueKey('so-v2-${o['id']}'), o: o, ask: widget.ask, width: w, reload: _load, got: (n) => setState(() => o = n), foot: _foot, head: _head, done: (made, words) async {
          if (made != null && '${made['first_site'] ?? ''}'.isNotEmpty && made['first_site'] != made['site']) {
            try {
              await SessionScope.read(context).api.hrlogin({'site': made['site'], 'people': [{'email': made['signin_email'] ?? made['email'], 'mobile': made['mobile'] ?? '', 'name': made['name']}]});
            } catch (_) {/* the HR Admin of that site gives it from his page */}
          }
          if (!mounted) return;
          donePop(context, made != null ? _t('Approved – ${made['name']} is employee ${made['code']}', 'मंजूर – ${made['name']} employee ${made['code']}') : words);
          Navigator.of(context).pop();
        }),
      ];
    }
    final keys = _keys(), papers = _maps(o['papers']), docs = _maps(o['docs']), data = (o['data'] as Map?) ?? const {};
    Widget paperView() {
      if (sel == 'work') {
        final lists = (o['lists'] as Map?) ?? const {};
        String nm(String list, Object? id) => _maps(lists[list]).where((x) => '${x['id'] ?? x['code']}' == '$id').map((x) => '${x['name']}').firstOrNull ?? '${id ?? ''}';
        final rows = <(String, String)>[('Site', nm('sites', data['site'])), ('Project', nm('projects', data['project_id'])), ('Department', nm('departments', data['department_id'])), ('Designation', nm('designations', data['designation_id'])), ('Joining date', _dmy(data['joined_on']))];
        for (final g in _maps(o['form'])) {
          if (g['key'] == 'work') continue;
          for (final f in _maps(g['fields'])) {
            if ('${data[f['key']] ?? ''}'.isNotEmpty) rows.add(('${f['label']}', _show('${f['key']}', data[f['key']])));
          }
        }
        return Column(children: [for (final r in rows) _kv(r.$1, r.$2)]);
      }
      final p = papers.where((x) => _paperKey(x) == sel).firstOrNull ?? const {};
      final d = docs.where((x) => x['kind'] == p['kind'] && '${x['side'] ?? ''}' == '${p['side'] ?? ''}').firstOrNull;
      if (d == null) return _note('${_t('Employee does not have it', 'त्याच्याकडे नाही')}: "${((o['na'] as Map?) ?? const {})[p['kind']] ?? ''}"', fg: _warn, bg: _warnSoft);
      final saved = (d['saved'] as Map?) ?? const {};
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if ('${d['mime']}'.contains('pdf'))
          _note(_t('A PDF – open it on the web to see it whole.', 'PDF – पूर्ण पाहण्यासाठी web वर उघडा.'), fg: sk.muted, bg: sk.hair)
        else if ('${d['url'] ?? ''}'.isNotEmpty)
          ClipRRect(borderRadius: BorderRadius.circular(DS.rCtl), child: Image.network('${d['url']}', key: Key('so-img-$sel'), height: 260, fit: BoxFit.contain, errorBuilder: (c, e, s) => _note(_t('The photo could not be opened.', 'Photo उघडला नाही.'), fg: _bad, bg: _badSoft))),
        const SizedBox(height: DS.s2),
        m.Text(d['lion'] == true ? _t('Read by LION, checked by the employee', 'LION ने वाचले · employee ने तपासले') : _t('Filled by the employee', 'Employee ने भरले'), style: TextStyle(fontWeight: FontWeight.w600, color: sk.ink)),
        for (final k in saved.keys) _kv(_label['$k'] ?? '$k', _show('$k', data[k] ?? saved[k])),
        if ('${d['number'] ?? ''}'.isNotEmpty && saved.isEmpty) _kv(_t('Number', 'Number'), '${d['number']}'),
      ]);
    }

    final cur = <Widget>[
      head,
      if (back['reason'] != null) _note('${back['paper_name']} – ${_t('sent back', 'परत पाठवले')}: "${back['reason']}" – ${back['name']}', fg: _warn, bg: _warnSoft),
      _card(width: w, [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final k in keys)
              Padding(
                padding: const EdgeInsets.only(right: DS.s2),
                child: ChoiceChip(
                  key: Key('so-chip-$k'),
                  label: m.Text(k == 'work' ? _t('Work details', 'कामाची माहिती') : '${papers.where((x) => _paperKey(x) == k).map((x) => x['name']).firstOrNull ?? k}'.replaceFirst('Aadhaar card – ', 'Aadhaar ')),
                  selected: sel == k,
                  onSelected: (_) => setState(() => sel = k),
                ),
              ),
          ]),
        ),
        const SizedBox(height: DS.s3),
        paperView(),
      ]),
      if (_maps(o['checks']).isNotEmpty)
        _card(width: w, key: const Key('so-checks'), [
          Text('Checks', mr: 'तपासण्या', style: TextStyle(fontWeight: FontWeight.w600, color: sk.ink)),
          const SizedBox(height: DS.s2),
          for (final c in _maps(o['checks']))
            Padding(
              padding: const EdgeInsets.only(bottom: DS.s2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(c['ok'] == true ? Icons.check_circle_outlined : c['ok'] == false ? Icons.error_outline_rounded : Icons.info_outlined, size: 20, color: c['ok'] == true ? _ok : c['ok'] == false ? _bad : _blue),
                const SizedBox(width: DS.s2),
                Expanded(child: m.Text('${c['text']}', style: TextStyle(fontSize: DS.fsSm, color: sk.ink, height: 1.35))),
              ]),
            ),
        ]),
      _card(width: w, [
        Text('Where it is', mr: 'कुठे आहे', style: TextStyle(fontWeight: FontWeight.w600, color: sk.ink)),
        const SizedBox(height: DS.s2),
        _road(road),
        for (final t in _maps(o['steps']).where((t) => '${t['note'] ?? ''}'.isNotEmpty)) m.Text('${_when(t['at'])} · ${t['name']}: ${t['note']}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
        if (o['can'] == true && '${o['next'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text('${_t('Next', 'पुढे')}: ${o['next']}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
        if (o['can'] != true && st == 'with_hr') Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(_t('Pending with ${o['waits_for']} – not for you.', 'हे ${o['waits_for']} यांच्याकडे थांबले आहे – तुमच्याकडे नाही.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
      ]),
    ];
    if (o['can'] == true) {
      final last = o['last'] == true;
      final paperOpts = <(String, String)>[for (final k in keys) (k == 'work' ? '' : k, k == 'work' ? _t('His details', 'त्याची माहिती') : '${papers.where((x) => _paperKey(x) == k).map((x) => x['name']).firstOrNull ?? k}')];
      cur.add(Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
        FilledButton(
          key: const Key('so-approve'),
          style: FilledButton.styleFrom(minimumSize: Size(200, DS.ctl())),
          onPressed: busy
              ? null
              : () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      content: m.Text(last ? _t('Approve? His employee code is made, his papers, bank and work details go to the Employee Master and attendance opens.', 'मंजूर करायचे? Employee code बनेल, कागदपत्रे, bank व कामाची माहिती Employee Master मध्ये जाईल आणि attendance सुरू होईल.') : _t('Verified – send it on to ${o['next']}?', 'तपासले – ${o['next']} कडे पाठवायचे?')),
                      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No', mr: 'नाही')), FilledButton(key: const Key('so-yes'), onPressed: () => Navigator.pop(c, true), child: const Text('Yes', mr: 'हो'))],
                    ),
                  );
                  if (yes == true) await _act({'ok': true}, _t('Done. Sent to the next step.', 'झाले – पुढे गेले'));
                },
          child: m.Text(last ? _t('Approve and add employee', 'मंजूर – employee बनवा') : o['stage'] == 'verify' ? _t('Verify and send to next step', 'तपासले – पुढे पाठवा') : _t('Approve and send to next step', 'मंजूर – पुढे पाठवा')),
        ),
        OutlinedButton(
          key: const Key('so-sendback'),
          style: OutlinedButton.styleFrom(minimumSize: Size(160, DS.ctl())),
          onPressed: busy
              ? null
              : () async {
                  var paper = sel == 'work' ? '' : sel;
                  final why = await _reason(_t('Send back to the employee', 'employee ला परत पाठवा'), papers: paperOpts, first: paper, onPaper: (v) => paper = v);
                  if (why != null) await _act({'ok': false, 'note': why, 'paper': paper}, _t('Sent back to ${o['name']}', '${o['name']} ला परत पाठवले'));
                },
          child: const Text('Send back to the employee…', mr: 'Employee ला परत…'),
        ),
        if ((o['step'] as num? ?? 0) > 0)
          OutlinedButton(
            key: const Key('so-stepback'),
            style: OutlinedButton.styleFrom(minimumSize: Size(140, DS.ctl())),
            onPressed: busy ? null : () async {
              final why = await _reason(_t('Send back to the previous step', 'एक step मागे पाठवा'));
              if (why != null) await _act({'ok': false, 'step': true, 'note': why}, _t('Sent back to the previous step', 'एक step मागे पाठवले'));
            },
            child: const Text('Send back to the previous step…', mr: 'एक step मागे…'),
          ),
        OutlinedButton(
          key: const Key('so-reject'),
          style: OutlinedButton.styleFrom(minimumSize: Size(110, DS.ctl()), foregroundColor: _bad),
          onPressed: busy ? null : () async {
            final why = await _reason(_t('Reject permanently', 'नाकारा – कायमचे बंद'));
            if (why != null) await _act({'ok': false, 'close': true, 'note': why}, _t('Closed', 'बंद केले'));
          },
          child: const Text('Reject…', mr: 'नाकारा…'),
        ),
      ]));
    } else if (mine) {
      cur.add(again);
    }
    return cur;
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: DS.s1),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: m.Text(k, style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
          Expanded(flex: 6, child: m.Text(v.isEmpty ? '–' : v, style: TextStyle(fontSize: DS.fs, color: sk.ink))),
        ]),
      );
}
