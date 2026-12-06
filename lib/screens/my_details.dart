/* (3.200.0 – his words of 06-12-2026: "je yellow box madhe aahe te user la pn fill krta yaw save krt aayw … employee code joining date …
 * department designation site he changes nahi karta yenar"; "kahi gosti user la mahit nahit or tyache kade nahit ashya condition madhe
 * options asawet"; "employee type employement type current project probation ends on … user fill nahi kru shaknar ani te bharayche baki
 * asel tr user la tith disel pending from HR … he khup sensitive aahe") MY DETAILS – what he fills himself, through rcl-hr's own actions
 * (myProfile / myProfileSave / myRowSave / myRowRemove – the server takes ONLY his own keys):
 *   – how many of his details are still to fill, "Fill now";
 *   – My profile · PF, ESIC & bank: Edit → his form; under each detail "I don't know" (the HR office fills it) and "I don't have it"
 *     (Not available – a name, a number or a date only); the bank goes to the HR office for approval (never saved by him);
 *   – Family · Education · Experience · Skills: he adds; what the HR office added he only reads;
 *   – From the HR office: the office's details – read only; a compulsory one still empty: "Pending from HR".
 * An HR server of before (no myProfile): nothing of this – My details reads as before. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/api.dart' show ApiError;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'hr_me.dart' show kMeSky;

typedef HrCall = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);
String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(String ymd) => ymd.length >= 10 && ymd[4] == '-' ? '${ymd.substring(8, 10)}-${ymd.substring(5, 7)}-${ymd.substring(0, 4)}' : ymd;
Color get _gold => sk.dark ? const Color(0xFFF2CC62) : const Color(0xFFA9741A);
Color get _blue => sk.dark ? const Color(0xFF8DB3FF) : const Color(0xFF2457C5);

/// His details as he may fill them (rcl-hr myProfile) – shown in My details under his photo. [failed]: the server of before.
class MyProfileSection extends StatefulWidget {
  const MyProfileSection({super.key, required this.call, required this.employee, this.failed});
  final HrCall call;

  /// the office's "Employee" rows of myHr (code, name, department …) – shown locked
  final List<Map> employee;
  final VoidCallback? failed;
  @override
  State<MyProfileSection> createState() => _MyProfileSectionState();
}

class _MyProfileSectionState extends State<MyProfileSection> {
  Map<String, dynamic>? p;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = await widget.call({'action': 'myProfile'});
      if (mounted) setState(() => (p = j, loading = false));
    } catch (_) {
      if (mounted) setState(() => loading = false);
      widget.failed?.call();
    }
  }

  List<Map> get groups => [for (final g in (p?['groups'] as List? ?? const []).whereType<Map>()) g];

  Future<void> _edit(Map g) async {
    final r = await Navigator.of(context).push<Map<String, dynamic>>(hrRoute(MyProfileForm(call: widget.call, group: g, lists: (p?['lists'] as Map?) ?? const {})));
    if (r != null && mounted) {
      setState(() => p = r);
      final b = r['bank'];
      toast(context, b is Map && (b['waiting'] ?? 0) > 0 ? _t('Saved. Bank details sent to the HR office for approval.', 'Save झाले. Bank details HR office कडे approval साठी गेले.') : _t('Saved.', 'Save झाले.'));
    }
  }

  Future<void> _row(Map def, [Map? row]) async {
    final r = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => _RowSheet(call: widget.call, def: def, row: row, lists: (p?['lists'] as Map?) ?? const {}),
    );
    if (r != null && mounted) setState(() => p = r);
  }

  String _name(String list, Object? id) {
    for (final i in ((p?['lists'] as Map?)?[list] as List? ?? const []).whereType<Map>()) {
      if ('${i['id']}' == '$id') return '${i['name']}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
    if (p == null) return const SizedBox.shrink();
    final mine = [for (final x in ((p!['complete'] as Map?)?['mine'] as List? ?? const [])) '$x'], hrWait = [for (final x in ((p!['complete'] as Map?)?['hr'] as List? ?? const [])) '$x'];
    final pct = (p!['complete'] as Map?)?['pct'], left = p!['left'] == true, wait = p!['bank_wait'] is Map ? p!['bank_wait'] as Map : null;
    Widget lock() => Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.lock_outline_rounded, size: 14, color: sk.faint));
    Widget row(String label, Widget value, {Key? key}) => Padding(
          key: key,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(flex: 5, child: m.Text(label, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.3))),
            const SizedBox(width: 10),
            Expanded(flex: 6, child: value),
          ]),
        );
    Widget val(String v) => m.Text(v, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink, height: 1.3));
    Widget pill(String text, Color c, {Key? key}) => Align(
          alignment: Alignment.centerLeft,
          child: Container(key: key, padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: m.Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c))),
        );
    Widget head(String en, String mr, {VoidCallback? onEdit, Key? key, Widget? side}) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [
            Expanded(child: Text(en, mr: mr, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink))),
            if (side != null) side,
            if (onEdit != null && !left)
              GestureDetector(
                key: key,
                behavior: HitTestBehavior.opaque,
                onTap: onEdit,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), border: Border.all(color: sk.accent, width: 1.4)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.edit_outlined, size: 15, color: sk.accent), const SizedBox(width: 6), Text('Edit', mr: 'बदला', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.accent))]),
                ),
              ),
          ]),
        );
    final rowDefs = [for (final d in (p!['rowDefs'] as List? ?? const []).whereType<Map>()) d];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // ---- how much is his to fill
      Container(
        key: const Key('det-progress'),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(color: mine.isEmpty ? const Color(0xFF2E9A5E).withValues(alpha: .1) : const Color(0xFFFFF3D3).withValues(alpha: sk.dark ? .12 : 1), borderRadius: BorderRadius.circular(22), border: Border.all(color: mine.isEmpty ? const Color(0xFF2E9A5E).withValues(alpha: .35) : const Color(0xFFF2DDA0).withValues(alpha: sk.dark ? .3 : 1))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          m.Text(mine.isEmpty ? _t('Your part is done', 'तुमचा भाग पूर्ण') : _t('${mine.length} details still needed from you', 'तुमच्याकडून अजून ${mine.length} माहिती हवी'),
              key: const Key('det-mine-n'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: mine.isEmpty ? const Color(0xFF1E7A47) : sk.ink)),
          if (mine.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: m.Text(mine.join(' · '), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35))),
          if (hrWait.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: m.Text(_t('${hrWait.length} pending from the HR office', '${hrWait.length} HR office कडे pending'), key: const Key('det-hr-n'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _blue))),
          if (pct is num) ...[
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: (pct / 100).clamp(0.0, 1.0).toDouble(), minHeight: 7, backgroundColor: sk.hair, color: mine.isEmpty ? const Color(0xFF2E9A5E) : const Color(0xFFE6B94E))),
            const SizedBox(height: 5),
            Row(children: [Expanded(child: Text('Profile complete', mr: 'Profile पूर्ण', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sk.muted))), m.Text('${pct.round()}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sk.muted))]),
          ],
          if (mine.isNotEmpty && !left) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('det-fill'),
              style: FilledButton.styleFrom(backgroundColor: sk.accent, foregroundColor: sk.onAccent, minimumSize: const Size(0, 44), shape: const StadiumBorder()),
              onPressed: () {
                // the first part with something of his still empty – else the first part
                final g = groups.firstWhere((g) => (g['fields'] as List? ?? const []).whereType<Map>().any((f) => f['needed'] == true), orElse: () => groups.isEmpty ? const {} : groups.first);
                if (g.isNotEmpty) {
                  _edit(g);
                } else if (rowDefs.isNotEmpty) {
                  _row(rowDefs.first);
                }
              },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text('Fill now', mr: 'आता भरा'),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      // ---- the office's: locked
      if (widget.employee.isNotEmpty) ...[
        hrCard(key: const Key('det-Employee'), [
          head('Employee', 'Employee', side: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.lock_outline_rounded, size: 13, color: sk.faint), const SizedBox(width: 4), Text('HR office', mr: 'HR office', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sk.muted))]))),
          for (final r in widget.employee) row(tr('${r['label']}'), Row(children: [Expanded(child: val('${r['value']}')), lock()])),
        ]),
        const SizedBox(height: 12),
      ],
      // ---- his parts
      for (final g in groups) ...[
        hrCard(key: Key('det-g-${g['key']}'), [
          head('${g['name']}', g['key'] == 'secret' ? 'PF, ESIC व bank' : 'माझी माहिती', onEdit: () => _edit(g), key: Key('det-edit-${g['key']}')),
          for (final f in (g['fields'] as List? ?? const []).whereType<Map>())
            row(
              tr('${f['label']}'),
              f['dk'] == true
                  ? pill(_t('HR will fill', 'HR भरेल'), _blue)
                  : '${f['shown'] ?? ''}'.isNotEmpty
                      ? val('${f['shown']}')
                      : f['needed'] == true
                          ? pill(_t('+ Add', '+ भरा'), _gold)
                          : m.Text('–', style: TextStyle(fontSize: 14, color: sk.faint)),
              key: Key('det-f-${f['key']}'),
            ),
          if (g['key'] == 'secret' && wait != null) Padding(padding: const EdgeInsets.only(top: 6), child: pill(_t('Bank details waiting for HR approval', 'Bank details HR approval साठी थांबले'), const Color(0xFF8A5A00), key: const Key('det-bank-wait'))),
        ]),
        const SizedBox(height: 12),
      ],
      // ---- family, education, experience, skills
      if (rowDefs.isNotEmpty) ...[
        hrCard(key: const Key('det-rows'), [
          for (final d in rowDefs) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: Row(children: [
                Expanded(child: m.Text(tr('${d['name']}'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 14.5, fontWeight: FontWeight.w800, color: sk.ink))),
                if (!left)
                  GestureDetector(
                    key: Key('det-add-${d['key']}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _row(d),
                    child: Container(height: 32, padding: const EdgeInsets.symmetric(horizontal: 12), alignment: Alignment.center, decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(16)), child: Text('+ Add', mr: '+ जोडा', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.accent))),
                  ),
              ]),
            ),
            for (final r in ((p!['rows'] as Map?)?['${d['key']}'] as List? ?? const []).whereType<Map>())
              InkWell(
                key: Key('det-row-${r['id']}'),
                onTap: r['mine'] == true && !left ? () => _row(d, r) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Expanded(
                      child: m.Text(
                          [
                            for (final f in (d['fields'] as List? ?? const []).whereType<Map>())
                              if ('${(r['data'] as Map?)?[f['key']] ?? ''}'.isNotEmpty)
                                f['type'] == 'list'
                                    ? _name('${f['list']}', (r['data'] as Map)[f['key']])
                                    : f['type'] == 'yesno'
                                        ? ((r['data'] as Map)[f['key']] == true ? tr('${f['label']}') : '')
                                        : f['type'] == 'date'
                                            ? _dmy('${(r['data'] as Map)[f['key']]}')
                                            : '${(r['data'] as Map)[f['key']]}'
                          ].where((x) => x.isNotEmpty).join(' · '),
                          style: TextStyle(fontSize: 13.5, color: sk.ink, height: 1.35)),
                    ),
                    if (r['mine'] == true) Icon(Icons.chevron_right_rounded, size: 20, color: sk.faint) else lock(),
                  ]),
                ),
              ),
            Divider(height: 14, color: sk.hair),
          ],
        ]),
        const SizedBox(height: 12),
      ],
      // ---- the HR office's details
      if ((p!['hr'] as List? ?? const []).isNotEmpty) ...[
        hrCard(key: const Key('det-hr'), [
          head('From the HR office', 'HR office कडून', side: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.lock_outline_rounded, size: 13, color: sk.faint), const SizedBox(width: 4), Text('HR office', mr: 'HR office', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sk.muted))]))),
          for (final h in (p!['hr'] as List).whereType<Map>())
            row(tr('${h['label']}'), h['pending'] == true ? pill(_t('Pending from HR', 'HR कडे pending'), _blue, key: Key('det-pending-${h['label']}')) : Row(children: [Expanded(child: val('${h['value']}')), lock()])),
        ]),
        const SizedBox(height: 12),
      ],
    ]);
  }
}

/// One part of his details – his form: each detail; "I don't know" / "I don't have it" under it; Save.
class MyProfileForm extends StatefulWidget {
  const MyProfileForm({super.key, required this.call, required this.group, required this.lists});
  final HrCall call;
  final Map group;
  final Map lists;
  @override
  State<MyProfileForm> createState() => _MyProfileFormState();
}

class _MyProfileFormState extends State<MyProfileForm> {
  final ctl = <String, TextEditingController>{};
  final pick = <String, String>{}; // a list's chosen id
  final dk = <String>{}, na = <String>{};
  bool saving = false;
  String err = '';

  List<Map> get fields => [for (final f in (widget.group['fields'] as List? ?? const []).whereType<Map>()) f];

  @override
  void initState() {
    super.initState();
    for (final f in fields) {
      final k = '${f['key']}', v = '${f['value'] ?? ''}';
      if (f['dk'] == true) dk.add(k);
      if (v == 'NA') na.add(k);
      if (f['type'] == 'list') {
        if (v.isNotEmpty && v != 'NA') pick[k] = v;
      } else {
        ctl[k] = TextEditingController(text: v == 'NA' ? '' : v);
      }
    }
  }

  @override
  void dispose() {
    for (final c in ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    final data = <String, dynamic>{};
    for (final f in fields) {
      final k = '${f['key']}';
      if (dk.contains(k)) continue;
      if (na.contains(k)) {
        data[k] = 'NA';
      } else if (f['type'] == 'list') {
        data[k] = pick[k] ?? '';
      } else {
        data[k] = ctl[k]!.text.trim();
      }
    }
    setState(() => (saving = true, err = ''));
    try {
      final r = await widget.call({'action': 'myProfileSave', 'group': widget.group['key'], 'data': data, 'dk': dk.toList()});
      if (mounted) Navigator.of(context).pop(r);
    } on ApiError catch (e) {
      if (mounted) setState(() => (saving = false, err = e.message));
    } catch (_) {
      if (mounted) setState(() => (saving = false, err = _t('Not saved – check the network and try again.', 'Save झाले नाही – network तपासून पुन्हा करा.')));
    }
  }

  Future<void> _choose(Map f) async {
    final k = '${f['key']}', items = [for (final i in (widget.lists['${f['list']}'] as List? ?? const []).whereType<Map>()) i];
    final r = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: sk.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .8),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 18, 18, 12), children: [
            m.Text(tr('${f['label']}'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(height: 8),
            for (final i in items) ListTile(key: Key('pick-${i['id']}'), contentPadding: EdgeInsets.zero, title: m.Text('${i['name']}', style: TextStyle(fontSize: 15.5, color: sk.ink, fontWeight: pick[k] == '${i['id']}' ? FontWeight.w700 : FontWeight.w400)), trailing: pick[k] == '${i['id']}' ? Icon(Icons.check_rounded, color: sk.accent) : null, onTap: () => Navigator.of(c).pop('${i['id']}')),
            const SizedBox(height: 8),
            _OptionTile(key: const Key('pick-dk'), dk: true, onTap: () => Navigator.of(c).pop('dk')),
          ]),
        ),
      ),
    );
    if (r == null || !mounted) return;
    setState(() {
      if (r == 'dk') {
        dk.add(k);
        pick.remove(k);
      } else {
        dk.remove(k);
        pick[k] = r;
      }
    });
  }

  String _listName(Map f) {
    for (final i in (widget.lists['${f['list']}'] as List? ?? const []).whereType<Map>()) {
      if ('${i['id']}' == pick['${f['key']}']) return '${i['name']}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final bank = fields.any((f) => f['bank'] == true);
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: '${widget.group['name']}', mr: widget.group['key'] == 'secret' ? 'PF, ESIC व bank' : 'माझी माहिती', height: 100, below: [
        Text('Fill what you know. Don\'t know one? "I don\'t know" – the HR office fills it.', mr: 'जे माहीत आहे ते भरा. माहीत नसेल तर "I don\'t know" – HR office भरेल.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.3, color: sk.onHeadSoft)),
      ]),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(key: const Key('pf-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
              for (final f in fields) ...[
                if (f['bank'] == true && f == fields.firstWhere((x) => x['bank'] == true))
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 12),
                    child: Container(
                      key: const Key('pf-bank-note'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: _blue.withValues(alpha: .08), borderRadius: BorderRadius.circular(16), border: Border.all(color: _blue.withValues(alpha: .25))),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.info_rounded, size: 20, color: _blue),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Bank details go to the HR office for approval. They change only after approval – you are told by e-mail.', mr: 'Bank details HR office कडे approval साठी जातात. Approval नंतरच बदलतात – तुम्हाला e-mail ने कळवले जाते.', style: TextStyle(fontSize: 13, height: 1.4, color: sk.ink))),
                      ]),
                    ),
                  ),
                _field(f),
                const SizedBox(height: 14),
              ],
              if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: hrNote(err, key: const Key('pf-err'))),
              if (bank) const SizedBox(height: 4),
            ]),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(color: sk.card, boxShadow: const [BoxShadow(color: Color(0x14141E3C), blurRadius: 16, offset: Offset(0, -4))]),
            child: Row(children: [
              Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: const StadiumBorder()), onPressed: saving ? null : () => Navigator.of(context).maybePop(), child: Text('Cancel', mr: 'रद्द'))),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const Key('pf-save'),
                  style: FilledButton.styleFrom(backgroundColor: sk.accent, foregroundColor: sk.onAccent, minimumSize: const Size(0, 48), shape: const StadiumBorder()),
                  onPressed: saving ? null : _save,
                  child: saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : Text('Save', mr: 'Save'),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _field(Map f) {
    final k = '${f['key']}', isList = f['type'] == 'list', canNa = f['na'] == true;
    final label = Row(children: [
      Expanded(child: m.Text(tr('${f['label']}'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.muted))),
      if (f['needed'] == true && !dk.contains(k) && !na.contains(k)) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFFFF3D3).withValues(alpha: sk.dark ? .15 : 1), borderRadius: BorderRadius.circular(10)), child: Text('Needed', mr: 'हवे', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _gold))),
    ]);
    Widget chip(String text, Color c, VoidCallback clear) => Container(
          key: Key('pf-chip-$k'),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: sk.line, width: 1.5)),
          child: Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5), decoration: BoxDecoration(color: c.withValues(alpha: .1), borderRadius: BorderRadius.circular(15), border: Border.all(color: c.withValues(alpha: .3))), child: m.Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c))),
            const Spacer(),
            IconButton(key: Key('pf-clear-$k'), visualDensity: VisualDensity.compact, icon: Icon(Icons.close_rounded, size: 18, color: sk.faint), onPressed: clear),
          ]),
        );
    final Widget box;
    if (dk.contains(k)) {
      box = chip(_t('I don\'t know – HR will fill it', 'माहीत नाही – HR भरेल'), _blue, () => setState(() => dk.remove(k)));
    } else if (na.contains(k)) {
      box = chip(_t('I don\'t have it', 'माझ्याकडे नाही'), sk.muted, () => setState(() => na.remove(k)));
    } else if (isList) {
      final name = _listName(f);
      box = InkWell(
        key: Key('pf-$k'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => _choose(f),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: f['needed'] == true && name.isEmpty ? const Color(0xFFEBCB78) : sk.line, width: 1.5)),
          child: Row(children: [Expanded(child: m.Text(name.isEmpty ? _t('Choose', 'निवडा') : name, style: TextStyle(fontSize: 15.5, color: name.isEmpty ? sk.faint : sk.ink))), Icon(Icons.keyboard_arrow_down_rounded, color: sk.muted)]),
        ),
      );
    } else {
      final digits = f['type'] == 'digits' || f['type'] == 'mobile';
      box = TextField(
        key: Key('pf-$k'),
        controller: ctl[k],
        keyboardType: digits ? TextInputType.number : TextInputType.text,
        textCapitalization: f['type'] == 'ifsc' ? TextCapitalization.characters : TextCapitalization.words,
        style: TextStyle(fontSize: 15.5, color: sk.ink),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: f['needed'] == true && ctl[k]!.text.isEmpty ? const Color(0xFFFFFCF3).withValues(alpha: sk.dark ? .06 : 1) : sk.card,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: f['needed'] == true && ctl[k]!.text.isEmpty ? const Color(0xFFEBCB78) : sk.line, width: 1.5)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: sk.accent, width: 1.8)),
        ),
        onChanged: (_) => setState(() {}),
      );
    }
    final showOptions = !dk.contains(k) && !na.contains(k);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      label,
      const SizedBox(height: 6),
      box,
      if (showOptions)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(spacing: 4, children: [
            TextButton(key: Key('pf-dk-$k'), style: TextButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 6), foregroundColor: _gold), onPressed: () => setState(() => dk.add(k)), child: Text('I don\'t know', mr: 'माहीत नाही', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
            if (canNa) TextButton(key: Key('pf-na-$k'), style: TextButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 6), foregroundColor: _gold), onPressed: () => setState(() => na.add(k)), child: Text('I don\'t have it', mr: 'माझ्याकडे नाही', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          ]),
        ),
    ]);
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({super.key, required this.dk, required this.onTap});
  final bool dk;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: _blue.withValues(alpha: .08), borderRadius: BorderRadius.circular(14), border: Border.all(color: _blue, width: 1.4)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.help_rounded, color: _blue, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('I don\'t know', mr: 'माहीत नाही', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
                Text('The HR office fills it. You are not asked again.', mr: 'HR office भरेल. तुम्हाला पुन्हा विचारले जाणार नाही.', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35)),
              ]),
            ),
          ]),
        ),
      );
}

/// A family member / a qualification / an earlier job / a skill – added by him, or one of his own changed / removed.
class _RowSheet extends StatefulWidget {
  const _RowSheet({required this.call, required this.def, this.row, required this.lists});
  final HrCall call;
  final Map def;
  final Map? row;
  final Map lists;
  @override
  State<_RowSheet> createState() => _RowSheetState();
}

class _RowSheetState extends State<_RowSheet> {
  final ctl = <String, TextEditingController>{};
  final v = <String, dynamic>{};
  bool saving = false;
  String err = '';
  List<Map> get fields => [for (final f in (widget.def['fields'] as List? ?? const []).whereType<Map>()) f];

  @override
  void initState() {
    super.initState();
    final d = (widget.row?['data'] as Map?) ?? const {};
    for (final f in fields) {
      final k = '${f['key']}';
      if (f['type'] == 'list' || f['type'] == 'yesno' || f['type'] == 'date') {
        if (d[k] != null) v[k] = d[k];
      } else {
        ctl[k] = TextEditingController(text: d[k] == null ? '' : '${d[k]}');
      }
    }
  }

  @override
  void dispose() {
    for (final c in ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _go(Map<String, dynamic> body) async {
    setState(() => (saving = true, err = ''));
    try {
      final r = await widget.call(body);
      if (mounted) Navigator.of(context).pop(r);
    } on ApiError catch (e) {
      if (mounted) setState(() => (saving = false, err = e.message));
    } catch (_) {
      if (mounted) setState(() => (saving = false, err = _t('Not saved – check the network and try again.', 'Save झाले नाही – network तपासून पुन्हा करा.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.row != null;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 18, 18, 14), children: [
          m.Text(edit ? tr('${widget.def['name']}') : _t('Add a ${widget.def['one']}', '${tr('${widget.def['name']}')} जोडा'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(height: 14),
          for (final f in fields) ...[
            m.Text(tr('${f['label']}') + (f['need'] == true ? ' *' : ''), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sk.muted)),
            const SizedBox(height: 6),
            if (f['type'] == 'list')
              DropdownButtonFormField<String>(
                key: Key('rs-${f['key']}'),
                initialValue: v['${f['key']}'] == null ? null : '${v['${f['key']}']}',
                isExpanded: true,
                decoration: InputDecoration(isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                items: [for (final i in (widget.lists['${f['list']}'] as List? ?? const []).whereType<Map>()) DropdownMenuItem(value: '${i['id']}', child: m.Text('${i['name']}'))],
                onChanged: (x) => setState(() => v['${f['key']}'] = x),
              )
            else if (f['type'] == 'yesno')
              SegmentedButton<bool>(
                key: Key('rs-${f['key']}'),
                segments: [ButtonSegment(value: true, label: Text('Yes', mr: 'हो')), ButtonSegment(value: false, label: Text('No', mr: 'नाही'))],
                selected: {v['${f['key']}'] == true},
                onSelectionChanged: (s) => setState(() => v['${f['key']}'] = s.first),
              )
            else if (f['type'] == 'date')
              OutlinedButton(
                key: Key('rs-${f['key']}'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), alignment: Alignment.centerLeft, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () async {
                  final now = DateTime.now(), had = DateTime.tryParse('${v['${f['key']}'] ?? ''}');
                  final d = await showDatePicker(context: context, initialDate: had ?? DateTime(now.year - 20), firstDate: DateTime(1930), lastDate: now);
                  if (d != null) setState(() => v['${f['key']}'] = '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}');
                },
                child: m.Text(v['${f['key']}'] == null ? 'DD-MM-YYYY' : _dmy('${v['${f['key']}']}'), style: TextStyle(fontSize: 15, color: v['${f['key']}'] == null ? sk.faint : sk.ink)),
              )
            else
              TextField(
                key: Key('rs-${f['key']}'),
                controller: ctl['${f['key']}'],
                keyboardType: f['type'] == 'int' || f['type'] == 'mobile' ? TextInputType.number : TextInputType.text,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
            const SizedBox(height: 12),
          ],
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: hrNote(err, key: const Key('rs-err'))),
          Row(children: [
            if (edit)
              TextButton(
                key: const Key('rs-remove'),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFC22A1B)),
                onPressed: saving ? null : () => _go({'action': 'myRowRemove', 'row': widget.row!['id']}),
                child: Text('Remove', mr: 'काढा'),
              ),
            const Spacer(),
            FilledButton(
              key: const Key('rs-save'),
              style: FilledButton.styleFrom(backgroundColor: sk.accent, foregroundColor: sk.onAccent, minimumSize: const Size(120, 46), shape: const StadiumBorder()),
              onPressed: saving
                  ? null
                  : () => _go({
                        'action': 'myRowSave',
                        'kind': widget.def['key'],
                        if (edit) 'row': widget.row!['id'],
                        'data': {
                          for (final f in fields)
                            '${f['key']}': f['type'] == 'yesno' ? (v['${f['key']}'] == true ? 'yes' : v['${f['key']}'] == false ? 'no' : '') : (ctl['${f['key']}']?.text.trim() ?? v['${f['key']}'] ?? ''),
                        },
                      }),
              child: saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : Text(edit ? 'Save' : 'Add', mr: edit ? 'Save' : 'जोडा'),
            ),
          ]),
        ]),
      ),
    );
  }
}
