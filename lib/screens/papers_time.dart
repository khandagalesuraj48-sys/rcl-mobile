/* (3.205.0 – rcl-hr lib/paperstime.js, 10-12-2026; his words: "mi to on krel but to saktiicha nasel to pop up close krta yeil … user jewa
 * jewa app one krel document upload ch option yeil close krta yeil … system warn krel etke diwast document upload kra nahi kel tr attendace
 * band hoil"; "ani ha je document nhiye tech show krel uploaded and verified documnet upload list mdhe nasel"; his picture 2 approved)
 * TIME TO UPLOAD THE PAPERS: where the HR office set a time (the days for everybody, or his own last date), the app opens with this sheet
 * while something is still to upload – ONLY what is still to upload, how many days are left, "Upload now" (My documents – Lion reads each
 * paper) and "Later" (it closes – it comes again at the next opening). After his last date it says IN / OUT is stopped – the sheet still
 * closes; the attendance page says it too (Lion's card). The words come from the server (myGate: ask, time, todo, words).
 * (3.253.0 – 26-12-2026, his words: "user kade document nastil tr not available karaych option … te pn de jene krun sign in adnar nahiye") under a
 * paper the server allows (`allow_na` – never Aadhaar or the bank paper) "Not available": asked with his reason, marked at once – nothing left =
 * the sheet closes and his IN / OUT goes on. An HR server of before (no allow_na): as before. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/widgets.dart' show errText, showSheet;
import 'lion_check.dart' show lionWord;
import 'my_docs.dart' show MyDocsScreen;
import 'not_available.dart';

typedef PtAsk = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

const _amber = Color(0xFF6B4700), _amberSoft = Color(0xFFFFF1CC), _red = Color(0xFF8A0013), _redSoft = Color(0xFFFDE8EA), _tagRed = Color(0xFFA50016), _tagRedSoft = Color(0xFFFDE3E5);

String _dmy(Object? d) {
  final s = '${d ?? ''}';
  return s.length >= 10 ? '${s.substring(8, 10)}-${s.substring(5, 7)}-${s.substring(0, 4)}' : s;
}

/// The sheet over the app (once at the opening, again after a long time in the background – [DocsGateHost]). [r] – the answer of myGate.
Future<void> showPapersTime(BuildContext context, Map<String, dynamic> r, PtAsk ask) => showSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PapersTimeSheet(first: r, ask: ask),
    );

class PapersTimeSheet extends StatefulWidget {
  const PapersTimeSheet({super.key, required this.first, required this.ask});
  final Map<String, dynamic> first;
  final PtAsk ask;
  @override
  State<PapersTimeSheet> createState() => _PapersTimeSheetState();
}

class _PapersTimeSheetState extends State<PapersTimeSheet> {
  late Map<String, dynamic> r = widget.first;
  bool _busy = false;
  String _err = '';

  Map get _time => (r['time'] as Map?) ?? const {};
  List<Map> get _todo => [for (final x in (r['todo'] as List? ?? const []).whereType<Map>()) x];

  /// "Upload now": My documents (each paper read by Lion); back – asked again; nothing left – the sheet closes
  Future<void> _upload() async {
    await Navigator.of(context).push(hrRoute<void>(MyDocsScreen(ask: widget.ask)));
    if (mounted) await _again().catchError((_) {/* kept as it was */});
  }

  Future<void> _again() async {
    final n = await widget.ask({'action': 'myGate'});
    if (!mounted) return;
    if (n['ask'] != true) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => r = n);
  }

  /// (3.253.0) a paper he does not have: "Not available" with his reason – then what is left is asked again
  Future<void> _na(Map x) async {
    final why = await askNotAvailable(context, lionWord(x['names'] ?? x['name']));
    if (why == null || !mounted) return;
    setState(() {
      _busy = true;
      _err = '';
    });
    try {
      final a = await widget.ask({'action': 'myDocNa', 'kind': x['key'], 'na': true, 'reason': why});
      if (mounted) await showPanMonth(context, a);
      await _again();
    } catch (e) {
      if (mounted) setState(() => _err = errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final over = _time['over'] == true, left = (_time['left'] as num?)?.toInt() ?? 0, last = _dmy(_time['last']);
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w);
    final words = r['words'] is Map ? r['words'] as Map : null, code = Lang.i.code;
    return Container(
      key: const Key('pt-sheet'),
      decoration: BoxDecoration(color: sk.card, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(pad + DS.s1, DS.s3, pad + DS.s1, DS.s5),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 42, height: 5, decoration: BoxDecoration(color: sk.line, borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: DS.s3),
          Text(over ? 'IN / OUT is stopped' : 'Upload your documents', style: TextStyle(fontSize: DS.fsH1(w), fontWeight: FontWeight.w800, color: over ? _red : sk.ink)),
          const SizedBox(height: DS.s3),
          // how many days are left
          Container(
            key: const Key('pt-count'),
            padding: const EdgeInsets.all(DS.s4),
            decoration: BoxDecoration(color: over ? _redSoft : _amberSoft, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              m.Text(over ? '0' : '$left', style: TextStyle(fontSize: 40, height: 1, fontWeight: FontWeight.w800, color: over ? _red : _amber)),
              const SizedBox(width: DS.s4),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(!over && left == 0 ? 'Today is the last day' : left == 1 && !over ? 'day left' : 'days left', style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w800, color: over ? _red : _amber)),
                  const SizedBox(height: 2),
                  Text(over ? 'The last date was $last.' : 'Upload by $last. After that your IN / OUT stops until they are uploaded.',
                      style: TextStyle(fontSize: DS.fsSm, height: 1.35, color: over ? _red : _amber)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: DS.s4),
          // only what is still to upload
          Text('Still to upload (${_todo.length})', style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: sk.muted)),
          const SizedBox(height: DS.s1),
          for (final x in _todo)
            Container(
              key: Key('pt-todo-${x['key']}'),
              padding: const EdgeInsets.symmetric(vertical: DS.s3),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text(lionWord(x['names'] ?? x['name']), style: TextStyle(fontSize: DS.fs, color: sk.ink)),
                    if (x['allow_na'] == true) NaPill(key: Key('pt-na-${x['key']}'), onTap: _busy ? null : () => _na(x)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: _tagRedSoft, borderRadius: BorderRadius.circular(999)),
                  child: Text(x['again'] == true ? 'Upload again' : 'To upload', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _tagRed)),
                ),
              ]),
            ),
          if (_err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: Text(_err, key: const Key('pt-err'), style: TextStyle(fontSize: DS.fsSm, height: 1.35, color: _red))),
          const SizedBox(height: DS.s4),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              key: const Key('pt-upload'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD0021B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _busy ? null : _upload,
              child: const Text('Upload now', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: DS.s2),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              key: const Key('pt-later'),
              style: OutlinedButton.styleFrom(foregroundColor: sk.ink, side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(over ? 'Close' : 'Later', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          // the server's words in his language (मराठी / हिंदी) under it
          if (words != null && (code == 'mr' || code == 'hi')) ...[
            const SizedBox(height: DS.s2),
            m.Text(lionWord(words), key: const Key('pt-words'), style: TextStyle(fontSize: DS.fsSm, height: 1.4, color: sk.muted)),
          ],
        ]),
      ),
    );
  }
}
