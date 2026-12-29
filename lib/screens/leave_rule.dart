/* (3.258.0 – his picture 5, final: "रजा किमान 5 दिवस आधी मागा") THE RULE OF A LEAVE'S NOTICE, said before he asks: today's date, the days that cannot be asked for, from which day a leave can begin – the server's own
 * numbers (rcl-hr myLeave `notice` { days, today, earliest }), so it is right every day. OK closes it; "Sick or a sudden problem?" opens the special request to HR. Nothing is asked of the server by it. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(String d) => d.length >= 10 ? '${d.substring(8, 10)}-${d.substring(5, 7)}-${d.substring(0, 4)}' : d;

class LeaveRuleBox extends StatelessWidget {
  const LeaveRuleBox({super.key, required this.notice});
  final Map notice;

  @override
  Widget build(BuildContext context) {
    final n = '${notice['days'] ?? ''}', today = _dmy('${notice['today'] ?? ''}'), first = _dmy('${notice['earliest'] ?? ''}');
    return PopScope(
      canPop: false, // only OK (or HR) closes it
      child: Dialog(
        key: const Key('lr-box'),
        backgroundColor: sk.card,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: sk.dark ? const Color(0x33DDAD40) : const Color(0xFFFFF0CC)),
                  child: Icon(Icons.calendar_month_rounded, size: 31, color: sk.dark ? const Color(0xFFF3D98F) : const Color(0xFF7A5200))),
              const SizedBox(height: 16),
              m.Text(_t('Ask for leave at least $n days before', 'रजा किमान $n दिवस आधी मागा'), key: const Key('lr-title'), textAlign: TextAlign.center, style: TextStyle(fontSize: 19, height: 1.3, fontWeight: FontWeight.w800, color: sk.ink)),
              const SizedBox(height: 10),
              m.Text(_t('Today is $today. Leave cannot be asked for today and the next $n days.', 'आज $today. आज आणि पुढचे $n दिवस रजा मागता येत नाही.'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.45, color: sk.muted)),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(color: sk.hair, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  m.Text(_t('Your leave can start from', 'तुम्हाला रजा मिळू शकते'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: sk.muted)),
                  const SizedBox(height: 4),
                  m.Text(_t(first, '$first पासून'), key: const Key('lr-first'), textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 21, fontWeight: FontWeight.w800, color: sk.ink)),
                ]),
              ),
              const SizedBox(height: 6),
              TextButton(
                  key: const Key('lr-sick'),
                  style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: sk.link),
                  onPressed: () => Navigator.pop(context, true),
                  child: m.Text(_t('Medical or other emergency? Request HR', 'आजारपण किंवा अचानक अडचण? HR ला विचारा'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700))),
              const SizedBox(height: 6),
              hrButton('OK, understood', 'OK, समजले', key: const Key('lr-ok'), onTap: () => Navigator.pop(context, false)),
            ]),
          ),
        ),
      ),
    );
  }
}
