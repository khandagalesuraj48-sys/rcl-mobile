/* (3.259.0, 27-12-2026 – his words: "urgent fix haway diesel issue krtana … photo kadhle ki app sakr band hote prt chalu hote number plate photo baki ch photo … as problem konala yeu naye") THE APP'S OWN CAMERA FOR
 * EVERY PHOTO. Until now only the meter and the dispenser were photographed inside the app (scan.dart); the number plate, the vehicle, the register, a bill, a paper … opened the PHONE'S Camera app: ours then waited
 * behind it, and a phone short of memory (or one that takes a "only this time" permission back) closes an app that waits – he came back to an app starting from the beginning, the entry half typed.
 * Here the app never leaves the screen, so the phone has no reason to close it.
 *   – the round button takes the photo; it is shown: "Use photo" / "Take again"; ✕ or Back = no photo (as in the phone's Camera app);
 *   – a touch on the picture focuses there, two fingers zoom, the light for the night;
 *   – the phone held sideways: the photo stands as he saw it (the accelerometer – scan_rules.dart);
 *   – a camera that cannot be opened here: [Shot.failed] – the phone's Camera app, as before (core/photo.dart shootPhoto). */
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/pop_hold.dart';
import '../core/lang.dart' show Lang;
import '../core/scan_rules.dart' show turnOf;
import '../ui/t.dart';
import '../ui/theme.dart';

/// What the camera gives back: the photo's file and how the phone was held; [failed] = it could not be opened here.
class Shot {
  const Shot(this.path, this.turn) : failed = false;
  const Shot.failed()
      : path = '',
        turn = 0,
        failed = true;
  final String path;
  final int turn;
  final bool failed;
}

String _w(String en, String mr, String hi) => switch (Lang.i.code) { 'mr' => mr, 'hi' => hi, _ => en };

class PhotoCam extends StatefulWidget {
  const PhotoCam({super.key, required this.title, this.big = false});
  final String title;

  /// a paper / a bill (small letters): the camera's bigger picture
  final bool big;
  @override
  State<PhotoCam> createState() => _PhotoCamState();
}

class _PhotoCamState extends State<PhotoCam> with WidgetsBindingObserver, PopHold {
  CameraController? cam;
  bool opening = false, taking = false, torch = false, away = false, gone = false;
  String shot = '';
  int turn = 0, shotTurn = 0;
  double zoom = 1, zoomMin = 1, zoomMax = 1, _from = 1;
  Offset? spot;
  Timer? _spot;
  StreamSubscription<AccelerometerEvent>? tilt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]); // (this page stays upright on the phone, as a camera's)
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        tilt = accelerometerEventStream().listen((e) => turn = turnOf(e.x, e.y, turn), onError: (_) {/* no accelerometer: upright */});
      } catch (_) {/* no accelerometer: upright */}
    }
    _open();
  }

  /// this page closes ONCE – a second press, or a camera that fails while it closes, never closes the page under it
  void _leave([Shot? s]) {
    if (gone || !mounted) return;
    gone = true;
    Navigator.of(context).pop(s);
  }

  Future<void> _open() async {
    if (opening || cam != null || gone) return;
    opening = true;
    CameraController? c;
    try {
      await _closing;
      final all = await availableCameras();
      final l = all.firstWhere((x) => x.lensDirection == CameraLensDirection.back, orElse: () => all.first);
      Object? why;
      for (final p in widget.big ? const [ResolutionPreset.ultraHigh, ResolutionPreset.veryHigh, ResolutionPreset.high] : const [ResolutionPreset.veryHigh, ResolutionPreset.high]) {
        c = CameraController(l, p, enableAudio: false);
        try {
          await c.initialize().timeout(const Duration(seconds: 10));
          why = null;
          break;
        } catch (e) {
          why = e;
          await _free(c); // (one camera at a time: the next is opened only when this one is let go)
          c = null;
          if (e is TimeoutException) break; // (it does not answer at all: not asked again at another size)
        }
      }
      if (why != null || c == null) throw why ?? StateError('none');
      if (!mounted || away) {
        await _free(c);
        return;
      }
      try {
        await c.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (_) {/* the photo keeps the phone's way up */}
      try {
        zoomMin = await c.getMinZoomLevel();
        zoomMax = math.min(await c.getMaxZoomLevel(), 8);
        zoom = zoomMin > 1 ? zoomMin : 1;
      } catch (_) {/* no zoom */}
      if (!mounted || away) {
        await _free(c);
        return;
      }
      setState(() => cam = c);
    } catch (_) {
      if (!away) _leave(const Shot.failed());
    } finally {
      opening = false;
    }
    // (he left and came back while it was being opened: once more)
    if (mounted && !away && !gone && cam == null && shot.isEmpty) unawaited(_open());
  }

  Future<void> _close() async {
    final c = cam;
    cam = null;
    torch = false;
    if (mounted) setState(() {});
    if (c != null) await (_closing = _free(c));
  }

  Future<void>? _closing;
  static Future<void> _free(CameraController c) async {
    try {
      await c.dispose().timeout(const Duration(seconds: 3));
    } catch (_) {/* let go */}
  }

  // a call came, he went to another app: the camera is given back, and opened again when he returns – a photo taken already stays
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      if (away || taking) return;
      away = true;
      _close();
    } else if (s == AppLifecycleState.resumed && away) {
      away = false;
      if (shot.isEmpty) _open();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    tilt?.cancel();
    _spot?.cancel();
    SystemChrome.setPreferredOrientations(const []);
    final c = cam;
    if (c != null) unawaited(_free(c));
    super.dispose();
  }

  Future<void> _take() async {
    final c = cam;
    if (c == null || taking || shot.isNotEmpty) return;
    setState(() => taking = true);
    HapticFeedback.lightImpact();
    try {
      final t = turn, f = await c.takePicture().timeout(const Duration(seconds: 15));
      if (torch) {
        try {
          await c.setFlashMode(FlashMode.off);
        } catch (_) {/* off with the camera */}
        torch = false;
      }
      if (!mounted) return;
      setState(() {
        shot = f.path;
        shotTurn = t;
        taking = false;
      });
    } catch (_) {
      _leave(const Shot.failed());
    }
  }

  void _again() {
    final f = shot;
    setState(() => shot = '');
    if (cam == null) _open();
    File(f).delete().then((_) {}, onError: (Object _) {});
  }

  Future<void> _torch() async {
    final c = cam;
    if (c == null) return;
    try {
      await c.setFlashMode(torch ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => torch = !torch);
    } catch (_) {/* no light on this phone */}
  }

  Future<void> _focus(Offset at, Size size) async {
    final c = cam;
    if (c == null) return;
    final p = Offset((at.dx / size.width).clamp(0, 1), (at.dy / size.height).clamp(0, 1));
    setState(() => spot = at);
    _spot?.cancel();
    _spot = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => spot = null);
    });
    try {
      await c.setFocusPoint(p);
      await c.setExposurePoint(p);
    } catch (_) {/* it focuses by itself */}
  }

  Future<void> _zoom(double z) async {
    final c = cam, v = z.clamp(zoomMin, zoomMax);
    if (c == null || (v - zoom).abs() < .02) return;
    zoom = v.toDouble();
    try {
      await c.setZoomLevel(zoom);
    } catch (_) {/* as it is */}
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = cam, done = shot.isNotEmpty;
    return PopScope(
      onPopInvokedWithResult: (did, _) {
        if (did) gone = true;
      },
      child: Scaffold(
      key: const Key('photo-cam'),
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Row(children: [
              IconButton(key: const Key('pc-close'), tooltip: tr('Close'), onPressed: _leave, icon: const Icon(Icons.close_rounded, color: Colors.white)),
              Expanded(child: Text(widget.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700))),
              IconButton(key: const Key('pc-light'), tooltip: tr('Light'), onPressed: c == null || done ? null : _torch, icon: Icon(torch ? Icons.flash_on_rounded : Icons.flash_off_rounded, color: done ? Colors.transparent : (torch ? C.amber : Colors.white))),
            ]),
          ),
          Expanded(
            child: Center(
              child: done
                  ? InteractiveViewer(maxScale: 5, child: Image.file(File(shot), key: const Key('pc-shot'), fit: BoxFit.contain, cacheWidth: 1280, errorBuilder: (_, __, ___) => const Icon(Icons.image_rounded, color: Colors.white54, size: 60)))
                  : c == null || !c.value.isInitialized
                      ? const CircularProgressIndicator(color: Colors.white)
                      : CameraPreview(c, child: LayoutBuilder(builder: (context, box) {
                          return GestureDetector(
                            key: const Key('pc-view'),
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (d) => _focus(d.localPosition, box.biggest),
                            onScaleStart: (_) => _from = zoom,
                            onScaleUpdate: (d) {
                              if (d.pointerCount > 1) _zoom(_from * d.scale);
                            },
                            child: Stack(children: [
                              if (spot != null) Positioned(left: spot!.dx - 30, top: spot!.dy - 30, child: IgnorePointer(child: Container(width: 60, height: 60, decoration: BoxDecoration(border: Border.all(color: C.amber, width: 2), borderRadius: BorderRadius.circular(10))))),
                              if (zoom > zoomMin + .05)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 10,
                                  child: Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)), child: Text('${zoom.toStringAsFixed(1)}×', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))),
                                ),
                            ]),
                          );
                        })),
            ),
          ),
          SizedBox(
            height: 118,
            child: done
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('pc-again'),
                          onPressed: _again,
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70), minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          icon: const Icon(Icons.refresh_rounded),
                          label: FittedBox(child: Text(_w('Take again', 'पुन्हा घ्या', 'फिर लें'))),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('pc-use'),
                          onPressed: () => _leave(Shot(shot, shotTurn)),
                          style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          icon: const Icon(Icons.check_rounded),
                          label: FittedBox(child: Text(_w('Use photo', 'हा फोटो वापरा', 'यह फोटो लें'))),
                        ),
                      ),
                    ]),
                  )
                : Center(
                    child: Semantics(
                      button: true,
                      label: tr('Take the photo'),
                      child: GestureDetector(
                        key: const Key('pc-shutter'),
                        onTap: c == null || taking ? null : _take,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                          padding: const EdgeInsets.all(5),
                          child: taking ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 3) : Container(decoration: BoxDecoration(shape: BoxShape.circle, color: c == null ? Colors.white38 : Colors.white)),
                        ),
                      ),
                    ),
                  ),
          ),
        ]),
      ),
      ),
    );
  }
}
