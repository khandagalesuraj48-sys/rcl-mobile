/* (3.223.0, his brief "AUTOMATIC APP LINK PERMISSION DETECTION", 15-12-2026) THE "ENABLE APP LINKS" BOX – asked by NoteLayer when the app
 * opens (signed in) and every time it comes back to the front (core/app_links.dart reads Android):
 *   · shown ONLY when Android says the ERP's links do not open in the app; already on, or not readable: never
 *   · "Enable Now" opens Android's "Open by default" page of this app (Android 12+; before: the app's page; a phone without either:
 *     Android's settings) – the box stays; back from the settings Android is read again: on → the box closes by itself and a short
 *     "App Links are on" line is shown; still off → the box says so
 *   · "Not Now" (or Back / a touch outside) – his choice: not asked again for a day (kAppLinkQuiet); switched off again later: asked
 *     at a coming back after that day
 *   · one box at a time: never a second over it; never over another box or sheet (it waits for it – up to a minute, then the next
 *     coming back); one reading at a time; nothing opens Android's settings by itself – only his press
 *   · never stops the ERP: everything behind it works as before.
 * Not in Elephant (HR's own app – its package is not on the site's assetlinks.json). */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../core/api.dart' show Keep;
import '../core/app_kind.dart';
import '../core/app_links.dart';
import '../core/ds.dart';
import '../ui/goo_toast.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart' show popDialog;
import '../ui/t.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// What Android said last. EVERY reading is told to the open box – also one equal to the last (still off after the settings).
class AppLinkNow extends ChangeNotifier {
  AppLinkState value = AppLinkState.unknown;
  void seen(AppLinkState st) {
    value = st;
    notifyListeners();
  }
}

class AppLinkPrompt {
  AppLinkPrompt._();
  static final AppLinkPrompt i = AppLinkPrompt._();

  /// What Android said last – an open box listens to it.
  final AppLinkNow now = AppLinkNow();

  /// true while the box is on the screen
  bool showing = false;
  bool _checking = false;
  Timer? _wait;
  int _tries = 0;
  DateTime Function() clock = DateTime.now;

  /// The waiting for another box stops (NoteLayer goes).
  void stop() {
    _wait?.cancel();
    _wait = null;
  }

  /// (tests) as at the app's start
  void reset() {
    stop();
    showing = false;
    _checking = false;
    _tries = 0;
    clock = DateTime.now;
    now.value = AppLinkState.unknown;
  }

  /// Reads Android now and shows the box when it should. True: the box is on the screen (shown now, or already open).
  /// [fresh]: an opening / a coming back – the waiting for another box starts again.
  Future<bool> check(GlobalKey<NavigatorState> nav, Keep keep, {bool fresh = false}) async {
    if (isElephant) return false;
    if (fresh) _tries = 0;
    if (_checking) return showing;
    _checking = true;
    try {
      final st = await AppLinkKit.kit.state();
      now.seen(st); // an open box: on → it closes itself; still off → it says so
      if (showing) return true;
      final laterAt = int.tryParse(await keep.read(kAppLinkLater) ?? '') ?? 0;
      if (!appLinkAsk(st, laterAt: laterAt, now: clock())) return false;
      final c = nav.currentState;
      if (c == null || !c.mounted) return false;
      if (_popupOnTop(c)) {
        _waitFor(nav, keep); // another box / sheet first – never one over the other
        return false;
      }
      showing = true;
      unawaited(_show(nav, keep));
      return true;
    } finally {
      _checking = false;
    }
  }

  static bool _popupOnTop(NavigatorState c) {
    Route<dynamic>? top;
    c.popUntil((r) {
      top = r;
      return true; // (nothing is closed – only the top route is read)
    });
    return top is PopupRoute;
  }

  void _waitFor(GlobalKey<NavigatorState> nav, Keep keep) {
    if (_wait != null || _tries >= 20) return; // up to a minute; then at the next coming back
    _tries++;
    _wait = Timer(const Duration(seconds: 3), () {
      _wait = null;
      unawaited(check(nav, keep));
    });
  }

  Future<void> _show(GlobalKey<NavigatorState> nav, Keep keep) async {
    try {
      final ctx = nav.currentContext;
      if (ctx == null || !ctx.mounted) return;
      await popDialog<String>(context: ctx, builder: (_) => AppLinkBox(now: now));
    } finally {
      showing = false;
    }
    if (now.value.enabled == true) {
      final c = nav.currentContext;
      if (c != null && c.mounted) {
        gooToast(c, _t('App Links are on – ERP links and QR codes open in Sketchline Lion.', 'App Links चालू झाले – ERP च्या links आणि QR codes आता Sketchline Lion मध्ये उघडतील.'),
            color: const Color(0xFF1E5A40));
      }
      return;
    }
    // "Not Now", Back or a touch outside: his choice – not asked again for a day
    await keep.write(kAppLinkLater, '${clock().millisecondsSinceEpoch}');
  }
}

/// The box. It follows the phone's light / dark mode (the app's own looks – Pearl, Graphite) and fits from a folded phone to a tablet.
class AppLinkBox extends StatefulWidget {
  const AppLinkBox({super.key, required this.now});
  final AppLinkNow now;
  @override
  State<AppLinkBox> createState() => _AppLinkBoxState();
}

class _AppLinkBoxState extends State<AppLinkBox> {
  bool _sent = false, _back = false, _done = false, _closed = false;
  String _page = '';

  @override
  void initState() {
    super.initState();
    widget.now.addListener(_seen);
  }

  @override
  void dispose() {
    widget.now.removeListener(_seen);
    super.dispose();
  }

  void _seen() {
    if (!mounted || _closed) return;
    setState(() {
      if (widget.now.value.enabled == true) {
        _done = true;
      } else if (_sent) {
        _back = true; // read again after the settings – still off
      }
    });
  }

  Future<void> _enable() async {
    final p = await AppLinkKit.kit.open();
    if (!mounted) return;
    setState(() {
      _sent = true;
      _back = false;
      _page = p;
    });
  }

  void _close(String why) {
    if (_closed) return;
    _closed = true;
    Navigator.of(context).pop(why);
  }

  String get _hostOff {
    final h = widget.now.value.hosts.entries.where((e) => e.value == 'none').map((e) => e.key);
    return h.isEmpty ? 'oneclicksolution-erp.vercel.app' : h.first;
  }

  @override
  Widget build(BuildContext context) {
    // on → closes itself, but only when it is on top (a screen opened over it meanwhile is never the one closed)
    if (_done && !_closed && (ModalRoute.of(context)?.isCurrent ?? true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close('enabled');
      });
    }
    final s = MediaQuery.platformBrightnessOf(context) == Brightness.dark ? Sk.gold : Sk.pearl;
    final w = MediaQuery.sizeOf(context).width;
    final st = widget.now.value;
    final (hEn, hMr) = switch (st.missing) {
      'allow' => ('In Settings, turn on "Open supported links".', 'Settings मध्ये "Open supported links" चालू करा.'),
      'add' => ('In Settings, tap "Add link" and tick $_hostOff.', 'Settings मध्ये "Add link" दाबा आणि $_hostOff निवडा.'),
      _ => ('In Settings, open "Open by default" and choose "Open in this app".', 'Settings मध्ये "Open by default" उघडा आणि "Open in this app" निवडा.'),
    };
    final (tint, tile) = s.tint(const Color(0xFFB07C19), const Color(0xFFFBF1DB));
    return Dialog(
      key: const Key('al-box'),
      backgroundColor: s.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: DS.page(w) + DS.s2, vertical: DS.s6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: s.cardLine == null ? BorderSide.none : BorderSide(color: s.cardLine!)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DS.s6, DS.s6, DS.s6, DS.s3),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: tile, shape: BoxShape.circle),
                child: Stack(alignment: Alignment.center, children: [
                  Icon(Icons.qr_code_2_rounded, size: 32, color: tint),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(color: s.card, shape: BoxShape.circle),
                      child: Icon(Icons.link_rounded, size: 15, color: tint),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: DS.s4),
            Text('Enable App Links', key: const Key('al-title'), mr: 'App Links चालू करा', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: s.ink)),
            const SizedBox(height: DS.s2),
            Text('Enable supported links to open ERP links and QR codes directly in Sketchline Lion.',
                key: const Key('al-msg'),
                mr: 'ERP च्या links आणि QR codes थेट Sketchline Lion मध्ये उघडण्यासाठी supported links चालू करा.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: DS.fs, height: 1.45, color: s.muted)),
            const SizedBox(height: DS.s3),
            Text(hEn, key: const Key('al-hint'), mr: hMr, textAlign: TextAlign.center, style: TextStyle(fontSize: DS.fsSm, height: 1.4, color: s.faint)),
            if (_sent && (_page == 'settings' || _page.isEmpty)) ...[
              const SizedBox(height: DS.s2),
              Text(_page.isEmpty ? 'Open Android Settings → Apps → Sketchline Lion → Open by default.' : 'Go to Apps → Sketchline Lion → Open by default.',
                  key: const Key('al-path'),
                  mr: _page.isEmpty ? 'Android Settings → Apps → Sketchline Lion → Open by default उघडा.' : 'Apps → Sketchline Lion → Open by default वर जा.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: DS.fsSm, height: 1.4, color: s.muted)),
            ],
            if (_back && !_done) ...[
              const SizedBox(height: DS.s3),
              Container(
                key: const Key('al-still'),
                padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2),
                decoration: BoxDecoration(color: s.dark ? const Color(0x33E0A14A) : const Color(0xFFFDF1DC), borderRadius: BorderRadius.circular(DS.rCtl)),
                child: Text('Still off on this phone – try again, or choose Not Now.',
                    mr: 'या phone वर अजून बंद आहे – पुन्हा प्रयत्न करा, किंवा "आत्ता नाही" निवडा.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: DS.fsSm, height: 1.4, fontWeight: FontWeight.w600, color: s.dark ? const Color(0xFFF0C27A) : const Color(0xFF8A5A0B))),
              ),
            ],
            const SizedBox(height: DS.s5),
            Semantics(
              button: true,
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(gradient: s.fill, borderRadius: BorderRadius.circular(14)),
                  child: InkWell(
                    key: const Key('al-enable'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: _done ? null : _enable,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: DS.ctlTouch + 4),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s2),
                          child: Text('Enable Now', mr: 'आत्ता चालू करा', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Sk.goldInk)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: DS.s1),
            TextButton(
              key: const Key('al-later'),
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(DS.ctlTouch), foregroundColor: s.muted),
              onPressed: () => _close('later'),
              child: Text('Not Now', mr: 'आत्ता नाही', style: const TextStyle(fontSize: DS.fs, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}
