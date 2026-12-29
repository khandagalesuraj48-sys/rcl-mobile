// (3.259.0 – his words of 27-12-2026: "diesel issue krtana … photo kadhle ki app sakr band hote prt chalu hote number plate photo baki ch photo … as problem konala yeu naye") every photo is taken by the app's OWN camera –
// the app never waits behind the phone's Camera app: taken, shown, used or taken again; closed; a camera that cannot be opened here = the phone's Camera app as before; sideways; its size. And why the phone closed the app.
import 'dart:async';
import 'dart:io';
import 'dart:math' show Point;
import 'dart:typed_data';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart' as pick;
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:rcl_mobile/core/api.dart' show MemoryKeep;
import 'package:rcl_mobile/core/exit_note.dart';
import 'package:rcl_mobile/core/photo.dart';

import 'screens_test.dart' show loadFonts;

/// a phone's camera: 1920 × 1080 upright (1080 wide), its left half red and its right half blue
class FakeCam extends CameraPlatform with MockPlatformInterfaceMixin {
  FakeCam(this.dir);
  final Directory dir;
  bool none = false, broken = false, shotFails = false, silent = false;
  int opened = 0, closed = 0, shots = 0, n = 0;
  final asked = <ResolutionPreset?>[], zooms = <double>[], lights = <FlashMode>[];
  Point<double>? focus;
  Set<ResolutionPreset> cannot = {};
  final _init = StreamController<CameraInitializedEvent>.broadcast(), _err = StreamController<CameraErrorEvent>.broadcast();

  @override
  Future<List<CameraDescription>> availableCameras() async => none ? [] : const [CameraDescription(name: 'front', lensDirection: CameraLensDirection.front, sensorOrientation: 270), CameraDescription(name: 'back', lensDirection: CameraLensDirection.back, sensorOrientation: 90)];
  @override
  Future<int> createCameraWithSettings(CameraDescription c, MediaSettings m) async {
    asked.add(m.resolutionPreset);
    if (broken || cannot.contains(m.resolutionPreset)) throw CameraException('cameraNotReadable', 'in use');
    expectSync(c.lensDirection, CameraLensDirection.back);
    expectSync(m.enableAudio, isFalse, reason: 'the microphone is never asked for a photo');
    opened++;
    return ++n;
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int id) => _init.stream.where((e) => e.cameraId == id);
  @override
  Future<void> initializeCamera(int id, {ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown}) async {
    if (!silent) scheduleMicrotask(() => _init.add(CameraInitializedEvent(id, 1920, 1080, ExposureMode.auto, true, FocusMode.auto, true)));
  }
  @override
  Stream<CameraErrorEvent> onCameraError(int id) => _err.stream;
  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() => const Stream.empty();
  @override
  Future<void> lockCaptureOrientation(int id, DeviceOrientation o) async {}
  @override
  Future<double> getMinZoomLevel(int id) async => 1;
  @override
  Future<double> getMaxZoomLevel(int id) async => 10;
  @override
  Future<void> setZoomLevel(int id, double z) async => zooms.add(z);
  @override
  Future<void> setFlashMode(int id, FlashMode m) async => lights.add(m);
  @override
  Future<void> setFocusPoint(int id, Point<double>? p) async => focus = p;
  @override
  Future<void> setExposurePoint(int id, Point<double>? p) async {}
  @override
  Widget buildPreview(int id) => const ColoredBox(color: Color(0xFF50606A));
  @override
  Future<void> dispose(int id) async => closed++;
  @override
  Future<XFile> takePicture(int id) async {
    if (shotFails) throw CameraException('captureFailure', 'no');
    shots++;
    final f = File('${dir.path}/cam$shots.jpg')..writeAsBytesSync(photo(1080, 1920));
    return XFile(f.path);
  }
}

Uint8List photo(int w, int h) {
  final im = img.Image(width: w, height: h);
  img.fillRect(im, x1: 0, y1: 0, x2: w ~/ 2 - 1, y2: h - 1, color: img.ColorRgb8(220, 20, 20));
  img.fillRect(im, x1: w ~/ 2, y1: 0, x2: w - 1, y2: h - 1, color: img.ColorRgb8(20, 20, 220));
  return Uint8List.fromList(img.encodeJpg(im, quality: 90));
}

/// the phone's own Camera app
class FakePick extends pick.ImagePickerPlatform with MockPlatformInterfaceMixin {
  int asked = 0;
  @override
  Future<pick.XFile?> getImageFromSource({required pick.ImageSource source, pick.ImagePickerOptions options = const pick.ImagePickerOptions()}) async {
    expectSync(source, pick.ImageSource.camera);
    asked++;
    return pick.XFile('/phone/camera.jpg');
  }
}

void main() {
  setUpAll(loadFonts);
  late FakeCam cam;
  late FakePick app;
  late Directory dir;
  final nav = GlobalKey<NavigatorState>();
  XFile? got;
  Object? why;
  var ended = false;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('sl_cam');
    cam = FakeCam(dir);
    app = FakePick();
    CameraPlatform.instance = cam;
    pick.ImagePickerPlatform.instance = app;
    cameraPlace = () => nav.currentState;
    ownCamera = () => true;
    photoCompute = <M, R>(f, m, {String? debugLabel}) async => f(m);
    got = null;
    why = null;
    ended = false;
  });
  tearDown(() {
    cameraPlace = () => null;
    ownCamera = () => Platform.isAndroid;
    dir.deleteSync(recursive: true);
  });

  Future<void> wait(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// the form he was typing in is under the camera
  Future<void> ask(WidgetTester t, {int side = 1600, String title = 'Vehicle + driver', bool as = false, Size size = const Size(1080, 2340)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(navigatorKey: nav, debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Poppins'), home: const Scaffold(body: Center(child: TextField(key: Key('typed'))))));
    await t.enterText(find.byKey(const Key('typed')), '120 litres');
    got = null;
    why = null;
    ended = false;
    unawaited(() async {
      try {
        got = await shootPhoto(side: side, title: title, as: as);
      } catch (e) {
        why = e;
      }
      ended = true;
    }());
    await wait(t);
  }

  Future<void> press(WidgetTester t, String k) async {
    await t.tap(find.byKey(Key(k)));
    await wait(t);
    for (var i = 0; k == 'pc-use' && !ended && i < 80; i++) {
      await wait(t); // (the photo is made smaller)
    }
  }

  testWidgets('taken inside the app, shown, used – what was typed is still there, the Camera app is never opened', (t) async {
    await ask(t);
    expect(find.byKey(const Key('photo-cam')), findsOneWidget);
    expect(find.text('Vehicle + driver'), findsOneWidget);
    expect(ended, isFalse);
    await press(t, 'pc-shutter');
    expect(find.byKey(const Key('pc-shot')), findsOneWidget);
    expect(ended, isFalse, reason: 'shown first');
    await press(t, 'pc-use');
    expect([ended, why, app.asked, cam.shots], [true, null, 0, 1]);
    expect(find.byKey(const Key('photo-cam')), findsNothing);
    expect(find.text('120 litres'), findsOneWidget);
    expect([cam.opened, cam.closed], [1, 1], reason: 'the camera is given back');
    final im = img.decodeJpg((await t.runAsync(() => got!.readAsBytes()))!)!;
    expect([im.width, im.height], [900, 1600]);
    expect(im.getPixel(100, 800).r, greaterThan(150));
    expect(im.getPixel(800, 800).b, greaterThan(150));
  });

  testWidgets('taken again: only the second photo is given, the first one is not kept', (t) async {
    await ask(t);
    await press(t, 'pc-shutter');
    await press(t, 'pc-again');
    expect(find.byKey(const Key('pc-shot')), findsNothing);
    expect(File('${dir.path}/cam1.jpg').existsSync(), isFalse);
    await press(t, 'pc-shutter');
    await press(t, 'pc-use');
    expect([cam.shots, cam.opened, got != null], [2, 1, true]);
  });

  testWidgets('✕ and Back: no photo, the form as it was – and never two pages closed', (t) async {
    await ask(t);
    await t.tap(find.byKey(const Key('pc-close')));
    await t.tap(find.byKey(const Key('pc-close')), warnIfMissed: false);
    await wait(t);
    expect([ended, got, why, app.asked], [true, null, null, 0]);
    expect(find.text('120 litres'), findsOneWidget, reason: 'the form is still open');
    await ask(t);
    await t.binding.handlePopRoute();
    await wait(t);
    expect([ended, got, find.byKey(const Key('photo-cam')).evaluate().length], [true, null, 0]);
  });

  testWidgets('a camera that cannot be opened inside the app: the phone\'s Camera app, as before', (t) async {
    cam.broken = true;
    await ask(t);
    await wait(t);
    expect([ended, got?.path, app.asked, why], [true, '/phone/camera.jpg', 1, null]);
    expect(find.text('120 litres'), findsOneWidget);
    cam
      ..broken = false
      ..none = true;
    await ask(t);
    expect([ended, app.asked], [true, 2], reason: 'no camera found here');
    cam
      ..none = false
      ..shotFails = true;
    await ask(t);
    await press(t, 'pc-shutter');
    expect([ended, app.asked], [true, 3], reason: 'the photo itself failed');
  });

  testWidgets('a paper: the bigger picture; a phone that has none takes the next one', (t) async {
    cam.cannot = {ResolutionPreset.ultraHigh};
    await ask(t, side: 2000, title: 'Bill copy');
    expect(cam.asked, [ResolutionPreset.ultraHigh, ResolutionPreset.veryHigh]);
    expect(find.byKey(const Key('pc-view')), findsOneWidget);
    expect(find.byKey(const Key('pc-shutter')), findsOneWidget);
    await press(t, 'pc-shutter');
    await press(t, 'pc-use');
    expect([got != null, app.asked], [true, 0]);
  });

  testWidgets('a camera that never answers: not waited for for ever – the phone\'s Camera app', (t) async {
    cam.silent = true;
    await ask(t);
    expect(ended, isFalse);
    for (var i = 0; i < 5 && !ended; i++) {
      await t.pump(const Duration(seconds: 4));
      await wait(t);
    }
    expect([ended, app.asked, cam.asked.length], [true, 1, 1]);
    expect(find.byKey(const Key('photo-cam')), findsNothing);
  });

  testWidgets('another app in front (a call): the camera is given back and opened again; the photo taken already stays', (t) async {
    await ask(t);
    void state(List<AppLifecycleState> l) => l.forEach(t.binding.handleAppLifecycleStateChanged);
    const out = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused], back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];
    state(out);
    await wait(t);
    expect([cam.opened, cam.closed], [1, 1]);
    state(back);
    await wait(t);
    expect([cam.opened, cam.closed], [2, 1]);
    await press(t, 'pc-shutter');
    state(out);
    await wait(t);
    state(back);
    await wait(t);
    expect(find.byKey(const Key('pc-shot')), findsOneWidget, reason: 'his photo is still there');
    await press(t, 'pc-use');
    expect([ended, got != null, app.asked], [true, true, 0]);
  });

  testWidgets('the light and the focus', (t) async {
    await ask(t);
    await press(t, 'pc-light');
    expect(cam.lights, [FlashMode.torch]);
    await t.tap(find.byKey(const Key('pc-view')));
    await wait(t);
    expect(cam.focus!.x, closeTo(.5, .02));
    await press(t, 'pc-shutter');
    expect(cam.lights.last, FlashMode.off, reason: 'the light goes off with the photo');
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a small phone and an unfolded one: nothing over the edge', (t) async {
    for (final s in const [Size(960, 1704), Size(840, 1960), Size(2208, 1840), Size(3000, 2000)]) {
      await ask(t, size: s, title: 'Vehicle + driver – MH-00-XX-0000 – the long name of a machinery');
      expect(t.takeException(), isNull, reason: '$s');
      await press(t, 'pc-shutter');
      expect(t.takeException(), isNull, reason: '$s shown');
      await press(t, 'pc-use');
    }
  });

  testWidgets('pictures', (t) async {
    await ask(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s259_camera.png'));
    await press(t, 'pc-shutter');
    await t.runAsync(() => precacheImage(ResizeImage(FileImage(File('${dir.path}/cam1.jpg')), width: 1280), nav.currentContext!));
    await wait(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s259_camera_photo.png'));
  }, tags: 'golden');

  testWidgets('the photo is turned to stand as he saw it, and never made bigger', (t) async {
    await t.runAsync(() async {
      final raw = photo(400, 800);
      final up = img.decodeJpg(await fitJpg(raw, side: 1600))!;
      expect([up.width, up.height], [400, 800]);
      // held with its top to the left (90): what was the right of the upright picture is his bottom … a wide picture
      final wide = img.decodeJpg(await fitJpg(raw, side: 1600, turn: 90))!;
      expect([wide.width, wide.height], [800, 400]);
      final red90 = wide.getPixel(400, 50).r > wide.getPixel(400, 350).r;
      final other = img.decodeJpg(await fitJpg(raw, side: 1600, turn: 270))!;
      expect(other.getPixel(400, 50).r > other.getPixel(400, 350).r, !red90, reason: 'the other way round for the other side');
      final small = img.decodeJpg(await fitJpg(photo(1500, 3000), side: 2000))!;
      expect([small.width, small.height], [1000, 2000]);
    });
  });

  test('no page takes a photo with the phone\'s Camera app by itself', () {
    final bad = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart') && !f.path.endsWith('core/photo.dart') && RegExp(r'ImageSource\.camera').hasMatch(f.readAsStringSync())) f.path
    ];
    expect(bad, isEmpty, reason: 'use shootPhoto (core/photo.dart)');
  });

  group('why the phone closed the app', () {
    final now = DateTime(2026, 12, 27, 10, 30);
    Map x(String why, Duration ago, {int imp = 400}) => {'why': why, 'at': now.subtract(ago).millisecondsSinceEpoch, 'imp': imp, 'status': 0, 'mb': 310, 'words': '', 'ram': 5700, 'free': 420};
    test('a crash, and an app that was closed and opened again at once, are told; the rest is not', () {
      expect(ExitNote.words([], now, 0).msg, '');
      expect(ExitNote.words([x('low memory', const Duration(hours: 5))], now, 0).msg, '', reason: 'nobody was using it');
      expect(ExitNote.words([x('closed by the person', const Duration(seconds: 20))], now, 0).msg, '');
      final m = ExitNote.words([x('low memory', const Duration(seconds: 20))], now, 0);
      expect(m.msg, 'The phone closed the app: low memory');
      expect(m.detail, allOf(contains('310 MB'), contains('phone 5700 MB, free now 420 MB')));
      expect(ExitNote.words([x('closed by the person', const Duration(minutes: 1)), x('native crash', const Duration(hours: 3))], now, 0).msg, contains('native crash'));
      expect(ExitNote.words([x('crash', const Duration(hours: 3))], now, now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch).msg, '', reason: 'told already');
      expect(ExitNote.words([x('crash', const Duration(days: 9))], now, 0).msg, '', reason: 'old');
    });
    test('told once', () async {
      final keep = MemoryKeep(), said = <String>[];
      ExitNote.last = () async => [x('crash', const Duration(minutes: 1))];
      ExitNote.again();
      await ExitNote.check(keep, (m, _) => said.add(m), now: now);
      await ExitNote.check(keep, (m, _) => said.add(m), now: now);
      ExitNote.again();
      await ExitNote.check(keep, (m, _) => said.add(m), now: now.add(const Duration(minutes: 5)));
      expect(said.length, 1);
      ExitNote.last = () async => throw StateError('an older Android');
      ExitNote.again();
      await ExitNote.check(keep, (m, _) => said.add(m), now: now);
      expect(said.length, 1);
    });
  });
}
