/* THE FACE FOR ATTENDANCE – the camera screens (3.111.0, rcl-hr step 9). See core/face.dart for what is asked and why.
 *   FaceKit.kit.enrol  – the registration, once: he agrees, then five pictures (front, one side, the other, up / down, the other)
 *   FaceKit.kit.check  – every attendance: the face straight, the eyes closed for a moment, open again – that picture is the
 *                        proof photo of the punch
 * The camera takes a picture as fast as it can (registration) and Google's ML Kit (on the phone) says where the head is and whether the
 * eyes are open; nothing is sent anywhere from here. WHO it is: the HR server, from the pictures this screen gives back.
 * A test sets its own FaceKit – no camera there. */
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../core/pop_hold.dart';
import '../core/attend.dart' show smallJpg;
import '../core/cam_image.dart';
import '../core/face.dart';
import '../core/iphone.dart' show phoneWords;
import '../core/ml_ready.dart';
import '../core/voice.dart' show sayAloud, stopSaying;
import '../ui/t.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

class FaceKit {
  static FaceKit kit = FaceKit();

  /// The five pictures of the registration (pose → JPEG), or null when he went back. [words]: the HR server's consent words
  /// (faceConsentText – { version, text: { en, mr, hi } }); without them the screen's own words.
  Future<Map<String, Uint8List>?> enrol(BuildContext context, {Map<String, dynamic>? words}) => Navigator.of(context).push<Map<String, Uint8List>>(MaterialPageRoute(builder: (_) => FaceCamScreen(enrol: true, words: words)));

  /// The proof photo of a punch, taken after the blink – or null when he went back.
  Future<Uint8List?> check(BuildContext context, {String stamp = ''}) async {
    final r = await Navigator.of(context).push<Map<String, Uint8List>>(MaterialPageRoute(builder: (_) => FaceCamScreen(enrol: false, stamp: stamp)));
    return r?['front'];
  }
}

/// What ML Kit saw, as the rules read it: the biggest face; a second face counts only when it is of real size.
FaceLook lookOf(List<Face> faces) {
  if (faces.isEmpty) return const FaceLook(faces: 0);
  double area(Face f) => f.boundingBox.width * f.boundingBox.height;
  final list = [...faces]..sort((a, b) => area(b).compareTo(area(a)));
  final f = list.first, n = 1 + list.skip(1).where((x) => area(x) > area(f) * .35).length;
  return FaceLook(faces: n, yaw: f.headEulerAngleY ?? 0, pitch: f.headEulerAngleX ?? 0, leftEye: f.leftEyeOpenProbability ?? -1, rightEye: f.rightEyeOpenProbability ?? -1);
}

/// (3.134.0) the language his consent is shown and written down in: the app's own (English when none is chosen)
String consentLang() => Lang.i.code == 'mr' || Lang.i.code == 'hi' ? Lang.i.code : 'en';

class FaceCamScreen extends StatefulWidget {
  const FaceCamScreen({super.key, required this.enrol, this.stamp = '', this.words});
  final bool enrol;
  final String stamp;
  final Map<String, dynamic>? words;
  @override
  State<FaceCamScreen> createState() => _FaceCamScreenState();
}

class _FaceCamScreenState extends State<FaceCamScreen> with PopHold {
  CameraController? cam;
  FaceDetector? det;
  final en = FaceEnrolSteps(), bl = FaceBlinkSteps();
  final shots = <String, Uint8List>{};
  String err = '', hint = '';
  bool agreed = false, stop = false, good = false;
  int faults = 0;
  CameraDescription? lens;
  bool _busy = false; // (a frame is being read – the next ones are let go)
  int _said = -1; // the step said aloud last
  String _hintSaid = ''; // (3.140.0) the last "what to change" said aloud, and when – not said again and again
  DateTime _hintAt = DateTime(2000);

  @override
  void initState() {
    super.initState();
    agreed = !widget.enrol; // the registration starts when he has agreed
    if (agreed) _open();
  }

  @override
  void dispose() {
    stop = true;
    unawaited(stopSaying());
    cam?.dispose();
    det?.close();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final all = await availableCameras();
      if (all.isEmpty) throw StateError('none');
      final l = all.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => all.first);
      lens = l;
      // (3.117.0, "eyes close kel ki open kel tri te pakn cach nahi krt … face reading fast haway") attendance: the camera's own
      // frames are read, many a second – a blink is seen. The registration keeps a photo for every look (each is a picture kept).
      final c = widget.enrol ? CameraController(l, ResolutionPreset.medium, enableAudio: false) : CameraController(l, ResolutionPreset.medium, enableAudio: false, imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888);
      await c.initialize();
      try {
        await c.setFlashMode(FlashMode.off);
      } catch (_) {/* a front camera without a flash */}
      if (!mounted) {
        await c.dispose();
        return;
      }
      det = FaceDetector(options: FaceDetectorOptions(enableClassification: true, performanceMode: widget.enrol ? FaceDetectorMode.accurate : FaceDetectorMode.fast, minFaceSize: .2));
      setState(() => cam = c);
      _say();
      if (widget.enrol) {
        unawaited(_loop());
      } else {
        await c.startImageStream(_frame);
      }
    } catch (_) {
      if (mounted) setState(() => err = phoneWords(_t('The camera could not be opened – allow the camera for the app (Settings › Apps › Sketchline › Permissions).', 'Camera उघडला नाही – app ला camera ची परवानगी द्या (Settings › Apps › Sketchline › Permissions).')));
    }
  }

  bool get _done => widget.enrol ? en.done : bl.done;

  /// (3.117.0) What is to be done now, said aloud in his language – once for each step.
  void _say() {
    final step = widget.enrol ? en.step : bl.step;
    if (step == _said || _done) return;
    _said = step;
    final lang = Lang.i.code == 'mr' || Lang.i.code == 'hi' ? Lang.i.code : 'en';
    unawaited(sayAloud(faceSay(widget.enrol, step, lang), lang));
  }

  /// (3.140.0) the registration: what to change, said aloud too (drivers do not read) – at most every 3 seconds, the same words
  /// not before 6 seconds
  void _sayHint((String, String, String) h) {
    if (h.$1.isEmpty) return;
    final now = DateTime.now(), gap = now.difference(_hintAt).inMilliseconds;
    if (gap < 3000 || (h.$1 == _hintSaid && gap < 6000)) return;
    _hintSaid = h.$1;
    _hintAt = now;
    final lang = Lang.i.code == 'mr' || Lang.i.code == 'hi' ? Lang.i.code : 'en';
    unawaited(sayAloud(lang == 'mr' ? h.$2 : lang == 'hi' ? h.$3 : h.$1, lang));
  }

  /// (3.117.0) ATTENDANCE: one frame of the camera – straight, eyes closed, eyes open again. Frames that come while one is
  /// being read are let go.
  Future<void> _frame(CameraImage img) async {
    if (_busy || stop || bl.done || !mounted) return;
    _busy = true;
    try {
      final input = camInput(img, lens?.sensorOrientation ?? 270), d = det;
      if (input != null && d != null) {
        final look = lookOf(await d.processImage(input)), took = bl.take(look);
        faults = 0;
        if (bl.done) {
          await _proof(); // (the frames stop here: _busy stays set)
          return;
        }
        if (mounted) {
          final h = took ? ('', '') : faceHint(look, eyes: true), text = _t(h.$1, h.$2);
          if (text != hint || good != took || err.isNotEmpty) {
            setState(() {
              hint = text;
              good = took;
              err = '';
            });
          }
          if (took) _say();
        }
      }
    } catch (e) {
      // (3.146.0) the face finder comes from Google Play services: not fetched yet on this phone – said as it is
      if (mlWaiting(e)) {
        if (mounted && err != _t(mlWaitText.$1, mlWaitText.$2)) setState(() => err = _t(mlWaitText.$1, mlWaitText.$2));
        await Future<void>.delayed(const Duration(seconds: 2));
      } else if (++faults >= 40 && mounted) {
        setState(() => err = _t('The camera does not give a picture – go back and try again.', 'Camera चित्र देत नाही – मागे जाऊन पुन्हा करा.'));
      }
    }
    _busy = false;
  }

  /// The blink is seen: the proof photo of the punch is taken now, and the page closes with it.
  Future<void> _proof() async {
    final c = cam;
    if (c == null) return;
    if (mounted) setState(() => good = true);
    try {
      await c.stopImageStream();
    } catch (_) {/* already stopped */}
    try {
      final x = await c.takePicture(), jpg = smallJpg(await x.readAsBytes());
      if (jpg != null) shots['front'] = jpg;
      try {
        await File(x.path).delete();
      } catch (_) {/* the phone clears its own cache */}
    } catch (_) {/* said below */}
    if (!mounted) return;
    if (shots.isEmpty) {
      setState(() => err = _t('The photo could not be taken – go back and try again.', 'Photo काढता आला नाही – मागे जाऊन पुन्हा करा.'));
      return;
    }
    Navigator.of(context).pop(Map<String, Uint8List>.of(shots));
  }

  // a picture as fast as the phone takes them (3.140.0: no wait of 250 ms between them), until every step is taken
  Future<void> _loop() async {
    while (mounted && !stop && !_done) {
      final c = cam, d = det;
      if (c == null || d == null) return;
      try {
        final x = await c.takePicture();
        final look = lookOf(await d.processImage(InputImage.fromFilePath(x.path)));
        final was = widget.enrol ? en.step : bl.step, took = widget.enrol ? en.take(look) : bl.take(look);
        if (took && (widget.enrol || bl.done)) {
          final jpg = smallJpg(await x.readAsBytes());
          if (jpg != null) shots[widget.enrol ? kFacePoses[was] : 'front'] = jpg;
        }
        try {
          await File(x.path).delete();
        } catch (_) {/* the phone clears its own cache */}
        faults = 0;
        if (!mounted) return;
        var h = took ? ('', '') : faceHint(look, eyes: !widget.enrol);
        if (!took && widget.enrol && h.$1.isEmpty) {
          final g = en.hint(look); // (3.140.0) what to change: a little more, a little less, the other side
          h = (g.$1, g.$2);
          _sayHint(g);
        }
        if (took) _hintAt = DateTime.now(); // (the next step is said now – no old hint over it)
        setState(() {
          hint = _t(h.$1, h.$2);
          good = took;
          err = '';
        });
        if (took) _say();
      } catch (e) {
        // (3.146.0) the face finder comes from Google Play services: not fetched yet on this phone – said as it is, asked again slower
        if (mlWaiting(e)) {
          if (mounted) setState(() => err = _t(mlWaitText.$1, mlWaitText.$2));
          await Future<void>.delayed(const Duration(seconds: 2));
        } else if (++faults >= 6 && mounted) {
          setState(() => err = _t('The camera does not give a picture – go back and try again.', 'Camera चित्र देत नाही – मागे जाऊन पुन्हा करा.'));
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 60)); // (3.140.0) faster: the next look at once (was 250 ms)
    }
    if (mounted && _done && shots.length == (widget.enrol ? kFacePoses.length : 1)) Navigator.of(context).pop(Map<String, Uint8List>.of(shots));
  }

  @override
  Widget build(BuildContext context) {
    final ask = widget.enrol ? en.ask : bl.ask, step = widget.enrol ? en.step : bl.step;
    final names = widget.enrol ? const [('Front', 'समोर'), ('Side', 'बाजू'), ('Other side', 'दुसरी बाजू'), ('Up / down', 'वर / खाली'), ('Other way', 'उलट')] : const [('Straight', 'सरळ'), ('Eyes closed', 'डोळे मिटा'), ('Eyes open', 'डोळे उघडा')];
    final icons = widget.enrol ? const [Icons.face_rounded, Icons.switch_left_rounded, Icons.switch_right_rounded, Icons.swap_vert_rounded, Icons.swap_vert_rounded] : const [Icons.face_rounded, Icons.visibility_off_rounded, Icons.visibility_rounded];
    Widget chip(int i) {
      final on = i == step, was = i < step;
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: was ? const Color(0xFF29489D) : on ? Colors.white : Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(names[i].$1, mr: names[i].$2, maxLines: 1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: was ? const Color(0xFF0B132B) : on ? const Color(0xFF0F1F3D) : Colors.white70))),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF141B2E),
      appBar: AppBar(backgroundColor: const Color(0xFF141B2E), foregroundColor: Colors.white, elevation: 0, title: Text(widget.enrol ? 'Register your face' : 'Your face', mr: widget.enrol ? 'चेहरा नोंदवा' : 'तुमचा चेहरा', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700))),
      body: !agreed
          ? _agree()
          : Column(children: [
              // (3.117.0, "te khali yete … khup khali aahe user la te samjat nahi") WHAT TO DO NOW – at the top, big, with its sign;
              // what is wrong (no face, two faces, eyes not seen) right under it. It is said aloud too.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(18), border: Border.all(color: good ? const Color(0xFF29489D) : Colors.white24, width: 2)),
                  child: Row(children: [
                    Icon(icons[step < icons.length ? step : icons.length - 1], size: 40, color: const Color(0xFFF1D58A)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(ask.$1, mr: ask.$2, key: const Key('face-ask'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 23, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2)),
                        m.Text(cam != null && err.isNotEmpty ? err : hint, key: const Key('face-hint'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 13.5, height: 1.3)),
                      ]),
                    ),
                  ]),
                ),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 6), child: Row(children: [for (var i = 0; i < names.length; i++) chip(i)])),
              Expanded(
                child: Center(
                  child: cam == null
                      ? (err.isEmpty ? const CircularProgressIndicator(color: Colors.white) : Padding(padding: const EdgeInsets.all(24), child: m.Text(err, key: const Key('face-err'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4))))
                      : Container(
                          width: 230,
                          height: 300,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(borderRadius: const BorderRadius.all(Radius.elliptical(115, 150)), border: Border.all(color: good ? const Color(0xFF29489D) : Colors.white54, width: 4)),
                          child: FittedBox(fit: BoxFit.cover, child: SizedBox(width: 230, height: 230 * (cam!.value.aspectRatio > 1 ? cam!.value.aspectRatio : 1 / cam!.value.aspectRatio), child: CameraPreview(cam!))),
                        ),
                ),
              ),
              if (widget.stamp.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(24, 6, 24, 8), child: m.Text(widget.stamp, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12.5))),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
                  child: Text('No cap, helmet, mask or dark glasses. Stand in the light. Only you – nobody else in the picture.', mr: 'टोपी, helmet, mask किंवा काळा चष्मा नको. उजेडात उभे राहा. फक्त तुम्ही – दुसरे कोणी नको.', style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.4)),
                ),
              ),
            ]),
    );
  }

  // before the registration: what is kept and why – he agrees himself
  /// (3.134.0, rcl-hr step 14) the HR server's consent words, in his language – what he agrees to is exactly what is written down
  Widget? _serverWords() {
    final text = widget.words?['text'];
    if (text is! Map) return null;
    LangScope.of(context); // (a language chosen while the screen is open turns these words too)
    final w = text[consentLang()] ?? text['en'];
    if (w is! Map || w['title'] == null || w['points'] is! List || w['agree'] == null) return null;
    return ListView(key: const Key('face-consent'), padding: const EdgeInsets.fromLTRB(22, 10, 22, 30), children: [
      const Icon(Icons.face_retouching_natural_rounded, size: 64, color: Colors.white70),
      const SizedBox(height: 12),
      m.Text('${w['title']}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, height: 1.3)),
      const SizedBox(height: 14),
      for (final l in (w['points'] as List))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.only(top: 3, right: 10), child: Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF29489D))),
            Expanded(child: m.Text('$l', style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4))),
          ]),
        ),
      const SizedBox(height: 16),
      SizedBox(
        height: 56,
        child: FilledButton(
          key: const Key('face-start'),
          style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0F1F3D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          onPressed: () {
            setState(() => agreed = true);
            _open();
          },
          child: m.Text('${w['agree']}', textAlign: TextAlign.center, maxLines: 3, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Color(0xFF0F1F3D), height: 1.3)),
        ),
      ),
    ]);
  }

  Widget _agree() => _serverWords() ?? ListView(key: const Key('face-agree'), padding: const EdgeInsets.fromLTRB(22, 10, 22, 30), children: [
        const Icon(Icons.face_retouching_natural_rounded, size: 72, color: Colors.white70),
        const SizedBox(height: 14),
        Text('Your face is registered once, for your attendance.', mr: 'तुमचा चेहरा हजेरीसाठी एकदाच नोंदवला जातो.', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white, height: 1.3)),
        const SizedBox(height: 14),
        for (final l in const [
          ('Five pictures are taken: from the front, to each side, up and down.', 'पाच photo काढले जातात: समोरून, दोन्ही बाजूंनी, वर आणि खाली.'),
          ('They are kept by the HR office of your company, in its private store. Your face is compared with them at every attendance.', 'ते तुमच्या company च्या HR office कडे, खाजगी जागेत राहतात. प्रत्येक हजेरीला तुमचा चेहरा त्यांच्याशी जुळवला जातो.'),
          ('They are used for attendance only. Only the HR Admin can reset them.', 'ते फक्त हजेरीसाठी वापरले जातात. फक्त HR Admin ते रद्द करू शकतो.'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 3, right: 10), child: Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF29489D))),
              Expanded(child: Text(l.$1, mr: l.$2, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4))),
            ]),
          ),
        const SizedBox(height: 16),
        SizedBox(
          height: 52,
          child: FilledButton(
            key: const Key('face-start'),
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0F1F3D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: () {
              setState(() => agreed = true);
              _open();
            },
            child: Text('I agree – register my face', mr: 'मला मान्य आहे – माझा चेहरा नोंदवा', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F1F3D))),
          ),
        ),
      ]);
}
