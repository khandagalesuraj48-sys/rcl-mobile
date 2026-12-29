/* (3.161.0, asked 21-11-2026) TWO MORE THINGS OF HR IN THE APP:
 *   "SIGN OUT OF HR" for a person who has the ERP and HR ("je user erp and hr madhe aahet tyana 2 ni thikani sign out de – erp madhun
 *   sign out mhanje main sign out, hr madhun sign out mhanje hr only"; his answer: HR's session ends too – opening HR again asks for the
 *   password or a code): the HR sign-in ends on the server (rcl-hr api/logout), the phone remembers "signed out of HR", and the HR
 *   pages open again only after his password – or a code sent to his e-mail – was taken by the Portal ([HrSignIn]). The ERP stays as
 *   it is. The login is ONE (the Portal's): the same password / e-mail as for the app.
 *   ADD EMPLOYEE WITH VERIFICATION (rcl-hr step 21 – lib/act_newemp.js; "Add employee app madhun"): the app's own four steps – 1 Papers
 *   (camera / photo / PDF; AI reads a photo and fills the form – he checks) · 2 Details · 3 Work · 4 Send – a draft saved at every step;
 *   "Added by me": draft / waiting for whom / rejected and why / approved with his code. The same actions as the web page. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/hr_cats.dart';
import '../core/api.dart' show ApiError;
import '../core/code_words.dart';
import '../core/site_show.dart';      // (3.189.0) a site's short name (VTR) where its code (S1) was shown
import '../ui/design.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/rejoin.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attach_box.dart' show pickAttFiles;
import 'attend_reqs.dart' show HrAsk;
import 'hr_me.dart' show docReady, kMeSky;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(Object? d) {
  final t = '${d ?? ''}';
  return t.length >= 10 ? '${t.substring(8, 10)}-${t.substring(5, 7)}-${t.substring(0, 4)}' : t;
}

String _two(int n) => n.toString().padLeft(2, '0');

/// A card whose rows can be pressed (ListTile, check boxes): the rows get their own Material inside the card's box.
Widget _tapCard(List<Widget> children, {Key? key}) => hrCard(key: key, [Material(type: MaterialType.transparency, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children))]);

/// What the phone keeps while he is signed out of HR ('1').
const kHrOut = 'hr_signed_out';

/* ───────────────────────── SIGN IN TO HR AGAIN ───────────────────────── */
/// Shown in place of the HR pages after "Sign out of HR": his password, or a code sent to his e-mail – taken by the Portal.
class HrSignIn extends StatefulWidget {
  const HrSignIn({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<HrSignIn> createState() => _HrSignInState();
}

class _HrSignInState extends State<HrSignIn> {
  final pass = TextEditingController(), code = TextEditingController();
  bool busy = false, otp = false, sent = false, hide = true;
  String err = '', left = ''; // (25-11-2026) left: how many more codes may be asked for

  @override
  void initState() {
    super.initState();
    // is the code by e-mail switched on? (the Portal's own switch)
    final s = SessionScope.read(context);
    s.api.auth({'action': 'options'}).then((r) {
      if (mounted && r['otp'] == true) setState(() => otp = true);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    pass.dispose();
    code.dispose();
    super.dispose();
  }

  String get _mail {
    final s = SessionScope.read(context);
    return s.mailLogin.isNotEmpty ? s.mailLogin : s.email;
  }

  Future<void> _run(Future<void> Function() what, {bool open = true}) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await what();
      if (!mounted) return;
      if (open) {
        await SessionScope.read(context).api.keep.write(kHrOut, null);
        widget.onDone();
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => err = codeError(e)); // (25-11-2026) a wrong code: the tries left; blocked: the minutes to wait
    } catch (_) {
      if (mounted) setState(() => err = _t('Something went wrong – please try again.', 'काहीतरी चुकले – पुन्हा करा.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.read(context).api;
    return ListView(key: const Key('hr-signin'), padding: const EdgeInsets.fromLTRB(20, 24, 20, 40), children: [
      Text('Sign in to HR', mr: 'HR मध्ये sign in करा', style: TextStyle(fontFamily: 'Montserrat', fontSize: 22, fontWeight: FontWeight.w800, color: sk.ink)),
      const SizedBox(height: 6),
      Text('You signed out of HR. The ERP is still open. Give your password to open HR again.', mr: 'तुम्ही HR मधून sign out केले आहे. ERP चालू आहे. HR परत उघडायला तुमचा password द्या.', style: TextStyle(fontSize: 13.5, color: sk.muted, height: 1.4)),
      const SizedBox(height: 16),
      hrCard([
        m.Text(_mail, key: const Key('hr-signin-mail'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink)),
        const SizedBox(height: 12),
        TextField(
          key: const Key('hr-signin-pass'),
          controller: pass,
          obscureText: hide,
          decoration: InputDecoration(labelText: _t('Password', 'Password'), border: const OutlineInputBorder(), suffixIcon: IconButton(icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => hide = !hide))),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('hr-signin-go'),
          onPressed: busy || pass.text.isEmpty ? null : () => _run(() async => api.auth({'action': 'login', 'email': _mail, 'password': pass.text})),
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          child: const Text('Open HR', mr: 'HR उघडा'),
        ),
      ]),
      if (otp) ...[
        const SizedBox(height: 12),
        hrCard([
          Text('Or a code by e-mail', mr: 'किंवा e-mail वर code', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(height: 8),
          if (!sent)
            OutlinedButton(key: const Key('hr-signin-send'), onPressed: busy ? null : () => _run(() async {
                  final r = await api.auth({'action': 'otpSend', 'email': _mail});
                  if (mounted) {
                    setState(() {
                      sent = true;
                      left = codesLeftLine(r['left']);
                    });
                  }
                }, open: false), child: const Text('Send me a code', mr: 'मला code पाठवा')),
          if (sent) ...[
            if (left.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: m.Text(left, key: const Key('hr-signin-left'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted, height: 1.35))),
            TextField(key: const Key('hr-signin-code'), controller: code, keyboardType: TextInputType.number, maxLength: 6, decoration: InputDecoration(labelText: _t('The code of your e-mail', 'E-mail वर आलेला code'), border: const OutlineInputBorder())),
            FilledButton(key: const Key('hr-signin-code-go'), onPressed: busy ? null : () => _run(() async => api.auth({'action': 'otpLogin', 'email': _mail, 'code': code.text.trim()})), child: const Text('Open HR', mr: 'HR उघडा')),
          ],
        ]),
      ],
      if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: InfoLine(err, bad: true, help: false, key: const Key('hr-signin-err'))),
    ]);
  }
}

/* ───────────────────────── NEW EMPLOYEES: ADDED BY ME ───────────────────────── */
class NewEmployeesScreen extends StatefulWidget {
  const NewEmployeesScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<NewEmployeesScreen> createState() => _NewEmployeesScreenState();
}

class _NewEmployeesScreenState extends State<NewEmployeesScreen> {
  Map setup = const {};
  List<Map> rows = const [];
  bool loading = true;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await widget.ask({'action': 'neSetup'}), r = await widget.ask({'action': 'neList', 'tab': 'mine'});
      HrCats.take(s['categories']); // (3.245.0)
      if (!mounted) return;
      setState(() {
        setup = s;
        rows = (r['rows'] as List? ?? const []).whereType<Map>().where((d) => d['status'] != 'cancelled').toList();
        loading = false;
        err = '';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  Future<void> _form(Map? draft) async {
    Map? full = draft;
    if (draft != null) {
      try {
        full = (await widget.ask({'action': 'neOpen', 'id': draft['id']}))['draft'] as Map?;
      } catch (e) {
        if (mounted) setState(() => err = errText(e));
        return;
      }
    }
    if (!mounted) return;
    await Navigator.of(context).push<bool>(hrRoute(NewEmployeeFormScreen(ask: widget.ask, setup: setup, draft: full)));
    if (mounted) _load();
  }

  static const _st = {'draft': ('Draft', 'Draft', ''), 'pending': ('Waiting', 'थांबलेले', 'w'), 'approved': ('Approved', 'Approved', 'a'), 'rejected': ('Rejected', 'Rejected', 'x')};

  @override
  Widget build(BuildContext context) {
    final goes = (setup['goes_to'] as List? ?? const []).whereType<Map>().map((c) => '${c['stage'] == 'verify' ? 'Verify' : 'Approve'} – ${c['name']}').join(' › ');
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'New employees', mr: 'नवीन employees', height: 64),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('ne-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                if (setup['may'] == true)
                  FilledButton.icon(key: const Key('ne-new'), onPressed: () => _form(null), icon: const Icon(Icons.person_add_alt_1_outlined), label: const Text('Add employee', mr: 'Employee जोडा')),
                if (goes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: m.Text(_t('Goes to: $goes', 'कोणाकडे जाईल: $goes'), key: const Key('ne-goes'), style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35))),
                const SizedBox(height: 12),
                if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('ne-err')),
                if (rows.isEmpty && err.isEmpty) InfoLine(_t('You have not added anybody here yet.', 'तुम्ही अजून कोणाला जोडलेले नाही.'), help: false, key: const Key('ne-none')),
                for (final d in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: hrCard(key: Key('ne-${d['id']}'), padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), [
                      Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            m.Text('${d['name'] ?? ''}'.isEmpty ? 'Draft' : '${d['name']}', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink)),
                            m.Text(
                                switch ('${d['status']}') {
                                  'draft' => _t('Draft · saved ${_dmy(d['updated_at'])}', 'Draft · ${_dmy(d['updated_at'])} ला save'),
                                  'pending' => _t('Sent ${_dmy(d['sent_at'])} · ${d['waits'] ?? ''}', '${_dmy(d['sent_at'])} ला पाठवले · ${d['waits'] ?? ''}'),
                                  'rejected' => _t('Rejected: ${d['note'] ?? ''}', 'Reject: ${d['note'] ?? ''}'),
                                  _ => _t('Approved ${_dmy(d['decided_at'])}', '${_dmy(d['decided_at'])} ला approve'),
                                },
                                style: TextStyle(fontSize: 12.5, color: '${d['status']}' == 'rejected' ? const Color(0xFFC22A1B) : sk.muted, height: 1.35)),
                          ]),
                        ),
                        () {
                          final s = _st['${d['status']}'] ?? _st['draft']!;
                          return stateChip(_t(s.$1, s.$2), s.$3);
                        }(),
                      ]),
                      if (d['result'] is Map) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: sk.dark ? const Color(0xFF1E1E21) : const Color(0xFFF4F6FB), borderRadius: BorderRadius.circular(14)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            Text('Employee code', mr: 'Employee code', style: TextStyle(fontSize: 12, color: sk.muted)),
                            m.Text('${(d['result'] as Map)['code'] ?? ''}', key: Key('ne-code-${d['id']}'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
                            if ('${(d['result'] as Map)['signin_email'] ?? ''}'.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text('Sign-in', mr: 'Sign-in', style: TextStyle(fontSize: 12, color: sk.muted)),
                              m.Text('${(d['result'] as Map)['signin_email']}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink)),
                            ],
                            const SizedBox(height: 6),
                            m.Text(
                                switch ('${(d['result'] as Map)['signin'] ?? ''}') {
                                  'made' => (d['result'] as Map)['mailed'] == true ? _t('His sign-in is made and the e-mail sent to him.', 'त्याचा sign-in बनला आणि mail पाठवला.') : _t('His sign-in is made. The e-mail was not sent – tell him yourself.', 'त्याचा sign-in बनला. Mail गेला नाही – त्याला स्वतः सांगा.'),
                                  'has' => _t('He already had a sign-in.', 'त्याच्याकडे आधीच sign-in होता.'),
                                  _ => _t('Sign-in: the HR Admin gives it on the web (HR › Employees › New employees › Give sign-in).', 'Sign-in: HR Admin web वरून देतो (HR › Employees › New employees › Give sign-in).'),
                                },
                                style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
                          ]),
                        ),
                      ],
                      if (d['status'] == 'draft' || d['status'] == 'rejected')
                        Padding(padding: const EdgeInsets.only(top: 10), child: OutlinedButton(key: Key('ne-go-${d['id']}'), onPressed: () => _form(d), child: Text(d['status'] == 'rejected' ? 'Put right and send again' : 'Go on', mr: d['status'] == 'rejected' ? 'दुरुस्त करून पुन्हा पाठवा' : 'पुढे चला'))),
                    ]),
                  ),
              ]),
            ),
    );
  }
}

/* ───────────────────────── THE FORM: 1 PAPERS · 2 DETAILS · 3 WORK · 4 SEND ───────────────────────── */
class NewEmployeeFormScreen extends StatefulWidget {
  const NewEmployeeFormScreen({super.key, required this.ask, required this.setup, this.draft});
  final HrAsk ask;
  final Map setup;
  final Map? draft;
  @override
  State<NewEmployeeFormScreen> createState() => _NewEmployeeFormScreenState();
}

class _NewEmployeeFormScreenState extends State<NewEmployeeFormScreen> {
  int step = 1;
  String id = '', err = '', said = '';
  bool busy = false, selected = false;
  final c = <String, TextEditingController>{for (final k in ['name', 'mobile', 'address', 'email', 'whatsapp', 'salary']) k: TextEditingController()};
  String category = '', gender = '', dob = '', joined = '', designation = '', department = '';
  final docs = <Map<String, dynamic>>[], ai = <String>{}, places = <String>{};
  final rep = <Map>[];

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    if (d == null) return;
    id = '${d['id'] ?? ''}';
    final b = (d['body'] as Map?) ?? const {}, f = (b['form'] as Map?) ?? const {}, w = (b['work'] as Map?) ?? const {};
    for (final k in c.keys) {
      c[k]!.text = '${f[k] ?? ''}';
    }
    category = '${f['category'] ?? ''}';
    gender = '${f['gender'] ?? ''}';
    dob = '${f['dob'] ?? ''}';
    joined = '${f['joined_on'] ?? ''}';
    designation = '${f['designation_id'] ?? ''}';
    department = '${f['department_id'] ?? ''}';
    selected = w['places_mode'] == 'selected';
    places.addAll((w['place_ids'] as List? ?? const []).map((x) => '$x'));
    rep.addAll((d['reporting'] as List? ?? const []).whereType<Map>());
    docs.addAll((b['docs'] as List? ?? const []).whereType<Map>().map((x) => {'kind': x['kind'], 'path': x['path'], 'number': x['number'] ?? '', 'issued_on': x['issued_on'] ?? '', 'expires_on': x['expires_on'] ?? '', 'bytes': x['bytes'] ?? 1}));
  }

  @override
  void dispose() {
    for (final x in c.values) {
      x.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get _form => {
        'name': c['name']!.text.trim(),
        'category': category,
        'gender': gender,
        'dob': dob,
        'mobile': c['mobile']!.text.trim(),
        'email': c['email']!.text.trim(),
        'joined_on': joined,
        'department_id': department,
        'designation_id': designation,
        'whatsapp': c['whatsapp']!.text.trim(),
        'address': c['address']!.text.trim(),
        'salary': c['salary']!.text.trim(),
      };
  Map<String, dynamic> get _body => {
        'id': id,
        'form': _form,
        'work': {'places_mode': selected ? 'selected' : 'all', 'place_ids': places.toList(), 'reporting': [for (final r in rep) r['id']]},
        'docs': docs,
      };

  /// the draft is there (made with the name typed so far) – a paper needs its folder
  Future<void> _ensure() async {
    if (id.isNotEmpty) return;
    final r = await widget.ask({'action': 'neDraft', 'form': _form});
    id = '${(r['draft'] as Map)['id']}';
  }

  Future<bool> _save() async {
    try {
      await _ensure();
      await widget.ask({'action': 'neDraft', ..._body});
      return true;
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
      return false;
    }
  }

  Future<void> _paper(String how) async {
    if (busy) return;
    setState(() {
      busy = true;
      err = '';
      said = '';
    });
    try {
      final got = await pickAttFiles(how, 10);
      if (got.isEmpty) return;
      await _ensure();
      if (!mounted) return;
      final api = SessionScope.read(context).api, useAi = widget.setup['ai'] == true;
      for (final (i, g) in got.indexed) {
        final f = docReady(g.name, g.bytes);
        if (f == null) throw ApiError('"${g.name}" could not be read – a photo or a PDF.');
        if (mounted) setState(() => said = _t('Keeping ${i + 1} of ${got.length}', '${got.length} पैकी ${i + 1} ठेवत आहे'));
        final u = await widget.ask({'action': 'neDocUrl', 'id': id, 'type': f.$2, 'bytes': f.$1.length});
        await api.hrFile('${u['url']}', f.$1, f.$2);
        final doc = <String, dynamic>{'kind': 'other', 'path': u['path'], 'number': '', 'issued_on': '', 'expires_on': '', 'bytes': f.$1.length};
        if (useAi && f.$2 != 'application/pdf') {
          if (mounted) setState(() => said = _t('Lion reads ${i + 1} of ${got.length}', 'Lion ${got.length} पैकी ${i + 1} वाचत आहे'));
          try {
            final r = await widget.ask({'action': 'neDocRead', 'id': id, 'path': u['path'], 'kind': ''}), read = (r['read'] as Map?) ?? const {};
            if ('${r['kind'] ?? ''}'.isNotEmpty) doc['kind'] = r['kind'];
            doc['number'] = '${read['number'] ?? ''}';
            doc['issued_on'] = '${read['issued_on'] ?? ''}';
            doc['expires_on'] = '${read['expires_on'] ?? ''}';
            // AI fills only what is still empty – a suggestion, marked "AI"
            void fill(String k, String v) {
              if (v.isNotEmpty && c[k]!.text.trim().isEmpty) {
                c[k]!.text = v;
                ai.add(k);
              }
            }

            fill('name', '${read['name'] ?? ''}');
            fill('address', '${read['address'] ?? ''}');
            if ('${read['date_of_birth'] ?? ''}'.isNotEmpty && dob.isEmpty) {
              dob = '${read['date_of_birth']}';
              ai.add('dob');
            }
            if ('${read['gender'] ?? ''}'.isNotEmpty && gender.isEmpty) gender = '${read['gender']}';
          } catch (_) {
            // AI could not read it: the paper is kept, the form is filled by hand
          }
        }
        docs.add(doc);
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          said = '';
        });
      }
    }
  }

  /// [rejoin]: "Rejoin him?" answered yes – a relieved employee's id (05-12-2026)
  Future<void> _send([String rejoin = '']) async {
    setState(() {
      busy = true;
      err = '';
    });
    if (!await _save()) {
      if (mounted) setState(() => busy = false);
      return;
    }
    try {
      final r = await widget.ask({'action': 'neSend', 'id': id, if (rejoin.isNotEmpty) 'rejoin': rejoin});
      if (!mounted) return;
      final waits = '${(r['draft'] as Map?)?['waits'] ?? ''}';
      // (21-11-2026, asked: "send to verification kel ki kona kade jatey te samajw") to whom it went, step by step
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dc) => AlertDialog(
          key: const Key('nef-sent'),
          title: const Text('Sent for verification', mr: 'Verification ला पाठवले'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (waits.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: m.Text(_t('Now: $waits', 'आता: $waits'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink))),
            ..._goesTo(),
            const SizedBox(height: 10),
            Text('You see where it stands in "Added by me". If it is rejected, the reason comes there – put it right and send again.', mr: 'तो कुठे आहे ते "मी जोडलेले" मध्ये दिसते. Reject झाला तर कारण तिथे येते – दुरुस्त करून पुन्हा पाठवा.', style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
          ]),
          actions: [TextButton(key: const Key('nef-sent-ok'), onPressed: () => Navigator.of(dc).pop(), child: const Text('OK', mr: 'ठीक'))],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      // (05-12-2026) a relieved employee's mobile / e-mail: "Rejoin him?" – yes: sent again as his rejoining
      final rj = mounted ? await askRejoin(context, e) : null;
      if (rj != null && rj.isNotEmpty && mounted) return _send(rj);
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  Future<void> _date(bool birth) async {
    final now = DateTime.now(), d = await showDatePicker(context: context, initialDate: birth ? DateTime(now.year - 25) : now, firstDate: DateTime(1950), lastDate: now.add(const Duration(days: 90)));
    if (d == null || !mounted) return;
    setState(() {
      final v = '${d.year}-${_two(d.month)}-${_two(d.day)}';
      if (birth) {
        dob = v;
      } else {
        joined = v;
      }
    });
  }

  /// a source of a paper: the picture above its name – the name never breaks, on any phone
  Widget _src(String key, IconData icon, String en, String mr, String kind) => Expanded(
        child: OutlinedButton(
          key: Key(key),
          onPressed: busy ? null : () => _paper(kind),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 66), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 22), const SizedBox(height: 5), FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, softWrap: false))]),
        ),
      );
  Widget _sec(String en, String mr, String subEn, String subMr) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(en, mr: mr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(height: 2),
          Text(subEn, mr: subMr, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
        ]),
      );
  Widget _choice(String key, bool on, String title, String sub, VoidCallback tap) => InkWell(
        key: Key(key),
        onTap: tap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(color: on ? const Color(0xFFE8EEFB) : null, border: Border.all(color: on ? const Color(0xFF1F5FD0) : sk.line, width: on ? 1.6 : 1), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded, size: 20, color: on ? const Color(0xFF1F5FD0) : sk.muted),
            const SizedBox(width: 10),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink)),
              m.Text(sub, style: TextStyle(fontSize: 12, color: sk.muted)),
            ])),
          ]),
        ),
      );

  /// to whom it goes, step by step, and what happens after the last one
  List<Widget> _goesTo() {
    final g = (widget.setup['goes_to'] as List? ?? const []).whereType<Map>().toList();
    Widget row(String n, String title, String sub, Color c) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 13, backgroundColor: c, child: m.Text(n, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white))),
            const SizedBox(width: 10),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink)),
              m.Text(sub, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.3)),
            ])),
          ]),
        );
    return [
      for (final (i, x) in g.indexed) row('${i + 1}', '${x['name']}', x['stage'] == 'verify' ? _t('Verifies the documents and the form', 'Verify करतो – कागद आणि form तपासतो') : _t('Approves', 'Approve करतो'), x['stage'] == 'verify' ? const Color(0xFFD98A00) : const Color(0xFF1B306B)),
      row('${g.length + 1}', _t('Employee is made', 'Employee बनतो'), _t('After the last approval: his employee code, and his sign-in goes to his e-mail.', 'शेवटच्या approval नंतर: त्याचा employee code, आणि sign-in त्याच्या e-mail वर जातो.'), const Color(0xFF14213D)),
    ];
  }

  Widget _txt(String k, String en, String mr, {TextInputType? type, int max = 80}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(key: Key('nef-$k'), controller: c[k], keyboardType: type, maxLength: max, decoration: InputDecoration(labelText: _t(en, mr) + (ai.contains(k) ? '  · Lion' : ''), border: const OutlineInputBorder(), counterText: '')),
      );
  Widget _pick(String key, String en, String mr, String value, List<(String, String)> items, void Function(String) set) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<String>(
          key: Key(key),
          initialValue: items.any((x) => x.$1 == value) ? value : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: _t(en, mr), border: const OutlineInputBorder()),
          items: [for (final x in items) DropdownMenuItem(value: x.$1, child: m.Text(x.$2, maxLines: 1, overflow: TextOverflow.ellipsis))],
          onChanged: (v) => setState(() => set(v ?? '')),
        ),
      );

  List<Widget> _stepBody() {
    final kinds = {for (final k in (widget.setup['kinds'] as List? ?? const []).whereType<Map>()) '${k['key']}': '${k['name']}'};
    switch (step) {
      case 1:
        return [
          Text(widget.setup['ai'] == true ? 'Take photos of the documents. Lion reads them and fills the form. Please check it in the next step.' : 'Attach the documents. (Lion is not switched on for you. Please fill the form manually.)',
              mr: widget.setup['ai'] == true ? 'त्याच्या कागदांचे photo काढा. Lion ते वाचून form भरतो – पुढच्या पायरीवर तपासा.' : 'त्याचे कागद जोडा. (तुमच्यासाठी Lion चालू नाही: form हाताने भरा.)', style: TextStyle(fontSize: 13, color: sk.muted, height: 1.4)),
          const SizedBox(height: 12),
          Text('Documents to attach', mr: 'जोडायचे कागद', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sk.muted)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final k in kinds.entries)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: docs.any((d) => '${d['kind']}' == k.key) ? const Color(0xFFE3E8F5) : sk.blank, borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(docs.any((d) => '${d['kind']}' == k.key) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 15, color: docs.any((d) => '${d['kind']}' == k.key) ? const Color(0xFF14234E) : sk.muted),
                  const SizedBox(width: 5),
                  Flexible(child: m.Text(k.value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.ink))),
                ]),
              ),
          ]),
          const SizedBox(height: 6),
          Text('One clear photo for each document, with the whole page visible. Up to 12. Remaining documents can be added later from the employee page.', mr: 'प्रत्येक कागदाचा एक photo – स्पष्ट, पूर्ण कागद चित्रात. जास्तीत जास्त 12. आत्ता नसलेला कागद नंतर त्याच्या पानावरून जोडता येतो.', style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
          const SizedBox(height: 10),
          if (docs.isEmpty) Text('No document attached yet.', mr: 'अजून कागद जोडलेला नाही.', style: TextStyle(fontSize: 13, color: sk.muted)),
          for (final (i, d) in docs.indexed)
            ListTile(
              key: Key('nef-doc-$i'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.description_outlined),
              title: m.Text(kinds['${d['kind']}'] ?? '${d['kind']}'),
              subtitle: '${d['number'] ?? ''}'.isEmpty ? null : m.Text('${d['number']}'),
              trailing: IconButton(key: Key('nef-doc-x-$i'), icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => docs.removeAt(i))),
            ),
          const SizedBox(height: 8),
          if (said.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: m.Text(said, key: const Key('nef-said'), style: TextStyle(fontSize: 12.5, color: sk.muted))),
          Row(children: [
            _src('nef-camera', Icons.photo_camera_outlined, 'Camera', 'Camera', 'camera'),
            const SizedBox(width: 8),
            _src('nef-gallery', Icons.photo_library_outlined, 'Photos', 'Photos', 'gallery'),
            const SizedBox(width: 8),
            _src('nef-pdf', Icons.picture_as_pdf_outlined, 'PDF', 'PDF', 'pdf'),
          ]),
        ];
      case 2:
        return [
          _txt('name', 'Full name *', 'पूर्ण नाव *'),
          _pick('nef-category', 'Category *', 'Category *', category, HrCats.choice(category), (v) => category = v),
          _pick('nef-gender', 'Gender', 'Gender', gender, const [('male', 'Male'), ('female', 'Female'), ('other', 'Other')], (v) => gender = v),
          ListTile(key: const Key('nef-dob'), contentPadding: EdgeInsets.zero, leading: const Icon(Icons.cake_outlined), title: Text('Date of birth *${ai.contains('dob') ? '  · Lion' : ''}', mr: 'जन्मतारीख *${ai.contains('dob') ? '  · Lion' : ''}'), subtitle: m.Text(dob.isEmpty ? '–' : _dmy(dob)), onTap: () => _date(true)),
          _txt('mobile', 'Mobile number', 'Mobile number', type: TextInputType.phone, max: 10),
          ListTile(key: const Key('nef-joined'), contentPadding: EdgeInsets.zero, leading: const Icon(Icons.event_outlined), title: const Text('Joining date', mr: 'Joining date'), subtitle: m.Text(joined.isEmpty ? '–' : _dmy(joined)), onTap: () => _date(false)),
          _pick('nef-designation', 'Designation', 'Designation', designation, [for (final x in (widget.setup['designations'] as List? ?? const []).whereType<Map>()) ('${x['id']}', '${x['name']}')], (v) => designation = v),
          _pick('nef-department', 'Department', 'Department', department, [for (final x in (widget.setup['departments'] as List? ?? const []).whereType<Map>()) ('${x['id']}', '${x['name']}')], (v) => department = v),
          _txt('address', 'Address', 'पत्ता', max: 300),
          _txt('salary', 'Monthly salary (₹) – proposed', 'महिन्याचा पगार (₹) – प्रस्ताव', type: TextInputType.number, max: 9),
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('This is only a proposal. After the employee is approved, it goes to HO HR or Super Admin for approval. Leave it empty if not decided.', mr: 'फक्त प्रस्ताव: तो approve झाल्यावर पगार HO HR / Super Admin च्या approval ला जातो. ठरला नसेल तर रिकामा ठेवा.', style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35))),
          if (ai.isNotEmpty) Text('Fields marked Lion are read from the documents. Please check them with the original.', mr: 'Lion लिहिलेली माहिती कागदावरून वाचलेली आहे – फक्त सूचना: कागद बघून तपासा.', style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
        ];
      case 3:
        final all = (widget.setup['places'] as List? ?? const []).whereType<Map>().toList();
        return [
          Row(children: [
            Icon(Icons.apartment_rounded, size: 20, color: sk.ink),
            const SizedBox(width: 8),
            Expanded(child: m.Text('${widget.setup['site_name'] ?? siteShow(widget.setup['site'])}', key: const Key('nef-site'), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: sk.ink))),
          ]),
          Padding(padding: const EdgeInsets.only(top: 2, left: 28), child: Text('He joins this site. For another site, open that site first.', mr: 'तो या site वर येतो. दुसऱ्या site साठी आधी ती site उघडा.', style: TextStyle(fontSize: 12.5, color: sk.muted))),
          const SizedBox(height: 14),
          _sec('Where can the employee punch?', 'तो कुठे punch करू शकतो?', 'IN and OUT count only at a work location.', 'IN / OUT फक्त work place च्या आत धरला जातो.'),
          _choice('nef-all', !selected, _t('All places of the site', 'Site ची सगळी ठिकाणं'), _t('${all.length} now – and every place added later', 'आत्ता ${all.length} – आणि नंतर जोडलेली प्रत्येक'), () => setState(() => selected = false)),
          const SizedBox(height: 8),
          _choice('nef-sel', selected, _t('Selected places only', 'फक्त निवडलेली ठिकाणं'), _t(selected ? '${places.length} ticked' : 'Tick the places below', selected ? '${places.length} निवडली' : 'खाली ठिकाणं निवडा'), () => setState(() => selected = true)),
          if (selected && all.isEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('No work location is added for this site yet.', mr: 'या site वर अजून work place बनवलेली नाही.', style: TextStyle(fontSize: 12.5, color: sk.muted))),
          if (selected)
            for (final x in all)
              CheckboxListTile(key: Key('nef-place-${x['id']}'), dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: places.contains('${x['id']}'), title: m.Text('${x['name']}'), onChanged: (v) => setState(() => v == true ? places.add('${x['id']}') : places.remove('${x['id']}'))),
          const SizedBox(height: 16),
          _sec('Reporting managers', 'Reporting managers', 'The first one is the main reporting manager. You can add up to 5, or none for now.', 'पहिला त्याचा मुख्य reporting manager. जास्तीत जास्त 5 – किंवा आत्ता कोणी नाही.'),
          for (final (i, r) in rep.indexed)
            Container(
              key: Key('nef-rep-$i'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
              decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                CircleAvatar(radius: 13, backgroundColor: const Color(0xFF14213D), child: m.Text('${i + 1}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white))),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  m.Text('${r['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: sk.ink)),
                  m.Text(i == 0 ? _t('Main · ${r['code'] ?? ''}', 'मुख्य · ${r['code'] ?? ''}') : '${r['code'] ?? ''}', style: TextStyle(fontSize: 12, color: sk.muted)),
                ])),
                IconButton(key: Key('nef-rep-x-$i'), icon: const Icon(Icons.close_rounded, size: 20), onPressed: () => setState(() => rep.removeAt(i))),
              ]),
            ),
          if (rep.length < 5)
            SizedBox(width: double.infinity, child: OutlinedButton.icon(key: const Key('nef-rep-add'), onPressed: _addRep, icon: const Icon(Icons.person_add_alt_1_outlined, size: 18), label: Text(rep.isEmpty ? 'Add reporting manager' : 'Add another', mr: rep.isEmpty ? 'Reporting person जोडा' : 'आणखी एक जोडा'))),
        ];
      default:
        return [
          _txt('email', 'E-mail (his sign-in)', 'E-mail (त्याचा sign-in)', type: TextInputType.emailAddress, max: 120),
          _txt('whatsapp', 'WhatsApp number', 'WhatsApp number', type: TextInputType.phone, max: 10),
          _sec('When you press Send, it goes to', 'Send दाबल्यावर हा कोणाकडे जाईल', 'One after the other, in this order. Each one gets it only when the one before has passed it.', 'एकामागून एक, याच क्रमाने. आधीच्याने पुढे पाठवल्यावरच पुढच्याला मिळतो.'),
          ..._goesTo(),
        ];
    }
  }

  Future<void> _addRep() async {
    final found = <Map>[];
    Timer? wait;
    final p = await showSheet<Map>(
      context: context,
      isScrollControlled: true,
      builder: (b) => StatefulBuilder(
        builder: (b, set) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 14 + MediaQuery.viewInsetsOf(b).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                key: const Key('nef-rep-q'),
                autofocus: true,
                decoration: InputDecoration(hintText: _t('Search employee (any site)', 'व्यक्ती शोधा (कोणतीही site)'), prefixIcon: const Icon(Icons.search_rounded), border: const OutlineInputBorder()),
                onChanged: (v) {
                  wait?.cancel();
                  wait = Timer(const Duration(milliseconds: 300), () async {
                    if (v.trim().length < 2) return;
                    try {
                      final r = await widget.ask({'action': 'apprPick', 'q': v.trim(), 'any': 1});
                      set(() {
                        found
                          ..clear()
                          ..addAll((r['people'] as List? ?? const []).whereType<Map>().take(12));
                      });
                    } catch (_) {}
                  });
                },
              ),
              Flexible(child: ListView(shrinkWrap: true, children: [for (final x in found) ListTile(key: Key('nef-rep-${x['id']}'), dense: true, title: m.Text('${x['name']}'), subtitle: m.Text('${x['code']} · ${siteShow(x['site'])}'), onTap: () => Navigator.pop(b, x))])),
            ]),
          ),
        ),
      ),
    );
    if (p != null && mounted && !rep.any((y) => y['id'] == p['id'])) setState(() => rep.add(p));
  }

  @override
  Widget build(BuildContext context) {
    const names = [('Documents', 'कागद'), ('Details', 'माहिती'), ('Work', 'काम'), ('Send', 'पाठवा')];
    return Scaffold(
      appBar: hrHead(context, sky: kMeSky, title: 'Add employee', mr: 'Employee जोडा', height: 64),
      body: ListView(key: const Key('nef-page'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        Row(children: [
          for (final (i, n) in names.indexed)
            Expanded(
              child: GestureDetector(
                key: Key('nef-step-${i + 1}'),
                onTap: () => setState(() => step = i + 1),
                child: Container(
                  margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: step == i + 1 ? const Color(0xFF0F1F3D) : i + 1 < step ? const Color(0xFFE3E8F4) : (sk.dark ? const Color(0xFF1E1E21) : const Color(0xFFE6E9F2)), borderRadius: BorderRadius.circular(10)),
                  child: m.Text('${i + 1} ${_t(n.$1, n.$2)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: step == i + 1 ? Colors.white : i + 1 < step ? const Color(0xFF13234D) : sk.muted)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        _tapCard(key: Key('nef-step$step'), _stepBody()),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoLine(err, bad: true, help: false, key: const Key('nef-err'))),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              key: const Key('nef-save'),
              onPressed: busy
                  ? null
                  : () async {
                      setState(() => err = '');
                      if (await _save() && context.mounted) toast(context, _t('Draft saved.', 'Draft save झाला.'));
                    },
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: const Text('Save draft', mr: 'Draft save करा'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: const Key('nef-next'),
              onPressed: busy ? null : (step < 4 ? () => setState(() => step++) : _send),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(step < 4 ? 'Next' : 'Send for verification', mr: step < 4 ? 'पुढे' : 'Verification ला पाठवा'),
            ),
          ),
        ]),
      ]),
    );
  }
}
