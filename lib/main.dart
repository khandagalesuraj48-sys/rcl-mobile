import 'dart:async' show Timer, unawaited;
import 'dart:io' show Platform;
import 'dart:ui' show PlatformDispatcher, PointerDeviceKind;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart' show RemoteMessage;
import 'package:flutter_local_notifications/flutter_local_notifications.dart' show NotificationResponse;
import 'package:path_provider/path_provider.dart';

import 'config.dart';
import 'core/caps.dart';
import 'core/alerts.dart';
import 'core/api.dart';
import 'core/live_chan.dart' show liveNav;
import 'core/notes.dart' show kNoteInstall;
import 'core/applock.dart';
import 'core/hr_vault.dart';
import 'core/device.dart';
import 'core/lock_gate.dart';
import 'core/lost_photo.dart';
import 'core/net.dart';
import 'core/net_cfg.dart';
import 'core/exit_note.dart';
import 'core/photo.dart' show cameraPlace;
import 'core/product_brand.dart';
import 'core/push.dart' show PushTap;
import 'core/push_fcm.dart';
import 'core/remind_kit.dart' show RemindKit;
import 'core/rtc_kit.dart';
import 'core/safe_keep.dart';
import 'core/scan_link.dart';
import 'core/session.dart';
import 'core/play_update.dart' show playAsk, playWatch;
import 'core/update.dart' show updateContext, updateWatch, updateAway, updateBack, tellAppTag;
import 'core/app_kind.dart' show isElephant;
import 'screens/consent_gate.dart';
import 'screens/docs_gate.dart';
import 'screens/play_rows.dart' show showUpdateThere;
import 'screens/smart_onboard.dart';
import 'screens/call.dart';
import 'screens/lock.dart';
import 'screens/login.dart';
import 'screens/module_home.dart';
import 'screens/meet_screens.dart' show MeetLayer;
import 'screens/note_layer.dart' show NoteLayer;
import 'screens/scan_link_layer.dart';
import 'screens/hr_shell.dart';
import 'screens/shell.dart';
import 'screens/site_pick.dart';
import 'screens/splash.dart';
import 'ui/scope.dart';
import 'ui/hr_skin.dart';
import 'ui/theme.dart';
import 'ui/t.dart';
import 'ui/live.dart' show appRoutes;
import 'ui/voice_box.dart' show VoiceLayer;
import 'ui/motion.dart';
import 'ui/net_chip.dart';
import 'ui/sys_bars.dart';

/// The sign-in kept in the phone's own safe (Android Keystore / iOS Keychain) – never in plain files.
class SecureKeep implements Keep {
  static const _s = FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String? value) => value == null ? _s.delete(key: key) : _s.write(key: key, value: value);
}

/// (3.1.8) With the app closed: Android runs this about every 15 minutes (an alarm) – Approvals asked once, a notification when
/// something waits for him or was sent back to him (alerts.dart).
/// (3.171.0 patch 4, his pick of 25-11-2026) and first: the entries kept on this phone with no network go out by themselves
/// (core/session.dart sendKeptInBackground – Diesel Issue / Inward / Transfer, Log Book).
@pragma('vm:entry-point')
Future<void> alertsInBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = Api(portalUrl: kPortalUrl, keep: TimedKeep(SecureKeep()));
  try {
    await sendKeptInBackground(api);
  } catch (_) {/* the next time */}
  try {
    await backgroundAlerts(api);
  } catch (_) {/* the next time */}
}

/// (3.42.0, asked 26-10-2026: "app band aso ki chalu … pratek gostich realtime notification") A message of Firebase with the app
/// closed (core/push_fcm.dart): shown at once, in the app's language.
@pragma('vm:entry-point')
Future<void> pushInBackground(RemoteMessage m) async {
  if ('${m.data['t'] ?? ''}' == 'att') return; // (3.256.0) HR's test of the attendance reminder: the phone's own side shows it (RemindKit.kt)
  WidgetsFlutterBinding.ensureInitialized();
  Alerts.onBackgroundTap = pushActionInBackground;
  try {
    final keep = TimedKeep(SecureKeep());
    // (3.196.0) the one engine: Android shows it by itself (its own shown part) – here only "arrived" is told to the Portal; its work
    // over: taken from the shade
    final t = '${m.data['t'] ?? ''}', nid = '${m.data['nid'] ?? ''}';
    if (t == 'n-off') return await Alerts.noteCancel(nid);
    if (t == 'n') {
      final api = Api(portalUrl: kPortalUrl, keep: keep);
      await api.load();
      final iid = await keep.read(kNoteInstall) ?? '';
      if (api.hasPortal && nid.isNotEmpty) await api.notify({'action': 'ack', 'ids': [nid], 'install_id': iid}).timeout(const Duration(seconds: 8));
      return;
    }
    await Lang.i.set(await keep.read(Session.kLang) ?? '');
    await Fcm.show(m.data, keep);
  } catch (_) {/* never in the way */}
}

/// (3.42.0) "Decline" on a call's notification (the app closed): said to the one who calls, with the sign-in kept on this phone.
@pragma('vm:entry-point')
void pushActionInBackground(NotificationResponse r) {
  final t = PushTap.of(r.payload, r.actionId);
  // (3.216.0) LION MEET: "Decline" said to the Portal (the caller hears it at once) – with the Portal sign-in kept on this phone
  if (t != null && t.decline && t.ev == 'meet' && t.call.isNotEmpty) {
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      final api = Api(portalUrl: kPortalUrl, keep: TimedKeep(SecureKeep()));
      await api.load();
      await api.meet('act', {'call': t.call, 'step': 'decline', 'device': 'a-closed'});
    }().catchError((Object _) {});
    return;
  }
  if (t == null || !t.decline || t.call.isEmpty || t.from.isEmpty) return;
  () async {
    WidgetsFlutterBinding.ensureInitialized();
    final api = Api(portalUrl: kPortalUrl, keep: TimedKeep(SecureKeep()));
    await api.load();
    api.mechUrl = await api.keep.read(kMechUrl) ?? '';
    await Fcm.decline(api, t);
  }().catchError((Object _) {});
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Alerts.onBackgroundTap = pushActionInBackground; // (3.42.0)
  tellAppTag(); // (3.164.0) which version this is – the Portal shows it beside the user
  // (3.124.0) the product's name and logo as the Portal's "Branding" keeps them: what was kept on the phone at once, then asked again
  // (nothing waits for it – the opening goes on; the built-in ones show until then)
  () async {
    try {
      await ProductBrand.i.open(await getApplicationSupportDirectory());
    } catch (_) {/* nothing kept */}
    await ProductBrand.i.refresh(kPortalUrl);
  }();
  () async {
    if (Platform.isAndroid) {
      try {
        await AndroidAlarmManager.initialize();
        await AndroidAlarmManager.periodic(const Duration(minutes: 15), 3108, alertsInBackground, allowWhileIdle: true, rescheduleOnReboot: true);
      } catch (_) {/* no background work on this phone: the notifications come while the app is open */}
    }
    await Alerts.init(ask: true);
  }();
  SysBars.edgeToEdge().ignore(); // (3.203.0) edge-to-edge on every Android version, both bars transparent (ui/sys_bars.dart)
  if (Platform.isAndroid) Session.callKit = () => WebrtcKit(); // (3.26.0) calls with the web – the Android phone first
  Session.moduleCounts = true; // (3.97.0) Home: what waits in his other modules
  // (25-12-2026) the phone's safe never holds the app (core/safe_keep.dart): `safe` = with a time, a fault is a fault (the app lock, HR's key);
  // `keep` = what the app itself reads with – not readable = "not there", he signs in
  final safe = TimedKeep(SecureKeep()), keep = SoftKeep(safe);
  // (3.168.0) a photo the phone kept when it closed the app while the camera was open (core/lost_photo.dart)
  LostPhoto.keep = keep;
  LostPhoto.check();
  final session = Session(Api(portalUrl: kPortalUrl, keep: keep)
        ..askApproval = askApprovalBox
        ..askReason = askReasonBox
        ..askShort = askShortBox)      // (3.85.0) the stock cannot cover it: keep as stock short?
      ..start();
  // (25-12-2026) the safe answered after all (a slow phone) and nobody signed in meanwhile: his kept sign-in is used
  keep.onBack = () {
    if (session.stage == Stage.signedOut && !session.api.hasPortal) session.start();
  };
  // (3.14.0) a fault of the app's own code goes to the Admin's "Faults of the app" (as the web's page reports its faults)
  FlutterError.onError = (d) {
    FlutterError.presentError(d);
    session.reportFault(d.exceptionAsString(), '${d.stack ?? ''}');
  };
  PlatformDispatcher.instance.onError = (e, st) {
    session.reportFault('$e', '$st');
    return false;
  };
  // (3.259.0) the phone closed the app while it was used: told once, with Android's own reason (core/exit_note.dart) – a little after the site is open, never in its way
  final born = DateTime.now();
  var exitAsked = false;
  session.addListener(() {
    if (exitAsked || session.stage != Stage.ready || (session.api.token ?? '').isEmpty) return;
    exitAsked = true;
    Timer(const Duration(seconds: 12), () => ExitNote.check(keep, session.reportFault, now: born));
  });
  // (3.27.0) the app lock – (3.127.0) only for a person who turned it on (My settings → App lock): his PIN, his password, or only his
  // fingerprint / face; asked again after a minute away (applock.dart). His choice is read before the first screen.
  HrVault.keep = safe; // (3.187.0 – security audit M-02) HR's files on the phone are sealed; the key is in the phone's safe
  final lock = AppLock(PhoneLockGate(), keep: safe)..open();
  session.freshSignIn = lock.signedIn;
  // (3.42.0) the notifications through Firebase (core/push_fcm.dart): a notification pressed opens what it is about (at its site)
  Alerts.onTap = (r) => Fcm.tapped(session, PushTap.of(r.payload, r.actionId));
  () async {
    if (await Fcm.start(pushInBackground)) Fcm.listen(session);
  }();
  // (3.171.0 patch 4 – SNI) the network as measured from the app's own requests (core/net.dart): on while the app is open (not in the
  // background alarm); idle for 30 s in front → one small request to the Portal
  NetMonitor.i
    ..on = true
    ..probe = session.api.probe
    ..fresh = session.api.freshConnections; // (06-12-2026) new connections after the background / a dead connection
  // (06-12-2026) the Portal switched the new behaviour on or off for this phone: the connections follow it at once
  var netOn = NetCfg.i.on;
  NetCfg.i.addListener(() {
    if (NetCfg.i.on == netOn) return;
    netOn = NetCfg.i.on;
    session.api.freshConnections();
  });
  runApp(RclApp(session: session, lock: lock));
  unawaited(Caps.learn()); // (3.270.0) every word's first letter capital
  Alerts.launchedWith().then((r) {
    if (r != null) Fcm.tapped(session, PushTap.of(r.payload, r.actionId));
  });
  // (3.256.0) "Mark Attendance" on the reminder's screen (RemindActivity.kt) – after the sign-in and the lock, as every pressed notification. (3.257.0) HR's Home opens, where IN / OUT is marked – the reminder's
  // own and a TEST alike; nothing is marked until he presses the circle there.
  Future<void> reminder() async {
    final o = await RemindKit.kit.opened(), kind = '${o?['kind'] ?? ''}';
    if (o != null) Fcm.tapped(session, PushTap('n', '', m: 'hr', p: 'home', ev: kind == 'out' ? 'out' : 'in'));
  }

  RemindKit.kit.listen(() => reminder());
  reminder();
  // (3.31.4) the update downloaded in the background: "Install?" over whatever screen is open – when the app opens and when it
  // comes back (core/update.dart updateWatch)
  cameraPlace = () => appNav.currentState; // (3.259.0) the app's own camera opens over any page (core/photo.dart shootPhoto)
  updateContext = () => appNav.currentContext;
  playAsk = () => showUpdateThere(appNav.currentContext); // (3.251.0) the Play Store's app: "Update available"
  // (3.145.0) no compulsory update any more: offered at every opening (core/update.dart offerUpdate) – back after 10 minutes away
  // counts as an opening
  AppLifecycleListener(
      onResume: () {
        updateWatch(opened: true);
        updateBack();
        playWatch(); // (3.165.0) the Play Store's app: Google's own update, offered once in an opening
      },
      onPause: updateAway); // (it stays with the app's binding)
  // (3.41.0, asked 25-10-2026: "google scanner mobile scanner madhun jari scan kel adhi app kade jaw") a "Scan with Mobile" QR code
  // read by the phone's camera / Google Lens opens HERE (core/scan_link.dart): the link the app was opened with, and any later one
  if (Platform.isAndroid || Platform.isIOS) {
    final links = AppLinks();
    links.getInitialLink().then((u) {
      if (u != null) ScanLink.i.take('$u');
    }).catchError((Object _) {});
    links.uriLinkStream.listen((u) => ScanLink.i.take('$u'), onError: (Object _) {});
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    updateWatch(opened: true);
    playWatch(start: true); // (3.165.0) the Play Store's app: an update downloaded before is put in now, at the start
  });
}


/// (14-10-2026) the app's navigator – the box "send it to the Super Admin?" opens over any screen (Api.askApproval).
final appNav = GlobalKey<NavigatorState>();

/// A save refused because its entry is in a submitted bill: the reason for the Super Admin, or null (not sent).
Future<String?> askApprovalBox(String message) async {
  final ctx = appNav.currentContext;
  if (ctx == null) return null;
  final why = TextEditingController();
  return popDialog<String>(
    context: ctx,
    builder: (c) => AlertDialog(
      title: Text(Api.crApproved(message) ? 'An approved entry – send it to the Super Admin?' : 'In a submitted bill – send it to the Super Admin?'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message.replaceFirst(RegExp(r'^(Line|Row) [^:]+: '), ''), style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 10),
          Text(Api.crApproved(message) ? 'It is saved only when the Super Admin approves it.' : 'It is saved only when the Super Admin approves it. The bill is not changed – the difference comes in the next bill.', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          TextField(key: const ValueKey('cr_reason'), controller: why, maxLines: 2, maxLength: 300, decoration: InputDecoration(labelText: tr('Why is this change needed?'))),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(onPressed: () { if (why.text.trim().isNotEmpty) Navigator.pop(c, why.text.trim()); }, child: const Text('Send for approval')),
      ],
    ),
  );
}

/// (3.33.0 – Mechanical update-152) The Super Admin's save of a locked Log Book entry (approved, or in a submitted bill): the server asks
/// why – the reason is kept with the entry's history. null = not saved.
Future<String?> askReasonBox(String message) async {
  final ctx = appNav.currentContext;
  if (ctx == null) return null;
  final why = TextEditingController();
  return popDialog<String>(
    context: ctx,
    builder: (c) => AlertDialog(
      title: const Text('Locked entry – give the reason'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 10),
          TextField(key: const ValueKey('sa_reason'), controller: why, maxLines: 2, maxLength: 300, decoration: InputDecoration(labelText: tr('Reason'))),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(onPressed: () { if (why.text.trim().isNotEmpty) Navigator.pop(c, why.text.trim()); }, child: const Text('Save with this reason')),
      ],
    ),
  );
}

/// (3.85.0 – Mechanical update-211) a diesel issue / transfer the stock cannot cover now: keep it as stock short? true = yes – it waits in
/// Approvals and is saved by itself when the stock comes.
Future<bool> askShortBox(String message) async {
  final ctx = appNav.currentContext;
  if (ctx == null) return false;
  final r = await popDialog<bool>(
    context: ctx,
    builder: (c) => AlertDialog(
      title: Text(bi('Stock short – keep this entry?', 'Stock कमी – ही entry ठेवायची?')),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message.replaceFirst(RegExp(r'^(Line|Row) [^:]+: '), ''), style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 10),
          Text(bi('If this diesel was really given and its Inward / Transfer is not entered yet (or waits for verification): keep it as stock short. It waits in Approvals and is saved by itself when the stock comes – nothing is saved until then. Otherwise Cancel and correct the litres.',
              'हे diesel खरंच दिले असेल आणि त्याचा Inward / Transfer अजून भरलेला नसेल (किंवा verification मध्ये असेल): ही entry stock कमी म्हणून ठेवा. ती Approvals मध्ये थांबेल आणि stock आल्यावर आपोआप save होईल – तोपर्यंत काहीही save होत नाही. नाहीतर Cancel करा आणि लिटर दुरुस्त करा.'), style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
      actions: [
        TextButton(key: const ValueKey('short-no'), onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(key: const ValueKey('short-yes'), onPressed: () => Navigator.pop(c, true), child: Text(bi('Keep as stock short', 'Stock कमी म्हणून ठेवा'))),
      ],
    ),
  );
  return r == true;
}



class RclApp extends StatelessWidget {
  const RclApp({super.key, required this.session, this.lock});
  final Session session;
  /// (3.27.0) the app lock (none in the tests of the other screens)
  final AppLock? lock;
  @override
  Widget build(BuildContext context) => SessionScope(
        session: session,
        // (3.97.0, his design 12) Site mode: its own look (thicker lines, bigger buttons) – the app made again only when it is switched
        child: _Mode(child: LangScope(child: ValueListenableBuilder<bool>(valueListenable: session.siteMode, builder: (_, site, __) => ListenableBuilder(listenable: HrSkin.i, builder: (_, __) => MaterialApp(
          navigatorKey: appNav,
          scaffoldMessengerKey: netMessenger, // (SNI) the network's line under the header (ui/net_chip.dart NetHost)
          navigatorObservers: [appRoutes, liveNav], // (update-155) a tab under a closed screen loads if it is old (ui/live.dart); (3.222.0) the screen on top (core/live_chan.dart)
          title: 'Sketchline', // (3.124.0) the product's name
          debugShowCheckedModeBanner: false,
          // (3.114.0) the attendance app (a person with HR only): the look he chose – Pearl or Midnight Gold (ui/hr_skin.dart)
          theme: appTheme(site: site && !HrSkin.i.on), // (UI V3) one theme, Light and Dark as the phone is, for every module
          // (3.19.0) on a computer a list is also dragged with the mouse (and pulled down to refresh), as with a finger
          scrollBehavior: onComputer ? const _AnyPointerDrags() : null,
          // his "Size of the text" (Settings) – on every screen of the app
          // (3.26.0) a call: its ring, its screen and its green bar – over every screen of the app (screens/call.dart)
          builder: (context, child) {
            // (3.97.0) Site mode: the letters a size bigger again, on top of his "Size of the text"
            final m = MediaQuery.of(context), k = SessionScope.of(context).textScale * (site ? 1.15 : 1.0);
            // (3.27.0) the lock over everything – the call's bar too
            // (update-155) a touch anywhere keeps the live sync's quick rhythm (Session.touch)
            final app = Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) {
                TapSpot.last = e.position; // (3.122.0) the screen that opens grows out of the place that was touched
                SessionScope.read(context).touch();
              },
              // (3.41.0) a "Scan with Mobile" QR code waiting: opened as soon as he is signed in, unlocked and at its site
              // (3.171.0 patch 4 – SNI) NetHost: the network's rhythm while the app is in front, its line under the header (picture 4) and the
              // chip hanging on a full header (picture 2) – under the lock and the call's layers
              child: LockLayer(lock: lock, nav: appNav, child: ScanLinkLayer(nav: appNav, lock: lock, child: NoteLayer(nav: appNav, child: CallLayer(nav: appNav, child: MeetLayer(nav: appNav, child: VoiceLayer(child: NetHost(child: child!))))))),      // (3.196.0) NoteLayer: the one notification engine, the set-up, the version rule
            );
            return k == 1.0 ? app : MediaQuery(data: m.copyWith(textScaler: TextScaler.linear(m.textScaler.scale(1) * k)), child: app);
          },
          home: const Gate(),
        ))))),
      );
}

/// (UI V3) The phone's dark / light mode for every module: changed while the app is open, everything is drawn again where it stands (ui/tokens.dart repaintAll) – what he typed, chose and scrolled stays.
class _Mode extends StatefulWidget {
  const _Mode({required this.child});
  final Widget child;
  @override
  State<_Mode> createState() => _ModeState();
}

class _ModeState extends State<_Mode> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) repaintAll(context);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _AnyPointerDrags extends MaterialScrollBehavior {
  const _AnyPointerDrags();
  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

/// Which screen: opening · sign-in · pick a site · opening a site · the app.
class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOut,
      child: switch (s.stage) {
        // (3.37.0) the start screen – one screen while the kept sign-in is checked and the site is opened: its bar goes on
        Stage.starting || Stage.opening => SplashScreen(
            key: const ValueKey('opening'),
            progress: s.boot,
            // (3.194.0) a site taking longer than 8 s: said, with "Back to sites" (never the opening screen forever)
            slow: s.stage == Stage.opening ? s.openingSlow : null,
            onBack: s.stage == Stage.opening && s.sites.length > 1 ? s.backToSites : null),
        // (3.173.0) the company code first – the sign-in of that company after it (screens/login.dart)
        Stage.signedOut => LoginScreen(key: const ValueKey('login'), askCompany: !isElephant && s.companyCode.isEmpty),
        Stage.setPassword => const LoginScreen(key: ValueKey('setpw'), setPassword: true),
        Stage.pickSite => const SitePickScreen(key: ValueKey('site')),
        // (3.108.0) HR only at this site: the app's own pages for attendance
        // (20-11-2026) the documents gate: before Home, an employee whose required papers are not done uploads them (DocsGateHost)
        // (3.173.0, the approved design "LION – Modules & Subscription") Vehicle and HR at the site: the site home first; the module
        // he taps opens its own pages; Back there brings him back to it (screens/module_home.dart)
        Stage.ready => ConsentGate(
            key: ValueKey('consent-${s.site?.code}'),
            // (3.190.0, rcl-hr step 30) Smart Onboarding: a person invited to join who is not an employee yet sees only his onboarding
            child: OnboardGateHost(
                key: ValueKey('onb-${s.site?.code}'),
                child: s.moduleHome
                    ? ModuleHome(key: ValueKey('mods-${s.site?.code}'))
                    : DocsGateHost(
                        key: ValueKey('gate-${s.site?.code}'),
                        child: s.showHr
                            ? PayGate(child: BackToMods(child: HrShell(key: ValueKey('hr-${s.site?.code}'))))
                            : Shell(key: ValueKey('app-${s.site?.code}'))))),
        Stage.waiting => const Waiting(key: ValueKey('wait')),
      },
    );
  }
}

/// (3.20.1, asked 18-10-2026: "app madhun pn auto log out nko aahe") No network – or the server not reached – while the kept
/// sign-in is checked or a site is opened: he is STILL SIGNED IN (never the sign-in screen for this). The app tries again by
/// itself (Session.retryEvery); "Try again" tries at once. (3.39.0, asked 25-10-2026: "old screen purn pn remove kr") on the
/// approved design of the opening (screens/splash.dart) – the old green screen is gone.
class Waiting extends StatelessWidget {
  const Waiting({super.key});
  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SysBars.on(darkTop: true, darkBottom: true), // (3.203.0) the navy page – both bars
      child: Scaffold(
        backgroundColor: SplashC.navy,
        body: SplashScene(
          room: 280,
          side: .07,
          bottom: (_) => SplashPanel(children: [
            const Icon(Icons.wifi_off_outlined, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(bi('No connection', 'नेटवर्क नाही'), key: const Key('wait-title'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 8),
            Text(bi('You are still signed in. The app tries again by itself.', 'तुमचा login चालू आहे. App स्वतः पुन्हा प्रयत्न करेल.', '\n'),
                key: const Key('wait-kept'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.35, color: Color(0xE6FFFFFF))),
            if (s.error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(s.error, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xB3FFFFFF))),
            ],
            const SizedBox(height: 18),
            if (s.retrying)
              const Center(child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)))
            else
              SplashButton(
                key: const Key('wait-again'),
                onPressed: s.tryAgain,
                icon: Icons.refresh_rounded,
                label: const Text('Try again', mr: 'पुन्हा प्रयत्न करा'),
              ),
          ]),
        ),
      ),
    );
  }
}
