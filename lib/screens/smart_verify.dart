part of 'smart_onboard.dart';

/* SMART ONBOARDING OF THE NEW KIND – THE OFFICER'S SCREENS IN THE APP. (3.201.0 – his approved step-by-step pictures of 06-12-2026: "verify and
 * approval sathi step astil ti step kel trch next step war ata konte step war aahe ani pudhchi konti step aahe he dsaw … draft mhanun save pn
 * krta yaw … ek jri step amdhli step rahili tri sanagyla haw h e rahile he kra mg pudhe"; "ok he final aahe".) The same server actions, checks
 * and access as the web (rcl-hr lib/act_smart.js – onbVerify, onbWork, onbSalary, onbSeen, onbDecide):
 *   WHO VERIFIES – one step a paper attached (Aadhaar · Aadhaar back · PAN · Bank · Photo …) · Work · Salary (only for who may see it) · Send;
 *   WHO APPROVES – Papers · Work · Salary · Approve.
 *   Always "Step X of N – … · Next: …"; each step shows what is done ✓ and "Still left in this step (n)"; "Next" opens only when nothing is
 *   left; a later step is not opened before the earlier one is done; "Save as draft" keeps it. The server refuses the same.
 * Nothing is kept on the phone but the step he was on while the app runs; what he may not do is refused by the server with its own words. */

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

/// which fields each paper shows (as the web's steps); what each must carry comes from the server (`need`)
const _of = {
  'aadhaar:front': ['name', 'dob', 'gender', 'aadhaar'],
  'aadhaar:back': ['address_permanent', 'address_current', 'city', 'state', 'pin'],
  'pan': ['name', 'pan', 'dob', 'father_name'],
  'bank_passbook': ['bank_holder', 'bank_account', 'bank_ifsc', 'bank_name'],
  'education': ['education'],
};
const _navy = Color(0xFF10233F);

/// the step a person was on – kept while the app runs (a save reads the onboarding again)
final _svAt = <String, String>{};

class _SvStep {
  const _SvStep(this.k, this.name, this.long, this.done, [this.paper]);
  final String k, name, long;
  final bool done;
  final Map? paper;
}

String _svShort(String k, String name) =>
    const {'aadhaar:front': 'Aadhaar', 'aadhaar:back': 'Aadhaar back', 'pan': 'PAN', 'bank_passbook': 'Bank', 'education': 'Education', 'licence': 'Licence', 'photo': 'Photo'}[k] ?? name;
String _svLong(String k, String name) =>
    {'aadhaar:front': _t('Aadhaar card', 'आधार कार्ड'), 'aadhaar:back': _t('Aadhaar card – back', 'आधार कार्ड – मागची बाजू'), 'pan': _t('PAN card', 'PAN कार्ड'), 'bank_passbook': _t('Bank (passbook / cheque)', 'Bank (passbook / cheque)'), 'photo': _t('Photo', 'फोटो')}[k] ??
    name;
const _said = {
  'aadhaar:front': ('Name, date of birth, gender, number – checked with the original', 'नाव, जन्मतारीख, gender, नंबर – मूळ कागदाशी तपासले'),
  'aadhaar:back': ('Address – checked with the original', 'पत्ता – मूळ कागदाशी तपासला'),
  'pan': ('Name, PAN, date of birth, father\'s name – checked', 'नाव, PAN, जन्मतारीख, वडिलांचे नाव – तपासले'),
  'bank_passbook': ('Account, IFSC, holder\'s name – checked', 'खाते, IFSC, खातेदाराचे नाव – तपासले'),
  'photo': ('A clear photo of his face', 'चेहऱ्याचा स्पष्ट फोटो'),
};

class _SmartVerifyV2State extends State<SmartVerifyV2> {
  String k = '', err = '';
  bool busy = false, tick = false;
  final _f = <String, TextEditingController>{};
  final _was = <String, String>{};
  String _gender = '', _gWas = '';
  // the work
  String dep = '', des = '', proj = '', rep = '';
  bool allPlaces = true;
  final places = <String>{};
  final joined = TextEditingController(), projNew = TextEditingController();
  // the salary
  String struct = '0';
  final yn = <String, String>{};
  // the steps' row: the one he is on is brought into sight (a phone shows 4–5 of 7)
  final _barCtl = ScrollController();
  final _nowKey = GlobalKey();

  void _showNow() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final r = _nowKey.currentContext?.findRenderObject();
        if (r != null && mounted && _barCtl.hasClients) _barCtl.position.ensureVisible(r, alignment: .5);
      });

  Map get o => widget.o;
  Map get ver => (o['ver'] as Map?) ?? const {};
  Map get data => (o['data'] as Map?) ?? const {};
  Map get seen => (o['seen'] as Map?) ?? const {};
  List<Map> get papers => _maps(ver['papers']);
  bool get can => o['can'] == true;
  bool get approver => can && o['stage'] != 'verify';
  String get id => '${o['id']}';

  List<_SvStep> _steps() {
    final s = o['salary'] as Map?;
    if (approver) {
      return [
        _SvStep('papers', _t('Papers', 'कागद'), _t('Papers', 'कागदपत्रे'), seen['papers'] != null),
        _SvStep('work2', _t('Work', 'काम'), _t('Work', 'काम'), seen['work'] != null),
        if (s != null) _SvStep('salary2', _t('Salary', 'पगार'), _t('Salary (draft)', 'पगार (draft)'), seen['salary'] != null),
        _SvStep('approve', _t('Approve', 'मंजुरी'), _t('Approve', 'मंजुरी'), false),
      ];
    }
    final docs = _maps(o['docs']);
    return [
      for (final p in papers)
        if (p['state'] != 'skipped' || docs.any((d) => _paperKey(d) == p['key'])) _SvStep('${p['key']}', _svShort('${p['key']}', '${p['name']}'), _svLong('${p['key']}', '${p['name']}'), p['state'] == 'verified', p),
      _SvStep('work', _t('Work', 'काम'), _t('Work', 'काम'), '${data['project_id'] ?? ''}'.isNotEmpty && '${data['joined_on'] ?? ''}'.isNotEmpty),
      if (s != null) _SvStep('salary', _t('Salary', 'पगार'), _t('Salary (draft)', 'पगार (draft)'), s['reviewed'] != null || seen['salary'] != null),
      _SvStep('send', can ? _t('Send', 'पाठवा') : _t('Summary', 'सारांश'), can ? (o['last'] == true ? _t('Approve', 'मंजुरी') : _t('Send for approval', 'मंजुरीसाठी पाठवा')) : _t('Summary', 'सारांश'), false),
    ];
  }

  int _first(List<_SvStep> s) {
    var i = 0;
    while (i < s.length - 1 && s[i].done) {
      i++;
    }
    return i;
  }

  @override
  void initState() {
    super.initState();
    final s = _steps(), f = _first(s), at = _svAt[id], ai = s.indexWhere((x) => x.k == at);
    k = at != null && ai >= 0 && (!can || ai <= f) ? at : (can ? s[f].k : s.last.k);
    final w = (o['work'] as Map?) ?? const {};
    dep = '${data['department_id'] ?? ''}';
    des = '${data['designation_id'] ?? ''}';
    proj = '${data['project_id'] ?? ''}';
    rep = '${w['reporting'] ?? ''}';
    allPlaces = w['places_mode'] != 'selected';
    places.addAll((w['place_ids'] as List? ?? const []).map((x) => '$x'));
    joined.text = _dmy(data['joined_on'] ?? '');
    final sal = (o['salary'] as Map?) ?? const {};
    struct = '${(sal['structure'] as Map?)?['id'] ?? 0}';
    for (final q in const ['pf', 'esic', 'pt', 'lwf']) {
      final v = ((sal['flags'] as Map?) ?? const {})[q];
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
    _was.clear();
    for (final q in _of[k] ?? const <String>[]) {
      if (q == 'gender') {
        _gender = _gWas = '${data['gender'] ?? ''}';
      } else {
        _f[q] = TextEditingController(text: q == 'dob' ? _dmy(data[q] ?? '') : '${data[q] ?? ''}');
        _was[q] = _f[q]!.text;
      }
    }
    tick = k == 'papers' || k == 'work2'
        ? seen[k == 'papers' ? 'papers' : 'work'] != null
        : k == 'salary2'
            ? seen['salary'] != null
            : k == 'salary'
                ? (((o['salary'] as Map?) ?? const {})['reviewed'] != null || seen['salary'] != null)
                : false;
  }

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    joined.dispose();
    projNew.dispose();
    _barCtl.dispose();
    super.dispose();
  }

  void _go(String to) => setState(() {
        k = to;
        _svAt[id] = to;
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

  Future<void> _after(String stay, String words) async {
    _svAt[id] = stay;
    if (!mounted) return;
    donePop(context, words);
    await widget.reload();
  }

  Future<void> _decide(Map<String, dynamic> x, String words) async {
    final r = await _call({'action': 'onbDecide', 'id': o['id'], ...x});
    if (r == null || !mounted) return;
    _svAt.remove(id);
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

  /// a correction: this paper again and / or details he must give – to him, or one step back
  Future<void> _correct() async {
    final c = TextEditingController(), asked = <String>{};
    final paper = k != 'work' && k != 'send';
    var again = paper, to = 'emp';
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
          title: Text('Send back to him', mr: 'त्याच्याकडे परत पाठवा'),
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
              if (paper)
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

  Future<void> _stepBack() async {
    final why = await _why(_t('Send back to ${o['prev_name'] ?? 'the step before'}', '${o['prev_name'] ?? 'आधीच्या step'} कडे परत'));
    if (why != null) await _decide({'ok': false, 'step': true, 'note': why}, _t('Sent back one step', 'एक step मागे पाठवले'));
  }

  Future<void> _reject() async {
    final why = await _why(_t('Reject – close it for good', 'नाकारा – कायमचे बंद'));
    if (why != null) await _decide({'ok': false, 'close': true, 'note': why}, _t('Closed', 'बंद केले'));
  }

  Future<void> _approve() async {
    final last = o['last'] == true;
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
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width, s = _steps(), f = _first(s);
    var i = s.indexWhere((x) => x.k == k);
    if (i < 0) i = 0;
    final cur = s[i], nx = i + 1 < s.length ? s[i + 1] : null, prev = i > 0 ? s[i - 1] : null;
    final checks = _maps(o['checks']), bad = checks.where((c) => c['ok'] == false).length;
    final body = cur.paper != null
        ? _paperStep(cur.paper!, nx, prev, i)
        : switch (cur.k) {
            'work' => _workStep(nx, prev, i),
            'salary' || 'salary2' => _salStep(nx, prev, i),
            'send' => _sendStep(s, prev, i),
            'papers' => _papersSeen(nx),
            'work2' => _workSeen(nx, prev, i),
            _ => _approveStep(prev, i),
          };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(width: w, key: const Key('sv-card'), [
        _bar(s, i, f),
        const SizedBox(height: DS.s3),
        _here(s, i, cur, nx),
        if (err.isNotEmpty) _note(err, fg: _bad, bg: _badSoft, key: const Key('sv-err')),
        ...body,
      ]),
      _card(width: w, [
        if (checks.isNotEmpty)
          Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              key: const Key('sv-checks'),
              tilePadding: EdgeInsets.zero,
              title: m.Text(bad > 0 ? _t('Checks – $bad to look at', 'तपासण्या – $bad पाहायच्या') : _t('Checks – all passed', 'तपासण्या – सगळ्या ठीक'), style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
              children: [
                for (final c in checks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DS.s2),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(c['ok'] == true ? Icons.check_circle_rounded : c['ok'] == false ? Icons.error_rounded : Icons.info_rounded, size: 20, color: c['ok'] == true ? _ok : c['ok'] == false ? _bad : _blue),
                      const SizedBox(width: DS.s2),
                      Expanded(child: m.Text('${c['text']}', style: TextStyle(fontSize: DS.fsSm, color: sk.ink, height: 1.35))),
                    ]),
                  ),
                m.Text(_t('Initial checks by LION and the ERP – not a government authenticity check.', 'LION व ERP च्या प्राथमिक तपासण्या – सरकारी खातरजमा नाही.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
              ],
            ),
          ),
        Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            key: const Key('sv-where'),
            tilePadding: EdgeInsets.zero,
            title: Text('Where it is', mr: 'कुठे आहे', style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink)),
            children: [
              _road(_maps(o['road'])),
              for (final l in _maps(o['log']).reversed.take(10))
                m.Text('${_when(l['at'])} · ${l['name']} – ${l['what']} ${l['name_of'] ?? l['paper']}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
            ],
          ),
        ),
        if (!can && o['state'] == 'with_hr') m.Text(_t('It waits for ${o['waits_for'] ?? 'HR'} – not for you.', '${o['waits_for'] ?? 'HR'} कडे थांबले आहे – तुमच्याकडे नाही.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      ]),
    ]);
  }

  /// the steps: ✓ done (green), the one he is on (navy, with its name), the rest numbered – a later step than the first not done is not opened
  Widget _bar(List<_SvStep> s, int i, int f) {
    _showNow();
    return SingleChildScrollView(
        key: const Key('sv-bar'),
        controller: _barCtl,
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var j = 0; j < s.length; j++) ...[
            if (j > 0) Container(width: DS.s3, height: 2, color: s[j - 1].done ? _ok : sk.line),
            InkWell(
              key: Key('sv-step-${s[j].k}'),
              borderRadius: BorderRadius.circular(22),
              onTap: (can && j > f) || busy ? null : () => _go(s[j].k),
              child: ConstrainedBox(
                key: j == i ? _nowKey : null,
                constraints: BoxConstraints(minHeight: DS.ctl(), minWidth: DS.ctl()),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: j == i
                            ? _navy
                            : s[j].done
                                ? _ok
                                : sk.card,
                        border: Border.all(color: j == i ? _navy : s[j].done ? _ok : sk.line, width: 1.5)),
                    child: s[j].done && j != i
                        ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                        : m.Text('${j + 1}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: j == i ? Colors.white : sk.muted)),
                  ),
                  if (j == i) ...[const SizedBox(width: DS.s2), m.Text(s[j].name, style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w800, color: sk.ink))],
                ]),
              ),
            ),
          ],
        ]),
      );
  }

  Widget _here(List<_SvStep> s, int i, _SvStep cur, _SvStep? nx) {
    final end = cur.k == 'approve' || (cur.k == 'send' && can);
    final next = end
        ? (o['last'] == true ? _t('After you: he becomes an employee · ${o['started_by_name'] ?? ''} is told', 'तुमच्यानंतर: तो employee बनेल · ${o['started_by_name'] ?? ''} यांना कळवले जाईल') : _t('Next: ${o['next'] ?? ''}', 'पुढे: ${o['next'] ?? ''}'))
        : nx != null
            ? _t('Next: Step ${i + 2} – ${nx.long}', 'पुढे: Step ${i + 2} – ${nx.long}')
            : '';
    return Container(
      key: const Key('sv-here'),
      padding: const EdgeInsets.all(DS.s3),
      margin: const EdgeInsets.only(bottom: DS.s3),
      decoration: BoxDecoration(color: _blueSoft, borderRadius: BorderRadius.circular(DS.rCtl)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        m.Text(_t('Step ${i + 1} of ${s.length}', 'Step ${i + 1} / ${s.length}'), style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w800, color: Color(0xFF18306E))),
        m.Text(cur.long, key: const Key('sv-here-name'), style: const TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w800, color: Color(0xFF18306E))),
        if (next.isNotEmpty) m.Text(next, style: const TextStyle(fontSize: DS.fsSm, color: Color(0xFF18306E))),
        if (can && !end) m.Text(_t('"Save as draft" keeps it – you can close and continue later.', '"Save as draft" ने राहते – बंद करून नंतर इथूनच सुरू करा.'), style: TextStyle(fontSize: 12, color: sk.muted)),
      ]),
    );
  }

  /// one line of a step: ✓ / ! / i · what · the box and a line under it
  Widget _row(String icon, String label, Widget field, {String cap = '', bool bad = false, Key? key}) => LayoutBuilder(
        key: key,
        builder: (c, box) {
          final ic = SizedBox(
              width: 22,
              child: m.Text(icon == 'ok' ? '✓' : icon == 'no' ? '!' : 'i',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: icon == 'ok' ? _ok : icon == 'no' ? _bad : _blue)));
          final lb = m.Text(label, style: TextStyle(fontSize: DS.fsSm, color: sk.muted));
          final fd = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            field,
            if (cap.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s1), child: m.Text(cap, style: TextStyle(fontSize: 12, color: bad ? _bad : sk.muted))),
          ]);
          return Container(
            padding: const EdgeInsets.symmetric(vertical: DS.s2),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
            child: box.maxWidth < 320
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [ic, Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [lb, const SizedBox(height: DS.s1), fd]))])
                : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.only(top: DS.s3), child: ic),
                    SizedBox(width: box.maxWidth >= 560 ? 160 : 96, child: Padding(padding: const EdgeInsets.only(top: DS.s3, right: DS.s2), child: lb)),
                    Expanded(child: fd),
                  ]),
          );
        },
      );
  Widget _ro(String t) => Container(
        constraints: BoxConstraints(minHeight: DS.ctl()),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2),
        decoration: BoxDecoration(color: sk.hair, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: sk.line)),
        child: m.Text(t.isEmpty ? '–' : t, style: TextStyle(fontSize: DS.fs, color: sk.ink)),
      );
  InputDecoration _dec({bool bad = false, String? hint}) => InputDecoration(
      isDense: true,
      hintText: hint,
      filled: bad,
      fillColor: _badSoft,
      border: const OutlineInputBorder(),
      enabledBorder: bad ? const OutlineInputBorder(borderSide: BorderSide(color: _bad)) : null);
  Widget _tickRow(String text) => _row(
      tick ? 'ok' : 'no',
      _t('Checked', 'तपासले'),
      InkWell(
        onTap: busy ? null : () => setState(() => tick = !tick),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: DS.ctl()),
          child: Row(children: [
            Checkbox(key: const Key('sv-tick'), value: tick, onChanged: busy ? null : (v) => setState(() => tick = v == true)),
            Expanded(child: m.Text(text, style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: sk.ink))),
          ]),
        ),
      ));
  Widget _left(List<String> left, {bool all = false}) => left.isEmpty
      ? _note(all ? _t('Nothing is left in this step. Every step is done.', 'या step मध्ये काही बाकी नाही. सगळ्या step झाल्या.') : _t('Nothing is left in this step. You can go to the next step.', 'या step मध्ये काही बाकी नाही. पुढच्या step ला जा.'),
          fg: _ok, bg: _okSoft, key: const Key('sv-left-none'))
      : _note('${_t('Still left in this step', 'या step मध्ये अजून बाकी')} (${left.length}): ${left.join(' · ')}', fg: _warn, bg: _warnSoft, key: const Key('sv-left'));
  Widget _next(String text, VoidCallback? on, {bool green = false}) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s2),
        child: FilledButton(
          key: const Key('sv-next'),
          style: FilledButton.styleFrom(minimumSize: Size(double.infinity, DS.ctl()), backgroundColor: green ? _ok : _navy, foregroundColor: Colors.white),
          onPressed: busy ? null : on,
          child: m.Text(text, textAlign: TextAlign.center),
        ),
      );
  Widget _more(List<Widget> kids) => Wrap(spacing: DS.s2, runSpacing: DS.s2, children: kids);
  Widget _btn(String key, String text, VoidCallback? on, {bool red = false}) => OutlinedButton(
      key: Key(key), style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl()), foregroundColor: red ? _bad : null), onPressed: busy ? null : on, child: m.Text(text));
  Widget? _prevBtn(_SvStep? prev, int i) => prev == null || !can ? null : _btn('sv-prev', '‹ Step $i – ${prev.name}', () => _go(prev.k));
  Widget _title() => Padding(padding: const EdgeInsets.only(bottom: DS.s1), child: Text('In this step', mr: 'या step मध्ये', style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w800, color: sk.ink)));

  bool _dirty() => _f.entries.any((e) => e.value.text != _was[e.key]) || _gender != _gWas;
  Map<String, dynamic> _values() => {
        for (final e in _f.entries) e.key: e.key == 'dob' ? _ymd(e.value.text) : e.value.text.trim(),
        if ((_of[k] ?? const []).contains('gender')) 'gender': _gender,
      };

  /// WHO VERIFIES – ONE PAPER: the original, what LION read (typed from the original where it could not), "I compared this with the original paper"
  List<Widget> _paperStep(Map p, _SvStep? nx, _SvStep? prev, int i) {
    final d = _maps(o['docs']).where((x) => _paperKey(x) == k).firstOrNull;
    if (d == null) {
      return [
        _note(_t('${p['name']} was not attached – it is needed. Ask him for it.', '${p['name']} जोडलेला नाही – तो हवा आहे. त्याच्याकडे मागा.'), fg: _bad, bg: _badSoft),
        if (can) _more([if (_prevBtn(prev, i) != null) _prevBtn(prev, i)!, _btn('sv-correct', _t('Ask him for this paper…', 'हा कागद मागा…'), _correct, red: true)]),
      ];
    }
    final pdf = '${d['mime']}'.contains('pdf'), lion = (d['seen'] as Map?) ?? const {}, read = (d['read'] as Map?) ?? const {}, saved = (d['saved'] as Map?) ?? const {};
    final fixed = (o['fixed'] as List? ?? const []).map((x) => '$x').toList(), need = (p['need'] as List? ?? const []).map((x) => '$x').toList();
    final photo = k == 'photo', verified = p['state'] == 'verified', must = !(verified && !_dirty());
    final tickText = photo ? _t('This is a clear photo of the same person', 'हा त्याच माणसाचा स्पष्ट फोटो आहे') : _t('I compared this with the original paper', 'मी मूळ कागदाशी तपासले');
    bool empty(String q) => q == 'gender' ? _gender.isEmpty : (_f[q]?.text.trim() ?? '').isEmpty;
    final gap = need.where(empty).toList();
    final left = [for (final q in gap) _label[q] ?? q, if (must && !tick) _t('tick "$tickText"', '"$tickText" वर tick करा')];
    const kinds = {'aadhaar': 'an Aadhaar card', 'pan': 'a PAN card', 'bank_passbook': 'a bank paper', 'driving_licence': 'a driving licence', 'education': 'an education certificate'};
    String src(String q) => gap.contains(q)
        ? _t('empty – type it from the original', 'रिकामे – मूळ कागदावरून लिहा')
        : saved.containsKey(q)
            ? _t('from this paper (LION)', 'या कागदावरून (LION)')
            : fixed.contains(q)
                ? _t('corrected by HR', 'HR ने दुरुस्त केले')
                : '${data[q] ?? ''}'.isNotEmpty
                    ? _t('given by the employee', 'employee ने दिले')
                    : need.contains(q)
                        ? ''
                        : _t('not on the paper', 'कागदावर नाही');
    final nxName = nx?.name ?? '';
    return [
      if (pdf)
        _note(_t('A PDF – "Open original" shows its pages.', 'PDF – "Original उघडा" ने पाने दिसतील.'), fg: sk.muted, bg: sk.hair)
      else if ('${d['url'] ?? ''}'.isNotEmpty)
        ClipRRect(
          borderRadius: BorderRadius.circular(DS.rCtl),
          child: Container(
            height: 240,
            color: sk.hair,
            child: InteractiveViewer(
                maxScale: 5, child: Image.network('${d['url']}', key: Key('sv-img-$k'), fit: BoxFit.contain, errorBuilder: (c, e, s) => Center(child: m.Text(_t('The photo could not be opened.', 'Photo उघडला नाही.'))))),
          ),
        ),
      Align(
        alignment: Alignment.center,
        child: TextButton.icon(
          key: const Key('sv-open'),
          icon: const Icon(Icons.open_in_full_rounded, size: 18),
          label: Text('Pinch to zoom · Open original', mr: 'Zoom करा · Original उघडा'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              fullscreenDialog: true, builder: (_) => FileViewer(title: '${p['name']}', files: [ViewFile(name: '${p['name']}', mime: '${d['mime'] ?? ''}', sub: _when(d['at']), link: () async => '${d['url']}')]))),
        ),
      ),
      _title(),
      if (verified) _note('✓ ${_t('Verified by', 'Verified –')} ${p['by']} · ${_when(p['at'])}', fg: _ok, bg: _okSoft, key: const Key('sv-verified')),
      for (final q in _of[k] ?? const <String>[])
        _row(
          gap.contains(q) ? 'no' : (need.contains(q) || !empty(q) ? 'ok' : 'i'),
          _label[q] ?? q,
          q == 'gender'
              ? DropdownButtonFormField<String>(
                  key: const Key('sv-f-gender'),
                  initialValue: const ['male', 'female', 'other'].contains(_gender) ? _gender : null,
                  isExpanded: true,
                  decoration: _dec(bad: gap.contains(q)),
                  items: const [DropdownMenuItem(value: 'male', child: m.Text('Male')), DropdownMenuItem(value: 'female', child: m.Text('Female')), DropdownMenuItem(value: 'other', child: m.Text('Other'))],
                  onChanged: can ? (v) => setState(() => _gender = v ?? '') : null,
                )
              : TextField(
                  key: Key('sv-f-$q'),
                  controller: _f[q],
                  enabled: can,
                  maxLines: q.startsWith('address') ? 3 : 1,
                  onChanged: (_) => setState(() {}),
                  decoration: _dec(bad: gap.contains(q), hint: q == 'dob' ? 'DD-MM-YYYY' : null)),
          cap: src(q),
          bad: gap.contains(q),
        ),
      if (photo)
        _row('i', _t('Face', 'चेहरा'), _ro(_t('One clear face, looking ahead – compare it with the photo on his Aadhaar / PAN', 'एक स्पष्ट चेहरा, समोर पाहणारा – आधार / PAN वरच्या फोटोशी तुलना करा')))
      else
        _row('i', 'LION', _ro(lion['ok'] == true ? _t('This is ${kinds[lion['kind']] ?? 'the right paper'} ✓', 'हा योग्य कागद आहे ✓') : _t('LION did not check what this paper is – look at it yourself', 'LION ने हा कागद तपासला नाही – स्वतः पाहा')),
            cap: lion['ok'] == true ? _t('LION checked what the paper is', 'LION ने कागद कोणता ते तपासले') : '', key: const Key('sv-seen')),
      if (k == 'bank_passbook')
        _row('i', _t('Note', 'टीप'), _ro(_t('A number and an IFSC alone do not prove the account is his', 'फक्त नंबर व IFSC ने खाते त्याचेच आहे हे सिद्ध होत नाही')),
            cap: _t('compare the holder\'s name with his name', 'खातेदाराचे नाव त्याच्या नावाशी तुलना करा')),
      if (can) _tickRow(tickText),
      if (read.isNotEmpty)
        Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              key: const Key('sv-read'),
              tilePadding: EdgeInsets.zero,
              title: Text('What LION read', mr: 'LION ने काय वाचले'),
              children: [
                for (final e in read.entries.where((e) => !const {'readable', 'kind', 'side'}.contains(e.key) && '${e.value}'.isNotEmpty))
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: DS.s1),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 4, child: m.Text(_label['${e.key}'] ?? '${e.key}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
                        Expanded(flex: 6, child: m.Text(_show('${e.key}', e.value), style: TextStyle(fontSize: DS.fs, color: sk.ink))),
                      ]))
              ],
            )),
      if (can) ...[
        const SizedBox(height: DS.s2),
        _left(left),
        _next(
            must ? '${verified ? _t('Verify again – next', 'परत verify – पुढे') : _t('Verified – next', 'Verified – पुढे')}: $nxName ›' : '${_t('Next', 'पुढे')}: $nxName ›',
            left.isNotEmpty
                ? null
                : () async {
                    if (!must) return _go(nx!.k);
                    final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': k, 'data': _values(), 'verify': true, 'compared': tick});
                    if (r != null) await _after(nx?.k ?? k, _t('Verified', 'Verified'));
                  }),
        if (left.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s2), child: m.Text(_t('"Next" opens when nothing is left in this step', 'या step मध्ये काही बाकी नसेल तेव्हा "पुढे" उघडेल'), style: TextStyle(fontSize: 12, color: sk.muted))),
        _more([
          if (_prevBtn(prev, i) != null) _prevBtn(prev, i)!,
          _btn('sv-draft', _t('Save as draft', 'Draft save करा'), () async {
            final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': k, 'data': _values(), 'verify': false});
            if (r != null) await _after(k, _t('Draft saved – not verified yet', 'Draft save झाला – अजून verified नाही'));
          }),
          _btn('sv-correct', photo ? _t('Ask for a new photo…', 'नवीन फोटो मागा…') : _t('Send this paper back to him…', 'हा कागद त्याच्याकडे परत…'), _correct, red: true),
        ]),
      ],
    ];
  }

  /// WHO VERIFIES – WORK: the invitation's department / designation (changed only if needed), the project (or a new one), the joining date,
  /// the work locations, the reporting manager
  List<Widget> _workStep(_SvStep? nx, _SvStep? prev, int i) {
    final lists = (o['lists'] as Map?) ?? const {}, w = (o['work'] as Map?) ?? const {}, site = '${data['site'] ?? o['site'] ?? ''}', head = '${w['head'] ?? ''}';
    final prj = _maps(lists['projects']).where((x) => '${x['site']}' == site).toList();
    final isNew = proj == '__new' || (prj.isEmpty && proj.isEmpty && can);
    final pid = isNew ? '' : proj, many = pid.isEmpty ? 0 : _maps(o['places']).where((p) => '${p['project_id']}' == pid).length;
    final jOk = RegExp(r'^\d{2}-\d{2}-\d{4}$').hasMatch(joined.text.trim());
    final pOk = pid.isNotEmpty || (isNew && projNew.text.trim().length >= 2);
    final left = [
      if (!pOk) isNew ? _t('the name of the new project', 'नवीन project चे नाव') : _t('Project', 'Project'),
      if (!jOk) _t('Joining date', 'Joining date'),
      if (!allPlaces && places.isEmpty) _t('Work locations – tick at least one', 'कामाची ठिकाणे – किमान एक tick करा'),
    ];
    String nm(String list, Object? id) => _maps(lists[list]).where((x) => '${x['id'] ?? x['code']}' == '$id').map((x) => '${x['name']}').firstOrNull ?? '${id ?? ''}';
    DropdownButtonFormField<String> drop(String key, String v, List<(String, String)> opts, ValueChanged<String> on) => DropdownButtonFormField<String>(
          key: Key('sv-w-$key'),
          initialValue: opts.any((x) => x.$1 == v) ? v : null,
          isExpanded: true,
          decoration: _dec(),
          items: [for (final x in opts) DropdownMenuItem(value: x.$1, child: m.Text(x.$2, overflow: TextOverflow.ellipsis))],
          onChanged: can ? (x) => setState(() => on(x ?? '')) : null,
        );
    final setBy = '${w['set_by'] ?? ''}';
    Future<void> save(bool next) async {
      final r = await _call({
        'action': 'onbWork',
        'id': o['id'],
        'department_id': dep,
        'designation_id': des,
        'project_id': isNew ? '' : proj,
        if (isNew) 'project_new': projNew.text.trim(),
        'joined_on': _ymd(joined.text),
        'places_mode': allPlaces ? 'all' : 'selected',
        'place_ids': allPlaces ? <String>[] : places.toList(),
        'reporting': rep
      });
      if (r != null) await _after(next && nx != null ? nx.k : 'work', next ? _t('Work saved', 'काम save झाले') : _t('Draft saved', 'Draft save झाला'));
    }

    return [
      _title(),
      _row('ok', _t('Site', 'Site'), _ro(nm('sites', site)), cap: _t('from the invitation', 'आमंत्रणातून')),
      _row('ok', _t('Department', 'Department'), drop('dep', dep, [for (final x in _maps(lists['departments'])) ('${x['id']}', '${x['name']}')], (x) => dep = x),
          cap: _t('from the invitation – change only if needed', 'आमंत्रणातून – गरज असेल तरच बदला')),
      _row('ok', _t('Designation', 'Designation'), drop('des', des, [for (final x in _maps(lists['designations'])) ('${x['id']}', '${x['name']}')], (x) => des = x), cap: _t('from the invitation', 'आमंत्रणातून')),
      _row(
          pOk ? 'ok' : 'no',
          _t('Project', 'Project'),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            drop('proj', isNew ? '__new' : proj, [
              if (prj.isEmpty && !can) ('', _t('No project on this site yet', 'या site वर अजून project नाही')),
              for (final x in prj) ('${x['id']}', '${x['name']}'),
              if (can) ('__new', _t('+ Add a new project…', '+ नवीन project…')),
            ], (x) => proj = x),
            if (isNew && can)
              Padding(
                  padding: const EdgeInsets.only(top: DS.s2),
                  child: TextField(
                      key: const Key('sv-w-pnew'),
                      controller: projNew,
                      maxLength: 60,
                      onChanged: (_) => setState(() {}),
                      decoration: _dec(bad: !pOk, hint: _t('Name of the new project of this site', 'या site च्या नवीन project चे नाव')).copyWith(counterText: ''))),
          ]),
          cap: !pOk
              ? (prj.isEmpty ? _t('This site has no project yet – add it here', 'या site वर अजून project नाही – इथे जोडा') : _t('choose the project he works on', 'तो ज्या project वर काम करेल तो निवडा'))
              : isNew
                  ? _t('a new project of this site – added when you save', 'या site चा नवीन project – save केल्यावर जोडला जाईल')
                  : setBy.isNotEmpty && '${data['project_id']}' == pid
                      ? _t('set by $setBy', '$setBy यांनी ठरवले')
                      : _t('chosen by you', 'तुम्ही निवडले'),
          bad: !pOk),
      _row(
          jOk ? 'ok' : 'no',
          _t('Joining date', 'Joining date'),
          TextField(key: const Key('sv-w-joined'), controller: joined, enabled: can, keyboardType: TextInputType.datetime, onChanged: (_) => setState(() {}), decoration: _dec(bad: !jOk, hint: 'DD-MM-YYYY')),
          cap: jOk ? (setBy.isNotEmpty && _dmy(data['joined_on']) == joined.text.trim() ? _t('set by $setBy', '$setBy यांनी ठरवले') : _t('chosen by you', 'तुम्ही निवडले')) : 'DD-MM-YYYY',
          bad: !jOk),
      _row(
          (!allPlaces && places.isEmpty) || (allPlaces && pid.isNotEmpty && many == 0) ? 'no' : 'ok',
          _t('Work locations', 'कामाची ठिकाणे'),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            drop('pm', allPlaces ? 'all' : 'selected', [('all', _t('All places of the project', 'Project ची सगळी ठिकाणे')), ('selected', _t('Only the places ticked', 'फक्त tick केलेली ठिकाणे'))], (x) => allPlaces = x != 'selected'),
            if (!allPlaces)
              for (final pl in _maps(o['places']))
                Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                        key: Key('sv-w-pl-${pl['id']}'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: places.contains('${pl['id']}'),
                        onChanged: can ? (v) => setState(() => v == true ? places.add('${pl['id']}') : places.remove('${pl['id']}')) : null,
                        title: m.Text('${pl['name']}'))),
          ]),
          cap: !allPlaces
              ? (places.isEmpty ? _t('tick the places where he works', 'तो जिथे काम करेल ती ठिकाणे tick करा') : _t('${places.length} ticked', '${places.length} tick केले'))
              : pid.isNotEmpty && many == 0
                  ? _t('This project has no work place yet – choose "Only the places ticked" and tick where he works, or he cannot punch until the HR office gives him one',
                      'या project ला अजून work place नाही – "फक्त tick केलेली ठिकाणे" निवडून तो जिथे काम करेल ते tick करा, नाहीतर HR office देईपर्यंत तो punch करू शकणार नाही')
                  : pid.isNotEmpty
                      ? _t('$many place(s) of the project', 'project ची $many ठिकाणे')
                      : '',
          bad: (!allPlaces && places.isEmpty) || (allPlaces && pid.isNotEmpty && many == 0)),
      _row(
          'ok',
          _t('Reporting manager', 'Reporting manager'),
          drop('rep', rep, [
            ('', head.isNotEmpty ? _t('The head of his department (by itself)', 'त्याच्या department चा head (आपोआप)') : _t('The head of his department, when one is set', 'department चा head ठरल्यावर')),
            for (final e in _maps(o['people'])) ('${e['id']}', '${e['name']} (${e['code']})${e['id'] == head ? ' – ${_t('head of the department', 'department head')}' : ''}')
          ], (x) => rep = x),
          cap: _t('or choose a person – any site', 'किंवा कोणतीही व्यक्ती – कोणतीही site')),
      if (can) ...[
        const SizedBox(height: DS.s2),
        _left(left),
        _next('${_t('Saved – next', 'Save – पुढे')}: ${nx?.name ?? ''} ›', left.isNotEmpty ? null : () => save(true)),
        _more([if (_prevBtn(prev, i) != null) _prevBtn(prev, i)!, _btn('sv-draft', _t('Save as draft', 'Draft save करा'), () => save(false))]),
      ],
    ];
  }

  /// THE SALARY DRAFT – who verifies (and may set the structure / PF · ESIC · PT · LWF) and who approves: "I have seen the salary draft"
  List<Widget> _salStep(_SvStep? nx, _SvStep? prev, int i) {
    final sal = (o['salary'] as Map?) ?? const {}, appr = k == 'salary2', edit = !appr && sal['may_edit'] == true && can;
    String mon(Object? v) => v == null ? '–' : _rs(v);
    const fn = {'pf': 'PF', 'esic': 'ESIC', 'pt': 'PT', 'lwf': 'LWF'};
    final flags = (sal['flags'] as Map?) ?? const {}, notes = (sal['notes'] as List? ?? const []).map((x) => '$x').toList();
    final left = [if (!tick) _t('tick "I have seen the salary draft"', '"मी पगाराचा draft पाहिला" वर tick करा')];
    Future<void> save(bool next) async {
      Map<String, dynamic>? r;
      if (edit) {
        r = await _call({'action': 'onbSalary', 'id': o['id'], 'structure_id': struct, ...yn, 'seen': next});
      } else if (tick) {
        r = await _call({'action': 'onbSeen', 'id': o['id'], 'part': 'salary'});
      } else {
        setState(() => err = _t('Nothing to save yet – tick what you have seen.', 'अजून save करायला काही नाही – जे पाहिले त्यावर tick करा.'));
        return;
      }
      if (r != null) await _after(next && nx != null ? nx.k : k, next ? _t('Salary draft seen – it stays a draft', 'पगाराचा draft पाहिला – तो draft च राहील') : _t('Draft saved', 'Draft save झाला'));
    }

    final t2 = <(String, String)>[
      for (final p in _maps(sal['parts'])) ('${p['name']}', _rs(p['amount'])),
      for (final e in ((sal['employer'] as Map?) ?? const {}).entries) ('${const {'epf': 'Employer PF', 'eps': 'Employer pension (EPS)', 'edli': 'EDLI', 'pf_admin': 'PF admin charges', 'esic': 'Employer ESIC', 'lwf': 'Employer LWF'}[e.key] ?? e.key}', _rs(e.value)),
      for (final e in ((sal['deductions'] as Map?) ?? const {}).entries) ('${const {'pf': 'PF (his)', 'esic': 'ESIC (his)', 'pt': 'Profession Tax', 'lwf': 'LWF (his)'}[e.key] ?? e.key}', '− ${_rs(e.value)}'),
    ];
    return [
      _title(),
      _row('ok', _t('Monthly CTC', 'Monthly CTC'), _ro(mon(sal['ctc'])), cap: _t('from the invitation', 'आमंत्रणातून'), key: const Key('sv-ctc')),
      _row('i', _t('Gross / Net', 'Gross / Net'), _ro(sal['gross'] == null ? '–' : '${mon(sal['gross'])} / ${mon(sal['net'])}'),
          cap: notes.isNotEmpty ? notes.first : _t('gross = CTC − the employer\'s contributions; net = gross − his deductions (an estimate)', 'gross = CTC − employer चा वाटा; net = gross − त्याच्या कपाती (अंदाज)')),
      if (edit) ...[
        _row(
            'ok',
            _t('Salary structure', 'Salary structure'),
            DropdownButtonFormField<String>(
              key: const Key('sv-s-struct'),
              initialValue: ['0', for (final x in _maps(sal['structures'])) '${x['id']}'].contains(struct) ? struct : '0',
              isExpanded: true,
              decoration: _dec(),
              items: [DropdownMenuItem(value: '0', child: Text('No structure', mr: 'Structure नाही')), for (final x in _maps(sal['structures'])) DropdownMenuItem(value: '${x['id']}', child: m.Text('${x['name']}'))],
              onChanged: (v) => setState(() => struct = v ?? '0'),
            )),
        for (final q in const ['pf', 'esic', 'pt', 'lwf'])
          _row(
              'ok',
              '${fn[q]} ${_t('applies', 'लागू')}',
              DropdownButtonFormField<String>(
                key: Key('sv-s-$q'),
                initialValue: yn[q] ?? '',
                isExpanded: true,
                decoration: _dec(),
                items: [DropdownMenuItem(value: '', child: Text('Not decided', mr: 'ठरले नाही')), DropdownMenuItem(value: 'yes', child: Text('Yes', mr: 'हो')), DropdownMenuItem(value: 'no', child: Text('No', mr: 'नाही'))],
                onChanged: (v) => setState(() => yn[q] = v ?? ''),
              ),
              cap: q == 'pf' ? _t('Not decided = nothing counted for it', 'ठरले नाही = त्यासाठी काही मोजले जात नाही') : ''),
      ] else
        _row(
            'ok',
            'PF · ESIC · PT · LWF',
            _ro([
              for (final q in const ['pf', 'esic', 'pt', 'lwf'])
                '${fn[q]}: ${flags[q] == true ? _t('Yes', 'हो') : flags[q] == false ? _t('No', 'नाही') : _t('not decided', 'ठरले नाही')}'
            ].join(' · ')),
            cap: _t('Not decided – the HO HR decides', 'ठरले नाही – HO HR ठरवेल')),
      _row('i', appr ? _t('After your approval', 'तुमच्या मंजुरीनंतर') : _t('What happens', 'काय होईल'),
          _ro(_t('At the final approval it becomes a salary PROPOSAL with its own approval – nothing is paid by it', 'अंतिम मंजुरीवेळी तो salary PROPOSAL बनतो – त्याची स्वतंत्र मंजुरी; त्याने काहीही दिले जात नाही'))),
      if (t2.isNotEmpty)
        Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              key: const Key('sv-sal-detail'),
              tilePadding: EdgeInsets.zero,
              title: m.Text(_t('The draft in detail', 'Draft तपशीलात') + (sal['structure'] is Map ? ' – ${(sal['structure'] as Map)['name']}' : '')),
              children: [
                for (final r in t2)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: DS.s1),
                      child: Row(children: [Expanded(child: m.Text(r.$1, style: TextStyle(fontSize: DS.fsSm, color: sk.muted))), m.Text(r.$2, style: TextStyle(fontSize: DS.fs, color: sk.ink))]))
              ],
            )),
      if (!can && sal['reviewed'] is Map) m.Text(_t('Reviewed by ${(sal['reviewed'] as Map)['name']} · ${_when((sal['reviewed'] as Map)['at'])}', '${(sal['reviewed'] as Map)['name']} यांनी तपासले · ${_when((sal['reviewed'] as Map)['at'])}'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      if (can) ...[
        _tickRow(_t('I have seen the salary draft', 'मी पगाराचा draft पाहिला')),
        const SizedBox(height: DS.s2),
        _left(left),
        _next('${_t('Seen – next', 'पाहिले – पुढे')}: ${nx?.name ?? ''} ›', left.isNotEmpty ? null : () => save(true)),
        _more([
          if (_prevBtn(prev, i) != null) _prevBtn(prev, i)!,
          if (edit || appr) _btn('sv-draft', _t('Save as draft', 'Draft save करा'), () => save(false)),
          if (appr) _btn('sv-stepback', _t('Send back to ${o['prev_name'] ?? 'the step before'}…', '${o['prev_name'] ?? 'आधीच्या step'} कडे परत…'), _stepBack, red: true),
        ]),
      ],
    ];
  }

  /// a line of what was done – ✓ / !, the step, what it says, who and when
  Widget _done(String key, bool ok, String name, String text, String by) => Container(
        key: Key('sv-done-$key'),
        padding: const EdgeInsets.symmetric(vertical: DS.s2),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: ok ? _ok : _badSoft),
              child: ok ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : const m.Text('!', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _bad))),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text(name, style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w800, color: sk.ink)),
              m.Text(text, style: TextStyle(fontSize: DS.fsSm, color: sk.ink, height: 1.35)),
              if (by.isNotEmpty) m.Text(by, style: TextStyle(fontSize: 12, color: sk.muted)),
            ]),
          ),
        ]),
      );
  String _nm(String list, Object? id) => _maps(((o['lists'] as Map?) ?? const {})[list]).where((x) => '${x['id'] ?? x['code']}' == '$id').map((x) => '${x['name']}').firstOrNull ?? '';
  String _repText() {
    final w = (o['work'] as Map?) ?? const {};
    return '${w['reporting'] ?? ''}'.isNotEmpty
        ? _t('reports to ${_maps(o['people']).where((e) => e['id'] == w['reporting']).map((e) => '${e['name']}').firstOrNull ?? ''}', '${_maps(o['people']).where((e) => e['id'] == w['reporting']).map((e) => '${e['name']}').firstOrNull ?? ''} यांना report करेल')
        : _t('reports to the head of his department', 'department head ला report करेल');
  }

  /// WHO VERIFIES – SEND: every step ✓ → "Send for approval → the next person"
  List<Widget> _sendStep(List<_SvStep> s, _SvStep? prev, int i) {
    final sal = o['salary'] as Map?, w = (o['work'] as Map?) ?? const {};
    final todo = (o['todo'] as List? ?? o['left'] as List? ?? const []).map((x) => '$x').toList();
    final next = '${o['next'] ?? ''}'.replaceFirst(RegExp(r'^(Site HR|Approval|Head Office HR) · '), '');
    return [
      for (final x in s)
        if (x.paper != null)
          _done(x.k, x.done, x.name, x.done ? _t(_said[x.k]?.$1 ?? 'Checked with the original', _said[x.k]?.$2 ?? 'मूळ कागदाशी तपासले') : x.paper!['state'] == 'missing' ? _t('Not attached', 'जोडलेला नाही') : _t('Not verified yet', 'अजून verified नाही'),
              x.done ? '${x.paper!['by']} · ${_when(x.paper!['at'])}' : '')
        else if (x.k == 'work')
          _done('work', x.done, x.name, x.done ? '${_nm('projects', data['project_id'])} · ${_t('joins', 'रुजू')} ${_dmy(data['joined_on'])} · ${_repText()}' : _t('Project and joining date not set', 'Project व joining date ठरले नाही'),
              '${w['set_by'] ?? ''}'.isNotEmpty ? '${w['set_by']} · ${_when(w['set_at'])}' : '')
        else if (x.k == 'salary' && sal != null)
          _done('salary', x.done, x.name, '${_t('Monthly CTC', 'Monthly CTC')} ${_rs(sal['ctc'])} (draft)', sal['reviewed'] is Map ? '${(sal['reviewed'] as Map)['name']} · ${_when((sal['reviewed'] as Map)['at'])}' : (x.done ? _t('seen by you', 'तुम्ही पाहिले') : '')),
      const SizedBox(height: DS.s3),
      if (!can)
        m.Text('${_t('Still required', 'अजून बाकी')}: ${todo.isEmpty ? _t('nothing ✓', 'काही नाही ✓') : todo.join(' · ')}', style: TextStyle(fontSize: DS.fsSm, color: todo.isEmpty ? _ok : _bad))
      else ...[
        _left(todo, all: true),
        _next(o['last'] == true ? _t('Approve – make him an employee', 'मंजूर – employee बनवा') : '${_t('Send for approval', 'मंजुरीसाठी पाठवा')} → $next', todo.isNotEmpty ? null : _approve, green: true),
        _more([
          if (_prevBtn(prev, i) != null) _prevBtn(prev, i)!,
          _btn('sv-draft', _t('Save as draft', 'Draft save करा'), () => donePop(context, _t('Every step is saved – you can close and continue later', 'प्रत्येक step save आहे – बंद करून नंतर सुरू करा'))),
          if ((o['step'] as num? ?? 0) > 0) _btn('sv-stepback', _t('Send back to ${o['prev_name'] ?? 'the step before'}…', '${o['prev_name'] ?? 'आधीच्या step'} कडे परत…'), _stepBack, red: true),
          _btn('sv-reject', _t('Reject…', 'नाकारा…'), _reject, red: true),
        ]),
      ],
    ];
  }

  Future<void> _seen(String part, _SvStep? nx, bool next) async {
    if (!tick) {
      setState(() => err = _t('Nothing to save yet – tick what you have seen.', 'अजून save करायला काही नाही – जे पाहिले त्यावर tick करा.'));
      return;
    }
    final r = await _call({'action': 'onbSeen', 'id': o['id'], 'part': part});
    if (r != null) await _after(next && nx != null ? nx.k : k, next ? _t('Seen', 'पाहिले') : _t('Draft saved', 'Draft save झाला'));
  }

  List<Widget> _seenFoot(String part, String text, _SvStep? nx, _SvStep? prev, int i) => [
        _tickRow(text),
        const SizedBox(height: DS.s2),
        _left([if (!tick) _t('tick "$text"', '"$text" वर tick करा')]),
        _next('${_t('Seen – next', 'पाहिले – पुढे')}: ${nx?.name ?? ''} ›', tick ? () => _seen(part, nx, true) : null),
        _more([
          if (_prevBtn(prev, i) != null) _prevBtn(prev, i)!,
          _btn('sv-draft', _t('Save as draft', 'Draft save करा'), () => _seen(part, nx, false)),
          _btn('sv-stepback', _t('Send back to ${o['prev_name'] ?? 'the step before'}…', '${o['prev_name'] ?? 'आधीच्या step'} कडे परत…'), _stepBack, red: true),
        ]),
      ];

  /// WHO APPROVES – 1 PAPERS: what was verified, each opens whole; "I have seen the papers"
  List<Widget> _papersSeen(_SvStep? nx) {
    final docs = _maps(o['docs']);
    return [
      LayoutBuilder(builder: (c, box) {
        final cols = box.maxWidth >= 560 ? 4 : 2, wd = (box.maxWidth - DS.s2 * (cols - 1)) / cols;
        return Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
          for (final p in papers)
            if (p['state'] != 'skipped' || docs.any((d) => _paperKey(d) == p['key']))
              Builder(builder: (c) {
                final d = docs.where((x) => _paperKey(x) == p['key']).firstOrNull, url = '${d?['url'] ?? ''}', pdf = '${d?['mime'] ?? ''}'.contains('pdf');
                return InkWell(
                  key: Key('sv-paper-${p['key']}'),
                  onTap: d == null
                      ? null
                      : () => Navigator.of(context).push(MaterialPageRoute<void>(
                          fullscreenDialog: true, builder: (_) => FileViewer(title: '${p['name']}', files: [ViewFile(name: '${p['name']}', mime: '${d['mime'] ?? ''}', sub: _when(d['at']), link: () async => url)]))),
                  child: Container(
                    width: wd,
                    padding: const EdgeInsets.all(DS.s2),
                    decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: sk.line)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      AspectRatio(
                          aspectRatio: 4 / 3,
                          child: Container(
                              decoration: BoxDecoration(color: sk.hair, borderRadius: BorderRadius.circular(DS.rCtl)),
                              alignment: Alignment.center,
                              child: d == null
                                  ? m.Text(_t('Not attached', 'जोडलेला नाही'), style: const TextStyle(color: _bad))
                                  : pdf || url.isEmpty
                                      ? const Icon(Icons.picture_as_pdf_rounded, size: 32)
                                      : Image.network(url, fit: BoxFit.contain, errorBuilder: (c, e, s) => const Icon(Icons.image_outlined)))),
                      const SizedBox(height: DS.s1),
                      m.Text(_svShort('${p['key']}', '${p['name']}'), style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w800, color: sk.ink)),
                      m.Text(p['state'] == 'verified' ? '✓ ${_t('verified by', 'verified –')} ${p['by']}' : p['state'] == 'missing' ? _t('not attached', 'जोडलेला नाही') : _t('not verified', 'verified नाही'),
                          style: TextStyle(fontSize: 12, color: p['state'] == 'verified' ? _ok : _bad)),
                      if (d != null) m.Text(_t('open', 'उघडा'), style: const TextStyle(fontSize: 12, color: _blue)),
                    ]),
                  ),
                );
              }),
        ]);
      }),
      const SizedBox(height: DS.s2),
      ..._seenFoot('papers', _t('I have seen the papers', 'मी कागदपत्रे पाहिली'), nx, null, 0),
    ];
  }

  /// WHO APPROVES – 2 WORK
  List<Widget> _workSeen(_SvStep? nx, _SvStep? prev, int i) {
    final w = (o['work'] as Map?) ?? const {}, setBy = '${w['set_by'] ?? ''}';
    final placesTxt = w['places_mode'] == 'selected'
        ? _maps(o['places']).where((p) => (w['place_ids'] as List? ?? const []).contains(p['id'])).map((p) => '${p['name']}').join(', ')
        : _t('All places of the project', 'Project ची सगळी ठिकाणे');
    return [
      _title(),
      _row('ok', _t('Site', 'Site'), _ro(_nm('sites', data['site']).isEmpty ? '${data['site'] ?? ''}' : _nm('sites', data['site']))),
      _row('ok', _t('Department · Designation', 'Department · Designation'), _ro('${_nm('departments', data['department_id'])} · ${_nm('designations', data['designation_id'])}')),
      _row('${data['project_id'] ?? ''}'.isNotEmpty ? 'ok' : 'no', _t('Project', 'Project'), _ro(_nm('projects', data['project_id'])), cap: setBy.isNotEmpty ? _t('set by $setBy', '$setBy यांनी ठरवले') : ''),
      _row('${data['joined_on'] ?? ''}'.isNotEmpty ? 'ok' : 'no', _t('Joining date', 'Joining date'), _ro(_dmy(data['joined_on'] ?? '')), cap: setBy.isNotEmpty ? _t('set by $setBy', '$setBy यांनी ठरवले') : ''),
      _row('ok', _t('Work locations', 'कामाची ठिकाणे'), _ro(placesTxt)),
      _row('ok', _t('Reporting manager', 'Reporting manager'), _ro('${w['reporting'] ?? ''}'.isNotEmpty ? (_maps(o['people']).where((e) => e['id'] == w['reporting']).map((e) => '${e['name']}').firstOrNull ?? '') : _t('The head of his department', 'department head'))),
      ..._seenFoot('work', _t('I have seen his work', 'मी त्याचे काम पाहिले'), nx, prev, i),
    ];
  }

  /// WHO APPROVES – APPROVE: what he saw; approve / send back / reject
  List<Widget> _approveStep(_SvStep? prev, int i) {
    final ver0 = papers.where((x) => x['state'] == 'verified').toList(), by = ver0.map((x) => '${x['by']}').toSet().join(', '), sal = o['salary'] as Map?;
    final todo = (o['todo'] as List? ?? o['left'] as List? ?? const []).map((x) => '$x').toList();
    String seenBy(String part) => seen[part] != null ? _t('seen by you', 'तुम्ही पाहिले') : _t('not seen yet', 'अजून पाहिले नाही');
    return [
      _done('papers', seen['papers'] != null && ver['complete'] == true, _t('Papers', 'कागदपत्रे'), '${ver0.map((x) => _svShort('${x['key']}', '${x['name']}')).join(', ')} – ${_t('verified by', 'verified –')} ${by.isEmpty ? '–' : by}', seenBy('papers')),
      _done('work', seen['work'] != null, _t('Work', 'काम'), '${_nm('projects', data['project_id'])} · ${_nm('designations', data['designation_id'])} · ${_t('joins', 'रुजू')} ${_dmy(data['joined_on'] ?? '')}', seenBy('work')),
      if (sal != null) _done('salary', seen['salary'] != null, _t('Salary', 'पगार'), '${_t('Monthly CTC', 'Monthly CTC')} ${_rs(sal['ctc'])} – ${_t('a draft', 'draft')}', seenBy('salary')),
      const SizedBox(height: DS.s3),
      _left(todo, all: true),
      _next(o['last'] == true ? _t('Approve – make him an employee', 'मंजूर – employee बनवा') : '${_t('Approve – send on', 'मंजूर – पुढे पाठवा')} → ${o['next'] ?? ''}', todo.isNotEmpty ? null : _approve, green: true),
      _more([
        if (_prevBtn(prev, i) != null) _prevBtn(prev, i)!,
        _btn('sv-stepback', _t('Send back to ${o['prev_name'] ?? 'the step before'}…', '${o['prev_name'] ?? 'आधीच्या step'} कडे परत…'), _stepBack, red: true),
        _btn('sv-reject', _t('Reject…', 'नाकारा…'), _reject, red: true),
      ]),
    ];
  }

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
}
