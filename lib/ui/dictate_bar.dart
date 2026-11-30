/* (3.178.0 – his picture of 30-11-2026: a bar with ✕, the sound's waves and ✓) THE BAR OF SPEAK TO TYPE: shown while the phone
 * records (core/dictate.dart) – ✕ lets it go, the waves move with his voice and the time runs, ✓ ends it and the words are written.
 * While the words are being written: a turning ring in place of the waves. One bar for every mic of the app. */
import 'package:flutter/material.dart' hide Text;

import '../core/dictate.dart';
import '../core/lang.dart';
import 't.dart';

class DictateBar extends StatelessWidget {
  const DictateBar({super.key, required this.onDone, required this.onCancel, this.writing = false, this.k = 'dict'});
  final VoidCallback onDone, onCancel;

  /// the recording is over and its words are being written
  final bool writing;

  /// the start of the keys ('dict' → dict-bar, dict-cancel, dict-done, dict-waves, dict-writing)
  final String k;

  static String clock(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Widget _round(String key, IconData icon, VoidCallback? on, {required bool main, required String say}) => Semantics(
        button: true,
        label: say,
        child: GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: on,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: main ? Colors.white : const Color(0xFF344054), shape: BoxShape.circle),
            child: Icon(icon, size: 26, color: main ? const Color(0xFF101828) : Colors.white),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        key: Key('$k-bar'),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(color: const Color(0xFF101828), borderRadius: BorderRadius.circular(32), boxShadow: const [BoxShadow(color: Color(0x40101828), blurRadius: 16, offset: Offset(0, 5))]),
        child: Row(children: [
          _round('$k-cancel', Icons.close_rounded, writing ? null : onCancel, main: false, say: bi('Cancel', 'रद्द')),
          const SizedBox(width: 10),
          Expanded(
            child: writing
                ? Row(key: Key('$k-writing'), mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)),
                    const SizedBox(width: 10),
                    Flexible(child: Text(bi('Writing…', 'लिहीत आहे…'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))),
                  ])
                : Row(children: [
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: ValueListenableBuilder<List<double>>(
                          valueListenable: Dictate.i.level,
                          builder: (_, v, __) => CustomPaint(key: Key('$k-waves'), painter: _Waves(v)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ValueListenableBuilder<Duration>(
                      valueListenable: Dictate.i.time,
                      builder: (_, d, __) => Text(clock(d), key: Key('$k-time'), style: const TextStyle(color: Color(0xFFD0D5DD), fontSize: 13.5, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
                    ),
                  ]),
          ),
          const SizedBox(width: 10),
          _round('$k-done', Icons.check_rounded, writing ? null : onDone, main: true, say: bi('Done', 'झाले')),
        ]),
      ),
    );
  }
}

// the loudness of the last moments as upright bars, the newest on the right; before a sound: a row of dots
class _Waves extends CustomPainter {
  _Waves(this.v);
  final List<double> v;
  static const _n = 48;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    final step = size.width / _n, mid = size.height / 2;
    for (var i = 0; i < _n; i++) {
      final at = v.length - _n + i, a = at >= 0 && at < v.length ? v[at] : 0.0;
      final h = 2 + a * (size.height - 4), x = step * (i + .5);
      p.color = Colors.white.withValues(alpha: at < 0 ? .25 : .55 + .45 * a);
      canvas.drawLine(Offset(x, mid - h / 2), Offset(x, mid + h / 2), p);
    }
  }

  @override
  bool shouldRepaint(_Waves old) => !identical(old.v, v);
}
