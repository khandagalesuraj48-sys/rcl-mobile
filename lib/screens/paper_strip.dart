/* (3.241.0 – his words of 18-12-2026: "approval krtana baki sagle te pn asaw approve and refuse nantr chattong and proper atatchment show hoyla hawa ata
 * te paper as diste te nit disaw ptkn"; his app pictures approved) A LEAVE'S PAPERS SHOWN AT ONCE – on the request itself, for him and for whoever decides
 * it: each paper a tile (a photo with its own picture, a PDF with its sign and name); a touch opens it full screen INSIDE the app (FileViewer – pinch,
 * swipe, every page of a PDF). Read with rcl-hr `myLeaveFiles` (the people who may look – its PR #251) and `myLeaveFileLink` (a link of 5 minutes);
 * nothing is kept on the phone. A paper that cannot be drawn keeps its sign; a list that cannot be read says so in one line. */
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/hr_skin.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'my_docs.dart' show FileViewer, ViewFile;
import '../ui/tokens.dart';

String _t(String en, String mr) => Lang.i.pair(en, mr);

class PaperStrip extends StatefulWidget {
  const PaperStrip({super.key, required this.ask, required this.request, this.count = 0, this.size = 92, this.download = false});
  final HrAsk ask;

  /// the leave request's id
  final Object? request;

  /// how many papers the list says (the tiles drawn while they are read)
  final int count;
  final double size;

  /// his own papers: the viewer may save them
  final bool download;
  @override
  State<PaperStrip> createState() => _PaperStripState();
}

class _PaperStripState extends State<PaperStrip> {
  List<Map> files = [];
  bool read = false;
  String err = '';
  final Map<Object?, Uint8List?> _pics = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = await widget.ask({'action': 'myLeaveFiles', 'request': widget.request});
      if (!mounted) return;
      setState(() {
        files = [for (final f in (j['files'] as List? ?? const []).whereType<Map>()) f];
        read = true;
      });
      for (final f in files) {
        if ('${f['mime'] ?? ''}'.contains('pdf')) continue;
        _picture(f);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          read = true;
          err = errText(e);
        });
      }
    }
  }

  // a photo's own picture for its tile – asked once; nothing drawn when it cannot be
  Future<void> _picture(Map f) async {
    try {
      final link = '${(await widget.ask({'action': 'myLeaveFileLink', 'file': f['id']}))['url']}';
      if (!mounted) return;
      final b = await SessionScope.read(context).api.fileBytes(link);
      if (mounted) setState(() => _pics[f['id']] = b);
    } catch (_) {/* its sign stays */}
  }

  Future<String> _link(Map f) async => '${(await widget.ask({'action': 'myLeaveFileLink', 'file': f['id']}))['url']}';

  void _view(int at) => Navigator.of(context).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => FileViewer(title: _t('Leave attachment', 'रजेचा कागद'), start: at, download: widget.download, files: [
          for (final f in files) ViewFile(name: '${f['name'] ?? _t('Paper', 'कागद')}', mime: '${f['mime'] ?? ''}', sub: '', link: () => _link(f)),
        ]),
      ));

  Widget _tile(int i, Map? f) {
    final pdf = f != null && '${f['mime'] ?? ''}'.contains('pdf'), pic = f == null ? null : _pics[f['id']], w = widget.size, h = widget.size * 1.2;
    final name = f == null ? '' : '${f['name'] ?? ''}';
    final label = f == null ? '' : pdf ? 'PDF' : _t('Photo', 'Photo');
    return GestureDetector(
      key: Key('ps-${widget.request}-$i'),
      behavior: HitTestBehavior.opaque,
      onTap: f == null ? null : () => _view(i),
      child: Container(
        width: w,
        height: h,
        margin: const EdgeInsets.only(right: DS.s2 + 2),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: fillOf(sk.card), borderRadius: BorderRadius.circular(14), border: Border.all(color: sk.line), boxShadow: [BoxShadow(color: sk.shadowColor, blurRadius: 8, offset: const Offset(0, 2))]),
        child: Column(children: [
          Expanded(
            child: f == null
                ? Container(color: fillOf(sk.blank))
                : pic != null
                    ? SizedBox.expand(child: Image.memory(pic, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => _sign(pdf)))
                    : _sign(pdf),
          ),
          Container(
            height: 26,
            width: double.infinity,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(color: fillOf(sk.blank), border: Border(top: BorderSide(color: sk.line))),
            child: m.Text(name.isEmpty ? label : '$label · $name', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
          ),
        ]),
      ),
    );
  }

  Widget _sign(bool pdf) => Container(
        color: pdf ? C.bg : fillOf(sk.blank),
        alignment: Alignment.center,
        child: Icon(pdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined, size: widget.size * .36, color: pdf ? C.bad : sk.link),
      );

  @override
  Widget build(BuildContext context) {
    if (read && files.isEmpty && err.isEmpty) return const SizedBox.shrink();
    return Column(key: Key('ps-${widget.request}'), crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.only(top: DS.s3, bottom: DS.s2),
        child: m.Text(_t('Papers · touch one to open it', 'कागद · उघडायला touch करा'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
      ),
      if (err.isNotEmpty) m.Text(err, style: TextStyle(fontSize: 13, color: sk.faint))
      else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            if (!read) for (var i = 0; i < (widget.count > 0 ? widget.count : 1); i++) _tile(i, null),
            for (final (i, f) in files.indexed) _tile(i, f),
          ]),
        ),
    ]);
  }
}
