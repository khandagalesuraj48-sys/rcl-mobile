/* "NOT AVAILABLE" (3.231.0 – his words of 17-12-2026: "employee la document upload krtana not available ch option de … ekhade kade nasel tr not
 * available disel"; 3.253.0 – 26-12-2026: "user kade document nastil tr not available karaych option … te pn de jene krun sign in adnar nahiye"):
 * one pill and one question for every place a paper is asked – My documents and the sheet at the app's opening (papers_time.dart). Which paper
 * may be marked is the server's word (`allow_na` – never Aadhaar, the bank paper, his photo, a driver's / an operator's licence); it is saved with rcl-hr
 * `myDocNa`. PAN (his words: "pan not available kel tr user la prt pop up de 1 month madhe pan dya nahi tr parat not avilble cha option disnar nahi, purn
 * block"): the answer carries `pan` { until, words } – [showPanMonth], pressed away by him; the month itself is the server's (rcl-hr lib/panmonth.js). */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import 'lion_check.dart' show lionWord;
import '../ui/tokens.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// asked first, with his reason: the reason ('' when he gave none), or null – Back, nothing is sent
Future<String?> askNotAvailable(BuildContext context, String name) async {
  final ctrl = TextEditingController();
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('You don\'t have this?', mr: 'हे तुमच्याकडे नाही?', style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, color: sk.ink)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$name will be marked "Not available". HR will see this — you can upload it later.',
            mr: '$name "उपलब्ध नाही" असे लागेल. HR ला दिसेल — नंतर upload करता येईल.', style: TextStyle(fontSize: 14, height: 1.4, color: sk.muted)),
        const SizedBox(height: DS.s3),
        TextField(key: const Key('doc-na-reason'), controller: ctrl, maxLength: 120, decoration: InputDecoration(labelText: tr('Reason (short)'), border: const OutlineInputBorder(), counterText: '')),
      ]),
      actions: [
        TextButton(key: const Key('doc-na-back'), onPressed: () => Navigator.pop(c, false), child: Text('Back', mr: 'मागे')),
        FilledButton(key: const Key('doc-na-ok'), style: FilledButton.styleFrom(backgroundColor: fillOf(sk.accent), foregroundColor: sk.onAccent), onPressed: () => Navigator.pop(c, true), child: Text('Mark not available', mr: 'उपलब्ध नाही')),
      ],
    ),
  );
  return yes == true ? ctrl.text.trim() : null;
}

String naDate(Object? d) {
  final s = '${d ?? ''}';
  return s.length >= 10 ? '${s.substring(8, 10)}-${s.substring(5, 7)}-${s.substring(0, 4)}' : s;
}

/// after PAN was marked "Not available": the one month and its last day (the server's words); nothing when the answer has none
Future<void> showPanMonth(BuildContext context, Object? answer) async {
  final pan = answer is Map && answer['pan'] is Map ? answer['pan'] as Map : null;
  if (pan == null || !context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => AlertDialog(
      key: const Key('pan-month'),
      icon: const Icon(Icons.event_available_outlined, size: 34, color: C.bad),
      title: Text('Give your PAN card within 1 month', mr: '1 महिन्यात PAN कार्ड द्या', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, color: sk.ink)),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: DS.s3),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.inset, borderRadius: BorderRadius.circular(14)),
            child: m.Text(naDate(pan['until']), key: const Key('pan-month-date'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: C.bad)),
          ),
          const SizedBox(height: DS.s3),
          m.Text(lionWord(pan['words']), key: const Key('pan-month-words'), style: TextStyle(fontSize: 14, height: 1.45, color: sk.ink)),
        ]),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            key: const Key('pan-month-ok'),
            style: FilledButton.styleFrom(backgroundColor: fillOf(sk.accent), foregroundColor: sk.onAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () => Navigator.pop(c),
            child: Text('OK, I understand', mr: 'ठीक आहे, समजले', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    ),
  );
}

/// the quiet pill under a paper, in a finger's height; [onTap] null = off
class NaPill extends StatelessWidget {
  const NaPill({super.key, required this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return Semantics(
      button: true,
      label: _t('Not available', 'उपलब्ध नाही'),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: DS.ctlTouch),
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s1 + 2),
            decoration: BoxDecoration(color: fillOf(sk.blank), borderRadius: BorderRadius.circular(99), border: Border.all(color: sk.line)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.remove_circle_outline_rounded, size: 15, color: off ? sk.faint : sk.muted),
              const SizedBox(width: DS.s1 + 2),
              Flexible(child: m.Text(_t('Not available', 'उपलब्ध नाही'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: off ? sk.faint : sk.muted))),
            ]),
          ),
        ),
      ),
    );
  }
}
