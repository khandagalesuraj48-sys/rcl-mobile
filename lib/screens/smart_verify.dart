part of 'smart_onboard.dart';

/* SMART ONBOARDING OF THE NEW KIND – THE OFFICER'S SCREENS IN THE APP. (3.267.0 – his approved picture "Smart Onboarding with premium cards", 29-12-2026.)
 * The same server actions, checks and access as the web (rcl-hr lib/act_smart.js – onbVerify, onbWork, onbSalary, onbSeen, onbDecide):
 *   WHO VERIFIES – four parts, in the head of the page: Documents (ONE document at a time: "Yes, it matches" / "Ask to re-upload") · Work (the empty field is
 *     gold) · Salary (only for who may see it) · Send (what is still to do, Lion's checks); a part may be looked at in any order;
 *   WHO APPROVES – one summary: documents, work, salary, bank account – each opens; "Approve and add" / "Send back".
 * The server refuses the same. Nothing is kept on the phone; what he may not do is refused by the server with its own words. */

/// a row of the list within the chosen count
bool smartStageOk(Map r, String stage) =>
    stage.isEmpty ||
    (stage == 'employee'
        ? (r['stage'] == 'invited' || r['stage'] == 'documents')
        : stage == 'activated'
            ? r['state'] == 'approved'
            : r['stage'] == stage);

class SmartVerifyV2 extends StatefulWidget {
  const SmartVerifyV2({super.key, required this.o, required this.ask, required this.width, required this.reload, required this.done, required this.got, required this.foot, required this.head});
  final Map o;
  final HrAsk ask;
  final double width;
  final Future<void> Function() reload;
  final Future<void> Function(Map? made, String words) done;

  /// a save's own answer carries the onboarding – shown at once, not asked again
  final void Function(Map onboarding) got;

  /// the bar at the foot of the screen (what is still to do + the one button)
  final ValueNotifier<Widget?> foot;

  /// the parts shown in the head of the page: "docs,work,send#1#100" – the names, the open one, which are finished; a press comes back as "…!2"
  final ValueNotifier<String> head;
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
const _lionKind = {'aadhaar': ('an Aadhaar card', 'आधार कार्ड'), 'pan': ('a PAN card', 'PAN कार्ड'), 'bank_passbook': ('a bank document', 'bank चा कागद'), 'driving_licence': ('a driving licence', 'driving licence'), 'education': ('an education certificate', 'शिक्षणाचे प्रमाणपत्र')};

String smartStepName(String k) => switch (k) { 'docs' => _t('Documents', 'कागदपत्रे'), 'work' => _t('Work', 'काम'), 'salary' => _t('Salary', 'पगार'), _ => _t('Send', 'पाठवा') };

/// the parts, under the name in the page's head
Widget smartSteps(String v, void Function(int) pick) {
  final x = v.split('#'), keys = x[0].split(','), at = int.parse(x[1]);
  return Row(key: const Key('sv-steps'), children: [
    for (final (i, k) in keys.indexed)
      Expanded(
        child: Semantics(
          button: true,
          selected: i == at,
          child: GestureDetector(
            key: Key('sv-s-$k'),
            behavior: HitTestBehavior.opaque,
            onTap: () => pick(i),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: i == at || x[2][i] == '1' ? sk.fill : null, border: i == at || x[2][i] == '1' ? null : Border.all(color: const Color(0x66FFFFFF), width: 1.5)),
                child: x[2][i] == '1' && i != at ? const Icon(Icons.check_rounded, size: 17, color: Sk.goldInk) : m.Text('${i + 1}', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: i == at ? Sk.goldInk : const Color(0xB3FFFFFF))),
              ),
              const SizedBox(height: 4),
              FittedBox(child: m.Text(smartStepName(k), maxLines: 1, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: i == at || x[2][i] == '1' ? Royal.gold : const Color(0xB3FFFFFF)))),
            ]),
          ),
        ),
      ),
  ]);
}

/// "Surveyor • joins NH 45 Site"
String smartSub(Map o) {
  String nm(String list, Object? id) => _maps(((o['lists'] as Map?) ?? const {})[list]).where((x) => '${x['id'] ?? x['code']}' == '$id').map((x) => '${x['name']}').firstOrNull ?? '';
  final d = (o['data'] as Map?) ?? const {}, iv = (o['invite'] as Map?) ?? const {}, site = d['site'] ?? o['site'], des = nm('designations', d['designation_id']), at = nm('sites', site);
  return [des.isNotEmpty ? des : '${iv['designation'] ?? ''}', _t('joins ${at.isEmpty ? site : at}', '${at.isEmpty ? site : at}')].where((x) => x.isNotEmpty).join(' • ');
}

Widget _tick(bool ok) => Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded, size: 24, color: ok ? (sk.dark ? const Color(0xFF5FBF86) : const Color(0xFF1F9D57)) : _amber);

class _SmartVerifyV2State extends State<SmartVerifyV2> {
  String err = '', workErr = '';
  bool busy = false, dirty = false, ready = false, salDirty = false, saved = false;

  /// the part that is open · the document that is open · which rows of the summary are open
  int part = -1, cur = -1;
  final shown = <String>{};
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
    widget.head.addListener(_picked);
  }

  /// a part pressed in the head
  void _picked() {
    final i = widget.head.value.indexOf('!');
    if (i > 0 && mounted) _go(int.parse(widget.head.value.substring(i + 1)));
  }

  void _go(int i) => setState(() {
        part = i.clamp(0, parts.length - 1);
        err = '';
      });

  List<String> get parts => ['docs', 'work', if (o['salary'] is Map) 'salary', 'send'];
  List<Map> get waiting => papers.where((x) => x['state'] != 'verified').toList();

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
    widget.head.removeListener(_picked);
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
          title: Text('Ask to re-upload', mr: 'त्याच्याकडे परत पाठवा'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              m.Text(_t('The employee will see this message and correct only this. Verified documents stay verified.', 'त्याला नेमके हेच दिसेल आणि तो फक्त हेच दुरुस्त करेल. Verified झालेले तसेच राहील.'),
                  style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
              const SizedBox(height: DS.s3),
              TextField(
                  key: const Key('sv-cor-why'),
                  controller: c,
                  maxLength: 300,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: _t('What needs correction? *', 'काय चुकले *'), border: const OutlineInputBorder(), counterText: '')),
              CheckboxListTile(
                    key: const Key('sv-cor-again'),
                    contentPadding: EdgeInsets.zero,
                    value: again,
                    onChanged: (v) => set(() => again = v == true),
                    title: Text('Upload this document again', mr: 'तो हा कागद परत टाकेल')),
              m.Text(_t('Details to be filled again (optional)', 'ही माहिती द्यावी (हवे असल्यास)'), style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: sk.ink)),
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
                    DropdownMenuItem(value: 'step', child: Text('Previous step', mr: 'एक step मागे'))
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
    if (to == 'step') return _decide({'ok': false, 'step': true, 'note': why}, _t('Sent back to the previous step', 'एक step मागे पाठवले'));
    await _decide(
        {'ok': false, 'note': why, 'paper': again ? k : '', 'fields': asked.toList()}, _t('Request sent to ${o['name']}', '${o['name']} कडे पाठवले – फक्त हेच परत उघडले'));
  }

  Future<void> _stepBack() async {
    final why = await _why(_t('Send back to ${o['prev_name'] ?? 'the step before'}', '${o['prev_name'] ?? 'आधीच्या step'} कडे परत'));
    if (why != null) await _decide({'ok': false, 'step': true, 'note': why}, _t('Sent back to the previous step', 'एक step मागे पाठवले'));
  }

  Future<void> _reject() async {
    final why = await _why(_t('Reject this onboarding', 'नाकारा – कायमचे बंद'));
    if (why != null) await _decide({'ok': false, 'close': true, 'note': why}, _t('Rejected', 'नाकारले'));
  }

  Future<void> _approve() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: m.Text(last
            ? _t('Approve and add this employee? An employee code is created, the documents and work details go to the Employee Master, and the salary draft becomes a proposal with its own approval. The employee is informed.',
                'मंजूर करायचे? Employee code बनेल, कागदपत्रे व काम Employee Master मध्ये जाईल, salary draft proposal बनेल – आणि त्याला कळवले जाईल.')
            : _t('Send to ${o['next']}?', '${o['next']} कडे पाठवायचे?')),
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
    if (mounted) await _decide({'ok': true}, _t('Sent', 'पाठवले'));
  }


  // ── the papers ──
  Future<void> _matches(Map p) async {
    final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': p['key'], 'data': const <String, dynamic>{}, 'verify': true, 'compared': true});
    if (r != null) {
      await _show2(r, '');
      await _next();
    }
  }

  /// the next document that waits; none left: the next part
  Future<void> _next() async {
    await WidgetsBinding.instance.endOfFrame; // (the saved onboarding is on the screen first)
    if (!mounted) return;
    final l = papers, i = [for (var n = 1; n <= l.length; n++) (cur + n) % l.length].where((n) => l[n]['state'] != 'verified' && l[n]['state'] != 'correction').firstOrNull;
    setState(() {
      if (i != null) {
        cur = i;
      } else if (waiting.isEmpty) {
        part = 1;
      }
    });
  }

  Future<void> _undo(Map p) async {
    final r = await _call({'action': 'onbVerify', 'id': o['id'], 'paper': p['key'], 'undo': true});
    if (r != null) await _show2(r, '');
  }

  Future<void> _allMatch(List<Map> ready) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: m.Text(_t('Have you checked all ${ready.length} documents, and do their details match?', 'सगळे ${ready.length} फोटो पाहिले आणि प्रत्येकाजवळ लिहिलेले बरोबर आहे?')),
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
    if (lastR != null) {
      await _show2(lastR, '');
      await _next();
    }
  }

  Future<void> _openPaper(Map p) async {
    final d = docOf(p['key']);
    if (d == null) return;
    final r = await Navigator.of(context).push<Object>(MaterialPageRoute<Object>(builder: (_) => _SvPaperScreen(p: p, d: d, data: data, edit: verifier, verify: (v) => widget.ask({'action': 'onbVerify', 'id': o['id'], 'paper': p['key'], 'data': v, 'verify': true, 'compared': true}))));
    if (!mounted) return;
    if (r == 'back') await _correct('${p['key']}');
    if (r is Map) {
      await _show2(r, '');
      await _next();
    }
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

  /// ONE DOCUMENT: what it is, its picture, what was read from it
  Widget _paper(Map p, double w) {
    final k = '${p['key']}', d = docOf(k), ok = p['state'] == 'verified', gap = (p['empty'] as List? ?? const []).map((q) => '$q').toList(), lion = (d?['seen'] as Map?) ?? const {}, read = (d?['read'] as Map?) ?? const {};
    final right = lion['ok'] == true, unclear = '${read['readable']}' == 'false';
    final rows = [for (final q in {...?_of[k], ...gap}) if ('${data[q] ?? ''}'.isNotEmpty || gap.contains(q)) q];
    return Container(
      key: Key('sv-paper-$k'),
      padding: const EdgeInsets.all(DS.s4),
      decoration: sk.box(radius: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: DS.s2, runSpacing: DS.s1, children: [
          m.Text(_svName(k, '${p['name']}'), style: royal(18, sk.ink)),
          if (d != null)
            ok
                ? rkTag(_t('Verified', 'तपासले'), 'g', icon: Icons.verified_rounded)
                : p['state'] == 'correction'
                    ? rkTag(_t('Re-upload requested', 'परत मागितले'), 'r')
                    : right && !unclear || k == 'photo'
                        ? rkTag(k == 'photo' ? _t('Compare the face', 'चेहरा पाहा') : _t('Read by Lion', 'Lion ने वाचले'), k == 'photo' ? 'b' : 'g', icon: k == 'photo' ? Icons.face_rounded : Icons.verified_rounded)
                        : rkTag(unclear ? _t('Not clear – check it', 'स्पष्ट नाही – पाहा') : _t('Not read – check it', 'वाचले नाही – पाहा'), 'y'),
        ]),
        const SizedBox(height: DS.s3),
        if (d == null)
          Container(padding: const EdgeInsets.all(DS.s5), alignment: Alignment.center, decoration: BoxDecoration(color: _badSoft, borderRadius: BorderRadius.circular(18)), child: m.Text(_t('Not uploaded yet. It is required.', 'अजून upload केलेले नाही. ते आवश्यक आहे.'), textAlign: TextAlign.center, style: const TextStyle(color: _bad, fontWeight: FontWeight.w600)))
        else
          Semantics(
            button: true,
            child: InkWell(
              key: Key('sv-open-$k'),
              borderRadius: BorderRadius.circular(18),
              onTap: busy ? null : () => _openPaper(p),
              child: Stack(children: [
                _thumb(d, double.infinity, k == 'photo' ? 260 : 190),
                Positioned(
                  right: DS.s2 + 2,
                  bottom: DS.s2 + 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                    decoration: BoxDecoration(gradient: Royal.blue, borderRadius: BorderRadius.circular(18)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.zoom_in_rounded, size: 17, color: Royal.gold), const SizedBox(width: 5), m.Text(_t('View full', 'मोठे पाहा'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Royal.gold))]),
                  ),
                ),
              ]),
            ),
          ),
        const SizedBox(height: DS.s2),
        if (k == 'photo' && d != null) Padding(padding: const EdgeInsets.symmetric(vertical: DS.s2), child: m.Text(_t('One clear face, the same as on the Aadhaar or PAN card.', 'एक स्पष्ट चेहरा – आधार / PAN वरचाच.'), style: TextStyle(fontSize: 13.5, color: sk.muted, height: 1.35))),
        for (final q in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
            child: Row(children: [
              Expanded(flex: 4, child: m.Text(_label[q] ?? q, style: TextStyle(fontSize: 13.5, color: sk.muted))),
              const SizedBox(width: DS.s2),
              Expanded(flex: 6, child: m.Text(gap.contains(q) ? _t('Not on the document', 'कागदावर नाही') : _show(q, data[q]), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: gap.contains(q) ? waitInk() : sk.ink, height: 1.3))),
              const SizedBox(width: DS.s2),
              _tick(!gap.contains(q)),
            ]),
          ),
        if (ok) Padding(padding: const EdgeInsets.only(top: DS.s3), child: m.Text(_t('Verified by ${p['by']}', '${p['by']} यांनी तपासले'), key: Key('sv-by-$k'), style: TextStyle(fontSize: 13, color: sk.muted))),
      ]),
    );
  }

  List<Widget> _docs(double w) {
    final l = papers, wait = waiting, ready = wait.where((x) => x['state'] == 'waiting' && docOf(x['key']) != null && _gap(x).isEmpty).toList();
    if (l.isEmpty) return [_card(width: w, [m.Text(_t('No document was uploaded.', 'कागदपत्र नाही.'), style: TextStyle(color: sk.muted))])];
    if (cur < 0 || cur >= l.length) cur = l.indexWhere((x) => x['state'] != 'verified').clamp(0, l.length - 1);
    final none = _maps(ver['papers']).where((x) => x['state'] == 'skipped' && '${x['why'] ?? ''}'.isNotEmpty && docOf(x['key']) == null);
    Widget arrow(String k, IconData i, String tip, int to) => IconButton(key: Key(k), tooltip: tip, onPressed: to < 0 || to >= l.length ? null : () => setState(() => cur = to), icon: Icon(i, size: 22));
    return [
      Row(children: [
        Expanded(child: m.Text(_t('Document ${cur + 1} of ${l.length}', '${l.length} पैकी ${cur + 1} वे कागदपत्र'), key: const Key('sv-doc-n'), style: royal(18, sk.ink))),
        m.Text(_t('${l.length - wait.length} verified', '${l.length - wait.length} तपासले'), key: const Key('sv-doc-ok'), style: TextStyle(fontSize: 13, color: sk.muted)),
        arrow('sv-prev', Icons.chevron_left_rounded, _t('Previous document', 'आधीचे'), cur - 1),
        arrow('sv-next', Icons.chevron_right_rounded, _t('Next document', 'पुढचे'), cur + 1),
      ]),
      // the ones behind it
      if (l.length > cur + 2) Container(height: 8, margin: const EdgeInsets.symmetric(horizontal: DS.s6), decoration: BoxDecoration(color: sk.dark ? const Color(0xFF2B2C33) : const Color(0xFFD9DEEC), borderRadius: const BorderRadius.vertical(top: Radius.circular(16)))),
      if (l.length > cur + 1) Container(height: 8, margin: const EdgeInsets.symmetric(horizontal: DS.s3), decoration: BoxDecoration(color: sk.dark ? const Color(0xFF34353D) : const Color(0xFFE6EAF4), borderRadius: const BorderRadius.vertical(top: Radius.circular(16)))),
      AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: KeyedSubtree(key: ValueKey('${l[cur]['key']}'), child: _paper(l[cur], w))),
      const SizedBox(height: DS.s3),
      if (ready.length > 1) TextButton(key: const Key('sv-all'), onPressed: busy ? null : () => _allMatch(ready), child: m.Text(_t('All ${ready.length} documents match', 'सगळी ${ready.length} कागदपत्रे बरोबर आहेत'))),
      for (final x in none) Padding(padding: const EdgeInsets.only(bottom: DS.s2), child: m.Text('${_t('Not available', 'उपलब्ध नाही')}: ${_svName('${x['key']}', '${x['name']}')} – “${x['why']}”', style: TextStyle(fontSize: 13, color: sk.muted))),
    ];
  }

  // ── the work ──
  List<Map> get _prj => _maps(((o['lists'] as Map?) ?? const {})['projects']).where((x) => '${x['site']}' == '${data['site'] ?? o['site'] ?? ''}').toList();
  String get _pErr => proj.isEmpty ? _t('Project', 'Project') : proj == '__new' && projNew.text.trim().length < 2 ? _t('Name of the new project', 'नवीन project चे नाव') : '';
  List<String> _workLeft() => [
        if (_pErr.isNotEmpty) _pErr,
        if (joined.isEmpty) _t('Joining date', 'Joining date'),
        if (!allPlaces && places.isEmpty) _t('Work location', 'कामाची ठिकाणे tick करा'),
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

  /// a field of the work: its sign, its name, what is chosen; an empty one that is needed is gold
  Widget _tile(String key, IconData icon, String name, String value, VoidCallback go, {bool miss = false, String hint = ''}) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s3),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('sv-w-$key'),
            borderRadius: BorderRadius.circular(18),
            onTap: busy ? null : go,
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s3),
              decoration: BoxDecoration(color: miss ? (sk.dark ? const Color(0xFF2E2A1E) : const Color(0xFFFFFAEB)) : sk.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: miss ? const Color(0xFFD9A93F) : sk.line, width: miss ? 1.8 : 1.2)),
              child: Row(children: [
                Icon(icon, size: 23, color: miss ? waitInk() : sk.ink),
                const SizedBox(width: DS.s4),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(name, style: TextStyle(fontSize: 12.5, color: sk.muted)), const SizedBox(height: 1), m.Text(value.isEmpty ? hint : value, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3))])),
                Icon(Icons.expand_more_rounded, size: 23, color: sk.muted),
              ]),
            ),
          ),
        ),
      );

  /// choose one of a list; a long list can be searched
  Future<void> _choose(String title, String now, List<(String, String)> opts, ValueChanged<String> on) async {
    var q = '';
    final v = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(builder: (c, set) {
        final l = [for (final x in opts) if (q.isEmpty || x.$2.toLowerCase().contains(q)) x];
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .7),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s2), child: m.Text(title, style: royal(18, sk.ink))),
              if (opts.length > 8) Padding(padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s2), child: TextField(key: const Key('sv-pick-q'), onChanged: (x) => set(() => q = x.trim().toLowerCase()), decoration: hrInput(hint: _t('Search', 'शोधा')))),
              Flexible(
                child: ListView(key: const Key('sv-pick'), shrinkWrap: true, padding: const EdgeInsets.only(bottom: DS.s4), children: [
                  for (final x in l) ListTile(key: Key('sv-pick-${x.$1}'), contentPadding: const EdgeInsets.symmetric(horizontal: DS.s5), title: m.Text(x.$2, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: sk.ink)), trailing: x.$1 == now ? Icon(Icons.check_circle_rounded, color: waitInk()) : null, onTap: () => Navigator.of(c).pop(x.$1)),
                ]),
              ),
            ]),
          ),
        );
      }),
    );
    if (v != null && mounted) on(v);
  }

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
    return r.isNotEmpty ? _person(r) : '${_t('Department head', 'Department चा head')}${h.isEmpty ? '' : ' – $h'}';
  }

  String _placesText(bool all, Iterable<String> ids) => all ? _t('All locations of the project', 'Project ची सगळी ठिकाणे') : _maps(o['places']).where((p) => ids.contains('${p['id']}')).map((p) => '${p['name']}').join(', ');

  Widget _workCard(double w) {
    final lists = (o['lists'] as Map?) ?? const {}, head = '${((o['work'] as Map?) ?? const {})['head'] ?? ''}';
    final left = _workLeft(), noPlace = allPlaces && proj.isNotEmpty && proj != '__new' && !_maps(o['places']).any((p) => '${p['project_id']}' == proj || p['scope'] == 'all');
    List<(String, String)> of(String k) => [for (final x in _maps(lists[k])) ('${x['id']}', '${x['name']}')];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        key: const Key('sv-work'),
        margin: const EdgeInsets.only(bottom: DS.s3),
        padding: const EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s1),
        decoration: sk.box(radius: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Expanded(child: m.Text(_t('Work details', 'कामाची माहिती'), style: royal(18, sk.ink))), if (saved && !dirty) m.Text(_t('Saved', 'Save झाले'), key: const Key('sv-saved'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: doneInk()))]),
          const SizedBox(height: DS.s3),
          _tile('joined', Icons.event_rounded, _t('Joining date', 'Joining date'), joined.isEmpty ? '' : _dmy(joined), _pickDay, miss: joined.isEmpty, hint: _t('Select a date', 'तारीख निवडा')),
          _tile('proj', Icons.engineering_rounded, _t('Project', 'Project'), proj == '__new' ? _t('New project', 'नवीन project') : _nm('projects', proj), () => _choose(_t('Project', 'Project'), proj, [for (final x in _prj) ('${x['id']}', '${x['name']}'), ('__new', _t('Add a new project', 'नवीन project जोडा'))], (x) => _set(() => proj = x)), miss: proj.isEmpty, hint: _t('Select a project', 'Project निवडा')),
          if (proj == '__new') Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: TextField(key: const Key('sv-w-pnew'), controller: projNew, maxLength: 60, onChanged: (_) => _set(() {}, keep: false), decoration: _dec(miss: _pErr.isNotEmpty).copyWith(labelText: _t('Name of the new project', 'नवीन project चे नाव'), counterText: ''))),
          _tile('dep', Icons.apartment_rounded, _t('Department', 'Department'), _nm('departments', dep), () => _choose(_t('Department', 'Department'), dep, of('departments'), (x) => _set(() => dep = x)), hint: '–'),
          _tile('des', Icons.badge_rounded, _t('Designation', 'Designation'), _nm('designations', des), () => _choose(_t('Designation', 'Designation'), des, of('designations'), (x) => _set(() => des = x)), hint: '–'),
          _tile('rep', Icons.supervisor_account_rounded, _t('Reporting manager', 'Reporting manager'), _repText(rep), () => _choose(_t('Reporting manager', 'Reporting manager'), rep, [('', _repText('')), for (final e in _maps(o['people'])) ('${e['id']}', '${e['name']} (${e['code']})${'${e['id']}' == head ? ' – head' : ''}')], (x) => _set(() => rep = x)), hint: '–'),
          _tile('pm', Icons.location_on_rounded, _t('Work location', 'कामाचे ठिकाण'), _placesText(allPlaces, places), () => _choose(_t('Work location', 'कामाचे ठिकाण'), allPlaces ? 'all' : 'selected', [('all', _t('All locations of the project', 'Project ची सगळी ठिकाणे')), ('selected', _t('Only selected locations', 'फक्त निवडलेली ठिकाणे'))], (x) => _set(() => allPlaces = x != 'selected')), miss: !allPlaces && places.isEmpty, hint: _t('Select the locations below', 'खाली ठिकाणे निवडा')),
          if (!allPlaces)
            for (final pl in _maps(o['places']))
              Material(type: MaterialType.transparency, child: CheckboxListTile(key: Key('sv-w-pl-${pl['id']}'), dense: true, contentPadding: EdgeInsets.zero, value: places.contains('${pl['id']}'), onChanged: busy ? null : (v) => _set(() => v == true ? places.add('${pl['id']}') : places.remove('${pl['id']}')), title: m.Text('${pl['name']}'))),
        ]),
      ),
      if (workErr.isNotEmpty) _note(workErr, fg: _bad, bg: _badSoft, key: const Key('sv-work-err')),
      if (noPlace)
        _hint(Icons.warning_amber_rounded, _t('This project has no work location yet, so IN / OUT cannot be marked. Select a location above.', 'या project ला अजून work place नाही – IN / OUT लावता येणार नाही. वर ठिकाण निवडा.'))
      else
        _hint(Icons.info_rounded, left.isEmpty ? _t('All work details are filled.', 'कामाची सगळी माहिती भरली आहे.') : _t('Still required: ${left.join(', ')}. The rest is filled from the invitation.', 'अजून हवे: ${left.join(', ')}. बाकी आमंत्रणातून भरले आहे.')),
    ]);
  }

  Widget _hint(IconData i, String t, {Key? key}) => Container(
        key: key,
        margin: const EdgeInsets.only(bottom: DS.s3),
        padding: const EdgeInsets.all(DS.s4),
        decoration: BoxDecoration(color: sk.dark ? const Color(0xFF2E2A1E) : const Color(0xFFFFFAEB), borderRadius: BorderRadius.circular(22), border: Border.all(color: sk.dark ? const Color(0xFF4A422C) : const Color(0xFFF1E4BF))),
        child: Row(children: [Icon(i, size: 24, color: waitInk()), const SizedBox(width: DS.s3), Expanded(child: m.Text(t, style: TextStyle(fontSize: 13.5, color: sk.ink, height: 1.4)))]),
      );

  // ── the salary ──
  String _net(Map s) => s['gross'] == null ? ((s['notes'] as List?)?.isNotEmpty == true ? '${(s['notes'] as List).first}' : '') : 'Gross ${_rs(s['gross'])} · ${_t('about ${_rs(s['net'])} in hand (estimate)', 'हातात अंदाजे ${_rs(s['net'])}')}';
  Widget _salRows(Map s) {
    final rows = <(String, String)>[
      for (final p in _maps(s['parts'])) ('${p['name']}', _rs(p['amount'])),
      for (final e in ((s['employer'] as Map?) ?? const {}).entries) (const {'epf': 'Employer PF', 'eps': 'Employer pension (EPS)', 'edli': 'EDLI', 'pf_admin': 'PF admin charges', 'esic': 'Employer ESIC', 'lwf': 'Employer LWF'}[e.key] ?? '${e.key}', _rs(e.value)),
      for (final e in ((s['deductions'] as Map?) ?? const {}).entries) (const {'pf': 'PF (employee)', 'esic': 'ESIC (employee)', 'pt': 'Profession Tax', 'lwf': 'LWF (employee)'}[e.key] ?? '${e.key}', '− ${_rs(e.value)}'),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return _fold('sv-sal-detail', _t('How it is calculated', 'कसे मोजले'), [for (final r in rows) _kv2(r.$1, r.$2)]);
  }

  Widget _salCard(double w) {
    final s = (o['salary'] as Map?) ?? const {}, edit = s['may_edit'] == true && verifier;
    const fn = {'pf': 'PF', 'esic': 'ESIC', 'pt': 'PT', 'lwf': 'LWF'};
    return _card(width: w, key: const Key('sv-salary'), [
      _title(_t('Salary', 'पगार'), _t('Draft', 'Draft')),
      m.Text(_rs(s['ctc']), key: const Key('sv-ctc'), style: TextStyle(fontSize: DS.fsH1(w), fontWeight: FontWeight.w800, color: sk.ink)),
      m.Text('${_t('Monthly CTC from the invitation. No payment is made from here.', 'आमंत्रणातील Monthly CTC. इथून पैसे दिले जात नाहीत.')} ${_net(s)}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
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
        child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: DS.s3, children: [m.Text(t, style: royal(18, sk.ink)), if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w600, color: sub.startsWith('✓') ? _ok : sk.muted))]),
      );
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
      _title(_t('Checks by Lion', 'Lion च्या तपासण्या'), _t('${yes.length} passed${no.isEmpty ? '' : ' • ${no.length} to check'}', '${yes.length} ठीक${no.isEmpty ? '' : ' · ${no.length} पाहायच्या'}')),
      for (final c in no) line(c),
      if (yes.isNotEmpty) _fold('sv-checks-ok', _t('${yes.length} passed', '${yes.length} ठीक – पाहा'), [for (final c in yes) line(c)]),
      if (_maps(o['log']).isNotEmpty)
        _fold('sv-log', _t('History', 'इतिहास'), [
          for (final l in _maps(o['log']).reversed.take(12)) Align(alignment: Alignment.centerLeft, child: m.Text('${_when(l['at'])} · ${l['name']} – ${l['what']} ${l['name_of'] ?? l['paper']}', style: TextStyle(fontSize: DS.fsSm, color: sk.muted))),
        ]),
      m.Text(_t('Lion checks and suggests. The decision is yours. This is not a government verification.', 'Lion तपासतो आणि सुचवतो – निर्णय तुमचा. ही सरकारी खातरजमा नाही.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
    ]);
  }

  /// the bar at the foot: one question, or what is still to do – and the buttons of the open part
  Widget _bar() {
    final own = RegExp(r'^(verify each paper|Project$|Joining date$|see )'), sal = o['salary'] is Map, wait = waiting.length, at = verifier ? parts[part] : 'look';
    final left = verifier
        ? [if (wait > 0) wait == 1 ? _t('1 document', '1 कागदपत्र') : _t('$wait documents', '$wait कागदपत्रे'), ..._workLeft(), if (!dirty) for (final t in todo) if (!own.hasMatch(t)) t]
        : [for (final t in todo) if (!t.startsWith('see ')) t];
    final to = '${o['next'] ?? ''}'.replaceFirst(RegExp(r'^(Site HR|Approval|Head Office HR) · '), '');
    String words;
    late List<Widget> two;
    Widget b(String key, String text, VoidCallback? on, [RK kind = RK.gold, bool wheel = false]) => rkButton(text, key: Key(key), kind: kind, height: 52, onTap: busy ? null : on, busy: busy && wheel);
    if (at == 'docs' && papers.isNotEmpty) {
      final p = papers[cur.clamp(0, papers.length - 1)], k = '${p['key']}', has = docOf(k) != null, gap = _gap(p);
      if (p['state'] == 'verified') {
        words = _t('This document is verified.', 'हे कागदपत्र तपासले आहे.');
        two = [b('sv-undo-$k', _t('Undo', 'परत तपासायचे'), () => _undo(p), RK.line), b('sv-go-on', wait > 0 ? _t('Next document', 'पुढचे कागदपत्र') : _t('Next: Work', 'पुढे: काम'), _next)];
      } else if (!has) {
        words = _t('This document is missing.', 'हे कागदपत्र नाही.');
        two = [b('sv-ask-$k', _t('Request this document', 'हे कागदपत्र मागा'), () => _correct(k))];
      } else {
        words = gap.isEmpty ? _t('Does the document match these details?', 'ही माहिती कागदपत्राप्रमाणे बरोबर आहे का?') : _t('Fill in what is missing: ${gap.join(', ')}', 'राहिलेले भरा: ${gap.join(', ')}');
        two = [b('sv-back-$k', _t('Ask to re-upload', 'परत मागा'), () => _correct(k), RK.red), b('sv-ok-$k', gap.isEmpty ? _t('Yes, it matches', 'हो, बरोबर आहे') : _t('Fill details', 'माहिती भरा'), () => gap.isEmpty ? _matches(p) : _openPaper(p), RK.gold, true)];
      }
    } else if (at == 'work') {
      final l = _workLeft();
      words = '';
      two = [b('sv-w-save', _t('Save draft', 'Draft save करा'), l.isEmpty && dirty ? _saveWork : null, RK.line), b('sv-go-on', _t('Next: ${smartStepName(parts[part + 1])}', 'पुढे: ${smartStepName(parts[part + 1])}'), l.isNotEmpty ? null : () async {
        if ((dirty || ready) && !await _saveWork()) return;
        _go(part + 1);
      }, RK.gold, true)];
    } else if (at == 'salary') {
      words = '';
      two = [b('sv-go-on', _t('Next: Send', 'पुढे: पाठवा'), () => _go(part + 1))];
    } else {
      words = left.isNotEmpty
          ? _t('Still to do: ${left.join(' • ')}', 'अजून बाकी: ${left.join(' • ')}')
          : verifier
              ? (last || to.isEmpty ? _t('Everything is verified.', 'सगळे तपासले.') : _t('Everything is verified. It goes to $to for approval.', 'सगळे तपासले. मंजुरीसाठी $to कडे जाईल.'))
              : _t('By approving, you confirm that you have seen the documents${sal ? ', work details and salary' : ' and work details'}.', 'मंजूर = तुम्ही कागदपत्रे${sal ? ', काम आणि पगार' : ' आणि काम'} पाहिले.');
      two = [
        verifier && (o['step'] as num? ?? 0) == 0 ? b('sv-reject', _t('Reject', 'नाकारा'), _reject, RK.red) : b('sv-stepback', _t('Send back', 'परत पाठवा'), _stepBack, RK.red),
        b('sv-go', verifier && !last ? _t('Send for approval', 'मंजुरीसाठी पाठवा') : last ? _t('Approve and add', 'मंजूर करा') : _t('Approve', 'मंजूर करा'), left.isNotEmpty ? null : _approve, RK.gold, true),
      ];
    }
    return Container(
      key: const Key('sv-foot'),
      decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.cardLine ?? const Color(0xFFEFE6CC)))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: DS.page(widget.width), vertical: DS.s3),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s2), child: m.Text(err, key: const Key('sv-err'), style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: _bad))),
            if (words.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s2 + 2), child: m.Text(words, key: const Key('sv-todo'), textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: at != 'docs' && left.isNotEmpty ? waitInk() : sk.muted, height: 1.35))),
            Row(children: [
              for (final (i, x) in two.indexed) ...[if (i > 0) const SizedBox(width: DS.s3), Expanded(flex: i == two.length - 1 && two.length > 1 ? 11 : 10, child: x)],
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    if (verifier) {
      // it opens where something is still to do
      if (part < 0) part = waiting.isNotEmpty ? 0 : _workLeft().isNotEmpty || ready ? 1 : parts.length - 1;
      part = part.clamp(0, parts.length - 1);
    }
    final kids = !verifier
        ? _look(w)
        : switch (parts[part]) {
            'docs' => _docs(w),
            'work' => [_workCard(w)],
            'salary' => [_salCard(w)],
            _ => [_summary(w), _checks(w), if ((o['step'] as num? ?? 0) > 0) TextButton(key: const Key('sv-reject'), onPressed: busy ? null : _reject, style: TextButton.styleFrom(foregroundColor: _bad), child: Text('Reject', mr: 'नाकारा'))],
          };
    final foot = can ? _bar() : null, sal = (o['salary'] as Map?) ?? const {};
    final head = !verifier ? '' : '${parts.join(',')}#$part#${[for (final k in parts) switch (k) { 'docs' => waiting.isEmpty, 'work' => _workLeft().isEmpty && !ready, 'salary' => sal['reviewed'] is Map || !todo.any((x) => x.contains('salary')), _ => false } ? '1' : '0'].join()}';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.foot.value = foot;
      widget.head.value = head;
    });
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids);
  }

  String _tail(String a) => a.length > 4 ? a.substring(a.length - 4) : a;

  /// the whole of it, a row a part: its sign, its name, what it says; pressed – its details
  Widget _row(String key, IconData i, String name, String said, bool ok, List<Widget> Function() inside) => Container(
        key: Key('sv-r-$key'),
        margin: const EdgeInsets.only(bottom: DS.s3),
        decoration: sk.box(radius: 22),
        child: Material(
          type: MaterialType.transparency,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InkWell(
              key: Key('sv-see-$key'),
              borderRadius: BorderRadius.circular(22),
              onTap: () => setState(() => shown.contains(key) ? shown.remove(key) : shown.add(key)),
              child: Padding(
                padding: const EdgeInsets.all(DS.s4),
                child: Row(children: [
                  Container(width: 46, height: 46, decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue, borderRadius: BorderRadius.circular(16)), child: Icon(i, size: 23, color: Royal.gold)),
                  const SizedBox(width: DS.s3 + 2),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(name, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink)), if (said.isNotEmpty) m.Text(said, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.3))])),
                  const SizedBox(width: DS.s2),
                  _tick(ok),
                ]),
              ),
            ),
            if (shown.contains(key)) Padding(padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s4), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: inside())),
          ]),
        ),
      );

  Widget _summary(double w) {
    final ok = papers.where((x) => x['state'] == 'verified').toList(), by = ok.map((x) => '${x['by']}').toSet().join(', '), wk = (o['work'] as Map?) ?? const {}, s = o['salary'] as Map?, acc = '${data['bank_account'] ?? ''}', born = DateTime.tryParse('${data['dob'] ?? ''}');
    final mine = verifier, names = _maps(o['checks']).where((c) => '${c['key']}'.contains('bank') || '${c['key']}' == 'names').toList(), bankOk = names.every((c) => c['ok'] != false);
    final all = mine ? allPlaces : wk['places_mode'] != 'selected', ids = mine ? places : (wk['place_ids'] as List? ?? const []).map((x) => '$x'), rp = mine ? rep : '${wk['reporting'] ?? ''}', j = mine ? joined : '${data['joined_on'] ?? ''}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _row('papers', Icons.folder_shared_rounded, _t('Documents', 'कागदपत्रे'), ok.isEmpty ? _t('0 of ${papers.length} verified', '${papers.length} पैकी 0 तपासले') : _t('${ok.length} of ${papers.length} verified by $by', '${papers.length} पैकी ${ok.length} तपासले – $by'), papers.isNotEmpty && ok.length == papers.length, () => [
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
                        width: 112,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _thumb(docOf(p['key']), 112, 84),
                          const SizedBox(height: DS.s1),
                          m.Text(_svName('${p['key']}', '${p['name']}'), style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w600, color: sk.ink)),
                          m.Text(p['state'] == 'verified' ? _t('Verified', 'तपासले') : docOf(p['key']) == null ? _t('Not uploaded', 'upload नाही') : _t('Not verified', 'तपासले नाही'), style: TextStyle(fontSize: 12, color: p['state'] == 'verified' ? doneInk() : waitInk())),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
      _row('work', Icons.work_rounded, _t('Work details', 'कामाची माहिती'), _t('Reports to ${_repText(rp)}', '${_repText(rp)} यांना report'), mine ? _workLeft().isEmpty : j.isNotEmpty, () => [
            _kv2(_t('Designation', 'Designation'), _nm('designations', mine ? des : data['designation_id'])),
            _kv2(_t('Department', 'Department'), _nm('departments', mine ? dep : data['department_id'])),
            _kv2(_t('Project', 'Project'), mine && proj == '__new' ? projNew.text : _nm('projects', mine ? proj : data['project_id'])),
            _kv2(_t('Joining date', 'Joining date'), _dmy(j)),
            _kv2(_t('Work location', 'कामाचे ठिकाण'), _placesText(all, ids)),
            _kv2(_t('Reporting manager', 'Reporting manager'), _repText(rp)),
            if (born != null) _kv2(_t('Date of birth', 'जन्मतारीख'), _t('${_dmy(data['dob'])} (${DateTime.now().difference(born).inDays ~/ 365.25} years)', '${_dmy(data['dob'])} (${DateTime.now().difference(born).inDays ~/ 365.25} वर्षे)')),
          ]),
      if (s != null)
        _row('salary', Icons.payments_rounded, _t('Salary', 'पगार'), _t('${_rs(s['ctc'])} a month (CTC)', 'महिना ${_rs(s['ctc'])} (CTC)'), s['ctc'] != null, () => [
              KeyedSubtree(
                key: const Key('sv-salary'),
                child: m.Text([_net(s), if (!mine) s['reviewed'] is Map ? _t('After your approval it becomes a salary proposal with its own approval.', 'तुमच्या मंजुरीनंतर salary proposal बनतो – त्याची मंजुरी वेगळी.') : _t('Not reviewed yet – no salary proposal will be created from it.', 'अजून तपासलेला नाही – यातून salary proposal बनणार नाही.')].where((x) => x.isNotEmpty).join(' '), style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
              ),
              _salRows(s),
            ]),
      if (acc.isNotEmpty) _row('bank', Icons.account_balance_rounded, _t('Bank account', 'Bank account'), bankOk ? _t('Name matches the bank document', 'नाव bank च्या कागदाप्रमाणे') : _t('Check the name on the bank document', 'Bank च्या कागदावरचे नाव पाहा'), bankOk, () => [
            _kv2(_t('Account holder', 'खातेदार'), '${data['bank_holder'] ?? ''}'),
            _kv2('Bank', '${data['bank_name'] ?? ''}'),
            _kv2(_t('Account number', 'खाते क्रमांक'), '••••${_tail(acc)}'),
            _kv2('IFSC', '${data['bank_ifsc'] ?? ''}'),
          ]),
    ]);
  }

  /// WHO APPROVES – and anybody of HR who only looks: one summary
  List<Widget> _look(double w) {
    final dep0 = _nm('departments', data['department_id']), site = '${data['site'] ?? o['site'] ?? ''}', at = _nm('sites', site), j = '${data['joined_on'] ?? ''}', photo = '${docOf('photo')?['url'] ?? ''}';
    return [
      Container(
        key: const Key('sv-card'),
        margin: const EdgeInsets.only(bottom: DS.s3),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), border: Border.all(color: const Color(0xFFD9A93F), width: 1.5), boxShadow: sk.shadow),
        child: RoyalGround(
          dark: sk.dark,
          card: true,
          child: Padding(
            padding: const EdgeInsets.all(DS.s5),
            child: Column(children: [
              rkFace('${o['name'] ?? ''}', photo, size: 84),
              const SizedBox(height: DS.s3),
              m.Text('${o['name'] ?? ''}', textAlign: TextAlign.center, style: royal(20, Colors.white)),
              m.Text([_nm('designations', data['designation_id']), dep0].where((x) => x.isNotEmpty).join(' • '), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Royal.gold, height: 1.5)),
              m.Text([if (j.isNotEmpty) _t('Joins on ${_dmy(j)}', '${_dmy(j)} पासून'), at.isEmpty ? site : at].join(' • '), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: Colors.white, height: 1.4)),
              if ('${o['mobile'] ?? ''}'.isNotEmpty) m.Text('${o['mobile']}', style: const TextStyle(fontSize: 13, color: Royal.soft, height: 1.5)),
            ]),
          ),
        ),
      ),
      _summary(w),
      _checks(w),
      if (last && can) _hint(Icons.campaign_rounded, _t('On approval, the employee is created and informed. The employee can log in with OTP.', 'मंजूर केल्यावर employee तयार होतो आणि त्याला कळवले जाते. तो OTP ने login करू शकतो.')),
      if (can) TextButton(key: const Key('sv-reject'), onPressed: busy ? null : _reject, style: TextButton.styleFrom(foregroundColor: _bad), child: Text('Reject', mr: 'नाकारा')),
      if (!can && o['state'] == 'with_hr') m.Text(_t('Waiting for ${o['waits_for'] ?? 'HR'}.', '${o['waits_for'] ?? 'HR'} कडे थांबले आहे.'), key: const Key('sv-waits'), textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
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
                    if (gap.isNotEmpty) m.Text('${_t('Fill in from the original', 'मूळ कागदावरून लिहा')}: ${gap.map((q) => _label[q] ?? q).join(', ')}', key: const Key('svp-left'), style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: _warn)),
                    if (err.isNotEmpty || gap.isNotEmpty) const SizedBox(height: DS.s2),
                    Row(children: [
                      Expanded(flex: 2, child: OutlinedButton(key: const Key('svp-back'), style: OutlinedButton.styleFrom(minimumSize: Size(0, DS.ctl())), onPressed: busy ? null : () => Navigator.of(context).pop('back'), child: Text('Ask to re-upload', mr: 'परत पाठवा…'))),
                      const SizedBox(width: DS.s2),
                      Expanded(flex: 3, child: FilledButton(key: const Key('svp-ok'), style: FilledButton.styleFrom(minimumSize: Size(0, DS.ctl()), backgroundColor: Royal.goldDark, foregroundColor: Sk.goldInk), onPressed: busy || gap.isNotEmpty ? null : _ok2, child: Text('Yes, it matches', mr: 'हो, बरोबर आहे'))),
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
                ? _note(_t('Lion: this is ${kind?.$1 ?? 'the right paper'}', '✓ Lion: हे ${kind?.$2 ?? 'योग्य कागद'} आहे'), fg: _ok, bg: _okSoft, key: const Key('sv-seen'))
                : _note(_t('Lion could not read this document. Please check it yourself.', 'Lion ने हा कागद तपासला नाही – स्वतः पाहा.'), fg: _warn, bg: _warnSoft, key: const Key('sv-seen')),
          m.Text(
              k == 'photo'
                  ? _t('One clear face, looking ahead – the same person as on the Aadhaar or PAN card.', 'एक स्पष्ट चेहरा, समोर पाहणारा – आधार / PAN वरचाच माणूस.')
                  : widget.edit && keys.isNotEmpty
                      ? _t('Lion filled these from the document. Change a detail only if it is wrong.', 'Lion ने हे कागदावरून भरले. चुकले असेल तरच box बदला.')
                      : _t('Details saved from this document.', 'या कागदाची ठेवलेली माहिती.'),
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
          if (k == 'bank_passbook') m.Text(_t('Please compare the account holder\'s name with the employee\'s name.', 'फक्त नंबर व IFSC ने खाते त्याचेच आहे हे सिद्ध होत नाही – खातेदाराचे नाव त्याच्या नावाशी तुलना करा.'), style: TextStyle(fontSize: DS.fsSm, color: sk.muted, height: 1.35)),
        ]),
      ),
    );
  }
}
