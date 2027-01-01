/* SEND BACK WITH A QUESTION – THE APP'S SIDE (3.218.0, 15-12-2026 – his words: "approval jyache kadhe yet te return pn pathau shakte karan
 * vicharu shakte chatting kel sarke nantr approval and refuse kru shakte"; his pick "आधी Send back बनव, मग video").
 * rcl-hr `lib/sendback.js`: whoever may decide a leave / a request to set a day right NOW sends it back with a question – the same action
 * that decides it, the decision "back" (teamLeaveDecide, teamRegDecide: decision 'back'; wfDecide: back: true); it keeps waiting where it
 * was; the employee answers in My Requests (`myReqAnswer`); it may go to and fro; then Approve / Refuse as before.
 *   TalkView   – the questions and the answers as a chat, in their order (the server's `talk`; `ask` = the question that waits)
 *   talkLine   – one small line for a card: "Asked: … – waits for his answer" / "He answered: …"
 *   askSendBack – the approver's question (asked first: what happens after it); null = not sent
 *   AnswerBox  – My Requests: his answer to the question that waits
 * (3.250.0, 25-12-2026 – his words: "user la fkt 300 ch limite ahe … te limit nkoy unlimited kr kiti pn motha small message dila jau shakel doghan
 * kadhun") a message of ANY length, both sides: no limit in the two boxes, Enter = a new line; the server keeps it whole with its lines (over 20,000
 * letters it says so). On an approver's card (fold) a long one shows its beginning with "Read all"; opened: the whole of it.
 * Nothing here decides anything – the server's checks do. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/hr_look.dart' show hrCard;
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import '../ui/scope.dart';
import 'attend_reqs.dart' show HrAsk;
import 'hr_shell.dart' show hrAsk;
import 'messages.dart' show ChatFiles, FileHold, FilesRow;
import '../ui/tokens.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// India's time of an ISO moment: "15-12 13:43"
String _when(Object? at) {
  final d = DateTime.tryParse('${at ?? ''}');
  if (d == null) return '';
  final i = d.toUtc().add(const Duration(hours: 5, minutes: 30));
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(i.day)}-${two(i.month)} ${two(i.hour)}:${two(i.minute)}';
}

/// the requests whose question and answer take a photo / PDF (rcl-hr lib/sendback.js)
const kFileKinds = {'leave', 'regularize', 'outside_punch', 'special', 'bank', 'new_employee'};

List<Map> talkOf(Map q) => [for (final t in (q['talk'] as List? ?? const []).whereType<Map>()) t];
Map? askOf(Map q) => q['ask'] is Map ? q['ask'] as Map : null;

/// The questions and the answers of a request, as a chat. mine: the employee's own view ("You answered").
class TalkView extends StatelessWidget {
  const TalkView({super.key, required this.talk, this.ask, this.mine = false, this.fold = false});
  final List<Map> talk;
  final Map? ask;
  final bool mine;
  final bool fold; // a card of a list: the beginning of a long message, "Read all"

  @override
  Widget build(BuildContext context) {
    if (talk.isEmpty) return const SizedBox.shrink();
    final w = MediaQuery.sizeOf(context).width;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      for (final (i, t) in talk.indexed)
        Align(
          alignment: '${t['who']}' == 'asked' ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            key: Key('talk-$i'),
            constraints: BoxConstraints(maxWidth: w * .78),
            margin: const EdgeInsets.only(bottom: DS.s2),
            padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2),
            decoration: BoxDecoration(
              color: '${t['who']}' == 'asked' ? fillOf(sk.tint(C.gold, C.inset).$2) : fillOf(sk.tint(C.ink, C.inset).$2),
              borderRadius: BorderRadius.circular(DS.rCtl + 4),
              border: Border.all(color: '${t['who']}' == 'asked' ? C.line : C.line),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(
                [
                  '${t['who']}' == 'asked'
                      ? _t('${t['name'] ?? ''} asked', '${t['name'] ?? ''} यांनी विचारले')
                      : mine
                          ? _t('You answered', 'तुमचे उत्तर')
                          : _t('${t['name'] ?? ''} answered', '${t['name'] ?? ''} यांचे उत्तर'),
                  _when(t['at']),
                ].where((x) => x.trim().isNotEmpty).join(' · '),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: '${t['who']}' == 'asked' ? sk.tint(C.gold, C.inset).$1 : sk.tint(C.ink, C.inset).$1),
              ),
              const SizedBox(height: 2),
              _Note('${t['note'] ?? ''}', fold: fold, at: i),
              ChatFiles([for (final f in (t['files'] as List? ?? const []).whereType<Map>()) f]), // (3.265.0) a photo / PDF with it
            ]),
          ),
        ),
      if (ask != null)
        m.Text(mine ? _t('Your reply is needed.', 'याचे उत्तर तुम्ही द्यायचे आहे.') : _t('Waiting for the reply. You can still approve or reject.', 'त्याच्या उत्तराची वाट – तरीही मंजूर / नकार करू शकता.'),
            key: const Key('talk-wait'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.tint(C.gold, C.inset).$1)),
    ]);
  }
}

/// The words of one message – whole; on a card of a list a long one (10 lines or more) shows its beginning, "Read all" opens it there.
class _Note extends StatefulWidget {
  const _Note(this.text, {required this.fold, required this.at});
  final String text;
  final bool fold;
  final int at;
  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  bool all = false;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 14, color: sk.ink, height: 1.35);
    final long = widget.fold && (widget.text.length > 400 || '\n'.allMatches(widget.text).length >= 9);
    if (!long) return m.Text(widget.text, style: style);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      m.Text(widget.text, style: style, maxLines: all ? null : 8, overflow: all ? null : TextOverflow.ellipsis),
      TextButton(
        key: Key('talk-all-${widget.at}'),
        onPressed: () => setState(() => all = !all),
        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size(DS.ctl(), DS.ctl()), foregroundColor: sk.ink),
        child: m.Text(all ? _t('Show less', 'कमी दाखवा') : _t('Read all', 'पूर्ण वाचा'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, decoration: TextDecoration.underline)),
      ),
    ]);
  }
}

/// One small line for an approver's card – or nothing.
Widget talkLine(Map q, {Key? key}) {
  final a = askOf(q), t = talkOf(q), last = t.isEmpty ? null : t.last;
  if (a != null) {
    return Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(_t('Asked: “${a['note'] ?? ''}” – waits for his answer', 'विचारले: “${a['note'] ?? ''}” – उत्तराची वाट'), key: key, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.tint(C.gold, C.inset).$1, height: 1.35)));
  }
  if (last != null && '${last['who']}' == 'answered') {
    return Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(_t('He answered: “${last['note'] ?? ''}”', 'उत्तर: “${last['note'] ?? ''}”'), key: key, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.tint(C.ink, C.inset).$1, height: 1.35)));
  }
  return const SizedBox.shrink();
}

/// The approver's question – asked first what happens after it. null = not sent. [files]: a photo / PDF may go with it (the kinds whose question the server keeps by lib/sendback.js).
Future<String?> askSendBack(BuildContext context, String name, {bool files = true, bool colleagues = false}) async {
  // (3.274.0) [colleagues]: a new employee has no record yet – who started it or checked it before is asked, and answers in Approvals
  final whom = _t('the one who added or checked $name', '$name यांना ज्यांनी add केले / तपासले');
  final c = TextEditingController(), s = SessionScope.read(context), hold = FileHold((b) => hrAsk(s, b), s.api.hrFile);
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      scrollable: true, // the keyboard and a long question: the window scrolls, its buttons stay
      title: m.Text(colleagues ? _t('Ask $whom?', '$whom त्यांना प्रश्न विचारायचा?') : _t('Send back to $name with a question?', '$name यांना प्रश्न विचारून परत पाठवायचे?'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        m.Text(
          colleagues
              ? _t('They are told at once and any of them answers in Approvals. It keeps waiting with you – nothing is approved or refused by it.',
                  'त्यांना लगेच कळते आणि त्यांपैकी कोणीही Approvals मध्ये उत्तर देते. हे तुमच्याकडेच थांबलेले राहते – यातून काहीही मंजूर किंवा नाकारले जात नाही.')
              : _t('$name is told at once and answers in My Requests. It keeps waiting with you – nothing is approved or refused by it. His answer comes back to you; then approve, refuse or ask again.',
              '$name यांना लगेच कळते आणि ते "माझ्या विनंत्या" मध्ये उत्तर देतात. विनंती तुमच्याकडेच थांबते – मंजूर किंवा नकार होत नाही. उत्तर तुमच्याकडे येते; मग मंजूर, नकार किंवा परत विचारा.'),
          style: TextStyle(fontSize: 14, color: sk.muted, height: 1.4),
        ),
        const SizedBox(height: DS.s3),
        TextField(key: const Key('back-box'), controller: c, autofocus: true, minLines: 2, maxLines: 8, keyboardType: TextInputType.multiline, textInputAction: TextInputAction.newline, decoration: InputDecoration(hintText: _t('Your question', 'तुमचा प्रश्न'))),
        if (files) FilesRow(hold, button: true),
      ]),
      actions: [
        TextButton(key: const Key('back-no'), onPressed: () => Navigator.pop(d, false), child: const Text('Cancel', mr: 'रद्द')),
        ListenableBuilder(listenable: hold, builder: (_, __) => FilledButton(key: const Key('back-yes'), onPressed: hold.busy ? null : () => Navigator.pop(d, true), child: const Text('Send back', mr: 'परत पाठवा'))),
      ],
    ),
  );
  final v = c.text.trim();
  if (ok != true) return null;
  if (v.length < 3 && hold.files.isEmpty) {
    if (context.mounted) toast(context, _t('Write your question.', 'तुमचा प्रश्न लिहा.'), bad: true);
    return null;
  }
  return v + hold.lines;
}

/// My Requests: his answer to the question that waits. onSent(r): the server's answer (his requests again).
class AnswerBox extends StatefulWidget {
  const AnswerBox({super.key, required this.ask, required this.kind, required this.id, required this.asker, required this.onSent});
  final HrAsk ask;
  final String kind; // leave · regularize · outside_punch (3.240.0)
  final Object? id;
  final String asker;
  final void Function(Map<String, dynamic> r) onSent;
  @override
  State<AnswerBox> createState() => _AnswerBoxState();
}

class _AnswerBoxState extends State<AnswerBox> {
  final c = TextEditingController();
  bool busy = false;
  String err = '';
  late final FileHold hold = FileHold(widget.ask, (a, b, c) => SessionScope.read(context).api.hrFile(a, b, c));

  Future<void> _send() async {
    if (hold.busy) return;
    final v = c.text.trim();
    if (v.length < 2 && hold.files.isEmpty) {
      setState(() => err = _t('Write your answer first.', 'आधी उत्तर लिहा.'));
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({'action': 'myReqAnswer', 'kind': widget.kind, 'id': widget.id, 'text': v + hold.lines});
      if (!mounted) return;
      c.clear();
      hold.clear();
      setState(() => busy = false);
      toast(context, _t('Your answer is sent.', 'तुमचे उत्तर पाठवले.'));
      widget.onSent(r);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: DS.s2),
        TextField(
          key: const Key('answer-box'),
          controller: c,
          minLines: 2,
          maxLines: 12,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(labelText: _t('Your answer to ${widget.asker}', '${widget.asker} यांना तुमचे उत्तर'), border: OutlineInputBorder(borderRadius: BorderRadius.circular(DS.rCtl))),
        ),
        if (kFileKinds.contains(widget.kind)) Padding(padding: const EdgeInsets.symmetric(vertical: DS.s3), child: FilesRow(hold, button: true)),
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(key: const Key('answer-send'), onPressed: busy ? null : _send, style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl())), child: m.Text(busy ? _t('Sending…', 'पाठवत आहे…') : _t('Send answer', 'उत्तर पाठवा'))),
        ),
      ]);
}

/* (3.274.0, rcl-hr step 56 – his words: "Can't see the message and ask question back to the person") WHAT IS ASKED OF ME and has no card of its own: my emergency request and my bank change (on top of My
 * Requests), a new employee I started or checked (on top of Approvals) – rcl-hr myAsks; answered here (myReqAnswer), any of the people asked. An HR server of before: nothing is shown. */
class AsksForMe extends StatefulWidget {
  const AsksForMe({super.key, required this.ask, required this.newEmployee});
  final HrAsk ask;
  final bool newEmployee;
  @override
  State<AsksForMe> createState() => AsksForMeState();
}

class AsksForMeState extends State<AsksForMe> {
  List<Map> rows = const [];

  @override
  void initState() {
    super.initState();
    load();
  }

  void _take(Object? l) => setState(() => rows = [for (final q in (l as List? ?? const []).whereType<Map>()) if ((q['kind'] == 'new_employee') == widget.newEmployee && q['ask'] is Map) q]);

  Future<void> load() async {
    try {
      final r = await widget.ask({'action': 'myAsks'});
      if (mounted) _take(r['rows']);
    } catch (_) {/* an HR server of before, or not reached now: asked again when the page is read again */}
  }

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: hrCard(key: const Key('asks-for-me'), [
        m.Text(_t('A question for you', 'तुम्हाला एक प्रश्न'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
        for (final q in rows) ...[
          const SizedBox(height: DS.s3),
          m.Text('${q['title'] ?? ''} – ${q['text'] ?? ''}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink)),
          TalkView(key: Key('ask-talk-${q['id']}'), talk: talkOf(q), ask: askOf(q), mine: true),
          AnswerBox(key: Key('ask-answer-${q['id']}'), ask: widget.ask, kind: '${q['kind']}', id: q['id'], asker: '${(q['ask'] as Map)['name'] ?? ''}', onSent: (r) => r['asks'] is List ? _take(r['asks']) : load()),
        ],
      ]),
    );
  }
}
