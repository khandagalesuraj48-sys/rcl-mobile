/* (3.252.0, rcl-hr step 40 – his words of 26-12-2026: "client che company policies astat pratek weli tyana te change pn krta yawet new add pn krta
 * yawet … user employee policy accept krel nantr app chalu hoil ani tyach te acceptance normal acceptance nasel as a degital signuture sarke asel";
 * "compny policy first page war mark in out nko deus he accept ndel tr he yenar nhi mhnje in out nhi ani ajun simple kr … read as nko ahani user la
 * floww samjw ki accept kas kraych"; "ok otp theu"; his pictures; "ok proceed") THE COMPANY'S POLICIES ACCEPTED FIRST – THEN THE APP OPENS.
 *   [PolicyGateScreen]  three steps, said on top: 1 Policy – the policies' own pages one under another (no button to open them; a page touched
 *     opens big, with pinch), "I have read … and I accept", ONE button "Accept – get OTP" · 2 OTP – to his own number, read from its SMS by itself
 *     (core/sms_code.dart), accepted by itself at the sixth digit, "Send again", e-mail when the SMS did not come · 3 Done – the stamp (who, when,
 *     verified by OTP, the reference), "Open the app". Where: at the app's opening (docs_gate.dart – rcl-hr myGate `policy`), when an IN / OUT is
 *     refused for it (attendance.dart, 403 'policy'), and from the list for a policy that does not hold the app.
 *   [CompanyPoliciesScreen]  the menu's Company policies: each with its version and when he accepted it; [PolicyReadScreen] – the stamp, the version,
 *     Read the policy (inside the app), Download my accepted copy, all versions. A policy of words only (no PDF): read and ticked, as before.
 * What is asked, of whom and what counts is the server's; the phone sends only which versions it showed. An HR server of before: as before. */
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart' show Api, ApiError;
import '../core/attend.dart' show AttendKit;
import '../core/ds.dart';
import '../core/pdf_pages.dart';
import '../core/sms_code.dart';
import '../ui/code_boxes.dart';
import '../ui/done_pop.dart' show donePop;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/scope.dart';
import '../ui/set_list.dart' show SetC, SetCard, SetRow;
import '../ui/skeleton.dart';
import '../ui/design.dart';
import '../ui/t.dart';
import '../ui/widgets.dart' show InfoLine, errText, toast;
import 'att_policy.dart' show AttPolicyScreen;
import 'attendance.dart' show attendPdfOut;
import 'my_docs.dart' show FileViewer, ViewFile;

typedef PolAsk = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

String _t(String en, String mr) => Lang.i.pair(en, mr);
const _green = Color(0xFF1E7C43), _greenSoft = Color(0xFFDDF3E4), _amber = Color(0xFF6B4700), _amberSoft = Color(0xFFFFF1CC);

String _dmy(Object? d) {
  final s = '${d ?? ''}';
  return s.length >= 10 ? '${s.substring(8, 10)}-${s.substring(5, 7)}-${s.substring(0, 4)}' : s;
}

/// The server's word of a code, in his language.
String _said(ApiError e) {
  final left = (e.data['left'] as num?)?.toInt(), wait = (e.data['wait'] as num?)?.toInt() ?? 0;
  if (e.code == 'wrong' && left != null) return _t('The OTP is wrong or has expired. $left left to try.', 'OTP चुकला आहे किंवा त्याची वेळ संपली. अजून $left वेळा टाकू शकता.');
  if (e.code == 'blocked') return _t('Too many tries – wait ${(wait / 60).ceil().clamp(1, 60)} minutes, then ask for the OTP again.', 'खूप वेळा प्रयत्न झाला – ${(wait / 60).ceil().clamp(1, 60)} मिनिटे थांबा, मग OTP पुन्हा मागवा.');
  return e.message;
}

/// The app's own green / amber on the look in use.
Color get _ok => sk.tint(_green, _greenSoft).$1;
Color get _okSoft => sk.tint(_green, _greenSoft).$2;

/// A line with *a word* in bold (its translation keeps the stars).
Widget _bold(String en, String mr, TextStyle st) => m.Text.rich(TextSpan(style: st, children: [for (final (i, x) in _t(en, mr).split('*').indexed) TextSpan(text: x, style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w800) : null)]));

/// The main button of these pages: a full pill, dark blue (gold on the dark look) – his picture.
Widget _pill(String en, String mr, {required Key key, required VoidCallback? onTap, bool busy = false, IconData? icon, bool light = false}) {
  final fg = light ? sk.ink : sk.onAccent;
  return SizedBox(
    width: double.infinity,
    child: FilledButton(
      key: key,
      style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: light ? sk.card : sk.accent,
          foregroundColor: fg,
          disabledBackgroundColor: light ? sk.card : sk.accent.withValues(alpha: .5),
          side: light ? BorderSide(color: sk.line, width: 1.2) : null,
          shape: const StadiumBorder()),
      onPressed: busy ? null : onTap,
      child: busy
          ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: fg))
          : Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) Padding(padding: const EdgeInsets.only(right: DS.s2), child: Icon(icon, size: 21, color: fg)),
              Flexible(child: Text(en, mr: mr, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: fg))),
            ]),
    ),
  );
}

/// The stamp of an acceptance – what stands in place of a signature.
Widget policyStamp(Map s, {List<Map> rows = const []}) {
  final line = TextStyle(fontSize: 14.5, height: 1.45, color: sk.ink);
  return Container(
    key: const Key('pol-stamp'),
    width: double.infinity,
    padding: const EdgeInsets.all(DS.s4),
    decoration: BoxDecoration(color: sk.dark ? _okSoft : const Color(0xFFF3FBF6), borderRadius: BorderRadius.circular(16), border: Border.all(color: _ok, width: 1.4)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 28, height: 28, decoration: const BoxDecoration(color: _green, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 19, color: Colors.white)),
      const SizedBox(width: DS.s3),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Electronically accepted by', mr: 'Electronically accept केले', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ok)),
          m.Text('${s['name'] ?? ''}', key: const Key('pol-stamp-name'), style: TextStyle(fontSize: 19, height: 1.3, fontWeight: FontWeight.w800, color: sk.ink)),
          m.Text([s['code'], s['company']].where((x) => '${x ?? ''}'.isNotEmpty).join(' • '), style: line),
          m.Text('${s['when'] ?? ''}', style: line),
          m.Text(_t('Verified by OTP • ${s['to'] ?? ''}', 'OTP ने तपासले • ${s['to'] ?? ''}'), style: line),
          if (rows.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.symmetric(vertical: DS.s2), child: Divider(height: 1, color: sk.line)),
            for (final r in rows) m.Text('${r['title']} V${r['version']}', style: line.copyWith(fontWeight: FontWeight.w600)),
          ],
          m.Text('Ref ${s['ref'] ?? ''}', key: const Key('pol-stamp-ref'), style: line.copyWith(color: sk.muted)),
        ]),
      ),
    ]),
  );
}

/// The policy's PDF big, with pinch – the app's own viewer.
Future<void> readPolicy(BuildContext context, PolAsk ask, Map row) => Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => FileViewer(title: '${row['title']}', files: [
        ViewFile(name: '${row['title']}', mime: 'application/pdf', sub: 'Version ${row['version']}', link: () async => '${(await ask({'action': 'myPolicyFile', 'version': row['version_id']}))['url']}'),
      ]),
    ));

/// One policy's PDF as pages: read once (its link works 5 minutes, only for him), each page drawn by the phone (Android), nothing of it left on the
/// phone. Its pages are rows of the list around it – only the ones near the screen are held as pictures, so a long policy does not fill a small phone.
class PolicyPages extends ChangeNotifier {
  PolicyPages(this.ask, this.row);
  final PolAsk ask;
  final Map row;
  List<Uint8List?> pages = const [];
  String err = '';
  bool busy = true, noDraw = false; // noDraw: this phone does not draw a PDF here – the phone's own app opens it
  bool _gone = false;

  /// a test's own pages (the tests have no Android to draw them); null on a phone
  @visibleForTesting
  static Future<List<Uint8List>?> Function(Uint8List pdf)? fake;

  void _say() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }

  Future<void> load(Api api, int width) async {
    busy = true;
    err = '';
    _say();
    File? f;
    try {
      final b = await api.fileBytes('${(await ask({'action': 'myPolicyFile', 'version': row['version_id']}))['url']}');
      if (fake != null) {
        final l = await fake!(b);
        pages = [...?l];
        noDraw = l == null;
        return;
      }
      final dir = Directory('${(await getTemporaryDirectory()).path}/sl_view');
      await dir.create(recursive: true);
      f = File('${dir.path}/p${DateTime.now().microsecondsSinceEpoch}.pdf');
      await f.writeAsBytes(b, flush: true);
      final n = await PdfPages.count(f.path) ?? 0;
      noDraw = n == 0;
      busy = false;
      pages = List<Uint8List?>.filled(n, null);
      _say();
      for (var i = 0; i < n && !_gone; i++) {
        pages[i] = await PdfPages.page(f.path, i, width);
        noDraw = noDraw || pages[i] == null;
        _say();
      }
    } catch (e) {
      err = errText(e);
    } finally {
      busy = false;
      _say();
      try {
        await f?.delete(); // nothing of it is left on the phone
      } catch (_) {/* gone already */}
    }
  }

  /// A page's own shape (from the picture's head) – its place is there before the picture is, so the list never jumps.
  static double _shape(Uint8List png) {
    if (png.length < 24 || png[1] != 0x50) return .7071;
    final d = ByteData.sublistView(png), w = d.getUint32(16), h = d.getUint32(20);
    return w > 0 && h > 0 ? w / h : .7071;
  }

  /// The rows of the list: the pages, or what stands in their place.
  List<Widget> rows(BuildContext context, {required VoidCallback again}) {
    final id = row['version_id'];
    if (busy) return [Padding(padding: const EdgeInsets.all(DS.s5), child: Skeleton.box(height: 340, radius: 8))];
    if (err.isNotEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(DS.s4),
          child: Column(children: [
            InfoLine(err, bad: true, help: false, key: Key('pol-pages-err-$id')),
            const SizedBox(height: DS.s2),
            _pill('Try again', 'पुन्हा प्रयत्न करा', key: Key('pol-pages-again-$id'), light: true, onTap: again),
          ]),
        )
      ];
    }
    if (noDraw) return [Padding(padding: const EdgeInsets.all(DS.s5), child: _pill('Open the policy (PDF)', 'Policy उघडा (PDF)', key: Key('pol-pages-open-$id'), light: true, icon: Icons.description_outlined, onTap: () => _outside(context)))];
    return [
      for (final (i, p) in pages.indexed)
        Padding(
          key: Key('pol-page-$id-$i'),
          padding: EdgeInsets.only(top: i > 0 ? DS.s2 : 0),
          child: p == null
              ? Padding(padding: const EdgeInsets.all(DS.s5), child: Skeleton.box(height: 300, radius: 8))
              : GestureDetector(
                  onTap: () => readPolicy(context, ask, row),
                  child: AspectRatio(aspectRatio: _shape(p), child: ColoredBox(color: Colors.white, child: Image.memory(p, fit: BoxFit.fill, gaplessPlayback: true, semanticLabel: '${row['title']} – ${i + 1} / ${pages.length}'))),
                ),
        ),
    ];
  }

  Future<void> _outside(BuildContext context) async {
    try {
      await launchUrl(Uri.parse('${(await ask({'action': 'myPolicyFile', 'version': row['version_id']}))['url']}'), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (context.mounted) toast(context, errText(e), bad: true);
    }
  }
}

/// THE THREE STEPS. [gate] – rcl-hr myGate `policy` { rows, company, … }; [onDone] – accepted (or let in today: no code could be sent).
class PolicyGateScreen extends StatefulWidget {
  const PolicyGateScreen({super.key, required this.ask, required this.gate, required this.onDone, this.closable = false});
  final PolAsk ask;
  final Map gate;
  final VoidCallback onDone;

  /// opened from a page (the list, the attendance page): it can be closed; at the app's opening it cannot – the app waits here
  final bool closable;
  @override
  State<PolicyGateScreen> createState() => _PolicyGateScreenState();
}

class _PolicyGateScreenState extends State<PolicyGateScreen> with SingleTickerProviderStateMixin {
  final _shown = DateTime.now().toUtc().toIso8601String();
  final _code = TextEditingController(), _focus = FocusNode();
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  StreamSubscription<String>? _sms;
  Timer? _tick;
  int step = 1, wait = 0;
  bool busy = false, mail = false, _clearing = false;
  String err = '', to = '', via = 'sms';
  CodeState cs = CodeState.idle;
  Map<String, dynamic> done = const {};

  late final List<Map> rows = [for (final x in (widget.gate['rows'] as List? ?? const []).whereType<Map>()) x];
  late final List<PolicyPages> docs = [
    for (final r in rows)
      PolicyPages(widget.ask, r)
        ..addListener(() {
          if (mounted && step == 1) setState(() {});
        })
  ];
  List<int> get _ids => [for (final r in rows) (r['version_id'] as num).toInt()];

  @override
  void initState() {
    super.initState();
    _code.addListener(_typed);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_read()));
  }

  /// The policies' pages – one policy after another.
  Future<void> _read() async {
    for (final d in docs) {
      if (!mounted) return;
      await _readOne(d);
    }
  }

  Future<void> _readOne(PolicyPages d) => d.load(SessionScope.read(context).api, (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round().clamp(600, 1400));

  @override
  void dispose() {
    _tick?.cancel();
    _sms?.cancel();
    if (_sms != null) unawaited(SmsCode.i.stop());
    _code.dispose();
    _focus.dispose();
    _shake.dispose();
    for (final d in docs) {
      d.dispose();
    }
    super.dispose();
  }

  void _count(int s) {
    _tick?.cancel();
    setState(() => wait = s);
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || wait <= 1) t.cancel();
      if (mounted) setState(() => wait = wait > 0 ? wait - 1 : 0);
    });
  }

  /// "Accept – get OTP" / "Send again": the code goes to HIS own number (the Portal's) – the phone never says which.
  Future<void> _send(String how) async {
    if (busy) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({'action': 'myPolicyOtp', 'versions': _ids, 'via': how, 'app': await SmsCode.i.hash()});
      if (!mounted) return;
      if (r['later'] == true) toast(context, _t('No OTP could be sent now – the app is open today; the policy is asked again tomorrow.', 'आत्ता OTP पाठवता आला नाही – आज app चालू आहे; policy उद्या पुन्हा विचारली जाईल.'));
      if (r['later'] == true || r['already'] == true) {
        widget.onDone();
        return;
      }
      _code.clear();
      setState(() {
        step = 2;
        via = '${r['via'] ?? how}';
        to = '${r['to'] ?? ''}';
        mail = via == 'sms' && r['mail'] == true;
        cs = CodeState.idle;
      });
      _count((r['wait'] as num?)?.toInt() ?? 60);
      if (via == 'sms') {
        _sms ??= SmsCode.i.codes.listen((c) {
          if (mounted && step == 2 && !busy && !_clearing && cs != CodeState.checking) _code.value = TextEditingValue(text: c, selection: const TextSelection.collapsed(offset: 6));
        });
        unawaited(SmsCode.i.listen(byHash: r['auto'] == 'hash'));
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && step == 2) _focus.requestFocus();
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'sendfailed' && how == 'sms' && e.data['mail'] == true) {
        setState(() => busy = false);
        return _send('mail'); // the SMS did not go: the code comes by e-mail
      }
      final w = (e.data['wait'] as num?)?.toInt() ?? 0;
      if (e.code == 'wait' && step == 1) {
        // a code went a moment ago (the app was closed meanwhile): it still counts
        setState(() {
          step = 2;
          to = '';
        });
        _count(w);
      } else {
        setState(() => err = _said(e));
        if (w > 0 && step == 2) _count(w);
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _typed() {
    if (!mounted) return;
    if (cs == CodeState.bad && _code.text.isNotEmpty && !_clearing) {
      setState(() {
        cs = CodeState.idle;
        err = '';
      });
    }
    if (_code.text.length == 6 && cs == CodeState.idle && !busy && step == 2 && !_clearing) unawaited(_sign());
  }

  /// The sixth digit: accepted by itself.
  Future<void> _sign() async {
    setState(() {
      busy = true;
      err = '';
      cs = CodeState.checking;
    });
    var model = '';
    try {
      model = '${(await AttendKit.kit.info())['model'] ?? ''}';
    } catch (_) {/* the acceptance does not wait for the phone's name */}
    try {
      final r = await widget.ask({'action': 'myPolicySign', 'versions': _ids, 'code': _code.text, 'device': {'model': model}, 'shown_at': _shown, 'via': 'app', 'lang': Lang.i.code.isEmpty ? 'en' : Lang.i.code});
      if (!mounted) return;
      _tick?.cancel();
      FocusScope.of(context).unfocus();
      unawaited(HapticFeedback.mediumImpact());
      setState(() {
        cs = CodeState.ok;
        done = r;
        step = 3;
      });
    } catch (e) {
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      setState(() {
        err = e is ApiError ? _said(e) : errText(e);
        cs = CodeState.bad;
        _clearing = true;
      });
      if (!MediaQuery.of(context).disableAnimations) unawaited(_shake.forward(from: 0));
      await Future<void>.delayed(const Duration(milliseconds: 420));
      if (!mounted) return;
      _code.clear();
      setState(() => _clearing = false);
      _focus.requestFocus();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// 1 Policy ─ 2 OTP ─ 3 Done
  Widget _steps() {
    const names = [('Policy', 'Policy'), ('OTP', 'OTP'), ('Done', 'झाले')];
    final grey = sk.dark ? sk.blank : const Color(0xFFDCE2EE);
    Widget bar(int i, bool there) => Expanded(child: Container(height: 3, color: !there ? Colors.transparent : i < step ? _green : grey));
    return Padding(
      key: Key('pol-step-$step'),
      padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Row(children: [
          for (final (i, n) in names.indexed)
            Expanded(
              child: Column(children: [
                Row(children: [
                  bar(i, i > 0),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: i + 1 < step || step == 3 ? _green : i + 1 == step ? sk.accent : grey),
                    child: i + 1 < step || step == 3 ? const Icon(Icons.check_rounded, size: 19, color: Colors.white) : m.Text('${i + 1}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: i + 1 == step ? sk.onAccent : sk.muted)),
                  ),
                  bar(i + 1, i < 2),
                ]),
                const SizedBox(height: DS.s1),
                Text(n.$1, mr: n.$2, maxLines: 1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: i + 1 < step || step == 3 ? _ok : i + 1 == step ? sk.ink : sk.muted)),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _foot(List<Widget> kids) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(DS.s5, DS.s3, DS.s5, DS.s4),
        decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.line))),
        child: SafeArea(top: false, child: Center(heightFactor: 1, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: Column(mainAxisSize: MainAxisSize.min, children: kids)))),
      );

  /// 1 – the policies' own pages; one sentence, one button.
  List<Widget> _policy() {
    final n = rows.length;
    return [
      Expanded(
        child: Scrollbar(
          child: ListView(key: const Key('pol-read-list'), padding: EdgeInsets.zero, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s3),
child: _bold('*Read below* and press *Accept*. The app opens after that.', '*खाली वाचा* आणि *Accept* दाबा. त्यानंतर app उघडेल.', TextStyle(fontSize: 15.5, height: 1.4, color: sk.ink)),
            ),
            for (final (i, r) in rows.indexed) ...[
              if ('${r['changed'] ?? ''}'.isNotEmpty)
                Container(
                  key: Key('pol-changed-${r['version_id']}'),
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s3),
                  padding: const EdgeInsets.all(DS.s3),
                  decoration: BoxDecoration(color: sk.tint(_amber, _amberSoft).$2, borderRadius: BorderRadius.circular(DS.rCard)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text(_t('${r['title']} has changed', '${r['title']} बदलली आहे'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.tint(_amber, _amberSoft).$1)),
                    const SizedBox(height: 2),
                    m.Text('${r['changed']}', style: TextStyle(fontSize: 14.5, height: 1.4, color: sk.ink)),
                  ]),
                ),
              Container(
                color: const Color(0xFF0F1F3D),
                padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s3),
                child: Row(children: [
                  Expanded(child: m.Text(r['again'] == true || (r['version'] as num? ?? 1) > 1 ? '${r['title']} – Version ${r['version']}' : '${r['title']}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white))),
                  const SizedBox(width: DS.s2),
                  m.Text(_t('${i + 1} of $n', '$n पैकी ${i + 1}'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFFC9D2E3))),
                ]),
              ),
              ...docs[i].rows(context, again: () => unawaited(_readOne(docs[i]))),
              if (i < n - 1) const SizedBox(height: DS.s4),
            ],
            const SizedBox(height: DS.s5),
          ]),
        ),
      ),
      _foot([
        Text(
          n == 1 ? 'I have read this policy and I accept it.' : n == 2 ? 'I have read both policies and I accept them.' : 'I have read all $n policies and I accept them.',
          mr: n == 1 ? 'मी ही policy वाचली आहे आणि मला ती मान्य आहे.' : n == 2 ? 'मी दोन्ही policies वाचल्या आहेत आणि मला त्या मान्य आहेत.' : 'मी सगळ्या $n policies वाचल्या आहेत आणि मला त्या मान्य आहेत.',
          key: const Key('pol-words'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, height: 1.35, color: sk.ink),
        ),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: InfoLine(err, bad: true, help: false, key: const Key('pol-err'))),
        const SizedBox(height: DS.s3),
        _pill('Accept – get OTP', 'Accept करा – OTP मिळवा', key: const Key('pol-otp'), busy: busy, onTap: () => _send('sms')),
      ]),
    ];
  }

  /// 2 – the OTP: filled by itself from the SMS, or typed; accepted by itself.
  List<Widget> _otp() => [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(DS.s5, DS.s2, DS.s5, DS.s5),
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(children: [
              AnimatedBuilder(
                animation: _shake,
                builder: (_, c) => Transform.translate(offset: Offset(_shake.isAnimating ? 9 * (1 - _shake.value) * (((_shake.value * 8).floor() % 2 == 0) ? 1 : -1) : 0, 0), child: c),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(DS.s4, DS.s6, DS.s4, DS.s6),
                  decoration: sk.box(),
                  child: Column(children: [
                    Text('Enter the OTP', mr: 'OTP टाका', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: sk.ink)),
                    const SizedBox(height: DS.s1),
                    m.Text(
                        to.isEmpty
                            ? _t('Sent to you a moment ago', 'थोड्या वेळापूर्वी पाठवला आहे')
                            : via == 'mail'
                                ? _t('Sent to your e-mail $to', 'तुमच्या e-mail वर पाठवला $to')
                                : _t('Sent to your mobile $to', 'तुमच्या mobile वर पाठवला $to'),
                        key: const Key('pol-to'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: sk.muted)),
                    const SizedBox(height: DS.s5),
                    CodeBoxes(controller: _code, focusNode: _focus, state: cs, fieldKey: const Key('pol-code'), look: CodeLook(card: sk.card, line: sk.line, ink: sk.ink, focus: sk.accent, bad: sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFB4001A), badSoft: sk.dark ? const Color(0x33FF8A80) : const Color(0xFFFDE8EA))),
                    const SizedBox(height: DS.s5),
                    if (err.isNotEmpty)
                      InfoLine(err, bad: true, help: false, key: const Key('pol-otp-err'))
                    else
                      Text(rows.length == 1 ? 'The policy is accepted as soon as the OTP is filled.' : 'The policies are accepted as soon as the OTP is filled.',
                          mr: rows.length == 1 ? 'OTP भरला की policy लगेच accept होईल.' : 'OTP भरला की policies लगेच accept होतील.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.35, fontWeight: FontWeight.w600, color: sk.ink)),
                  ]),
                ),
              ),
              const SizedBox(height: DS.s3),
              if (wait > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: DS.s3),
                  child: m.Text(_t('OTP not received? Send again in ${wait ~/ 60}:${'${wait % 60}'.padLeft(2, '0')}', 'OTP आला नाही? ${wait ~/ 60}:${'${wait % 60}'.padLeft(2, '0')} मध्ये पुन्हा पाठवा'), key: const Key('pol-wait'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, color: sk.muted)),
                )
              else
                Wrap(alignment: WrapAlignment.center, spacing: DS.s3, children: [
                  TextButton(key: const Key('pol-resend'), onPressed: busy ? null : () => _send(via), child: Text('Send the OTP again', mr: 'OTP पुन्हा पाठवा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.link))),
                  if (mail) TextButton(key: const Key('pol-mail'), onPressed: busy ? null : () => _send('mail'), child: Text('Get it by e-mail', mr: 'E-mail ने मिळवा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.link))),
                ]),
            ]),
            )),
          ),
        ),
      ];

  /// 3 – the stamp.
  List<Widget> _done() {
    final got = [for (final x in (done['rows'] as List? ?? const []).whereType<Map>()) x];
    return [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DS.s5, DS.s4, DS.s5, DS.s5),
          child: Center(
              child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(children: [
            Container(width: 66, height: 66, decoration: const BoxDecoration(color: _green, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 42, color: Colors.white)),
            const SizedBox(height: DS.s4),
            Text(got.length == 1 ? 'Policy accepted' : 'Policies accepted', mr: got.length == 1 ? 'Policy accept झाली' : 'Policies accept झाल्या', key: const Key('pol-done'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(height: DS.s5),
            if (done['stamp'] is Map) policyStamp(done['stamp'] as Map, rows: got),
            const SizedBox(height: DS.s4),
            Text('To see them again: Menu › Company policies', mr: 'पुन्हा बघायला: Menu › Company policies', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: sk.muted)),
          ]),
          )),
        ),
      ),
      _foot([_pill(widget.closable ? 'Done' : 'Open the app', widget.closable ? 'झाले' : 'App उघडा', key: const Key('pol-open'), onTap: widget.onDone)]),
    ];
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: widget.closable && step != 3,
        onPopInvokedWithResult: (gone, _) {
          if (!gone && widget.closable && step == 3) widget.onDone();
        },
        child: Scaffold(
          key: const Key('pol-gate'),
          backgroundColor: sk.classic || !sk.dark ? const Color(0xFFF2F4FB) : sk.bg,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(DS.s5, DS.s3, DS.s2, DS.s3),
                child: Row(children: [
                  Expanded(child: Text('Company policies', mr: 'कंपनीच्या policies', style: TextStyle(fontFamily: 'Montserrat', fontSize: 21, fontWeight: FontWeight.w800, color: sk.ink))),
                  if (widget.closable && step != 3) IconButton(key: const Key('pol-close'), tooltip: MaterialLocalizations.of(context).closeButtonTooltip, onPressed: () => Navigator.of(context).maybePop(), icon: Icon(Icons.close_rounded, color: sk.ink)),
                ]),
              ),
              _steps(),
              ...(step == 1 ? _policy() : step == 2 ? _otp() : _done()),
            ]),
          ),
        ),
      );
}

/// Asked again when an IN / OUT is refused for a policy (403 'policy'), or from the list: the same three steps over the page. → true: accepted.
Future<bool> openPolicyGate(BuildContext context, PolAsk ask, {Map? gate}) async {
  var g = gate;
  if (g == null) {
    try {
      final r = await ask({'action': 'myGate'});
      if (r['policy'] is Map) g = r['policy'] as Map;
    } catch (_) {/* said by the page he is on */}
  }
  if (g == null || !context.mounted) return false;
  final nav = Navigator.of(context);
  return await nav.push<bool>(MaterialPageRoute<bool>(fullscreenDialog: true, builder: (c) => PolicyGateScreen(ask: ask, gate: g!, closable: true, onDone: () => Navigator.of(c).pop(true)))) == true;
}

/// COMPANY POLICIES (3.133.0, rcl-hr step 15; 3.252.0 step 40): the ones for him – accepted with an OTP (or, of words only, with a tick).
class CompanyPoliciesScreen extends StatefulWidget {
  const CompanyPoliciesScreen({super.key, required this.ask});
  final PolAsk ask;
  @override
  State<CompanyPoliciesScreen> createState() => _CompanyPoliciesScreenState();
}

class _CompanyPoliciesScreenState extends State<CompanyPoliciesScreen> {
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
      final j = await widget.ask({'action': 'myPolicies'});
      if (!mounted) return;
      setState(() {
        rows = (j['rows'] as List? ?? const []).whereType<Map>().toList();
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

  Future<void> _open(Map r) async {
    // one that waits for his OTP: the three steps at once (every one that waits, together)
    if (r['otp'] == true && r['accepted_at'] == null) {
      final w = [for (final x in rows) if (x['otp'] == true && x['accepted_at'] == null) x];
      if (await openPolicyGate(context, widget.ask, gate: {'rows': w})) await _load();
      return;
    }
    final done = await Navigator.of(context).push<bool>(hrRoute<bool>(PolicyReadScreen(ask: widget.ask, policy: r)));
    if (done == true) await _load();
  }

  Widget _card(Map r) {
    final yes = r['accepted_at'] != null, stamp = r['stamp'] is Map ? r['stamp'] as Map : const {}, must = r['mandatory'] == true, blue = sk.tint(const Color(0xFF2B4BA8), const Color(0xFFE7ECFB));
    final at = '${stamp['when'] ?? ''}'.isNotEmpty ? '${stamp['when']}'.replaceFirst(RegExp(r':\d\d (AM|PM)$'), ' ') + ('${stamp['when']}'.endsWith('PM') ? 'PM' : 'AM') : yes ? _dmy('${r['accepted_at']}') : '';
    final chip = yes ? (_ok, _okSoft) : must ? sk.tint(const Color(0xFFB4001A), const Color(0xFFFDE8EA)) : sk.tint(const Color(0xFF52607A), const Color(0xFFEEF1F6));
    return GestureDetector(
      key: Key('pol-${r['policy']}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _open(r),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: DS.s3),
        padding: const EdgeInsets.all(DS.s4),
        decoration: sk.box(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: blue.$2, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.description_outlined, size: 23, color: blue.$1)),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                m.Text('${r['title']}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: sk.ink)),
                m.Text(_t('Version ${r['version']} • in force from ${_dmy(r['effective_from'])}', 'Version ${r['version']} • ${_dmy(r['effective_from'])} पासून लागू'), style: TextStyle(fontSize: 13, color: sk.muted)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: sk.blankInk),
          ]),
          const SizedBox(height: DS.s3),
          Container(
            key: Key('pol-state-${r['policy']}'),
            padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: 6),
            decoration: BoxDecoration(color: chip.$2, borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (yes) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(Icons.check_rounded, size: 16, color: chip.$1)),
              Flexible(child: m.Text(yes ? _t('Accepted $at', 'Accept केली $at') : must ? _t('Read and accept', 'वाचा आणि accept करा') : _t('To read', 'वाचण्यासाठी'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: chip.$1))),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: hrHead(context, sky: _sky, title: 'Company policies', mr: 'कंपनीच्या policies', height: 64),
        body: loading
            ? const SkeletonList(tiles: 0, rows: 3)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(key: const Key('pol-page'), padding: EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
                  if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('pol-err')),
                  if (err.isEmpty && rows.isEmpty) InfoLine(_t('No company policy for you yet.', 'तुमच्यासाठी अजून company policy नाही.'), key: const Key('pol-none')),
                  for (final r in rows) _card(r),
                  // (3.261.0 – "ekach gost 2 thikani nasu nko") the rules of leave and attendance stand with the policies – one place for every rule (it was a row of the menu)
                  const SizedBox(height: DS.s2),
                  SetCard(children: [SetRow('me-attpolicy', Icons.rule_rounded, SetC.orange, 'Leave & attendance policy', 'रजा व हजेरी नियम', onTap: () => Navigator.of(context).push(hrRoute<void>(AttPolicyScreen(ask: widget.ask))))]),
                ]),
              ),
      );
}

const _sky = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF184833), Color(0xFF277E55), Color(0xFF59B585)], stops: <double>[0, .7, 1]);

/// One policy: the stamp of his acceptance, its version, its PDF, his accepted copy, all versions. Of words only: the words and the tick.
class PolicyReadScreen extends StatefulWidget {
  const PolicyReadScreen({super.key, required this.ask, required this.policy});
  final PolAsk ask;
  final Map policy;
  @override
  State<PolicyReadScreen> createState() => _PolicyReadScreenState();
}

class _PolicyReadScreenState extends State<PolicyReadScreen> {
  bool read = false, busy = false, copying = false;
  String err = '';

  Future<void> _accept() async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      var model = '';
      try {
        model = '${(await AttendKit.kit.info())['model'] ?? ''}';
      } catch (_) {/* the acceptance does not wait for the phone's name */}
      await widget.ask({'action': 'myPolicyAccept', 'version': widget.policy['version_id'], 'read': read, 'via': 'app', 'device': {'model': model}});
      if (!mounted) return;
      donePop(context, _t('Accepted', 'स्वीकारली'));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// His accepted copy: the policy's PDF with the record of his acceptance (made by the server).
  Future<void> _copy(Object? version) async {
    if (copying) return;
    final api = SessionScope.read(context).api;
    setState(() {
      copying = true;
      err = '';
    });
    try {
      final j = await widget.ask({'action': 'myPolicyCopy', 'version': version});
      await attendPdfOut(await api.fileBytes('${j['url']}'), '${j['name'] ?? 'Policy.pdf'}'); // the phone's Downloads
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => copying = false);
    }
  }

  Widget _kv(String en, String mr, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: DS.s3),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [SizedBox(width: 120, child: Text(en, mr: mr, style: TextStyle(fontSize: 14.5, color: sk.muted))), Expanded(child: m.Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)))]),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.policy, accepted = p['accepted_at'] != null, body = '${p['body'] ?? ''}', stamp = p['stamp'] is Map ? p['stamp'] as Map : null, pages = (p['pages'] as num?)?.toInt() ?? 0;
    final vs = [for (final x in (p['versions'] as List? ?? const []).whereType<Map>()) x];
    return Scaffold(
      appBar: hrHead(context, sky: _sky, title: '${p['title']}', mr: '${p['title']}', height: 64),
      body: ListView(key: const Key('pol-read'), padding: EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        if (stamp != null) ...[policyStamp(stamp), const SizedBox(height: DS.s3)],
        hrCard(padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s1), [
          _kv('Version', 'Version', '${p['version']}'),
          _kv('In force from', 'कधीपासून लागू', _dmy(p['effective_from']), last: pages == 0),
          if (pages > 0) _kv('Pages', 'पाने', '$pages', last: true),
        ]),
        if (body.isNotEmpty) ...[const SizedBox(height: DS.s3), hrCard([SelectableText(body, key: const Key('pol-body'), style: TextStyle(fontSize: 15, height: 1.55, color: sk.ink))])],
        const SizedBox(height: DS.s4),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: InfoLine(err, bad: true, help: false, key: const Key('pol-read-err'))),
        if (p['has_file'] == true) _pill('Read the policy', 'Policy वाचा', key: const Key('pol-pdf'), icon: Icons.description_outlined, onTap: () => readPolicy(context, widget.ask, p)),
        if (stamp != null) ...[const SizedBox(height: DS.s3), _pill('Download my accepted copy', 'माझी accept केलेली PDF download करा', key: const Key('pol-copy'), icon: Icons.download_rounded, light: true, busy: copying, onTap: () => _copy(p['version_id']))],
        if (accepted && stamp == null) InfoLine(_t('You accepted this version on ${_dmy('${p['accepted_at']}')}.', 'तुम्ही ही version ${_dmy('${p['accepted_at']}')} ला स्वीकारली.'), key: const Key('pol-accepted')),
        if (!accepted && p['otp'] != true) ...[
          CheckboxListTile(
            key: const Key('pol-tick'),
            value: read,
            onChanged: busy ? null : (v) => setState(() => read = v == true),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text('I have read this policy and I accept it.', mr: 'मी ही policy वाचली आहे आणि मला ती मान्य आहे.'),
          ),
          const SizedBox(height: DS.s2),
          hrButton('Accept', 'स्वीकारा', key: const Key('pol-accept'), onTap: read && !busy ? _accept : null, busy: busy),
        ],
        if (vs.isNotEmpty) ...[
          const SizedBox(height: DS.s5),
          Text('All versions', mr: 'सगळे versions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: sk.ink)),
          const SizedBox(height: DS.s2),
          hrCard(padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s1), [
            for (final (i, v) in vs.indexed)
              InkWell(
                key: Key('pol-v-${v['version']}'),
                onTap: v['copy'] == true && v['version_id'] != p['version_id'] ? () => _copy(v['version_id']) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: DS.s3),
                  decoration: BoxDecoration(border: i == vs.length - 1 ? null : Border(bottom: BorderSide(color: sk.hair))),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        m.Text('Version ${v['version']}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
                        m.Text('${v['accepted'] ?? ''}'.isEmpty ? _t('From ${_dmy(v['effective_from'])}', '${_dmy(v['effective_from'])} पासून') : _t('Accepted ${'${v['accepted']}'.split(',').first}', 'Accept केली ${'${v['accepted']}'.split(',').first}'), style: TextStyle(fontSize: 13.5, color: sk.muted)),
                      ]),
                    ),
                    if (i == 0) stateChip('In force', 'a') else if (v['copy'] == true) Icon(Icons.download_rounded, size: 20, color: sk.ink),
                  ]),
                ),
              ),
          ]),
        ],
      ]),
    );
  }
}
