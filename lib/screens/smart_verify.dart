part of 'smart_onboard.dart';

/* SMART ONBOARDING OF THE NEW KIND – THE OFFICER'S ONE SCREEN IN THE APP. (3.245.0 – his words of 22-12-2026: "SMART ON BORDING MADHE … USER LA
 * SAMAJTCH NAHI ATA KARAYCH KAY ANI KUTHE CLICK KRAYCH … EASY TO USE AND UNDERSTAND"; his approved pictures 4–6.) It replaces the steps of 3.201.0.
 * The same server actions, checks and access as the web (rcl-hr lib/act_smart.js – onbVerify, onbWork, onbSalary, onbSeen, onbDecide):
 *   WHO VERIFIES – 1 · his papers (a row a paper: ✓ Matches / Send back; the photo pressed = the paper big with the boxes Lion filled) ·
 *     2 · his work (only the yellow boxes – Project, Joining date) · 3 · his salary (only for who may see it) · Lion's checks;
 *   WHO APPROVES – his papers, his work, his salary and one button;
 *   the bar at the foot always says what is still to do. The server refuses the same.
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
  const SmartVerifyV2({super.key, required this.o, required this.ask, required this.width, required this.reload, required this.done, required this.got, required this.foot});
  final Map o;
  final HrAsk ask;
  final double width;
  final Future<void> Function() reload;
  final Future<void> Function(Map? made, String words) done;

  /// a save's own answer carries the onboarding – shown at once, not asked again
  final void Function(Map onboarding) got;

  /// the bar at the foot of the screen (what is still to do + the one button)
  final ValueNotifier<Widget?> foot;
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

/// what the row says of a paper (the rest is on the paper's own screen)
const _brief = {
  'aadhaar:back': ['address_permanent'],
  'bank_passbook': ['bank_holder', 'bank_account', 'bank_ifsc'],
};
const _amber = Color(0xFFE8A100);
String _svName(String k, String name) =>
    {
      'aadhaar:front': _t('Aadhaar card', 'आधार कार्ड'),
      'aadhaar:back': _t('Aadhaar – back', 'आधार – मागची बाजू'),
      'pan': _t('PAN card', 'PAN कार्ड'),
      'bank_passbook': _t('Bank passbook / cheque', 'Bank passbook / cheque'),
      'education': _t('Education', 'शिक्षण'),
      'licence': _t('Driving licence', 'Driving licence'),
      'photo': _t('Photo', 'फोटो'),
    }[k] ??
    name;
const _lionKind = {'aadhaar': ('an Aadhaar card', 'आधार कार्ड'), 'pan': ('a PAN card', 'PAN कार्ड'), 'bank_passbook': ('a bank paper', 'bank चा कागद'), 'driving_licence': ('a driving licence', 'driving licence'), 'education': ('an education certificate', 'शिक्षणाचे प्रमाणपत्र')};

/// where it is, in one line: Invited – Papers sent – who verifies – who approves – Employee
Widget _svLine(Map o) {
  final road = _maps(o['road']), can = o['can'] == true;
  final sent = road.any((x) => '${x['what']}'.startsWith('Submitted') && x['done'] == true) || o['state'] == 'with_hr' || o['state'] == 'approved';
  final back = road.any((x) => x['here'] == true && '${x['what']}'.startsWith('Correction'));
  final st = <(String, bool, bool)>[
    (_t('Invited', 'आमंत्रण'), true, false),
    back ? (_t('He corrects it', 'तो दुरुस्त करत आहे'), false, true) : (_t('Papers sent', 'कागद पाठवले'), sent, !sent),
    for (final x in road)
      if (RegExp(r'^(Verification|Pending approval|Head Office approval|Approval)').hasMatch('${x['what']}'))
        (
          '${'${x['name'] ?? 'HR office'}'.replaceFirst(RegExp(r'^Head Office HR$'), 'Head Office')} ${'${x['what']}'.startsWith('Verification') ? _t('verifies', 'तपासतात') : _t('approves', 'मंजूर करतात')}${x['here'] == true && can ? _t(' – you', ' – तुम्ही') : ''}',
          x['done'] == true,
          x['here'] == true && !back
        ),
    (_t('Employee', 'Employee'), o['state'] == 'approved', false),
  ];
  return Wrap(key: const Key('sv-line'), spacing: DS.s3, runSpacing: DS.s2, children: [
    for (var i = 0; i < st.length; i++)
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: st[i].$2 ? _ok : st[i].$3 ? _amber : sk.hair),
            child: st[i].$2 ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : m.Text('${i + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: st[i].$3 ? Colors.white : sk.muted))),
        const SizedBox(width: DS.s1),
        Flexible(child: m.Text(st[i].$1, style: TextStyle(fontSize: DS.fsSm, fontWeight: st[i].$3 ? FontWeight.w800 : FontWeight.w500, color: st[i].$3 ? sk.ink : sk.muted))),
      ]),
  ]);
}

/// the head of the one screen: who he is, whose turn it is, where it is
Widget smartHeadV2(Map o, double w) {
  String nm(String list, Object? id) => _maps(((o['lists'] as Map?) ?? const {})[list]).where((x) => '${x['id'] ?? x['code']}' == '$id').map((x) => '${x['name']}').firstOrNull ?? '';
  final d = (o['data'] as Map?) ?? const {}, iv = (o['invite'] as Map?) ?? const {}, site = d['site'] ?? o['site'], turn = o['can'] == true && o['state'] == 'with_hr';
  String or(String a, Object? b) => a.isNotEmpty ? a : '${b ?? ''}';
  final work = [or(nm('designations', d['designation_id']), iv['designation']), or(nm('departments', d['department_id']), iv['department']), '${_t('joins', 'site')} ${or(nm('sites', site), site)}'].where((x) => x.isNotEmpty).join(' · ');
  final ini = '${o['name'] ?? '?'}'.trim().split(RegExp(r'\s+')).take(2).map((x) => x.isEmpty ? '' : x[0]).join().toUpperCase();
  return _card(width: w, [
    Row(children: [
      Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: sk.hair), child: m.Text(ini, style: TextStyle(fontWeight: FontWeight.w800, color: sk.ink))),
      const SizedBox(width: DS.s3),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          m.Text('${o['name']}', style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w800, color: sk.ink)),
          m.Text(work, style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
          m.Text('${o['mobile'] ?? ''}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
        ]),
      ),
    ]),
    const SizedBox(height: DS.s3),
    Container(
      key: const Key('sv-turn'),
      padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: turn ? _warnSoft : _blueSoft, borderRadius: BorderRadius.circular(DS.rCtl)),
      child: m.Text(
          turn
              ? (o['stage'] == 'verify' ? _t('Your turn: verify', 'तुमची पाळी: तपासा') : o['last'] == true ? _t('Your turn: final approval', 'तुमची पाळी: अंतिम मंजुरी') : _t('Your turn: approve', 'तुमची पाळी: मंजुरी'))
              : o['state'] == 'with_hr'
                  ? _t('Waits for ${o['waits_for'] ?? 'HR'}', '${o['waits_for'] ?? 'HR'} कडे थांबले आहे')
                  : '${o['state_text'] ?? ''}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w800, color: turn ? _warn : _blue)),
    ),
    const SizedBox(height: DS.s3),
    _svLine(o),
  ]);
}

class _SmartVerifyV2State extends State<SmartVerifyV2> {
  String err = '', workErr = '';
  bool busy = false, open = false, dirty = false, ready = false, salDirty = false, saved = false;
  // the work
  String dep = '', des = '', proj = '', rep = '', joined = '';
  bool allPlaces = true;
  final places = <String>{};
  final projNew = TextEditingController();
  Timer? _keep;
  // the salary
  String struct = '0';
  final yn = <String, String>{};

  Map get o => widget.o;
  Map get ver => (o['ver'] as Map?) ?? const {};
  Map get data => (o['data'] as Map?) ?? const {};
  Map get seen => (o['seen'] as Map?) ?? const {};
  List<Map> get docs => _maps(o['docs']);
  Map? docOf(Object? k) => docs.where((x) => _paperKey(x) == '$k').firstOrNull;
  List<Map> get papers => [for (final p in _maps(ver['papers'])) if (p['state'] != 'skipped' || docOf(p['key']) != null) p];
  List<String> get todo => (o['todo'] as List? ?? o['left'] as List? ?? const []).map((x) => '$x').toList();
  bool get can => o['can'] == true;
  bool get verifier => can && o['stage'] == 'verify';
  bool get last => o['last'] == true;

  @override
  void initState() {
    super.initState();
    _fromServer();
  }

  @override
  void didUpdateWidget(SmartVerifyV2 old) {
    super.didUpdateWidget(old);
    // read again: what he typed and is not saved yet stays
    if (!identical(old.o, widget.o) && !dirty) _fromServer();
  }

  void _fromServer() {
    final w = (o['work'] as Map?) ?? const {}, site = '${data['site'] ?? o['site'] ?? ''}';
    dep = '${data['department_id'] ?? ''}';
    des = '${data['designation_id'] ?? ''}';
    proj = '${data['project_id'] ?? ''}';
    // (24-12-2026) the project is ready by itself: the site's only one – where the site has none, a new one with the site's own name (he may change it)
    ready = proj.isEmpty && can && _prj.length < 2;
    if (ready) proj = _prj.isEmpty ? '__new' : '${_prj.first['id']}';
    projNew.text = proj == '__new' ? (_nm('sites', site).isEmpty ? site : _nm('sites', site)) : '';
    rep = '${w['reporting'] ?? ''}';
    joined = '${data['joined_on'] ?? ''}';
    allPlaces = w['places_mode'] != 'selected';
    places
      ..clear()
      ..addAll((w['place_ids'] as List? ?? const []).map((x) => '$x'));
    if (salDirty) return;
    final sal = (o['salary'] as Map?) ?? const {};
    struct = '${(sal['structure'] as Map?)?['id'] ?? 0}';
    for (final q in const ['pf', 'esic', 'pt', 'lwf']) {
      final v = ((sal['flags'] as Map?) ?? const {})[q];
      yn[q] = v == true ? 'yes' : v == false ? 'no' : '';
    }
  }

  @override
  void dispose() {
    _keep?.cancel();
    projNew.dispose();
    super.dispose();
  }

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

  /// the answer of a save: its own onboarding, else read again
  Future<void> _show2(Map r, String words) async {
    if (!mounted) return;
    if (words.isNotEmpty) donePop(context, words);
    if (r['onboarding'] is Map) {
      widget.got(r['onboarding'] as Map);
    } else {
      await widget.reload();
    }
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

  /// a correction: this paper again and / or details he must give – to him, or one step back
  Future<void> _correct(String k) async {
    final c = TextEditingController(), asked = <String>{};
    var again = true, to = 'emp';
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
    if (yes != true || !mounted) return;
    // the work kept, then what is on this screen is seen by him – the salary for who verifies; the papers, the work, the salary for who approves
    if (verifier && (dirty || ready) && !await _saveWork()) return;
    final sal = (o['salary'] as Map?) ?? const {};
    if (verifier && sal.isNotEmpty && todo.any((x) => x.contains('salary'))) {
      final edit = sal['may_edit'] == true;
      final r = await _call(edit ? {'action': 'onbSalary', 'id': o['id'], 'structure_id': struct, ...yn, 'seen': true} : {'action': 'onbSeen', 'id': o['id'], 'part': 'salary'});
      if (r == null) return;
    }
    if (!verifier) {
      for (final part in ['papers', 'work', if (sal.isNotEmpty) 'salary']) {
        if (seen[part] != null) continue;
        if (await _call({'action': 'onbSeen', 'id': o['id'], 'part': part}) == null) return;
      }
    }
    if (mounted) await _decide({'ok': true}, _t('Done – it goes on', 'झाले – पुढे गेले'));
  }


  // ── the papers ──
  Future<void> _matches(Map p) async {
    final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': p['key'], 'data': const <String, dynamic>{}, 'verify': true, 'compared': true});
    if (r != null) await _show2(r, '');
  }

  Future<void> _undo(Map p) async {
    final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': p['key'], 'undo': true});
    if (r != null) await _show2(r, '');
  }

  Future<void> _allMatch(List<Map> ready) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: m.Text(_t('You looked at all ${ready.length} photos and what is written beside each is right?', 'सगळे ${ready.length} फोटो पाहिले आणि प्रत्येकाजवळ लिहिलेले बरोबर आहे?')),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No', mr: 'नाही')), FilledButton(key: const Key('sv-all-yes'), onPressed: () => Navigator.pop(c, true), child: const Text('Yes, all match', mr: 'हो, सगळे बरोबर'))],
      ),
    );
    if (yes != true) return;
    Map? lastR;
    for (final p in ready) {
      final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': p['key'], 'data': const <String, dynamic>{}, 'verify': true, 'compared': true});
      if (r == null) break;
      lastR = r;
    }
    if (lastR != null) await _show2(lastR, '');
  }

  Future<void> _openPaper(Map p) async {
    final d = docOf(p['key']);
    if (d == null) return;
    final r = await Navigator.of(context).push<Object>(MaterialPageRoute<Object>(builder: (_) => _SvPaperScreen(p: p, d: d, data: data, edit: verifier, verify: (v) => widget.ask({'action': 'onbVerify', 'id': o['id'], 'paper': p['key'], 'data': v, 'verify': true, 'compared': true}))));
    if (!mounted) return;
    if (r == 'back') await _correct('${p['key']}');
    if (r is Map) await _show2(r, '');
  }

  List<String> _gap(Map p) => (p['empty'] as List? ?? const []).map((q) => _label['$q'] ?? '$q').toList();
  Widget _thumb(Map? d, double w, double h) => ClipRRect(
        borderRadius: BorderRadius.circular(DS.s2),
        child: Container(
          width: w,
          height: h,
          color: sk.hair,
          alignment: Alignment.center,
          child: d == null
              ? const Icon(Icons.block_rounded, color: _bad)
              : '${d['mime']}'.contains('pdf')
                  ? Icon(Icons.picture_as_pdf_rounded, size: 30, color: sk.muted)
                  : '${d['url'] ?? ''}'.isEmpty
                      ? Icon(Icons.image_outlined, size: 30, color: sk.muted)
                      : Image.network('${d['url']}', width: w, height: h, fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(Icons.image_outlined, color: sk.muted)),
        ),
      );

  Widget _paperRow(Map p) {
    final k = '${p['key']}', d = docOf(k), ok = p['state'] == 'verified', gap = _gap(p), lion = (d?['seen'] as Map?) ?? const {}, read = (d?['read'] as Map?) ?? const {};
    final vals = [
      for (final q in _brief[k] ?? _of[k] ?? const <String>[])
        if ('${data[q] ?? ''}'.isNotEmpty) _show(q, data[q]),
    ].join(' · ');
    final right = lion['ok'] == true, unclear = '${read['readable']}' == 'false';
    final said = d == null
        ? ''
        : k == 'photo'
            ? _t('One clear face – the same as on his Aadhaar / PAN', 'एक स्पष्ट चेहरा – आधार / PAN वरचाच')
            : right
                ? (unclear ? _t('Lion: right paper – not clear, look at it', 'Lion: योग्य कागद – स्पष्ट नाही, पाहा') : _t('✓ Lion: right paper, read', '✓ Lion: योग्य कागद, वाचला'))
                : _t('Lion did not check it – look yourself', 'Lion ने तपासला नाही – स्वतः पाहा');
    final state = d == null
        ? _t('He did not attach it – it is needed', 'त्याने जोडला नाही – हवा आहे')
        : ok
            ? '✓ ${_t('Matched – by', 'बरोबर –')} ${p['by']}'
            : p['state'] == 'correction'
                ? _t('Sent back to him', 'त्याच्याकडे परत पाठवला')
                : gap.isNotEmpty
                    ? '${_t('To check – not on it', 'तपासायचे – यात नाही')}: ${gap.join(', ')}'
                    : _t('To check – tap the photo to see it big', 'तपासायचे – मोठा पाहण्यासाठी फोटो दाबा');
    return Container(
      key: Key('sv-paper-$k'),
      margin: const EdgeInsets.only(bottom: DS.s3),
      padding: const EdgeInsets.all(DS.s3),
      decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: ok ? const Color(0xFF8FD3AC) : d == null ? _bad : sk.line, width: ok ? 1.5 : 1)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          key: Key('sv-open-$k'),
          onTap: d == null || busy ? null : () => _openPaper(p),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              _thumb(d, 96, 78),
              if (d != null) const Positioned(right: 4, bottom: 4, child: CircleAvatar(radius: 11, backgroundColor: Colors.white, child: Icon(Icons.open_in_full_rounded, size: 13, color: Color(0xFF10233F)))),
            ]),
            const SizedBox(width: DS.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                m.Text(_svName(k, '${p['name']}'), style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w800, color: sk.ink)),
                if (said.isNotEmpty) m.Text(said, style: TextStyle(fontSize: DS.fsSm, color: k == 'photo' ? sk.muted : right && !unclear ? _ok : _warn)),
                if (vals.isNotEmpty) m.Text(vals, style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
                m.Text(state, style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w800, color: ok ? _ok : d == null ? _bad : _warn)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: DS.s2),
        if (ok)
          _btn('sv-undo-$k', _t('Undo', 'परत तपासायचे'), () => _undo(p))
        else if (d == null)
          _btn('sv-ask-$k', _t('Ask him for it…', 'त्याच्याकडे मागा…'), () => _correct(k))
        else
          Row(children: [
            Expanded(
              flex: 3,
              child: FilledButton(
                key: Key('sv-ok-$k'),
                style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl()), backgroundColor: _ok, foregroundColor: Colors.white),
                onPressed: busy ? null : () => gap.isEmpty ? _matches(p) : _openPaper(p),
                child: m.Text(gap.isEmpty ? _t('✓ Matches', '✓ बरोबर आहे') : _t('Type what is missing', 'राहिलेले लिहा'), textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(width: DS.s2),
            Expanded(flex: 2, child: _btn('sv-back-$k', _t('Send back…', 'परत पाठवा…'), () => _correct(k))),
          ]),
      ]),
    );
  }

  // ── the work ──
  List<Map> get _prj => _maps(((o['lists'] as Map?) ?? const {})['projects']).where((x) => '${x['site']}' == '${data['site'] ?? o['site'] ?? ''}').toList();
  String get _pErr => proj.isEmpty ? _t('Project', 'Project') : proj == '__new' && projNew.text.trim().length < 2 ? _t('the new project\'s name', 'नवीन project चे नाव') : '';
  List<String> _workLeft() => [
        if (_pErr.isNotEmpty) _pErr,
        if (joined.isEmpty) _t('Joining date', 'Joining date'),
        if (!allPlaces && places.isEmpty) _t('tick his work places', 'कामाची ठिकाणे tick करा'),
      ];
  void _set(VoidCallback f, {bool keep = true}) {
    setState(() {
      f();
      dirty = true;
      saved = false;
      workErr = '';
    });
    // kept by itself when everything is there (a new project's name: when he sends it on)
    _keep?.cancel();
    if (keep && proj != '__new') {
      _keep = Timer(const Duration(milliseconds: 600), () {
        if (mounted && dirty && !busy && _workLeft().isEmpty) _saveWork();
      });
    }
  }

  Future<bool> _saveWork() async {
    _keep?.cancel();
    final isNew = proj == '__new';
    setState(() => busy = true);
    try {
      final r = await widget.ask({
        'action': 'onbWork', 'id': o['id'], 'department_id': dep, 'designation_id': des, 'project_id': isNew ? '' : proj, if (isNew) 'project_new': projNew.text.trim(),
        'joined_on': joined, 'places_mode': allPlaces ? 'all' : 'selected', 'place_ids': allPlaces ? <String>[] : places.toList(), 'reporting': rep,
      });
      if (!mounted) return false;
      setState(() {
        dirty = ready = false;
        saved = true;
      });
      await _show2(r, '');
      return true;
    } catch (e) {
      if (mounted) setState(() => workErr = soErr(e));
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _pickDay() async {
    final now = DateTime.now(), had = DateTime.tryParse(joined);
    final d = await showDatePicker(context: context, initialDate: had ?? DateTime(now.year, now.month, now.day), firstDate: DateTime(now.year - 3), lastDate: DateTime(now.year + 1, 12, 31));
    if (d != null) _set(() => joined = '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}');
  }

  InputDecoration _dec({bool miss = false, String? hint}) => InputDecoration(
      isDense: true, hintText: hint, filled: miss, fillColor: const Color(0xFFFFFBEF), hintStyle: miss ? const TextStyle(color: _warn) : null, border: const OutlineInputBorder(), enabledBorder: miss ? const OutlineInputBorder(borderSide: BorderSide(color: _amber, width: 1.5)) : null);
  Widget _ro(String t) => Container(
        constraints: BoxConstraints(minHeight: DS.ctl()),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2),
        decoration: BoxDecoration(color: sk.hair, borderRadius: BorderRadius.circular(DS.rCtl), border: Border.all(color: sk.line)),
        child: m.Text(t.isEmpty ? '–' : t, style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w700, color: sk.ink)),
      );
  Widget _fld(String label, Widget f, {bool miss = false}) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s3),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          m.Text(miss ? '$label – ${_t('choose', 'निवडा')}' : label, style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: miss ? _warn : sk.muted)),
          const SizedBox(height: DS.s1),
          f,
        ]),
      );
  Widget _drop(String key, String v, List<(String, String)> opts, ValueChanged<String> on, {bool miss = false}) => DropdownButtonFormField<String>(
        key: Key('sv-w-$key-${opts.any((x) => x.$1 == v) ? v : ''}'),
        initialValue: opts.any((x) => x.$1 == v) ? v : null,
        isExpanded: true,
        hint: m.Text(_t('Choose…', 'निवडा…')),
        decoration: _dec(miss: miss),
        items: [for (final x in opts) DropdownMenuItem(value: x.$1, child: m.Text(x.$2, overflow: TextOverflow.ellipsis))],
        onChanged: busy ? null : (x) => on(x ?? ''),
      );
  String _nm(String list, Object? id) => _maps(((o['lists'] as Map?) ?? const {})[list]).where((x) => '${x['id'] ?? x['code']}' == '$id').map((x) => '${x['name']}').firstOrNull ?? '';
  String _person(Object? id) => _maps(o['people']).where((e) => '${e['id']}' == '$id').map((e) => '${e['name']}').firstOrNull ?? '';
  String _repText(String r) {
    final h = _person((((o['work'] as Map?) ?? const {})['head']) ?? '');
    return r.isNotEmpty ? _person(r) : '${_t('Head of his department', 'त्याच्या department चा head')}${h.isEmpty ? '' : ' – $h'}';
  }

  String _placesText(bool all, Iterable<String> ids) => all ? _t('All places of his project', 'त्याच्या project ची सगळी ठिकाणे') : _maps(o['places']).where((p) => ids.contains('${p['id']}')).map((p) => '${p['name']}').join(', ');

  Widget _workCard(double w) {
    final lists = (o['lists'] as Map?) ?? const {}, head = '${((o['work'] as Map?) ?? const {})['head'] ?? ''}';
    final n = [if (_pErr.isNotEmpty) 1, if (joined.isEmpty) 1].length, noPlace = allPlaces && proj.isNotEmpty && proj != '__new' && !_maps(o['places']).any((p) => '${p['project_id']}' == proj || p['scope'] == 'all');
    return _card(width: w, key: const Key('sv-work'), [
      _title(_t('2 · His work', '2 · त्याचे काम'), n > 0 ? _t('$n to fill', '$n भरायचे') : dirty ? '' : saved ? _t('✓ Saved', '✓ Save झाले') : _t('✓ filled', '✓ भरले')),
      m.Text(_t('From the invitation. Fill only the yellow boxes.', 'आमंत्रणातून. फक्त पिवळे box भरा.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      const SizedBox(height: DS.s3),
      _fld(_t('Department', 'Department'), open ? _drop('dep', dep, [for (final x in _maps(lists['departments'])) ('${x['id']}', '${x['name']}')], (x) => _set(() => dep = x)) : _ro(_nm('departments', dep))),
      _fld(_t('Designation', 'Designation'), open ? _drop('des', des, [for (final x in _maps(lists['designations'])) ('${x['id']}', '${x['name']}')], (x) => _set(() => des = x)) : _ro(_nm('designations', des))),
      _fld(_t('Project', 'Project'), _drop('proj', proj, [for (final x in _prj) ('${x['id']}', '${x['name']}'), ('__new', _t('+ Add a new project…', '+ नवीन project…'))], (x) => _set(() => proj = x), miss: proj.isEmpty), miss: proj.isEmpty),
      if (proj == '__new')
        _fld(
            _t('New project of this site', 'या site चा नवीन project'),
            TextField(key: const Key('sv-w-pnew'), controller: projNew, maxLength: 60, onChanged: (_) => _set(() {}, keep: false), decoration: _dec(miss: _pErr.isNotEmpty, hint: _t('Its name', 'त्याचे नाव')).copyWith(counterText: ''))),
      _fld(
          _t('Joining date', 'Joining date'),
          InkWell(
            key: const Key('sv-w-joined'),
            onTap: busy ? null : _pickDay,
            child: InputDecorator(
              decoration: _dec(miss: joined.isEmpty).copyWith(suffixIcon: Icon(Icons.calendar_month_rounded, size: 20, color: sk.muted)),
              child: m.Text(joined.isEmpty ? 'DD-MM-YYYY' : _dmy(joined), style: TextStyle(fontSize: DS.fs, color: joined.isEmpty ? _warn : sk.ink)),
            ),
          ),
          miss: joined.isEmpty),
      if (open) ...[
        _fld(
            _t('Work places', 'कामाची ठिकाणे'),
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _drop('pm', allPlaces ? 'all' : 'selected', [('all', _t('All places of his project', 'त्याच्या project ची सगळी ठिकाणे')), ('selected', _t('Only the places ticked', 'फक्त tick केलेली ठिकाणे'))], (x) => _set(() => allPlaces = x != 'selected')),
              if (!allPlaces)
                for (final pl in _maps(o['places']))
                  Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                          key: Key('sv-w-pl-${pl['id']}'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: places.contains('${pl['id']}'),
                          onChanged: busy ? null : (v) => _set(() => v == true ? places.add('${pl['id']}') : places.remove('${pl['id']}')),
                          title: m.Text('${pl['name']}'))),
            ])),
        _fld(
            _t('Reports to', 'कोणाला report'),
            _drop('rep', rep, [('', _repText('')), for (final e in _maps(o['people'])) ('${e['id']}', '${e['name']} (${e['code']})${'${e['id']}' == head ? ' – head' : ''}')], (x) => _set(() => rep = x))),
      ] else ...[
        m.Text('${_t('Work places', 'कामाची ठिकाणे')}: ${_placesText(allPlaces, places)} · ${_t('Reports to', 'कोणाला report')}: ${_repText(rep)}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
        TextButton(key: const Key('sv-w-more'), onPressed: () => setState(() => open = true), child: Text('Change department / places…', mr: 'Department / ठिकाणे बदला…')),
      ],
      if (noPlace) _note(_t('This project has no work place yet – he cannot mark IN / OUT. Press "Change department / places…" and tick where he works.', 'या project ला अजून work place नाही – तो IN / OUT लावू शकणार नाही. "Department / ठिकाणे बदला…" दाबून तो जिथे काम करेल ते tick करा.'), fg: _warn, bg: _warnSoft),
      if (workErr.isNotEmpty) _note(workErr, fg: _bad, bg: _badSoft, key: const Key('sv-work-err')),
    ]);
  }

  // ── the salary ──
  String _net(Map s) => s['gross'] == null ? ((s['notes'] as List?)?.isNotEmpty == true ? '${(s['notes'] as List).first}' : '') : 'Gross ${_rs(s['gross'])} · ${_t('about ${_rs(s['net'])} in hand (estimate)', 'हातात अंदाजे ${_rs(s['net'])}')}';
  Widget _salRows(Map s) {
    final rows = <(String, String)>[
      for (final p in _maps(s['parts'])) ('${p['name']}', _rs(p['amount'])),
      for (final e in ((s['employer'] as Map?) ?? const {}).entries) (const {'epf': 'Employer PF', 'eps': 'Employer pension (EPS)', 'edli': 'EDLI', 'pf_admin': 'PF admin charges', 'esic': 'Employer ESIC', 'lwf': 'Employer LWF'}[e.key] ?? '${e.key}', _rs(e.value)),
      for (final e in ((s['deductions'] as Map?) ?? const {}).entries) (const {'pf': 'PF (his)', 'esic': 'ESIC (his)', 'pt': 'Profession Tax', 'lwf': 'LWF (his)'}[e.key] ?? '${e.key}', '− ${_rs(e.value)}'),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return _fold('sv-sal-detail', _t('How it is counted', 'कसे मोजले'), [for (final r in rows) _kv2(r.$1, r.$2)]);
  }

  Widget _salCard(double w) {
    final s = (o['salary'] as Map?) ?? const {}, edit = s['may_edit'] == true && verifier;
    const fn = {'pf': 'PF', 'esic': 'ESIC', 'pt': 'PT', 'lwf': 'LWF'};
    return _card(width: w, key: const Key('sv-salary'), [
      _title(_t('3 · His salary', '3 · त्याचा पगार'), _t('a draft', 'draft')),
      m.Text(_rs(s['ctc']), key: const Key('sv-ctc'), style: TextStyle(fontSize: DS.fsH1(w), fontWeight: FontWeight.w800, color: sk.ink)),
      m.Text('${_t('Monthly CTC from the invitation. Nothing is paid by it.', 'आमंत्रणातील Monthly CTC. याने काहीही दिले जात नाही.')} ${_net(s)}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
      if (edit)
        _fold('sv-sal-set', _t('Salary structure, PF, ESIC, PT, LWF…', 'Salary structure, PF, ESIC, PT, LWF…'), [
          const SizedBox(height: DS.s2),
          if (_maps(s['structures']).isNotEmpty) _fld(_t('Salary structure', 'Salary structure'), _drop('struct', struct, [('0', _t('No structure', 'Structure नाही')), for (final x in _maps(s['structures'])) ('${x['id']}', '${x['name']}')], (v) => setState(() { struct = v; salDirty = true; }))),
          for (final q in const ['pf', 'esic', 'pt', 'lwf'])
            _fld('${fn[q]} ${_t('applies', 'लागू')}', _drop('s-$q', yn[q] ?? '', [('', _t('Not decided', 'ठरले नाही')), ('yes', _t('Yes', 'हो')), ('no', _t('No', 'नाही'))], (v) => setState(() { yn[q] = v; salDirty = true; }))),
        ]),
      _salRows(s),
    ]);
  }

  // ── the pieces ──
  Widget _title(String t, String sub) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s1),
        child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: DS.s3, children: [m.Text(t, style: TextStyle(fontSize: DS.fsH2, fontWeight: FontWeight.w800, color: sk.ink)), if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w600, color: sub.startsWith('✓') ? _ok : sk.muted))]),
      );
  Widget _btn(String key, String text, VoidCallback? on, {bool red = false}) =>
      OutlinedButton(key: Key(key), style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl()), padding: const EdgeInsets.symmetric(horizontal: DS.s2), foregroundColor: red ? _bad : null), onPressed: busy ? null : on, child: m.Text(text, textAlign: TextAlign.center));
  Widget _kv2(String k, String v) => Container(
        padding: const EdgeInsets.symmetric(vertical: DS.s2),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 4, child: m.Text(k, style: TextStyle(fontSize: DS.fsSm, color: sk.muted))), Expanded(flex: 6, child: m.Text(v.isEmpty ? '–' : v, style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w700, color: sk.ink)))]),
      );
  Widget _fold(String key, String title, List<Widget> kids) => Material(
      type: MaterialType.transparency,
      child: ExpansionTile(key: Key(key), tilePadding: EdgeInsets.zero, shape: const Border(), title: m.Text(title, style: TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w700, color: sk.ink)), children: kids));

  Widget _checks(double w) {
    final all = _maps(o['checks']), no = all.where((c) => c['ok'] != true).toList(), yes = all.where((c) => c['ok'] == true).toList();
    Widget line(Map c) => Padding(
          padding: const EdgeInsets.only(bottom: DS.s2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(c['ok'] == true ? Icons.check_circle_rounded : Icons.error_rounded, size: 20, color: c['ok'] == true ? _ok : c['ok'] == false ? _bad : _amber),
            const SizedBox(width: DS.s2),
            Expanded(child: m.Text('${c['text']}', style: TextStyle(fontSize: DS.fsSm, color: sk.ink, height: 1.35))),
          ]),
        );
    return _card(width: w, key: const Key('sv-checks'), [
      _title(_t('Checks by Lion', 'Lion च्या तपासण्या'), _t('${yes.length} passed${no.isEmpty ? '' : ' · ${no.length} to look at'}', '${yes.length} ठीक${no.isEmpty ? '' : ' · ${no.length} पाहायच्या'}')),
      for (final c in no) line(c),
      if (yes.isNotEmpty) _fold('sv-checks-ok', _t('${yes.length} passed – see them', '${yes.length} ठीक – पाहा'), [for (final c in yes) line(c)]),
      if (_maps(o['log']).isNotEmpty)
        _fold('sv-log', _t('History', 'इतिहास'), [
          for (final l in _maps(o['log']).reversed.take(12)) Align(alignment: Alignment.centerLeft, child: m.Text('${_when(l['at'])} · ${l['name']} – ${l['what']} ${l['name_of'] ?? l['paper']}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
        ]),
      m.Text(_t('Lion checks and suggests – you decide. It is not a government check.', 'Lion तपासतो आणि सुचवतो – निर्णय तुमचा. ही सरकारी खातरजमा नाही.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
    ]);
  }

  /// the bar at the foot: what is still to do, and the one button
  Widget _bar() {
    final wait = papers.where((x) => x['state'] != 'verified').length, own = RegExp(r'^(verify each paper|Project$|Joining date$|see )');
    final left = verifier
        ? [if (wait > 0) _t('$wait paper${wait == 1 ? '' : 's'}', '$wait कागद'), ..._workLeft(), if (!dirty) for (final t in todo) if (!own.hasMatch(t)) t]
        : [for (final t in todo) if (!t.startsWith('see ')) t];
    final to = '${o['next'] ?? ''}'.replaceFirst(RegExp(r'^(Site HR|Approval|Head Office HR) · '), ''), sal = o['salary'] is Map;
    final words = left.isNotEmpty
        ? '${_t('Still to do', 'अजून बाकी')}: ${left.join(' · ')}'
        : verifier
            ? (last ? _t('Everything is checked.', 'सगळे तपासले.') : _t('Everything is checked. It goes to $to.', 'सगळे तपासले. $to कडे जाईल.'))
            : _t('Approve = you have seen his papers, his work${sal ? ' and his salary' : ''}.', 'मंजूर = तुम्ही त्याचे कागद, काम${sal ? ' आणि पगार' : ''} पाहिले.');
    return Material(
      key: const Key('sv-foot'),
      color: sk.card,
      elevation: 12,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: DS.page(widget.width), vertical: DS.s3),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (err.isNotEmpty) m.Text(err, key: const Key('sv-err'), style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: _bad)),
            m.Text(words, key: const Key('sv-todo'), style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: left.isEmpty ? _ok : _warn)),
            const SizedBox(height: DS.s2),
            Row(children: [
              Expanded(flex: 2, child: verifier && (o['step'] as num? ?? 0) == 0 ? _btn('sv-reject', _t('Reject…', 'नाकारा…'), _reject, red: true) : _btn('sv-stepback', _t('Send back…', 'परत पाठवा…'), _stepBack)),
              const SizedBox(width: DS.s2),
              Expanded(
                flex: 3,
                child: FilledButton(
                  key: const Key('sv-go'),
                  style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl()), padding: const EdgeInsets.symmetric(horizontal: DS.s2), backgroundColor: _ok, foregroundColor: Colors.white),
                  onPressed: busy || left.isNotEmpty ? null : _approve,
                  child: m.Text(verifier && !last ? _t('Send for approval', 'मंजुरीसाठी पाठवा') : _t('Approve', 'मंजूर'), textAlign: TextAlign.center),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width, foot = can ? _bar() : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.foot.value = foot;
    });
    if (!verifier) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _look(w));
    final wait = papers.where((x) => x['state'] != 'verified').toList(), ready = wait.where((x) => x['state'] == 'waiting' && docOf(x['key']) != null && _gap(x).isEmpty).toList();
    final none = _maps(ver['papers']).where((x) => x['state'] == 'skipped' && '${x['why'] ?? ''}'.isNotEmpty && docOf(x['key']) == null);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(width: w, key: const Key('sv-card'), [
        _title(_t('1 · His papers', '1 · त्याचे कागद'), _t('${papers.length - wait.length} of ${papers.length} checked', '${papers.length} पैकी ${papers.length - wait.length} तपासले')),
        m.Text(wait.isEmpty ? _t('Every paper is checked.', 'सगळे कागद तपासले.') : _t('Lion has read every paper. If what is written beside a photo is right, press "Matches".', 'Lion ने प्रत्येक कागद वाचला. फोटोजवळ लिहिलेले बरोबर असेल तर "बरोबर आहे" दाबा.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
        const SizedBox(height: DS.s3),
        for (final p in papers) _paperRow(p),
        if (ready.length > 1) _btn('sv-all', _t('✓ All match – verify ${ready.length == papers.length ? 'all' : 'the other'} ${ready.length}', '✓ सगळे बरोबर – ${ready.length} तपासले म्हणा'), () => _allMatch(ready)),
        for (final x in none) m.Text('${_t('He does not have', 'त्याच्याकडे नाही')}: ${_svName('${x['key']}', '${x['name']}')} – "${x['why']}"', style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
      ]),
      _workCard(w),
      if (o['salary'] is Map) _salCard(w),
      _checks(w),
      if ((o['step'] as num? ?? 0) > 0) TextButton(key: const Key('sv-reject'), onPressed: busy ? null : _reject, style: TextButton.styleFrom(foregroundColor: _bad), child: Text('Reject…', mr: 'नाकारा…')),
    ]);
  }

  /// WHO APPROVES – and anybody of HR who only looks: his papers, his work, his salary
  List<Widget> _look(double w) {
    final ok = papers.where((x) => x['state'] == 'verified').toList(), by = ok.map((x) => '${x['by']}').toSet().join(', '), at = (ok.map((x) => '${x['at'] ?? ''}').toList()..sort()).lastOrNull ?? '';
    final wk = (o['work'] as Map?) ?? const {}, s = o['salary'] as Map?, all = _maps(o['checks']), bad = all.where((c) => c['ok'] != true).length, born = DateTime.tryParse('${data['dob'] ?? ''}'), acc = '${data['bank_account'] ?? ''}';
    final age = born == null ? 0 : DateTime.now().difference(born).inDays ~/ 365.25;
    final about = [
      if (born != null) _kv2(_t('Born', 'जन्म'), _t('${_dmy(data['dob'])} ($age years)', '${_dmy(data['dob'])} ($age वर्षे)')),
      if (acc.isNotEmpty) _kv2('Bank', '${data['bank_name'] ?? 'Bank'} · ••••${acc.length > 4 ? acc.substring(acc.length - 4) : acc}'),
      if (all.isNotEmpty) _kv2(_t('Checks by Lion', 'Lion च्या तपासण्या'), _t('${all.length - bad} passed${bad > 0 ? ' · $bad to look at' : ''}', '${all.length - bad} ठीक${bad > 0 ? ' · $bad पाहायच्या' : ''}')),
    ];
    return [
      _card(width: w, key: const Key('sv-card'), [
        _title(_t('His papers', 'त्याचे कागद'), ''),
        m.Text(ok.length == papers.length && papers.isNotEmpty ? _t('All ${papers.length} checked by $by · ${_when(at)}', 'सगळे ${papers.length} तपासले – $by · ${_when(at)}') : _t('${ok.length} of ${papers.length} checked', '${papers.length} पैकी ${ok.length} तपासले'),
            style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: ok.length == papers.length ? _ok : _warn)),
        const SizedBox(height: DS.s3),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final p in papers)
              Padding(
                padding: const EdgeInsets.only(right: DS.s3),
                child: InkWell(
                  key: Key('sv-open-${p['key']}'),
                  onTap: docOf(p['key']) == null ? null : () => _openPaper(p),
                  child: SizedBox(
                    width: 104,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _thumb(docOf(p['key']), 104, 78),
                      const SizedBox(height: DS.s1),
                      m.Text(_svName('${p['key']}', '${p['name']}'), style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w800, color: sk.ink)),
                      m.Text(p['state'] == 'verified' ? _t('✓ matched', '✓ बरोबर') : docOf(p['key']) == null ? _t('not attached', 'जोडलेला नाही') : _t('not checked yet', 'अजून तपासला नाही'), style: TextStyle(fontSize: 12, color: p['state'] == 'verified' ? _ok : _warn)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ]),
      _card(width: w, key: const Key('sv-work'), [
        _title(_t('His work', 'त्याचे काम'), ''),
        _kv2(_t('Designation', 'Designation'), _nm('designations', data['designation_id'])),
        _kv2(_t('Department', 'Department'), _nm('departments', data['department_id'])),
        _kv2(_t('Project', 'Project'), _nm('projects', data['project_id'])),
        _kv2(_t('Joining date', 'Joining date'), _dmy(data['joined_on'] ?? '')),
        _kv2(_t('Work places', 'कामाची ठिकाणे'), _placesText(wk['places_mode'] != 'selected', (wk['place_ids'] as List? ?? const []).map((x) => '$x'))),
        _kv2(_t('Reports to', 'कोणाला report'), _repText('${wk['reporting'] ?? ''}')),
      ]),
      if (s != null)
        _card(width: w, key: const Key('sv-salary'), [
          _title(_t('His salary', 'त्याचा पगार'), ''),
          m.Text(_rs(s['ctc']), key: const Key('sv-ctc'), style: TextStyle(fontSize: DS.fsH1(w), fontWeight: FontWeight.w800, color: sk.ink)),
          m.Text(
              '${_t('Monthly CTC from the invitation.', 'आमंत्रणातील Monthly CTC.')} ${_net(s)} ${s['reviewed'] is Map ? _t('After your approval it becomes a salary proposal with its own approval.', 'तुमच्या मंजुरीनंतर तो salary proposal बनतो – त्याची वेगळी मंजुरी.') : _t('You set his salary after approving.', 'मंजुरीनंतर त्याचा पगार ठरवा.')}',
              style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
          ...about,
          _salRows(s),
        ])
      else if (about.isNotEmpty)
        _card(width: w, [_title(_t('About him', 'त्याच्याबद्दल'), ''), ...about]),
      _checks(w),
      if (can) TextButton(key: const Key('sv-reject'), onPressed: busy ? null : _reject, style: TextButton.styleFrom(foregroundColor: _bad), child: Text('Reject…', mr: 'नाकारा…')),
      if (!can && o['state'] == 'with_hr') m.Text(_t('It waits for ${o['waits_for'] ?? 'HR'} – not for you.', '${o['waits_for'] ?? 'HR'} कडे थांबले आहे – तुमच्याकडे नाही.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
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

/// ONE PAPER BIG – the photo (pinch to zoom) and the boxes Lion filled; "✓ Matches" or "Send back…"
class _SvPaperScreen extends StatefulWidget {
  const _SvPaperScreen({required this.p, required this.d, required this.data, required this.edit, required this.verify});
  final Map p, d, data;
  final bool edit;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> changed) verify;
  @override
  State<_SvPaperScreen> createState() => _SvPaperScreenState();
}

class _SvPaperScreenState extends State<_SvPaperScreen> {
  final _f = <String, TextEditingController>{}, _was = <String, String>{};
  String gender = '', gWas = '', err = '';
  bool busy = false;
  String get k => '${widget.p['key']}';
  List<String> get keys => _of[k] ?? const [];

  @override
  void initState() {
    super.initState();
    gender = gWas = '${widget.data['gender'] ?? ''}';
    for (final q in keys) {
      if (q == 'gender') continue;
      final v = widget.data[q];
      _f[q] = TextEditingController(text: q == 'dob' ? _dmy(v ?? '') : '${v ?? ''}');
      _was[q] = _f[q]!.text;
    }
  }

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _ok2() async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.verify({
        for (final e in _f.entries)
          if (e.value.text != _was[e.key]) e.key: e.key == 'dob' ? _ymd(e.value.text) : e.value.text.trim(),
        if (keys.contains('gender') && gender != gWas) 'gender': gender,
      });
      if (mounted) Navigator.of(context).pop(r);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = soErr(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d, p = widget.p, name = _svName(k, '${p['name']}'), lion = (d['seen'] as Map?) ?? const {}, url = '${d['url'] ?? ''}', pdf = '${d['mime']}'.contains('pdf');
    final need = (p['need'] as List? ?? const []).map((x) => '$x');
    final gap = [for (final q in need) if (q == 'gender' ? gender.isEmpty : (_f[q]?.text.trim() ?? '').isEmpty) q];
    InputDecoration dec(String q) => InputDecoration(
        isDense: true, labelText: _label[q] ?? q, border: const OutlineInputBorder(), hintText: q == 'dob' ? 'DD-MM-YYYY' : null, filled: gap.contains(q), fillColor: const Color(0xFFFFFBEF), enabledBorder: gap.contains(q) ? const OutlineInputBorder(borderSide: BorderSide(color: _amber, width: 1.5)) : null);
    final kind = _lionKind['${lion['kind']}'];
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: name, mr: name, height: 64),
      bottomNavigationBar: !widget.edit
          ? null
          : Material(
              color: sk.card,
              elevation: 12,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(DS.s3),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (err.isNotEmpty) m.Text(err, key: const Key('svp-err'), style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: _bad)),
                    if (gap.isNotEmpty) m.Text('${_t('Type from the original', 'मूळ कागदावरून लिहा')}: ${gap.map((q) => _label[q] ?? q).join(', ')}', key: const Key('svp-left'), style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: _warn)),
                    if (err.isNotEmpty || gap.isNotEmpty) const SizedBox(height: DS.s2),
                    Row(children: [
                      Expanded(flex: 2, child: OutlinedButton(key: const Key('svp-back'), style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())), onPressed: busy ? null : () => Navigator.of(context).pop('back'), child: Text('Send back…', mr: 'परत पाठवा…'))),
                      const SizedBox(width: DS.s2),
                      Expanded(flex: 3, child: FilledButton(key: const Key('svp-ok'), style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl()), backgroundColor: _ok, foregroundColor: Colors.white), onPressed: busy || gap.isNotEmpty ? null : _ok2, child: Text('✓ Matches', mr: '✓ बरोबर आहे'))),
                    ]),
                  ]),
                ),
              ),
            ),
      body: LayoutBuilder(
        builder: (c, box) => ListView(key: const Key('svp-list'), padding: EdgeInsets.symmetric(horizontal: DS.page(box.maxWidth), vertical: DS.s3), children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(DS.rCard),
            child: Container(
              height: 260,
              color: sk.hair,
              alignment: Alignment.center,
              child: pdf || url.isEmpty
                  ? Icon(pdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined, size: 44, color: sk.muted)
                  : InteractiveViewer(maxScale: 5, child: Image.network(url, key: Key('sv-img-$k'), fit: BoxFit.contain, width: double.infinity, height: 260, errorBuilder: (c, e, s) => Center(child: m.Text(_t('The photo could not be opened.', 'Photo उघडला नाही.'))))),
            ),
          ),
          Align(
            child: TextButton.icon(
              key: const Key('sv-open'),
              icon: const Icon(Icons.open_in_full_rounded, size: 18),
              label: Text('Pinch to zoom · Open original', mr: 'Zoom करा · Original उघडा'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => FileViewer(title: name, files: [ViewFile(name: name, mime: '${d['mime'] ?? ''}', sub: _when(d['at']), link: () async => url)]))),
            ),
          ),
          if (k != 'photo')
            lion['ok'] == true
                ? _note(_t('✓ Lion: this is ${kind?.$1 ?? 'the right paper'}', '✓ Lion: हे ${kind?.$2 ?? 'योग्य कागद'} आहे'), fg: _ok, bg: _okSoft, key: const Key('sv-seen'))
                : _note(_t('Lion did not check what this paper is – look at it yourself.', 'Lion ने हा कागद तपासला नाही – स्वतः पाहा.'), fg: _warn, bg: _warnSoft, key: const Key('sv-seen')),
          m.Text(
              k == 'photo'
                  ? _t('One clear face, looking ahead – the same person as on his Aadhaar / PAN.', 'एक स्पष्ट चेहरा, समोर पाहणारा – आधार / PAN वरचाच माणूस.')
                  : widget.edit && keys.isNotEmpty
                      ? _t('Lion filled these from the paper. Change a box only if it is wrong.', 'Lion ने हे कागदावरून भरले. चुकले असेल तरच box बदला.')
                      : _t('What is kept of this paper.', 'या कागदाची ठेवलेली माहिती.'),
              style: TextStyle(fontSize: DS.fs, color: sk.muted, height: 1.35)),
          const SizedBox(height: DS.s3),
          for (final q in keys)
            Padding(
              padding: const EdgeInsets.only(bottom: DS.s3),
              child: q == 'gender'
                  ? DropdownButtonFormField<String>(
                      key: const Key('sv-f-gender'),
                      initialValue: const ['male', 'female', 'other'].contains(gender) ? gender : null,
                      isExpanded: true,
                      decoration: dec(q),
                      items: [DropdownMenuItem(value: 'male', child: Text('Male', mr: 'पुरुष')), DropdownMenuItem(value: 'female', child: Text('Female', mr: 'स्त्री')), DropdownMenuItem(value: 'other', child: Text('Other', mr: 'इतर'))],
                      onChanged: widget.edit ? (v) => setState(() => gender = v ?? '') : null)
                  : TextField(key: Key('sv-f-$q'), controller: _f[q], enabled: widget.edit, maxLines: q.startsWith('address') ? 3 : 1, onChanged: (_) => setState(() {}), decoration: dec(q)),
            ),
          if (k == 'bank_passbook') m.Text(_t('An account number and an IFSC alone do not prove the account is his – compare the holder\'s name with his name.', 'फक्त नंबर व IFSC ने खाते त्याचेच आहे हे सिद्ध होत नाही – खातेदाराचे नाव त्याच्या नावाशी तुलना करा.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
        ]),
      ),
    );
  }
}
