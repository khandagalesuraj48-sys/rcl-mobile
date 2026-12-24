/* MY DOCUMENTS – VERIFIED BY LION (3.198.0 – his briefs "HR APP – NEW UI IMPROVEMENTS" and "ADDITIONAL REQUIREMENTS …" of 06-12-2026;
 * his pictures 07–15 approved: "sagle ok perfect aahe"; his rule: "attached ha word use nko krus verified asa word use kr ani employee jewa
 * document upload krto n jr lion read kru shakla nahi tr tyach timing la errror de … ok asel tr verified as mhanel ani document save hoil ok
 * pending or unverified document list warti asel ani verify cha option verify mhanje upload krel verify zal ki khalche list madhe yeil").
 *   The page    – how many are verified; TO VERIFY on top (Not uploaded · Upload again with Lion's reason · Not verified – uploaded
 *                 before), each with "Verify"; VERIFIED below (the date once, how many files, View, ⋯); what he can also add.
 *   Verify      – = upload: the camera / a photo / a PDF → Lion reads it FIRST (rcl-hr `myDocVerify`): right → saved and Verified at
 *                 once ("Verify next"); not readable / another paper → NOTHING is saved and the reason is said at once (three languages),
 *                 with what to do; Lion not switched on → saved, "Not verified".
 *   Not available – (3.231.0, his words of 17-12-2026) a paper he does not have: "Not available" with his reason (rcl-hr `myDocNa`;
 *                 never Aadhaar, the bank paper, his photo – the server's `allow_na`; 3.234.0: also under "You can also add"); it counts as done and stands under Verified with
 *                 his words and Undo; the HR office's own "Not applicable" as before.
 *   A paper     – its files, each with when it was added; View, Replace (verified by Lion first; the old one stays in his record), Add
 *                 file, its number and dates, Delete.
 *   The viewer  – inside the app, full screen: a photo with pinch / double-tap / − + zoom, swipe to the next file, the thumbnails; a PDF's
 *                 pages drawn by the phone itself (core/pdf_pages.dart); loading and "could not be opened"; Download only of his own
 *                 paper. A file is reached only by its link of 5 minutes (rcl-hr `myDocLink`) – never a public address.
 * Always the employee of the sign-in (the server's rule). */
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:path_provider/path_provider.dart';

import '../core/api.dart' show ApiError;
import '../core/ds.dart';
import '../core/hr_cache.dart';
import '../core/lost_photo.dart';
import '../core/pdf_pages.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart';
import '../ui/net_chip.dart' show SavedLine, afterAnswer;
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import '../ui/skeleton.dart';
import '../web/files.dart' show handOver;
import 'attach_box.dart' show pickAttFiles;
import 'attend_reqs.dart' show HrAsk;
import 'consent_gate.dart' show lionMay, lionNoWords;
import 'hr_me.dart' show docReady;
import 'lion_check.dart' show LionCard, lionWord;

String _t(String en, String mr) => Lang.i.pair(en, mr);
const _green = Color(0xFF0F7A45), _greenSoft = Color(0xFFE3F7EC), _red = Color(0xFFC22A1B), _redSoft = Color(0xFFFFE6E3), _amber = Color(0xFF8A5A00), _amberSoft = Color(0xFFFFF3D1);
const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "12 Nov" (or "12 Nov 2026, 11:08 AM" with [time]) of a moment the server gave – in India's time.
String docWhen(Object? at, {bool time = false, bool year = false}) {
  final d = DateTime.tryParse('${at ?? ''}');
  if (d == null) return '';
  final i = d.toUtc().add(const Duration(hours: 5, minutes: 30)), h = i.hour % 12 == 0 ? 12 : i.hour % 12;
  final day = '${i.day} ${_mon[i.month - 1]}${year || time ? ' ${i.year}' : ''}';
  return time ? '$day, $h:${i.minute.toString().padLeft(2, '0')} ${i.hour < 12 ? 'AM' : 'PM'}' : day;
}

IconData docSign(String key) {
  final k = key.toLowerCase();
  if (k.contains('photo')) return Icons.photo_camera_outlined;
  if (k.contains('aadhaar')) return Icons.badge_outlined;
  if (k.contains('pan')) return Icons.credit_card_rounded;
  if (k.contains('bank') || k.contains('cheque')) return Icons.account_balance_outlined;
  if (k.contains('edu')) return Icons.school_outlined;
  if (k.contains('licen')) return Icons.directions_car_outlined;
  if (k.contains('salary')) return Icons.payments_outlined;
  if (k.contains('exp')) return Icons.work_outline_rounded;
  if (k.contains('insur')) return Icons.favorite_border_rounded;
  if (k == 'other') return Icons.folder_outlined;
  return Icons.description_outlined;
}

List<Map> _kinds(Map? d) => [for (final k in (d?['kinds'] as List? ?? const []).whereType<Map>()) k];
List<Map> _files(Map k) => [for (final f in (k['files'] as List? ?? const []).whereType<Map>()) f];
bool _done(Map k) => k['state'] == 'verified' || k['state'] == 'na';
// (3.231.0) a "Not available" HE said (the HR office's own is "Not applicable")
bool _naMine(Map k) => k['state'] == 'na' && k['na_self'] == true;
// what the page shows: what is needed of him, what he has, what the HR office marked "not applicable"
bool _shown(Map k) => k['needed'] == true || _files(k).isNotEmpty || k['state'] == 'na';

/// The papers still to verify, in the page's order – the first is "Verify next".
List<Map> docsToVerify(Map? d) => [for (final k in _kinds(d)) if (_shown(k) && !_done(k)) k];

class MyDocsScreen extends StatefulWidget {
  const MyDocsScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MyDocsScreen> createState() => _MyDocsScreenState();
}

class _MyDocsScreenState extends State<MyDocsScreen> {
  Map<String, dynamic>? data, _lion;
  String err = '', _src = '', _busy = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load().then((_) => _lost());
  }

  Future<void> _load() async {
    if (data == null) {
      final k = await HrCache.read('myDocState');
      if (mounted && k != null && data == null) {
        setState(() {
          data = k;
          loading = false;
          _src = 'saved';
        });
      }
    }
    try {
      final j = await widget.ask({'action': 'myDocState'});
      HrCache.put('myDocState', j);
      if (!mounted) return;
      setState(() {
        data = j;
        loading = false;
        err = '';
        _src = afterAnswer(_src);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        final net = e is ApiError && e.code == 'net' && data != null;
        err = net ? '' : errText(e);
        if (net) _src = 'stale';
      });
      return;
    }
    // (rcl-hr step 31) his IN / OUT held for his papers: the words stay on top until they are right
    try {
      final r = await widget.ask({'action': 'myDocCheck'});
      if (mounted) setState(() => _lion = r['ready'] == true && r['checked'] == true && r['held'] == true && r['words'] is Map ? r : null);
    } catch (_) {/* a server of before / no network */}
  }

  /// (3.168.0) the phone closed the app while its camera was open for a paper: the photo it kept is verified now
  Future<void> _lost() async {
    final g = await LostPhoto.take('hrdoc:');
    if (g == null || !mounted) return;
    final parts = g.what.split(':'), key = parts.length > 1 ? parts[1] : '', replaces = parts.length > 2 ? parts.sublist(2).join(':') : '';
    final kind = _kinds(data).where((k) => '${k['key']}' == key).firstOrNull;
    if (kind == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Your photo is here', mr: 'तुमचा photo आहे', style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: sk.ink)),
        content: Text('The phone closed the app while the camera was open. The photo you took for ${tr('${kind['name']}')} was kept – verify it now?',
            mr: 'Camera उघडा असताना phone ने app बंद केले. ${tr('${kind['name']}')} साठी काढलेला photo ठेवला आहे – आत्ता verify करायचा का?', style: TextStyle(fontSize: 14, height: 1.4, color: sk.muted)),
        actions: [
          TextButton(key: const Key('lost-no'), onPressed: () => Navigator.pop(c, false), child: const Text('No', mr: 'नको')),
          FilledButton(key: const Key('lost-yes'), onPressed: () => Navigator.pop(c, true), child: const Text('Verify', mr: 'Verify करा')),
        ],
      ),
    );
    if (yes == true && mounted) await _verify(kind, replaces: replaces, first: (name: g.name, bytes: g.bytes));
  }

  /// VERIFY = UPLOAD: where the file comes from, Lion's answer, and on from there (again / the next paper) until he is done.
  Future<void> _verify(Map kind, {String replaces = '', ({String name, Uint8List bytes})? first}) async {
    var k = kind, how = first == null ? await askFileSource(context, tr('${kind['name']}')) : 'kept';
    while (how != null && mounted) {
      ({String name, Uint8List bytes})? got = first;
      first = null;
      if (got == null) {
        if (how != 'pdf') await LostPhoto.expect('hrdoc:${k['key']}:$replaces');
        try {
          final list = await pickAttFiles(how, 1);
          if (list.isNotEmpty) got = list.first;
        } catch (e) {
          if (mounted) setState(() => err = errText(e));
        }
        await LostPhoto.done();
      }
      if (got == null || !mounted) return;
      final next = await showSheet<String>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: sk.card,
        builder: (_) => LionVerifySheet(ask: widget.ask, kind: k, name: got!.name, raw: got.bytes, replaces: replaces),
      );
      await _load();
      if (!mounted || next == null || next == 'done') return;
      if (next == 'next') {
        final left = docsToVerify(data);
        if (left.isEmpty) return;
        k = left.first;
        replaces = '';
        how = await askFileSource(context, tr('${k['name']}'));
      } else {
        how = next; // again – the camera, a photo or a PDF
      }
    }
  }

  /// (3.231.0 – his words of 17-12-2026: "employee la document upload krtana not available ch option de … ekhade kade nasel tr not available
  /// disel") a paper he does not have: "Not available" with his reason (rcl-hr `myDocNa`) – every paper but Aadhaar, the bank paper and his
  /// photo (the server says which: `allow_na`); it counts as done, the HR office sees it and may ask him to upload it.
  Future<void> _na(Map k) async {
    final ctrl = TextEditingController();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('You don\'t have this?', mr: 'हे तुमच्याकडे नाही?', style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: sk.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${tr('${k['name']}')} will be marked "Not available". HR will see this — you can upload it later.',
              mr: '${tr('${k['name']}')} "उपलब्ध नाही" असे लागेल. HR ला दिसेल — नंतर upload करता येईल.', style: TextStyle(fontSize: 14, height: 1.4, color: sk.muted)),
          const SizedBox(height: DS.s3),
          TextField(key: const Key('doc-na-reason'), controller: ctrl, maxLength: 120, decoration: InputDecoration(labelText: tr('Reason (short)'), border: const OutlineInputBorder(), counterText: '')),
        ]),
        actions: [
          TextButton(key: const Key('doc-na-back'), onPressed: () => Navigator.pop(c, false), child: Text('Back', mr: 'मागे')),
          FilledButton(key: const Key('doc-na-ok'), style: FilledButton.styleFrom(backgroundColor: sk.accent, foregroundColor: sk.onAccent), onPressed: () => Navigator.pop(c, true), child: Text('Mark not available', mr: 'उपलब्ध नाही')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    if (await _naSend({'action': 'myDocNa', 'kind': k['key'], 'na': true, 'reason': ctrl.text.trim()}, k) && mounted) donePop(context, _t('Marked "Not available"', '"उपलब्ध नाही" केले'));
  }

  /// his own "Not available" taken back: the paper is to verify again (Verify = upload)
  Future<void> _undoNa(Map k) => _naSend({'action': 'myDocNa', 'kind': k['key'], 'na': false}, k);

  Future<bool> _naSend(Map<String, dynamic> body, Map k) async {
    setState(() {
      _busy = '${k['key']}';
      err = '';
    });
    try {
      await widget.ask(body);
      await _load();
      return true;
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
      return false;
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Future<void> _openKind(Map k) async {
    await Navigator.of(context).push(hrRoute<void>(DocKindScreen(ask: widget.ask, kindKey: '${k['key']}', start: k)));
    if (mounted) _load();
  }

  Future<void> _view(Map k, {int at = 0}) => openDocFiles(context, widget.ask, k, at: at);

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w);
    final kinds = _kinds(data), shown = kinds.where(_shown).toList(), todo = shown.where((k) => !_done(k)).toList(), ok = shown.where(_done).toList(), also = kinds.where((k) => !_shown(k)).toList();
    final total = shown.length, there = ok.length;
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: _sky, title: 'My documents', mr: 'माझी कागदपत्रे', height: 64),
      body: Column(children: [
        SavedLine(kind: _src, at: HrCache.savedAt('myDocState')),
        Expanded(
          child: loading
              ? const SkeletonList(tiles: 0, rows: 5)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(key: const Key('docs-page'), padding: EdgeInsets.fromLTRB(pad, DS.s2, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('docs-err')),
                    if (_lion != null) LionCard(words: _lion!['words'] as Map, stop: _lion!['warned'] == true, key: const Key('docs-lion')),
                    if (data != null && total > 0) _sum(there, total, todo.length),
                    if (todo.isNotEmpty) ...[
                      _head('todo', const Color(0xFFDDAD40), 'To verify', 'Verify करायचे', todo.length),
                      _box([for (final (i, k) in todo.indexed) _todoRow(k, i == todo.length - 1)]),
                    ],
                    if (ok.isNotEmpty) ...[
                      _head('ok', sk.dark ? const Color(0xFF58D68D) : _green, ok.any(_naMine) ? 'Verified · Not available' : 'Verified', ok.any(_naMine) ? 'Verified · उपलब्ध नाही' : 'Verified', ok.length),
                      _box([for (final (i, k) in ok.indexed) _okRow(k, i == ok.length - 1)]),
                    ],
                    if (also.isNotEmpty) ...[
                      _head('also', sk.faint, 'You can also add', 'हेही जोडू शकता', also.length),
                      _box([for (final (i, k) in also.indexed) _alsoRow(k, i == also.length - 1)]),
                    ],
                  ]),
                ),
        ),
      ]),
    );
  }

  static const _sky = LinearGradient(colors: [Color(0xFF184833), Color(0xFF277E55)]);

  Widget _sum(int there, int total, int left) {
    final w = MediaQuery.sizeOf(context).width;
    return Container(
      key: const Key('docs-sum'),
      margin: const EdgeInsets.only(top: DS.s2),
      padding: EdgeInsets.all(DS.card(w) + 3),
      decoration: sk.box(radius: 24),
      child: Row(children: [
        SizedBox(
          width: 66,
          height: 66,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(width: 66, height: 66, child: CircularProgressIndicator(value: total == 0 ? 0 : there / total, strokeWidth: 7, strokeCap: StrokeCap.round, backgroundColor: sk.blank, color: sk.dark ? const Color(0xFF58D68D) : const Color(0xFF2BB673))),
            m.Text('$there/$total', key: const Key('docs-ring'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
          ]),
        ),
        const SizedBox(width: DS.s4),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(_t('$there of $total verified', '$total पैकी $there verified'), key: const Key('docs-sum-title'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(height: 2),
            m.Text(left == 0 ? _t('All your documents are verified', 'तुमची सर्व कागदपत्रे verified आहेत') : left == 1 ? _t('1 still to verify', 'अजून 1 verify करायचे') : _t('$left still to verify', 'अजून $left verify करायचे'),
                key: const Key('docs-sum-left'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: left == 0 ? (sk.dark ? const Color(0xFF58D68D) : _green) : (sk.dark ? const Color(0xFFD9BE7E) : const Color(0xFFA9741A)))),
          ]),
        ),
      ]),
    );
  }

  Widget _head(String key, Color dot, String en, String mr, int n) => Padding(
        padding: const EdgeInsets.fromLTRB(DS.s1, DS.s6, DS.s1, DS.s3),
        child: Row(children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: DS.s2 + 1),
          Text(en, mr: mr, style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(width: DS.s2),
          m.Text('$n', key: Key('docs-$key-n'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: sk.faint)),
        ]),
      );

  Widget _box(List<Widget> rows) => Container(padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2), decoration: sk.box(radius: 22), child: Column(mainAxisSize: MainAxisSize.min, children: rows));

  Widget _tile(Map k, Color c, Color soft) {
    final (Color fg, Color bg) = sk.tint(c, soft);
    return Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)), child: Icon(docSign('${k['key']}'), size: 21, color: fg));
  }

  Widget _chip(String key, String text, Color c, Color soft) {
    final (Color fg, Color bg) = sk.tint(c, soft);
    return Container(key: Key(key), margin: const EdgeInsets.only(top: DS.s1), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)), child: m.Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg)));
  }

  // a paper still to verify: what it is, where it stands, why – and "Verify"
  Widget _todoRow(Map k, bool last) {
    final st = '${k['state']}', reason = k['reason'] is Map ? lionWord(k['reason']) : '';
    final (String chip, Color c, Color soft) = switch (st) {
      'again' => (_t('Upload again', 'पुन्हा upload करा'), _red, _redSoft),
      'not_verified' => (_t('Not verified', 'Verified नाही'), _amber, _amberSoft),
      _ => (_t('Not uploaded', 'Upload केलेले नाही'), sk.muted, sk.blank),
    };
    final line = st == 'again' ? (reason.isEmpty ? '' : 'Lion: $reason') : st == 'not_verified' ? (reason.isNotEmpty ? reason : _t('Uploaded before – verify it once', 'आधी upload केलेले – एकदा verify करा')) : '';
    return Container(
      key: Key('doc-${k['key']}'),
      padding: const EdgeInsets.symmetric(vertical: DS.s3 + 2),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
      child: Row(children: [
        _tile(k, const Color(0xFFA9741A), const Color(0xFFFFF3D1)),
        const SizedBox(width: DS.s3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(tr('${k['name']}'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink, height: 1.25)),
            _chip('doc-st-${k['key']}', chip, c, soft),
            if (line.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s1), child: m.Text(line, key: Key('doc-why-${k['key']}'), style: TextStyle(fontSize: 12.5, height: 1.3, color: st == 'again' ? (sk.dark ? const Color(0xFFFF7A70) : _red) : sk.muted))),
            // (3.231.0) he does not have it: "Not available" – only where the server allows it and no file of it stands
            if (k['allow_na'] == true && _files(k).every((f) => f['again'] == true)) _naButton(k),
          ]),
        ),
        const SizedBox(width: DS.s2),
        goldButton('doc-verify-${k['key']}', Icons.verified_rounded, _t('Verify', 'Verify'), () => _verify(k, replaces: st == 'again' && _files(k).isNotEmpty && _files(k).first['again'] == true ? '${_files(k).first['id']}' : '')),
      ]),
    );
  }

  // "Not available" under a paper to verify – a quiet pill in a finger's height
  Widget _naButton(Map k) {
    final off = _busy.isNotEmpty;
    return Semantics(
      button: true,
      label: _t('Not available', 'उपलब्ध नाही'),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('doc-na-${k['key']}'),
        behavior: HitTestBehavior.opaque,
        onTap: off ? null : () => _na(k),
        child: Container(
          constraints: const BoxConstraints(minHeight: DS.ctlTouch),
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s1 + 2),
            decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(99), border: Border.all(color: sk.line)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.remove_circle_outline_rounded, size: 15, color: off ? sk.faint : sk.muted),
              const SizedBox(width: DS.s1 + 2),
              m.Text(_t('Not available', 'उपलब्ध नाही'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: off ? sk.faint : sk.muted)),
            ]),
          ),
        ),
      ),
    );
  }

  // a verified paper: the date once, how many files; View and ⋯. (3.231.0) "Not available" – his own: his words and Undo; the HR office's:
  // "Not applicable" as before
  Widget _okRow(Map k, bool last) {
    final files = _files(k), na = k['state'] == 'na', mine = _naMine(k), note = '${k['na_note'] ?? ''}'.trim();
    final green = sk.dark ? const Color(0xFF58D68D) : _green;
    return GestureDetector(
      key: Key('doc-${k['key']}'),
      behavior: HitTestBehavior.opaque,
      onTap: na ? null : () => _openKind(k),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: DS.s3),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [
          na ? _tile(k, sk.muted, sk.blank) : _tile(k, _green, _greenSoft),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(tr('${k['name']}'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink, height: 1.25)),
              const SizedBox(height: 2),
              Row(children: [
                Icon(na ? Icons.remove_circle_outline_rounded : Icons.verified_rounded, size: 15, color: na ? sk.muted : green),
                const SizedBox(width: 4),
                Flexible(
                  child: m.Text.rich(
                    TextSpan(children: [
                      TextSpan(text: na ? (mine ? _t('Not available', 'उपलब्ध नाही') : _t('Not applicable', 'लागू नाही')) : _t('Verified', 'Verified'), style: TextStyle(fontWeight: FontWeight.w800, color: na ? sk.muted : green)),
                      if (!na && files.length > 1) TextSpan(text: ' · ${_t('${files.length} files', '${files.length} files')}'),
                      if (!na && '${k['at'] ?? ''}'.isNotEmpty) TextSpan(text: ' · ${docWhen(k['at'])}'),
                    ]),
                    key: Key('doc-ok-${k['key']}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: sk.muted),
                  ),
                ),
              ]),
              if (mine && note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: m.Text('“$note”', key: Key('doc-na-note-${k['key']}'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, height: 1.3, color: sk.muted)),
                ),
            ]),
          ),
          if (!na && files.isNotEmpty) ...[
            const SizedBox(width: DS.s2),
            _iconBtn('doc-view-${k['key']}', Icons.visibility_outlined, _t('View', 'पहा'), () => _view(k)),
            _iconBtn('doc-more-${k['key']}', Icons.more_vert_rounded, _t('More', 'अधिक'), () => _openKind(k), quiet: true),
          ],
          // (3.231.0) his own "Not available": Undo – the paper is to verify again
          if (mine) ...[
            const SizedBox(width: DS.s2),
            quietButton('doc-na-undo-${k['key']}', Icons.undo_rounded, _t('Undo', 'रद्द करा'), _busy.isNotEmpty ? null : () => _undoNa(k)),
          ],
        ]),
      ),
    );
  }

  // a paper not asked of him: "Add" (verified by Lion like every other). (3.234.0 – his words of 17-12-2026: "you can also add mdhe pn te ooptions
  // hawet not availble che") "Not available" here too – where the server allows it (`allow_na`); marked, it stands under Verified with Undo
  Widget _alsoRow(Map k, bool last) => Container(
        key: Key('doc-${k['key']}'),
        padding: const EdgeInsets.symmetric(vertical: DS.s3),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [
          _tile(k, sk.muted, sk.blank),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(tr('${k['name']}'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink, height: 1.25)),
              if (k['allow_na'] == true && _files(k).every((f) => f['again'] == true)) _naButton(k),
            ]),
          ),
          const SizedBox(width: DS.s2),
          quietButton('doc-add-${k['key']}', Icons.add_rounded, _t('Add', 'जोडा'), () => _verify(k)),
        ]),
      );

  Widget _iconBtn(String key, IconData icon, String tip, VoidCallback onTap, {bool quiet = false}) => Tooltip(
        message: tip,
        child: GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: quiet ? 32 : DS.ctlTouch,
            height: DS.ctlTouch,
            alignment: Alignment.center,
            decoration: quiet ? null : BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, size: 21, color: sk.muted),
          ),
        ),
      );
}

/// (3.198.0) a paper of his – Lion verifies it before it is saved (rcl-hr `myDocVerify`); an HR server of before (it does not know the
/// action): attached as before (`myDocAdd`)
Future<Map<String, dynamic>> verifyOrAdd(HrAsk ask, Map<String, dynamic> body) async {
  try {
    return await ask({...body, 'action': 'myDocVerify'});
  } on ApiError catch (e) {
    if (e.status == 400 && e.message.startsWith('Unknown action')) return ask({...body, 'action': 'myDocAdd'});
    rethrow;
  }
}

/// The gold button of the page ("Verify", "Take photo again").
Widget goldButton(String key, IconData icon, String text, VoidCallback? onTap) => GestureDetector(
      key: Key(key),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Bounce(
        to: .94,
        child: Container(
          height: DS.ctlTouch,
          padding: const EdgeInsets.symmetric(horizontal: DS.s4),
          decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x33B07C19), blurRadius: 12, offset: Offset(0, 5))]),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: Sk.goldInk),
            const SizedBox(width: 6),
            Flexible(child: m.Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 14, fontWeight: FontWeight.w800, color: Sk.goldInk))),
          ]),
        ),
      ),
    );

/// The quiet button ("Add", "Choose file").
Widget quietButton(String key, IconData icon, String text, VoidCallback? onTap) => GestureDetector(
      key: Key(key),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: DS.ctlTouch,
        padding: const EdgeInsets.symmetric(horizontal: DS.s4),
        decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: sk.cardLine ?? sk.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: sk.ink),
          const SizedBox(width: 6),
          Flexible(child: m.Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink))),
        ]),
      ),
    );

/// Where the file comes from: 'camera', 'gallery' or 'pdf' (null = closed).
Future<String?> askFileSource(BuildContext context, String title) => showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 2), child: Align(alignment: Alignment.centerLeft, child: m.Text(title, style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink)))),
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 6), child: Align(alignment: Alignment.centerLeft, child: Text('Lion verifies it before it is saved.', mr: 'Save होण्याआधी Lion ते verify करतो.', style: TextStyle(fontSize: 12.5, color: sk.muted)))),
          ListTile(key: const Key('doc-camera'), leading: const Icon(Icons.photo_camera_rounded), title: const Text('Take a photo', mr: 'Photo काढा'), onTap: () => Navigator.pop(c, 'camera')),
          ListTile(key: const Key('doc-gallery'), leading: const Icon(Icons.photo_library_rounded), title: const Text('Choose a photo', mr: 'Photo निवडा'), onTap: () => Navigator.pop(c, 'gallery')),
          ListTile(key: const Key('doc-pdf'), leading: const Icon(Icons.picture_as_pdf_rounded), title: const Text('Choose a PDF', mr: 'PDF निवडा'), onTap: () => Navigator.pop(c, 'pdf')),
          const SizedBox(height: 8),
        ]),
      ),
    );

/// LION VERIFIES IT (pictures 08–10): "Lion is verifying…" while the file goes up and Lion reads it; then Verified – saved (Done /
/// Verify next) or Not verified – not saved, with Lion's reason and what to do (Choose file / Take photo again). Pops 'done', 'next',
/// or where to take the file from again ('camera' / 'gallery' / 'pdf').
class LionVerifySheet extends StatefulWidget {
  const LionVerifySheet({super.key, required this.ask, required this.kind, required this.name, required this.raw, this.replaces = ''});
  final HrAsk ask;
  final Map kind;
  final String name, replaces;
  final Uint8List raw;
  @override
  State<LionVerifySheet> createState() => _LionVerifySheetState();
}

class _LionVerifySheetState extends State<LionVerifySheet> {
  String state = 'checking', words = '', why = '', next = ''; // checking · ok · saved (Lion off) · bad
  int left = -1;
  Uint8List? pic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final f = docReady(widget.name, widget.raw);
    if (f == null) {
      setState(() {
        state = 'bad';
        why = 'file';
        words = _t('This file could not be read – a photo or a PDF.', 'ही file वाचता आली नाही – photo किंवा PDF हवी.');
      });
      return;
    }
    if (f.$2 != 'application/pdf') setState(() => pic = f.$1);
    // (24-12-2026) an iPhone: Lion reads it only after his yes (asked once, the AI services named) – no: nothing leaves the phone
    if (!await lionMay(context)) {
      if (mounted) {
        setState(() {
          state = 'bad';
          why = 'file';
          words = lionNoWords();
        });
      }
      return;
    }
    if (!mounted) return;
    try {
      final u = await widget.ask({'action': 'myDocUploadUrl', 'kind': widget.kind['key'], 'type': f.$2, 'bytes': f.$1.length});
      if (!mounted) return;
      await SessionScope.read(context).api.hrFile('${u['url']}', f.$1, f.$2);
      final a = await verifyOrAdd(widget.ask, {'kind': widget.kind['key'], 'path': u['path'], 'bytes': f.$1.length, if (widget.replaces.isNotEmpty) 'replaces': widget.replaces});
      if (!mounted) return;
      final st = a['state'] is Map ? a['state'] as Map : null, todo = docsToVerify(st);
      if (st != null) HrCache.put('myDocState', st.cast<String, dynamic>());
      setState(() {
        state = a['verified'] == true ? 'ok' : 'saved';
        words = a['words'] is Map ? lionWord(a['words']) : '';
        left = a['left'] is num ? (a['left'] as num).toInt() : todo.length;
        next = todo.isEmpty ? '' : tr('${todo.first['name']}');
      });
    } catch (e) {
      if (!mounted) return;
      final lion = e is ApiError && e.code == 'lion' && e.data['lion'] is Map ? e.data['lion'] as Map : null;
      setState(() {
        state = 'bad';
        why = lion != null ? '${lion['why'] ?? ''}' : 'other';
        words = lion != null ? lionWord(lion) : errText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = tr('${widget.kind['name']}'), green = sk.dark ? const Color(0xFF58D68D) : _green, red = sk.dark ? const Color(0xFFFF7A70) : _red;
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w) + 4;
    Widget preview(Widget chip) => Container(
          height: 190,
          width: double.infinity,
          margin: const EdgeInsets.only(top: DS.s4),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(18), border: Border.all(color: sk.cardLine ?? sk.line)),
          child: Stack(children: [
            Positioned.fill(child: pic != null ? Image.memory(pic!, fit: BoxFit.cover, gaplessPlayback: true) : Center(child: Icon(Icons.picture_as_pdf_rounded, size: 54, color: sk.faint))),
            Positioned(left: DS.s3, top: DS.s3, child: chip),
          ]),
        );
    Widget chip(IconData i, String t, Color c, Color bg) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 15, color: c), const SizedBox(width: 5), m.Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c))]),
        );
    final List<Widget> body;
    switch (state) {
      case 'checking':
        body = [
          const SizedBox(height: DS.s2),
          Row(children: [
            Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: sk.tint(const Color(0xFFA9741A), _amberSoft).$2, borderRadius: BorderRadius.circular(14)), child: Icon(docSign('${widget.kind['key']}'), color: sk.tint(const Color(0xFFA9741A), _amberSoft).$1)),
            const SizedBox(width: DS.s3),
            Expanded(child: m.Text(name, style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: sk.ink))),
          ]),
          preview(chip(Icons.auto_awesome_rounded, _t('Lion is verifying…', 'Lion verify करत आहे…'), sk.link, sk.card)),
          const SizedBox(height: DS.s4),
          Row(key: const Key('lion-checking'), children: [
            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: sk.accent)),
            const SizedBox(width: DS.s3),
            Expanded(child: Text('Lion is reading what this paper is. Nothing is saved until it is verified.', mr: 'हा कागद कोणता आहे ते Lion वाचत आहे. Verify होईपर्यंत काहीही save होत नाही.', style: TextStyle(fontSize: 13.5, height: 1.35, color: sk.muted))),
          ]),
        ];
      case 'ok':
      case 'saved':
        final ok = state == 'ok';
        body = [
          Center(child: Container(width: 78, height: 78, alignment: Alignment.center, decoration: BoxDecoration(color: sk.tint(_green, _greenSoft).$2, shape: BoxShape.circle), child: Icon(ok ? Icons.verified_rounded : Icons.check_circle_outline_rounded, size: 42, color: ok ? green : sk.muted))),
          const SizedBox(height: DS.s3),
          Center(child: m.Text(ok ? _t('Verified', 'Verified') : _t('Saved', 'Save झाले'), key: const Key('lion-ok'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 24, fontWeight: FontWeight.w800, color: sk.ink))),
          const SizedBox(height: DS.s1),
          Center(child: m.Text(ok ? _t('$name is saved in your documents.', '$name तुमच्या कागदपत्रांत save झाले.') : words, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.35, color: sk.muted))),
          if (ok) preview(chip(Icons.verified_rounded, _t('Verified by Lion', 'Lion ने verify केले'), green, sk.tint(_green, _greenSoft).$2)),
          Container(
            margin: const EdgeInsets.only(top: DS.s4),
            padding: const EdgeInsets.all(DS.s3 + 2),
            decoration: BoxDecoration(color: sk.tint(_green, _greenSoft).$2, borderRadius: BorderRadius.circular(16)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.check_circle_outline_rounded, color: green, size: 22),
              const SizedBox(width: DS.s3),
              Expanded(
                child: m.Text(
                    !ok
                        ? _t('It stays in "To verify" until it is verified.', 'Verify होईपर्यंत ते "Verify करायचे" मध्ये राहील.')
                        : left <= 0
                            ? _t('Moved to Verified. All your documents are verified.', 'Verified मध्ये गेले. तुमची सर्व कागदपत्रे verified आहेत.')
                            : left == 1
                                ? _t('Moved to Verified. 1 document is still to verify.', 'Verified मध्ये गेले. अजून 1 कागद verify करायचा आहे.')
                                : _t('Moved to Verified. $left documents are still to verify.', 'Verified मध्ये गेले. अजून $left कागद verify करायचे आहेत.'),
                    key: const Key('lion-left'),
                    style: TextStyle(fontSize: 13.5, height: 1.4, color: sk.ink)),
              ),
            ]),
          ),
          const SizedBox(height: DS.s4),
          Row(children: [
            Expanded(child: _outline('lion-done', null, _t('Done', 'झाले'), () => Navigator.pop(context, 'done'))),
            if (next.isNotEmpty) ...[
              const SizedBox(width: DS.s3),
              Expanded(flex: 2, child: Center(child: goldButton('lion-next', Icons.verified_rounded, _t('Verify next: $next', 'पुढचे: $next'), () => Navigator.pop(context, 'next')))),
            ],
          ]),
        ];
      default:
        final unreadable = why == 'unreadable' || why == 'big';
        body = [
          Row(children: [
            Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: sk.tint(_red, _redSoft).$2, borderRadius: BorderRadius.circular(14)), child: Icon(docSign('${widget.kind['key']}'), color: red)),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(name, style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: sk.ink)),
                m.Text(_t('Not verified – not saved', 'Verified नाही – save झाले नाही'), key: const Key('lion-bad'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: red)),
              ]),
            ),
          ]),
          if (why != 'file' && why != 'other') preview(chip(Icons.error_outline_rounded, unreadable ? _t('Cannot be read', 'वाचता येत नाही') : _t('Not this paper', 'हा कागद नाही'), red, sk.tint(_red, _redSoft).$2)),
          Container(
            margin: const EdgeInsets.only(top: DS.s4),
            padding: const EdgeInsets.all(DS.s3 + 2),
            decoration: BoxDecoration(color: sk.tint(_red, _redSoft).$2, borderRadius: BorderRadius.circular(16)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.error_outline_rounded, color: red, size: 22),
              const SizedBox(width: DS.s3),
              Expanded(child: m.Text(words, key: const Key('lion-why'), style: TextStyle(fontSize: 13.5, height: 1.4, color: sk.ink))),
            ]),
          ),
          if (unreadable) ...[
            const SizedBox(height: DS.s3),
            Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
              for (final (en, mr) in const [('Whole paper in the photo', 'पूर्ण कागद photo मध्ये'), ('Hold the phone still', 'Phone स्थिर धरा'), ('Good light, no glare', 'चांगला प्रकाश, चमक नको'), ('Front side first', 'आधी पुढची बाजू')])
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check_rounded, size: 16, color: green), const SizedBox(width: 6), Text(en, mr: mr, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sk.ink))]),
                ),
            ]),
          ],
          const SizedBox(height: DS.s4),
          Row(children: [
            Expanded(child: _outline('lion-file', Icons.folder_open_rounded, _t('Choose file', 'File निवडा'), () => Navigator.pop(context, 'gallery'))),
            const SizedBox(width: DS.s3),
            Expanded(child: Center(child: goldButton('lion-again', Icons.photo_camera_outlined, _t('Take photo again', 'पुन्हा photo काढा'), () => Navigator.pop(context, 'camera')))),
          ]),
          Center(child: TextButton(key: const Key('lion-close'), onPressed: () => Navigator.pop(context, 'done'), child: Text('Close', mr: 'बंद करा', style: TextStyle(color: sk.muted)))),
        ];
    }
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .92),
        child: SingleChildScrollView(
          key: const Key('lion-sheet'),
          padding: EdgeInsets.fromLTRB(pad, DS.s4, pad, DS.s4),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.only(bottom: DS.s3), decoration: BoxDecoration(color: sk.hair, borderRadius: BorderRadius.circular(2)))),
            ...body,
          ]),
        ),
      ),
    );
  }

  Widget _outline(String key, IconData? icon, String text, VoidCallback onTap) => GestureDetector(
        key: Key(key),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: DS.ctlTouch,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: DS.s3),
          decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: sk.cardLine ?? sk.line)),
          child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, size: 18, color: sk.ink), const SizedBox(width: 6)], m.Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink))])),
        ),
      );
}

/// ONE PAPER (picture 12): where it stands (Verified by Lion / HR with the date, or not), its number as he typed it (masked), its
/// files – each with when it was added –; View, Replace (Lion verifies the new file first; the old one stays in his record), Add
/// file, its number and dates, Delete a file.
class DocKindScreen extends StatefulWidget {
  const DocKindScreen({super.key, required this.ask, required this.kindKey, required this.start});
  final HrAsk ask;
  final String kindKey;
  final Map start;
  @override
  State<DocKindScreen> createState() => _DocKindScreenState();
}

class _DocKindScreenState extends State<DocKindScreen> {
  late Map k = widget.start;
  String err = '';

  Future<void> _load() async {
    try {
      final j = await widget.ask({'action': 'myDocState'});
      HrCache.put('myDocState', j);
      final n = _kinds(j).where((x) => '${x['key']}' == widget.kindKey).firstOrNull;
      if (mounted && n != null) setState(() => k = n);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _verify({String replaces = ''}) async {
    var how = await askFileSource(context, tr('${k['name']}'));
    while (how != null && mounted) {
      if (how != 'pdf') await LostPhoto.expect('hrdoc:${k['key']}:$replaces');
      List<({String name, Uint8List bytes})> got = const [];
      try {
        got = await pickAttFiles(how, 1);
      } catch (e) {
        if (mounted) setState(() => err = errText(e));
      }
      await LostPhoto.done();
      if (got.isEmpty || !mounted) return;
      final next = await showSheet<String>(context: context, isScrollControlled: true, isDismissible: false, enableDrag: false, backgroundColor: sk.card, builder: (_) => LionVerifySheet(ask: widget.ask, kind: k, name: got.first.name, raw: got.first.bytes, replaces: replaces));
      await _load();
      if (!mounted || next == null || next == 'done' || next == 'next') return;
      how = next;
    }
  }

  Future<void> _more(Map f) async {
    final what = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(key: const Key('doc-m-open'), leading: const Icon(Icons.visibility_outlined), title: const Text('View', mr: 'पहा'), onTap: () => Navigator.pop(c, 'open')),
          ListTile(key: const Key('doc-m-change'), leading: const Icon(Icons.swap_horiz_rounded), title: const Text('Replace this file', mr: 'ही file बदला'), onTap: () => Navigator.pop(c, 'change')),
          ListTile(key: const Key('doc-m-edit'), leading: const Icon(Icons.edit_outlined), title: const Text('Edit its number and dates', mr: 'नंबर आणि तारखा बदला'), onTap: () => Navigator.pop(c, 'edit')),
          ListTile(key: const Key('doc-m-delete'), leading: const Icon(Icons.delete_outline_rounded, color: _red), title: const Text('Delete', mr: 'Delete करा'), onTap: () => Navigator.pop(c, 'delete')),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (what == null || !mounted) return;
    final files = _files(k);
    if (what == 'open') return openDocFiles(context, widget.ask, k, at: files.indexOf(f).clamp(0, files.length));
    if (what == 'change') return _verify(replaces: '${f['id']}');
    if (what == 'edit') return _edit(f);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this file?', mr: 'ही file delete करायची?'),
        content: const Text('It leaves your list (it stays in your record). You can add a new one any time.', mr: 'ती तुमच्या यादीतून जाईल (record मध्ये राहील). नवीन कधीही जोडता येईल.'),
        actions: [
          TextButton(key: const Key('doc-del-no'), onPressed: () => Navigator.pop(c, false), child: const Text('No', mr: 'नाही')),
          TextButton(key: const Key('doc-del-yes'), onPressed: () => Navigator.pop(c, true), child: const Text('Yes, delete', mr: 'हो, delete करा')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await widget.ask({'action': 'myDocDelete', 'doc': f['id']});
      if (!mounted) return;
      donePop(context, _t('Deleted', 'Delete झाले'));
      await _load();
      if (mounted && _files(k).isEmpty) Navigator.of(context).maybePop();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _edit(Map f) async {
    final number = TextEditingController();
    var iss = '${f['issued_on'] ?? ''}', exp = '${f['expires_on'] ?? ''}';
    final expires = k['expires'] == true;
    final ok = await showSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sk.card,
      builder: (c) => StatefulBuilder(builder: (c, set) {
        Future<void> pick(bool forExp) async {
          final now = DateTime.now(), last = forExp ? DateTime(now.year + 40) : now;
          var at = DateTime.tryParse(forExp ? exp : iss) ?? now;
          if (at.isAfter(last)) at = last;
          final got = await showDatePicker(context: c, initialDate: at, firstDate: DateTime(1950), lastDate: last);
          if (got == null) return;
          final v = '${got.year.toString().padLeft(4, '0')}-${got.month.toString().padLeft(2, '0')}-${got.day.toString().padLeft(2, '0')}';
          set(() => forExp ? exp = v : iss = v);
        }

        Widget date(String key, String en, String mr, String v, bool forExp) => ListTile(key: Key(key), contentPadding: EdgeInsets.zero, leading: const Icon(Icons.event_outlined), title: Text(en, mr: mr), subtitle: m.Text(v.length < 10 ? '–' : dayName(v.substring(0, 10))), onTap: () => pick(forExp));
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(c).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              m.Text(tr('${k['name']}'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink)),
              const SizedBox(height: 12),
              TextField(key: const Key('doc-ed-number'), controller: number, maxLength: 40, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: _t('Its number (type it again to change it)', 'त्याचा नंबर (बदलायचा असेल तर पुन्हा टाइप करा)'), border: const OutlineInputBorder())),
              date('doc-ed-iss', 'Issued on', 'दिल्याची तारीख', iss, false),
              if (expires) date('doc-ed-exp', 'Valid up to', 'कधीपर्यंत वैध', exp, true),
              const SizedBox(height: 8),
              SizedBox(height: DS.ctlTouch, child: FilledButton(key: const Key('doc-ed-save'), onPressed: () => Navigator.pop(c, true), child: const Text('Save', mr: 'Save करा'))),
            ]),
          ),
        );
      }),
    );
    if (ok != true || !mounted) return;
    try {
      // (the number is shown masked: only a number typed again is sent – an empty box keeps the one he has)
      await widget.ask({'action': 'myDocEdit', 'doc': f['id'], if (number.text.trim().isNotEmpty) 'number': number.text.trim(), 'issued_on': iss.length >= 10 ? iss.substring(0, 10) : '', 'expires_on': exp.length >= 10 ? exp.substring(0, 10) : ''});
      if (!mounted) return;
      donePop(context, _t('Saved', 'Save झाले'));
      await _load();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w), files = _files(k), st = '${k['state']}';
    final green = sk.dark ? const Color(0xFF58D68D) : _green, verified = st == 'verified';
    final number = files.map((f) => '${f['number'] ?? ''}').firstWhere((n) => n.isNotEmpty, orElse: () => '');
    final cols = DS.columns(w - 2 * pad, min: 150).clamp(2, 4);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: _MyDocsScreenState._sky, title: tr('${k['name']}'), height: 64),
      body: ListView(key: const Key('dockind-page'), padding: EdgeInsets.fromLTRB(pad, DS.s2, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('dockind-err')),
        Container(
          key: const Key('dockind-state'),
          padding: EdgeInsets.all(DS.card(w) + 2),
          decoration: BoxDecoration(color: verified ? sk.tint(_green, const Color(0xFFF0FAF4)).$2 : sk.tint(_amber, const Color(0xFFFFF8E6)).$2, borderRadius: BorderRadius.circular(22), border: Border.all(color: (verified ? green : const Color(0xFFDDAD40)).withValues(alpha: .4))),
          child: Row(children: [
            Container(width: 50, height: 50, alignment: Alignment.center, decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(16)), child: Icon(verified ? Icons.verified_rounded : Icons.hourglass_top_rounded, size: 28, color: verified ? green : const Color(0xFFA9741A))),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(verified ? _t('Verified', 'Verified') : st == 'again' ? _t('Upload again', 'पुन्हा upload करा') : _t('Not verified', 'Verified नाही'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: verified ? green : const Color(0xFFA9741A))),
                m.Text(
                    verified
                        ? [k['by'] == 'hr' ? _t('By the HR office', 'HR office ने') : _t('By Lion', 'Lion ने'), if ('${k['at'] ?? ''}'.isNotEmpty) docWhen(k['at'], time: true)].join(' · ')
                        : k['reason'] is Map
                            ? lionWord(k['reason'])
                            : _t('Verify it: upload it again – Lion reads it first.', 'Verify करा: पुन्हा upload करा – Lion आधी वाचतो.'),
                    style: TextStyle(fontSize: 13, height: 1.3, color: sk.muted)),
              ]),
            ),
          ]),
        ),
        if (number.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: DS.s3),
            padding: EdgeInsets.all(DS.card(w) + 2),
            decoration: sk.box(radius: 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 96, child: Text('Number', mr: 'नंबर', style: TextStyle(fontSize: 13.5, color: sk.muted))),
              Expanded(child: m.Text('$number · ${_t('typed by you', 'तुम्ही टाइप केलेला')}', key: const Key('dockind-number'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink))),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(DS.s1, DS.s6, 0, DS.s2),
          child: Row(children: [
            Text('Files', mr: 'Files', style: TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(width: DS.s2),
            m.Text('${files.length}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: sk.faint)),
            const Spacer(),
            TextButton.icon(key: const Key('dockind-add'), onPressed: () => _verify(), icon: Icon(Icons.add_rounded, color: sk.dark ? const Color(0xFFD9BE7E) : const Color(0xFFA9741A)), label: Text('Add file', mr: 'File जोडा', style: TextStyle(fontWeight: FontWeight.w800, color: sk.dark ? const Color(0xFFD9BE7E) : const Color(0xFFA9741A)))),
          ]),
        ),
        Container(
          padding: const EdgeInsets.all(DS.s3),
          decoration: sk.box(radius: 22),
          child: GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: DS.s3,
            crossAxisSpacing: DS.s3,
            childAspectRatio: .82,
            children: [for (final (i, f) in files.indexed) _file(f, i, files.length)],
          ),
        ),
        const SizedBox(height: DS.s4),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: DS.ctlTouch + 6,
              child: FilledButton.icon(
                key: const Key('dockind-view'),
                onPressed: files.isEmpty ? null : () => openDocFiles(context, widget.ask, k),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF13203F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('View', mr: 'पहा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          const SizedBox(width: DS.s3),
          Expanded(
            child: SizedBox(
              height: DS.ctlTouch + 6,
              child: OutlinedButton.icon(
                key: const Key('dockind-replace'),
                onPressed: () => _verify(replaces: files.isEmpty ? '' : '${files.first['id']}'),
                style: OutlinedButton.styleFrom(foregroundColor: sk.ink, side: BorderSide(color: sk.cardLine ?? sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('Replace', mr: 'बदला', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ]),
        Padding(padding: const EdgeInsets.only(top: DS.s3), child: Text('Replace: the new file is verified by Lion first; the old one stays in your record.', mr: 'बदला: नवीन file आधी Lion verify करतो; जुनी तुमच्या record मध्ये राहते.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.35, color: sk.faint))),
      ]),
    );
  }

  Widget _file(Map f, int i, int n) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: GestureDetector(
            key: Key('dockind-file-${f['id']}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => openDocFiles(context, widget.ask, k, at: i),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(16), border: Border.all(color: sk.cardLine ?? sk.line)),
              child: Stack(children: [
                Center(child: Icon('${f['mime']}'.contains('pdf') ? Icons.picture_as_pdf_rounded : Icons.image_outlined, size: 40, color: sk.faint)),
                Positioned(
                  left: DS.s2,
                  top: DS.s2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF13203F), borderRadius: BorderRadius.circular(99)),
                    child: m.Text(n > 1 ? _t('File ${i + 1}', 'File ${i + 1}') : _t('File', 'File'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: DS.s2),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(f['verified'] == true ? _t('Verified', 'Verified') : f['again'] == true ? _t('Upload again', 'पुन्हा upload करा') : _t('Not verified', 'Verified नाही'), maxLines: 1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: f['verified'] == true ? (sk.dark ? const Color(0xFF58D68D) : _green) : const Color(0xFFA9741A))),
              m.Text(_t('Added ${docWhen(f['added_at'])}', '${docWhen(f['added_at'])} ला जोडले'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: sk.muted)),
            ]),
          ),
          GestureDetector(key: Key('dockind-more-${f['id']}'), behavior: HitTestBehavior.opaque, onTap: () => _more(f), child: SizedBox(width: 32, height: DS.ctlTouch, child: Icon(Icons.more_vert_rounded, color: sk.muted))),
        ]),
      ]);
}

/* ───────────────────────── THE VIEWER ───────────────────────── */

/// One file to show: its name, its kind (a photo or a PDF), a line under the name, and how its link of 5 minutes is asked.
class ViewFile {
  const ViewFile({required this.name, required this.mime, required this.sub, required this.link});
  final String name, mime, sub;
  final Future<String> Function() link;
  bool get pdf => mime.contains('pdf');
}

/// His paper's files in the viewer (from [at]).
Future<void> openDocFiles(BuildContext context, HrAsk ask, Map kind, {int at = 0}) {
  final files = _files(kind), name = tr('${kind['name']}');
  if (files.isEmpty) return Future.value();
  return Navigator.of(context).push(MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => FileViewer(
      title: name,
      start: at.clamp(0, files.length - 1),
      download: true,
      files: [
        for (final (i, f) in files.indexed)
          ViewFile(
            name: files.length > 1 ? '$name · ${_t('File ${i + 1}', 'File ${i + 1}')}' : name,
            mime: '${f['mime'] ?? ''}',
            sub: [if (files.length > 1) _t('${i + 1} of ${files.length}', '${files.length} पैकी ${i + 1}'), f['verified'] == true ? _t('Verified', 'Verified') : _t('Not verified', 'Verified नाही'), _t('added ${docWhen(f['added_at'])}', '${docWhen(f['added_at'])} ला जोडले')].join(' · '),
            link: () async => '${(await ask({'action': 'myDocLink', 'doc': f['id']}))['url']}',
          ),
      ],
    ),
  ));
}

/// FULL SCREEN, INSIDE THE APP (pictures 13–15): a photo – pinch, double-tap, − / + ; a PDF – its pages; swipe to the next file;
/// the thumbnails; "Opening securely…" and "could not be opened – Try again"; Download only when [download].
class FileViewer extends StatefulWidget {
  const FileViewer({super.key, required this.title, required this.files, this.start = 0, this.download = false});
  final String title;
  final List<ViewFile> files;
  final int start;
  final bool download;
  @override
  State<FileViewer> createState() => _FileViewerState();
}

class _Got {
  Uint8List? bytes;
  String err = '', path = '';
  bool busy = false;
  List<Uint8List?> pages = const [];
  int count = -1; // a PDF's pages (-1 = not known yet, 0 = the phone cannot draw it here)
}

class _FileViewerState extends State<FileViewer> {
  late final PageController _pc = PageController(initialPage: widget.start);
  late int at = widget.start;
  final Map<int, _Got> _got = {};
  final Map<int, TransformationController> _tc = {};
  double _zoom = 1;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _open(at);
  }

  @override
  void dispose() {
    for (final g in _got.values) {
      if (g.path.isNotEmpty) File(g.path).delete().catchError((Object _) => File(g.path)); // (his paper is not left on the phone)
    }
    for (final c in _tc.values) {
      c.dispose();
    }
    _pc.dispose();
    super.dispose();
  }

  TransformationController _ctl(int i) => _tc.putIfAbsent(i, () {
        final c = TransformationController();
        c.addListener(() {
          if (i == at && mounted) setState(() => _zoom = c.value.getMaxScaleOnAxis());
        });
        return c;
      });

  Future<void> _open(int i) async {
    final g = _got.putIfAbsent(i, _Got.new);
    if (g.busy || g.bytes != null) return;
    setState(() {
      g.busy = true;
      g.err = '';
    });
    try {
      final f = widget.files[i], url = await f.link();
      if (!mounted) return;
      final b = await SessionScope.read(context).api.fileBytes(url);
      g.bytes = b;
      if (f.pdf) {
        final dir = Directory('${(await getTemporaryDirectory()).path}/sl_view');
        await dir.create(recursive: true);
        final p = File('${dir.path}/v${DateTime.now().microsecondsSinceEpoch}.pdf');
        await p.writeAsBytes(b, flush: true);
        g.path = p.path;
        g.count = await PdfPages.count(p.path) ?? 0;
        g.pages = List<Uint8List?>.filled(g.count, null);
        for (var n = 0; n < g.count && mounted; n++) {
          g.pages[n] = await PdfPages.page(p.path, n, 1400);
          if (mounted) setState(() {});
        }
      }
    } catch (e) {
      g.err = e is ApiError ? e.message : _t('This file could not be opened.', 'ही file उघडता आली नाही.');
    } finally {
      g.busy = false;
      if (mounted) setState(() {});
    }
  }

  void _zoomBy(double f) {
    final c = _ctl(at), s = (c.value.getMaxScaleOnAxis() * f).clamp(1.0, 5.0), size = MediaQuery.sizeOf(context);
    final cx = size.width / 2, cy = size.height / 2;
    c.value = Matrix4.identity()
      ..translateByDouble(cx - cx * s, cy - cy * s, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
  }

  Future<void> _download() async {
    final g = _got[at], f = widget.files[at];
    if (g?.bytes == null) return;
    try {
      await handOver(g!.bytes!, '${f.name.replaceAll(RegExp(r'[^A-Za-z0-9 ._-]'), ' ').trim()}.${f.pdf ? 'pdf' : 'jpg'}', f.pdf ? 'application/pdf' : 'image/jpeg');
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.files[at], g = _got[at];
    const ink = Color(0xFF070B18), soft = Color(0xFF1B2236);
    Widget box(IconData i, String key, String tip, VoidCallback? onTap) => Tooltip(
          message: tip,
          child: GestureDetector(key: Key(key), behavior: HitTestBehavior.opaque, onTap: onTap, child: Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(16)), child: Icon(i, color: onTap == null ? Colors.white38 : Colors.white))),
        );
    return Scaffold(
      key: const Key('viewer'),
      backgroundColor: ink,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s2),
            child: Row(children: [
              box(Icons.close_rounded, 'viewer-close', MaterialLocalizations.of(context).closeButtonTooltip, () => Navigator.of(context).maybePop()),
              const SizedBox(width: DS.s3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  m.Text(f.name, key: const Key('viewer-title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                  m.Text(f.sub, key: const Key('viewer-sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xFFB4BCD3))),
                ]),
              ),
              if (widget.download) ...[const SizedBox(width: DS.s3), box(Icons.download_rounded, 'viewer-download', _t('Download', 'Download'), g?.bytes == null ? null : _download)],
            ]),
          ),
          Expanded(
            child: PageView.builder(
              key: const Key('viewer-pages'),
              controller: _pc,
              physics: _zoom > 1.05 ? const NeverScrollableScrollPhysics() : null,
              itemCount: widget.files.length,
              onPageChanged: (i) {
                setState(() {
                  at = i;
                  _zoom = _ctl(i).value.getMaxScaleOnAxis();
                  _page = 0;
                });
                _open(i);
              },
              itemBuilder: (_, i) => _one(i),
            ),
          ),
          if (widget.files.length > 1)
            SizedBox(
              height: 64,
              child: Center(
                child: ListView(shrinkWrap: true, scrollDirection: Axis.horizontal, children: [
                  for (var i = 0; i < widget.files.length; i++)
                    GestureDetector(
                      key: Key('viewer-thumb-$i'),
                      onTap: () => _pc.animateToPage(i, duration: const Duration(milliseconds: 260), curve: Curves.easeOut),
                      child: Container(
                        width: 64,
                        height: 46,
                        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(10), border: Border.all(color: i == at ? const Color(0xFFDDAD40) : Colors.transparent, width: 2)),
                        child: _got[i]?.bytes != null && !widget.files[i].pdf ? Image.memory(_got[i]!.bytes!, fit: BoxFit.cover, gaplessPlayback: true) : Icon(widget.files[i].pdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined, color: Colors.white54, size: 20),
                      ),
                    ),
                ]),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s1),
            child: Row(children: [
              Container(
                key: const Key('viewer-zoom'),
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: DS.s2),
                decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(26)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(key: const Key('viewer-out'), tooltip: _t('Zoom out', 'लहान करा'), onPressed: () => _zoomBy(1 / 1.4), icon: const Icon(Icons.zoom_out_rounded, color: Colors.white)),
                  SizedBox(width: 58, child: m.Text('${(_zoom * 100).round()}%', key: const Key('viewer-pct'), textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white))),
                  IconButton(key: const Key('viewer-in'), tooltip: _t('Zoom in', 'मोठे करा'), onPressed: () => _zoomBy(1.4), icon: const Icon(Icons.zoom_in_rounded, color: Colors.white)),
                ]),
              ),
              const Spacer(),
              if (f.pdf && (g?.count ?? 0) > 0)
                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: DS.s4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(26)),
                  child: m.Text(_t('Page ${_page + 1} / ${g!.count}', 'पान ${_page + 1} / ${g.count}'), key: const Key('viewer-page'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(DS.s4, DS.s1, DS.s4, DS.s3),
            child: Row(children: [
              const Icon(Icons.lock_outline_rounded, size: 16, color: Color(0xFF8D96B8)),
              const SizedBox(width: DS.s2),
              Expanded(child: Text(f.pdf ? 'Opened securely – its link works only for you, for 5 minutes.' : 'Pinch or double-tap to zoom · swipe for the next file', mr: f.pdf ? 'सुरक्षितपणे उघडले – याची link फक्त तुमच्यासाठी, 5 मिनिटांसाठी.' : 'Zoom: दोन बोटांनी किंवा दोनदा tap · पुढची file: swipe', style: const TextStyle(fontSize: 12.5, color: Color(0xFF8D96B8)))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _one(int i) {
    final f = widget.files[i], g = _got[i];
    if (g == null || g.busy && g.bytes == null) {
      return Center(
        key: Key('viewer-loading-$i'),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 220, child: Skeleton.box(height: 290, radius: 6)),      // (3.203.0) the paper's own shape while it opens
          const SizedBox(height: DS.s4),
          const Text('Opening securely…', mr: 'सुरक्षितपणे उघडत आहे…', style: TextStyle(fontSize: 14, color: Color(0xFFB4BCD3))),
        ]),
      );
    }
    if (g.err.isNotEmpty || g.bytes == null) {
      return Center(
        key: Key('viewer-err-$i'),
        child: Padding(
          padding: const EdgeInsets.all(DS.s6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.broken_image_outlined, size: 46, color: Color(0xFFFF7A70)),
            const SizedBox(height: DS.s3),
            const Text('This file could not be opened.', mr: 'ही file उघडता आली नाही.', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
            if (g.err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(g.err, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.35, color: Color(0xFFB4BCD3)))),
            const SizedBox(height: DS.s4),
            OutlinedButton.icon(
              key: Key('viewer-retry-$i'),
              onPressed: () {
                _got.remove(i);
                _open(i);
              },
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF3A4566)), minimumSize: const Size(150, DS.ctlTouch)),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again', mr: 'पुन्हा प्रयत्न करा'),
            ),
          ]),
        ),
      );
    }
    if (!f.pdf) {
      return GestureDetector(
        onDoubleTapDown: (_) {},
        onDoubleTap: () => _ctl(i).value.getMaxScaleOnAxis() > 1.05 ? (_ctl(i).value = Matrix4.identity()) : _zoomBy(2.5),
        child: InteractiveViewer(
          key: Key('viewer-img-$i'),
          transformationController: _ctl(i),
          minScale: 1,
          maxScale: 5,
          child: Center(child: Image.memory(g.bytes!, fit: BoxFit.contain, gaplessPlayback: true, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 46, color: Color(0xFFFF7A70)))),
        ),
      );
    }
    if (g.count == 0) {
      // the phone cannot draw a PDF here: said plainly; Download hands it to the phone's own app
      return Center(
        key: Key('viewer-nopdf-$i'),
        child: Padding(
          padding: const EdgeInsets.all(DS.s6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.picture_as_pdf_rounded, size: 54, color: Color(0xFFB4BCD3)),
            const SizedBox(height: DS.s3),
            const Text('This PDF cannot be shown on this phone.', mr: 'ही PDF या phone वर दाखवता येत नाही.', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: DS.s2),
            if (widget.download) const Text('Press Download to open it in another app.', mr: 'दुसऱ्या app मध्ये उघडण्यासाठी Download दाबा.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFFB4BCD3))),
          ]),
        ),
      );
    }
    return LayoutBuilder(builder: (_, box) {
      final pw = box.maxWidth - 2 * DS.s5;
      return NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical && g.count > 0) {
            final p = (n.metrics.pixels / (n.metrics.maxScrollExtent <= 0 ? 1 : n.metrics.maxScrollExtent) * (g.count - 1)).round().clamp(0, g.count - 1);
            if (p != _page) setState(() => _page = p);
          }
          return false;
        },
        child: InteractiveViewer(
          key: Key('viewer-pdf-$i'),
          transformationController: _ctl(i),
          minScale: 1,
          maxScale: 5,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: DS.s5, vertical: DS.s4),
            itemCount: g.count,
            separatorBuilder: (_, __) => const SizedBox(height: DS.s4),
            itemBuilder: (_, n) => Container(
              width: pw,
              constraints: BoxConstraints(minHeight: pw * 1.2),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              clipBehavior: Clip.antiAlias,
              child: g.pages[n] == null ? Skeleton.box(height: pw * 1.3, width: pw, radius: 0) : Image.memory(g.pages[n]!, width: pw, fit: BoxFit.fitWidth, gaplessPlayback: true),
            ),
          ),
        ),
      );
    });
  }
}
