/* (3.196.0, his brief "SKETCHLINE LION – FINAL PRODUCTION UPGRADE" §3, §4, §12–§16) OVER EVERY SCREEN, ONCE HE IS SIGNED IN:
 *   · this phone is registered with the Portal's one notification engine (core/notes.dart) – at a sign-in, a new Firebase address,
 *     or 6 hours later; the live channel runs only while the app is in front
 *   · the first-time set-up of notifications (screens/notes_screens.dart NoteSetupScreen) – once; from Me again any time
 *   · when the app comes back: notifications switched OFF on the phone since → one quiet box with "Open settings" – at most once a day,
 *     never again after "Don't remind me" (his choice is kept); back from the settings it is read again
 *   · the version rule of the Portal (its app_config): an update REQUIRED only when Google Play really has it for this phone –
 *     Google's own immediate flow, the "Update required" screen until it is in; Google Play without it yet: never locked, said once;
 *     a maintenance message once; the move to Google Play (a phone NOT from Google Play, only while he switched it on) – Open Google Play
 *     Store / Remind me later, at most every N hours
 * Nothing of this shows while the Portal has no step 24 (Notes.there).
 * (3.223.0) and the App Links check (screens/app_link_prompt.dart) – at the opening and every coming back; one box at a time: the
 * notification set-up / reminder first, the "Enable App Links" box only when that did not show (it does not need step 24). */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../core/module_here.dart';
import '../core/alerts.dart';
import '../core/attend_remind.dart' show AttendRemind;
import '../core/attend_send.dart' show AttendSender;
import '../core/iphone.dart';
import '../core/live_chan.dart';
import '../core/meet.dart' show LionMeet;
import '../core/note_kit.dart';
import '../core/notes.dart';
import '../core/play_update.dart';
import '../core/pop_hold.dart';
import '../core/remind_kit.dart' show RemindKit;
import '../core/session.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import 'app_link_prompt.dart';
import 'attend_alerts.dart' show RemindGuide;
import 'attendance.dart' show hrSite, kHrHome;
import 'hr_shell.dart' show hrAsk;
import 'notes_screens.dart';
import 'pop_cards.dart' show PopCards;

String _t(String en, String mr) => Lang.i.pair(en, mr);
const _kRemindTimes = 'remind_guide_times', _kRemindNever = 'remind_guide_never'; // (3.257.0) new keys: 3.256.0 had not asked for the popup
const _kPermAsked = 'note_perm_asked', _kPermNever = 'note_perm_never', _kMigAt = 'note_mig_at', _kMaint = 'note_maint_seen';

class NoteLayer extends StatefulWidget {
  const NoteLayer({super.key, required this.nav, required this.child});
  final GlobalKey<NavigatorState> nav;
  final Widget child;
  @override
  State<NoteLayer> createState() => _NoteLayerState();
}

class _NoteLayerState extends State<NoteLayer> with WidgetsBindingObserver {
  String _who = '';
  bool _busy = false, _required = false, _waitSaid = false, _applying = false, _linksAtStart = false, _asking = false;
  // (3.257.0) the reminder's box: when it stood last in this run of the app, the wait for its place, nothing is to be asked
  DateTime? _remindAt;
  Timer? _remindWait;
  bool _remindFine = false;
  Session? _s;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Notes.i.addListener(_rule);
    Notes.i.changed.addListener(_popSoon);
    ModuleHere.base = _module;
    ModuleHere.moved.addListener(_moved);
    AttendRemind.on.addListener(_reminderSoon); // (3.256.0) HR switched the attendance reminder ON for him
  }

  @override
  void dispose() {
    AttendRemind.on.removeListener(_reminderSoon);
    _remindWait?.cancel();
    _popWait?.cancel();
    Notes.i.changed.removeListener(_popSoon);
    ModuleHere.moved.removeListener(_moved);
    if (ModuleHere.base == _module) ModuleHere.base = null;
    WidgetsBinding.instance.removeObserver(this);
    Notes.i.removeListener(_rule);
    AppLinkPrompt.i.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    final s = _s;
    if (st == AppLifecycleState.paused) {
      Notes.i.liveStop();
      LiveChan.i.stop(); // (3.222.0) nothing open in the background
    }
    if (st != AppLifecycleState.resumed || s == null || s.email.isEmpty) return;
    unawaited(s.stillSignedIn()); // (3.200.0) relieved / deleted in HR: signed out when the app comes back
    Notes.i.liveStart();
    _live(s); // (3.222.0) the Portal's channel again; away for more than 30 s: the screen on top reads again (what came meanwhile)
    unawaited(Notes.i.refresh());
    unawaited(Notes.i.register(s.api, s.email)); // (every 6 hours at most – inside)
    // (3.223.0) one box at a time: the notification reminder first; when it did not show, the App Links check (also back from Android's
    // "Open by default" page – the open "Enable App Links" box reads Android again and closes itself when the links are on)
    if (_asking) return; // (3.257.0) back from Android's page with the reminder's box open: it reads the phone again itself – no second box over it
    unawaited(() async {
      if (!await _permission() && !await _reminder()) await _links();
    }());
  }

  /* (3.268.0, 29-12-2026 – his words: "new notification nehmi pop up haway") WHAT COMES WHILE THE APP IS OPEN IS THE BIG CARD (screens/pop_cards.dart) OVER WHATEVER PAGE HE IS ON – not on HR's Home alone. It waits: while IN / OUT is marked or sent,
   * a photo is taken, a policy accepted or a call is on ([PopHold]), while a sheet or a question stands open, and while he is typing (3 – 4 seconds without a letter: then it comes; his words stay). */
  Timer? _popWait;
  String _typed = '';
  /// (3.277.0) the module on the screen: HR's pages, Vehicle's, or '' – the site home (no module chosen yet), nobody signed in
  String _module() {
    final s = _s;
    return s == null || s.stage != Stage.ready || s.moduleHome ? '' : s.showHr ? 'hr' : 'mechanical';
  }

  String _here = '';
  void _moved() {
    if (!mounted || ModuleHere.now == _here) return;
    _here = ModuleHere.now;
    Notes.i.moved(); // its own counts
    if (Notes.i.there && _here != 'hr') _popSoon(); // what waits for him in THIS module (HR's Home asks for its cards itself – hr_shell.dart; asked twice, "View later" brought the next card at once)
  }

  void _popSoon() {
    _popWait?.cancel();
    _typed = '';
    _popWait = Timer(const Duration(milliseconds: 1500), _pop);
  }

  bool _popFree() {
    final s = _s, nav = widget.nav.currentState;
    if (!mounted || s == null || nav == null || s.stage != Stage.ready || s.email.isEmpty || hrSite(s) == null) return false;
    if (AttendSender.going.isNotEmpty || PopHold.held > 0 || LionMeet.i?.call != null || WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused) return false;
    Route<dynamic>? top;
    nav.popUntil((r) {
      top = r;
      return true;
    });
    if (top is PopupRoute) return false;
    final f = FocusManager.instance.primaryFocus?.context, box = f == null || !f.mounted ? null : f.widget is EditableText ? f.widget as EditableText : f.findAncestorWidgetOfExactType<EditableText>();
    if (box != null) {
      final now = box.controller.text, same = now == _typed;
      _typed = now;
      return same;
    }
    return true;
  }

  Future<void> _pop() async {
    if (!mounted) return;
    final c = widget.nav.currentContext, s = _s;
    if (!_popFree()) {
      if (s != null && s.email.isNotEmpty) _popWait = Timer(const Duration(seconds: 3), _pop);
      return;
    }
    if (c == null || !c.mounted) return;
    if (await PopCards.show(c, (b) => hrAsk(s!, b), free: _popFree)) {
      unawaited(Notes.i.refresh());
      Notes.i.changed.value++; // the pages under it read their counts again (what was shown does not come twice)
    }
  }

  /// (3.223.0, his brief "AUTOMATIC APP LINK PERMISSION DETECTION") do the ERP's links open in the app – screens/app_link_prompt.dart
  Future<void> _links() async {
    final s = _s;
    if (!mounted || s == null || s.email.isEmpty) return;
    await AppLinkPrompt.i.check(widget.nav, s.api.keep, fresh: true);
  }

  /* (3.222.0) LION LIVE (core/live_chan.dart): a save of any module at his site – on the web, on another phone – is heard at once and the screen on
   * top reads again by itself. His site now; Mechanical's heartbeat asks at once. */
  void _live(Session s) {
    LiveChan.i
      ..siteOf = (() => s.api.site ?? '')
      ..onMech = (() {
        if (s.siteMods.contains('mechanical')) unawaited(s.liveTick());
      })
      ..start(() => s.api.notify({'action': 'live'}));
  }

  Future<void> _ready(Session s) async {
    if (_busy) return;
    _busy = true;
    var shown = false; // (3.223.0) one box at an opening: the notification set-up / reminder first
    try {
      await Notes.i.register(s.api, s.email, force: _who != s.email);
      _who = s.email;
      _live(s);
      if (!Notes.i.there || !mounted) return;
      final keep = s.api.keep;
      if (await keep.read(kNoteSetupDone) != '1') {
        // (3.197.0) only what this phone still needs; nothing to do (all allowed, a phone that does not stop apps): not shown at all
        final steps = setupSteps(await NoteKit.kit.health(), play: onPlay(), passed: await setupPassed());
        final c = widget.nav.currentState;
        if (c != null && steps.any((k) => k != 'test')) {
          shown = true;
          await c.push(MaterialPageRoute<void>(builder: (_) => NoteSetupScreen(steps: steps)));
        }
        await keep.write(kNoteSetupDone, '1'); // once (killed inside it: shown again, only what is left); later only the reminder of a setting that went off
      } else {
        shown = await _permission();
      }
      _rule();
    } finally {
      _busy = false;
      // (3.223.0) the App Links check at the app's opening – once a run of the app (every coming back checks again: didChangeAppLifecycleState)
      if (!shown && !_linksAtStart) {
        _linksAtStart = true;
        unawaited(_links());
      }
    }
  }

  /// (3.197.0 – "If a required permission is disabled later, display only the relevant permission reminder") a REQUIRED setting switched
  /// OFF since – notifications, the urgent / approvals type, the background: one quiet box about THAT one only, its own "Open settings" –
  /// at most once a day; never again after "Don't remind me" (for that one). It never stops the app.
  /// (3.223.0) true: its box was shown (then the App Links check waits for the next coming back – one box at a time).
  Future<bool> _permission() async {
    final s = _s, ctx = widget.nav.currentContext;
    if (s == null || ctx == null || !Notes.i.there || _required || AppLinkPrompt.i.showing) return false;
    final keep = s.api.keep;
    final h = await NoteKit.kit.health();
    int? imp(String id) => (h.channel(id)?['importance'] as num?)?.toInt();
    final kind = h.notifications == false ? 'perm' : (imp('sl_urgent') == 0 || imp('sl_approvals') == 0) ? 'types' : h.bgRestricted == true ? 'background' : '';
    if (kind.isEmpty) return false;
    final never = kind == 'perm' ? _kPermNever : '${_kPermNever}_$kind', asked = kind == 'perm' ? _kPermAsked : '${_kPermAsked}_$kind';
    if (await keep.read(never) == '1') return false;
    final at = int.tryParse(await keep.read(asked) ?? '') ?? 0, now = DateTime.now().millisecondsSinceEpoch;
    if (now - at < 24 * 3600000) return false;
    await keep.write(asked, '$now');
    if (!ctx.mounted) return false;
    final (tEn, tMr, bEn, bMr) = switch (kind) {
      'types' => ('Urgent notifications are off', 'तातडीच्या सूचना बंद आहेत', 'Urgent actions or approvals are switched off for Sketchline Lion on this phone. Switch them on in Android\'s settings.',
          'या phone वर Sketchline Lion च्या तातडीच्या कामांच्या किंवा मंजुरीच्या सूचना बंद आहेत. Android च्या settings मध्ये चालू करा.'),
      'background' => ('The app is stopped in the background', 'App background मध्ये थांबवले आहे', 'Android stops Sketchline Lion in the background – notifications can stop. Allow it in Android\'s settings.',
          'Android background मध्ये Sketchline Lion थांबवतो – सूचना थांबू शकतात. Android च्या settings मध्ये परवानगी द्या.'),
      _ => ('Notifications are off', 'सूचना बंद आहेत', 'Approvals, tasks and reminders cannot reach you on this phone. Switch them on in Android\'s settings.',
          'मंजुरी, कामे आणि आठवणी या phone वर पोहोचू शकत नाहीत. Android च्या settings मध्ये चालू करा.'),
    };
    final r = await showDialog<String>(
      context: ctx,
      builder: (c) => AlertDialog(
        key: Key(kind == 'perm' ? 'note-perm-off' : 'note-perm-off-$kind'),
        icon: const Icon(Icons.notifications_off_outlined, color: C.red, size: 32),
        title: Text(tEn, mr: tMr, textAlign: TextAlign.center),
        content: Text(bEn, mr: bMr, textAlign: TextAlign.center),
        actions: [
          TextButton(key: const Key('note-perm-never'), onPressed: () => Navigator.of(c).pop('never'), child: Text("Don't remind me", mr: 'पुन्हा सांगू नका')),
          TextButton(onPressed: () => Navigator.of(c).pop('later'), child: Text('Not now', mr: 'आत्ता नाही')),
          FilledButton(key: const Key('note-perm-open'), onPressed: () => Navigator.of(c).pop('open'), child: Text('Open settings', mr: 'Settings उघडा')),
        ],
      ),
    );
    if (r == 'never') await keep.write(never, '1');
    if (r != 'open') return true;
    if (kind == 'perm') {
      await Alerts.init(ask: true);
      if ((await NoteKit.kit.health()).notifications == false) await NoteKit.kit.open('notifications');
    } else {
      await NoteKit.kit.open(kind == 'background' ? 'app' : (imp('sl_urgent') == 0 ? 'channel:sl_urgent' : 'channel:sl_approvals'));
    }
    return true;
  }

  /* (3.256.0 – his order of 26-12-2026: "Automatic Permission Checking, Fix Now") THE ATTENDANCE REMINDER is ON for him and this phone would hold it back. (3.257.0 – his words after his own test: "app chalu
   * zale zale je permission nahit te lagech allow sathi yawet") the box stands as soon as the app is open – at EVERY opening (and back after 30 minutes) while something is off – and takes him through it one step
   * after another ([RemindGuide]). "Later" (or Back) closes it. Only over Home / HR's Home – never over a page he works on, never while a punch is going, never when he just came by "Mark Attendance"; another box
   * there: it waits for it, a minute at most. From the 4th time "Don't remind me" is offered (a phone that cannot switch one of them on). The location is asked by Home itself, the camera by the selfie. */
  void _reminderSoon([int turn = 0]) {
    _remindWait?.cancel();
    if (!AttendRemind.on.value || turn > 30) return;
    _remindWait = Timer(Duration(seconds: turn == 0 ? 1 : 2), () async {
      if (!mounted || _remindAt != null) return;
      final free = !_busy, shown = free && await _reminder();
      if (mounted && !shown && _remindAt == null && !_remindFine) _reminderSoon(turn + 1);
    });
  }

  Future<bool> _reminder() async {
    final s = _s, nav = widget.nav.currentState, ctx = widget.nav.currentContext;
    if (!mounted || s == null || nav == null || ctx == null || s.stage != Stage.ready || !AttendRemind.alerts || _required || _asking || AppLinkPrompt.i.showing || AttendSender.going.isNotEmpty) return false;
    bool young(DateTime? x, int min) => x != null && DateTime.now().difference(x) < Duration(minutes: min);
    if (young(_remindAt, 30) || young(AttendRemind.came, 5)) return false;
    bool home() {
      var x = false;
      nav.popUntil((r) {
        x = r.isFirst || r.settings.name == kHrHome;
        return true;
      });
      return x;
    }

    if (!home()) return false;
    final keep = s.api.keep, never = await keep.read(_kRemindNever) == '1';
    final h = await RemindKit.kit.health(), times = int.tryParse(await keep.read(_kRemindTimes) ?? '') ?? 0;
    _remindFine = never || h.steps.isEmpty;
    if (never) return false;
    if (h.steps.isEmpty || !ctx.mounted || !home() || _asking || AttendSender.going.isNotEmpty) return false;
    _asking = true;
    _remindAt = DateTime.now();
    unawaited(keep.write(_kRemindTimes, '${times + 1}'));
    final r = await showDialog<String>(context: ctx, barrierDismissible: false, builder: (c) => RemindGuide(first: h, never: times >= 3));
    _asking = false;
    if (r == 'never') await keep.write(_kRemindNever, '1');
    return true;
  }

  /// The version rule of the Portal – checked when it changes (Notes notifies) and at each opening.
  void _rule() {
    final c = Notes.i.config, s = _s;
    if (c.isEmpty || s == null || !Notes.i.there) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyRule(c, s));
  }

  // one at a time: the rule is told again while a box of it is open (Notes notifies) – never a second box over the first
  Future<void> _applyRule(Map<String, dynamic> c, Session s) async {
    if (_applying) return;
    _applying = true;
    try {
      await _applyRule1(c, s);
    } finally {
      _applying = false;
    }
  }

  Future<void> _applyRule1(Map<String, dynamic> c, Session s) async {
    final nav = widget.nav.currentState, ctx = widget.nav.currentContext;
    if (nav == null || ctx == null) return;
    final keep = s.api.keep, update = '${c['update'] ?? 'none'}';
    // 1. an update required by the Portal – only with Google Play really offering it to THIS phone
    // (24-12-2026) an iPhone: Google Play's rule and the move to Google Play are not its – the App Store updates it by itself
    if (update == 'required' && !_required && !onIphone()) {
      final need = await playNeed(update);
      if (need == PlayNeed.locked) {
        _required = true;
        await nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => UpdateRequiredScreen(message: '${c['message'] ?? ''}')));
        _required = false;
        return;
      }
      if (need == PlayNeed.waiting && !_waitSaid && ctx.mounted) {
        _waitSaid = true; // never locked: Google Play does not offer it to this phone yet (in review / not in his country yet)
        toast(ctx, _t('An important update of Sketchline Lion is on its way – it comes through Google Play.', 'Sketchline Lion चे महत्त्वाचे update येत आहे – ते Google Play वरून येईल.'));
      }
    }
    // 2. a maintenance message – once for each message
    final maint = '${c['maintenance'] ?? ''}'.trim();
    if (maint.isNotEmpty && await keep.read(_kMaint) != maint && ctx.mounted) {
      await keep.write(_kMaint, maint);
      if (!ctx.mounted) return;
      await ask(ctx, _t('Notice', 'सूचना'), maint, yes: 'OK', no: _t('Close', 'बंद करा'));
    }
    // 3. the move to Google Play (a phone not from Google Play; only while he switched it on) – at most every N hours
    final mig = c['migration'];
    if (mig is Map && Notes.i.source != 'play' && !onIphone()) {
      final every = ((mig['every_hours'] as num?)?.toInt() ?? 24).clamp(1, 720), at = int.tryParse(await keep.read(_kMigAt) ?? '') ?? 0, now = DateTime.now().millisecondsSinceEpoch;
      if (now - at < every * 3600000 || !ctx.mounted) return;
      await keep.write(_kMigAt, '$now');
      if (!ctx.mounted) return;
      final go = await ask(ctx, '${mig['title'] ?? 'Sketchline Lion is now on Google Play'}',
          '${(mig['message'] ?? '').toString().isEmpty ? 'Switch to the official Play Store version to receive the latest features, improved security, reliable notifications and automatic app updates.' : mig['message']}\n\n${_t('Before you remove this app, open it once with the network on, so that what is kept on the phone is sent.', 'हे app काढण्याआधी एकदा network चालू ठेवून उघडा, म्हणजे phone वर ठेवलेले पाठवले जाईल.')}',
          yes: _t('Open Google Play Store', 'Google Play Store उघडा'), no: _t('Remind me later', 'नंतर आठवण करा'));
      if (go) await openPlayPage('${mig['url'] ?? kPlayPage}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s = SessionScope.of(context);
    if (ModuleHere.now != _here) WidgetsBinding.instance.addPostFrameCallback((_) => _moved()); // (3.277.0) another module
    if (s.stage == Stage.ready && s.email.isNotEmpty && (s.email != _who || Notes.i.lastRegister == null) && !_busy) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ready(s));
    }
    if (s.stage == Stage.signedOut && _who.isNotEmpty) {
      _who = '';
      Notes.i.liveStop();
      LiveChan.i.stop();
    }
    return widget.child;
  }
}

/// "Update required" – the Portal's rule and Google Play has the version for this phone. Google's own immediate flow; Back does not
/// leave it (the app's data on the phone stays as it is); cancelled or failed: "Update now" again, or the Play Store itself.
class UpdateRequiredScreen extends StatefulWidget {
  const UpdateRequiredScreen({super.key, this.message = ''});
  final String message;
  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen> {
  bool busy = false;
  String err = '';

  Future<void> _go() async {
    setState(() {
      busy = true;
      err = '';
    });
    final ok = await playImmediate();
    if (!mounted) return;
    setState(() {
      busy = false;
      if (!ok) err = _t('The update did not finish – press Update now again, or open the Play Store.', 'Update पूर्ण झाले नाही – पुन्हा "Update now" दाबा, किंवा Play Store उघडा.');
    });
    if (ok) {
      // back after the update: the Portal's rule is read again by the new version itself
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _go());
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: RoyalPage(child: Scaffold(
          key: const Key('update-required'),
          backgroundColor: C.bg,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.system_update_outlined, size: 56, color: C.green),
                    const SizedBox(height: 16),
                    Text('Update required', mr: 'Update आवश्यक', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Text(widget.message.isEmpty ? 'This version of Sketchline Lion is no longer supported. Update it from Google Play to go on – your entries kept on the phone stay.' : widget.message,
                        mr: widget.message.isEmpty ? 'Sketchline Lion चे हे version आता चालत नाही. पुढे जाण्यासाठी Google Play वरून update करा – phone वर ठेवलेल्या entries राहतील.' : '',
                        textAlign: TextAlign.center, style: const TextStyle(color: C.muted, height: 1.45)),
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
                    const SizedBox(height: 20),
                    FilledButton.icon(key: const Key('update-now'), onPressed: busy ? null : _go, icon: const Icon(Icons.download_outlined), label: Text(busy ? 'Updating…' : 'Update now', mr: busy ? 'Update होत आहे…' : 'आत्ता update करा')),
                    const SizedBox(height: 8),
                    TextButton(key: const Key('update-store'), onPressed: () => PlayKit.kit.openStore(), child: Text('Open Play Store', mr: 'Play Store उघडा')),
                  ]),
                ),
              ),
            ),
          ),
        )),
      );
}
