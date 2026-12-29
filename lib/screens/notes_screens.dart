/* (3.196.0, his brief "SKETCHLINE LION – FINAL PRODUCTION UPGRADE" §4, §5, §9, §10) THE APP'S NOTIFICATION SCREENS – the one engine of
 * the Portal (its step 24; core/notes.dart):
 *   NotesScreen      the Notification Centre – All · Unread · Important · Action required · Read · Archived, by module, search, by date;
 *                    a tap opens its exact place (read only when that place opened); Mark read / unread, Archive, Clear one; Mark all
 *                    as read; Clear read (what still waits stays); pages of 30; without network the copy kept on the phone (said so)
 *   NoteWaitCard     the Pending Action Centre on Home: what waits for him (urgent first), per module; hidden when nothing waits
 *   NoteHealthScreen the Notification Health Centre – each setting VERIFIED (read from Android now) or NOT INSPECTABLE (Android does
 *                    not let an app read it), never shown as fine when it was not read; Fix, Android settings, Refresh, Send test,
 *                    Troubleshoot
 *   NoteSetupScreen  (3.197.0) the set-up – one step at a time, only what this phone still needs (allow notifications, the urgent
 *                    channels, the background, the battery on the makers that stop apps, the maker's auto-start, Google Play's automatic
 *                    updates, a test that must REACH this phone) – opened by itself, never from a menu
 *   (3.197.0 – his words: "app madhe notification setting nawach tab deu nako … kuthe nahi disnar") the Health Centre has NO way in from
 *   the app any more (Me, HR Me, the Notification Centre's menu): the app asks what it needs itself
 * Only the notification permission is asked; every other setting is the person's own, opened in Android's own pages. */
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:url_launcher/url_launcher.dart';

import '../core/alerts.dart';
import '../core/api.dart' show ApiError;
import '../core/ds.dart';
import '../core/lang.dart' show Lang;
import '../core/note_kit.dart';
import '../core/notes.dart';
import '../core/play_update.dart' show onPlay, kPlayPage, PlayKit;
import '../core/push.dart' show PushTap;
import '../core/scan_link.dart';
import '../core/update.dart' show appVersion;
import '../ui/hr_look.dart' show countBadge, hrInput;
import '../ui/hr_skin.dart';
import '../ui/royal.dart';
import '../ui/royal_kit.dart';
import '../ui/theme.dart' show royal;
import '../ui/t.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import '../ui/skeleton.dart';
import '../core/net.dart' show w3;
import 'attend_reqs.dart' show HrAsk;
import 'hr_office.dart' show askRejectReason;
import 'pop_cards.dart' show decideBody, stepOf;
import 'req_talk.dart' show askSendBack;

String _t(String en, String mr) => Lang.i.pair(en, mr);
const _pri = {
  'urgent': ('Urgent', 'तातडीचे', C.red, C.redSoft),
  'approval': ('Approval', 'मंजुरी', C.amber, C.amberSoft),
  'task': ('Task', 'काम', C.blue, C.blueSoft),
  'reminder': ('Reminder', 'आठवण', C.purple, C.purpleSoft),
  'general': ('Update', 'माहिती', C.slate, C.slateSoft),
  'announce': ('Announcement', 'घोषणा', C.greenDark, C.greenSoft),
};
String _when(DateTime d) {
  final n = DateTime.now(), p = (int x) => x.toString().padLeft(2, '0');
  final hm = '${p(d.hour)}:${p(d.minute)}';
  return d.year == n.year && d.month == n.month && d.day == n.day ? hm : '${p(d.day)}-${p(d.month)} $hm';
}

/// Opens where a notification belongs – the same way as a pressed notification (screens/scan_link_layer.dart): signed in, its site, its
/// module, its page; "read" there only after it opened.
void noteOpen(NoteItem n) {
  final r = n.route;
  ScanLink.i.open(PushTap('n', '${r['site'] ?? n.site}', id: '${r['id'] ?? ''}', m: '${r['m'] ?? n.module}', p: '${r['p'] ?? ''}', nid: n.id, ev: n.event));
}

const _goldLine = Color(0xFFEDE3CB);

/// (3.269.0) What a notification is about, in one word – the tag on its card and what the choices on top go by (req · task · leave · pay).
({String group, String en, String mr, String hi}) noteKind(NoteItem n) {
  final e = n.event, p = '${n.route['p'] ?? ''}';
  if (n.module != 'hr') return (group: n.pending ? 'req' : '', en: noteModule(n.module), mr: noteModule(n.module), hi: noteModule(n.module));
  if (p == 'chat') return (group: 'task', en: 'Chat', mr: 'Chat', hi: 'Chat');
  if (e.startsWith('work') || p == 'work') return (group: 'task', en: 'Task', mr: 'काम', hi: 'काम');
  if (e.contains('regularize') || e.contains('late_correction')) return (group: 'req', en: 'Regularization', mr: 'Regularization', hi: 'Regularization');
  if (e.contains('outside')) return (group: 'req', en: 'Punch from outside', mr: 'बाहेरून हजेरी', hi: 'बाहर से हाज़िरी');
  if (e.contains('leave') || p == 'leave') return (group: 'leave', en: 'Leave', mr: 'रजा', hi: 'छुट्टी');
  return switch (p) {
    'slip' => (group: 'pay', en: 'Salary', mr: 'पगार', hi: 'वेतन'),
    'loan' => (group: 'pay', en: 'Loan', mr: 'Loan', hi: 'Loan'),
    'documents' => (group: '', en: 'Document', mr: 'कागदपत्र', hi: 'कागज़ात'),
    'policies' => (group: '', en: 'Policy', mr: 'Policy', hi: 'Policy'),
    'assets' => (group: '', en: 'Asset', mr: 'Asset', hi: 'Asset'),
    'bday' => (group: '', en: 'Birthday', mr: 'वाढदिवस', hi: 'जन्मदिन'),
    'team' => (group: '', en: 'My team', mr: 'माझी टीम', hi: 'मेरी टीम'),
    'attendance' || 'alerts' || 'mark' => (group: '', en: 'Attendance', mr: 'हजेरी', hi: 'हाज़िरी'),
    'approvals' => (group: 'req', en: 'Request', mr: 'विनंती', hi: 'अनुरोध'),
    _ => (group: n.pending ? 'req' : '', en: 'Notice', mr: 'सूचना', hi: 'सूचना'),
  };
}

/// the sign of a notification: what it is about (HR's), else its module's own
IconData noteSign(NoteItem n) {
  if (n.module == 'hr') {
    final e = n.event, p = '${n.route['p'] ?? ''}';
    if (p == 'chat') return Icons.forum_rounded;
    if (e.contains('regularize')) return Icons.edit_calendar_rounded;
    if (e.contains('outside')) return Icons.where_to_vote_rounded;
    if (e.startsWith('work') || p == 'work') return e == 'work_task_done' ? Icons.assignment_turned_in_rounded : Icons.task_alt_rounded;
    if (e.contains('leave') || p == 'leave') return Icons.event_available_rounded;
    return switch (p) {
      'slip' || 'loan' => Icons.payments_rounded,
      'documents' => Icons.folder_rounded,
      'policies' => Icons.policy_rounded,
      'assets' => Icons.inventory_2_rounded,
      'bday' => Icons.cake_rounded,
      'team' => Icons.groups_rounded,
      'attendance' || 'alerts' => Icons.calendar_month_rounded,
      'approvals' => Icons.fact_check_rounded,
      _ => Icons.badge_rounded,
    };
  }
  return switch (n.module) {
    'mechanical' => Icons.local_shipping_rounded,
    'store' => Icons.inventory_2_rounded,
    'purchase' => Icons.shopping_cart_rounded,
    'engineering' => Icons.engineering_rounded,
    _ => Icons.notifications_rounded,
  };
}

Widget _tag(String text, Color fg, Color bg, {Key? key}) => Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
    child: m.Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: fg)));

/* ---------------- the Notification Centre ---------------- */
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key, this.filter = 'all', this.ask});
  final String filter;

  /// (3.269.0) HR's questions – a request that waits is decided right on its card; null = "Review" opens its page
  final HrAsk? ask;
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

/* (3.269.0, 29-12-2026 – his words: "notification madhe … konti read konti unread konti action asle te samjat nahi"; his approved picture 17) three parts, always in this order: YOUR ACTION NEEDED (a request is decided on its card:
 * Approve · Ask · Reject – the same actions and checks as on the Approvals page) · NEW, ONLY TO READ (Mark all read) · ALREADY READ (grey, small, two ticks; Clear all → History). New = a white card, a gold edge, a red dot. On top:
 * All · Requests · Tasks · Leave · Salary. "Older notifications" = what he cleared (History). This replaces the two tabs and the chips of 3.267.0. */
/* (3.267.0, 29-12-2026 – his words: "notification bell ico war click kel ki te design khup simple aahe tyaal pn royal feel de"; his approved picture Final_11) the page behind the bell: the royal head with its gold bell, two parts,
 * All · To act · Unread, the days in the royal letters, a round sign on every card (gold – its work waits for him; a gold edge – new), Review / Open task and Later on the card, a swipe to clear, History in weeks and months.
 * Held down: read / unread / archive / clear. What each does is as before. */
class _NotesScreenState extends State<NotesScreen> {
  late String filter = widget.filter;
  String module = '', q = '', err = '';
  List<NoteItem> rows = [];
  String? next;
  bool more = false, loading = true, saved = false, finding = false;
  String kind = 'all'; // all · req · task · leave · pay
  List<Map> steps = const []; // the requests that wait for him (rcl-hr `wfMine`) – for their buttons
  final Map<String, String> busy = {}; // a card that is being decided
  Timer? _typing;

  @override
  void initState() {
    super.initState();
    Notes.i.changed.addListener(_reload);
    _load();
  }

  @override
  void dispose() {
    Notes.i.changed.removeListener(_reload);
    _typing?.cancel();
    super.dispose();
  }

  void _reload() => _load();

  Future<void> _load({bool older = false}) async {
    if (!older) setState(() => loading = rows.isEmpty);
    try {
      final first = !older && filter == 'all' && q.isEmpty && module.isEmpty;
      // the work that waits is on top however old it is
      final (r, w) = await (Notes.i.list(filter: filter, module: module, q: q, before: older ? next : null), first && Notes.i.pending > 0 ? Notes.i.list(filter: 'action').then<List<NoteItem>>((x) => x.rows).catchError((Object _) => const <NoteItem>[]) : Future.value(const <NoteItem>[])).wait;
      if (!mounted) return;
      final have = {for (final n in r.rows) n.id};
      setState(() {
        rows = older ? [...rows, ...r.rows.where((n) => rows.every((o) => o.id != n.id))] : [...r.rows, ...w.where((n) => !have.contains(n.id))];
        next = r.next;
        more = r.more;
        saved = r.saved;
        loading = false;
        err = '';
      });
      unawaited(_steps());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        err = e is ApiError && e.code == 'step24' ? _t('Notifications start after the Portal\'s update.', 'Portal चे update झाल्यावर सूचना सुरू होतील.') : errText(e);
      });
    }
  }

  // the requests themselves – only when a card is about one; a fault: its card says "Review" as before
  Future<void> _steps() async {
    final ask = widget.ask;
    if (ask == null || !rows.any((n) => n.pending && n.module == 'hr' && '${n.route['p'] ?? ''}' == 'approvals')) return;
    try {
      final r = await ask({'action': 'wfMine'});
      if (mounted) setState(() => steps = [for (final x in (r['rows'] as List? ?? const []).whereType<Map>()) x]);
    } catch (_) {/* (Review) */}
  }

  Future<void> _decide(NoteItem n, Map q, String src, String how) async {
    if (busy.isNotEmpty) return;
    var note = '';
    if (how != 'yes') {
      final r = how == 'ask' ? await askSendBack(context, '${q['name'] ?? ''}') : await askRejectReason(context);
      if (r == null || !mounted) return;
      note = r;
    }
    setState(() => busy[n.id] = how);
    try {
      await widget.ask!(decideBody(q, src, how, note));
      unawaited(Notes.i.opened(n.id).catchError((Object _) {}));
      if (!mounted) return;
      toast(context, how == 'ask' ? _t('Your question is sent.', 'तुमचा प्रश्न पाठवला.') : how == 'yes' ? _t('Approved.', 'मंजूर.') : _t('Rejected.', 'नाकारले.'));
      setState(() => rows = [for (final r in rows) if (r.id != n.id) r]);
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    } finally {
      if (mounted) setState(busy.clear);
    }
  }

  Future<void> _act(String action, [List<String> ids = const []]) async {
    try {
      await Notes.i.act(action, ids);
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  // (3.232.0 – his words of 17-12-2026: "NOTIFICATION YETAT BUT TI EKA KHALI EK DISATACH RAHTAT CLEAR CHA OPTON DE ANI HA NOTIFICATIION HISTRY HE EK
  // TAB BANW … CLEAR KEL KI HISTRY AMDEH SAVE ASTIL … NOTIFICATION WAR CLICK KEL KI TE KAY KASHYA RELATED AAHE TE OEPN HOYLA HAW") two tabs –
  // Notifications · History (what he cleared, kept by the Portal); a Clear on every row but the work that still waits for him; Clear all
  bool get _history => filter == 'history';

  /// "Clear all" beside Already read (3.269.0): what is read goes to History – never the work that waits for him.
  Future<void> _clearRead() async {
    await _act('clearRead');
    if (mounted) toast(context, _t('Cleared. They are in Older notifications.', 'काढल्या. त्या जुन्या सूचनांमध्ये आहेत.'));
  }

  /// One that asks for his action: asked first (true = clear it).
  Future<bool> _sure(NoteItem n) async => !n.pending ||
      await ask(context, _t('Clear this notification?', 'ही सूचना काढायची?'),
          _t('It needs your action. That work stays in Approvals and My tasks; only the notification moves to History.', 'यावर तुमची कृती हवी आहे. ते काम Approvals / For my approval मध्ये राहील, निर्णय होत नाही – फक्त सूचना History मध्ये जाईल.'));

  Future<void> _clear(NoteItem n) async {
    if (!await _sure(n)) return;
    await _act('clear', [n.id]);
  }

  // a swipe: gone from the list at once, then the Portal is told; a fault – said, and the list read again
  Future<void> _swiped(NoteItem n) async {
    setState(() => rows = [for (final r in rows) if (r.id != n.id) r]);
    try {
      await Notes.i.act('clear', [n.id]);
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
      await _load();
    }
  }

  void _part(String k) {
    if ((k == 'history') == _history) return;
    setState(() {
      filter = k == 'history' ? 'history' : 'all';
      q = module = '';
      finding = false;
      kind = 'all';
      rows = [];
    });
    _load();
  }

  void _open(NoteItem n) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    noteOpen(n);
  }

  // held down: the rest of what can be done with one
  Future<void> _more(NoteItem n) async {
    final a = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      builder: (c) {
        Widget one(String k, IconData icon, String t) => ListTile(key: Key('note-do-$k'), leading: Icon(icon, color: waitInk()), title: m.Text(t, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)), onTap: () => Navigator.of(c).pop(k));
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (n.unread) one('read', Icons.drafts_rounded, _t('Mark as read', 'वाचले म्हणून खूण')) else if (!n.archived) one('unread', Icons.mark_email_unread_rounded, _t('Mark as unread', 'न वाचलेले करा')),
          one('clear', Icons.archive_rounded, _t('Clear', 'काढा')),
          const SizedBox(height: DS.s3),
        ]);
      },
    );
    if (a == null || !mounted) return;
    a == 'clear' ? await _clear(n) : await _act(a, [n.id]);
  }

  Widget _row(NoteItem n, {bool first = false}) {
    if (_history) return _card(n);
    final small = !n.pending && !n.unread, card = small ? _read(n, first) : _new(n);
    Widget under(Alignment a) => Container(
          alignment: a,
          margin: EdgeInsets.only(bottom: small ? 0 : DS.s3),
          padding: const EdgeInsets.symmetric(horizontal: DS.s5),
          decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue, borderRadius: BorderRadius.circular(small ? 0 : 20)),
          child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.archive_rounded, size: 22, color: Royal.gold), m.Text(_t('Clear', 'काढा'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Royal.gold))]),
        );
    return Dismissible(
      key: Key('note-swipe-${n.id}'),
      background: under(Alignment.centerLeft),
      secondaryBackground: under(Alignment.centerRight),
      confirmDismiss: (_) => _sure(n),
      onDismissed: (_) => _swiped(n),
      child: card,
    );
  }

  Widget _card(NoteItem n) {
    final hist = _history, cleared = n.cleared;
    final body = [n.body, if (hist && cleared != null) _t('Cleared ${_whenDay(cleared)}', 'काढली ${_whenDay(cleared)}')].where((x) => x.isNotEmpty).join(hist && n.body.isNotEmpty && !n.body.trimRight().endsWith('.') ? '. ' : ' ');
    return Semantics(
      button: true,
      child: Container(
        key: Key('note-${n.id}'),
        margin: const EdgeInsets.only(bottom: DS.s2 + 2),
        clipBehavior: Clip.antiAlias,
        decoration: hist ? BoxDecoration(color: sk.dark ? const Color(0xFF19191C) : const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(22), border: Border.all(color: sk.cardLine ?? _goldLine)) : sk.box(radius: 22),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => _open(n),
            onLongPress: hist ? null : () => _more(n),
            child: DecoratedBox(
              decoration: const BoxDecoration(border: Border(left: BorderSide(color: Colors.transparent, width: 5))),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(DS.s2 + 1, DS.s3, DS.s3 + 2, DS.s3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  rkMedal(noteSign(n), size: 48),
                  const SizedBox(width: DS.s3),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: m.Text(n.title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: hist ? sk.muted : sk.ink, height: 1.3))),
                        const SizedBox(width: DS.s2),
                        Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(hist ? _short(n.at) : _hm(n.at), style: TextStyle(fontSize: 11.8, color: sk.muted))),
                      ]),
                      if (body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(body, key: hist ? Key('note-cleared-${n.id}') : null, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.4))),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---- (3.269.0) a new one: white, a gold edge, its kind, a red dot; its buttons when it needs him
  Widget _new(NoteItem n) {
    final k = noteKind(n), act = n.pending, task = k.group == 'task', step = act && widget.ask != null ? stepOf(steps, '${n.route['id'] ?? ''}') : null, b = busy[n.id] ?? '', free = busy.isEmpty;
    return Semantics(
      button: true,
      child: Container(
        key: Key('note-${n.id}'),
        margin: const EdgeInsets.only(bottom: DS.s3),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: sk.dark ? const Color(0x8CC8A664) : const Color(0xFFDDB65A), width: 1.3), boxShadow: sk.shadow),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => _open(n),
            onLongPress: () => _more(n),
            child: Padding(
              padding: const EdgeInsets.all(DS.s3 + 1),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(13)), child: Icon(noteSign(n), size: 23, color: Sk.goldInk)),
                const SizedBox(width: DS.s3),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      Expanded(child: Align(alignment: Alignment.centerLeft, child: _tag(w3(k.en, k.mr, k.hi), sk.dark ? sk.link : const Color(0xFF1B2F7A), sk.dark ? const Color(0x1FFFFFFF) : const Color(0xFFDDE4F6)))),
                      m.Text(_time(n.at), style: TextStyle(fontSize: 12.5, color: sk.muted)),
                      if (n.unread) Container(key: Key('note-dot-${n.id}'), width: 9, height: 9, margin: const EdgeInsets.only(left: 7), decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFD93025))),
                    ]),
                    const SizedBox(height: 5),
                    m.Text(n.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3)),
                    if (n.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: m.Text(n.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: sk.muted, height: 1.4))),
                    if (act)
                      Padding(
                        key: Key('note-act-${n.id}'),
                        padding: const EdgeInsets.only(top: DS.s3),
                        child: Row(children: [
                          if (step != null) ...[
                            Expanded(child: rkButton(_t('Approve', 'मंजूर'), key: Key('note-yes-${n.id}'), height: 42, size: 13.5, busy: b == 'yes', onTap: free ? () => _decide(n, step.$1, step.$2, 'yes') : null)),
                            const SizedBox(width: DS.s2),
                            Expanded(child: rkButton(_t('Ask', 'विचारा'), key: Key('note-ask-${n.id}'), kind: RK.line, height: 42, size: 13.5, busy: b == 'ask', onTap: free ? () => _decide(n, step.$1, step.$2, 'ask') : null)),
                            const SizedBox(width: DS.s2),
                            Expanded(child: rkButton(_t('Reject', 'नाकारा'), key: Key('note-no-${n.id}'), kind: RK.red, height: 42, size: 13.5, busy: b == 'no', onTap: free ? () => _decide(n, step.$1, step.$2, 'no') : null)),
                          ] else ...[
                            Expanded(child: rkButton(task ? _t('Open task', 'काम उघडा') : _t('Review', 'तपासा'), key: Key('note-go-${n.id}'), height: 42, size: 13.5, onTap: () => _open(n))),
                            const SizedBox(width: DS.s2),
                            Expanded(child: n.unread ? rkButton(_t('Later', 'नंतर'), key: Key('note-later-${n.id}'), kind: RK.line, height: 42, size: 13.5, onTap: () => _act('read', [n.id])) : const SizedBox.shrink()),
                          ],
                        ]),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  // ---- (3.269.0) already read: grey, small, two ticks
  Widget _read(NoteItem n, bool first) {
    final k = noteKind(n);
    return Material(
      key: Key('note-${n.id}'),
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => _open(n),
        onLongPress: () => _more(n),
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: sk.hair))),
          padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 1, vertical: DS.s3 - 1),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 34, height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: sk.dark ? const Color(0x14FFFFFF) : const Color(0xFFE2E6F0), borderRadius: BorderRadius.circular(10)), child: Icon(noteSign(n), size: 18, color: sk.muted)),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text(n.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: sk.muted, height: 1.3)),
                const SizedBox(height: 1),
                m.Text('${w3(k.en, k.mr, k.hi)}, ${_time(n.at)}', style: TextStyle(fontSize: 12, color: sk.faint)),
              ]),
            ),
            const SizedBox(width: DS.s2),
            Icon(Icons.done_all_rounded, size: 18, color: sk.faint, semanticLabel: _t('Read', 'वाचले')),
          ]),
        ),
      ),
    );
  }

  String _time(DateTime d) => switch (_ago(d)) { <= 0 => _hm(d), 1 => _t('Yesterday', 'काल'), _ => _short(d) };

  Widget _part3(String key, String t, int n, Color c, {String? act, VoidCallback? go}) => Padding(
        padding: const EdgeInsets.fromLTRB(2, DS.s3, 2, DS.s2 + 1),
        child: Row(children: [
          Expanded(child: Row(children: [Flexible(child: m.Text(t, key: Key(key), style: royal(16.5, sk.ink))), const SizedBox(width: DS.s2 + 1), countBadge(n, key: Key('$key-n'), color: c)])),
          if (act != null) TextButton(key: Key('$key-do'), onPressed: go, child: m.Text(act, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: waitInk()))),
        ]),
      );

  List<Widget> _parts() {
    final l = [for (final n in rows) if (kind == 'all' || noteKind(n).group == kind || kind == 'req' && n.pending && noteKind(n).group != 'task') n];
    final act = [for (final n in l) if (n.pending) n]..sort((a, b) => a.rank != b.rank ? a.rank - b.rank : b.at.compareTo(a.at)), fresh = [for (final n in l) if (!n.pending && n.unread) n], read = [for (final n in l) if (!n.pending && !n.unread) n];
    final whole = kind == 'all' && q.isEmpty && module.isEmpty, un = whole && more ? math.max(fresh.length, Notes.i.unread - act.where((n) => n.unread).length) : fresh.length;
    return [
      if (act.isEmpty && fresh.isEmpty && whole && rows.isNotEmpty)
        Container(
          key: const Key('notes-done'),
          margin: const EdgeInsets.only(top: DS.s3),
          padding: const EdgeInsets.all(DS.s4),
          decoration: BoxDecoration(color: sk.dark ? sk.card : const Color(0xFFEEF2FB), borderRadius: BorderRadius.circular(20), border: Border.all(color: sk.cardLine ?? const Color(0xFFD5DDF0))),
          child: Row(children: [
            Icon(Icons.verified_rounded, size: 34, color: sk.dark ? Royal.goldDark : const Color(0xFF1B2F7A)),
            const SizedBox(width: DS.s3),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(_t('You have read everything', 'तुम्ही सगळे वाचले'), style: royal(16, sk.ink)), m.Text(_t('Nothing needs your action now.', 'आता कशावरही तुमची कृती नको.'), style: TextStyle(fontSize: 13.5, color: sk.muted))])),
          ]),
        ),
      if (act.isNotEmpty) ...[_part3('notes-act', _t('Your action needed', 'तुमची कृती हवी'), act.length, const Color(0xFFC62B1F)), for (final n in act) _row(n)],
      if (fresh.isNotEmpty) ...[_part3('notes-new', _t('New, only to read', 'नवीन, फक्त वाचण्यासाठी'), un, const Color(0xFF1B2F7A), act: _t('Mark all read', 'सगळे वाचले'), go: () => _act('readAll')), for (final n in fresh) _row(n)],
      if (read.isNotEmpty) ...[
        _part3('notes-read', _t('Already read', 'आधीच वाचलेले'), read.length, const Color(0xFF7D87A0), act: kind == 'all' && q.isEmpty ? _t('Clear all', 'सगळ्या काढा') : null, go: _clearRead),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: sk.dark ? const Color(0xFF19191C) : const Color(0xFFEBEEF6), borderRadius: BorderRadius.circular(20)),
          child: Column(children: [for (final (i, n) in read.indexed) _row(n, first: i == 0)]),
        ),
      ],
      if (rows.isNotEmpty && l.isEmpty) Padding(padding: const EdgeInsets.only(top: DS.s4), child: InfoLine(_t('Nothing of this kind.', 'या प्रकारचे काही नाही.'), key: const Key('notes-nokind'))),
    ];
  }

  static const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  String _short(DateTime d) => '${d.day} ${_mon[d.month - 1]}${d.year == DateTime.now().year ? '' : ' ${d.year}'}';
  int _ago(DateTime d) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  }

  String _whenDay(DateTime d) => switch (_ago(d)) { 0 => _t('today, ${_hm(d)}', 'आज ${_hm(d)}'), 1 => _t('yesterday, ${_hm(d)}', 'काल ${_hm(d)}'), _ => _short(d) };
  String _head(NoteItem x) {
    final d = _history ? x.cleared ?? x.at : x.at, a = _ago(d), n = DateTime.now();
    if (!_history) return a <= 0 ? _t('Today', 'आज') : a == 1 ? _t('Yesterday', 'काल') : _short(d);
    if (a < 7) return _t('This week', 'या आठवड्यात');
    if (d.year == n.year && d.month == n.month) return _t('Earlier this month', 'या महिन्यात आधी');
    return '${_mon[d.month - 1]} ${d.year}';
  }

  Widget _find() => TextField(
        key: const Key('notes-q'),
        autofocus: !_history,
        decoration: hrInput(hint: _history ? _t('Search in history', 'History मध्ये शोधा') : _t('Search', 'शोधा')).copyWith(
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: PopupMenuButton<String>(
            key: const Key('notes-mod'),
            icon: Icon(Icons.tune_rounded, color: module.isEmpty ? sk.ink : waitInk()),
            tooltip: _t('Module', 'Module'),
            onSelected: (v) {
              setState(() => module = v == '-' ? '' : v);
              _load();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: '-', child: Text('Every module', mr: 'सर्व modules')),
              for (final k in const ['hr', 'mechanical', 'store', 'purchase', 'engineering', 'portal']) PopupMenuItem(value: k, child: m.Text(noteModule(k))),
            ],
          ),
        ),
        onChanged: (v) {
          _typing?.cancel();
          _typing = Timer(const Duration(milliseconds: 350), () {
            q = v.trim();
            _load();
          });
        },
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Notes.i, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), un = Notes.i.unread, act = Notes.i.pending;
    final list = <Widget>[];
    var last = '';
    if (_history) {
      for (final n in rows) {
        final d = _head(n);
        if (d != last) list.add(rkDay(last = d));
        list.add(_row(n));
      }
    } else {
      list.addAll(_parts());
    }
    final sub = _history
        ? _t('What you cleared is kept here', 'काढलेल्या सूचना इथे राहतात')
        : un == 0 && act == 0
            ? _t('Nothing new', 'नवीन काही नाही')
            : [if (act > 0) _t('$act ${act == 1 ? 'needs' : 'need'} your action', '$act वर कृती हवी'), if (un > 0) _t('$un new', '$un नवीन')].join(', ');
    return PopScope(
      canPop: !_history || widget.filter == 'history',
      onPopInvokedWithResult: (did, _) {
        if (!did) _part('list'); // (Back: one step)
      },
      child: Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(
        title: _history ? _t('Older notifications', 'जुन्या सूचना') : _t('Notifications', 'सूचना'),
        sub: sub,
        end: _history
            ? null
            : IconButton(
                key: const Key('notes-find'),
                tooltip: _t('Search', 'शोधा'),
                style: IconButton.styleFrom(backgroundColor: const Color(0x1FFFFFFF), side: const BorderSide(color: Color(0x33FFFFFF)), fixedSize: const Size(44, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: () => setState(() {
                      finding = !finding;
                      if (!finding && (q.isNotEmpty || module.isNotEmpty)) {
                        q = module = '';
                        _load();
                      }
                    }),
                icon: Icon(finding ? Icons.close_rounded : Icons.search_rounded, size: 21, color: Royal.gold)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('notes-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          if (!_history)
            rkChips([('all', _t('All', 'सर्व')), ('req', _t('Requests', 'विनंत्या')), ('task', _t('Tasks', 'कामे')), ('leave', _t('Leave', 'रजा')), ('pay', _t('Salary', 'पगार'))], kind, (k) => setState(() => kind = k), prefix: 'notes-k-'),
          if (_history || finding) Padding(padding: const EdgeInsets.only(top: DS.s2), child: _find()),
          if (saved) InfoLine(_t('No network – this is the copy kept on the phone; it is read again when the network is back.', 'Network नाही – ही phone वर ठेवलेली प्रत आहे; network आल्यावर पुन्हा वाचली जाईल.'), key: const Key('notes-saved')),
          if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('notes-err')),
          if (loading) Skeleton.list(rows: 5), // (3.203.0) only while there is nothing yet (_load: loading = rows.isEmpty)
          if (!loading && err.isEmpty && rows.isEmpty)
            _history
                ? rkEmpty(Icons.history_rounded, q.isEmpty ? _t('History is empty', 'History रिकामी आहे') : _t('Nothing found', 'काही सापडले नाही'), _t('What you clear is kept here.', 'जे काढाल ते इथे राहील.'), key: const Key('notes-none'))
                : rkEmpty(Icons.notifications_none_rounded, _t('You are all caught up', 'सगळे पाहून झाले'), _t('New requests, approvals and tasks will show here.', 'नवीन विनंत्या, मंजुऱ्या आणि कामे इथे दिसतील.'),
                    key: const Key('notes-none')),
          ...list,
          if (more) Center(child: TextButton(key: const Key('notes-older'), onPressed: () => _load(older: true), child: Text('Show older', mr: 'जुन्या दाखवा'))),
          if (!_history && !loading && err.isEmpty) Padding(padding: const EdgeInsets.only(top: DS.s4), child: rkButton(_t('Older notifications', 'जुन्या सूचना'), key: const Key('notes-history'), kind: RK.line, icon: Icons.history_rounded, onTap: () => _part('history'))),
        ]),
      ),
    ));
  }
}

/* ---------------- the Pending Action Centre (Home) ---------------- */
class NoteWaitCard extends StatefulWidget {
  const NoteWaitCard({super.key});
  @override
  State<NoteWaitCard> createState() => _NoteWaitCardState();
}

class _NoteWaitCardState extends State<NoteWaitCard> {
  List<NoteItem> rows = const [];
  Map<String, int> by = const {};
  int _seen = -1;

  @override
  void initState() {
    super.initState();
    Notes.i.addListener(_maybe);
    Notes.i.changed.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    Notes.i.removeListener(_maybe);
    Notes.i.changed.removeListener(_load);
    super.dispose();
  }

  void _maybe() {
    if (Notes.i.pending != _seen) _load();
  }

  Future<void> _load() async {
    _seen = Notes.i.pending;
    if (!Notes.i.there || Notes.i.pending == 0) {
      if (mounted && rows.isNotEmpty) setState(() => rows = const []);
      return;
    }
    try {
      final r = await Notes.i.waiting();
      if (mounted) setState(() {
        rows = r.rows;
        by = r.by;
      });
    } catch (_) {/* the card stays as it was */}
  }

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final urgent = rows.where((n) => n.priority == 'urgent').length;
    return Container(
      key: const Key('note-wait'),
      margin: const EdgeInsets.only(bottom: DS.s3),
      padding: const EdgeInsets.all(DS.s4),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: urgent > 0 ? const Color(0xFFF3B4AB) : C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(urgent > 0 ? Icons.priority_high_rounded : Icons.pending_actions_rounded, color: urgent > 0 ? C.red : C.amber),
          const SizedBox(width: DS.s2),
          Expanded(child: Text('Waiting for you · ${rows.length}', mr: 'तुमच्यासाठी बाकी · ${rows.length}', style: const TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w800, color: C.ink))),
          TextButton(key: const Key('note-wait-all'), onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen(filter: 'action'))), child: Text('See all', mr: 'सर्व पहा')),
        ]),
        Wrap(spacing: 6, runSpacing: 4, children: [for (final e in by.entries) _tag('${noteModule(e.key)} · ${e.value}', C.slate, C.slateSoft)]),
        const SizedBox(height: DS.s2),
        for (final n in rows.take(3))
          InkWell(
            key: Key('note-wait-${n.id}'),
            onTap: () => noteOpen(n),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DS.s2),
              child: Row(children: [
                Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: (_pri[n.priority] ?? _pri['general']!).$3)),
                const SizedBox(width: DS.s2),
                Expanded(child: m.Text(n.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w600, color: C.ink))),
                const Icon(Icons.chevron_right_rounded, size: 18, color: C.faint),
              ]),
            ),
          ),
      ]),
    );
  }
}

/* ---------------- the Notification Health Centre ---------------- */
enum _St { ok, bad, unknown }

class NoteHealthScreen extends StatefulWidget {
  const NoteHealthScreen({super.key});
  @override
  State<NoteHealthScreen> createState() => _NoteHealthScreenState();
}

class _NoteHealthScreenState extends State<NoteHealthScreen> with WidgetsBindingObserver {
  NoteHealth? h;
  Map<String, dynamic> server = const {};
  bool busy = true, testing = false;
  String ver = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _check(); // back from Android's settings: read again
  }

  Future<void> _check() async {
    setState(() => busy = true);
    final r = await Notes.i.check();
    String v = '';
    try {
      v = await appVersion();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      h = Notes.i.health;
      server = r;
      ver = v;
      busy = false;
    });
  }

  Widget _line(String key, String en, String mr, _St st, {String detail = '', String? fix, VoidCallback? onFix}) {
    final (icon, color, word) = switch (st) {
      _St.ok => (Icons.check_circle_rounded, C.green, _t('Verified', 'तपासले')),
      _St.bad => (Icons.error_rounded, C.red, _t('Needs attention', 'लक्ष द्या')),
      _St.unknown => (Icons.help_outline_rounded, C.faint, _t('Android does not let the app check this', 'हे app ला तपासता येत नाही (Android परवानगी देत नाही)')),
    };
    return Container(
      key: Key('nh-$key'),
      padding: const EdgeInsets.symmetric(vertical: DS.s3),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: DS.s3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(en, mr: mr, style: const TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w700, color: C.ink)),
            m.Text(detail.isEmpty ? word : '$word · $detail', style: TextStyle(fontSize: DS.fsSm, color: st == _St.bad ? C.red : C.muted)),
          ]),
        ),
        if (fix != null && onFix != null) TextButton(key: Key('nh-fix-$key'), onPressed: onFix, child: m.Text(fix)),
      ]),
    );
  }

  _St _b(bool? v, {bool good = true}) => v == null ? _St.unknown : (v == good ? _St.ok : _St.bad);

  /// why the sound is (not) verified – in plain words
  String _soundWhy(NoteHealth? x, Map<String, dynamic>? urgent) {
    if (x == null || urgent == null) return '';
    if (((urgent['importance'] as num?)?.toInt() ?? 0) < 3 || urgent['sound'] != true) return _t('the Urgent type is silent', 'Urgent प्रकार silent आहे');
    if (x.ringer == 0) return _t('the phone is on silent', 'phone silent वर आहे');
    if (x.ringer == 1) return _t('the phone is on vibrate', 'phone vibrate वर आहे');
    if (x.notifVol != null && x.notifVol! <= 0) return _t('the notification volume is 0', 'सूचनांचा आवाज 0 आहे');
    if (x.ringer == null || x.notifVol == null) return _t('the phone did not say its ringer', 'phone ने ringer सांगितला नाही');
    return urgent['vibrate'] == true ? _t('with vibration', 'vibration सोबत') : _t('vibration off', 'vibration बंद');
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w), x = h;
    final dev = (server['device'] is Map) ? (server['device'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final urgent = x?.channel('sl_urgent');
    final chOff = x?.channelsOff ?? const [];
    final checks = <_St>[
      _b(x?.notifications), if (x?.raw['channels'] != null) chOff.isEmpty ? _St.ok : _St.bad, _b(x?.batteryFree), _b(x?.bgRestricted, good: false),
      if (server.isNotEmpty) (dev['registered'] == true && server['push'] == true) ? _St.ok : _St.bad,
    ];
    final bad = checks.where((c) => c == _St.bad).length;
    final src = Notes.i.source;
    return RoyalPage(child: Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(title: const TwoLang('Notification settings', 'सूचनांची settings', size: 20, weight: FontWeight.w700)),
      body: SafeArea(
        top: false,
        child: ListView(key: const Key('nh-page'), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8), children: [
          Container(
            key: const Key('nh-summary'),
            padding: const EdgeInsets.all(DS.s4),
            decoration: BoxDecoration(color: bad == 0 ? C.greenSoft : C.redSoft, borderRadius: BorderRadius.circular(DS.rCard)),
            child: Row(children: [
              Icon(bad == 0 ? Icons.notifications_active_rounded : Icons.notifications_off_rounded, color: bad == 0 ? C.greenDark : C.red, size: 28),
              const SizedBox(width: DS.s3),
              Expanded(
                  child: busy
                      ? Text('Checking…', mr: 'तपासत आहे…')
                      : Text(bad == 0 ? 'Notifications are set up on this phone.' : '$bad setting(s) stop notifications on this phone.',
                          mr: bad == 0 ? 'या phone वर सूचना नीट सुरू आहेत.' : 'या phone वर $bad setting मुळे सूचना थांबतात.', style: const TextStyle(fontWeight: FontWeight.w700))),
            ]),
          ),
          const SizedBox(height: DS.s3),
          Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
            FilledButton.icon(key: const Key('nh-setup'), onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NoteSetupScreen())).then((_) => _check()), icon: const Icon(Icons.build_rounded), label: Text('Fix notification settings', mr: 'Settings नीट करा')),
            OutlinedButton.icon(key: const Key('nh-android'), onPressed: () => NoteKit.kit.open('notifications'), icon: const Icon(Icons.settings_rounded), label: Text('Open Android settings', mr: 'Android settings उघडा')),
            OutlinedButton.icon(key: const Key('nh-refresh'), onPressed: _check, icon: const Icon(Icons.refresh_rounded), label: Text('Refresh', mr: 'पुन्हा तपासा')),
            OutlinedButton.icon(
                key: const Key('nh-test'),
                onPressed: testing
                    ? null
                    : () async {
                        setState(() => testing = true);
                        try {
                          final r = await Notes.i.test();
                          if (!context.mounted) return;
                          final d = (r['delivery'] is Map) ? (r['delivery'] as Map) : const {};
                          toast(
                              context,
                              r['ok'] == true
                                  ? _t('Sent – it should show on this phone now (Google took it for ${(d['accepted'] ?? 0)} phone(s)).', 'पाठवली – आता या phone वर दिसायला हवी.')
                                  : r['push'] == false
                                      ? _t('The Portal cannot send to phones yet (its Firebase key is not set). The notification is in your list.', 'Portal अजून phone वर पाठवू शकत नाही (Firebase key नाही). सूचना तुमच्या यादीत आहे.')
                                      : _t('Not sent: ${(r['delivery'] is Map && (r['delivery'] as Map)['waiting'] != null) ? 'Google did not take it now – it is tried again.' : 'this phone is not registered – sign out and in again.'}', 'पाठवली नाही.'),
                              bad: r['ok'] != true);
                        } catch (e) {
                          if (context.mounted) toast(context, errText(e), bad: true);
                        } finally {
                          if (mounted) setState(() => testing = false);
                        }
                      },
                icon: const Icon(Icons.send_rounded),
                label: Text('Send test notification', mr: 'Test सूचना पाठवा')),
            OutlinedButton.icon(key: const Key('nh-help'), onPressed: () => noteTroubleshoot(context, x?.maker ?? ''), icon: const Icon(Icons.support_agent_rounded), label: Text('Troubleshoot', mr: 'अडचण सोडवा')),
          ]),
          const SizedBox(height: DS.s2),
          _line('perm', 'Notifications allowed', 'सूचनांना परवानगी', _b(x?.notifications), fix: _t('Allow', 'परवानगी द्या'), onFix: () async {
            await Alerts.init(ask: true);
            if (Notes.i.health?.notifications != true) await NoteKit.kit.open('notifications');
            await _check();
          }),
          _line('channels', 'Notification types (channels)', 'सूचनांचे प्रकार', x?.raw['channels'] == null ? _St.unknown : (chOff.isEmpty ? _St.ok : _St.bad),
              detail: chOff.isEmpty ? '' : chOff.map((c) => kNoteChannels.firstWhere((k) => k.$1 == c).$2).join(', '), fix: _t('Open', 'उघडा'), onFix: () => NoteKit.kit.open('notifications')),
          // (3.197.0 – "verify the correctness of the current Lock Screen and Sound verification status") the lock screen: an app can read
          // only that its OWN channel hides everything there – never the phone's own lock-screen setting: never "Verified"
          _line('lock', 'Shown on the lock screen (Urgent, Approvals)', 'Lock screen वर दिसणे', x?.lockShown == false ? _St.bad : _St.unknown,
              detail: x?.lockShown == false ? _t('hidden by this app\'s channel', 'या app च्या channel ने लपवले') : _t('the phone\'s own lock-screen setting is not readable', 'phone ची स्वतःची lock-screen setting app ला वाचता येत नाही'),
              fix: _t('Open', 'उघडा'), onFix: () => NoteKit.kit.open('channel:sl_urgent')),
          // the sound: "Verified" only when the channel rings AND the phone is not on silent / vibrate AND its notification volume is above 0
          _line('sound', 'Sound (Urgent)', 'आवाज (तातडीचे)', x?.rings == null ? _St.unknown : (x!.rings! ? _St.ok : _St.bad),
              detail: _soundWhy(x, urgent), fix: _t('Open', 'उघडा'), onFix: () => NoteKit.kit.open('channel:sl_urgent')),
          _line('battery', 'Battery saver leaves the app alone', 'Battery saver app ला थांबवत नाही', _b(x?.batteryFree), fix: _t('Open', 'उघडा'), onFix: () => NoteKit.kit.open('battery')),
          _line('background', 'Background activity allowed', 'Background मध्ये चालू द्या', _b(x?.bgRestricted, good: false), fix: _t('Open', 'उघडा'), onFix: () => NoteKit.kit.open('app')),
          _line('dnd', 'Do Not Disturb', 'Do Not Disturb', x?.dnd == null ? _St.unknown : (x!.dnd == 1 ? _St.ok : _St.bad), detail: x?.dnd == null ? '' : (x!.dnd == 1 ? _t('off', 'बंद') : _t('on – only allowed apps ring', 'चालू – फक्त परवानगी असलेले apps')), fix: _t('Open', 'उघडा'), onFix: () => NoteKit.kit.open('dnd')),
          _line('maker', "The phone maker's auto-start", 'Phone कंपनीचे auto-start', _St.unknown, detail: x?.maker ?? '', fix: _t('Open', 'उघडा'), onFix: () => NoteKit.kit.open('autostart')),
          _line('fcm', 'Registered for notifications', 'सूचनांसाठी नोंद', server.isEmpty ? _St.unknown : (dev['registered'] == true && server['push'] == true ? _St.ok : _St.bad),
              detail: server.isEmpty ? _t('no answer from the Portal', 'Portal कडून उत्तर नाही') : server['push'] != true ? _t('the Portal cannot send to phones yet', 'Portal अजून phone वर पाठवू शकत नाही') : dev['gone'] == true ? _t('Google says this phone\'s address is gone – sign out and in', 'Google नुसार हा पत्ता गेला – sign out करून पुन्हा sign in करा') : ''),
          _line('live', 'Live updates while the app is open', 'App उघडे असताना लगेच', Notes.i.liveOn ? _St.ok : _St.unknown),
          _line('ack', 'Last notification that arrived', 'शेवटची आलेली सूचना', dev['last_ack'] == null ? _St.unknown : _St.ok, detail: dev['last_ack'] == null ? _t('none yet', 'अजून नाही') : _when(DateTime.parse('${dev['last_ack']}').toLocal())),
          _line('sync', 'Last read of the list', 'यादी शेवटची वाचली', Notes.i.lastSync == null ? _St.unknown : _St.ok, detail: Notes.i.lastSync == null ? '' : _when(Notes.i.lastSync!)),
          _line('version', 'App version', 'App version', _St.ok, detail: ver),
          _line('source', 'Installed from', 'कुठून install केले', src == 'unknown' ? _St.unknown : _St.ok,
              detail: src == 'play' ? 'Google Play' : src == 'apk' ? _t('a file (APK)', 'file (APK)') : src == 'other' ? _t('another store', 'दुसरे store') : ''),
        ]),
      ),
    ));
  }
}

/// "Troubleshoot": what the person can do on his own phone – the maker's own words (never checked by the app).
Future<void> noteTroubleshoot(BuildContext context, String maker) async {
  final (en, mr) = makerHelp(maker);
  await showSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DS.s5),
        child: Column(key: const Key('nh-help-sheet'), crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('When notifications do not come', mr: 'सूचना येत नसतील तर', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: DS.s3),
          Text('1. Notifications allowed for Sketchline Lion, on the lock screen too.\n2. Battery: Unrestricted for Sketchline Lion.\n3. Do not "Force stop" the app – Android then holds every notification until the app is opened again.\n4. Mobile data or Wi-Fi on; Data saver off for the app.\n5. Open the app once after the phone restarted.\n6. Send a test notification from here.',
              mr: '1. Sketchline Lion साठी सूचना चालू, lock screen वर पण.\n2. Battery: Sketchline Lion साठी Unrestricted.\n3. App "Force stop" करू नका – मग app उघडेपर्यंत Android सूचना थांबवतो.\n4. Mobile data / Wi-Fi चालू; app साठी Data saver बंद.\n5. Phone restart झाल्यावर app एकदा उघडा.\n6. इथून test सूचना पाठवा.',
              style: const TextStyle(height: 1.5)),
          const SizedBox(height: DS.s3),
          Text('Your phone ($maker)', mr: 'तुमचा phone ($maker)', style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: DS.s1),
          m.Text(Lang.i.pair(en, mr), style: const TextStyle(height: 1.5)),
          const SizedBox(height: DS.s4),
          Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
            OutlinedButton(onPressed: () => NoteKit.kit.open('autostart'), child: Text('Open the maker\'s page', mr: 'कंपनीचे page उघडा')),
            OutlinedButton(onPressed: () => NoteKit.kit.open('battery'), child: Text('Open battery settings', mr: 'Battery settings उघडा')),
          ]),
        ]),
      ),
    ),
  );
}

/* ---------------- the set-up (3.197.0 – his brief "SKETCHLINE LION – URGENT PRODUCTION IMPROVEMENTS" §1) ----------------
 * ONE STEP AT A TIME, only what THIS phone still needs (core/note_kit.dart setupSteps): Android's own dialog for the permission; for the
 * rest Android's own page – the most specific one there is – and back from it the phone is read again: a step that is done now moves on
 * by itself. What Android does not let an app read (the maker's auto-start, Google Play's automatic updates, the phone's own lock-screen
 * setting) is never shown as checked – "You said it is on" at most. The test is the one delivery the app checks itself: the notification
 * REACHED this phone (Notes.arrived). Nothing here holds the ERP back: every step can be passed with Continue. It opens by itself once
 * and only when something is to do (note_layer.dart); afterwards only the one setting that went off is reminded. */
const kNoteSetupDone = 'note_setup_v1', kPlayAutoSaid = 'play_auto_said', kSetupPassed = 'note_setup_passed';

/// What the person passed or said before on this phone – those steps are not asked again.
Future<Set<String>> setupPassed() async {
  final a = Notes.i.api;
  if (a == null) return <String>{};
  final p = (await a.keep.read(kSetupPassed) ?? '').split(',').where((x) => x.isNotEmpty).toSet();
  if (await a.keep.read(kPlayAutoSaid) == '1') p.add('auto');
  return p;
}

Future<void> _passStep(String step) async {
  final a = Notes.i.api;
  if (a == null) return;
  final p = await setupPassed();
  p.add(step);
  await a.keep.write(kSetupPassed, (p..remove('auto')).join(','));
}

/// Each step's words: title, why, the main button (English / मराठी – हिंदी from the app's words).
const _kStep = <String, (String, String, String, String, IconData)>{
  'perm': ('Allow notifications', 'सूचनांना परवानगी द्या', 'Approvals, tasks and reminders reach you only with it.', 'मंजुरी, कामे आणि आठवणी त्याशिवाय पोहोचत नाहीत.', Icons.notifications_active_rounded),
  'types': ('Turn on urgent notifications', 'तातडीच्या सूचना चालू करा', 'Urgent actions or approvals are switched off or silent on this phone.', 'या phone वर तातडीची कामे किंवा मंजुरी बंद किंवा silent आहेत.', Icons.campaign_rounded),
  'background': ('Allow the app in the background', 'App ला background मध्ये चालू द्या', 'Android has stopped the app in the background – notifications can stop.', 'Android ने app background मध्ये थांबवले आहे – सूचना थांबू शकतात.', Icons.sync_rounded),
  'battery': ('Battery – no restrictions', 'Battery – निर्बंध नको', 'This phone stops apps to save battery – notifications can come late.', 'हा phone battery वाचवण्यासाठी apps थांबवतो – सूचना उशिरा येऊ शकतात.', Icons.battery_charging_full_rounded),
  'maker': ('Auto-start', 'Auto-start', 'This phone has its own switch for apps that start by themselves.', 'या phone मध्ये apps आपोआप सुरू होण्यासाठी स्वतःचा switch आहे.', Icons.rocket_launch_rounded),
  'auto': ('Automatic updates', 'आपोआप updates', 'Google Play updates the app automatically. On the Play Store page press ⋮ and tick "Enable auto update".', 'Google Play app आपोआप update ठेवते. Play Store च्या page वर ⋮ दाबा आणि "Enable auto update" टिक करा.', Icons.system_update_rounded),
  'test': ('Test notifications', 'Test सूचना', 'A test notification is sent to this phone now.', 'आता या phone वर test सूचना पाठवली जाईल.', Icons.send_rounded),
};

class NoteSetupScreen extends StatefulWidget {
  const NoteSetupScreen({super.key, this.steps});

  /// the steps already worked out (note_layer.dart) – else read here
  final List<String>? steps;
  @override
  State<NoteSetupScreen> createState() => _NoteSetupScreenState();
}

class _NoteSetupScreenState extends State<NoteSetupScreen> with WidgetsBindingObserver {
  NoteHealth? h;
  List<String> steps = const [];
  int at = 0;
  final said = <String>{}, passed = <String>{};
  bool askedPerm = false, opened = false, moving = false;
  String test = ''; // '' · preparing · notready · sending · accepted · arrived · delayed · sent · nopush · failed
  Timer? _wait, _ready;
  DateTime? _sentAt, _acceptedAt;
  Duration? _took;
  bool _prepped = false;
  VoidCallback? _hear;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wait?.cancel();
    _ready?.cancel();
    if (_hear != null) Notes.i.arrived.removeListener(_hear!);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _check(advance: true); // back from Android's settings: read again – done = the next step
  }

  Future<void> _start() async {
    final x = await NoteKit.kit.health();
    final st = widget.steps ?? setupSteps(x, play: onPlay(), passed: await setupPassed());
    if (await Notes.i.api?.keep.read(kPlayAutoSaid) == '1') said.add('auto');
    if (!mounted) return;
    setState(() {
      h = x;
      steps = st.isEmpty ? const ['test'] : st;
    });
  }

  String get cur => at < steps.length ? steps[at] : 'finish';

  /// done by what Android says now (true / false) – null: Android does not let the app read it
  bool? _done(String k) {
    final x = h;
    return switch (k) {
      'perm' => x?.notifications,
      'types' => x == null || (x.channelQuiet('sl_urgent') == null && x.channelQuiet('sl_approvals') == null) ? null : !(x.channelQuiet('sl_urgent') == true || x.channelQuiet('sl_approvals') == true),
      'background' => x?.bgRestricted == null ? null : !x!.bgRestricted!,
      'battery' => x?.batteryFree,
      'test' => test == 'arrived' ? true : null,
      _ => said.contains(k) ? true : null,
    };
  }

  Future<void> _check({bool advance = false}) async {
    final x = await NoteKit.kit.health();
    if (!mounted) return;
    final k = cur;
    setState(() => h = x);
    if (advance && opened && const {'perm', 'types', 'background', 'battery'}.contains(k) && _done(k) == true) await _next(k, pause: true);
  }

  Future<void> _next(String k, {bool pause = false}) async {
    if (moving || cur != k) return;
    moving = true;
    if (pause) await Future<void>.delayed(const Duration(milliseconds: 700)); // ("done" seen, then the next one)
    if (!mounted) return;
    if (const {'battery', 'maker', 'auto'}.contains(k)) {
      passed.add(k);
      unawaited(_passStep(k));
    }
    setState(() {
      at++;
      opened = false;
      moving = false;
    });
  }

  Future<void> _go(String k) async {
    switch (k) {
      case 'perm':
        if (!askedPerm) {
          askedPerm = true;
          await Alerts.init(ask: true); // Android's own dialog (Android 13 and later)
          opened = true;
          await _check(advance: true);
          return;
        }
        opened = true;
        await NoteKit.kit.open('notifications');
      case 'types':
        opened = true;
        await NoteKit.kit.open(h?.channelQuiet('sl_urgent') == true ? 'channel:sl_urgent' : 'channel:sl_approvals');
      case 'background':
        opened = true;
        await NoteKit.kit.open('app');
      case 'battery':
        opened = true;
        await NoteKit.kit.open('battery');
      case 'maker':
        opened = true;
        await NoteKit.kit.open('autostart');
        if (mounted) setState(() {});
      case 'auto':
        await PlayKit.kit.openStore();
        if (!mounted) return;
        final yes = await ask(context, _t('Did you tick "Enable auto update"?', '"Enable auto update" टिक केले का?'), _t('The app cannot read it – it keeps what you say.', 'App ला हे वाचता येत नाही – तुम्ही सांगितलेले ठेवले जाते.'),
            yes: _t('Yes, it is on', 'हो, चालू आहे'), no: _t('Not yet', 'अजून नाही'));
        if (yes) {
          await Notes.i.api?.keep.write(kPlayAutoSaid, '1');
          said.add('auto');
          if (mounted) setState(() {});
          await _next('auto', pause: true);
        }
      case 'test':
        await _test();
    }
  }

  /* (3.198.0 patch – his brief Part B, the picture 15: "The Test Notification button should become available when the required registration
   * is ready. Show accurate Sending, Received, Delayed or Retry states. Do not generate a fake local notification")
   * GETTING READY: the Portal must have THIS install with its Firebase address (Notes.testReady) – a fresh install gets its address a moment
   * after it opens, so it is registered again (every 9 s) and asked (every 3 s) for up to 60 s; the button waits meanwhile. */
  void _prepare() {
    if (Notes.i.api == null || Notes.i.testReady) return; // (no Portal here – the tests, an older Portal: as before)
    _ready?.cancel();
    setState(() => test = 'preparing');
    var n = 0;
    unawaited(Notes.i.registerAgain());
    _ready = Timer.periodic(const Duration(seconds: 3), (tm) {
      n++;
      if (!mounted) return tm.cancel();
      if (Notes.i.testReady) {
        tm.cancel();
        setState(() => test = '');
      } else if (n >= 20) {
        tm.cancel();
        setState(() => test = 'notready');
      } else if (n % 3 == 0) {
        unawaited(Notes.i.registerAgain());
      }
    });
  }

  /// the test: sent by the Portal to THIS phone only; "Received" only when THIS phone received it (Notes.arrived – its own report)
  Future<void> _test() async {
    _wait?.cancel();
    if (_hear != null) Notes.i.arrived.removeListener(_hear!);
    if (Notes.i.api != null && !Notes.i.testReady) return _prepare();
    final was = Notes.i.arrived.value;
    _sentAt = DateTime.now();
    _acceptedAt = null;
    _took = null;
    setState(() => test = 'sending');
    _hear = () {
      if (Notes.i.arrived.value != was && mounted && test != 'arrived') {
        _wait?.cancel();
        setState(() {
          _took = DateTime.now().difference(_sentAt ?? DateTime.now());
          test = 'arrived';
        });
      }
    };
    Notes.i.arrived.addListener(_hear!);
    try {
      final r = await Notes.i.test();
      if (!mounted || test == 'arrived') return;
      if (r['ready'] == false) return _prepare(); // the Portal has no address of this phone yet: nothing was sent
      if (r['push'] == false) {
        setState(() => test = 'nopush');
        return;
      }
      if (r['ok'] != true) {
        setState(() => test = 'failed');
        return;
      }
      // Google accepted it – NOT yet received: it waits for this phone's own report for 60 s, then "Delayed" (it may still arrive)
      setState(() {
        _acceptedAt = DateTime.tryParse('${r['accepted_at'] ?? ''}')?.toLocal() ?? DateTime.now();
        test = 'accepted';
      });
      _wait = Timer(const Duration(seconds: 60), () {
        if (mounted && test == 'accepted') setState(() => test = 'delayed');
      });
    } catch (e) {
      if (mounted) setState(() => test = 'failed');
    }
  }

  static String _hms(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    String two(int n) => n.toString().padLeft(2, '0');
    return '$h:${two(d.minute)}:${two(d.second)} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<void> _finish() async {
    await Notes.i.api?.keep.write(kNoteSetupDone, '1');
    unawaited(Notes.i.check());
    if (mounted) Navigator.of(context).maybePop();
  }

  /// what the step's state is, in words – never "checked" for what Android does not let the app read
  (IconData, Color, String) _state(String k) {
    final d = _done(k);
    if (k == 'test') {
      return switch (test) {
        'preparing' => (Icons.hourglass_top_rounded, C.muted, _t('Getting this phone ready…', 'हा phone तयार होत आहे…')),
        'notready' => (Icons.error_outline_rounded, C.amber, _t('This phone is not ready yet – its notification address has not reached the server', 'हा phone अजून तयार नाही – त्याचा notification पत्ता server वर पोचला नाही')),
        'sending' => (Icons.hourglass_top_rounded, C.muted, _t('Sending…', 'पाठवत आहे…')),
        'accepted' => (Icons.send_rounded, C.blue, _t('Sending… Google accepted it at ${_hms(_acceptedAt ?? DateTime.now())}', 'पाठवत आहे… Google ने ${_hms(_acceptedAt ?? DateTime.now())} ला स्वीकारली')),
        'arrived' => (Icons.check_circle_rounded, C.green, _took == null ? _t('Received on this phone', 'या phone वर आली') : _t('Received on this phone in ${(_took!.inMilliseconds / 1000).toStringAsFixed(1)} s', 'या phone वर ${(_took!.inMilliseconds / 1000).toStringAsFixed(1)} s मध्ये आली')),
        'delayed' => (Icons.error_outline_rounded, C.amber, _t('Delayed – not received after 60 s', 'उशीर – 60 s नंतरही आली नाही')),
        'sent' => (Icons.error_outline_rounded, C.amber, _t('Sent – not seen on this phone yet', 'पाठवली – या phone वर अजून दिसली नाही')),
        'nopush' => (Icons.error_outline_rounded, C.amber, _t('The Portal cannot send to phones yet', 'Portal अजून phone वर पाठवू शकत नाही')),
        'failed' => (Icons.error_rounded, C.red, _t('Not sent – check the network and try again', 'पाठवली नाही – network तपासा आणि पुन्हा करा')),
        _ => (Icons.radio_button_unchecked_rounded, C.faint, _t('Not yet', 'अजून नाही')),
      };
    }
    if (const {'maker', 'auto'}.contains(k)) {
      return d == true ? (Icons.check_circle_outline_rounded, C.greenDark, _t('You said it is on', 'तुम्ही चालू आहे म्हणालात')) : (Icons.help_outline_rounded, C.faint, _t('Android does not let the app check this', 'हे app ला तपासता येत नाही'));
    }
    return d == true
        ? (Icons.check_circle_rounded, C.green, _t('Done – checked on this phone', 'झाले – या phone वर तपासले'))
        : d == false
            ? (Icons.radio_button_unchecked_rounded, C.red, _t('Not yet', 'अजून नाही'))
            : (Icons.help_outline_rounded, C.faint, _t('Android does not let the app check this', 'हे app ला तपासता येत नाही'));
  }

  (String, String) _button(String k) => switch (k) {
        'perm' => askedPerm && h?.notifications != true ? ('Open Settings', 'Settings उघडा') : ('Allow Notifications', 'सूचनांना परवानगी द्या'),
        'auto' => ('Enable Auto Updates', 'Auto updates चालू करा'),
        'test' => test.isEmpty ? ('Test Notifications', 'Test सूचना पाठवा') : test == 'delayed' || test == 'notready' ? ('Retry', 'पुन्हा करा') : ('Test again', 'पुन्हा test करा'),
        _ => ('Open Settings', 'Settings उघडा'),
      };

  /// the short way on the phone's own screens – boxes to follow
  Widget _path(List<String> p) => Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: DS.s1, runSpacing: DS.s1, children: [
        for (var i = 0; i < p.length; i++) ...[
          if (i > 0) const Icon(Icons.chevron_right_rounded, size: 18, color: C.faint),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: DS.s2, vertical: DS.s1),
              decoration: BoxDecoration(color: C.slateSoft, borderRadius: BorderRadius.circular(DS.rCtl)),
              child: m.Text(p[i], style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: C.ink))),
        ],
      ]);

  Widget _stepCard(String k) {
    final w = _kStep[k]!, done = _done(k) == true, path = makerPath(h?.maker ?? '', k);
    final (icon, color, word) = _state(k);
    final (bEn, bMr) = _button(k);
    return Container(
      key: Key('ns-$k'),
      padding: EdgeInsets.all(DS.card(MediaQuery.sizeOf(context).width)),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: done ? C.greenChip : C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 22, backgroundColor: done ? C.greenSoft : C.blueSoft, child: Icon(done ? Icons.check_rounded : w.$5, color: done ? C.greenDark : C.blue)),
          const SizedBox(width: DS.s3),
          Expanded(child: Text(w.$1, mr: w.$2, style: const TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: DS.s3),
        Text(w.$3, mr: w.$4, style: const TextStyle(color: C.muted, height: 1.45)),
        if (path.isNotEmpty) ...[
          const SizedBox(height: DS.s3),
          for (final p in path) Padding(padding: const EdgeInsets.only(bottom: DS.s1), child: _path(p)),
        ],
        if (k == 'maker' && opened) ...[
          const SizedBox(height: DS.s2),
          Text('Switched it on? Press Continue.', mr: 'चालू केले? Continue दाबा.', style: const TextStyle(color: C.muted)),
        ],
        if (k == 'test' && test == 'accepted') ...[
          const SizedBox(height: DS.s2),
          Text('Accepted by Google is not the same as received on this phone – it waits for the phone.', mr: 'Google ने स्वीकारली म्हणजे phone वर आली असे नाही – phone कडून येण्याची वाट पाहत आहे.', style: const TextStyle(color: C.muted)),
        ],
        if (k == 'test' && test == 'delayed') ...[
          const SizedBox(height: DS.s2),
          Text('Google accepted it; this phone has not reported it yet. It may still arrive. "Retry" sends one more test; nothing is faked.', mr: 'Google ने स्वीकारली; या phone ने अजून कळवले नाही. ती अजून येऊ शकते. "पुन्हा करा" ने आणखी एक test जाईल; काहीही खोटे दाखवले जात नाही.', style: const TextStyle(color: C.muted)),
        ],
        if (k == 'test' && (test == 'sent' || test == 'failed' || test == 'delayed' || test == 'notready')) ...[
          const SizedBox(height: DS.s2),
          Text('Notifications allowed, battery not restricted, network on – then test again.', mr: 'सूचना चालू, battery निर्बंध नाहीत, network चालू – मग पुन्हा test करा.', style: const TextStyle(color: C.muted)),
        ],
        const SizedBox(height: DS.s3),
        Row(key: Key('ns-state-$k'), children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: DS.s2),
          Expanded(child: m.Text(word, style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: color))),
        ]),
        const SizedBox(height: DS.s3),
        Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          if (!done || k == 'test')
            FilledButton(
                key: Key('ns-go-$k'),
                style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl())),
                onPressed: k == 'test' && const {'sending', 'accepted', 'preparing'}.contains(test) ? null : () => _go(k),
                child: Text(bEn, mr: bMr)),
          OutlinedButton(key: Key('ns-next-$k'), style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())), onPressed: () => _next(k), child: Text('Continue', mr: 'पुढे')),
        ]),
      ]),
    );
  }

  Widget _summary() => Container(
        key: const Key('ns-finish'),
        padding: EdgeInsets.all(DS.card(MediaQuery.sizeOf(context).width)),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: C.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Set-up of this phone', mr: 'या phone चा set-up', style: const TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w800)),
          const SizedBox(height: DS.s2),
          for (final k in steps)
            Padding(
              key: Key('ns-sum-$k'),
              padding: const EdgeInsets.symmetric(vertical: DS.s2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(_state(k).$1, size: 20, color: _state(k).$2),
                const SizedBox(width: DS.s3),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_kStep[k]!.$1, mr: _kStep[k]!.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                  m.Text(_state(k).$3, style: TextStyle(fontSize: DS.fsSm, color: _state(k).$2)),
                ])),
              ]),
            ),
          const SizedBox(height: DS.s3),
          Text('Nothing here stops the app. If a setting is switched off later, the app will ask you to switch it on.',
              mr: 'यामुळे app थांबत नाही. नंतर एखादी setting बंद झाली तर app स्वतः ती चालू करायला सांगेल.', style: const TextStyle(color: C.muted, height: 1.45)),
          const SizedBox(height: DS.s3),
          Align(
              alignment: Alignment.centerRight,
              child: FilledButton(key: const Key('ns-done'), style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl())), onPressed: _finish, child: Text('Finish Setup', mr: 'Set-up पूर्ण करा'))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width, pad = DS.page(w), k = cur, n = steps.length;
    // (3.198.0 patch) the test step shown: this phone made ready first (its address on the server) – once
    if (k == 'test' && !_prepped && test.isEmpty) {
      _prepped = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && test.isEmpty) _prepare();
      });
    }
    return RoyalPage(child: Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(title: const TwoLang('Set up notifications', 'सूचना set up करा', size: 20, weight: FontWeight.w700)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(key: const Key('ns-page'), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8), children: [
              if (n > 0 && k != 'finish') ...[
                m.Text(_t('Step ${at + 1} of $n', 'पायरी ${at + 1} / $n'), key: const Key('ns-count'), style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700)),
                const SizedBox(height: DS.s2),
                ClipRRect(borderRadius: BorderRadius.circular(DS.s1), child: LinearProgressIndicator(value: (at + 1) / n, minHeight: DS.s1, backgroundColor: C.line, color: C.green)),
                const SizedBox(height: DS.s4),
              ],
              if (n == 0) Skeleton.cards(count: 1) else if (k == 'finish') _summary() else _stepCard(k),      // (3.203.0) the step's shape while the phone is read
            ]),
          ),
        ),
      ),
    ));
  }
}

/// The Play Store's page (the move to Google Play – from a phone that did not come from Google Play).
Future<bool> openPlayPage([String url = kPlayPage]) async {
  try {
    if (await launchUrl(Uri.parse('market://details?id=si.sketchline.lion'), mode: LaunchMode.externalApplication)) return true;
  } catch (_) {}
  try {
    return await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
