/* (3.227.0 – his words of 16-12-2026 with a picture of HR Home's "Attendance not allowed": "jya jya user la sign in sathi punch in out option nahiye jewa he
 * press krtil tyanch ky pending aahe tyana te fill krun submit krta yaw jene krun swatach punch in out te chalu swata karu shaktil … urgent fix haway")
 * HIS RECORD IS NOT COMPLETE – HE COMPLETES IT HIMSELF. A record without a date of birth, or without both an e-mail and a mobile number, is
 * "incomplete" and the server takes no IN / OUT of his. rcl-hr's myAttend now says what is missing (`missing`: 'dob', 'contact'); this sheet asks it:
 *   – his date of birth (a calendar that opens on the years; never a day less than 18 years back);
 *   – a missing mobile number / e-mail is NOT typed: the one of his own sign-in is added by the server;
 *   – Submit → rcl-hr `myRecordSave` (only what is empty is written; the office's rules) → his IN / OUT at once.
 * Opened from Home's grey circle and from the Attendance page's red line. A server of before (no `missing`): as before – nothing of this. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import '../ui/tokens.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// What his record still needs ('dob', 'contact') – null when he may mark, or when the server did not say (a server of before).
List<String>? recordMissing(Map? day) => day != null && day['may'] == false && day['missing'] is List ? [for (final k in day['missing'] as List) '$k'] : null;

/// The words of what is missing.
String missingWords(List<String> miss) => [
      if (miss.contains('dob')) _t('Date of birth', 'जन्मतारीख'),
      if (miss.contains('contact')) _t('Mobile number or e-mail', 'Mobile नंबर किंवा e-mail'),
    ].join(', ');

/// The sheet; true when it was saved (his IN / OUT can be marked now).
Future<bool> completeRecord(BuildContext context, {required HrAsk ask, required List<String> missing}) async =>
    await showSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => _RecordFix(ask: ask, missing: missing),
    ) ==
    true;

class _RecordFix extends StatefulWidget {
  const _RecordFix({required this.ask, required this.missing});
  final HrAsk ask;
  final List<String> missing;
  @override
  State<_RecordFix> createState() => _RecordFixState();
}

class _RecordFixState extends State<_RecordFix> {
  DateTime? dob;
  bool busy = false;
  String err = '';

  bool get _dob => widget.missing.contains('dob');
  static String _two(int v) => v.toString().padLeft(2, '0');
  static String _ymd(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
  static String _dmy(DateTime d) => '${_two(d.day)}-${_two(d.month)}-${d.year}';

  Future<void> _pick() async {
    final now = DateTime.now(), last = DateTime(now.year - 18, now.month, now.day == 29 && now.month == 2 ? 28 : now.day);
    final d = await showDatePicker(
      context: context,
      initialDate: dob ?? DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(1940),
      lastDate: last,
      initialDatePickerMode: DatePickerMode.year,
      helpText: _t('Your date of birth', 'तुमची जन्मतारीख'),
    );
    if (d != null && mounted) {
      setState(() {
        dob = d;
        err = '';
      });
    }
  }

  Future<void> _save() async {
    if (_dob && dob == null) {
      setState(() => err = _t('Please select your date of birth.', 'तुमची जन्मतारीख निवडा.'));
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({'action': 'myRecordSave', if (_dob) 'dob': _ymd(dob!)});
      if (!mounted) return;
      if ('${r['status'] ?? ''}' == 'incomplete') {
        setState(() {
          busy = false;
          err = _t('Saved. Some details are still missing. Please contact HR.', 'Save झाले – अजून काहीतरी बाकी आहे. HR office ला सांगा.');
        });
        return;
      }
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

  Widget _ghost(String key, String en, String mr, VoidCallback? onTap) => SizedBox(
        height: 52,
        child: OutlinedButton(
          key: Key(key),
          style: OutlinedButton.styleFrom(side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          onPressed: onTap,
          child: Text(en, mr: mr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final miss = widget.missing;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(key: const Key('rf-sheet'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0), // (the sheet's own handle is above it)
            child: Text('Complete your record', mr: 'तुमची माहिती पूर्ण करा', style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w600, color: sk.ink)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
            child: m.Text(
                miss.isEmpty
                    ? _t('All details are complete. Press Submit and mark your attendance.', 'आता काही बाकी नाही – Submit दाबा आणि हजेरी लावा.')
                    : _t('Attendance cannot be marked until these details are filled. Fill them and press Submit. You can then punch in immediately.', 'हे भरल्याशिवाय हजेरी लागत नाही. भरा आणि Submit दाबा – लगेच Punch in करता येईल.'),
                key: const Key('rf-why'),
                style: TextStyle(fontSize: 14, height: 1.4, color: sk.muted)),
          ),
          if (miss.isNotEmpty)
            Container(
              key: const Key('rf-missing'),
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(color: fillOf(sk.blank), borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Icon(Icons.assignment_late_outlined, size: 20, color: sk.link),
                const SizedBox(width: 10),
                Expanded(child: m.Text(_t('Missing: ${missingWords(miss)}', 'बाकी: ${missingWords(miss)}'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink))),
              ]),
            ),
          if (_dob) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
              child: Text('Date of birth *', mr: 'जन्मतारीख *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton(
                key: const Key('rf-dob'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  alignment: Alignment.centerLeft,
                  side: BorderSide(color: dob == null ? sk.line : sk.link, width: dob == null ? 1 : 1.6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: busy ? null : _pick,
                child: Row(children: [
                  Icon(Icons.cake_outlined, size: 20, color: dob == null ? sk.faint : sk.link),
                  const SizedBox(width: 10),
                  Expanded(child: m.Text(dob == null ? _t('Select date (DD-MM-YYYY)', 'निवडा – DD-MM-YYYY') : _dmy(dob!), key: const Key('rf-dob-v'), style: TextStyle(fontSize: 16, fontWeight: dob == null ? FontWeight.w500 : FontWeight.w600, color: dob == null ? sk.faint : sk.ink))),
                  Icon(Icons.calendar_month_outlined, size: 20, color: sk.muted),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
              child: Text('As on your Aadhaar. You must be 18 or more on your joining date.', mr: 'Aadhaar वर आहे तशी. Joining च्या दिवशी वय 18 किंवा जास्त हवे.', style: TextStyle(fontSize: 13, color: sk.faint)),
            ),
          ],
          if (miss.contains('contact'))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: InfoLine(_t('The mobile number or e-mail you signed in with is added to your record automatically.', 'Mobile नंबर / e-mail: तुम्ही ज्याने sign in केले तोच तुमच्या माहितीत जोडला जाईल – टाईप करायचे नाही.'),
                  help: false, key: const Key('rf-contact')),
            ),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: InfoLine(err, bad: true, help: false, key: const Key('rf-err'))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(children: [
              Expanded(child: _ghost('rf-cancel', 'Cancel', 'रद्द', busy ? null : () => Navigator.of(context).pop(false))),
              const SizedBox(width: 12),
              Expanded(child: hrButton('Submit', 'Submit', key: const Key('rf-save'), busy: busy, onTap: _save)),
            ]),
          ),
        ]),
      ),
    );
  }
}
