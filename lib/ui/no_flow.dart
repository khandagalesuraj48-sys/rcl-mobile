/// (3.236.0 – his words of 17-12-2026: "ekhada employee leave apply krayla gela ani workflow setch nahi tya site cha tr tyala apply ch krta ale
/// nahi pahije direct message screen la disel he set nahi ahe HR la contact kra") A request nobody is set to decide on his site – a leave, "Set a
/// day right", a punch from outside: the HR server says so before he fills anything (rcl-hr lib/wfroute.js – myLeave `ask`, myMonth `reg.flow`,
/// myAttend `outside_ok` / `outside_words`) and refuses it (code 'noflow'). The app shows the server's words in his language in place of the
/// form – never a form that cannot be sent.
library;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/api.dart' show ApiError;
import '../core/lang.dart';
import 'hr_skin.dart';
import 'widgets.dart' show showSheet;

/// the server says: nobody is set to decide it ({ ok: false, words })
bool isNoFlow(Object? state) => state is Map && state['ok'] == false;

/// a refusal of the server for the same reason
bool isNoFlowError(Object e) => e is ApiError && e.code == 'noflow';

/// the words in his language (the server's; a server of before: the app's own)
String noFlowText(Object? words) {
  final w = words is Map ? words : const {};
  final en = '${w['en'] ?? ''}'.trim(), mr = '${w['mr'] ?? ''}'.trim();
  if (en.isEmpty && mr.isEmpty) return Lang.i.pair('This is not set up for your site yet – nobody is there to approve it. Contact the HR office.', 'हे तुमच्या site साठी अजून set केलेले नाही – approve करणारे कोणी नाही. HR office शी संपर्क करा.');
  return Lang.i.pair(en.isEmpty ? mr : en, mr);
}

/// the words of a refusal (its `words`), else its message
String noFlowErrorText(Object e) => e is ApiError && e.data['words'] is Map ? noFlowText(e.data['words']) : '$e';

/// The card in place of a form: an amber note with a lock – not an error of his, something the HR office sets.
class NoFlowCard extends StatelessWidget {
  const NoFlowCard(this.words, {super.key, this.margin = const EdgeInsets.only(top: 12)});
  final Object? words;
  final EdgeInsets margin;
  @override
  Widget build(BuildContext context) {
    final dark = identical(sk, Sk.gold);
    return Container(
      margin: margin,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: dark ? const Color(0xFF2A2418) : const Color(0xFFFFF6E5), borderRadius: BorderRadius.circular(16), border: Border.all(color: dark ? const Color(0xFF5A4A26) : const Color(0xFFF1D9A6))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.lock_clock_rounded, size: 20, color: dark ? const Color(0xFFE6C77A) : const Color(0xFF8A5A00)),
        const SizedBox(width: 10),
        Expanded(child: m.Text(noFlowText(words), style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w600, color: dark ? const Color(0xFFF3E2B6) : const Color(0xFF6B4500)))),
      ]),
    );
  }
}

/// the same words as a sheet (a button pressed that cannot lead to a form)
Future<void> showNoFlow(BuildContext context, Object? words) => showSheet<void>(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          NoFlowCard(words, key: const Key('noflow-sheet'), margin: EdgeInsets.zero),
          const SizedBox(height: 12),
          TextButton(key: const Key('noflow-ok'), onPressed: () => Navigator.pop(c), child: m.Text(Lang.i.pair('OK', 'ठीक आहे'))),
        ]),
      ),
    );
