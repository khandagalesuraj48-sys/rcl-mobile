/* (3.230.0, Mechanical update-359 – his brief "Monthly Diesel & Average Report Enhancement": "Share PDF … Download PDF … only the filtered
 * records, in the same order … date range, site, machinery number, actual average, standard average and status") A REPORT'S SHARE AS A PDF
 * – A4, as many pages as it takes: the title, the company · site · period · when it was made, what is shown ("Showing: Bad …", how many,
 * the order, the filters chosen), then a ruled table – Sr · Machinery (its name / type under it) · Ownership · Diesel (L) · Actual average ·
 * Standard average · Status – in its parts (Bad, More diesel, Good …), the total; the heading row again on every page; "Page n of N".
 * The web's own PDF (App.html makePdf) the same. Written here by hand, as the attendance sheet (attend_pdf.dart): the PDF's own type
 * (Helvetica), so a letter it has no type for is left out (pdfWords). Nothing is counted here – the lines are the report's (RShare). */
import 'dart:convert';
import 'dart:typed_data';

import 'attend_pdf.dart' show pdfFit, pdfWidth, pdfWords, pdfWrap;
import 'rdoc.dart';

class _Pages {
  static const double h = 842;
  final pages = <StringBuffer>[];
  StringBuffer get _b => pages.last;
  static String _n(double v) => v.toStringAsFixed(2);
  static String _rgb(int c) => '${_n(((c >> 16) & 255) / 255)} ${_n(((c >> 8) & 255) / 255)} ${_n((c & 255) / 255)}';

  void add() => pages.add(StringBuffer());
  void box(double x, double y, double bw, double bh, int color) => _b.writeln('${_rgb(color)} rg ${_n(x)} ${_n(h - y - bh)} ${_n(bw)} ${_n(bh)} re f');
  void frame(double x, double y, double bw, double bh, int color, double thick) => _b.writeln('${_rgb(color)} RG ${_n(thick)} w ${_n(x)} ${_n(h - y - bh)} ${_n(bw)} ${_n(bh)} re S');
  void across(double x, double y, double x2, int color, double thick) => _b.writeln('${_rgb(color)} RG ${_n(thick)} w ${_n(x)} ${_n(h - y)} m ${_n(x2)} ${_n(h - y)} l S');

  /// [t] with its baseline at [y] (from the top); [right]: its end at [x].
  void text(String t, double x, double y, double size, int color, {bool bold = false, bool right = false, StringBuffer? on}) {
    final s = pdfWords(t);
    if (s.isEmpty) return;
    final tx = right ? x - pdfWidth(s, size, bold: bold) : x;
    final esc = s.replaceAll('\\', '\\\\').replaceAll('(', '\\(').replaceAll(')', '\\)');
    (on ?? _b).writeln('BT /${bold ? 'F2' : 'F1'} ${_n(size)} Tf ${_rgb(color)} rg ${_n(tx)} ${_n(h - y)} Td ($esc) Tj ET');
  }

  Uint8List file(String title) {
    String info(String v) => pdfWords(v).replaceAll('\\', '\\\\').replaceAll('(', '\\(').replaceAll(')', '\\)');
    final n = pages.length, objs = <List<int>>[];
    // 1 catalog · 2 pages · 3 / 4 the fonts · 5 info · then each page and its content
    objs.add(latin1.encode('<< /Type /Catalog /Pages 2 0 R >>'));
    objs.add(latin1.encode('<< /Type /Pages /Kids [${[for (var i = 0; i < n; i++) '${6 + i * 2} 0 R'].join(' ')}] /Count $n >>'));
    objs.add(latin1.encode('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>'));
    objs.add(latin1.encode('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>'));
    objs.add(latin1.encode('<< /Title (${info(title)}) /Creator (LION ERP) /Producer (LION ERP) >>'));
    for (var i = 0; i < n; i++) {
      final stream = latin1.encode(pages[i].toString());
      objs.add(latin1.encode('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents ${7 + i * 2} 0 R /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> >>'));
      objs.add([...latin1.encode('<< /Length ${stream.length} >>\nstream\n'), ...stream, ...latin1.encode('\nendstream')]);
    }
    final out = BytesBuilder()..add(latin1.encode('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n'));
    final at = <int>[];
    for (var i = 0; i < objs.length; i++) {
      at.add(out.length);
      out
        ..add(latin1.encode('${i + 1} 0 obj\n'))
        ..add(objs[i])
        ..add(latin1.encode('\nendobj\n'));
    }
    final xref = out.length;
    out.add(latin1.encode('xref\n0 ${objs.length + 1}\n0000000000 65535 f \n${[for (final a in at) '${a.toString().padLeft(10, '0')} 00000 n \n'].join()}trailer\n<< /Size ${objs.length + 1} /Root 1 0 R /Info 5 0 R >>\nstartxref\n$xref\n%%EOF\n'));
    return out.toBytes();
  }
}

/// The PDF of what Share carries ([sh]) – the same machinery and order as the screen.
Uint8List reportSharePdf(RShare sh) {
  const ink = 0x0F172A, muted = 0x64748B, line = 0xE2E8F0, headFill = 0xEEF2F7;
  const tones = {'bad': (0xB91C1C, 0xFEE2E2), 'more': (0xB45309, 0xFEF3C7), 'ok': (0x047857, 0xD1FAE5), 'less': (0x065F46, 0xD1FAE5), 'check': (0xC2410C, 0xFFEDD5), 'est': (0x3730A3, 0xE0E7FF), 'na': (0x64748B, 0xEEF1F3)};
  const double m = 34, w = 595.28 - 2 * m, bottom = 842 - m - 22;
  final cw = <double>[24, 108, 60, 56, 74, 74];
  cw.add(w - cw.fold<double>(0, (a, x) => a + x));
  const right = {0, 3};
  final p = _Pages()..add();
  var y = m;
  void head() {
    p.box(m, y, w, 20, headFill);
    var x = m;
    for (var i = 0; i < sh.head.length && i < cw.length; i++) {
      final t = pdfWords(sh.head[i]);
      if (right.contains(i)) {
        p.text(t, x + cw[i] - 5, y + 13.5, 7.6, 0x334155, bold: true, right: true);
      } else {
        p.text(t, x + 5, y + 13.5, 7.6, 0x334155, bold: true);
      }
      x += cw[i];
    }
    y += 20;
  }

  void need(double hh) {
    if (y + hh > bottom) {
      p.add();
      y = m;
      head();
    }
  }

  // the head: the title, who / where / when, what is shown
  for (final l in pdfWrap(pdfWords(sh.title), w, 15, bold: true)) {
    p.text(l, m, y + 15, 15, ink, bold: true);
    y += 19;
  }
  for (final l in pdfWrap(pdfWords(sh.sub), w, 8.5)) {
    p.text(l, m, y + 9, 8.5, muted);
    y += 12;
  }
  y += 6;
  var cx = m;
  for (final (i, c) in sh.chips.indexed) {
    final t = pdfWords(c), cwid = pdfWidth(t, 8.2, bold: true) + 14;
    if (cx + cwid > m + w) {
      cx = m;
      y += 21;
    }
    final red = i == 0 && !t.endsWith(': All');
    p.box(cx, y, cwid, 17, red ? 0xFEF2F2 : 0xFFFFFF);
    p.frame(cx, y, cwid, 17, red ? 0xFCA5A5 : 0xCBD5E1, .8);
    p.text(t, cx + 7, y + 11.6, 8.2, red ? 0xB91C1C : ink, bold: true);
    cx += cwid + 6;
  }
  y += 29;
  head();
  for (final r in sh.rows) {
    final c = r.cells;
    switch (r.kind) {
      case 'part':
        final tn = tones[r.tone] ?? tones['na']!;
        need(18 + 26);
        p.box(m, y, w, 18, tn.$2);
        p.text(c.isEmpty ? '' : c[0], m + 5, y + 12.5, 8.6, tn.$1, bold: true);
        y += 18;
      case 'row':
        String cell(int i) => i < c.length ? c[i] : '';
        final idL = pdfWrap(pdfWords(cell(1)), cw[1] - 10, 8.6, bold: true).take(2).toList();
        final sub = cell(2).isEmpty ? <String>[] : pdfWrap(pdfWords(cell(2)), cw[1] - 10, 7).take(2).toList();
        final owL = pdfWrap(pdfWords(cell(3)), cw[2] - 10, 8).take(2).toList();
        final act = pdfWrap(pdfWords(cell(5)), cw[4] - 10, 8.4, bold: true).take(2).toList();
        final std = pdfWrap(pdfWords(cell(6)), cw[5] - 10, 8.4).take(2).toList();
        final stL = pdfWrap(pdfWords(cell(7)), cw[6] - 10, 7.8, bold: true);
        final hh = [idL.length * 10.5 + sub.length * 8.6, stL.length * 9.6, owL.length * 10.0, act.length * 10.5, std.length * 10.5].reduce((a, b) => a > b ? a : b) + 9;
        need(hh);
        final top = y + 11.5;
        var x = m;
        p.text(cell(0), x + cw[0] - 5, top, 8.4, muted, right: true);
        x += cw[0];
        for (final (i, l) in idL.indexed) {
          p.text(l, x + 5, top + i * 10.5, 8.6, ink, bold: true);
        }
        for (final (i, l) in sub.indexed) {
          p.text(l, x + 5, top + idL.length * 10.5 + i * 8.6 - 1.5, 7, muted);
        }
        x += cw[1];
        for (final (i, l) in owL.indexed) {
          p.text(l, x + 5, top + i * 10, 8, ink);
        }
        x += cw[2];
        p.text(pdfWords(cell(4)), x + cw[3] - 5, top, 8.4, ink, right: true);
        x += cw[3];
        for (final (i, l) in act.indexed) {
          p.text(l, x + 5, top + i * 10.5, 8.4, ink, bold: true);
        }
        x += cw[4];
        for (final (i, l) in std.indexed) {
          p.text(l, x + 5, top + i * 10.5, 8.4, ink);
        }
        x += cw[5];
        final tn = tones[r.tone] ?? tones['na']!;
        for (final (i, l) in stL.indexed) {
          p.text(l, x + 5, top + i * 9.6, 7.8, tn.$1, bold: true);
        }
        y += hh;
        p.across(m, y, m + w, line, .5);
      case 'none':
        need(20);
        p.text(pdfFit(pdfWords(c.isEmpty ? '' : c[0]), w - 10, 8.6), m + 5, y + 14, 8.6, muted);
        y += 20;
      default: // 'total' · 'grand'
        need(20);
        p.box(m, y, w, 20, r.kind == 'grand' ? 0xE2E8F0 : 0xF1F5F9);
        p.text(pdfFit(pdfWords(c.isEmpty ? '' : c[0]), cw[0] + cw[1] + cw[2] - 10, 8.4, bold: true), m + 5, y + 13.5, 8.4, ink, bold: true);
        p.text(pdfWords(c.length > 3 ? c[3] : ''), m + cw[0] + cw[1] + cw[2] + cw[3] - 5, y + 13.5, 8.4, ink, bold: true, right: true);
        y += 20;
    }
  }
  final n = p.pages.length;
  for (var i = 0; i < n; i++) {
    p.text('LION ERP - Mechanical', m, 842 - m + 16, 7.5, muted, on: p.pages[i]);
    p.text('Page ${i + 1} of $n', m + w, 842 - m + 16, 7.5, muted, right: true, on: p.pages[i]);
  }
  return p.file(sh.title);
}
