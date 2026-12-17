/* (3.232.0 – his words of 17-12-2026: "ATTENDANCE SIGN IN OUT LA KAY PROBLEM AAHE KONTE DETAIL MISSING AAHE TE EMPLOYEE SWATAA FILL KREL LAGECH APP
 * SIGN IN OUT CHALU"; his answer for what only the HR office can put right: "'HR ला कळवा' button – HR ला लगेच notification")
 * WHY IN / OUT CANNOT BE MARKED – HR Home's grey circle pressed. Every reason, each with what he can do himself:
 *   – his record not complete (rcl-hr myAttend `missing`) → "Fill now" (record_fix.dart – he fills it, IN / OUT at once);
 *   – not complete and the server did not say what (a server of before) → the HR office, said;
 *   – tied to another phone → "Tell HR" (rcl-hr `myAskHr` kind 'phone': the HR Admins of his site are told at once);
 *   – no work place → "Tell HR" (kind 'place').
 * "Tell HR" is once a day for each kind (the server's); pressed again the same day: "HR was told today at …". Nothing of his record changes by
 * it. The Attendance page carries the same button under the same two red lines (TellHr). */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/api.dart' show ApiError;
import '../core/attend.dart' show AttendKit, indiaTime;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/theme.dart' show C;
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'record_fix.dart' show missingWords, recordMissing;

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// What stops his IN / OUT that the grey circle can say: 'record' (he fills it), 'office' (his record – the server did not say what),
/// 'phone' (another phone), 'place' (no work place). Empty: nothing of these (the Attendance page says the rest).
List<String> stopReasons(Map? day) => day == null
    ? const []
    : [
        if (day['may'] == false) recordMissing(day) != null ? 'record' : 'office',
        if ('${day['phone'] ?? ''}' == 'other') 'phone',
        if ((day['places'] as List? ?? const []).isEmpty) 'place',
      ];

/// The sheet. Returns 'fill' (he chose to fill his record), 'open' (the Attendance page) or null.
Future<String?> whyStop(BuildContext context, {required HrAsk ask, required Map day}) => showSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => _WhyStop(ask: ask, day: day),
    );

class _WhyStop extends StatelessWidget {
  const _WhyStop({required this.ask, required this.day});
  final HrAsk ask;
  final Map day;

  Widget _reason(String key, IconData icon, String title, String text, Widget? act) {
    final red = sk.tint(C.red, C.redSoft);
    return Container(
        key: Key('ws-$key'),
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(18), border: Border.all(color: sk.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: red.$2, shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: red.$1),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                m.Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink, height: 1.3)),
                const SizedBox(height: 3),
                m.Text(text, style: TextStyle(fontSize: 13.5, height: 1.4, color: sk.muted)),
              ]),
            ),
          ]),
          if (act != null) ...[const SizedBox(height: 10), act],
        ]),
      );
  }

  @override
  Widget build(BuildContext context) {
    final why = stopReasons(day), miss = recordMissing(day) ?? const <String>[];
    return SingleChildScrollView(
      child: Column(key: const Key('ws-sheet'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          child: Text('Why IN / OUT cannot be marked', mr: 'हजेरी का लागत नाही', style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: sk.ink)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
          child: m.Text(
              why.length == 1 ? _t('One thing stops it – here is what to do.', 'एक गोष्ट अडवते आहे – काय करायचे ते इथे आहे.') : _t('${why.length} things stop it – here is what to do for each.', '${why.length} गोष्टी अडवत आहेत – प्रत्येकासाठी काय करायचे ते इथे आहे.'),
              style: TextStyle(fontSize: 13.5, height: 1.4, color: sk.muted)),
        ),
        for (final r in why)
          switch (r) {
            'record' => _reason(
                'record',
                Icons.badge_outlined,
                _t('Your record is not complete', 'तुमची माहिती अपूर्ण आहे'),
                _t('Missing: ${missingWords(miss)}. Fill it yourself – you can punch in at once.', 'बाकी: ${missingWords(miss)}. ती तुम्ही स्वतः भरा – लगेच Punch in करता येईल.'),
                hrButton('Fill now', 'आता भरा', key: const Key('ws-fill'), onTap: () => Navigator.of(context).pop('fill'))),
            'office' => _reason('office', Icons.badge_outlined, _t('Your record is not complete', 'तुमची माहिती अपूर्ण आहे'),
                _t('Date of birth, e-mail or mobile number is missing – the HR office fills it.', 'जन्मतारीख, e-mail किंवा mobile नंबर बाकी आहे – HR office ते भरेल.'), null),
            'phone' => _reason(
                'phone',
                Icons.phonelink_lock_rounded,
                _t('Tied to another phone', 'दुसऱ्या phone ला बांधलेली'),
                _t('Your attendance is tied to another phone${'${day['phone_model'] ?? ''}'.isEmpty ? '' : ' (${day['phone_model']})'}. Only the HR office can release it – then this phone will work.', 'तुमची हजेरी दुसऱ्या phone ला बांधलेली आहे${'${day['phone_model'] ?? ''}'.isEmpty ? '' : ' (${day['phone_model']})'}. फक्त HR office तो सोडू शकते – मग हा phone चालेल.'),
                TellHr(ask: ask, kind: 'phone')),
            _ => _reason('place', Icons.location_off_outlined, _t('No work place given', 'Work place दिलेले नाही'),
                _t('No work place is set for you yet. Only the HR office can give you one.', 'तुमच्यासाठी अजून work place ठरवलेले नाही. फक्त HR office ते देऊ शकते.'), TellHr(ask: ask, kind: 'place')),
          },
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              key: const Key('ws-att'),
              style: OutlinedButton.styleFrom(side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: () => Navigator.of(context).pop('open'),
              child: Text('Open Attendance', mr: 'Attendance उघडा', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// "Tell HR" – the HR Admins of his site are told at once what stops him ([kind] 'phone' | 'place'); once a day for each kind.
class TellHr extends StatefulWidget {
  const TellHr({super.key, required this.ask, required this.kind});
  final HrAsk ask;
  final String kind;
  @override
  State<TellHr> createState() => _TellHrState();
}

class _TellHrState extends State<TellHr> {
  bool busy = false;
  String done = '', err = '';

  Future<void> _tell() async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      // the server looks at his day as myAttend does (this phone, its id) – it is told only while it is really so
      final info = await AttendKit.kit.info();
      final r = await widget.ask({'action': 'myAskHr', 'kind': widget.kind, 'device_id': info['id'], if (info['hw'] != null) 'hw': info['hw']});
      if (!mounted) return;
      final at = ampm(indiaTime('${r['at'] ?? ''}'));
      setState(() {
        busy = false;
        done = r['again'] == true
            ? _t('HR was told today${at.isEmpty ? '' : ' at $at'} – they will put it right.', 'HR ला आज${at.isEmpty ? '' : ' $at ला'} कळवले आहे – ते दुरुस्त करतील.')
            : _t('HR has been told – they will put it right.', 'HR ला कळवले – ते दुरुस्त करतील.');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        err = e is ApiError && e.code == 'notso' ? '${e.message} ${_t('Pull the page down to read it again.', 'पान खाली ओढून पुन्हा वाचा.')}' : errText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.kind;
    if (done.isNotEmpty) {
      return Row(key: Key('tell-hr-done-$k'), children: [
        Icon(Icons.check_circle_rounded, size: 18, color: sk.tint(C.green, C.greenSoft).$1),
        const SizedBox(width: 8),
        Expanded(child: m.Text(done, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.ink, height: 1.35))),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      hrButton('Tell HR', 'HR ला कळवा', key: Key('tell-hr-$k'), onTap: busy ? null : _tell, busy: busy),
      if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: m.Text(err, key: Key('tell-hr-err-$k'), style: TextStyle(fontSize: 13, color: sk.tint(C.red, C.redSoft).$1, height: 1.35))),
    ]);
  }
}
