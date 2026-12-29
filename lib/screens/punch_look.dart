/* (3.200.0 – his pictures of 06-12-2026: "one moment madhe animation and unique kahi tri as professional haway"; "selfi apan proof mhanun
 * ghetoy but tya circle madhe any object ale tr sign in nahi honar proper face ch yeyla hawa he face scan nahi krayche … mala fkt face
 * haway"; "baki ok aahe") THE PUNCH'S OWN LOOK:
 *   – PunchWait: while the one-press punch reads his day and his place – a radar over his work place, and the steps as they are done
 *     (his day → his place → the selfie → marking). Only what the page really does is shown.
 *   – the selfie: only a FACE fills the oval. ML Kit, on the phone, says whether there is a face, how big, where and how the head is
 *     turned (the same face finder as the face check) – nothing says WHO it is, nothing of the face is kept or sent but the photo. An
 *     object, a room, a second face, a face too far or turned away: the button stays off, nothing is taken. The photo kept is the face
 *     with a little around it (cut by [faceCrop]), not the room.
 * The look only: what a punch sends, its checks and the server's rules are not changed. */
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:image/image.dart' as img;

import '../core/attend.dart' show kPunchTries;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

// ---------------------------------------------------------------- the selfie: is it a face, in the oval?

enum SelfieFit { waiting, none, many, small, off, turned, ok }

/// One look of the camera as the rules read it: the faces ML Kit found (their boxes in the upright picture of [w] × [h]) and the
/// biggest face's turn. A second face counts only when it is of real size (as the face check reads it).
SelfieFit selfieFit({required List<Rect> faces, required double w, required double h, double yaw = 0, double pitch = 0, bool still = false}) {
  if (w <= 0 || h <= 0) return SelfieFit.waiting;
  if (faces.isEmpty) return SelfieFit.none;
  double area(Rect r) => r.width * r.height;
  final list = [...faces]..sort((a, b) => area(b).compareTo(area(a)));
  final f = list.first;
  if (list.skip(1).any((x) => area(x) > area(f) * .35)) return SelfieFit.many;
  // the face must fill the oval: at least a third of the picture's width (a photo a little less – its picture is taken wider)
  if (f.width / w < (still ? .26 : .33)) return SelfieFit.small;
  final cx = f.center.dx / w, cy = f.center.dy / h;
  if ((cx - .5).abs() > .17 || (cy - .46).abs() > .2) return SelfieFit.off;
  if (yaw.abs() > 25 || pitch.abs() > 25) return SelfieFit.turned;
  return SelfieFit.ok;
}

/// What he is told for each (English, मराठी).
(String, String) selfieWords(SelfieFit f) => switch (f) {
      SelfieFit.waiting => ('Starting the camera…', 'Camera सुरू होत आहे…'),
      SelfieFit.none => ('No face in the oval', 'Oval मध्ये चेहरा नाही'),
      SelfieFit.many => ('Only one face', 'फक्त एकच चेहरा'),
      SelfieFit.small => ('Come closer – fill the oval', 'जवळ या – oval भरून'),
      SelfieFit.off => ('Bring your face to the middle', 'चेहरा मध्ये आणा'),
      SelfieFit.turned => ('Look straight at the camera', 'सरळ camera कडे पाहा'),
      SelfieFit.ok => ('Hold still…', 'स्थिर राहा…'),
    };

/// The photo just taken, read by the same rules as the camera (a photo is taken a little wider): its face [faces] (boxes in the upright
/// picture, as ML Kit gives them for a photo) must fill the oval. ok → the face with a little around it (hair, chin), 3 : 4, the longer
/// side at most 720 – the room is not kept. Anything else → that state and nothing.
(SelfieFit, Uint8List?) selfieFromPhoto(Uint8List jpg, List<Rect> faces, {double yaw = 0, double pitch = 0}) {
  final im0 = img.decodeImage(jpg);
  if (im0 == null) return (SelfieFit.none, null);
  final im = img.bakeOrientation(im0), W = im.width.toDouble(), H = im.height.toDouble();
  final f = selfieFit(faces: faces, w: W, h: H, yaw: yaw, pitch: pitch, still: true);
  if (f != SelfieFit.ok) return (f, null);
  final box = ([...faces]..sort((a, b) => (b.width * b.height).compareTo(a.width * a.height))).first;
  var l = box.left - box.width * .38, r = box.right + box.width * .38, t = box.top - box.height * .55, b = box.bottom + box.height * .32;
  // 3 : 4 – the smaller side grows
  var cw = r - l, ch = b - t;
  if (cw / ch < .75) {
    final add = (ch * .75 - cw) / 2;
    l -= add;
    r += add;
  } else {
    final add = (cw / .75 - ch) / 2;
    t -= add;
    b += add;
  }
  // inside the picture (moved in first, then cut)
  cw = math.min(r - l, W);
  ch = math.min(b - t, H);
  l = l.clamp(0, W - cw).toDouble();
  t = t.clamp(0, H - ch).toDouble();
  var out = img.copyCrop(im, x: l.round(), y: t.round(), width: math.max(1, cw.round()), height: math.max(1, ch.round()));
  if (math.max(out.width, out.height) > 720) out = img.copyResize(out, height: out.height >= out.width ? 720 : null, width: out.width > out.height ? 720 : null);
  return (SelfieFit.ok, Uint8List.fromList(img.encodeJpg(out, quality: 80)));
}

/// THE SELFIE'S PAGE as drawn: the camera ([preview]) with everything outside the oval darkened, the oval's colour and what to do,
/// the ring that fills while he holds still ([hold] 0…1), the day / place under it and the button – on only when a face fills the oval.
class SelfieView extends StatelessWidget {
  const SelfieView({super.key, required this.preview, required this.fit, this.hold = 0, this.stamp = '', this.note = '', this.busy = false, this.free = false, this.onTake});
  final Widget preview;
  final SelfieFit fit;
  final double hold;
  final String stamp, note;
  final bool busy;

  /// (the face finder cannot run on this phone) the button is on without it – the photo as before
  final bool free;
  final VoidCallback? onTake;

  @override
  Widget build(BuildContext context) {
    final ok = fit == SelfieFit.ok, may = (ok || free) && !busy && onTake != null;
    final ring = switch (fit) {
      SelfieFit.ok => const Color(0xFF2E9A5E),
      SelfieFit.small || SelfieFit.off || SelfieFit.turned => const Color(0xFFE8A317),
      SelfieFit.none || SelfieFit.many => const Color(0xFFD2402F),
      SelfieFit.waiting => Colors.white70,
    };
    final words = free ? ('Take your selfie', 'तुमचा selfie घ्या') : selfieWords(fit);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text('Selfie: only your face', mr: 'Selfie – फक्त चेहरा', style: const TextStyle(color: Colors.white, fontSize: 17, fontFamily: 'Rubik', fontWeight: FontWeight.w600))),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: LayoutBuilder(builder: (context, c) {
                  final ow = math.min(c.maxWidth * .64, c.maxHeight * .5), oh = ow * 4 / 3;
                  final oval = Rect.fromCenter(center: Offset(c.maxWidth / 2, c.maxHeight * .47), width: ow, height: oh);
                  return Stack(fit: StackFit.expand, children: [
                    preview,
                    // everything outside the oval darkened – the room is not what is asked
                    IgnorePointer(child: CustomPaint(painter: _OvalMask(oval: oval, ring: ring, hold: ok ? hold : 0, dashed: fit == SelfieFit.none || fit == SelfieFit.many))),
                    Positioned(
                      top: 16,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          key: const Key('selfie-say'),
                          constraints: const BoxConstraints(minHeight: 40),
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: ok ? const Color(0xFF2E9A5E) : Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 14, offset: Offset(0, 4))]),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            ok ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : Container(width: 10, height: 10, decoration: BoxDecoration(color: free ? const Color(0xFF59647E) : ring, shape: BoxShape.circle)),
                            const SizedBox(width: 8),
                            Flexible(child: m.Text(_t(words.$1, words.$2), key: Key('selfie-fit-${fit.name}'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ok ? Colors.white : (fit == SelfieFit.none || fit == SelfieFit.many) && !free ? const Color(0xFFD2402F) : const Color(0xFF7A5200)))),
                          ]),
                        ),
                      ),
                    ),
                  ]);
                }),
              ),
            ),
          ),
          if (stamp.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(24, 12, 24, 0), child: m.Text(stamp, key: const Key('selfie-stamp'), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 6, 28, 0),
            child: m.Text(note.isNotEmpty ? note : (ok ? _t('The photo is taken automatically, or press the button.', 'थोड्याच वेळात आपोआप घेतला जाईल – किंवा बटण दाबा.') : _t('Please keep your face inside the oval.', 'फक्त तुमचा चेहरा घेतला जातो – चेहरा oval मध्ये आणा.')),
                key: const Key('selfie-note'), textAlign: TextAlign.center, style: TextStyle(color: note.isNotEmpty ? const Color(0xFFFFB4A8) : Colors.white60, fontSize: 13, height: 1.35)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
            child: SizedBox(
              width: 78,
              height: 78,
              child: FilledButton(
                key: const Key('selfie-take'),
                style: FilledButton.styleFrom(shape: const CircleBorder(), backgroundColor: ok ? const Color(0xFF2E9A5E) : const Color(0xFFFFC93C), disabledBackgroundColor: const Color(0xFF3A3F4E), padding: EdgeInsets.zero),
                onPressed: may ? onTake : null,
                child: busy ? const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)) : Icon(Icons.camera_alt_rounded, color: may ? (ok ? Colors.white : Colors.black) : const Color(0xFF9AA0AE), size: 32),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _OvalMask extends CustomPainter {
  _OvalMask({required this.oval, required this.ring, required this.hold, required this.dashed});
  final Rect oval;
  final Color ring;
  final double hold;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Path()..addRect(Offset.zero & size), hole = Path()..addOval(oval);
    canvas.drawPath(Path.combine(PathOperation.difference, all, hole), Paint()..color = const Color(0xBD000000));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = ring;
    if (dashed) {
      for (final mtr in (Path()..addOval(oval)).computeMetrics()) {
        for (double d = 0; d < mtr.length; d += 24) {
          canvas.drawPath(mtr.extractPath(d, math.min(d + 14, mtr.length)), line);
        }
      }
    } else {
      canvas.drawOval(oval, line..color = hold > 0 ? ring.withValues(alpha: .35) : ring);
    }
    if (hold > 0) {
      // the ring fills from the top while he holds still
      final p = Path()..addArc(oval, -math.pi / 2, 2 * math.pi * hold.clamp(0, 1));
      canvas.drawPath(p, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = ring);
    }
  }

  @override
  bool shouldRepaint(_OvalMask o) => o.oval != oval || o.ring != ring || o.hold != hold || o.dashed != dashed;
}

// ---------------------------------------------------------------- the waiting of a one-press punch

/// Where the one-press punch stands: 0 his day is read, 1 his place is checked, 2 he is inside – the camera opens, 3 his face is
/// taken – marking.
class PunchWait extends StatelessWidget {
  const PunchWait({super.key, required this.stage, required this.kind, this.place = '', this.face, this.onBack, this.again = 0, this.noAnswer = false, this.camOff = ''});
  final int stage;

  /// (3.238.0) HR was busy / gave no answer: the same punch is being sent again – its try (0 = the first)
  final int again;

  /// (3.255.0) … because no answer came (the internet is slow) – not because HR is busy
  final bool noAnswer;
  final String kind, place;

  /// (3.245.0) his camera is switched off by HR: until which day (dd-mm-yyyy); '' = the selfie as always
  final String camOff;
  final Uint8List? face;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final k = kind == 'out' ? 'OUT' : 'IN';
    final title = switch (stage) {
      0 => _t('One moment…', 'एक क्षण…'),
      1 => _t('Checking your location…', 'तुमची जागा तपासत आहे…'),
      2 => place.isEmpty ? _t('You are at your work location', 'तुम्ही work place वर आहात') : _t('You are at $place', 'तुम्ही $place येथे आहात'),
      _ => _t('Marking $k…', '$k लावत आहे…'),
    };
    final sub = switch (stage) {
      0 => _t('Loading your attendance', 'तुमचा दिवस वाचत आहे'),
      1 => _t('Your phone\'s location against your work places', 'तुमच्या phone चे location – तुमच्या work places शी'),
      2 when camOff.isNotEmpty => _t('Selfie is not required for you', 'तुमचा camera बंद आहे – selfie नाही'),
      2 => _t('Opening the camera…', 'Camera उघडत आहे…'),
      _ when camOff.isNotEmpty => _t('Attendance is marked by location only. No photo is needed.', 'फक्त तुमच्या location वरून – photo नाही.'),
      _ => _t('Only your face is saved, not the background.', 'फक्त तुमचा चेहरा ठेवला जातो – आजूबाजूचे काही नाही.'),
    };
    Widget step(int at, String en, String mr, String wait, String doneText, {bool last = false}) {
      final done = stage > at, run = stage == at || (last && stage >= at);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(children: [
          SizedBox(
            width: 28,
            height: 28,
            child: done && !last
                ? Container(decoration: const BoxDecoration(color: Color(0xFF2E9A5E), shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 17, color: Colors.white))
                : run
                    ? const CircularProgressIndicator(strokeWidth: 3, color: Color(0xFFC9960A), backgroundColor: Color(0xFFEDE3C6))
                    : Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: sk.line, width: 2))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(en, mr: mr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)),
              m.Text(done && !last ? doneText : wait, style: TextStyle(fontSize: 12.5, fontWeight: done && !last ? FontWeight.w600 : FontWeight.w400, color: done && !last ? (sk.dark ? const Color(0xFF58D68D) : const Color(0xFF182B5F)) : sk.muted)),
            ]),
          ),
        ]),
      );
    }

    return Scaffold(
      body: Container(
        key: const Key('att-auto'),
        width: double.infinity,
        decoration: BoxDecoration(gradient: sk.pageFill),
        child: SafeArea(
          child: Stack(children: [
            Positioned(left: 16, top: 4, child: hrIconBox(Icons.arrow_back_ios_new_rounded, size: 40, icon: 17, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: onBack ?? () => Navigator.of(context).maybePop())),
            if (stage > 0)
              Positioned(
                right: 16,
                top: 8,
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFF0F1F3D), borderRadius: BorderRadius.circular(16)),
                  child: m.Text(k, key: const Key('att-auto-kind'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w800, color: kind == 'out' ? const Color(0xFFFF9C92) : const Color(0xFFE6B94E))),
                ),
              ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                      height: 230,
                      child: Center(
                        child: stage >= 3 && face != null
                            ? _FaceDone(face: face!)
                            : stage >= 2
                                ? Container(key: const Key('att-auto-ok'), width: 160, height: 160, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(center: Alignment(-.3, -.4), colors: [Color(0xFF1E3678), Color(0xFF182B5F)]), boxShadow: [BoxShadow(color: Color(0x40182B5F), blurRadius: 34, offset: Offset(0, 14))]), child: const Icon(Icons.check_rounded, size: 76, color: Colors.white))
                                : const PunchRadar(key: Key('att-auto-radar'), size: 230),
                      ),
                    ),
                    const SizedBox(height: 18),
                    m.Text(title, key: const Key('att-auto-title'), textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Montserrat', fontSize: 21, fontWeight: FontWeight.w800, color: sk.ink)),
                    const SizedBox(height: 6),
                    m.Text(sub, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: sk.muted, height: 1.35)),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: sk.box(radius: 22),
                      child: Column(children: [
                        step(0, 'Your day', 'तुमचा दिवस', _t('Shift and work locations', 'Shift and work locations'), _t('Ready', 'तयार')),
                        Divider(height: 1, color: sk.hair),
                        step(1, 'Your place', 'तुमची जागा', stage == 1 ? _t('Checking…', 'तपासत आहे…') : _t('Next', 'पुढे'), place.isEmpty ? _t('At your work location', 'Work place मध्ये') : _t('Inside $place', '$place मध्ये')),
                        Divider(height: 1, color: sk.hair),
                        if (camOff.isNotEmpty)
                          step(2, 'No selfie – camera off', 'Selfie नाही – camera बंद', _t('Camera off by HR until $camOff', 'HR ने $camOff पर्यंत camera बंद केला आहे'), _t('Location only · until $camOff', 'फक्त location · $camOff पर्यंत'))
                        else
                          step(2, 'Selfie: only your face', 'Selfie – फक्त चेहरा', stage == 2 ? _t('Opening the camera…', 'Camera उघडत आहे…') : _t('Attendance is then marked', 'मग हजेरी लागते'), _t('Your face', 'तुमचा चेहरा')),
                        if (stage >= 3) ...[
                          Divider(height: 1, color: sk.hair),
                          step(3, 'Marking', 'हजेरी लावत आहे', again > 0 ? _t('${noAnswer ? 'Internet is slow' : 'HR is busy'} – sending again (${again + 1} of ${kPunchTries + 1})…', '${noAnswer ? 'Internet slow आहे' : 'HR व्यस्त आहे'} – पुन्हा पाठवत आहे (${again + 1} / ${kPunchTries + 1})…') : _t('Sending to HR…', 'HR office कडे पाठवत आहे…'), '', last: true),
                        ],
                      ]),
                    ),
                    const SizedBox(height: 18),
                    StillWorking(key: ValueKey('sw-$stage-$again'), stage: stage),
                    Text('Keep the app open', mr: 'App उघडे ठेवा', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: sk.faint)),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _FaceDone extends StatelessWidget {
  const _FaceDone({required this.face});
  final Uint8List face;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 190,
        height: 230,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            key: const Key('att-auto-face'),
            width: 172,
            height: 226,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: const BorderRadius.all(Radius.elliptical(86, 113)), border: Border.all(color: const Color(0xFF2E9A5E), width: 4), boxShadow: const [BoxShadow(color: Color(0x33141E3C), blurRadius: 26, offset: Offset(0, 12))]),
            child: ClipRRect(borderRadius: const BorderRadius.all(Radius.elliptical(82, 109)), child: Image.memory(face, fit: BoxFit.cover, gaplessPlayback: true)),
          ),
          Positioned(right: 0, bottom: 14, child: Container(width: 46, height: 46, decoration: BoxDecoration(color: const Color(0xFF2E9A5E), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3.5)), child: const Icon(Icons.check_rounded, size: 24, color: Colors.white))),
        ]),
      );
}

/// The radar over his work place: a navy dial with its rings, a gold sweep going round, rings going out, the place's pin in the
/// middle. Still when the phone asks for less motion.
class PunchRadar extends StatefulWidget {
  const PunchRadar({super.key, this.size = 230});
  final double size;
  @override
  State<PunchRadar> createState() => _PunchRadarState();
}

class _PunchRadarState extends State<PunchRadar> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) {
      a.stop();
      a.value = .35;
    } else if (!a.isAnimating) {
      a.repeat();
    }
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: a,
          builder: (_, __) => CustomPaint(painter: _Radar(a.value)),
        ),
      );
}

class _Radar extends CustomPainter {
  _Radar(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), full = size.shortestSide / 2, r = full * .68;
    const gold = Color(0xFFE6B94E);
    // rings going out (three, one after another)
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1, rr = r * (.75 + p * .62);
      canvas.drawCircle(c, rr, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFC9960A).withValues(alpha: (1 - p) * .55));
    }
    // the dial
    canvas.drawCircle(c, r + 2, Paint()
      ..color = const Color(0x2E0F1F3D)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    final dial = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(c, r, Paint()..shader = const RadialGradient(center: Alignment(-.3, -.4), colors: [Color(0xFF1D2E58), Color(0xFF0F1F3D)]).createShader(dial));
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gold.withValues(alpha: .18);
    for (final f in [.33, .66, 1.0]) {
      canvas.drawCircle(c, r * f, grid);
    }
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), grid);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), grid);
    // the sweep: a fading wedge behind its bright edge, going round twice in a turn of the rings
    final ang = (t * 2 % 1) * 2 * math.pi;
    canvas.save();
    canvas.clipPath(Path()..addOval(dial));
    canvas.translate(c.dx, c.dy);
    canvas.rotate(ang);
    final sweep = SweepGradient(startAngle: 0, endAngle: 2 * math.pi, colors: [gold.withValues(alpha: 0), gold.withValues(alpha: 0), gold.withValues(alpha: .5), const Color(0xF2F7DE8E)], stops: const [0, .78, .995, 1]);
    canvas.drawCircle(Offset.zero, r, Paint()..shader = sweep.createShader(Rect.fromCircle(center: Offset.zero, radius: r)));
    canvas.restore();
    // two points the sweep lights as it passes
    for (final (dx, dy, at) in const [(.38, -.42, .12), (-.5, .2, .62)]) {
      final since = ((t * 2 % 1) - at) % 1, glow = since < .5 ? 1 - since * 2 : 0.0;
      final p = Offset(c.dx + dx * r, c.dy + dy * r);
      canvas.drawCircle(p, 9, Paint()..color = gold.withValues(alpha: .25 * glow));
      canvas.drawCircle(p, 4.5, Paint()..color = gold.withValues(alpha: .25 + .75 * glow));
    }
    // the place's pin
    final s = r * .3, top = Offset(c.dx, c.dy - s * .95);
    final pin = Path()
      ..moveTo(c.dx, c.dy + s * .75)
      ..cubicTo(c.dx - s * .2, c.dy + s * .3, c.dx - s * .58, c.dy - s * .05, c.dx - s * .58, top.dy + s * .58)
      ..arcToPoint(Offset(c.dx + s * .58, top.dy + s * .58), radius: Radius.circular(s * .58))
      ..cubicTo(c.dx + s * .58, c.dy - s * .05, c.dx + s * .2, c.dy + s * .3, c.dx, c.dy + s * .75)
      ..close();
    canvas.drawPath(pin, Paint()..color = gold);
    canvas.drawCircle(Offset(c.dx, top.dy + s * .58), s * .22, Paint()..color = const Color(0xFF0F1F3D));
  }

  @override
  bool shouldRepaint(_Radar o) => o.t != t;
}

/// (3.255.0 – his order of 26-12-2026: "Internet slow असतानाही योग्य processing status दाखव") A STEP THAT TAKES LONG SAYS WHY AND WHAT TO DO: after 5 s on the same
/// step – the location: stand in the open; his day / the marking: the internet is slow, still working. Nothing is said to be marked by it.
class StillWorking extends StatefulWidget {
  const StillWorking({super.key, required this.stage});
  final int stage;
  @override
  State<StillWorking> createState() => _StillWorkingState();
}

class _StillWorkingState extends State<StillWorking> {
  Timer? _t0;
  bool _long = false;

  @override
  void initState() {
    super.initState();
    if (widget.stage == 2) return; // (the camera opens: he is looking at it)
    _t0 = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _long = true);
    });
  }

  @override
  void dispose() {
    _t0?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_long) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: m.Text(
        widget.stage == 1
            ? _t('Your phone is finding your location. Please stand in an open area for a moment.', 'Phone अजून तुमचे location शोधत आहे – थोडा वेळ मोकळ्या जागेत उभे राहा.')
            : _t('Your internet is slow. Please wait. Attendance is marked only after HR confirms.', 'तुमचे internet slow आहे – काम सुरू आहे, थोडे थांबा. HR ने खात्री दिल्यावरच हजेरी लागते.'),
        key: const Key('att-slow'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, height: 1.35, fontWeight: FontWeight.w600, color: sk.muted),
      ),
    );
  }
}
