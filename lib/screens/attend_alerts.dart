/* (3.256.0 – his order of 26-12-2026: "Automatic Permission Checking, Fix Now, Test Alert"; his approved picture 4 "Attendance alerts") THE PAGE OF THE ATTENDANCE REMINDER on this phone: what it needs, each
 * read from Android now – OK, or "Fix now" to Android's own page of THAT setting (the app switches nothing by itself); back from it everything is read again. "Send a test alert": the real reminder,
 * marked TEST, after 5 seconds – time to lock the phone. The maker's Autostart cannot be read by an app: said so. Shown in the menu (and asked by itself, note_layer.dart) only where HR switched the reminder ON.
 * (3.257.0) On top ONE step at a time – the popup's two settings first: why, what to press there, "Open this setting"; back with it ON, the next one stands there by itself. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../core/attend_remind.dart';
import '../core/ds.dart';
import '../core/lang.dart';
import '../core/note_kit.dart' show NoteKit, makerStart;
import '../core/notes.dart';
import '../core/remind_kit.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';

class AttendAlertsScreen extends StatefulWidget {
  const AttendAlertsScreen({super.key});
  @override
  State<AttendAlertsScreen> createState() => _AttendAlertsScreenState();
}

class _AttendAlertsScreenState extends State<AttendAlertsScreen> with WidgetsBindingObserver {
  RemindHealth? h;
  bool sent = false;
  int _all = 0; // (3.257.0) how many were off when he came here – "Step 1 of 3"
  String _told = '';
  Timer? _t;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _read();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _t?.cancel();
    super.dispose();
  }

  // back from Android's own page: read again
  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) _read();
  }

  Future<void> _read() async {
    final x = await RemindKit.kit.health();
    if (!mounted) return;
    setState(() {
      h = x;
      if (x.steps.length > _all) _all = x.steps.length;
    });
    // HR's page "Attendance alerts" shows the same – told only when something is different
    final now = x.forServer.toString();
    if (_told.isNotEmpty && _told != now) unawaited(Notes.i.check());
    _told = now;
  }

  Future<void> _fix(String key) async {
    if (!await RemindKit.kit.open(key)) await NoteKit.kit.open('app');
  }

  Future<void> _test() async {
    setState(() => sent = true);
    _t = Timer(const Duration(seconds: 12), () {
      if (mounted) setState(() => sent = false);
    });
    await RemindKit.kit.test({'kind': 'in', 'title': Lang.i.pair('Mark your IN', 'IN लावा'), 'sub': Lang.i.pair('This is only a test.', 'ही फक्त test आहे.'), 'short': 'TEST', ...alertWords()}, wait: const Duration(seconds: 5));
  }

  @override
  Widget build(BuildContext context) {
    final x = h, off = x?.off ?? const <RemindNeed>[], w = MediaQuery.sizeOf(context).width, pad = DS.page(w);
    final bad = sk.dark ? const Color(0xFFFFD98A) : const Color(0xFF7A4B00), badBack = sk.dark ? const Color(0xFF3A2C10) : const Color(0xFFFFF1D6);
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Attendance alerts', mr: 'हजेरीची आठवण', height: 64),
      body: x == null
          ? const SkeletonList(tiles: 0, rows: 5)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(key: const Key('aa-page'), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
                  if (x.steps.isNotEmpty)
                    RemindStep(need: x.steps.first, step: _all - x.steps.length + 1, of: _all, onOpen: () => _fix(x.steps.first.key))
                  else
                    Container(
                      key: const Key('aa-state'),
                      padding: EdgeInsets.all(DS.card(w)),
                      decoration: BoxDecoration(color: off.isEmpty ? (sk.dark ? const Color(0xFF12301C) : const Color(0xFFE3F6EA)) : badBack, borderRadius: BorderRadius.circular(DS.rCard)),
                      child: Text(
                          off.isEmpty
                              ? 'Everything is on. The reminder comes with sound, also when the phone is locked.'
                              : off.length == 1
                                  ? '1 setting is off. The reminder may not come as it should.'
                                  : '${off.length} settings are off. The reminder may not come as it should.',
                          mr: off.isEmpty ? 'सर्व चालू आहे. Phone lock असतानाही आठवण आवाजासह येईल.' : '${off.length} settings बंद आहेत. आठवण नीट येणार नाही.',
                          style: TextStyle(fontSize: 15, height: 1.35, fontWeight: FontWeight.w600, color: off.isEmpty ? (sk.dark ? const Color(0xFF8FE3AC) : const Color(0xFF146C2E)) : bad)),
                    ),
                  SizedBox(height: DS.gap(w)),
                  Container(
                    decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: sk.line)),
                    child: Column(children: [
                      for (final (i, n) in x.needs.where((n) => n.ok != null).indexed) ...[
                        if (i > 0) Divider(height: 1, color: sk.line),
                        _need(n, w),
                      ],
                    ]),
                  ),
                  if (makerStart(x.maker)) ...[
                    SizedBox(height: DS.gap(w)),
                    Container(
                      key: const Key('aa-maker'),
                      padding: EdgeInsets.all(DS.card(w)),
                      decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(DS.rCard), border: Border.all(color: sk.line)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('On this phone also switch on Autostart for Sketchline Lion. The phone does not let the app check this.', mr: 'या phone वर Sketchline Lion साठी Autostart पण चालू करा. हे चालू आहे का ते phone app ला सांगत नाही.',
                            style: TextStyle(fontSize: 14, height: 1.4, color: sk.muted)),
                        const SizedBox(height: DS.s2),
                        OutlinedButton(
                            key: const Key('aa-autostart'),
                            style: OutlinedButton.styleFrom(minimumSize: const Size(44, DS.ctlTouch), foregroundColor: sk.ink, side: BorderSide(color: sk.line)),
                            onPressed: () => NoteKit.kit.open('autostart'),
                            child: Text('Open Autostart', mr: 'Autostart उघडा')),
                      ]),
                    ),
                  ],
                  const SizedBox(height: DS.s5),
                  FilledButton(
                    key: const Key('aa-test'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54), backgroundColor: const Color(0xFFE3B64B), foregroundColor: const Color(0xFF1B1608), disabledBackgroundColor: const Color(0xFFEBD9A8), disabledForegroundColor: const Color(0xFF5C4A18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DS.rCard))),
                    onPressed: sent || x.raw.isEmpty ? null : _test,
                    child: Text(sent ? 'It comes in 5 seconds – lock the phone now' : 'Send a test alert', mr: sent ? '5 सेकंदांत येईल – आता phone lock करा' : 'Test करून बघा', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: DS.s2),
                  Text('A test marks no attendance.', mr: 'Test ने हजेरी लागत नाही.', textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsSm, color: sk.muted)),
                ]),
              ),
            ),
    );
  }

  Widget _need(RemindNeed n, double w) => Padding(
        key: Key('aa-${n.key}'),
        padding: EdgeInsets.symmetric(horizontal: DS.card(w), vertical: DS.s3),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.en, mr: n.mr, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink)),
              const SizedBox(height: 2),
              Text(n.ok! ? n.goodEn : n.badEn, mr: n.ok! ? n.goodMr : n.badMr, style: TextStyle(fontSize: DS.fsSm, height: 1.3, color: sk.muted)),
            ]),
          ),
          const SizedBox(width: DS.s3),
          if (n.ok!)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: 6),
              decoration: BoxDecoration(color: sk.dark ? const Color(0xFF12301C) : const Color(0xFFDDF3E4), borderRadius: BorderRadius.circular(16)),
              child: Text('OK', style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: sk.dark ? const Color(0xFF8FE3AC) : const Color(0xFF146C2E))),
            )
          else
            FilledButton(
              key: Key('aa-fix-${n.key}'),
              style: FilledButton.styleFrom(minimumSize: const Size(64, DS.ctlTouch), backgroundColor: sk.dark ? const Color(0xFFDCC48E) : const Color(0xFF10203F), foregroundColor: sk.dark ? const Color(0xFF1B1608) : Colors.white, shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: DS.s4)),
              onPressed: () => _fix(n.key),
              child: Text('Fix now', mr: 'ठीक करा', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
        ]),
      );
}

/* (3.257.0) ONE STEP AT A TIME: what is off now, why it is needed, what to press on Android's page; back from it, switched on, the next one stands here by itself. On the page "Attendance alerts" and in the
 * box at the app's opening ([RemindGuide]). */
class RemindStep extends StatelessWidget {
  const RemindStep({super.key, required this.need, required this.step, required this.of, required this.onOpen});
  final RemindNeed need;
  final int step, of;
  final VoidCallback onOpen;
  static const _why = {
    'notifications': ('Without it no reminder can come at all.', 'हे बंद असेल तर आठवण येतच नाही.'),
    'sound': ('So the reminder is heard.', 'आठवणीचा आवाज येण्यासाठी.'),
    'over': ('So the reminder opens as a popup while you use the phone.', 'Phone वापरत असताना आठवण popup म्हणून उघडण्यासाठी.'),
    'full': ('So the reminder fills the screen when the phone is locked.', 'Phone lock असताना आठवण पूर्ण screen वर येण्यासाठी.'),
    'exact': ('So the reminder comes at its minute.', 'आठवण ठरलेल्या मिनिटाला येण्यासाठी.'),
    'battery': ('So the phone does not stop the reminder.', 'Phone ने आठवण थांबवू नये म्हणून.'),
  };
  static const _how = {
    'over': ('Find "Sketchline Lion" in the list, switch it ON, then come back.', 'यादीत "Sketchline Lion" शोधा, ON करा, मग मागे या.'),
    'battery': ('Open "Battery" there, choose "Unrestricted", then come back.', 'तिथे "Battery" उघडा, "Unrestricted" निवडा, मग मागे या.'),
  };

  @override
  Widget build(BuildContext context) {
    final n = need, why = _why[n.key] ?? ('', ''), how = _how[n.key] ?? const ('Switch it ON, then come back.', 'ते ON करा, मग मागे या.');
    final ink = sk.dark ? const Color(0xFFFFD98A) : const Color(0xFF7A4B00), text = sk.dark ? const Color(0xFFF3E6C8) : const Color(0xFF4A3300);
    return Container(
      key: const Key('aa-next'),
      padding: EdgeInsets.all(DS.card(MediaQuery.sizeOf(context).width)),
      decoration: BoxDecoration(color: sk.dark ? const Color(0xFF3A2C10) : const Color(0xFFFFF1D6), borderRadius: BorderRadius.circular(DS.rCard)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('Step $step of $of', mr: 'पायरी $step / $of', style: TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w700, color: ink)),
        const SizedBox(height: DS.s1),
        Text(n.en, mr: n.mr, style: TextStyle(fontSize: 18, height: 1.25, fontWeight: FontWeight.w700, color: text)),
        const SizedBox(height: DS.s1),
        Text('${why.$1} ${how.$1}', mr: '${why.$2} ${how.$2}', style: TextStyle(fontSize: 14.5, height: 1.4, color: text)),
        const SizedBox(height: DS.s3),
        FilledButton(
          key: const Key('aa-next-go'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: sk.dark ? const Color(0xFFDCC48E) : const Color(0xFF10203F), foregroundColor: sk.dark ? const Color(0xFF1B1608) : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DS.rCard))),
          onPressed: onOpen,
          child: Text('Open this setting', mr: 'ही setting उघडा', textAlign: TextAlign.center, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

/* (3.257.0 – his words of 26-12-2026 after his own test: "app chalu zale zale je permission nahit te lagech allow sathi yawet re mhanje ha problem solve hoil") THE BOX AT THE APP'S OPENING: what the
 * reminder needs and is off, one step after another, until all of it is on – then it says so and goes. "Later" closes it (IN / OUT never waits for it); it comes again at the next opening while something is off.
 * true: all is on. */
class RemindGuide extends StatefulWidget {
  const RemindGuide({super.key, required this.first, this.never = false});
  final RemindHealth first;

  /// asked many times already (a phone that cannot): "Don't remind me" is offered
  final bool never;
  @override
  State<RemindGuide> createState() => _RemindGuideState();
}

class _RemindGuideState extends State<RemindGuide> with WidgetsBindingObserver {
  late RemindHealth h = widget.first;
  late int _all = widget.first.steps.length;
  Timer? _gone;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gone?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) _read();
  }

  Future<void> _read() async {
    final x = await RemindKit.kit.health();
    if (!mounted || x.raw.isEmpty) return;
    setState(() {
      h = x;
      if (x.steps.length > _all) _all = x.steps.length;
    });
    if (x.steps.isEmpty) {
      unawaited(Notes.i.check()); // HR's page shows it at once
      _gone ??= Timer(const Duration(milliseconds: 1600), () {
        if (mounted) Navigator.of(context).pop('done');
      });
    }
  }

  Future<void> _open(String key) async {
    if (!await RemindKit.kit.open(key)) await NoteKit.kit.open('app');
  }

  @override
  Widget build(BuildContext context) {
    final left = h.steps, done = left.isEmpty;
    return Dialog(
      key: const Key('remind-off'),
      backgroundColor: sk.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DS.rCard + 6)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DS.s4, DS.s5, DS.s4, DS.s3),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Icon(done ? Icons.check_circle_rounded : Icons.notifications_active_outlined, size: 34, color: done ? const Color(0xFF1F7A4D) : (sk.dark ? const Color(0xFFDCC48E) : const Color(0xFF8A6A12))),
            const SizedBox(height: DS.s2),
            Text(done ? 'All set' : 'Allow the attendance reminder', key: const Key('remind-title'), mr: done ? 'सर्व चालू झाले' : 'हजेरीच्या आठवणीला परवानगी द्या', textAlign: TextAlign.center, style: TextStyle(fontSize: 19, height: 1.25, fontWeight: FontWeight.w700, color: sk.ink)),
            const SizedBox(height: DS.s1),
            Text(done ? 'The reminder now opens on the screen with sound.' : 'Without this the IN / OUT reminder does not open on the screen. It is done once.',
                mr: done ? 'आता आठवण screen वर आवाजासह उघडेल.' : 'याशिवाय IN / OUT ची आठवण screen वर उघडत नाही. एकदाच करायचे आहे.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.4, color: sk.muted)),
            if (!done) ...[
              const SizedBox(height: DS.s4),
              RemindStep(need: left.first, step: _all - left.length + 1, of: _all, onOpen: () => _open(left.first.key)),
              const SizedBox(height: DS.s2),
              TextButton(
                  key: const Key('remind-later'),
                  style: TextButton.styleFrom(minimumSize: const Size.fromHeight(DS.ctlTouch), foregroundColor: sk.muted),
                  onPressed: () => Navigator.of(context).pop('later'),
                  child: Text('Later', mr: 'नंतर', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
              if (widget.never)
                TextButton(
                    key: const Key('remind-never'),
                    style: TextButton.styleFrom(minimumSize: const Size.fromHeight(DS.ctlTouch), foregroundColor: sk.muted),
                    onPressed: () => Navigator.of(context).pop('never'),
                    child: Text("Don't remind me", mr: 'पुन्हा सांगू नका', style: const TextStyle(fontSize: 14))),
            ] else
              const SizedBox(height: DS.s4),
          ]),
        ),
      ),
    );
  }
}
