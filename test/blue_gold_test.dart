import 'dart:io';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// (28-12-2026 – his words: "Keep all blue and gold only") No other colour in the app: a colour written in a screen is blue,
/// gold / cream, or a grey – and red only where something is wrong, deleted, absent or not read yet. The printed papers and PDFs
/// (made for paper) and Google's map pieces are not screens.
bool blueGoldOk(Color c) {
  final h = HSLColor.fromColor(c.withValues(alpha: 1));
  final chroma = [c.r, c.g, c.b].reduce((a, b) => a > b ? a : b) - [c.r, c.g, c.b].reduce((a, b) => a < b ? a : b);
  if (chroma < .09) return true; // a grey, a white, a black
  final d = h.hue;
  return (d >= 190 && d <= 245) || (d >= 18 && d <= 58) || d >= 340 || d <= 17; // blue · gold · red
}

/// (29-12-2026 – his words: "attendance page war je date te hotya te green hvya … agodar jasa hota same"; "Punch in and out green and red adhi hota tasch thew") the greens of ATTENDANCE alone: a day present, PUNCH IN, his face /
/// place found while he marks. Nothing else is green.
const attendanceGreens = {'FF0E7A50', 'FF146C2E', 'FFDDF3E4', 'FF7BE3A7', 'FF1FA566', 'FF45DE8F', 'FF1FB36B', 'FF128A4E', 'FF34C37F', 'FF35C883', 'FF0F8A4F', 'FF2E9A5E', 'FF58D68D', 'FFDCEBDD', 'FF35C98A', 'FF0F7A45'};

const paper = ['lib/core/']; // PDFs, prints, Excel

/// (29-12-2026 – his words: "tula fkt hr modual che changes sangitlel … mechanical adhi jas hot tasach hawa aahe") Vehicle and the modules beside it keep their own colours, as before 3.265.0 – blue and gold are HR's and the common pages'.
const vehicle = ['lib/ui/theme.dart', 'lib/ui/design.dart', 'lib/ui/report_view.dart', 'lib/screens/approvals.dart', 'lib/screens/call.dart', 'lib/screens/home.dart', 'lib/screens/reports.dart', 'lib/screens/slb_admin.dart', 'lib/screens/smart_logbook.dart', 'lib/screens/wa_connect.dart'];

void main() {
  test('every colour of the app\'s screens is blue, gold, a grey – or red for what is wrong', () {
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || vehicle.contains(f.path)) continue;
      final isPaper = paper.any(f.path.startsWith);
      final l = f.readAsLinesSync();
      for (var i = 0; i < l.length; i++) {
        final s = l[i].trimLeft();
        if (s.startsWith('//')) continue;
        if (!isPaper) {
          for (final m in RegExp(r'0x([0-9A-Fa-f]{8})\b').allMatches(s)) {
            if (!s.contains('Color')) continue;
            if (attendanceGreens.contains(m.group(1)!.toUpperCase())) continue;
            final c = Color(int.parse(m.group(1)!, radix: 16));
            if (!blueGoldOk(c)) bad.add('${f.path}:${i + 1} 0x${m.group(1)}');
          }
        }
        if (RegExp(r'\bColors\.(green|lightGreen|teal|purple|deepPurple|pink|lime|cyan|indigo|brown)').hasMatch(s)) bad.add('${f.path}:${i + 1} $s');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
