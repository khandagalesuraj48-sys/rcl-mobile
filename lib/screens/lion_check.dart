/* (3.191.0, rcl-hr step 31 – 05-12-2026, his words: "lion ne aaj tapasle pahije … warning fkt ekda asel nantr sign in out block krel
 * … 3 langue madhe warning bght ayawi lion kay sangtoy te ok sangel to tumche he eh document nahit mhanun tucmhe sign in out thambnyat
 * yet aahe adhi te upload kra ani mg in out kra user tithun upload documnt war clik krel document upload krun deil")
 * LION'S CHECK OF HIS PAPERS in the app: Lion (HR's server) reads his Aadhaar, PAN and bank paper. Not right: his FIRST IN / OUT is
 * taken with ONE warning (the punch's answer `docs.warn` – [lionWarnDialog]); from the next one it is refused (403 "docs") – the card
 * [LionCard] says why in English, मराठी and हिंदी, always all three, with "Upload documents" (My HR → My documents). There a paper he
 * attaches is read at once and Lion's word is said ([lionSaid]); [LionPapers] shows where each of the three stands (myDocCheck).
 * The words come from the server – the app adds none of its own to them. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../ui/hr_skin.dart';
import '../ui/t.dart';

const _red = Color(0xFFB3261E), _redSoft = Color(0xFFFDECEA), _amber = Color(0xFF8A5300), _amberSoft = Color(0xFFFFF1DA), _green = Color(0xFF0F7A45), _greenSoft = Color(0xFFE3F6EA);

/// the server's words of one thing in the app's language (English when none is chosen)
String lionWord(Object? w) {
  if (w is! Map) return '${w ?? ''}';
  final c = Lang.i.code, v = '${w[c == 'mr' || c == 'hi' ? c : 'en'] ?? ''}';
  return v.isEmpty ? '${w['en'] ?? ''}' : v;
}

/// The three languages, one under the other – the server's words exactly as they are.
Widget _three(Map w, {Color? ink}) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      for (final (i, k) in const ['en', 'mr', 'hi'].indexed)
        if ('${w[k] ?? ''}'.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: m.Text('${w[k]}', key: Key('lion-w-$k'), style: TextStyle(fontSize: 13.5, height: 1.4, fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w600, color: ink ?? sk.ink)),
          ),
    ]);

/// HIS IN / OUT IS STOPPED (or his one warning): why, in English, मराठी and हिंदी, and "Upload documents".
/// [stop] – refused now (red); else the warning (amber).
class LionCard extends StatelessWidget {
  const LionCard({super.key, required this.words, this.stop = true, this.onUpload});
  final Map words;
  final bool stop;
  final VoidCallback? onUpload;
  @override
  Widget build(BuildContext context) {
    final c = stop ? _red : _amber, soft = stop ? _redSoft : _amberSoft;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.withValues(alpha: .35))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Icon(stop ? Icons.block_rounded : Icons.warning_amber_rounded, size: 20, color: c),
          const SizedBox(width: 8),
          Expanded(child: m.Text(stop ? 'LION – IN / OUT stopped' : 'LION – warning', style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: c))),
        ]),
        const SizedBox(height: 8),
        _three(words, ink: const Color(0xFF2B2B33)),
        if (onUpload != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              key: const Key('lion-upload'),
              style: FilledButton.styleFrom(backgroundColor: c, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: onUpload,
              icon: const Icon(Icons.file_upload_outlined),
              label: const Text('Upload documents', mr: 'कागदपत्रे upload करा'),
            ),
          ),
        ],
      ]),
    );
  }
}

/// His ONE warning, after the IN / OUT that was taken with it: true = he chose "Upload documents".
Future<bool> lionWarnDialog(BuildContext context, Map words) async {
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (c) => AlertDialog(
      key: const Key('lion-warn'),
      icon: const Icon(Icons.warning_amber_rounded, color: _amber, size: 32),
      title: m.Text('LION – warning', style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: sk.ink)),
      content: SingleChildScrollView(child: _three(words)),
      actions: [
        TextButton(key: const Key('lion-warn-ok'), onPressed: () => Navigator.pop(c, false), child: const Text('Later', mr: 'नंतर')),
        FilledButton(key: const Key('lion-warn-upload'), onPressed: () => Navigator.pop(c, true), child: const Text('Upload documents', mr: 'कागदपत्रे upload करा')),
      ],
    ),
  );
  return r == true;
}

/// What Lion said of the paper just attached (myDocAdd's `lion`): ('', ok) = nothing to say (not one of the three / a server of before).
(String, bool) lionSaid(Object? lion) {
  if (lion is! Map || '${lion['state'] ?? ''}'.isEmpty) return ('', true);
  final name = lionWord(lion['name']);
  if (lion['state'] == 'ok') {
    return (lion['held'] == true ? Lang.i.pair('LION: $name is right ✓ – the other papers are still needed.', 'LION: $name बरोबर आहे ✓ – बाकीची कागदपत्रे अजून हवी आहेत.') : Lang.i.pair('LION: $name is right ✓ – your IN / OUT is open.', 'LION: $name बरोबर आहे ✓ – तुमचे IN / OUT चालू आहे.'), true);
  }
  return ('LION: $name – ${lionWord(lion['reason'])}', false);
}

/// WHERE HIS THREE PAPERS STAND (myDocCheck's `papers`): Aadhaar, PAN, bank – right / missing / not right / being checked.
class LionPapers extends StatelessWidget {
  const LionPapers({super.key, required this.check});
  final Map check;
  @override
  Widget build(BuildContext context) {
    final papers = [for (final p in (check['papers'] as List? ?? const []).whereType<Map>()) p];
    if (papers.isEmpty) return const SizedBox.shrink();
    Widget row(Map p) {
      final st = '${p['state']}', ok = st == 'ok', bad = st == 'missing' || st == 'wrong';
      final (fg, bg, icon) = ok ? (_green, _greenSoft, Icons.check_rounded) : bad ? (_red, _redSoft, Icons.close_rounded) : (_amber, _amberSoft, Icons.hourglass_top_rounded);
      return Padding(
        key: Key('lion-p-${p['kind']}'),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 26, height: 26, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, size: 16, color: fg)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(lionWord(p['name']), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.ink)),
              m.Text(ok ? Lang.i.pair('Right', 'बरोबर') : st == 'notyet' ? Lang.i.pair('Lion has not checked it yet', 'Lion ने अजून तपासले नाही') : lionWord(p['reason']), style: TextStyle(fontSize: 12.5, height: 1.3, color: ok ? _green : fg)),
            ]),
          ),
        ]),
      );
    }

    return Container(
      key: const Key('lion-papers'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: sk.box(radius: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('LION check – Aadhaar, PAN, bank', mr: 'LION तपासणी – आधार, PAN, बँक', style: TextStyle(fontFamily: 'Montserrat', fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink)),
        const SizedBox(height: 4),
        for (final p in papers) row(p),
      ]),
    );
  }
}
