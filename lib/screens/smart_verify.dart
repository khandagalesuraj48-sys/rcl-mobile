part of 'smart_onboard.dart';

/* SMART ONBOARDING OF THE NEW KIND – THE OFFICER'S SCREENS IN THE APP (3.198.0 patch; his word of 06-12-2026 "HO BAKI KAM EK SATH CHALU KR";
 * the pictures 06–14 he approved). The same server actions, checks and access as the web (rcl-hr lib/act_smart.js – onbVerify, onbWork,
 * onbSalary, onbDecide):
 *   the counts of the site (06) · paper by paper: the original first (pinch to zoom, "Open original" inside the app), what LION read and
 *   where each field came from, "Request correction", "Save progress", "Verify & Next" (07–09) · the work: site, department, designation,
 *   joining date, project, work locations, reporting manager (10) · the salary DRAFT from the Monthly CTC – CTC, Gross and Net apart, only
 *   for who may see salaries (11) · the summary and "Send for approval"; the approver's Approve · Revert · Reject (12–13).
 * Nothing is kept on the phone; what he may not do is refused by the server with its own words. */

/// The counts of the site (picture 06) – a count shows its stage.
Widget smartCounts(Map b, String stage, void Function(String stage, String tab) on) {
  Widget one(String k, String en, String mr, String tab) => Padding(
        padding: const EdgeInsets.only(right: DS.s2, bottom: DS.s2),
        child: ChoiceChip(
          key: Key('so-count-$k'),
          label: m.Text('${b[k] ?? 0} · ${_t(en, mr)}'),
          selected: k == 'mine' ? stage.isEmpty : stage == k,
          onSelected: (_) => on(k == 'mine' ? '' : k, tab),
        ),
      );
  return Wrap(children: [
    one('mine', 'Waiting for you', 'तुमच्यासाठी', 'check'),
    one('verification', 'Pending verification', 'तपासणी बाकी', 'site'),
    one('correction', 'Correction required', 'दुरुस्ती हवी', 'site'),
    one('approval', 'Pending approval', 'मंजुरी बाकी', 'site'),
    one('employee', 'Waiting for the employee', 'employee कडे', 'site'),
    one('activated', 'Activated (30 days)', 'सुरू झाले (30 दिवस)', 'site'),
  ]);
}

/// a row of the list within the chosen count
bool smartStageOk(Map r, String stage) =>
    stage.isEmpty ||
    (stage == 'employee'
        ? (r['stage'] == 'invited' || r['stage'] == 'documents')
        : stage == 'activated'
            ? r['state'] == 'approved'
            : r['stage'] == stage);

class SmartVerifyV2 extends StatefulWidget {
  const SmartVerifyV2({super.key, required this.o, required this.ask, required this.width, required this.reload, required this.done});
  final Map o;
  final HrAsk ask;
  final double width;
  final Future<void> Function() reload;
  final Future<void> Function(Map? made, String words) done;
  @override
  State<SmartVerifyV2> createState() => _SmartVerifyV2State();
}

/// which fields each paper fills (as the web's workspace)
const _of = {
  'aadhaar:front': ['name', 'dob', 'gender', 'aadhaar'],
  'aadhaar:back': ['address_permanent', 'address_current', 'city', 'state', 'pin'],
  'pan': ['name', 'pan', 'father_name', 'dob'],
  'bank_passbook': ['bank_holder', 'bank_account', 'bank_ifsc', 'bank_name'],
  'education': ['education'],
};

class _SmartVerifyV2State extends State<SmartVerifyV2> {
  String k = '', err = '';
  bool busy = false;
  final _f = <String, TextEditingController>{};
  String _gender = '';
  // the work
  String dep = '', des = '', proj = '', rep = '';
  bool allPlaces = true;
  final places = <String>{};
  final joined = TextEditingController();
  // the salary
  String struct = '0';
  final yn = <String, String>{};

  Map get o => widget.o;
  Map get ver => (o['ver'] as Map?) ?? const {};
  Map get data => (o['data'] as Map?) ?? const {};
  List<Map> get papers => _maps(ver['papers']);
  bool get can => o['can'] == true;

  @override
  void initState() {
    super.initState();
    final first = papers.where((x) => x['state'] == 'waiting' || x['state'] == 'correction').firstOrNull;
    k = first != null ? '${first['key']}' : (ver['complete'] == true ? ((o['left'] as List? ?? const []).isEmpty ? 'summary' : 'work') : '${papers.firstOrNull?['key'] ?? 'work'}');
    final w = (o['work'] as Map?) ?? const {};
    dep = '${data['department_id'] ?? ''}';
    des = '${data['designation_id'] ?? ''}';
    proj = '${data['project_id'] ?? ''}';
    rep = '${w['reporting'] ?? ''}';
    allPlaces = w['places_mode'] != 'selected';
    places.addAll((w['place_ids'] as List? ?? const []).map((x) => '$x'));
    joined.text = _dmy(data['joined_on'] ?? '');
    final s = (o['salary'] as Map?) ?? const {};
    struct = '${(s['structure'] as Map?)?['id'] ?? 0}';
    for (final q in const ['pf', 'esic', 'pt', 'lwf']) {
      final v = ((s['flags'] as Map?) ?? const {})[q];
      yn[q] = v == true
          ? 'yes'
          : v == false
              ? 'no'
              : '';
    }
    _fill();
  }

  void _fill() {
    for (final c in _f.values) {
      c.dispose();
    }
    _f.clear();
    for (final q in _of[k] ?? const <String>[]) {
      if (q == 'gender') {
        _gender = '${data['gender'] ?? ''}';
      } else {
        _f[q] = TextEditingController(text: q == 'dob' ? _dmy(data[q] ?? '') : '${data[q] ?? ''}');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    joined.dispose();
    super.dispose();
  }

  void _go(String to) => setState(() {
        k = to;
        err = '';
        _fill();
      });

  Future<Map<String, dynamic>?> _call(Map<String, dynamic> body) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      return await widget.ask(body);
    } catch (e) {
      if (mounted) setState(() => err = soErr(e));
      return null;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Map<String, dynamic> _values() => {
        for (final e in _f.entries) e.key: e.key == 'dob' ? _ymd(e.value.text) : e.value.text.trim(),
        if ((_of[k] ?? const []).contains('gender')) 'gender': _gender,
      };

  Future<void> _verify(bool yes) async {
    final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': k, 'data': _values(), 'verify': yes});
    if (r == null || !mounted) return;
    donePop(context, yes ? _t('Verified', 'Verified') : _t('Saved – not verified yet', 'Save झाले – अजून verified नाही'));
    await widget.reload();
  }

  Future<void> _work() async {
    final r = await _call({
      'action': 'onbWork',
      'id': o['id'],
      'department_id': dep,
      'designation_id': des,
      'project_id': proj,
      'joined_on': _ymd(joined.text),
      'places_mode': allPlaces ? 'all' : 'selected',
      'place_ids': places.toList(),
      'reporting': rep
    });
    if (r == null || !mounted) return;
    donePop(context, _t('Work saved', 'काम save झाले'));
    await widget.reload();
  }

  Future<void> _salary() async {
    final r = await _call({'action': 'onbSalary', 'id': o['id'], 'structure_id': struct, ...yn});
    if (r == null || !mounted) return;
    donePop(context, _t('Salary draft saved – it stays a draft', 'Salary draft save झाला – तो draft च राहील'));
    await widget.reload();
  }

  Future<void> _decide(Map<String, dynamic> x, String words) async {
    final r = await _call({'action': 'onbDecide', 'id': o['id'], ...x});
    if (r == null || !mounted) return;
    await widget.done(r['made'] as Map?, words);
  }

  Future<String?> _why(String title) async {
    final c = TextEditingController();
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: m.Text(title),
        content: TextField(
            key: const Key('sv-why'),
            controller: c,
            maxLength: 300,
            maxLines: 3,
            decoration: InputDecoration(labelText: _t('Reason *', 'कारण *'), border: const OutlineInputBorder(), counterText: '')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel', mr: 'नको')),
          FilledButton(key: const Key('sv-why-ok'), onPressed: () => Navigator.pop(d, true), child: const Text('Send', mr: 'पाठवा'))
        ],
      ),
    );
    final w = c.text.trim();
    c.dispose();
    return yes == true ? w : null;
  }

  /// a correction (picture 09): this paper again and / or details he must give – to him, or one step back
  Future<void> _correct() async {
    final c = TextEditingController(), asked = <String>{};
    var again = k != 'work' && k != 'summary', to = 'emp';
    final fields = <(String, String)>[
      for (final g in _maps(o['form']))
        if (g['key'] != 'work')
          for (final f in _maps(g['fields']))
            if (f['key'] != 'mobile' && f['key'] != 'email') ('${f['key']}', '${f['label']}'),
    ];
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: Text('Request correction', mr: 'दुरुस्ती मागा'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              m.Text(_t('He sees exactly this and fixes only it. Everything already verified stays verified.', 'त्याला नेमके हेच दिसेल आणि तो फक्त हेच दुरुस्त करेल. Verified झालेले तसेच राहील.'),
                  style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
              const SizedBox(height: DS.s3),
              TextField(
                  key: const Key('sv-cor-why'),
                  controller: c,
                  maxLength: 300,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: _t('What is wrong *', 'काय चुकले *'), border: const OutlineInputBorder(), counterText: '')),
              if (k != 'work' && k != 'summary')
                CheckboxListTile(
                    key: const Key('sv-cor-again'),
                    contentPadding: EdgeInsets.zero,
                    value: again,
                    onChanged: (v) => set(() => again = v == true),
                    title: Text('He uploads this paper again', mr: 'तो हा कागद परत टाकेल')),
              m.Text(_t('He gives these details (optional)', 'ही माहिती द्यावी (हवे असल्यास)'), style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: sk.ink)),
              Wrap(spacing: DS.s2, children: [
                for (final f in fields)
                  FilterChip(key: Key('sv-cor-f-${f.$1}'), label: m.Text(f.$2), selected: asked.contains(f.$1), onSelected: (v) => set(() => v ? asked.add(f.$1) : asked.remove(f.$1))),
              ]),
              if ((o['step'] as num? ?? 0) > 0) ...[
                const SizedBox(height: DS.s3),
                DropdownButtonFormField<String>(
                  key: const Key('sv-cor-to'),
                  initialValue: to,
                  decoration: InputDecoration(labelText: _t('Send to', 'कोणाकडे'), border: const OutlineInputBorder()),
                  items: [
                    DropdownMenuItem(value: 'emp', child: Text('The employee', mr: 'Employee')),
                    DropdownMenuItem(value: 'step', child: Text('Back one step (the officer before)', mr: 'एक step मागे'))
                  ],
                  onChanged: (v) => set(() => to = v ?? 'emp'),
                ),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel', mr: 'नको')),
            FilledButton(key: const Key('sv-cor-send'), onPressed: () => Navigator.pop(d, true), child: const Text('Send', mr: 'पाठवा'))
          ],
        ),
      ),
    );
    final why = c.text.trim();
    c.dispose();
    if (yes != true) return;
    if (to == 'step') return _decide({'ok': false, 'step': true, 'note': why}, _t('Sent back one step', 'एक step मागे पाठवले'));
    await _decide(
        {'ok': false, 'note': why, 'paper': again ? k : '', 'fields': asked.toList()}, _t('Sent to ${o['name']} – only this is opened again', '${o['name']} कडे पाठवले – फक्त हेच परत उघडले'));
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final iv = (o['invite'] as Map?) ?? const {}, lists = (o['lists'] as Map?) ?? const {};
    String nm(String list, Object? id) => _maps(lists[list]).where((x) => '${x['id'] ?? x['code']}' == '$id').map((x) => '${x['name']}').firstOrNull ?? '${id ?? ''}';
    final steps = <Widget>[
      for (final p in papers)
        Padding(
          padding: const EdgeInsets.only(right: DS.s2, bottom: DS.s2),
          child: ChoiceChip(
            key: Key('sv-step-${p['key']}'),
            avatar: p['state'] == 'verified'
                ? const Icon(Icons.check_rounded, size: 16, color: _ok)
                : p['state'] == 'correction' || p['state'] == 'missing'
                    ? const Icon(Icons.error_rounded, size: 16, color: _bad)
                    : null,
            label: m.Text('${p['name']}'.replaceFirst('Aadhaar card – ', 'Aadhaar ').replaceFirst('Bank – passbook, cancelled cheque or bank letter', 'Bank') +
                (p['state'] == 'skipped' ? ' – ${_t('skipped', 'वगळले')}' : '')),
            selected: k == p['key'],
            onSelected: p['state'] == 'skipped' && !_maps(o['docs']).any((d) => _paperKey(d) == p['key']) ? null : (_) => _go('${p['key']}'),
          ),
        ),
      Padding(
          padding: const EdgeInsets.only(right: DS.s2, bottom: DS.s2),
          child: ChoiceChip(key: const Key('sv-step-work'), label: Text('Work & salary', mr: 'काम व पगार'), selected: k == 'work', onSelected: (_) => _go('work'))),
      Padding(
          padding: const EdgeInsets.only(bottom: DS.s2),
          child: ChoiceChip(key: const Key('sv-step-summary'), label: Text('Summary', mr: 'सारांश'), selected: k == 'summary', onSelected: (_) => _go('summary'))),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(width: w, key: const Key('sv-invite'), [
        Text('Invitation', mr: 'आमंत्रण', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
        const SizedBox(height: DS.s2),
        _kv(_t('Site', 'Site'), nm('sites', iv['site'])),
        _kv(_t('Department', 'Department'), '${iv['department'] ?? ''}'),
        _kv(_t('Designation', 'Designation'), '${iv['designation'] ?? ''}'),
        _kv(_t('Monthly CTC', 'Monthly CTC'), iv['ctc_hidden'] == true ? _t('Only for who may see salaries', 'फक्त पगार पाहू शकणाऱ्यांना') : _rs(iv['ctc'])),
        _kv(_t('Invited by', 'कोणी बोलावले'), '${iv['by'] ?? ''}'),
      ]),
      _card(width: w, key: const Key('sv-work'), [
        m.Text(_t('Verification – ${ver['done']} of ${ver['all']} papers', 'तपासणी – ${ver['all']} पैकी ${ver['done']} कागद'),
            key: const Key('sv-count'), style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w800, color: sk.ink)),
        m.Text(
            can
                ? (o['stage'] == 'verify' ? _t('It waits for you to verify', 'तुम्ही तपासायचे आहे') : _t('It waits for your approval', 'तुमच्या मंजुरीसाठी'))
                : _t('It waits for ${o['waits_for'] ?? 'HR'}', '${o['waits_for'] ?? 'HR'} कडे थांबले'),
            style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
        const SizedBox(height: DS.s3),
        Wrap(children: steps),
        if (err.isNotEmpty) _note(err, fg: _bad, bg: _badSoft, key: const Key('sv-err')),
        if (k == 'work') ..._workPane(nm) else if (k == 'summary') ..._sumPane(nm) else ..._paperPane(),
      ]),
      if (_maps(o['checks']).isNotEmpty)
        _card(width: w, [
          Text('Checks', mr: 'तपासण्या', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(height: DS.s2),
          for (final c in _maps(o['checks']))
            Padding(
              padding: const EdgeInsets.only(bottom: DS.s2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(
                    c['ok'] == true
                        ? Icons.check_circle_rounded
                        : c['ok'] == false
                            ? Icons.error_rounded
                            : Icons.info_rounded,
                    size: 20,
                    color: c['ok'] == true
                        ? _ok
                        : c['ok'] == false
                            ? _bad
                            : _blue),
                const SizedBox(width: DS.s2),
                Expanded(child: m.Text('${c['text']}', style: TextStyle(fontSize: DS.fsSm, color: sk.ink, height: 1.35))),
              ]),
            ),
          m.Text(_t('Initial checks by LION and the ERP – not a government authenticity check.', 'LION व ERP च्या प्राथमिक तपासण्या – सरकारी खातरजमा नाही.'),
              style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
        ]),
      _card(width: w, [
        Text('Where it is', mr: 'कुठे आहे', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
        const SizedBox(height: DS.s2),
        _road(_maps(o['road'])),
        for (final l in _maps(o['log']).reversed.take(10))
          m.Text('${_when(l['at'])} · ${l['name']} – ${l['what']} ${l['name_of'] ?? l['paper']}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      ]),
    ]);
  }

  Widget _kv(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: DS.s1),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: m.Text(a, style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
          Expanded(flex: 6, child: m.Text(b.isEmpty ? '–' : b, style: TextStyle(fontSize: DS.fs, color: sk.ink))),
        ]),
      );

  static String _rs(Object? v) {
    final n = num.tryParse('${v ?? ''}');
    if (n == null) return '–';
    final s = n.round().toString(), last = s.length > 3 ? s.substring(s.length - 3) : s;
    var rest = s.length > 3 ? s.substring(0, s.length - 3) : '';
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹ ${[...parts, last].join(',')}';
  }

  /// one paper (pictures 07–08): the original first, what LION read, the fields, the four actions
  List<Widget> _paperPane() {
    final p = papers.where((x) => x['key'] == k).firstOrNull ?? const {}, d = _maps(o['docs']).where((x) => _paperKey(x) == k).firstOrNull;
    if (d == null)
      return [
        _note(
            p['state'] == 'missing'
                ? _t('${p['name']} was not attached.', '${p['name']} जोडलेला नाही.')
                : '${p['name']} – ${_t('skipped', 'वगळले')}${'${p['why'] ?? ''}'.isNotEmpty ? ': "${p['why']}"' : ''}',
            fg: sk.muted,
            bg: sk.hair)
      ];
    final pdf = '${d['mime']}'.contains('pdf'),
        seen = (d['seen'] as Map?) ?? const {},
        read = (d['read'] as Map?) ?? const {},
        saved = (d['saved'] as Map?) ?? const {},
        fixed = (o['fixed'] as List? ?? const []).map((x) => '$x').toList();
    const kinds = {'aadhaar': 'an Aadhaar card', 'pan': 'a PAN card', 'bank_passbook': 'a bank paper', 'driving_licence': 'a driving licence', 'education': 'an education certificate'};
    String src(String q) => saved.containsKey(q)
        ? _t('from this paper (LION)', 'या कागदावरून (LION)')
        : fixed.contains(q)
            ? _t('corrected by HR', 'HR ने दुरुस्त केले')
            : '${data[q] ?? ''}'.isNotEmpty
                ? _t('given by the employee', 'employee ने दिले')
                : _t('not on the paper', 'कागदावर नाही');
    final idx = [...papers.map((x) => '${x['key']}'), 'work', 'summary'].indexOf(k);
    return [
      if (pdf)
        _note(_t('A PDF – "Open original" shows its pages.', 'PDF – "Original उघडा" ने पाने दिसतील.'), fg: sk.muted, bg: sk.hair)
      else if ('${d['url'] ?? ''}'.isNotEmpty)
        ClipRRect(
          borderRadius: BorderRadius.circular(DS.rCtl),
          child: Container(
            height: 280,
            color: sk.hair,
            child: InteractiveViewer(
                maxScale: 5,
                child: Image.network('${d['url']}',
                    key: Key('sv-img-$k'), fit: BoxFit.contain, errorBuilder: (c, e, s) => Center(child: m.Text(_t('The photo could not be opened.', 'Photo उघडला नाही.'))))),
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('sv-open'),
          icon: const Icon(Icons.open_in_full_rounded, size: 18),
          label: Text('Open original', mr: 'Original उघडा'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => FileViewer(title: '${p['name']}', files: [ViewFile(name: '${p['name']}', mime: '${d['mime'] ?? ''}', sub: _when(d['at']), link: () async => '${d['url']}')]))),
        ),
      ),
      _note(
          seen['ok'] == true
              ? _t('LION checked: this is ${kinds[seen['kind']] ?? 'the right paper'}.', 'LION ने तपासले: हा योग्य कागद आहे.')
              : _t('LION did not check what this paper is – look at it yourself.', 'LION ने हा कागद तपासला नाही – स्वतः पाहा.'),
          fg: seen['ok'] == true ? _ok : _warn,
          bg: seen['ok'] == true ? _okSoft : _warnSoft,
          key: const Key('sv-seen')),
      if (p['state'] == 'verified') _note('✓ ${_t('Verified by', 'Verified –')} ${p['by']} · ${_when(p['at'])}', fg: _ok, bg: _okSoft),
      for (final q in _of[k] ?? const <String>[])
        Padding(
          padding: const EdgeInsets.only(bottom: DS.s3),
          child: q == 'gender'
              ? DropdownButtonFormField<String>(
                  key: const Key('sv-f-gender'),
                  initialValue: const ['male', 'female', 'other'].contains(_gender) ? _gender : null,
                  decoration: InputDecoration(labelText: _label[q], helperText: src(q), border: const OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'male', child: m.Text('Male')),
                    DropdownMenuItem(value: 'female', child: m.Text('Female')),
                    DropdownMenuItem(value: 'other', child: m.Text('Other'))
                  ],
                  onChanged: can ? (v) => _gender = v ?? '' : null,
                )
              : TextField(
                  key: Key('sv-f-$q'),
                  controller: _f[q],
                  enabled: can,
                  maxLines: q.startsWith('address') ? 3 : 1,
                  decoration: InputDecoration(labelText: '${_label[q] ?? q}${q == 'dob' ? ' (DD-MM-YYYY)' : ''}', helperText: src(q), border: const OutlineInputBorder())),
        ),
      if (read.isNotEmpty)
        Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              key: const Key('sv-read'),
              tilePadding: EdgeInsets.zero,
              title: Text('What LION read', mr: 'LION ने काय वाचले'),
              children: [
                for (final e in read.entries.where((e) => !const {'readable', 'kind', 'side'}.contains(e.key) && '${e.value}'.isNotEmpty))
                  _kv(_label['${e.key}'] ?? '${e.key}', _show('${e.key}', e.value))
              ],
            )),
      if (can)
        Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          if (idx > 0)
            OutlinedButton(
                key: const Key('sv-prev'),
                style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())),
                onPressed: busy ? null : () => _go([...papers.map((x) => '${x['key']}'), 'work', 'summary'][idx - 1]),
                child: const Text('‹ Previous', mr: '‹ मागे')),
          OutlinedButton(
              key: const Key('sv-correct'),
              style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())),
              onPressed: busy ? null : _correct,
              child: const Text('Request correction…', mr: 'दुरुस्ती मागा…')),
          OutlinedButton(
              key: const Key('sv-save'),
              style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())),
              onPressed: busy ? null : () => _verify(false),
              child: const Text('Save progress', mr: 'Save करा')),
          FilledButton(
              key: const Key('sv-verify'),
              style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl())),
              onPressed: busy ? null : () => _verify(true),
              child: const Text('Verify & Next ›', mr: 'Verify करा व पुढे ›')),
        ]),
    ];
  }

  /// the work (picture 10) and the salary draft (picture 11)
  List<Widget> _workPane(String Function(String, Object?) nm) {
    final lists = (o['lists'] as Map?) ?? const {}, w = (o['work'] as Map?) ?? const {}, iv = (o['invite'] as Map?) ?? const {}, site = '${data['site'] ?? o['site'] ?? ''}';
    DropdownButtonFormField<String> drop(String key, String label, String v, List<(String, String)> opts, ValueChanged<String> on) => DropdownButtonFormField<String>(
          key: Key('sv-w-$key'),
          initialValue: opts.any((x) => x.$1 == v) ? v : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          items: [for (final x in opts) DropdownMenuItem(value: x.$1, child: m.Text(x.$2, overflow: TextOverflow.ellipsis))],
          onChanged: can ? (x) => setState(() => on(x ?? '')) : null,
        );
    const gap = SizedBox(height: DS.s3);
    final head = '${w['head'] ?? ''}';
    return [
      Text('From the invitation', mr: 'आमंत्रणातून', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
      _kv(_t('Site', 'Site'), nm('sites', site)),
      _kv(_t('Monthly CTC', 'Monthly CTC'), iv['ctc_hidden'] == true ? _t('Only for who may see salaries', 'फक्त पगार पाहू शकणाऱ्यांना') : _rs(iv['ctc'])),
      gap,
      drop('dep', _t('Department', 'Department'), dep, [for (final x in _maps(lists['departments'])) ('${x['id']}', '${x['name']}')], (x) => dep = x),
      gap,
      drop('des', _t('Designation', 'Designation'), des, [for (final x in _maps(lists['designations'])) ('${x['id']}', '${x['name']}')], (x) => des = x),
      m.Text(
          _t('Given by ${iv['by'] ?? 'who started it'}. Change only if needed – the change is written in the history.', '${iv['by'] ?? ''} यांनी दिले. गरज असेल तरच बदला – बदल इतिहासात लिहिला जातो.'),
          style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      gap,
      Text('Still to set', mr: 'अजून ठरवायचे', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
      gap,
      TextField(
          key: const Key('sv-w-joined'),
          controller: joined,
          enabled: can,
          decoration: InputDecoration(labelText: _t('Joining date * (DD-MM-YYYY)', 'Joining date * (DD-MM-YYYY)'), border: const OutlineInputBorder())),
      gap,
      drop('proj', _t('Project *', 'Project *'), proj, [for (final x in _maps(lists['projects']).where((x) => '${x['site']}' == site)) ('${x['id']}', '${x['name']}')], (x) => proj = x),
      gap,
      drop(
          'rep',
          _t('Reporting manager', 'Reporting manager'),
          rep,
          [
            (
              '',
              head.isNotEmpty ? _t('The head of his department (by itself)', 'त्याच्या department चा head (आपोआप)') : _t('The head of his department, when one is set', 'department चा head ठरल्यावर')
            ),
            for (final e in _maps(o['people'])) ('${e['id']}', '${e['name']} (${e['code']})${e['id'] == head ? ' – ${_t('head of the department', 'department head')}' : ''}')
          ],
          (x) => rep = x),
      gap,
      Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
              key: const Key('sv-w-all'),
              contentPadding: EdgeInsets.zero,
              value: allPlaces,
              onChanged: can ? (v) => setState(() => allPlaces = v) : null,
              title: Text('All places of the project', mr: 'Project ची सगळी ठिकाणे'))),
      if (!allPlaces)
        for (final pl in _maps(o['places']))
          Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                  key: Key('sv-w-pl-${pl['id']}'),
                  contentPadding: EdgeInsets.zero,
                  value: places.contains('${pl['id']}'),
                  onChanged: can ? (v) => setState(() => v == true ? places.add('${pl['id']}') : places.remove('${pl['id']}')) : null,
                  title: m.Text('${pl['name']}'))),
      if ('${w['set_by'] ?? ''}'.isNotEmpty)
        m.Text(_t('Set by ${w['set_by']} · ${_when(w['set_at'])}', '${w['set_by']} · ${_when(w['set_at'])}'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      if (can)
        Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
                key: const Key('sv-work-save'),
                style: FilledButton.styleFrom(minimumSize: Size(160, DS.ctl())),
                onPressed: busy ? null : _work,
                child: const Text('Save the work', mr: 'काम save करा'))),
      const SizedBox(height: DS.s5),
      Row(children: [
        Expanded(child: Text('Salary – draft from the Monthly CTC', mr: 'Salary – Monthly CTC वरून draft', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink))),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: DS.s2, vertical: DS.s1),
            decoration: BoxDecoration(color: _warnSoft, borderRadius: BorderRadius.circular(6)),
            child: const m.Text('DRAFT – not active', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _warn))),
      ]),
      const SizedBox(height: DS.s2),
      ...(o['salary'] is Map
          ? _salPane((o['salary'] as Map))
          : [
              m.Text(_t('The salary draft is seen only by who may see salaries (and the HO HR).', 'Salary draft फक्त पगार पाहू शकणाऱ्यांना (व HO HR ला) दिसतो.'),
                  style: TextStyle(fontSize: DS.fsSm, color: sk.muted))
            ]),
    ];
  }

  List<Widget> _salPane(Map s) {
    Widget money(String a, Object? v, String sub) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(DS.s3),
            decoration: BoxDecoration(border: Border.all(color: sk.line), borderRadius: BorderRadius.circular(DS.rCtl)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text(a, style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
              m.Text(v == null ? '–' : _rs(v), style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w800, color: sk.ink)),
              m.Text(sub, style: TextStyle(fontSize: 12, color: sk.muted)),
            ]),
          ),
        );
    const en = {'epf': 'Employer PF', 'eps': 'Employer pension (EPS)', 'edli': 'EDLI', 'pf_admin': 'PF admin charges', 'esic': 'Employer ESIC', 'lwf': 'Employer LWF'},
        dn = {'pf': 'PF (his)', 'esic': 'ESIC (his)', 'pt': 'Profession Tax', 'lwf': 'LWF (his)'};
    return [
      m.Text(
          _t('Prepared with the company\'s APPROVED payroll settings only. Nothing is active until his final approval – then it becomes a salary proposal that waits for its own approval.',
              'फक्त कंपनीच्या मंजूर payroll settings वरून. अंतिम मंजुरीपर्यंत काहीही सुरू नाही – मग तो salary proposal बनून त्याच्या स्वतःच्या मंजुरीसाठी जाईल.'),
          style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      const SizedBox(height: DS.s2),
      Row(children: [
        money(_t('Monthly CTC', 'Monthly CTC'), s['ctc'], _t('the invitation', 'आमंत्रण')),
        const SizedBox(width: DS.s2),
        money(_t('Gross', 'Gross'), s['gross'], _t('CTC − employer', 'CTC − employer')),
        const SizedBox(width: DS.s2),
        money(_t('Net (estimate)', 'Net (अंदाज)'), s['net'], _t('gross − his', 'gross − त्याचे'))
      ]),
      const SizedBox(height: DS.s2),
      for (final p in _maps(s['parts'])) _kv('${p['name']}', _rs(p['amount'])),
      for (final e in ((s['employer'] as Map?) ?? const {}).entries) _kv(en[e.key] ?? '${e.key}', _rs(e.value)),
      for (final e in ((s['deductions'] as Map?) ?? const {}).entries) _kv(dn[e.key] ?? '${e.key}', '− ${_rs(e.value)}'),
      for (final n in (s['notes'] as List? ?? const [])) _note('$n', fg: _warn, bg: _warnSoft),
      if (s['may_edit'] == true) ...[
        DropdownButtonFormField<String>(
          key: const Key('sv-s-struct'),
          initialValue: [('0'), for (final x in _maps(s['structures'])) '${x['id']}'].contains(struct) ? struct : '0',
          isExpanded: true,
          decoration: InputDecoration(labelText: _t('Salary structure', 'Salary structure'), border: const OutlineInputBorder()),
          items: [
            DropdownMenuItem(value: '0', child: Text('No structure', mr: 'Structure नाही')),
            for (final x in _maps(s['structures'])) DropdownMenuItem(value: '${x['id']}', child: m.Text('${x['name']}'))
          ],
          onChanged: (v) => setState(() => struct = v ?? '0'),
        ),
        const SizedBox(height: DS.s3),
        for (final q in const [('pf', 'PF applies'), ('esic', 'ESIC applies'), ('pt', 'Profession Tax applies'), ('lwf', 'LWF applies')]) ...[
          DropdownButtonFormField<String>(
            key: Key('sv-s-${q.$1}'),
            initialValue: yn[q.$1] ?? '',
            decoration: InputDecoration(labelText: q.$2, border: const OutlineInputBorder()),
            items: [
              DropdownMenuItem(value: '', child: Text('Not decided', mr: 'ठरले नाही')),
              DropdownMenuItem(value: 'yes', child: Text('Yes', mr: 'हो')),
              DropdownMenuItem(value: 'no', child: Text('No', mr: 'नाही'))
            ],
            onChanged: (v) => setState(() => yn[q.$1] = v ?? ''),
          ),
          const SizedBox(height: DS.s3),
        ],
        Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
                key: const Key('sv-sal-save'),
                style: FilledButton.styleFrom(minimumSize: Size(160, DS.ctl())),
                onPressed: busy ? null : _salary,
                child: m.Text(s['reviewed'] != null ? _t('Count again & save', 'परत मोजा व save करा') : _t('Review & save the draft', 'Draft तपासून save करा')))),
      ],
      const SizedBox(height: DS.s2),
      m.Text(
          s['reviewed'] is Map
              ? _t('Reviewed by ${(s['reviewed'] as Map)['name']} · ${_when((s['reviewed'] as Map)['at'])}', '${(s['reviewed'] as Map)['name']} यांनी तपासले · ${_when((s['reviewed'] as Map)['at'])}')
              : _t('Not reviewed yet – without a review no salary proposal is made at his approval (the HO HR sets it later).',
                  'अजून तपासले नाही – तपासल्याशिवाय मंजुरीवेळी salary proposal बनणार नाही (HO HR नंतर ठरवेल).'),
          style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
    ];
  }

  /// the summary (picture 12) and the decision (picture 13)
  List<Widget> _sumPane(String Function(String, Object?) nm) {
    final left = (o['left'] as List? ?? const []).map((x) => '$x').toList(), w = (o['work'] as Map?) ?? const {}, s = (o['salary'] as Map?);
    String vk(String key) {
      final x = papers.where((y) => y['key'] == key).firstOrNull;
      return x == null
          ? '–'
          : x['state'] == 'verified'
              ? _t('✓ verified', '✓ verified')
              : x['state'] == 'skipped'
                  ? _t('skipped', 'वगळले')
                  : '${x['state']}';
    }

    final placesTxt = w['places_mode'] == 'selected'
        ? _maps(o['places']).where((p) => (w['place_ids'] as List? ?? const []).contains(p['id'])).map((p) => '${p['name']}').join(', ')
        : _t('All places of the project', 'Project ची सगळी ठिकाणे');
    final repTxt = '${w['reporting'] ?? ''}'.isNotEmpty
        ? (_maps(o['people']).where((e) => e['id'] == w['reporting']).map((e) => '${e['name']}').firstOrNull ?? '')
        : _t('The head of his department', 'department head');
    final verify = o['stage'] == 'verify', last = o['last'] == true, step = (o['step'] as num? ?? 0) > 0;
    Widget sec(String en, String mr, List<(String, String)> rows) => Padding(
          padding: const EdgeInsets.only(bottom: DS.s3),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(en, mr: mr, style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)), for (final r in rows) _kv(r.$1, r.$2)]),
        );
    return [
      sec('Personal', 'वैयक्तिक', [
        (_t('Name', 'नाव'), '${data['name'] ?? ''}'),
        (_t('Date of birth', 'जन्मतारीख'), _dmy(data['dob'] ?? '')),
        (_t('Gender', 'Gender'), _show('gender', data['gender'])),
        (_t('Address', 'पत्ता'), '${data['address_current'] ?? ''}'),
        (_t('Emergency', 'Emergency'), [data['emergency_name'], data['emergency_relation']].where((x) => '${x ?? ''}'.isNotEmpty).join(' · '))
      ]),
      sec('Contact & documents', 'संपर्क व कागदपत्रे', [
        (_t('Mobile', 'Mobile'), '${o['mobile'] ?? ''}'),
        (_t('E-mail', 'E-mail'), '${o['email'] ?? ''}'),
        ('Aadhaar', vk('aadhaar:front')),
        ('PAN', vk('pan')),
        (_t('Bank', 'Bank'), vk('bank_passbook')),
        (_t('Photo', 'Photo'), vk('photo'))
      ]),
      sec('Employment', 'नोकरी', [
        (_t('Site', 'Site'), nm('sites', data['site'])),
        (_t('Project', 'Project'), nm('projects', data['project_id'])),
        (_t('Work locations', 'कामाची ठिकाणे'), placesTxt),
        (_t('Department', 'Department'), nm('departments', data['department_id'])),
        (_t('Designation', 'Designation'), nm('designations', data['designation_id'])),
        (_t('Reporting manager', 'Reporting manager'), repTxt),
        (_t('Joining date', 'Joining date'), _dmy(data['joined_on'] ?? ''))
      ]),
      if (s != null)
        sec('Salary (draft)', 'Salary (draft)', [
          (_t('Monthly CTC', 'Monthly CTC'), _rs(s['ctc'])),
          (_t('Gross / Net', 'Gross / Net'), s['gross'] == null ? '–' : '${_rs(s['gross'])} / ${_rs(s['net'])}'),
          (_t('Reviewed', 'तपासले'), s['reviewed'] is Map ? '${(s['reviewed'] as Map)['name']}' : _t('not yet', 'अजून नाही'))
        ]),
      sec('Verification', 'तपासणी', [(_t('Papers', 'कागद'), _t('${ver['done']} of ${ver['all']} verified', '${ver['all']} पैकी ${ver['done']} verified'))]),
      Text('Still required', mr: 'अजून बाकी', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
      if (left.isEmpty)
        m.Text(_t('Nothing ✓', 'काही नाही ✓'), key: const Key('sv-left-none'), style: const TextStyle(color: _ok))
      else
        for (final l in left) m.Text('• $l', style: TextStyle(fontSize: DS.fsSm, color: _bad)),
      const SizedBox(height: DS.s3),
      if (can)
        Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          FilledButton(
            key: const Key('sv-send'),
            style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl())),
            onPressed: busy || (verify && left.isNotEmpty)
                ? null
                : () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        content: m.Text(last
                            ? _t('Approve? His employee code is made, his papers and work go to the Employee Master, the salary draft becomes a proposal for its own approval – and he is told.',
                                'मंजूर करायचे? Employee code बनेल, कागदपत्रे व काम Employee Master मध्ये जाईल, salary draft proposal बनेल – आणि त्याला कळवले जाईल.')
                            : _t('Send it on to ${o['next']}?', '${o['next']} कडे पाठवायचे?')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No', mr: 'नाही')),
                          FilledButton(key: const Key('sv-yes'), onPressed: () => Navigator.pop(c, true), child: const Text('Yes', mr: 'हो'))
                        ],
                      ),
                    );
                    if (yes == true) await _decide({'ok': true}, _t('Done – it goes on', 'झाले – पुढे गेले'));
                  },
            child: m.Text(last
                ? _t('Approve – make the employee', 'मंजूर – employee बनवा')
                : verify
                    ? _t('Send for approval → ${o['next']}', 'मंजुरीसाठी पाठवा → ${o['next']}')
                    : _t('Approve – send on', 'मंजूर – पुढे पाठवा')),
          ),
          if (step)
            OutlinedButton(
                key: const Key('sv-stepback'),
                style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())),
                onPressed: busy
                    ? null
                    : () async {
                        final why = await _why(_t('Revert to the officer', 'officer कडे परत'));
                        if (why != null) await _decide({'ok': false, 'step': true, 'note': why}, _t('Sent back one step', 'एक step मागे पाठवले'));
                      },
                child: const Text('Revert to the officer…', mr: 'Officer कडे परत…')),
          OutlinedButton(
              key: const Key('sv-back-emp'),
              style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())),
              onPressed: busy ? null : _correct,
              child: const Text('Send back to the employee…', mr: 'Employee ला परत…')),
          OutlinedButton(
              key: const Key('sv-reject'),
              style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl()), foregroundColor: _bad),
              onPressed: busy
                  ? null
                  : () async {
                      final why = await _why(_t('Reject – close it for good', 'नाकारा – कायमचे बंद'));
                      if (why != null) await _decide({'ok': false, 'close': true, 'note': why}, _t('Closed', 'बंद केले'));
                    },
              child: const Text('Reject…', mr: 'नाकारा…')),
        ]),
    ];
  }
}
