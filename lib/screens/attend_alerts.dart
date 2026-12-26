/* (3.256.0 – his order of 26-12-2026: "Automatic Permission Checking, Fix Now, Test Alert"; his approved picture 4 "Attendance alerts") THE PAGE OF THE ATTENDANCE REMINDER on this phone: what it needs, each
 * read from Android now – OK, or "Fix now" to Android's own page of THAT setting (the app switches nothing by itself); back from it everything is read again. "Send a test alert": the real reminder,
 * marked TEST, after 5 seconds – time to lock the phone. The maker's Autostart cannot be read by an app: said so. Shown in the menu (and asked by itself, note_layer.dart) only where HR switched the reminder ON. */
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
    setState(() => h = x);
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
