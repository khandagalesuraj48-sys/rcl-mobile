/* The app's screens on a phone (360 × 780) with the pretend servers: what a person sees and does.
 * The tests tagged "golden" also make pictures of the screens (test/goldens/) – for looking at, in the build's files. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ComputeCallback;
import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/screens/falcon_inside.dart';
import 'package:rcl_mobile/core/dictate.dart';
import 'package:rcl_mobile/ui/rejoin.dart';
import 'package:rcl_mobile/ui/skeleton.dart' show Skeleton;
import 'package:rcl_mobile/core/lost_photo.dart';
import 'package:rcl_mobile/core/app_consent.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit, AttendWhere;
import 'package:rcl_mobile/core/falcon_link.dart' show FalconMess;
import 'package:rcl_mobile/screens/attend_reqs.dart' show hm12;
import 'package:rcl_mobile/screens/app_lock.dart';
import 'package:rcl_mobile/screens/attendance.dart' show AttendanceScreen, attendPdfLogo, attendPdfOut, attendSelfieForTest, hrSite, hrModule;
import 'package:rcl_mobile/screens/face_screens.dart' show FaceKit, FaceCamScreen;
import 'package:rcl_mobile/core/app_share.dart';
import 'package:rcl_mobile/ui/goo_toast.dart' show gooClear;
import 'package:rcl_mobile/ui/punch_dial.dart' show PunchDial;
import 'package:rcl_mobile/ui/t.dart' show LangScope;
import 'package:rcl_mobile/core/applock.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/masters.dart' show gstCheckLetter;
import 'package:rcl_mobile/core/scan_link.dart';
import 'package:rcl_mobile/core/push.dart' show PushTap;
import 'package:rcl_mobile/core/notes.dart';
import 'package:rcl_mobile/core/note_kit.dart';
import 'package:rcl_mobile/core/play_update.dart' as pu;
import 'package:rcl_mobile/screens/notes_screens.dart' show NotesScreen, NoteHealthScreen, kNoteSetupDone;
import 'package:rcl_mobile/screens/approvals.dart' show ApprovalsScreen;
import 'package:rcl_mobile/screens/call.dart' show CallPickScreen;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/core/sitewords.dart';
import 'package:rcl_mobile/core/sheet_read.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/module_home.dart' show payLaunch;
import 'package:rcl_mobile/screens/label_scan.dart' show QrScanScreen;
import 'package:rcl_mobile/core/voice.dart' as voice;
import 'package:rcl_mobile/screens/assistant.dart' show AiHistoryScreen, AiMemoryScreen, AssistantScreen, forgetChat, moduleLook;
import 'package:rcl_mobile/screens/logbook.dart' show LogForm, LogBookScreen;
import 'package:rcl_mobile/screens/home.dart' show reportsOf;
import 'package:rcl_mobile/screens/start_page.dart' show startPagesFor;
import 'package:rcl_mobile/core/attach.dart' show attCompute;
import 'package:rcl_mobile/core/photo.dart' show cameraShot, photoCompute, TakenPhoto, Spot;
import 'package:rcl_mobile/screens/attach_box.dart' show pickAttFiles, CaptureScreen;
import 'package:image/image.dart' as img;
import 'package:http/http.dart' as http;
import 'package:rcl_mobile/core/car_photos.dart';
import 'package:rcl_mobile/core/veh_alerts.dart';
import 'package:rcl_mobile/screens/car_detail.dart' show CarPhotoPick;
import 'package:rcl_mobile/screens/super_delete.dart' show SuperDeleteScreen;
import 'package:rcl_mobile/screens/wa_connect.dart' show waOpen;
import 'package:rcl_mobile/ui/help.dart' show helpPicked;
import 'package:rcl_mobile/ui/theme.dart' show C;
import 'package:rcl_mobile/ui/hr_skin.dart' show HrSkin, hrRoute;
import 'package:rcl_mobile/ui/scope.dart' show SessionScope;
import 'package:rcl_mobile/ui/fields.dart' show TextBox, PickField, DateField;
import 'package:rcl_mobile/screens/maintenance.dart' show AiBox;
import 'package:rcl_mobile/ui/outputs.dart' show fileSink;
import 'package:rcl_mobile/ui/pick_file.dart';
import 'package:rcl_mobile/screens/pend_print.dart' show PendPrintScreen;
import 'package:rcl_mobile/screens/machinery.dart' show vendorNames;
import 'package:rcl_mobile/screens/store_work.dart' show storePaperSink, rs, PoDetailScreen;
import 'package:rcl_mobile/core/grn_reg.dart';

import 'package:rcl_mobile/screens/vehicle_booking.dart' show openBooking;
import 'package:rcl_mobile/screens/vehicle_expenses.dart' show openVexp;
import 'package:rcl_mobile/core/vl_gps.dart' show VlGps;
import 'package:rcl_mobile/core/hr_track.dart' show HrTrack;
import 'package:geolocator/geolocator.dart' show Position;
import 'package:rcl_mobile/core/vl_voice.dart' show VlVoice;
import 'package:rcl_mobile/screens/slb_admin.dart' show openDriverMaster, openVehicleAllocation, openLiveTracking, SlbMap;
import 'package:rcl_mobile/screens/smart_logbook.dart' show slbSiteOn, openLogBook;
import 'package:rcl_mobile/screens/masters.dart' show mastersOf;
import 'fake_rtc.dart';
import 'lock_test.dart' show FakeGate;
import 'fake_attend.dart';
import 'fake_server.dart';

Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest) {
    final loader = FontLoader(f['family'] as String);
    for (final a in f['fonts'] as List) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

/// (3.86.0) a drawn picture of a car (the tests' "photo"): sky, road, body, windows, wheels
Uint8List carPng({int w = 320, int h = 240, int r = 238, int g = 240, int b = 242}) {
  final im = img.Image(width: w, height: h);
  for (var y = 0; y < h; y++) {
    final k = y / h;
    final c = y < h * .72 ? img.ColorRgb8((120 - 40 * k).round(), (150 - 40 * k).round(), (175 - 40 * k).round()) : img.ColorRgb8(60, 66, 72);
    img.drawLine(im, x1: 0, y1: y, x2: w - 1, y2: y, color: c);
  }
  double sx(double x) => x * w / 320;
  double sy(double y) => y * h / 200;
  img.fillPolygon(im, vertices: [for (final p in const [[52, 140], [70, 108], [96, 94], [206, 92], [236, 104], [262, 124], [278, 140], [278, 150], [52, 150]]) img.Point(sx(p[0].toDouble()), sy(p[1].toDouble()))], color: img.ColorRgb8(r, g, b));
  img.fillPolygon(im, vertices: [for (final p in const [[92, 106], [108, 98], [156, 97], [156, 120], [84, 121]]) img.Point(sx(p[0].toDouble()), sy(p[1].toDouble()))], color: img.ColorRgb8(40, 55, 68));
  img.fillPolygon(im, vertices: [for (final p in const [[164, 97], [204, 97], [226, 108], [236, 120], [164, 120]]) img.Point(sx(p[0].toDouble()), sy(p[1].toDouble()))], color: img.ColorRgb8(40, 55, 68));
  for (final cx in const [102.0, 234.0]) {
    img.fillCircle(im, x: sx(cx).round(), y: sy(150).round(), radius: sy(17).round(), color: img.ColorRgb8(27, 34, 40));
    img.fillCircle(im, x: sx(cx).round(), y: sy(150).round(), radius: sy(7).round(), color: img.ColorRgb8(154, 164, 172));
  }
  return Uint8List.fromList(img.encodePng(im));
}

Future<void> settle(WidgetTester t, [int ms = 1800]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Lets the pretend servers answer (real time), then draws.
Future<void> net(WidgetTester t, [int ms = 1200]) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await settle(t, ms);
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await settle(t, 400);
}

/// (3.115.0) The HR tile of the full app opens the attendance app itself now; a test of the Attendance page opens that page.
Future<void> attPage(WidgetTester t) async {
  Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(const AttendanceScreen())).ignore();
  await net(t);
}

/// (3.174.0) the site home: the Store, Purchase and Engineering open from their tiles there – Vehicle has only vehicle things.
Future<void> toSiteHome(WidgetTester t) async {
  SessionScope.read(t.element(find.byType(Scaffold).first)).pickModule(null);
  await net(t);
}

Session make(FakeServer srv) => Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client))
  ..api.keep.write('ai_consent_ok', '1') // (20-11-2026) the assistant's one-time "Allow" (before a typed question goes to the Lion service) is given already
  ..api.keep.write(Session.kCompany, 'RCL') // (3.173.0) the company code typed on this phone already (its own tests start without it)
  ..companyCode = 'RCL'
  ..clock = () => DateTime(2026, 10, 14, 10, 30); // (a Day-shift time: the screens are the same every run)

Future<Session> ready(WidgetTester t, FakeServer srv) async {
  final s = make(srv);
  await t.runAsync(() async {
    await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
    await s.chooseSite('S1');
  });
  if (s.siteHome) s.pickModule('mechanical'); // (3.173.0) a site with Vehicle opens on its site home: these tests are in Vehicle (the site home has its own)
  return s;
}

/// (3.91.0) picks [v] in an open pickFromList sheet: its search box first (a long list builds only what is on the screen)
Future<void> pickIn(WidgetTester t, String v) async {
  final box = find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField));
  if (box.evaluate().isNotEmpty) {
    await t.enterText(box.first, v);
    await settle(t, 400);
  }
  await t.tap(find.byKey(Key('pick-$v')));
  await settle(t, 600);
}

/// Pictures (the 3D icons, the logo) are read before the picture of the screen is taken.
Future<void> pics(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in t.widgetList<Image>(find.byType(Image))) {
      final img = e.image;
      final c = Completer<void>();
      final st = img.resolve(ImageConfiguration.empty);
      late ImageStreamListener l;
      l = ImageStreamListener((_, __) {
        if (!c.isCompleted) c.complete();
        st.removeListener(l);
      }, onError: (_, __) {
        if (!c.isCompleted) c.complete();
      });
      st.addListener(l);
      await c.future.timeout(const Duration(seconds: 5), onTimeout: () {});
    }
  });
  await t.pump();
}

/// (3.2.0) Taps a widget by its key, brought into view first (a list may hold it below the screen).
/// (3.4.0) A typed box is let go first (its "show the caret" scroll would still be running and the tap would be ignored).
Future<void> tapK(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pump(const Duration(milliseconds: 150));
  await seen(t, f);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.tap(f);
}

/// (3.99.0) Brings [f] onto the screen where a finger can reach it: Home's small bar now stays at the top while the page is
/// scrolled, so a thing brought to the very top would be under it – the page is then pulled down a little.
/// (3.154.0) The bar of "My HR" floats OVER the page: what is to be tapped is moved up clear of it first.
Future<void> clearOfBar(WidgetTester t, Finder f) async {
  final bar = find.byKey(const Key('hr-nav')).hitTestable();
  if (bar.evaluate().isEmpty || f.evaluate().isEmpty) return;
  if (find.descendant(of: find.byKey(const Key('hr-nav')), matching: f).evaluate().isNotEmpty) return; // (one of the bar's own)
  final over = t.getRect(f.first).bottom - t.getRect(bar.first).top + 8;
  if (over <= 0) return;
  final list = find.ancestor(of: f.first, matching: find.byType(Scrollable));
  if (list.evaluate().isEmpty) return;
  await t.drag(list.first, Offset(0, -over), warnIfMissed: false);
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> seen(WidgetTester t, Finder f) async {
  // (3.267.0) a long list builds only what is near the screen: what is not built yet is scrolled to – up first, then down
  for (final way in [250.0, -250.0]) {
    for (var i = 0; i < 24 && f.evaluate().isEmpty; i++) {
      final list = find.byElementPredicate((e) => e.widget is Scrollable && e.findAncestorWidgetOfExactType<EditableText>() == null && (e.size?.height ?? 0) > 120).hitTestable(); // (never the inside of a box typed in)
      if (list.evaluate().isEmpty) break;
      final across = axisDirectionToAxis(t.widget<Scrollable>(list.last).axisDirection) == Axis.horizontal; // (a row of chips runs across)
      await t.drag(list.last, across ? Offset(way, 0) : Offset(0, way), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 50));
    }
  }
  // a row of chips runs across
  for (final e in find.byElementPredicate((e) => e.widget is Scrollable && axisDirectionToAxis((e.widget as Scrollable).axisDirection) == Axis.horizontal && e.findAncestorWidgetOfExactType<EditableText>() == null).hitTestable().evaluate().toList()) {
    for (var i = 0; i < 6 && f.evaluate().isEmpty; i++) {
      await t.drag(find.byElementPredicate((x) => identical(x, e)), const Offset(-200, 0), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 50));
    }
  }
  await t.ensureVisible(f);
  await t.pump();
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 300));
    final bar = find.byWidgetPredicate((w) => w.key == const Key('home-mini') || w.key == const Key('me-mini')).hitTestable();
    if (bar.evaluate().isEmpty || t.getRect(f.first).top >= t.getRect(bar.first).bottom + 4) break;
    await t.drag(find.ancestor(of: f.first, matching: find.byType(Scrollable)).last, const Offset(0, 110));
  }
}

/// (3.129.0) the camera of a diesel photo in a test (no phone camera here): a small picture of its own colour each time; Lion's
/// smaller copy made at once
void hoCamera() {
  final c0 = cameraShot, p0 = photoCompute;
  var n = 0;
  cameraShot = (label, no) async {
    n++;
    final im = img.Image(width: 96, height: 72);
    img.fill(im, color: img.ColorRgb8(40 + (n * 37) % 160, 70 + (n * 23) % 120, 90 + (n * 53) % 150));
    img.fillRect(im, x1: 18, y1: 20, x2: 78, y2: 52, color: img.ColorRgb8(240, 244, 236));
    return TakenPhoto(Uint8List.fromList(img.encodeJpg(im, quality: 85)), DateTime(2026, 10, 14, 9, 30), Spot(18.94, 72.83, 6));
  };
  photoCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);
  addTearDown(() {
    cameraShot = c0;
    photoCompute = p0;
  });
}

void main() {
  setUpAll(loadFonts);
  tearDown(() => Lang.i.set('')); // (15-10-2026) every test starts in the app's usual language
  // (3.86.0) HO's cars: a picture is read from its link with no network in the tests (no timer left behind); every test starts with none kept
  setUp(() {
    CarPhotos.i.clear();
    VehAlerts.i.clear();      // (3.88.0) no test sees another's alerts
    CarPhotos.fetch = (u) async => http.Response.bytes(carPng(), 200);
  });
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  testWidgets('Sign-in: the Rachana logo; a wrong password says so; the right one goes on', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await settle(t);
    await pics(t);
    expect(find.byKey(const Key('login-title')), findsOneWidget); // (3.154.0) the sign-in he chose: the crest, "Sign in"
    expect(find.image(const AssetImage('assets/brand/sketchline_lion.png')), findsOneWidget); // (3.124.0) before the sign-in: the product's lion (the client is not known yet)
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1_sign_in.png'));
    await t.enterText(find.byType(TextField).at(0), 'sujit@rcl.test');
    await t.enterText(find.byType(TextField).at(1), 'wrong');
    await t.tap(find.byKey(const Key('login-go')));
    await net(t);
    expect(find.text('Email or password is wrong.'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(1), 'Nashik#Road848!');
    await t.tap(find.byKey(const Key('login-go')));
    await net(t);
    expect(s.stage, Stage.pickSite);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/2_sites.png'));
  }, tags: ['golden']);

  // (3.154.0) the sign-in he chose (the crest) follows the phone: dark when the phone is dark
  testWidgets('(3.154.0) Sign-in on a dark phone: the same page in dark; Remember me and the eye work', (t) async {
    phone(t);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    final s = make(FakeServer());
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await settle(t);
    await pics(t);
    expect(find.byKey(const Key('login-title')), findsOneWidget);
    expect(find.byKey(const Key('login-logo')), findsOneWidget);
    expect(t.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor, isSameColorAs(const Color(0xFF0B1325)), reason: '(UI V3) the dark canvas');
    expect(t.widget<TextField>(find.byType(TextField).at(1)).obscureText, true);
    await t.tap(find.byTooltip('Show password'));
    await t.pump();
    expect(t.widget<TextField>(find.byType(TextField).at(1)).obscureText, false);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget, reason: 'Remember me is on as it comes');
    await t.tap(find.byKey(const Key('login-remember')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    await t.tap(find.byKey(const Key('login-remember')));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300)); // (the tick's gold has come in)
    await t.tap(find.byTooltip('Hide password'));
    await t.pump();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1_sign_in_dark.png'));
  }, tags: ['golden']);

  testWidgets('Home: stock, each place, machines working, today\'s Log Book, modules he may open, today\'s activity', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await pics(t);
    expect(find.text('Sujit'), findsOneWidget); // (3.31.0) "Good Morning, Sujit 👋"
    expect(find.text('1,133 L'), findsOneWidget);
    expect(find.text('813 L'), findsOneWidget);
    expect(find.text('320 L'), findsOneWidget);
    expect(find.text('5 / 2'), findsOneWidget, reason: '5 machinery worked today (Idle not counted) / 2 active');
    expect(find.text('6'), findsOneWidget, reason: 'Log Book entries today');
    expect(find.text('Machinery'), findsOneWidget);
    expect(find.text('Billing'), findsNothing, reason: 'no access to Machinery Billing: no tile');
    expect(find.text('Administration'), findsNothing, reason: 'not an Admin');
    expect(find.text('Store'), findsNothing, reason: '(3.174.0) he has the Store on this site – its tile is on the site home, not in Vehicle');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/3_home.png'));
    await t.drag(find.byType(ListView).first, const Offset(0, -900));
    await settle(t, 600);
    await pics(t);
    expect(find.text("Today's Activity"), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/4_home_activity.png'));
  }, tags: ['golden']);

  testWidgets('(3.1.11) Home: his entries in verification – Waiting / Approved; the list; "Remind" tells the approver', (t) async {
    phone(t);
    final srv = FakeServer();
    final now = DateTime.now().toUtc().toIso8601String();
    srv.flowReqs.addAll([
      {'kind': 'Flow', 'mine': true, 'id': 'VF-00009', 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': 'Pending', 'at': now, 'waitSince': now, 'waitingFor': ['Shubham'], 'level': 1, 'levels': 1, 'canRemind': true, 'reminds': 0, 'summary': ['Diesel issue MH-25-AJ-2169 · 60 L']},
      {'kind': 'Flow', 'mine': true, 'id': 'VF-00008', 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': 'Approved', 'at': now, 'decidedAt': now, 'decidedBy': 'Shubham', 'summary': ['Diesel issue MH-12-SY-6216 · 20 L']},
    ]);
    final s = await ready(t, srv);
    await t.runAsync(() => s.loadApprovals());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('verify-strip')), findsOneWidget);
    expect(find.text('Waiting 1'), findsOneWidget);
    expect(find.text('Approved 1'), findsOneWidget);
    await t.tap(find.byKey(const Key('verify-strip')));
    await settle(t, 800);
    expect(find.byKey(const Key('verify-VF-00009')), findsOneWidget);
    expect(find.text('Approved – saved'), findsOneWidget);
    expect(find.textContaining('at Shubham'), findsOneWidget);
    await t.tap(find.byKey(const Key('verify-remind-VF-00009')));
    await net(t);
    expect(srv.reminded, [['VF-00009']]);
    expect(find.text('Reminder sent: VF-00009.'), findsOneWidget);
    expect(find.textContaining('reminded 1×'), findsOneWidget);
  });

  testWidgets('(3.21.1, Mechanical update-128) his rejected / returned entries: why, "Send again" one or all – with a remark, nothing typed again', (t) async {
    phone(t);
    final srv = FakeServer();
    final now = DateTime.now().toUtc().toIso8601String();
    Map<String, dynamic> no(String id, String st, Map<String, dynamic> x) => {'kind': 'Flow', 'mine': true, 'id': id, 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': st, 'at': now, 'decidedAt': now, 'decidedBy': 'suraj khandagale', 'levels': 1, 'canResend': true, 'summary': ['Add: MH-25-AJ-5091 · 05-10-2026 – Litres 100'], ...x};
    srv.flowReqs.addAll([
      no('VF-00011', 'Returned', {'note': 'approved', 'result': 'Not saved: KM reading 48409.3 is less than the last one (48500)'}),
      no('VF-00010', 'Rejected', {'note': 'wrong litres'}),
      no('VF-00009', 'Rejected', {'note': 'later'}),
    ]);
    final s = await ready(t, srv);
    await t.runAsync(() => s.loadApprovals());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.text('Not saved 3'), findsOneWidget);
    await t.tap(find.byKey(const Key('verify-strip')));
    await settle(t, 800);
    expect(find.byKey(const Key('verify-why-VF-00011')), findsOneWidget, reason: 'why the save refused it');
    expect(find.text('Not saved: KM reading 48409.3 is less than the last one (48500)'), findsOneWidget);
    expect(find.text('suraj khandagale: wrong litres'), findsOneWidget, reason: 'the approver\'s reason');
    expect(find.text('Send all again (3)'), findsOneWidget);
    expect(find.byKey(const Key('verify-again-VF-00010')), findsOneWidget);
    // one: the box says why and asks a remark; without one: asked again
    await t.tap(find.byKey(const Key('verify-again-VF-00011')));
    await settle(t, 600);
    expect(find.text('Send VF-00011 again?'), findsOneWidget);
    expect(find.textContaining('exactly as it was sent'), findsOneWidget);
    await t.tap(find.byKey(const Key('note-ok')));
    await settle(t, 300);
    expect(find.text('Write why it is sent again.'), findsOneWidget);
    expect(srv.resent, isEmpty);
    await t.enterText(find.byKey(const Key('note-box')), 'Reading checked on the meter');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.resent, [{'id': 'VF-00011', 'note': 'Reading checked on the meter'}]);
    expect(find.text('VF-00011 sent again for verification (level 1) – saved when approved.'), findsOneWidget);
    expect(find.text('Send all again (2)'), findsOneWidget);
    // all (one refused again by the save: told, it stays)
    srv.resendRefuse['VF-00009'] = 'MH-25-AJ-5091 is inactive from 01-10-2026';
    await t.tap(find.byKey(const Key('verify-again-all')));
    await settle(t, 600);
    expect(find.text('Send 2 entries again?'), findsOneWidget);
    await t.enterText(find.byKey(const Key('note-box')), 'Litres corrected by the pump man');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.resent.last, {'ids': ['VF-00010', 'VF-00009'], 'note': 'Litres corrected by the pump man'});
    expect(find.textContaining('VF-00010 sent again for verification (level 1)'), findsOneWidget);
    expect(find.textContaining('Not sent: VF-00009 – Not sent again: MH-25-AJ-5091 is inactive'), findsOneWidget);
    expect(find.byKey(const Key('verify-again-VF-00009')), findsOneWidget, reason: 'nothing lost: it can be sent again later');
    expect(find.byKey(const Key('verify-again-VF-00010')), findsNothing);
  });

  testWidgets('(3.22.1, Mechanical update-131) a reading that does not fit is a mistake for approval: Send again says it in full – no "Send again anyway"; corrected first (Open & correct)', (t) async {
    phone(t);
    final srv = FakeServer();
    final now = DateTime.now().toUtc().toIso8601String();
    Finder tf(String k) => find.descendant(of: find.byKey(Key(k)), matching: find.byType(TextField));
    const why = 'Line 2: MH-25-AJ-2169: KM Reading 5150 is more than the later KM Reading 5120 (fill of 19-10-2026, Day).';
    srv.flowReqs.add({'kind': 'Flow', 'mine': true, 'id': 'VF-00011', 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': 'Returned', 'at': now, 'decidedAt': now, 'decidedBy': 'suraj khandagale', 'levels': 1, 'canResend': true, 'canFix': true,
        'summary': ['Add: MH-25-AJ-2169 · 18-10-2026 – Litres 10 (+1)'], 'note': 'approved', 'result': 'Not saved: $why'});
    srv.resendRefuse['VF-00011'] = why;
    srv.fixOf['VF-00011'] = {
      'fn': 'saveDieselBulk',
      'form': 'date',
      'args': [
        {'date': '2026-10-14', 'shift': 'Day', 'source': 'Dispenser', 'force': false, 'rows': [
          {'no': 'MH-25-AJ-2169', 'qty': '10', 'kmReading': '5100', 'hrReading': '', 'driver': '', 'remark': '', 'mode': 'KM'},
          {'no': 'MH-25-AJ-2169', 'qty': '6', 'kmReading': '5150', 'hrReading': '', 'driver': '', 'remark': '', 'mode': 'KM'},
        ]},
      ],
      'check': {'ok': false, 'errors': [{'row': 2, 'msg': 'MH-25-AJ-2169: KM Reading 5150 is more than the later KM Reading 5120 (fill of 19-10-2026, Day).'}]},
    };
    srv.editRefuse['VF-00011'] = {'warnings': [{'row': 2, 'msg': 'MH-25-AJ-2169: KM Reading 5150 is more than the later KM Reading 5120 (fill of 19-10-2026, Day).'}]};
    final s = await ready(t, srv);
    await t.runAsync(() => s.loadApprovals());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('verify-strip')));
    await settle(t, 800);
    // Send again: refused – said in full; nothing to confirm "anyway"
    await t.tap(find.byKey(const Key('verify-again-VF-00011')));
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'please');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.resent, [{'id': 'VF-00011', 'note': 'please'}], reason: 'no force');
    expect(find.textContaining('Not sent: VF-00011 – Not sent again: $why'), findsOneWidget);
    expect(find.text('Send again anyway'), findsNothing);
    expect(find.text('Please check – warnings, not mistakes'), findsNothing);
    // Open & correct: still not fitting → not sent, no "anyway"; corrected → sent
    await settle(t, 4500);
    await t.tap(find.byKey(const Key('verify-fix-VF-00011')));
    await net(t);
    await tapK(t, 'im-save');
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'reading 5110');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.edited.length, 1);
    expect(find.textContaining('Not sent. Correct the rows marked.'), findsOneWidget);
    expect(find.text('Save all anyway'), findsNothing);
    expect(find.text('Send again anyway'), findsNothing);
    srv.editRefuse.remove('VF-00011');
    await t.scrollUntilVisible(find.byKey(const Key('im-row-1-del')), 200, scrollable: find.descendant(of: find.byKey(const Key('im-list')), matching: find.byType(Scrollable)).first);
    await settle(t, 400);
    await t.enterText(tf('im-row-1-km'), '5110');
    await settle(t, 300);
    await tapK(t, 'im-save');
    await net(t);
    expect(srv.edited.length, 2);
    expect((((srv.edited.last['args'] as List).single as Map)['rows'] as List)[1]['kmReading'], '5110');
    expect(find.text('VF-00011 corrected and sent again for verification (level 1) – saved when approved.'), findsOneWidget);
  });

  testWidgets('(3.22.0, Mechanical update-130) Open & correct: his returned Multiple entries opens in its own form – why, the wrong row; corrected → sent again; one entry too; the approver sees what changed', (t) async {
    phone(t);
    final srv = FakeServer();
    final now = DateTime.now().toUtc().toIso8601String();
    Finder tf(String k) => find.descendant(of: find.byKey(Key(k)), matching: find.byType(TextField));
    String val(String k) => t.widget<TextField>(tf(k)).controller!.text;
    Map<String, dynamic> req(String id, String st, Map<String, dynamic> x) => {'kind': 'Flow', 'mine': true, 'id': id, 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': st, 'at': now, 'decidedAt': now, 'decidedBy': 'suraj khandagale', 'levels': 1, 'canResend': true, 'canFix': true, 'summary': ['Add: MH-25-AJ-2169 · 14-10-2026 – Litres 10'], ...x};
    srv.flowReqs.addAll([
      req('VF-00006', 'Returned', {'note': 'approved', 'result': 'Not saved: Line 2: "KDX-130B" is not in Master.'}),
      req('VF-00007', 'Rejected', {'note': 'litres are 12'}),
    ]);
    srv.fixOf['VF-00006'] = {
      'fn': 'saveDieselBulk',
      'form': 'date',
      'args': [
        {'date': '2026-10-14', 'shift': 'Day', 'source': 'Dispenser', 'force': false, 'rows': [
          {'no': 'MH-25-AJ-2169', 'qty': '10', 'kmReading': '5100', 'hrReading': '', 'driver': 'Ravi', 'remark': '', 'mode': 'KM'},
          {'no': 'KDX-130B', 'qty': '6', 'kmReading': '', 'hrReading': '', 'driver': '', 'remark': '', 'mode': ''},
        ]},
      ],
      'check': {'ok': false, 'errors': [{'row': 2, 'msg': '"KDX-130B" is not in Master.'}]},
    };
    srv.fixOf['VF-00007'] = {
      'fn': 'saveDieselIssue',
      'form': 'one',
      'args': [{'date': '2026-10-14', 'shift': 'Day', 'source': 'Dispenser', 'no': 'MH-25-AJ-2169', 'qty': 10, 'kmReading': 5200, 'hrReading': '', 'driver': 'Ravi', 'remark': '', 'force': false, 'mode': 'KM', 'photos': [{'k': 'dash', 'p': 'x/dash.jpg'}]}],
      'check': {'ok': true},
    };
    srv.editRefuse['VF-00006'] = {'errors': [{'row': 2, 'msg': '"KDX-130B" is not in Master.'}]};
    final s = await ready(t, srv);
    await t.runAsync(() => s.loadApprovals());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('verify-strip')));
    await settle(t, 800);
    expect(find.byKey(const Key('verify-fix-VF-00006')), findsOneWidget);
    expect(find.byKey(const Key('verify-again-VF-00006')), findsOneWidget, reason: '"Send again" stays');
    // Multiple entries: opens as it was sent – why, what is wrong now, the row marked
    await t.tap(find.byKey(const Key('verify-fix-VF-00006')));
    await net(t);
    expect(find.byKey(const Key('fix-bar')), findsOneWidget);
    expect(find.text('Correcting VF-00006 – Returned, not saved'), findsOneWidget);
    expect(find.text('Not saved: Line 2: "KDX-130B" is not in Master.'), findsOneWidget);
    expect(find.text('Now: the rows in red are wrong – correct them (the list is under the rows).'), findsOneWidget);
    expect(find.text('Send again (VF-00006)'), findsOneWidget);
    expect(find.byKey(const Key('im-type')), findsNothing, reason: 'its own form only');
    expect([val('im-row-0-qty'), val('im-row-0-km'), val('im-row-0-driver')], ['10', '5100', 'Ravi']);
    await t.scrollUntilVisible(find.byKey(const Key('im-row-1-del')), 200, scrollable: find.descendant(of: find.byKey(const Key('im-list')), matching: find.byType(Scrollable)).first);
    await settle(t, 400);
    expect(find.text('"KDX-130B" – not in Master: pick the machinery'), findsOneWidget);
    expect(find.text('"KDX-130B" is not in Master.'), findsOneWidget, reason: 'the row says why');
    expect(val('im-row-1-qty'), '6');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/52_fix_many.png'));
    // still wrong: the remark is asked once; the save's answer marks the row – nothing sent
    await tapK(t, 'im-save');
    await settle(t, 600);
    expect(find.text('Send VF-00006 again, corrected?'), findsOneWidget);
    await t.enterText(find.byKey(const Key('note-box')), 'KDX-130B was a typing mistake');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.edited.length, 1);
    expect(((srv.edited.single['args'] as List).single as Map)['rows'][1]['no'], 'KDX-130B', reason: 'as it was sent – the save says why');
    expect(find.textContaining('Nothing saved. Fix the rows marked in red.'), findsOneWidget);
    // corrected: row 2 → MH-25-AJ-2169, its reading → sent again (the remark kept)
    srv.editRefuse.remove('VF-00006');
    await tapK(t, 'im-row-1-pick');
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await settle(t, 600);
    await t.enterText(tf('im-row-1-km'), '5150');
    await settle(t, 300);
    await tapK(t, 'im-save');
    await net(t);
    expect(srv.edited.length, 2);
    expect(srv.edited.last['note'], 'KDX-130B was a typing mistake');
    expect(((srv.edited.last['args'] as List).single as Map)['rows'], [
      {'no': 'MH-25-AJ-2169', 'qty': '10', 'kmReading': '5100', 'hrReading': '', 'driver': 'Ravi', 'remark': '', 'mode': 'KM'},
      {'no': 'MH-25-AJ-2169', 'qty': '6', 'kmReading': '5150', 'hrReading': '', 'driver': '', 'remark': '', 'mode': 'KM'},
    ]);
    expect(find.text('VF-00006 corrected and sent again for verification (level 1) – saved when approved.'), findsOneWidget);
    expect(find.byKey(const Key('verify-fix-VF-00006')), findsNothing, reason: 'waiting again');
    // one entry: opens in the one-entry form as it was sent; litres corrected → sent
    await t.tap(find.byKey(const Key('verify-fix-VF-00007')));
    await net(t);
    expect(find.text('Correcting VF-00007 – Rejected, not saved'), findsOneWidget);
    expect(find.text('Rejected by suraj khandagale: litres are 12'), findsOneWidget);
    expect(find.text('Photos sent with it: 1 – they stay with it; a new photo of the same kind takes its place.'), findsOneWidget);
    final litres = find.byWidgetPredicate((w) => w is TextField && w.controller?.text == '10');
    expect(litres, findsOneWidget);
    await t.enterText(litres, '12');
    await settle(t, 300);
    await seen(t, find.text('Send again (VF-00007)'));
    await t.tap(find.text('Send again (VF-00007)'));
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'Litres 12');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    final one = (srv.edited.last['args'] as List).single as Map;
    expect([srv.edited.last['id'], one['qty'], one['kmReading'], one['no'], one['mode'], one.containsKey('photos')], ['VF-00007', 12, 5200, 'MH-25-AJ-2169', 'KM', false], reason: 'the photos sent with it stay on the server');
    expect(find.text('VF-00007 corrected and sent again for verification (level 1) – saved when approved.'), findsOneWidget);
    // the approver's Approvals: what was corrected
    await t.tap(find.text('Open Approvals'));
    await net(t);
    expect(find.byKey(const Key('cr-fixed-VF-00006')), findsOneWidget);
    expect(find.text('Corrected by Mahesh Jadhav: KDX-130B was a typing mistake'), findsOneWidget);
    expect(find.text('• Row 2 – Machinery: KDX-130B → KDX-130'), findsWidgets);
  }, tags: ['golden']);

  testWidgets('(3.2.0) Approvals – the app\'s own screen: the counts, the requests; Approve, Reject (a reason), several at once', (t) async {
    phone(t);
    final srv = FakeServer()..crForMe = 3;
    final now = DateTime.now().toUtc().toIso8601String();
    Map<String, dynamic> req(String id, String what) => {'kind': 'Flow', 'mine': false, 'id': id, 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': 'Pending', 'at': now, 'waitSince': now, 'by': 'Mahesh Jadhav', 'waitingFor': ['Sujit Mule'], 'level': 1, 'levels': 1, 'canDecide': true, 'qty': 100, 'summary': [what],
          'history': [{'step': 'Sent', 'by': 'Mahesh Jadhav', 'at': now}]};
    srv.flowReqs.addAll([
      req('VF-00003', 'Delete diesel issue DI-000003: DLC PAVER-RCL · 16-10-2026 · Day (saved now: Litres 100)'),
      req('VF-00004', 'Add: MH-25-AJ-2169 · 16-10-2026 · Day: Litres 60'),
      req('VF-00005', 'Add: Sany 210 (No.1) · 16-10-2026 · Day: Litres 80'),
    ]);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await seen(t, find.text('Approvals').first);
    await settle(t, 300);
    await t.tap(find.text('Approvals').first);
    await net(t);
    expect(find.byKey(const Key('cr-forme')), findsOneWidget);
    expect(find.byKey(const Key('cr-VF-00003')), findsOneWidget);
    expect(find.textContaining('Delete diesel issue DI-000003'), findsOneWidget);
    expect(find.text('level 1 of 1: Sujit Mule'), findsWidgets);
    expect(srv.calls.where((c) => c.startsWith('mech:getChangeRequests')).isNotEmpty, true);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/13_approvals.png'));
    // one: Approve → asked → saved
    await tapK(t, 'ok:VF-00003');
    await settle(t, 600);
    expect(find.text('Approve this entry?'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    expect(srv.decided.last, {'id': 'VF-00003', 'approve': true, 'note': ''});
    expect(find.text('VF-00003 approved – saved.'), findsOneWidget);
    // Reject needs a reason
    await tapK(t, 'no:VF-00004');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('note-ok')));
    await settle(t, 300);
    expect(find.text('Write why the change is rejected.'), findsOneWidget, reason: 'nothing sent without a reason');
    expect(srv.decided.length, 1);
    await t.enterText(find.byKey(const Key('note-box')), 'Wrong litres');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.decided.last, {'id': 'VF-00004', 'approve': false, 'note': 'Wrong litres'});
    // several at once
    await tapK(t, 'tick-VF-00005');
    await settle(t, 300);
    expect(find.byKey(const Key('bulk-ok')), findsOneWidget);
    await tapK(t, 'bulk-ok');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.decided.last['ids'], ['VF-00005']);
    expect(srv.decided.last['approve'], true);
    expect(find.text('1 done.'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.31.5, update-147) Approvals: "Details" – the entry in full under its card; "Details of all"; several ticked – each in full before the decision', (t) async {
    // a phone's width, a long screen: every card stays built while the details open (a list builds only what is near the screen)
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final srv = FakeServer()..crForMe = 2;
    final now = DateTime.now().toUtc().toIso8601String();
    Map<String, dynamic> req(String id, String what) => {'kind': 'Flow', 'mine': false, 'id': id, 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': 'Pending', 'at': now, 'waitSince': now, 'by': 'Mahesh Jadhav', 'waitingFor': ['Sujit Mule'], 'level': 1, 'levels': 1, 'canDecide': true, 'summary': [what],
          'history': [{'step': 'Sent', 'by': 'Mahesh Jadhav', 'at': now}]};
    srv.flowReqs.addAll([req('VF-00011', 'Add: MH-25-AJ-2169 · 16-10-2026 · Day: Litres 60'), req('VF-00012', 'Add: Sany 210 (No.1) · 16-10-2026 · Night: Litres 30')]);
    srv.flowDetails['VF-00011'] = {'id': 'VF-00011', 'kind': 'Flow', 'task': 'Diesel Issue', 'action': 'New diesel issue – one entry', 'by': 'Mahesh Jadhav', 'at': now, 'status': 'Pending',
      'fields': [['Machinery', 'MH-25-AJ-2169 – Tipper · Tipper'], ['Litres', '60'], ['KM reading', '48409'], ['Driver', 'Ramesh Pawar'], ['Remark', 'night trip'], ['Date', '16-10-2026'], ['Shift', 'Day'], ['Diesel source', 'Dispenser']], 'tables': [], 'photos': 2, 'savedNow': [],
      'pics': [{'label': 'Dashboard', 'url': 'https://photos.test/a.jpg'}, {'label': 'Dispenser litres', 'url': ''}]};      // (3.31.6) the pictures
    srv.flowDetails['VF-00012'] = {'id': 'VF-00012', 'kind': 'Flow', 'task': 'Diesel Issue', 'action': 'New diesel issue – multiple entries', 'by': 'Mahesh Jadhav', 'at': now, 'status': 'Pending',
      'fields': [['Date', '16-10-2026'], ['Shift', 'Night'], ['Diesel source', 'Dispenser']],
      'tables': [{'title': 'Rows', 'cols': ['#', 'Machinery', 'Litres', 'KM reading', 'Driver'], 'rows': [['1', 'Sany 210 (No.1) – Excavator', '30', '', 'Suresh Kale'], ['2', 'JCB-07 – Backhoe', '25', '5260', '']], 'more': 0}], 'photos': 0, 'savedNow': []};
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await seen(t, find.text('Approvals').first);
    await settle(t, 300);
    await t.tap(find.text('Approvals').first);
    await net(t);
    expect(find.byKey(const Key('det-VF-00011')), findsOneWidget, reason: 'every request has its Details');
    expect(find.text('Ramesh Pawar'), findsNothing, reason: 'closed at first');
    await tapK(t, 'det-VF-00011');
    await net(t);
    expect(srv.detAsked.last, ['VF-00011']);
    expect(find.text('Ramesh Pawar'), findsOneWidget);
    expect(find.text('MH-25-AJ-2169 – Tipper · Tipper'), findsOneWidget);
    expect(find.text('Hide details'), findsOneWidget);
    // (3.31.6, update-148) its photos: the pictures, named – never a list of file names
    expect(find.byKey(const Key('det-pic-VF-00011-0')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('det-pic-VF-00011-0')), matching: find.text('Dashboard')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('det-pic-VF-00011-1')), matching: find.text('The picture was not found.')), findsOneWidget);
    // closed again – and opened again: not asked again (the same version of the request)
    await tapK(t, 'det-VF-00011');
    await settle(t, 400);
    expect(find.text('Ramesh Pawar'), findsNothing);
    await tapK(t, 'det-VF-00011');
    await net(t);
    expect(srv.detAsked.length, 1, reason: 'kept, not asked again');
    // Details of all: the Multiple entries as a table
    await tapK(t, 'det-all');
    await net(t);
    expect(srv.detAsked.last, ['VF-00012']);
    expect(find.text('Suresh Kale'), findsOneWidget);
    expect(find.text('JCB-07 – Backhoe'), findsOneWidget);
    expect(find.text('Hide all details'), findsOneWidget);
    // several ticked: each one in full in the question
    await tapK(t, 'tick-VF-00011');
    await tapK(t, 'tick-VF-00012');
    await settle(t, 300);
    await tapK(t, 'bulk-ok');
    await net(t);
    expect(find.byKey(const Key('bulk-det-VF-00011')), findsOneWidget);
    expect(find.byKey(const Key('bulk-det-VF-00012')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('bulk-det-VF-00012')), matching: find.text('Suresh Kale')), findsOneWidget);
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.decided.last['ids'], ['VF-00011', 'VF-00012']);
    expect(srv.decided.last['approve'], true);
  });

  testWidgets('(3.2.0) Approvals: the sender answers an entry sent back, or takes it back; the Super Admin\'s rules', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    final now = DateTime.now().toUtc().toIso8601String();
    srv.flowReqs.add({'kind': 'Flow', 'mine': true, 'id': 'VF-00007', 'm': 'Diesel Issue', 'task': 'Diesel Issue', 'status': 'Reverted', 'at': now, 'by': 'Sujit Mule', 'canAnswer': true, 'summary': ['Add: MH-25-AJ-2169 · 60 L'],
      'reverted': {'by': 'Shubham', 'note': 'Which tank?', 'at': now}});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await seen(t, find.text('Approvals').first);
    await settle(t, 300);
    await t.tap(find.text('Approvals').first);
    await net(t);
    expect(find.text('Which tank?'), findsOneWidget);
    await tapK(t, 'ans:VF-00007');
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'Dispenser');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(srv.decided.last, {'answer': true, 'id': 'VF-00007', 'note': 'Dispenser', 'withdraw': false});
    // the rules
    await tapK(t, 'flow-rules');
    await net(t);
    expect(find.byKey(const Key('fr-Diesel Issue')), findsOneWidget);
    expect(find.text('Mahesh Jadhav'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/14_flow_rules.png'));
    await tapK(t, 'fr-save');
    await net(t);
    final saved = srv.rulesSaved.single;
    expect((saved['tasks'] as Map)['Diesel Issue'], {'on': true, 'levels': [['mahesh@rcl.test']], 'daysBack': '', 'qtyAbove': '200'});
    expect((saved['tasks'] as Map)['Log Book'], {'on': false, 'levels': [[]], 'daysBack': '', 'qtyAbove': ''});
    expect(saved['remindHours'], '4');
  }, tags: ['golden']);

  testWidgets('(3.2.0) Reports – the app\'s own screens: the list, a report\'s filters, Generate, its tables and figures', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel'))); // (3.31.0) the reports are under Diesel (Overview first)
    await net(t);
    await t.scrollUntilVisible(find.text('Stock Register'), 300, scrollable: find.ancestor(of: find.text('Daily Inward & Issue'), matching: find.byType(Scrollable)).first);
    await settle(t, 300);
    await t.tap(find.text('Stock Register'));
    await net(t);
    expect(find.byKey(const Key('rep-go')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/15_report_filters.png'));
    await tapK(t, 'rep-go');
    await net(t);
    expect(srv.reportAsked.single['fn'], 'rptStock');
    expect(srv.reportAsked.single['from'], '2026-10-01');
    expect(srv.reportAsked.single['location'], 'Dispenser');
    expect(find.byKey(const Key('rtable-Stock register')), findsOneWidget);
    expect(find.text('Opening balance'), findsOneWidget);
    expect(find.byKey(const Key('rep-xlsx')), findsOneWidget);
    expect(find.byKey(const Key('rep-pdf')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/16_report_stock.png'));
  }, tags: ['golden']);

  testWidgets('(3.89.0, Mechanical update-214) Reports → Machinery: the Driver-wise Report and the Machinery Cost Sheet with Maintenance', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-machinery')));
    await net(t);
    expect(find.text('Driver-wise Report'), findsOneWidget);
    await t.tap(find.text('Driver-wise Report'));
    await net(t);
    await tapK(t, 'rep-go');
    await net(t);
    expect(srv.reportAsked.last['fn'], 'rptDriver');
    expect(find.byKey(const Key('rtable-Summary')), findsOneWidget);
    expect(find.text('Ramesh Pawar'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9n_report_driver.png'));
  }, tags: ['golden']);

  testWidgets('(3.89.0, Mechanical update-214) the Machinery Cost Sheet with Maintenance (its bills + the Store\'s outward)', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-machinery')));
    await net(t);
    await t.tap(find.text('Machinery Cost Sheet'));
    await net(t);
    await tapK(t, 'rep-go');
    await net(t);
    expect(srv.reportAsked.last['fn'], 'rptMachineCost');
    expect(find.text('Maintenance (₹)'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9o_report_mcost.png'));
  }, tags: ['golden']);

  testWidgets('(3.91.0, Mechanical update-216) Vehicle Booking: asked (the form), decided with the vehicle and driver by one who approves, cancelled', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Vehicle Booking'] = 'Edit'
      ..perms['Booking Approve'] = 'Edit';
    srv.bookings.addAll([
      {'id': 'VB-000001', 'from': '2099-01-10T09:00', 'to': '2099-01-10T13:00', 'placeFrom': 'Head Office', 'placeTo': 'Pune site', 'purpose': 'Site visit', 'people': 3, 'no': '', 'driver': '', 'status': 'Requested', 'by': 'ram@rcl.test', 'byName': 'Ram Patil', 'reply': '', 'remark': ''},
      {'id': 'VB-000002', 'from': '2099-01-11T10:00', 'to': '2099-01-12T18:00', 'placeFrom': 'Head Office', 'placeTo': 'Mumbai', 'purpose': 'Bank meeting', 'people': 2, 'no': 'MH-25-AJ-2169', 'driver': 'Ganesh', 'status': 'Approved', 'by': 'sujit@rcl.test', 'byName': 'Sujit Mule', 'reply': 'OK', 'remark': ''},
    ]);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    openBooking(t.element(find.byType(Scaffold).first));
    await net(t);
    expect(find.byKey(const Key('vb-VB-000001')), findsOneWidget);
    expect(find.byKey(const Key('vb-decide-VB-000001')), findsOneWidget, reason: 'one who approves decides a request');
    expect(find.byKey(const Key('vb-cancel-VB-000002')), findsOneWidget, reason: 'his own, not over: cancel');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9q_vehicle_booking.png'));
    // decided: the vehicle picked, the driver typed
    await tapK(t, 'vb-decide-VB-000001');
    await settle(t, 600);
    await tapK(t, 'vbd-no');
    await settle(t, 600);
    await pickIn(t, 'MH-25-AJ-2169');
    await t.enterText(find.descendant(of: find.byKey(const Key('vbd-driver')), matching: find.byType(TextField)), 'Suresh');
    await tapK(t, 'vbd-ok');
    await net(t);
    expect(srv.vbCalls.last, {'fn': 'decideBooking', 'id': 'VB-000001', 'x': {'approve': true, 'no': 'MH-25-AJ-2169', 'driver': 'Suresh', 'reply': ''}});
    // asked: the form
    await tapK(t, 'vb-ask');
    await net(t);
    expect(find.text('09:00 AM'), findsOneWidget, reason: '(3.209.0) AM / PM under the time box');
    expect(find.text('06:00 PM'), findsOneWidget, reason: '(3.209.0) AM / PM under the time box');
    await t.enterText(find.descendant(of: find.byKey(const Key('vbf-pto')), matching: find.byType(TextField)), 'Kolhapur 18B');
    await t.enterText(find.descendant(of: find.byKey(const Key('vbf-purpose')), matching: find.byType(TextField)), 'Inspection');
    await t.enterText(find.descendant(of: find.byKey(const Key('vbf-people')), matching: find.byType(TextField)), '4');
    // (3.209.0) the form is a little taller (the AM / PM lines): its button is built once the list is scrolled to it
    await t.scrollUntilVisible(find.byKey(const Key('vbf-send')), 200, scrollable: find.descendant(of: find.byKey(const Key('vbf')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'vbf-send');
    await net(t);
    final x = srv.vbCalls.last['x'] as Map;
    expect([srv.vbCalls.last['fn'], x['from'], x['to'], x['placeTo'], x['purpose'], x['people']], ['saveBooking', '2026-10-14T09:00', '2026-10-14T18:00', 'Kolhapur 18B', 'Inspection', '4']);
    expect(find.byKey(const Key('vb-VB-000003')), findsOneWidget, reason: 'back on the list, read again');
  }, tags: ['golden']);

  testWidgets('(3.91.0, Mechanical update-216) Vehicle Expenses: typed; the FASTag statement read, its lines on their vehicles, the ticked ones saved', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Vehicle Expenses'] = 'Edit';
    srv.vexp.addAll([
      {'id': 'VX-000001', 'date': '2026-10-05', 'no': 'MH-25-AJ-2169', 'kind': 'Toll', 'place': 'Khalapur toll', 'amount': 320, 'paidBy': 'FASTag', 'ref': '', 'txn': 'TX-1', 'source': 'Statement', 'remark': ''},
      {'id': 'VX-000002', 'date': '2026-10-09', 'no': 'MH-25-AJ-2169', 'kind': 'Parking', 'place': 'Phoenix Mall', 'amount': 80, 'paidBy': 'Cash', 'ref': '', 'txn': '', 'source': 'Hand', 'remark': ''},
    ]);
    srv.stmtAnswer = {'read': 3, 'matched': 2, 'saved': 1, 'rows': [
      {'date': '2026-10-05', 'time': '10:15', 'vehicle': 'MH25AJ2169', 'no': 'MH-25-AJ-2169', 'place': 'Khalapur toll', 'amount': 320, 'txn': 'TX-1', 'saved': 'VX-000001'},
      {'date': '2026-10-12', 'time': '11:40', 'vehicle': 'MH25AJ2169', 'no': 'MH-25-AJ-2169', 'place': 'Talegaon toll', 'amount': 1045, 'txn': 'TX-2', 'saved': ''},
      {'date': '2026-10-13', 'time': '12:00', 'vehicle': 'MH12ZZ0000', 'no': '', 'place': 'Urse toll', 'amount': 190, 'txn': 'TX-3', 'saved': ''},
    ]};
    pickStatementFile = () async => (name: 'fastag.csv', bytes: Uint8List.fromList(utf8.encode('Date,Vehicle,Plaza,Amount\n12-10-2026,MH25AJ2169,Talegaon,1045\n')));
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    openVexp(t.element(find.byType(Scaffold).first));
    await net(t);
    expect(find.byKey(const Key('vx-cars')), findsOneWidget);
    expect(find.byKey(const Key('vx-VX-000002')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9r_vehicle_expenses.png'));
    // typed
    await tapK(t, 'vx-add');
    await net(t);
    await tapK(t, 'vxf-no');
    await settle(t, 600);
    await pickIn(t, 'MH-25-AJ-2169');
    await t.enterText(find.descendant(of: find.byKey(const Key('vxf-place')), matching: find.byType(TextField)), 'Khed Shivapur toll');
    await t.enterText(find.descendant(of: find.byKey(const Key('vxf-amt')), matching: find.byType(TextField)), '245');
    await tapK(t, 'vxf-save');
    await net(t);
    expect(srv.vbCalls.last, {'fn': 'saveVexp', 'x': {'date': '2026-10-14', 'no': 'MH-25-AJ-2169', 'kind': 'Toll', 'place': 'Khed Shivapur toll', 'amount': '245', 'paidBy': 'FASTag', 'ref': '', 'remark': ''}});
    // the statement: an Excel / CSV sent as its rows; the line already saved not ticked, the one with no vehicle picked
    await tapK(t, 'vx-statement');
    await net(t);
    await tapK(t, 'vxs-pick');
    await net(t);
    expect((srv.vbCalls.last['x'] as Map)['text'], 'Date | Vehicle | Plaza | Amount\n12-10-2026 | MH25AJ2169 | Talegaon | 1045');
    expect(find.byKey(const Key('vxs-2')), findsOneWidget);
    await settle(t, 6500);      // (the toast "Saved …" of the form gone before the picture)
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9s_fastag_statement.png'));
    await tapK(t, 'vxs-no-2');
    await settle(t, 600);
    await pickIn(t, 'Sany 210 (No.1)');
    await tapK(t, 'vxs-save');
    await net(t);
    final rs = srv.vbCalls.last['rows'] as List;
    expect([srv.vbCalls.last['fn'], rs.map((r) => '${r['txn']}:${r['no']}').toList()], ['importVexp', ['TX-2:MH-25-AJ-2169', 'TX-3:Sany 210 (No.1)']], reason: 'the saved line not sent; the picked vehicle sent');
  }, tags: ['golden']);

  testWidgets('(3.2.0) Monthly Diesel & Average: the day-by-day table with its status, sideways on the phone', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel'))); // (3.31.0) the reports are under Diesel (Overview first)
    await net(t);
    await t.tap(find.text('Monthly Diesel & Average'));
    await net(t);
    await tapK(t, 'rep-go');
    await net(t);
    expect(srv.reportAsked.single['fn'], 'getMonthlyAvgReport');
    expect(srv.reportAsked.single['withReadings'], true);
    expect(find.byKey(const Key('rtable-Diesel & Average')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/17_report_monthly_avg.png'));
  }, tags: ['golden']);

  testWidgets('Entries: the day\'s diesel issues as cards; Transfer (no access) is not a tab', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await pics(t);
    // (3.1.8) a list one under the other: only the pages he may open (Transfer: no access)
    expect(find.byKey(const Key('entries-Diesel Issue')), findsOneWidget);
    expect(find.byKey(const Key('entries-Diesel Inward')), findsOneWidget);
    expect(find.byKey(const Key('entries-Transfer')), findsNothing);
    expect(find.byKey(const Key('entries-Log Book')), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/5a_entries_list.png'));
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await pics(t);
    expect(find.text('Sany 210 (No.1)'), findsOneWidget);
    expect(find.text('4 entries · 240 L'), findsOneWidget);
    expect(find.text('Transfer'), findsNothing);
    expect(find.text('New Entry'), findsOneWidget, reason: 'Edit access on Diesel Issue');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/5_entries.png'));
    await t.enterText(find.byType(TextField).first, 'maruti');
    await settle(t, 400);
    expect(find.text('MH-12-SY-6216'), findsOneWidget);
    expect(find.text('Sany 210 (No.1)'), findsNothing);
  }, tags: ['golden']);

  testWidgets('New Diesel Issue: machinery, its way (Hrs by itself), litres, the stock after, the 4 photo tiles; save', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    expect(find.byKey(const Key('scan-plate')), findsOneWidget, reason: '(3.1.8) the photo of the number plate');
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    expect(find.text('OLD-9'), findsNothing, reason: 'an Inactive machinery is not offered');
    await t.tap(find.text('Sany 210 (No.1)'));
    await settle(t, 800);
    expect(find.text('Hour meter'), findsOneWidget, reason: 'measured by Hrs – picked by itself');
    expect(find.text('Hrs · Asset Master'), findsOneWidget, reason: '(3.1.8) from the Asset Master – nothing to pick');
    expect(find.text('Meter not working'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(1), '60');
    await settle(t, 300);
    expect(find.text('Stock after this issue: 753 L'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/6_issue_form.png'));
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -700));
    await settle(t, 500);
    await pics(t);
    expect(find.text('Dispenser litres'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/7_issue_photos.png'));
    await t.tap(find.text('Save Diesel Issue'));
    await net(t);
    expect(srv.saved.single['no'], 'Sany 210 (No.1)');
    expect(srv.saved.single['qty'], 60);
    expect(srv.saved.single['mode'], 'Hrs');
    expect(find.textContaining('DI-000526'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/8_issue_saved.png'));
  }, tags: ['golden']);

  testWidgets('(3.85.0, asked 04-11-2026) NO NETWORK: the site opened before opens from this phone – Home says so; a Diesel Issue is kept on the phone at once (no question) with the stock as the phone knows it; the network back: sent by itself – kept as stock short when the stock cannot cover it', (t) async {
    phone(t);
    final srv = FakeServer(), keep = MemoryKeep();
    Session mk() => Session(Api(portalUrl: 'https://erp.test/portal', keep: keep, client: srv.client))..clock = () => DateTime(2026, 10, 14, 10, 30);
    final s1 = mk();
    await t.runAsync(() async {
      await s1.signIn('sujit@rcl.test', 'Nashik#Road848!');
      await s1.chooseSite('S1');
    });
    srv
      ..portalDown = true
      ..down = true;
    final s = mk();
    await t.runAsync(s.start);
    expect([s.stage, s.offline], [Stage.ready, true]);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    // (3.173.0) the site home first – also with no network: Vehicle
    await t.tap(find.byKey(const Key('mods-vehicle')));
    await net(t);
    expect(find.textContaining('No network – working from this phone'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9a_offline_home.png'));
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.text('New Entry').first);
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)'));
    await settle(t, 800);
    await t.enterText(find.byType(TextField).at(1), '60');
    await settle(t, 300);
    expect(find.textContaining('No network – stock at Dispenser as this phone knows it: 813 L → after this issue 753 L'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9b_offline_issue.png'));
    await t.tap(find.text('Save Diesel Issue'));
    await net(t);
    expect(srv.saved, isEmpty, reason: 'nothing reached the server');
    expect(s.kept.single['fn'], 'saveDieselIssue');
    expect(s.kept.single['made'], FakeServer.stamp, reason: 'with the server\'s last stamp');
    expect(find.textContaining('Kept on this phone'), findsWidgets);
    // the network is back: the live tick – the Portal and the site again, then the entry, as stock short
    srv
      ..portalDown = false
      ..down = false
      ..short = true;
    for (var i = 0; i < 6 && (s.offline || s.kept.isNotEmpty); i++) {      // (a tick of the live loop may be running: the next one)
      await t.runAsync(s.liveTick);
      await settle(t, 1000);
    }
    expect(s.offline, false);
    expect(s.kept, isEmpty);
    expect(srv.metas.lastWhere((m) => m['fn'] == 'saveDieselIssue'), {'fn': 'saveDieselIssue', 'made': FakeServer.stamp, 'short': true});
  }, tags: ['golden']);

  testWidgets('(3.76.0, Mechanical update-203) Diesel Issue: a tank check due with the fill – its box; not saved without it; saved with it', (t) async {
    phone(t);
    final srv = FakeServer()..tankDueAns = {'no': 'Sany 210 (No.1)', 'date': '2026-10-14', 'due': true, 'days': 7, 'last': '2026-10-05', 'start': '2026-10-06', 'cap': 300, 'gone': 8};
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)'));
    await net(t);
    expect(srv.tankDueAsked.last, {'no': 'Sany 210 (No.1)', 'date': '2026-10-14'});
    await t.enterText(find.byType(TextField).at(1), '60');
    await settle(t, 300);
    await seen(t, find.byKey(const Key('f-tc')));
    await settle(t, 300);
    expect(find.text('the last one on 05-10-2026, a check every 7 days. Measure the tank before filling.'), findsOneWidget);
    await t.tap(find.text('Save Diesel Issue'));
    await net(t);
    expect(srv.saved, isEmpty, reason: 'not sent without the check');
    expect(find.text('Tank check due: type the diesel found in the tank before filling.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('f-tc-ph')), '40');
    await t.enterText(find.byKey(const Key('f-tc-rs')), 'dip stick');
    await t.tap(find.text('Save Diesel Issue'));
    await net(t);
    expect(srv.saved.single['tc'], {'physical': 40, 'reason': 'dip stick'});
    expect(find.textContaining('DI-000526'), findsOneWidget);
  });

  testWidgets('(3.29.0, update-139) A machinery measured by KM and Hrs: a 5th photo, the Hour meter; one with one reading: the 4 photos', (t) async {
    phone(t);
    final srv = FakeServer();
    srv.master.add({'id': 'MH-46-TM-1001', 'no': 'MH-46-TM-1001', 'name': 'Transit Mixer', 'type': 'Transit Mixer', 'owner': 'RCL', 'ownership': 'Own', 'supply': 'Company', 'status': 'Active',
      'modes': ['KM', 'Hrs', 'KM + Hrs'], 'modesX': [], 'meterKm': true, 'meterHr': true, 'worksOn': ['KM', 'Hrs'], 'unit': 'KM + Hrs', 'kmStd': 3, 'hrStd': 4, 'activeFrom': '2026-09-01', 'inactiveFrom': ''});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('MH-46-TM-1001'));
    await settle(t, 800);
    expect(find.text('KM + Hrs · Asset Master'), findsOneWidget);
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -900));
    await settle(t, 500);
    for (final k in ['dash', 'hrs', 'veh', 'pump', 'reg']) {
      expect(find.byKey(Key('photo-$k')), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('photo-bill')), findsNothing, reason: '(3.90.0) no Pump bill at a site with stock');
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, 1400));
    await settle(t, 500);
    await t.tap(find.text('MH-46-TM-1001').first);
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)'));
    await settle(t, 800);
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -900));
    await settle(t, 500);
    expect(find.byKey(const Key('photo-dash')), findsOneWidget);
    expect(find.byKey(const Key('photo-hrs')), findsNothing, reason: 'measured by Hrs only: its hour meter is the dashboard photo');
  });

  testWidgets('(3.1.13, update-120) Diesel Inward: the bill copies – "Take photo" / "Choose photos"; an edit shows its copies, one taken out is saved', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Diesel Inward'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Inward')));
    await net(t);
    // the details: how many copies
    await t.tap(find.text('IOC Bunk').first);
    await settle(t, 800);
    expect(find.text('Bill copy'), findsOneWidget);
    expect(find.text('2 photos'), findsOneWidget);
    await t.tap(find.text('Change'));
    await net(t);
    // (3.106.0) the bill's photos are the first thing of the form now – nothing to scroll to
    expect(find.byKey(const Key('bills')), findsOneWidget);
    expect(find.byKey(const Key('bill-0')), findsOneWidget, reason: 'its 2 copies, read from the server');
    expect(find.byKey(const Key('bill-1')), findsOneWidget);
    expect(find.byKey(const Key('bill-camera')), findsOneWidget);
    expect(find.byKey(const Key('bill-gallery')), findsOneWidget);
    expect(srv.calls.where((c) => c == 'mech:getInwardPhotos').length, 1);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/12_inward_bills.png'));
    await t.tap(find.byKey(const Key('bill-x-1')));
    await settle(t, 400);
    expect(find.byKey(const Key('bill-1')), findsNothing, reason: 'taken out');
    await t.tap(find.text('Save the change'));
    await net(t);
    expect(srv.saved.last['update'], 'IN-000050');
    expect(srv.saved.last['photos'], [{'p': 'inward/2026-10/00000000-0000-0000-0000-000000000001.jpg'}], reason: 'the list as it is now');
  }, tags: ['golden']);

  testWidgets('(3.274.0, Mechanical update-396) Fuel Transfer: its photos – "See the photos"; an edit shows them, one taken out is saved', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Diesel Transfer'] = 'Edit'
      ..transfers = [{'id': 'TR-000007', 'date': '2026-10-14', 'shift': 'Day', 'from': 'VTR Store', 'to': 'Dispenser', 'qty': 150, 'remark': '', 'ph': 2, 'ver': 'v7'}];
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Transfer')));
    await net(t);
    await t.tap(find.textContaining('VTR Store').first);
    await settle(t, 800);
    await t.tap(find.byKey(const Key('ed-photos')));
    await net(t);
    expect(find.byKey(const Key('dp-1'), skipOffstage: false), findsOneWidget, reason: 'its two photos');
    expect(srv.calls.where((c) => c == 'mech:getTransferPhotos').length, 1);
    await t.pageBack();
    await settle(t, 800);
    await t.tap(find.text('Change'));
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('bill-gallery')), 300, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    expect(find.text('Photo 2'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s274_transfer_photos.png'));
    await t.tap(find.byKey(const Key('bill-x-1')));
    await settle(t, 400);
    await t.tap(find.text('Save the change'));
    await net(t);
    expect((srv.saved.last['update'], srv.saved.last['qty']), ('TR-000007', 150));
    expect(srv.saved.last['photos'], [{'p': 'transfer/2026-10/00000000-0000-0000-0000-000000000001.jpg'}]);
  }, tags: ['golden']);

  testWidgets('(Mechanical update-145) a Diesel Issue opened for a change sends back the version it had when it was opened', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Diesel Issue'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await seen(t, find.text('MH-25-AJ-2169').first); // (UI V3: clear of the floating bar)
    await t.tap(find.text('MH-25-AJ-2169').first);      // (a machinery of this site's Master: the form can be saved)
    await settle(t, 800);
    await seen(t, find.text('Change'));
    await t.tap(find.text('Change'));
    await net(t);
    await seen(t, find.text('Save the change'));
    await settle(t, 600);
    await t.tap(find.text('Save the change'));
    await net(t);
    expect(srv.saved.last['update'], 'DI-000520');
    expect(srv.saved.last['ver'], 'v520', reason: 'changed by someone else since it was opened → the server refuses it');
  });

  testWidgets('(3.1.13) a new Diesel Inward: the bill copy box; saved without copies – nothing about them sent (as before)', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Diesel Inward'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Inward')));
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.enterText(find.byType(TextField).at(0), 'IOC Bunk');
    await t.enterText(find.byType(TextField).at(1), '500');
    await t.enterText(find.byType(TextField).at(2), '90');
    await settle(t, 300);
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -900));
    await settle(t, 600);
    expect(find.byKey(const Key('bill-camera')), findsOneWidget);
    expect(find.byKey(const Key('bill-gallery')), findsOneWidget);
    expect(find.byKey(const Key('bill-0')), findsNothing);
    await t.tap(find.text('Save Diesel Inward'));
    await net(t);
    expect(srv.saved.single['pump'], 'IOC Bunk');
    expect(srv.saved.single.containsKey('photos'), false);
  });

  /* (20-11-2026, the Portal's step 14 – his decision: "app open krel user terms and condition pop up yeil … allow decline … decline kel tr
   * attendance mark nahi krta yet … kuthun pn deta yaw … user ne allow kel ki te data store aswa") the notice once on opening. */
  testWidgets('(3.152.0) the app\'s terms / location notice: once on opening; Decline opens the app and records nothing; Me → Privacy & permissions → Allow is recorded on the Portal', (t) async {
    phone(t);
    final srv = FakeServer()..consentNeed = AppConsent.version;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('consent-allow')), findsOneWidget);
    expect(find.byKey(const Key('tab-me')), findsNothing, reason: 'the notice first');
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(AppConsent.ok(s), false);
    await t.tap(find.byKey(const Key('consent-decline')));
    await net(t);
    expect(find.byKey(const Key('consent-allow')), findsNothing);
    expect(srv.calls.contains('portal:appConsent'), false, reason: 'Decline records nothing');
    expect(AppConsent.ok(s), false, reason: 'attendance stays closed until he allows');
    expect(await t.runAsync(() => AppConsent.popupOnOpen(s)), false, reason: 'asked once: not shown again on opening');
    // from Me, at any time
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await t.ensureVisible(find.byKey(const Key('me-privacy')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('me-privacy')));
    await net(t);
    expect(find.byKey(const Key('consent-allow')), findsOneWidget);
    await t.tap(find.byKey(const Key('consent-allow')));
    await net(t);
    expect(find.byKey(const Key('consent-allow')), findsNothing);
    expect(srv.consentSent.single['version'], AppConsent.version);
    expect(AppConsent.ok(s), true);
    expect(srv.consentNeed, '');
  });

  testWidgets('Me: name, role, site, version, sign out', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await pics(t);
    expect(find.text('Sujit Mule'), findsOneWidget);
    expect(find.text('Check Update'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Super Admin'), findsNothing, reason: '(3.17.0) the console is the Super Admin\'s only');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9_me.png'));
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    expect(find.text('Monthly Diesel Issue'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.20.1) no network when the app opens: "No connection – you are still signed in", Try again – never the sign-in', (t) async {
    phone(t);
    final srv = FakeServer()
      ..portalSignedIn = true
      ..portalDown = true;
    final keep = MemoryKeep()..data['portal_cookie'] = 'rcl_portal=abc123';
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: keep, client: srv.client))
      ..retryEvery = const Duration(hours: 1)
      ..clock = (() => DateTime(2026, 10, 14, 10, 30));
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await settle(t);
    expect(s.stage, Stage.waiting);
    expect(find.byKey(const Key('wait-title')), findsOneWidget);
    expect(find.textContaining('You are still signed in'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing, reason: 'not the sign-in screen');
    await pics(t);
    await t.pump(const Duration(milliseconds: 400)); // (3.39.0) the road photo comes in softly (260 ms)
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/0_no_network.png'));
    srv.portalDown = false;
    await t.tap(find.byKey(const Key('wait-again')));
    await net(t);
    expect(s.stage, Stage.pickSite, reason: 'the network is back: his sites, nothing typed');
  }, tags: ['golden']);

  testWidgets('(15-10-2026) a new user: his own password set right here – the three boxes, the two new ones must match, then the app opens', (t) async {
    phone(t);
    final srv = FakeServer()..mustChange = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await settle(t);
    await t.enterText(find.byType(TextField).at(0), 'sujit@rcl.test');
    await t.enterText(find.byType(TextField).at(1), 'Nashik#Road848!');
    await t.tap(find.byKey(const Key('login-go')));
    await net(t);
    expect(s.stage, Stage.setPassword);
    expect(find.text('Set your own password'), findsOneWidget);
    expect(find.text('तुमचा स्वतःचा password बनवा'), findsNothing, reason: '(20-11-2026) the app is English by default – no Marathi second line / mix');
    expect(find.byType(TextField), findsNWidgets(3));
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1b_own_password.png'));
    await t.enterText(find.byType(TextField).at(0), 'Nashik#Road848!');
    await t.enterText(find.byType(TextField).at(1), 'Mule#2026x');
    await t.enterText(find.byType(TextField).at(2), 'Mule#2026y');
    await seen(t, find.text('Save and open'));
    await settle(t, 400);
    await t.tap(find.text('Save and open'));
    await settle(t, 600);
    expect(find.textContaining('The two new passwords are not the same.'), findsOneWidget);
    expect(srv.calls, isNot(contains('portal:changePassword')));
    await t.enterText(find.byType(TextField).at(2), 'Mule#2026x');
    await settle(t, 600);
    await seen(t, find.text('Save and open'));      // (on a small phone the button may be below the screen's end)
    await settle(t, 400);
    await t.tap(find.text('Save and open'));
    await net(t);
    expect(srv.newPassword, 'Mule#2026x');
    expect(s.stage, Stage.pickSite);
  }, tags: ['golden']);

  testWidgets('Less motion asked on the phone: the sign-in screen is complete at once', (t) async {
    phone(t);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final s = make(FakeServer());
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('login-go')), findsOneWidget);
    final op = t.widget<Opacity>(find.ancestor(of: find.text('INTEGRATED CONSTRUCTION MANAGEMENT'), matching: find.byType(Opacity)).first);
    expect(op.opacity, 1);
  });

  testWidgets('Log Book (native): the day\'s entries, the machinery still without one; a new entry – Start from the last one, Close typed – saved', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last); // (3.31.0) the module (the tile of today's entries is Logbook too)
    await net(t);
    await pics(t);
    expect(find.text('Log Book'), findsOneWidget);
    expect(find.text('130 km'), findsOneWidget);
    expect(find.text('Idle'), findsOneWidget);
    expect(find.text('2 machinery without Log Book'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/10_logbook.png'));
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169'));
    await net(t);
    expect(find.text('KM reading'), findsOneWidget, reason: 'its one way (KM) is picked by itself');
    expect(find.widgetWithText(TextField, 'Start'), findsOneWidget);
    expect((t.widget<TextField>(find.widgetWithText(TextField, 'Start')).controller!).text, '15230', reason: 'the Start comes from its last entry');
    await t.enterText(find.widgetWithText(TextField, 'Close'), '15350');
    await settle(t, 300);
    expect(find.text('Work: 120 km'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/11_log_form.png'));
    await t.tap(find.text('Save Log Book'));
    await net(t);
    final row = srv.logSaved.single;
    expect([row['no'], row['date'], row['shift'], row['mode'], row['openingKm'], row['closingKm']], ['MH-25-AJ-2169', '2026-10-14', 'Day', 'KM', 15230, 15350]); // (14-10-2026: Day / Night by the time – 10:30 is Day)
    expect(find.text('Log Book saved'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.31.2 – update-143) a shift already saved: the new entry is added to it as its next work – said on the form, Start at its Close, no ½ day; saved', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..addTo = {'rows': 1, 'kind': 'hr', 'mode': 'Hrs', 'closeKm': '', 'closeHr': 4712, 'stock': 40, 'lastWork': '', 'sameOk': true};
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)'));
    await net(t);
    expect(find.text('Work 2 of this day'), findsOneWidget, reason: '(Mechanical update-362) only "Work 2 of this day" – the web\'s tag');
    expect(find.textContaining('is already saved'), findsNothing, reason: '(Mechanical update-362) no "already saved" line – it read as an error');
    expect(find.textContaining('already on the saved entry'), findsOneWidget, reason: 'the diesel of the shift is on the saved entry');
    expect((t.widget<TextField>(find.widgetWithText(TextField, 'Start')).controller!).text, '4712', reason: 'it starts at the saved Close');
    expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, '½ day')).onSelected, isNull, reason: 'the ½ day stays on the saved entry');
    await t.enterText(find.widgetWithText(TextField, 'Close'), '4715');
    await settle(t, 300);
    await t.tap(find.text('Save Log Book'));
    await net(t);
    final row = srv.logSaved.single;
    expect([row['no'], row['mode'], row['openingHr'], row['closingHr'], row['half'], row['add']], ['Sany 210 (No.1)', 'Hrs', 4712, 4715, false, 1], reason: 'marked "add": the server adds it to the saved entry');
    expect(find.text('Added to the entry already saved for this shift'), findsOneWidget);
  });

  testWidgets('Log Book: a water tanker\'s entry is a card per trip (Trip 1, Trip 2), each with Change / Delete; Change opens that trip on the tanker screen', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..tanker = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last); // (3.31.0) the module (the tile of today's entries is Logbook too)
    await net(t);
    await pics(t);
    await t.scrollUntilVisible(find.text('10:30 – 10:36'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Challan 123'), findsOneWidget, reason: 'the first trip, its own card');
    expect(find.text('07:35 – 07:50'), findsOneWidget);
    expect(find.text('Challan 18522'), findsOneWidget);
    expect(find.text('Trip 1'), findsOneWidget);
    expect(find.text('Trip 2'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/13_tanker_trips.png'));
    await t.tap(find.text('Challan 123'));
    await settle(t, 800);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await t.tap(find.text('Change'));
    await net(t);
    await pics(t);
    expect(find.text('Changing trip 1 of Day – challan 123'), findsOneWidget);
    expect(find.text('Save change'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/14_tanker_change.png'));
    await t.tap(find.text('Save change'));
    await net(t);
    final call = srv.tankerCalls.single;
    expect([call['action'], call['no'], call['shift'], call['n'], call['c'], (call['trip'] as Map)['c'], (call['trip'] as Map)['a'], call['to']], ['updateTankerTrip', 'MH-04-J-9844', 'Day', 1, '123', '123', '07:35', 'Day']);
  }, tags: ['golden']);

  testWidgets('My settings: default site, usual shift, diesel place, Log Book way, text size, mobile, photo, password', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await t.tap(find.text('My settings'));
    await net(t);
    expect(find.text('Default site'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Change password'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Change password'), findsOneWidget);
    await t.scrollUntilVisible(find.text('My usual shift'), -200, scrollable: find.byType(Scrollable).last);
    // (3.97.0) the list is a row longer (Site mode): the row brought clear of the bar at the top before the tap
    final list = find.ancestor(of: find.text('My usual shift'), matching: find.byType(Scrollable)).first;
    await t.drag(list, const Offset(0, 250));
    await settle(t, 400);
    await t.tap(find.text('My usual shift'));
    await settle(t, 600);
    await t.tap(find.text('Night').last);
    await net(t);
    expect(srv.prefs['shift'], 'Night');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/12_settings.png'));
  }, tags: ['golden']);

  testWidgets('(15-10-2026) App language: मराठी chosen in My settings – saved with his account, the whole app in Marathi; then हिंदी', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await t.tap(find.text('My settings'));
    await net(t);
    await t.scrollUntilVisible(find.text('App language'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('ॲपची भाषा'), findsNothing, reason: '(20-11-2026) the default is English only – no Marathi second line under "App language"');
    await t.tap(find.text('App language'));
    await settle(t, 600);
    await t.tap(find.text('मराठी').last);
    for (var i = 0; i < 60 && Lang.i.code != 'mr'; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await t.pump(const Duration(milliseconds: 50)); // (the words are read from the app's files; what follows runs on a pump)
    }
    expect(Lang.i.code, 'mr');
    await net(t);
    expect(srv.prefs['appLang'], 'mr');
    expect(srv.prefs['lang'], 'mr', reason: 'the help of the web follows');
    expect(Lang.i.code, 'mr');
    expect(find.text('App language'), findsNothing);
    expect(find.text('ॲपची भाषा'), findsOneWidget, reason: 'the row in Marathi – once, no English line');
    expect(find.text('माझ्या सेटिंग्ज'), findsOneWidget);
    expect(find.text('My settings'), findsNothing);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/13_settings_marathi.png'));
    await t.pageBack();
    await net(t);
    await t.tap(find.byKey(const Key('tab-home')));
    await net(t);
    await pics(t);
    expect(find.text('Machinery'), findsNothing);
    expect(find.text('यंत्रे'), findsOneWidget, reason: 'the module tile in the app\'s own Marathi');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/14_home_marathi.png'));
    // हिंदी
    unawaited(s.setLanguage('hi'));
    for (var i = 0; i < 60 && Lang.i.code != 'hi'; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await t.pump(const Duration(milliseconds: 50)); // (the words are read from the app's files; what follows runs on a pump)
    }
    expect(Lang.i.code, 'hi');
    await net(t);
    expect(srv.prefs['appLang'], 'hi');
    expect(find.text('यंत्रे'), findsNothing, reason: 'not the Marathi words in Hindi');
    expect(find.text(tr('Machinery')), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/15_home_hindi.png'));
  }, tags: ['golden']);

  /* ---------------- (3.4.0) Machinery: Asset Master and the other masters – the app's own screens ---------------- */
  FakeServer editor() => FakeServer()..perms.addAll({'Master': 'Edit', 'Vendor Master': 'Edit', 'Vendor BOQ': 'Edit', 'Vehicle Compliance': 'Edit'});
  Finder box(String k) => find.descendant(of: find.byKey(Key(k)), matching: find.byType(TextField));
  Future<void> openMaster(WidgetTester t, Session s, String page) async {
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Machinery').first);
    await net(t);
    await t.tap(find.byKey(Key('mp-$page')));
    await net(t);
  }

  testWidgets('(3.4.0) Machinery → Asset Master: the dates empty (3.212.0 – every machinery), the vendor chips, papers; a machinery\'s details', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Machinery').first);
    await net(t);
    for (final p in ['Asset Master', 'Vendor Master', 'Vendor BOQ', 'Vehicle Compliance', 'Log Book Format']) {
      expect(find.byKey(Key('mp-$p')), findsOneWidget);
    }
    await t.tap(find.byKey(const Key('mp-Asset Master')));
    await net(t);
    expect(find.text('Machinery: 3'), findsOneWidget, reason: '(3.212.0, Mechanical update-337) the dates start empty: every machinery, also OLD-9 that left on 01-10-2026');
    expect(find.byKey(const Key('m-OLD-9')), findsOneWidget);
    expect(find.byKey(const Key('m-alldates')), findsNothing, reason: 'no dates – nothing to clear');
    expect(find.text('Papers: 1 expired'), findsOneWidget);
    expect(find.text('earlier: 01-06-2026 – 31-07-2026'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/18_asset_master.png'));
    expect(find.byKey(const Key('m-OLD-9')), findsOneWidget);
    await t.tap(find.byKey(const Key('vc-none')));
    await settle(t, 300);
    expect(find.byKey(const Key('m-OLD-9')), findsOneWidget);
    expect(find.byKey(const Key('m-MH-25-AJ-2169')), findsNothing);
    await t.tap(find.byKey(const Key('vc-all')));
    await settle(t, 300);
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    expect(find.text('Engine Number'), findsOneWidget);
    expect(find.text('Lifetime'), findsOneWidget);
    expect(find.byKey(const Key('md-edit')), findsOneWidget);
    expect(find.byKey(const Key('md-del')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.4.0) Asset Master read-only (View): no add, no ticks, no Edit / Delete', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Machinery').first);
    await net(t);
    expect(find.byKey(const Key('mp-Vendor BOQ')), findsNothing, reason: 'no access to Vendor BOQ');
    expect(find.byKey(const Key('mp-Log Book Format')), findsOneWidget, reason: 'Log Book Format is Master');
    await t.tap(find.byKey(const Key('mp-Asset Master')));
    await net(t);
    expect(find.byKey(const Key('m-add')), findsNothing);
    expect(find.byKey(const Key('mt-MH-25-AJ-2169')), findsNothing);
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    expect(find.byKey(const Key('md-edit')), findsNothing);
  });

  testWidgets('(3.4.0) Add machinery: the number written as the server does, KM asks its standard, Ownership from the vendor, a paper N/A – saveMaster', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Asset Master');
    await t.tap(find.byKey(const Key('m-add')));
    await net(t);
    await t.enterText(box('mf-no'), 'mh12ab1234');
    await t.enterText(box('mf-type'), 'Tipper');
    await settle(t, 300);
    expect(find.text('MH-12-AB-1234'), findsOneWidget);
    expect(t.widget<TextField>(box('mf-kmstd')).enabled, false, reason: 'no KM ticked yet');
    await tapK(t, 'mw-KM');
    await settle(t, 300);
    await t.enterText(box('mf-kmstd'), '3.2');
    await t.enterText(box('mf-owner'), 'I E Enterprises');
    await settle(t, 300);
    expect(find.text('Rental'), findsWidgets, reason: 'Ownership picked by itself from the vendor');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/19_machine_form.png'));
    // (3.59.0, Mechanical update-184: "asset master madhe papers fkt own mhanje rachana che ghenar") a Rental one: no papers
    expect(find.byKey(const Key('mna-permit')), findsNothing, reason: 'the papers only for Own machinery');
    await tapK(t, 'mf-ownership');
    await settle(t, 400);
    await t.tap(find.text('Own').last);
    await settle(t, 400);
    await tapK(t, 'mna-permit');
    await settle(t, 300);
    await tapK(t, 'mf-save');
    await net(t);
    final c = srv.masterCalls.last;
    expect((c['fn'], c['mode']), ('saveMaster', 'add'));
    final m = c['m'] as Map;
    expect(m['no'], 'MH-12-AB-1234');
    expect((m['worksOn'], m['unit'], m['kmStd'], m['hrStd']), ('KM', 'KM', 3.2, ''));
    expect((m['ownership'], m['supply'], m['status']), ('Own', 'Company', 'Active'));
    expect((m['permitUpto'], m['taxUpto']), ('NA', ''));
    expect(m.containsKey('earlier'), false, reason: 'a new machinery has no earlier periods');
    expect(s.machine('MH-12-AB-1234'), isNotNull, reason: 'the app has the new list at once');
    expect(find.text('Machinery saved.'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.4.0) Edit: what changes is shown first; a machinery made Active again – "did it come back?" – its earlier period kept', (t) async {
    phone(t);
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Asset Master');
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    await tapK(t, 'md-edit');
    await net(t);
    await t.enterText(box('mf-kmstd'), '4');
    await tapK(t, 'mf-save');
    await settle(t, 600);
    expect(find.text('Update MH-25-AJ-2169?'), findsOneWidget);
    expect(find.text('Standard Average (KM/Ltr)'), findsWidgets);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    var c = srv.masterCalls.last;
    expect((c['mode'], c['id']), ('edit', 'MH-25-AJ-2169'));
    expect((c['m'] as Map)['kmStd'], 4);
    expect((c['m'] as Map)['earlier'], [{'from': '2026-06-01', 'until': '2026-08-01'}]);
    // OLD-9 (left on 01-10-2026) made Active again – listed: the dates are empty (3.212.0)
    await t.tap(find.text('OLD-9'));
    await settle(t, 800);
    await tapK(t, 'md-edit');
    await net(t);
    await tapK(t, 'mf-status');
    await settle(t, 400);
    await t.tap(find.text('Active').last);
    await settle(t, 600);
    expect(find.text('Did OLD-9 come back to the site?'), findsOneWidget);
    await t.tap(find.byKey(const Key('m-cameback')));
    await settle(t, 400);
    await tapK(t, 'mf-save');
    await settle(t, 600);
    expect(find.text('It came back'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    c = srv.masterCalls.last;
    expect(((c['m'] as Map)['status'], (c['m'] as Map)['activeFrom'], (c['m'] as Map)['inactiveFrom']), ('Active', '2026-10-14', ''));
  });

  testWidgets('(3.4.0) Several ticked: Edit selected sends only what was changed; Delete selected – they have entries – asked again', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Asset Master');
    await t.longPress(find.text('Sany 210 (No.1)'));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('mt-MH-25-AJ-2169')));
    await settle(t, 300);
    expect(find.text('2 selected'), findsOneWidget);
    await t.tap(find.byKey(const Key('m-seledit')));
    await net(t);
    expect(find.text('Ownership – different'), findsOneWidget);
    await tapK(t, 'me-ownership');
    await settle(t, 400);
    await t.tap(find.text('Hired').last);
    await settle(t, 400);
    await t.tap(find.byKey(const Key('me-save')));
    await net(t);
    var c = srv.masterCalls.last;
    expect(c['fn'], 'editMasterMany');
    expect(c['changes'], {'ownership': 'Hired'});
    expect((c['ids'] as List).toSet(), {'Sany 210 (No.1)', 'MH-25-AJ-2169'});
    expect(find.text('2 machinery updated.'), findsOneWidget);
    await t.tap(find.byKey(const Key('mt-MH-25-AJ-2169')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('m-seldel')));
    await settle(t, 500);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    expect(find.text('1 of them already have entries'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    c = srv.masterCalls.last;
    expect((c['fn'], c['force']), ('deleteMasterMany', true));
    expect(s.machine('MH-25-AJ-2169'), isNull);
  });

  /* (3.224.0, Mechanical update-355 – his words: "ASE NKO AHE EK EK NKO LOG BOKK MADHECH ENTRY KRTA YAWI EK KAM KR ASSET MADEHCH OVERTIME ASA OPTION
   * DE"; his pick: the tick in Asset Master, the rate the BOQ's) "Overtime – Paid per hour" in Asset Master; its KM entry takes the hours typed. */
  testWidgets('(3.224.0, update-355) Asset Master: "Overtime – Paid per hour" ticked – shown first as a change, sent as Yes', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Asset Master');
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    await tapK(t, 'md-edit');
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('mf-ot')), 200, scrollable: find.byType(Scrollable).first);
    expect(t.widget<CheckboxListTile>(find.byKey(const Key('mf-ot'))).value, false, reason: 'not ticked: as before');
    await tapK(t, 'mf-ot');
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('mf-save')), 300, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'mf-save');
    await settle(t, 600);
    expect(find.text('Update MH-25-AJ-2169?'), findsOneWidget);
    final dlg = find.byType(AlertDialog);
    expect([for (final x in ['Overtime', 'No', 'Yes']) find.descendant(of: dlg, matching: find.text(x)).evaluate().length], [1, 1, 1], reason: 'the change is shown first – No → Yes');
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final c = srv.masterCalls.last;
    expect((c['mode'], (c['m'] as Map)['overtime']), ('edit', 'Yes'));
    expect(s.machine('MH-25-AJ-2169')!.overtime, true, reason: 'kept as the server keeps it');
    expect((s.machine('MH-25-AJ-2169')!.otOn('KM'), s.machine('MH-25-AJ-2169')!.otOn('Idle')), (true, false));
  });

  /* (3.242.0, Mechanical update-361 – his briefs "Minimum First Hour Billing" and "IMPORTANT ADDITIONAL REQUIREMENT": each machinery its own ON / OFF,
   * OFF by itself, a choice by hand never written over) Asset Master's "Minimum First Hour Billing": not touched – NOT sent (as saved, or its owner's
   * default, stays); ticked by hand – shown first as a change and sent as Yes; Edit selected carries it too. */
  testWidgets('(3.242.0, update-361) Asset Master: "Minimum First Hour Billing" – not sent unless changed by hand; ticked – shown first, sent as Yes', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Asset Master');
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    await tapK(t, 'md-edit');
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('mf-mfh')), 200, scrollable: find.byType(Scrollable).first);
    expect(t.widget<CheckboxListTile>(find.byKey(const Key('mf-mfh'))).value, false, reason: 'OFF by itself');
    await tapK(t, 'mf-ot');      // another change – Minimum First Hour Billing not touched
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('mf-save')), 300, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'mf-save');
    await settle(t, 600);
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('Minimum First Hour Billing')), findsNothing);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    expect((srv.masterCalls.last['m'] as Map).containsKey('mfh'), false, reason: 'not changed by hand: not sent – what was saved, or its owner\'s default, stays');
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    await tapK(t, 'md-edit');
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('mf-mfh')), 200, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'mf-mfh');
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('mf-save')), 300, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'mf-save');
    await settle(t, 600);
    final dlg = find.byType(AlertDialog);
    expect([for (final x in ['Minimum First Hour Billing', 'No', 'Yes']) find.descendant(of: dlg, matching: find.text(x)).evaluate().length], [1, 1, 1], reason: 'the change is shown first – No → Yes');
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    expect((srv.masterCalls.last['mode'], (srv.masterCalls.last['m'] as Map)['mfh']), ('edit', 'Yes'));
    expect((s.machine('MH-25-AJ-2169')!.mfh, s.machine('MH-25-AJ-2169')!.mfhOwn), (true, true), reason: 'kept as the server keeps it');
  });

  testWidgets('(3.225.0, update-357) Log Book: a car with Overtime ticked – "+ Overtime", only its From – To; Over time fills by itself; sent with its From – To', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..lbBoq = [
        {'name': 'Monthly rent', 'basis': 'Monthly', 'qty': ''},
        {'name': 'Over time', 'basis': 'Per Hour', 'qty': ''},
      ];
    srv.master[1]['overtime'] = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169'));
    await net(t);
    await t.enterText(find.widgetWithText(TextField, 'Close'), '15350');
    await settle(t, 300);
    expect(find.text('Work: 120 km'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Over time'), findsNothing, reason: 'its Over time is not typed – it comes from the time');
    await t.scrollUntilVisible(find.byKey(const Key('lg-ot-add')), 200, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'lg-ot-add');
    await settle(t, 300);
    // From: the picker's 18:00 as it opens; To: 20:00 – OK
    await tapK(t, 'lg-ot-otA');
    await settle(t, 500);
    await t.tap(find.text('OK'));
    await settle(t, 400);
    await tapK(t, 'lg-ot-otB');
    await settle(t, 500);
    await t.tap(find.text('OK'));
    await settle(t, 400);
    expect(find.text('= 2 hr overtime'), findsOneWidget);
    expect((find.text('06:00 PM').evaluate().length, find.text('08:00 PM').evaluate().length), (1, 1), reason: 'AM / PM under each box');
    await t.scrollUntilVisible(find.byKey(const Key('lg-ot-auto-Over time')), 200, scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: find.byKey(const Key('lg-ot-auto-Over time')), matching: find.text('2')), findsOneWidget, reason: 'by itself, from the time');
    expect(find.text('Work: 2 hr OT'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Save Log Book'), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Save Log Book'));
    await net(t);
    final row = srv.logSaved.single;
    expect([row['mode'], row['openingKm'], row['closingKm'], row['openingHr'], row['closingHr']], ['KM', 15230, 15350, '', '']);
    expect(row['items'], {'Over time': 2, '_otT': '18:00-20:00'}, reason: 'its From – To with its works – the server works out its hours (otByTime_), never the page');
    expect(find.text('Log Book saved'), findsOneWidget);
  });

  for (final hr in [false, true]) {
    testWidgets('(3.277.0, update-398) an excavator on Hrs with Overtime ticked: ${hr ? 'its BOQ pays per hour – no "+ Overtime"' : '"+ Overtime" – its own hours stay; its From – To is sent'}', (t) async {
      phone(t);
      final srv = FakeServer()
        ..perms['Log Book'] = 'Edit'
        ..lbBoqHr = hr;
      srv.master[0]['overtime'] = true;
      final s = await ready(t, srv);
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await t.tap(find.text('Logbook').last);
      await net(t);
      await t.tap(find.text('New Entry'));
      await net(t);
      await t.tap(find.text('Pick the machinery'));
      await settle(t, 800);
      await t.tap(find.text('Sany 210 (No.1)').last);
      await net(t);
      await t.enterText(find.widgetWithText(TextField, 'Close'), '4708');
      await settle(t, 300);
      expect(find.text('Work: 8 hr'), findsOneWidget);
      if (hr) {
        expect(find.byKey(const Key('lg-ot-add')), findsNothing);
        return;
      }
      await t.scrollUntilVisible(find.byKey(const Key('lg-ot-add')), 200, scrollable: find.byType(Scrollable).first);
      await tapK(t, 'lg-ot-add');
      await settle(t, 300);
      for (final k in ['lg-ot-otA', 'lg-ot-otB']) {
        await tapK(t, k);
        await settle(t, 500);
        await t.tap(find.text('OK'));
        await settle(t, 400);
      }
      expect(find.text('= 2 hr overtime'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Save Log Book'), 300, scrollable: find.byType(Scrollable).first);
      await t.tap(find.text('Save Log Book'));
      await net(t);
      final row = srv.logSaved.single;
      expect([row['mode'], row['openingHr'], row['closingHr']], ['Hrs', 4700, 4708]);
      expect(row['items'], {'_otT': '18:00-20:00'});
    });
  }

  testWidgets('(3.225.0, update-357) a car ticked whose BOQ has no works: its From – To alone is sent; × takes it off', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    srv.master[1]['overtime'] = true;
    srv.master[1]['otRate'] = 200;
    final s = await ready(t, srv);
    expect(s.machine('MH-25-AJ-2169')!.otRate, 200);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169'));
    await net(t);
    await t.enterText(find.widgetWithText(TextField, 'Close'), '15350');
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('lg-ot-add')), 200, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'lg-ot-add');
    await settle(t, 300);
    await tapK(t, 'lg-ot-otA');
    await settle(t, 500);
    await t.tap(find.text('OK'));
    await settle(t, 400);
    await t.scrollUntilVisible(find.text('Save Log Book'), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Save Log Book'));
    await settle(t, 600);
    expect(srv.logSaved, isEmpty, reason: 'only its From: not saved');
    expect(find.text('Overtime: type both its From and its To (or press × – no overtime).'), findsWidgets);
    await t.scrollUntilVisible(find.byKey(const Key('lg-ot-rem')), -200, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'lg-ot-rem');
    await settle(t, 300);
    await tapK(t, 'lg-ot-add');
    await settle(t, 300);
    await tapK(t, 'lg-ot-otA');
    await settle(t, 500);
    await t.tap(find.text('OK'));
    await settle(t, 400);
    await tapK(t, 'lg-ot-otB');
    await settle(t, 500);
    await t.tap(find.text('OK'));
    await settle(t, 400);
    await t.scrollUntilVisible(find.text('Save Log Book'), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Save Log Book'));
    await net(t);
    expect(srv.logSaved.single['items'], {'_otT': '18:00-20:00'});
  });

  testWidgets('(3.224.0, update-355) not ticked: the "Over time" typed on a KM entry is sent as before – no hours of its own (the server says how to tick it)', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..lbBoq = [
        {'name': 'Monthly rent', 'basis': 'Monthly', 'qty': ''},
        {'name': 'Over time', 'basis': 'Per Hour', 'qty': ''},
      ];
    final s = await ready(t, srv);
    expect(s.machine('MH-25-AJ-2169')!.otOn('KM'), false);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169'));
    await net(t);
    await t.enterText(find.widgetWithText(TextField, 'Close'), '15350');
    final ot = find.widgetWithText(TextField, 'Over time');
    await t.scrollUntilVisible(ot, 200, scrollable: find.byType(Scrollable).first);
    await t.enterText(ot, '2');
    await settle(t, 300);
    expect(find.textContaining('hr OT'), findsNothing);
    expect(find.text('Work: 120 km'), findsOneWidget);
    expect(find.byKey(const Key('lg-ot-add')), findsNothing, reason: '(3.225.0) not ticked: no "+ Overtime"');
  });

  testWidgets('(3.4.0) Vendor Master: the list; a new vendor – the GST number gives the State and the PAN, the IFSC the bank and branch – saveVendor', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vendor Master');
    expect(find.text('I E Enterprises'), findsOneWidget);
    expect(find.text('Incomplete'), findsOneWidget);
    expect(find.text('Bank: State Bank of India · ••••4321'), findsOneWidget);
    expect(find.byKey(const Key('v-mkall')), findsOneWidget, reason: 'RCL is an owner not yet saved as a vendor');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/20_vendors.png'));
    await t.tap(find.byKey(const Key('v-new')));
    await net(t);
    await t.enterText(box('vf-name'), 'Shree Ganesh Transport');
    await tapK(t, 'vf-gstreg');
    await settle(t, 400);
    await t.tap(find.text('Yes').last);
    await settle(t, 400);
    const g14 = '27ABCPE1234F1Z';
    await t.enterText(box('vf-gst'), g14 + gstCheckLetter(g14));
    await settle(t, 300);
    expect(find.textContaining('Maharashtra (27) · Individual / Proprietor · PAN ABCPE1234F filled in'), findsOneWidget);
    await t.enterText(box('vf-ifsc'), 'SBIN0001234');
    await net(t);
    expect(find.textContaining('State Bank of India – Nashik Road, Nashik, Maharashtra'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/21_vendor_form.png'));
    await t.enterText(box('vf-email'), 'v@rcl.test');      // (3.179.0) a new vendor needs its e-mail
    await settle(t, 200);
    await tapK(t, 'vf-save');
    await net(t);
    final c = srv.masterCalls.last;
    expect((c['fn'], c['mode']), ('saveVendor', 'add'));
    final v = c['v'] as Map;
    expect((v['name'], v['gstReg'], v['pan'], v['bank'], v['branch'], v['ifsc'], v['oldName']), ('Shree Ganesh Transport', 'Yes', 'ABCPE1234F', 'State Bank of India', 'Nashik Road', 'SBIN0001234', ''));
    expect(find.text('Vendor saved: Shree Ganesh Transport'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.57.0) Vendor Master: a Material Supplier (the Store\'s import) – marked, the Type filter, its type in the form; not offered for an asset\'s owner or a BOQ', (t) async {
    phone(t);
    final srv = editor();
    srv.vendors.add({'name': 'Om Hardware Bhiwandi', 'type': 'Material Supplier', 'saved': true, 'complete': false, 'machines': [], 'boqs': 0, 'gstReg': 'No', 'ver': 'v1'});
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vendor Master');
    expect(find.textContaining('material suppliers: 1'), findsOneWidget);
    await tapK(t, 'vt-mat');
    await settle(t, 300);
    expect(find.text('I E Enterprises'), findsNothing);
    expect(find.text('Om Hardware Bhiwandi'), findsOneWidget);
    expect(find.byKey(const Key('vms-Om Hardware Bhiwandi')), findsOneWidget, reason: 'marked Material Supplier');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/67_vendors_material.png'));
    await tapK(t, 'vt-bill');
    await settle(t, 300);
    expect(find.text('Om Hardware Bhiwandi'), findsNothing);
    expect(find.text('I E Enterprises'), findsOneWidget);
    await tapK(t, 'vt-mat');
    await settle(t, 300);
    await tapK(t, 've-Om Hardware Bhiwandi');
    await net(t);
    expect(find.byKey(const Key('vf-type')), findsOneWidget);
    expect(find.text('Material Supplier (Store)'), findsOneWidget);
    await t.enterText(box('vf-pan'), 'ABCDE1234F');
    await tapK(t, 'vf-save');
    await net(t);
    final v = srv.masterCalls.last['v'] as Map;
    expect((v['name'], v['type'], v['pan']), ('Om Hardware Bhiwandi', 'Material Supplier', 'ABCDE1234F'));
    // not offered: the owner of an asset, a BOQ (the server's parties list leaves it out too)
    final names = await vendorNames(s);
    expect(names, isNot(contains('Om Hardware Bhiwandi')));
    expect(names, contains('I E Enterprises'));
  }, tags: ['golden']);

  testWidgets('(3.4.0) Vendor BOQ: the list; a new BOQ – the vendor\'s machinery ticked, Per Trip with a Night trip rate – saveBoq', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vendor BOQ');
    expect(find.byKey(const Key('boq-BOQ-0001')), findsOneWidget);
    expect(find.textContaining('Monthly ₹45,000'), findsOneWidget);
    await t.tap(find.byKey(const Key('b-new')));
    await net(t);
    await tapK(t, 'bq-vendor');
    await settle(t, 400);
    await t.tap(find.text('Chalke Enterprises').last);
    await settle(t, 400);
    expect(t.widget<TextField>(box('bq-no')).controller!.text, '1');
    expect(t.widget<TextField>(box('bq-gst')).controller!.text, '18', reason: 'a GST-registered vendor: 18% at first');
    await tapK(t, 'bq-tick-MH-04-J-9844');
    await settle(t, 400);
    expect(find.byKey(const Key('bl-0')), findsOneWidget);
    await tapK(t, 'bl-basis-0-Monthly');
    await settle(t, 400);
    await t.tap(find.text('Per trip').last);
    await settle(t, 400);
    await t.enterText(find.descendant(of: find.byKey(const Key('bl-rate-0')), matching: find.byType(TextField)), '900');
    await t.enterText(find.descendant(of: find.byKey(const Key('bl-night-0')), matching: find.byType(TextField)), '1100');
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/22_boq_form.png'));
    await tapK(t, 'bq-save');
    await net(t);
    final c = srv.masterCalls.last;
    expect((c['fn'], c['mode']), ('saveBoq', 'add'));
    final b = c['b'] as Map;
    expect((b['vendor'], b['no'], b['from'], b['gstPct']), ('Chalke Enterprises', '1', '2026-10-01', '18'));
    final l = (b['lines'] as List).single as Map;
    expect((l['no'], l['basis'], l['rate'], l['nightRate'], l['diesel']), ('MH-04-J-9844', 'Per Trip', '900', '1100', 'Company'));
  }, tags: ['golden']);

  testWidgets('(3.23.0, Mechanical update-132) Vendor BOQ: the rate history machinery-wise – which rate from which date, which amendment changed it', (t) async {
    phone(t);
    final srv = editor();
    Map<String, dynamic> per(String from, String to, int amendNo, num rate) => {'from': from, 'to': to, 'boq': amendNo > 0 ? 'BOQ-0002' : 'BOQ-0001', 'boqNo': amendNo > 0 ? '2' : '1', 'amendNo': amendNo, 'of': amendNo > 0 ? '1' : '',
          'line': {'no': 'MH-25-AJ-2169', 'basis': 'Monthly', 'rate': rate, 'diesel': 'Company'}, 'woNo': 'WO-12'};
    srv.boqHist.add({'vendor': 'I E Enterprises', 'no': 'MH-25-AJ-2169', 'periods': [per('2026-09-01', '2026-09-30', 0, 45000), per('2026-10-01', '', 1, 50000)]});
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vendor BOQ');
    final list = find.byType(Scrollable).first;
    await t.scrollUntilVisible(find.byKey(const Key('bh-pick')), 200, scrollable: list);
    expect(find.text('Pick a vendor to see the rate history of each machinery – which rate from which date, and which amendment changed it.'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('bf-vendor')), -200, scrollable: list);
    await tapK(t, 'bf-vendor');
    await settle(t, 400);
    await t.tap(find.text('I E Enterprises').last);
    await settle(t, 600);
    await t.scrollUntilVisible(find.byKey(const Key('bh-MH-25-AJ-2169-1')), 200, scrollable: list);
    await settle(t, 300);
    expect(find.text('Rate history – machinery-wise'), findsOneWidget);
    expect(find.text('01-09-2026 – 30-09-2026'), findsOneWidget);
    expect(find.text('BOQ 1 – Original · WO WO-12'), findsOneWidget);
    expect(find.text('First rate'), findsOneWidget);
    expect(find.text('01-10-2026 – open'), findsOneWidget);
    expect(find.text('Amendment 1 of BOQ 1 · WO WO-12'), findsOneWidget);
    expect(find.textContaining('Changed – was Monthly ₹45,000'), findsOneWidget);
    expect(find.textContaining('Monthly ₹50,000'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/53_boq_history.png'));
  }, tags: ['golden']);

  testWidgets('(3.25.0, Mechanical update-134) Diesel Issue ⋮ → Delete entries – Super Admin: a date → saved and waiting ticked → deleted (kept); one of a submitted bill cannot be ticked; Deleted entries → a refusal said, then brought back', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    srv.sdSaved.addAll([
      {'id': 'DI-000101', 'date': '2026-10-14', 'shift': 'Day', 'no': 'MH-25-AJ-2169', 'type': 'Tipper', 'qty': 10, 'kmReading': 5100, 'hrReading': '', 'source': 'Dispenser', 'by': 'Mahesh Jadhav', 'bill': '', 'closed': false},
      {'id': 'DI-000102', 'date': '2026-10-14', 'shift': 'Day', 'no': 'SANY-210', 'type': 'Excavator', 'qty': 40, 'kmReading': '', 'hrReading': 1220, 'source': 'Dispenser', 'by': 'Sujit Mule', 'bill': 'RA-7', 'closed': false},
    ]);
    srv.sdWaiting.add({'id': 'VF-00009', 'status': 'Pending', 'label': 'Waiting for verification', 'what': 'Save Diesel Bulk', 'dates': ['2026-10-14'], 'nos': 'MH-25-AJ-2169', 'qty': 5, 'by': 'Mahesh Jadhav',
      'at': '2026-10-14T04:30:00.000Z', 'lines': ['Add: MH-25-AJ-2169 · 14-10-2026, Day – Litres 5, KM reading 5150'], 'more': 0});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.byKey(const Key('en-more')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('en-sdel')));
    await net(t);
    expect(find.text('Delete entries – Super Admin'), findsOneWidget);
    await tapK(t, 'sd-show');
    await net(t);
    expect(srv.sdAsked.last, {'fn': 'superDelList', 'from': '2026-10-14', 'to': '', 'by': '', 'no': ''});
    expect(find.text('Saved entries (2)'), findsOneWidget);
    await seen(t, find.text('Waiting for verification, returned or rejected (1)'));
    expect(find.text('Waiting for verification, returned or rejected (1)'), findsOneWidget);
    expect(find.text('In the submitted RA Bill RA-7 – delete that bill first'), findsOneWidget);
    expect(t.widget<CheckboxListTile>(find.byKey(const Key('sd-s-DI-000102'))).onChanged, isNull, reason: 'an entry of a submitted bill cannot be ticked');
    await tapK(t, 'sd-s-DI-000101');
    await tapK(t, 'sd-f-VF-00009');
    await settle(t, 300);
    expect(find.text('Delete ticked (2)'), findsOneWidget);
    await seen(t, find.byKey(const Key('sd-show')));
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/54_super_delete.png'));
    await tapK(t, 'sd-delete');
    await settle(t, 600);
    expect(find.text('Delete 2 entries?'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await net(t);
    final del = srv.sdAsked.firstWhere((x) => x['fn'] == 'superDelete');
    expect(del['ids'], ['DI-000101']);
    expect(del['flows'], ['VF-00009']);
    await seen(t, find.text('Saved entries (1)'));
    expect(find.text('Saved entries (1)'), findsOneWidget);
    await seen(t, find.text('Deleted entries (2)'));
    expect(find.text('Deleted entries (2)'), findsOneWidget);
    ScaffoldMessenger.of(t.element(find.byType(SuperDeleteScreen))).hideCurrentSnackBar();      // (the "deleted" message would lie over the list)
    await settle(t, 600);
    // brought back: one the server refuses → said, nothing back; then brought back
    srv.sdRefuse['DEL-00001'] = 'DI-000101 (MH-25-AJ-2169, 14-10-2026): that date is now in the submitted RA Bill RA-8 of I E Enterprises – it is not brought back into a submitted bill.';
    await tapK(t, 'sd-d-DEL-00001');
    await tapK(t, 'sd-back');
    await settle(t, 600);
    expect(find.text('Bring back 1 entry?'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await net(t);
    expect(find.text('Nothing brought back'), findsOneWidget);
    expect(find.textContaining('it is not brought back into a submitted bill'), findsOneWidget);
    await t.tap(find.byKey(const Key('tell-ok')));
    await settle(t, 400);
    srv.sdRefuse.clear();
    await tapK(t, 'sd-back');
    await settle(t, 600);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await net(t);
    expect(srv.sdAsked.where((x) => x['fn'] == 'superRestore').last['ids'], ['DEL-00001']);
    expect(find.text('Deleted entries (1)'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.25.0) Delete entries – Super Admin is not in the menu of anybody else', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.byKey(const Key('en-more')));
    await settle(t, 600);
    expect(find.byKey(const Key('en-find')), findsOneWidget);
    expect(find.byKey(const Key('en-sdel')), findsNothing);
  });

  testWidgets('(3.4.0) Vehicle Compliance: the counts and chips; a paper renewed (N/A) – renewDoc; Papers per type', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vehicle Compliance');
    expect(find.byKey(const Key('cp-MH-25-AJ-2169')), findsOneWidget);
    expect(find.byKey(const Key('cp-Sany 210 (No.1)')), findsNothing, reason: 'its papers are fine: not in "Needs attention"');
    expect(find.text('expired 14 days ago'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/23_compliance.png'));
    await tapK(t, 'cpr-MH-25-AJ-2169-Permit');
    await settle(t, 600);
    expect(find.text('Enter Permit'), findsOneWidget);
    await t.tap(find.byKey(const Key('cp-na')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('cp-save')));
    await net(t);
    final c = srv.masterCalls.firstWhere((x) => x['fn'] == 'renewDoc');
    expect((c['x'] as Map)['to'], 'NA');
    expect(((c['x'] as Map)['no'], (c['x'] as Map)['doc'], (c['x'] as Map)['on']), ('MH-25-AJ-2169', 'Permit', '2026-10-14'));
    await seen(t, find.byKey(const Key('cp-chips')));
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('cpc-all')), 150, scrollable: find.descendant(of: find.byKey(const Key('cp-chips')), matching: find.byType(Scrollable)).first);
    await settle(t, 300);
    await t.tap(find.byKey(const Key('cpc-all')));
    await settle(t, 300);
    expect(find.byKey(const Key('cp-Sany 210 (No.1)')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.79.0, Mechanical update-205) Vehicle Compliance – 📎 Documents: the RC Book (the earlier one seen, a new one added – sent with cmpDoc, kept with cmpFiles); a renewal with its photo', (t) async {
    phone(t);
    final p0 = pickAttFiles, c0 = attCompute;
    attCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);
    addTearDown(() {
      pickAttFiles = p0;
      attCompute = c0;
    });
    final shot = Uint8List.fromList(img.encodeJpg(img.fill(img.Image(width: 64, height: 48), color: img.ColorRgb8(40, 90, 200))));
    pickAttFiles = (h, room) async => [(name: 'rc new.jpg', bytes: shot)];
    final srv = editor()..cmpFilesOn = true;
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vehicle Compliance');
    expect(find.text('Documents (1)'), findsOneWidget, reason: 'the machinery with its files');
    await tapK(t, 'cpd-MH-25-AJ-2169');
    await net(t);
    expect(find.text('Documents – MH-25-AJ-2169'), findsOneWidget);
    expect(find.text('Latest – added 01-09-2026'), findsOneWidget, reason: 'the RC Book kept before');
    expect(find.text('rc old.jpg'), findsOneWidget);
    expect(find.text('the invoice of buying the vehicle'), findsOneWidget);
    expect(find.text('Not added yet.'), findsOneWidget, reason: 'no Tax Invoice yet');
    // a new RC Book: its photo, its RC No; the earlier one stays
    await tapK(t, 'cpd-add-RC Book');
    await settle(t, 600);
    expect(find.text('A new RC Book – the earlier ones stay.'), findsOneWidget);
    await tapK(t, 'att-cam');
    await settle(t, 800);
    expect(find.byKey(const Key('att-tile-0')), findsOneWidget);
    await t.enterText(box('cpf-no'), 'MH25AJ2169-NEW');
    await tapK(t, 'cpf-done');
    await net(t);
    expect(srv.masterCalls.where((c) => c['fn'] == 'cmpDoc').length, 1, reason: 'the photo sent once');
    final c = srv.masterCalls.lastWhere((c) => c['fn'] == 'cmpFiles')['x'] as Map;
    expect([c['no'], c['doc'], c['id'], (c['files'] as List).length, c['docNo']], ['MH-25-AJ-2169', 'RC Book', '', 1, 'MH25AJ2169-NEW']);
    expect(find.text('1 file kept with the RC Book of MH-25-AJ-2169.'), findsOneWidget);
    await settle(t, 4200);
    expect(find.text('Latest – added 14-10-2026'), findsOneWidget);
    expect(find.text('Earlier – added 01-09-2026'), findsOneWidget, reason: 'the earlier RC Book stays');
    await t.pageBack();
    await net(t);
    // a renewal (Tax – lifetime) with its photo: the files screen after the dates, the renewal with its list
    await tapK(t, 'cpr-MH-25-AJ-2169-Tax');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('cp-save')));
    await settle(t, 800);
    expect(find.text('The renewed paper (PDF / photo) – optional: press Done with no file to save the date only.'), findsOneWidget);
    await tapK(t, 'att-cam');
    await settle(t, 800);
    await tapK(t, 'cpf-done');
    await net(t);
    final r = srv.masterCalls.lastWhere((c) => c['fn'] == 'renewDoc')['x'] as Map;
    expect([r['no'], r['doc'], r['to'], (r['files'] as List).length], ['MH-25-AJ-2169', 'Tax', 'LIFETIME', 1]);
    expect(find.textContaining('with 1 file'), findsOneWidget);
  });

  testWidgets('(3.4.0) Log Book Format: a machinery set to Format C, Save – saveLbFormats; a format renamed', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Log Book Format');
    expect(find.byKey(const Key('lbm-MH-25-AJ-2169')), findsOneWidget);
    expect(find.byKey(const Key('lbo-MH-25-AJ-2169')), findsOneWidget, reason: 'its format box');
    await tapK(t, 'lbo-MH-25-AJ-2169');
    await settle(t, 400);
    await t.tap(find.text('C').last);
    await settle(t, 400);
    expect(find.text('Save (1 change not saved)'), findsOneWidget);
    await t.tap(find.byKey(const Key('lbf-save')));
    await net(t);
    expect(srv.masterCalls.last['ch'], {'MH-25-AJ-2169': 'C'});
    expect(s.machine('MH-25-AJ-2169')!.lbFormat, 'C');
    await seen(t, find.byKey(const Key('lbf-strip')));
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('lbf-ren-C')), 200, scrollable: find.descendant(of: find.byKey(const Key('lbf-strip')), matching: find.byType(Scrollable)).first);
    await settle(t, 300);
    await t.tap(find.byKey(const Key('lbf-ren-C')));
    await settle(t, 400);
    await t.enterText(find.byKey(const Key('lbf-name')), 'KM book');
    await t.tap(find.byKey(const Key('lbf-name-ok')));
    await net(t);
    expect(srv.lbNames, {'C': 'KM book'});
    expect(find.text('KM book'), findsWidgets);
  });

  /* ---------------- (3.5.0) Dashboard and Tank Check – the app's own screens ---------------- */
  testWidgets('(3.5.0) Dashboard – Diesel: the figures, the tanks, ownership, stock of each place; Tank size saved; the ownership list', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel'))); // (3.31.0) the reports are under Diesel (Overview first)
    await net(t);
    await t.tap(find.text('Dashboard'));
    await net(t);
    expect(srv.dashAsked.first['fn'], 'getDashboard');
    // (3.97.0) Home asks its figures "lite" (only the opening stock and the pending count); the Dashboard asks in full
    expect(((srv.dashAsked.first['args'] as List).first as Map)['lite'], 1, reason: 'Home\'s own call: light');
    expect([for (final x in srv.dashAsked) if (x['fn'] == 'getDashboard' && !((x['args'] as List).first as Map).containsKey('lite')) (x['args'] as List).first], contains(equals({'from': '2026-10-14', 'to': '2026-10-14'})), reason: 'it opens on Today, as the web');
    expect(find.byKey(const Key('k-open')), findsOneWidget);
    expect(find.text('19,895 Ltr'), findsOneWidget);
    expect(find.text('20,014 Ltr'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/24_dashboard.png'));
    // (3.21.0, Mechanical update-126) a number → the entries behind it, in a big sheet – only shown
    await t.tap(find.byKey(const Key('k-out')));
    await net(t);
    expect(find.byKey(const Key('num-sheet')), findsOneWidget);
    expect(srv.listAsked.last, {'fn': 'getDieselIssues', 'from': '2026-10-14', 'to': '2026-10-14'}, reason: 'the Dashboard\'s dates');
    expect(find.descendant(of: find.byKey(const Key('num-sheet')), matching: find.text('Issued to machinery')), findsOneWidget);
    expect(find.byKey(const Key('num-big')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('num-sheet')), matching: find.byType(TextField)), findsNothing, reason: 'only shown');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/24b_dashboard_entries.png'));
    await t.tap(find.descendant(of: find.byKey(const Key('num-sheet')), matching: find.byTooltip('Close')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('k-open')));
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('num-sheet')), matching: find.text('Dispenser')), findsWidgets);
    expect(find.descendant(of: find.byKey(const Key('num-sheet')), matching: find.text('19,895 Ltr')), findsOneWidget, reason: 'the sheet\'s number is the card\'s');
    await t.tap(find.descendant(of: find.byKey(const Key('num-sheet')), matching: find.byTooltip('Close')));
    await settle(t, 600);
    await t.scrollUntilVisible(find.byKey(const Key('tank-set')), 300, scrollable: find.descendant(of: find.byKey(const Key('dash-diesel')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'tank-set');
    await settle(t, 500);
    await t.enterText(find.descendant(of: find.byKey(const Key('tcap-low')), matching: find.byType(TextField)), '1500');
    await t.tap(find.byKey(const Key('tcap-save')));
    await net(t);
    expect(srv.masterCalls.last['fn'], 'saveTankSettings');
    expect((srv.masterCalls.last['x'] as Map)['low'], 1500);
    await t.scrollUntilVisible(find.byKey(const Key('own-Own')), 300, scrollable: find.descendant(of: find.byKey(const Key('dash-diesel')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'own-Own');
    await net(t);
    expect(find.text('Own – Diesel issued'), findsOneWidget);
    expect(srv.dashAsked.last['fn'], 'getOwnershipDetail');
  }, tags: ['golden']);

  testWidgets('(3.5.0) Dashboard – Log Book: the four figures, machine-wise work, pending dates – a date opens its new entry', (t) async {
    phone(t);
    final srv = editor()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel'))); // (3.31.0) the reports are under Diesel (Overview first)
    await net(t);
    await t.tap(find.text('Dashboard'));
    await net(t);
    await t.tap(find.byKey(const Key('dt-log')));
    await net(t);
    expect(srv.dashAsked.any((x) => x['fn'] == 'logDashboard'), true);
    expect(srv.dashAsked.any((x) => x['fn'] == 'pendingLog'), true);
    expect(find.byKey(const Key('lc-1')), findsOneWidget);
    expect(find.text('1 of 48'), findsOneWidget);
    expect(find.text('126 days'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/25_dash_log.png'));
    await t.scrollUntilVisible(find.byKey(const Key('pfo-MH-15-AB-0001')), 800, scrollable: find.descendant(of: find.byKey(const Key('dash-log')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'pfo-MH-15-AB-0001');
    await net(t);
    expect(find.byType(LogForm), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.5.0) Tank Check: the system says, found, the difference – saved once (saveTankCheck); the checks, Delete', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last); // (3.31.0) the module (the tile of today's entries is Logbook too)
    await net(t);
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 500);
    await t.tap(find.text('Tank Check').last);
    await net(t);
    expect(find.byKey(const Key('tcr-TC-0001')), findsOneWidget);
    expect(find.text('Reason: Leak at the hose'), findsOneWidget);
    await t.tap(find.byKey(const Key('tc-no')));
    await net(t);
    await t.tap(find.text('Sany 210 (No.1)').last);
    await net(t);
    expect(find.text('120 Ltr'), findsOneWidget);
    expect(find.text('Log Book 13-10-2026 (Day) · + 60 L given after that · tank 400 L'), findsOneWidget);
    await t.enterText(box('tc-phys'), '100');
    await settle(t, 300);
    expect(find.text('−20 Ltr'), findsOneWidget);
    expect(find.text('Less than the system (−16.67%) – ask why'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/26_tank_check.png'));
    await tapK(t, 'tc-save');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final c = srv.masterCalls.firstWhere((x) => x['fn'] == 'saveTankCheck');
    expect((c['x'] as Map)['no'], 'Sany 210 (No.1)');
    expect(((c['x'] as Map)['method'], (c['x'] as Map)['physical'], (c['x'] as Map)['date']), ('measure', 100, '2026-10-14'));
    expect(srv.rids.any((r) => r.startsWith('saveTankCheck:')), true, reason: 'saved once, with its own number');
    await tapK(t, 'tcd-TC-0001');
    await settle(t, 500);
    await t.tap(find.text('Delete').last);
    await net(t);
    expect(srv.masterCalls.last, {'fn': 'deleteTankCheck', 'id': 'TC-0001'});
  }, tags: ['golden']);

  testWidgets('(3.6.0) Edit Log Book: a machinery and dates – the entries as cards; a Close moves the next Start; Save sends the whole lot once', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last); // (3.31.0) the module (the tile of today's entries is Logbook too)
    await net(t);
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 500);
    await t.tap(find.text('Edit Log Book').last);
    await net(t);
    await tapK(t, 'lx-no');
    await net(t);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await net(t);
    await tapK(t, 'lx-q-this');
    await settle(t, 300);
    await tapK(t, 'lx-load');
    await net(t);
    expect(srv.logBulk.first, {'fn': 'getLogEditData', 'args': ['MH-25-AJ-2169', '2026-10-01', '2026-10-14']});
    expect(find.text('MH-25-AJ-2169 – Tipper'), findsOneWidget);
    expect(find.text('No changes yet'), findsOneWidget);
    final list = find.descendant(of: find.byKey(const Key('lx-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('lx-ckm-0')), 300, scrollable: list);
    await t.enterText(find.byKey(const Key('lx-ckm-0')), '15050');
    await settle(t, 500);
    expect(find.text('2 changed / new, 0 deleted'), findsOneWidget, reason: 'the next row\'s Start followed the Close');
    await t.scrollUntilVisible(find.byKey(const Key('lx-okm-1')), 300, scrollable: list);
    expect(t.widget<TextField>(find.byKey(const Key('lx-okm-1'))).controller!.text, '15050');
    await t.scrollUntilVisible(find.byKey(const Key('lxr-0')), -300, scrollable: list);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/27_log_edit.png'));
    await t.tap(find.byKey(const Key('lx-save')));
    await settle(t, 600);
    expect(find.text('Save Log Book of MH-25-AJ-2169?'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final x = srv.logBulk.firstWhere((c) => c['fn'] == 'saveLogBulk')['x'] as Map;
    final rows = (x['rows'] as List).cast<Map>();
    expect((x['no'], x['from'], x['to']), ('MH-25-AJ-2169', '2026-10-01', '2026-10-14'));
    expect(x['deleted'], isEmpty);
    expect([for (final r in rows) '${r['date']} ${r['openingKm']}-${r['closingKm']} ${r['same']}'], ['2026-10-12 15000-15050 false', '2026-10-13 15050-15100 false', '2026-10-14 15100-15230 true']);
    expect(srv.rids.any((r) => r.startsWith('saveLogBulk:')), true, reason: 'saved once, with its own number');
    expect(srv.logBulk.where((c) => c['fn'] == 'getLogEditData').length, 2, reason: 'opened again after the save');
  }, tags: ['golden']);

  testWidgets('(3.274.0, Mechanical update-396) Edit Log Book: a Start below the Close before it – "Meter changed" beside "Use it"; pressed, the row is right and "Undo" stands there; saved so', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 500);
    await t.tap(find.text('Edit Log Book').last);
    await net(t);
    await tapK(t, 'lx-no');
    await net(t);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await net(t);
    await tapK(t, 'lx-q-this');
    await settle(t, 300);
    await tapK(t, 'lx-load');
    await net(t);
    final list = find.descendant(of: find.byKey(const Key('lx-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('lx-okm-1')), 300, scrollable: list);
    await t.enterText(find.byKey(const Key('lx-okm-1')), '0.8');
    await settle(t, 500);
    await t.enterText(find.byKey(const Key('lx-ckm-1')), '20');
    await settle(t, 500);
    await t.scrollUntilVisible(find.byKey(const Key('lxnm-1')), 200, scrollable: list);
    await t.drag(list, const Offset(0, 300));
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s274_meter_changed.png'));
    await t.tap(find.byKey(const Key('lxnm-1')));
    await settle(t, 500);
    expect(find.byKey(const Key('lxnm-1')), findsNothing);
    expect(find.byKey(const Key('lxnm-x-1')), findsOneWidget, reason: 'Undo');
    await t.tap(find.byKey(const Key('lx-save')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final rows = ((srv.logBulk.firstWhere((c) => c['fn'] == 'saveLogBulk')['x'] as Map)['rows'] as List).cast<Map>();
    expect([for (final r in rows) '${r['openingKm']}-${r['closingKm']} ${r['meter']}'], ['15000-15040 null', '0.8-20 new', '20-15230 null']);
  }, tags: ['golden']);

  testWidgets('(3.243.0, Mechanical update-363) Edit Log Book: a row by Time shows EACH of its times in its own boxes – no "split:" line; × takes one away, + Time adds one; saved as it is now', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..editSplit = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 500);
    await t.tap(find.text('Edit Log Book').last);
    await net(t);
    await tapK(t, 'lx-no');
    await net(t);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await net(t);
    await tapK(t, 'lx-q-this');
    await settle(t, 300);
    await tapK(t, 'lx-load');
    await net(t);
    final list = find.descendant(of: find.byKey(const Key('lx-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('lxt-tStart-0')), 300, scrollable: list);
    expect(find.byKey(const Key('lxt-tStart-0')), findsOneWidget, reason: 'time 1: its From');
    expect(find.byKey(const Key('lxt-tEnd-0-1')), findsOneWidget, reason: 'time 2: its own To');
    expect(find.textContaining('split:'), findsNothing, reason: 'no "split:" line any more');
    expect(find.text('From (time 2)'), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('lx-tBrk-0'))).controller!.text, '', reason: 'the Break box: the break typed – none (the hour between the times is not in it)');
    expect(find.text('7 hr'), findsWidgets);
    // × on time 2: one time left (10:00 – 13:00), 3 hr
    await tapK(t, 'lxt-x-0-1');
    await settle(t, 400);
    expect(find.byKey(const Key('lxt-tEnd-0-1')), findsNothing);
    expect(find.text('3 hr'), findsWidgets);
    // + Time: an empty time 2 – red until it is whole
    await tapK(t, 'lxt-add-0');
    await settle(t, 400);
    expect(find.byKey(const Key('lxt-tStart-0-1')), findsOneWidget);
    expect(find.textContaining('time 2: enter both From and To'), findsOneWidget);
    await tapK(t, 'lxt-x-0-1');
    await settle(t, 400);
    expect(find.textContaining('time 2: enter both From and To'), findsNothing);
    await tapK(t, 'lx-save');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final row = (((srv.logBulk.firstWhere((c) => c['fn'] == 'saveLogBulk')['x'] as Map)['rows'] as List).cast<Map>()).single;
    expect((row['mode'], row['tStart'], row['tEnd'], row['tBreak'], row['same']), ('Time', '10:00', '13:00', '', false));
    expect(row['tSlots'], [['10:00', '13:00']], reason: 'it had two times – its one time now is sent as its times, so the split is not kept');
  });

  testWidgets('(3.6.0) Edit Log Book of a water tanker: its trips, one card each; a challan changed – saveTankerRange', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..tanker = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last); // (3.31.0) the module (the tile of today's entries is Logbook too)
    await net(t);
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 500);
    await t.tap(find.text('Edit Log Book').last);
    await net(t);
    await tapK(t, 'lx-no');
    await net(t);
    await t.tap(find.text('MH-04-J-9844').last);
    await net(t);
    await tapK(t, 'lx-q-this');
    await settle(t, 300);
    await tapK(t, 'lx-load');
    await net(t);
    expect(srv.logBulk.first, {'fn': 'getTankerRange', 'args': ['MH-04-J-9844', '2026-10-01', '2026-10-14']});
    await t.scrollUntilVisible(find.byKey(const Key('lt-c-1')), 300, scrollable: find.descendant(of: find.byKey(const Key('lx-list')), matching: find.byType(Scrollable)).first);
    expect(find.byKey(const Key('ltr-1')), findsOneWidget);
    expect(find.text('No changes yet'), findsOneWidget);
    await t.enterText(find.byKey(const Key('lt-c-1')), '18523');
    await settle(t, 400);
    expect(find.text('Not saved yet'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/28_log_edit_tanker.png'));
    await t.tap(find.byKey(const Key('lt-save')));
    await net(t);
    final x = srv.logBulk.firstWhere((c) => c['fn'] == 'saveTankerRange')['x'] as Map;
    expect([for (final tr in (x['trips'] as List).cast<Map>()) '${tr['date']} ${tr['shift']} ${tr['c']} ${tr['a']}-${tr['b']}'], ['2026-10-14 Day 123 07:35-07:50', '2026-10-14 Day 18523 10:30-10:36']);
    expect(find.text('No changes yet'), findsOneWidget, reason: 'opened again from what was saved');
  }, tags: ['golden']);

  testWidgets('(3.7.0) Maintenance → Breakdown: the day – a breakdown carried with its days; a breakdown needs its reason; Submit; the period report', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Breakdown'] = 'Edit'
      ..bdRich = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Maintenance'));
    await net(t);
    expect(srv.bdSent.first, {'fn': 'getBreakdowns', 'args': [{'date': '2026-10-14'}]});
    expect(find.text('Status of 14-10-2026 not submitted yet · breakdowns carried from 13-10-2026'), findsOneWidget);
    final list = find.descendant(of: find.byKey(const Key('bk-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('bk-days-MH-25-AJ-2169')), 300, scrollable: list);
    expect(find.text('5 days'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('bk-sw-Sany 210 (No.1)')), -300, scrollable: list);
    await t.tap(find.descendant(of: find.byKey(const Key('bk-sw-Sany 210 (No.1)')), matching: find.text('Breakdown')));
    await settle(t, 400);
    await t.scrollUntilVisible(find.byKey(const Key('bk-submit')), -300, scrollable: list);
    await tapK(t, 'bk-submit');
    await settle(t, 600);
    expect(find.text('Write the reason for: Sany 210 (No.1).'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('bk-reason-Sany 210 (No.1)')), 300, scrollable: list);
    await t.enterText(box('bk-reason-Sany 210 (No.1)'), 'Hydraulic problem');
    ScaffoldMessenger.of(t.element(find.byKey(const Key('bk-list')))).clearSnackBars();
    await settle(t, 600);
    await t.scrollUntilVisible(find.byKey(const Key('bk-status')), -300, scrollable: list);
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 300);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/29_breakdown.png'));
    await tapK(t, 'bk-submit');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final x = srv.bdSent.firstWhere((c) => c['fn'] == 'submitBdReport')['x'] as Map;
    expect(x['date'], '2026-10-14');
    expect([for (final r in (x['rows'] as List).cast<Map>()) '${r['no']} ${r['status']} ${r['reason']}'], ['Sany 210 (No.1) Breakdown Hydraulic problem', 'MH-25-AJ-2169 Breakdown Tyre puncture']);
    expect(srv.rids.any((r) => r.startsWith('submitBdReport:')), true, reason: 'saved once, with its own number');
    expect(find.text('✔ Submitted by Tester at 14-10-2026 18:05 – 2 machinery, 2 breakdown'), findsOneWidget);
    await t.tap(find.byKey(const Key('bt-period')));
    await settle(t, 800);
    expect(find.byKey(const Key('bpm-MH-25-AJ-2169')), findsOneWidget);
    expect(find.text('10-10 →: Tyre puncture (5 d)'), findsOneWidget);
    await t.tap(find.byKey(const Key('bt-days')));
    await settle(t, 800);
    expect(find.byKey(const Key('bkd-2026-10-13')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.8.0) Billing → Machinery Billing: a vendor picked, Build bills (the web\'s working), Idle paid, a debit note ticked, Verify & Submit; RCL Drive', (t) async {
    phone(t);
    final srv = FakeServer()..billing = true;
    srv.perms.addAll({'Machinery Billing': 'Edit', 'Saved Bills': 'Edit', 'Bill Summary': 'View', 'Machinery Payments': 'Edit', 'Vendor Ledger': 'View', 'Vendor Outstanding': 'View'});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Billing'));
    await net(t);
    for (final k in ['Machinery Billing', 'Saved Bills', 'Bill Summary', 'Machinery Payments', 'Vendor Ledger', 'Vendor Outstanding']) {
      expect(find.byKey(Key('bh-$k')), findsOneWidget, reason: k);
    }
    await tapK(t, 'bh-Machinery Billing');
    await net(t);
    expect(find.text('01-09-2026'), findsOneWidget, reason: 'last month, as the web');
    await tapK(t, 'mb-vendors');
    await settle(t, 600);
    await t.tap(find.descendant(of: find.byKey(const Key('mbv-I E Enterprises')), matching: find.byType(Checkbox)));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('mbv-done')));
    await settle(t, 600);
    await tapK(t, 'mb-build');
    await net(t);
    expect({for (final c in srv.billSent) c['fn']}, {'getLogBookList', 'logPrintExtra', 'billCorrections', 'fuelDebitFor'});
    final list = find.descendant(of: find.byKey(const Key('mb-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('mb-warn-0')), 300, scrollable: list);
    expect(find.textContaining('1 Idle day(s) – choose Paid / Not paid'), findsOneWidget);
    expect(find.text('5,431'), findsOneWidget, reason: 'A 9,000 − B 3,458 (37.14 L above the standard × ₹93.10 = 3,457.73 → 3,458) − TDS 2 % 111 (3.75.0: whole rupees)');
    // (3.208.0, Mechanical update-330) how it is counted, as on the bill: the work done line by line, the value for GST and TDS, TDS and the net
    await t.scrollUntilVisible(find.byKey(const Key('mb-calc-0')), 300, scrollable: list);
    expect(find.descendant(of: find.byKey(const Key('mb-calc-0')), matching: find.text('How the work done is counted – as on the bill')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('mb-calc-0')), matching: find.text('Workdone (A)')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('mb-calc-0')), matching: find.text('₹9,000')), findsWidgets);
    await t.scrollUntilVisible(find.text('2% × ₹5,542 = ₹111'), 300, scrollable: list);
    expect(find.text('A − B − C = ₹9,000 − ₹3,458 − ₹0'), findsOneWidget);
    expect(find.text('no GST on this bill'), findsOneWidget);
    expect(find.text('₹5,542 − TDS ₹111'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('mb-idle-0')), 300, scrollable: list);
    await tapK(t, 'mb-idle-0');
    await settle(t, 600);
    await t.tap(find.text('Paid').last);
    await settle(t, 600);
    expect(find.byKey(const Key('mb-warn-0')), findsNothing, reason: 'nothing to check once Idle is chosen');
    await t.scrollUntilVisible(find.byKey(const Key('mb-dn-0-DN-0003')), -300, scrollable: list);
    await tapK(t, 'mb-dn-0-DN-0003');
    await settle(t, 600);
    await t.scrollUntilVisible(find.byKey(const Key('mb-no-0')), 300, scrollable: list);
    expect(find.text('3,931'), findsOneWidget, reason: 'the debit note of 1,500 off the net payable');
    await t.scrollUntilVisible(find.byKey(const Key('mb-title')), -300, scrollable: list);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/30_bill_make.png'));
    await tapK(t, 'mb-submit');
    await net(t);
    expect(find.text('Verification – 1 of 1 bill ready'), findsOneWidget);
    await t.tap(find.byKey(const Key('vf-ok')));
    await net(t);
    final x = srv.billSent.firstWhere((c) => c['fn'] == 'submitBills')['x'] as Map, b = ((x['bills'] as List).single as Map);
    // (3.75.0, Mechanical update-202) in whole rupees: B 3,457.73 → 3,458, D 5,542, TDS 2 % 110.84 → 111, Net 5,431, less the note 1,500 → 3,931
    expect([b['vendor'], b['company'], b['billNo'], b['from'], b['to'], b['net']], ['I E Enterprises', 'Sketchline Industries', '8', '2026-09-01', '2026-09-30', 5431]);
    final data = b['data'] as Map;
    expect([data['idlePaid'], data['A'], data['B'], data['D'], data['H'], data['I'], data['K'], (data['dns'] as List).length, data['edited'], data['round']], [true, 9000, 3458, 5542, 111, 5431, 3931, 1, false, true]);
    expect(srv.rids.any((r) => r.startsWith('submitBills:')), true, reason: 'saved once, with its own number');
    expect(find.text('1 bill(s) verified and submitted.'), findsOneWidget);
    // (3.210.0, Mechanical update-335) after the alert the bill screen is as it opens (under the print): no vendor picked, no bill, last month
    expect(find.descendant(of: find.byKey(const Key('mb-vendors'), skipOffstage: false), matching: find.text('Pick vendors', skipOffstage: false)), findsOneWidget);
    expect(find.byKey(const Key('mb-submit'), skipOffstage: false), findsNothing);
    expect(find.text('01-09-2026', skipOffstage: false), findsOneWidget, reason: 'last month again');
    await t.pageBack();
    await net(t);
    await tapK(t, 'bh-Saved Bills');
    await net(t);
    expect(find.byKey(const Key('sb-BILL-00001')), findsOneWidget);
    expect(find.text('Superseded'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/31_bill_drive.png'));
    await t.tap(find.byKey(const Key('drv-dn')));
    await settle(t, 800);
    expect(find.byKey(const Key('dnn-DN-0003')), findsOneWidget);
    expect(find.byKey(const Key('dnb-BILL-00001')), findsOneWidget, reason: 'the diesel debit note of the bill');
  }, tags: ['golden']);

  testWidgets('(3.72.2, Mechanical update-199) Machinery Billing: the month-end tank check – the bill says it is needed, the box (what should be in the tank), the diesel found saved (saveBillTankCheck, once), the shortage debited', (t) async {
    phone(t);
    final srv = FakeServer()
      ..billing = true
      ..tankRule = true;
    srv.perms.addAll({'Machinery Billing': 'Edit'});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Billing'));
    await net(t);
    await tapK(t, 'bh-Machinery Billing');
    await net(t);
    await tapK(t, 'mb-vendors');
    await settle(t, 600);
    await t.tap(find.descendant(of: find.byKey(const Key('mbv-I E Enterprises')), matching: find.byType(Checkbox)));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('mbv-done')));
    await settle(t, 600);
    await tapK(t, 'mb-build');
    await net(t);
    final list = find.descendant(of: find.byKey(const Key('mb-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('mb-warn-0')), 300, scrollable: list);
    // 180 L issued, 500 km ÷ 3.5 = 142.86 L standard → 37.14 L should be in the tank; no check yet: nothing debited, the bill says so
    expect(find.textContaining('MH-25-AJ-2169: tank check of 30-09-2026 needed – 37.14 L should be in the tank as per the standard'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('mb-tc-0')), 300, scrollable: list);
    expect(find.text('MH-25-AJ-2169: 37.14 L as per the standard'), findsOneWidget);
    expect(find.text('opening 0 + issued 180 − standard 142.86'), findsOneWidget);
    expect(find.text('0'), findsWidgets, reason: 'B = 0 until the check (3.75.0: whole rupees)');
    await t.enterText(find.byKey(const Key('mb-tcf-0-MH-25-AJ-2169')), '20');
    await tapK(t, 'mb-tcs-0-MH-25-AJ-2169');
    await net(t);
    final sent = srv.billSent.firstWhere((c) => c['fn'] == 'saveBillTankCheck')['x'] as Map;
    expect([sent['no'], sent['from'], sent['to'], sent['physical'], sent['replace']], ['MH-25-AJ-2169', '2026-09-01', '2026-09-30', 20, false]);
    expect(srv.rids.any((r) => r.startsWith('saveBillTankCheck:')), true, reason: 'saved once, with its own number');
    expect(srv.billSent.where((c) => c['fn'] == 'logPrintExtra').length, 2, reason: 'the dates read again after the save');
    await t.scrollUntilVisible(find.byKey(const Key('mb-tc-0')), 300, scrollable: list);
    expect(find.text('found 20 L (TC-00009) → 17.14 L short – debited'), findsOneWidget);
    expect(find.text('1,596'), findsWidgets, reason: 'B = 17.14 L × ₹93.10 = 1,595.73 → 1,596 (3.75.0, whole rupees)');
    expect(find.byKey(const Key('mb-tcc-0-MH-25-AJ-2169')), findsOneWidget, reason: 'Change');
  });

  testWidgets('(3.8.0) Billing: a new debit note from the Log Book entries charged to the party; Vendor Ledger; a payment saved', (t) async {
    phone(t);
    final srv = FakeServer()..billing = true;
    srv.perms.addAll({'Machinery Billing': 'Edit', 'Saved Bills': 'Edit', 'Machinery Payments': 'Edit', 'Vendor Ledger': 'View'});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Billing'));
    await net(t);
    await tapK(t, 'bh-Saved Bills');
    await net(t);
    // (3.77.0, Mechanical update-204) a deleted bill is not in Saved Bills: it is in Deleted Bills, under its month
    expect(find.byKey(const Key('sb-BILL-00001')), findsOneWidget);
    expect(find.byKey(const Key('sb-BILL-00003')), findsNothing);
    await t.tap(find.byKey(const Key('drv-del')));
    await settle(t, 800);
    expect(find.byKey(const Key('sbx-m-2026-07')), findsOneWidget);
    expect(find.text('July 2026 – 1 deleted bill'), findsOneWidget);
    expect(find.byKey(const Key('sb-BILL-00003')), findsOneWidget);
    expect(find.textContaining('Deleted by Super Admin on 05-08-2026 – wrong rate'), findsOneWidget);
    expect(find.byKey(const Key('sbv-BILL-00003')), findsOneWidget);
    expect(find.byKey(const Key('sbd-BILL-00003')), findsNothing, reason: 'already deleted');
    await t.tap(find.byKey(const Key('drv-dn')));
    await settle(t, 800);
    await tapK(t, 'dn-open');
    await net(t);
    await t.enterText(box('dn-vendor'), 'I E Enterprises');
    await tapK(t, 'dn-fetch');
    await net(t);
    expect(srv.billSent.last['args'], [{'vendor': 'I E Enterprises', 'from': '2026-10-01', 'to': '2026-10-14'}]);
    expect(find.text('Amount 6,600.00'), findsOneWidget);
    await t.enterText(box('dn-gst'), '18');
    await settle(t, 300);
    expect(find.text('Amount 6,600.00 + GST 1,188.00 − TDS 0.00 = Total ₹ 7,788.00'), findsOneWidget);
    await tapK(t, 'dn-save');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final n = srv.billSent.firstWhere((c) => c['fn'] == 'saveDebitNote')['x'] as Map;
    expect([n['company'], n['vendor'], n['gstPct'], (n['lines'] as List).single], ['Rachana Construction Limited', 'I E Enterprises', '18',
      {'logId': 'MH-25-AJ-2169|2026-10-02|Day', 'machinery': 'MH-25-AJ-2169 Tipper', 'particular': '02-10-2026 Day – Carting for the party', 'qty': 6, 'unit': 'Hrs', 'rate': 1100}]);
    await t.pageBack();
    await net(t);
    await tapK(t, 'bh-Vendor Ledger');
    await net(t);
    await t.tap(find.byKey(const Key('vl-vendor')));
    await settle(t, 600);
    await t.tap(find.text('I E Enterprises').last);
    await net(t);
    expect(find.text('Vendor Ledger – I E ENTERPRISES'), findsOneWidget);
    expect(find.text('₹ 4,750.50'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await tapK(t, 'bh-Machinery Payments');
    await net(t);
    await t.tap(find.byKey(const Key('py-vendor')));
    await settle(t, 600);
    await t.tap(find.text('I E Enterprises').last);
    await net(t);
    expect(find.text('Balance of I E Enterprises now: ₹ 4,750.50 (opening ₹ 5,000.00 + bills ₹ 39,750.50 − paid ₹ 40,000.00)'), findsOneWidget);
    await t.enterText(box('py-amount'), '4750.50');
    await tapK(t, 'py-save');
    await net(t);
    final p = srv.billSent.firstWhere((c) => c['fn'] == 'savePayment');
    expect([(p['x'] as Map)['vendor'], (p['x'] as Map)['amount'], (p['x'] as Map)['type'], p['how']], ['I E Enterprises', '4750.50', 'Payment', 'add']);
  });

  testWidgets('(3.9.0) Administration: Users & Access – a user added with his access; the Activity Log; the Rules of the site; Read Me', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await seen(t, find.text('Administration'));
    await settle(t, 400);
    await t.tap(find.text('Administration'));
    await net(t);
    await tapK(t, 'ad-Users & Access');
    await net(t);
    expect(find.text('2 users · 2 active'), findsOneWidget);
    expect(find.text('must set password'), findsOneWidget);
    await tapK(t, 'ua-new');
    await settle(t, 400);
    await t.enterText(box('ua-new-email'), 'driver@rcl.test');
    await t.enterText(box('ua-new-name'), 'New Driver');
    await tapK(t, 'ua-p-+new-Log Book');
    await settle(t, 600);
    // (3.64.0, Mechanical update-189) a page with a date offers Admin: Edit, and its entries of an earlier day
    expect(find.text('Admin'), findsWidgets);
    await t.tap(find.text('Admin').last);
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('ua-new-pw')), 'Once#2026');
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/32_admin_users.png'));
    await tapK(t, 'ua-add');
    await net(t);
    final x = srv.adminSent.firstWhere((c) => c['fn'] == 'saveUserAdmin')['x'] as Map;
    expect([x['isNew'], x['email'], x['name'], x['active'], x['admin'], x['newPassword'], x['perms']], [true, 'driver@rcl.test', 'New Driver', true, false, 'Once#2026', {'Dashboard': 'None', 'Log Book': 'Admin', 'Machinery Billing': 'None'}]);
    expect(srv.rids.any((r) => r.startsWith('saveUserAdmin:')), true);
    expect(find.text('3 users · 3 active'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await tapK(t, 'ad-Activity Log');
    await net(t);
    expect(find.text('Entries: 2'), findsOneWidget);
    expect(find.textContaining('MH-25-AJ-2169|2026-10-13|Full Day'), findsOneWidget);
    await tapK(t, 'af-today');
    await net(t);
    expect(srv.adminSent.last['f'], {'from': '2026-10-14', 'to': '2026-10-14', 'user': '', 'module': '', 'action': '', 'q': ''});
    await t.pageBack();
    await net(t);
    await tapK(t, 'ad-Rules of this site');
    await net(t);
    await t.enterText(box('rule-back'), '3');
    await t.enterText(box('rule-note'), 'Fill the Log Book daily');
    await tapK(t, 'rule-save');
    await net(t);
    expect((srv.adminSent.last['x'] as Map)['backDays'], '3');
    expect(s.siteRules['backDays'], 3);
    // (3.74.0, Mechanical update-201) voice typing – the site's own words: the Super Admin's list and the corrections learned
    // (a hand correction taken off); saved with saveVoiceWords and given to the voice typing at once
    srv.voiceFixes = [{'h': 'aryna nagar', 'f': 'Arihant City', 'n': 2}, {'h': 'two', 'f': 'three', 'n': 1}];
    await t.pageBack();
    await net(t);
    await tapK(t, 'ad-Rules of this site');
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('vw-save')), 300, scrollable: find.ancestor(of: find.byKey(const Key('rule-save')), matching: find.byType(Scrollable)).first);
    await settle(t, 400);
    expect(find.text('“aryna nagar” → Arihant City  ×2'), findsOneWidget);
    expect(find.text('“two” → three'), findsOneWidget);
    expect(find.textContaining('Also known by themselves: 3 names'), findsOneWidget);
    await t.enterText(box('vw-words'), 'Arihant City\nYewai Naka\n ');
    await tapK(t, 'vw-del-1');
    await settle(t, 300);
    await tapK(t, 'vw-save');
    await net(t);
    expect(srv.voiceSent.last, {'fn': 'saveVoiceWords', 'x': {'words': ['Arihant City', 'Yewai Naka'], 'fixes': [{'h': 'aryna nagar', 'f': 'Arihant City'}]}});
    expect(srv.rids.any((r) => r.startsWith('saveVoiceWords:')), true, reason: 'saved once');
    expect(find.text('“two” → three'), findsNothing);
    expect(s.voiceWords['admin'], ['Arihant City', 'Yewai Naka']);
    expect(SiteWords.i.fix(['go to Yeway Naka']).text, 'go to Yewai Naka', reason: 'the voice typing has the new list at once');
    await t.pageBack();
    await net(t);
    // (3.19.1, Mechanical update-123: the opening film is gone) Company & site: nothing about a film to set; what the server
    // keeps for it goes back unchanged
    s.org = {'customer': 'Rachana Construction Limited', 'site': 'VTR Site – NH 848', 'billNames': ['Rachana Construction Limited'], 'video': 'https://film.test/f.mp4', 'intro': false};
    await tapK(t, 'ad-Company & site');
    await net(t);
    expect(find.byKey(const Key('org-customer')), findsOneWidget);
    expect(find.byKey(const Key('org-video')), findsNothing);
    expect(find.byKey(const Key('org-intro')), findsNothing);
    expect(find.text('Play the opening when the app is opened'), findsNothing);
    await tapK(t, 'org-save');
    await net(t);
    final org = srv.adminSent.last['x'] as Map;
    expect([srv.adminSent.last['fn'], org['customer'], org['billNames'], org['video'], org['intro']], ['saveOrgSettings', 'Rachana Construction Limited', ['Rachana Construction Limited'], 'https://film.test/f.mp4', false]);
    await t.pageBack();
    await net(t);
    await tapK(t, 'ad-Read Me');
    await net(t);
    expect(find.text('1. हे app काय आहे'), findsWidgets);
    expect(find.textContaining('insert into public.app_users (id, email, name, password_hash, active, admin, perm_dashboard, mobile)'), findsOneWidget);
    await t.enterText(find.byKey(const Key('rm-in-rm_ad_email')), 'boss@site.com');
    await settle(t, 400);
    expect(find.textContaining("values ('boss@site.com', 'boss@site.com', 'Admin'"), findsOneWidget, reason: 'the SQL follows what is typed');
  }, tags: ['golden']);

  testWidgets('(3.72.0) Purchase (rcl-purchase): its tile only with Purchase on the site; its own sign-in (a Portal ticket for "purchase"); the Dashboard – his sites with Purchase, the one open now; in the search', (t) async {
    phone(t);
    final srv = FakeServer();
    var s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.text('Purchase'), findsNothing, reason: 'no Purchase on this site: no tile');
    srv.purSite = true;
    s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    // (3.174.0, "vehicle madhe aat gel ki fkt vehicle related asel") Vehicle's search has no Purchase any more – the site home has it
    await t.tap(find.byKey(const Key('home-search')));
    await net(t);
    await t.enterText(find.byKey(const Key('gs-in')), 'purchase');
    await net(t);
    expect(find.ancestor(of: find.text('Purchase'), matching: find.byKey(const Key('gs-page-Dashboard'))), findsNothing, reason: 'not in Vehicle\'s search');
    await t.pageBack();
    await net(t);
    // the site home → Purchase: its own sign-in by a ticket of the Portal
    await toSiteHome(t);
    await seen(t, find.text('Purchase'));
    await settle(t, 400);
    await t.tap(find.text('Purchase'));
    await net(t);
    expect(find.byKey(const Key('pur-dash')), findsOneWidget);
    expect(srv.calls, contains('portal:go:purchase:S1'));
    expect([for (final x in srv.purSent) x['fn']], ['sso'], reason: 'its own sign-in by a ticket of the Portal');
    await t.pageBack();
    await net(t);
    // the site home → Purchase again
    await seen(t, find.text('Purchase'));
    await settle(t, 400);
    await t.tap(find.text('Purchase'));
    await net(t);
    expect(srv.purSent.length, 2, reason: 'a fresh sign-in each time it is opened');
    expect(find.byKey(const Key('pur-dash')), findsOneWidget);
    expect(find.text('Purchase Department'), findsOneWidget);
    // (3.94.0) the cards of Purchase's work come first – his sites below them
    await t.scrollUntilVisible(find.byKey(const Key('pur-site-T2')), 200, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    expect(find.descendant(of: find.byKey(const Key('pur-count')), matching: find.text('2')), findsOneWidget);
    expect(find.byKey(const Key('pur-site-S1')), findsOneWidget);
    expect(find.byKey(const Key('pur-site-T2')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pur-site-S1')), matching: find.text('Open now')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pur-site-T2')), matching: find.text('Open now')), findsNothing);
    expect(find.textContaining('Purchase Admin'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/74_purchase.png'));
    // a Purchase User: his one site
    await t.pageBack();
    await net(t);
    srv.purRole = 'user';
    await t.tap(find.text('Purchase'));
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('pur-count')), 200, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    expect(find.descendant(of: find.byKey(const Key('pur-count')), matching: find.text('1')), findsOneWidget);
    expect(find.byKey(const Key('pur-site-T2')), findsNothing);
    expect(find.textContaining('Purchase User'), findsWidgets);
  }, tags: ['golden']);

  testWidgets('(3.10.0) Store: its own sign-in (a Portal ticket); the Dashboard; the Item Master – a near name asked, saved as a different item', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await toSiteHome(t); // (3.174.0) the Store opens from its tile on the site home
    await seen(t, find.text('Store'));
    await settle(t, 400);
    await t.tap(find.text('Store'));
    await net(t);
    expect(srv.calls, contains('portal:go:store:S1'));
    expect(srv.storeSent.first, {'fn': 'sso', 'ticket': 'tk2'});
    expect(srv.storeSent[1]['cookie'], startsWith('rcl_store=S1.store1-'), reason: 'the Store\'s own sign-in, kept for its calls');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/33_store.png'));
    // (3.97.0) the work's figures are bigger cards now: the Item Master's figures further down
    await t.scrollUntilVisible(find.text('Added this month'), 300, scrollable: find.descendant(of: find.byKey(const Key('st-dash')), matching: find.byType(Scrollable)).first);
    expect(find.text('Added this month'), findsOneWidget);
    await t.tap(find.byKey(const Key('st-tab-items')));
    await settle(t, 800);
    expect(find.text('3 of 3 items'), findsOneWidget);
    await t.enterText(find.byKey(const Key('st-q')), 'filter');
    await settle(t, 400);
    expect(find.text('1 of 3 items'), findsOneWidget);
    await t.enterText(find.byKey(const Key('st-q')), '');
    await settle(t, 400);
    await t.tap(find.byKey(const Key('st-new')));
    await net(t);
    await t.enterText(box('it-name'), 'Sugaar');
    await net(t, 800);
    expect(find.text('Near: ITM-0002 Sugar'), findsOneWidget, reason: 'said while typing');
    await t.tap(find.byKey(const Key('it-unit')));
    await settle(t, 600);
    await t.tap(find.text('Kg').last);
    await settle(t, 400);
    await t.enterText(box('it-cat'), 'Canteen');
    await tapK(t, 'it-save');
    await net(t);
    expect(find.text('Is it the same item?'), findsOneWidget);
    await t.tap(find.byKey(const Key('itc-diff')));
    await net(t);
    final saves = srv.storeSent.where((x) => x['action'] == 'save').toList();
    expect([for (final x in saves) x['confirm']], [[], ['ITM-0002']]);
    expect((saves.last['item'] as Map)['name'], 'Sugaar');
    expect(find.text('4 of 4 items'), findsOneWidget, reason: 'the list read again');
  }, tags: ['golden']);

  // (3.11.0) the files made (Excel) are read back here; a file "picked" from the phone
  List<(String, Uint8List)> catchFiles() {
    final files = <(String, Uint8List)>[];
    fileSink = (b, n, m) async => files.add((n, b));
    addTearDown(() => fileSink = null);
    return files;
  }

  void pickThis(String name, List<int> bytes) {
    final orig = pickSheetFile;
    pickSheetFile = () async => (name: name, bytes: Uint8List.fromList(bytes));
    addTearDown(() => pickSheetFile = orig);
  }

  /// A widget of a long list brought into the list first (a list builds only what is near the screen).
  Future<void> reach(WidgetTester t, String key, String list) async {
    final f = find.byKey(Key(key));
    final sc = find.descendant(of: find.byKey(Key(list)), matching: find.byType(Scrollable)).first;
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 200);
    if (f.evaluate().isEmpty) {
      await t.drag(sc, const Offset(0, 3000));
      await settle(t, 400);
      if (f.evaluate().isEmpty) await t.scrollUntilVisible(f, 250, scrollable: sc);
    }
    await settle(t, 300);
  }

  // (3.54.0, Mechanical update-179) the Pending Log Book printed for a period – from the Dashboard and from the Log Book screen
  List<List<Object?>> sheetRows(Uint8List b) => readSheets(b).first.rows;

  testWidgets('(3.54.0 – Mechanical update-179) Pending Log Book – Print / Excel from the Dashboard: its period, Ownership, Vendor; each machinery with its days', (t) async {
    phone(t);
    final srv = editor()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    await t.tap(find.text('Dashboard'));
    await net(t);
    await t.tap(find.byKey(const Key('dt-log')));
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('lb-pprint')), 600, scrollable: find.descendant(of: find.byKey(const Key('dash-log')), matching: find.byType(Scrollable)).first);
    // (Mechanical update-377) All · Own · Rental in the list itself, each with its days; its Print takes the one chosen
    int days(String key) => int.parse((t.widget(find.descendant(of: find.byKey(Key(key)), matching: find.byType(RichText)).first) as RichText).text.toPlainText().split(' ').last);
    await t.scrollUntilVisible(find.byKey(const Key('lbpo-all')), 200, scrollable: find.descendant(of: find.byKey(const Key('dash-log')), matching: find.byType(Scrollable)).first);
    final all = days('lbpo-all'), own = days('lbpo-own'), rent = days('lbpo-rental');
    expect([all > 0, own + rent <= all, days('lbp-all')], [true, true, all]);
    await tapK(t, 'lbpo-own');
    await settle(t, 400);
    expect([days('lbp-all'), days('lbpo-all'), days('lbpo-rental')], [own, all, rent]);
    await tapK(t, 'lb-pprint');
    await net(t);
    expect((t.widget(find.byKey(const Key('pp-own'))) as PickField).value, 'Own', reason: 'its Print takes it');
    await t.pageBack();
    await net(t);
    await tapK(t, 'lbpo-all');
    await settle(t, 400);
    expect(days('lbp-all'), all);
    await tapK(t, 'lb-pprint');
    await net(t);
    expect(find.byType(PendPrintScreen), findsOneWidget);
    expect((t.widget(find.byKey(const Key('pp-kind'))) as PickField).value, 'period');
    expect((t.widget(find.byKey(const Key('pp-from'))) as DateField).value, '2026-09-01', reason: 'the list\'s period');
    final to = (t.widget(find.byKey(const Key('pp-to'))) as DateField).value;
    expect(to.length, 10);
    final files = catchFiles();
    final before = srv.dashAsked.length;
    await tapK(t, 'pp-xl');
    await net(t);
    final asked = srv.dashAsked.sublist(before);
    expect(asked.map((x) => x['fn']), ['pendingLog'], reason: 'the Dashboard\'s list (its access)');
    expect((asked.single['args'] as List).first, {'from': '2026-09-01', 'to': to, 'diesel': 1});
    expect(files.single.$1, 'Pending_Log_Book_2026-09-01_$to.xlsx');
    final rows = sheetRows(files.single.$2);
    expect(rows.any((r) => r.length > 1 && '${r[0]}' == '#' && '${r[1]}' == 'Machinery'), true);
    final mh = rows.firstWhere((r) => r.length > 6 && '${r[1]}'.startsWith('MH-15-AB-0001'));
    final fx = (jsonDecode(File('test/fixtures/dash/pendingLog.json').readAsStringSync()) as Map)['items'] as List;
    final n = fx.where((x) => x['no'] == 'MH-15-AB-0001' && '${x['date']}'.compareTo(to) <= 0).length;
    expect([mh[5], '${mh[6]}'.startsWith('01-10')], [n, true], reason: 'its pending days up to the To date, the first on 01-10');
  });

  testWidgets('(3.54.0 – Mechanical update-179) Pending Log Book – Print / Excel from the Log Book screen: that date (logPending – Log Book access)', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.text('2 machinery without Log Book'));
    await settle(t, 800);
    await t.tap(find.byKey(const Key('lb-pend-print')));
    await net(t);
    expect(find.byType(PendPrintScreen), findsOneWidget);
    expect((t.widget(find.byKey(const Key('pp-kind'))) as PickField).value, 'date');
    final day = (t.widget(find.byKey(const Key('pp-date'))) as DateField).value;
    final files = catchFiles();
    final before = srv.dashAsked.length;
    await tapK(t, 'pp-xl');
    await net(t);
    final asked = srv.dashAsked.sublist(before);
    expect(asked.map((x) => x['fn']), ['logPending']);
    expect((asked.single['args'] as List).first, {'from': day, 'to': day, 'diesel': 1});
    expect(files.single.$1, 'Pending_Log_Book_${day}_$day.xlsx');
  });

  /* ---------------- (3.55.0) the Store's work – the app's own screens (rcl-store api/work) ---------------- */
  Future<FakeServer> openStoreWork(WidgetTester t, {FakeServer? server}) async {
    phone(t);
    final srv = server ?? FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await toSiteHome(t); // (3.174.0) the Store opens from its tile on the site home
    await seen(t, find.text('Store'));
    await settle(t, 400);
    await t.tap(find.text('Store'));
    await net(t);
    await t.tap(find.byKey(const Key('st-tab-work')));
    await net(t);
    return srv;
  }

  List<Map<String, dynamic>> sent(FakeServer srv, String action) => srv.storeWork.where((x) => x['action'] == action).toList();

  testWidgets('(3.55.0) Store – the Work tab: the pages he was given; the Dashboard\'s figures; Material Requirements – approve one waiting for me, a new one saved', (t) async {
    final srv = await openStoreWork(t);
    for (final k in ['req', 'po', 'grn', 'issue', 'reports', 'settings']) {
      expect(find.byKey(Key('sw-$k')), findsOneWidget, reason: 'a Store Admin: $k');
    }
    expect(find.byKey(const Key('sw-purchase')), findsNothing, reason: 'Store Purchase only when given');
    expect(find.byKey(const Key('sw-req-mine')), findsOneWidget, reason: 'one waiting for my approval');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/33b_store_work.png'));
    await t.tap(find.byKey(const Key('st-tab-dashboard')));
    await net(t);
    expect(find.byKey(const Key('st-dwork')), findsOneWidget);
    expect(find.text('Waiting for my approval'), findsOneWidget);
    await t.tap(find.byKey(const Key('st-tab-work')));
    await net(t);
    await tapK(t, 'sw-req');
    await net(t);
    expect(sent(srv, 'boot').isNotEmpty, true);
    expect(find.byKey(const Key('rq-2')), findsOneWidget);
    expect(find.byKey(const Key('rq-1')), findsOneWidget, reason: 'open: pending and approved with some still to order');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/33c_store_req.png'));
    await tapK(t, 'rq-ok-2');
    await net(t);
    expect(sent(srv, 'reqDecide').single, {'action': 'reqDecide', 'nos': [2], 'ok': true});
    expect(find.text('Requirement 2 approved.'), findsOneWidget);
    // a new requirement: an item picked, its quantity
    await tapK(t, 'rq-new');
    await net(t);
    await tapK(t, 'rql-add');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('pick-ITM-0002 · Sugar (Kg)')));
    await settle(t, 600);
    await t.enterText(box('rql-q-0'), '5');
    await settle(t, 300);
    expect(find.textContaining('stock now 10.5 Kg'), findsOneWidget);
    // (3.58.0) each item its Brand and Material specification
    await seen(t, box('rql-b-0'));
    await t.enterText(box('rql-b-0'), 'Madhur');
    await seen(t, box('rql-sp-0'));
    await t.enterText(box('rql-sp-0'), 'Refined, 50 kg bags');
    await settle(t, 300);
    await tapK(t, 'rq-save');
    await net(t);
    final r = sent(srv, 'reqSave').single['req'] as Map;
    expect([r['date'], r['for_kind'], r['lines']], ['2026-10-14', 'Site work', [{'code': 'ITM-0002', 'qty': '5', 'brand': 'Madhur', 'spec': 'Refined, 50 kg bags', 'note': ''}]]);
    expect(find.textContaining('Requirement 3 saved – it waits for Level 1.'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.68.0) Store – live: the Requirements list asks "what changed?" every 2 s; another person\'s save (the site\'s last change moved) shows by itself; nothing asked while another screen is over it', (t) async {
    final srv = await openStoreWork(t);
    await tapK(t, 'sw-req');
    await net(t);
    expect(find.byKey(const Key('rq-9')), findsNothing);
    await t.pump(const Duration(milliseconds: 2500));
    await net(t);
    final asked = sent(srv, 'live').length;
    expect(asked, greaterThanOrEqualTo(1), reason: 'asked after 2 s');
    // another person makes requirement 9 at the site
    srv.storeReqs.insert(0, {'no': 9, 'date': '2026-10-14', 'need_by': null, 'for_kind': 'Site work', 'for_text': 'Ch 548+200 drain', 'status': 'Pending', 'level': 1, 'approvals': [], 'created_by': 'amol@rcl.test', 'created_name': 'Amol Patil',
      'lines': [{'line': 1, 'code': 'ITM-0002', 'name': 'Sugar', 'unit': 'Kg', 'qty': 3, 'note': '', 'ordered': 0, 'left': 0}], 'mayApprove': true, 'mine': false, 'waitFor': ['Sujit Mule']});
    srv.storeLive++;
    await t.pump(const Duration(milliseconds: 2500));
    await net(t);
    expect(find.byKey(const Key('rq-9')), findsOneWidget, reason: 'shown by itself – no pull to refresh');
    // a screen over the list: nothing asked
    await tapK(t, 'rq-new');
    await net(t);
    final before = sent(srv, 'live').length;
    await t.pump(const Duration(seconds: 5));
    await net(t);
    expect(sent(srv, 'live').length, before, reason: 'the list is under the form');
  });

  testWidgets('(3.66.0 – the Store\'s step 7) a requirement\'s photos: taken in its form and sent (reqPhotoUp), the save with their list and proofs; Photos of one made already – seen, one added (reqPhotoAdd); its print with the photos page; HO Purchase sees them', (t) async {
    final p0 = pickAttFiles, c0 = attCompute;
    attCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);
    final papers = <(String, String)>[];
    storePaperSink = (h, title) => papers.add((title, h));
    addTearDown(() {
      pickAttFiles = p0;
      attCompute = c0;
      storePaperSink = null;
    });
    final shot = Uint8List.fromList(img.encodeJpg(img.fill(img.Image(width: 64, height: 48), color: img.ColorRgb8(200, 60, 40))));
    var how = '';
    pickAttFiles = (h, room) async {
      how = h;
      return [(name: 'material.jpg', bytes: shot)];
    };
    final h1 = 'a' * 64;
    final srv = FakeServer()..storePages = {...FakeServer().storePages, 'purchase': 'Edit'};
    srv.storeReqs[1]
      ..['mine'] = true
      ..['photos'] = [{'sha': h1, 'size': 1000, 'by': 'Amol Patil', 'at': '2026-10-13T20:00:00.000Z'}];
    await openStoreWork(t, server: srv);
    await tapK(t, 'sw-req');
    await net(t);
    expect(find.text('📷 1 photo'), findsOneWidget, reason: 'the requirement with a photo says so');
    expect(find.text('Photos (1)'), findsOneWidget);
    // a new requirement with a photo from the camera: sent at once when saved, then the requirement with its list
    await tapK(t, 'rq-new');
    await net(t);
    await tapK(t, 'rql-add');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('pick-ITM-0002 · Sugar (Kg)')));
    await settle(t, 600);
    await t.enterText(box('rql-q-0'), '5');
    await settle(t, 300);
    await reach(t, 'rqf-photos', 'rqf');      // (below the items – the list builds it when it is reached)
    expect(find.text('Photos of the material'), findsOneWidget);
    expect(find.byKey(const Key('att-pdf')), findsNothing, reason: 'photos only – no PDF');
    await tapK(t, 'att-cam');
    await settle(t, 800);
    expect(how, 'camera');
    expect(find.byKey(const Key('att-tile-0')), findsOneWidget);
    await tapK(t, 'rq-save');
    await net(t);
    final up = sent(srv, 'reqPhotoUp');
    expect(up.length, 1);
    expect('${up.single['data']}'.startsWith('data:image/jpeg;base64,'), true, reason: 'a JPEG made here');
    final hs = srv.storePhotos.keys.single, sz = srv.storePhotos[hs];
    expect(sent(srv, 'reqSave').single['photos'], [{'sha': hs, 'size': sz, 't': 'proof-${hs.substring(0, 8)}'}], reason: 'its list with the new photo\'s proof');
    expect(find.textContaining('Requirement 3 saved'), findsOneWidget);
    await settle(t, 4200); // (the message at the foot goes – a tap there would land on it)
    // Photos of requirement 1 (made already, approved – he made it): seen, one added from the gallery
    await tapK(t, 'rq-ph-1');
    await net(t);
    expect(find.text('1 of 10 photos – a photo opens big.'), findsOneWidget);
    expect(find.byKey(const Key('rqp-0')), findsOneWidget);
    expect(find.text('Amol Patil · 14-10-2026'), findsOneWidget, reason: 'who added it, its day in India (20:00 UTC = 01:30 the next day)');
    await tapK(t, 'att-gal');
    await settle(t, 800);
    expect(how, 'gallery');
    await tapK(t, 'rqp-send');
    await net(t);
    final add = sent(srv, 'reqPhotoAdd').single;
    expect([add['no'], (add['photos'] as List).length, ((add['photos'] as List).single as Map)['t']], [1, 1, 'proof-${hs.substring(0, 8)}']);
    expect(find.textContaining('1 photo added to requirement RCL/VTR/PR/2026/0001 (2 now).'), findsOneWidget, reason: '(3.70.0) named by its Indent No.');
    expect(find.text('2 of 10 photos – a photo opens big.'), findsOneWidget);
    await settle(t, 4200);
    await t.pageBack();
    await net(t);
    // its print: the form, then "Photos of the material" with both
    await tapK(t, 'rq-print-1');
    await net(t);
    final pg = papers.last.$2;
    expect(pg, contains('Photos of the material – RCL/VTR/PR/2026/0001 (2)'));
    expect(pg, contains('<img src="https://erp.test/ph/$h1.jpg" alt="Photo 1">'));
    expect(pg, contains('Photo 1 · Amol Patil · 14-10-2026'));
    expect(pg, contains('Photo 2 · Sujit Mule · 14-10-2026'));
    // HO Purchase: the approved requirement's photos
    await t.pageBack();
    await net(t);
    await tapK(t, 'sw-purchase');
    await net(t);
    expect(find.text('REQ 1 – 📷 2 photos'), findsOneWidget);
    await tapK(t, 'pu-ph-S1-1');
    await net(t);
    expect(find.text('2 of 10 photos – a photo opens big.'), findsOneWidget);
    expect(find.byKey(const Key('rqp-send')), findsNothing, reason: 'HO Purchase only sees them');
    expect(sent(srv, 'reqPhotos').last['site'], 'S1');
  });

  testWidgets('(3.70.0 – the Store\'s step 8) the Indent No.; Change / Delete as the server says – never while a PO has it (the PO deleted first); the contact; a machinery\'s log book attached; a photo taken out; the print with the contact and the log book', (t) async {
    final papers = <(String, String)>[];
    storePaperSink = (h, title) => papers.add((title, h));
    addTearDown(() => storePaperSink = null);
    final h1 = 'b' * 64;
    final srv = FakeServer()
      ..storePages = {...FakeServer().storePages, 'purchase': 'Edit'}
      ..storeStep8 = true;
    srv.storeReqs[1]
      ..['mine'] = true
      ..['photos'] = [{'sha': h1, 'size': 1000, 'by': 'Amol Patil', 'at': '2026-10-13T05:00:00.000Z'}]
      ..['contact_name'] = 'Suresh More'
      ..['contact_phone'] = '90000 11111';
    await openStoreWork(t, server: srv);
    await tapK(t, 'sw-req');
    await net(t);
    // the Indent No. – RCL / VTR / the financial year / M (a machinery) or P / its number
    expect(find.text('RCL/VTR/2026-27/M/0002 · 14-10-2026'), findsOneWidget);
    expect(find.text('RCL/VTR/2026-27/P/0001 · 12-10-2026'), findsOneWidget);
    // requirement 1 is in PO 1: no Change, no Delete; requirement 2: both, and its machinery's Log book
    expect(find.byKey(const Key('rq-pos-1')), findsOneWidget);
    expect(find.byKey(const Key('rq-edit-1')), findsNothing);
    expect(find.byKey(const Key('rq-del-1')), findsNothing);
    expect(find.byKey(const Key('rq-edit-2')), findsOneWidget);
    expect(find.byKey(const Key('rq-del-2')), findsOneWidget);
    // the log book of requirement 2 (Sany 210): not attached – written up to 10-10-2026 → Attach
    await tapK(t, 'rq-lb-2');
    await net(t);
    expect(find.text('Not attached.'), findsOneWidget);
    expect(find.text('Written now up to 10-10-2026 · 12 bill(s)'), findsOneWidget);
    await tapK(t, 'rqlb-set');
    await net(t);
    expect(sent(srv, 'reqLogbook').single, {'action': 'reqLogbook', 'no': 2, 'attach': true});
    expect(find.text('Attached: up to 10-10-2026 · 12 bill(s) · by Sujit Mule'), findsOneWidget);
    await settle(t, 4200);
    await t.pageBack();
    await net(t);
    expect(find.text('📕 Log book up to 10-10-2026'), findsOneWidget);
    // its print: the form, then the log book as the Store draws it
    await tapK(t, 'rq-print-2');
    await net(t);
    expect(papers.last.$1, 'Requirement RCL/VTR/2026-27/M/0002');
    expect(papers.last.$2, contains('<div style="page-break-before:always"><div class="mlbw"><div class="mlbt">Maintenance Log Book – Sany 210 (No.1)</div>'));
    // requirement 1's print: its contact and the site's address
    await tapK(t, 'rq-print-1');
    await net(t);
    expect(papers.last.$2, contains('<tr><td>Contact Person :</td><td>Suresh More</td><td>Contact No. :</td><td>90000 11111</td></tr>'));
    expect(papers.last.$2, contains('<tr><td>Site Address :</td><td colspan="3">Site office, Valshind</td></tr>'));
    // a photo of requirement 1 taken out (the others stay)
    await tapK(t, 'rq-ph-1');
    await net(t);
    await tapK(t, 'rqp-out-0');
    await settle(t, 600);
    await t.tap(find.text('Take it out'));
    await net(t);
    expect(sent(srv, 'reqPhotoDel').single, {'action': 'reqPhotoDel', 'no': 1, 'sha': h1});
    expect(find.text('No photo yet.'), findsOneWidget);
    await settle(t, 4200);
    await t.pageBack();
    await net(t);
    // requirement 2 changed: its contact typed, its log book kept (ticked – attached up to 10-10-2026)
    await tapK(t, 'rq-edit-2');
    await net(t);
    expect(find.byKey(const Key('rqf-lb')), findsOneWidget);
    expect(find.text('attached up to 10-10-2026'), findsOneWidget);
    await t.enterText(box('rqf-cn'), 'Mahesh Jadhav');
    await t.enterText(box('rqf-cp'), '91234 56789');
    await settle(t, 300);
    await tapK(t, 'rq-save');
    await net(t);
    final ch = sent(srv, 'reqSave').single;
    expect([ch['no'], (ch['req'] as Map)['contact_name'], (ch['req'] as Map)['contact_phone'], ch['logbook']], [2, 'Mahesh Jadhav', '91234 56789', true]);
    expect(find.textContaining('Requirement RCL/VTR/2026-27/M/0002 saved – it waits for Level 1.'), findsOneWidget);
    await settle(t, 4200);
    // a new one starts with the site's contact (the Portal's)
    await tapK(t, 'rq-new');
    await net(t);
    expect(find.text('Ramesh Patil'), findsOneWidget);
    expect(find.text('98765 43210'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // PO 1 deleted (nothing of it came… in the fake) – then requirement 1 may be changed and deleted
    await t.pageBack();
    await net(t);
    await reach(t, 'sw-po', 'st-work');
    await tapK(t, 'sw-po');
    await net(t);
    await tapK(t, 'po-del-S1-1');
    await settle(t, 600);
    await t.tap(find.text('Delete the PO'));
    await net(t);
    expect(sent(srv, 'poDelete').single, {'action': 'poDelete', 'site': 'S1', 'no': 1});
    await settle(t, 4200);
    await t.pageBack();
    await net(t);
    await reach(t, 'sw-req', 'st-work'); // (the Work tab scrolled to its PO page – its top again)
    await tapK(t, 'sw-req');
    await net(t);
    expect(find.byKey(const Key('rq-pos-1')), findsNothing);
    await tapK(t, 'rq-del-1');
    await settle(t, 600);
    await t.tap(find.text('Delete').last);      // (the box's button – over the list's)
    await net(t);
    expect(sent(srv, 'reqDelete').single, {'action': 'reqDelete', 'no': 1});
    expect(find.byKey(const Key('rq-1')), findsNothing);
  });

  testWidgets('(3.71.0 – the Store\'s workflow) what waits for me on each page; a requirement verified; Head Office: a site\'s bill (checked with its PO) ✓ Checked, a site that buys itself; a PO – its balance, its verification, its Details (every GRN checked with the PO); the site\'s own To order → its PO; a GRN verified (its bill not as per the PO); a return sent back (why)', (t) async {
    final srv = FakeServer()
      ..storeWf = true
      ..storePages = {...FakeServer().storePages, 'purchase': 'Edit'};
    Finder inK(String k, String text) => find.descendant(of: find.byKey(Key(k)), matching: find.text(text));
    await openStoreWork(t, server: srv);
    // the Work tab: on each page what waits for me (to verify or approve)
    for (final k in ['req', 'po', 'grn', 'issue']) {
      expect(find.byKey(Key('sw-$k-mine')), findsOneWidget, reason: k);
    }
    // the Dashboard's tiles
    await t.tap(find.byKey(const Key('st-tab-dashboard')));
    await net(t);
    for (final k in ['sd-wpo', 'sd-wgrn', 'sd-wiss']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    await t.tap(find.byKey(const Key('st-tab-work')));
    await net(t);
    // ---- Material Requirements: requirement 2 waits for MY verification – Verify
    await tapK(t, 'sw-req');
    await net(t);
    expect(find.byKey(const Key('rq-vf-2')), findsOneWidget);
    expect(find.text('Verification – Sujit Mule'), findsOneWidget);
    expect(find.textContaining('Verified by: Sujit Mule · Approved by: Level 1 – Sujit Mule'), findsOneWidget);
    expect(inK('rq-ok-2', 'Verify'), findsOneWidget);
    await tapK(t, 'rq-ok-2');
    await net(t);
    expect(sent(srv, 'reqDecide').single, {'action': 'reqDecide', 'nos': [2], 'ok': true});
    expect(find.text('Requirement 2 verified.'), findsOneWidget);
    await settle(t, 4200);
    await t.pageBack();
    await net(t);
    // ---- Purchase (Head Office): S1 buys itself; the bills S1 sent – GRN 4 checked with its PO → ✓ Checked; the issues: none sent
    await reach(t, 'sw-purchase', 'st-work');
    await tapK(t, 'sw-purchase');
    await net(t);
    expect(find.byKey(const Key('pu-own-S1')), findsOneWidget);
    expect(find.byKey(const Key('pu-t-T2-1-1')), findsOneWidget, reason: 'the other site\'s requirement to order here');
    expect([for (final x in sent(srv, 'hoInbox')) x['kind']], ['grn', 'iss']);
    await reach(t, 'ho-grn-S1-4', 'pu-list');
    expect(inK('ho-grn-S1-4', 'Bill with PO 1: ⚠ Sugar: rate 100.00 – PO 95.00'), findsOneWidget);
    expect(inK('ho-grn-S1-4', 'At Head Office'), findsOneWidget);
    expect(inK('ho-grn-S1-4', 'Asha Accounts · 14-10-2026'), findsOneWidget);
    await tapK(t, 'ho-ok-grn-S1-4');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(sent(srv, 'hoCheck').single, {'action': 'hoCheck', 'site': 'S1', 'kind': 'grn', 'no': 4, 'note': ''});
    expect(find.text('GRN 4 – checked.'), findsOneWidget);
    expect(find.byKey(const Key('ho-grn-S1-4')), findsNothing, reason: 'checked: out of the list to check');
    await reach(t, 'ho-done-grn', 'pu-list');
    await tapK(t, 'ho-done-grn');
    await net(t);
    expect(sent(srv, 'hoInbox').where((x) => x['kind'] == 'grn').last['done'], true);
    expect(inK('ho-grn-S1-4', '✓ Checked by HO'), findsOneWidget);
    expect(find.byKey(const Key('ho-ok-grn-S1-4')), findsNothing);
    // the issues & returns: no site sends them (Portal → Workflow); a site without the Store's step 9 said so
    final pu = find.descendant(of: find.byKey(const Key('pu-list')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.text('No site sends its issues & returns to Head Office (Portal → Workflow).'), 200, scrollable: pu);
    expect(find.text('The Store\'s database step 9 is not run at T2 yet (sql/store_step9_workflow.sql).'), findsWidgets);
    await settle(t, 4200);
    await t.pageBack();
    await net(t);
    // ---- the site's Purchase Orders: PO 1 – ordered 20, came 5, BALANCE 15; open a day; it waits for my verification → Verify
    await reach(t, 'sw-po', 'st-work');
    await tapK(t, 'sw-po');
    await net(t);
    expect(sent(srv, 'purPending').last, {'action': 'purPending', 'mine': true});
    expect(find.byKey(const Key('pol-own')), findsOneWidget, reason: 'S1 buys its requirements itself: its Store Admin orders here');
    expect(inK('po-l-S1-1-1', '• Sugar 20 Kg · came 5'), findsOneWidget);
    expect(inK('po-l-S1-1-1', 'balance 15'), findsOneWidget);
    expect(find.text('1 day(s) open · 1 GRN'), findsOneWidget);
    expect(find.text('Waiting verification – Sujit Mule'), findsOneWidget);
    expect(inK('po-ok-S1-1', 'Verify'), findsOneWidget);
    await tapK(t, 'po-ok-S1-1');
    await net(t);
    expect(sent(srv, 'poDecide').single, {'action': 'poDecide', 'no': 1, 'ok': true});
    expect(find.text('PO 1 verified.'), findsOneWidget);
    await settle(t, 4200);
    // its Details: each line ordered / came / balance; its GRN checked with the PO
    await tapK(t, 'po-det-S1-1');
    await net(t);
    expect(sent(srv, 'poGrns').single, {'action': 'poGrns', 'site': 'S1', 'no': 1});
    expect(find.byType(PoDetailScreen), findsOneWidget);
    expect(find.text('Total (before GST): ordered ₹2,000.00 · came ₹500.00 · balance ₹1,500.00'), findsOneWidget);
    expect(inK('pod-g-4', '⚠ Sugar: rate 100.00 – PO 95.00'), findsOneWidget);
    expect(inK('pod-g-4', 'Waiting verification'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // the site's own To order: requirement 1's Sugar (30 Kg) ticked → its PO made here
    await reach(t, 'pol-t-1-1', 'pol-list');
    await tapK(t, 'pol-t-1-1');
    await t.pump();
    await tapK(t, 'pol-mk');
    await net(t);
    expect(sent(srv, 'purItems').last['site'], 'S1');
    await reach(t, 'pol-q-0', 'pof');
    expect((t.widget<TextField>(box('pol-q-0')).controller!).text, '30', reason: 'what is still to order');
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- Inward (GRN): GRN 4 waits for MY verification – its bill not as per its PO – Verify
    await reach(t, 'sw-grn', 'st-work');
    await tapK(t, 'sw-grn');
    await net(t);
    expect(find.byKey(const Key('gr-mine')), findsOneWidget);
    expect(inK('grm-ck-4', 'Bill with PO 1: ⚠ Sugar: rate 100.00 – PO 95.00'), findsOneWidget);
    expect(inK('grm-wf-4', 'Waiting verification'), findsOneWidget);
    expect(inK('mwf-ok-grn-4', 'Verify'), findsOneWidget);
    await tapK(t, 'mwf-ok-grn-4');
    await net(t);
    expect(sent(srv, 'wfDecide').single, {'action': 'wfDecide', 'kind': 'grn', 'no': 4, 'ok': true, 'note': ''});
    expect(find.text('GRN 4 verified – it waits for its approval.'), findsOneWidget);
    expect(find.byKey(const Key('gr-mine')), findsNothing, reason: 'nothing waits for me now');
    expect(inK('gr-wf-4', 'Waiting approval'), findsOneWidget);
    await settle(t, 4200);
    await t.pageBack();
    await net(t);
    // ---- Issue & Return: return 1 (of outward 7) waits for MY approval – sent back, saying why
    await reach(t, 'sw-issue', 'st-work');
    await tapK(t, 'sw-issue');
    await net(t);
    expect(find.byKey(const Key('is-mine')), findsOneWidget);
    expect(inK('mwf-ok-ret-1', 'Approve'), findsOneWidget);
    await tapK(t, 'mwf-no-ret-1');
    await settle(t, 600);
    expect(find.text('Send back Return 1?'), findsOneWidget);
    await t.tap(find.byKey(const Key('note-ok')));
    await settle(t, 400);
    expect(find.text('Say why it is sent back.'), findsOneWidget, reason: 'why is needed');
    await t.enterText(find.byKey(const Key('note-box')), '3 came back, not 1');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(sent(srv, 'wfDecide').last, {'action': 'wfDecide', 'kind': 'ret', 'no': 1, 'ok': false, 'note': '3 came back, not 1'});
    expect(find.text('Return 1 sent back.'), findsOneWidget);
    expect(find.byKey(const Key('is-mine')), findsNothing);
    await settle(t, 4200);
  });

  testWidgets('(3.55.0) Store – Purchase (every site): the ticked lines of a site → its PO; a vendor nearly one written before asked ("Use")', (t) async {
    final srv = FakeServer()..storePages = {...FakeServer().storePages, 'purchase': 'Edit'};
    ((srv.storeReqs[1]['lines'] as List)[0] as Map)['brand'] = 'Madhur';      // (3.58.0) the requirement's brand – carried to the PO
    await openStoreWork(t, server: srv);
    await tapK(t, 'sw-purchase');
    await net(t);
    expect(find.textContaining("The Store's step 2 is not run in this site's database yet."), findsOneWidget, reason: 'a site without it said so');
    expect(find.text('REQ 1 · Sugar – Madhur – to order 30 Kg'), findsOneWidget, reason: '(3.58.0) the brand after the item');
    await tapK(t, 'pu-t-S1-1-1');
    await t.pump();
    await tapK(t, 'pu-mk-S1');
    await net(t);
    expect(sent(srv, 'purItems').single['site'], 'S1');
    await t.enterText(box('pof-ven'), 'Shree Traders');
    // (3.62.0) the PO's own fields above the items now – each line reached first
    await reach(t, 'pol-q-0', 'pof');
    expect((t.widget<TextField>(box('pol-q-0')).controller!).text, '30', reason: 'what is still to order');
    await reach(t, 'pol-r-0', 'pof');
    await t.enterText(box('pol-r-0'), '50');
    await settle(t, 300);
    // (3.58.0) the line is taller now (its Brand and Material specification) – each total read by its own key
    final pof = find.descendant(of: find.byKey(const Key('pof')), matching: find.byType(Scrollable)).first;
    final totals = <String>[];
    for (final k in ['pol-m-0', 'pof-total']) {
      await t.dragUntilVisible(find.byKey(Key(k)), pof, const Offset(0, -120));
      totals.add((t.widget(find.byKey(Key(k))) as dynamic).data as String);
    }
    expect(totals, ['Taxable ₹1,500.00 · GST ₹75.00 · Total ₹1,575.00', 'Taxable ₹1,500.00 · GST ₹75.00 · Total ₹1,575.00'], reason: 'the line and the PO');
    await tapK(t, 'po-save');
    await net(t);
    expect(find.text('The same vendor?'), findsOneWidget);
    await t.tap(find.byKey(const Key('swc-Shri Traders')));
    await net(t);
    final ps = sent(srv, 'poSave');
    expect(ps.length, 2);
    expect((ps.last['po'] as Map)['vendor'], 'Shri Traders');
    expect((ps.last['po'] as Map)['lines'], [{'code': 'ITM-0002', 'qty': '30', 'rate': '50', 'disc_pct': '', 'hsn': '1701', 'gst_pct': '5', 'req_no': 1, 'req_line': 1, 'brand': 'Madhur', 'spec': ''}], reason: '(3.62.0) its Disc. % and HSN (the item\'s)');
    expect(ps.last['site'], 'S1');
    expect(find.textContaining('PO 2 of S1 saved'), findsOneWidget);
  });

  testWidgets('(3.62.0 – the Store\'s step 5) the PO in his Diesel PO\'s format: Disc. % and HSN in each line, Credit Period, Site Contact, Shipping Address, Freight, Load / Unload (a new PO starts with the site\'s papers); it waits for its approval – Reject (why) / Approve; Print in his format; the Purchase Requisition Form; the papers; before step 5 said so', (t) async {
    final srv = FakeServer()..storePages = {...FakeServer().storePages, 'purchase': 'Edit'};
    final papers = <(String, String)>[];
    storePaperSink = (h, title) => papers.add((title, h));
    addTearDown(() => storePaperSink = null);
    String txt(String k) => (t.widget<TextField>(box(k)).controller!).text;
    Object? data(String k) => (t.widget(find.byKey(Key(k))) as dynamic).data;
    await openStoreWork(t, server: srv);
    await tapK(t, 'sw-purchase');
    await net(t);
    await tapK(t, 'pu-t-S1-1-1');
    await t.pump();
    await tapK(t, 'pu-mk-S1');
    await net(t);
    expect([txt('pof-sc'), txt('pof-ship')], ['Store Keeper : 90000 00000', 'VTR Site Store\nNH 848'], reason: 'a new PO: the site\'s papers');
    await t.enterText(box('pof-ven'), 'Shri Traders');
    await t.enterText(box('pof-cr'), '30');
    await reach(t, 'pof-fr', 'pof');
    await t.enterText(box('pof-fr'), '100');
    await reach(t, 'pof-lu', 'pof');
    await t.enterText(box('pof-lu'), '50');
    await reach(t, 'pof-terms', 'pof');
    expect(txt('pof-terms'), '1. Payment within 30 days.\n2. Material as per the specification.');
    await reach(t, 'pol-r-0', 'pof');
    await t.enterText(box('pol-r-0'), '50');
    await reach(t, 'pol-d-0', 'pof');
    await t.enterText(box('pol-d-0'), '10');
    await settle(t, 300);
    await reach(t, 'pol-h-0', 'pof');
    expect(txt('pol-h-0'), '1701', reason: 'the item\'s HSN');
    await reach(t, 'pol-m-0', 'pof');
    expect(data('pol-m-0'), 'Taxable ₹1,350.00 · GST ₹67.50 · Total ₹1,417.50', reason: 'the line less its Disc. %, as the web');
    await reach(t, 'pof-total', 'pof');
    expect(data('pof-total'), 'Taxable ₹1,350.00 · GST ₹67.50 · Freight ₹100.00 · Load / Unload ₹50.00 · Total ₹1,567.50');
    await tapK(t, 'po-save');
    await net(t);
    final po = sent(srv, 'poSave').single['po'] as Map;
    expect([po['credit_days'], po['site_contact'], po['ship_to'], po['freight'], po['load_unload'], po['terms']],
        ['30', 'Store Keeper : 90000 00000', 'VTR Site Store\nNH 848', '100', '50', '1. Payment within 30 days.\n2. Material as per the specification.']);
    expect(po['lines'], [{'code': 'ITM-0002', 'qty': '30', 'rate': '50', 'disc_pct': '10', 'hsn': '1701', 'gst_pct': '5', 'req_no': 1, 'req_line': 1, 'brand': '', 'spec': ''}]);
    expect(find.text('PO 2 of S1 saved – ₹1,575.00 – it waits for its approval.'), findsOneWidget);
    // its approval: waiting for whom; Reject – why is needed
    await reach(t, 'po-appr-S1-1', 'pu-list');
    expect(data('po-appr-S1-1'), 'Waiting approval – Sujit Mule');
    await tapK(t, 'po-no-S1-1');
    await settle(t, 600);
    await t.tap(find.byKey(const Key('note-ok')));
    await settle(t, 400);
    expect(find.text('Say why the PO is rejected (the one who made it sees it).'), findsOneWidget);
    await t.enterText(find.byKey(const Key('note-box')), 'Rate too high');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    expect(sent(srv, 'poDecide').single, {'action': 'poDecide', 'no': 1, 'ok': false, 'note': 'Rate too high'});
    expect(find.text('PO 1 rejected.'), findsOneWidget);
    await reach(t, 'po-appr-S1-1', 'pu-list');
    expect(data('po-appr-S1-1'), 'Rejected – "Rate too high" – Sujit Mule');
    expect(find.byKey(const Key('po-ok-S1-1')), findsNothing);
    // Print – his format (the supplier from the Vendor Master, the PO's details, the totals, the terms, Prepared / Approved By)
    await tapK(t, 'po-print-S1-1');
    await net(t);
    expect(sent(srv, 'poGet').single, {'action': 'poGet', 'site': 'S1', 'no': 1});
    expect(papers.single.$1, 'PO RCL/VTR/PO/2026/0001');
    for (final w in ['Purchase Order', 'Supplier Details', 'Shri Traders', 'Nashik Road', 'PO Details', 'RCL/VTR/PO/2026/0001', '13-10-2026', '30 Days', 'Store Keeper : 90000 00000', 'VTR Site Store<br>NH 848', 'Sugar', '1701', '2,000.00',
      'Total Freight Charges', 'TOTAL AMOUNT (Rs.)', '2,100.00', 'Two Thousand One Hundred Rupees Only', '1. Payment within 30 days.', 'Prepared By', '(rejected)', 'This Purchase Order is computer generated it does not require signature.', 'data:image/png;base64,']) {
      expect(papers.single.$2, contains(w), reason: w);
    }
    Navigator.of(t.element(find.byKey(const Key('pu-list')))).pop();
    await net(t);
    // Purchase Orders of this site: one waiting again – Approve; his name after it
    srv.po1Appr = {'appr': 'Waiting', 'appr_name': null, 'appr_note': null};
    await reach(t, 'sw-po', 'st-work');      // (the Work tab's list was scrolled by the page opened before)
    await tapK(t, 'sw-po');
    await net(t);
    expect(data('po-appr-S1-1'), 'Waiting approval – Sujit Mule');
    await tapK(t, 'po-ok-S1-1');
    await net(t);
    expect(sent(srv, 'poDecide').last, {'action': 'poDecide', 'no': 1, 'ok': true});
    expect(find.text('PO 1 approved.'), findsOneWidget);
    expect(data('po-appr-S1-1'), 'Approved by Sujit Mule');
    Navigator.of(t.element(find.byKey(const Key('pol-list')))).pop();
    await net(t);
    // the requirement's Purchase Requisition Form
    await reach(t, 'sw-req', 'st-work');      // (the Work tab's list was scrolled by the page opened before)
    await tapK(t, 'sw-req');
    await net(t);
    await tapK(t, 'rq-print-1');
    await net(t);
    expect(papers.last.$1, 'Requirement RCL/VTR/PR/2026/0001');
    for (final w in ['Purchase Requisition Form', 'VTR Site – NH 848', 'Site work – Ch 540+450 toe wall', 'RCL/VTR/PR/2026/0001', '12/10/2026', 'ITM-0002', 'Sugar', 'canteen', '50.0', 'Amol Patil', 'Prepared By', 'Checked By', 'Sujit Mule', 'Approved By']) {
      expect(papers.last.$2, contains(w), reason: w);
    }
    Navigator.of(t.element(find.byKey(const Key('rq-list')))).pop();
    await net(t);
    // the papers of the site (Store Admin)
    await reach(t, 'sw-settings', 'st-work');      // (the Work tab's list was scrolled by the page opened before)
    await tapK(t, 'sw-settings');
    await net(t);
    await tapK(t, 'pp-open');
    await settle(t, 600);
    expect([txt('pp-email'), txt('pp-sc')], ['store@rcl.test', 'Store Keeper : 90000 00000']);
    await t.enterText(box('pp-prefix'), 'RCL/VTR');
    await t.enterText(box('pp-cin'), 'U00000MH0000PLC000000');
    await reach(t, 'pp-saddr', 'op-list');
    await t.enterText(box('pp-saddr'), 'Site office at Valshind\nBhiwandi'); // (3.65.0) the site's address on the papers
    await settle(t, 300);
    await reach(t, 'pp-nos', 'op-list');
    expect(data('pp-nos'), 'PO No: RCL/VTR/PO/2026/0001 · Indent No: RCL/VTR/PR/2026/0001');
    await tapK(t, 'pp-save');
    await net(t);
    expect(sent(srv, 'papersSave').single, {'action': 'papersSave', 'prefix': 'RCL/VTR', 'email': 'store@rcl.test', 'phone': '', 'cin': 'U00000MH0000PLC000000', 'web': '', 'site_contact': 'Store Keeper : 90000 00000', 'ship_to': 'VTR Site Store\nNH 848',
      'terms': '1. Payment within 30 days.\n2. Material as per the specification.', 'site_address': 'Site office at Valshind\nBhiwandi'});
    expect(find.text('The papers are saved.'), findsOneWidget);
    // a site before the Store's step 5: the PO's own fields are not asked – said why
    srv.storeStep5 = false;
    Navigator.of(t.element(find.byKey(const Key('op-list')))).pop();
    await net(t);
    await reach(t, 'sw-purchase', 'st-work');
    await tapK(t, 'sw-purchase');
    await net(t);
    await tapK(t, 'pu-t-S1-1-1');
    await t.pump();
    await tapK(t, 'pu-mk-S1');
    await net(t);
    expect(find.byKey(const Key('pof-cr')), findsNothing);
    await reach(t, 'pof-step5', 'pof');
    expect(find.byKey(const Key('pof-step5')), findsOneWidget);
  });

  testWidgets('(3.57.0) Store – Inward (GRN): his inward register – the check (a row corrected, a duplicate deleted, Lion\'s names ticked), Import in parts; the list in his columns', (t) async {
    final srv = await openStoreWork(t);
    final bytes = File('test/fixtures/sheets/grn_reg.xlsx').readAsBytesSync(), was = pickSheetFile;
    pickSheetFile = () async => (name: 'INWARD_test.xlsx', bytes: bytes);
    addTearDown(() => pickSheetFile = was);
    // what the check must show (core/grn_reg.dart – proven against the web's code in grn_reg_test.dart), with the Store's side as the fake's
    final rows = grnReadRows(grnPickSheet(readSheets(bytes))!), info0 = <String, dynamic>{'items': [], 'vendors': [], 'grns': [], 'next': 1};
    final p0 = grnPlan(rows, info0, GrnChoice(), '2026-10-28');
    Finder tileHas(String k, String v) => find.descendant(of: find.byKey(Key(k)), matching: find.text(v));
    final regList = find.descendant(of: find.byKey(const Key('rg-list')), matching: find.byType(Scrollable)).first;
    Future<void> top() async {
      await t.drag(find.byKey(const Key('rg-list')), const Offset(0, 9000));
      await settle(t, 600);
    }

    Future<void> downTo(Finder f, String what) async {
      for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
        await t.drag(regList, const Offset(0, -300));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(f, findsOneWidget, reason: 'scrolled down to $what');
      await seen(t, f);
      await settle(t, 300);
    }

    Future<void> down(String k) => downTo(find.byKey(Key(k)), '"$k"');

    await tapK(t, 'sw-grn');
    await net(t);
    // the list in his columns: the GRN No as in the file, Challan No, Invoice No., TCS, the line's Taxable / GST / Gross / Remark
    expect(find.textContaining('GRN 342-A · 13-10-2026'), findsOneWidget);
    expect(find.textContaining('Challan No CH-5 · Invoice No. OH-77 · Invoice Date 12-10-2026 · Vehicle No MH04AB1234 · TCS ₹12.50'), findsOneWidget);
    expect(find.textContaining('Taxable ₹1,000.00 · GST ₹180.00 · Gross ₹1,180.00 · Mechanical'), findsOneWidget);
    await tapK(t, 'gr-imp');
    await net(t);
    expect(find.byKey(const Key('rg-list')), findsOneWidget);
    expect(find.textContaining('sheet "MAIN SHEET INWARD1" – ${rows.length} rows (the other sheets – Summary, Binding Wire – are not the register)'), findsOneWidget);
    expect(tileHas('rg-t-docs', '${(p0['docs'] as List).length}'), findsOneWidget);
    expect(tileHas('rg-t-look', '${(p0['look'] as List).length}'), findsOneWidget);
    expect(tileHas('rg-t-dups', '${(p0['dups'] as List).length}'), findsOneWidget);
    expect(tileHas('rg-t-next', '${p0['next']}'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/68_grn_reg_check.png'));
    // a row to look at: its quantity typed – the row goes in
    final two = (p0['look'] as List).cast<Map>().firstWhere((l) => l['qty'] == 'two');
    await tapK(t, 'rg-lke-${two['line']}');
    await settle(t, 600);
    expect(find.byKey(const Key('rge-ok')), findsOneWidget, reason: 'the row\'s box is open');
    await t.enterText(box('rge-qty'), '2');
    await settle(t, 300);
    expect(t.widget<TextField>(box('rge-qty')).controller!.text, '2');
    await tapK(t, 'rge-ok');
    await settle(t, 800);
    String texts(String k) => t.widgetList<Text>(find.descendant(of: find.byKey(Key(k)), matching: find.byType(Text))).map((x) => x.data).join(' | ');
    expect(find.byKey(const Key('rge-ok')), findsNothing, reason: 'the row\'s box is closed by "Check this row again"');
    expect(find.byKey(Key('rg-lk-${two['line']}')), findsNothing, reason: 'the row corrected is no longer to look at – GRNs tile: ${texts('rg-t-docs')} · look tile: ${texts('rg-t-look')}');
    // (the list is built as it is scrolled: the tiles are at its top, the sections below)
    await top();
    expect(tileHas('rg-t-docs', '${(p0['docs'] as List).length + 1}'), findsOneWidget, reason: texts('rg-t-docs'));
    expect(tileHas('rg-t-look', '${(p0['look'] as List).length - 1}'), findsOneWidget);
    // a duplicate deleted (the others kept)
    final d0 = ((p0['dups'] as List).first as Map)['line'];
    await down('rg-dup-$d0');
    await tapK(t, 'rg-dup-$d0');
    await settle(t, 600);
    await top();
    expect(find.textContaining('${(p0['dups'] as List).length - 1} kept (imported) · 1 deleted'), findsOneWidget);
    // Lion (its part opened): the names written differently, none ticked until he ticks; "✓ all" – the items written in two ways one item
    final aiPart = find.byKey(const PageStorageKey<String>('rg-s-ai'));
    await downTo(aiPart, 'Lion\'s part');
    await t.tap(aiPart);
    await settle(t, 600);
    await down('rg-ai');
    await tapK(t, 'rg-ai');
    await net(t, 2500);
    await net(t, 1500);
    expect(sent(srv, 'regNames').map((x) => x['list']).toSet(), {'supplier', 'item', 'category'});
    await down('rg-ai-item-Air Fliter 16 No');
    expect(find.byKey(const Key('rg-ai-item-Air Fliter 16 No')), findsOneWidget);
    expect(t.widget<CheckboxListTile>(find.byKey(const Key('rg-ai-item-Air Fliter 16 No'))).value, false);
    final fixed = {
      for (final n in grnNamesOf(rows)['item']!.keys)
        if (RegExp('Hydrolic|Fliter|Bindding').hasMatch(n)) n: n.replaceAll('Hydrolic', 'Hydraulic').replaceAll('Fliter', 'Filter').replaceAll('Bindding', 'Binding'),
    };
    final ch = GrnChoice(gone: {d0 as int: true}, edit: {two['line'] as int: {'qty': '2'}});
    final before = (grnPlan(rows, info0, ch, '2026-10-28')['newItems'] as List).length;
    ch.fix['item'] = fixed;
    final after = (grnPlan(rows, info0, ch, '2026-10-28')['newItems'] as List).length;
    expect(after, lessThan(before));
    await top();
    await down('rg-aiall-item');
    await tapK(t, 'rg-aiall-item');
    await settle(t, 800);
    await down('rg-ai-item-Air Fliter 16 No');
    expect(t.widget<CheckboxListTile>(find.byKey(const Key('rg-ai-item-Air Fliter 16 No'))).value, true);
    await top();
    expect(tileHas('rg-t-items', '$after'), findsOneWidget, reason: 'the items written in two ways one item once ticked');
    // Import: asked first, then the parts – suppliers, items, GRNs (the file's GRN No)
    await tapK(t, 'rg-go');
    await settle(t, 800);
    expect(find.textContaining('the next new GRN: ${p0['next']}'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t, 2500);
    final docsSent = [for (final x in sent(srv, 'regGrns')) ...(x['docs'] as List)];
    expect(docsSent.length, (p0['docs'] as List).length + 1);
    expect(docsSent.any((d) => (d as Map)['ref'] == '342-A'), true);
    expect([sent(srv, 'regVendors').length, sent(srv, 'regItems').length], [1, 1]);
    await top();
    expect(find.textContaining('${docsSent.length} GRN saved'), findsOneWidget);
    expect(tileHas('rg-t-docs', '0'), findsOneWidget, reason: 'the check again: every GRN already in the Store');
    expect(tileHas('rg-t-have', '${docsSent.length}'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/69_grn_reg_done.png'));
  }, tags: ['golden']);

  testWidgets('(3.58.0 – the Store\'s step 4) a new GRN: its GRN No by itself (the next), changed by hand – one already used: refused, the next free one back in its box; "77" typed: saved with it; Clear: the next again; before step 4: the next, not to be changed', (t) async {
    final srv = await openStoreWork(t);
    await tapK(t, 'sw-grn');
    await net(t);
    await tapK(t, 'gr-new');
    await net(t);
    TextField refBox() => t.widget<TextField>(box('grf-ref'));
    expect([refBox().controller!.text, refBox().enabled], ['5', true], reason: 'the next GRN No; step 4 there – it can be changed');
    expect(sent(srv, 'grnNext').length, 1);
    await t.enterText(box('grf-sup'), 'Shri Traders');
    await tapK(t, 'grl-add');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('pick-ITM-0002 · Sugar (Kg)')));
    await settle(t, 600);
    await t.enterText(box('grl-q-0'), '2');
    await t.enterText(box('grl-r-0'), '100');
    await t.enterText(box('grf-ref'), '342-A');
    await settle(t, 300);
    await tapK(t, 'gr-save');
    await net(t);
    expect(find.textContaining('GRN No 342-A is already used by another GRN – the next free number is 5. Nothing was saved.'), findsOneWidget);
    expect(refBox().controller!.text, '5', reason: 'the next free one in its box');
    await settle(t, 4000);
    // Clear: the next number again (as the web's form drawn again)
    await t.enterText(box('grf-ref'), '90');
    await tapK(t, 'grf-clear');
    await settle(t, 600);
    await t.tap(find.widgetWithText(FilledButton, 'Clear'));
    await net(t);
    expect([refBox().controller!.text, sent(srv, 'grnNext').length], ['5', 2]);
    await t.enterText(box('grf-sup'), 'Shri Traders');
    await tapK(t, 'grl-add');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('pick-ITM-0002 · Sugar (Kg)')));
    await settle(t, 600);
    await t.enterText(box('grl-q-0'), '2');
    await t.enterText(box('grl-r-0'), '100');
    await t.enterText(box('grf-ref'), '77');
    await settle(t, 300);
    await tapK(t, 'gr-save');
    await net(t);
    expect((sent(srv, 'grnSave').last['grn'] as Map)['ref'], '77');
    expect(find.textContaining('GRN 77 saved'), findsOneWidget);
    // a site before the Store's step 4: the next number, not to be changed
    srv.storeStep4 = false;
    await settle(t, 4000);
    await tapK(t, 'gr-new');
    await net(t);
    expect([refBox().controller!.text, refBox().enabled], ['5', false]);
  });

  testWidgets('(3.63.0 – the Store\'s step 6) a GRN\'s discount on a line (10 % on Basic; ₹100 after GST) and on the whole bill (2 % on Basic) – the money as the server; the item\'s code apart; against a PO its Qty, received before, the shortage; without step 6: a note, no discount; the list shows the discount and the net rate', (t) async {
    final srv = FakeServer()..storeStep6 = true;
    await openStoreWork(t, server: srv);
    await tapK(t, 'sw-grn');
    await net(t);
    expect(find.textContaining('Disc. ${rs(118)} · Net rate 88.2'), findsOneWidget, reason: 'the GRN of step 6 in the list: what came off, its net rate');
    expect(find.textContaining('Bill discount 2% on Basic – ${rs(18)}'), findsOneWidget);
    await tapK(t, 'gr-new');
    await net(t);
    expect([find.byKey(const Key('grf-bd')), find.byKey(const Key('grf-nodisc'))].map((f) => f.evaluate().length), [1, 0]);
    await t.enterText(box('grf-sup'), 'Shri Traders');
    await tapK(t, 'grl-add');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('pick-ITM-0002 · Sugar (Kg)')));
    await settle(t, 600);
    expect(find.text('Item Code ITM-0002'), findsOneWidget, reason: 'the code apart from the name');
    await t.enterText(box('grl-q-0'), '10');
    await t.enterText(box('grl-r-0'), '100');
    await t.enterText(box('grl-gd-0'), '10%');
    await tapK(t, 'grl-add');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('pick-ITM-0001 · Hydraulic Hose 1/2 inch (Mtr)')));
    await settle(t, 600);
    await t.enterText(box('grl-q-1'), '4');
    await t.enterText(box('grl-r-1'), '250');
    await t.enterText(box('grl-gd-1'), '100');
    await seen(t, find.byKey(const Key('grl-go-1-gst')));
    await tapK(t, 'grl-go-1-gst');
    await seen(t, find.byKey(const Key('grf-bd')));
    await t.enterText(box('grf-bd'), '2%');
    await settle(t, 400);
    // the server's checkGrn: 1000 − 10 % = 900, 1000; the bill's 2 % of 1900 = 38 shared 18 / 20 → 882 / 980; GST 44.10 / 176.40; less ₹100 after GST
    String txt(String k) => ((t.widget(find.byKey(Key(k))) as dynamic).data as String?) ?? ''; // (the app's own Text – ui/t.dart)
    expect(txt('grl-m-0'), 'Basic ${rs(1000)} · Disc. ${rs(118)} · Taxable ${rs(882)} · GST ${rs(44.1)} · Gross ${rs(926.1)}');
    expect(txt('grl-m-1'), 'Basic ${rs(1000)} · Disc. ${rs(120)} · Taxable ${rs(980)} · GST ${rs(176.4)} · Gross ${rs(1056.4)}');
    expect(txt('grf-total'), 'Basic ${rs(2000)} · Discount ${rs(238)} (the bill ${rs(38)}) · Taxable ${rs(1862)} · GST ${rs(220.5)} · Gross ${rs(1982.5)}');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/73_grn_discount.png'));
    await tapK(t, 'gr-save');
    await net(t);
    final g = sent(srv, 'grnSave').last['grn'] as Map;
    expect([g['bill_disc'], g['bill_disc_on']], ['2%', 'basic']);
    expect([for (final l in g['lines'] as List) [(l as Map)['code'], l['disc'], l['disc_on']]], [['ITM-0002', '10%', 'basic'], ['ITM-0001', '100', 'gst']]);
    expect(find.textContaining('GRN 5 saved'), findsOneWidget);
    // against PO 1 (20 Kg of Sugar, 5 came before): its Qty, what came before, the shortage after this GRN
    await settle(t, 4000);
    await tapK(t, 'gr-new');
    await net(t);
    await tapK(t, 'grf-po');
    await settle(t, 600);
    await t.tap(find.textContaining('PO 1 – Shri Traders').last);
    await settle(t, 600);
    expect(txt('grl-po-0'), 'PO Qty 20 · Received before 5 · Shortage 0', reason: 'all that is still to come');
    await t.enterText(box('grl-q-0'), '10');
    await settle(t, 300);
    expect(txt('grl-po-0'), 'PO Qty 20 · Received before 5 · Shortage 5 Kg', reason: '"po qty ste 10 ania ahe 5" – the PO stays open for it');
    expect(sent(srv, 'poOpen').every((x) => x['grn'] == null), true, reason: 'a new GRN');
    Navigator.of(t.element(find.byKey(const Key('grf')))).pop();
    await net(t);
    // a site without step 6: no discount (a note), nothing of it sent
    srv.storeStep6 = false;
    await tapK(t, 'gr-new');
    await net(t);
    expect([find.byKey(const Key('grf-bd')), find.byKey(const Key('grf-nodisc'))].map((f) => f.evaluate().length), [0, 1]);
  }, tags: ['golden']);

  testWidgets('(3.55.0) Store – Inward (GRN) against a PO (its lines still to come; more than it asked first); Issue to a machinery; a Return', (t) async {
    final srv = await openStoreWork(t);
    await tapK(t, 'sw-grn');
    await net(t);
    expect(find.byKey(const Key('gr-4')), findsOneWidget);
    await tapK(t, 'gr-new');
    await net(t);
    // (as the web's GRN form) Clear: asked first, the form empty again
    await t.enterText(box('grf-sup'), 'Someone Typed');
    await tapK(t, 'grf-clear');
    await settle(t, 600);
    expect(find.text('Clear the form?'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Clear'));
    await settle(t, 600);
    expect(t.widget<TextField>(box('grf-sup')).controller!.text, '');
    await tapK(t, 'grf-po');
    await settle(t, 600);
    await t.tap(find.textContaining('PO 1 – Shri Traders').last);
    await settle(t, 600);
    expect((t.widget<TextField>(box('grl-q-0')).controller!).text, '15', reason: 'what is still to come of PO 1');
    expect((t.widget<TextField>(box('grf-sup')).controller!).text, 'Shri Traders');
    await t.enterText(box('grl-q-0'), '20');
    await settle(t, 300);
    await tapK(t, 'gr-save');
    await net(t);
    expect(find.text('More than the PO'), findsOneWidget);
    await t.tap(find.text('Take it in'));
    await net(t);
    final gs = sent(srv, 'grnSave');
    expect([gs.length, gs.last['confirmOver'], (gs.last['grn'] as Map)['po_no'], ((gs.last['grn'] as Map)['lines'] as List).single], [2, true, 1, {'code': 'ITM-0002', 'qty': '20', 'rate': '100', 'gst_pct': '5', 'po_line': 1, 'remark': ''}]);
    expect(find.textContaining('GRN 5 saved'), findsOneWidget);
    Navigator.of(t.element(find.byKey(const Key('gr-list')))).pop();
    await net(t);
    // Issue to a machinery, a returnable line
    await tapK(t, 'sw-issue');
    await net(t);
    await tapK(t, 'is-new');
    await net(t);
    await tapK(t, 'isf-kind');
    await settle(t, 600);
    await t.tap(find.text('Machinery').last);
    await settle(t, 600);
    await tapK(t, 'isf-mach');
    await settle(t, 600);
    await t.tap(find.text('Sany 210 (No.1) – Excavator').last);
    await settle(t, 600);
    await tapK(t, 'isl-add');
    await settle(t, 800);
    await t.tap(find.byKey(const Key('pick-ITM-0001 · Hydraulic Hose 1/2 inch (Mtr)')));
    await settle(t, 600);
    await t.enterText(box('isl-q-0'), '2');
    await tapK(t, 'isl-ret-0');
    await t.pump();
    await tapK(t, 'is-save');
    await net(t);
    final iss = sent(srv, 'issueSave').single['issue'] as Map;
    expect([iss['to_kind'], iss['machinery'], iss['party'], iss['debit']], ['Machinery', 'Sany 210 (No.1)', '', false]);
    expect((iss['lines'] as List).single, {'code': 'ITM-0001', 'qty': '2', 'returnable': true, 'serial': '', 'rate': '', 'gst_pct': '', 'remark': ''});
    expect(find.textContaining('Outward 8 saved'), findsOneWidget);
    // a return of outward 7 (3 of 4 still out)
    await tapK(t, 'is-ret-7');
    await net(t);
    expect(find.textContaining('still out 3'), findsOneWidget);
    await t.enterText(box('rt-q-0'), '1');
    await tapK(t, 'rt-save');
    await net(t);
    expect((sent(srv, 'retSave').single['ret'] as Map)['lines'], [{'issue_line': 71, 'qty': '1', 'remark': ''}]);
    expect(find.text('Return 2 saved.'), findsOneWidget);
  });

  testWidgets('(3.55.0) Store – Stock & Reports (shown, Excel); Opening stock (only the changed rows) and the numbers', (t) async {
    final srv = await openStoreWork(t);
    final files = catchFiles();
    await tapK(t, 'sw-reports');
    await net(t);
    expect(sent(srv, 'report').first, {'action': 'report', 'kind': 'stock', 'date': '2026-10-14', 'cat': '', 'below': false, 'all': false});
    expect(find.text('Hydraulic Hose 1/2 inch'), findsOneWidget);
    expect(find.text('3,550'), findsOneWidget, reason: 'the total');
    await tapK(t, 'sr-xl');
    await net(t);
    expect(files.single.$1, startsWith('Stock_'));
    final rows = readSheets(files.single.$2).first.rows;
    expect(rows.any((r) => r.length > 3 && r[0] == 'ITM-0002' && r[2] == 10.5), true, reason: 'numbers as numbers');
    Navigator.of(t.element(find.byKey(const Key('sr-list')))).pop();
    await net(t);
    await tapK(t, 'sw-settings');
    await net(t);
    // the numbers (on top)
    await t.enterText(box('nm-grn'), '101');
    await tapK(t, 'nm-save');
    await net(t);
    expect(sent(srv, 'numbersSave').single, {'action': 'numbersSave', 'GRN': '101', 'OUT': '8'});
    // the opening stock: only the changed rows
    expect((t.widget<TextField>(box('op-q-ITM-0001')).controller!).text, '20');
    await reach(t, 'op-q-ITM-0002', 'op-list');
    await t.enterText(box('op-q-ITM-0002'), '4');
    await t.enterText(box('op-r-ITM-0002'), '95');
    await tapK(t, 'op-save');
    await net(t);
    expect(sent(srv, 'openingSave').single, {'action': 'openingSave', 'date': '2026-10-01', 'rows': [{'code': 'ITM-0002', 'qty': '4', 'rate': '95', 'date': '2026-10-01'}]});
    expect(find.text('Opening stock saved – 1 item(s).'), findsOneWidget);
  });

  Future<void> more(WidgetTester t, String item) async {
    await t.tap(find.byKey(const Key('en-more')));
    await settle(t, 600);
    await t.tap(find.byKey(Key(item)));
    await net(t);
  }

  // (3.31.7, Mechanical update-149) the Log Book Debit Statement: the statement, Change rates (one / all shown), Import party + rate
  Future<void> openLdebit(WidgetTester t) async {
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-financial')));
    await net(t);
    await t.scrollUntilVisible(find.text('Log Book Debit Statement'), 300, scrollable: find.ancestor(of: find.text('Debit Recovery Statement'), matching: find.byType(Scrollable)).first);
    await settle(t, 300);
    await t.tap(find.text('Log Book Debit Statement'));
    await net(t);
  }

  testWidgets('(3.31.7) Log Book Debit Statement: a party / one machinery (blank = all), the statement; Change rates – one, or one for all shown; Import party + rate → saveLogDebits', (t) async {
    phone(t);
    final srv = FakeServer();
    srv.perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await openLdebit(t);
    expect(find.byKey(const Key('rep-party')), findsOneWidget);
    await tapK(t, 'rep-go');
    await net(t);
    expect(srv.reportAsked.single['fn'], 'rptLogDebit');
    expect(srv.reportAsked.single['party'], '', reason: 'blank = all parties');
    expect(srv.reportAsked.single['no'], '', reason: 'blank = all machinery');
    expect(find.byKey(const Key('rtable-Summary')), findsOneWidget);
    expect(find.byKey(const Key('rtable-Details')), findsOneWidget);
    // one rate changed, then one rate for all shown (the entry in a Debit Note is not there)
    await tapK(t, 'ldebit-rates');
    await net(t);
    expect(find.byKey(const Key('ld-rate-2')), findsOneWidget);
    expect(find.byKey(const Key('ld-rate-3')), findsNothing, reason: 'the entry in RCL/VTR/DN-001 keeps its rate');
    await t.enterText(find.byKey(const Key('ld-rate-0')), '60');
    await settle(t, 300);
    expect(find.text('Save changed rates (1)'), findsOneWidget);
    expect(find.text('58 KM × ₹60.00 = ₹3,480.00'), findsOneWidget);
    await t.enterText(find.byKey(const Key('ld-all')), '1200');
    await tapK(t, 'ld-apply');
    await settle(t, 300);
    expect(find.text('Save changed rates (3)'), findsOneWidget);
    await tapK(t, 'ld-save');
    await net(t);
    expect(find.text('Save 3 changed rates?'), findsOneWidget);
    expect(find.textContaining('MH-25-LD-2169 · 15-10-2026 · Day: ₹55.00 → ₹1,200.00'), findsOneWidget);
    await tapK(t, 'ask-yes');
    await net(t);
    expect(srv.ldSaved.single, {
      'rows': [
        {'logId': 'MH-25-LD-2169|2026-10-15|Day', 'rate': 1200},
        {'logId': 'MH-25-LD-0210|2026-10-14|Day', 'rate': 1200},
        {'logId': 'MH-25-LD-0210|2026-10-14|Night', 'rate': 1200},
      ],
      'from': 'report',
    });
    expect(srv.reportAsked.length, 2, reason: 'the statement made again');
    // the party and rate of saved entries from a file: a blank "Debit to" keeps its party
    pickThis('debit_to.csv', utf8.encode('Date,Shift,Machinery,Debit to,Rate\n15-10-2026,Day,MH-25-LD-2169,I E Enterprises,"1,050"\n14-10-2026,,MH-25-LD-0210,,60\n'));
    await tapK(t, 'ldebit-import');
    await net(t);
    expect(find.text('Import 2 lines – party and rate?'), findsOneWidget);
    expect(find.textContaining('Row 2: MH-25-LD-2169 · 15-10-2026 · Day → I E Enterprises @ ₹1050'), findsOneWidget);
    expect(find.textContaining('Row 3: MH-25-LD-0210 · 14-10-2026 → (its party) @ ₹60'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/63_ldebit_import.png'));
    await tapK(t, 'ask-yes');
    await net(t);
    expect(srv.ldSaved.last, {
      'rows': [
        {'line': '2', 'date': '2026-10-15', 'shift': 'Day', 'no': 'MH-25-LD-2169', 'to': 'I E Enterprises', 'rate': '1050'},
        {'line': '3', 'date': '2026-10-14', 'shift': '', 'no': 'MH-25-LD-0210', 'rate': '60'},
      ],
      'from': 'import',
    });
  }, tags: ['golden']);

  testWidgets('(3.31.7) Log Book Debit Statement with Log Book View access: the statement, no Change rates / Import', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await openLdebit(t);
    await tapK(t, 'rep-go');
    await net(t);
    expect(find.byKey(const Key('rtable-Summary')), findsOneWidget);
    expect(find.byKey(const Key('ldebit-rates')), findsNothing);
    expect(find.byKey(const Key('ldebit-import')), findsNothing);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/64_ldebit_statement.png'));
  }, tags: ['golden']);

  testWidgets('(3.11.0) Diesel Issue ⋮: Import from Excel – each row checked (Fix the file first / Import N rows) → importDiesel; the template; All dates & Export', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    final files = catchFiles();
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    // a file whose machinery is not in this site's Master: nothing can be imported
    pickThis('diesel_issue.xlsx', File('test/fixtures/sheets/diesel_issue.xlsx').readAsBytesSync());
    await more(t, 'en-import');
    expect(find.text('Fix the file first'), findsOneWidget);
    expect(find.textContaining('rows have a problem (marked ✗). Nothing was imported.'), findsOneWidget);
    expect(find.textContaining('machinery not in Master'), findsWidgets);
    await t.tap(find.byKey(const Key('imp-ok')));
    await net(t);
    expect(srv.importSent, isEmpty);
    // a good CSV: by number / name in other letters, the place in small letters, "1,250"
    pickThis('issues.csv', utf8.encode('Date,Shift,Diesel Source,Machinery Number / Name,Diesel Qty (Ltr),Hrs Reading\n14-10-2026,Day,dispenser,sany 210 (no.1),60,4712\n13-10-2026,night,VTR Store,MH-25-AJ-2169,"1,250",\n'));
    await more(t, 'en-import');
    expect(find.text('Import 2 diesel issues?'), findsOneWidget);
    expect(find.textContaining('Total 1,310 Ltr.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/34_import_check.png'));
    await t.tap(find.byKey(const Key('imp-go')));
    await net(t);
    final sent = srv.importSent.single;
    expect(sent['fn'], 'importDiesel');
    expect(sent['rows'], [
      {'line': '2', 'date': '2026-10-14', 'shift': 'Day', 'source': 'Dispenser', 'no': 'Sany 210 (No.1)', 'qty': 60, 'kmReading': '', 'hrReading': 4712, 'driver': '', 'remark': ''},
      {'line': '3', 'date': '2026-10-13', 'shift': 'Night', 'source': 'VTR Store', 'no': 'MH-25-AJ-2169', 'qty': 1250, 'kmReading': '', 'hrReading': '', 'driver': '', 'remark': ''},
    ]);
    expect(find.text('2 diesel issues imported (1,310 Ltr).'), findsOneWidget);
    // the template: the web's headings, a machinery on site today
    await more(t, 'en-template');
    expect(files.last.$1, 'Diesel Issue – import template.xlsx');
    final tpl = readSheets(files.last.$2).single;
    expect(tpl.name, 'Diesel Issue');
    expect(tpl.rows.first, ['Date', 'Shift', 'Diesel Source', 'Machinery Number / Name', 'Diesel Qty (Ltr)', 'KM Reading', 'Hrs Reading', 'Driver Name', 'Remark']);
    expect(tpl.rows[1].take(3), ['14-10-2026', 'Day', 'Dispenser']);
    expect(tpl.rows[1][3], isIn(['Sany 210 (No.1)', 'MH-25-AJ-2169']));
    expect(tpl.rows[1][4], 60);
    // all dates: the web's filter; Today; the % of the total; % by machinery; Export – the web's file
    await more(t, 'en-find');
    expect(srv.listAsked.last, {'fn': 'getDieselIssues', 'from': '', 'to': '', 'no': '', 'shift': '', 'source': '', 'owner': '', 'driver': '', 'q': ''});
    expect(find.text('Entries: 4   Total diesel: 240 Ltr'), findsOneWidget);
    await t.tap(find.byKey(const Key('ef-r-today')));
    await net(t);
    expect(srv.listAsked.last['from'], '2026-10-14');
    expect(srv.listAsked.last['to'], '2026-10-14');
    expect(find.textContaining('25% of total'), findsOneWidget, reason: '60 of 240');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/35_entry_find.png'));
    await reach(t, 'ef-share', 'ef-list');
    await tapK(t, 'ef-share');
    await settle(t, 500);
    await reach(t, 'ef-sh-3', 'ef-list');
    expect(find.text('Sany 210 (No.1)'), findsWidgets);
    expect(find.text('80 Ltr · 33.33%'), findsWidgets);
    await reach(t, 'ef-export', 'ef-list');
    await tapK(t, 'ef-export');
    await net(t);
    expect(srv.listAsked.last['all'], true);
    expect(files.last.$1, 'Diesel Issue 14-10-2026 to 14-10-2026.xlsx');
    final ex = readSheets(files.last.$2).single.rows;
    expect(ex[2].first, 'Diesel Issue – 14-10-2026 to 14-10-2026');
    expect(ex[4].take(5), ['Issue ID', 'Date', 'Shift', 'Diesel Source', 'Machinery Number']);
    expect([for (final r in ex.sublist(5, 9)) r.first], ['DI-000520', 'DI-000521', 'DI-000522', 'DI-000525'], reason: 'oldest first, as the web');
    expect(ex.last.first, 'Total');
    expect(ex.last[8], 240);
    expect(find.text('4 diesel issues exported.'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.11.0) Multiple entries: Transfer rows → saveTransferBulk; Diesel one date – many machinery (a warning: Save all anyway); one machinery – many dates', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Diesel Transfer'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Transfer')));
    await net(t);
    await more(t, 'en-many');
    expect(find.byKey(const Key('tm-row-1')), findsOneWidget, reason: 'two rows to start');
    await t.enterText(box('tm-qty-0'), '500');
    await t.enterText(box('tm-qty-1'), '300');
    await t.enterText(box('tm-remark-1'), 'For night work');
    await settle(t, 300);
    expect(find.text('Rows: 2  Qty: 800 Ltr'), findsOneWidget);
    await tapK(t, 'tm-add');
    await settle(t, 300);
    expect(find.byKey(const Key('tm-row-2')), findsOneWidget);
    await tapK(t, 'tm-save');
    await settle(t, 600);
    expect(find.text('Save 2 transfers?'), findsOneWidget);
    await t.tap(find.text('Save 2 transfers'));
    await net(t);
    expect(srv.importSent.single, {
      'fn': 'saveTransferBulk',
      'rows': [
        {'line': 1, 'date': '2026-10-14', 'shift': 'Day', 'from': 'Dispenser', 'to': 'VTR Store', 'qty': 500, 'remark': ''},
        {'line': 2, 'date': '2026-10-14', 'shift': 'Day', 'from': 'Dispenser', 'to': 'VTR Store', 'qty': 300, 'remark': 'For night work'},
      ],
    });
    expect(find.text('2 transfers saved (800 Ltr).'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // Diesel Issue – one date, many machinery
    await t.tap(find.byTooltip('All entries'));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await more(t, 'en-many');
    expect(find.textContaining('Dispenser stock on this date: 813 Ltr'), findsOneWidget);
    await tapK(t, 'im-row-0-pick');
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)').last);
    await settle(t, 600);
    await t.enterText(box('im-row-0-qty'), '60');
    await t.enterText(box('im-row-0-hr'), '1');
    await settle(t, 300);
    expect(find.text('753 Ltr'), findsOneWidget, reason: 'the stock after this row');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/36_issue_many.png'));
    await tapK(t, 'im-save');
    await net(t);
    expect(find.text('Please check these rows'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final bulk = [for (final x in srv.importSent.where((x) => x['fn'] == 'saveDieselBulk')) x['b'] as Map];
    expect([for (final b in bulk) b['force']], [false, true]);
    expect(bulk.first['rows'], [
      {'no': 'Sany 210 (No.1)', 'qty': '60', 'kmReading': '', 'hrReading': '1', 'driver': '', 'remark': '', 'mode': 'Hrs'},
      {'no': '', 'qty': '', 'kmReading': '', 'hrReading': '', 'driver': '', 'remark': '', 'mode': ''},
    ], reason: 'as the web: every row, the typed text');
    expect([bulk.first['date'], bulk.first['shift'], bulk.first['source']], ['2026-10-14', 'Day', 'Dispenser']);
    expect(find.text('1 diesel issues saved (DI-000527 to DI-000527).'), findsOneWidget);
    // one machinery, many dates: the next row is the next day; the KM its meter gives (update-187: an earlier day is the Admin's – a
    // user dates only today)
    s.admin = true;
    await reach(t, 'im-t-mach', 'im-list');
    await tapK(t, 'im-t-mach');
    await settle(t, 500);
    await reach(t, 'im-mach', 'im-list');
    await tapK(t, 'im-mach');
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await settle(t, 600);
    await reach(t, 'im-mrow-0-date', 'im-list');
    await tapK(t, 'im-mrow-0-date');
    await settle(t, 600);
    await t.tap(find.text('13').last);
    await settle(t, 300);
    await t.tap(find.text('OK'));
    await settle(t, 600);
    await reach(t, 'im-mrow-0-qty', 'im-list');
    await t.enterText(box('im-mrow-0-qty'), '50');
    await reach(t, 'im-mrow-0-km', 'im-list');
    await t.enterText(box('im-mrow-0-km'), '15130');
    await reach(t, 'im-madd', 'im-list');
    await tapK(t, 'im-madd');
    await net(t);
    await reach(t, 'im-mrow-1-qty', 'im-list');
    await t.enterText(box('im-mrow-1-qty'), '40');
    await reach(t, 'im-mrow-1-km', 'im-list');
    await t.enterText(box('im-mrow-1-km'), '15200');
    await settle(t, 300);
    expect(find.text('Rows: 2  Diesel: 90 Ltr'), findsOneWidget);
    await reach(t, 'im-madd', 'im-list');
    await tapK(t, 'im-madd');
    await settle(t, 400);
    expect(find.text('Diesel can be entered only up to today (14-10-2026).'), findsOneWidget);
    await tapK(t, 'im-msave');
    await settle(t, 600);
    expect(find.text('Save 2 diesel issues of MH-25-AJ-2169?'), findsOneWidget);
    await t.tap(find.text('Save 2 entries'));
    await net(t);
    final imp = srv.importSent.lastWhere((x) => x['fn'] == 'importDiesel');
    expect(imp['rows'], [
      {'line': 1, 'date': '2026-10-13', 'shift': 'Day', 'source': 'Dispenser', 'no': 'MH-25-AJ-2169', 'qty': 50, 'kmReading': 15130, 'hrReading': '', 'driver': '', 'remark': ''},
      {'line': 2, 'date': '2026-10-14', 'shift': 'Day', 'source': 'Dispenser', 'no': 'MH-25-AJ-2169', 'qty': 40, 'kmReading': 15200, 'hrReading': '', 'driver': '', 'remark': ''},
    ]);
    expect(find.text('2 diesel issues saved for MH-25-AJ-2169 (90 Ltr).'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.12.0) Log Book ⋮: All dates – the web\'s filter, the totals, the period total; Export date-wise read back; Import from Excel – a changed entry overwritten', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit'; // Import from Excel and the templates: Edit only, as on the web
    final s = await ready(t, srv);
    final files = catchFiles();
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Log Book')));
    await net(t);
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('lb-find')));
    await net(t);
    expect(srv.listAsked.last, {'fn': 'getLogBookList', 'from': '2026-10-13', 'to': '2026-10-14', 'no': '', 'shift': '', 'ownership': '', 'type': '', 'owner': '', 'q': ''},
        reason: 'the last 2 days, as the web opens its list');
    expect(find.text('Entries: 3   Machinery: 2   KM: 260   Hrs: 8   Issued: 140 L   Consumed: 186.29 L'), findsOneWidget);
    expect(find.textContaining('Period total – machinery-wise (13-10-2026 to 14-10-2026)'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/37_log_find.png'));
    await reach(t, 'lf-exp-date', 'lf-list');
    await tapK(t, 'lf-exp-date');
    await net(t);
    expect(srv.listAsked.last['all'], true);
    expect(srv.listAsked.last['own'], '');
    expect(files.last.$1, 'Log Book date-wise 13-10-2026 to 14-10-2026.xlsx');
    final tab = readSheets(files.last.$2).single;
    expect(tab.name, 'Date-wise');
    expect(tab.rows[2].first, 'Log Book – date-wise – 13-10-2026 to 14-10-2026');
    expect(tab.rows[4].take(5), ['Date', 'Shift', 'Machinery', 'Type', 'Measured by']);
    expect(tab.rows[5].take(5), ['13-10-2026', 'Full Day', 'MH-25-AJ-2169', 'Tipper', 'KM']);
    expect(tab.rows[6].take(3), ['13-10-2026', 'Full Day', 'Sany 210 (No.1)'], reason: 'a date without its entry: blank to fill');
    expect(tab.rows.last.first, 'Total – 3 entries');
    expect(find.text('4 Log Book rows exported.'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // Import from Excel: a blank row left out; the server says one entry is already there, different – overwrite
    pickThis('log.csv', utf8.encode('Date,Shift,Machinery,Measured by,Close KM,Close Hrs,Work Done\n13-10-2026,Full Day,MH-25-AJ-2169,km,15100,,Carting\n14-10-2026,,sany 210 (no.1),,,4712,Excavation\n15-10-2026,,MH-25-AJ-2169,,,,\n'));
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('lb-import')));
    await net(t);
    expect(find.text('Import into the Log Book'), findsOneWidget);
    expect(find.byKey(const Key('li-row-1')), findsOneWidget);
    await tapK(t, 'li-go');
    await net(t);
    expect(find.text('1 entry is already in the Log Book – but different'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    expect(find.text('Import into the Log Book?'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final chk = srv.importSent.firstWhere((x) => x['fn'] == 'checkLogImport')['x'] as Map;
    expect((chk['rows'] as List).first, {
      'line': '2', 'date': '2026-10-13', 'shift': 'Full Day', 'no': 'MH-25-AJ-2169', 'unit': 'KM', 'mode': 'KM', 'tStart': '', 'tEnd': '', 'tBreak': '', 'trip': '', 'challan': '',
      'openingKm': '', 'closingKm': 15100, 'openingHr': '', 'closingHr': '', 'openingDiesel': '', 'chFrom': '', 'chTo': '', 'work': 'Carting', 'driver': '', 'remark': '', 'debitTo': '', 'debitRate': '', 'needWork': false,
    });
    final imp = srv.importSent.lastWhere((x) => x['fn'] == 'importLogBook')['x'] as Map;
    expect(imp['overwrite'], true);
    expect([for (final r in imp['rows'] as List) (r as Map)['no']], ['MH-25-AJ-2169', 'Sany 210 (No.1)']);
    expect(find.text('Log Book: 1 added, 1 overwritten, 0 skipped.'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.13.0) Asset Master ⋮: QR labels – all on site or one; Import from Excel – a mistake listed, then checked, asked and saved (importMaster)', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Asset Master');
    await t.tap(find.byKey(const Key('m-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('m-qr')));
    await settle(t, 800);
    // (3.31.8, update-150) by owner, or the machinery ticked – one or many; 8 on an A4 page
    expect(find.text('2 ticked – 1 page'), findsOneWidget, reason: 'the machinery on site today (OLD-9 left), all ticked');
    expect(find.byKey(const Key('qr-MH-25-AJ-2169')), findsOneWidget);
    expect(find.byKey(const Key('qr-OLD-9')), findsNothing);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/39_qr_labels.png'));
    await t.tap(find.byKey(const Key('qr-owner')));
    await settle(t, 600);
    await t.tap(find.text('I E Enterprises (1)').last);
    await settle(t, 600);
    expect(find.text('1 ticked – 1 page'), findsOneWidget, reason: 'an owner: all its machinery ticked');
    expect(find.byKey(const Key('qr-Sany 210 (No.1)')), findsNothing);
    await t.tap(find.byKey(const Key('qr-untick')));
    await settle(t, 300);
    expect(find.text('Nothing ticked'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('qr-make'))).onPressed, isNull, reason: 'nothing to make');
    await t.tap(find.byKey(const Key('qr-MH-25-AJ-2169')));
    await settle(t, 300);
    expect(find.text('1 ticked – 1 page'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('qr-make'))).onPressed, isNotNull);
    Navigator.of(t.element(find.byKey(const Key('qr-make')))).pop();
    await settle(t, 600);
    // a mistake in the file: nothing imported, the rows listed
    pickThis('master.csv', utf8.encode('Machinery Number,Machinery Name,Type of Machinery\n,BAD,\n'));
    await t.tap(find.byKey(const Key('m-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('m-import')));
    await net(t);
    expect(find.text('Nothing imported'), findsOneWidget);
    expect(find.text('• Excel row 2: Type of Machinery is required.'), findsOneWidget);
    await t.tap(find.byKey(const Key('tell-ok')));
    await settle(t, 400);
    pickThis('master.csv', utf8.encode('Notes\nMachinery Number,Machinery Name,Type of Machinery,Standard Average (KM/Ltr),PUC Valid Upto\nMH-25-AJ-2169,,Tipper,3.6,n/a\n,Roller 1,Roller,,30-09-2027\n'));
    await t.tap(find.byKey(const Key('m-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('m-import')));
    await net(t);
    expect(find.text('Import this file?'), findsOneWidget);
    expect(find.text('• New machinery: 1'), findsOneWidget);
    expect(find.text('• Existing machinery that will be updated: 1'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final calls = srv.masterCalls.where((c) => c['fn'] == 'importMaster').toList();
    expect([for (final c in calls) c['save']], [false, false, true]);
    expect(calls.last['rows'], [
      {'line': 3, 'no': 'MH-25-AJ-2169', 'name': '', 'type': 'Tipper', 'kmStd': 3.6, 'pucUpto': 'NA'},
      {'line': 4, 'no': '', 'name': 'Roller 1', 'type': 'Roller', 'kmStd': '', 'pucUpto': '2027-09-30'},
    ]);
    expect(find.text('Imported: 1 new, 1 updated.'), findsOneWidget);
    expect(find.byKey(const Key('m-NEW-1')), findsOneWidget, reason: 'the Master the server sent back');
  }, tags: ['golden']);

  testWidgets('(3.13.0) Vehicle Compliance ⋮: Import Excel – the papers read, the dates it changes asked, saved (importCompliance)', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vehicle Compliance');
    pickThis('papers.csv', utf8.encode('Machinery No,Type,PUC Valid Upto,Permit,Status (not imported)\nMH-25-AJ-2169,Tipper,30-09-2027,NA,Expired\n,,,,\n'));
    await t.tap(find.byKey(const Key('cp-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('cp-import')));
    await net(t);
    expect(find.text('Import 2 dates?'), findsOneWidget);
    expect(find.text('• MH-25-AJ-2169 – PUC: 01-10-2026 → 30-09-2027'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final calls = srv.masterCalls.where((c) => c['fn'] == 'importCompliance').toList();
    expect([for (final c in calls) c['save']], [false, true]);
    expect(calls.first['rows'], [
      {'line': 2, 'no': 'MH-25-AJ-2169', 'docs': {'PUC': '2027-09-30', 'Permit': 'NA'}, 'raw': {'PUC': '30-09-2027', 'Permit': 'NA'}},
    ]);
    expect(find.text('Imported: 2 date(s) on 1 machinery.'), findsOneWidget);
  });

  testWidgets('(3.13.0 / 3.18.1) Edit Log Book of a water tanker: Export Excel – every water tanker of every agency, VEHICLE NO picked from the list; Import Excel – each line its own tanker (none: "Fix the file first"), checked, asked, imported, the tanker read again', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..tanker = true
      ..tanker2 = true;
    final s = await ready(t, srv);
    final files = catchFiles();
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last); // (3.31.0) the module (the tile of today's entries is Logbook too)
    await net(t);
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 500);
    await t.tap(find.text('Edit Log Book').last);
    await net(t);
    await tapK(t, 'lx-no');
    await net(t);
    await t.tap(find.text('MH-04-J-9844').last);
    await net(t);
    await tapK(t, 'lx-q-this');
    await settle(t, 300);
    await tapK(t, 'lx-load');
    await net(t);
    await reach(t, 'lt-export-b', 'lx-list');
    await tapK(t, 'lt-export-b');
    await net(t);
    expect(files.last.$1, 'Water tankers 01-10-2026 to 14-10-2026.xlsx');
    expect(srv.calls, contains('mech:getLogBookList'), reason: 'every tanker\'s trips of these dates');
    final tabs = readSheets(files.last.$2), tab = tabs.first;
    expect(tab.name, 'Trips');
    expect(tab.rows[2].first, 'WATER TANKER REPORT – all water tankers – 01-10-2026 to 14-10-2026');
    expect(tab.rows[4], ['SR. NO.', 'DATE', 'SHIFT', 'NAME OF AGENCY', 'VEHICLE NO', 'CHALLAN NO', 'DISPATCH TIME', 'UNLOAD TIME', 'TRIP', 'CHAINAGE NO', 'USE FOR']);
    expect([for (final r in tab.rows.sublist(5, 8)) [(r[0] as num).toInt(), for (final c in r.skip(1).take(5)) '$c']], [
      [1, '13-10-2026', 'Night', 'Patil Water Supply', 'MH-12-AB-1001', 'P-7'],
      [2, '14-10-2026', 'Day', 'Chalke Enterprises', 'MH-04-J-9844', '123'],
      [3, '14-10-2026', 'Day', 'Chalke Enterprises', 'MH-04-J-9844', '18522'],
    ], reason: 'both agencies\' tankers, date by date');
    expect(tab.rows.skip(8).every((r) => r.take(5).every((c) => c == '')), true, reason: 'no tanker fixed in the empty lines (the agency is a formula; the 100 lines and their cells: the unit test)');
    expect(tabs[1].name, 'Lists');
    expect(tabs[1].rows, [['MH-04-J-9844', 'Chalke Enterprises'], ['MH-12-AB-1001', 'Patil Water Supply']], reason: 'the VEHICLE NO drop-down: every water tanker');
    expect(find.textContaining('3 trips of 2 water tankers and 100 empty lines.'), findsOneWidget);
    await settle(t, 4500); // (the message – three lines now – gone from over the buttons)
    // a line without its VEHICLE NO: not given to the tanker open – nothing sent
    pickThis('trips.csv', utf8.encode('DATE,SHIFT,VEHICLE NO,CHALLAN NO,DISPATCH TIME,UNLOAD TIME,USE FOR\n13-10-2026,night,,WT-9,21:00,21:30,Curing\n13-10-2026,,MH-04-J-0001,WT-10,08:00,08:20,\n'));
    await reach(t, 'lt-import-b', 'lx-list');
    await tapK(t, 'lt-import-b');
    await net(t);
    expect(find.text('Fix the file first'), findsOneWidget);
    expect(find.text('• Line 2: pick the VEHICLE NO – the water tanker of this trip.'), findsOneWidget);
    expect(srv.logBulk.where((c) => c['fn'] == 'checkTankerImport'), isEmpty);
    await t.tap(find.byKey(const Key('tell-ok')));
    await net(t);
    pickThis('trips.csv', utf8.encode('DATE,SHIFT,VEHICLE NO,CHALLAN NO,DISPATCH TIME,UNLOAD TIME,USE FOR\n13-10-2026,night,MH-04-J-9844,WT-9,21:00,21:30,Curing\n13-10-2026,,MH-04-J-0001,WT-10,08:00,08:20,\n'));
    await reach(t, 'lt-import-b', 'lx-list');
    await tapK(t, 'lt-import-b');
    await net(t);
    expect(find.text('Import the trips?'), findsOneWidget);
    expect(find.text('• 2 trips will be added (1 tanker)'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final chk = srv.logBulk.firstWhere((c) => c['fn'] == 'checkTankerImport')['x'] as Map;
    expect(chk['rows'], [
      {'line': '2', 'no': 'MH-04-J-9844', 'date': '2026-10-13', 'shift': 'Night', 'c': 'WT-9', 'a': '21:00', 'b': '21:30', 'ch': '', 'u': 'Curing'},
      {'line': '3', 'no': 'MH-04-J-0001', 'date': '2026-10-13', 'shift': 'Day', 'c': 'WT-10', 'a': '08:00', 'b': '08:20', 'ch': '', 'u': ''},
    ]);
    expect(srv.logBulk.where((c) => c['fn'] == 'importTankerTrips').length, 1);
    expect(find.text('Water tanker: 2 trips added, 1 already saved.'), findsOneWidget);
    expect(srv.logBulk.where((c) => c['fn'] == 'getTankerRange').length, 2, reason: 'the tanker read again');
  });

  testWidgets('(3.13.0) Store – Import from Excel: every row checked (new / already there / near name); a near name added only when ticked; the template', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    final files = catchFiles();
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await toSiteHome(t); // (3.174.0) the Store opens from its tile on the site home
    await seen(t, find.text('Store'));
    await settle(t, 400);
    await t.tap(find.text('Store'));
    await net(t);
    await t.tap(find.byKey(const Key('st-tab-items')));
    await settle(t, 800);
    await tapK(t, 'st-tpl');
    await net(t);
    expect(files.last.$1, 'Items_template.xlsx');
    final tpl = readSheets(files.last.$2).single;
    expect(tpl.name, 'Items');
    expect(tpl.rows, [
      ['Item Code', 'Item Name', 'Unit', 'Category', 'HSN Code', 'GST %', 'Min Stock', 'Status'],
      ['', 'Hydraulic Hose 1/2 inch', 'Mtr', 'Spare Parts', '40092100', 18, 10, ''],
    ]);
    pickThis('items.csv', utf8.encode('Item Name,Unit,Category,GST %\nSugar,Kg,Canteen,5\nSugaar,Kg,Canteen,"1,000"\nGrease,Kg,Spare Parts,18\n\n'));
    await tapK(t, 'st-import');
    await net(t);
    expect(find.text('Import from Excel – check'), findsOneWidget);
    expect(find.text('3 rows: 1 new, 1 already there (left out), 1 near names to confirm, 0 with a mistake.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/38_store_import.png'));
    await tapK(t, 'si-go');
    await net(t);
    expect(find.text('Confirm the near names first.'), findsWidgets, reason: 'not ticked: the server refuses, the check is read again');
    await tapK(t, 'si-ok-3');
    await settle(t, 300);
    await tapK(t, 'si-go');
    await net(t);
    final imps = srv.storeSent.where((x) => x['action'] == 'import').toList();
    expect([for (final x in imps) jsonEncode([x['check'], x['confirm']])], ['[true,{}]', '[null,{}]', '[true,{}]', '[null,{"3":["ITM-0002"]}]']);
    expect((imps.first['rows'] as List)[1], {'line': 3, 'name': 'Sugaar', 'unit': 'Kg', 'category': 'Canteen', 'hsn': '', 'gst': '1,000', 'minStock': ''});
    expect(find.text('2 items imported, 1 already there (left out).'), findsOneWidget);
    await seen(t, find.text('5 of 5 items'));
    expect(find.text('5 of 5 items'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.14.0) Diesel Issue: the machinery\'s diesel history (last fill, the reading as the hint, the last driver); the photos of a saved fill', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await net(t);
    expect(srv.extraCalls.firstWhere((c) => c['fn'] == 'dieselHistory')['x'], {'no': 'MH-25-AJ-2169', 'date': '2026-10-14', 'limit': 5});
    expect(find.text('Diesel history – MH-25-AJ-2169'), findsOneWidget);
    expect(find.text('Last fill 13-10-2026 (yesterday) · 80 L · Last reading KM 15,100 (13-10-2026) · This month 520 L in 7 fills'), findsOneWidget);
    expect(find.text('Last 1 of 7 fills.'), findsOneWidget);
    expect(find.text('last 15,100'), findsOneWidget, reason: 'the last reading is the hint of the KM box');
    expect(t.widget<TextField>(find.byKey(const Key('d-driver'))).controller!.text, 'Ramesh', reason: 'the driver of the last fill');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/40_issue_history.png'));
    await t.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await net(t);
    // the photos of a saved fill
    await t.tap(find.text('Sany 210 (No.1)').first);
    await settle(t, 800);
    await t.tap(find.byKey(const Key('ed-photos')));
    await net(t);
    expect(srv.extraCalls.last, {'fn': 'getDieselPhotos', 'id': 'DI-000525'});
    expect(find.text('Photos – DI-000525 · Sany 210 (No.1) · 14-10-2026 Day · 60 L'), findsOneWidget);
    expect(find.text('Dashboard (reading)'), findsOneWidget);
    expect(find.text('Map (± 12 m)'), findsOneWidget);
    expect(find.text('The picture was not found.'), findsNWidgets(2));
  }, tags: ['golden']);

  testWidgets('(3.14.0) Diesel Transfer: the stock of From and To at the date, after the litres (getTransferBalance)', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Diesel Transfer'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Transfer')));
    await net(t);
    await t.tap(find.text('New Entry').last);
    await net(t);
    final a = srv.extraCalls.firstWhere((c) => c['fn'] == 'getTransferBalance')['args'] as List;
    expect([a[0], a[4]], ['2026-10-14', '']);
    expect(a[2] == a[3], false, reason: 'From and To are two places');
    await t.enterText(find.byType(TextField).first, '100');
    await settle(t, 400);
    expect(find.text('after 800 Ltr'), findsOneWidget);
    expect(find.text('after 400 Ltr'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '870');
    await settle(t, 400);
    expect(find.text('Can transfer up to 850 Ltr – more is not saved'), findsOneWidget, reason: '(Mechanical update-366) no stock = no entry');
  });

  testWidgets('(3.43.0, Mechanical update-162) his diesel sources: Diesel Issue and the From of a transfer offer only them (To and Inward: every place); none given: a red line; changed in the Portal: at the next sync', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms['Diesel Transfer'] = 'Edit'
      ..dsrc = {'Diesel Issue': ['VTR Store'], 'Diesel Transfer': ['VTR Store']}
      ..userInSync = true;
    final s = await ready(t, srv);
    expect([s.mySources('Diesel Issue'), s.mySources('Diesel Transfer'), s.locations], [['VTR Store'], ['VTR Store'], ['Dispenser', 'VTR Store']]);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    Finder chip(String l) => find.widgetWithText(ChoiceChip, l);
    // from the grid of Entries: a page's list, its New Entry
    Future<void> newEntry(String page) async {
      await t.tap(find.byKey(Key('entries-$page')));
      await net(t);
      await t.tap(find.text('New Entry').last);
      await net(t);
    }
    // back from the form (its own back arrow) to the list
    Future<void> formBack() async {
      await t.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await net(t);
    }
    // from the list to the grid
    Future<void> toGrid() async {
      await t.tap(find.byTooltip('All entries'));
      await net(t);
    }
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    // Diesel Issue: only VTR Store – shown although one (he sees where the diesel comes from), chosen
    await newEntry('Diesel Issue');
    expect(find.text('Diesel from'), findsOneWidget);
    expect(chip('VTR Store'), findsOneWidget);
    expect(chip('Dispenser'), findsNothing);
    expect(t.widget<ChoiceChip>(chip('VTR Store')).selected, true);
    expect(srv.issueBal.last.last, 'VTR Store', reason: 'the stock of his source');
    await formBack();
    await toGrid();
    // Diesel Transfer: From only VTR Store; To every place, ready on the other one
    await newEntry('Transfer');
    expect(chip('VTR Store'), findsNWidgets(2), reason: 'From and To');
    expect(chip('Dispenser'), findsOneWidget, reason: 'To only');
    expect(t.widget<ChoiceChip>(chip('Dispenser')).selected, true);
    final a = srv.extraCalls.lastWhere((c) => c['fn'] == 'getTransferBalance')['args'] as List;
    expect([a[2], a[3]], ['VTR Store', 'Dispenser']);
    await formBack();
    // "Multiple entries" of transfers: From only his
    await more(t, 'en-many');
    final f0 = t.widget(find.byKey(const Key('tm-from-0'))) as dynamic, t0 = t.widget(find.byKey(const Key('tm-to-0'))) as dynamic;
    expect([f0.items, f0.value, t0.items, t0.value], [['VTR Store'], 'VTR Store', ['Dispenser', 'VTR Store'], 'Dispenser']);
    await t.pageBack();
    await net(t);
    await toGrid();
    // the Super Admin takes every Issue source away in the Portal: the next sync – a red line, no chip
    srv.dsrc = {'Diesel Issue': [], 'Diesel Transfer': ['VTR Store']};
    await t.runAsync(() => s.liveTick());
    await net(t);
    expect(s.mySources('Diesel Issue'), isEmpty);
    await newEntry('Diesel Issue');
    expect(find.text('No diesel source is given to you – ask the Super Admin (Portal → Users & Access → Pages).'), findsOneWidget);
    expect(chip('VTR Store'), findsNothing);
    expect(chip('Dispenser'), findsNothing);
    await formBack();
    await toGrid();
    // every place ticked again (nothing kept for him): every source, as before – both places
    srv.dsrc = null;
    await t.runAsync(() => s.liveTick());
    await net(t);
    expect([s.mySources('Diesel Issue'), s.mySources('Diesel Transfer')], [['Dispenser', 'VTR Store'], ['Dispenser', 'VTR Store']]);
    await newEntry('Diesel Issue');
    expect(chip('Dispenser'), findsOneWidget);
    expect(chip('VTR Store'), findsOneWidget);
  });

  testWidgets('(3.44.0, Mechanical update-163) fuel: Home shows each fuel on its own; Diesel Issue offers the places of the car\'s fuel (CNG in kg, Electric: none); Transfer To of the From\'s fuel; the Dashboard of one fuel', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Diesel Transfer': 'Edit', 'Dashboard': 'View'})
      ..fuels = true;
    final s = await ready(t, srv);
    expect([s.multiFuel, s.siteFuels, s.placeFuel('PETROL CAN'), s.machine('MH-12-HO-2163')?.fuel, s.machine('MH-25-AJ-2169')?.fuel], [true, ['Diesel', 'Petrol', 'CNG'], 'Petrol', 'CNG', 'Diesel']);
    expect(s.fuelPlaces(s.locations, s.machine('MH-12-HO-1163')), ['PETROL CARD', 'PETROL CAN']);
    expect(s.fuelProblem(s.machine('MH-12-HO-1163'), 'DIESEL CARD'), 'DIESEL CARD holds Diesel and MH-12-HO-1163 runs on Petrol – pick a Petrol place (Asset Master → Fuel).');
    expect(s.fuelProblem(s.machine('MH-12-HO-3163'), 'PETROL CARD'), 'MH-12-HO-3163 runs on Electric – no fuel is issued to it (Asset Master → Fuel).');
    expect([fuelText('Diesel stock 40 L (Ltr)', 'CNG'), fuelText('डिझेल साठा', 'Petrol'), fuelText('Diesel summary', 'Diesel')], ['CNG stock 40 kg (kg)', 'पेट्रोल साठा', 'Diesel summary']);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    // Home: Diesel in big, Petrol and CNG under it – never added together
    expect((t.widget(find.byKey(const Key('home-stock'))) as dynamic).data, '150 L');
    expect((t.widget(find.descendant(of: find.byKey(const Key('home-fuel-Petrol')), matching: find.byType(Text))) as dynamic).data, 'Petrol 120 L');
    expect((t.widget(find.descendant(of: find.byKey(const Key('home-fuel-CNG')), matching: find.byType(Text))) as dynamic).data, 'CNG 32 kg');
    Finder chip(String l) => find.widgetWithText(ChoiceChip, l);
    Future<void> newEntry(String page) async {
      await t.tap(find.byKey(Key('entries-$page')));
      await net(t);
      await t.tap(find.text('New Entry').last);
      await net(t);
    }
    // back from the form (its own back arrow) to the list
    Future<void> formBack() async {
      await t.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await net(t);
    }
    // from the list to the grid
    Future<void> toGrid() async {
      await t.tap(find.byTooltip('All entries'));
      await net(t);
    }
    Future<void> pick(String no) async {
      await t.tap(find.byKey(const Key('d-machine')));
      await settle(t, 800);
      await t.tap(find.text(no).last);
      await net(t);
    }
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await newEntry('Diesel Issue');
    expect(find.text('Fuel from'), findsOneWidget, reason: 'a site with more than one fuel: the source is always shown');
    await pick('MH-12-HO-1163');
    expect([chip('PETROL CARD'), chip('PETROL CAN')].every((f) => f.evaluate().length == 1), true);
    expect(chip('DIESEL CARD'), findsNothing);
    expect(chip('CNG CARD'), findsNothing);
    expect(t.widget<ChoiceChip>(chip('PETROL CARD')).selected, true);
    expect(srv.issueBal.last.last, 'PETROL CARD', reason: 'the stock of the Petrol place');
    await pick('MH-12-HO-2163');
    expect(chip('CNG CARD'), findsOneWidget);
    expect(chip('PETROL CARD'), findsNothing);
    expect(t.widget<ChoiceChip>(chip('CNG CARD')).selected, true);
    expect(find.text('Kg'), findsOneWidget, reason: 'CNG in kg');
    expect(find.text('kg'), findsWidgets);
    await pick('MH-12-HO-3163');
    expect(find.text('MH-12-HO-3163 runs on Electric – no fuel is issued to it (Asset Master → Fuel).'), findsWidgets);
    await formBack();
    await toGrid();
    // Transfer: the To follows the From's fuel
    await newEntry('Transfer');
    await t.tap(chip('PETROL CARD').first);
    await net(t);
    expect(chip('PETROL CARD'), findsNWidgets(2), reason: 'From and To');
    expect(chip('PETROL CAN'), findsNWidgets(2), reason: 'From and To');
    expect(chip('DIESEL CARD'), findsOneWidget, reason: 'From only');
    expect(chip('CNG CARD'), findsOneWidget, reason: 'From only');
    expect(t.widget<ChoiceChip>(chip('PETROL CAN').last).selected, true, reason: 'To: the other Petrol place');
    await formBack();
    await more(t, 'en-many');
    await t.tap(find.byKey(const Key('tm-from-0')));
    await settle(t, 600);
    await t.tap(find.text('PETROL CARD').last);
    await net(t);
    final t0 = t.widget(find.byKey(const Key('tm-to-0'))) as dynamic;
    expect([t0.items, t0.value], [['PETROL CARD', 'PETROL CAN'], 'PETROL CAN']);
    await t.pageBack();
    await net(t);
    await toGrid();
    // the Dashboard: a Fuel chip each; the dashboard of one fuel – its words and unit; the site's stock is not changed by it
    srv.dashAsked.clear();
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    await t.tap(find.text('Dashboard'));
    await net(t);
    Iterable<dynamic> dashArgs() => srv.dashAsked.where((x) => x['fn'] == 'getDashboard').map((x) => (x['args'] as List).first);
    expect(dashArgs(), contains(equals({'from': '2026-10-01', 'to': '2026-10-14', 'fuel': 'Diesel'})), reason: 'Reports → Overview: the Diesel figures only');
    expect(dashArgs(), contains(equals({'from': '2026-10-14', 'to': '2026-10-14', 'fuel': 'Diesel'})), reason: 'the Dashboard opens on Diesel');
    expect(find.byKey(const Key('dfuel-CNG')), findsOneWidget);
    await t.tap(find.byKey(const Key('dfuel-CNG')));
    await net(t);
    expect(dashArgs().last, {'from': '2026-10-14', 'to': '2026-10-14', 'fuel': 'CNG'});
    expect((srv.dashAsked.lastWhere((x) => x['fn'] == 'getStockLedger')['args'] as List).first['fuel'], 'CNG');
    expect(find.text('CNG summary – all locations'), findsOneWidget);
    expect(find.text('19,895 kg'), findsOneWidget, reason: 'CNG: in kg');
    expect(find.text('19,895 Ltr'), findsNothing);
    expect(s.stockByLoc.keys.toList(), ['DIESEL CARD', 'PETROL CARD', 'PETROL CAN', 'CNG CARD'], reason: 'the site\'s stock stays every place');
  });

  testWidgets('(3.45.0 – Mechanical update-164) a site on fuel cards (HO): Home – the cards\' balances, no stock; no Inward / Transfer; a fill paid by its car\'s card or Cash with its ₹ (no Register photo); Fuel Cards – a payment, the statement; Reports – the fuel cost; the Dashboard – the cards and the cars', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Diesel Inward': 'Edit', 'Diesel Transfer': 'Edit', 'Fuel Cards': 'Edit', 'Dashboard': 'View'})
      ..card = true;
    final s = await ready(t, srv);
    expect([s.cardSite, s.locations, [for (final c in s.cards) c.name], s.siteFuels], [true, <String>[], ['HDFC FUEL', 'SBI CREDIT', 'OLD CARD'], ['Diesel', 'Petrol', 'CNG']]);
    expect(s.payFor(s.machine('MH-12-HO-1163')), ['HDFC FUEL', 'SBI CREDIT', 'Cash'], reason: 'the card of every car, its own card, Cash – never an Inactive card');
    expect(s.payFor(s.machine('MH-12-HO-2163')), ['HDFC FUEL', 'Cash']);
    expect(s.fuelProblem(s.machine('MH-12-HO-1163'), 'HDFC FUEL'), '', reason: 'a card is not a place of a fuel');
    expect(s.fuelProblem(s.machine('MH-12-HO-3163'), 'HDFC FUEL'), 'MH-12-HO-3163 runs on Electric – no fuel is issued to it (Asset Master → Fuel).');
    expect([for (final r in reportsOf(s)) r.$3].where((k) => const {'rdaily', 'rp-stock', 'rp-purchase'}.contains(k)), isEmpty, reason: 'no stock reports (as the web\'s menu)');
    expect([for (final p in startPagesFor(s)) p.$1].where((k) => const {'inward', 'transfer', 'rdaily'}.contains(k)), isEmpty);
    expect([for (final p in startPagesFor(s)) p.$1], contains('cards'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    // Home: the Active cards' balances – no stock
    expect(find.byKey(const Key('home-stock')), findsNothing);
    expect((t.widget(find.byKey(const Key('home-cards-total'))) as dynamic).data, '₹ 21,300', reason: '21,800 + (−500)');
    expect(find.text('SBI CREDIT ••9876  ₹ −500'), findsOneWidget);
    expect(find.byKey(const Key('home-card-OLD CARD')), findsNothing, reason: 'an Inactive card');
    // Entries: Diesel Issue and Fuel Cards – no Inward, no Transfer (even with Edit on them)
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    expect(find.byKey(const Key('entries-Diesel Issue')), findsOneWidget);
    expect(find.byKey(const Key('entries-Diesel Inward')), findsNothing);
    expect(find.byKey(const Key('entries-Transfer')), findsNothing);
    expect(find.byKey(const Key('entries-Fuel Cards')), findsOneWidget);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.byKey(const Key('en-more')));
    await settle(t, 600);
    expect([find.byKey(const Key('en-many')), find.byKey(const Key('en-import')), find.byKey(const Key('en-template'))].every((f) => f.evaluate().isEmpty), true, reason: 'one fill at a time (its card and ₹)');
    await t.tapAt(const Offset(20, 400));
    await settle(t, 600);
    await t.tap(find.text('New Entry').last);
    await net(t);
    // (3.129.0, Mechanical update-259) a new fill at HO: the four steps – the vehicle first, then its cards (its own card offered then)
    hoCamera();
    expect(find.byKey(const Key('ho-steps')), findsOneWidget);
    await t.tap(find.byKey(const Key('d-machine')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await t.enterText(find.byKey(const Key('ho-km')), '45900');
    await settle(t, 300);
    await tapK(t, 'ho-next');
    await net(t);
    expect(find.byKey(const Key('ho-card-HDFC FUEL')), findsOneWidget, reason: 'the card of every car');
    expect(find.byKey(const Key('ho-card-SBI CREDIT')), findsOneWidget, reason: 'its own card');
    expect(find.byKey(const Key('ho-card-OLD CARD')), findsNothing, reason: 'never an Inactive card');
    await tapK(t, 'ho-card-SBI CREDIT');
    await net(t);
    expect(find.byKey(const Key('photo-reg')), findsNothing, reason: 'no Register at a site on fuel cards');
    for (final k in ['pump', 'bill', 'slip']) {
      await tapK(t, 'ho-photo-$k');
      await net(t);
    }
    await t.enterText(find.byKey(const Key('d-qty')), '15');
    await settle(t, 300);
    await t.enterText(find.byKey(const Key('d-amount')), '1500');
    await settle(t, 400);
    expect(find.textContaining('Card SBI CREDIT – balance ₹ −500 → after this fill ₹ −2,000 – not enough (the fill is still saved)'), findsOneWidget);
    await tapK(t, 'ho-next');
    await net(t);
    await tapK(t, 'ho-save');
    await net(t);
    expect([srv.saved.last['no'], srv.saved.last['source'], srv.saved.last['qty'], srv.saved.last['amount'], srv.saved.last['rate'], srv.saved.last['kmReading']], ['MH-12-HO-1163', 'SBI CREDIT', 15, 1500, '', 45900]);
    expect(s.card('SBI CREDIT')!.balance, -2000, reason: 'the balances of the save\'s answer');
    expect(find.textContaining('DI-000531  ·  MH-12-HO-1163  ·  15 L  ·  ₹ 1,500 · SBI CREDIT'), findsOneWidget);
    await t.tap(find.text('Done'));
    await net(t);
    await t.tap(find.byTooltip('All entries'));
    await net(t);
    // Fuel Cards: the balances; a payment onto a card; the statement
    await t.tap(find.byKey(const Key('entries-Fuel Cards')));
    await net(t);
    expect((t.widget(find.byKey(const Key('fc-bal-SBI CREDIT'))) as dynamic).data, '₹ −2,000');
    expect(find.byKey(const Key('fc-p-CP-000001')), findsOneWidget);
    await t.tap(find.byKey(const Key('fc-pay')));
    await net(t);
    await t.enterText(find.byKey(const Key('pf-amount')), '2000');
    await t.enterText(find.byKey(const Key('pf-ref')), 'UTR 99');
    await settle(t, 300);
    await tapK(t, 'pf-save');
    await net(t);
    expect(srv.cardCalls.lastWhere((x) => x['fn'] == 'saveCardPayment')['x'], {'date': '2026-10-14', 'card': 'HDFC FUEL', 'amount': 2000, 'ref': 'UTR 99', 'remark': '', 'photos': <String>[]});
    expect((t.widget(find.byKey(const Key('fc-bal-HDFC FUEL'))) as dynamic).data, '₹ 23,800');
    await t.tap(find.byKey(const Key('fc-c-HDFC FUEL')));
    await settle(t, 800);
    await t.tap(find.byKey(const Key('fc-st')));
    await net(t);
    expect(srv.cardCalls.lastWhere((x) => x['fn'] == 'cardStatement')['x'], {'card': 'HDFC FUEL', 'from': '', 'to': ''});
    expect(find.text('Payment – UTR 1234 – recharge'), findsOneWidget);
    expect(find.text('Fill MH-12-HO-1163 · 30 L · Gupta'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // Reports: the cost of a site on fuel cards = the ₹ of its fills (card + cash); the Dashboard: the cards and the cars
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    expect(find.text('Fuel Cost (card + cash)'), findsOneWidget);
    expect(find.text('₹4,300'), findsOneWidget);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    expect(find.text('Stock Register'), findsNothing);
    await t.tap(find.text('Dashboard'));
    await net(t);
    expect(srv.cardCalls.where((x) => x['fn'] == 'getCardDash').last['x'], {'from': '2026-10-01', 'to': '2026-10-14'}, reason: 'this month to start with');
    expect(find.text('Fuel cards & cars'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('cd-car-MH-12-HO-1163')), 200, scrollable: find.descendant(of: find.byKey(const Key('dash-cards')), matching: find.byType(Scrollable)).first);
    expect(find.byKey(const Key('cd-car-MH-12-HO-1163')), findsOneWidget);
    expect(find.textContaining('Fuel Petrol 30 L · CNG 12 kg · ₹ 4,300 (by card ₹ 3,200, cash ₹ 1,100)'), findsOneWidget, reason: 'each fuel on its own');
  });

  testWidgets('(3.86.0 – Mechanical update-212) HO\'s cars: a gallery with their photos (a link that ended is renewed by itself, the picture kept by its mark), the search, Gallery / List; a car\'s details – its fills, Log Book, maintenance; the Admin: a photo from the camera or the gallery – made smaller here, shown first, saved; refused – said, nothing changed; Remove asks first', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View'})
      ..card = true
      ..superAdmin = true;
    final asked = <String>[], picks = <bool>[];
    final c0 = carCompute, p0 = CarPhotoPick.pick;
    CarPhotos.fetch = (u) async {
      asked.add('$u');
      final ended = u.query.contains('token=a');      // the first link of the Hycross has ended
      return http.Response.bytes(ended ? Uint8List(0) : carPng(), ended ? 400 : 200);
    };
    carCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);
    final shot = Uint8List.fromList(img.encodeJpg(img.fill(img.Image(width: 2400, height: 1800), color: img.ColorRgb8(200, 40, 40))));
    CarPhotoPick.pick = (camera) async {
      picks.add(camera);
      return shot;
    };
    try {
      final s = await ready(t, srv);
      expect(s.admin, true);
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await t.tap(find.byKey(const Key('tab-reports')));
      await net(t);
      await t.tap(find.byKey(const Key('rt-diesel')));
      await net(t);
      await t.tap(find.text('Dashboard'));
      await net(t);
      final sc = find.descendant(of: find.byKey(const Key('dash-cards')), matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(find.byKey(const Key('cd-car-MH-12-HO-1163')), 200, scrollable: sc);
      await net(t);
      // the gallery: the photo of the Hycross – its first link had ended: new links asked once, the picture shown; the Ertiga: "Add photo"
      expect(asked.first, 'https://store.test/car/t1?token=a');
      expect(srv.carCalls.where((x) => x['fn'] == 'getCarPhotoLinks').length, 1, reason: 'new links asked by itself – no reload');
      expect(asked.last, startsWith('https://store.test/car/t-v1hycross?token='));
      expect(find.byKey(const Key('car-pic-MH-12-HO-1163')), findsOneWidget);
      expect(find.byKey(const Key('cg-add-MH-12-HO-2163')), findsOneWidget);
      expect(find.byKey(const Key('cg-add-MH-12-HO-1163')), findsNothing);
      // the search: a part of the number, the model
      await t.enterText(find.byKey(const Key('cg-q')), 'ertiga');
      await settle(t, 400);
      expect([find.byKey(const Key('cd-car-MH-12-HO-1163')).evaluate().length, find.byKey(const Key('cd-car-MH-12-HO-2163')).evaluate().length], [0, 1]);
      await t.enterText(find.byKey(const Key('cg-q')), 'ho-11');
      await settle(t, 400);
      expect([find.byKey(const Key('cd-car-MH-12-HO-1163')).evaluate().length, find.byKey(const Key('cd-car-MH-12-HO-2163')).evaluate().length], [1, 0]);
      await t.enterText(find.byKey(const Key('cg-q')), 'zzz');
      await settle(t, 400);
      expect(find.text('No car matches "zzz".'), findsOneWidget);
      await t.enterText(find.byKey(const Key('cg-q')), '');
      await settle(t, 400);
      // the list as before, the search kept; back to the gallery
      await tapK(t, 'cg-view-list');
      await settle(t, 400);
      expect(find.textContaining('· HDFC FUEL · 45,210 km'), findsOneWidget, reason: 'the list as before');
      await tapK(t, 'cg-view-gal');
      await settle(t, 400);
      // a car's details
      await tapK(t, 'cd-car-MH-12-HO-1163');
      await net(t);
      expect(srv.carCalls.lastWhere((x) => x['fn'] == 'getCarDetail')['x'], {'no': 'MH-12-HO-1163', 'from': '2026-10-01', 'to': '2026-10-14'});
      expect(find.byKey(const Key('car-pic-MH-12-HO-1163-f')), findsOneWidget, reason: 'its whole photo');
      await tapK(t, 'cdt-fuel');      // (3.87.0) the car opens on its Overview
      await net(t);
      // (3.176.0) the car's history as the web: ALL its entries asked, under the month's heading with its total
      expect(srv.carCalls.where((x) => x['fn'] == 'getCarDetail').map((x) => x['x']), contains(equals({'no': 'MH-12-HO-1163', 'all': true})));
      expect(find.byKey(const Key('ch-m-2026-10')), findsOneWidget, reason: 'October 2026 – its heading');
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.textContaining('30 L · ₹ 3,200'), findsNWidgets(2), reason: 'the month\'s total and the fill');
      expect(find.byKey(const Key('cf-0')), findsOneWidget);
      // (3.131.0, Mechanical update-264) the fill's time sent, who entered it and its photos; a tap – all of them large
      expect(find.text('13-10-2026 · 10:42 AM · Petrol · KM 45,210'), findsOneWidget);
      expect(find.text('Entry: Ramesh Clerk · DI-000412'), findsOneWidget);
      expect([find.byKey(const Key('cf-0-ph0')).evaluate().length, find.byKey(const Key('cf-0-ph1')).evaluate().length, find.text('Pump bill').evaluate().length], [1, 1, 1]);
      await tapK(t, 'cf-0-ph1');
      await settle(t, 400);
      expect(find.byKey(const Key('dp-list')), findsOneWidget, reason: 'the Diesel Issue list\'s own photos screen');
      expect(find.textContaining('Photos – DI-000412 · 13-10-2026 · 10:42 AM · 30 L'), findsOneWidget);
      expect(find.byKey(const Key('dp-1')), findsOneWidget);
      Navigator.of(t.element(find.byKey(const Key('dp-list')))).pop();
      await settle(t, 400);
      await tapK(t, 'cdt-log');
      await settle(t, 400);
      expect(find.textContaining('44,520 → 45,210 · 690 km'), findsOneWidget);
      expect(find.textContaining('Gupta'), findsOneWidget);
      await tapK(t, 'cdt-maint');
      await settle(t, 400);
      expect(find.textContaining('Toyota Service · TS-101'), findsOneWidget);
      // (3.176.0) Day | Month – by month: one line a month and the total; "Show": This month asks those dates
      await t.ensureVisible(find.text('Month'));
      await t.tap(find.text('Month'));
      await settle(t, 400);
      expect(find.byKey(const Key('ch-mm-2026-10')), findsOneWidget);
      expect(find.byKey(const Key('ch-total')), findsOneWidget);
      expect(find.textContaining('Toyota Service · TS-101'), findsNothing, reason: 'the month\'s line – its bills open on a tap');
      await tapK(t, 'ch-mm-2026-10');
      await settle(t, 400);
      expect(find.textContaining('Toyota Service · TS-101'), findsOneWidget);
      await t.ensureVisible(find.text('Day'));
      await t.tap(find.text('Day'));
      await settle(t, 400);
      await tapK(t, 'ch-show-month');
      await net(t);
      expect(srv.carCalls.lastWhere((x) => x['fn'] == 'getCarDetail')['x'], {'no': 'MH-12-HO-1163', 'from': '2026-10-01', 'to': '2026-10-14'});
      expect(find.textContaining('Toyota Service · TS-101'), findsOneWidget);
      // the Admin: Change photo – the camera; made smaller here (2400 × 1800 → 1600 × 1200), shown first, saved
      final fetched = asked.length;
      await tapK(t, 'car-photo');
      await settle(t, 600);
      await t.tap(find.byKey(const Key('cp-camera')));
      await net(t);
      expect(picks, [true]);
      expect(find.byKey(const Key('cp-preview')), findsOneWidget);
      expect(find.textContaining('New photo – 1600 × 1200'), findsOneWidget);
      expect(find.text('Nothing is saved until you press Save photo.'), findsOneWidget);
      expect(srv.carCalls.where((x) => x['fn'] == 'carPhotoSet'), isEmpty, reason: 'nothing saved before Save photo');
      await t.tap(find.byKey(const Key('cp-save')));
      await net(t);
      final set1 = srv.carCalls.lastWhere((x) => x['fn'] == 'carPhotoSet')['x'] as Map;
      expect([set1['no'], set1['was'], '${set1['full']}'.substring(0, 27), '${set1['thumb']}'.substring(0, 27)], ['MH-12-HO-1163', 'v1hycross', 'data:image/jpeg;base64,/9j/', 'data:image/jpeg;base64,/9j/'], reason: 'two real JPGs');
      expect((set1['thumbLen'] as int) < (set1['fullLen'] as int), true);
      expect(find.byKey(const Key('cp-preview')), findsNothing);
      expect(CarPhotos.i.of('MH-12-HO-1163')!.v, startsWith('v'), reason: 'the new photo');
      expect(CarPhotos.i.of('MH-12-HO-1163')!.v, isNot('v1hycross'));
      expect(asked.length, fetched, reason: 'its pictures are on the phone already – nothing downloaded again');
      // refused by the server: said; nothing changed
      srv.carRefuse = 'Only Admin can open this.';
      final v1 = CarPhotos.i.of('MH-12-HO-1163')!.v;
      await tapK(t, 'car-photo');
      await settle(t, 600);
      await t.tap(find.byKey(const Key('cp-gallery')));
      await net(t);
      expect(picks, [true, false]);
      await t.tap(find.byKey(const Key('cp-save')));
      await net(t);
      expect(find.byKey(const Key('cp-preview')), findsOneWidget, reason: 'stays open – nothing saved');
      expect(CarPhotos.i.of('MH-12-HO-1163')!.v, v1);
      await t.tap(find.text('Cancel'));
      await settle(t, 600);
      srv.carRefuse = '';
      // Remove: asks first
      await tapK(t, 'car-remove');
      await settle(t, 600);
      expect(find.text('Remove the photo of MH-12-HO-1163?'), findsOneWidget);
      await t.tap(find.text('Remove photo'));
      await net(t);
      expect(srv.carCalls.lastWhere((x) => x['fn'] == 'carPhotoRemove')['x'], {'no': 'MH-12-HO-1163', 'was': v1});
      expect(CarPhotos.i.of('MH-12-HO-1163'), isNull);
      expect(find.text('No photo yet'), findsOneWidget);
      expect(find.byKey(const Key('car-remove')), findsNothing);
      await t.pageBack();
      await net(t);
      expect(find.byKey(const Key('cg-add-MH-12-HO-1163')), findsOneWidget, reason: 'the Dashboard at once');
      // "Add photo" on a card: the gallery
      await tapK(t, 'cg-add-MH-12-HO-2163');
      await settle(t, 600);
      await t.tap(find.byKey(const Key('cp-gallery')));
      await net(t);
      await t.tap(find.byKey(const Key('cp-save')));
      await net(t);
      final set2 = srv.carCalls.lastWhere((x) => x['fn'] == 'carPhotoSet')['x'] as Map;
      expect([set2['no'], set2['was']], ['MH-12-HO-2163', '']);
      expect(find.byKey(const Key('cg-add-MH-12-HO-2163')), findsNothing);
    } finally {
      carCompute = c0;
      CarPhotoPick.pick = p0;
    }
  });

  testWidgets('(3.86.0 – Mechanical update-212) HO\'s cars, a person without the right: the photos, no Add / Change / Remove; the Log Book "no access" (the server gives none)', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'View', 'Dashboard': 'View', 'Log Book': 'None'})
      ..card = true;
    final s = await ready(t, srv);
    expect(s.admin, false);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    await t.tap(find.text('Dashboard'));
    await net(t);
    final sc = find.descendant(of: find.byKey(const Key('dash-cards')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('cd-car-MH-12-HO-2163')), 200, scrollable: sc);
    await net(t);
    expect(find.byKey(const Key('car-pic-MH-12-HO-1163')), findsOneWidget);
    expect(find.byKey(const Key('cg-add-MH-12-HO-2163')), findsNothing);
    await tapK(t, 'cd-car-MH-12-HO-1163');
    await net(t);
    expect([find.byKey(const Key('car-photo')).evaluate().length, find.byKey(const Key('car-remove')).evaluate().length], [0, 0]);
    await tapK(t, 'cdt-log');
    await net(t);
    expect(find.text('You have no access to the Log Book – ask the Admin.'), findsOneWidget);
  });

  testWidgets('(3.86.0) HO\'s cars – pictures: the gallery, a car\'s details', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View'})
      ..card = true
      ..superAdmin = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    await t.tap(find.text('Dashboard'));
    await net(t);
    final sc = find.descendant(of: find.byKey(const Key('dash-cards')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('cg-q')), 300, scrollable: sc);
    await t.drag(sc, const Offset(0, -260));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9c_ho_gallery.png'));
    await tapK(t, 'cd-car-MH-12-HO-1163');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9d_ho_car.png'));
  }, tags: ['golden']);

  // (3.87.0, asked 08-11-2026: "RCL ERP – Premium Mobile App Redesign" Parts 1–3 with his picture; his answer: the new Home "fakt HO")
  Finder homeList() => find.ancestor(of: find.byKey(const Key('home-menu')), matching: find.byType(Scrollable)).first;

  testWidgets('(3.87.0 – Premium Mobile App Redesign, HO only) HO\'s Home: no site picture, no tiles, no Modules grid, no Today\'s Activity – My Fleet: each car its photo alone with its number under it, make, model, kind, fuel, KM now, Active; All / each kind; a list or a grid of two', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View', 'Diesel Issue': 'Edit', 'Log Book': 'Edit'})
      ..card = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    // a clean header – no site picture; the cards' balances; no tiles, no Modules, no Today's Activity
    expect(find.byKey(const Key('home-ho-head')), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/brand/site_home.jpg'), findsNothing);
    expect([find.byKey(const Key('home-menu')), find.byKey(const Key('home-search')), find.byKey(const Key('home-bell')), find.byKey(const Key('home-ask'))].every((f) => f.evaluate().length == 1), true, reason: 'menu, search, bell, Lion');
    expect(find.byKey(const Key('home-cards')), findsOneWidget);
    expect(find.byKey(const Key('home-all')), findsNothing, reason: 'no Modules grid – the modules stay in ≡');
    expect(find.text('Running'), findsNothing, reason: 'no tiles');
    expect(find.text("Today's Activity"), findsNothing);
    expect(srv.cardCalls.where((x) => x['fn'] == 'getCardDash').map((x) => x['x']).toList(), [{'from': '2026-10-01', 'to': '2026-10-14'}], reason: 'the cars of this month – once');
    await t.scrollUntilVisible(find.byKey(const Key('hf-car-MH-12-HO-1163')), 200, scrollable: homeList());
    await net(t);
    // the car: its photo (the same as the web's) – the number UNDER it, nothing on it; make, model, kind, fuel, KM now, Active
    expect(find.byKey(const Key('car-pic-MH-12-HO-1163')), findsOneWidget);
    final pic = t.getRect(find.byKey(const Key('car-pic-MH-12-HO-1163'))), no = t.getRect(find.byKey(const Key('hf-no-MH-12-HO-1163')));
    expect(no.top >= pic.bottom, true, reason: 'the number under the photo');
    final row = find.byKey(const Key('hf-car-MH-12-HO-1163'));
    for (final w in ['Toyota', 'Hycross', 'Car', 'Petrol', '45,210 km', 'Active']) {
      expect(find.descendant(of: row, matching: find.text(w)), findsOneWidget, reason: w);
    }
    expect(find.descendant(of: find.byKey(const Key('hf-car-MH-12-HO-2163')), matching: find.text('Maruti Suzuki')), findsOneWidget, reason: 'the make the server gave');
    expect(find.text('Car (3)'), findsOneWidget);
    expect(find.byKey(const Key('hf-car-Sany 210 (No.1)')), findsOneWidget);
    // one kind
    await tapK(t, 'hf-kind-Car');
    await settle(t, 400);
    expect([find.byKey(const Key('hf-car-Sany 210 (No.1)')).evaluate().length, find.byKey(const Key('hf-car-MH-12-HO-3163')).evaluate().length], [0, 1]);
    await tapK(t, 'hf-kind-all');
    await settle(t, 400);
    expect(find.byKey(const Key('hf-car-Sany 210 (No.1)')), findsOneWidget);
    // a grid of two
    await tapK(t, 'hf-view-grid');
    await settle(t, 400);
    expect(t.getRect(find.byKey(const Key('hf-car-MH-12-HO-1163'))).top, t.getRect(find.byKey(const Key('hf-car-MH-12-HO-2163'))).top, reason: 'two in a row');
    final gp = t.getRect(find.byKey(const Key('car-pic-MH-12-HO-1163'))), gn = t.getRect(find.byKey(const Key('hf-no-MH-12-HO-1163')));
    expect(gn.top >= gp.bottom, true, reason: 'the number under the photo');
    await tapK(t, 'hf-view-list');
    await settle(t, 400);
  });

  testWidgets('(3.87.0) HO\'s Vehicle Details: the photo alone, the number under it; Fuel, KM now, kind, site; this month – fuel, running KM, average, ₹; the quick actions open their forms with THIS car chosen (only those he may make); Vehicle History – every kind, the newest first, by kind and by months', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View', 'Diesel Issue': 'Edit', 'Log Book': 'Edit', 'Maintenance': 'Edit'})
      ..card = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('hf-car-MH-12-HO-1163')), 200, scrollable: homeList());
    await net(t);
    await tapK(t, 'hf-car-MH-12-HO-1163');
    await net(t);
    expect(srv.carCalls.lastWhere((x) => x['fn'] == 'getCarDetail')['x'], {'no': 'MH-12-HO-1163', 'from': '2026-10-01', 'to': '2026-10-14'});
    expect(find.text('Vehicle Details'), findsOneWidget);
    final pic = t.getRect(find.byKey(const Key('car-pic-MH-12-HO-1163-f'))), no = t.getRect(find.byKey(const Key('car-no')));
    expect(no.top > pic.bottom, true, reason: 'nothing written on the photo');
    expect(find.descendant(of: find.byKey(const Key('car-status')), matching: find.text('Active')), findsOneWidget);
    for (final (i, w) in ['Petrol', '45,210 km', 'Car', s.siteName].indexed) {
      expect(find.descendant(of: find.byKey(Key('car-tile-$i')), matching: find.textContaining(w.split(' ').first)), findsWidgets, reason: w);
    }
    expect(find.byKey(const Key('car-photo')), findsNothing, reason: 'not the Admin');
    // this month
    final sum = find.byKey(const Key('car-sum'));
    for (final w in ['This month', '30 L', '690 km', '23 km/L', '₹ 3,200']) {
      expect(find.descendant(of: sum, matching: find.text(w)), findsOneWidget, reason: w);
    }
    // the quick actions: Diesel Issue – the form with this car already chosen
    expect(['qa-issue', 'qa-log', 'qa-maint', 'qa-hist'].every((k) => find.byKey(Key(k)).evaluate().length == 1), true);
    await tapK(t, 'qa-issue');
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('d-machine')), matching: find.textContaining('MH-12-HO-1163')), findsWidgets, reason: 'the car is in the box already');
    Navigator.of(t.element(find.byKey(const Key('d-machine')))).pop();
    await net(t);
    // Log Book entry – this car
    await tapK(t, 'qa-log');
    await net(t);
    final lf = find.byWidgetPredicate((w) => w.runtimeType.toString() == 'LogForm');
    expect(lf, findsOneWidget);
    expect(find.descendant(of: lf, matching: find.textContaining('MH-12-HO-1163')), findsWidgets);
    Navigator.of(t.element(lf)).pop();
    await net(t);
    // Maintenance – a bill of this car (the words of earlier bills suggested)
    final mc = srv.maintCalls.length;
    await tapK(t, 'qa-maint');
    await net(t);
    expect(srv.maintCalls.skip(mc).first, {'fn': 'getMaint', 'x': {'from': '2026-10-01', 'to': '2026-10-14', 'no': ''}});
    expect(find.descendant(of: find.byKey(const Key('mf-car')), matching: find.textContaining('MH-12-HO-1163')), findsOneWidget);
    Navigator.of(t.element(find.byKey(const Key('mf-car')))).pop();
    await net(t);
    // the recent activity: every kind, the newest first
    await t.scrollUntilVisible(find.byKey(const Key('car-recent')), 200, scrollable: find.descendant(of: find.byKey(const Key('car-detail')), matching: find.byType(Scrollable)).first);
    expect(find.descendant(of: find.byKey(const Key('car-recent')), matching: find.byKey(const Key('ha-f0'))), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('car-recent')), matching: find.byKey(const Key('ha-m0'))), findsOneWidget);
    // Vehicle History: 3 months to start with, every kind; one kind; this month
    await tapK(t, 'qa-hist');
    await net(t);
    expect(srv.carCalls.lastWhere((x) => x['fn'] == 'getCarDetail')['x'], {'no': 'MH-12-HO-1163', 'from': '2026-08-01', 'to': '2026-10-14'});
    final ys = [for (final k in ['ha-f0', 'ha-l0', 'ha-m0']) t.getRect(find.byKey(Key(k))).top];
    expect(ys[0] < ys[2] && ys[1] < ys[2], true, reason: '13-10 (the fill, the Log Book day) before 05-10 (the bill)');
    await tapK(t, 'vh-k-fuel');
    await settle(t, 400);
    expect([find.byKey(const Key('ha-f0')).evaluate().length, find.byKey(const Key('ha-l0')).evaluate().length, find.byKey(const Key('ha-m0')).evaluate().length], [1, 0, 0]);
    await tapK(t, 'vh-p-1');
    await net(t);
    expect(srv.carCalls.lastWhere((x) => x['fn'] == 'getCarDetail')['x'], {'no': 'MH-12-HO-1163', 'from': '2026-10-01', 'to': '2026-10-14'});
  });

  testWidgets('(3.87.0) HO, a person without the Dashboard: My Fleet – his site\'s cars (no figures read); a car: its key information and only the quick actions he may make', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'View', 'Dashboard': 'None', 'Diesel Issue': 'Edit', 'Log Book': 'View', 'Maintenance': 'None'})
      ..card = true;
    final s = await ready(t, srv);
    expect(s.canSee('Dashboard'), false);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('hf-car-MH-12-HO-1163')), 200, scrollable: homeList());
    await net(t);
    expect(srv.cardCalls.where((x) => x['fn'] == 'getCardDash'), isEmpty, reason: 'the server gives the figures only with the Dashboard');
    expect(find.descendant(of: find.byKey(const Key('hf-car-MH-12-HO-1163')), matching: find.text('Hycross')), findsOneWidget);
    await tapK(t, 'hf-car-MH-12-HO-1163');
    await net(t);
    expect(srv.carCalls.where((x) => x['fn'] == 'getCarDetail'), isEmpty);
    expect(find.byKey(const Key('car-info')), findsOneWidget);
    expect([for (final k in ['qa-issue', 'qa-log', 'qa-maint', 'qa-hist']) find.byKey(Key(k)).evaluate().length], [1, 0, 0, 0]);
    expect(find.byKey(const Key('cdt-fuel')), findsNothing);
  });

  testWidgets('(3.87.0) a site NOT on fuel cards: Home as before – its picture, the tiles, the Modules; no My Fleet', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('home-ho-head')), findsNothing);
    expect(find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/brand/site_home.jpg'), findsOneWidget);
    expect(find.byKey(const Key('home-stock')), findsOneWidget);
    expect(find.byKey(const Key('home-all')), findsOneWidget);
    expect(find.byKey(const Key('ho-fleet')), findsNothing);
  });

  // (3.88.0, Mechanical update-213, asked 08-11-2026) the vehicle alerts – as the server gives them
  Map<String, dynamic> vaSample({bool ho = false}) => {
        'today': '2026-10-14',
        'cars': {
          if (ho)
            'MH-12-HO-1163': [
              {'k': 'paper', 'doc': 'Insurance', 's': 'due', 'upto': '2026-10-24', 'days': 10},
              {'k': 'svc', 's': 'soon', 'last': '2026-10-05', 'lastReading': 45210, 'unit': 'KM', 'parts': [{'by': 'KM', 'every': 10000, 'run': 9200, 'left': 800, 's': 'soon'}], 'rule': {'km': 10000, 'hrs': '', 'months': ''}},
            ],
          'MH-25-AJ-2169': [{'k': 'avg', 's': 'more', 'actual': '3 km/L', 'std': '3.5 km/L', 'pct': 17, 'used': 120}],
          'Sany 210 (No.1)': [{'k': 'svc', 's': 'over', 'last': '2026-08-01', 'lastReading': 1200, 'unit': 'Hrs', 'parts': [{'by': 'Hrs', 'every': 250, 'run': 270, 'left': -20, 's': 'over'}], 'rule': {'km': '', 'hrs': 250, 'months': ''}}],
        },
        'cards': ho ? [{'name': 'HDFC FUEL', 'last4': '4321', 'balance': 21800, 'lowAt': 25000}] : <dynamic>[],
        'n': ho ? 5 : 2,
        'count': {'paper': ho ? 1 : 0, 'svc': ho ? 2 : 1, 'avg': 1, 'card': ho ? 1 : 0},
      };

  testWidgets('(3.88.0 – Mechanical update-213) a site with stock: the vehicle alerts in the bell and at the top of the Dashboard – each machinery with its alerts (red: overdue, amber: more diesel); none = no line, no bell row', (t) async {
    phone(t);
    final srv = FakeServer()..perms.addAll({'Dashboard': 'View', 'Reports': 'View'});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(srv.vaCalls, greaterThan(0), reason: 'read with Home');
    await tapK(t, 'home-bell');
    await settle(t, 800);
    expect(find.text('Vehicle alerts'), findsNothing, reason: 'none – no row');
    await t.tapAt(const Offset(20, 100));
    await settle(t, 600);
    srv.vehAlerts = vaSample();
    await t.runAsync(() => VehAlerts.i.load(s));      // (Home's next load reads them – as here)
    await settle(t, 600);
    await tapK(t, 'home-bell');
    await settle(t, 800);
    expect(find.text('Vehicle alerts'), findsOneWidget);
    expect(find.textContaining('2 to look at'), findsOneWidget);
    await t.tap(find.text('Vehicle alerts'));
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('va-car-Sany 210 (No.1)')), matching: find.text('Service overdue: 20 Hrs over')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('va-car-MH-25-AJ-2169')), matching: find.text('More diesel: 3 km/L (standard 3.5 km/L), +17%')), findsOneWidget);
    final red = t.widget<Container>(find.byKey(const Key('va-Sany 210 (No.1)-0'))), amber = t.widget<Container>(find.byKey(const Key('va-MH-25-AJ-2169-0')));
    expect([(red.decoration as BoxDecoration).color, (amber.decoration as BoxDecoration).color], [C.redSoft, C.amberSoft]);
    await t.pageBack();
    await net(t);
    // the Dashboard: the line at its top – a tap opens the alerts
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel')));
    await net(t);
    await t.tap(find.text('Dashboard'));
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('dash-va')), matching: find.text('1 service · 1 more diesel')), findsOneWidget);
    await tapK(t, 'dash-va');
    await net(t);
    expect(find.byKey(const Key('va-list')), findsOneWidget);
  });

  testWidgets('(3.88.0 – Mechanical update-213) HO: a card below its "Alert below ₹" marked on Home and in Fuel Cards (its amount sent with the card); each car\'s alerts under it in My Fleet and on its Vehicle Details', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View', 'Diesel Issue': 'Edit', 'Log Book': 'Edit', 'Maintenance': 'Edit'})
      ..card = true;
    srv.cards.firstWhere((c) => c['name'] == 'HDFC FUEL')['lowAt'] = 25000;
    srv.vehAlerts = vaSample(ho: true);
    final s = await ready(t, srv);
    expect([s.card('HDFC FUEL')!.lowAt, s.card('HDFC FUEL')!.low, s.card('SBI CREDIT')!.low], [25000, true, false]);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('home-card-HDFC FUEL')), matching: find.byIcon(Icons.warning_amber_outlined)), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('home-card-SBI CREDIT')), matching: find.byIcon(Icons.warning_amber_outlined)), findsNothing);
    await t.scrollUntilVisible(find.byKey(const Key('hf-car-MH-12-HO-1163')), 200, scrollable: homeList());
    await net(t);
    final va = find.byKey(const Key('hf-va-MH-12-HO-1163'));
    expect(find.descendant(of: va, matching: find.text('Insurance due 24-10-2026 (10 days)')), findsOneWidget);
    expect(find.descendant(of: va, matching: find.text('Service due: 800 KM left')), findsOneWidget);
    expect(find.byKey(const Key('hf-va-MH-12-HO-2163')), findsNothing, reason: 'no alert, no line');
    await tapK(t, 'hf-car-MH-12-HO-1163');
    await net(t);
    expect([find.byKey(const Key('car-va-0')).evaluate().length, find.byKey(const Key('car-va-1')).evaluate().length], [1, 1]);
    await t.pageBack();
    await net(t);
    // Fuel Cards: the mark, and its amount sent with the card
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Fuel Cards');
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('fc-low-HDFC FUEL')), matching: find.text('Low – below ₹ 25,000')), findsOneWidget);
    await t.tap(find.byKey(const Key('fc-c-HDFC FUEL')));
    await settle(t, 800);
    await t.tap(find.byKey(const Key('fc-edit')));
    await net(t);
    expect((t.widget(find.byKey(const Key('cf-low'))) as TextBox).controller.text, '25000');
    await t.enterText(find.descendant(of: find.byKey(const Key('cf-low')), matching: find.byType(TextField)), '20000');
    await settle(t, 300);
    await tapK(t, 'cf-save');
    await net(t);
    expect((srv.cardCalls.lastWhere((c) => c['fn'] == 'saveCard')['x'] as Map)['lowAt'], '20000');
    expect(find.byKey(const Key('fc-low-HDFC FUEL')), findsNothing, reason: '21,800 is not below 20,000 any more');
  });

  testWidgets('(3.88.0 – Mechanical update-213) Asset Master: "Service every" – the boxes of the meter it runs on and months, shown as kept, compared before the save, sent with it', (t) async {
    phone(t);
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Asset Master');
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    await tapK(t, 'md-edit');
    await net(t);
    expect([find.byKey(const Key('mf-svc-km')).evaluate().length, find.byKey(const Key('mf-svc-hrs')).evaluate().length, find.byKey(const Key('mf-svc-mon')).evaluate().length], [1, 0, 1], reason: 'it runs on KM');
    await t.enterText(box('mf-svc-km'), '10000');
    await t.enterText(box('mf-svc-mon'), '6');
    await tapK(t, 'mf-save');
    await settle(t, 600);
    expect(find.text('Service every KM'), findsWidgets);
    expect(find.text('Service every months'), findsWidgets);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    final m = srv.masterCalls.last['m'] as Map;
    expect([m['svcKm'], m['svcHrs'], m['svcMon']], ['10000', '', '6']);
    expect(s.machine('MH-25-AJ-2169')!.m['svc'], {'km': 10000, 'hrs': '', 'months': 6}, reason: 'kept as the server keeps it');
    await t.tap(find.text('MH-25-AJ-2169'));
    await settle(t, 800);
    await tapK(t, 'md-edit');
    await net(t);
    expect([(t.widget(find.byKey(const Key('mf-svc-km'))) as TextBox).controller.text, (t.widget(find.byKey(const Key('mf-svc-mon'))) as TextBox).controller.text], ['10000', '6']);
    await tapK(t, 'mf-save');
    await settle(t, 600);
    expect(find.text('Nothing changed.'), findsOneWidget, reason: 'the same values: nothing to save');
  });

  testWidgets('(3.88.0) the vehicle alerts – pictures', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View', 'Diesel Issue': 'Edit', 'Log Book': 'Edit', 'Maintenance': 'Edit'})
      ..card = true;
    srv.cards.firstWhere((c) => c['name'] == 'HDFC FUEL')['lowAt'] = 25000;
    srv.vehAlerts = vaSample(ho: true);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('hf-car-MH-12-HO-1163')), 200, scrollable: homeList());
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9k_ho_fleet_alerts.png'));
    await tapK(t, 'hf-car-MH-12-HO-1163');
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('car-va')), 200, scrollable: find.descendant(of: find.byKey(const Key('car-detail')), matching: find.byType(Scrollable)).first);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9l_ho_vehicle_alerts.png'));
  }, tags: ['golden']);

  testWidgets('(3.88.0) the vehicle alerts screen – picture', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View'})
      ..card = true;
    srv.vehAlerts = vaSample(ho: true);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapK(t, 'home-bell');
    await settle(t, 800);
    await t.tap(find.text('Vehicle alerts'));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9m_vehicle_alerts.png'));
  }, tags: ['golden']);

  testWidgets('(3.87.0) HO\'s new Home and Vehicle Details – pictures', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View', 'Diesel Issue': 'Edit', 'Log Book': 'Edit', 'Maintenance': 'Edit'})
      ..card = true
      ..superAdmin = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9e_ho_home.png'));
    await t.scrollUntilVisible(find.byKey(const Key('hf-car-MH-12-HO-2163')), 200, scrollable: homeList());
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9f_ho_fleet.png'));
    await tapK(t, 'hf-view-grid');
    await settle(t, 400);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9g_ho_fleet_grid.png'));
    await tapK(t, 'hf-view-list');
    await settle(t, 400);
    await tapK(t, 'hf-car-MH-12-HO-1163');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9h_ho_vehicle.png'));
    await t.scrollUntilVisible(find.byKey(const Key('car-recent')), 300, scrollable: find.descendant(of: find.byKey(const Key('car-detail')), matching: find.byType(Scrollable)).first);
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9i_ho_vehicle_more.png'));
    await tapK(t, 'qa-hist');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9j_ho_history.png'));
  }, tags: ['golden']);

  testWidgets('(3.47.0 – Mechanical update-166) a fuel card\'s details: bank / company, the name on it, its expiry (a mark when it ends within 30 days), the customer ID – shown on the tile and its sheet, sent with the card; the number stays its last 4 digits', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit'})
      ..card = true;
    final s = await ready(t, srv);
    final sbi = s.card('SBI CREDIT')!;
    expect([sbi.issuer, sbi.holder, sbi.expiry, sbi.expiryMY, sbi.custId, sbi.expDays], ['SBI Card', 'Rachana Construction Ltd', '2026-10', '10/2026', 'SBI-44120', 17]);
    expect(s.card('HDFC FUEL')!.expDays, isNull, reason: 'no expiry given: no mark');
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Fuel Cards');
    await net(t);
    expect((t.widget(find.byKey(const Key('fc-exp-SBI CREDIT'))) as dynamic).text, 'Expires 31-10-2026', reason: 'it ends this month – its last good day, amber');
    expect(find.byKey(const Key('fc-exp-HDFC FUEL')), findsNothing);
    expect(find.textContaining('Credit card · ···· 9876 · SBI Card'), findsOneWidget);
    await t.tap(find.byKey(const Key('fc-c-SBI CREDIT')));
    await settle(t, 800);
    expect(find.text('SBI Card'), findsOneWidget);
    expect(find.text('Rachana Construction Ltd'), findsOneWidget);
    expect(find.text('SBI-44120'), findsOneWidget);
    await t.tapAt(const Offset(20, 100));
    await settle(t, 800);
    // a card changed with its details
    await t.tap(find.byKey(const Key('fc-c-HDFC FUEL')));
    await settle(t, 800);
    await t.tap(find.byKey(const Key('fc-edit')));
    await net(t);
    await t.enterText(find.byKey(const Key('cf-issuer')), 'HDFC Bank');
    await t.enterText(find.byKey(const Key('cf-holder')), 'Sujit Mule');
    await t.enterText(find.byKey(const Key('cf-exp')), '08/2029');
    await t.enterText(find.byKey(const Key('cf-cust')), 'CUST 778899');
    await settle(t, 300);
    await tapK(t, 'cf-save');
    await net(t);
    final x = srv.cardCalls.lastWhere((c) => c['fn'] == 'saveCard')['x'] as Map;
    expect([x['was'], x['name'], x['last4'], x['issuer'], x['holder'], x['expiry'], x['custId']], ['HDFC FUEL', 'HDFC FUEL', '4321', 'HDFC Bank', 'Sujit Mule', '08/2029', 'CUST 778899'], reason: 'the server checks and keeps them (yyyy-MM)');
  });

  testWidgets('(3.46.0 – Mechanical update-165) Maintenance at a site on fuel cards (HO): the bills of the month; a bill with a PDF – "Read the bill (Lion)" fills the empty boxes (blue), a line typed over, the file sent with maintFile, then saveMaint; the same bill again asks first; its files; Delete; the car\'s Maintenance Log Book (no fuel choice)', (t) async {
    phone(t);
    final p0 = pickAttFiles, c0 = attCompute;
    attCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);
    addTearDown(() {
      pickAttFiles = p0;
      attCompute = c0;
    });
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj<</Type/Catalog>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n'));
    pickAttFiles = (how, room) async => [(name: 'bill.pdf', bytes: pdf)];
    // (3.50.0, Mechanical update-170) a site not on fuel cards: Maintenance too when given (3.46.0: only on fuel cards); Fuel Cards not
    final s0 = await ready(t, FakeServer()..perms.addAll({'Maintenance': 'Edit', 'Fuel Cards': 'Edit'}));
    expect([for (final p in startPagesFor(s0)) p.$1], allOf(contains('mnt'), isNot(contains('cards'))));
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Maintenance': 'Edit'})
      ..card = true
      ..aiOn = true;
    final s = await ready(t, srv);
    expect([for (final p in startPagesFor(s)) p.$1], containsAll(['cards', 'mnt']));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    expect(srv.maintCalls.first, {'fn': 'getMaint', 'x': {'from': '2026-10-01', 'to': '2026-10-14', 'no': ''}}, reason: 'this month to start with');
    expect(find.byKey(const Key('mt-r-MT-000002')), findsOneWidget);
    await seen(t, find.byKey(const Key('mt-r-MT-000001')));
    expect(find.byKey(const Key('mt-r-MT-000001')), findsOneWidget);
    expect(find.textContaining('· 2 · ₹ 8,660'), findsOneWidget);
    expect(find.byKey(const Key('mt-import')), findsOneWidget, reason: '(3.53.0, "user la pn disu de") everyone with Maintenance Edit imports the old log book');
    // a new bill: the car, a PDF, "Read the bill (Lion)"
    await t.tap(find.byKey(const Key('mt-add')));
    await net(t);
    expect((t.widget(find.byKey(const Key('mf-read'))) as OutlinedButton).onPressed, isNull, reason: 'no file yet');
    await t.tap(find.byKey(const Key('mf-car')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await settle(t, 600);
    await tapK(t, 'att-pdf');
    await net(t);
    expect(find.text('bill.pdf'), findsOneWidget);
    s.admin = true; // (3.62.1, update-188) the Admin: the bill's own date of an earlier day is read too – a user's stays today (the insurance bill's test)
    await tapK(t, 'mf-read');
    await net(t);
    s.admin = false;
    expect(srv.maintCalls.last, {'fn': 'readMaintBill', 'mime': 'application/pdf'});
    expect([(t.widget(find.byKey(const Key('mf-garage'))) as TextBox).controller.text, (t.widget(find.byKey(const Key('mf-billno'))) as TextBox).controller.text, (t.widget(find.byKey(const Key('mf-km'))) as TextBox).controller.text], ['Maruti Service', 'MS-77', '46100']);
    expect((t.widget(find.byKey(const Key('mf-service'))) as SwitchListTile).value, true);
    expect([for (var i = 0; i < 3; i++) (t.widget(find.byKey(Key('mf-w-$i'))) as TextBox).controller.text], ['Service charge', 'Coolant', 'GST 18%']);
    expect(find.byWidgetPredicate((w) => w is AiBox && w.on), findsNWidgets(8), reason: 'the date, garage, bill no., KM, Service and the 3 lines – blue');
    expect(find.textContaining('Read by Lion (blue) – check every value before saving.'), findsOneWidget);
    expect(find.textContaining('check the car'), findsNothing, reason: 'the bill\'s vehicle is this car');
    expect((t.widget(find.byKey(const Key('mf-total'))) as dynamic).data, '₹ 3,540');
    await t.enterText(find.byKey(const Key('mf-a-1')), '600');
    await settle(t, 400);
    expect((t.widget(find.byKey(const Key('mf-total'))) as dynamic).data, '₹ 3,640');
    expect(find.byWidgetPredicate((w) => w is AiBox && w.on), findsNWidgets(7), reason: 'the line typed over is no longer blue');
    await tapK(t, 'mf-save');
    await net(t);
    final fi = srv.maintCalls.indexWhere((x) => x['fn'] == 'maintFile'), sv = srv.maintCalls.indexWhere((x) => x['fn'] == 'saveMaint');
    expect(fi >= 0 && sv > fi, true, reason: 'the file is sent first (maintFile), then the bill');
    final x = Map<String, dynamic>.from(srv.maintCalls[sv]['x'] as Map);
    expect((x.remove('files') as List).length, 1);
    // (3.49.0, update-168) every line with its kind, Qty, Rate, Disc % (blank: none on the bill); no insurance part
    const paidLine = {'type': 'Paid', 'qty': '', 'uom': '', 'rate': '', 'disc': '', 'gst': '', 'gstAmt': ''};      // (3.50.0: its Uom; 3.51.0: its GST %; 3.59.0: gstAmt always sent)
    expect(x, {'date': '2026-10-13', 'no': 'MH-12-HO-1163', 'garage': 'Maruti Service', 'billNo': 'MS-77', 'km': 46100, 'service': true, 'remark': '',
      'lines': [{'work': 'Service charge', ...paidLine, 'amount': 2500}, {'work': 'Coolant', ...paidLine, 'amount': 600}, {'work': 'GST 18%', ...paidLine, 'amount': 540}], 'insurance': null});
    expect(find.byKey(const Key('mt-r-MT-000003')), findsOneWidget);
    // the same bill number of the same garage for the car again: asked first
    await t.tap(find.byKey(const Key('mt-add')));
    await net(t);
    await t.tap(find.byKey(const Key('mf-car')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('mf-garage')), 'Toyota Service');
    await t.enterText(find.byKey(const Key('mf-billno')), 'TS-101');
    await t.enterText(find.byKey(const Key('mf-w-0')), 'Wash');
    await t.enterText(find.byKey(const Key('mf-a-0')), '200');
    await settle(t, 300);
    await tapK(t, 'mf-save');
    await net(t);
    expect(find.text('Saved before?'), findsOneWidget);
    expect(find.textContaining('is already saved (MT-000001). Save it again?'), findsOneWidget);
    await t.tap(find.text('Save again'));
    await net(t);
    expect((srv.maintCalls.lastWhere((x) => x['fn'] == 'saveMaint')['x'] as Map)['force'], true);
    // a bill's files; Delete
    await reach(t, 'mt-r-MT-000001', 'mt-list');
    await tapK(t, 'mt-r-MT-000001');
    await settle(t, 800);
    expect(find.text('Oil filter'), findsOneWidget);
    await tapK(t, 'mt-files');
    await net(t);
    expect(srv.maintCalls.last, {'fn': 'getMaintFiles', 'id': 'MT-000001'});
    expect(find.textContaining('1 / 1 · bill.pdf'), findsOneWidget, reason: 'the bill\'s file in the viewer');
    await t.pageBack();
    await net(t);
    await reach(t, 'mt-r-MT-000002', 'mt-list');
    await tapK(t, 'mt-r-MT-000002');
    await settle(t, 800);
    await tapK(t, 'mt-del');
    await settle(t, 800);
    await t.tap(find.text('Delete').last);
    await net(t);
    expect(srv.maintCalls.any((x) => x['fn'] == 'deleteMaint' && x['id'] == 'MT-000002'), true);
    expect(find.byKey(const Key('mt-r-MT-000002')), findsNothing);
    // one car, then its Maintenance Log Book: the same report as the web – no fuel to choose (its car has its own)
    await tapK(t, 'mt-car');
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    expect(srv.maintCalls.lastWhere((x) => x['fn'] == 'getMaint')['x'], {'from': '2026-10-01', 'to': '2026-10-14', 'no': 'MH-12-HO-1163'});
    await reach(t, 'mt-log', 'mt-list');      // (3.53.0: the page is longer – the import, Fetch outward, Start to end)
    await tapK(t, 'mt-log');
    await net(t);
    expect(srv.maintCalls.lastWhere((x) => x['fn'] == 'maintLog')['x'], {'from': '2026-10-01', 'to': '2026-10-14', 'no': 'MH-12-HO-1163'}, reason: 'no fuel sent');
    expect(find.widgetWithText(DropdownButtonFormField<String>, 'Fuel'), findsNothing);
    expect(find.text('Maintenance Log Book – MH-12-HO-1163'), findsWidgets);
    // (3.50.0, update-170) his format: a row a line, the party (and bill no.) on the bill's first row; the fills apart (a site on fuel cards)
    expect(find.text('Toyota Service · Bill TS-101'), findsOneWidget);
    expect(find.text('Engine oil'), findsWidgets);
    expect(find.text('Amount With GST'), findsWidgets);
    expect(find.textContaining('Fuel – 2 fill(s) (by card ₹2,100'), findsOneWidget);
  });

  /// (3.53.0) the Admin at the page Maintenance, his old log book's file ready to be picked (RL-173 "Roller No.03" and MH-12-XW-0169
  /// Own, JCB-173 rented); Lion on – the names it finds: Ganesh Motors (GANESH MOTORS), FUEL WATER SEPRETOR
  Future<FakeServer> mliOpen(WidgetTester t) async {
    phone(t);
    final srv = FakeServer()
      ..superAdmin = true
      ..aiOn = true
      ..perms.addAll({'Maintenance': 'Edit'})
      ..mliNames = {
        'fixes': [
          ['party', 'Ganesh Motors', 'GANESH MOTORS'],
          ['work', 'FUEL WATER SEPRETOR', 'FUEL WATER SEPARATOR'],
          ['work', 'NOT IN THE FILE', 'X'],
        ]
      };
    srv.master.addAll([
      {'id': 'RL-173', 'no': '', 'name': 'Roller No.03', 'type': 'Roller', 'owner': 'RCL', 'ownership': 'Own', 'status': 'Active', 'activeFrom': '2025-09-01', 'modes': ['Hrs'], 'worksOn': ['Hrs'], 'unit': 'Hrs'},
      {'id': 'MH-12-XW-0169', 'no': 'MH-12-XW-0169', 'name': 'Hycross', 'type': 'Car', 'owner': 'RCL', 'ownership': 'Own', 'status': 'Active', 'modes': ['KM'], 'worksOn': ['KM'], 'unit': 'KM'},
      {'id': 'JCB-173', 'no': '', 'name': 'JCB 3DX', 'type': 'Backhoe', 'owner': 'Patil', 'ownership': 'Rental', 'status': 'Active', 'modes': ['Hrs'], 'worksOn': ['Hrs'], 'unit': 'Hrs'},
    ]);
    pickThis('All Machinery Maintenance Logbook.xlsx', File('test/fixtures/sheets/maint_logbook.xlsx').readAsBytesSync());
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    return srv;
  }

  /// (3.53.0) the import's screen: a key brought into view (the list builds only what is near the screen)
  Future<void> mliSee(WidgetTester t, String k) async {
    final f = find.byKey(Key(k)), list = find.descendant(of: find.byKey(const Key('mli-list')), matching: find.byType(Scrollable)).first;
    if (f.evaluate().isEmpty) {
      await t.drag(list, const Offset(0, 4000));
      await t.pump(const Duration(milliseconds: 300));
      if (f.evaluate().isEmpty) await t.scrollUntilVisible(f, 250, scrollable: list);
    }
    await seen(t, f);
    await t.pump(const Duration(milliseconds: 300));
  }

  /// (3.53.0) the import chosen on the Maintenance page: Excel, PDF, photo or the format
  Future<void> mliChoose(WidgetTester t, String how) async {
    await tapK(t, 'mt-import');
    await settle(t, 800);
    await t.tap(find.byKey(Key('mti-$how')));
    await net(t);
  }

  testWidgets('(3.53.0 – Mechanical update-173) the Admin imports the old maintenance log book (Excel) as it is: a card a sheet – its machinery found among the Own ones on the site (a rented one not); the names Lion finds written in more than one way, nothing ticked – a ticked one goes with the bills; the lines that do not add up; Check (nothing saved) – a sheet with a mistake is not imported; Import asks first; the same file again – the bill already there is left out and listed', (t) async {
    final srv = await mliOpen(t);
    Future<String> st(int i) async {
      await mliSee(t, 'mli-st-$i');
      return '${(t.widget(find.byKey(Key('mli-st-$i'))) as dynamic).data}';
    }

    bool on(String k) => (t.widget(find.byKey(Key(k))) as ButtonStyleButton).onPressed != null;
    expect(find.text('Import the old log book (Excel or PDF)'), findsOneWidget);
    await mliChoose(t, 'excel');
    expect(find.text('All Machinery Maintenance Logbook.xlsx – 3 sheet(s)'), findsOneWidget);
    expect([for (var i = 0; i < 3; i++) await () async { await mliSee(t, 'mli-no-$i'); return (t.widget(find.byKey(Key('mli-no-$i'))) as PickField).value; }()], ['RL-173', 'MH-12-XW-0169', ''], reason: 'ROLLER NO-03 = Roller No.03; MH12XW0169; the JCB is rented – not imported');
    await mliSee(t, 'mli-no-0');
    expect((t.widget(find.byKey(const Key('mli-no-0'))) as PickField).items, unorderedEquals(['Sany 210 (No.1)', 'RL-173', 'MH-12-XW-0169', 'OLD-9']), reason: '(update-175) every Own machinery – on the site now or not (OLD-9, Inactive); not the rented ones');
    expect((t.widget(find.byKey(const Key('mli-no-0'))) as PickField).labels['OLD-9'], 'OLD-9 (not on the site now)');
    expect(find.text('Name in the file: ROLLER NO-03'), findsOneWidget);
    // the names (Lion): every name of the file with its rows asked once; its list – only names of the file – nothing ticked
    final nq = srv.maintCalls.where((x) => x['fn'] == 'maintImportNames').toList();
    expect(nq.length, 1);
    expect((nq.first['x'] as Map)['party'], [['Store', 7], ['Ganesh Motors', 2], ['Navnit Motors', 3]]);
    expect((nq.first['x'] as Map)['uom'], [['Ltr', 4], ['Nos', 6], ['Kg', 2]]);
    await mliSee(t, 'mlf-0');
    expect(find.text('Names written in more than one way (Lion)'), findsOneWidget);
    expect(['${(t.widget(find.byKey(const Key('mlf-from-0'))) as dynamic).data}', '${(t.widget(find.byKey(const Key('mlf-from-1'))) as dynamic).data}'], ['Party Name: Ganesh Motors', 'Particulars: FUEL WATER SEPRETOR']);
    expect([(t.widget(find.byKey(const Key('mlf-0'))) as Checkbox).value, (t.widget(find.byKey(const Key('mlf-1'))) as Checkbox).value], [false, false], reason: 'he ticks what is to be changed');
    expect((t.widget(find.byKey(const Key('mlt-0'))) as TextField).controller!.text, 'GANESH MOTORS');
    expect(find.text('2 row(s)'), findsOneWidget);
    expect(find.byKey(const Key('mlf-2')), findsNothing, reason: '(the server keeps only names of the file)');
    expect(await st(0), '1 row(s) without a date – Line 12: the date "later"');
    expect([await st(1), await st(2)], ['Press Check', 'not imported']);
    // the lines that do not add up – shown, imported as they are
    await mliSee(t, 'mli-warn-1');
    expect(find.text('2 line(s) to look at – imported as they are'), findsOneWidget);
    await t.tap(find.byKey(const Key('mli-warn-1')));
    await settle(t, 400);
    expect(find.text('• Line 6 (Coolant): Qty × Rate = ₹500, Amount ₹450'), findsOneWidget);
    expect(find.text('• Line 6 (Coolant): Amount + GST = ₹531, Amount With GST ₹541'), findsOneWidget);
    expect([on('mli-check'), on('mli-go')], [true, false]);
    expect(srv.maintCalls.where((x) => x['fn'] == 'checkMaintImport' || x['fn'] == 'importMaint'), isEmpty, reason: 'nothing sent before Check');
    // Check: nothing saved; the roller's "later" is a mistake – nothing of that sheet goes
    final n0 = srv.maint.length;
    await tapK(t, 'mli-check');
    await net(t);
    expect([for (final x in srv.maintCalls.where((x) => x['fn'] == 'checkMaintImport' || x['fn'] == 'importMaint')) x], [
      {'fn': 'checkMaintImport', 'no': 'RL-173', 'bills': 5, 'garages': ['Store', 'Store', 'Ganesh Motors', 'Store', 'Store']},
      {'fn': 'checkMaintImport', 'no': 'MH-12-XW-0169', 'bills': 1, 'garages': ['Navnit Motors']},
    ]);
    expect(await st(0), startsWith('✗ 1 mistake(s) – nothing of this sheet is imported:\nLine 12: '));
    expect(await st(1), '✓ 1 new bill(s), 3 line(s), ₹2,312.8 (10-02-2026 – 10-02-2026)');
    expect(srv.maint.length, n0, reason: 'Check saves nothing');
    expect(on('mli-go'), false, reason: 'a sheet with a mistake – Import waits');
    // a name ticked: checked again with it
    await mliSee(t, 'mlf-0');
    await t.tap(find.byKey(const Key('mlf-0')));
    await settle(t, 400);
    expect((t.widget(find.byKey(const Key('mlf-0'))) as Checkbox).value, true);
    expect(await st(1), 'Press Check', reason: 'a name ticked: the sheets are checked again');
    await tapK(t, 'mli-check');
    await net(t);
    expect(srv.maintCalls.where((x) => x['fn'] == 'checkMaintImport').toList()[2]['garages'], ['Store', 'Store', 'GANESH MOTORS', 'Store', 'Store'], reason: 'the ticked name goes with the bills');
    // the roller: not imported now
    await mliSee(t, 'mli-no-0');
    await t.tap(find.byKey(const Key('mli-no-0')));
    await settle(t, 600);
    await t.tap(find.text('– not imported –').last);
    await settle(t, 600);
    expect([await st(0), on('mli-go')], ['not imported', true]);
    await tapK(t, 'mli-go');
    await settle(t, 600);
    expect(find.text('Import the old log book?'), findsOneWidget);
    expect(find.text('• MH-12-XW-0169: 1 bill(s), ₹2,312.8'), findsOneWidget);
    await tapK(t, 'ask-yes');
    await net(t);
    expect(srv.maintCalls.last, {'fn': 'importMaint', 'no': 'MH-12-XW-0169', 'bills': 1, 'garages': ['Navnit Motors']});
    expect(find.text('1 bill(s) imported.'), findsOneWidget);
    expect(await st(1), '✓ 1 bill(s) imported (MT-000003)');
    expect(find.text('Names written in more than one way (Lion)'), findsNothing, reason: '(update-175) nothing left to import: the names\' list is gone');
    final b = srv.maint.firstWhere((r) => r['id'] == 'MT-000003');
    expect([b['no'], b['date'], b['garage'], b['km'], (b['lines'] as List).length, b['total']], ['MH-12-XW-0169', '2026-02-10', 'Navnit Motors', 13153, 3, 2312.8]);
    expect([on('mli-check'), on('mli-go')], [false, false], reason: 'imported – nothing left to do');
    // the same file again: the bill is already there – left out, and listed
    await t.pageBack();
    await net(t);
    await mliChoose(t, 'excel');
    await mliSee(t, 'mli-no-0');
    await t.tap(find.byKey(const Key('mli-no-0')));
    await settle(t, 600);
    await t.tap(find.text('– not imported –').last);
    await settle(t, 600);
    await tapK(t, 'mli-check');
    await net(t);
    expect(await st(1), '✓ 0 new bill(s), 0 line(s), ₹0');
    await mliSee(t, 'mli-same-1');
    expect(find.text('1 bill(s) already there – left out'), findsOneWidget);
    await t.tap(find.byKey(const Key('mli-same-1')));
    await settle(t, 400);
    expect(find.text('• Line 4–6 · 10-02-2026 · ₹2,312.8 – already saved as MT-000003'), findsOneWidget);
    expect(srv.maint.length, n0 + 1);
  });

  testWidgets('(3.53.0 – 28-10-2026; 3.59.0) the old log book as a PDF, read by Lion a page a call in parts of 25 rows (a cut answer: asked again of the quicker model in fewer rows) – each machinery\'s table a sheet; without Lion it says so; "Download the format (Excel)": a sheet for each Own machinery on the site, its number in row 3, the heading', (t) async {
    final srv = await mliOpen(t);
    final p0 = pickAttFiles;
    addTearDown(() => pickAttFiles = p0);
    pickAttFiles = (how, room) async => [(name: 'Old log book.pdf', bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF\n')))];
    final web = jsonDecode(File('test/fixtures/sheets/maint_logbook.json').readAsStringSync()) as Map<String, dynamic>, tb = web['aiTables'] as List;
    srv
      ..mliNames = {'fixes': []}
      ..mliPages.addAll([
        {'pages': 3, 'tables': [tb[0], tb[1]]},
        'cut',
        {'pages': 3, 'tables': [tb[2], tb[3]]},
        {'pages': 3, 'tables': []},
      ]);
    await mliChoose(t, 'pdf');
    await net(t);
    expect([for (final x in srv.maintCalls.where((x) => x['fn'] == 'readMaintLog')) '${x['from']}/${x['n']}/${x['max']}/${x['fast']}/${x['kind']}'],
        ['1/1/25/0/application/pdf', '2/1/25/0/application/pdf', '2/1/13/1/application/pdf', '3/1/25/0/application/pdf'], reason: 'a page a call, at most 25 rows; page 2 cut off: asked again of the quicker model, 13 rows');
    expect(find.text('Old log book.pdf – 2 sheet(s)'), findsOneWidget);
    await mliSee(t, 'mli-no-0');
    expect([(t.widget(find.byKey(const Key('mli-no-0'))) as PickField).value, find.text('Name in the file: ROLLER NO-03').evaluate().length], ['RL-173', 1]);
    await mliSee(t, 'mli-no-1');
    expect((t.widget(find.byKey(const Key('mli-no-1'))) as PickField).value, 'MH-12-XW-0169');
    await mliSee(t, 'mlf-state');
    expect('${(t.widget(find.byKey(const Key('mlf-state'))) as dynamic).data}', '✓ Lion found no name written in more than one way.');
    expect(find.byKey(const Key('mli-warn-0')), findsNothing, reason: '(3.59.0) BULB keeps its GST ₹10 as in the file – no "odd GST %" any more');
    await tapK(t, 'mli-check');
    await net(t);
    expect([for (final x in srv.maintCalls.where((x) => x['fn'] == 'checkMaintImport')) '${x['no']}:${x['bills']}'], ['RL-173:2', 'MH-12-XW-0169:1']);
    // Lion not set up: said so – nothing read
    await t.pageBack();
    await net(t);
    srv.aiOn = false;
    await mliChoose(t, 'pdf');
    await net(t);
    expect('${(t.widget(find.byKey(const Key('mli-read-err'))) as dynamic).data}', 'Lion is not set up – a PDF or a photo cannot be read now; import the Excel instead.');
    expect(find.byKey(const Key('mli-retry')), findsOneWidget);
    await t.pageBack();
    await net(t);
    // the format
    final files = catchFiles();
    await mliChoose(t, 'fmt');
    expect([for (final f in files) f.$1], ['Old Maintenance Log Book – format.xlsx']);
    final tabs = readSheets(files.first.$2);
    expect(tabs.first.name, 'How to fill');
    expect([for (final x in tabs) x.name], containsAll(['RL-173', 'MH-12-XW-0169', 'Sany 210 (No.1)']));
    expect([for (final x in tabs) x.name], isNot(contains('JCB-173')), reason: 'a rented machinery: no sheet');
    final rl = tabs.firstWhere((x) => x.name == 'RL-173').rows;
    expect([rl[1][0], rl[2][0], rl[3].join(' · ')], ['Maintenance Log Book – Roller No.03', 'RL-173', 'Sr No · Date · Party Name · Current Reading · Particulars · Qty · Uom · Basic Rate · Amount · GST Amount · Amount With GST · Total']);
  });

  testWidgets('(3.53.0 – "he admin la fkt nahi user la pn disu de") Maintenance View only: the import is not shown', (t) async {
    phone(t);
    final v = FakeServer()..perms.addAll({'Maintenance': 'View'});
    final sv = await ready(t, v);
    expect([sv.admin, sv.canEdit('Maintenance')], [false, false]);
    await t.pumpWidget(RclApp(session: sv));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    expect(find.byKey(const Key('mt-import')), findsNothing, reason: 'View only');
  });

  testWidgets('(3.53.0 – "he admin la fkt nahi user la pn disu de") the import for a user with Maintenance Edit (not the Admin); his Maintenance under verification: the import is sent, said as sent', (t) async {
    phone(t);
    final srv = FakeServer()
      ..aiOn = true
      ..perms.addAll({'Maintenance': 'Edit'})
      ..flowFor = 'importMaint';
    srv.master.add({'id': 'MH-12-XW-0169', 'no': 'MH-12-XW-0169', 'name': 'Hycross', 'type': 'Car', 'owner': 'RCL', 'ownership': 'Own', 'status': 'Active', 'modes': ['KM'], 'worksOn': ['KM'], 'unit': 'KM'});
    pickThis('All Machinery Maintenance Logbook.xlsx', File('test/fixtures/sheets/maint_logbook.xlsx').readAsBytesSync());
    final s = await ready(t, srv);
    expect([s.admin, s.canEdit('Maintenance')], [false, true]);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    await mliChoose(t, 'excel');
    expect(find.text('All Machinery Maintenance Logbook.xlsx – 3 sheet(s)'), findsOneWidget);
    await mliSee(t, 'mli-no-1');
    expect((t.widget(find.byKey(const Key('mli-no-1'))) as PickField).value, 'MH-12-XW-0169');
    for (final i in [0, 2]) {      // (an Own machinery of this test site matches no other sheet – only the car is imported)
      await mliSee(t, 'mli-no-$i');
      if ((t.widget(find.byKey(Key('mli-no-$i'))) as PickField).value.isNotEmpty) {
        await t.tap(find.byKey(Key('mli-no-$i')));
        await settle(t, 600);
        await t.tap(find.text('– not imported –').last);
        await settle(t, 600);
      }
    }
    await tapK(t, 'mli-check');
    await net(t);
    await tapK(t, 'mli-go');
    await settle(t, 600);
    await tapK(t, 'ask-yes');
    await net(t);
    await mliSee(t, 'mli-st-1');
    expect('${(t.widget(find.byKey(const Key('mli-st-1'))) as dynamic).data}', 'Sent for verification to Checker One – VF-00007. It is saved when it is approved; nothing is saved until then.');
    expect(srv.maint.any((r) => r['no'] == 'MH-12-XW-0169'), false, reason: 'nothing saved until it is approved');
  });

  testWidgets('(3.53.0 – Mechanical update-175) the bills "Start to end" (every date); the Maintenance Log Book "Start to end" (no dates sent); "Fetch outward (Store)" – the Store\'s Issue is not built yet: said so, then the log book start to end', (t) async {
    phone(t);
    final srv = FakeServer()..perms.addAll({'Maintenance': 'Edit'});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    await tapK(t, 'mt-all');
    await net(t);
    expect(srv.maintCalls.lastWhere((x) => x['fn'] == 'getMaint')['x'], {'from': '', 'to': '', 'no': ''}, reason: 'every date');
    expect(find.textContaining('Start to end · 2 · '), findsOneWidget);
    expect((t.widget(find.byKey(const Key('mt-from'))) as DateField).enabled, false);
    // Fetch outward (Store): the machinery picked, the log book asked start to end; the Store's Issue not built: said so
    await tapK(t, 'mt-out');
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)').last);
    await net(t);
    expect(srv.maintCalls.where((x) => x['fn'] == 'maintLog').first['x'], {'no': 'Sany 210 (No.1)', 'all': true});
    expect(find.textContaining("The Store's work is not set up at this site yet (its database step 2)"), findsOneWidget, reason: '(3.55.0) a site without the Store\'s step 2');
    await net(t);
    expect(srv.maintCalls.where((x) => x['fn'] == 'maintLog').last['x'], {'no': 'Sany 210 (No.1)', 'all': true}, reason: 'the log book opened start to end');
    expect(find.textContaining('Start to end'), findsWidgets, reason: 'the report says it is start to end');
  });

  testWidgets('(3.53.0) Picture: the old log book\'s import after Check – the names (Lion), a sheet with a mistake, one to import, one rented (not imported)', (t) async {
    await mliOpen(t);
    await mliChoose(t, 'excel');
    await tapK(t, 'mli-check');
    await net(t);
    await t.drag(find.descendant(of: find.byKey(const Key('mli-list')), matching: find.byType(Scrollable)).first, const Offset(0, 4000));
    await settle(t, 400);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/63_maint_import.png'));
  }, tags: ['golden']);

  testWidgets('(3.49.0 – Mechanical update-168) a bill as his: every line with its kind (Paid / Warranty / FOC / Service Plan), Qty, Rate, Disc % and ₹; the free lines ₹ 0 with their worth; the car from the bill\'s number; an insurance claim – we paid the rest; the list, the sheet, Change and the car\'s log book; the kinds in मराठी', (t) async {
    phone(t);
    final p0 = pickAttFiles, c0 = attCompute;
    attCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);
    addTearDown(() {
      pickAttFiles = p0;
      attCompute = c0;
    });
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj<</Type/Catalog>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n% 168\n'));
    pickAttFiles = (how, room) async => [(name: 'bill168.pdf', bytes: pdf)];
    const ins = 'Test General Insurance';
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Maintenance': 'Edit'})
      ..card = true
      ..aiOn = true
      // what the server gives from Lion's short lines (maintAnswer_): every line with its kind; the insurance = the bill less what we paid
      ..maintRead = {'date': '2026-10-13', 'billNo': '07668, 02040', 'garage': 'Test Toyota', 'vehicle': 'MH12HO2163', 'km': 61234, 'service': true, 'total': 2761, 'check': '',
        'lines': [
          {'work': 'Periodic maintenance labour', 'type': 'Paid', 'amount': 1800, 'qty': 1, 'rate': 1800, 'disc': 0},
          {'work': 'Wheel alignment', 'type': 'Paid', 'amount': 540, 'qty': 1, 'rate': 600, 'disc': 10},
          {'work': 'Engine oil', 'type': 'Service Plan', 'amount': 0, 'qty': 4.5, 'rate': 520, 'disc': 100},
          {'work': 'Oil filter', 'type': 'Warranty', 'amount': 0, 'qty': 1, 'rate': 350, 'disc': 0},
          {'work': 'Car wash', 'type': 'FOC', 'amount': 0, 'qty': 1, 'rate': 250, 'disc': 0},
          {'work': 'CGST 9%', 'type': 'Paid', 'amount': 210.6, 'disc': 0},
          {'work': 'SGST 9%', 'type': 'Paid', 'amount': 210.6, 'disc': 0},
          {'work': 'Round off', 'type': 'Paid', 'amount': -0.2, 'disc': 0},
        ],
        'insurance': {'company': ins, 'claimNo': 'CLM-168', 'paid': 2000}};
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    await t.tap(find.byKey(const Key('mt-add')));
    await net(t);
    // no car picked: the bill's number gives it
    await tapK(t, 'att-pdf');
    await net(t);
    await tapK(t, 'mf-read');
    await net(t);
    String box(String k) => (t.widget(find.byKey(Key(k))) as TextBox).controller.text;
    PickField kind(int i) => t.widget(find.byKey(Key('mf-t-$i'))) as PickField;
    String txt(String k) => '${(t.widget(find.byKey(Key(k))) as dynamic).data}';
    expect(find.descendant(of: find.byKey(const Key('mf-car')), matching: find.textContaining('MH-12-HO-2163')), findsOneWidget, reason: 'the car of the bill\'s vehicle number');
    expect([for (var i = 0; i < 8; i++) kind(i).value], ['Paid', 'Paid', 'Service Plan', 'Warranty', 'FOC', 'Paid', 'Paid', 'Paid']);
    expect(kind(0).items, ['Paid', 'By Insurance', 'Warranty', 'FOC', 'Service Plan']);
    expect(kind(0).labels, {'Paid': 'RCL', 'By Insurance': 'Insurance'}, reason: '(3.51.0) "Paid by": RCL / Insurance shown, the kinds kept');
    expect([box('mf-q-1'), box('mf-r-1'), box('mf-d-1'), box('mf-a-1')], ['1', '600', '10', '540']);
    expect([box('mf-q-2'), box('mf-r-2'), box('mf-d-2'), box('mf-a-2')], ['4.5', '520', '100', '0']);
    expect([for (final i in [2, 3, 4]) (t.widget(find.byKey(Key('mf-a-$i'))) as TextBox).enabled], [false, false, false], reason: 'a free line is ₹ 0 – not typed');
    expect([for (final i in [2, 3, 4]) txt('mf-worth-$i')], ['worth ₹2,340', 'worth ₹350', 'worth ₹250']);
    expect([box('mf-a-5'), box('mf-q-5'), box('mf-r-5')], ['210.6', '', '']);
    expect([txt('mf-total'), txt('mf-free'), txt('mf-wepaid')], ['₹ 2,761', '₹ 2,940', '₹ 761']);
    expect((t.widget(find.byKey(const Key('mf-ins'))) as SwitchListTile).value, true);
    expect([box('mf-insco'), box('mf-insclaim'), box('mf-inspaid')], [ins, 'CLM-168', '2000']);
    expect(find.byWidgetPredicate((w) => w is AiBox && w.on), findsNWidgets(17), reason: 'the car, garage, bill no., KM, Service, the 8 lines and the insurance (its switch, company, claim no., ₹) – blue; '
        'the date not: a user\'s bill is dated today (3.62.1, update-188 – the bill says 13-10-2026)');
    expect(find.textContaining('Read by Lion (blue) – check every value before saving.'), findsOneWidget);
    expect(find.textContaining('check the car'), findsNothing);
    await seen(t, find.byKey(const Key('mf-a-1')));
    await settle(t, 300);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/65_mnt_bill_lines.png'));
    // typed: Disc % of line 2 → 0 – its ₹ from 1 × 600; the totals with it
    await t.enterText(find.byKey(const Key('mf-d-1')), '0');
    await settle(t, 300);
    expect(box('mf-a-1'), '600');
    expect([txt('mf-total'), txt('mf-wepaid')], ['₹ 2,821', '₹ 821']);
    // "Car wash" FOC → Paid: ₹ 250 from 1 × 250, to be typed; back to FOC: ₹ 0
    Future<void> pick(int i, String v) async {
      await tapK(t, 'mf-t-$i');
      await settle(t, 600);
      await t.tap(find.text(v).last);
      await settle(t, 600);
    }
    await pick(4, 'RCL');      // (3.51.0: "Paid by" – RCL)
    expect([kind(4).value, box('mf-a-4'), (t.widget(find.byKey(const Key('mf-a-4'))) as TextBox).enabled, txt('mf-total'), txt('mf-free')], ['Paid', '250', true, '₹ 3,071', '₹ 2,690']);
    expect(find.byKey(const Key('mf-worth-4')), findsNothing);
    await pick(4, 'FOC');
    expect([kind(4).value, box('mf-a-4'), txt('mf-worth-4'), txt('mf-total')], ['FOC', '0', 'worth ₹250', '₹ 2,821']);
    // (3.50.0, update-170) a line's Uom typed
    await seen(t, find.byKey(const Key('mf-u-2')));
    await t.enterText(find.byKey(const Key('mf-u-2')), 'Ltr');
    await settle(t, 300);
    await seen(t, find.byKey(const Key('mf-wepaid')));
    await settle(t, 300);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/66_mnt_bill_insurance.png'));
    await tapK(t, 'mf-save');
    await net(t);
    final x = Map<String, dynamic>.from(srv.maintCalls.lastWhere((c) => c['fn'] == 'saveMaint')['x'] as Map);
    final ls = [for (final l in x['lines'] as List) Map<String, dynamic>.from(l as Map)];
    expect(x['no'], 'MH-12-HO-2163');
    expect([for (final l in ls) l['type']], ['Paid', 'Paid', 'Service Plan', 'Warranty', 'FOC', 'Paid', 'Paid', 'Paid']);
    expect(ls[1], {'work': 'Wheel alignment', 'type': 'Paid', 'qty': 1, 'uom': '', 'rate': 600, 'disc': 0, 'amount': 600, 'gst': '', 'gstAmt': ''});
    expect(ls[2], {'work': 'Engine oil', 'type': 'Service Plan', 'qty': 4.5, 'uom': 'Ltr', 'rate': 520, 'disc': 100, 'amount': 0, 'gst': '', 'gstAmt': ''}, reason: '(3.50.0) the Uom typed');
    expect(ls[5], {'work': 'CGST 9%', 'type': 'Paid', 'qty': '', 'uom': '', 'rate': '', 'disc': 0, 'amount': 210.6, 'gst': '', 'gstAmt': ''});
    expect(x['insurance'], {'company': ins, 'claimNo': 'CLM-168', 'paid': 2000});
    expect(find.textContaining('(We paid ₹821 of ₹2,821.)'), findsOneWidget, reason: 'the message says what we paid of the bill');
    // the list: what we paid, the bill and the insurance, the free lines' worth
    expect(find.descendant(of: find.byKey(const Key('mt-r-MT-000003')), matching: find.text('₹ 821')), findsOneWidget);
    expect(txt('mt-note-MT-000003'), 'bill ₹2,821 · insurance ₹2,000 ($ins) · free worth ₹2,940');
    expect(find.descendant(of: find.byKey(const Key('mt-r-MT-000003')), matching: find.textContaining('Engine oil (Service Plan); Oil filter (Warranty); Car wash (FOC)')), findsOneWidget);
    // the sheet
    await tapK(t, 'mt-r-MT-000003');
    await settle(t, 800);
    expect(find.text('Service Plan · worth ₹2,340'), findsOneWidget);
    expect(find.text('₹ 600 · 1 × 600 · RCL'), findsOneWidget);
    expect(find.text('− ₹ 2,000 · $ins · Claim no. CLM-168'), findsOneWidget);
    expect(find.text('We paid'), findsOneWidget);
    expect(find.text('₹ 2,940'), findsOneWidget, reason: 'the free lines\' worth');
    // Change: everything back; saved as it is
    await tapK(t, 'mt-edit');
    await net(t);
    expect([for (var i = 0; i < 8; i++) kind(i).value], ['Paid', 'Paid', 'Service Plan', 'Warranty', 'FOC', 'Paid', 'Paid', 'Paid']);
    expect([(t.widget(find.byKey(const Key('mf-ins'))) as SwitchListTile).value, box('mf-insco'), box('mf-insclaim'), box('mf-inspaid'), txt('mf-wepaid')], [true, ins, 'CLM-168', '2000', '₹ 821']);
    expect(find.byWidgetPredicate((w) => w is AiBox && w.on), findsNothing, reason: 'a bill opened to change: nothing blue');
    // the kinds in मराठी – shown in Marathi, their English values kept and sent
    await Lang.i.set('mr', read: (p) async => p.endsWith('web_mr.json') ? jsonEncode({'Service Plan': 'सर्व्हिस प्लॅन', 'Warranty': 'वॉरंटी', 'Kind': 'प्रकार'}) : '{}');
    await settle(t, 600);
    expect(find.text('सर्व्हिस प्लॅन'), findsWidgets);
    expect(kind(2).value, 'Service Plan');
    await tapK(t, 'mf-save');
    await net(t);
    final u = Map<String, dynamic>.from(srv.maintCalls.lastWhere((c) => c['fn'] == 'updateMaint')['x'] as Map);
    expect([for (final l in u['lines'] as List) (l as Map)['type']], ['Paid', 'Paid', 'Service Plan', 'Warranty', 'FOC', 'Paid', 'Paid', 'Paid']);
    expect(u['insurance'], {'company': ins, 'claimNo': 'CLM-168', 'paid': 2000});
    await Lang.i.set('');
    await settle(t, 300);
    // the car's log book: "we paid" with the bills and the insurance, the free lines' worth (as the web)
    srv.maintLogAnswer = {'title': 'Maintenance Log Book – MH-12-HO-2163', 'from': '2026-10-01', 'to': '2026-10-14', 'generated': '14-10-2026 10:00', 'company': 'Rachana Construction Limited',
      'machine': {'id': 'MH-12-HO-2163', 'name': 'Innova', 'type': 'Car', 'fuel': 'Petrol', 'unit': 'Ltr', 'meter': 'KM'}, 'card': false,
      'lines': [{'date': '2026-10-13', 'kind': 'Maintenance', 'id': 'MT-000003', 'no': 'MH-12-HO-2163', 'garage': 'Test Toyota', 'party': 'Test Toyota', 'billNo': '07668, 02040', 'km': 61234, 'amount': 821, 'total': 821, 'billTotal': 2821, 'free': 2940,
        'insurance': {'company': ins, 'claimNo': 'CLM-168', 'paid': 2000}, 'service': true, 'files': 1, 'lines': [{'work': 'Wheel alignment', 'type': 'Paid', 'amount': 600}, {'work': 'Oil filter', 'type': 'Warranty', 'amount': 0, 'qty': 1, 'rate': 350}]}],
      'total': {'fuel': {'qty': 0, 'amount': 0, 'card': 0, 'cash': 0, 'fills': 0}, 'maint': {'amount': 821, 'bills': 1, 'billTotal': 2821, 'insurance': 2000, 'free': 2940}, 'all': 821, 'km': 0, 'perKm': null,
        'byWork': [{'work': 'Wheel alignment', 'amount': 600, 'n': 1}]},
      'lastService': {'date': '2026-10-13', 'km': 61234, 'id': 'MT-000003'}};
    await tapK(t, 'mt-car');
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-2163').last);
    await net(t);
    await reach(t, 'mt-log', 'mt-list');      // (3.53.0: the page is longer – the import, Fetch outward, Start to end)
    await tapK(t, 'mt-log');
    await net(t);
    expect(srv.maintCalls.lastWhere((x) => x['fn'] == 'maintLog')['x'], {'from': '2026-10-01', 'to': '2026-10-14', 'no': 'MH-12-HO-2163'});
    // (3.50.0, update-170) his format: the bill's lines, the free one with its kind, the insurance's row, the total of the lines; by work: we paid
    // (3.52.0) a line's name without its kind after it – Paid by is its column
    for (final w in ['Test Toyota · Bill 07668, 02040', 'Wheel alignment', 'Oil filter', 'Warranty', 'Paid by the insurance – $ins (claim no. CLM-168)', 'Total – 1 bill(s)', 'Free lines (warranty / FOC / service plan) – not paid, worth']) {
      expect(find.text(w), findsWidgets, reason: w);
    }
    expect(find.text('Oil filter (Warranty)'), findsNothing);
    expect(find.textContaining('Fuel – '), findsNothing, reason: 'not a site on fuel cards here: no fuel table');
    for (final w in ['Paid lines of the bills', 'Paid by the insurance', 'We paid']) {
      expect(find.text(w), findsWidgets, reason: w);
    }
  }, tags: ['golden']);

  testWidgets('(3.51.0 – Mechanical update-171) each line its GST % (CGST and SGST half each) and its Paid by (RCL / Insurance / …); lines paid by the insurance make the claim; the log book: the GST rates in its heading, Paid by, Insurance claim and Service on each line', (t) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Maintenance': 'Edit'})
      ..card = true;      // (the pretend server's cars are at its site on fuel cards)
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    await t.tap(find.byKey(const Key('mt-add')));
    await net(t);
    String box(String k) => (t.widget(find.byKey(Key(k))) as TextBox).controller.text;
    String txt(String k) => '${(t.widget(find.byKey(Key(k))) as dynamic).data}';
    Future<void> type(String k, String v) async {
      await seen(t, find.byKey(Key(k)));
      await settle(t, 200);
      await t.enterText(find.byKey(Key(k)), v);
      await settle(t, 200);
    }
    await t.tap(find.byKey(const Key('mf-car')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await settle(t, 600);
    await type('mf-garage', 'Test Garage');
    // a line of RCL: 1 × 1,000 at 18 % – GST ₹180 (CGST 90 + SGST 90), ₹1,180 with it
    await type('mf-w-0', 'Battery');
    await type('mf-q-0', '1');
    await type('mf-r-0', '1000');
    await type('mf-g-0', '18');
    expect([box('mf-a-0'), txt('mf-gv-0'), txt('mf-total')], ['1000', 'GST ₹180 · With GST ₹1,180', '₹ 1,180']);
    expect((t.widget(find.byKey(const Key('mf-ins'))) as SwitchListTile).value, false);
    // a line paid by the insurance: the claim is on by itself, "Paid by the insurance" its ₹ with GST – not typed
    await seen(t, find.byKey(const Key('mf-addl')));
    await tapK(t, 'mf-addl');
    await settle(t, 300);
    await type('mf-w-1', 'Bumper');
    await type('mf-q-1', '1');
    await type('mf-r-1', '10000');
    await type('mf-g-1', '18');
    await settle(t, 300);
    await seen(t, find.byKey(const Key('mf-t-1')));
    await tapK(t, 'mf-t-1');
    await settle(t, 600);
    await t.tap(find.text('Insurance').last);
    await settle(t, 600);
    expect((t.widget(find.byKey(const Key('mf-t-1'))) as PickField).value, 'By Insurance');
    expect([txt('mf-gv-1'), txt('mf-total')], ['GST ₹1,800 · With GST ₹11,800', '₹ 12,980']);
    final sw = t.widget(find.byKey(const Key('mf-ins'))) as SwitchListTile;
    expect([sw.value, sw.onChanged == null], [true, true], reason: 'the claim stays on while a line is paid by the insurance');
    expect([box('mf-inspaid'), (t.widget(find.byKey(const Key('mf-inspaid'))) as TextBox).enabled, txt('mf-wepaid')], ['11800', false, '₹ 1,180']);
    await type('mf-insco', 'Test Insurance');
    await seen(t, find.byKey(const Key('mf-save')));
    await tapK(t, 'mf-save');
    await net(t);
    final x = Map<String, dynamic>.from(srv.maintCalls.lastWhere((c) => c['fn'] == 'saveMaint')['x'] as Map);
    expect(x['lines'], [
      {'work': 'Battery', 'type': 'Paid', 'qty': 1, 'uom': '', 'rate': 1000, 'disc': '', 'amount': 1000, 'gst': 18, 'gstAmt': ''},
      {'work': 'Bumper', 'type': 'By Insurance', 'qty': 1, 'uom': '', 'rate': 10000, 'disc': '', 'amount': 10000, 'gst': 18, 'gstAmt': ''},
    ]);
    expect(x['insurance'], {'company': 'Test Insurance', 'claimNo': '', 'paid': 11800});
    expect(find.textContaining('(We paid ₹1,180 of ₹12,980.)'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('mt-r-MT-000003')), matching: find.textContaining('Battery ₹1,180; Bumper ₹11,800 (Insurance)')), findsOneWidget);
    // the sheet: each line with GST and who paid it
    await tapK(t, 'mt-r-MT-000003');
    await settle(t, 800);
    expect(find.text('₹ 1,180 · 1 × 1,000 · GST 18 % · RCL'), findsOneWidget);
    expect(find.text('₹ 11,800 · 1 × 10,000 · GST 18 % · Insurance'), findsOneWidget);
    await t.tapAt(const Offset(200, 40));
    await settle(t, 800);
    // the log book: one GST % → CGST 9 % and SGST 9 % in the heading, the GST column "GST 18%"; each line its Paid by, the bill's claim and service
    srv.maintLogAnswer = {'title': 'Maintenance Log Book – MH-12-HO-1163', 'from': '2026-10-01', 'to': '2026-10-14', 'generated': '14-10-2026 10:00', 'company': 'Rachana Construction Limited',
      'machine': {'id': 'MH-12-HO-1163', 'name': 'Roller', 'type': 'Roller', 'fuel': 'Diesel', 'unit': 'Ltr', 'meter': 'Hrs'}, 'card': false,
      'lines': [{'date': '2026-10-13', 'kind': 'Maintenance', 'id': 'MT-000003', 'no': 'MH-12-HO-1163', 'garage': 'Test Garage', 'party': 'Test Garage', 'billNo': '', 'km': '', 'amount': 1180, 'total': 1180, 'billTotal': 12980, 'free': 0,
        'insurance': {'company': 'Test Insurance', 'claimNo': '', 'paid': 11800}, 'service': false, 'files': 0, 'lines': x['lines']}],
      'total': {'fuel': {'qty': 0, 'amount': 0, 'card': 0, 'cash': 0, 'fills': 0}, 'maint': {'amount': 1180, 'bills': 1, 'billTotal': 12980, 'insurance': 11800, 'free': 0}, 'all': 1180, 'km': 0, 'perKm': null,
        'byWork': [{'work': 'Battery', 'amount': 1180, 'n': 1}]},
      'lastService': null};
    await tapK(t, 'mt-car');
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await reach(t, 'mt-log', 'mt-list');      // (3.53.0: the page is longer – the import, Fetch outward, Start to end)
    await tapK(t, 'mt-log');
    await net(t);
    for (final w in ['CGST 9%', 'SGST 9%', 'GST 18%', 'Amount With GST', 'Paid by', 'Insurance claim', 'Service', 'RCL', 'Insurance', 'Yes', 'No', '90.00', '900.00', '1,800.00', '11,800.00', '990.00', '1,980.00', '-11,800.00']) {
      expect(find.text(w), findsWidgets, reason: w);
    }
    expect(find.text('GST Amount'), findsNothing, reason: 'one GST % – its rate in the heading');
  });

  testWidgets('(3.14.0) My settings: Log Book list shows, the page to open after sign-in, my last sign-ins, back to the usual settings', (t) async {
    phone(t);
    final srv = FakeServer();
    srv.prefs['photo'] = '';
    srv.prefs['mobile'] = '9800000000';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await t.tap(find.text('My settings'));
    await net(t);
    await t.scrollUntilVisible(find.text('Log Book list shows'), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Log Book list shows'));
    await settle(t, 600);
    await t.tap(find.text('Last 7 days').last);
    await net(t);
    expect(srv.prefs['lbDays'], '7');
    await t.tap(find.text('Page to open after sign-in'));
    await settle(t, 600);
    expect(find.text('Diesel Issue'), findsOneWidget);
    expect(find.text('Log Book'), findsOneWidget);
    expect(find.text('Diesel Transfer'), findsNothing, reason: 'no access to it');
    expect(find.text('Users & Access'), findsNothing, reason: 'Admin only');
    await t.tap(find.text('Log Book'));
    await net(t);
    expect(srv.prefs['start'], 'log');
    await t.scrollUntilVisible(find.byKey(const Key('set-reset')), 200, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('Oct 2026, '), findsNWidgets(2), reason: 'his last two sign-ins');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/41_settings_more.png'));
    await t.tap(find.byKey(const Key('set-reset')));
    await settle(t, 600);
    await t.tap(find.text('Reset'));
    await net(t);
    expect([srv.prefs['lbDays'], srv.prefs['start'], srv.prefs['mobile']], ['2', '', '9800000000'], reason: 'his mobile number stays');
  }, tags: ['golden']);

  testWidgets('(3.14.0) The page to open after sign-in opens by itself (Log Book); the notice of the site on Home', (t) async {
    phone(t);
    final srv = FakeServer()..notice = 'Diesel inward only till 6 PM today.';
    srv.prefs['start'] = 'log';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byType(LogBookScreen), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await net(t);
    expect(find.text('Diesel inward only till 6 PM today.'), findsOneWidget);
  });

  testWidgets('(3.14.0 / 3.18.2) A machinery label scanned: the app\'s own scanner opens (live camera, the square, nothing to press); Diesel Issue with the machinery in it; not a label; not in the Master', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    // the camera's place: a picture that "sees" the code put in [code] when it is touched
    var code = '';
    QrScanScreen.cameraForTest = (found) => GestureDetector(key: const Key('qr-cam'), onTap: () => found(code), child: const ColoredBox(color: Color(0xFF3B4A40)));
    addTearDown(() => QrScanScreen.cameraForTest = null);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    Future<void> scan(String c) async {
      code = c;
      await t.tap(find.byKey(const Key('home-scan')));
      await net(t);
      expect(find.byType(QrScanScreen), findsOneWidget, reason: 'the scanner opens – not the camera app');
      await t.tap(find.byKey(const Key('qr-cam')));
      await net(t);
      expect(find.byType(QrScanScreen), findsNothing, reason: 'a code seen: the scanner closes by itself');
    }

    // the scanner itself: its square and its words
    code = '';
    await t.tap(find.byKey(const Key('home-scan')));
    await net(t);
    expect(find.text('Scan the machinery label'), findsOneWidget);
    expect(find.text('Hold the QR label inside the square – it is read by itself.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/49_qr_scanner.png'));
    await t.tap(find.byKey(const Key('qr-cam')));
    await net(t);
    expect(find.byType(QrScanScreen), findsOneWidget, reason: 'an empty code is not taken');
    await t.pageBack();
    await net(t);
    expect(find.byType(QrScanScreen), findsNothing, reason: 'Back closes it – nothing happens');
    await scan('https://www.google.com/');
    expect(find.text('This QR code is not a machinery label of the ERP.'), findsOneWidget);
    await settle(t, 4000);
    await scan('https://rcl-erp.example.app/?m=XX-99');
    expect(find.text('The machinery of this label (XX-99) is not in the Master.'), findsOneWidget);
    await settle(t, 4000);
    await scan('https://rcl-erp.example.app/?m=mh25aj2169');
    expect(find.descendant(of: find.byKey(const Key('ql-no')), matching: find.text('MH-25-AJ-2169')), findsOneWidget, reason: 'found as the web\'s findMachine finds it');
    expect(find.byKey(const Key('ql-diesel')), findsOneWidget);
    expect(find.byKey(const Key('ql-log')), findsNothing, reason: 'Log Book is View only here');
    expect(find.byKey(const Key('ql-ledger')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/42_label_scanned.png'));
    await t.tap(find.byKey(const Key('ql-diesel')));
    await net(t);
    expect(find.text('New Diesel Issue'), findsOneWidget);
    expect(find.text('Diesel history – MH-25-AJ-2169'), findsOneWidget, reason: 'the machinery is in the box already');
  }, tags: ['golden']);

  testWidgets('(3.14.0) Administration: the faults of the app – listed, emptied; the backup to Google Sheet', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await seen(t, find.text('Administration'));
    await settle(t, 400);
    await t.tap(find.text('Administration'));
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('ad-faults')), 200, scrollable: find.byType(Scrollable).last);
    await tapK(t, 'ad-faults');
    await net(t);
    expect(find.text('x is undefined'), findsOneWidget);
    expect(find.textContaining('clerk@rcl.test · on the server · getStock'), findsOneWidget);
    await tapK(t, 'flt-empty');
    await settle(t, 600);
    await t.tap(find.text('Empty'));
    await net(t);
    expect(srv.extraCalls.any((c) => c['fn'] == 'clearErrors'), true);
    expect(find.text('No fault has been reported.'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('ad-backup')), 200, scrollable: find.byType(Scrollable).last);
    await tapK(t, 'ad-backup');
    await net(t);
    expect(find.text('New data copied to the Google Sheet now.'), findsOneWidget);
    expect(find.text('diesel_issue: 3 rows'), findsOneWidget);
    expect(find.text('Open the backup Google Sheet'), findsOneWidget);
  });

  testWidgets('(3.14.0) Search: a spelling mistake – "Did you mean"; the owner who is also a vendor once; an issue ID – Edit; a machinery – its Log Book', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('home-search')));
    await net(t);
    expect(find.text('Pages'), findsOneWidget, reason: 'nothing typed: the pages and the quick actions');
    expect(find.text('New diesel issue'), findsOneWidget);
    await t.enterText(find.byKey(const Key('gs-in')), 'enterprize');
    await net(t, 1500);
    expect(srv.extraCalls.lastWhere((c) => c['fn'] == 'globalSearch')['q'], 'enterprize');
    expect(find.text('enterprises'), findsOneWidget, reason: 'did you mean');
    expect(find.text('I E Enterprises'), findsOneWidget, reason: 'the owner and the vendor: one result');
    expect(find.byKey(const Key('gs-chip-I E Enterprises-Vendor')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/43_search.png'));
    await t.enterText(find.byKey(const Key('gs-in')), '525');
    await net(t, 1500);
    expect(find.text('Diesel issues  (3 found – the best 1)'), findsOneWidget);
    await t.tap(find.byKey(const Key('gs-chip-DI-000525  –  Sany 210 (No.1)-Edit')));
    await net(t);
    expect(find.text('Change DI-000525'), findsOneWidget);
    await t.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await net(t);
    await t.enterText(find.byKey(const Key('gs-in')), 'sany');
    await net(t, 1500);
    expect(find.byKey(const Key('gs-mach-Sany 210 (No.1)')), findsOneWidget);
    await t.tap(find.byKey(const Key('gs-chip-Sany 210 (No.1)-Log Book')));
    await net(t);
    expect(srv.listAsked.last['no'], 'Sany 210 (No.1)');
    expect([srv.listAsked.last['from'], srv.listAsked.last['to']], ['', ''], reason: 'all dates, as the web\'s gsOpenLog');
  }, tags: ['golden']);

  testWidgets('(3.15.0) Ask the app: the daily summary waits (a red dot) and comes by itself; a ⚡ question; an entry from words – shown, Open in the form, saved only by "हो"; the Log Book needs Edit', (t) async {
    phone(t);
    forgetChat();
    final srv = FakeServer();
    srv.prefs['lang'] = 'mr'; // (20-11-2026) his written language is Marathi here: the brief / the app's own lines come in Marathi (the default is now English)
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(s.briefDue.value, true, reason: 'once a day: the summary waits on Home (a red dot on Ask)');
    await tapK(t, 'home-ask');
    await net(t);
    await net(t);
    expect(find.textContaining('सुप्रभात, Sujit Mule. काल (13-10-2026):'), findsOneWidget, reason: 'the summary came by itself, in his help language');
    expect(find.textContaining('गाड्यांचे कागद: 1 संपलेले, 1 30 दिवसांत संपणारे – MH-25-AJ-2169 PUC.'), findsOneWidget);
    expect(s.briefDue.value, false);
    expect(srv.calls.where((c) => c == 'mech:getBrief').length, 1);
    await tapK(t, 'ai-ready-pending');
    await net(t);
    expect(find.textContaining('14-10-2026 साठी 2 गाड्यांची Log Book entry बाकी आहे:'), findsOneWidget, reason: 'answered by the app itself');
    expect(find.text('⚡ app कडून थेट, आत्ता'), findsWidgets);
    // an entry from words: shown – nothing saved
    await t.enterText(find.byKey(const Key('ai-in')), 'MH-25-AJ-2169 la 50 litre diesel de km 15300');
    await tapK(t, 'ai-send');
    await net(t);
    expect(find.text('MH-25-AJ-2169 · Tipper · I E Enterprises'), findsOneWidget);
    expect(find.text('14-10-2026 · Day'), findsOneWidget);
    expect(find.text('50 L  ←  Dispenser'), findsOneWidget);
    expect(find.text('15,300 km'), findsOneWidget);
    expect(srv.saved, isEmpty, reason: 'nothing is saved by itself');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/44_ask_entry.png'));
    // Open in the form: the app's own form, the machinery, date, shift and litres in it
    await tapK(t, 'ai-form');
    await net(t);
    expect(find.text('New Diesel Issue'), findsOneWidget);
    expect(find.text('Diesel history – MH-25-AJ-2169'), findsOneWidget);
    expect(find.text('50'), findsWidgets, reason: 'the litres in the box');
    await t.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await net(t);
    expect(srv.saved, isEmpty);
    // again, then "हो": saved through the app's save
    await t.enterText(find.byKey(const Key('ai-in')), 'MH-25-AJ-2169 la 50 litre diesel de km 15300');
    await tapK(t, 'ai-send');
    await net(t);
    await t.enterText(find.byKey(const Key('ai-in')), 'हो');
    await tapK(t, 'ai-send');
    await net(t);
    expect(srv.saved.single['no'], 'MH-25-AJ-2169');
    expect(srv.saved.single['qty'], 50);
    expect(srv.saved.single['kmReading'], 15300);
    expect(srv.saved.single['source'], 'Dispenser');
    expect(find.textContaining('Save झाले ✔ Diesel Issue DI-000526 – MH-25-AJ-2169'), findsOneWidget);
    expect(s.stockTotal, 1083, reason: 'the stock the server sent back');
    // the Log Book is View only here: the same access as the form
    await t.enterText(find.byKey(const Key('ai-in')), 'Sany 210 आज idle');
    await tapK(t, 'ai-send');
    await net(t);
    expect(find.text('Log Book entry करण्याची परवानगी तुम्हाला नाही.'), findsOneWidget);
    expect(srv.logSaved, isEmpty);
    // My settings: the daily summary – No
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await t.tap(find.text('My settings'));
    await net(t);
    await t.scrollUntilVisible(find.text('Daily summary when I open the app'), 200, scrollable: find.byType(Scrollable).last);
    await seen(t, find.text('Daily summary when I open the app'));
    await settle(t, 600);
    await t.tap(find.text('Daily summary when I open the app'));
    await settle(t, 600);
    await t.tap(find.text('No').last);
    await net(t);
    expect(srv.prefs['brief'], false);
  }, tags: ['golden']);

  testWidgets('(3.15.0) Ask the app – the Lion service: the snapshot goes with the question, its look-up runs with his sign-in, "Looked up", a page button; the service fails → the app\'s own answer; Admin: Test the Lion service', (t) async {
    phone(t);
    forgetChat();
    final srv = FakeServer()
      ..superAdmin = true
      ..aiOn = true;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(s.briefDue.value, false, reason: 'his settings: no daily summary');
    await tapK(t, 'home-ask');
    await net(t);
    expect(find.textContaining('Lion key'), findsNothing, reason: 'the Lion service is set up');
    srv.aiScript.addAll([
      {'parts': [{'functionCall': {'name': 'diesel_issues', 'args': {'from': '2026-10-14', 'to': '2026-10-14'}}}], 'model': 'claude-sonnet-5-5'},
      {'parts': [{'text': 'Kobelco Sk 220 and MH-25-AJ-2169 took the most today: **80 L** each. [[open:diesel|Diesel Issue]]'}], 'model': 'claude-sonnet-5-5'},
    ]);
    await t.enterText(find.byKey(const Key('ai-in')), 'who took the most diesel today and why');
    await tapK(t, 'ai-send');
    await net(t);
    await net(t);
    expect(srv.aiAsked.length, 2);
    final ctx = srv.aiAsked.first['context'] as Map;
    expect((ctx['dieselIssuedToday'] as Map)['entries'], 4, reason: 'the snapshot of the day goes with the question');
    expect((ctx['page'] as Map)['tab'], 'dash');
    expect((srv.aiAsked.first['contents'] as List).single, {'role': 'user', 'parts': [{'text': 'who took the most diesel today and why'}]});
    final back = (srv.aiAsked.last['contents'] as List).last as Map;
    final resp = ((back['parts'] as List).single as Map)['functionResponse'] as Map;
    expect([back['role'], resp['name'], (resp['response'] as Map)['entries'], (resp['response'] as Map)['totalLitres']], ['user', 'diesel_issues', 4, 240]);
    expect(find.text('Looked up:'), findsOneWidget);
    expect(find.text('Diesel issues 14-10-2026'), findsOneWidget);
    expect(find.textContaining('took the most today: 80 L each.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/45_ask_ai.png'));
    // the page button: the app's own Diesel Issue entries
    await tapK(t, 'ai-go-diesel');
    await net(t);
    expect(find.byType(AssistantScreen), findsNothing);
    await t.tap(find.byKey(const Key('tab-home')));
    await net(t);
    await tapK(t, 'home-ask');
    await net(t);
    expect(find.text('Looked up:'), findsOneWidget, reason: 'the conversation is kept');
    // the Lion service fails: the app answers as well as it can, and says so
    srv.aiOn = false;
    await t.enterText(find.byKey(const Key('ai-in')), 'why so much diesel today');
    await tapK(t, 'ai-send');
    await net(t);
    expect(find.text('⚡ The Lion service is not set up – from the app itself, now'), findsOneWidget);
    expect(find.textContaining('14-10-2026: 240 L in 4 entries.'), findsOneWidget);
    // Admin: which model answers – (3.48.0) no key on the server: it names the Claude key
    await tapK(t, 'ai-test');
    await net(t);
    expect(find.textContaining('No key on the server (ANTHROPIC_API_KEY for Claude).'), findsOneWidget);
    srv.aiOn = true;
    await tapK(t, 'ai-test');
    await net(t);
    // (3.48.0, Mechanical update-167) the server's Lion is Claude: the service named, each model with its time or what it said
    expect(find.textContaining('Service: Claude'), findsOneWidget);
    expect(find.textContaining('✓ claude-sonnet-5-5 – answered in 1.2 s'), findsOneWidget);
    expect(find.textContaining('✗ claude-haiku-5-5 – 529: Overloaded'), findsOneWidget);
    expect(find.textContaining('At least one model answers'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.15.0) Ask the app by voice: he speaks, it answers aloud, it listens again; "हो" saves the entry heard; 3 silences end the talk; 🔊 of an answer', (t) async {
    phone(t);
    forgetChat();
    final srv = FakeServer();
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    final heard = <String>['MH-25-AJ-2169 la 40 litre diesel de km 15280', 'हो', '', '', ''];
    final said = <List<String>>[];
    final oL = voice.listenOnce, oS = voice.sayAloud, oSL = voice.stopListening, oSS = voice.stopSaying;
    addTearDown(() {
      voice.listenOnce = oL;
      voice.sayAloud = oS;
      voice.stopListening = oSL;
      voice.stopSaying = oSS;
    });
    voice.listenOnce = (lang, h) async {
      expect(lang, 'mr', reason: 'he is heard in his help language');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final w = heard.isEmpty ? '' : heard.removeAt(0);
      h(w);
      return w;
    };
    voice.sayAloud = (text, lang) async => said.add([text, lang]);
    voice.stopListening = () async {};
    voice.stopSaying = () async {};
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapK(t, 'home-ask');
    await net(t);
    await tapK(t, 'ai-mic');
    for (var i = 0; i < 5; i++) {
      await net(t);
    }
    expect(srv.saved.single['qty'], 40, reason: '"हो" said: saved through the app\'s save');
    expect(srv.saved.single['kmReading'], 15280);
    expect(said.first, ['MH-25-AJ-2169 ला 40 लिटर diesel, Dispenser मधून, 14-10-2026 Day. Save करू का?', 'mr'], reason: 'the entry said aloud, asking for the yes');
    expect(said[1][0], startsWith('Save झाले ✔ Diesel Issue DI-000526 – MH-25-AJ-2169'));
    expect(heard, isEmpty);
    expect(find.byKey(const Key('ai-live')), findsNothing, reason: '3 silences: the talk ends');
    await t.tap(find.byIcon(Icons.volume_up_outlined).last);
    await net(t);
    expect(said.last[1], 'mr');
    expect(said.last[0], startsWith('Save झाले ✔'));
  });

  testWidgets('(3.16.0) Help for a red message – what is wrong and what to do (मराठी, English); "Ask the assistant about this"; the "?" of a page', (t) async {
    phone(t);
    forgetChat();
    addTearDown(() => helpPicked = null);
    final srv = FakeServer()..aiOn = true;
    srv.prefs['brief'] = false;
    srv.prefs['lang'] = 'mr'; // (20-11-2026) his written language is Marathi: the help opens in Marathi (the default is now English), then the test switches it to English and back
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t);
    await t.tap(find.byKey(const Key('rt-diesel'))); // (3.31.0) the reports are under Diesel (Overview first)
    await net(t);
    await t.scrollUntilVisible(find.text('Machinery Diesel Ledger'), 300, scrollable: find.ancestor(of: find.text('Daily Inward & Issue'), matching: find.byType(Scrollable)).first);
    await settle(t, 300);
    await t.tap(find.text('Machinery Diesel Ledger'));
    await net(t);
    await tapK(t, 'rep-go');
    await net(t);
    expect(find.text('Pick a machinery from Master.'), findsOneWidget);
    await tapK(t, 'fix-help');
    await net(t);
    expect(find.byKey(const Key('fix-sheet')), findsOneWidget);
    expect(find.text('मदत'), findsOneWidget, reason: 'his help language: Marathi');
    expect(find.textContaining('काय चुकले: '), findsWidgets);
    expect(find.textContaining('काय करायचे: '), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/46_fix_help.png'));
    await t.tap(find.byKey(const Key('help-lang-en')));
    await settle(t, 400);
    expect(find.textContaining('What is wrong: This machinery number / name is not in the Asset Master'), findsOneWidget);
    // Ask the assistant about this: the message and the page go to the Lion service
    srv.aiScript.add({'parts': [{'text': 'Pick the machinery from the list – type part of its number.'}], 'model': 'claude-sonnet-5-5'});
    await tapK(t, 'fix-ai');
    await net(t);
    await net(t);
    expect(find.byType(AssistantScreen), findsOneWidget);
    final asked = ((srv.aiAsked.single['contents'] as List).single as Map)['parts'] as List;
    expect((asked.single as Map)['text'], 'On the page "Machinery Diesel Ledger" I got this message: "Pick a machinery from Master.". What went wrong, and what should I do?');
    expect(find.textContaining('Pick the machinery from the list'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // the "?" of the page: what it is, and how its figures come
    await tapK(t, 'guide-rp-ledger');
    await net(t);
    expect(find.byKey(const Key('guide-sheet')), findsOneWidget);
    expect(find.text('About this page'), findsOneWidget);
    expect(find.textContaining('What it is: The diesel account of one machinery, fill by fill.'), findsOneWidget);
    await t.tap(find.byKey(const Key('help-lang-mr')));
    await settle(t, 400);
    expect(find.text('या page बद्दल'), findsOneWidget);
  }, tags: ['golden']);

  /* (3.17.0) The Super Admin's console of the whole system (the Portal's "Super Admin") in the app's own screens. */
  Future<FakeServer> openConsole(WidgetTester t) async {
    final srv = FakeServer()..superAdmin = true;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await tapK(t, 'me-super'); // (3.31.0) his role is also on Me now
    await net(t);
    return srv;
  }

  /// A choice of a row of choices (a role, a page): brought into view, then tapped.
  Future<void> tapIn(WidgetTester t, String key, String text) async {
    final f = find.descendant(of: find.byKey(Key(key)), matching: find.text(text));
    FocusManager.instance.primaryFocus?.unfocus();
    await seen(t, f);
    await settle(t, 400);
    await t.tap(f);
    await t.pump();
  }

  List<Map<String, dynamic>> saves(FakeServer srv) => srv.portalAdminSent.where((x) => x['action'] != 'overview').toList();

  testWidgets('(3.144.0, the Portal of 19-11-2026 – asked: "site hr admin nasel ok to user asel ani tyala pages wise access deta yawa") Super Admin – an HR User\'s pages of HR: Edit / View / No access each, saved in the Portal; an HR Admin: every page, nothing to give', (t) async {
    phone(t);
    final srv = FakeServer()..superAdmin = true;
    srv.prefs['brief'] = false;
    srv.saModules[2] = {'key': 'hr', 'name': 'HR', 'url': 'https://erp.test/hr', 'status': 'live', 'sort': 3};
    srv.saAccess.add({'email': 'amol@rcl.test', 'site': 'S1', 'module': 'hr', 'role': 'user', 'pages': {'leave': 'None'}});
    srv.saAccess.add({'email': 'ravi@rcl.test', 'site': 'S1', 'module': 'hr', 'role': 'admin', 'pages': null});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await tapK(t, 'me-super');
    await net(t);
    await tapK(t, 'sa-u-amol@rcl.test');
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('sa-pages-hr')), 250, scrollable: find.byType(Scrollable).first);
    await tapK(t, 'sa-pages-hr');
    await net(t);
    expect(find.textContaining('Pages in HR'), findsOneWidget);
    expect([for (final k in ['dashboard', 'employees', 'leave', 'reports']) find.byKey(Key('sa-hpg-$k')).evaluate().length], [1, 1, 1, 1]);
    expect(find.descendant(of: find.byKey(const Key('sa-hpg-reports')), matching: find.text('Edit')), findsNothing, reason: 'a page that only shows: View / No access');
    await tapIn(t, 'sa-hpg-employees', 'View');
    await t.pump();
    await tapK(t, 'sa-hpg-save');
    await net(t);
    expect(saves(srv).last, {'action': 'hrPagesSave', 'site': 'S1', 'email': 'amol@rcl.test', 'pages': {'dashboard': 'View', 'employees': 'View', 'leave': 'None', 'reports': 'View'}});
    expect(find.text('HR pages saved.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.17.0) Super Admin – Users & Access: each user\'s modules on a site; a role and a one-time password; a user added (a refusal in the Portal\'s words); his pages in Mechanical and the Store', (t) async {
    phone(t);
    final srv = await openConsole(t);
    expect(srv.calls, contains('admin:overview'));
    expect(find.byKey(const Key('sa-u-amol@rcl.test')), findsOneWidget);
    expect(find.byKey(const Key('sa-u-sujit@rcl.test')), findsNothing, reason: 'the Super Admin himself is not in the list');
    expect(find.text('2 users · 1 active'), findsOneWidget);
    expect(find.textContaining('must set password'), findsOneWidget);
    expect(find.text('Switched off'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/47_super_admin.png'));
    // Amol: the Store made Admin, a new one-time password – only the role that changed is sent
    await tapK(t, 'sa-u-amol@rcl.test');
    await net(t);
    expect(find.byKey(const Key('sa-pages-mechanical')), findsOneWidget);
    await tapIn(t, 'sa-role-store', 'Admin');
    await t.pump();
    await t.enterText(find.byKey(const Key('sa-u-pw')), 'Temp1234');
    await tapK(t, 'sa-u-save');
    await net(t);
    expect(saves(srv), [
      {'action': 'userSave', 'isNew': false, 'email': 'amol@rcl.test', 'name': 'Amol Patil', 'active': true, 'newPassword': 'Temp1234'},
      {'action': 'accessSet', 'email': 'amol@rcl.test', 'site': 'S1', 'module': 'store', 'role': 'admin'},
    ]);
    expect(find.text('Saved: amol@rcl.test – tell him the one-time password.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing, reason: 'back on the list');
    // a new user: a one-time password too short – the Portal\'s words, the screen stays; then added with Mechanical (User)
    await tapK(t, 'sa-u-new');
    await net(t);
    await t.enterText(find.byKey(const Key('sa-u-email')), 'Nitin@RCL.test');
    await t.enterText(find.byKey(const Key('sa-u-name')), 'Nitin Jadhav');
    await t.enterText(find.byKey(const Key('sa-u-pw')), 'abc');
    await tapIn(t, 'sa-role-mechanical', 'User');
    await t.pump();
    await tapK(t, 'sa-u-save');
    await net(t);
    expect(find.text('Give a one-time password of at least 6 characters – the user must change it at the first sign-in.'), findsOneWidget);
    expect(find.byKey(const Key('sa-u-email')), findsOneWidget);
    await t.enterText(find.byKey(const Key('sa-u-pw')), 'Start123');
    await tapK(t, 'sa-u-save');
    await net(t);
    expect(saves(srv).skip(3).toList(), [
      {'action': 'userSave', 'isNew': true, 'email': 'nitin@rcl.test', 'name': 'Nitin Jadhav', 'active': true, 'newPassword': 'Start123'},
      {'action': 'accessSet', 'email': 'nitin@rcl.test', 'site': 'S1', 'module': 'mechanical', 'role': 'user'},
    ]);
    expect(find.text('User added: nitin@rcl.test – tell him the one-time password.'), findsOneWidget);
    expect(find.byKey(const Key('sa-u-nitin@rcl.test')), findsOneWidget);
    // Amol's pages in Mechanical (kept in Mechanical): Log Book made Edit
    await tapK(t, 'sa-u-amol@rcl.test');
    await net(t);
    await tapK(t, 'sa-pages-mechanical');
    await net(t);
    expect(saves(srv).last, {'action': 'mechPages', 'site': 'S1'});
    expect(find.text('Diesel Issue'), findsOneWidget);
    await tapIn(t, 'sa-pg-log', 'Edit');
    await t.pump();
    // (3.64.0, Mechanical update-189) Diesel Issue – a page with a date: Admin (its entries of an earlier day); the Log Book here offers no Admin
    expect(find.descendant(of: find.byKey(const Key('sa-pg-log')), matching: find.text('Admin')), findsNothing);
    await tapIn(t, 'sa-pg-diesel', 'Admin');
    await t.pump();
    await tapK(t, 'sa-pg-save');
    await net(t);
    expect(saves(srv).last, {'action': 'mechPagesSave', 'site': 'S1', 'email': 'amol@rcl.test', 'perms': {'diesel': 'Admin', 'log': 'Edit', 'reports': 'None'}});
    expect(find.text('Pages saved in Mechanical.'), findsOneWidget);
    // the Store: he is its Admin now – every page; (3.55.0, the Store's step 2) only who approves and Store Purchase are given to him
    await tapK(t, 'sa-pages-store');
    await net(t);
    expect(find.textContaining('Store Admin has every page'), findsOneWidget);
    expect(find.byKey(const Key('sa-spg-items')), findsNothing, reason: 'an Admin has the pages');
    expect(find.byKey(const Key('sa-spg-purchase')), findsOneWidget);
    // (3.62.0, the Store's step 5) and who approves its purchase orders – the Portal's note says what it does (read at the top: 3.71.0's
    // longer note and more pages – scrolled to a page further down, the note is no longer built)
    expect(find.textContaining('Approves purchase orders: a PO of this site is taken in (GRN) only after one of them approves it'), findsOneWidget);
    await tapK(t, 'sa-spg-approve');
    await settle(t, 600);
    await t.tap(find.text('Level 2').last);
    await settle(t, 400);
    await tapIn(t, 'sa-spg-poapprove', 'Yes');
    await tapK(t, 'sa-spg-save');
    await net(t);
    // (3.71.0) and who verifies each work, who approves the GRN / the issues (not given: None)
    expect(saves(srv).last, {'action': 'storePagesSave', 'site': 'S1', 'email': 'amol@rcl.test', 'pages': {'vreq': 'None', 'approve': 'L2', 'purchase': 'None', 'vpo': 'None', 'poapprove': 'Yes', 'vgrn': 'None', 'agrn': 'None', 'viss': 'None', 'aiss': 'None'}});
    expect(find.text('Store pages saved.'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.70.0) Super Admin – Sites: a site\'s address and contact (the Store\'s papers – the PO\'s Shipping Address and Site Contact, a requirement\'s contact), saved with the site', (t) async {
    phone(t);
    final srv = await openConsole(t);
    await t.tap(find.byKey(const Key('sa-t-sites')));
    await net(t);
    await tapK(t, 'sa-st-S1');
    await net(t);
    for (final (k, v) in [('sa-st-addr', 'Site office, Valshind, NH 848'), ('sa-st-cname', 'Ramesh Patil'), ('sa-st-cphone', '98765 43210')]) {
      await seen(t, find.byKey(Key(k)));
      await t.enterText(find.byKey(Key(k)), v);
    }
    await settle(t, 300);
    await tapK(t, 'sa-st-save');
    await net(t);
    final x = saves(srv).lastWhere((y) => y['action'] == 'siteSave');
    expect([x['code'], x['address'], x['contact_name'], x['contact_phone']], ['S1', 'Site office, Valshind, NH 848', 'Ramesh Patil', '98765 43210']);
    expect(srv.saSites.firstWhere((y) => y['code'] == 'S1')['contact_name'], 'Ramesh Patil');
  });

  testWidgets('(3.71.0) Super Admin – Workflow: a site\'s Store – who verifies and approves each work (given in Users & Access), and once approved, Head Office Yes / No; saved – the Store told; before the Portal\'s step 6 said so', (t) async {
    phone(t);
    final srv = await openConsole(t);
    (srv.saAccess.firstWhere((a) => a['email'] == 'amol@rcl.test' && a['module'] == 'store'))['pages'] = {'dashboard': 'View', 'vreq': 'Yes', 'approve': 'L1', 'vgrn': 'Yes'};
    await tapK(t, 'sa-reload');
    await net(t);
    await tapK(t, 'sa-t-wf');
    await net(t);
    Finder inK(String k, String text) => find.descendant(of: find.byKey(Key(k)), matching: find.text(text));
    expect(inK('sa-wf-req', 'Verifies: Amol Patil'), findsOneWidget);
    expect(inK('sa-wf-req', 'Approves: Level 1: Amol Patil'), findsOneWidget);
    expect(inK('sa-wf-po', 'Verifies: nobody – no verification'), findsOneWidget);
    expect(inK('sa-wf-po', 'Approves: nobody – approved when made'), findsOneWidget);
    expect(inK('sa-wf-grn', 'Verifies: Amol Patil'), findsOneWidget);
    expect(inK('sa-wf-grn', 'Approves: nobody – no approval'), findsOneWidget);
    // not set yet: the requirements to Head Office, the GRNs and the issues stay at the site
    // (each card brought into view first – the list builds only what is near the screen)
    Future<List<bool>> sel() async {
      final r = <bool>[];
      for (final k in ['req', 'grn', 'iss']) {
        await reach(t, 'sa-wf-ho-$k', 'sa-wf');
        r.add(t.widget<SegmentedButton<bool>>(find.byKey(Key('sa-wf-ho-$k'))).selected.single);
      }
      return r;
    }
    expect(await sel(), [true, false, false]);
    await reach(t, 'sa-wf-ho-req', 'sa-wf');
    await tapIn(t, 'sa-wf-ho-req', 'No');
    await settle(t, 300);
    expect(inK('sa-wf-req', 'the site buys it itself (its Store Admin makes the PO)'), findsOneWidget);
    await reach(t, 'sa-wf-ho-grn', 'sa-wf');
    await tapIn(t, 'sa-wf-ho-grn', 'Yes');
    await settle(t, 300);
    expect(inK('sa-wf-grn', 'HO Purchase sees each bill (checked with its PO) and checks it'), findsOneWidget);
    await reach(t, 'sa-wf-save', 'sa-wf');
    await tapK(t, 'sa-wf-save');
    await net(t);
    expect(saves(srv).last, {'action': 'rulesSave', 'site': 'S1', 'ho': {'req': false, 'grn': true, 'iss': false}});
    expect(find.text('Saved – the Store of S1 is told.'), findsOneWidget);
    expect(srv.saHo['S1'], {'req': false, 'grn': true, 'iss': false});
    expect(await sel(), [false, true, false], reason: 'as saved (read again)');
    expect(srv.saAudit.first['action'], 'Workflow');
    await settle(t, 4200);
    // before the Portal's step 6: no Save – what to run said
    srv.portalStep6 = false;
    await tapK(t, 'sa-reload');
    await net(t);
    await t.drag(find.byKey(const Key('sa-wf')), const Offset(0, -2000));
    await settle(t, 400);
    expect(find.byKey(const Key('sa-wf-save')), findsNothing);
    expect(find.textContaining('The Head Office choices need the Portal\'s database step 6 first'), findsOneWidget);
  });

  testWidgets('(3.17.0) Super Admin – Sites: a site\'s diesel places; New site – the checklist until Ready (the SQL copied); a closed site deleted with its code typed', (t) async {
    phone(t);
    var copied = '';
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied = '${(c.arguments as Map)['text']}';
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final srv = await openConsole(t);
    await t.tap(find.byKey(const Key('sa-t-sites')));
    await net(t);
    expect(find.byKey(const Key('sa-st-K7')), findsOneWidget);
    await tapK(t, 'sa-st-S1');
    await net(t);
    expect(find.byKey(const Key('sa-st-del')), findsNothing, reason: 'an Active site is not deleted');
    await tapK(t, 'sa-st-places');
    await net(t);
    expect(saves(srv).last, {'action': 'placesGet', 'site': 'S1'});
    expect(find.text('Camp Pump'), findsOneWidget);
    expect(find.text('Stock now: 12,450.5 Ltr'), findsOneWidget);
    expect(find.byKey(const Key('pl-del-0')), findsNothing, reason: 'a place with entries stays');
    expect(find.byKey(const Key('pl-del-1')), findsOneWidget);
    await tapK(t, 'pl-add');
    await t.pump();
    await t.enterText(find.byKey(const Key('pl-name-2')), 'VTR Store');
    await t.enterText(find.byKey(const Key('pl-cap-2')), '5000');
    await tapK(t, 'pl-save');
    await net(t);
    expect(saves(srv).last, {
      'action': 'placesSave', 'site': 'S1',
      'places': [{'name': 'Camp Pump', 'cap': 18000}, {'name': 'MH12ZE1739', 'cap': 2650}, {'name': 'VTR Store', 'cap': 5000}],
    });
    expect(find.text('Diesel places of S1 saved: Camp Pump, MH12ZE1739, VTR Store.'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // (3.76.0, Mechanical update-203) Day & tank check: the hour the day starts; a tank check every N days (Rental 7, one machinery 3)
    await tapK(t, 'sa-st-rules');
    await net(t);
    expect(saves(srv).last, {'action': 'siteRulesGet', 'site': 'S1'});
    expect(find.text('Now for 0 of 2 machinery · not for: 1 no Tank Capacity.'), findsOneWidget);
    await tapK(t, 'sr-g-Rental-on');
    await tapK(t, 'sr-add');
    await settle(t, 300);
    await tapK(t, 'sr-m-0-no');
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169 · Tipper · Rental'));
    await settle(t, 800);
    await t.enterText(find.descendant(of: find.byKey(const Key('sr-m-0-days')), matching: find.byType(TextField)), '3');
    await tapK(t, 'sr-save');
    await net(t);
    expect(saves(srv).last, {
      'action': 'siteRulesSave', 'site': 'S1', 'dayStart': '06:00',
      'tank': {'groups': {'Own': '', 'Rental': '7', 'Hired': ''}, 'machines': [{'no': 'MH-25-AJ-2169', 'on': true, 'days': '3'}]},
    });
    expect(find.text('Day & tank check of S1 saved: the day starts at 06:00.'), findsOneWidget);
    expect(find.textContaining('On since 14-10-2026.'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // (3.213.0, Mechanical update-338) Modules: each module ON / OFF for the site – asked first; "still being made" is asked again by itself
    await tapK(t, 'sa-st-mods');
    await net(t);
    expect(saves(srv).last, {'action': 'siteModsGet', 'site': 'S1'});
    expect(find.text('Mechanical'), findsOneWidget);
    expect(find.text('HR'), findsOneWidget);
    await tapK(t, 'sm-hr');
    await settle(t, 600);
    expect(find.text('Switch OFF: HR?'), findsOneWidget);
    expect(find.textContaining('Nothing is deleted'), findsOneWidget);
    await t.tap(find.text('Switch OFF'));
    await net(t);
    expect(saves(srv).where((x) => x['action'] == 'siteModSet').last, {'action': 'siteModSet', 'site': 'S1', 'module': 'hr', 'on': false});
    expect(find.textContaining('HR is OFF for'), findsOneWidget);
    srv.siteModPending = true;
    await tapK(t, 'sm-store');
    await settle(t, 600);
    await t.tap(find.text('Switch OFF'));
    await t.pump(const Duration(milliseconds: 300));
    await net(t);
    await t.pump(const Duration(seconds: 3));
    await net(t);
    expect(saves(srv).where((x) => x['action'] == 'siteModSet' && x['module'] == 'store').length, 2, reason: 'asked again after "still being made"');
    expect(srv.siteMods['S1'], {'mechanical': true, 'store': false, 'hr': false});
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // New site: the key is not in Vercel yet → the tables are not there → Ready
    await tapK(t, 'sa-st-new');
    await net(t);
    await t.enterText(find.byKey(const Key('ns-code')), 'PN4');
    await t.enterText(find.byKey(const Key('ns-name')), 'Pune Ring Road');
    await t.enterText(find.byKey(const Key('ns-url')), 'https://abcdefghijklmnopqrst.supabase.co');
    await t.enterText(find.byKey(const Key('pl-name-0')), 'Camp Pump');
    await t.enterText(find.byKey(const Key('pl-cap-0')), '18000');
    await tapK(t, 'ns-check');
    await net(t);
    expect(saves(srv).last, {
      'action': 'siteSetup', 'code': 'PN4', 'name': 'Pune Ring Road', 'company': '', 'url': 'https://abcdefghijklmnopqrst.supabase.co', 'sheet': '',
      'places': [{'name': 'Camp Pump', 'cap': 18000}],
    });
    expect(find.textContaining('add SITE_PN4_KEY = this project'), findsOneWidget);
    expect(find.byKey(const Key('ns-keys')), findsOneWidget);
    srv.siteKey = true;
    await tapK(t, 'ns-check');
    await net(t);
    await tapK(t, 'ns-sql');
    await net(t);
    expect(copied, startsWith('-- Mechanical'));
    expect(find.textContaining('The SQL is copied ('), findsOneWidget);
    srv.siteTables = true;
    await tapK(t, 'ns-check');
    await net(t);
    expect(find.text('Site PN4 is ready.'), findsOneWidget);
    expect(find.textContaining('The site is Active.'), findsOneWidget);
    await seen(t, find.byKey(const Key('ns-step-ready')));
    await settle(t, 400);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/48_new_site.png'));
    await t.pageBack();
    await net(t);
    expect(find.byKey(const Key('sa-st-PN4')), findsOneWidget);
    // K7 is Closed: deleted with its code typed – its data stays in its own database
    await tapK(t, 'sa-st-K7');
    await net(t);
    await tapK(t, 'sa-st-del');
    await net(t);
    await t.enterText(find.byKey(const Key('note-box')), 'k7');
    await tapK(t, 'note-ok');
    await net(t);
    expect(saves(srv).last, {'action': 'siteDelete', 'code': 'K7', 'confirm': 'k7'});
    expect(find.text('Site K7 deleted. Its data stays in its own database.'), findsOneWidget);
    expect(find.byKey(const Key('sa-st-K7')), findsNothing);
  }, tags: ['golden']);

  testWidgets('(3.17.0) Super Admin – Companies, Modules, Activity; the Portal\'s refusals in its words; a sign-in that ended goes to the sign-in', (t) async {
    phone(t);
    final srv = await openConsole(t);
    await tapK(t, 'sa-t-companies'); // (3.71.0: six tabs now – brought into view first)
    await net(t);
    expect(find.byKey(const Key('sa-co-RACHANA')), findsOneWidget);
    await tapK(t, 'sa-co-new');
    await net(t);
    await t.enterText(find.byKey(const Key('co-name')), 'Mule Infra');
    await t.enterText(find.byKey(const Key('co-gstin')), '27ABC');
    await tapK(t, 'co-save');
    await net(t);
    expect(find.text('GST Number "27ABC" is not in the right format (15 characters, e.g. 27ABCDE1234F1Z5).'), findsOneWidget);
    await t.enterText(find.byKey(const Key('co-gstin')), '');
    await tapK(t, 'co-save');
    await net(t);
    expect(find.text('Company saved.'), findsOneWidget);
    expect(srv.saCompanies.map((c) => c['name']), contains('Mule Infra'));
    await tapK(t, 'sa-co-RACHANA');
    await net(t);
    expect(find.byKey(const Key('co-del')), findsNothing, reason: 'sites belong to it');
    await t.pageBack();
    await net(t);
    await tapK(t, 'sa-co-SKETCHLINE');
    await net(t);
    await tapK(t, 'co-del');
    await net(t);
    await t.tap(find.text('Delete').last);
    await net(t);
    expect(saves(srv).last, {'action': 'companyDelete', 'id': 'SKETCHLINE'});
    expect(find.text('Company deleted.'), findsOneWidget);
    // Modules: Mechanical is never deleted; HR (Off) – Live without a link is refused; deleted with its key typed
    await tapK(t, 'sa-t-modules'); // (3.71.0: six tabs now – brought into view first)
    await net(t);
    await tapK(t, 'sa-m-mechanical');
    await net(t);
    expect(find.byKey(const Key('m-del')), findsNothing);
    await t.pageBack();
    await net(t);
    await tapK(t, 'sa-m-hr');
    await net(t);
    await tapIn(t, 'm-status', 'Live');
    await t.pump();
    await tapK(t, 'm-save');
    await net(t);
    expect(find.text('A module can be Live only with its link.'), findsOneWidget);
    await tapK(t, 'm-del');
    await net(t);
    await t.enterText(find.byKey(const Key('note-box')), 'hr');
    await tapK(t, 'note-ok');
    await net(t);
    expect(saves(srv).last, {'action': 'moduleDelete', 'key': 'hr', 'confirm': 'hr'});
    expect(find.text('Module deleted.'), findsOneWidget);
    expect(find.byKey(const Key('sa-m-hr')), findsNothing);
    // Activity: the last 200
    await tapK(t, 'sa-t-audit'); // (3.71.0: six tabs now – brought into view first)
    await net(t);
    expect(srv.calls.where((c) => c == 'admin:audit').length, 1);
    expect(find.text('Signed in'), findsOneWidget);
    expect(find.text('sujit@rcl.test → amol@rcl.test'), findsOneWidget);
    // his sign-in on the Portal ended: back to the sign-in, with the Portal's words
    srv.portalSignedIn = false;
    await t.tap(find.byKey(const Key('sa-reload')));
    await net(t);
    expect(find.byKey(const Key('sa-users')), findsNothing);
    expect(find.textContaining('तुमचा login संपला आहे'), findsOneWidget);
  });

  // ---------------- (3.26.0) calls with the web ----------------
  /// A note of the web (Mechanical's rtcBeat_ gives it with the heartbeat).
  Map<String, dynamic> rtcNote(String id, String t, String from, String name, String call, Map<String, dynamic> d) =>
      {'id': id, 'n': 50, 'from': from, 'name': name, 't': t, 'call': call, 'd': jsonEncode(d), 'age': 200};

  testWidgets('(3.26.0) Calls with the web: Home → Call – who is at the app, missed calls; a video call to a web user rings, his web answers → his screen big, his face and mine at the side; chat; Back → the green bar; End', (t) async {
    phone(t);
    final kit = FakeKit();
    Session.callKit = () => kit;
    addTearDown(() => Session.callKit = null);
    final srv = FakeServer()..rtcMissed = [{'call': 'c0', 'from': 'u-office', 'name': 'Office Admin', 'at': DateTime(2026, 10, 14, 9, 5).millisecondsSinceEpoch, 'can': true}];
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    final rtc = s.rtc!;
    var clock = DateTime(2026, 10, 14, 10, 30).millisecondsSinceEpoch;
    rtc.now = () => clock;
    expect(srv.rtcBeats.first, isNull, reason: 'the first heartbeat: "just opened" – the rings still waiting come');
    await t.tap(find.byKey(const Key('home-menu'))); // (3.31.0) Call is in the menu (≡)
    await settle(t, 600);
    await t.tap(find.byKey(const Key('home-call')));
    await net(t);
    await settle(t, 1600);
    expect(srv.rtcSent.where((m) => m['t'] == 'who'), isNotEmpty, reason: '"who is at the app?" – as the web asks');
    expect(srv.rtcBeats, contains(40), reason: 'then the heartbeat says up to which note it has read');
    rtc.inbox({'r': 41, 'top': 41, 'm': [rtcNote('h1', 'here', 'u-mahesh', 'Mahesh Jadhav', '', {'busy': false, 'share': true, 'dev': 'dM'})]});
    clock += 6000;
    await settle(t, 1200);
    expect(t.widget<Text>(find.descendant(of: find.byKey(const Key('call-st-u-mahesh')), matching: find.byType(Text))).data, 'at the app now');
    expect(t.widget<Text>(find.descendant(of: find.byKey(const Key('call-st-u-office')), matching: find.byType(Text))).data, 'not at the app now – the ring waits a minute');
    expect(find.text('Missed calls'), findsOneWidget);
    expect(find.byKey(const Key('call-back-u-office')), findsOneWidget);
    await tapK(t, 'call-u-u-mahesh');
    await tapK(t, 'call-mode-video');
    await settle(t, 300);
    expect(find.text('Call Mahesh Jadhav'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/55_call_pick.png'));

    await t.tap(find.byKey(const Key('call-go')));
    await net(t);
    final ring = srv.rtcSent.lastWhere((m) => m['t'] == 'ring');
    expect(ring['to'], ['u-mahesh']);
    expect((ring['d'] as Map)['mode'], 'video');
    expect((ring['d'] as Map)['sdp'], 'v=0 app-offer');
    expect(find.byKey(const Key('call-status')), findsOneWidget, reason: 'the call\'s screen');
    expect(t.widget<Text>(find.descendant(of: find.byKey(const Key('call-status')), matching: find.byType(Text))).data, 'Ringing…');
    final pc = kit.pcs.single;
    // his web page answers; connected; he shows his screen and his camera
    rtc.inbox({'r': 42, 'top': 42, 'm': [rtcNote('a1', 'answer', 'u-mahesh', 'Mahesh Jadhav', rtc.call!.id, {'sdp': 'v=0 web-answer', 'todev': rtc.dev, 'dev': 'dM'})]});
    await net(t, 400);
    expect(pc.remotes.single, {'type': 'answer', 'sdp': 'v=0 web-answer'});
    pc.connect();
    pc.dc!.recv({'t': 'share', 'on': true, 'sid': 'S1', 'uid': 'u-mahesh', 'name': 'Mahesh Jadhav', 'ptr': false, 'kind': 'screen'});
    pc.picture('S1');
    pc.dc!.recv({'t': 'share', 'on': true, 'sid': 'face-1', 'uid': 'u-mahesh', 'name': 'Mahesh Jadhav', 'ptr': false, 'kind': 'cam', 'face': true});
    pc.picture('face-1');
    await settle(t, 600);
    expect(find.byKey(const ValueKey('fake-view-S1')), findsOneWidget, reason: 'his screen big');
    expect(find.byKey(const Key('call-face-face-1')), findsOneWidget, reason: 'his face at the side');
    expect(find.byKey(const Key('call-face-me')), findsOneWidget, reason: 'mine ("You")');
    expect(find.text('Screen of Mahesh Jadhav'), findsOneWidget);
    expect(t.widget<Text>(find.descendant(of: find.byKey(const Key('call-status')), matching: find.byType(Text))).data, '00:00 · direct connection');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/57_call.png'));

    // chat
    await t.tap(find.byKey(const Key('call-chat')));
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('chat-txt')), 'Can you see the dispenser?');
    await t.tap(find.byKey(const Key('chat-send')));
    await settle(t, 300);
    expect(pc.dc!.of('chat').single['txt'], 'Can you see the dispenser?');
    expect(find.text('Can you see the dispenser?'), findsOneWidget);
    Navigator.of(t.element(find.byKey(const Key('chat-txt')))).pop();
    await settle(t, 600);
    // Back: the call goes on – the green bar over the app
    await t.tap(find.byKey(const Key('call-min')));
    await settle(t, 800);
    expect(find.byKey(const Key('call-bar')), findsOneWidget);
    expect(find.byKey(const Key('call-status')), findsNothing);
    await t.tap(find.byKey(const Key('call-bar')));
    await settle(t, 800);
    expect(find.byKey(const Key('call-status')), findsOneWidget, reason: 'the bar goes back to the call');
    await t.tap(find.byKey(const Key('call-end')));
    await net(t);
    expect(rtc.call, isNull);
    expect(pc.dc!.of('bye').single, {'t': 'bye', 'end': true});
    expect(srv.rtcSent.where((m) => m['t'] == 'end').single['to'], ['u-mahesh'], reason: 'one line for the Activity Log');
    expect(find.byKey(const Key('call-status')), findsNothing);
    expect(find.byKey(const Key('call-bar')), findsNothing);
    expect(kit.keeps.last, 'off');
  }, tags: ['golden']);

  testWidgets('(3.26.0) A call of the web comes in: its own screen over the app (the ringtone) → Accept → the answer to the web page that rang → Back → the green bar; the web ends it', (t) async {
    phone(t);
    final kit = FakeKit();
    Session.callKit = () => kit;
    addTearDown(() => Session.callKit = null);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    final rtc = s.rtc!;
    rtc.inbox({'r': 41, 'top': 41, 'm': [rtcNote('r1', 'ring', 'u-office', 'Office Admin', 'cW1', {'sdp': 'v=0 web-offer', 'people': ['Sujit Mule'], 'mode': 'screen', 'dev': 'dO'})]});
    await settle(t, 900);
    expect(kit.rings, [true]);
    expect(t.widget<Text>(find.descendant(of: find.byKey(const Key('ring-name')), matching: find.byType(Text))).data, 'Office Admin');
    expect(find.text('wants to show you a screen'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/56_ring.png'));
    await t.tap(find.byKey(const Key('ring-accept')));
    await net(t);
    expect(kit.rings.last, false);
    final ans = srv.rtcSent.lastWhere((m) => m['t'] == 'answer');
    expect(ans['to'], ['u-office']);
    expect((ans['d'] as Map)['todev'], 'dO');
    expect((ans['d'] as Map)['sdp'], 'v=0 app-answer');
    expect(find.byKey(const Key('ring-name')), findsNothing);
    final pc = kit.pcs.single;
    expect(pc.remotes.first, {'type': 'offer', 'sdp': 'v=0 web-offer'});
    pc.connect(channelFromOther: true);
    await settle(t, 400);
    expect(find.text('Leave'), findsOneWidget, reason: 'a guest leaves; the host ends');
    await t.tap(find.byKey(const Key('call-min')));
    await settle(t, 800);
    expect(find.byKey(const Key('call-bar')), findsOneWidget);
    await t.tap(find.byKey(const Key('call-bar-mic')));
    await settle(t, 300);
    expect(rtc.call!.micOn, false, reason: 'mute from the bar');
    pc.dc!.recv({'t': 'bye', 'end': true});
    await settle(t, 800);
    expect(rtc.call, isNull);
    expect(find.byKey(const Key('call-bar')), findsNothing);
    expect(find.text('Office Admin ended the call.'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.26.0) A call declined with a short reply; one the caller stopped is missed – the number on the call button', (t) async {
    phone(t);
    final kit = FakeKit();
    Session.callKit = () => kit;
    addTearDown(() => Session.callKit = null);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    final rtc = s.rtc!;
    rtc.inbox({'r': 41, 'top': 41, 'm': [rtcNote('r1', 'ring', 'u-mahesh', 'Mahesh Jadhav', 'cW2', {'sdp': 'v=0', 'mode': 'voice', 'dev': 'dM'})]});
    await settle(t, 900);
    expect(find.text('Voice call'), findsOneWidget);
    await t.tap(find.byKey(const Key('ring-reply')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('ring-reply-3')));
    await net(t);
    final dec = srv.rtcSent.lastWhere((m) => m['t'] == 'decline');
    expect((dec['d'] as Map)['reply'], 3);
    expect((dec['d'] as Map)['todev'], 'dM');
    expect(find.text('Sent to Mahesh Jadhav: "Please call me on the phone."'), findsOneWidget);
    expect(find.byKey(const Key('ring-name')), findsNothing);
    rtc.inbox({'r': 42, 'top': 42, 'm': [rtcNote('r2', 'ring', 'u-mahesh', 'Mahesh Jadhav', 'cW3', {'sdp': 'v=0', 'mode': 'video', 'dev': 'dM'})]});
    await settle(t, 600);
    rtc.inbox({'r': 43, 'top': 43, 'm': [rtcNote('x2', 'cancel', 'u-mahesh', 'Mahesh Jadhav', 'cW3', {'dev': 'dM'})]});
    await settle(t, 900);
    expect(find.byKey(const Key('ring-name')), findsNothing);
    expect(find.text('Missed call from Mahesh Jadhav.'), findsOneWidget);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('1')), findsWidgets);
  });

  // (3.92.0 – Mechanical update-217, asked 09-11-2026: "user online asla ki bas zal call lawta yeil mgg to kuthe pn aso") a user of another site
  testWidgets('(3.92.0) Call: a user of another site ("Kiran Far (18B)") is on the list once he is at the app – and is called as any other', (t) async {
    phone(t);
    final kit = FakeKit();
    Session.callKit = () => kit;
    addTearDown(() => Session.callKit = null);
    final srv = FakeServer()..rtcPeople.add({'uid': 'u-kiran', 'name': 'Kiran Far (18B)', 'admin': false, 'far': true, 'site': '18B'});
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    final rtc = s.rtc!;
    var clock = DateTime(2026, 10, 14, 10, 30).millisecondsSinceEpoch;
    rtc.now = () => clock;
    await t.tap(find.byKey(const Key('home-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('home-call')));
    await net(t);
    await settle(t, 1600);
    expect(rtc.users.firstWhere((u) => u.uid == 'u-kiran').far, true);
    expect(find.byKey(const Key('call-u-u-kiran')), findsNothing, reason: 'not at the app: not on the list');
    expect(find.byKey(const Key('call-u-u-office')), findsOneWidget, reason: 'his own site\'s people: as before');
    expect(find.text('Users of the other sites are shown here while they are at the app.'), findsOneWidget);
    rtc.inbox({'r': 41, 'top': 41, 'm': [rtcNote('h2', 'here', 'u-kiran', 'Kiran Far (18B)', '', {'busy': false, 'share': false, 'dev': 'dK'})]});
    clock += 3000;
    await settle(t, 1200);
    expect(find.byKey(const Key('call-u-u-kiran')), findsOneWidget);
    expect(t.widget<Text>(find.descendant(of: find.byKey(const Key('call-st-u-kiran')), matching: find.byType(Text))).data, 'at the app now');
    await tapK(t, 'call-u-u-kiran');
    await settle(t, 300);
    expect(find.text('Call Kiran Far (18B)'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/55b_call_far.png'));
    await t.tap(find.byKey(const Key('call-go')));
    await net(t);
    expect(srv.rtcSent.lastWhere((m) => m['t'] == 'ring')['to'], ['u-kiran']);
    rtc.end(quiet: true);
    await settle(t, 600);
  }, tags: ['golden']);

  // (3.93.0, rcl-engineering "Engineering 2A", asked 09-11-2026: "aple app la banwayla chalu kr … enginnering modual") the app's own Engineering screens
  testWidgets('(3.93.0) Engineering: Home → Engineering – RFI (asked, the IE\'s answer), Hindrances (added), PPC; a User: no IE\'s answer, no PPC', (t) async {
    phone(t);
    final srv = FakeServer()..engSite = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await toSiteHome(t); // (3.174.0) the Engineering opens from its tile on the site home
    await seen(t, find.text('Engineering'));
    await settle(t, 400);
    await t.tap(find.text('Engineering'));
    await net(t);
    expect(find.byKey(const Key('eng-home')), findsOneWidget);
    expect(find.textContaining('1 waiting for the IE'), findsOneWidget);
    expect(find.textContaining('1 still on'), findsOneWidget);
    expect(find.byKey(const Key('eng-ppc')), findsOneWidget, reason: 'the Admin: PPC');
    expect([for (final x in srv.engSent) x['fn'] ?? x['action']].take(4).toList(), ['sso', 'init', 'rfiList', 'hindList'], reason: 'its own sign-in (a ticket of the Portal), then the same actions as the web');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9t_eng_home.png'));
    // ---- RFI: the waiting ones, then all; one asked here; the IE's answer recorded
    await t.tap(find.byKey(const Key('eng-rfi')));
    await net(t);
    expect(find.byKey(const Key('erf-row-RFI-0002')), findsOneWidget);
    expect(find.byKey(const Key('erf-row-RFI-0001')), findsNothing, reason: 'Waiting only');
    await t.tap(find.byKey(const Key('erf-st-')));
    await net(t);
    expect(find.byKey(const Key('erf-row-RFI-0001')), findsOneWidget);
    expect(find.textContaining('IE: 11-10-2026 · Mr IE · RFI/18B/42'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9u_eng_rfi.png'));
    await t.tap(find.byKey(const Key('erf-new')));
    await net(t);
    expect(find.byKey(const Key('erf-form')), findsOneWidget);
    await t.tap(find.byKey(const Key('erf-save')));
    await net(t);
    expect(find.textContaining('give the chainage from and to'), findsOneWidget, reason: 'the server\'s refusal, said on the form');
    await t.enterText(find.descendant(of: find.byKey(const Key('erf-from')), matching: find.byType(TextField)), '40+400');
    await t.enterText(find.descendant(of: find.byKey(const Key('erf-to')), matching: find.byType(TextField)), '40+500');
    await t.enterText(find.descendant(of: find.byKey(const Key('erf-note')), matching: find.byType(TextField)), 'ready for the IE');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9v_eng_rfi_ask.png'));
    await t.tap(find.byKey(const Key('erf-save')));
    await net(t);
    final asked = srv.engSent.lastWhere((x) => x['action'] == 'rfiSave');
    expect([asked['day'], asked['work'], asked['layer'], asked['side'], asked['from'], asked['to'], asked['note']], ['2026-10-14', 'W-001', 'L1', 'LHS', '40+400', '40+500', 'ready for the IE']);
    expect(find.byKey(const Key('erf-row-RFI-0003')), findsOneWidget, reason: 'back on the list');
    await t.tap(find.byKey(const Key('erf-dec-RFI-0002')));
    await net(t);
    await t.enterText(find.descendant(of: find.byKey(const Key('erd-name')), matching: find.byType(TextField)), 'Mr IE');
    await t.tap(find.byKey(const Key('erd-save')));
    await net(t);
    final dec = srv.engSent.lastWhere((x) => x['action'] == 'rfiDecide');
    expect([dec['no'], dec['ver'], dec['status'], dec['ie_day'], dec['ie_name']], ['RFI-0002', 1, 'Approved', '2026-10-14', 'Mr IE']);
    expect(srv.engRfi.firstWhere((x) => x['no'] == 'RFI-0002')['status'], 'Approved');
    await t.pageBack();
    await net(t);
    // ---- Hindrances: the list; one added
    await t.tap(find.byKey(const Key('eng-hind')));
    await net(t);
    expect(find.byKey(const Key('ehd-row-H-0001')), findsOneWidget);
    expect(find.text('Land not handed over'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9w_eng_hindrances.png'));
    await t.tap(find.byKey(const Key('ehd-new')));
    await net(t);
    await t.enterText(find.descendant(of: find.byKey(const Key('ehd-kind')), matching: find.byType(TextField)), 'Utility shifting');
    await t.enterText(find.descendant(of: find.byKey(const Key('ehd-cf')), matching: find.byType(TextField)), '44+000');
    await t.enterText(find.descendant(of: find.byKey(const Key('ehd-ct')), matching: find.byType(TextField)), '44+200');
    await seen(t, find.byKey(const Key('ehd-w-W-002')));
    await t.tap(find.byKey(const Key('ehd-w-W-002')));
    await settle(t, 300);
    await seen(t, find.byKey(const Key('ehd-save')));
    await t.tap(find.byKey(const Key('ehd-save')));
    await net(t);
    final h = srv.engSent.lastWhere((x) => x['action'] == 'hindSave');
    expect([h['from_day'], h['to_day'], h['ch_from'], h['ch_to'], h['works'], h['kind']], ['2026-10-14', '', '44+000', '44+200', ['W-002'], 'Utility shifting']);
    expect(find.byKey(const Key('ehd-row-H-0002')), findsOneWidget);
    await t.pageBack();
    await net(t);
    // ---- PPC
    await t.tap(find.byKey(const Key('eng-ppc')));
    await net(t);
    expect(find.text('71%'), findsOneWidget);
    expect(find.textContaining('17 of 24 plan lines done as planned'), findsOneWidget);
    expect(find.text('Water tanker late · Engineer One'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_eng_ppc.png'));
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- a User: no PPC; no "IE's answer"
    srv.engRole = 'user';
    await t.tap(find.text('Engineering'));
    await net(t);
    expect(find.byKey(const Key('eng-ppc')), findsNothing);
    await t.tap(find.byKey(const Key('eng-rfi')));
    await net(t);
    expect(find.byKey(const Key('erf-row-RFI-0003')), findsOneWidget);
    expect(find.byKey(const Key('erf-dec-RFI-0003')), findsNothing);
  }, tags: ['golden']);

  // (3.94.0, rcl-purchase "Purchase Phase 1", asked 09-11-2026: "ek sath enginnering modual purchase modual banwayla surwat kr") the app's own Purchase screens
  testWidgets('(3.94.0) Purchase: Inbox → enquiry (2 suppliers) → sent → a quotation; a CS approved from "Waiting for my approval"; a supplier added, one blocked; the CS limit (Super Admin); a User', (t) async {
    phone(t);
    final srv = FakeServer()..purSite = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    Future<void> openPurchase() async {
      await toSiteHome(t); // (3.174.0) the Purchase opens from its tile on the site home
      await seen(t, find.text('Purchase'));
      await settle(t, 400);
      await t.tap(find.text('Purchase'));
      await net(t);
    }

    Future<void> card(String key) async {
      // (a long screen builds what is near the view only: scrolled to it first)
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await seen(t, find.byKey(Key(key)));
      await settle(t, 300);
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    Future<void> type(String key, String v) => t.enterText(find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)), v);
    await openPurchase();
    expect(find.byKey(const Key('pur-inbox')), findsOneWidget);
    expect(find.byKey(const Key('pur-approve')), findsOneWidget, reason: 'a Purchase Admin: Waiting for my approval');
    expect(find.byKey(const Key('pur-settings')), findsNothing, reason: 'the CS limit: the Super Admin only');
    expect([for (final x in srv.purSent) x['fn'] ?? x['action']], ['sso'], reason: 'the cards ask nothing until opened');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_pur_home.png'));
    // ---- the Inbox: a line already in an enquiry cannot be ticked; two free lines (two sites) → a new enquiry with two suppliers
    await card('pur-inbox');
    expect(find.text('RFQ-0001 · Quotes in'), findsWidgets, reason: 'a line already in an enquiry: shown with it');
    await t.tap(find.byKey(const Key('pin-S1:7:1')));
    await settle(t, 300);
    expect(find.byKey(const Key('pin-make')), findsNothing, reason: 'the taken line is not ticked');
    await t.tap(find.byKey(const Key('pin-S1:7:2')));
    await settle(t, 300);
    await seen(t, find.byKey(const Key('pin-T2:3:1')));
    await t.tap(find.byKey(const Key('pin-T2:3:1')));
    await settle(t, 300);
    expect(find.text('2 lines ticked'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_pur_inbox.png'));
    await t.tap(find.byKey(const Key('pin-make')));
    await net(t);
    expect(find.byKey(const Key('prf-form')), findsOneWidget);
    expect(find.byKey(const Key('prf-v-3')), findsNothing, reason: 'a Blocked supplier is not asked');
    await card('prf-v-1');
    await card('prf-v-2');
    await card('prf-save');
    final made = srv.purSent.lastWhere((x) => x['action'] == 'rfqSave');
    expect(made['lines'], [{'site': 'S1', 'req_no': 7, 'req_line': 2, 'qty': '40'}, {'site': 'T2', 'req_no': 3, 'req_line': 1, 'qty': '4'}]);
    expect([made['date'], made['need_by'], made['vendors']], ['2026-10-14', '2026-10-18', [1, 2]], reason: 'the earliest need-by of its lines');
    expect(find.byKey(const Key('prv-view')), findsOneWidget, reason: 'the new enquiry opened');
    // ---- marked as sent; Asha's quotation typed as she gave it
    await card('prv-send');
    await t.tap(find.text('Mark as sent').last);
    await net(t);
    expect([srv.purRfqs.last['no'], srv.purRfqs.last['status']], [2, 'Sent']);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9za_pur_rfq.png'));
    await card('prv-q-1');
    expect(find.byKey(const Key('pqf-form')), findsOneWidget);
    await type('pqf-rate-1', '120');
    await type('pqf-gst-1', '18');
    await type('pqf-rate-2', '850');
    await type('pqf-disc-2', '5');
    await seen(t, find.byKey(const Key('pqf-fr')));
    await type('pqf-fr', '300');
    await settle(t, 300);
    await seen(t, find.byKey(const Key('pqf-sum')));
    expect(find.text('₹8,330.00 without GST'), findsOneWidget, reason: '40 × 120 + 4 × 850 less 5 % + freight 300');
    expect(find.text('GST beside: ₹864.00'), findsOneWidget);
    await card('pqf-save');
    final qs = srv.purSent.lastWhere((x) => x['action'] == 'quoteSave');
    expect([qs['rfq'], qs['vendor'], qs['freight'], (qs['lines'] as List).first, (qs['lines'] as List).last], [2, 1, '300', {'line': 1, 'rate': '120', 'disc': '', 'gst': '18', 'days': ''}, {'line': 2, 'rate': '850', 'disc': '5', 'gst': '', 'days': ''}]);
    expect(find.byKey(const Key('prv-view')), findsOneWidget, reason: 'back on the enquiry');
    expect(find.textContaining('Quotation entered'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- Waiting for my approval → CS-0001 (Purchase One's, up to the limit): approved
    await card('pur-approve');
    expect(find.byKey(const Key('pap-row-1')), findsOneWidget);
    await card('pap-row-1');
    expect(find.byKey(const Key('pcs-view')), findsOneWidget);
    expect(find.textContaining('a Purchase Admin of S1'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pcs-c-1-1'), skipOffstage: false), matching: find.text('L1', skipOffstage: false), skipOffstage: false), findsOneWidget, reason: 'L1 marked: line 1 – Asha');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9zb_pur_cs.png'));
    await card('pcs-ok');
    await t.tap(find.text('Approve').last);
    await net(t);
    final dec = srv.purSent.lastWhere((x) => x['action'] == 'csDecide');
    expect([dec['no'], dec['version'], dec['act']], [1, 2, 'approve']);
    expect(srv.purCs[1]!['status'], 'Approved');
    expect(find.byKey(const Key('pcs-ok')), findsNothing, reason: 'decided once');
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- Suppliers: one added (his PAN from the GST no.), Asha blocked with a reason
    await card('pur-vendors');
    expect(find.byKey(const Key('pvn-row-3')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9zc_pur_suppliers.png'));
    await t.tap(find.byKey(const Key('pvn-new')));
    await net(t);
    await type('pvf-name', 'Deepak Cement');
    await type('pvf-gst', '27PQRST6789K1Z2');
    await type('pvf-phone', '9890011122');
    await type('pvf-sup', 'Cement, Sand');
    await card('pvf-save');
    final vs = srv.purSent.lastWhere((x) => x['action'] == 'vendorSave');
    expect([vs['name'], vs['gstin'], vs['pan'], vs['supplies']], ['Deepak Cement', '27PQRST6789K1Z2', 'PQRST6789K', 'Cement, Sand']);
    expect([srv.purVendors.length, find.byKey(const Key('pvf-form')).evaluate().isEmpty], [4, true], reason: 'saved; back on the list');
    await card('pvn-st-1');
    await t.enterText(find.byKey(const Key('note-box')), 'Wrong bills');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    final st = srv.purSent.lastWhere((x) => x['action'] == 'vendorStatus');
    expect([st['id'], st['ver'], st['status'], st['why']], [1, 1, 'Blocked', 'Wrong bills']);
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- the Super Admin: the CS limit
    srv.purRole = 'super';
    await openPurchase();
    await card('pur-settings');
    expect(find.text('₹2,00,000.00'), findsOneWidget);
    await type('pse-lim', '250000');
    await card('pse-save');
    expect(srv.purSent.lastWhere((x) => x['action'] == 'settingsSave')['limit'], '250000');
    expect(find.text('₹2,50,000.00'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- a Purchase User: no approval, no limit
    srv.purRole = 'user';
    await openPurchase();
    expect(find.byKey(const Key('pur-inbox')), findsOneWidget);
    expect(find.byKey(const Key('pur-approve')), findsNothing);
    expect(find.byKey(const Key('pur-settings')), findsNothing);
  }, tags: ['golden']);

  // ---------------- (3.27.0) the app lock – (3.127.0) the person's own choice ----------------
  /// (3.127.0) a lock with [how] already chosen by Sujit, locked (the app opened again)
  Future<AppLock> lockWith(WidgetTester t, FakeGate g, String how, [String code = '']) async {
    final lock = AppLock(g, keep: MemoryKeep());
    await t.runAsync(lock.open);
    lock.user = 'sujit@rcl.test';
    await t.runAsync(() => lock.choose(how, code));
    lock.locked = true;
    return lock;
  }

  Future<void> pinIn(WidgetTester t, String pin, [String pre = 'lock-key']) async {
    for (final d in pin.split('')) {
      await t.tap(find.byKey(Key('$pre-$d')));
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(t, 600);
  }

  testWidgets('(3.127.0) The app lock is OFF by itself: Home at once, nothing about a screen lock; My settings → App lock → PIN typed twice; a minute away → the light lock (the lion, the name, its line, his name); a wrong PIN said; the right one opens', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    final g = FakeGate();
    final lock = AppLock(g, keep: MemoryKeep());
    await t.runAsync(lock.open);
    var now = DateTime(2026, 11, 15, 10, 30);
    lock.clock = () => now;
    await t.pumpWidget(RclApp(session: s, lock: lock));
    await net(t);
    expect(find.byKey(const Key('lock-screen')), findsNothing, reason: 'off unless he turns it on');
    expect(g.asked, 0);
    expect(find.textContaining('screen lock'), findsNothing, reason: 'nobody is told to set the phone\'s screen lock');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 5));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(t, 600);
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    // My settings → App lock: Off → on → PIN
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await t.tap(find.text('My settings'));
    await net(t);
    await t.scrollUntilVisible(find.text('App lock'), 150, scrollable: find.byType(Scrollable).last);
    expect(find.text('Off'), findsWidgets);
    await t.tap(find.text('App lock'));
    await net(t);
    expect(find.byKey(const Key('al-pin')), findsNothing, reason: 'nothing to choose while it is off');
    await t.tap(find.byKey(const Key('al-on')));
    await settle(t, 400);
    for (final k in ['al-pin', 'al-password', 'al-finger', 'al-face']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/58_applock_settings.png'));
    await t.tap(find.byKey(const Key('al-pin')));
    await net(t);
    await pinIn(t, '4826', 'set-key');
    expect(find.text('Type the same PIN again'), findsOneWidget);
    await pinIn(t, '4827', 'set-key');
    expect(find.text('The two PINs are not the same – type it again.'), findsOneWidget);
    await pinIn(t, '4826', 'set-key');
    await pinIn(t, '4826', 'set-key');
    await net(t);
    expect(lock.choice?.how, 'pin');
    expect(find.byKey(const Key('al-change')), findsOneWidget, reason: 'Change PIN');
    expect(g.asked, 0, reason: 'a PIN: the phone is not asked');
    // a minute away: the light lock with the PIN pad
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 2));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(t, 600);
    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('lock-screen')), matching: find.text('SKETCHLINE')), findsOneWidget, reason: 'the product\'s name – (3.219.0) in capitals, the approved wordmark');
    expect(find.byKey(const Key('lock-line')), findsOneWidget, reason: 'the line of the Portal\'s Branding under the name');
    expect(find.byKey(const Key('lock-mark')), findsOneWidget);
    expect(find.text('Sujit Mule'), findsWidgets);
    expect(find.text('Sketchline is locked'), findsNothing, reason: 'the approved design: no such words');
    // (3.127.1) the whole screen: the PIN pad in the middle (it stood at the left – as wide as the button)
    final mid = t.getSize(find.byKey(const Key('lock-screen'))).width / 2;
    expect(t.getCenter(find.byKey(const Key('lock-key-5'))).dx, moreOrLessEquals(mid, epsilon: 1));
    expect(t.getCenter(find.byKey(const Key('lock-mark'))).dx, moreOrLessEquals(mid, epsilon: 1));
    await pinIn(t, '1111');
    expect(find.text('Wrong PIN.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/58_lock_pin.png'));
    await pinIn(t, '4826');
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    expect(g.asked, 0);
  }, tags: ['golden']);

  testWidgets('(3.127.0) His own password on the lock; "Forgot password?" → asked on the screen → signed out, the one he forgot is gone', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    final g = FakeGate(), lock = await lockWith(t, g, 'password', 'site-48');
    await t.pumpWidget(RclApp(session: s, lock: lock));
    await net(t);
    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    expect(find.byKey(const Key('lock-key-1')), findsNothing, reason: 'a password, not the PIN pad');
    expect(t.getCenter(find.byKey(const Key('lock-open'))).dx, moreOrLessEquals(t.getSize(find.byKey(const Key('lock-screen'))).width / 2, epsilon: 1));
    await t.enterText(find.byKey(const Key('lock-pass')), 'site-47');
    await t.tap(find.byKey(const Key('lock-open')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(t, 400);
    expect(find.text('Wrong password.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/58_lock_password.png'));
    await t.enterText(find.byKey(const Key('lock-pass')), 'site-48');
    await t.tap(find.byKey(const Key('lock-open')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(t, 400);
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    // locked again; he forgot it
    lock.lockNow();
    await settle(t, 400);
    await t.tap(find.byKey(const Key('lock-forgot')));
    await settle(t, 300);
    expect(find.text('Sign in again with your Sketchline password?'), findsOneWidget);
    await t.tap(find.byKey(const Key('lock-out-yes')));
    await net(t);
    expect(s.stage, Stage.signedOut);
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    lock.user = 'sujit@rcl.test';
    expect(lock.choice, null, reason: 'the password he forgot is gone – he sets a new one after the sign-in');
  }, tags: ['golden']);

  testWidgets('(3.127.0) Fingerprint only: the phone\'s own popup comes by itself (not the phone\'s PIN); closed → Unlock and "Use password instead" – nothing of our own fingerprint; 5 wrong PINs → signed out', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    final g = FakeGate()..answers.add(const LockAnswer(LockOutcome.no)), lock = await lockWith(t, g, 'finger');
    await t.pumpWidget(RclApp(session: s, lock: lock));
    await net(t);
    expect(g.asked, 1, reason: 'the popup by itself');
    expect(g.reason, 'Unlock Sketchline');
    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    expect(find.byKey(const Key('lock-unlock')), findsOneWidget);
    expect(find.text('Use password instead'), findsOneWidget);
    expect(find.byIcon(Icons.fingerprint_outlined), findsNothing, reason: 'the phone shows its own');
    final mid = t.getSize(find.byKey(const Key('lock-screen'))).width / 2;
    expect(t.getCenter(find.byKey(const Key('lock-unlock'))).dx, moreOrLessEquals(mid, epsilon: 1), reason: '(3.127.1) the whole screen, not the left of it');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/58_lock_finger.png'));
    await t.tap(find.byKey(const Key('lock-unlock')));
    await net(t);
    expect(g.asked, 2);
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    // "Use password instead": signed out, his choice stays
    lock.lockNow();
    g.answers.add(const LockAnswer(LockOutcome.no));
    await net(t);
    await t.tap(find.byKey(const Key('lock-forgot')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('lock-out-yes')));
    await net(t);
    expect(s.stage, Stage.signedOut);
    lock.user = 'sujit@rcl.test';
    expect(lock.choice?.how, 'finger', reason: 'the fingerprint stays his choice');
    // 5 wrong PINs: he signs in again
    final s2 = await ready(t, FakeServer()), lock2 = await lockWith(t, FakeGate(), 'pin', '4826');
    await t.pumpWidget(RclApp(session: s2, lock: lock2));
    await net(t);
    for (var i = 0; i < 5; i++) {
      await pinIn(t, '0000');
    }
    await net(t);
    expect(s2.stage, Stage.signedOut);
    expect(find.byKey(const Key('lock-screen')), findsNothing);
  }, tags: ['golden']);

  testWidgets('(3.127.0) App lock on an iPhone with Face ID: "Fingerprint only" is grey (not set on this phone); Face only → the phone asks once → chosen', (t) async {
    phone(t);
    final g = FakeGate()..can = {'face'};
    final lock = AppLock(g, keep: MemoryKeep());
    await t.runAsync(lock.open);
    lock.user = 'sujit@rcl.test';
    await t.pumpWidget(MaterialApp(home: AppLockScreen(lock: lock)));
    await net(t);
    await t.tap(find.byKey(const Key('al-on')));
    await settle(t, 400);
    expect(find.text('Not set on this phone'), findsOneWidget, reason: 'only the fingerprint');
    await t.tap(find.byKey(const Key('al-finger')));
    await settle(t, 300);
    expect([g.asked, lock.choice], [0, null], reason: 'grey: nothing happens');
    await t.tap(find.byKey(const Key('al-face')));
    await net(t);
    expect(g.asked, 1);
    expect(lock.choice?.how, 'face');
    // turned off again
    await t.tap(find.byKey(const Key('al-on')));
    await net(t);
    expect(lock.choice, null);
    await settle(t, 3500); // (the message goes)
  });

  testWidgets('(3.127.0) Home shows only the client – its mark and its name, no lion; ≡ the menu: the lion, Sketchline and its line', (t) async {
    phone(t);
    final s = await ready(t, FakeServer());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('home-client')), findsOneWidget);
    expect(find.byKey(const Key('home-company')), findsOneWidget);
    expect(find.byKey(const Key('home-product')), findsNothing, reason: 'the lion is in the menu');
    await t.tap(find.byKey(const Key('home-menu')));
    await settle(t, 800);
    expect(find.byKey(const Key('menu-brand')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('menu-brand')), matching: find.text('SKETCHLINE')), findsOneWidget, reason: '(3.219.0) in capitals, the approved wordmark');
    expect(find.byKey(const Key('brand-line')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/13b_menu_brand.png'));
  }, tags: ['golden']);

  // (3.62.1, urgent 29-10-2026: "tyach phone madhun keleli entry disat nahi") a half-filled entry of an EARLIER day brought back
  testWidgets('(3.62.1) a half-filled Diesel Issue kept on an earlier day comes back with TODAY\'s date (its old day no longer comes back unseen – the entries went to that day); one typed today keeps the date picked', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    final key = 'draft|S1|${s.email}|issue';
    await t.runAsync(() => s.api.keep.write(key, jsonEncode({'date': '2026-10-11', 'shift': 'Night', 'no': 'Sany 210 (No.1)', 'qty': '45', 'at': DateTime(2026, 10, 11, 18).toUtc().toIso8601String()})));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-plus')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('plus-Diesel Issue')));
    await net(t);
    expect(find.byKey(const Key('draft-back')), findsOneWidget, reason: 'what he typed is brought back');
    expect(find.text('Sany 210 (No.1)'), findsOneWidget);
    expect(find.text('45'), findsOneWidget);
    expect(find.text('14-10-2026'), findsOneWidget, reason: 'today\'s date');
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('11-10-2026'), findsNothing, reason: 'not the day it was typed');
    await t.binding.handlePopRoute();
    await net(t);
    // typed today with an earlier date picked on purpose (the app closed by the camera): a user – today (update-187: he dates only
    // today); the Admin – that date comes back
    final draft = jsonEncode({'date': '2026-10-12', 'shift': 'Day', 'no': 'Sany 210 (No.1)', 'qty': '30', 'at': DateTime(2026, 10, 14, 9).toUtc().toIso8601String()});
    for (final adm in [false, true]) {
      s.admin = adm;
      await t.runAsync(() => s.api.keep.write(key, draft));
      await t.tap(find.byKey(const Key('tab-plus')));
      await settle(t, 600);
      await t.tap(find.byKey(const Key('plus-Diesel Issue')));
      await net(t);
      expect(find.byKey(const Key('draft-back')), findsOneWidget);
      expect(find.text('12-10-2026'), adm ? findsOneWidget : findsNothing, reason: adm ? 'the Admin: the day he picked' : 'a user: only today');
      expect(find.text('Today'), adm ? findsNothing : findsOneWidget);
      await t.binding.handlePopRoute();
      await net(t);
    }
  });

  // ---------------- (3.31.0) the new look from his picture ----------------
  testWidgets('(3.31.0) ≡ the menu (every module, Call, Help); the + (only what he may add); a half-filled Diesel Issue brought back, Start new; Back one step; Reports – Overview', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await pics(t);
    expect(find.text('Good Morning,'), findsOneWidget, reason: '10:30 in the morning');
    // ≡
    await t.tap(find.byKey(const Key('home-menu')));
    await settle(t, 600);
    expect(find.byKey(const Key('menu-Machinery')), findsOneWidget);
    expect(find.byKey(const Key('menu-Billing')), findsNothing, reason: 'no access – not in the menu either');
    expect(find.byKey(const Key('menu-help')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/59_menu.png'));
    await t.tapAt(const Offset(350, 400));
    await settle(t, 600);
    // (3.84.0) ≡ → Share app: the phone's share with the app's own page (the latest version; he installs it and signs in)
    final shared = <String>[], was = appShare;
    addTearDown(() => appShare = was);
    appShare = (text) async {
      shared.add(text);
      return true;
    };
    await t.tap(find.byKey(const Key('home-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('menu-share')));
    await settle(t, 600);
    expect(shared.single, startsWith('Sketchline app – https://oneclicksolution-erp.vercel.app/app\n'));
    expect(find.byKey(const Key('menu-share')), findsNothing, reason: 'the menu closed first');
    // a phone / computer that cannot share: the link copied, said
    appShare = (text) async => false;
    await t.tap(find.byKey(const Key('home-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('menu-share')));
    await settle(t, 900);
    expect(find.text('The app\'s link is copied – paste it in WhatsApp or a message.'), findsOneWidget);
    gooClear();
    await settle(t, 100);
    // the +
    await t.tap(find.byKey(const Key('tab-plus')));
    await settle(t, 600);
    expect(find.byKey(const Key('plus-Diesel Issue')), findsOneWidget);
    expect(find.byKey(const Key('plus-Diesel Inward')), findsNothing, reason: 'Diesel Inward: View only');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/60_plus.png'));
    await t.tap(find.byKey(const Key('plus-Diesel Issue')));
    await net(t);
    // half filled, then the form closed (the phone's Back)
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)'));
    await settle(t, 800);
    await t.enterText(find.byType(TextField).at(1), '45');
    await settle(t, 900);
    expect(find.byKey(const Key('draft-back')), findsNothing, reason: 'nothing brought back the first time');
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.text('Pick the machinery'), findsNothing);
    // opened again: brought back
    await t.tap(find.byKey(const Key('tab-plus')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('plus-Diesel Issue')));
    await net(t);
    expect(find.byKey(const Key('draft-back')), findsOneWidget);
    expect(find.text('Sany 210 (No.1)'), findsOneWidget);
    expect(find.text('45'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/61_draft.png'));
    await t.tap(find.byKey(const Key('draft-new')));
    await settle(t, 900);
    expect(find.byKey(const Key('draft-back')), findsNothing);
    expect(find.text('Pick the machinery'), findsOneWidget, reason: 'Start new: the boxes emptied');
    await t.binding.handlePopRoute();
    await net(t);
    await t.tap(find.byKey(const Key('tab-plus')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('plus-Diesel Issue')));
    await net(t);
    expect(find.byKey(const Key('draft-back')), findsNothing, reason: 'Start new: nothing kept');
    await t.binding.handlePopRoute();
    await net(t);
    // Back one step: Entries → Diesel Issue → (Back) the Entries list → (Back) Home → (Back) "Press Back again"
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    expect(find.text('4 entries · 240 L'), findsOneWidget);
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.byKey(const Key('entries-Diesel Inward')), findsOneWidget, reason: 'back to the list of entries – not out of it');
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.byKey(const Key('home-menu')), findsOneWidget, reason: 'then Home');
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.byKey(const Key('mods-vehicle')), findsOneWidget, reason: '(3.173.0) then the site home');
    await t.binding.handlePopRoute();
    await settle(t, 400);
    expect(find.text('Press Back again to leave the app.'), findsOneWidget);
    await settle(t, 4500);
    await t.tap(find.byKey(const Key('mods-vehicle')));
    await settle(t, 4500);
    // Reports – Overview: the figures of the month from the server's answers
    srv.dashAsked.clear();
    await t.tap(find.byKey(const Key('tab-reports')));
    await net(t, 2500);
    expect(srv.dashAsked.where((x) => x['fn'] == 'getDashboard').map((x) => (x['args'] as List).first), contains(equals({'from': '2026-10-01', 'to': '2026-10-14'})), reason: 'this month');
    expect(srv.dashAsked.where((x) => x['fn'] == 'getDashboard').map((x) => (x['args'] as List).first), contains(equals({'from': '2026-09-17', 'to': '2026-09-30'})), reason: 'the same 14 days just before');
    expect(srv.dashAsked.any((x) => x['fn'] == 'logDashboard'), true);
    expect(find.byKey(const Key('ov-used')), findsOneWidget);
    expect(find.byKey(const Key('ov-trend')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/62_reports_overview.png'));
  }, tags: ['golden']);


  // ---------- (3.34.0, Mechanical update-153) attachments of a Log Book entry ----------
  Uint8List attPhoto() {
    final im = img.Image(width: 320, height: 240);
    img.fill(im, color: img.ColorRgb8(30, 41, 59));
    img.fillRect(im, x1: 64, y1: 36, x2: 256, y2: 204, color: img.ColorRgb8(248, 250, 252));
    return Uint8List.fromList(img.encodeJpg(im, quality: 90));
  }
  final attPdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj<</Type/Catalog>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n'));
  void attHooks() {
    final p0 = pickAttFiles, c0 = attCompute;
    attCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);      // (the photo is made at once)
    addTearDown(() {
      pickAttFiles = p0;
      attCompute = c0;
    });
  }

  testWidgets('(3.34.0 – update-153) attachments: a photo from the gallery and a PDF on a new Log Book entry – sent when it is saved; the entry keeps their fingerprints; the same photo twice is refused', (t) async {
    phone(t);
    attHooks();
    final photo = attPhoto();
    pickAttFiles = (how, room) async => how == 'pdf' ? [(name: 'challan.pdf', bytes: attPdf)] : [(name: 'meter.jpg', bytes: photo)];
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169'));
    await net(t);
    await t.enterText(find.widgetWithText(TextField, 'Close'), '15350');
    await settle(t, 300);
    await seen(t, find.byKey(const Key('att-gal')));
    await settle(t, 300);
    expect(find.text('None yet – optional.'), findsOneWidget);
    await t.tap(find.byKey(const Key('att-gal')));
    await net(t);
    await t.tap(find.byKey(const Key('att-pdf')));
    await net(t);
    expect(find.byKey(const Key('att-tile-0')), findsOneWidget);
    expect(find.byKey(const Key('att-tile-1')), findsOneWidget);
    expect(find.textContaining('2 of 10'), findsOneWidget, reason: 'the site\'s number: 10 unless set');
    expect(srv.uploads, isEmpty, reason: 'nothing is sent before the entry is saved');
    await t.tap(find.byKey(const Key('att-gal')));
    await net(t);
    expect(find.textContaining('is already attached – it is not added twice'), findsOneWidget);
    expect(find.byKey(const Key('att-tile-2')), findsNothing);
    await t.tap(find.text('Save Log Book'));
    await net(t);
    expect(srv.uploads.map((u) => '${u['mime']} ${u['name']}').toList(), ['image/jpeg meter.jpg', 'application/pdf challan.pdf']);
    final row = srv.logSaved.single;
    expect(row['attachments'], [{'sha': srv.uploads[0]['sha']}, {'sha': srv.uploads[1]['sha']}]);
    expect(find.text('Log Book saved'), findsOneWidget);
  });

  testWidgets('(3.34.0 – update-153) a change: the entry\'s files shown; one taken out – sent with what it had when opened (attWas); nothing else is changed', (t) async {
    phone(t);
    attHooks();
    final srv = FakeServer()
      ..perms['Log Book'] = 'Edit'
      ..entryAtt = [
        {'sha': 'a' * 64, 'p': 'log/aa/${'a' * 64}.jpg', 'mime': 'image/jpeg', 'size': 120000, 'name': 'meter.jpg', 'by': 'Op', 'at': '2026-10-14T03:00:00Z'},
        {'sha': 'b' * 64, 'p': 'log/bb/${'b' * 64}.pdf', 'mime': 'application/pdf', 'size': 30000, 'name': 'challan.pdf', 'by': 'Op', 'at': '2026-10-14T03:00:00Z'},
      ];
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(nav.push(MaterialPageRoute<bool>(builder: (_) => const LogForm(editKey: 'MH-25-AJ-2169|2026-10-14|Full Day'))));
    await net(t);
    await seen(t, find.byKey(const Key('att-tile-1')));
    await settle(t, 300);
    expect(find.byKey(const Key('att-tile-0')), findsOneWidget);
    await t.tap(find.byKey(const Key('att-rm-1')));
    await settle(t, 300);
    expect(find.textContaining('nothing is deleted'), findsOneWidget);
    await t.tap(find.text('Save the change'));
    await net(t);
    final ch = srv.logSaved.single;
    expect(ch['update'], 'MH-25-AJ-2169|2026-10-14|Full Day');
    expect(ch['attachments'], [{'sha': 'a' * 64}]);
    expect(ch['attWas'], ['a' * 64, 'b' * 64]);
    expect(srv.uploads, isEmpty, reason: 'the kept files are not sent again');
  });

  testWidgets('(3.34.0 – update-153) Scan with Mobile: the computer\'s QR code → the same person\'s phone takes a photo and sends it (uploadAttachment, then capAdd with the code and this phone); a code that is not valid says so', (t) async {
    phone(t);
    attHooks();
    final photo = attPhoto();
    pickAttFiles = (how, room) async => [(name: 'phone.jpg', bytes: photo)];
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => CaptureScreen(code: srv.capCodeOk))));
    await net(t);
    expect(find.text('MH-25-AJ-2169 · 14-10-2026 · Day'), findsOneWidget);
    await t.tap(find.byKey(const Key('att-cam')));
    await net(t);
    expect(find.byKey(const Key('att-tile-0')), findsOneWidget);
    await t.tap(find.byKey(const Key('cap-send')));
    await net(t);
    expect(srv.uploads.length, 1);
    final add = srv.capAdds.single;
    expect([add['code'], add['shas'], RegExp(r'^p-[0-9a-f]{24}$').hasMatch('${add['phone']}')], [srv.capCodeOk, [srv.uploads[0]['sha']], true]);
    expect(find.textContaining('1 sent ✓'), findsOneWidget);
    nav.pop();
    await net(t);
    unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => CaptureScreen(code: '${'c' * 32}.${'d' * 64}'))));
    await net(t);
    expect(find.textContaining('This QR code is not valid'), findsOneWidget);
    expect(find.byKey(const Key('cap-send')), findsNothing);
  });

  // ---------------- (3.41.0 – update-160) the QR code of "Scan with Mobile" read by the phone's camera / Google Lens ----------------
  testWidgets('(3.41.0) A "Scan with Mobile" QR code read by the phone\'s camera / Google Lens opens in the app: at another of his sites → that site is opened by itself, then the photos screen; the same link again: once; a site not given to him: said; the app\'s own Scan the same way', (t) async {
    phone(t);
    ScanLink.i.reset();
    addTearDown(ScanLink.i.reset);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(s.site!.code, 'S1');
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(nav.push(MaterialPageRoute<bool>(builder: (_) => const LogForm(editKey: 'MH-25-AJ-2169|2026-10-14|Full Day'))));
    await net(t);
    // the link as Android gives it to the app (the QR code made at the computer of site T2)
    final u = 'https://oneclicksolution-erp.vercel.app/scan?cap=${srv.capCodeOk}&site=T2';
    ScanLink.i.take(u);
    await net(t);
    await net(t);
    expect(s.site!.code, 'T2', reason: 'his other site opened by itself – nothing to choose');
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('MH-25-AJ-2169 · 14-10-2026 · Day'), findsOneWidget);
    expect(find.byType(LogForm), findsNothing, reason: 'the screen of the site before is not left open under it');
    expect(ScanLink.i.code, '');
    nav.pop();
    await net(t);
    ScanLink.i.take(u);
    await net(t);
    expect(find.byType(CaptureScreen), findsNothing, reason: 'the same link again: opened once');
    // a site that is not given to him: said, nothing opened, his site stays
    ScanLink.i.take('https://oneclicksolution-erp.vercel.app/scan?cap=${'e' * 32}.${'f' * 64}&site=ZZ9');
    await net(t);
    expect(find.textContaining('This QR code is for site ZZ9 – that site is not given to you.'), findsOneWidget);
    expect(find.byType(CaptureScreen), findsNothing);
    expect([s.site!.code, ScanLink.i.code], ['T2', '']);
    await settle(t, 4000);
    // the app's own Scan: the same way (a QR code of site S1: S1 opened again first)
    QrScanScreen.cameraForTest = (found) => GestureDetector(key: const Key('qr-cam'), onTap: () => found('https://oneclicksolution-erp.vercel.app/scan?cap=${'c' * 32}.${'d' * 64}&site=S1'), child: const ColoredBox(color: Color(0xFF3B4A40)));
    addTearDown(() => QrScanScreen.cameraForTest = null);
    await t.tap(find.byKey(const Key('home-scan')));
    await net(t);
    await t.tap(find.byKey(const Key('qr-cam')));
    await net(t);
    await net(t);
    expect(s.site!.code, 'S1');
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.textContaining('This QR code is not valid'), findsOneWidget, reason: 'the server checks the code, as before');
  });

  // ---------------- (3.42.0) a notification of Firebase pressed (core/push.dart PushTap) ----------------
  testWidgets('(3.42.0) A notification pressed: Approvals at ITS site (another of his sites opened by itself, the screen before closed); a missed call → Call with its missed calls', (t) async {
    phone(t);
    ScanLink.i.reset();
    addTearDown(ScanLink.i.reset);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(s.site!.code, 'S1');
    ScanLink.i.open(const PushTap('cr', 'T2', id: 'VF-1'));
    await net(t);
    await net(t);
    expect(s.site!.code, 'T2', reason: 'the approval is at T2: that site opened by itself');
    expect(find.byType(ApprovalsScreen), findsOneWidget);
    expect(ScanLink.i.tap, isNull, reason: 'opened once');
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await net(t);
    ScanLink.i.open(const PushTap('missed', 'T2', call: 'k1'));
    await net(t);
    expect(find.byType(CallPickScreen), findsOneWidget);
  });

  testWidgets('(3.41.0) The QR code\'s link waits – nothing is lost: the app locked → opened after the fingerprint; signed out → opened after the sign-in (at the QR code\'s site)', (t) async {
    phone(t);
    ScanLink.i.reset();
    addTearDown(ScanLink.i.reset);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    final g = FakeGate()..answers.add(const LockAnswer(LockOutcome.no)), lock = await lockWith(t, g, 'finger'); // (3.127.0) he turned it on
    ScanLink.i.take('https://oneclicksolution-erp.vercel.app/scan?cap=${srv.capCodeOk}&site=S1'); // (the link the app was opened with)
    await t.pumpWidget(RclApp(session: s, lock: lock));
    await net(t);
    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    expect(find.byType(CaptureScreen), findsNothing, reason: 'nothing of the ERP before the fingerprint');
    expect(ScanLink.i.code, srv.capCodeOk, reason: 'kept');
    await t.tap(find.byKey(const Key('lock-unlock')));
    await net(t);
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('MH-25-AJ-2169 · 14-10-2026 · Day'), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await net(t);
    expect(find.byType(CaptureScreen), findsNothing);
    // signed out: kept until the sign-in, then his site of the QR code (T2) – not the list of sites
    ScanLink.i.reset();
    final srv2 = FakeServer()..perms['Log Book'] = 'Edit';
    final s2 = make(srv2);
    await t.runAsync(s2.start);
    await t.pumpWidget(RclApp(session: s2));
    await net(t);
    expect(s2.stage, Stage.signedOut);
    ScanLink.i.take('https://oneclicksolution-erp.vercel.app/scan?cap=${srv2.capCodeOk}&site=T2');
    await net(t);
    expect(find.byType(CaptureScreen), findsNothing);
    expect(ScanLink.i.code, srv2.capCodeOk, reason: 'kept until he is signed in');
    await t.runAsync(() => s2.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await net(t);
    await net(t);
    expect(s2.site?.code, 'T2');
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('MH-25-AJ-2169 · 14-10-2026 · Day'), findsOneWidget);
  });

  /// (3.56.0) a car's Maintenance Log Book opened as the test of 3.46.0 does it (a site on fuel cards; Fuel Cards: the Entries tab)
  Future<FakeServer> mlogOpen(WidgetTester t, String perm, {bool admin = false}) async {
    phone(t);
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Maintenance': perm})
      ..card = true
      ..superAdmin = admin;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    await tapK(t, 'mt-car');
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await reach(t, 'mt-log', 'mt-list');
    await tapK(t, 'mt-log');
    await net(t);
    return srv;
  }

  testWidgets('(3.56.0 – Mechanical update-180) the Maintenance Log Book with Maintenance View only: no Edit / Delete of a line', (t) async {
    await mlogOpen(t, 'View');
    expect(find.text('Maintenance Log Book – MH-12-HO-1163'), findsWidgets);
    expect(find.byKey(const Key('mlog-lines')), findsNothing);
    expect(find.byKey(const Key('mlog-delall')), findsNothing, reason: '(3.58.0) Delete this log book: the Admin / Super Admin only');
  });

  testWidgets('(3.58.0 – Mechanical update-182) "Delete this log book": not for a user with Maintenance Edit; the Admin / Super Admin – asked with its bills, ₹ and dates, the machinery number typed: a wrong one – nothing deleted; the right one (typed another way) – deleteMaintLog with the dates shown and the count; the log book shown again', (t) async {
    final srv = await mlogOpen(t, 'Edit', admin: true);
    await tapK(t, 'mlog-delall');
    await settle(t, 800);
    expect(find.text('Delete the log book of MH-12-HO-1163?'), findsOneWidget);
    expect((t.widget(find.byKey(const Key('mlog-delall-say'))) as dynamic).data,
        'All 1 maintenance bill(s) of MH-12-HO-1163 01-10-2026 to 14-10-2026 – ₹2,360.00 – are deleted. What the RCL Store issued and the fuel stay. Each bill is written in the Activity Log.');
    expect(find.text('This cannot be undone – press "Export to Excel" first to keep a copy.'), findsOneWidget);
    expect(find.text('Type MH-12-HO-1163 to confirm'), findsOneWidget);
    await t.enterText(find.byKey(const Key('note-box')), 'MH-12-HO-1164');
    await tapK(t, 'note-ok');
    await net(t);
    expect(find.textContaining('Not deleted – type the machinery number as it is (MH-12-HO-1163).'), findsOneWidget);
    expect(srv.maintCalls.where((x) => x['fn'] == 'deleteMaintLog'), isEmpty, reason: 'nothing sent');
    await settle(t, 4000);
    await tapK(t, 'mlog-delall');
    await settle(t, 800);
    await t.enterText(find.byKey(const Key('note-box')), 'mh 12 ho 1163');
    await tapK(t, 'note-ok');
    await net(t);
    expect(srv.maintCalls.lastWhere((x) => x['fn'] == 'deleteMaintLog'), {'fn': 'deleteMaintLog', 'x': {'no': 'MH-12-HO-1163', 'from': '2026-10-01', 'to': '2026-10-14', 'count': 1}});
    expect(find.textContaining('1 bill(s) of MH-12-HO-1163 deleted.'), findsOneWidget);
    expect(srv.maintCalls.where((x) => x['fn'] == 'maintLog').length, greaterThanOrEqualTo(2), reason: 'the log book read again');
    expect(find.byKey(const Key('mlog-delall')), findsNothing, reason: 'no maintenance bill left in it');
  });

  testWidgets('(3.56.0 – Mechanical update-180) the Maintenance Log Book of a machinery: each line of a bill on its own – Edit (its box, its ₹ from Qty × Rate) and Delete, the rest of the bill as it is; changed meanwhile: said in the box; the only line: the whole bill (said first)', (t) async {
    final srv = await mlogOpen(t, 'Edit');
    expect(find.byKey(const Key('mlog-delall')), findsNothing, reason: '(3.58.0) Delete this log book: not for a user (not the Admin)');
    await tapK(t, 'mlog-lines');
    await net(t);
    expect(find.text('Edit / delete a line – MH-12-HO-1163'), findsOneWidget);
    expect([for (var i = 0; i < 5; i++) find.byKey(Key('ml-e-MT-000001-$i')).evaluate().length], [1, 1, 1, 1, 0], reason: 'each line of the bill (its 4) its Edit; the fills are not bills');
    expect(find.byKey(const Key('ml-d-MT-000001-0')), findsOneWidget);
    // Edit of the oil filter: its box; Qty 2 × Rate 175 → its ₹ 350; saved – only that line
    await tapK(t, 'ml-e-MT-000001-1');
    await net(t);
    expect(find.text('Change this line – MH-12-HO-1163'), findsOneWidget);
    expect(find.text('Bill MT-000001 · 05-10-2026 · Toyota Service · bill no. TS-101 – line 2 of 4. The other lines of the bill stay as they are.'), findsOneWidget);
    expect([for (final k in ['mlf-w', 'mlf-q', 'mlf-r', 'mlf-a', 'mlf-g']) (t.widget(find.byKey(Key(k))) as TextBox).controller.text], ['Oil filter', '', '', '300', '']);
    await t.enterText(find.byKey(const Key('mlf-q')), '2');
    await t.enterText(find.byKey(const Key('mlf-r')), '175');
    await t.enterText(find.byKey(const Key('mlf-g')), '18');
    await settle(t, 400);
    expect((t.widget(find.byKey(const Key('mlf-a'))) as TextBox).controller.text, '350', reason: 'Qty × Rate');
    expect((t.widget(find.byKey(const Key('mlf-sum'))) as dynamic).data, 'GST ₹63.00 · Amount with GST ₹413.00');
    await tapK(t, 'mlf-save');
    await net(t);
    expect(srv.maintCalls.lastWhere((x) => x['fn'] == 'updateMaintLine'), {
      'fn': 'updateMaintLine', 'id': 'MT-000001',
      'x': {'i': 1, 'date': '2026-10-05', 'was': {'work': 'Oil filter', 'amount': 300}, 'line': {'work': 'Oil filter', 'type': 'Paid', 'qty': 2, 'uom': '', 'rate': 175, 'disc': '', 'amount': 350, 'gst': 18, 'gstAmt': ''}},
    });
    expect(find.byKey(const Key('mlf-save')), findsNothing, reason: 'back on the lines');
    expect(find.text('2 × 175 · GST 18 % · RCL'), findsOneWidget, reason: 'the log book read again');
    expect(srv.mlogLines.map((l) => '${l['work']}:${l['amount']}').toList(), ['Engine oil:1200', 'Oil filter:350', 'Labour:500', 'GST 18%:360']);
    // a line changed by someone else meanwhile: said in the box, nothing saved
    srv.mlogLines[0]['amount'] = 1250;
    await tapK(t, 'ml-e-MT-000001-0');
    await net(t);
    await tapK(t, 'mlf-save');
    await net(t);
    expect(find.textContaining('Bill MT-000001 was changed meanwhile – show the log book again, then change its line.'), findsOneWidget);
    expect(find.byKey(const Key('mlf-save')), findsOneWidget, reason: 'the box stays');
    await t.pageBack();
    await net(t);
    // a line deleted (asked first)
    await tapK(t, 'ml-d-MT-000001-2');
    await settle(t, 800);
    expect(find.text('Delete this line?'), findsOneWidget);
    expect(find.textContaining('Labour – ₹ 500'), findsOneWidget);
    await t.tap(find.text('Delete').last);
    await net(t);
    expect(srv.maintCalls.lastWhere((x) => x['fn'] == 'deleteMaintLine'), {'fn': 'deleteMaintLine', 'id': 'MT-000001', 'x': {'i': 2, 'date': '2026-10-05', 'was': {'work': 'Labour', 'amount': 500}}});
    expect([for (var i = 0; i < 4; i++) find.byKey(Key('ml-e-MT-000001-$i')).evaluate().length], [1, 1, 1, 0], reason: 'the other lines as they were');
    // the only line of a bill: the whole bill (said first)
    srv.mlogLines.removeRange(1, srv.mlogLines.length);
    await t.pageBack();
    await net(t);
    await tapK(t, 'mlog-lines');
    await net(t);
    await tapK(t, 'ml-d-MT-000001-0');
    await settle(t, 800);
    expect(find.text('Delete bill MT-000001?'), findsOneWidget);
    expect(find.textContaining('"Engine oil" is the only line of this bill – the whole bill is deleted.'), findsOneWidget);
    await t.tap(find.text('Delete the bill'));
    await net(t);
    expect(srv.maintCalls.where((x) => x['fn'] == 'deleteMaint').map((x) => x['id']).toList(), ['MT-000001']);
    expect(srv.maintCalls.where((x) => x['fn'] == 'deleteMaintLine').length, 1, reason: 'not a line: the bill');
  });


  // ---------------- (3.59.0 – Mechanical update-183 / update-184) ----------------
  /// (3.59.0) the Maintenance screen at a site on fuel cards (as the 3.51.0 test)
  Future<FakeServer> mtOpen59(WidgetTester t, FakeServer srv) async {
    phone(t);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await tapK(t, 'entries-Maintenance');
    await net(t);
    return srv;
  }

  testWidgets('(3.59.0 – Mechanical update-183, "old import tyat tr ajibat karu nko as it is rahude") a bill of the old log book keeps each line\'s GST ₹ as in the file: the list, the bill, its form ("GST ₹ as in the old log book") – saved with it (gstAmt); a GST % typed takes its place', (t) async {
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Maintenance': 'Edit'})
      ..card = true;
    srv.maint.insert(0, {'id': 'MT-000003', 'date': '2026-10-13', 'no': 'MH-12-HO-1163', 'garage': 'Store', 'billNo': '', 'km': 500, 'total': 1561.4, 'billTotal': 1561.4, 'service': false, 'remark': '', 'enteredBy': 'Sujit Mule', 'updatedBy': '',
      'lines': [{'work': 'AD BLUE', 'type': 'Paid', 'qty': 20, 'uom': 'Ltr', 'rate': 59, 'amount': 1180, 'gstAmt': 212.4}, {'work': 'BULB', 'type': 'Paid', 'qty': 4, 'uom': 'Nos', 'rate': 40, 'amount': 160, 'gstAmt': 9}], 'files': []});
    await mtOpen59(t, srv);
    String txt(String k) => '${(t.widget(find.byKey(Key(k))) as dynamic).data}';
    await reach(t, 'mt-r-MT-000003', 'mt-list');
    expect(find.descendant(of: find.byKey(const Key('mt-r-MT-000003')), matching: find.textContaining('AD BLUE ₹1,392.4; BULB ₹169')), findsOneWidget, reason: 'each line with its GST ₹ as in the file');
    await tapK(t, 'mt-r-MT-000003');
    await settle(t, 800);
    expect(find.text('₹ 1,392.4 · 20 Ltr × 59 · GST ₹212.4 · RCL'), findsOneWidget, reason: 'no GST % made from it');
    await tapK(t, 'mt-edit');
    await net(t);
    expect([find.byKey(const Key('mf-ga-0')).evaluate().length, find.byKey(const Key('mf-ga-1')).evaluate().length], [1, 1]);
    expect([txt('mf-gv-0'), txt('mf-gv-1'), txt('mf-total')], ['GST ₹212.4 · With GST ₹1,392.4', 'GST ₹9 · With GST ₹169', '₹ 1,561.4']);
    await seen(t, find.byKey(const Key('mf-save')));
    await tapK(t, 'mf-save');
    await net(t);
    var x = srv.maintCalls.lastWhere((c) => c['fn'] == 'updateMaint')['x'] as Map;
    expect(x['lines'], [
      {'work': 'AD BLUE', 'type': 'Paid', 'qty': 20, 'uom': 'Ltr', 'rate': 59, 'disc': '', 'amount': 1180, 'gst': '', 'gstAmt': 212.4},
      {'work': 'BULB', 'type': 'Paid', 'qty': 4, 'uom': 'Nos', 'rate': 40, 'disc': '', 'amount': 160, 'gst': '', 'gstAmt': 9},
    ], reason: 'each line keeps its GST ₹ (the server refuses a change that does not send it)');
    // a GST % typed on BULB: its GST from the % – no more the GST ₹ of the old log book
    await reach(t, 'mt-r-MT-000003', 'mt-list');
    await tapK(t, 'mt-r-MT-000003');
    await settle(t, 800);
    await tapK(t, 'mt-edit');
    await net(t);
    await seen(t, find.byKey(const Key('mf-g-1')));
    await t.enterText(find.byKey(const Key('mf-g-1')), '18');
    await settle(t, 400);
    expect(find.byKey(const Key('mf-ga-1')), findsNothing);
    expect([txt('mf-gv-1'), txt('mf-total')], ['GST ₹28.8 · With GST ₹188.8', '₹ 1,581.2']);
    await seen(t, find.byKey(const Key('mf-save')));
    await tapK(t, 'mf-save');
    await net(t);
    x = srv.maintCalls.lastWhere((c) => c['fn'] == 'updateMaint')['x'] as Map;
    expect([for (final l in x['lines'] as List) '${l['work']}:${l['gst']}:${l['gstAmt']}'], ['AD BLUE::212.4', 'BULB:18:']);
  });

  testWidgets('(3.59.0 – Mechanical update-183) the Maintenance Log Book of the old log book: "GST Amount" – no CGST / SGST % for it; a line\'s Edit: "GST ₹ (as in the old log book)" kept, changed only by typing it, a GST % takes its place; "Hide log book"', (t) async {
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Maintenance': 'Edit'})
      ..card = true;
    srv.mlogLines
      ..clear()
      ..addAll([
        {'work': 'AD BLUE', 'qty': 20, 'uom': 'Ltr', 'rate': 59, 'amount': 1180, 'gstAmt': 212.4},
        {'work': 'BULB', 'qty': 4, 'uom': 'Nos', 'rate': 40, 'amount': 160, 'gstAmt': 9},
      ]);
    await mtOpen59(t, srv);
    String txt(String k) => '${(t.widget(find.byKey(Key(k))) as dynamic).data}';
    await tapK(t, 'mt-car');
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await reach(t, 'mt-log', 'mt-list');
    await tapK(t, 'mt-log');
    await net(t);
    expect(find.text('GST Amount'), findsWidgets, reason: 'the GST ₹ of each line in "GST Amount"');
    expect(find.textContaining('CGST'), findsNothing, reason: 'no GST % made – no rate column for it');
    for (final w in ['212.40', '1,392.40', '9.00', '169.00', '221.40', '1,561.40']) {
      expect(find.text(w), findsWidgets, reason: w);
    }
    await tapK(t, 'mlog-lines');
    await net(t);
    expect(find.text('20 Ltr × 59 · GST ₹212.4 · RCL'), findsOneWidget);
    await tapK(t, 'ml-e-MT-000001-0');
    await net(t);
    expect((t.widget(find.byKey(const Key('mlf-ga'))) as TextBox).controller.text, '212.4');
    expect(txt('mlf-sum'), 'GST ₹212.40 · Amount with GST ₹1,392.40');
    await t.enterText(find.byKey(const Key('mlf-ga')), '213');
    await settle(t, 400);
    expect(txt('mlf-sum'), 'GST ₹213.00 · Amount with GST ₹1,393.00');
    await tapK(t, 'mlf-save');
    await net(t);
    expect((srv.maintCalls.lastWhere((x) => x['fn'] == 'updateMaintLine')['x'] as Map)['line'], {'work': 'AD BLUE', 'type': 'Paid', 'qty': 20, 'uom': 'Ltr', 'rate': 59, 'disc': '', 'amount': 1180, 'gst': '', 'gstAmt': 213});
    expect(find.text('20 Ltr × 59 · GST ₹213 · RCL'), findsOneWidget, reason: 'the log book read again');
    // BULB: a GST % typed – its GST ₹ box off, the GST from the %
    await tapK(t, 'ml-e-MT-000001-1');
    await net(t);
    await t.enterText(find.byKey(const Key('mlf-g')), '18');
    await settle(t, 400);
    expect((t.widget(find.byKey(const Key('mlf-ga'))) as TextBox).enabled, false);
    expect(txt('mlf-sum'), 'GST ₹28.80 · Amount with GST ₹188.80');
    await tapK(t, 'mlf-save');
    await net(t);
    expect((srv.maintCalls.lastWhere((x) => x['fn'] == 'updateMaintLine')['x'] as Map)['line'], {'work': 'BULB', 'type': 'Paid', 'qty': 4, 'uom': 'Nos', 'rate': 40, 'disc': '', 'amount': 160, 'gst': 18, 'gstAmt': ''});
    expect(find.text('4 Nos × 40 · GST 18 % · RCL'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // "Hide log book": the log book shown hidden again – the filters to show it again
    await tapK(t, 'mlog-hide');
    await settle(t, 600);
    expect(find.byKey(const Key('mlog-hide')), findsNothing);
    expect(find.text('GST Amount'), findsNothing);
    expect(find.byKey(const Key('rep-go')), findsOneWidget);
  });

  testWidgets('(3.59.0 – Mechanical update-183, "kadhi kadhi ai service slow asa pn error ywto te pn fix krun de") a PDF page read in parts (25 rows, then after the last row given); Lion busy – asked again by itself (the quicker model, after 8 s and 20 s); still busy: stopped – "Continue reading (from page 2)" goes on there, the pages before kept; the names asked again by itself', (t) async {
    final srv = await mliOpen(t);
    final p0 = pickAttFiles;
    addTearDown(() => pickAttFiles = p0);
    pickAttFiles = (how, room) async => [(name: 'Old log book.pdf', bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF\n')))];
    final web = jsonDecode(File('test/fixtures/sheets/maint_logbook.json').readAsStringSync()) as Map<String, dynamic>, tb = web['aiTables'] as List;
    final last = ((tb[0] as Map)['rows'] as List).last;
    srv
      ..mliNames = {'fixes': []}
      ..mliNamesBusy = 1
      ..mliPages.addAll([
        {'pages': 2, 'tables': [tb[0]], 'more': true, 'last': last},
        {'pages': 2, 'tables': [tb[1]]},
        'busy', 'busy', 'busy', 'busy',
      ]);
    String txt(String k) => '${(t.widget(find.byKey(Key(k))) as dynamic).data}';
    await mliChoose(t, 'pdf');
    await net(t);
    expect(txt('mli-reading'), 'The Lion service is slow – page 2 asked again in 8 s…');
    await settle(t, 8500);
    await net(t);
    expect(txt('mli-reading'), 'The Lion service is slow – page 2 asked again in 20 s…');
    await settle(t, 20500);
    await net(t);
    final rc = srv.maintCalls.where((x) => x['fn'] == 'readMaintLog').toList();
    expect([for (final x in rc) '${x['from']}/${x['max']}/${x['fast']}/${x['after'] != null}'], ['1/25/0/false', '1/25/0/true', '2/25/0/false', '2/25/1/false', '2/25/1/false', '2/25/1/false'],
        reason: 'page 1 in two parts (the second after the last row given); page 2 busy: asked again of the quicker model, then after 8 s and 20 s');
    expect(rc[1]['after'], last);
    expect(txt('mli-read-err'), 'The Lion service is busy now – the log book – try again in a minute. – the pages before page 2 are read and kept: press "Continue reading" to go on from page 2.');
    expect(find.text('Continue reading (from page 2)'), findsOneWidget);
    expect(find.byKey(const Key('mli-retry')), findsNothing);
    expect(srv.maintCalls.where((x) => x['fn'] == 'maintImportNames'), isEmpty, reason: 'not read yet – no names asked');
    // "Continue reading": page 2 now – the pages before kept; the names: too slow once – asked again by itself (the quicker model)
    srv.mliPages.add({'pages': 2, 'tables': [tb[2]]});
    await tapK(t, 'mli-more');
    await net(t);
    expect(srv.maintCalls.where((x) => x['fn'] == 'readMaintLog').skip(6).map((x) => '${x['from']}').toList(), ['2'], reason: 'from page 2 – page 1 not asked again');
    await settle(t, 6500);
    await net(t);
    final nq = srv.maintCalls.where((x) => x['fn'] == 'maintImportNames').toList();
    expect([nq.length, (nq.last['x'] as Map)['fast']], [2, true]);
    expect(find.text('Old log book.pdf – 2 sheet(s)'), findsOneWidget, reason: 'the roller (page 1, two parts) and the car (page 2)');
    await mliSee(t, 'mlf-state');
    expect(txt('mlf-state'), '✓ Lion found no name written in more than one way.');
  });

  testWidgets('(3.59.0 – Mechanical update-183, "konte vichle / asset ch maintanace log book add aahe kadhi prynt updeted aahe konte ch baki aahe") Log book status: every Own machinery – not added yet first, the others up to their last bill (a rented one without bills not listed); Show: Not added yet / Added; a machinery opens its log book Start to end', (t) async {
    final srv = await mtOpen59(t, FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Maintenance': 'Edit'})
      ..card = true);
    await reach(t, 'mt-status', 'mt-list');
    await tapK(t, 'mt-status');
    await net(t);
    String txt(String k) => '${(t.widget(find.byKey(Key(k))) as dynamic).data}';
    expect(srv.maintCalls.last, {'fn': 'maintStatus'});
    expect(txt('mst-sum'), '2 added · 3 not added yet (Own machinery of the Asset Master)');
    expect([txt('mst-st-MH-12-HO-3163'), txt('mst-st-MH-12-HO-1163'), txt('mst-st-MH-12-HO-2163')], ['Not added yet', '✓ Up to 05-10-2026', '✓ Up to 12-10-2026']);
    expect(find.byKey(const Key('mst-MH-25-AJ-2169')), findsNothing, reason: 'rented, no bill');
    expect(t.getTopLeft(find.byKey(const Key('mst-MH-12-HO-3163'))).dy < t.getTopLeft(find.byKey(const Key('mst-MH-12-HO-1163'))).dy, true, reason: 'not added yet first');
    expect(find.textContaining('(not on the site now)'), findsOneWidget, reason: 'OLD-9');
    await tapK(t, 'mst-f-none');
    await settle(t, 400);
    expect([find.byKey(const Key('mst-MH-12-HO-3163')).evaluate().length, find.byKey(const Key('mst-MH-12-HO-1163')).evaluate().length], [1, 0]);
    await tapK(t, 'mst-f-added');
    await settle(t, 400);
    expect([find.byKey(const Key('mst-MH-12-HO-3163')).evaluate().length, find.byKey(const Key('mst-MH-12-HO-2163')).evaluate().length], [0, 1]);
    await tapK(t, 'mst-MH-12-HO-2163');
    await net(t);
    final f = srv.maintCalls.lastWhere((x) => x['fn'] == 'maintLog')['x'] as Map;
    expect([f['no'], f['all']], ['MH-12-HO-2163', true], reason: 'its log book Start to end');
    expect(find.text('Maintenance Log Book – MH-12-HO-2163'), findsWidgets);
  });

  testWidgets('(3.59.0 – Mechanical update-184) Vendor Master: the Company Name and its Owner Name; a site without step 1zj – said what to run, the vendor saved as before; with it – each kind its documents (a PDF) sent with vendorDoc and saved with the vendor; the list: Documents (1) – opened, printed, downloaded', (t) async {
    phone(t);
    final p0 = pickAttFiles, c0 = attCompute;
    attCompute = <M, R>(ComputeCallback<M, R> cb, M m, {String? debugLabel}) async => await cb(m);
    addTearDown(() {
      pickAttFiles = p0;
      attCompute = c0;
    });
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj<</Type/Catalog>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n'));
    pickAttFiles = (how, room) async => [(name: 'pan card.pdf', bytes: pdf)];
    final srv = editor();
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vendor Master');
    expect(srv.calls.contains('mech:getBoqs'), true, reason: 'whether the site keeps the Owner Name and the documents (vdocsOn)');
    // step 1zj not run: "Company Name", no Owner Name, the documents say what to run (no Add); the vendor saved as before
    await t.tap(find.byKey(const Key('v-new')));
    await net(t);
    expect(find.text('Company Name *'), findsOneWidget);
    expect(find.byKey(const Key('vf-owner')), findsNothing);
    await seen(t, find.byKey(const Key('vf-docs-note')));
    expect(find.textContaining('sql/supabase_step1zj_vendor_papers.sql'), findsOneWidget);
    expect([find.byKey(const Key('vfd-PAN')).evaluate().length, find.byKey(const Key('vfd-a-PAN')).evaluate().length], [1, 0]);
    await t.enterText(box('vf-name'), 'Before 1zj Traders');
    await t.enterText(box('vf-email'), 'v@rcl.test');      // (3.179.0) a new vendor needs its e-mail
    await settle(t, 600);      // (the box's "show the caret" scroll done first)
    await tapK(t, 'vf-save');
    await net(t);
    var v = srv.masterCalls.lastWhere((c) => c['fn'] == 'saveVendor')['v'] as Map;
    expect([v['name'], v.containsKey('owner'), v.containsKey('docs')], ['Before 1zj Traders', false, false]);
    // step 1zj run: the Owner Name; the PAN added (a PDF) – sent first (vendorDoc), saved with the vendor with its kind
    srv.vdocsOn = true;
    await t.pageBack();      // (the Vendor Master opened again: it asks again whether the site keeps them)
    await net(t);
    await t.tap(find.byKey(const Key('mp-Vendor Master')));
    await net(t);
    await t.tap(find.byKey(const Key('v-new')));
    await net(t);
    await t.enterText(box('vf-name'), 'Test Earthmovers');
    await t.enterText(box('vf-email'), 'v@rcl.test');
    await t.enterText(box('vf-owner'), 'Ramesh Patil');
    await settle(t, 600);
    await tapK(t, 'vfd-a-PAN');
    await net(t);
    await tapK(t, 'att-pdf');
    await net(t);
    expect(find.text('pan card.pdf'), findsOneWidget);
    await tapK(t, 'vfk-done');
    await settle(t, 800);
    expect('${(t.widget(find.byKey(const Key('vfd-n-PAN'))) as dynamic).data}', '1 file(s)');
    expect('${(t.widget(find.byKey(const Key('vfd-n-Aadhaar'))) as dynamic).data}', 'none');
    await tapK(t, 'vf-save');
    await net(t);
    final up = srv.masterCalls.indexWhere((c) => c['fn'] == 'vendorDoc'), sv = srv.masterCalls.lastIndexWhere((c) => c['fn'] == 'saveVendor');
    expect([srv.masterCalls[up]['name'], up < sv], ['pan card.pdf', true], reason: 'the document sent first, then the vendor');
    v = srv.masterCalls[sv]['v'] as Map;
    expect([v['name'], v['owner'], (v['docs'] as List).length, (v['docs'] as List).single['kind'], '${(v['docs'] as List).single['sha']}'.length], ['Test Earthmovers', 'Ramesh Patil', 1, 'PAN', 64]);
    // the list: Documents (1) – its window: the Owner Name, PAN; Download – the file itself
    await t.enterText(find.byKey(const Key('v-search')), 'Test Earth');
    await settle(t, 600);
    expect(find.text('Documents (1)'), findsOneWidget);
    await tapK(t, 'vdocs-Test Earthmovers');
    await net(t);
    expect(srv.masterCalls.last, {'fn': 'getVendorDocs', 'name': 'Test Earthmovers'});
    expect(find.text('Documents – Test Earthmovers'), findsOneWidget);
    expect(find.text('Ramesh Patil'), findsOneWidget);
    expect(find.text('pan card.pdf'), findsOneWidget);
    final sha = '${(v['docs'] as List).single['sha']}';
    expect([for (final w in ['open', 'print', 'download']) find.byKey(Key('vdv-$w-$sha')).evaluate().length], [1, 1, 1]);
    final files = catchFiles();
    await tapK(t, 'vdv-download-$sha');
    await net(t);
    expect(srv.fileGets, ['https://files.test/$sha']);
    expect([files.single.$1, files.single.$2], ['pan card.pdf', pdf]);
  });

  testWidgets('(3.59.0 – Mechanical update-184, "papers fkt own mhanje rachana che") Vehicle Compliance: only Own machinery – no ownership choice; the import says which machinery were left out (not Own)', (t) async {
    phone(t);
    final srv = editor()..cmpSkipped = ['MH-04-J-9844', 'JCB-173'];
    final s = await ready(t, srv);
    await openMaster(t, s, 'Vehicle Compliance');
    expect(find.byKey(const Key('cp-own')), findsNothing);
    expect(find.textContaining('of every active Own machinery.'), findsOneWidget);
    pickThis('papers.csv', utf8.encode('Machinery No,Type,PUC Valid Upto,Permit,Status (not imported)\nMH-25-AJ-2169,Tipper,30-09-2027,NA,Expired\n,,,,\n'));
    await t.tap(find.byKey(const Key('cp-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('cp-import')));
    await net(t);
    expect(find.text('• 2 machinery left out – not Own (papers are kept only for Own machinery): MH-04-J-9844, JCB-173'), findsOneWidget);
  });

  testWidgets('(3.59.0 – Mechanical update-185) Ask: a look-up the app does not run itself (maintenance bills …) goes to the server (aiLookup) and its answer back to Lion; a refusal goes back as its error; "Looked up" says what, with the machinery / vendor', (t) async {
    phone(t);
    forgetChat();
    final srv = FakeServer()
      ..superAdmin = true
      ..aiOn = true;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await tapK(t, 'home-ask');
    await net(t);
    srv.aiScript.addAll([
      {'parts': [{'functionCall': {'name': 'maintenance_bills', 'args': {'from': '2026-10-01', 'to': '2026-10-14', 'machinery': 'MH-12-HO-1163'}}}, {'functionCall': {'name': 'vendor_ledger', 'args': {'vendor': 'Nobody Traders'}}}], 'model': 'claude-sonnet-5-5'},
      {'parts': [{'text': 'One maintenance bill this month: **₹2,360**.'}], 'model': 'claude-sonnet-5-5'},
    ]);
    await t.enterText(find.byKey(const Key('ai-in')), 'maintenance of MH-12-HO-1163 this month and the ledger of Nobody Traders');
    await tapK(t, 'ai-send');
    await net(t);
    await net(t);
    expect(srv.aiLookups, [
      {'name': 'maintenance_bills', 'args': {'from': '2026-10-01', 'to': '2026-10-14', 'machinery': 'MH-12-HO-1163'}},
      {'name': 'vendor_ledger', 'args': {'vendor': 'Nobody Traders'}},
    ]);
    final back = (srv.aiAsked.last['contents'] as List).last as Map;
    final rs = [for (final p in back['parts'] as List) (p as Map)['functionResponse'] as Map];
    expect([rs[0]['name'], rs[0]['response'], rs[1]['name'], rs[1]['response']],
        ['maintenance_bills', srv.aiLookupAnswers['maintenance_bills'], 'vendor_ledger', {'error': '"Nobody Traders" is not a vendor of this site – say which one.'}]);
    expect(find.text('Looked up:'), findsOneWidget);
    expect(find.text('Maintenance bills 01-10-2026 to 14-10-2026 · MH-12-HO-1163'), findsOneWidget);
    expect(find.text('Vendor Ledger · Nobody Traders'), findsOneWidget);
    expect(find.textContaining('One maintenance bill this month: ₹2,360.'), findsOneWidget);
  });

  testWidgets('(3.59.0 – Mechanical update-185) Ask: a look-up of the Store (store_…) is asked of the Store itself (api/work aiLook) and one of Engineering (eng_…) of Engineering (api/eng aiLook – its sign-in by a Portal ticket, again once when it ended); no Engineering for him at this site: said so', (t) async {
    phone(t);
    forgetChat();
    final srv = FakeServer()
      ..superAdmin = true
      ..aiOn = true
      ..engSite = true
      ..engEnded = true;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await tapK(t, 'home-ask');
    await net(t);
    srv.aiScript.addAll([
      {'parts': [{'functionCall': {'name': 'store_stock', 'args': {'item': 'oil'}}}, {'functionCall': {'name': 'eng_dashboard', 'args': {'date': '2026-10-13'}}}], 'model': 'claude-sonnet-5-5'},
      {'parts': [{'text': 'Engine oil: **120 Ltr** in the Store; PQC 83 % done.'}], 'model': 'claude-sonnet-5-5'},
    ]);
    await t.enterText(find.byKey(const Key('ai-in')), 'engine oil in the store and the PQC yesterday');
    await tapK(t, 'ai-send');
    await net(t);
    await net(t);
    expect(srv.storeWork.where((b) => b['action'] == 'aiLook').toList(), [{'action': 'aiLook', 'name': 'store_stock', 'args': {'item': 'oil'}}]);
    expect([for (final e in srv.engSent) e['fn'] ?? e['action']], ['sso', 'aiLook', 'sso', 'aiLook'], reason: 'its sign-in ended: a new one once, then asked again');
    expect(srv.engSent.last['name'], 'eng_dashboard');
    expect(srv.calls.where((c) => c == 'portal:go:engineering:S1').length, 2, reason: 'a Portal ticket for Engineering each time');
    final back = (srv.aiAsked.last['contents'] as List).last as Map;
    final rs = [for (final p in back['parts'] as List) (p as Map)['functionResponse'] as Map];
    expect([rs[0]['name'], rs[0]['response'], rs[1]['name'], (rs[1]['response'] as Map)['works']],
        ['store_stock', {'asOf': '14-10-2026 10:30', 'items': [{'code': 'ITM-0001', 'name': 'Engine Oil 15W40', 'unit': 'Ltr', 'stock': 120}], 'page': 'store'}, 'eng_dashboard', [{'name': 'PQC', 'unit': 'm', 'planned': 120, 'done': 100, 'pct': 83}]]);
    expect((rs[1]['response'] as Map).containsKey('ok'), false);
    expect(find.text('Store – stock'), findsOneWidget);
    expect(find.text('Engineering – dashboard 13-10-2026'), findsOneWidget);
    // no Engineering for him at this site: said so (nothing asked of Engineering) – what Lion is sent back as its error
    srv.engSite = false;
    final n = srv.engSent.length;
    final s2 = await ready(t, srv);
    Object? err;
    await t.runAsync(() async {
      try {
        await moduleLook(s2, 'engineering', 'eng_progress', const {});
      } catch (e) {
        err = e;
      }
    });
    expect('$err', 'You have no access to Engineering at this site – the Super Admin gives it in the Portal.');
    expect(srv.engSent.length, n);
  });

  /* (3.61.0 – Mechanical update-186) THE ASSISTANT LIVE: the answer word by word (api/ai), said while it is written in a talk; its own
   * memory and his chats (History, Memory) – only his, only this site. */
  FakeServer liveSrv() {
    final srv = FakeServer()
      ..superAdmin = true
      ..aiOn = true
      ..aiStream = true;
    srv.prefs['brief'] = false;
    srv.aiLookupAnswers['remember'] = {'remembered': true, 'id': 3, 'note': 'He wants the answers short.'};
    srv.aiMemory.addAll([
      {'id': 2, 'note': 'He calls the Dispenser "the pump".', 'at': '2026-10-13T06:00:00Z'},
      {'id': 3, 'note': 'He wants the answers short.', 'at': '2026-10-14T05:00:00Z'},
    ]);
    srv.aiChats['Cmgold00abc123'] = {
      'id': 'Cmgold00abc123', 'title': 'diesel of yesterday', 'n': 1, 'at': '2026-10-13T09:00:00Z',
      'msgs': [{'r': 'me', 't': 'diesel of yesterday'}, {'r': 'src', 't': 'Looked up: · Diesel issues 13-10-2026'}, {'r': 'bot', 't': '180 L yesterday.'}],
    };
    return srv;
  }

  Future<void> askLive(WidgetTester t, FakeServer srv) async {
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await tapK(t, 'home-ask');
    await net(t);
    srv.aiScript.addAll([
      {'parts': [{'functionCall': {'name': 'remember', 'args': {'note': 'He wants the answers short.'}}}], 'model': 'claude-sonnet-5-5'},
      {'parts': [{'text': 'Noted – I will keep my answers **short**.'}], 'model': 'claude-sonnet-5-5'},
    ]);
    await t.enterText(find.byKey(const Key('ai-in')), 'remember that I want the answers short');
    await tapK(t, 'ai-send');
    await net(t);
    await net(t);
  }

  testWidgets('(3.61.0 – Mechanical update-186) Ask word by word (api/ai): every step asked there, not in one piece, no "Thinking…", the Admin\'s "first words"; "remember …" – Memory – kept, the note shown with "Take it out"; the chat kept after the answer (aiChatSave); History – newest first, one opened again goes on as the same chat; Memory – his notes, × takes one out; a site without step 1zk says so', (t) async {
    phone(t);
    forgetChat();
    final srv = liveSrv();
    srv.prefs['lang'] = 'mr'; // (20-11-2026) his written language is Marathi: the app's own lines (History, "removed from Memory") are Marathi (the default is now English; the English question still gets an English answer)
    await askLive(t, srv);
    expect(srv.aiStreamed.length, 2, reason: 'each step asked word by word');
    expect(srv.calls.where((c) => c == 'mech:getAiReply'), isEmpty, reason: 'nothing asked in one piece');
    expect(srv.aiLookups, [{'name': 'remember', 'args': {'note': 'He wants the answers short.'}}]);
    expect(find.text('Memory – kept'), findsOneWidget);
    expect(find.textContaining('Noted – I will keep my answers short.'), findsOneWidget);
    expect(find.textContaining('first words'), findsOneWidget, reason: 'the Admin sees when its first words came');
    expect(find.text('Thinking…'), findsNothing);
    expect(find.textContaining('what the server sends after the end'), findsNothing, reason: 'read no further than the last line');
    expect(find.text('Kept in memory: He wants the answers short.'), findsOneWidget);
    // kept after the answer – as he saw it
    final id = srv.aiChats.keys.singleWhere((k) => k != 'Cmgold00abc123');
    expect(RegExp(r'^C[0-9a-z]{6,30}$').hasMatch(id), true);
    final kept = srv.aiChats[id]!, km = kept['msgs'] as List;
    expect([kept['title'], kept['n'], km.first, km.last, km.length],
        ['remember that I want the answers short', 1, {'r': 'me', 't': 'remember that I want the answers short'}, {'r': 'bot', 't': 'Noted – I will keep my answers short.'}, 3]);
    expect('${(km[1] as Map)['t']}', startsWith('Looked up: · Memory – kept · claude-sonnet-5-5 · '));
    // "Take it out" under the answer
    await tapK(t, 'ai-unkeep-3');
    await net(t);
    expect(srv.aiMemory.map((m) => m['id']), [2]);
    expect(find.text('Memory मधून काढले.'), findsOneWidget);
    expect(find.byKey(const Key('ai-unkeep-3')), findsNothing);
    // History: the newest first; one opened again goes on as the same chat
    await tapK(t, 'ai-hist');
    await net(t);
    expect(find.byType(AiHistoryScreen), findsOneWidget);
    expect(find.text('तुमच्या chats'), findsOneWidget);
    expect(find.text('हे फक्त तुम्हालाच दिसते – आणि फक्त या site चे.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ai-chat-0')), matching: find.text('remember that I want the answers short')), findsOneWidget, reason: 'the newest first');
    expect(find.descendant(of: find.byKey(const Key('ai-chat-1')), matching: find.text('diesel of yesterday')), findsOneWidget);
    expect(find.textContaining('· 1 प्रश्न'), findsNWidgets(2));
    await tapK(t, 'ai-chat-1');
    await net(t);
    expect(find.byType(AiHistoryScreen), findsNothing);
    expect(find.textContaining('History मधून उघडली ('), findsOneWidget);
    expect(find.textContaining('180 L yesterday.'), findsOneWidget);
    expect(find.text('Diesel issues 13-10-2026'), findsOneWidget);
    expect(find.textContaining('Noted – I will keep'), findsNothing);
    srv.aiScript.add({'parts': [{'text': 'Yesterday **180 L** – more because of the night shift.'}], 'model': 'claude-sonnet-5-5'});
    await t.enterText(find.byKey(const Key('ai-in')), 'why was it so much');
    await tapK(t, 'ai-send');
    await net(t);
    await net(t);
    expect(srv.aiStreamed.last['contents'], [
      {'role': 'user', 'parts': [{'text': 'diesel of yesterday'}]},
      {'role': 'model', 'parts': [{'text': '180 L yesterday.'}]},
      {'role': 'user', 'parts': [{'text': 'why was it so much'}]},
    ], reason: 'the chat goes on from its questions and answers');
    final old = srv.aiChats['Cmgold00abc123']!;
    expect([old['n'], [for (final m in old['msgs'] as List) (m as Map)['r']], srv.aiChats.length], [2, ['me', 'src', 'bot', 'me', 'src', 'bot'], 2]);
    expect((old['msgs'] as List).any((m) => '${(m as Map)['t']}'.contains('History')), false, reason: 'its note is not kept');
    // Memory: his notes, × takes one out (a save, with its number)
    await tapK(t, 'ai-mem');
    await net(t);
    expect(find.byType(AiMemoryScreen), findsOneWidget);
    expect(find.text('He calls the Dispenser "the pump".'), findsOneWidget);
    expect(find.byKey(const Key('ai-note-3')), findsNothing, reason: 'taken out under the answer');
    expect(find.text('नवीन नोंदीसाठी "लक्षात ठेव …" असे सांगा; × ने काढा.'), findsOneWidget);
    await tapK(t, 'ai-forget-2');
    await net(t);
    expect(srv.aiMemory, isEmpty);
    expect(srv.calls.where((c) => c == 'mech:aiMemoryDel+rid').length, 2);
    expect(find.byKey(const Key('ai-mem-none')), findsOneWidget);
    // a site without step 1zk: said so
    srv.aiStep = false;
    await t.pageBack();
    await net(t);
    await tapK(t, 'ai-hist');
    await net(t);
    expect(find.byKey(const Key('ai-hist-off')), findsOneWidget);
    expect(find.textContaining('supabase_step1zk_ai_memory.sql'), findsOneWidget);
  });

  testWidgets('(3.61.0 – Mechanical update-186) Ask word by word – the way back: the stream cut after words → asked once more in one piece (its words gone); the service\'s own answer before a word (no credit, busy) → said, not asked twice', (t) async {
    phone(t);
    forgetChat();
    final srv = liveSrv()..aiStreamHow.addAll(['busy', 'credit', 'busy0']);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await tapK(t, 'home-ask');
    await net(t);
    srv.aiScript.add({'parts': [{'text': 'In one piece after the cut.'}], 'model': 'claude-haiku-5-5'});
    Future<void> ask(String q) async {
      await t.enterText(find.byKey(const Key('ai-in')), q);
      await tapK(t, 'ai-send');
      await net(t);
      await net(t);
    }

    await ask('who took the most diesel today and why');
    expect(srv.calls.where((c) => c == 'mech:getAiReply').length, 1);
    expect(find.textContaining('In one piece after the cut.'), findsOneWidget);
    expect(find.textContaining('The first words of'), findsNothing);
    await ask('why so much diesel today');
    expect(find.textContaining('The Lion service has no credit left (Claude'), findsWidgets);
    await ask('why so much diesel yesterday');
    expect(find.textContaining('The Lion service is busy right now (529) – that is on its side'), findsWidgets);
    expect(srv.calls.where((c) => c == 'mech:getAiReply').length, 1, reason: 'the service\'s own answer is not asked twice');
    expect(srv.aiStreamed.length, 3);
  });

  testWidgets('(3.61.0 – Mechanical update-186) Talk: each sentence said while the answer is written; 🎙 while it speaks – it stops at once and listens (the talk goes on, the rest of that answer not said); then it listens again by itself; 3 silences end it', (t) async {
    phone(t);
    forgetChat();
    final srv = FakeServer()
      ..aiOn = true
      ..aiStream = true;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    final heard = <String>['why so much diesel today', 'why so much diesel yesterday', '', '', ''];
    final said = <String>[];
    var stops = 0;
    final oL = voice.listenOnce, oS = voice.sayAloud, oSL = voice.stopListening, oSS = voice.stopSaying;
    addTearDown(() {
      voice.listenOnce = oL;
      voice.sayAloud = oS;
      voice.stopListening = oSL;
      voice.stopSaying = oSS;
    });
    voice.listenOnce = (lang, h) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final w = heard.isEmpty ? '' : heard.removeAt(0);
      h(w);
      return w;
    };
    voice.sayAloud = (text, lang) async {
      said.add(text);
      await Future<void>.delayed(const Duration(milliseconds: 400)); // (a sentence takes a while to say)
    };
    voice.stopListening = () async {};
    voice.stopSaying = () async => stops++;
    srv.aiScript.addAll([
      {'parts': [{'text': 'Diesel today: 240 L in 4 entries. The most went to MH-25-AJ-2169: 80 L.'}], 'model': 'claude-sonnet-5-5'},
      {'parts': [{'text': 'Yesterday 180 L.'}], 'model': 'claude-sonnet-5-5'},
    ]);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapK(t, 'home-ask');
    await net(t);
    await t.tap(find.byKey(const Key('ai-mic')));
    // heard → asked word by word → its first sentence said (each sentence on its own)
    for (var i = 0; i < 60 && said.isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 10));
    }
    expect(said, ['Diesel today: 240 L in 4 entries.']);
    expect(find.descendant(of: find.byKey(const Key('ai-live-text')), matching: find.textContaining('🎙')), findsOneWidget, reason: 'it tells him he can speak now');
    // he presses the microphone while it speaks: it stops and listens at once
    final n = stops;
    await t.tap(find.byKey(const Key('ai-mic')));
    await t.pump();
    expect(stops, greaterThan(n));
    for (var i = 0; i < 6; i++) {
      await net(t);
    }
    expect(srv.aiStreamed.length, 2, reason: 'the talk went on: the next question heard and asked');
    expect(said, ['Diesel today: 240 L in 4 entries.', 'Yesterday 180 L.'], reason: 'the rest of the first answer was not said');
    expect(heard, isEmpty);
    expect(find.byKey(const Key('ai-live')), findsNothing, reason: '3 silences: the talk ends');
    expect(srv.calls.where((c) => c == 'mech:getAiReply'), isEmpty);
  });

  testWidgets('(3.61.0 – Mechanical update-186) pictures: the note it kept, with "Take it out"; History; Memory', (t) async {
    phone(t);
    forgetChat();
    final srv = liveSrv();
    await askLive(t, srv);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/70_ai_kept.png'));
    await tapK(t, 'ai-hist');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/71_ai_history.png'));
    await t.pageBack();
    await net(t);
    await tapK(t, 'ai-mem');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/72_ai_memory.png'));
  }, tags: ['golden']);

  // (3.95.0, with rcl-purchase "Purchase Phase 2" and rcl-store step 10) Purchase Orders – the master in Purchase, its copy at the site (D-2)
  testWidgets('(3.95.0) Purchase Orders: an approved CS → Make PO (the GST % the supplier did not give typed) → at the site; the PO list; cancelled with why', (t) async {
    phone(t);
    final srv = FakeServer()..purSite = true;
    srv.purCs[1]!['status'] = 'Approved';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    Future<void> card(String key, {bool tap = true}) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await seen(t, find.byKey(Key(key)));
      await settle(t, 300);
      if (!tap) return;
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    Future<void> type(String key, String v) => t.enterText(find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)), v);
    await toSiteHome(t); // (3.174.0) the Purchase opens from its tile on the site home
    await seen(t, find.text('Purchase'));
    await settle(t, 400);
    await t.tap(find.text('Purchase'));
    await net(t);
    expect(find.byKey(const Key('pur-po')), findsOneWidget, reason: 'the Purchase Orders card');
    await card('pur-cs');
    await card('prq-row-1');
    expect(find.byKey(const Key('pcs-view')), findsOneWidget);
    await card('pcs-po-make-2-S1');
    expect(find.byKey(const Key('ppf-form')), findsOneWidget);
    expect([for (final x in srv.purSent) x['action']].where((a) => a == 'poNew').length, 1);
    await card('ppf-gst-2', tap: false);
    await type('ppf-gst-2', '18');
    await settle(t, 300);
    await card('ppf-sum', tap: false);
    expect(find.text('₹1,30,800.00'), findsOneWidget, reason: '2 × 55,000 + GST 18 % + freight 1,000');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9zd_pur_po_form.png'));
    await card('ppf-save');
    await t.tap(find.text('Make the PO').last);
    await net(t);
    final mk = srv.purSent.lastWhere((x) => x['action'] == 'poMake');
    expect([mk['cs'], mk['vendor'], mk['site'], mk['date'], mk['need_by'], mk['pay_terms'], mk['gst']], [1, 2, 'S1', '2026-10-14', '2026-10-20', 'Advance', {'2': '18'}]);
    expect(find.byKey(const Key('ppv-view')), findsOneWidget, reason: 'the PO opened');
    expect(find.textContaining('At the site in its Store as PO 21'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9ze_pur_po.png'));
    await t.pageBack();
    await net(t);
    expect(srv.purPos.length, 1);
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- the PO list → the PO → cancelled with why (no GRN yet)
    await card('pur-po');
    expect(find.byKey(const Key('ppo-row-1')), findsOneWidget);
    await card('ppo-row-1');
    await card('ppv-cancel');
    await t.enterText(find.byKey(const Key('note-box')), 'Wrong rate');
    await t.tap(find.byKey(const Key('note-ok')));
    await net(t);
    final cn = srv.purSent.lastWhere((x) => x['action'] == 'poCancel');
    expect([cn['no'], cn['ver'], cn['why']], [1, 1, 'Wrong rate']);
    expect(find.textContaining('Cancelled by Sujit Mule'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.95.0) Store: a PO of the Purchase Department is read-only at the site – "From Purchase", no Change / Cancel / Delete / Close', (t) async {
    phone(t);
    final srv = FakeServer()
      ..storeWf = true
      ..storePurPo = true
      ..storePages = {...FakeServer().storePages, 'purchase': 'Edit'};
    await openStoreWork(t, server: srv);
    await reach(t, 'sw-po', 'st-work');
    await tapK(t, 'sw-po');
    await net(t);
    expect(find.byKey(const Key('po-pur-S1-21'), skipOffstage: false), findsOneWidget);
    expect(find.text('From Purchase – PO-0001', skipOffstage: false), findsOneWidget);
    for (final k in ['po-edit-S1-21', 'po-cancel-S1-21', 'po-del-S1-21', 'po-close-S1-21', 'po-ok-S1-21']) {
      expect(find.byKey(Key(k), skipOffstage: false), findsNothing, reason: k);
    }
    expect(find.byKey(const Key('po-edit-S1-1'), skipOffstage: false), findsOneWidget, reason: 'the site\'s own PO as before');
  });

  // (3.95.0, with rcl-engineering "Engineering 2B") the Measurement Book
  testWidgets('(3.95.0) Engineering: the Measurement Book – another\'s page check-measured; a new page from the reports (a width corrected, a stretch not approved by the IE left out); the abstract', (t) async {
    phone(t);
    final srv = FakeServer()..engSite = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    Future<void> card(String key, {bool tap = true}) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await seen(t, find.byKey(Key(key)));
      await settle(t, 300);
      if (!tap) return;
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    Future<void> type(String key, String v) => t.enterText(find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)), v);
    await toSiteHome(t); // (3.174.0) the Engineering opens from its tile on the site home
    await seen(t, find.text('Engineering'));
    await settle(t, 400);
    await t.tap(find.text('Engineering'));
    await net(t);
    await card('eng-mb');
    expect(find.byKey(const Key('emb-row-MB-0001')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9zf_eng_mb.png'));
    // ---- Engineer One's page: check-measured (never one's own)
    await card('emb-row-MB-0001');
    expect(find.byKey(const Key('emb-view')), findsOneWidget);
    await card('emb-ok');
    await t.tap(find.byKey(const Key('emb-chk-ok')));
    await net(t);
    final ck = srv.engSent.lastWhere((x) => x['action'] == 'mbCheck');
    expect([ck['no'], ck['ver'], ck['chk_day']], ['MB-0001', 1, '2026-10-14']);
    expect(srv.engMb.first['status'], 'Check-measured');
    expect(find.byKey(const Key('emb-ok')), findsNothing, reason: 'locked once check-measured');
    await t.pageBack();
    await net(t);
    // ---- a new MB page: the work of the last 7 days not measured
    await t.tap(find.byKey(const Key('emb-new')));
    await net(t);
    await card('emb-find');
    final of = srv.engSent.lastWhere((x) => x['action'] == 'mbOffer');
    expect([of['work'], of['layer'], of['side'], of['from'], of['to']], ['W-001', 'L1', '', '2026-10-08', '2026-10-14']);
    await card('emb-w-k1', tap: false);
    await type('emb-w-k1', '7.9');
    await type('emb-rem-k1', 'measured 7.9 m');
    await settle(t, 300);
    await card('emb-l-k3', tap: false);
    expect(find.descendant(of: find.byKey(const Key('emb-l-k3')), matching: find.textContaining('Not approved by the IE – not finished')), findsOneWidget, reason: 'the stretch the IE did not approve: left out');
    await card('emb-tot', tap: false);
    expect(find.text('2 lines ticked · 1,161 cum'), findsOneWidget, reason: '300 × 7.9 × 0.3 + 200 × 7.5 × 0.3');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9zg_eng_mb_new.png'));
    await card('emb-save');
    final sv = srv.engSent.lastWhere((x) => x['action'] == 'mbSave');
    expect([sv['work'], sv['layer'], sv['mb_day'], (sv['lines'] as List).length, (sv['lines'] as List).first],
        ['W-001', 'L1', '2026-10-14', 2, {'key': 'k1', 'w': '7.9', 'mm': '300', 'remark': 'measured 7.9 m', 'skip': ''}]);
    expect(find.byKey(const Key('emb-view')), findsOneWidget, reason: 'the new page opened');
    await t.pageBack();
    await net(t);
    // ---- the abstract for the RA bill
    await t.tap(find.byKey(const Key('emb-t-abs')));
    await net(t);
    expect(find.text('2,487.5 cum', skipOffstage: false), findsOneWidget);
  }, tags: ['golden']);

  // (3.103.0, rcl-hr – asked 12-11-2026: "PURN HR MODUAL … WEB AND APP") the app's own attendance screen
  testWidgets('(3.103.0) HR – my attendance: inside → selfie → IN; outside, a poor reading, Developer Options, a made-up location: nothing sent; no network: kept on the phone and sent later as the same punch; another phone; my month; "My HR"', (t) async {
    phone(t);
    final kit = FakeAttendKit()..hw = 'c' * 64; // (27-11-2026, rcl-hr step 22) the phone's DRM number goes with the day and every punch
    AttendKit.kit = kit;
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => selfie;
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()..hrSite = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    // (3.115.0) the HR tile opens the attendance app itself now (test further down); this test is of the Attendance page
    Future<void> openHr() async {
      Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(const AttendanceScreen())).ignore();
      await net(t);
    }

    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }


    // (what was asked of HR – without the quiet look for his team's requests after every reading, and – 20-11-2026 – without the
    // documents gate's one check when the app opens: its own test is "(3.151.0) documents gate")
    // ((23-11-2026) the Mess card's own question – falconCard – is not one of the attendance's; (3.191.0) nor Lion's quiet look – myDocCheck)
    List<String> acts() => [for (final x in srv.hrSent) if (x['action'] != 'teamRegs' && x['action'] != 'teamLeaves' && x['action'] != 'myGate' && x['action'] != 'falconCard' && x['action'] != 'myDocCheck') '${x['fn'] ?? x['action']}'];
    await openHr();
    expect(srv.hrSent.where((x) => x['action'] == 'myGate').length, 1, reason: 'the documents gate asks once, when the app opens');
    expect(acts(), ['sso', 'myAttend']);
    expect(srv.calls.where((c) => c.startsWith('portal:go:hr:')).length, 1, reason: 'a ticket of the Portal for the module hr');
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'myAttend')['device_id'], 'and-test-phone-1');
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'myAttend')['hw'], 'c' * 64, reason: '(step 22) the same phone, whichever app');
    expect(find.textContaining('Not marked yet'), findsOneWidget);
    expect(find.textContaining('Site office'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_home.png'));
    // ---- outside: said with the metres, nothing sent, no selfie asked
    kit.lat = 18.53;
    await tapKey('att-punch');
    expect(find.textContaining('outside your work location'), findsOneWidget);
    expect(find.textContaining('Outside –'), findsOneWidget);
    expect(acts(), ['sso', 'myAttend']);
    expect(kit.files.keys.where((k) => k.contains('_q_')), isEmpty);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_outside.png'));
    expect(find.byKey(const Key('att-punch')), findsNothing, reason: '(3.200.0) outside his work place: no "Slide to mark IN"');
    expect(find.byKey(const Key('att-outside')), findsOneWidget, reason: '"Punch in from here – with reason" is the way from outside');
    kit.lat = 18.52;
    await t.pump(const Duration(seconds: 21));
    await net(t);
    expect(find.byKey(const Key('att-punch')), findsOneWidget, reason: '(3.200.0) inside again: the place read again by itself – the slide is back');
    expect(find.byKey(const Key('att-outside')), findsNothing);
    // ---- a poor reading, a made-up location, Developer Options: nothing sent
    kit.acc = 400;
    await tapKey('att-punch');
    expect(find.textContaining('not exact enough yet (400 m)'), findsOneWidget);
    kit.acc = 12;
    kit.mocked = true;
    await tapKey('att-punch');
    expect(find.textContaining('made-up location'), findsOneWidget);
    kit.mocked = false;
    kit.dev = true;
    await tapKey('att-punch');
    expect(find.byKey(const Key('att-dev')), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('att-punch'))).onPressed, null, reason: 'Developer Options ON: the button is off');
    expect(acts(), ['sso', 'myAttend']);
    kit.dev = false;
    await t.tap(find.byTooltip('Refresh'));      // (back from Settings: read again)
    await net(t);
    expect(find.byKey(const Key('att-dev')), findsNothing);
    // ---- inside: the selfie, then IN – the photo to its place, the punch with this phone's number, the server's clock
    await tapKey('att-punch');
    final pin = srv.hrSent.lastWhere((x) => x['action'] == 'punch');
    expect([pin['kind'], pin['lat'], pin['accuracy_m'], pin['dev_options'], pin['mock'], (pin['device'] as Map)['id'], pin.containsKey('offline')], ['in', 18.52, 12, false, false, 'and-test-phone-1', false]);
    expect((pin['device'] as Map)['hw'], 'c' * 64, reason: '(step 22) the phone\'s DRM number with the punch');
    expect(srv.hrPhotos.keys.toList(), [pin['client_id']]);
    expect(srv.hrPhotos.values.first > 100, true);
    expect(find.textContaining('IN marked at 10:30'), findsOneWidget);
    expect(find.text('IN 10:30'), findsOneWidget);
    expect(kit.files.keys.where((k) => k.contains('_q_')), isEmpty, reason: 'sent: nothing stays on the phone');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_in.png'));
    // ---- (3.164.0, his decision of 21-11-2026) no network: NOTHING is kept on the phone any more – it says so; OUT is marked when the
    // network is back, as any punch (the phone's own key goes with every punch – the same key, never in the phone's files)
    srv.hrNet = false;
    kit.counter = 5000000 + 600000;
    kit.clock += 600000;
    await tapKey('att-punch');
    expect(find.textContaining('attendance is marked only with the network on'), findsOneWidget);
    expect(find.byKey(const Key('att-kept-out')), findsNothing);
    expect(kit.files.keys.where((k) => k.contains('_q_')), isEmpty, reason: 'nothing of the punch is kept');
    expect(srv.hrPunches.length, 1);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_nonet.png'));
    srv.hrNet = true;
    await tapKey('att-punch');
    final pout = srv.hrSent.lastWhere((x) => x['action'] == 'punch');
    expect([pout['kind'], pout['offline'] == true], ['out', false]);
    final keys = {for (final x in srv.hrSent.where((x) => x['action'] == 'punch')) '${(x['device'] as Map)['key']}'};
    expect(keys.length, 1, reason: 'one key for this phone');
    expect(keys.first.length, 43, reason: '32 random bytes');
    expect(kit.files.values.whereType<String>().any((v) => v.contains(keys.first)), isFalse, reason: 'the key is not in the phone\'s files');
    expect(srv.hrPunches.length, 2);
    kit.lat = 18.52;
    // ---- my month: each day with what it counts as, the month's count; a day gone is asked to be set right
    await tapKey('att-month');
    expect(find.text('Oct 2026'), findsOneWidget);
    expect(find.byKey(const Key('att-m-paid')), findsOneWidget);
    expect(find.textContaining('working days so far'), findsOneWidget);
    for (final e in {'P': '1', 'HD': '0', 'A': '1', 'L': '0'}.entries) {
      expect(t.widget<Text>(find.byKey(Key('att-t-${e.key}'))).data, e.value, reason: 'the month\'s count: ${e.key}');
    }
    expect(find.byKey(const Key('att-d-2026-10-12')), findsOneWidget);
    expect(find.byKey(const Key('att-d-2026-10-13')), findsOneWidget);
    expect(find.byKey(const Key('att-d-2026-10-14')), findsOneWidget);
    expect(find.byKey(const Key('att-d-2026-10-15')), findsNothing, reason: 'a day to come is not listed');
    expect(find.textContaining('Absent'), findsWidgets);
    // (3.156.0) the month he approved: how much of it he was there, the late days, his average IN, the hours – counted in the app
    expect(find.byKey(const Key('att-hero')), findsOneWidget);
    expect(find.byKey(const Key('att-i-hours')), findsNothing, reason: '(3.184.0) no hours worked anywhere – his word of 02-12-2026');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_month.png'));
    // (3.107.0) the month is a calendar: a day is opened under it by a touch; a day gone has "Regularize"; (3.267.0) today stands under it from the start
    await tapKey('att-d-2026-10-14');
    expect(find.byKey(const Key('att-day')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_month_day.png'));
    expect(find.byKey(const Key('att-ask')), findsNothing, reason: 'today is marked with the phone – not asked for');
    await tapKey('att-d-2026-10-12');
    expect(find.byKey(const Key('reg-send')), findsNothing, reason: 'the day is opened first');
    await tapKey('att-ask');
    // (3.108.0) the form is a page of its own: "Set a day right" – the day, what it counts as now, IN, OUT, the reason
    expect(find.byKey(const Key('reg-send')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('reg-day')), matching: find.textContaining('12')), findsWidgets);
    expect(find.byKey(const Key('reg-now')), findsOneWidget);
    // (3.185.0) the time is chosen on a slide – hour, minute, AM / PM; no clock to tap
    expect(find.descendant(of: find.byKey(const Key('reg-in')), matching: find.text('Select')), findsOneWidget);
    await tapKey('reg-in');
    expect(find.byKey(const Key('tm-sheet')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('tm-big'))).data, '09:00 AM', reason: 'IN stands on 09:00 AM');
    t.widget<CupertinoPicker>(find.byKey(const Key('tm-m'))).scrollController!.jumpToItem(5);
    await settle(t, 300);
    expect(t.widget<Text>(find.byKey(const Key('tm-big'))).data, '09:05 AM');
    await tapKey('tm-done');
    expect(find.byKey(const Key('tm-sheet')), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('reg-in')), matching: find.text('09:05 AM')), findsOneWidget);
    await tapKey('reg-out');
    expect(t.widget<Text>(find.byKey(const Key('tm-big'))).data, '06:00 PM', reason: 'OUT stands on 06:00 PM');
    t.widget<CupertinoPicker>(find.byKey(const Key('tm-m'))).scrollController!.jumpToItem(10);
    await settle(t, 300);
    t.widget<CupertinoPicker>(find.byKey(const Key('tm-ap'))).scrollController!.jumpToItem(0);
    await settle(t, 300);
    expect(t.widget<Text>(find.byKey(const Key('tm-big'))).data, '06:10 AM');
    t.widget<CupertinoPicker>(find.byKey(const Key('tm-ap'))).scrollController!.jumpToItem(1);
    await settle(t, 300);
    await tapKey('tm-done');
    expect(find.descendant(of: find.byKey(const Key('reg-out')), matching: find.text('06:10 PM')), findsOneWidget);
    expect([hm12('00:15'), hm12('12:00'), hm12('23:59'), hm12('')], ['12:15 AM', '12:00 PM', '11:59 PM', '']);
    await t.enterText(find.byKey(const Key('reg-why')), 'x');
    await t.ensureVisible(find.byKey(const Key('reg-send')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('reg-send')));
    await net(t);
    expect(find.textContaining('at least 5 letters'), findsOneWidget, reason: 'the server\'s refusal is shown in the form');
    await t.enterText(find.byKey(const Key('reg-why')), 'Phone was dead');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_request.png'));
    await t.ensureVisible(find.byKey(const Key('reg-send')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('reg-send')));
    await net(t);
    final rq = srv.hrSent.lastWhere((x) => x['action'] == 'regAsk');
    expect([rq['day'], rq['in_time'], rq['out_time'], rq['out_next_day'], rq['reason']], ['2026-10-12', '09:05', '18:10', false, 'Phone was dead']);
    expect(find.byKey(const Key('reg-send')), findsNothing);
    await settle(t, 4000);      // (the message goes)
    await tapKey('att-m-next');
    expect(find.text('Oct 2026'), findsOneWidget, reason: 'not a month to come');
    await tapKey('att-m-prev');
    expect(find.text('Sep 2026'), findsOneWidget);
    expect(find.textContaining('No punch in this month'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // ---- (3.108.0) "Requests": his own, the newest first – where each stands
    await tapKey('att-reqs');
    expect(find.byKey(const Key('regs-new')), findsOneWidget);
    expect(find.byKey(const Key('reg-1')), findsOneWidget);
    // (3.156.0) "Regularization": the request is a card with its road, and in words who it is with
    expect(find.descendant(of: find.byKey(const Key('reg-1')), matching: find.textContaining('09:05')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('reg-1')), matching: find.textContaining('Pending')), findsWidgets);
    expect(find.descendant(of: find.byKey(const Key('reg-1')), matching: find.textContaining('HR')), findsWidgets);
    expect(find.text('My regularization'), findsWidgets);
    expect(find.byKey(const Key('regs-t-team')), findsNothing, reason: 'nobody reports to him: no "To approve"');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_regs.png'));
    await tapKey('reg-open-1');
    expect(find.byKey(const Key('regd-page')), findsOneWidget);
    expect([for (final k in ['regd-state', 'regd-waits']) t.widget<Text>(find.byKey(Key(k))).data], ['PENDING APPROVAL', 'With HR']);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_reg_open.png'));
    await t.pageBack();
    await net(t);
    expect(find.byKey(const Key('regs-team')), findsNothing, reason: 'nobody reports to him: nothing to approve');
    await t.pageBack();
    await net(t);
    // ---- (3.108.0) Leave: the balance, this month, used; "+ Apply for leave" – the form; the request waits; taken back by a touch
    await tapKey('att-leave');
    expect(find.byKey(const Key('leave-hero')), findsOneWidget); // (3.155.0) the card he chose: the balance in gold, "+ Apply", the strip
    expect([for (final k in ['bal', 'add', 'used']) t.widget<Text>(find.byKey(Key('leave-$k'))).data], ['3', '4', '1']);
    // (3.241.0) no Rules / Ledger in the app – Waiting · Approved · Rejected
    expect(find.byKey(const Key('leave-t-how')), findsNothing);
    expect(find.byKey(const Key('leave-t-wait')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_leave.png'));
    await tapKey('leave-new');
    expect([for (final k in ['la-days', 'la-after']) t.widget<Text>(find.byKey(Key(k))).data], ['1 day', '2 days'], reason: '(3.155.0) his balance now → after approval, at the top');
    await t.tap(find.byKey(const Key('leave-part-first')));
    await settle(t, 300);
    expect([for (final k in ['la-days', 'la-after']) t.widget<Text>(find.byKey(Key(k))).data], ['0.5 day', '2.5 days']);
    await t.tap(find.byKey(const Key('leave-send')));
    await net(t);
    expect(find.textContaining('at least 3 letters'), findsWidgets, reason: 'the server\'s refusal is shown in the form');
    await t.enterText(find.byKey(const Key('leave-why')), 'Family function');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_leave_ask.png'));
    await t.tap(find.byKey(const Key('leave-send')));
    await net(t);
    final lq = srv.hrSent.lastWhere((x) => x['action'] == 'leaveAsk');
    expect([lq['from'], lq['to'], lq['part'], lq['reason']], ['2026-10-14', '2026-10-14', 'first', 'Family function']);
    expect(find.byKey(const Key('leave-send')), findsNothing);
    expect(find.byKey(const Key('lv-1')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('lv-1')), matching: find.textContaining('14')), findsWidgets);
    await settle(t, 4000);      // (the message goes)
    // (3.147.0) a touch opens the request: where it stands, its history; "Delete this leave" while it waits
    await tapKey('lv-open-1');
    expect(find.byKey(const Key('lvd-page')), findsOneWidget);
    expect([for (final k in ['lvd-state', 'lvd-waits']) t.widget<Text>(find.byKey(Key(k))).data], ['PENDING APPROVAL', 'With HR'], reason: 'a server of before: the level says it');
    expect(find.byKey(const Key('lvd-change')), findsNothing, reason: 'a server of before: no change of days');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_leave_detail.png'));
    await tapKey('lvd-delete');
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'leaveCancel')['id'], 1);
    expect(find.byKey(const Key('lvd-page')), findsNothing);
    await settle(t, 4000);      // (the message goes – before the next pictures)
    await tapKey('leave-t-no'); // (3.241.0) a deleted request stands under "Rejected"
    expect(find.text('Deleted'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // ---- (3.147.0, rcl-hr of 19-11-2026: "1 to 10 … 5 tarkela aloy … sign in krayla gelo tr app error deil ani suggestions deil")
    // today is a day of his approved leave: no IN – the card says so; "Change leave days" → "Back at work today" → saved → IN is open
    srv.hrPaper = true;
    srv.hrLeaves.insert(0, {'id': 9, 'mine': true, 'code': 'E00012', 'name': 'Sujit Mule', 'from': '2026-10-12', 'to': '2026-10-16', 'part': 'full', 'days': 5, 'reason': 'Native place', 'status': 'approved', 'level': 2, 'steps': [], 'note': '',
      'can': {'delete': false, 'change': true}, 'history': [{'kind': 'asked', 'by': 'Sujit Mule', 'at': '2026-10-01T05:00:00.000Z', 'from': '2026-10-12', 'to': '2026-10-16', 'days': 5}, {'kind': 'approved', 'by': 'Priya (HR)', 'at': '2026-10-02T05:00:00.000Z'}]});
    srv.hrLeaveToday = {'id': 9, 'from': '2026-10-12', 'to': '2026-10-16', 'status': 'approved', 'days': 5};
    await t.tap(find.byTooltip('Refresh'));
    await net(t);
    expect(find.byKey(const Key('att-onleave')), findsOneWidget);
    expect(find.textContaining('Leave 12-10-2026 – 16-10-2026. To work today, make your leave shorter'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_onleave.png'));
    await tapKey('att-leave-change');
    expect(find.byKey(const Key('lc-page')), findsOneWidget);
    expect(find.text('Back at work today – leave 12-10-2026 – 13-10-2026'), findsOneWidget);
    await tapKey('lc-back');
    expect(find.textContaining('The leave remains approved'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_leave_change.png'));
    await tapKey('lc-save');
    await net(t);
    // (saved → back on the attendance page → it is read again: the phone's store and the server, one after another)
    for (var i = 0; i < 10 && (find.text('Your leave is changed. Please mark IN now.').evaluate().isEmpty || find.byKey(const Key('lc-page')).evaluate().isNotEmpty); i++) {
      await net(t);
    }
    expect(find.byKey(const Key('lc-page')), findsNothing);
    final ch = srv.hrSent.lastWhere((x) => x['action'] == 'leaveChange');
    expect([ch['id'], ch['from'], ch['to'], ch.containsKey('files')], [9, '2026-10-12', '2026-10-13', false], reason: 'shorter: no reason, no paper');
    expect(find.byKey(const Key('att-onleave')), findsNothing, reason: 'read again: today is no leave day');
    expect(find.text('Your leave is changed. Please mark IN now.'), findsOneWidget);
    srv.hrPaper = false;
    // ---- (3.191.0, rcl-hr step 31) LION: his PAN card is not there and he had his one warning – the card says why in English,
    // मराठी and हिंदी with "Upload documents" → My documents; back with every paper right: the card is gone
    srv.hrLion = {'ready': true, 'checked': true, 'held': true, 'warned': true, 'words': {'en': 'LION: your IN / OUT is stopped – PAN card (not uploaded). Upload them first (My HR → Documents), then mark IN / OUT.', 'mr': 'LION: तुमचे IN / OUT थांबवले आहे – PAN कार्ड (upload केलेले नाही). आधी ते upload करा (My HR → Documents), मग IN / OUT करा.', 'hi': 'LION: आपका IN / OUT रोका गया है – PAN कार्ड (upload नहीं किया). पहले इन्हें upload करें (My HR → Documents), फिर IN / OUT करें।'}, 'papers': [{'kind': 'aadhaar', 'name': {'en': 'Aadhaar card', 'mr': 'आधार कार्ड', 'hi': 'आधार कार्ड'}, 'state': 'ok', 'reason': null}, {'kind': 'pan', 'name': {'en': 'PAN card', 'mr': 'PAN कार्ड', 'hi': 'PAN कार्ड'}, 'state': 'missing', 'reason': {'en': 'not uploaded', 'mr': 'upload केलेले नाही', 'hi': 'upload नहीं किया'}}, {'kind': 'bank_passbook', 'name': {'en': 'bank passbook / cancelled cheque', 'mr': 'बँक पासबुक / रद्द केलेला चेक', 'hi': 'बैंक पासबुक / रद्द चेक'}, 'state': 'ok', 'reason': null}]};
    await t.tap(find.byTooltip('Refresh'));
    await net(t);
    expect(find.byKey(const Key('att-docs')), findsOneWidget);
    expect(find.textContaining('LION: your IN / OUT is stopped – PAN card'), findsOneWidget);
    expect(find.textContaining('तुमचे IN / OUT थांबवले आहे'), findsOneWidget);
    expect(find.textContaining('आपका IN / OUT रोका गया है'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_att_lion.png'));
    await t.ensureVisible(find.byKey(const Key('lion-upload')));
    srv.hrV198 = true; // (3.198.0) My documents of the server of 06-12-2026
    await tapKey('lion-upload');
    await net(t);
    expect(find.byKey(const Key('docs-page')), findsOneWidget, reason: '"Upload documents" opens My documents');
    expect(find.byKey(const Key('docs-todo-n')), findsOneWidget, reason: '(3.198.0) what is still to verify – on top');
    expect(find.byKey(const Key('docs-lion')), findsOneWidget);
    srv.hrLion = {'ready': true, 'checked': true, 'held': false, 'warned': true, 'words': null, 'papers': [{'kind': 'aadhaar', 'name': {'en': 'Aadhaar card', 'mr': 'आधार कार्ड', 'hi': 'आधार कार्ड'}, 'state': 'ok', 'reason': null}, {'kind': 'pan', 'name': {'en': 'PAN card', 'mr': 'PAN कार्ड', 'hi': 'PAN कार्ड'}, 'state': 'ok', 'reason': {'en': 'not uploaded', 'mr': 'upload केलेले नाही', 'hi': 'upload नहीं किया'}}, {'kind': 'bank_passbook', 'name': {'en': 'bank passbook / cancelled cheque', 'mr': 'बँक पासबुक / रद्द केलेला चेक', 'hi': 'बैंक पासबुक / रद्द चेक'}, 'state': 'ok', 'reason': null}]};
    await t.pageBack();
    await net(t);
    expect(find.byKey(const Key('att-docs')), findsNothing, reason: 'his papers are right: IN / OUT is open again');
    srv.hrLion = null;
    srv.hrV198 = false;
    await t.pageBack();
    await net(t);
    // ---- a person others report to: their requests wait for him first – passed on to the HR office, or refused with the reason
    srv.hrTeam = 2;
    srv.hrRegs.addAll([
      {'id': 11, 'code': 'E00020', 'name': 'Ravi Patil', 'day': '2026-10-10', 'in_time': '08:55', 'out_time': '', 'out_next_day': false, 'reason': 'Forgot IN', 'status': 'pending', 'level': 1, 'steps': []},
      {'id': 12, 'code': 'E00021', 'name': 'Asha More', 'day': '2026-10-11', 'in_time': '', 'out_time': '18:30', 'out_next_day': false, 'reason': 'No network', 'status': 'pending', 'level': 1, 'steps': []},
    ]);
    srv.hrLeaves.add({'id': 21, 'code': 'E00020', 'name': 'Ravi Patil', 'from': '2026-10-20', 'to': '2026-10-21', 'part': 'full', 'days': 2, 'reason': 'Village fair', 'status': 'pending', 'level': 1, 'steps': [], 'note': ''});
    await openHr();
    await tapKey('att-reqs');
    // (3.267.0 – his words: approvals "fkt approvals madhe") his team's requests are decided in Approvals only – not on his own page
    expect(find.byKey(const Key('reg-11')), findsNothing);
    expect(find.byKey(const Key('team-yes-11')), findsNothing);
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    // ---- his attendance is tied to another phone: said, the button off
    srv.hrBound = 'and-old-phone';
    await openHr();
    expect(find.byKey(const Key('att-other')), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('att-punch'))).onPressed, null);
    await t.pageBack();
    await net(t);
  }, tags: ['golden']);

  // (3.111.0, rcl-hr step 9 – asked 12-11-2026: "realtime face recogniz ani geofence he 2 ni haway yatle ek jari nahi zal
  // attendence mark nahi honar") the site asks for the face
  testWidgets('(3.111.0) HR – the face for attendance: registered once (five pictures), then every punch is checked first; a face that is not his: nothing is marked, nothing stays on the phone; he goes back: nothing is asked', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final face = _FakeFace();
    FaceKit.kit = face;
    var oldSelfie = 0;
    attendSelfieForTest = (_) async {
      oldSelfie++;
      return face.jpg;
    };
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
      FaceKit.kit = FaceKit();
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrFace = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await attPage(t);
    Future<void> punch() async {
      await t.ensureVisible(find.byKey(const Key('att-punch')));
      await settle(t, 300);
      await t.tap(find.byKey(const Key('att-punch')));
      await net(t);
    }

    List<String> faceActs() => [for (final x in srv.hrFaceSent) '${x['action']}'];
    int punches() => srv.hrSent.where((x) => x['action'] == 'punch').length;
    // ---- he goes back from the registration: nothing is asked of the server but the state, no punch
    face.agree = false;
    await punch();
    expect(faceActs(), ['faceState', 'faceConsentText']);
    expect([face.enrols, face.checks, punches(), srv.hrFacePics.length], [1, 0, 0, 0]);
    // ---- the registration (once): five pictures to their places, then the blink, the check of THIS punch's photo, the punch
    face.agree = true;
    await punch();
    expect(faceActs(), ['faceState', 'faceConsentText', 'faceState', 'faceConsentText', 'faceEnrolUrls', 'faceEnrol', 'faceCheck']);
    expect(srv.hrFacePics, ['tok1-front.jpg', 'tok1-left.jpg', 'tok1-right.jpg', 'tok1-up.jpg', 'tok1-down.jpg']);
    final en = srv.hrFaceSent.firstWhere((x) => x['action'] == 'faceEnrol');
    expect([en['token'], (en['device'] as Map)['id']], ['tok1', 'and-test-phone-1']);
    // (3.134.0, rcl-hr step 14) the server's consent words were shown – and what he agreed to goes with the registration
    expect(face.words?['version'], 'f1-0123456789');
    expect(en['consent'], {'version': 'f1-0123456789', 'lang': 'en'});
    final pin = srv.hrSent.lastWhere((x) => x['action'] == 'punch');
    expect(srv.hrFaceSent.last['client_id'], pin['client_id'], reason: 'the face of this very punch was checked');
    expect([face.enrols, face.checks, punches(), oldSelfie], [2, 1, 1, 0], reason: 'the face screen takes the proof photo – not the old selfie screen');
    expect(find.textContaining('IN marked at 10:30'), findsOneWidget);
    // ---- another face at OUT: the server's words, no punch, nothing kept on the phone; not registered a second time
    srv.hrFaceOk = false;
    kit.counter = 5000000 + 600000;
    kit.clock += 600000;
    await punch();
    expect(find.textContaining('does not match the registered face'), findsOneWidget);
    expect([face.enrols, face.checks, punches()], [2, 2, 1]);
    expect(faceActs().sublist(7), ['faceCheck'], reason: 'registered already: not asked again');
    expect(kit.files.keys.where((k) => k.contains('_q_')), isEmpty, reason: 'refused: nothing stays on the phone');
    // ---- his own face again: OUT
    srv.hrFaceOk = true;
    await punch();
    expect([face.checks, punches()], [3, 2]);
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'punch')['kind'], 'out');
    // ---- he goes back from the blink: nothing is sent
    final n = srv.hrFaceSent.length;
    face.blink = false;
    if (find.byKey(const Key('att-punch')).evaluate().isNotEmpty && t.widget<FilledButton>(find.byKey(const Key('att-punch'))).onPressed != null) {
      await punch();
      expect([srv.hrFaceSent.length, punches()], [n, 2]);
    }
  });

  testWidgets('(3.103.0) HR: "My HR" (hrme) opens the same screen with its own ticket', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await attPage(t);
    expect(srv.calls.where((c) => c.startsWith('portal:go:hrme:')).length, 1);
    expect(find.byKey(const Key('att-punch')), findsOneWidget);
  });

  /* (3.108.0) A PERSON WITH HR ONLY (no Mechanical at his site): the app's own pages – Home, Attendance, Leave, Me. */
  testWidgets('(3.108.0) HR only: Home (his day, this week, four tiles, "For you"), the slide marks IN; Me – my details, my documents (he attaches one), salary slips, my phone, the language', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => selfie;
    final pickWas = pickAttFiles;
    final asked = <String>[];
    pickAttFiles = (how, room) async {
      asked.add('$how:$room');
      return [(name: 'pan.jpg', bytes: selfie)];
    };
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
      pickAttFiles = pickWas;
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      // (3.114.0) his shift – the dial's ring – and a paper of his that runs out soon ("For you")
      ..hrShift = {'name': 'General', 'start': '08:30', 'end': '17:30'}
      ..hrComing = {'papers': [{'paper': 'Driving licence', 'expires_on': '2026-10-24', 'left': 10}], 'birthday': false, 'work_years': 0};
    // (the words of a language come from the app's own files – here from the test, as in lang_test: a file is not read inside a screen test)
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    expect([s.hrOnly, s.sites.length, s.stage], [true, 1, Stage.ready]);
    // (3.117.0) the phone's location is off when the app opens: he is asked at once; one press switches it on, in the app –
    // and his work place stands in green on Home (the place is read as soon as the app opens, not at IN)
    kit.gps = false;
    Uint8List? pdf;
    var pdfName = '';
    final pdfWas = attendPdfOut, logoWas = attendPdfLogo;
    attendPdfOut = (b, n) async {
      pdf = b;
      pdfName = n;
    };
    attendPdfLogo = (_) async => null; // (a file of the app is not read inside a screen test)
    addTearDown(() {
      attendPdfOut = pdfWas;
      attendPdfLogo = logoWas;
    });
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('gps-ask')), findsOneWidget);
    expect(find.text('Location is off'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_gps_off.png'));
    await t.tap(find.byKey(const Key('gps-on')));
    await net(t);
    expect([kit.gpsAsked, kit.gps], [1, true]);
    expect(find.byKey(const Key('gps-ask')), findsNothing);
    expect(t.widget<Text>(find.byKey(const Key('hh-place-text'))).data, 'Site office', reason: 'inside his work place: its name (green)');
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    // ---- Home: nothing of Mechanical is asked; his name, his day, the tiles, what waits
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
    expect(srv.calls.where((c) => c.startsWith('mech:')), isEmpty, reason: 'nothing of Mechanical');
    expect(srv.calls.where((c) => c.startsWith('portal:go:hrme:')).length, 1, reason: 'one "My HR" sign-in for the whole Home');
    expect(t.widget<Text>(find.byKey(const Key('hh-name'))).data, 'Sujit Mule');
    expect(t.widget<Text>(find.byKey(const Key('hh-big'))).data, 'Not marked yet');
    // (3.114.0) the look is Pearl until he chooses; the dial's disc marks – IN is next
    expect([HrSkin.i.on, HrSkin.i.look], [true, 'pearl']);
    // (3.153.0) the dial he approved: the server's live clock, SIGN IN, "Tap to mark"; his code, designation and manager above it
    expect(find.text('Tap to mark'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('hh-slide')), matching: find.text('PUNCH IN')), findsOneWidget, reason: '(3.159.0) the dial says PUNCH IN / PUNCH OUT');
    expect(t.widget<PunchDial>(find.byType(PunchDial)).tone, 'in', reason: '(3.158.0) he has to sign in: the green disc');
    // (3.265.0) the blue card: designation, code, department, reporting manager – no clock, no shift on Home
    expect(t.widget<Text>(find.byKey(const Key('hh-desig'))).data, 'Site Engineer');
    for (final x in ['E00012', 'Amit Patil']) {
      expect(find.descendant(of: find.byKey(const Key('hh-id')), matching: find.text(x)), findsOneWidget);
    }
    expect(find.byKey(const Key('nav-mark')), findsNothing, reason: 'one thing in one place: the dial marks');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_home_top.png'));
    // (his work locations stand between the dial and the week now: the tiles are further down)
    expect(find.byKey(const Key('hh-places')), findsOneWidget);
    expect(find.byKey(const Key('hh-map-open')), findsOneWidget, reason: '(3.266.0) the map on the left …');
    expect(find.descendant(of: find.byKey(const Key('hh-locs-list')), matching: find.text('You are here')), findsOneWidget, reason: '… his places on the right');
    // (3.269.0 – his words of 29-12-2026: "home screen war jas my team may task aahe tas ajun 2 astil my approvals my my attendace … quick action … nkoo") no Quick actions; who has no team and nothing to approve: My tasks · My attendance
    for (final k in ['hh-quick', 'hh-leave', 'hh-docs', 'hh-reqs', 'hh-slip', 'hq-appr', 'hh-team']) {
      expect(find.byKey(Key(k)), findsNothing, reason: k);
    }
    expect(find.byKey(const Key('hh-att')), findsOneWidget);
    // (3.232.0 – his words of 17-12-2026: "HOME WARUN THIS WEEK HE TAB REMOVE KR KARAN ATTENDACE AMDHUN SAGLE DISTEY") no "This week" on Home
    expect(find.byKey(const Key('hh-week'), skipOffstage: false), findsNothing);
    expect(find.byKey(const Key('hh-month'), skipOffstage: false), findsNothing);
    // (3.265.0) Home never scrolls: "For you" opens its whole list
    expect(find.byKey(const Key('hh-name')).hitTestable(), findsOneWidget);
    expect(find.byKey(const Key('hh-bell')).hitTestable(), findsOneWidget);
    expect(find.byKey(const Key('hh-bell-n')), findsNothing, reason: '(3.153.0) the bell is lit only by a notification not seen yet');
    expect(find.descendant(of: find.byKey(const Key('nav-me')), matching: find.byIcon(Icons.menu_rounded)), findsOneWidget, reason: '☰');
    expect(find.byKey(const Key('hh-for')), findsNothing, reason: '(3.266.0) no "For you" on Home');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_home.png'));
    // ---- the slide: My attendance opens to mark – IN; said big, then Home again by itself: on duty
    // (3.116.0) ONE PRESS: the dial reads his place and takes the selfie by itself – no page in between, nothing to slide
    // (3.171.0 patch 1, "location fetching … khup fast hoyla haw") Home's reading of a moment ago is not exact enough (400 m): the
    // press does not refuse it – the phone is read once more, now, asked to be exact to the site's 100 m – and IN is marked
    kit.acc = 400;
    await AttendWhere.i.read();
    expect(AttendWhere.i.fresh()?.acc, 400);
    kit.acc = 12;
    final readsBefore = kit.wants.length;
    await tapKey('hh-slide');
    expect(find.byKey(const Key('att-punch')), findsNothing);
    expect(find.byKey(const Key('att-ok-page')), findsOneWidget);
    await settle(t, 3200);
    await net(t);
    expect(find.byKey(const Key('att-punch')), findsNothing, reason: 'Home again');
    expect(srv.hrPunches.length, 1);
    expect(kit.wants.skip(readsBefore), contains(100.0), reason: '(3.171.0 patch 1) read once more, exact to the site\'s 100 m');
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'punch')['accuracy_m'], 12, reason: 'the new reading went with the punch, not the 400 m one');
    expect(t.widget<Text>(find.byKey(const Key('hh-big'))).data, 'On duty since 10:30');
    expect(t.widget<Text>(find.byKey(const Key('hh-in'))).data, '10:30');
    expect(find.byKey(const Key('hh-hours')), findsNothing, reason: '(3.184.0) Check in · Check out only – no "Total working hours"');
    expect(find.text('Total working hours'), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('hh-slide')), matching: find.text('PUNCH OUT')), findsOneWidget, reason: 'OUT is next');
    expect(t.widget<PunchDial>(find.byType(PunchDial)).tone, 'out', reason: '(3.158.0) on duty – a touch signs him out: the red disc');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_home_duty.png'));
    // ---- (3.114.0) the bar floats on all four pages: Attendance and Leave are pages of the bar (no way back, no second
    // marking bar – the bar's middle button marks); Me is the fourth
    // (3.116.0) one thing in one place: Attendance is the month – and the way to his requests
    await tapKey('hh-att');
    expect(find.byKey(const Key('att-month-page')), findsOneWidget);
    expect(find.byKey(const Key('att-page')), findsNothing);
    // (3.156.0) the way to Regularization is at the end of the longer page
    expect(find.byKey(const Key('att-v-mine')), findsOneWidget, reason: '(3.270.0) Requests beside Salary');
    for (final k in ['att-v-cal', 'att-v-leave', 'att-v-reg', 'att-v-pay']) {
      expect(find.byKey(Key(k), skipOffstage: false), findsOneWidget, reason: '(3.269.0) four parts – $k');
    }
    expect(find.byKey(const Key('att-punch')), findsNothing);
    // (3.117.0) the month as a PDF: his code and the month in its name; a real PDF
    await tapKey('att-m-pdf');
    await net(t);
    expect(pdfName, 'Attendance_E00012_2026-10.pdf');
    expect(String.fromCharCodes(pdf!.sublist(0, 5)), '%PDF-');
    expect(pdf!.length, greaterThan(1500));
    expect(find.byTooltip('Back'), findsOneWidget, reason: '(3.269.0) opened from Home');
    await t.drag(find.byKey(const Key('att-month-page')), const Offset(0, 3000)); // (back at the top for the picture)
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_attendance.png'));
    await tapKey('att-v-leave');
    expect(find.byKey(const Key('leave-page')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_leave.png'));
    await tapKey('att-v-reg');
    expect(find.byKey(const Key('regs-page')), findsOneWidget);
    await tapKey('hr-back');
    await tapKey('nav-me');
    expect(find.byKey(const Key('me-page')), findsOneWidget);
    // (3.261.0) THE MENU as the iPhone's Settings (his words: "iphone setting page kas aahe tas"; "ekach gost 2 thikani nasu nko"): his name; what is on
    // Home already – his code, designation, site, My team – is not said here again
    expect(t.widget<Text>(find.byKey(const Key('me-name'))).data, 'Sujit Mule');
    // (3.265.0 – his words: "3 line menu … adhi jas hot tasach") the menu of 3.214.0 again: his designation, code and site stand in its head
    for (final k in ['me-pct', 'me-boss', 'me-edit', 'me-team', 'me-site', 'me-mods']) {
      expect(find.byKey(Key(k)), findsNothing, reason: k);
    }
    expect(t.widget<Text>(find.byKey(const Key('me-docs-st'))).data, '4 missing');
    expect(find.descendant(of: find.byKey(const Key('nav-me')), matching: find.text('Menu')), findsOneWidget, reason: '(3.269.0 – "te menuch rahude") never "Close"');
    expect(find.descendant(of: find.byKey(const Key('nav-me')), matching: find.byIcon(Icons.close_rounded)), findsNothing);
    expect(find.byKey(const Key('nav-home')).hitTestable(), findsOneWidget, reason: 'the bar stays under the menu');
    expect(find.byKey(const Key('nav-lion')), findsOneWidget);
    expect(find.byKey(const Key('nav-att')), findsNothing);
    // ✕ closes it – back to the page he was on (Leave); the phone's Back closes it too
    await t.tap(find.byKey(const Key('nav-me')));
    await net(t);
    expect(find.byKey(const Key('me-page')), findsNothing);
    expect(find.byKey(const Key('hh-hero')), findsOneWidget, reason: 'back on Home, where he was');
    await tapKey('nav-me');
    expect(find.byKey(const Key('me-page')), findsOneWidget);
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.byKey(const Key('me-page')), findsNothing, reason: "the phone's Back closes the menu first");
    expect(find.byKey(const Key('hh-hero')), findsOneWidget);
    await tapKey('nav-me');
    expect(find.byKey(const Key('me-page')), findsOneWidget);
    // (3.153.0) My photo, My phone, Notifications, My work locations, Salary slips and Look are not rows of Me any more
    for (final k in ['me-photo', 'me-phone', 'me-notices', 'me-places', 'me-slips', 'me-look']) {
      expect(find.byKey(Key(k)), findsNothing, reason: k);
    }
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_me.png'));
    // ---- my details: to read – the account number comes masked
    await tapKey('me-details');
    expect(find.byKey(const Key('det-page')), findsOneWidget);
    expect(find.text('XXXX9012'), findsOneWidget);
    expect(find.textContaining('Still needed: Blood group'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_details.png'));
    await t.pageBack();
    await net(t);
    // ---- (3.198.0 – his rule "verified asa word use kr … lion read kru shakla nahi tr tyach timing la errror de") MY DOCUMENTS: To
    // verify on top (four needed of him), Verified below; Verify = upload – Lion reads it FIRST: not readable → nothing saved, the
    // reason at once; right → saved and Verified
    srv.hrV198 = true;
    await tapKey('me-docs');
    await net(t);
    expect(find.byKey(const Key('docs-page')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('docs-todo-n'))).data, '4');
    expect(t.widget<Text>(find.byKey(const Key('docs-sum-title'))).data, '0 of 4 verified');
    expect(t.widget<Text>(find.byKey(const Key('docs-sum-left'))).data, '4 still to verify');
    expect(find.text('Attached'), findsNothing, reason: 'the word is Verified – never "Attached"');
    await t.scrollUntilVisible(find.byKey(const Key('doc-add-education')), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('doc-add-education')), findsOneWidget, reason: 'what he can also add');
    await t.scrollUntilVisible(find.byKey(const Key('docs-sum')), -200, scrollable: find.byType(Scrollable).first);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_docs_todo.png'));
    srv.hrLionVerdict = {'why': 'unreadable', 'en': 'Lion could not read this – the photo is not clear (too dark, blurred or cut). Nothing was saved. Take the photo again in good light, the whole paper in the frame.', 'mr': 'Lion ला हे वाचता आले नाही – फोटो स्पष्ट नाही. काहीही save झाले नाही.', 'hi': 'Lion इसे पढ़ नहीं सका। कुछ भी save नहीं हुआ।'};
    await tapKey('doc-verify-pan');
    await t.tap(find.byKey(const Key('att-gallery')));
    await net(t);
    expect(find.byKey(const Key('lion-bad')), findsOneWidget, reason: 'Not verified – not saved, at once');
    expect(find.textContaining('Lion could not read this'), findsOneWidget);
    expect(srv.hrDocs, isEmpty, reason: 'nothing was saved');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_docs_lion_bad.png'));
    srv.hrLionVerdict = null;
    await tapKey('lion-file');      // "Choose file": the next file is verified at once
    await net(t);
    expect(find.byKey(const Key('lion-ok')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('lion-left'))).data, 'Verified. 3 more documents are pending.');
    expect(asked, ['gallery:1', 'gallery:1']);
    final dv = srv.hrSent.lastWhere((x) => x['action'] == 'myDocVerify');
    expect([dv['kind'], dv.containsKey('id')], ['pan', false], reason: 'no employee id is sent – the server knows who he is');
    expect(srv.hrSent.any((x) => x['action'] == 'myDocAdd'), false, reason: 'Lion verifies before anything is saved');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_docs_lion_ok.png'));
    await tapKey('lion-done');
    await net(t);
    expect(t.widget<Text>(find.byKey(const Key('docs-ok-n'))).data, '1');
    expect(t.widget<Text>(find.byKey(const Key('docs-todo-n'))).data, '3');
    expect(find.byKey(const Key('doc-ok-pan')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_docs.png'));
    // the paper: its files; ⋮ of a file → View · Replace · Edit · Delete; Edit sends the number; Delete asks first
    await t.scrollUntilVisible(find.byKey(const Key('doc-more-pan')), 200, scrollable: find.byType(Scrollable).first);
    await tapKey('doc-more-pan');
    await net(t);
    expect(find.byKey(const Key('dockind-page')), findsOneWidget);
    expect(find.text('By Lion · 14 Oct 2026, 11:00 AM'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_docs_kind.png'));
    await tapKey('dockind-more-doc1');
    expect(find.byKey(const Key('doc-m-open')), findsOneWidget);
    expect(find.byKey(const Key('doc-m-change')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_docs_more.png'));
    await t.tap(find.byKey(const Key('doc-m-edit')));
    await settle(t, 800);
    await t.enterText(find.byKey(const Key('doc-ed-number')), 'abcde1234f');
    await t.tap(find.byKey(const Key('doc-ed-save')));
    await net(t);
    final de = srv.hrSent.lastWhere((x) => x['action'] == 'myDocEdit');
    expect([de['doc'], de['number']], ['doc1', 'abcde1234f']);
    expect(find.textContaining('•••• 234F'), findsOneWidget, reason: 'read again: his PAN number – only its last four');
    await settle(t, 4000);
    await tapKey('dockind-more-doc1');
    await t.tap(find.byKey(const Key('doc-m-delete')));
    await settle(t, 800);
    expect(find.text('Delete this file?'), findsOneWidget, reason: 'Delete asks first');
    await t.tap(find.byKey(const Key('doc-del-no')));
    await settle(t, 800);
    expect(srv.hrSent.any((x) => x['action'] == 'myDocDelete'), false, reason: '"No": nothing is sent');
    // the viewer – inside the app, his paper by its link of 5 minutes; − / + zoom; Download only of his own
    await tapKey('dockind-view');
    await net(t);
    expect(find.byKey(const Key('viewer-img-0')), findsOneWidget);
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'myDocLink')['doc'], 'doc1');
    expect(t.widget<Text>(find.byKey(const Key('viewer-sub'))).data, 'Verified · added 14 Oct');
    await tapKey('viewer-in');
    expect(t.widget<Text>(find.byKey(const Key('viewer-pct'))).data, '140%');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_docs_view.png'));
    await tapKey('viewer-close');
    await net(t);
    await t.pageBack();
    await net(t);
    await t.pageBack();
    await net(t);
    expect(t.widget<Text>(find.byKey(const Key('me-docs-st'))).data, startsWith('3'), reason: 'Me is read again');
    // ---- salary slips (Home's tile – not a row of Me any more): nothing made up before payroll
    await tapKey('nav-home');
    await tapKey('hh-att');
    await tapKey('att-v-pay');
    expect(find.textContaining('No salary slip yet'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // (3.112.0, rcl-hr step 12) a locked month: what was earned, what was deducted, the net pay – as the server gave it
    srv.hrSlips = [
      {'month': '2026-10', 'net': 127400, 'pay_type': 'monthly', 'rate': 131000, 'month_days': 31, 'pay_days': 29, 'extra_days': 2, 'gross': 131500, 'total_deductions': 4100,
        'earnings': [{'label': 'Earned pay', 'amount': 122548.39}, {'label': 'Extra days', 'amount': 8451.61}, {'label': 'arrear', 'amount': 500}],
        'deductions': [{'label': 'PF', 'amount': 1800}, {'label': 'Profession Tax', 'amount': 200}, {'label': 'Advance', 'amount': 2000}, {'label': 'Other deduction', 'amount': 100}],
        // (3.138.0, rcl-hr step 18) his salary structure's parts and the company's share
        'components': [{'label': 'Basic', 'amount': 61274.2}, {'label': 'HRA', 'amount': 24509.68}, {'label': 'Special', 'amount': 36764.51}], 'employer': [{'label': 'PF (EPF)', 'amount': 550}, {'label': 'Pension (EPS)', 'amount': 1250}], 'ctc': 133300},
      {'month': '2026-09', 'net': 496, 'pay_type': 'daily', 'rate': 500, 'month_days': 30, 'pay_days': 1, 'extra_days': 0, 'gross': 500, 'total_deductions': 4, 'earnings': [{'label': 'Earned pay', 'amount': 500}], 'deductions': [{'label': 'ESIC', 'amount': 4}]},
    ];
    await tapKey('hh-att');
    await tapKey('att-v-pay');
    expect(find.textContaining('No salary slip yet'), findsNothing);
    expect(find.text('Oct 2026'), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('slip-net-0'))).data, '₹ 1,27,400');
    expect(find.text('₹ 1,22,548.39'), findsOneWidget);
    expect(find.text('₹ 1,31,000 a month · 29 days paid · 2 extra'), findsOneWidget);
    expect(find.text('Profession Tax'), findsOneWidget);
    expect(find.text('Parts of the earned pay'), findsOneWidget, reason: '(3.138.0) only the slip that has them');
    expect(find.text('₹ 61,274.20'), findsOneWidget);
    expect(find.text('Pension (EPS)'), findsOneWidget);
    expect(find.text('₹ 1,33,300'), findsOneWidget);
    // (3.119.0) "Download PDF": this month's slip as a PDF – his name and code as the server says them, handed to the phone
    Uint8List? slipPdf;
    var slipName = '';
    final slipOutWas = attendPdfOut, slipLogoWas = attendPdfLogo;
    attendPdfOut = (b, n) async {
      slipPdf = b;
      slipName = n;
    };
    attendPdfLogo = (_) async => null;
    addTearDown(() {
      attendPdfOut = slipOutWas;
      attendPdfLogo = slipLogoWas;
    });
    await t.ensureVisible(find.byKey(const Key('slip-pdf-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('slip-pdf-0')));
    await net(t);
    expect(slipName, 'Salary_slip_RCL012_2026-10.pdf');
    expect(String.fromCharCodes(slipPdf!.sublist(0, 5)), '%PDF-');
    expect(String.fromCharCodes(slipPdf!).contains('(Salary Slip for the Month October-2026)'), true);
    await t.scrollUntilVisible(find.byKey(const Key('slip-net-1')), 250, scrollable: find.byType(Scrollable).first);
    expect(t.widget<Text>(find.byKey(const Key('slip-net-1'))).data, '₹ 496');
    expect(find.text('₹ 500 a day · 1 days paid'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_hr_slips.png'));
    await t.pageBack();
    await net(t);
    // ---- (3.153.0) my phone is in My details now
    await tapKey('nav-me');
    await tapKey('me-details');
    await t.scrollUntilVisible(find.byKey(const Key('phone-model')), 250, scrollable: find.byType(Scrollable).first);
    expect(t.widget<Text>(find.byKey(const Key('phone-model'))).data, 'Test Phone');
    expect(find.textContaining('Registered for attendance'), findsOneWidget);
    await t.pageBack();
    await net(t);
    // ---- (3.109.0) my photo: he sets his own profile picture – kept as his paper "Photo"; Me is read again and shows it
    expect(find.byKey(const Key('face-pic')), findsNothing, reason: 'no photo yet: his letters');
    await tapKey('me-details'); // (3.153.0) My photo is on top of My details
    await tapKey('me-photo');
    await t.tap(find.byKey(const Key('att-gallery')));
    await net(t);
    expect(asked.last, 'gallery:1');
    final ph = srv.hrSent.lastWhere((x) => x['action'] == 'myDocVerify'); // (3.198.0) Lion verifies his photo too
    expect([ph['kind'], ph.containsKey('id')], ['photo', false]);
    expect(srv.hrDocs.where((d) => d['kind'] == 'photo').length, 1);
    expect(find.byKey(const Key('det-page')), findsNothing, reason: 'a new photo: back on Me');
    await t.ensureVisible(find.byKey(const Key('me-card'), skipOffstage: false)); // (3.196.0: Me is longer – its card scrolled into view)
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('face-pic')), findsOneWidget, reason: 'his photo is asked for on Me');
    await settle(t, 4000);      // (the message goes)
    // ---- the language: the whole app in one – kept on this phone (he has no settings at Mechanical).
    await tapKey('me-lang');
    expect(find.byKey(const Key('lang-page')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_hr_lang.png'));
    await t.tap(find.byKey(const Key('lang-mr')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('lang-save')));
    await net(t);
    expect(Lang.i.code, 'mr');
    expect(find.byKey(const Key('lang-page')), findsNothing);
    expect(find.text('भाषा'), findsOneWidget);
    expect(srv.calls.where((c) => c.startsWith('mech:')), isEmpty, reason: 'still nothing of Mechanical');
    await tapKey('me-lang');
    await t.tap(find.byKey(const Key('lang-en')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('lang-save')));
    await net(t);
    expect(Lang.i.code, 'en');
    expect(find.text('Language'), findsOneWidget);
    // ---- (3.200.0 – his picture of Me) only what he drew: no reminders' switch, no "Last update" / "All notifications" / "Check for update"
    // pills – ONE App update card: the version, the last update, Check now
    for (final k in ['me-remind', 'me-notes', 'me-ourteam-pill']) {
      expect(find.byKey(Key(k), skipOffstage: false), findsNothing, reason: k);
    }
    // App update is a page of its own: the version, "Check now"
    await tapKey('me-update');
    await tapKey('upd-check');
    expect(t.widget<Text>(find.byKey(const Key('upd-state-st'))).data, 'Up to date');
    expect(find.textContaining('You have the newest version'), findsWidgets);
    await settle(t, 4000);
    await t.pageBack();
    await net(t);
    // ---- e-mail and password: his user ID, change password
    await tapKey('me-account');
    expect(find.byKey(const Key('acc-pw')), findsOneWidget);
    expect(find.text('sujit@rcl.test'), findsOneWidget);
    await t.pageBack();
    await net(t);
    await tapKey('nav-home');
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
    // ---- (3.153.0) THE LOOK FOLLOWS THE PHONE: its dark mode → "Midnight Gold" on every page at once; light again → "Pearl".
    // Nobody chooses it in the app (Me → Look is gone).
    await tapKey('nav-me');
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await net(t);
    expect(HrSkin.i.look, 'gold');
    expect(Theme.of(t.element(find.byKey(const Key('me-page')))).brightness, Brightness.dark);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_gold_me.png'));
    await tapKey('nav-home');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_gold_home.png'));
    await tapKey('hh-att'); // (3.269.0) My attendance, from Home's card
    expect(find.byKey(const Key('att-month-page')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_gold_attendance.png'));
    await tapKey('att-v-leave');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_gold_leave.png'));
    await tapKey('hr-back');
    await tapKey('nav-home');
    // (3.265.0) no small map on Home (one screen): "My work locations" opens its page (its own picture: 9z_my_places)
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await net(t);
    expect(HrSkin.i.look, 'pearl');
    expect(Theme.of(t.element(find.byKey(const Key('hr-home')))).brightness, Brightness.light);
    // ---- (3.153.0) OUT: the dial asks first ("kahi lokanche chukun sign out hot") – "No" keeps him on duty, "Yes, sign out" marks
    await tapKey('hh-slide');
    expect(find.byKey(const Key('so-ask')), findsOneWidget);
    expect(find.byKey(const Key('att-ok-page')), findsNothing);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_sign_out_ask.png'));
    await t.tap(find.byKey(const Key('so-no')));
    await net(t);
    expect(srv.hrPunches.length, 1, reason: 'still on duty');
    await tapKey('hh-slide');
    await t.tap(find.byKey(const Key('so-yes')));
    await net(t); // (one wait only: the message of a punch goes by itself after three seconds)
    expect(find.byKey(const Key('att-ok-page')), findsOneWidget);
    expect(srv.hrPunches.length, 2);
    await t.tap(find.byKey(const Key('att-ok')));
    await net(t);
    expect(find.byKey(const Key('hr-home')), findsOneWidget, reason: 'where he was');
  }, tags: ['golden']);

  // (3.135.0, rcl-hr step 15) the company's policies: he reads the version in force and accepts it himself; a paper the HR office
  // rejected says why and is attached again in its place
  testWidgets('(3.135.0) HR – Company policies: the ones still to accept are counted on Me; read, tick, accept; a rejected paper says why and is attached again in its place', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    final pickWas = pickAttFiles;
    pickAttFiles = (how, room) async => [(name: 'aadhaar.jpg', bytes: jpg)];
    addTearDown(() {
      AttendKit.kit = AttendKit();
      pickAttFiles = pickWas;
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true;
    srv.hrPolicies.addAll([
      {'policy': 1, 'title': 'Code of conduct', 'category': 'Conduct', 'mandatory': true, 'version': 2, 'version_id': 7, 'effective_from': '2026-10-01', 'body': 'Be on time.\nWear the helmet and the safety shoes on the site.\nNo phone near a running machine.', 'has_file': true, 'accepted_at': null, 'via': ''},
      {'policy': 2, 'title': 'Use of the company phone', 'category': 'IT', 'mandatory': false, 'version': 1, 'version_id': 8, 'effective_from': '2026-09-01', 'body': 'For work only.', 'has_file': false, 'accepted_at': '2026-10-02T05:00:00.000Z', 'via': 'app'},
    ]);
    srv.hrDocs.add({'id': 'd9', 'kind': 'aadhaar', 'title': '', 'number': '', 'expires_on': null, 'mime': 'image/jpeg', 'created_at': '2026-10-10T05:00:00.000Z', 'status': 'rejected', 'verify_note': 'The photo of the card is not readable'});
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    await tapKey('nav-me');
    expect(t.widget<Text>(find.byKey(const Key('me-policies-st'))).data, '1 to accept', reason: 'one mandatory policy is not accepted yet');
    await tapKey('me-policies');
    expect(find.byKey(const Key('pol-page')), findsOneWidget);
    expect(find.text('Version 2 • in force from 01-10-2026'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('pol-state-1')), matching: find.text('Read and accept')), findsOneWidget);
    expect(find.text('Accepted 02-10-2026'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_policies.png'));
    await tapKey('pol-1');
    expect(find.byKey(const Key('pol-body')), findsOneWidget);
    expect(find.byKey(const Key('pol-pdf')), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('pol-accept'))).onPressed, isNull, reason: 'nothing is accepted before the tick');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_policy_read.png'));
    await tapKey('pol-tick');
    await tapKey('pol-accept');
    await settle(t, 2500);
    await net(t);
    expect(srv.hrPolicyAccepts.length, 1);
    expect([srv.hrPolicyAccepts.first['version'], srv.hrPolicyAccepts.first['read'], srv.hrPolicyAccepts.first['via']], [7, true, 'app']);
    expect(find.byKey(const Key('pol-page')), findsOneWidget, reason: 'back on the list');
    expect(find.text('Accepted 14-10-2026'), findsOneWidget);
    await t.pageBack();
    await net(t);
    expect(t.widget<Text>(find.byKey(const Key('me-policies-st'))).data, 'All accepted', reason: 'Me is read again: nothing waits');
    // ---- the rejected paper: why, and "Verify" – the new one takes its place (verified by Lion first)
    srv.hrV198 = true;
    await tapKey('me-docs');
    await net(t);
    expect(find.byKey(const Key('doc-st-aadhaar')), findsOneWidget);
    expect(find.text('Upload again'), findsOneWidget);
    expect(find.text('Lion: HR asked for it again: The photo of the card is not readable'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_docs_rejected.png'));
    await tapKey('doc-verify-aadhaar');
    await t.tap(find.byKey(const Key('att-gallery')));
    await net(t);
    final da = srv.hrSent.lastWhere((x) => x['action'] == 'myDocVerify');
    expect([da['kind'], da['replaces']], ['aadhaar', 'd9'], reason: 'in place of the rejected one');
    await tapKey('lion-done');
    await net(t);
    expect(find.byKey(const Key('doc-ok-aadhaar')), findsOneWidget, reason: 'verified now: it moved to Verified');
    expect(find.text('Upload again'), findsNothing);
    // (3.168.0) the phone closed the app while its camera was open for the PAN card: the photo it kept is offered when Documents opens
    LostPhoto.put('hrdoc:pan:', 'kept.jpg', Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48))));
    await t.pageBack();
    await net(t);
    await tapKey('me-docs');
    await net(t);
    expect(find.text('Your photo is here'), findsOneWidget);
    await t.tap(find.byKey(const Key('lost-yes')));
    await net(t);
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'myDocVerify')['kind'], 'pan', reason: 'the kept photo is verified for the paper it was taken for');
    await tapKey('lion-done');
    await net(t);
    expect(await LostPhoto.take('hrdoc:'), isNull, reason: 'offered once');
  }, tags: ['golden']);

  // (3.136.0, rcl-hr step 16) the phone's proof is asked only when the HR server asks for it – bound to the punch; the seven-day
  // rule's note on Home; My work locations
  testWidgets('(3.136.0) HR – the phone\'s proof goes with a punch when the server asks; Home says the papers are due (held); My work locations with why a place does not count', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => selfie;
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrIntegrity = 987654321
      ..hrDocRule = {'due': '2026-10-10', 'missing': ['PAN card', 'Bank passbook / cancelled cheque'], 'late': true, 'blocked': true, 'override_until': null}
      ..hrMyPlaces = [
        {'id': 'pl1', 'name': 'Site office', 'site': 'S1', 'kind': 'site_office', 'shape': 'circle', 'lat': 19.9975, 'lng': 73.7898, 'radius_m': 150, 'can_in': true, 'can_out': true, 'counts': true, 'why': ''},
        {'id': 'pl2', 'name': 'Exit gate', 'site': 'S1', 'kind': 'gate', 'shape': 'circle', 'lat': 19.9991, 'lng': 73.7934, 'radius_m': 80, 'can_in': false, 'can_out': true, 'counts': true, 'why': ''},
        {'id': 'pl3', 'name': 'Head office', 'site': 'HO', 'kind': 'office', 'can_in': true, 'can_out': true, 'counts': false, 'why': 'given to you from 20-10-2026'},
      ];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_seven_day.png'));
    // a punch: the phone's proof for THIS punch goes with it
    await tapKey('hh-slide');
    await settle(t, 3200);
    await net(t);
    final pu = srv.hrSent.lastWhere((x) => x['action'] == 'punch');
    expect(kit.proofAsked, [[987654321, 'rcl-punch|${pu['client_id']}']]);
    expect(pu['integrity_token'], 'play-proof-token');
    // My work locations
    await tapKey('hh-places'); // (3.153.0) from Home's "My work locations" – not a row of Me any more
    expect(find.byKey(const Key('places-page')), findsOneWidget);
    expect(find.text('Not today – given to you from 20-10-2026'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('place-pl2')), matching: find.text('IN')), findsNothing, reason: 'OUT only');
    expect(find.descendant(of: find.byKey(const Key('place-pl2')), matching: find.text('OUT')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_my_places.png'));
    // (3.266.0 – "map diaayla hawa my work location madhe") his places on a map; pressed: the big one; back again
    expect(find.byKey(const Key('places-map')), findsOneWidget);
    await t.tap(find.byKey(const Key('places-map')));
    await net(t);
    await settle(t, 600);
    expect(find.byKey(const Key('pm-page')), findsOneWidget);
    await t.tap(find.byKey(const Key('pm-close')));
    await net(t);
    await settle(t, 600);
    expect(find.byKey(const Key('places-page')), findsOneWidget);
  }, tags: ['golden']);

  /* (3.149.0, rcl-hr step 20 – asked 20-11-2026: "saglet main location tracking pratek employee ch karaych aahe"; his answer:
   * "duety in zzal ki out prynt track aasel tya nantr nahi"; and his decision: "user la samjle nahi pahije ki tyachi location track
   * keli jatey … app madhe he samjnarach nahi … fkt ho hr and super admin la web warun disel") his location goes to HR only from his
   * IN to his OUT – and NOTHING of it is shown anywhere in the app. */
  testWidgets('(3.149.0) location for HR: starts at IN, a point in 5 minutes goes to HR, stops at OUT – and the app shows the employee nothing of it', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => selfie;
    HrTrack.off = true; // (no real GPS on a test computer: the places are given below, as the GPS would)
    addTearDown(() async {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
      await HrTrack.i.stop(send: false);
      HrTrack.off = false;
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrTrack = true;
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    // nowhere in the four pages is there a word of location tracking / HR seeing where he is
    void saysNothing() {
      for (final k in ['hh-track', 'hh-track-notice']) {
        expect(find.byKey(Key(k)), findsNothing, reason: 'nothing of tracking is shown ($k)');
      }
      for (final w in ['Location shared with HR', 'Location HR सोबत share होत आहे', 'shared with HR']) {
        expect(find.textContaining(w), findsNothing, reason: 'the app never says "$w"');
      }
    }

    Position at(int min, {double dLat = 0}) => Position.fromMap({'latitude': 18.52 + dLat, 'longitude': 73.8567, 'timestamp': kit.clock + min * 60000, 'accuracy': 8.0, 'speed': 0.0});
    // ---- before IN: HR was asked – not on duty: nothing shared, and nothing shown
    expect(srv.hrTrackAsked, greaterThan(0));
    expect([HrTrack.i.on, HrTrack.i.state], [false, 'off']);
    saysNothing();
    HrTrack.i.take(at(0));
    expect(HrTrack.i.waiting, 0, reason: 'not on duty: no place kept');
    // ---- IN: tracking starts silently – no box, no card anywhere
    await tapKey('hh-slide');
    await settle(t, 3200);
    await net(t);
    expect(srv.hrPunches.length, 1);
    expect([HrTrack.i.on, HrTrack.i.state], [true, 'on'], reason: 'it is on');
    saysNothing();
    // ---- the phone's places: one in 5 minutes is kept (the one of 2 minutes is not); one call takes them to HR
    for (final m in [1, 3, 6, 11]) {
      HrTrack.i.take(at(m, dLat: m / 1000));
    }
    expect(HrTrack.i.waiting, 3, reason: 'minutes 1, 6 and 11');
    await t.runAsync(() => HrTrack.i.flush());
    expect(srv.hrTrackPoints.length, 3);
    expect([for (final p in srv.hrTrackPoints) p['seq']], [for (final m in [1, 6, 11]) (kit.clock + m * 60000) ~/ 1000]);
    expect(srv.hrTrackPoints.first.keys.toSet().containsAll({'seq', 't', 'lat', 'lng', 'acc', 'speed', 'mock'}), true);
    expect(HrTrack.i.waiting, 0);
    // ---- the four pages while on duty: still nothing shown of it
    for (final nav in ['nav-me', 'nav-home', 'hh-att', 'hr-back']) {
      await tapKey(nav);
      saysNothing();
    }
    // ---- OUT: it stops; a place after OUT is not kept, nothing more is sent
    kit.counter = 5000000 + 1800000;
    kit.clock += 1800000;
    await tapKey('hh-slide');
    await t.tap(find.byKey(const Key('so-yes'))); // (3.153.0) OUT is asked first
    await net(t);
    await settle(t, 3200);
    await net(t);
    if (find.byKey(const Key('att-ok')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('att-ok')));
      await net(t);
    }
    expect(srv.hrPunches.length, 2);
    expect(srv.hrPunches.last['kind'], 'out');
    expect([HrTrack.i.on, HrTrack.i.state], [false, 'off']);
    HrTrack.i.take(at(40));
    expect(HrTrack.i.waiting, 0);
    expect(srv.hrTrackPoints.length, 3);
  });

  /* (3.151.0, rcl-hr documents gate – his decision of 20-11-2026: "jy user ni documents upload keleli nastil tyana compulsory aahe …
   * app open krel direct document upload screen yeil … adhar pan bank driving lience eduction … ek ek ki mg submit … sobat anek … edit
   * delet"; all compulsory, PAN / Licence / Education may be "Not available", Aadhaar & Bank never) the whole app waits on the gate
   * until he submits. */
  testWidgets('(3.198.0) HR Home – Quick actions only for what he may do now (counts; given / taken away without signing out); My Requests – the list, its filters, a leave and a regularization with their history and papers; Lion off; a file that cannot be opened', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    final pickWas = pickAttFiles;
    pickAttFiles = (how, room) async => [(name: 'marks.jpg', bytes: jpg)];
    addTearDown(() {
      AttendKit.kit = AttendKit();
      pickAttFiles = pickWas;
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrQuick = {'approvals': {'ok': true, 'may': false, 'count': 0}, 'onboarding': {'ok': true, 'may': false, 'count': 0}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 2}};
    // his requests: a leave waiting at step 2 of 3 of its Approval Workflow (with a paper), a leave refused, a day set right
    srv.hrLeaves.addAll([
      {'id': 31, 'mine': true, 'code': 'E00012', 'name': 'Sujit Mule', 'from': '2026-10-20', 'to': '2026-10-21', 'part': 'full', 'days': 2, 'reason': 'Sister\'s wedding', 'status': 'pending', 'level': 2, 'steps': [], 'note': '', 'files': 1, 'asked_at': '2026-10-12T04:54:00.000Z',
        'history': [{'kind': 'asked', 'by': 'Sujit Mule', 'at': '2026-10-12T04:54:00.000Z', 'from': '2026-10-20', 'to': '2026-10-21', 'days': 2, 'note': 'Sister\'s wedding'}, {'kind': 'verified', 'by': 'Mahesh Kale', 'at': '2026-10-12T12:35:00.000Z', 'note': 'Hand over the site file first.'}],
        'flow': {'step': 1, 'of': 3, 'status': 'pending', 'waits': 'Verification – Kavita More', 'chain': [{'name': 'Mahesh Kale', 'what': 'Approval', 'done': true, 'here': false}, {'name': 'Kavita More', 'what': 'Verification', 'done': false, 'here': true}, {'name': 'Vikram Shinde', 'what': 'Head Office', 'done': false, 'here': false}]}},
      {'id': 27, 'mine': true, 'code': 'E00012', 'name': 'Sujit Mule', 'from': '2026-10-02', 'to': '2026-10-02', 'part': 'full', 'days': 1, 'reason': 'Personal work', 'status': 'refused', 'level': 2, 'steps': [], 'note': 'Audit week', 'asked_at': '2026-09-28T05:00:00.000Z',
        'history': [{'kind': 'asked', 'by': 'Sujit Mule', 'at': '2026-09-28T05:00:00.000Z', 'from': '2026-10-02', 'to': '2026-10-02', 'days': 1}, {'kind': 'refused', 'by': 'Amit Patil', 'at': '2026-09-29T06:00:00.000Z', 'note': 'Audit week'}]},
    ]);
    srv.hrLeaveFiles[31] = [{'id': 5, 'name': 'Invitation.jpg', 'mime': 'image/jpeg', 'size': 1200, 'added_by': 'sujit@rcl.test', 'added_at': '2026-10-12T04:54:00.000Z', 'canRemove': true}];
    srv.hrRegs.add({'id': 8, 'mine': true, 'code': 'E00012', 'name': 'Sujit Mule', 'day': '2026-10-09', 'in_time': '', 'out_time': '18:30', 'out_next_day': false, 'reason': 'Phone battery was dead', 'status': 'approved', 'level': 2, 'asked_at': '2026-10-10T03:40:00.000Z',
      'steps': [{'level': 1, 'by': 'mahesh@rcl.test', 'name': 'Mahesh Kale', 'decision': 'approved', 'note': '', 'at': '2026-10-10T06:10:00.000Z'}, {'level': 2, 'by': 'hr@rcl.test', 'name': 'Kavita More', 'decision': 'approved', 'note': 'Checked with the log book.', 'at': '2026-10-10T10:45:00.000Z'}]});
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    if (find.byKey(const Key('gps-on')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('gps-on')));
      await net(t);
    }
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    // (3.256.0 – his order of 26-12-2026: "unnecessary refresh आणि duplicate API calls टाळ") Home asks everything again after 5 minutes away, a save of his, a notification or his own pull – not at every glance away
    Future<void> resume() async {
      kit.clock += const Duration(minutes: 6).inMilliseconds;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump(const Duration(milliseconds: 50));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await net(t);
      await net(t);
    }

    // ---- an employee: ONE card – My Requests, with what waits and what was decided this month; nothing he may not do
    // (3.269.0) his own requests: My attendance; Approvals only for who may decide something, Smart Onboarding in the menu
    expect(find.byKey(const Key('hq-appr')), findsNothing, reason: 'nothing can wait for his decision: no My approvals – not even greyed out');
    expect(find.byKey(const Key('hh-quick')), findsNothing);
    expect(t.getRect(find.byKey(const Key('hh-hero'))).bottom < t.getRect(find.byKey(const Key('hh-att'))).top, true, reason: 'under the dial');
    expect(find.byKey(const Key('hh-week'), skipOffstage: false), findsNothing);
    expect(srv.hrSent.where((x) => x['action'] == 'myQuick').isNotEmpty, true);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9q_hr_home_requests.png'));
    // ---- he is made an approver and given Smart Onboarding in the Portal: the app shows them at its next reading – no sign-out
    srv.hrQuick = {'approvals': {'ok': true, 'may': true, 'count': 5}, 'onboarding': {'ok': true, 'may': true, 'count': 2}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 2}};
    await resume();
    Future<int> inMenu() async {
      await tapKey('nav-me');
      final n = find.byKey(const Key('me-onb'), skipOffstage: false).evaluate().length;
      if (n > 0) expect(t.widget<Text>(find.byKey(const Key('me-onb-n'), skipOffstage: false)).data, '2');
      await tapKey('nav-home');
      return n;
    }

    expect(find.byKey(const Key('hq-appr')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('hq-appr-n'))).data, '5 waiting');
    expect(t.widget<Text>(find.byKey(const Key('hq-appr-badge'))).data, '5');
    expect(await inMenu(), 1);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9q_hr_home_quick_all.png'));
    // ---- taken away again: gone at the next reading, the cards close up; a part the server could not say keeps what was shown
    srv.hrQuick = {'approvals': {'ok': true, 'may': false, 'count': 0}, 'onboarding': {'ok': false, 'may': false, 'count': 0}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 2}};
    await resume();
    expect(find.byKey(const Key('hq-appr')), findsNothing, reason: 'Approvals taken away: hidden');
    expect(await inMenu(), 1, reason: '"ok": false – the last word of the server stands');
    srv.hrQuick = {'approvals': {'ok': true, 'may': false, 'count': 0}, 'onboarding': {'ok': true, 'may': false, 'count': 0}, 'requests': {'ok': true, 'may': true, 'pending': 1, 'decided_month': 2}};
    await resume();
    expect(await inMenu(), 0);

    // ---- MY REQUESTS: counted on top; by month; "Step 2 of 3 · with Kavita More" while it waits
    await tapKey('hh-att');
    await tapKey('att-v-mine');
    expect(find.byKey(const Key('myreq-page')), findsOneWidget);
    expect([for (final k in ['pending', 'approved', 'rejected', 'cancelled']) t.widget<Text>(find.byKey(Key('myreq-n-$k'))).data], ['1', '1', '1', '0']);
    expect(find.text('Step 2 of 3 · with Kavita More'), findsOneWidget);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('September 2026'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9q_my_requests.png'));
    await tapKey('myreq-chip-rejected');
    expect(find.byKey(const Key('myreq-leave-27')), findsOneWidget);
    expect(find.byKey(const Key('myreq-leave-31')), findsNothing, reason: 'Rejected only');
    final chips = find.descendant(of: find.byKey(const Key('myreq-chips')), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('myreq-chip-reg')), 150, scrollable: chips);
    await t.tap(find.byKey(const Key('myreq-chip-reg')));
    await net(t);
    expect(find.byKey(const Key('myreq-reg-8')), findsOneWidget);
    expect(find.byKey(const Key('myreq-leave-27')), findsNothing, reason: 'Regularization only');
    await t.scrollUntilVisible(find.byKey(const Key('myreq-chip-all')), -150, scrollable: chips);
    await t.tap(find.byKey(const Key('myreq-chip-all')));
    await net(t);
    // a leave: where it stands, with whom; the reason; its paper – opened inside the app; every step with its remark
    await tapKey('myreq-leave-31');
    expect(find.byKey(const Key('myreq-one')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('myreq-one-big'))).data, 'With Kavita More');
    expect(find.text('Sister\'s wedding'), findsOneWidget);
    expect(find.text('Invitation.jpg'), findsOneWidget);
    expect(find.text('“Hand over the site file first.”'), findsOneWidget, reason: 'the remark of who decided a step');
    expect(find.text('Waiting – Verification'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9q_my_request_leave.png'));
    await tapKey('myreq-file-0');
    expect(find.byKey(const Key('viewer-img-0')), findsOneWidget, reason: 'his leave paper, inside the app');
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'myLeaveFileLink')['file'], 5);
    await tapKey('viewer-close');
    await t.pageBack();
    await net(t);
    // a regularization: what the page had and what he asked; who verified and approved, and the remark
    await tapKey('myreq-reg-8');
    expect(t.widget<Text>(find.byKey(const Key('myreq-one-big'))).data, 'Attendance regularized');
    expect(find.text('IN 09:12 · OUT –'), findsOneWidget, reason: 'what was recorded');
    expect(find.text('OUT 18:30'), findsOneWidget, reason: 'what he asked');
    expect(find.text('Approved – Approval'), findsOneWidget);
    expect(find.text('“Checked with the log book.”'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9q_my_request_reg.png'));
    await t.pageBack();
    await net(t);
    await tapKey('hr-back');      // (3.270.0) Requests is a part of My Attendance: one step back

    // ---- MY DOCUMENTS: Lion not switched on – the paper is saved as before and stays "Not verified" (never a false "Verified")
    srv.hrLionOff = true;
    // (3.216.0) My documents: from the ☰ menu (no more in Quick actions)
    Future<void> openDocs() async {
      if (find.byKey(const Key('me-page')).evaluate().isEmpty) await tapKey('nav-me');
      await tapKey('me-docs');
    }
    await openDocs();
    await tapKey('doc-add-education');
    await t.tap(find.byKey(const Key('att-camera')));
    await net(t);
    expect(find.byKey(const Key('lion-ok')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('lion-ok'))).data, 'Saved');
    await tapKey('lion-done');
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('doc-education')), matching: find.text('Not verified')), findsOneWidget);
    // a file that cannot be opened: said, with "Try again"
    srv.hrLionOff = false;
    srv.hrDocGetFails = true;
    srv.hrDocs.first['status'] = 'verified';
    srv.hrDocs.first['verified_at'] = '2026-10-14T05:30:00.000Z';
    await t.pageBack();
    await net(t);
    await openDocs();
    await tapKey('doc-view-education');
    expect(find.byKey(const Key('viewer-err-0')), findsOneWidget);
    expect(find.text('This file could not be opened.'), findsOneWidget);
    srv.hrDocGetFails = false;
    await tapKey('viewer-retry-0');
    expect(find.byKey(const Key('viewer-img-0')), findsOneWidget, reason: 'tried again: shown');
  }, tags: ['golden']);

  testWidgets('(3.151.0) documents gate: before Home the five papers; Aadhaar & Bank must be uploaded, PAN / Licence / Education may be "Not available"; many files; Submit opens the app', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 32, height: 24))), pdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF\n'));
    final p0 = pickAttFiles;
    addTearDown(() {
      pickAttFiles = p0;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrGate = true;
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    // the gate blocks the whole app – Home is not shown
    expect(find.byKey(const Key('dg-submit')), findsOneWidget);
    expect(find.byKey(const Key('hr-home')), findsNothing, reason: 'the whole app waits on the gate');
    for (final k in ['aadhaar', 'pan', 'bank_passbook', 'licence', 'education']) {
      await t.scrollUntilVisible(find.byKey(Key('dg-card-$k')), 150, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(Key('dg-card-$k')), findsOneWidget);
    }
    await t.drag(find.byKey(const Key('dg-list')), const Offset(0, 2000));
    await settle(t, 400);
    // Aadhaar & Bank can never be "Not available"; the other three can
    expect(find.byKey(const Key('dg-na-aadhaar')), findsNothing);
    expect(find.byKey(const Key('dg-na-bank_passbook')), findsNothing);
    expect(find.byKey(const Key('dg-na-pan')), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('dg-submit'))).onPressed, isNull, reason: 'Submit is off until every one is done');

    Future<void> scrollTo(String key) async {
      final f = find.byKey(Key(key));
      for (var i = 0; i < 10 && f.evaluate().isEmpty; i++) {
        await t.drag(find.byKey(const Key('dg-list')), const Offset(0, -160));
        await settle(t, 150);
      }
      await t.ensureVisible(f);
      await settle(t, 200);
    }

    Future<void> upload(String key, Uint8List bytes, String name, String pick) async {
      await scrollTo('dg-add-$key');
      await t.tap(find.byKey(Key('dg-add-$key')));
      await settle(t, 350);
      pickAttFiles = (how, room) async => [(name: name, bytes: bytes)];
      await t.tap(find.byKey(Key(pick)));
      await net(t);
      await net(t);
    }

    // Aadhaar with TWO files (many per paper), then Bank
    await upload('aadhaar', jpg, 'aadhaar-front.jpg', 'att-gallery');
    await upload('aadhaar', jpg, 'aadhaar-back.jpg', 'att-gallery');
    expect(find.descendant(of: find.byKey(const Key('dg-card-aadhaar')), matching: find.textContaining('2 file')), findsOneWidget, reason: 'many files kept');
    await upload('bank_passbook', pdf, 'bank.pdf', 'att-pdf');
    expect(t.widget<FilledButton>(find.byKey(const Key('dg-submit'))).onPressed, isNull, reason: 'PAN / Licence / Education still to do');

    // mark the three "Not available"
    Future<void> na(String key) async {
      await scrollTo('dg-na-$key');
      await t.tap(find.byKey(Key('dg-na-$key')));
      await settle(t, 350);
      await t.tap(find.byKey(const Key('dg-na-ok')));
      await net(t);
      await net(t);
      // (3.253.0) PAN: one month – said here too, taken away by his OK
      await settle(t, 400);
      expect(find.byKey(const Key('pan-month')), key == 'pan' ? findsOneWidget : findsNothing);
      if (key == 'pan') {
        await t.tap(find.byKey(const Key('pan-month-ok')));
        await settle(t, 400);
        await net(t);
        await net(t);
      }
    }

    await na('pan');
    await na('licence');
    await na('education');
    // every one done – Submit is on
    await scrollTo('dg-submit');
    expect(t.widget<FilledButton>(find.byKey(const Key('dg-submit'))).onPressed, isNotNull);
    await t.tap(find.byKey(const Key('dg-submit')));
    await net(t);
    await net(t);
    // the app opens: Home shows, the gate is gone
    expect(find.byKey(const Key('dg-submit')), findsNothing);
    expect(find.byKey(const Key('hr-home')), findsOneWidget, reason: 'submitted – the app opens');
    // what reached HR: the two papers and the three "Not available"
    expect(srv.hrDocs.map((d) => '${d['kind']}').toSet(), {'aadhaar', 'bank_passbook'});
    expect(srv.hrDocNa.keys.toSet(), {'pan', 'licence', 'education'});
  });

  // (3.137.0, rcl-hr step 17) his messages from HR. (3.232.0 – his words of 17-12-2026: "BELL ICON APP MADHUN … CLEAR … HISTRY") the bell opens the
  // ONE Notification Centre (the Portal's engine – HR's messages are in it); its dot is that list's unread
  testWidgets('(3.232.0) HR – the bell: its dot is the one list\'s unread; it opens the Notification Centre (Notifications · History)', (t) async {
    phone(t);
    addTearDown(Notes.i.reset);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..notes = [
        {'id': 'h1', 'module': 'hr', 'event': 'shift_reminder', 'priority': 'reminder', 'title': 'Sign in: your shift General starts at 08:30', 'body': 'Mark your IN in the app.', 'route': {'m': 'hr', 'p': 'attendance', 'site': 'S1'}, 'site': 'S1', 'action': null, 'created_at': '2026-10-14T02:45:00.000Z', 'read_at': null, 'archived_at': null},
      ];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    expect(Notes.i.unread, 1);
    expect(find.byKey(const Key('hh-bell-n')), findsOneWidget, reason: 'one unread in the list');
    expect(find.byKey(const Key('hh-team')), findsNothing, reason: '(3.139.0) nobody reports to him: no "My team"');
    await tapKey('hh-bell');
    expect(find.byKey(const Key('notes-page')), findsOneWidget, reason: 'the one Notification Centre');
    expect(find.byKey(const Key('notes-history'), skipOffstage: false), findsOneWidget);
    expect(find.text('Sign in: your shift General starts at 08:30'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_notices.png'));
    // cleared: it leaves the list, the dot goes – it is in History
    await t.drag(find.byKey(const Key('note-swipe-h1')), const Offset(-600, 0));
    await settle(t, 800);
    await net(t);
    expect(find.byKey(const Key('note-h1')), findsNothing);
    expect(Notes.i.unread, 0);
    await t.pageBack();
    await net(t);
    expect(find.byKey(const Key('hh-bell-n')), findsNothing, reason: 'nothing unread any more');
  }, tags: ['golden']);

  testWidgets('(3.139.0) HR – My team: only a manager sees it; his team today, the counts, what waits for him', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true;
    srv.hrTeamPeople = [
      {'code': 'E00031', 'name': 'Amit Pawar', 'category': 'Staff', 'now': 'late', 'in': '09:22', 'out': '', 'late_min': 22, 'month': {'present': 9, 'absent': 1, 'leave': 0, 'late': 3}, 'papers_missing': 2},
      {'code': 'E00032', 'name': 'Ravi Shinde', 'category': 'Labour', 'now': 'not', 'in': '', 'out': '', 'late_min': 0, 'month': {'present': 10, 'absent': 0, 'leave': 1, 'late': 0}, 'papers_missing': 0},
    ];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    await tapKey('hh-team'); // (3.261.0) My team is on HR Home alone; Our team is inside it
    await net(t);
    expect(find.byKey(const Key('team-part-all')), findsOneWidget);
    expect(find.byKey(const Key('team-page')), findsOneWidget);
    expect(find.text('Amit Pawar'), findsOneWidget);
    expect(find.text('Late'), findsWidgets);
    expect(find.text('Not marked'), findsWidgets);
    expect(find.textContaining('this month: 9 present · 1 absent · 3 late'), findsOneWidget);
    expect(find.byKey(const Key('team-waiting')), findsOneWidget);
    expect(find.byKey(const Key('team-papers')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_my_team.png'));
  }, tags: ['golden']);

  testWidgets('(3.194.0, "mobile binding … on off kru shakel") Release phone: phone binding said; the Super Admin switches it OFF with the reason', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hr'
      ..hrOnlyUser = true
      ..hrOnlyOffice = true
      ..hrBind = {'on': true, 'may': true};
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }
    await tapKey('nav-me');
    await tapKey('me-phones');
    expect(find.byKey(const Key('phones-bind')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('phones-bind')), matching: find.textContaining('Phone binding is ON')), findsOneWidget);
    expect(find.byKey(const Key('phones-bind-switch')), findsOneWidget, reason: 'the Super Admin may switch it');
    await tapKey('phones-bind-switch');
    await t.enterText(find.byKey(const Key('reason-box')), 'Everybody on any phone this week');
    await t.tap(find.byKey(const Key('reason-yes')));
    await net(t);
    final sw = srv.hrSent.where((x) => x['action'] == 'phoneBindSet').toList();
    expect([sw.length, sw.first['on'], sw.first['reason']], [1, false, 'Everybody on any phone this week']);
    expect(find.descendant(of: find.byKey(const Key('phones-bind')), matching: find.textContaining('Phone binding is OFF')), findsOneWidget, reason: 'read again: OFF');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_phone_binding_off.png'));
  }, tags: ['golden']);

  testWidgets('(3.194.0) "Rejoin him?" – the HR refusal of a relieved employee asks; yes gives his id, no gives nothing', (t) async {
    phone(t);
    String? got = 'not asked';
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => Center(child: ElevatedButton(key: const Key('go'), onPressed: () async {
          got = await askRejoin(c, ApiError('Saroj Parida (RCL044) was relieved on 05-12-2026 – rejoin him?', status: 409, code: 'rejoin', data: {'rejoin': {'id': 'p44', 'code': 'RCL044', 'name': 'Saroj Parida'}}));
        }, child: const Text('go'))))));
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(find.text('Rejoin him?'), findsOneWidget);
    expect(find.textContaining('Saroj Parida (RCL044) was relieved'), findsOneWidget);
    await t.tap(find.text('Yes, rejoin'));
    await t.pumpAndSettle();
    expect(got, 'p44');
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    await t.tap(find.text('No'));
    await t.pumpAndSettle();
    expect(got, '');
    got = 'x';
    final other = await askRejoin(t.element(find.byKey(const Key('go'))), ApiError('This mobile number already belongs to employee RCL001.', status: 409, code: 'mobile'));
    expect(other, isNull, reason: 'another refusal is not a rejoin');
  });

  testWidgets('(3.160.0, rcl-hr step 21) HR – Our team for everybody; Approvals: Waiting, a punch from outside opened, a reject asks for the reason; the office: Release phone with the reason, Transfers', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hr'
      ..hrOnlyUser = true
      ..hrOnlyOffice = true;
    srv.hrFlows = [
      {'id': 'f1', 'kind': 'outside_punch', 'what': 'Punch from outside', 'site': 'S1', 'day': '2026-10-14', 'status': 'pending', 'asked_by': 'rahul.j@rcl.test', 'name': 'Rahul Jadhav', 'code': 'E00031', 'punch': 'out', 'at': '2026-10-14T13:12:00.000Z',
        'reason': 'Material truck broke down at Km 61, I stayed with it till the crane came.', 'place': 'Km 42 camp office', 'distance_m': 2400, 'distance': '2.4 km', 'photos': 2, 'voice': true, 'step': 0, 'of': 2, 'waits': 'Verify: Sujit Mule', 'stage': 'verify',
        'chain': [{'stage': 'verify', 'name': 'Sujit Mule', 'done': false, 'here': true}, {'stage': 'approve', 'name': 'Deepak Patil', 'done': false, 'here': false}], 'steps': [], 'note': '', 'can': true},
    ];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> tapKey(String key) async {
      if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key(key)));
      await settle(t, 300);
      await clearOfBar(t, find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
      await net(t);
    }

    // OUR TEAM – every site's people, the birthday with the age (never a year)
    await tapKey('nav-me');
    await tapKey('me-ourteam');
    expect(find.byKey(const Key('ourteam-page')), findsOneWidget);
    expect(find.text('Rahul Jadhav'), findsOneWidget);
    expect(find.text('9800000010'), findsOneWidget);
    expect(find.text('Birthday 2 Feb · 30 years'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget, reason: 'the birthday of today');
    expect(find.text('All sites · 412'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_our_team.png'));
    await t.pageBack();
    await net(t);

    // APPROVALS – (3.198.0) on HR Home's Quick actions, only for who may decide something; Waiting; the punch from outside with how
    // far and the reason; a reject asks for the reason
    expect(find.byKey(const Key('me-approvals')), findsNothing, reason: 'not on Me any more – Home shows it only to who may decide');
    srv.hrV198 = true;
    srv.hrQuick = {'approvals': {'may': true, 'count': 1}, 'onboarding': {'may': false, 'count': 0}, 'requests': {'may': true, 'pending': 0, 'decided_month': 0}};
    kit.clock += const Duration(minutes: 6).inMilliseconds; // (3.256.0) given in the Portal meanwhile: at the next reading – 5 minutes, a notification or his own pull
    await tapKey('nav-home');
    await net(t);
    expect(t.widget<Text>(find.byKey(const Key('hq-appr-badge'))).data, '1');
    await tapKey('hq-appr');
    expect(find.byKey(const Key('appr-page')), findsOneWidget);
    expect(find.text('Rahul Jadhav'), findsOneWidget);
    expect(find.textContaining('Step 1 of 2'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_approvals.png'));
    await tapKey('appr-f1');
    expect(find.byKey(const Key('appr-open')), findsOneWidget);
    expect(find.text('Nearest work location: Km 42 camp office – 2.4 km away'), findsOneWidget);
    expect(find.textContaining('Material truck broke down'), findsOneWidget);
    expect(find.byKey(const Key('appr-voice')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_approval_open.png'));
    await tapKey('appr-no');
    await t.tap(find.byKey(const Key('reason-yes')));
    await net(t);
    expect(srv.hrSent.where((x) => x['action'] == 'flowDecide'), isEmpty, reason: 'no reason: nothing is sent');
    await tapKey('appr-no');
    await t.enterText(find.byKey(const Key('reason-box')), 'Not a genuine reason');
    await t.tap(find.byKey(const Key('reason-yes')));
    await net(t);
    final dec = srv.hrSent.where((x) => x['action'] == 'flowDecide').toList();
    expect([dec.length, dec.first['id'], dec.first['ok'], dec.first['note']], [1, 'f1', false, 'Not a genuine reason']);
    expect(find.byKey(const Key('appr-none')), findsOneWidget, reason: 'back on Waiting: nothing waits any more');
    await t.pageBack();
    await net(t);

    // THE OFFICE: Release phone (with the reason), Transfers (who is coming) – on Me
    await tapKey('nav-me');
    await tapKey('me-phones');
    expect(find.byKey(const Key('phones-page')), findsOneWidget);
    expect(find.textContaining('Samsung A15'), findsOneWidget);
    await tapKey('phone-release-d1');
    await t.enterText(find.byKey(const Key('reason-box')), 'Old phone broken');
    await t.tap(find.byKey(const Key('reason-yes')));
    await net(t);
    final rel = srv.hrSent.where((x) => x['action'] == 'devRelease').toList();
    expect([rel.length, rel.first['id'], rel.first['reason']], [1, 'd1', 'Old phone broken']);
    await t.pageBack();
    await net(t);
    await tapKey('me-transfers');
    expect(find.byKey(const Key('tr-page')), findsOneWidget);
    expect(find.text('Prakash Kale'), findsOneWidget);
    expect(find.text('In transit. Can punch at any site.'), findsOneWidget);
    expect(find.byKey(const Key('tr-new')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_transfers.png'));
    await t.pageBack();
    await net(t);

    // (3.161.0) NEW EMPLOYEES – added by me: waiting for whom, approved with his code; the four steps; "Send for verification"
    srv.hrNewEmps = [
      {'id': 'n1', 'site': 'S1', 'status': 'pending', 'name': 'Vijay Nikam', 'sent_at': '2026-10-13T07:10:00.000Z', 'waits': 'Verify: Sanjay More', 'note': '', 'result': null},
      {'id': 'n2', 'site': 'S1', 'status': 'approved', 'name': 'Kiran Desai', 'decided_at': '2026-10-12T07:10:00.000Z', 'waits': '', 'note': '', 'result': {'employee_id': 'e2', 'code': 'RCL-0412', 'name': 'Kiran Desai', 'signin': 'made', 'signin_email': 'kiran.desai@rcl.test', 'mailed': true}},
      {'id': 'n3', 'site': 'S1', 'status': 'rejected', 'name': 'Suresh Gaikwad', 'waits': '', 'note': 'PAN photo not clear', 'result': null},
    ];
    await tapKey('me-newemp');
    expect(find.byKey(const Key('ne-page')), findsOneWidget);
    expect(find.text('Goes to: Verify – Sanjay More › Approve – Deepak Patil'), findsOneWidget);
    expect(find.text('RCL-0412'), findsOneWidget);
    expect(find.text('His sign-in is made and the e-mail sent to him.'), findsOneWidget);
    expect(find.text('Rejected: PAN photo not clear'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_new_employees.png'));
    await tapKey('ne-go-n3');
    expect(find.byKey(const Key('nef-page')), findsOneWidget);
    expect(find.byKey(const Key('nef-step1')), findsOneWidget);
    expect(find.text('Aadhaar card'), findsOneWidget, reason: '(3.162.0) which papers to attach');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_new_employee_papers.png'));
    await tapKey('nef-next');
    expect(find.byKey(const Key('nef-step2')), findsOneWidget);
    expect(find.byKey(const Key('nef-salary')), findsOneWidget, reason: '(3.162.0) his proposed monthly salary');
    expect(find.text('Suresh Gaikwad'), findsOneWidget, reason: 'the draft\'s name is in the form');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_new_employee_form.png'));
    await tapKey('nef-next');
    expect(find.byKey(const Key('nef-step3')), findsOneWidget);
    expect(find.text('VTR Site – NH 848'), findsOneWidget, reason: '(3.162.0) the site by its name');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_new_employee_work.png'));
    await tapKey('nef-next');
    expect(find.byKey(const Key('nef-step4')), findsOneWidget);
    await t.enterText(find.byKey(const Key('nef-email')), 'suresh.g@rcl.test');
    await tapKey('nef-next');
    expect(find.byKey(const Key('nef-sent')), findsOneWidget, reason: 'it says to whom it went');
    expect(find.text('Sanjay More'), findsWidgets);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_hr_new_employee_sent.png'));
    await tapKey('nef-sent-ok');
    final draft = srv.hrSent.where((x) => x['action'] == 'neDraft').toList(), sent = srv.hrSent.where((x) => x['action'] == 'neSend').toList();
    expect([draft.last['id'], (draft.last['form'] as Map)['name'], (draft.last['form'] as Map)['email'], sent.length, sent.first['id']], ['n3', 'Suresh Gaikwad', 'suresh.g@rcl.test', 1, 'n3'], reason: 'saved, then sent');
    expect(find.byKey(const Key('ne-page')), findsOneWidget, reason: 'back on "Added by me"');
    expect(find.byKey(const Key('me-hr-out')), findsNothing, reason: 'a person with HR only: the app\'s own sign-out, no "Sign out of HR"');
  }, tags: ['golden']);

  testWidgets('(3.108.0) a person with Mechanical keeps the app exactly as it was – HR only is for a person nobody gave Mechanical', (t) async {
    phone(t);
    final srv = FakeServer()..hrSite = true;
    final s = await ready(t, srv);
    expect(s.hrOnly, false);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('hr-home')), findsNothing);
    expect(find.byKey(const Key('hr-nav')), findsNothing);
  });

  testWidgets('(3.141.0) an ERP user with "My HR" at Head Office only: HO is among his sites – it opens his attendance pages, nothing of Mechanical; his ERP sites as before', (t) async {
    phone(t);
    final srv = FakeServer()..hoMyHr = true;
    final s = await ready(t, srv);
    expect(s.sites.map((x) => x.code).toList(), ['S1', 'T2', 'HO'], reason: 'HO is not dropped any more (a store-only site and a bad address still are)');
    expect([s.site?.code, s.hrOnly], ['S1', false], reason: 'his ERP site: the ERP as before');
    await t.runAsync(() => s.chooseSite('HO'));
    expect([s.site?.code, s.hrOnly, s.stage, s.api.mechUrl], ['HO', true, Stage.ready, ''], reason: 'Head Office: the attendance pages, nothing of Mechanical');
    expect(srv.calls.where((c) => c.startsWith('portal:go:mechanical:HO')), isEmpty, reason: 'Mechanical of HO is never asked');
    await t.runAsync(() => s.chooseSite('S1'));
    expect([s.site?.code, s.hrOnly], ['S1', false], reason: 'back to his ERP site');
  });

  testWidgets('(3.194.0, "site change krtana … landing wali ani tikde adkte screen") a site slow to open: after 8 s the opening screen says so with "Back to sites"; back – his sites; the late answer changes nothing; chosen again it opens', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    srv
      ..ssoHold = Completer<void>()
      ..ssoHoldSite = 'T2';
    s.pickAnotherSite();
    await settle(t, 800);
    expect(s.stage, Stage.pickSite);
    unawaited(s.chooseSite('T2')); // (as a tap on 18B in the list)
    await net(t);
    expect(s.stage, Stage.opening, reason: 'its sign-in waits');
    expect(find.byKey(const Key('splash-slow')), findsNothing, reason: 'nothing said in the first 8 seconds');
    await t.pump(const Duration(seconds: 9));
    await settle(t, 600);
    expect(find.byKey(const Key('splash-slow')), findsOneWidget);
    expect(find.textContaining('Opening 18B Kolhapur is taking longer than usual'), findsOneWidget);
    expect(find.byKey(const Key('splash-back')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/00_splash_slow.png'));
    await tapK(t, 'splash-back');
    await settle(t, 800);
    expect(s.stage, Stage.pickSite, reason: 'his sites – never the opening screen forever');
    expect(find.byKey(const Key('splash-slow')), findsNothing);
    srv.ssoHold!.complete();
    await net(t);
    expect(s.stage, Stage.pickSite, reason: 'the answer that came late changes nothing');
    expect(s.api.token, isNull, reason: 'its sign-in is not written');
    srv.ssoHold = null;
    await t.runAsync(() => s.chooseSite('T2'));
    await net(t);
    expect([s.stage, s.site?.code, s.api.site], [Stage.ready, 'T2', 'T2'], reason: 'chosen again: it opens');
    expect(s.api.token, startsWith('tok-'));
  }, tags: ['golden']);

  testWidgets('(3.141.0) his attendance from his ERP site itself: the HR of Head Office, without changing site; HR of this site wins; none – none', (t) async {
    phone(t);
    final srv = FakeServer()..hoMyHr = true;
    final s = await ready(t, srv);
    expect([s.site?.code, hrSite(s)?.code, hrModule(s)?.key], ['S1', 'HO', 'hrme']);
    await t.runAsync(() async {
      try {
        await s.api.hr(hrSite(s)!.code, hrModule(s)!.url, hrModule(s)!.key, {'action': 'attMe'});
      } catch (_) {/* (only the sign-in is looked at here) */}
    });
    expect(srv.calls.where((c) => c == 'portal:go:hrme:HO').length, 1, reason: 'the ticket of Head Office\'s "My HR" – he stays in S1');
    expect(s.site?.code, 'S1');
    final both = await ready(t, FakeServer()
      ..hoMyHr = true
      ..hrSite = true
      ..hrKey = 'hrme');
    expect(hrSite(both)?.code, 'S1', reason: 'HR of this site wins');
    final none = await ready(t, FakeServer());
    expect([hrSite(none), hrModule(none)], [null, null]);
  });

  /* (3.104.0) TWO WAYS TO SIGN IN and "VERIFY MY E-MAIL" (the Portal's steps 10 / 11; his rules of 12-11-2026). */
  testWidgets('(3.104.0) "Login with Email OTP" is not there while the Portal has it switched off – the sign-in exactly as before', (t) async {
    phone(t);
    final off = FakeServer(), s0 = make(off);
    await t.runAsync(s0.start);
    await t.pumpWidget(RclApp(session: s0));
    await net(t);
    expect(off.calls, contains('portal:options'), reason: 'the sign-in screen asks the Portal');
    expect(find.byKey(const Key('login-otp')), findsNothing, reason: 'switched off: the sign-in exactly as before');
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('(3.104.0) switched on: the second button under "Sign in"; it turns the card, "Continue with Password" turns it back; the password way as ever', (t) async {
    phone(t);
    final srv = FakeServer()..otpOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('login-otp')), findsOneWidget);
    expect(find.byKey(const Key('login-go')), findsOneWidget, reason: 'the password way stays the first one');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1c_two_ways_in.png'));
    await t.enterText(find.byType(TextField).at(0), 'sujit.own@rcl.test');
    await tapK(t, 'login-otp');
    await settle(t, 600);
    expect(find.byKey(const Key('login-otp-mail')), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('login-otp-mail'))).controller!.text, 'sujit.own@rcl.test', reason: 'the e-mail typed is carried over');
    expect(find.byKey(const Key('login-otp-code')), findsNothing, reason: 'first "Send code"');
    await tapK(t, 'login-otp-back');
    await settle(t, 600);
    expect(find.byKey(const Key('login-otp-mail')), findsNothing);
    expect(find.byType(TextField), findsNWidgets(2), reason: 'the e-mail and the password again');
    // the password way works as ever
    await t.enterText(find.byType(TextField).at(0), 'sujit@rcl.test');
    await t.enterText(find.byType(TextField).at(1), 'Nashik#Road848!');
    await t.tap(find.byKey(const Key('login-go')));
    await net(t);
    expect(s.stage, Stage.pickSite);
    expect(srv.calls, isNot(contains('portal:otpSend')));
  }, tags: ['golden']);

  testWidgets('(3.104.0) sign-in with a code: "Send code", a wrong code is said, "Send again" waits 60 seconds, the right code signs in', (t) async {
    phone(t);
    final srv = FakeServer()..otpOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.enterText(find.byType(TextField).at(0), 'sujit.own@rcl.test');
    await tapK(t, 'login-otp');
    await settle(t, 600);
    await seen(t, find.text('Send code'));
    await t.tap(find.text('Send code'));
    await net(t);
    expect(srv.codesTo, ['sujit.own@rcl.test']);
    expect(find.byKey(const Key('login-otp-code')), findsOneWidget);
    expect(find.textContaining('Send again ('), findsOneWidget);
    expect(t.widget<TextButton>(find.byKey(const Key('login-otp-again'))).onPressed, isNull, reason: 'the 60 seconds between two codes');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1d_code_by_email.png'));
    // too short, then wrong
    await t.enterText(find.byKey(const Key('login-otp-code')), '12');
    await seen(t, find.byKey(const Key('login-go')));
    await t.tap(find.byKey(const Key('login-go')));
    await settle(t, 600);
    expect(find.textContaining('Type the 6-digit code'), findsOneWidget);
    expect(srv.calls, isNot(contains('portal:otpLogin')), reason: 'not sent to the Portal');
    await t.enterText(find.byKey(const Key('login-otp-code')), '111111');
    await settle(t, 300);
    await seen(t, find.byKey(const Key('login-go')));
    await t.tap(find.byKey(const Key('login-go')));
    await net(t);
    expect(find.textContaining('The code is wrong or has expired.'), findsOneWidget);
    expect(s.stage, Stage.signedOut);
    expect(find.byKey(const Key('login-otp-code')), findsOneWidget, reason: 'still on the code');
    // after the 60 seconds another code can be asked
    await settle(t, 61000);
    expect(t.widget<TextButton>(find.byKey(const Key('login-otp-again'))).onPressed, isNotNull);
    expect(find.text('Send again'), findsOneWidget);
    await tapK(t, 'login-otp-again');
    await net(t);
    expect(srv.codesTo.length, 2);
    // the right code: the same sign-in as with the password
    await t.enterText(find.byKey(const Key('login-otp-code')), '482913');
    await settle(t, 300);
    await seen(t, find.byKey(const Key('login-go')));
    await t.tap(find.byKey(const Key('login-go')));
    await net(t);
    expect(s.stage, Stage.pickSite);
    expect(s.email, 'sujit@rcl.test', reason: 'his account – the user ID every module knows');
    expect(srv.calls, containsAllInOrder(['portal:options', 'portal:otpSend', 'portal:otpLogin', 'portal:otpSend', 'portal:otpLogin', 'portal:me']));
    expect(srv.calls, isNot(contains('portal:login')));
  }, tags: ['golden']);

  /* (25-11-2026, his words: "login with otp krtan given password nko aahe new set kru shakel … forgot kru shkel email la otp yeil
   * forgat krun new set kru shakel … resend 6 time tya nantr 15 minute cha block … remaining kiti sangitle jail"; his answers: 6 codes,
   * 6 wrong codes, "Forgot password" for everybody but the Super Admin) the Portal counts; the app says what it answered. */
  testWidgets('(25-11-2026) "Forgot password?" with the e-mail code: the e-mail, "Send code" (how many more codes), a wrong code says the tries left, the right code with the new password twice – in', (t) async {
    phone(t);
    final srv = FakeServer()..otpOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.enterText(find.byType(TextField).at(0), 'sujit.own@rcl.test');
    await tapK(t, 'login-forgot');
    await settle(t, 600);
    expect(find.byKey(const Key('login-reset-title')), findsOneWidget, reason: 'the forgot card – not the help of before');
    expect(find.byKey(const Key('forgot-ok')), findsNothing);
    expect(t.widget<TextField>(find.byKey(const Key('login-reset-mail'))).controller!.text, 'sujit.own@rcl.test', reason: 'the e-mail typed is carried over');
    expect(find.byKey(const Key('login-reset-code')), findsNothing, reason: 'first "Send code"');
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.resetTo, ['sujit.own@rcl.test'], reason: 'the code of "Forgot password" (its e-mail says so)');
    expect(find.byKey(const Key('login-reset-code')), findsOneWidget);
    expect(find.text('5 more codes can be asked for, then you wait 15 minutes.'), findsOneWidget);
    expect(t.widget<TextButton>(find.byKey(const Key('login-reset-again'))).onPressed, isNull, reason: 'the 60 seconds between two codes');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1h_forgot_password.png'));
    // the two new passwords not the same: said here, nothing sent
    await t.enterText(find.byKey(const Key('login-reset-code')), '482913');
    await t.enterText(find.byType(TextField).at(2), 'Mule#2026x');
    await t.enterText(find.byType(TextField).at(3), 'Mule#2026y');
    await seen(t, find.byKey(const Key('login-go')));
    await tapK(t, 'login-go');
    await settle(t, 600);
    expect(find.textContaining('The two new passwords are not the same.'), findsOneWidget);
    expect(srv.calls, isNot(contains('portal:otpReset')));
    // a wrong code: the tries left; the code box empties
    await t.enterText(find.byKey(const Key('login-reset-code')), '111111');
    await t.enterText(find.byType(TextField).at(3), 'Mule#2026x');
    await seen(t, find.byKey(const Key('login-go')));
    await tapK(t, 'login-go');
    await net(t);
    expect(find.text('The code is wrong or has expired. 5 tries left – after that you wait 15 minutes.'), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('login-reset-code'))).controller!.text, '');
    expect(s.stage, Stage.signedOut);
    // the right code: the password set, the app opens
    await t.enterText(find.byKey(const Key('login-reset-code')), '482913');
    await seen(t, find.byKey(const Key('login-go')));
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.newPassword, 'Mule#2026x');
    expect(s.stage, Stage.pickSite);
    expect(srv.calls, containsAllInOrder(['portal:otpSend', 'portal:otpReset', 'portal:otpReset', 'portal:me']));
    expect(srv.calls, isNot(contains('portal:login')));
  }, tags: ['golden']);

  testWidgets('(25-11-2026) the e-mail code switched off: "Forgot password?" says to ask the Super Admin – as before', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapK(t, 'login-forgot');
    await settle(t, 600);
    expect(find.textContaining('Ask the Super Admin for a one-time password.'), findsOneWidget);
    expect(find.byKey(const Key('login-reset-title')), findsNothing);
    await tapK(t, 'forgot-ok');
    await settle(t, 600);
  });

  testWidgets('(25-11-2026) signed in with a code on a given password: "Set your own password" asks only the new one, twice', (t) async {
    phone(t);
    final srv = FakeServer()
      ..otpOn = true
      ..mustChange = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.enterText(find.byType(TextField).at(0), 'sujit.own@rcl.test');
    await tapK(t, 'login-otp');
    await settle(t, 600);
    await tapK(t, 'login-go');
    await net(t);
    expect(find.text('5 more codes can be asked for, then you wait 15 minutes.'), findsOneWidget, reason: 'the e-mail code says it too');
    await t.enterText(find.byKey(const Key('login-otp-code')), '482913');
    await seen(t, find.byKey(const Key('login-go')));
    await tapK(t, 'login-go');
    await net(t);
    expect(s.stage, Stage.setPassword);
    expect(s.byCode, isTrue);
    expect(find.byKey(const Key('login-pw-bycode')), findsOneWidget);
    expect(find.text('Given password'), findsNothing, reason: 'the given password is not asked');
    expect(find.byType(TextField), findsNWidgets(2), reason: 'the new password twice');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1i_own_password_by_code.png'));
    await t.enterText(find.byType(TextField).at(0), 'Mule#2026x');
    await t.enterText(find.byType(TextField).at(1), 'Mule#2026x');
    await seen(t, find.text('Save and open'));
    await settle(t, 400);
    await t.tap(find.text('Save and open'));
    await net(t);
    expect(srv.newPassword, 'Mule#2026x');
    expect(s.stage, Stage.pickSite);
  }, tags: ['golden']);

  /* (3.166.0) THE CODE BY WHATSAPP (the Portal's "Login with WhatsApp OTP" of 22-11-2026; his design A and the motion he approved):
   * the sheet opens on it; the sixth digit checks the code by itself – no button; a wrong code shakes red and the boxes empty;
   * "Copy code" in WhatsApp and back: it fills by itself; "Use email and password" is one tap away. */
  testWidgets('(3.166.0) WhatsApp switched on: the sign-in opens on it – the number, "Send code on WhatsApp", the six boxes; "Use email and password" and back', (t) async {
    phone(t);
    final srv = FakeServer()
      ..waOn = true
      ..otpOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget, reason: 'the sheet opens on WhatsApp');
    expect(find.byKey(const Key('login-wa-pw')), findsOneWidget, reason: '"Use email and password" one tap away');
    expect(find.text('Send code on WhatsApp'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1e_whatsapp_number.png'));
    // a number that is not one: said here, nothing sent
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '12345');
    await tapK(t, 'login-go');
    await settle(t, 600);
    expect(find.textContaining('Enter your 10-digit mobile number.'), findsOneWidget);
    expect(srv.calls, isNot(contains('portal:waSend')));
    // "+91 98765 43210" as people type it: the 10 digits go
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '+91 98765 43210');
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.waTo, ['9876543210']);
    expect(find.byKey(const Key('login-wa-code')), findsOneWidget, reason: 'the six boxes');
    expect(find.text('+91 98765 43210'), findsOneWidget, reason: 'sent to – with "Change"');
    expect(find.byKey(const Key('login-go')), findsNothing, reason: 'no button: the sixth digit checks the code by itself');
    expect(find.byKey(const Key('login-wa-wait')), findsOneWidget, reason: 'the 60 seconds before another code');
    expect(find.text('You are signed in as soon as the 6th digit is in.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('login-wa-code')), '482');
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1f_whatsapp_code.png'));
    expect(srv.calls, isNot(contains('portal:waLogin')), reason: 'three digits: nothing checked yet');
    // "Change": back to the number
    await tapK(t, 'login-wa-change');
    await settle(t, 600);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget);
    // "Use email and password": the password card – its two ways under "Sign in" side by side
    await tapK(t, 'login-wa-pw');
    await settle(t, 600);
    expect(find.byType(TextField), findsNWidgets(2), reason: 'the e-mail and the password');
    expect(find.byKey(const Key('login-wa')), findsOneWidget);
    expect(find.byKey(const Key('login-otp')), findsOneWidget, reason: '"Login with Email OTP" stays');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1g_password_with_whatsapp.png'));
    await tapK(t, 'login-wa');
    await settle(t, 600);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget, reason: 'back to WhatsApp');
    // the password way works as ever
    await tapK(t, 'login-wa-pw');
    await settle(t, 600);
    await t.enterText(find.byType(TextField).at(0), 'sujit@rcl.test');
    await t.enterText(find.byType(TextField).at(1), 'Nashik#Road848!');
    await t.tap(find.byKey(const Key('login-go')));
    await net(t);
    expect(s.stage, Stage.pickSite);
    expect(srv.calls, isNot(contains('portal:waLogin')));
  }, tags: ['golden']);

  testWidgets('(3.166.0) WhatsApp code: a wrong code shakes red and the boxes empty; the right one signs in by itself – no button', (t) async {
    phone(t);
    final srv = FakeServer()..waOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('login-otp')), findsNothing, reason: 'the e-mail code switched off');
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '9876543210');
    await tapK(t, 'login-go');
    await net(t);
    // wrong: checked by itself at the sixth digit, said in red, the boxes empty, still on the code
    await t.enterText(find.byKey(const Key('login-wa-code')), '111111');
    await net(t, 2400);
    expect(srv.calls.where((c) => c == 'portal:waLogin').length, 1, reason: 'checked once, by itself');
    expect(find.text('The code is wrong or has expired. 5 tries left – after that you wait 15 minutes.'), findsOneWidget, reason: '(25-11-2026) the tries left');
    expect(t.widget<TextField>(find.byKey(const Key('login-wa-code'))).controller!.text, '', reason: 'the boxes emptied');
    expect(s.stage, Stage.signedOut);
    expect(find.byKey(const Key('login-wa-code')), findsOneWidget, reason: 'still on the code');
    // right: checked by itself – Verified ✓ – straight in
    await t.enterText(find.byKey(const Key('login-wa-code')), '482913');
    await settle(t, 300);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(t, 1300);
    expect(find.byKey(const Key('code-ok')), findsOneWidget, reason: 'the bar green and its ✓');
    expect(find.text('Verified – signing you in'), findsOneWidget);
    await net(t, 1800);
    expect(s.stage, Stage.pickSite);
    expect(s.email, 'sujit@rcl.test', reason: 'his account – the user ID every module knows');
    expect(srv.calls, containsAllInOrder(['portal:options', 'portal:waSend', 'portal:waLogin', 'portal:waLogin', 'portal:me']));
    expect(srv.calls, isNot(contains('portal:login')));
  });

  testWidgets('(3.166.0) WhatsApp code: back from WhatsApp the copied code fills the boxes and signs in by itself; "Paste code" too', (t) async {
    phone(t);
    var clip = '';
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.getData') return {'text': clip};
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final srv = FakeServer()..waOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '9876543210');
    await tapK(t, 'login-go');
    await net(t);
    // "Paste code" with something else on the clipboard: nothing is filled
    clip = 'hello';
    await tapK(t, 'login-wa-paste');
    await net(t);
    expect(t.widget<TextField>(find.byKey(const Key('login-wa-code'))).controller!.text, '');
    // to WhatsApp, "Copy code", back: it fills and checks by itself
    clip = '482913';
    for (final st in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await settle(t, 300);
    for (final st in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await net(t, 2400);
    await net(t, 1200);
    expect(srv.calls, contains('portal:waLogin'));
    expect(s.stage, Stage.pickSite);
  });

  /* (3.192.0) "LOGIN WITH MOBILE NUMBER" – the Portal's code by SMS (MSG91, 05-12-2026 – his words: "email login ata jas chalu aahe te
   * main aasel login with mobile number ha option de mobile takla ki otp yeil systeam madhe jr mobile number nasel tr otp nahi janar"):
   * the password card stays first; the option under "Sign in" opens the number card and the six boxes of the WhatsApp code – by SMS,
   * no WhatsApp sign; a number the Portal does not know gets no code and is told so. */
  /* (3.193.0, his words of 05-12-2026: "app madhe pn main login systeam mobile and otp hech asel … otp problem ala tr mg email pn krta yaw
   * email madhe login with otp and password") the SMS code on: the sheet OPENS on the mobile number; "Use email and password" → the
   * password card with "Mobile OTP" · "Email OTP". */
  testWidgets('(3.193.0) Login with mobile number: the sheet opens on it; "Use email and password" and back; an unknown number gets no code; the six boxes sign in', (t) async {
    phone(t);
    final srv = FakeServer()
      ..smsOn = true
      ..otpOn = true
      ..waOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget, reason: 'the mobile number + OTP is the main sign-in');
    await tapK(t, 'login-wa-pw');
    await settle(t, 600);
    expect(find.byType(TextField), findsNWidgets(2), reason: '"Use email and password": the e-mail and the password');
    expect(find.byKey(const Key('login-sms')), findsOneWidget, reason: '"Mobile OTP" back');
    expect(find.byKey(const Key('login-otp')), findsOneWidget, reason: '"Email OTP" beside it');
    expect(find.byKey(const Key('login-wa')), findsNothing, reason: 'with SMS on the WhatsApp code is not offered');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1j_password_with_mobile.png'));
    await tapK(t, 'login-sms');
    await settle(t, 600);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget);
    expect(find.text('Login with mobile number'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
    expect(find.text('Code on WhatsApp'), findsNothing, reason: 'no WhatsApp sign on the SMS card');
    expect(find.byKey(const Key('login-wa-pw')), findsOneWidget, reason: '"Use email and password" one tap away');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1k_mobile_number.png'));
    // a number the Portal does not know: no code, said plainly – still on the number
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '9123456789');
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.smsTo, isEmpty);
    expect(find.textContaining('Unable to send a code to this number.'), findsOneWidget);
    expect(find.byKey(const Key('login-wa-code')), findsNothing);
    // his own number: the code by SMS, the six boxes
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '+91 98765 43210');
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.smsTo, ['9876543210']);
    expect(srv.waTo, isEmpty, reason: 'nothing by WhatsApp');
    expect(find.byKey(const Key('login-wa-code')), findsOneWidget);
    expect(find.text('We sent the code by SMS to your mobile. It comes from SKTCHL.'), findsOneWidget);
    expect(find.text('No code?'), findsOneWidget);
    await t.enterText(find.byKey(const Key('login-wa-code')), '482');
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1l_mobile_code.png'));
    // "Use email and password" and back to the number
    await tapK(t, 'login-wa-pw');
    await settle(t, 600);
    expect(find.byType(TextField), findsNWidgets(2));
    await tapK(t, 'login-sms');
    await settle(t, 600);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.192.0) Login with mobile number: a wrong code is red with the tries left; the right one signs in by itself', (t) async {
    phone(t);
    final srv = FakeServer()..smsOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('login-wa-mobile')), findsOneWidget, reason: '(3.193.0) the sheet opens on the mobile number');
    expect(find.text('Login with mobile number'), findsOneWidget);
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '9876543210');
    // (05-12-2026, "11 digit or jast digit takta yeu naye") the 11th digit is not taken
    await t.enterText(find.byKey(const Key('login-wa-mobile')), '98765432101');
    await t.pump();
    expect(t.widget<TextField>(find.byKey(const Key('login-wa-mobile'))).controller!.text, '9876543210', reason: '10 digits – the 11th typed is not taken');
    await tapK(t, 'login-go');
    await net(t);
    await t.enterText(find.byKey(const Key('login-wa-code')), '111111');
    await net(t, 2400);
    expect(srv.calls.where((c) => c == 'portal:smsLogin').length, 1, reason: 'checked once, by itself');
    expect(find.text('The code is wrong or has expired. 5 tries left – after that you wait 15 minutes.'), findsOneWidget);
    expect(s.stage, Stage.signedOut);
    await t.enterText(find.byKey(const Key('login-wa-code')), '482913');
    await settle(t, 300);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(t, 1300);
    expect(find.byKey(const Key('code-ok')), findsOneWidget);
    await net(t, 1800);
    expect(s.stage, Stage.pickSite);
    expect(s.email, 'sujit@rcl.test');
    expect(srv.calls, containsAllInOrder(['portal:options', 'portal:smsSend', 'portal:smsLogin', 'portal:smsLogin', 'portal:me']));
    expect(srv.calls, isNot(contains('portal:waSend')));
    expect(srv.calls, isNot(contains('portal:login')));
  });

  /* (3.193.0, his words of 05-12-2026: "ata password forgot reset pn otp ne krta yaw") "Forgot password?" with the mobile number: the code by
   * SMS, then the code and the new password twice – in. */
  testWidgets('(3.193.0) "Forgot password?" with the mobile number: the SMS code ("sent" only after it went), the new password twice – in', (t) async {
    phone(t);
    final srv = FakeServer()
      ..smsOn = true
      ..otpOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapK(t, 'login-wa-pw');
    await settle(t, 600);
    await t.enterText(find.byType(TextField).at(0), '98765 43210');
    await tapK(t, 'login-forgot');
    await settle(t, 600);
    expect(find.byKey(const Key('login-reset-title')), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('login-reset-mail'))).controller!.text, '9876543210', reason: 'the number typed is carried over (its 10 digits – 05-12-2026)');
    expect(find.text('Email or mobile number'), findsOneWidget);
    expect(find.byKey(const Key('login-reset-sent')), findsNothing);
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.smsTo, ['9876543210']);
    expect(srv.resetTo, ['9876543210'], reason: 'the code of "Forgot password" by SMS');
    expect(find.text('The code has been sent by SMS to your mobile.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/1m_forgot_by_mobile.png'));
    await t.enterText(find.byKey(const Key('login-reset-code')), '482913');
    await t.enterText(find.byType(TextField).at(2), 'Mule#2026x');
    await t.enterText(find.byType(TextField).at(3), 'Mule#2026x');
    await seen(t, find.byKey(const Key('login-go')));
    await tapK(t, 'login-go');
    await net(t);
    expect(srv.newPassword, 'Mule#2026x');
    expect(s.stage, Stage.pickSite);
    expect(srv.calls, containsAllInOrder(['portal:smsSend', 'portal:smsReset', 'portal:me']));
    expect(srv.calls, isNot(contains('portal:otpSend')));
  }, tags: ['golden']);

  testWidgets('(3.193.0) "sent" only when the code went: an e-mail that gets no code is said in red, the card stays on "Send code"; a number too', (t) async {
    phone(t);
    final srv = FakeServer()
      ..smsOn = true
      ..otpOn = true;
    final s = make(srv);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await tapK(t, 'login-wa-pw');
    await settle(t, 600);
    await t.enterText(find.byType(TextField).at(0), 'nobody@rcl.test');
    await tapK(t, 'login-otp');
    await settle(t, 600);
    await seen(t, find.text('Send code'));
    await t.tap(find.text('Send code'));
    await net(t);
    expect(srv.calls, contains('portal:otpSend'));
    expect(find.textContaining('Unable to send a code.'), findsOneWidget, reason: 'said plainly – no "sent"');
    expect(find.byKey(const Key('login-otp-code')), findsNothing, reason: 'no code box: nothing went');
    expect(find.byKey(const Key('login-otp-sent')), findsNothing);
    // the right e-mail: "sent", the code box
    await t.enterText(find.byKey(const Key('login-otp-mail')), 'sujit.own@rcl.test');
    await settle(t, 300);
    await seen(t, find.text('Send code'));
    await t.tap(find.text('Send code'));
    await net(t);
    expect(srv.codesTo, ['sujit.own@rcl.test']);
    expect(find.byKey(const Key('login-otp-sent')), findsOneWidget);
    expect(find.byKey(const Key('login-otp-code')), findsOneWidget);
  });

  /* (3.167.0) THE WHATSAPP ASSISTANT – the Portal's step 15: "Connect WhatsApp" (a code sent from his own WhatsApp verifies it for 10
   * days) on Me and in "My HR"; the console's "WhatsApp" (who is verified now, "End"). */
  testWidgets('(3.167.0) Connect WhatsApp: only when the Portal has it on; the code, "Open WhatsApp" with it typed; verified by itself', (t) async {
    phone(t);
    final off = FakeServer();
    off.prefs['brief'] = false;
    final s0 = await ready(t, off);
    await t.pumpWidget(RclApp(session: s0));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    expect(find.byKey(const Key('me-wa')), findsNothing, reason: 'switched off at the Portal: nothing is shown');
    final srv = FakeServer()..waBot = true;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await tapK(t, 'me-wa');
    await net(t);
    expect(find.byKey(const Key('wa-not')), findsOneWidget);
    expect(find.textContaining('Verify once in 10 days'), findsOneWidget);
    expect(find.textContaining('never given there'), findsOneWidget, reason: 'personal, KYC and bank details are never given on WhatsApp');
    final opened = <Uri>[];
    waOpen = (u) async {
      opened.add(u);
      return true;
    };
    addTearDown(() => waOpen = (u) async => false);
    await tapK(t, 'wa-get');
    await net(t);
    expect(find.text('404171'), findsOneWidget);
    expect(find.textContaining('Send this code from your WhatsApp (98••••••10) to +91 90000 00001'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/2w_connect_whatsapp.png'));
    await tapK(t, 'wa-open');
    await settle(t, 300);
    expect(opened.map((u) => '$u'), ['https://wa.me/919000000001?text=LINK%20404171'], reason: 'WhatsApp opens with "LINK 404171" typed to the assistant');
    // he presses Send in WhatsApp: the Portal verifies it – this screen sees it by itself
    srv.waLinked = true;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(t, 4300);
    await net(t);
    expect(find.byKey(const Key('wa-linked')), findsOneWidget);
    expect(find.textContaining('Verified on WhatsApp until 24-10-2026'), findsOneWidget);
    expect(find.byKey(const Key('wa-code')), findsNothing);
    await tapK(t, 'wa-end');
    await net(t);
    expect(find.byKey(const Key('wa-not')), findsOneWidget, reason: 'disconnected');
  }, tags: ['golden']);

  testWidgets('(3.167.0) Connect WhatsApp: no mobile on his sign-in – said so, no code', (t) async {
    phone(t);
    final srv = FakeServer()
      ..waBot = true
      ..waHasMobile = false;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await tapK(t, 'me-wa');
    await net(t);
    expect(find.byKey(const Key('wa-nomobile')), findsOneWidget);
    expect(find.byKey(const Key('wa-get')), findsNothing);
    expect(find.byKey(const Key('wa-mob')), findsNothing, reason: 'only the Super Admin puts his own number here');
  });

  testWidgets('(3.167.0) the Super Admin: the console\'s "WhatsApp" lists who is verified and ends one; his own number on Connect WhatsApp', (t) async {
    phone(t);
    final sa = FakeServer()
      ..superAdmin = true
      ..waBot = true
      ..waHasMobile = false;
    sa.prefs['brief'] = false;
    final s = await ready(t, sa);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    await tapK(t, 'me-super');
    await net(t);
    sa.waRows.add({'id': 7, 'email': 'ravi@rcl.test', 'name': 'Ravi Patil', 'mobile': '97••••••12', 'since': '2026-10-14T05:00:00Z', 'until': '2026-10-24T05:00:00Z', 'seen': '2026-10-14T06:00:00Z'});
    await tapK(t, 'sa-t-wa');
    await net(t);
    expect(find.byKey(const Key('sa-wa-7')), findsOneWidget);
    expect(find.textContaining('ravi@rcl.test · 97••••••12'), findsOneWidget);
    await tapK(t, 'sa-wa-end-7');
    await net(t);
    expect(find.byKey(const Key('sa-wa-7')), findsNothing);
    expect(sa.calls, containsAllInOrder(['admin:waSessions', 'admin:waEnd', 'admin:waSessions']));
    expect(find.textContaining('Nobody is verified on WhatsApp now.'), findsOneWidget);
    // his own WhatsApp: the number first (Users & Access does not change his account), then the code
    await t.pageBack();
    await net(t);
    await tapK(t, 'me-wa');
    await net(t);
    expect(find.textContaining('Verify once in a day'), findsOneWidget, reason: 'the Super Admin: one day');
    await t.enterText(find.byKey(const Key('wa-mob')), '12');
    await tapK(t, 'wa-mob-save');
    await net(t);
    expect(find.byKey(const Key('wa-err')), findsOneWidget);
    await t.enterText(find.byKey(const Key('wa-mob')), '+91 98765 43210');
    await tapK(t, 'wa-mob-save');
    await net(t);
    expect(find.byKey(const Key('wa-get')), findsOneWidget);
    expect(sa.portalAdminSent.where((x) => x['action'] == 'waMyMobile').last['mobile'], '9876543210', reason: '(05-12-2026) the box keeps the 10 digits of a number typed with +91');
  });

  testWidgets('(3.104.0) e-mail not verified: the strip on Home, "Verify my e-mail" on Me – his own e-mail, the code, verified; then no strip', (t) async {
    phone(t);
    final srv = FakeServer()..mailInfo = {'verified': false, 'canVerify': true, 'remind': true};
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(s.mailRemind, true);
    expect(find.byKey(const Key('mail-strip')), findsOneWidget, reason: 'asked of the Portal when Home opens');
    expect(find.byKey(const Key('mail-strip-go')), findsOneWidget);
    expect(srv.alerts, 1);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/2m_verify_strip.png'));
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    expect(find.byKey(const Key('me-verified')), findsNothing);
    await tapK(t, 'me-verify');
    await net(t);
    expect(find.byKey(const Key('ve-mail')), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('ve-mail'))).controller!.text, 'sujit@rcl.test', reason: 'his user ID is filled in – he types his own e-mail over it');
    expect(find.byKey(const Key('ve-code')), findsNothing);
    // another user's e-mail is refused by the Portal
    await t.enterText(find.byKey(const Key('ve-mail')), 'taken@rcl.test');
    await settle(t, 300);
    await t.tap(find.byKey(const Key('ve-go')));
    await net(t);
    expect(find.textContaining('already another user'), findsOneWidget);
    expect(find.byKey(const Key('ve-code')), findsNothing);
    // his own e-mail: the code goes there
    await t.enterText(find.byKey(const Key('ve-mail')), 'sujit.real@rcl.test');
    await settle(t, 300);
    expect(find.byKey(const Key('ve-err')), findsNothing);
    await t.tap(find.byKey(const Key('ve-go')));
    await net(t);
    expect(srv.codesTo, ['sujit.real@rcl.test']);
    expect(find.byKey(const Key('ve-code')), findsOneWidget);
    expect(t.widget<TextButton>(find.byKey(const Key('ve-again'))).onPressed, isNull);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/2n_verify_email.png'));
    await t.enterText(find.byKey(const Key('ve-code')), '000000');
    await settle(t, 300);
    await t.tap(find.byKey(const Key('ve-go')));
    await net(t);
    expect(find.textContaining('The code is wrong or has expired.'), findsOneWidget);
    expect(s.mailVerified, false);
    await t.enterText(find.byKey(const Key('ve-code')), '482913');
    await settle(t, 300);
    await t.tap(find.byKey(const Key('ve-go')));
    await net(t);
    expect(find.byKey(const Key('ve-ok')), findsOneWidget, reason: 'told once which e-mail signs in from now on');
    expect(s.mailVerified, true);
    expect(s.mailLogin, 'sujit.real@rcl.test');
    expect(s.email, 'sujit@rcl.test', reason: 'the user ID is not touched');
    await t.tap(find.byKey(const Key('ve-ok')));
    await net(t);
    expect(find.byKey(const Key('ve-mail')), findsNothing, reason: 'back on Me');
    expect(find.byKey(const Key('me-verified')), findsOneWidget);
    expect(find.byKey(const Key('me-verify')), findsNothing);
    await t.tap(find.byKey(const Key('tab-home')));
    await net(t);
    expect(find.byKey(const Key('mail-strip')), findsNothing);
    expect(srv.alerts, 1, reason: 'a verified person is not reminded');
  }, tags: ['golden']);

  testWidgets('(3.104.0) nothing of it for a person the Portal says nothing about (the Super Admin, the steps not run) or with the reminder off', (t) async {
    phone(t);
    final srv = FakeServer();
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(s.mail, isNull);
    expect(find.byKey(const Key('mail-strip')), findsNothing);
    expect(srv.calls, isNot(contains('portal:emailAlert')));
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    expect(find.byKey(const Key('me-verify')), findsNothing);
    expect(find.byKey(const Key('me-verified')), findsNothing);
  });

  testWidgets('(3.104.0) not verified and the reminder switched off: no strip, nothing asked – but he can verify from Me', (t) async {
    phone(t);
    final srv2 = FakeServer()..mailInfo = {'verified': false, 'canVerify': true, 'remind': false};
    srv2.prefs['brief'] = false;
    final s2 = await ready(t, srv2);
    await t.pumpWidget(RclApp(session: s2));
    await net(t);
    expect(find.byKey(const Key('mail-strip')), findsNothing);
    expect(srv2.calls, isNot(contains('portal:emailAlert')));
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    expect(find.byKey(const Key('me-verify')), findsOneWidget);
  });

  /* (3.174.0 – the approved design "LION – Quick attendance & clean modules", boards 1–5; his words: "konti hi site open keli tri attendace
   * option asel te dable ki lagech slefi sathi camera open click kel attendace lavli baki terms check krun … hr madhe jaun sagle krt basaych
   * nahi") the card on the site home – in the place of Vehicle's small tile of 3.105.0 / 3.121.0 */
  testWidgets('(3.174.0) attendance from the site home: the card (Mark IN) – the selfie at once, the punch with HR\'s checks, said big, back on the site home by itself ("IN marked · 10:30", Mark OUT); OUT asked first; then done → Open HR', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    final selfie = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    attendSelfieForTest = (_) async => selfie;
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()..hrSite = true;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    s.pickModule(null);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('mods-vehicle')), findsOneWidget, reason: 'the site home');
    expect(find.byKey(const Key('att-card')), findsOneWidget, reason: 'he has HR');
    expect(find.text('Not marked yet today'), findsOneWidget);
    expect(find.text('Mark IN'), findsOneWidget);
    expect(find.text('Have a safe and productive day'), findsNothing, reason: 'the card in the place of the wish');
    expect(srv.hrSent.where((x) => x['action'] == 'myAttend'), isEmpty, reason: 'the card shows what this phone kept – nothing asked of HR');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_att_card_in.png'));
    // one press: the place is read, the selfie taken (the camera opens by itself), HR takes the punch – said big, once
    await t.tap(find.byKey(const Key('att-go')));
    await net(t);
    expect(find.byKey(const Key('att-ok-page')), findsOneWidget);
    expect(find.text('10:30'), findsOneWidget);
    expect(srv.hrPunches.length, 1);
    expect(srv.hrPunches.last['kind'], 'in');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_att_marked.png'));
    // … and back on the site home by itself – the card has turned
    await settle(t, 3200);
    await net(t);
    expect(find.byKey(const Key('att-ok-page')), findsNothing);
    expect(find.byKey(const Key('att-card')), findsOneWidget);
    expect(find.text('IN marked'), findsOneWidget);
    expect(find.text(' · 10:30'), findsOneWidget);
    expect(find.text('Mark OUT'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_att_card_out.png'));
    // OUT is asked first – "No, stay on duty" changes nothing
    await t.tap(find.byKey(const Key('att-go')));
    await net(t);
    expect(find.byKey(const Key('so-ask')), findsOneWidget);
    await t.tap(find.byKey(const Key('so-no')));
    await net(t);
    expect(srv.hrPunches.length, 1);
    await t.tap(find.byKey(const Key('att-go')));
    await net(t);
    await t.tap(find.byKey(const Key('so-yes')));
    await net(t); // (one wait only: the message of a punch goes by itself after three seconds)
    expect(find.byKey(const Key('att-ok-page')), findsOneWidget);
    await t.tap(find.byKey(const Key('att-ok')));
    await net(t);
    expect(srv.hrPunches.length, 2);
    expect(srv.hrPunches.last['kind'], 'out');
    expect(find.text('Attendance done'), findsOneWidget);
    expect(find.textContaining('IN 10:30'), findsOneWidget);
    expect(find.byKey(const Key('att-go')), findsNothing, reason: 'nothing more to mark');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_att_card_done.png'));
    // Open HR: HR's own pages, as its tile opens them
    await t.tap(find.byKey(const Key('att-hr')));
    await net(t);
    expect(find.byKey(const Key('hr-home')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.174.0) the one press goes only the way the button said: the card says IN, HR says OUT (an entry of the HR office) – the page is shown, nothing is punched by itself', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    attendSelfieForTest = (_) async => Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
    addTearDown(() {
      attendSelfieForTest = null;
      AttendKit.kit = AttendKit();
    });
    final srv = FakeServer()..hrSite = true;
    srv.prefs['brief'] = false;
    srv.hrPunches.add({'id': 'pn1', 'client_id': 'c1', 'kind': 'in', 'at': '2026-10-14T03:00:00.000Z', 'time': '08:30', 'place_id': 'pl1', 'offline': false, 'status': 'ok'});
    final s = await ready(t, srv);
    s.pickModule(null);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.text('Mark IN'), findsOneWidget, reason: 'this phone kept nothing of today');
    await t.tap(find.byKey(const Key('att-go')));
    await net(t);
    expect(find.byKey(const Key('att-ok-page')), findsNothing);
    expect(srv.hrPunches.length, 1, reason: 'no OUT by itself');
    expect(find.byKey(const Key('att-punch')), findsOneWidget, reason: 'HR\'s page – he marks OUT himself');
  });

  testWidgets('(3.110.0) the site\'s rule "once a day": after the day\'s IN and OUT the bar is off and says so; a day closed by itself (OUT forgotten) is said with its time', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrOnce = true
      ..hrBound = 'and-test-phone-1';
    srv.prefs['brief'] = false;
    srv.hrPunches.addAll([
      {'id': 'pn1', 'client_id': 'c1', 'kind': 'in', 'at': '2026-10-14T03:00:00.000Z', 'time': '08:30', 'place_id': 'pl1', 'offline': false, 'status': 'ok'},
      {'id': 'pn2', 'client_id': 'c2', 'kind': 'out', 'at': '2026-10-14T04:30:00.000Z', 'time': '10:00', 'place_id': 'pl1', 'offline': false, 'status': 'ok'},
    ]);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await attPage(t);
    expect(find.byKey(const Key('att-once')), findsOneWidget);
    expect(find.byKey(const Key('att-closed')), findsNothing);
    expect(t.widget<FilledButton>(find.byKey(const Key('att-punch'))).onPressed, null, reason: 'nothing more today');
    expect(find.descendant(of: find.byKey(const Key('att-punch')), matching: find.textContaining('attendance is done')), findsOneWidget);
    expect(srv.hrSent.where((x) => x['action'] == 'punch'), isEmpty);
    await t.pageBack();
    await net(t);
    // he forgot OUT: the shift's time has passed – closed by itself, absent; he is told what to do
    srv.hrPunches.removeLast();
    srv.hrClosed = '23:50';
    await attPage(t);
    expect(find.byKey(const Key('att-closed')), findsOneWidget);
    expect(find.textContaining('closed automatically at 23:50'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('att-punch'))).onPressed, null);
  });

  testWidgets('(3.105.0 → 3.174.0) no HR: no attendance card on the site home (the wish there), no attendance in Vehicle', (t) async {
    phone(t);
    final srv = FakeServer();
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('att-card')), findsNothing);
    s.pickModule(null);
    await net(t);
    expect(find.byKey(const Key('mods-vehicle')), findsOneWidget);
    expect(find.byKey(const Key('att-card')), findsNothing);
    expect(find.text('Have a safe and productive day'), findsOneWidget);
  });

  /* (3.106.0 – asked 12-11-2026: "All" first among the dates; the photos small, each beside the box it fills) */
  testWidgets('(3.106.0) the entries list opens on "All dates" – the newest of every date; a tap on a day: that day only; "All" again', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    expect(find.byKey(const Key('day-all')), findsOneWidget);
    expect(find.byKey(const Key('en-all-head')), findsOneWidget, reason: 'all dates is the one chosen');
    expect(srv.listAsked.last, {'fn': 'getDieselIssues', 'from': '', 'to': ''}, reason: 'no dates asked – the newest of all');
    expect(find.text('Sany 210 (No.1)'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/5c_entries_all.png'));
    await t.tap(find.byKey(const Key('day-2026-10-13')));
    await net(t);
    expect(find.byKey(const Key('en-all-head')), findsNothing);
    expect(find.text('13-10-2026, Tue'), findsOneWidget);
    expect([srv.listAsked.last['from'], srv.listAsked.last['to'], srv.listAsked.last['all']], ['2026-10-13', '2026-10-13', true]);
    await t.tap(find.byKey(const Key('day-all')));
    await net(t);
    expect(find.byKey(const Key('en-all-head')), findsOneWidget);
    expect(srv.listAsked.last['from'], '');
  }, tags: ['golden']);

  testWidgets('(3.106.0) a new Diesel Issue: the date and the shift on one line; each photo small, beside the box it fills – the dispenser\'s beside the litres', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-plus')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('plus-Diesel Issue')));
    await net(t);
    expect(find.byKey(const Key('photo-first')), findsOneWidget);
    for (final k in ['dash', 'pump', 'veh', 'reg']) {
      expect(find.byKey(Key('photo-$k')), findsOneWidget, reason: 'the $k photo can be taken');
    }
    expect(find.widgetWithText(ChoiceChip, '50'), findsNothing, reason: '(3.129.0) no quick litres on any site');
    final shot = t.getRect(find.byKey(const Key('photo-pump'))), box = t.getRect(find.byKey(const Key('d-qty')));
    expect(shot.right, lessThan(box.left), reason: 'the photo on the left of its box');
    expect((shot.center.dy - box.center.dy).abs(), lessThan(30), reason: 'on the same line');
    expect(shot.width, lessThan(90), reason: 'small');
    final day = t.getRect(find.text('14-10-2026')), shift = t.getRect(find.text('Night'));
    expect((day.center.dy - shift.center.dy).abs(), lessThan(30), reason: 'the date and the shift on one line');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/6c_issue_photos_beside.png'));
  }, tags: ['golden']);

  // ---------- (3.129.0, Mechanical update-259) HO's fill in four steps ----------
  FakeServer hoServer() {
    final srv = FakeServer()
      ..perms.addAll({'Fuel Cards': 'Edit', 'Dashboard': 'View'})
      ..card = true
      ..dashAns = {'km': 45900, 'check': ''}
      ..fillAns = {'litres': 35.88, 'rate': 111.48, 'amount': 4000, 'check': ''};
    srv.accounts.add({'name': 'BPCL SMARTFLEET', 'company': 'Bharat Petroleum', 'active': true, 'balance': 50045, 'lowAt': 5000});
    for (final i in [0, 1]) {
      srv.cards[i]['account'] = 'BPCL SMARTFLEET';
      srv.cards[i]['balance'] = 50045;
    }
    srv.cards[0]['cardNo'] = 'FC1234568913';
    return srv;
  }

  Future<void> hoNewFill(WidgetTester t) async {
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.text('New Entry').last);
    await net(t);
  }

  String hoBox(WidgetTester t, String key) => (t.widget(find.byKey(Key(key))) as TextField).controller!.text;

  testWidgets('(Mechanical update-379) HO: the separate cards Inactive – paid by the account itself or in Cash, no vehicle number to pick', (t) async {
    phone(t);
    final srv = hoServer();
    for (final c in srv.cards) {
      c['active'] = false;
    }
    srv.cards.insert(0, {'name': 'BPCL SMARTFLEET', 'last4': '', 'type': 'Fuel card', 'cars': <String>[], 'opening': 0, 'openDate': '2026-10-01', 'active': true, 'paid': 0, 'spent': 0, 'balance': 50045, 'fills': 0, 'payments': 0, 'lastFill': '', 'used': true, 'account': 'BPCL SMARTFLEET', 'cardNo': '', 'issuer': 'Bharat Petroleum', 'acct': true});
    hoCamera();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect((t.widget(find.byKey(const Key('home-cards-total'))) as dynamic).data, '₹ 50,045', reason: 'the one account, once');
    await hoNewFill(t);
    await t.tap(find.byKey(const Key('d-machine')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await t.enterText(find.byKey(const Key('ho-km')), '45900');
    await settle(t, 300);
    await tapK(t, 'ho-next');
    await net(t);
    expect(find.byKey(const Key('ho-card-HDFC FUEL')), findsNothing);
    expect(find.byKey(const Key('ho-card-SBI CREDIT')), findsNothing);
    expect(find.byKey(const Key('ho-card-q')), findsNothing, reason: 'two ways only – no list');
    expect(find.descendant(of: find.byKey(const Key('ho-pay-card')), matching: find.text('BPCL SMARTFLEET')), findsOneWidget);
    await tapK(t, 'ho-next');
    await settle(t, 300);
    expect(find.textContaining('Pick how it was paid'), findsOneWidget, reason: 'nothing picked by itself');
    await tapK(t, 'ho-pay-card');
    await net(t);
    for (final k in ['pump', 'bill', 'slip']) {
      await tapK(t, 'ho-photo-$k');
      await net(t);
    }
    await tapK(t, 'ho-next');
    await net(t);
    await tapK(t, 'ho-save');
    await net(t);
    expect([srv.saved.last['source'], srv.saved.last['amount']], ['BPCL SMARTFLEET', 4000]);
    expect(s.accounts.first.balance, 46045);
  });

  testWidgets('(3.129.0 – Mechanical update-259) HO: a new fill in four steps – the vehicle and its dashboard (Lion reads the KM), Card or Cash (the cards he used last on top, then all with their vehicles; the account\'s ONE balance), the pump dispenser, bill and payment slip needed and read by Lion together (its checks shown), Other photos; Back keeps everything; the save as before with its photos; Home: the account\'s balance, never its cards added up', (t) async {
    phone(t);
    final srv = hoServer();
    hoCamera();
    final s = await ready(t, srv);
    expect([for (final a in s.accounts) a.name], ['BPCL SMARTFLEET']);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    // Home: the account's balance once – not its two cards added up
    expect(find.byKey(const Key('home-acct-title')), findsOneWidget);
    expect((t.widget(find.byKey(const Key('home-cards-total'))) as dynamic).data, '₹ 50,045');
    expect(find.byKey(const Key('home-acct-BPCL SMARTFLEET')), findsOneWidget);
    expect(find.byKey(const Key('home-card-HDFC FUEL')), findsNothing, reason: 'a card of the account is not counted again');
    await hoNewFill(t);
    // 1 – the vehicle and its dashboard
    expect(find.byKey(const Key('ho-steps')), findsOneWidget);
    expect(find.byKey(const Key('scan-plate')), findsNothing, reason: 'no number plate photo at HO');
    expect(find.widgetWithText(ChoiceChip, '50'), findsNothing, reason: 'no quick litres');
    await tapK(t, 'ho-next');
    await settle(t, 300);
    expect(find.textContaining('Pick the vehicle.'), findsOneWidget);
    await t.tap(find.byKey(const Key('d-machine')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await tapK(t, 'ho-photo-dash');
    await net(t);
    expect(hoBox(t, 'ho-km'), '45900', reason: 'Lion read the KM');
    expect(find.byKey(const Key('ho-dash-note')), findsOneWidget);
    await tapK(t, 'ho-next');
    await net(t);
    // 2 – paid by: the account's balance; the vehicle's own card first; searched by the number; nothing picked yet
    expect((t.widget(find.byKey(const Key('ho-acct-bal'))) as dynamic).data, '₹ 50,045');
    expect(find.text('FC1234568913'), findsOneWidget, reason: 'a fuel card by its whole number');
    expect(find.byKey(const Key('ho-rcard-HDFC FUEL')), findsNothing, reason: 'nothing used by him yet');
    expect(t.getRect(find.byKey(const Key('ho-card-SBI CREDIT'))).top < t.getRect(find.byKey(const Key('ho-card-HDFC FUEL'))).top, true, reason: 'the vehicle\'s own card first');
    expect(find.descendant(of: find.byKey(const Key('ho-card-SBI CREDIT')), matching: find.text('this vehicle')), findsOneWidget);
    await t.enterText(find.byKey(const Key('ho-card-q')), '8913');
    await settle(t, 300);
    expect(find.byKey(const Key('ho-card-SBI CREDIT')), findsNothing, reason: 'searched by the card number');
    await t.enterText(find.byKey(const Key('ho-card-q')), '');
    await settle(t, 300);
    await tapK(t, 'ho-next');
    await settle(t, 300);
    expect(find.textContaining('Pick how it was paid'), findsOneWidget);
    await tapK(t, 'ho-card-HDFC FUEL');
    await net(t);
    // 3 – the photos: the three needed; Lion reads them together; its check shown; the balance after
    expect(find.byKey(const Key('ho-paid')), findsOneWidget);
    await tapK(t, 'ho-next');
    await settle(t, 300);
    expect(find.textContaining('Take the photo of the pump dispenser'), findsOneWidget);
    await tapK(t, 'ho-photo-pump');
    await net(t);
    expect([for (final x in srv.fillAsked.last['photos'] as List) (x as Map)['kind']], ['pump']);
    expect([hoBox(t, 'd-qty'), hoBox(t, 'd-rate'), hoBox(t, 'd-amount')], ['35.88', '111.48', '4000']);
    srv.fillAns = {'litres': 35.88, 'rate': 111.48, 'amount': 4000, 'check': 'the payment slip is of card ··1234, not of the card picked (HDFC FUEL ··4321)'};
    await tapK(t, 'ho-photo-bill');
    await net(t);
    await tapK(t, 'ho-next');
    await settle(t, 300);
    expect(find.textContaining('Take the photo of the payment slip'), findsOneWidget);
    await tapK(t, 'ho-photo-slip');
    await net(t);
    final ask = srv.fillAsked.last;
    expect([ask['no'], ask['card'], ask['date'], [for (final x in ask['photos'] as List) (x as Map)['kind']]], ['MH-12-HO-1163', 'HDFC FUEL', '2026-10-14', ['pump', 'bill', 'slip']]);
    expect(((ask['photos'] as List).first as Map)['data'], startsWith('data:image/jpeg;base64,'));
    expect(find.textContaining('the payment slip is of card ··1234'), findsOneWidget);
    expect(find.textContaining('Account balance ₹ 50,045 → after this fill ₹ 46,045'), findsOneWidget);
    await t.enterText(find.byKey(const Key('d-amount')), '3999.50');
    await settle(t, 300);
    await tapK(t, 'ho-photo-oth');
    await net(t);
    await tapK(t, 'ho-photo-oth');
    await net(t);
    expect(find.byKey(const Key('ho-oth-x-1')), findsOneWidget, reason: 'Other photos: as many as needed');
    await tapK(t, 'ho-oth-x-1');
    await settle(t, 300);
    expect(find.byKey(const Key('ho-oth-x-1')), findsNothing, reason: 'one taken out again');
    // Back keeps everything: the card picked, the KM; forward again – the photos and the typed ₹ are there
    await tapK(t, 'ho-back');
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('ho-card-HDFC FUEL')), matching: find.byIcon(Icons.check_circle_outlined)), findsOneWidget);
    await tapK(t, 'ho-back');
    await net(t);
    expect(hoBox(t, 'ho-km'), '45900');
    await tapK(t, 'ho-next');
    await net(t);
    await tapK(t, 'ho-next');
    await net(t);
    expect(hoBox(t, 'd-amount'), '3999.50', reason: 'a typed number stays his');
    expect(find.byKey(const Key('ho-oth-x-0')), findsOneWidget);
    await tapK(t, 'ho-next');
    await net(t);
    // 4 – everything once more; a line pressed opens its step
    for (final w in ['MH-12-HO-1163', '45900 km', 'Card FC1234568913', '35.88 L × ₹ 111.48', '₹ 3,999', '(5)']) {
      expect(find.descendant(of: find.byKey(const Key('ho-sum')), matching: find.textContaining(w)), findsWidgets, reason: w);
    }
    await tapK(t, 'ho-sum-paid');
    await net(t);
    expect(find.byKey(const Key('ho-acct')), findsOneWidget);
    await tapK(t, 'ho-card-HDFC FUEL');
    await net(t);
    await tapK(t, 'ho-next');
    await net(t);
    await tapK(t, 'ho-save');
    await net(t);
    final d = srv.saved.last;
    expect([d['no'], d['source'], d['qty'], d['rate'], d['amount'], d['kmReading']], ['MH-12-HO-1163', 'HDFC FUEL', 35.88, 111.48, 3999.5, 45900]);
    expect([for (final x in d['photos'] as List) (x as Map)['k']], ['dash', 'pump', 'bill', 'slip', 'oth']);
    expect(s.accounts.first.balance, 46045.5, reason: 'the account\'s one balance came down');
    expect(find.textContaining('Photos: 5'), findsOneWidget);
    await t.tap(find.text('One more'));
    await net(t);
    // the next fill: the first step again; the card he used is on top
    expect(find.byKey(const Key('ho-photo-dash')), findsNothing, reason: 'no vehicle yet');
    await t.tap(find.byKey(const Key('d-machine')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await t.enterText(find.byKey(const Key('ho-km')), '46010');
    await settle(t, 300);
    await tapK(t, 'ho-next');
    await net(t);
    expect(find.byKey(const Key('ho-rcard-HDFC FUEL')), findsOneWidget, reason: 'the card he used last – on top');
    // Cash: the same photos needed, nothing off the account
    await tapK(t, 'ho-pay-cash');
    await net(t);
    expect(find.textContaining('Cash – the account balance does not change.'), findsOneWidget);
    await tapK(t, 'ho-next');
    await settle(t, 300);
    expect(find.textContaining('Take the photo of the pump dispenser'), findsOneWidget, reason: 'Cash too: the photos are needed');
  });

  testWidgets('(3.130.0, asked 16-11-2026: "asa error nahi ala pahije ocr enable rahude") HO: Lion sees no total reading on the dashboard photo – the box stays empty and the note says what to do (ODO, not TRIP); the phone reads it too where it can (an Android / iPhone; not on this test computer)', (t) async {
    phone(t);
    final srv = hoServer()..dashAns = {'km': null, 'hr': null, 'check': ''};
    hoCamera();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await hoNewFill(t);
    await t.tap(find.byKey(const Key('d-machine')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await tapK(t, 'ho-photo-dash');
    await net(t);
    expect(hoBox(t, 'ho-km'), '', reason: 'nothing made up');
    expect(find.textContaining('The total reading (ODO) is not seen on this photo – type it, or take the photo again with ODO on the dashboard (not TRIP).'), findsOneWidget);
    expect(find.textContaining('could not be read clearly'), findsNothing, reason: 'the note of before is gone');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.129.0 – Mechanical update-259) HO\'s fill in four steps and Home\'s account balance – pictures', (t) async {
    phone(t);
    final srv = hoServer();
    hoCamera();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9n_ho_home_account.png'));
    await hoNewFill(t);
    await t.tap(find.byKey(const Key('d-machine')));
    await settle(t, 800);
    await t.tap(find.text('MH-12-HO-1163').last);
    await net(t);
    await tapK(t, 'ho-photo-dash');
    await net(t);
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, 300));
    await settle(t, 400);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9o_ho_fill_1_vehicle.png'));
    await tapK(t, 'ho-next');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9p_ho_fill_2_paid_by.png'));
    await tapK(t, 'ho-card-HDFC FUEL');
    await net(t);
    for (final k in ['pump', 'bill', 'slip', 'oth']) {
      await tapK(t, 'ho-photo-$k');
      await net(t);
    }
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, 1200));
    await settle(t, 400);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9q_ho_fill_3_photos.png'));
    await tapK(t, 'ho-next');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9r_ho_fill_4_save.png'));
  }, tags: ['golden']);
  // (3.132.0, Mechanical update-263) THE SMART LOG BOOK – the driver's own screens and Home's "My vehicle" card
  Future<FakeServer> slbStart(WidgetTester t, {bool dieselToo = true}) async {
    VlGps.off = true;
    addTearDown(() async {
      await VlGps.i.stop(send: false);
      VlGps.off = false;
      slbSiteOn = false;
    });
    hoCamera();
    final srv = FakeServer()..slbOn = true;
    srv.perms['Log Book'] = 'Edit';
    if (!dieselToo) {
      srv.perms['Diesel Issue'] = 'None';
      srv.perms['Diesel Inward'] = 'None';
      srv.perms['Diesel Transfer'] = 'None';
    }
    return srv;
  }

  Future<void> slbOpen(WidgetTester t) async {
    final sw = find.byKey(const Key('home-swipe'));
    if (sw.evaluate().isNotEmpty) {
      await t.drag(sw, const Offset(-500, 0));
      await settle(t, 900);
    }
    await tapK(t, 'home-myveh-go');
    await net(t);
  }

  Future<void> slbTake(WidgetTester t, num km) async {
    await tapK(t, 'slb-pick');
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await settle(t, 800);
    expect(find.byKey(const Key('take-card')), findsOneWidget);
    await tapK(t, 'take-go');
    await net(t);
    expect(find.byKey(const Key('slb-steps')), findsOneWidget, reason: 'taken: now its opening');
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '$km');
    await settle(t, 300);
    await tapK(t, 'slb-confirm');
    await net(t);
  }


  testWidgets('Smart Log Book: a vehicle taken by mistake is left – asked first, then the right one is taken (3.184.0)', (t) async {
    final srv = await slbStart(t);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await slbOpen(t);
    await tapK(t, 'slb-pick');
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await settle(t, 800);
    await tapK(t, 'take-go');
    await net(t);
    expect(find.byKey(const Key('slb-steps')), findsOneWidget, reason: 'taken: its opening is asked');
    expect(find.byKey(const Key('slb-leave')), findsOneWidget, reason: 'while nothing is written he can leave it');
    await tapK(t, 'slb-leave');
    await settle(t, 600);
    expect(find.textContaining('Leave MH-25-AJ-2169?'), findsOneWidget, reason: 'asked before anything changes');
    await t.tap(find.text('Cancel').last);
    await net(t);
    expect(srv.vlCalls.where((c) => c['fn'] == 'vlLeave'), isEmpty, reason: 'Cancel: nothing is sent');
    expect(find.byKey(const Key('slb-steps')), findsOneWidget);
    await tapK(t, 'slb-leave');
    await settle(t, 600);
    await t.tap(find.textContaining('Yes, leave it').last);
    await net(t);
    expect((srv.vlCalls.lastWhere((c) => c['fn'] == 'vlLeave')['x'] as Map)['session'], 'VS-1');
    expect(find.byKey(const Key('slb-steps')), findsNothing);
    expect(find.byKey(const Key('slb-pick')), findsOneWidget, reason: 'free again: he takes the right vehicle');
    await slbTake(t, 15240);
    expect(find.byKey(const Key('slb-duty')), findsOneWidget);
    expect(find.byKey(const Key('slb-leave')), findsNothing, reason: 'the opening is written: close or hand over only');
  });
  testWidgets('(3.132.0 – Mechanical update-263) the Smart Log Book: Home swipes from the Diesel card to "My vehicle"; a vehicle picked and taken, its ONE opening (photo + reading), on duty with the GPS, the closing (photo, the work said aloud → written by Lion) = the usual Log Book entry, then the closing; a handover (the reading, a free driver); a vehicle handed to him accepted', (t) async {
    phone(t);
    // a screen's error (a row too wide …) is written down with the widget that made it – its place in the code – for the reason below
    final errs = <String>[];
    final was = FlutterError.onError;
    FlutterError.onError = (d) {
      errs.add(d.toString().split('\n').where((l) => l.contains('overflowed') || l.contains('relevant error-causing') || l.contains('.dart:')).take(6).join('\n'));
      was?.call(d);
    };
    addTearDown(() => FlutterError.onError = was);
    final srv = await slbStart(t);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('home-swipe')), findsOneWidget, reason: 'Diesel and Log Book: the two cards, the same size');
    expect([t.getSize(find.byKey(const Key('home-swipe'))).height, find.byKey(const Key('home-dot-0')).evaluate().length], [228, 1]);
    await slbOpen(t);
    expect(find.byKey(const Key('slb-hello')), findsOneWidget);
    expect(find.textContaining('closing missing · OLD-9'), findsOneWidget, reason: 'what the supervisor asks about');
    await slbTake(t, 15240);
    final take = srv.vlCalls.firstWhere((c) => c['fn'] == 'vlTake')['x'] as Map, open = srv.vlCalls.firstWhere((c) => c['fn'] == 'vlOpen')['x'] as Map;
    expect([take['no'], take['how']], ['MH-25-AJ-2169', 'pick']);
    expect([open['session'], open['km'], open['hr'], (open['photo'] as Map)['sha'].toString().length], ['VS-1', 15240, null, 64], reason: 'the reading and its photo kept in the store');
    expect(find.byKey(const Key('slb-duty')), findsOneWidget);
    expect(find.textContaining('GPS on – live'), findsOneWidget);
    // ---- close the shift: the photo, the reading, the work said → Lion writes it → the Log Book entry, then the closing
    await tapK(t, 'slb-close');
    await net(t);
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15360');
    await settle(t, 300);
    expect(find.textContaining('120 km ✓'), findsOneWidget, reason: 'the work of the shift: from the day\'s opening');
    await t.enterText(find.byKey(const Key('close-heard')), 'aaj chakan patch la murum vahatuk keli saha trip');
    await tapK(t, 'close-ai');
    await net(t);
    expect(find.text('Murum transport'), findsOneWidget);
    await tapK(t, 'close-save');
    await net(t);
    final row = srv.logSaved.last;
    expect([row['date'], row['shift'], row['no'], row['mode'], row['openingKm'], row['closingKm'], row['work'], row['chFrom'], row['chTo'], row['driver']],
        ['2026-10-14', 'Day', 'MH-25-AJ-2169', 'KM', 15240, 15360, 'Murum transport', '12+400', '13+100', 'Sujit Mule'], reason: 'the usual Log Book entry (saveLogRows)');
    expect((row['attachments'] as List).length, 1, reason: 'the closing photo goes with the entry');
    final close = srv.vlCalls.lastWhere((c) => c['fn'] == 'vlClose')['x'] as Map;
    expect([close['session'], close['km'], close['logRow'], '${close['opId']}'.startsWith('VC-'), close['trips'], close['chainage']], ['VS-1', 15360, 'MH-25-AJ-2169|2026-10-14|Day', true, 6, '12+400 to 13+100']);
    expect(srv.vlCalls.map((c) => c['fn']).where((f) => f != 'vlMe' && f != 'vlGps').toList(), ['vlTake', 'vlOpen', 'vlAiText', 'vlClose'], reason: 'the Log Book entry first, then the closing');
    expect(find.byKey(const Key('slb-hello')), findsOneWidget, reason: 'the vehicle is not with him any more');
    // ---- a handover: the reading now and a FREE driver (a busy one cannot be picked)
    await slbTake(t, 15360);
    await tapK(t, 'slb-hand');
    await net(t);
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15400');
    await tapK(t, 'hand-to-anil@rcl.test');
    await settle(t, 300);
    await tapK(t, 'hand-to-mahesh@rcl.test');
    await settle(t, 300);
    await tapK(t, 'hand-go');
    await net(t);
    final hand = srv.vlCalls.lastWhere((c) => c['fn'] == 'vlHandover')['x'] as Map;
    expect([hand['to'], hand['km'], '${hand['opId']}'.startsWith('VH-')], ['mahesh@rcl.test', 15400, true]);
    // ---- a vehicle handed TO him: accepted on Home's card → it is his, on duty
    srv.vlSess = null;
    srv.vlIn.add({'id': 'VE-9', 'no': 'MH-25-AJ-2169', 'from': 'Mahesh Jadhav', 'km': 15400, 'hr': null, 'at': '2026-10-14T13:30'});
    Navigator.of(t.element(find.byKey(const Key('slb-list')))).pop();
    await net(t);
    await slbOpen(t);
    await tapK(t, 'slb-accept-VE-9');
    await net(t);
    expect((srv.vlCalls.lastWhere((c) => c['fn'] == 'vlHandAnswer')['x'] as Map)['yes'], true);
    expect(find.byKey(const Key('slb-duty')), findsOneWidget);
    FlutterError.onError = was;
    final ex = t.takeException();
    expect(ex, isNull, reason: errs.join('\n---\n'));
  });

  testWidgets('(3.132.0) a driver with the Log Book only: Home shows "My vehicle" in the place of the stock, his four figures and his to-do; a site without the step (or a person without Log Book Edit): Home as before', (t) async {
    phone(t);
    final srv = await slbStart(t, dieselToo: false);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect([find.byKey(const Key('home-swipe')).evaluate().length, find.byKey(const Key('home-myveh')).evaluate().length], [0, 1]);
    expect(find.textContaining('No vehicle yet'), findsOneWidget);
    expect(find.textContaining('This month'), findsOneWidget);
    // the vehicle with him, no opening yet: the to-do says so
    srv.vlSess = {'id': 'VS-1', 'no': 'MH-25-AJ-2169', 'type': 'Tipper', 'unit': 'KM', 'since': '2026-10-14T08:01', 'how': 'qr', 'shiftDate': '2026-10-14', 'shift': 'Day', 'gps': {'lat': null, 'lng': null, 'speed': null, 'at': '', 'status': 'off', 'km': 0}};
    // (as on the phone: his screen opened from "My vehicle" and closed – Home reads again)
    await tapK(t, 'home-myveh-go');
    await net(t);
    Navigator.of(t.element(find.byKey(const Key('slb-list')))).pop();
    await net(t);
    expect(find.textContaining('MH-25-AJ-2169'), findsWidgets, reason: 'the vehicle with him is on Home');
    await t.scrollUntilVisible(find.byKey(const Key('home-today')), 250, scrollable: find.descendant(of: find.byType(RefreshIndicator).first, matching: find.byType(Scrollable)).first);
    final todo = [for (final e in find.descendant(of: find.byKey(const Key('home-today')), matching: find.byType(RichText)).evaluate()) (e.widget as RichText).text.toPlainText()].join(' | ');
    expect(find.byKey(const Key('today-slb-open')), findsOneWidget, reason: 'the to-do says: $todo');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.132.0 – Mechanical update-263, his answer "दोन्ही एकत्र") the voice of the closing: recorded while the phone listens and sent with the closing (vlVoice → audio); a phone that gives the microphone only to the recording: the voice kept, noted – from then on it only listens', (t) async {
    phone(t);
    final srv = await slbStart(t);
    final s = await ready(t, srv);
    final oL = voice.listenOnce;
    var said = 'aaj chakan patch la murum vahatuk keli saha trip';
    voice.listenOnce = (lang, h) async {
      h(said);
      return said;
    };
    VlVoice.fake = () => Uint8List.fromList([0, 0, 0, 24, ...'ftypM4A '.codeUnits, ...List.filled(3000, 7)]);
    addTearDown(() {
      voice.listenOnce = oL;
      VlVoice.fake = null;
    });
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await slbOpen(t);
    await slbTake(t, 15240);
    await tapK(t, 'slb-close');
    await net(t);
    await tapK(t, 'close-mic');
    await settle(t, 400);
    // (3.177.0, 30-11-2026: "bolne zal ki tick dabayla lagel … pause zala mhanun auto text feed hoil te nkoy") the mic listens until ✓:
    // what was heard is shown, nothing is written into the form yet
    expect(find.byKey(const Key('close-mic-on')), findsOneWidget);
    expect(find.byKey(const Key('close-mic-words')), findsOneWidget);
    expect(find.text('Murum transport'), findsNothing, reason: 'nothing goes into the form before ✓');
    expect(srv.vlCalls.where((c) => c['fn'] == 'vlAiText'), isEmpty);
    await tapK(t, 'close-mic-done');
    await net(t);
    expect(find.byKey(const Key('close-mic-on')), findsNothing);
    expect(find.text('Murum transport'), findsOneWidget, reason: 'heard, then written by Lion');
    await t.scrollUntilVisible(find.byKey(const Key('slb-shoot')), -300, scrollable: find.descendant(of: find.byKey(const Key('close-list')), matching: find.byType(Scrollable)).first);      // (the list was moved down to ✓)
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15360');
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('close-save')), 300, scrollable: find.descendant(of: find.byKey(const Key('close-list')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'close-save');
    await net(t);
    final close = srv.vlCalls.lastWhere((c) => c['fn'] == 'vlClose')['x'] as Map;
    expect('${(close['audio'] as Map)['p']}', startsWith('vl-voice/'), reason: 'the voice goes with the closing');
    expect([srv.vlCalls.where((c) => c['fn'] == 'vlVoice').length, close['heard']], [1, said]);
    expect(await s.api.keep.read(VlVoice.kNotBoth), isNull);
    // the listening heard nothing while the recording has the voice: this phone gives the microphone only to the recording
    said = '';
    await slbTake(t, 15360);
    await tapK(t, 'slb-close');
    await net(t);
    await tapK(t, 'close-mic');
    await net(t);
    expect(await s.api.keep.read(VlVoice.kNotBoth), '1', reason: 'from now on it only listens');
    expect(find.textContaining('Nothing was heard'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.178.0 – Mechanical update-296, his picture of the mic he wants: "first ek bip hot bolat astana auto prt bip aawaj krte band hote … he as nkoy perfect"; his answer "1") the server\'s speech service is on: the closing\'s mic RECORDS – the bar ✕ · waves · ✓, the phone\'s own listening never starts; ✕ lets it go; ✓ → the recording\'s words, written by Lion; the description has ONE mic; another box\'s 🎙 above the keyboard records the same way, a refusal is said; the recording is the closing\'s voice', (t) async {
    phone(t);
    final srv = await slbStart(t);
    srv.speechOn = true;
    final s = await ready(t, srv);
    final oL = voice.listenOnce;
    var listened = 0;
    voice.listenOnce = (lang, h) async {
      listened++;
      return '';
    };
    Dictate.force = null;      // (the server is asked)
    Dictate.i.forget();
    Dictate.fake = () => [Uint8List.fromList([0, 0, 0, 24, ...'ftypM4A '.codeUnits, ...List.filled(3000, 7)])];
    addTearDown(() {
      voice.listenOnce = oL;
      Dictate.fake = null;
      Dictate.force = false;
      Dictate.i.forget();
      t.view.resetViewInsets();
    });
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await slbOpen(t);
    await slbTake(t, 15240);
    await tapK(t, 'slb-close');
    await net(t);
    List<Map<String, dynamic>> recs() => srv.speechCalls.where((c) => c['data'] != null).toList();
    // ✕ – nothing is sent, nothing written
    await tapK(t, 'close-mic');
    await net(t);
    expect(srv.speechCalls.where((c) => c['ask'] == 1).length, 1, reason: 'the server was asked whether it is switched on');
    expect(find.byKey(const Key('close-mic-bar')), findsOneWidget);
    expect(find.byKey(const Key('close-mic-waves')), findsOneWidget);
    expect(find.byKey(const Key('close-mic-on')), findsNothing, reason: 'not the panel of the phone\'s own listening');
    await tapK(t, 'close-mic-cancel');
    await net(t);
    expect(find.byKey(const Key('close-mic-bar')), findsNothing);
    expect([recs().length, srv.vlCalls.where((c) => c['fn'] == 'vlAiText').length], [0, 0]);
    // ✓ – the words of the recording, then Lion writes them
    await tapK(t, 'close-mic');
    await net(t);
    expect(find.text('Murum transport'), findsNothing, reason: 'nothing goes into the form before ✓');
    await tapK(t, 'close-mic-done');
    await net(t);
    expect(listened, 0, reason: 'the phone\'s own listening (its beep) never started');
    expect([recs().length, '${recs()[0]['data']}'.startsWith('data:audio/mp4;base64,'), const ['mr', 'hi', 'en'].contains(recs()[0]['lang'])], [1, true, true]);
    expect(find.byKey(const Key('close-mic-bar')), findsNothing);
    expect((srv.vlCalls.lastWhere((c) => c['fn'] == 'vlAiText')['x'] as Map)['heard'], 'आज चाकण patch ला मुरूम वाहतूक केली सहा trip.');
    expect(find.text('Murum transport'), findsOneWidget, reason: 'the words of the recording, written by Lion');
    // the keyboard is up: the description has no second mic; the Work box has the app's 🎙 – it records the same way
    t.view.viewInsets = const FakeViewPadding(bottom: 900);
    await t.pump();
    await tapK(t, 'close-text');
    await settle(t, 400);
    expect(find.byKey(const Key('voice-mic')), findsNothing, reason: 'one mic for the description: the one of the page');
    await tapK(t, 'close-work');
    await settle(t, 400);
    expect(find.byKey(const Key('voice-mic')), findsOneWidget);
    srv.speechSays = 'six trips.';
    await t.tap(find.byKey(const Key('voice-mic')));
    await net(t);
    expect(find.byKey(const Key('voice-bar')), findsOneWidget);
    expect(find.byKey(const Key('voice-mic')), findsNothing, reason: 'the bar is in its place');
    await t.tap(find.byKey(const Key('voice-done')));
    await net(t);
    expect(find.byKey(const Key('voice-bar')), findsNothing);
    final work = t.widget<TextField>(find.byKey(const Key('close-work'))).controller!.text;
    expect([work.contains('six trips'), work.contains('six trips.')], [true, false], reason: 'as typed; a one-line box without the full stop – it is: $work');
    // the service refuses: said, the box as it was
    srv.speechErr = 'Speak to type: the speech service is busy just now – speak again in a moment, or type it.';
    await t.tap(find.byKey(const Key('voice-mic')));
    await net(t);
    await t.tap(find.byKey(const Key('voice-done')));
    await net(t);
    expect(find.textContaining('busy just now'), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('close-work'))).controller!.text, work);
    expect(listened, 0);
    srv.speechErr = '';
    t.view.resetViewInsets();
    await t.pump();
    // the closing is saved: the recording is its voice
    await tapK(t, 'close-mic');      // (focus off the box; the list is where the mic is)
    await net(t);
    await tapK(t, 'close-mic-cancel');
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('slb-shoot')), -300, scrollable: find.descendant(of: find.byKey(const Key('close-list')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15360');
    await settle(t, 300);
    await t.scrollUntilVisible(find.byKey(const Key('close-save')), 300, scrollable: find.descendant(of: find.byKey(const Key('close-list')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'close-save');
    await net(t);
    final close = srv.vlCalls.lastWhere((c) => c['fn'] == 'vlClose')['x'] as Map;
    expect('${(close['audio'] as Map)['p']}', startsWith('vl-voice/'), reason: 'the recording goes with the closing');
    expect(srv.vlCalls.where((c) => c['fn'] == 'vlVoice').length, 1);
    expect(t.takeException(), isNull);
  });

  // the pictures of the build (screens/<branch>): the mic's bar on the closing, and above the keyboard of a box
  testWidgets('pictures: the bar of the mic – the closing; a box with the keyboard up', (t) async {
    await t.runAsync(loadFonts);
    phone(t);
    final srv = await slbStart(t);
    srv.speechOn = true;
    final s = await ready(t, srv);
    Dictate.force = true;
    Dictate.fake = () => [Uint8List.fromList([0, 0, 0, 24, ...'ftypM4A '.codeUnits, ...List.filled(3000, 7)])];
    addTearDown(() {
      Dictate.fake = null;
      Dictate.force = false;
      t.view.resetViewInsets();
    });
    final waves = [for (var i = 0; i < 48; i++) i < 9 ? .04 : (.25 + .7 * ((i * 37) % 11) / 11) * (i % 7 == 0 ? .3 : 1)];
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await slbOpen(t);
    await slbTake(t, 15240);
    await tapK(t, 'slb-close');
    await net(t);
    await tapK(t, 'close-mic');
    await net(t);
    Dictate.i.level.value = waves;
    Dictate.i.time.value = const Duration(seconds: 14);
    await pics(t);
    await settle(t, 400);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/mic_1_closing_bar.png'));
    await tapK(t, 'close-mic-done');
    await net(t);
    t.view.viewInsets = const FakeViewPadding(bottom: 900);
    await t.pump();
    await tapK(t, 'close-work');
    await settle(t, 400);
    await t.tap(find.byKey(const Key('voice-mic')));
    await net(t);
    Dictate.i.level.value = waves;
    Dictate.i.time.value = const Duration(seconds: 6);
    await settle(t, 300);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/mic_2_box_bar.png'));
    await t.tap(find.byKey(const Key('voice-cancel')));
    await net(t);
  }, tags: ['golden']);

  testWidgets('(3.142.0, asked 18-11-2026: "app madhe 2 log book entry type astil") a person given Log Book (Edit) at a site where the Smart Log Book is on: Home has BOTH – "Logbook" opens the Log Book as before, "Smart Log Book" the new one (its "Old Log Book entry" too); Entries lists both', (t) async {
    phone(t);
    final srv = await slbStart(t);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(slbSiteOn, true);
    // the old one: its own tile, the Log Book as before – many machinery, the list, pending
    // (04-12-2026) the client's full logo has its own line on Home: the tile is brought onto the screen first
    await seen(t, find.text('Logbook').last);
    await t.tap(find.text('Logbook').last);
    await net(t);
    expect(find.byType(LogBookScreen), findsOneWidget, reason: 'the Log Book as before');
    expect(find.byKey(const Key('slb-hello')), findsNothing);
    Navigator.of(t.element(find.byType(LogBookScreen))).pop();
    await net(t);
    // the new one: its own tile (beside the old one)
    await seen(t, find.text('Smart Log Book').last);
    await t.tap(find.text('Smart Log Book').last);
    await net(t);
    expect(find.byKey(const Key('slb-hello')), findsOneWidget, reason: 'the Smart Log Book');
    // (3.176.0, 30-11-2026: "old log book entry te khali nko deus") the old Log Book is not offered inside the Smart Log Book
    expect(find.byKey(const Key('slb-old')), findsNothing);
    expect(find.byKey(const Key('slb-scan')), findsOneWidget, reason: 'ONE scan – the QR or the number plate');
    expect(find.byKey(const Key('slb-qr')), findsNothing);
    expect(find.byKey(const Key('slb-plate')), findsNothing);
    expect(find.byKey(const Key('slb-pick')), findsOneWidget);
    Navigator.of(t.element(find.byKey(const Key('slb-list')))).pop();
    await net(t);
    // Entries: both, each opens its own
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    expect([find.byKey(const Key('entries-Log Book')).evaluate().length, find.byKey(const Key('entries-Smart Log Book')).evaluate().length], [1, 1]);
    await t.ensureVisible(find.byKey(const Key('entries-Smart Log Book')));
    await settle(t, 400);
    await tapK(t, 'entries-Smart Log Book');
    await net(t);
    expect(find.byKey(const Key('slb-hello')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.142.0) a driver of the Driver Master (Log Book – Edit only, his line marked "driver") at a site where the Smart Log Book is on: the Smart Log Book only – no "Logbook" tile, no "Old Log Book entry", Entries the Smart Log Book only; the start page "Log Book" opens his Smart Log Book', (t) async {
    phone(t);
    final srv = await slbStart(t, dieselToo: false);
    srv.mechDriver = true;
    final s = await ready(t, srv);
    expect(s.mechDriver, true);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(slbSiteOn, true);
    expect(find.text('Smart Log Book'), findsWidgets);
    expect(find.text('Logbook'), findsNothing, reason: 'the old Log Book entry is not his');
    await t.ensureVisible(find.text('Smart Log Book').last);
    await settle(t, 400);
    await t.tap(find.text('Smart Log Book').last);
    await net(t);
    expect(find.byKey(const Key('slb-hello')), findsOneWidget);
    await t.drag(find.byKey(const Key('slb-list')), const Offset(0, -2000));
    await settle(t, 600);
    expect(find.byKey(const Key('slb-old')), findsNothing);
    final ctx = t.element(find.byKey(const Key('slb-list')));
    Navigator.of(ctx).pop();
    await net(t);
    unawaited(openLogBook(t.element(find.byKey(const Key('tab-entries')))));
    await net(t);
    expect([find.byKey(const Key('slb-hello')).evaluate().length, find.byType(LogBookScreen).evaluate().length], [1, 0], reason: 'his Log Book is the Smart Log Book');
    Navigator.of(t.element(find.byKey(const Key('slb-list')))).pop();
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    expect([find.byKey(const Key('entries-Log Book')).evaluate().length, find.byKey(const Key('entries-Smart Log Book')).evaluate().length], [0, 1]);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.206.0, Mechanical update-328 – "shift wise vehicle auto disconnect hoil ani pending madhe disel") a vehicle that left him at his shift\'s end: "Log Book pending" with "Complete the Log Book" – the usual closing of THAT custody (its day and shift); a released one is asked about as before; on duty: until when it is his', (t) async {
    phone(t);
    final srv = await slbStart(t);
    srv.vlPend.add({'id': 'VX-9', 'kind': 'closing missing', 'no': 'MH-25-AJ-2169', 'date': '2026-10-13', 'shift': 'Day', 'note': 'Shift over: the HR shift "Day" of Sujit Mule ended at 2026-10-13 18:00', 'at': '2026-10-13T18:31',
      'complete': {'id': 'VS-8', 'no': 'MH-25-AJ-2169', 'name': '', 'type': 'Tipper', 'unit': 'KM', 'km': true, 'hr': false, 'driver': 'sujit@rcl.test', 'driverName': 'Sujit Mule', 'since': '2026-10-13T08:00', 'how': 'qr',
        'shiftDate': '2026-10-13', 'shift': 'Day', 'ended': '2026-10-13T18:31', 'endHow': 'shift end', 'until': '2026-10-13T18:30', 'hrShift': {'name': 'Day', 'from': '2026-10-13T08:00', 'to': '2026-10-13T18:00'},
        'gps': {'lat': null, 'lng': null, 'speed': null, 'at': '', 'status': 'off', 'km': 0}}});
    srv.vlUntil = '2026-10-14T18:30';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await slbOpen(t);
    expect(find.byKey(const Key('slb-pend-VX-9')), findsOneWidget, reason: 'his pending Log Book');
    expect(find.byKey(const Key('slb-ask-VX-9')), findsNothing, reason: 'not twice');
    await t.drag(find.byKey(const Key('slb-list')), const Offset(0, -1200));
    await settle(t, 500);
    expect(find.byKey(const Key('slb-ask-VX-1')), findsOneWidget, reason: 'a released one: asked about as before');
    await t.drag(find.byKey(const Key('slb-list')), const Offset(0, 1200));
    await settle(t, 500);
    await tapK(t, 'slb-complete-VX-9');
    await net(t);
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15360');
    await settle(t, 300);
    expect(find.textContaining('130 km ✓'), findsOneWidget, reason: 'the work of that shift: from its Log Book\'s opening');
    await t.enterText(find.byKey(const Key('close-heard')), 'aaj chakan patch la murum vahatuk keli');
    await tapK(t, 'close-ai');
    await net(t);
    await tapK(t, 'close-save');
    await net(t);
    final row = srv.logSaved.last, close = srv.vlCalls.lastWhere((c) => c['fn'] == 'vlClose')['x'] as Map;
    expect([row['no'], row['date'], row['shift'], row['closingKm']], ['MH-25-AJ-2169', '2026-10-13', 'Day', 15360]);
    expect([close['session'], close['date'], close['shift']], ['VS-8', '2026-10-13', 'Day'], reason: 'the closing of THAT custody');
    expect(find.byKey(const Key('slb-pend-VX-9')), findsNothing, reason: 'done – nothing waits');
    await slbTake(t, 15360);
    expect(find.byKey(const Key('slb-until')), findsOneWidget, reason: 'on duty: until when it is his');
    expect(find.textContaining('06:30 PM'), findsWidgets, reason: 'the time the server said (18:30)');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.143.0, Mechanical update-268 – asked 18-11-2026 "jyala jasa access asel tasa") the Smart Log Book\'s own access: "Smart Log Book – Edit" with "Log Book – No access" (a person given it in the Portal): the Smart Log Book only, he takes a vehicle; no Logbook tile', (t) async {
    phone(t);
    final srv = await slbStart(t, dieselToo: false);
    srv.perms['Log Book'] = 'None';
    srv.perms['Smart Log Book'] = 'Edit';
    final s = await ready(t, srv);
    expect([s.canSmartLb, s.canSee('Log Book')], [true, false]);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(slbSiteOn, true);
    expect(find.text('Logbook'), findsNothing, reason: 'the Log Book entry is not given to him');
    await t.ensureVisible(find.text('Smart Log Book').last);
    await settle(t, 400);
    await t.tap(find.text('Smart Log Book').last);
    await net(t);
    expect(find.byKey(const Key('slb-hello')), findsOneWidget);
    await t.drag(find.byKey(const Key('slb-list')), const Offset(0, -2000));
    await settle(t, 600);
    expect(find.byKey(const Key('slb-old')), findsNothing);
    await t.drag(find.byKey(const Key('slb-list')), const Offset(0, 2000));
    await settle(t, 600);
    await slbTake(t, 15240);
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.143.0, Mechanical update-268) "Smart Log Book – No access" with "Log Book – Edit": the Log Book entry only – no Smart Log Book tile, Entries the Log Book only; the Smart Log Book is not asked', (t) async {
    phone(t);
    final srv = await slbStart(t);
    srv.perms['Smart Log Book'] = 'None';
    final s = await ready(t, srv);
    expect([s.canSmartLb, s.canEdit('Log Book')], [false, true]);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(slbSiteOn, false, reason: 'vlMe is not asked for him');
    expect(find.text('Smart Log Book'), findsNothing);
    await t.tap(find.text('Logbook').last);
    await net(t);
    expect(find.byType(LogBookScreen), findsOneWidget);
    Navigator.of(t.element(find.byType(LogBookScreen))).pop();
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    expect([find.byKey(const Key('entries-Log Book')).evaluate().length, find.byKey(const Key('entries-Smart Log Book')).evaluate().length], [1, 0]);
  });

  testWidgets('(3.142.0) a driver of the Driver Master at a site where the Smart Log Book is not on: his Log Book as before', (t) async {
    phone(t);
    final srv = FakeServer()..mechDriver = true;
    srv.perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(slbSiteOn, false);
    expect(find.text('Smart Log Book'), findsNothing);
    await t.tap(find.text('Logbook').last);
    await net(t);
    expect(find.byType(LogBookScreen), findsOneWidget);
  });

  testWidgets('(3.132.1) a site where the Smart Log Book is not on (its step not run): the Log Book button opens the Log Book as before', (t) async {
    phone(t);
    final srv = FakeServer();
    srv.perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(slbSiteOn, false);
    expect(find.text('Smart Log Book'), findsNothing, reason: '(3.142.0) not on at this site: no tile');
    await t.tap(find.text('Logbook').last);
    await net(t);
    expect(find.byType(LogBookScreen), findsOneWidget);
    expect(find.byKey(const Key('slb-hello')), findsNothing);
  });

  // (3.132.0, Mechanical update-263) THE OFFICE PAGES of the Smart Log Book – the app's own screens of the web's three pages
  Future<Session> slbOffice(WidgetTester t, FakeServer srv) async {
    SlbMap.tiles = false;      // (no internet in a test: the map without its tiles)
    addTearDown(() => SlbMap.tiles = true);
    srv.perms
      ..['Driver Master'] = 'Edit'
      ..['Vehicle Allocation'] = 'Edit'
      ..['Live Tracking'] = 'View';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    return s;
  }

  testWidgets('(3.132.0 – Mechanical update-263, "every page of the web is in the app as its own screens") the office pages: each by its own access (Machinery → Driver Master; Entries → Vehicle Allocation, Live Tracking; a start page); nobody given them: not there', (t) async {
    phone(t);
    final srv = await slbStart(t);
    final s0 = await ready(t, srv);
    expect([for (final p in startPagesFor(s0)) p.$1].where((k) => const ['drivers', 'valloc', 'vtrack'].contains(k)), isEmpty, reason: 'not given: empty = No access');
    expect(mastersOf(s0).map((p) => p.en), isNot(contains('Driver Master')));
    srv.perms
      ..['Driver Master'] = 'View'
      ..['Vehicle Allocation'] = 'View'
      ..['Live Tracking'] = 'View';
    final s = await ready(t, srv);
    expect([for (final p in startPagesFor(s)) p.$1].where((k) => const ['drivers', 'valloc', 'vtrack'].contains(k)), ['drivers', 'valloc', 'vtrack']);
    expect(mastersOf(s).map((p) => p.en), contains('Driver Master'));
  });

  testWidgets('(3.132.0 – Mechanical update-263) Driver Master in the app: the drivers (search, Active / Inactive), a licence expired or ending in 30 days marked, the vehicle with him now; a new driver saved with saveDriver – the same name is asked once more (another person of that name: Save again)', (t) async {
    phone(t);
    final srv = await slbStart(t);
    final s = await slbOffice(t, srv);
    expect(s.today, '2026-10-14');
    openDriverMaster(t.element(find.byType(Scaffold).first));
    await net(t);
    expect(find.byKey(const Key('dm-row-DR-000001')), findsOneWidget);
    expect(find.text('2 of 3 drivers'), findsOneWidget, reason: 'the list opens on Active (as the web)');
    expect(find.text('16 days left'), findsOneWidget, reason: 'Mahesh: up to 30-10-2026');
    expect(find.text('expired'), findsOneWidget, reason: 'Anil: up to 30-09-2026');
    expect(find.textContaining('MH-12-PQ-1180'), findsOneWidget, reason: 'the vehicle with Anil now');
    await tapK(t, 'dm-st-all');
    await settle(t, 300);
    expect(find.text('3 drivers'), findsOneWidget);
    await t.enterText(find.byKey(const Key('dm-q')), 'ravi');
    await settle(t, 300);
    expect([find.byKey(const Key('dm-row-DR-000003')).evaluate().length, find.byKey(const Key('dm-row-DR-000001')).evaluate().length], [1, 0]);
    await t.enterText(find.byKey(const Key('dm-q')), '');
    await tapK(t, 'dm-st-Inactive');
    await settle(t, 300);
    expect(find.text('1 of 3 drivers'), findsOneWidget);
    await tapK(t, 'dm-st-all');
    await settle(t, 300);
    // a new driver of a name already there: asked; the second Save says it is another person
    await tapK(t, 'dm-add');
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('dmf-name')), 'Mahesh Jadhav');
    await t.enterText(find.byKey(const Key('dmf-mobile')), '9800000099');
    await tapK(t, 'dmf-save');
    await net(t);
    expect(find.textContaining('press Save again'), findsOneWidget);
    await tapK(t, 'dmf-save');
    await net(t);
    final saves = srv.vlCalls.where((c) => c['fn'] == 'saveDriver').toList();
    expect([saves.length, (saves.first['x'] as Map)['sameName'], (saves.last['x'] as Map)['sameName'], (saves.last['x'] as Map)['mobile']], [2, false, true, '9800000099']);
    expect(find.byKey(const Key('dm-row-DR-000004')), findsOneWidget, reason: 'the list read again');
    // a change: the same form with his values
    await tapK(t, 'dm-row-DR-000002');
    await settle(t, 600);
    expect(find.text('MH1420150002222'), findsOneWidget);
    Navigator.of(t.element(find.byKey(const Key('dmf-list')))).pop();
    await net(t);
    // "Bring from HR": Mahesh is the same person here (Link to him); Ganesh is not here (Add as new)
    await tapK(t, 'dm-hr');
    await net(t);
    expect(find.text('The same person here?'), findsOneWidget);
    expect(find.text('Not here'), findsOneWidget);
    await tapK(t, 'dmh-link-e1');
    await net(t);
    expect(srv.vlCalls.lastWhere((c) => c['fn'] == 'linkHrDriver')['x'], {'hr': 'e1', 'to': 'DR-000001', 'sameName': false});
    expect(find.text('Linked'), findsOneWidget);
    await tapK(t, 'dmh-add-e2');
    await net(t);
    expect((srv.vlCalls.lastWhere((c) => c['fn'] == 'linkHrDriver')['x'] as Map)['to'], '');
    expect(find.text('Linked'), findsNWidgets(2));
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.132.0 – Mechanical update-263) Vehicle Allocation in the app: who has which vehicle now (opening, GPS, open over 16 h), Give a free vehicle to a free driver (vlAssign), Release only with why (vlRelease – its closing missing), Resolve (vlResolve); read again every 30 seconds', (t) async {
    phone(t);
    final srv = await slbStart(t);
    await slbOffice(t, srv);
    openVehicleAllocation(t.element(find.byType(Scaffold).first));
    await net(t);
    expect(find.byKey(const Key('va-open-VS-7')), findsOneWidget);
    expect(find.textContaining('88,210 km'), findsOneWidget, reason: 'the opening of the day');
    expect(find.text('Opening not given yet'), findsOneWidget);
    expect(find.text('Open over 16 h – closing missing?'), findsOneWidget);
    expect(find.text('GPS off'), findsOneWidget);
    final boards = srv.vlCalls.where((c) => c['fn'] == 'vlBoard').length;
    await settle(t, 31000);
    await net(t);
    expect(srv.vlCalls.where((c) => c['fn'] == 'vlBoard').length, boards + 1, reason: 'read again after 30 seconds');
    // Release: nothing without why
    await tapK(t, 'va-rel-VS-5');
    await settle(t, 600);
    await tapK(t, 'note-ok');
    expect(srv.vlCalls.where((c) => c['fn'] == 'vlRelease'), isEmpty);
    await t.enterText(find.byKey(const Key('note-box')), 'The driver left without closing');
    await tapK(t, 'note-ok');
    await net(t);
    expect((srv.vlCalls.lastWhere((c) => c['fn'] == 'vlRelease')['x'] as Map)['reason'], 'The driver left without closing');
    // Give
    await t.scrollUntilVisible(find.byKey(const Key('va-give')), 250, scrollable: find.descendant(of: find.byKey(const Key('va-list')), matching: find.byType(Scrollable)).first);
    await t.tap(find.byKey(const Key('va-no')));
    await settle(t, 600);
    await t.tap(find.text('MH-25-AJ-2169 · Tipper').last);
    await settle(t, 600);
    await t.tap(find.byKey(const Key('va-to')));
    await settle(t, 600);
    await t.tap(find.text('Mahesh Jadhav · 9800000011').last);
    await settle(t, 600);
    await tapK(t, 'va-give');
    await net(t);
    expect(srv.vlCalls.lastWhere((c) => c['fn'] == 'vlAssign')['x'], {'no': 'MH-25-AJ-2169', 'to': 'mahesh@rcl.test', 'shift': ''});
    // Resolve
    await t.scrollUntilVisible(find.byKey(const Key('va-res-VX-1')), 250, scrollable: find.descendant(of: find.byKey(const Key('va-list')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'va-res-VX-1');
    await settle(t, 600);
    await t.enterText(find.byKey(const Key('note-box')), 'Entry made from the paper');
    await tapK(t, 'note-ok');
    await net(t);
    expect((srv.vlCalls.lastWhere((c) => c['fn'] == 'vlResolve')['x'] as Map)['id'], 'VX-1');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.132.0 – Mechanical update-263) Live Tracking in the app: every vehicle on duty (live / not seen / no GPS yet) on the map and in the list; the route of a day (vlRoute) – its km and GPS-off times, Back to live; a day without points says so', (t) async {
    phone(t);
    final srv = await slbStart(t);
    await slbOffice(t, srv);
    openLiveTracking(t.element(find.byType(Scaffold).first));
    await net(t);
    expect(find.byKey(const Key('vt-map')), findsOneWidget);
    expect([find.byKey(const Key('vt-veh-MH-12-PQ-1180')), find.byKey(const Key('vt-veh-JCB-3DX-07')), find.byKey(const Key('vt-veh-MH-25-AJ-2169'))].map((f) => f.evaluate().length), [1, 1, 1]);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('No GPS yet'), findsOneWidget);
    expect(find.textContaining('30 km/h'), findsOneWidget, reason: '8.4 m/s');
    // a vehicle with no point that day
    await tapK(t, 'vt-veh-MH-25-AJ-2169');
    await t.scrollUntilVisible(find.byKey(const Key('vt-route')), 250, scrollable: find.descendant(of: find.byKey(const Key('vt-list')), matching: find.byType(Scrollable)).first);
    await tapK(t, 'vt-route');
    await net(t);
    expect(find.byKey(const Key('vt-rnote')), findsOneWidget);
    expect(find.textContaining('No GPS point of MH-25-AJ-2169'), findsOneWidget);
    // the route of Anil's tipper
    await t.tap(find.byKey(const Key('vt-no')));
    await settle(t, 600);
    await t.tap(find.text('MH-12-PQ-1180').last);
    await settle(t, 600);
    await tapK(t, 'vt-route');
    await net(t);
    expect(srv.routeAsked.last, {'no': 'MH-12-PQ-1180', 'date': '2026-10-14'});
    expect(find.textContaining('46.2 km by GPS · 40 points · GPS off 1 time'), findsOneWidget);
    expect([find.text('Murum transport, 6 trips').evaluate().length, find.byKey(const Key('vt-voice-0')).evaluate().length], [1, 1], reason: 'the closing of the day and its voice');
    await tapK(t, 'vt-live');
    await net(t);
    expect(find.byKey(const Key('vt-veh-MH-12-PQ-1180'), skipOffstage: false), findsOneWidget, reason: 'back to the vehicles on duty');
    expect(t.takeException(), isNull);
  });

  testWidgets('(3.132.0 – Mechanical update-263) the office pages – pictures', (t) async {
    phone(t);
    final srv = await slbStart(t);
    await slbOffice(t, srv);
    openDriverMaster(t.element(find.byType(Scaffold).first));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_slb_7_driver_master.png'));
    Navigator.of(t.element(find.byKey(const Key('dm-list')))).pop();
    await net(t);
    openVehicleAllocation(t.element(find.byType(Scaffold).first));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_slb_8_allocation.png'));
    Navigator.of(t.element(find.byKey(const Key('va-list')))).pop();
    await net(t);
    openLiveTracking(t.element(find.byType(Scaffold).first));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_slb_9_live.png'));
    await t.scrollUntilVisible(find.byKey(const Key('vt-route')), 250, scrollable: find.descendant(of: find.byKey(const Key('vt-list')), matching: find.byType(Scrollable)).first);
    await t.tap(find.byKey(const Key('vt-no')));
    await settle(t, 600);
    await t.tap(find.text('MH-12-PQ-1180').last);
    await settle(t, 600);
    await tapK(t, 'vt-route');
    await net(t);
    await settle(t, 4000);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_slb_9_route.png'));
  }, tags: ['golden']);

  testWidgets('(3.132.0 – Mechanical update-263) the Smart Log Book – pictures', (t) async {
    phone(t);
    final srv = await slbStart(t);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9s_home_swipe_1_diesel.png'));
    await t.drag(find.byKey(const Key('home-swipe')), const Offset(-500, 0));
    await settle(t, 900);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9t_home_swipe_2_my_vehicle.png'));
    await tapK(t, 'home-myveh-go');
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9u_slb_1_no_vehicle.png'));
    await tapK(t, 'slb-pick');
    await settle(t, 800);
    await t.tap(find.text('MH-25-AJ-2169').last);
    await settle(t, 800);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9v_slb_2_take.png'));
    await tapK(t, 'take-go');
    await net(t);
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15240');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 400);
    await settle(t, 4000);      // (the short message at the top gone first)
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9w_slb_3_opening.png'));
    await tapK(t, 'slb-confirm');
    await net(t);
    await settle(t, 4000);      // (the short message at the top gone first)
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9x_slb_4_on_duty.png'));
    await tapK(t, 'slb-close');
    await net(t);
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15360');
    await t.enterText(find.byKey(const Key('close-heard')), 'आज चाकण पॅचला मुरूम वाहतूक केली, सहा ट्रिप, चेनेज बारा अधिक चारशे ते तेरा अधिक शंभर');
    await tapK(t, 'close-ai');
    await net(t);
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 400);
    await settle(t, 4000);      // (the short message at the top gone first)
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9y_slb_5_close.png'));
    Navigator.of(t.element(find.byKey(const Key('close-list')))).pop();
    await net(t);
    await tapK(t, 'slb-hand');
    await net(t);
    await tapK(t, 'slb-shoot');
    await net(t);
    await t.enterText(find.byKey(const Key('slb-km')), '15300');
    await tapK(t, 'hand-to-mahesh@rcl.test');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 400);
    await settle(t, 4000);      // (the short message at the top gone first)
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_slb_6_handover.png'));
  }, tags: ['golden']);
  // (3.134.0, rcl-hr step 14 – "Add biometric consent records") the face registration's first screen: the HR server's own consent
  // words, in the app's language – what he agrees to is what is written down (its version goes with faceEnrol)
  testWidgets('(3.134.0) HR – the face registration first shows the HR server\'s consent words, in his language; nothing opens the camera before "I agree"', (t) async {
    phone(t);
    Map<String, Object> w(String title, List<String> points, String agree) => {'title': title, 'points': points, 'agree': agree};
    final words = {
      'version': 'f1-0123456789',
      'text': {
        'en': w('Your face for attendance – your consent', [
          'RCL HR uses your face only to confirm that it is you who marks your attendance.',
          'What is kept: five pictures taken now and numbers measured from them (a face template). At every sign-in and sign-out a photo is taken and compared with these numbers.',
          'Who sees it: the pictures – only the HR Admin and the Super Admin of your site. The numbers – nobody; only the HR server compares them.',
          'It is used for nothing else: not to judge mood, character, caste, religion or anything else. It is never sold or shared.',
          'How long: your face template and pictures are erased when you leave the company. Sign-in photos are removed after 90 days (longer only while an investigation needs them).',
          'Where your site checks the face, attendance cannot be marked without a registered face. Ask your HR office if you have a question.'
        ], 'I agree that my face is registered and used for my attendance as written above.'),
        'mr': w('हजेरीसाठी तुमचा चेहरा – तुमची संमती', ['हजेरी तुम्हीच लावत आहात याची खात्री करण्यासाठीच RCL HR तुमचा चेहरा वापरते.', 'काय ठेवलं जातं: आता काढलेले पाच फोटो आणि त्यावरून मोजलेले आकडे (face template).'], 'वर लिहिल्याप्रमाणे माझा चेहरा नोंदवून माझ्या हजेरीसाठी वापरण्यास माझी संमती आहे.'),
        'hi': w('हाज़िरी के लिए आपका चेहरा – आपकी सहमति', ['हाज़िरी आप ही लगा रहे हैं, यह पक्का करने के लिए ही RCL HR आपका चेहरा इस्तेमाल करता है.'], 'मैं सहमत हूँ.'),
      }
    };
    await t.pumpWidget(LangScope(child: MaterialApp(home: FaceCamScreen(enrol: true, words: words))));
    await settle(t, 300);
    expect(find.byKey(const Key('face-consent')), findsOneWidget);
    expect(find.byKey(const Key('face-agree')), findsNothing, reason: 'the server\'s words, not the screen\'s own');
    expect(find.text('Your face for attendance – your consent'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_face_consent.png'));
    // the button is under the words: he reads down to it (a list builds what is on the screen)
    await t.scrollUntilVisible(find.byKey(const Key('face-start')), 200, scrollable: find.descendant(of: find.byKey(const Key('face-consent')), matching: find.byType(Scrollable)).first);
    expect(find.text('I agree that my face is registered and used for my attendance as written above.'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_face_consent_agree.png'));
    // (the app's own word files are not read here: a big file is read on another thread, which a widget test's clock never runs)
    await Lang.i.set('mr', read: (_) async => '{}');
    await settle(t, 300);
    expect(find.text('हजेरीसाठी तुमचा चेहरा – तुमची संमती'), findsOneWidget, reason: 'in his language');
    // an HR server of before (no words): the screen's own words, as before
    await t.pumpWidget(LangScope(child: const MaterialApp(home: FaceCamScreen(enrol: true))));
    await settle(t, 300);
    expect(find.byKey(const Key('face-agree')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.148.0, Mechanical update-269) Diesel Issue: "Meter changed" under the reading – ticked, the box asks the new meter\'s reading and the save says so (meterChanged)', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.byKey(const Key('tab-entries')));
    await net(t);
    await t.tap(find.byKey(const Key('entries-Diesel Issue')));
    await net(t);
    await t.tap(find.text('New Entry'));
    await net(t);
    await t.tap(find.text('Pick the machinery'));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)'));
    await settle(t, 800);
    expect(find.byKey(const Key('d-mch')), findsOneWidget, reason: 'a machinery with a reading: the tick is there');
    await t.ensureVisible(find.byKey(const Key('d-mch')));
    await t.tap(find.byKey(const Key('d-mch')));
    await settle(t, 300);
    expect(find.widgetWithText(TextField, 'New meter reading'), findsOneWidget, reason: 'the reading box asks the new meter');
    await t.enterText(find.widgetWithText(TextField, 'New meter reading'), '12');
    await t.enterText(find.byType(TextField).at(1), '60');
    await settle(t, 300);
    await t.tap(find.text('Save Diesel Issue'));
    await net(t);
    expect([srv.saved.single['hrReading'], srv.saved.single['meterChanged']], [12, true]);
  });

  testWidgets('(3.148.0, Mechanical update-269) Log Book: entries made on the wrong machinery go to another one – held in the list and moved together; one from its details; its Change screen: the machinery tapped (by itself); "nothing moved" said', (t) async {
    phone(t);
    final srv = FakeServer()..perms['Log Book'] = 'Edit';
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await t.tap(find.text('Logbook').last);
    await net(t);
    // ⋮ → "Move entries to another machinery": a tap now ticks
    await t.tap(find.byKey(const Key('lb-menu')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('lb-move-start')));
    await settle(t, 600);
    expect(find.byKey(const Key('lb-selbar')), findsOneWidget);
    expect(find.textContaining('Tap the entries to tick them'), findsOneWidget);
    await t.tap(find.byKey(const Key('lb-row-A|2026-10-14|Day')));
    await settle(t, 400);
    expect(find.textContaining('1 entry ticked'), findsOneWidget);
    await t.tap(find.byKey(const Key('lb-row-B|2026-10-14|Day')));
    await settle(t, 300);
    expect(find.textContaining('2 entries ticked'), findsOneWidget);
    expect(find.byKey(const Key('lc-ticked')), findsNWidgets(2));
    await t.tap(find.byKey(const Key('lb-move')));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)').last);
    await settle(t, 600);
    expect(find.text('Move 2 entries to Sany 210 (No.1)?'), findsOneWidget);
    expect(find.textContaining('stays with'), findsOneWidget, reason: 'the diesel stays – said before');
    await t.tap(find.text('Move').last);
    await net(t);
    expect(srv.moves.single['to'], 'Sany 210 (No.1)');
    expect([for (final r in srv.moves.single['rows'] as List) (r as Map)['key']], ['A|2026-10-14|Day', 'B|2026-10-14|Day']);
    expect(find.byKey(const Key('lb-selbar')), findsNothing, reason: 'the ticks are gone after the move');
    // an entry held: ticked at once (Clear takes the ticks away)
    await t.longPress(find.byKey(const Key('lb-row-B|2026-10-14|Day')));
    await settle(t, 400);
    expect(find.textContaining('1 entry ticked'), findsOneWidget);
    await t.tap(find.byKey(const Key('lb-selclear')));
    await settle(t, 400);
    expect(find.byKey(const Key('lb-selbar')), findsNothing);
    // one entry from its details
    await t.tap(find.byKey(const Key('lb-row-C|2026-10-14|Day')));
    await settle(t, 600);
    await t.ensureVisible(find.byKey(const Key('lc-move')));
    await t.tap(find.byKey(const Key('lc-move')));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)').last);
    await settle(t, 600);
    expect(find.text('Move this entry to Sany 210 (No.1)?'), findsOneWidget);
    await t.tap(find.text('Move').last);
    await net(t);
    expect(srv.moves.length, 2);
    expect(((srv.moves.last['rows'] as List).single as Map)['key'], 'C|2026-10-14|Day');
    // the server says it does not fit: nothing moved, its reason said
    srv.moveRefuse = [{'row': 1, 'msg': 'D (14-10-2026, Full Day): Sany 210 (No.1) already saved for 14-10-2026 (Full Day) – it cannot take this entry. Delete or move that entry first.'}];
    await t.tap(find.byKey(const Key('lb-row-D|2026-10-14|Full Day')));
    await settle(t, 600);
    await t.ensureVisible(find.byKey(const Key('lc-move')));
    await t.tap(find.byKey(const Key('lc-move')));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)').last);
    await settle(t, 600);
    await t.tap(find.text('Move').last);
    await net(t);
    expect(find.text('Nothing was moved'), findsOneWidget);
    expect(find.textContaining('it cannot take this entry'), findsOneWidget);
    expect(srv.moves.length, 2);
    await t.tap(find.text('Close'));
    await settle(t, 400);
    // its Change screen: the machinery is tapped – only by itself
    await t.tap(find.byKey(const Key('lb-row-A|2026-10-14|Day')));
    await settle(t, 600);
    await t.tap(find.text('Change'));
    await net(t);
    expect(find.byKey(const Key('lf-move-note')), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Close'), '15300');
    await settle(t, 300);
    await t.ensureVisible(find.byKey(const Key('lf-machine')));      // (typing scrolled the form: the machinery is at its top)
    await settle(t, 300);
    await t.tap(find.byKey(const Key('lf-machine')));
    await settle(t, 400);
    expect(find.byKey(const Key('ask-plain')), findsNothing, reason: 'no question: another change is in the form');
    expect(find.textContaining('Change the machinery number by itself'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Close'), '15230');
    await settle(t, 300);
    await t.ensureVisible(find.byKey(const Key('lf-machine')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('lf-machine')));
    await settle(t, 800);
    await t.tap(find.text('Sany 210 (No.1)').last);
    await settle(t, 600);
    expect(find.text('Move this entry to Sany 210 (No.1)?'), findsOneWidget);
    await t.tap(find.text('Move').last);
    await net(t);
    expect(srv.moves.length, 3);
    expect([((srv.moves.last['rows'] as List).single as Map)['key'], ((srv.moves.last['rows'] as List).single as Map)['no']], ['A|2026-10-14|Day', 'MH-25-AJ-2169']);
    expect(find.byKey(const Key('lf-machine')), findsNothing, reason: 'moved: the Change screen is closed');
  });

  /* (23-11-2026, his decision: "falcon la erp madhe nahi hr madhe jodaych … erp sathi pn jas apan attendance sathi keley te ethe pn ek
   * asel"; pictures N6 and N7 approved: "ho banaw") FALCON's Mess on the HR Home and on the ERP Home; a tap opens FALCON with HR's pass. */
  testWidgets('(23-11-2026, picture N6) HR Home: the Mess card – the nearest mess, "you are at the mess", the meal now; a tap opens FALCON with HR\'s pass', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    Uri? opened;
    FalconMess.forget();
    FalconMess.launchHook = (u) async {
      opened = u;
      return true;
    };
    addTearDown(() {
      AttendKit.kit = AttendKit();
      FalconMess.launchHook = null;
      FalconMess.forget();
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrShift = {'name': 'General', 'start': '08:30', 'end': '17:30'}
      ..hrFalcon = {'site': 'S1', 'now': '2026-10-14T05:00:00Z', 'messes': [{'name': 'VTR Camp Mess', 'lat': 18.5203, 'lng': 73.8567, 'radius_m': 100, 'meal': {'meal': 'lunch', 'from': '12:00', 'to': '14:30', 'order_by': '11:30', 'now': true, 'parcel_open': false}, 'dishes': ['Dal tadka', 'Rice']}]};
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await t.scrollUntilVisible(find.byKey(const Key('hh-mess')), 250, scrollable: find.byType(Scrollable).first);
    await settle(t, 300);
    expect(t.widget<Text>(find.byKey(const Key('hh-mess-place'))).data, 'VTR Camp Mess · 33 m · you are at the mess');
    expect(t.widget<Text>(find.byKey(const Key('hh-mess-meal'))).data, 'Lunch now · till 14:30');
    expect(find.text('Dal tadka, Rice'), findsOneWidget);
    await clearOfBar(t, find.byKey(const Key('hh-mess')));
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_mess_card.png'));
    await t.tap(find.byKey(const Key('hh-mess')));
    await net(t);
    expect(srv.falconPasses, 1);
    expect(opened.toString(), startsWith('https://falcon.test/#hrpass=v1.'), reason: 'FALCON\'s app is not on the test phone: its web, with the pass');
  }, tags: ['golden']);

  testWidgets('(23-11-2026, picture N7) ERP Home: the Mess strip under the site and Mark IN – the meal now, how far; a tap opens FALCON', (t) async {
    phone(t);
    final kit = FakeAttendKit();
    AttendKit.kit = kit;
    Uri? opened;
    FalconMess.forget();
    FalconMess.launchHook = (u) async {
      opened = u;
      return true;
    };
    addTearDown(() {
      AttendKit.kit = AttendKit();
      FalconMess.launchHook = null;
      FalconMess.forget();
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrFalcon = {'site': 'S1', 'now': '2026-10-14T05:00:00Z', 'messes': [{'name': 'VTR Camp Mess', 'lat': 18.5203, 'lng': 73.8567, 'radius_m': 100, 'meal': {'meal': 'lunch', 'from': '12:00', 'to': '14:30', 'order_by': '11:30', 'now': true, 'parcel_open': false}, 'dishes': ['Dal tadka', 'Rice']}]};
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    s.pickModule(null); // (3.174.0, his pick: "Site home वर") the Mess is on the site home, not in Vehicle
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('att-card')), findsOneWidget);
    expect(find.byKey(const Key('home-mess')), findsOneWidget, reason: '(3.174.0) on the site home, under his modules');
    expect(t.widget<Text>(find.byKey(const Key('home-mess-title'))).data, 'Mess · lunch now');
    expect(t.widget<Text>(find.byKey(const Key('home-mess-sub'))).data, 'VTR Camp Mess · 33 m · till 14:30');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_mess_strip.png'));
    await seen(t, find.byKey(const Key('home-mess'))); // (3.174.0) under his modules on the site home – a small phone scrolls to it
    await settle(t, 300);
    await t.tap(find.byKey(const Key('home-mess')));
    await net(t);
    expect(srv.falconPasses, 1);
    expect(opened.toString(), startsWith('https://falcon.test/#hrpass=v1.'));
  }, tags: ['golden']);

  // (3.171.0, his word of 23-11-2026: "app nasel tr ji app aahe tyatch open hoyla haw") no FALCON app on the phone: FALCON's own screens
  // open INSIDE this app (like Mark IN opens HR) – never the web; the phone's back on FALCON's first page returns to Home
  testWidgets('(3.171.0) ERP Home: the Mess strip opens FALCON inside this app when the FALCON app is not there; back returns', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    Uri? opened;
    FalconMess.forget();
    FalconMess.launchHook = (u) async {
      opened = u;
      return true;
    };
    falconInsideOnForTest = true;
    falconStartForTest = () async {};
    // (3.171.0 patch 2) FALCON made ready behind the app as Home opens (its warm start): who it was made ready for
    final warmed = <String>[];
    falconWarmForTest = (pass, who) async {
      warmed.add(who);
      return true;
    };
    falconReadyForTest = warmed.contains;
    addTearDown(() async {
      await forgetFalconInside();
      AttendKit.kit = AttendKit();
      FalconMess.launchHook = null;
      FalconMess.forget();
      falconInsideOnForTest = null;
      falconStartForTest = null;
      falconWarmForTest = null;
      falconReadyForTest = null;
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrFalcon = CARD;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    s.pickModule(null); // (3.174.0, his pick: "Site home वर") the Mess is on the site home, not in Vehicle
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect([warmed.length, srv.falconPasses], [1, 1], reason: '(3.171.0 patch 2) FALCON made ready behind Home, with one pass of HR');
    await seen(t, find.byKey(const Key('home-mess'))); // (3.174.0) under his modules on the site home – a small phone scrolls to it
    await settle(t, 300);
    await t.tap(find.byKey(const Key('home-mess')));
    await net(t);
    await net(t);
    expect(srv.falconPasses, 1, reason: 'made ready: no new pass – straight on FALCON\'s home');
    expect(opened, isNull, reason: 'not the web');
    expect(find.byKey(const Key('falcon-inside')), findsOneWidget, reason: 'FALCON\'s screens, a page of this app');
    expect(find.descendant(of: find.byKey(const Key('falcon-inside')), matching: find.byType(MaterialApp)), findsOneWidget, reason: 'FALCON\'s own screens and look');
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.byKey(const Key('falcon-inside')), findsNothing, reason: 'the phone\'s back on FALCON\'s first page: back to Home');
    expect(find.byKey(const Key('home-mess')), findsOneWidget);
  });

  // (3.169.0, asked 23-11-2026: "ajun mala ERP and HR madhe FALCON connect disat nahiye") no card: the Super Admin sees why; others nothing
  testWidgets('(3.169.0) ERP Home: FALCON not connected – the Super Admin is told why (HR\'s words); a person who is not sees nothing', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    FalconMess.forget();
    addTearDown(() {
      AttendKit.kit = AttendKit();
      FalconMess.forget();
    });
    for (final sup in [true, false]) {
      FalconMess.forget();
      final srv = FakeServer()
        ..hrSite = true
        ..superAdmin = sup
        ..hrFalcon = null;
      srv.prefs['brief'] = false;
      final s = await ready(t, srv);
      s.pickModule(null); // (3.174.0) the Mess is on the site home, not in Vehicle
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await net(t);
      expect(find.byKey(const Key('home-mess')), findsNothing, reason: 'no card');
      if (sup) {
        expect(find.byKey(const Key('home-mess-why')), findsOneWidget);
        expect(find.textContaining('FALCON is not connected to HR yet'), findsOneWidget);
      } else {
        expect(find.byKey(const Key('home-mess-why')), findsNothing, reason: 'only the Super Admin is told');
      }
      await t.pumpWidget(const SizedBox());
      await net(t);
    }
  });

  testWidgets('(3.170.0) the Super Admin: "asking HR …" at once while HR answers, then the card; HR Home without a day of his own shows it too', (t) async {
    phone(t);
    AttendKit.kit = FakeAttendKit();
    FalconMess.forget();
    addTearDown(() {
      AttendKit.kit = AttendKit();
      FalconMess.forget();
    });
    // the ERP Home: HR is slow – he is told it is being asked, never an empty space
    final hold = Completer<void>();
    final srv = FakeServer()
      ..hrSite = true
      ..superAdmin = true
      ..hrFalcon = CARD
      ..hrFalconHold = hold;
    srv.prefs['brief'] = false;
    final s = await ready(t, srv);
    s.pickModule(null); // (3.174.0, his pick: "Site home वर") the Mess is on the site home, not in Vehicle
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('home-mess-why')), findsOneWidget);
    expect(find.textContaining('asking HR'), findsOneWidget);
    hold.complete();
    await net(t);
    await net(t);
    expect(find.byKey(const Key('home-mess')), findsOneWidget, reason: 'HR answered: the card');
    expect(find.textContaining('asking HR'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await net(t);

    // HR Home: he is nobody of the Employee Master (no day) – the card is still shown to him
    FalconMess.forget();
    final srv2 = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..superAdmin = true
      ..hrNoEmployee = true
      ..hrFalcon = CARD;
    final s2 = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv2.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s2.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    s2.superAdmin = true; // (the full app learns it from the ERP's own sign-in – this HR-only sign-in is made the Super Admin's here)
    await t.pumpWidget(RclApp(session: s2));
    await net(t);
    await net(t);
    expect(find.textContaining('Employee Master'), findsWidgets, reason: 'his day is refused, as before');
    await t.scrollUntilVisible(find.byKey(const Key('hh-mess')), 250, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('hh-mess-super')), findsOneWidget);
    expect(find.byKey(const Key('hh-mess')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await net(t);

    // a person who is not the Super Admin and has no day: nothing of the Mess, as before
    FalconMess.forget();
    final srv3 = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrNoEmployee = true
      ..hrFalcon = CARD;
    final s3 = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv3.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s3.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s3));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('hh-mess')), findsNothing);
    expect(find.byKey(const Key('hh-mess-super')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await net(t);
  });

  // ---------------- (3.173.0) the approved design "LION – Modules & Subscription" ----------------
  testWidgets('(3.173.0) the company code first ("company code vichrel nantr login page"): an unknown code, another company\'s address, RCL → the sign-in; "Change" asks again', (t) async {
    phone(t);
    final srv = FakeServer();
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(s.start);
    await t.pumpWidget(RclApp(session: s));
    await settle(t);
    expect(find.byKey(const Key('co-title')), findsOneWidget);
    expect(find.byKey(const Key('login-title')), findsNothing, reason: 'no sign-in before the company');
    expect(find.textContaining('the code is the only way in'), findsOneWidget);
    await t.enterText(find.byKey(const Key('co-code')), 'zzz');
    await t.tap(find.byKey(const Key('co-go')));
    await net(t);
    expect(find.textContaining('This company code is not known'), findsOneWidget);
    await t.enterText(find.byKey(const Key('co-code')), 'MILE');
    await t.tap(find.byKey(const Key('co-go')));
    await net(t);
    expect(find.textContaining('signs in at its own address'), findsOneWidget, reason: 'another company\'s Portal is not opened by this app yet');
    expect(s.companyCode, '');
    await t.enterText(find.byKey(const Key('co-code')), 'rcl');
    await t.tap(find.byKey(const Key('co-go')));
    await net(t);
    expect(srv.companyAsked, ['ZZZ', 'MILE', 'RCL'], reason: 'one code, one answer');
    expect(find.byKey(const Key('login-title')), findsOneWidget);
    expect(find.byKey(const Key('co-change')), findsOneWidget);
    expect(find.text('RCL'), findsOneWidget);
    expect(await s.api.keep.read(Session.kCompany), 'RCL', reason: 'kept on this phone');
    await t.tap(find.byKey(const Key('co-change')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('co-change-yes')));
    await net(t);
    expect(find.byKey(const Key('co-title')), findsOneWidget);
    expect(await s.api.keep.read(Session.kCompany), isNull);
  });

  testWidgets('(3.173.0) the site home: greeting, Vehicle and HR; each opens its own pages; Back brings him back; HR "due" → Pay (the company): users, per user and the total WITH the taxes – never GST', (t) async {
    phone(t);
    final srv = FakeServer()
      ..hrSite = true
      ..hrPay = {
        's': 'due', 'who': 'company', 'grace': '2026-10-16', 'canPay': true,
        'amount': {'total': 35400, 'units': 3, 'rateAll': 11800, 'from': '2026-10-14', 'to': '2026-11-13', 'per': '1 month', 'bySite': [{'site': 'S1', 'name': 'VTR Site – NH 848', 'n': 3}]},
      };
    final s = make(srv);
    await t.runAsync(() async {
      await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
      await s.chooseSite('S1');
    });
    expect(s.siteHome, isTrue);
    expect(s.moduleHome, isTrue);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('mods-hello')), findsOneWidget);
    expect(find.text('Good morning, Sujit'), findsOneWidget);
    expect(find.text('Wednesday, 14 October'), findsOneWidget);
    expect(find.text('Vehicle'), findsOneWidget);
    expect(find.text('Subscription due'), findsOneWidget, reason: 'HR\'s tile says it');
    expect(srv.payAsked.where((x) => x['action'] == 'mine' && x['site'] == 'S1'), isNotEmpty);
    // Vehicle → its own Home; Back → the site home
    await t.tap(find.byKey(const Key('mods-vehicle')));
    await net(t);
    expect(s.modPick, 'mechanical');
    expect(find.byKey(const Key('mods-vehicle')), findsNothing);
    await t.binding.handlePopRoute();
    await net(t);
    expect(s.modPick, isNull);
    expect(find.byKey(const Key('mods-vehicle')), findsOneWidget);
    // HR → HR's own pages; Back → the site home
    await t.tap(find.byKey(const Key('mods-hr')));
    await net(t);
    expect(s.modPick, 'hr');
    expect(s.showHr, isTrue);
    expect(find.byKey(const Key('mods-hr')), findsNothing);
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.byKey(const Key('mods-hr')), findsOneWidget);
    // the chip → Pay (5a): no GST anywhere, only "Including all taxes"
    final opened = <Uri>[];
    payLaunch = (u) async {
      opened.add(u);
      return true;
    };
    addTearDown(() => payLaunch = null);
    await t.tap(find.byKey(const Key('mods-chip-HR')));
    await net(t);
    expect(find.text('HR subscription'), findsOneWidget);
    expect(find.byKey(const Key('pay-total')), findsOneWidget);
    expect(find.text('₹354'), findsOneWidget);
    expect(find.byKey(const Key('pay-taxes')), findsOneWidget);
    expect(find.text('₹118'), findsOneWidget, reason: 'one user\'s price with the taxes');
    expect(find.textContaining('GST'), findsNothing, reason: 'his word: "gst … dakhawayche nahi"');
    expect(find.text('1 month'), findsOneWidget);
    expect(find.textContaining('Due · 2 days of grace left'), findsOneWidget);
    await t.tap(find.byKey(const Key('pay-go')));
    await net(t);
    expect(opened.single.toString(), 'https://rzp.io/rig/x7');
    expect(srv.payAsked.last, {'action': 'link', 'site': 'S1', 'module': 'hr'});
    // Razorpay's page paid: back in the app it is read again – HR opens
    srv.hrPay = {'s': 'ok', 'who': 'company', 'till': '2026-11-13', 'canPay': true};
    // (away to the payment app and back – Flutter's own order of states)
    for (final st in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await net(t);
    expect(find.text('Paid – thank you. HR is open.'), findsOneWidget);
    await net(t);
    expect(find.byKey(const Key('mods-hr')), findsOneWidget, reason: 'back on the site home');
    expect(find.text('Subscription due'), findsNothing);
  });

  testWidgets('(3.173.0, "vtr and 18 b la nahi te kr") a site where Vehicle is his one module: the site home too – only the Vehicle tile, nothing asked of HR\'s subscription; Back from Vehicle → the site home', (t) async {
    phone(t);
    final srv = FakeServer(); // (S1: Mechanical only)
    final s = make(srv);
    await t.runAsync(() async {
      await s.signIn('sujit@rcl.test', 'Nashik#Road848!');
      await s.chooseSite('S1');
    });
    expect(s.siteMods, ['mechanical']);
    expect(s.moduleHome, isTrue);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(find.byKey(const Key('mods-hello')), findsOneWidget);
    expect(find.byKey(const Key('mods-vehicle')), findsOneWidget);
    expect(find.byKey(const Key('mods-hr')), findsNothing, reason: 'no HR at this site');
    expect(srv.payAsked, isEmpty, reason: 'no HR here: its subscription is not asked');
    await t.tap(find.byKey(const Key('mods-vehicle')));
    await net(t);
    expect(s.modPick, 'mechanical');
    await t.binding.handlePopRoute();
    await net(t);
    expect(find.byKey(const Key('mods-vehicle')), findsOneWidget);
  });

  testWidgets('(3.173.0) HR paused, each employee pays (Single, 15 days): "Pay" in place of HR\'s pages; the demo – straight to a UPI ID: his UPI app; HR opens when it was received', (t) async {
    // (a tall phone: the Pay screen with its UPI boxes on one screen – a list builds only what is on the screen)
    t.view.physicalSize = const Size(1080, 4800);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrPausedNow = true
      ..payWay = 'upi'
      ..hrPay = {'s': 'paused', 'who': 'employee', 'grace': '2026-10-10', 'canPay': true, 'amount': {'total': 4720, 'units': 1, 'rateAll': 4720, 'from': '2026-10-14', 'to': '2026-10-28', 'per': '15 days', 'bySite': []}};
    final s = make(srv);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    expect(s.hrOnly, isTrue);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(s.hrPaused.value, isNotNull, reason: 'HR said "paused" (402)');
    expect(find.byKey(const Key('pay-gate')), findsOneWidget);
    expect(find.text('My HR plan'), findsOneWidget);
    expect(find.byKey(const Key('pay-words')), findsOneWidget, reason: 'HR\'s own words');
    expect(find.text('₹47.20'), findsOneWidget);
    expect(find.text('/ 15 days'), findsOneWidget);
    expect(find.textContaining('GST'), findsNothing);
    final opened = <Uri>[];
    payLaunch = (u) async {
      opened.add(u);
      return true;
    };
    addTearDown(() => payLaunch = null);
    await t.tap(find.byKey(const Key('pay-go')));
    await net(t);
    expect(opened.single.scheme, 'upi');
    expect(opened.single.queryParameters['am'], '47.20');
    expect(opened.single.queryParameters['pa'], 'owner.demo@okbank');
    expect(find.byKey(const Key('pay-upi-wait')), findsOneWidget, reason: 'HR opens when Sketchline sees it – said with its remark');
    expect(find.textContaining('SKL-7 HR 12/01'), findsWidgets);
    // the UPI ID, the amount and the remark shown too – to pay by hand
    expect(find.byKey(const Key('pay-upi-hand')), findsOneWidget);
    expect(t.widget<SelectableText>(find.byKey(const Key('pay-upi-pa'))).data, 'owner.demo@okbank');
    expect(t.widget<SelectableText>(find.byKey(const Key('pay-upi-am'))).data, '47.20');
    // (the tester's phone of 27-11-2026: "pay mhanle ki no network mhantey") no app on the phone takes upi://pay – Android's
    // "ACTIVITY_NOT_FOUND": said so (never "No network"), and the UPI ID, the amount and the remark to pay by hand
    payLaunch = (u) async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND', message: 'No Activity found to handle intent');
    await t.tap(find.byKey(const Key('pay-go')));
    await net(t);
    expect(find.textContaining('No UPI app on this phone opened the payment'), findsOneWidget);
    expect(find.textContaining('No network'), findsNothing);
    expect(find.byKey(const Key('pay-upi-hand')), findsOneWidget);
    payLaunch = (u) async {
      opened.add(u);
      return true;
    };
    // back from the UPI app: not received yet – still "Pay"
    // (away to the payment app and back – Flutter's own order of states)
    for (final st in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await net(t);
    expect(find.byKey(const Key('pay-gate')), findsOneWidget);
    // the Super Admin pressed "Received" in the Portal: pulled down – HR opens
    srv
      ..hrPay = {'s': 'ok', 'who': 'employee', 'till': '2026-10-28', 'canPay': true}
      ..hrPausedNow = false;
    await t.fling(find.byType(ListView).first, const Offset(0, 400), 1200);
    await net(t);
    await net(t);
    expect(s.hrPaused.value, isNull);
    expect(find.byKey(const Key('pay-gate')), findsNothing);
  });
  /* ---------------- (3.196.0, the Portal's step 24) the one notification engine ---------------- */
  List<Map<String, dynamic>> notesOf() => [
        {'id': 'n1', 'module': 'mechanical', 'event': 'approval_waiting', 'priority': 'approval', 'title': 'Verification – Diesel Issue by Ravi Patil', 'body': 'MH12 AB 1234 · 40 L', 'route': {'m': 'mechanical', 'p': 'approvals', 'id': 'VF-9', 'site': 'S1'}, 'site': 'S1', 'action': 'pending', 'created_at': '2026-10-14T04:40:00.000Z', 'read_at': null, 'archived_at': null},
        {'id': 'n2', 'module': 'hr', 'event': 'wf_leave', 'priority': 'urgent', 'title': 'Leave request – Rahul Jadhav (2 days) waits too long', 'body': 'From 15-10-2026 · step 1 of 2', 'route': {'m': 'hr', 'p': 'approvals', 'id': '41', 'site': 'S1'}, 'site': 'S1', 'action': 'pending', 'created_at': '2026-10-14T04:30:00.000Z', 'read_at': null, 'archived_at': null},
        {'id': 'n3', 'module': 'hr', 'event': 'doc_expiry', 'priority': 'reminder', 'title': 'Driving licence runs out on 20-12-2026', 'body': 'Attach the new one in Me → My documents.', 'route': {'m': 'hr', 'p': 'documents', 'site': 'S1'}, 'site': 'S1', 'action': null, 'created_at': '2026-10-13T09:10:00.000Z', 'read_at': '2026-10-13T10:00:00.000Z', 'archived_at': null},
        {'id': 'n4', 'module': 'portal', 'event': 'announcement', 'priority': 'announce', 'title': 'Safety week starts on Monday', 'body': 'Every site: toolbox talk at 9 AM.', 'route': {'m': 'portal', 'p': 'notifications'}, 'site': '', 'action': null, 'created_at': '2026-10-12T06:00:00.000Z', 'read_at': null, 'archived_at': null},
      ];

  testWidgets('(3.196.0, the one engine) registered at the sign-in; the Pending Action Centre on Home; a tap opens its exact place and only then it is read; the list: filters, search, read all, clear read keeps the work', (t) async {
    addTearDown(Notes.i.reset);
    final srv = FakeServer()..notes = notesOf();
    final s = await ready(t, srv);
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    final reg = srv.noteSent.where((x) => x['action'] == 'register').toList();
    expect(reg.length, 1, reason: 'the phone registered once at the sign-in');
    expect(RegExp(r'^[A-Za-z0-9_-]{16,80}$').hasMatch('${reg.first['install_id']}'), isTrue, reason: 'its own install id');
    expect([Notes.i.there, Notes.i.unread, Notes.i.pending], [true, 2, 1], reason: '(3.277.0) Vehicle is open: its own and Sketchline\'s – HR\'s two are in HR');
    // (the card is below the site's header: built, but out of sight until scrolled to)
    await t.ensureVisible(find.byKey(const Key('note-wait'), skipOffstage: false));
    await t.pump(const Duration(milliseconds: 300));
    await seen(t, find.byKey(const Key('note-wait')));
    expect(find.byKey(const Key('note-wait')), findsOneWidget, reason: 'the Pending Action Centre: 1 of Vehicle');
    expect(find.textContaining('Waiting for you · 1'), findsOneWidget);
    expect(find.byKey(const Key('note-wait-n2')), findsNothing, reason: '(3.277.0) HR\'s waits in HR');
    await tapK(t, 'note-wait-n1');
    await net(t);
    expect(find.byType(ApprovalsScreen), findsOneWidget, reason: 'Vehicle\'s Approvals at its site');
    final op = srv.noteSent.where((x) => x['action'] == 'opened').toList();
    expect([op.length, op.first['id']], [1, 'n1'], reason: 'read only after its place opened');
    // the list
    Navigator.of(t.element(find.byType(Scaffold).last)).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen())).ignore();
    await net(t);
    expect(find.byKey(const Key('note-n4'), skipOffstage: false), findsOneWidget, reason: 'Sketchline\'s own in every module');
    // (3.269.0) the work that waits first; the choices on top go by what it is about
    expect(t.getTopLeft(find.byKey(const Key('notes-act'))).dy < t.getTopLeft(find.byKey(const Key('note-n1'))).dy, isTrue);
    await tapK(t, 'notes-k-pay');
    await net(t);
    expect(find.byKey(const Key('note-n1')), findsNothing);
    await tapK(t, 'notes-k-all');
    await net(t);
    await t.tap(find.byKey(const Key('notes-find')));
    await settle(t, 400);
    await t.enterText(find.byKey(const Key('notes-q')), 'safety');
    await t.pump(const Duration(milliseconds: 500));
    await net(t);
    expect([find.byKey(const Key('note-n4')).evaluate().length, find.byKey(const Key('note-n1')).evaluate().length], [1, 0], reason: 'search');
    await t.enterText(find.byKey(const Key('notes-q')), '');
    await t.pump(const Duration(milliseconds: 500));
    await net(t);
    // (3.267.0) no menu of the page: held down – read; the work that waits is left
    await t.longPress(find.byKey(const Key('note-n1')));
    await settle(t, 600);
    await t.tap(find.byKey(const Key('note-do-read')).evaluate().isEmpty ? find.byKey(const Key('note-do-unread')) : find.byKey(const Key('note-do-read')));
    await net(t);
    expect(srv.noteSent.where((x) => x['action'] == 'read' || x['action'] == 'unread').last['ids'], ['n1']);
  });

  // (3.232.0) the Notification Centre: Notifications · History; (3.235.0 – his words: "Clear all ने सगळे जावे"; "action required asle tri te remove
  // hotana confirmation ghyawe ani ek ek notification remove krta yaw right side or left side la slide kel ki nighun jail") Clear on EVERY row – one
  // that asks for his action is asked first; a swipe left or right clears one; Clear all takes every one (asked first, saying how many ask for his
  // action); History keeps what was cleared, with when (no Clear there); the work itself is not touched
  testWidgets('(3.235.0) Notifications · History: Clear one (an action one asked first), swipe to clear, Clear all takes every one, History shows them with when they were cleared', (t) async {
    phone(t);
    addTearDown(Notes.i.reset);
    final srv = FakeServer()..notes = notesOf();
    final s = await ready(t, srv);
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    s.pickModule(null); // (3.277.0) the site home: every module's
    await net(t);
    Navigator.of(t.element(find.byType(Scaffold).last)).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen())).ignore();
    await net(t);
    Future<void> away(String id) async {
      await seen(t, find.byKey(Key('note-swipe-$id')));
      await settle(t, 300);
      await t.drag(find.byKey(Key('note-swipe-$id')), const Offset(-600, 0));
      await settle(t, 800);
    }

    // an ordinary one: cleared at once
    await away('n3');
    await net(t);
    expect(srv.noteSent.where((x) => x['action'] == 'clear').last, {'action': 'clear', 'by': 1, 'ids': ['n3']});
    expect(find.byKey(const Key('note-n3')), findsNothing);
    // one that asks for his action: asked first – "No" keeps it
    await away('n1');
    expect(find.text('Clear this notification?'), findsOneWidget);
    expect(find.textContaining('That work stays in Approvals and My tasks'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-no')));
    await settle(t, 600);
    expect(find.byKey(const Key('note-n1')), findsOneWidget, reason: 'Cancel: it stays');
    expect(srv.noteSent.where((x) => x['action'] == 'clear').length, 1);
    // a swipe to the left on an action one: asked, Yes – gone
    await away('n2');
    expect(find.text('Clear this notification?'), findsOneWidget);
    await t.tap(find.byKey(const Key('ask-yes')));
    await net(t);
    expect(find.byKey(const Key('note-n2')), findsNothing, reason: 'swiped away');
    expect(srv.noteSent.where((x) => x['action'] == 'clear').last, {'action': 'clear', 'by': 1, 'ids': ['n2']});
    expect(srv.notes!.firstWhere((n) => n['id'] == 'n2')['action'], 'pending', reason: 'the work itself is not touched');
    // (3.269.0) Clear all stands beside "Already read": what is read goes – never the work that waits
    expect(find.byKey(const Key('notes-read-do')), findsNothing, reason: 'nothing read stands there yet');
    await t.ensureVisible(find.byKey(const Key('notes-new-do')));
    await tapK(t, 'notes-new-do');
    await net(t);
    await settle(t, 3000);
    await t.ensureVisible(find.byKey(const Key('notes-read-do')));
    await tapK(t, 'notes-read-do');
    await net(t);
    expect(srv.notes!.where((n) => n['cleared_at'] == null).every((n) => n['read_at'] == null || n['action'] == 'pending'), isTrue);
    expect(find.byKey(const Key('notes-read-do')), findsNothing, reason: 'nothing read is left');
    await settle(t, 3000); // (the toast's time)
    // History: what he cleared, when; no Clear, no filters
    await t.ensureVisible(find.byKey(const Key('notes-history')));
    await t.tap(find.byKey(const Key('notes-history')));
    await net(t);
    expect(srv.noteSent.where((x) => x['action'] == 'list').last['filter'], 'history');
    expect(find.byKey(const Key('note-n3')), findsOneWidget);
    expect(find.byKey(const Key('note-n2'), skipOffstage: false), findsOneWidget, reason: 'the action one cleared is in History too');
    expect(find.byKey(const Key('note-cleared-n3')), findsOneWidget);
    expect(find.byKey(const Key('note-clear-n3')), findsNothing);
    expect(find.byKey(const Key('note-swipe-n3')), findsNothing, reason: 'no swipe in History');
    expect(find.byKey(const Key('notes-k-all')), findsNothing, reason: 'the choices are the list\'s');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s232_notes_history.png'));
    // back to Notifications
    await t.tap(find.byKey(const Key('hr-back')).last);
    await net(t);
    expect(srv.noteSent.where((x) => x['action'] == 'list').map((x) => x['filter']).toList().reversed.take(2), contains('all'), reason: 'beside it the work that waits is asked');
  }, tags: ['golden']);

  /* (3.197.0 – his brief "SKETCHLINE LION – URGENT PRODUCTION IMPROVEMENTS" §1) the set-up: one step at a time, only what this phone
   * still needs; back from Android's page it is read again and moves on by itself; nothing Android does not let the app read is ever
   * "checked"; the test counts only when it REACHED this phone; the Health Centre is the Super Admin's only – and never "Verified" for the
   * lock screen, the sound only with the ringer and the volume read. */
  testWidgets('(3.197.0) the set-up: one step at a time, only what is needed, moves on by itself; the test must reach this phone; lock screen and sound never shown as fine when not read', (t) async {
    phone(t);
    addTearDown(Notes.i.reset);
    final kit = _NoteKitFake();
    final was = NoteKit.kit;
    NoteKit.kit = kit;
    Notes.i.kit = kit;
    addTearDown(() {
      NoteKit.kit = was;
      Notes.i.kit = was;
    });
    final srv = FakeServer()..notes = notesOf();
    final tok = Notes.i.token;
    Notes.i.token = () async => 'fcm-rig-token-of-this-phone'; // (3.198.0 patch) the test is offered only when the Portal has THIS phone's address
    addTearDown(() => Notes.i.token = tok);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('ns-page')), findsOneWidget, reason: 'the set-up comes once after the sign-in – something is to do');
    expect(find.textContaining('Step 1 of 3'), findsOneWidget, reason: 'notifications allowed and the types on: not asked – battery, auto-start, test');
    expect(find.byKey(const Key('ns-perm')), findsNothing);
    expect(find.byKey(const Key('ns-battery')), findsOneWidget, reason: 'a Xiaomi with the battery saver on the app');
    expect(find.descendant(of: find.byKey(const Key('ns-state-battery')), matching: find.text('Not yet')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_note_setup.png'));
    await tapK(t, 'ns-go-battery');
    await settle(t, 300);
    expect(kit.opened, ['battery'], reason: 'Android\'s own page – nothing switched by the app');
    // he allowed it there and came back: read again – done – the next step by itself
    kit.batteryFree = true;
    for (final st in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await t.pump();
    await t.pump();
    expect(find.descendant(of: find.byKey(const Key('ns-state-battery')), matching: find.textContaining('checked on this phone')), findsOneWidget);
    await settle(t, 900);
    expect(find.byKey(const Key('ns-maker')), findsOneWidget, reason: 'moved on by itself');
    expect(find.descendant(of: find.byKey(const Key('ns-state-maker')), matching: find.textContaining('does not let the app check')), findsOneWidget, reason: 'auto-start is never "checked"');
    await tapK(t, 'ns-go-maker');
    await settle(t, 300);
    expect(kit.opened.last, 'autostart');
    await tapK(t, 'ns-next-maker');
    await settle(t, 300);
    // the test: sent; it counts only when it reached THIS phone
    expect(find.byKey(const Key('ns-test')), findsOneWidget);
    await tapK(t, 'ns-go-test');
    await net(t);
    expect(srv.noteSent.where((x) => x['action'] == 'test').length, 1);
    expect(find.descendant(of: find.byKey(const Key('ns-state-test')), matching: find.textContaining('Google accepted it at')), findsOneWidget, reason: 'accepted by Google – not "received" until this phone reports it');
    expect(find.byKey(const Key('ns-go-test')).hitTestable(), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('ns-go-test'))).onPressed, isNull, reason: 'no second test while it waits for the phone');
    Notes.i.arrived.value = 'n-test-1'; // (core/push_fcm.dart note: Firebase brought it to this phone)
    await t.pump();
    expect(find.descendant(of: find.byKey(const Key('ns-state-test')), matching: find.textContaining('Received on this phone in')), findsOneWidget);
    await tapK(t, 'ns-next-test');
    await settle(t, 300);
    expect(find.byKey(const Key('ns-finish')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ns-sum-maker')), matching: find.textContaining('does not let the app check')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ns-sum-battery')), matching: find.textContaining('checked on this phone')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_note_setup_done.png'));
    await tapK(t, 'ns-done');
    await net(t);
    expect(await s.api.keep.read(kNoteSetupDone), '1');
    expect((await s.api.keep.read('note_setup_passed') ?? '').split(',').toSet(), {'battery', 'maker'}, reason: 'kept on the phone – not asked again');
    // (3.197.0 – "notification setting as app madhe kuthe nahi disnar") Me has no notification-settings row – also for the Super Admin
    await t.tap(find.byKey(const Key('tab-me')));
    await net(t);
    expect(find.byKey(const Key('me-notes'), skipOffstage: false), findsOneWidget, reason: 'the list of notifications stays');
    expect(find.byKey(const Key('me-note-health'), skipOffstage: false), findsNothing);
    expect(find.text('Notification settings', skipOffstage: false), findsNothing);
    // (the Health Centre's screen has no way in from the app; its words stay correct: the lock screen never "Verified")
    Navigator.of(t.element(find.byType(Scaffold).last)).push(MaterialPageRoute<void>(builder: (_) => const NoteHealthScreen())).ignore();
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('nh-lock')), matching: find.textContaining('Verified')), findsNothing, reason: 'the phone\'s lock-screen setting is not readable');
    kit
      ..ringer = 2
      ..vol = 5;
    await tapK(t, 'nh-refresh');
    await net(t);
    expect(find.descendant(of: find.byKey(const Key('nh-sound')), matching: find.textContaining('Verified')), findsOneWidget, reason: 'the channel rings, the ringer normal, the volume above 0');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_note_health.png'));
  }, tags: ['golden']);

  testWidgets('(3.197.0) after the set-up: nothing is shown again while all is on; a REQUIRED setting switched off later → only its own reminder, its own page; no notification settings in the app', (t) async {
    phone(t);
    addTearDown(Notes.i.reset);
    final kit = _NoteKitFake()..batteryFree = true;
    final was = NoteKit.kit;
    NoteKit.kit = kit;
    Notes.i.kit = kit;
    addTearDown(() {
      NoteKit.kit = was;
      Notes.i.kit = was;
    });
    final srv = FakeServer()..notes = notesOf();
    final s = await ready(t, srv);
    await s.api.keep.write(kNoteSetupDone, '1');
    kit.urgentImp = 0; // he switched "Urgent actions" off in Android's settings
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('ns-page')), findsNothing, reason: 'the set-up is not shown again');
    expect(find.byKey(const Key('note-perm-off-types')), findsOneWidget, reason: 'only the reminder of the one that went off');
    await t.tap(find.byKey(const Key('note-perm-open')));
    await settle(t, 300);
    expect(kit.opened, ['channel:sl_urgent'], reason: 'its own page');
    // the Notification Centre's menu: "Set up notifications" for everybody, the technical page only for the Super Admin
    Navigator.of(t.element(find.byType(Scaffold).last)).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen())).ignore();
    await net(t);
    expect(find.byKey(const Key('notes-setup')), findsNothing, reason: 'no notification settings in the app');
    expect(find.byKey(const Key('notes-health')), findsNothing);
  });

  testWidgets('(3.197.0) a phone with nothing to set (all allowed, a maker that does not stop apps): the set-up is not shown at all', (t) async {
    phone(t);
    addTearDown(Notes.i.reset);
    final kit = _NoteKitPlain();
    final was = NoteKit.kit;
    NoteKit.kit = kit;
    Notes.i.kit = kit;
    addTearDown(() {
      NoteKit.kit = was;
      Notes.i.kit = was;
    });
    final srv = FakeServer()..notes = notesOf();
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('ns-page')), findsNothing);
    expect(await s.api.keep.read(kNoteSetupDone), '1', reason: 'done – nothing to do on this phone');
  });

  testWidgets('(3.196.0) the Notification Centre – a picture', (t) async {
    phone(t);
    addTearDown(Notes.i.reset);
    final srv = FakeServer()..notes = notesOf();
    final s = await ready(t, srv);
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    Navigator.of(t.element(find.byType(Scaffold).last)).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen())).ignore();
    await net(t);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/9z_notes_center.png'));
  }, tags: ['golden']);

  testWidgets('(3.196.0) the version rule: required and offered by Google Play → "Update required" (Back does not leave it); required but not on Google Play yet → never locked; the move to Google Play only when switched on, at most once in its hours', (t) async {
    addTearDown(Notes.i.reset);
    final play = _NotePlay(), wasKit = pu.PlayKit.kit, wasOn = pu.onPlay;
    pu.PlayKit.kit = play;
    pu.onPlay = () => true;
    addTearDown(() {
      pu.PlayKit.kit = wasKit;
      pu.onPlay = wasOn;
    });
    final srv = FakeServer()
      ..notes = []
      ..noteConfig = {'update': 'required', 'latest_code': 100012, 'message': ''};
    var s = await ready(t, srv);
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('update-required')), findsOneWidget, reason: 'Google Play offers it to this phone: Update required');
    expect(play.asked, greaterThanOrEqualTo(1), reason: 'Google\'s own immediate flow was started');
    await t.binding.handlePopRoute();
    await settle(t, 600);
    expect(find.byKey(const Key('update-required')), findsOneWidget, reason: 'Back does not leave it');
    // not on Google Play for this phone yet: never locked
    Notes.i.reset();
    play.there = false;
    final srv2 = FakeServer()
      ..notes = []
      ..noteConfig = {'update': 'required', 'latest_code': 100012};
    s = await ready(t, srv2);
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.byKey(const Key('update-required')), findsNothing, reason: 'in review / not in his country yet: nobody is locked out');
    // the move to Google Play: switched on, a phone not from Google Play – once in its hours
    Notes.i.reset();
    final srv3 = FakeServer()
      ..notes = []
      ..noteConfig = {'update': 'none', 'migration': {'title': 'Sketchline Lion is now on Google Play', 'message': 'Switch to the official Play Store version.', 'every_hours': 24, 'url': 'https://play.google.com/store/apps/details?id=si.sketchline.lion'}};
    s = await ready(t, srv3);
    await s.api.keep.write(kNoteSetupDone, '1');
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    expect(find.text('Sketchline Lion is now on Google Play'), findsOneWidget);
    await t.tap(find.text('Remind me later'));
    await net(t);
    await t.runAsync(() => Notes.i.rule(s.api, 0)); // the rule read again (an opening later): not shown again within its hours
    await net(t);
    expect(find.text('Sketchline Lion is now on Google Play'), findsNothing, reason: 'not again within its 24 hours');
  });

  test('(3.196.0) a pressed notification of the one engine knows its exact place; Android\'s installer → where the app came from', () {
    final tp = PushTap.ofData({'t': 'n', 'nid': 'a1b2', 'm': 'hr', 'p': 'leave', 'id': 'L77', 'site': 'S1', 'ev': 'wf_leave'})!;
    expect([tp.t, tp.nid, tp.m, tp.p, tp.id, tp.site, tp.ev], ['n', 'a1b2', 'hr', 'leave', 'L77', 'S1', 'wf_leave']);
    final back = PushTap.of(PushTap.payloadOf({'t': 'n', 'nid': 'a1b2', 'm': 'hr', 'p': 'leave', 'id': 'L77', 'site': 'S1'}))!;
    expect([back.t, back.nid, back.m, back.p], ['n', 'a1b2', 'hr', 'leave']);
    expect(PushTap.ofData({'t': 'cr', 'id': 'x'}), isNull);
    expect(installSource('com.android.vending', 'si.sketchline.lion'), 'play');
    expect(installSource('', 'in.rachana.rcl.rcl_mobile'), 'apk');
    expect(installSource('com.google.android.packageinstaller', 'si.sketchline.lion'), 'apk');
    expect(installSource('com.sec.android.app.samsungapps', 'si.sketchline.lion'), 'other');
    expect(installSource('', 'si.sketchline.lion'), 'unknown');
    expect(kNoteChannels.map((c) => c.$1).toList(), ['sl_urgent', 'sl_approvals', 'sl_tasks', 'sl_reminders', 'sl_general', 'sl_announce'], reason: 'the same channels as the Portal\'s engine');
  });

  // (3.203.0 – his brief "Android Compatibility आणि Skeleton Loading") THE SKELETON on a real screen: the first load shows the shape of
  // the list (no spinner, "Loading" for TalkBack); the data takes its place; a refresh keeps the rows while it asks again; a failure
  // shows the error with no bones left.
  testWidgets('(3.203.0) skeleton: first load – the list\'s shape, no spinner; refresh keeps the rows; a failure – the error, no bones', (t) async {
    phone(t);
    final sem = t.ensureSemantics();
    final srv = FakeServer()..perms['Vehicle Expenses'] = 'Edit';
    srv.vexp.addAll([
      {'id': 'VX-000001', 'date': '2026-10-05', 'no': 'MH-25-AJ-2169', 'kind': 'Toll', 'place': 'Khalapur toll', 'amount': 320, 'paidBy': 'FASTag', 'ref': '', 'txn': 'TX-1', 'source': 'Statement', 'remark': ''},
      {'id': 'VX-000002', 'date': '2026-10-09', 'no': 'MH-25-AJ-2169', 'kind': 'Parking', 'place': 'Phoenix Mall', 'amount': 80, 'paidBy': 'Cash', 'ref': '', 'txn': '', 'source': 'Hand', 'remark': ''}
    ]);
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    srv.holds['getVexp'] = Completer<void>();
    openVexp(t.element(find.byType(Scaffold).first));
    await settle(t, 700);
    expect(find.byType(Skeleton), findsOneWidget, reason: 'the shape of the list while nothing has come yet');
    expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'no spinner in the middle of an empty page');
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s203_skeleton_list.png'));
    srv.holds.remove('getVexp')!.complete();
    await net(t);
    expect(find.byType(Skeleton), findsNothing);
    expect(find.byKey(const Key('vx-VX-000002')), findsOneWidget);
    // a refresh (pull down): the rows stay on the screen while it asks again – no bones over them
    srv.holds['getVexp'] = Completer<void>();
    t.state<RefreshIndicatorState>(find.byType(RefreshIndicator).first).show().ignore();
    await settle(t, 700);
    expect(srv.calls.where((c) => c == 'mech:getVexp').length, 2);
    expect(find.byKey(const Key('vx-VX-000002')), findsOneWidget, reason: 'the data is kept while it refreshes');
    expect(find.byType(Skeleton), findsNothing);
    srv.holds.remove('getVexp')!.complete();
    await net(t);
    // the screen again, its first answer an error: the error, no bones left
    Navigator.of(t.element(find.byKey(const Key('vx-list')))).pop();
    await net(t);
    srv.failOnce['getVexp'] = 'The server could not answer – try again.';
    openVexp(t.element(find.byType(Scaffold).first));
    await net(t);
    expect(find.byType(Skeleton), findsNothing);
    expect(find.textContaining('could not answer'), findsWidgets);
    sem.dispose();
  }, tags: ['golden']);
}

// (3.170.0) a Mess card as HR gives it (made-up)
const Map<String, dynamic> CARD = {'site': 'S1', 'now': '2026-10-14T05:00:00Z', 'messes': [{'name': 'VTR Camp Mess', 'lat': 18.5203, 'lng': 73.8567, 'radius_m': 100, 'meal': {'meal': 'lunch', 'from': '12:00', 'to': '14:30', 'now': true}, 'dishes': ['Dal tadka, Rice']}]};

/// The face screens without a camera: what he would have shown.
class _FakeFace extends FaceKit {
  final jpg = Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 48)));
  bool agree = true, blink = true;
  int enrols = 0, checks = 0;
  Map<String, dynamic>? words; // (3.134.0) the consent words the screen was given
  @override
  Future<Map<String, Uint8List>?> enrol(BuildContext context, {Map<String, dynamic>? words}) async {
    enrols++;
    this.words = words;
    return agree ? {for (final p in ['front', 'left', 'right', 'up', 'down']) p: jpg} : null;
  }

  @override
  Future<Uint8List?> check(BuildContext context, {String stamp = ''}) async {
    checks++;
    return blink ? jpg : null;
  }



}

class _NoteKitFake extends NoteKit {
  final opened = <String>[];
  bool notifications = true, batteryFree = false;
  int? ringer, vol;
  int urgentImp = 4;
  @override
  Future<NoteHealth> health() async => NoteHealth({
        'notifications': notifications, 'battery_free': batteryFree, 'bg_restricted': false, 'dnd': 1, 'maker': 'Xiaomi', 'model': 'Redmi Note 12', 'sdk': 34, 'release': '14',
        'package': 'si.sketchline.lion', 'installer': 'com.android.vending', 'ringer': ringer, 'notif_vol': vol,
        'channels': {for (final c in kNoteChannels) c.$1: {'importance': c.$1 == 'sl_announce' ? 2 : (c.$1 == 'sl_urgent' ? urgentImp : 4), 'sound': true, 'vibrate': true, 'lock': 0}},
      });
  @override
  Future<bool> open(String what) async {
    opened.add(what);
    return true;
  }
}

class _NoteKitPlain extends NoteKit {
  @override
  Future<NoteHealth> health() async => NoteHealth({
        'notifications': true, 'battery_free': false, 'bg_restricted': false, 'dnd': 1, 'maker': 'Google', 'model': 'Pixel 8', 'sdk': 35, 'release': '15', 'package': 'si.sketchline.lion', 'installer': '',
        'channels': {for (final c in kNoteChannels) c.$1: {'importance': 4, 'sound': true, 'vibrate': true, 'lock': 0}},
      });
}

class _NotePlay extends pu.PlayKit {
  bool there = true;
  int asked = 0;
  @override
  Future<({bool there, bool immediate, int code})> lookNow() async => (there: there, immediate: there, code: 100012);
  @override
  Future<bool> immediate() async {
    asked++;
    return false; // he pressed "Cancel" on Google's screen
  }
  @override
  Future<bool> openStore() async => true;
}
