/* MESSAGES (3.265.0, 28-12-2026 – his words: "my team madhe koni attendace he mrk kelet tith diste late aahe … tithun direct message pn deta yawa … pratek gosti sathi direct employe sobat connect krta yaw kuthun pn ani te mesages eka thikani
 * chat sarke store hotil … nuste chat nahi tr attchment pn add krta ywet … jithe jithe chatting hoil tithe"; his approved pictures). The server: rcl-hr lib/act_chat.js – who may write to whom, who reads what.
 *   MessagesScreen – one place: his conversations (the unread first in bold), and the questions / answers of his requests (leave, a day set right, a punch from outside) – one pressed opens the request itself
 *   ChatScreen     – one conversation: older messages on "Older messages", what a message is about ("IN 09:22 · 22 min late"), photos and PDFs opened inside the app; a message that did not go stays with "Send again" (the same number: never twice)
 *   openChat       – from My team: straight to that person
 *   FileHold, FilesRow, ChatFiles – attachments, the same in EVERY chat (also req_talk.dart: the question of "Send back" and its answer – [FileHold.lines] carries them in the text, lib/chatfile.js takes them off)
 *   WORK CHAT (3.267.0, 29-12-2026 – his words: "he chat whats app sarke nasel … kam related te chats astil, kam zal ki prt tya vihaywar charcha nahi, nehmi pending warti completed khali jatil"; his approved pictures Final_8, Final_9; rcl-hr step 53):
 *   a chat begins with what it is about ([_TopicScreen]: leave · attendance · task · document · advance or loan · site work); Pending on top, Completed under it; the leave decided / the task accepted / "Mark as completed" closes it –
 *   it can then only be read. Every question to the server says `v: 2`; the chats of before have no subject and are read only.
 *   LOCKED END TO END (core/chat_seal.dart): the words and the files of a conversation are sealed on this phone and opened on the two phones only. The questions of a request are the approval's own and are not of this.
 *   PinScreen      – his 6-digit PIN (his choice): the old messages on a new phone
 * Nothing of a conversation is kept on the phone. */
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../core/attend.dart' show indiaDay;
import '../core/api.dart' show ApiError;
import '../core/chat_seal.dart';
import '../core/chat_voice.dart';
import '../core/ds.dart';
import '../core/my_work.dart' show workJpg;
import '../core/net.dart' show w3;
import '../core/notes.dart' show Notes;
import '../core/session.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/royal.dart';
import '../ui/royal_kit.dart';
import '../ui/theme.dart' show royal;
import '../ui/scope.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attach_box.dart' show pickAttFiles;
import 'attend_reqs.dart' show HrAsk;
import 'hr_me.dart' show hrFace;
import 'hr_shell.dart' show hrAsk;
import 'my_docs.dart' show FileViewer, ViewFile;
import 'my_requests.dart' show MyRequestsScreen;
import 'my_tasks.dart' show TaskScreen, askTaskDone, taskPill;
import 'work_team.dart' show GiveTaskScreen;

String _s(Object? v) => '${v ?? ''}';
Map _m(Object? v) => v is Map ? v : const {};
List<Map> _l(Object? v) => [for (final x in (v as List? ?? const []).whereType<Map>()) x];
int _i(Object? v) => v is num ? v.toInt() : 0;
DateTime? _india(Object? at) => DateTime.tryParse(_s(at))?.toUtc().add(const Duration(hours: 5, minutes: 30));
String _two(int v) => v.toString().padLeft(2, '0');
String _clock(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';
String _ymd(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// "09:29" today, "Yesterday", "24 Dec"
String chatWhen(Object? at, {bool day = false}) {
  final d = _india(at);
  if (d == null) return '';
  final now = DateTime.parse('${indiaDay(DateTime.now().millisecondsSinceEpoch)}T00:00:00Z'), n = now.difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (n == 0) return day ? w3('Today', 'आज', 'आज') : _clock(d);
  if (n == 1) return w3('Yesterday', 'काल', 'कल');
  return dayName(_ymd(d));
}

/* ───────── attachments ───────── */

/// The files of one message / question / answer. Each is sent to HR's private store as soon as it is chosen; [lines] – how they stand in a text of a request.
class FileHold extends ChangeNotifier {
  FileHold(this.ask, this.put, {this.locked = false, this.via = 'chatFileUrl'});

  /// which action of HR gives the place (a task: 'workFileUrl')
  final String via;

  /// a conversation: each file is sealed on this phone before it is sent
  final bool locked;
  final HrAsk ask;
  final Future<void> Function(String url, List<int> bytes, String type) put;
  static const max = 6;
  final List<HeldFile> files = [];
  String err = '';
  bool get busy => files.any((f) => f.path.isEmpty);
  String get lines => files.map((f) => '\n[[file:${f.path}|${f.name.replaceAll(RegExp(r'[\[\]|\r\n]'), ' ')}]]').join();
  List<Map> get body => [for (final f in files) {'path': f.path, 'name': f.name, 'size': f.bytes?.length ?? 0, if (via == 'workFileUrl') 'kind': f.pdf ? 'pdf' : 'photo'}];

  /// what stands of them INSIDE the sealed message, in the same order
  List<Map> get inner => [for (final f in files) {'k': f.key, 'n': f.name, 't': f.voice > 0 ? 'voice' : f.pdf ? 'pdf' : 'photo', if (f.voice > 0) 'd': f.voice}];

  Future<void> pick(String how) async {
    err = '';
    try {
      for (final x in await pickAttFiles(how, max - files.length)) {
        if (files.length >= max) break;
        final f = HeldFile(x.name.length > 100 ? x.name.substring(0, 100) : x.name, how == 'pdf' || x.name.toLowerCase().endsWith('.pdf') || (x.bytes.length > 4 && x.bytes[0] == 0x25 && x.bytes[1] == 0x50 && x.bytes[2] == 0x44 && x.bytes[3] == 0x46), x.bytes);
        if (f.pdf && x.bytes.length > 10 << 20) {
          err = w3('The PDF is over 10 MB.', 'PDF 10 MB पेक्षा मोठी आहे.', 'PDF 10 MB से बड़ी है।');
          continue;
        }
        files.add(f);
        notifyListeners();
        await _send(f);
      }
    } catch (e) {
      err = errText(e);
    }
    notifyListeners();
  }

  Future<void> voice(Uint8List b, int seconds) async {
    final f = HeldFile('Voice.m4a', false, b)..voice = math.max(1, seconds);
    files.add(f);
    notifyListeners();
    await _send(f);
  }

  Future<void> _send(HeldFile f) async {
    try {
      final b = f.pdf || f.voice > 0 ? f.bytes! : await workJpg(f.bytes!);
      if (locked) {
        final x = await ChatSeal.sealFile(b), u = await ask({'action': 'chatFileUrl', 'kind': 'bin'});
        await put(_s(u['url']), x.bytes, 'application/octet-stream');
        f
          ..bytes = b
          ..key = x.key
          ..path = _s(u['path']);
        notifyListeners();
        return;
      }
      final u = await ask({'action': via, 'kind': f.pdf ? 'pdf' : 'photo'});
      await put(_s(u['url']), b, f.pdf ? 'application/pdf' : 'image/jpeg');
      f
        ..bytes = b
        ..path = _s(u['path']);
    } catch (e) {
      files.remove(f);
      err = errText(e);
    }
    notifyListeners();
  }

  void remove(HeldFile f) {
    files.remove(f);
    notifyListeners();
  }

  void clear() {
    files.clear();
    err = '';
    notifyListeners();
  }
}

class HeldFile {
  HeldFile(this.name, this.pdf, this.bytes);
  final String name;
  final bool pdf;
  Uint8List? bytes;

  /// its own key (a conversation) · how many seconds (a voice)
  String key = '';
  int voice = 0;

  /// where it lies in HR's store ('' – still on its way)
  String path = '';
}

/// (3.267.0 – his approved picture "Attachments") the ONE sheet of every attachment: Camera · Gallery · Files
/// [title]: for what (a document's name); [pdf] false: photos only (his own photo). Gives 'camera' / 'gallery' / 'files' / null.
Future<String?> askAttach(BuildContext context, {String title = '', String sub = '', bool pdf = true}) => showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30)), side: BorderSide(color: Color(0xFFD9A93F), width: 1.5)),
      builder: (c) {
        Widget one(String k, String back, IconData icon, String t, String s, bool gold) => Expanded(
              child: Semantics(
                button: true,
                child: GestureDetector(
                  key: Key('att-$k'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(c).pop(back),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 66, height: 66, alignment: Alignment.center, decoration: BoxDecoration(gradient: gold ? sk.fill : (sk.dark ? Royal.graphite : Royal.blue), borderRadius: BorderRadius.circular(22)), child: Icon(icon, size: 29, color: gold ? Sk.goldInk : Royal.gold)),
                    const SizedBox(height: DS.s2 + 2),
                    m.Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)),
                    m.Text(s, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: sk.muted)),
                  ]),
                ),
              ),
            );
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s5),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              m.Text(title.isEmpty ? w3('Add attachment', 'Photo / PDF जोडा', 'Photo / PDF जोड़ें') : title, style: royal(20, sk.ink)),
              const SizedBox(height: 2),
              m.Text(sub.isNotEmpty ? sub : pdf ? w3('Photo or PDF', 'Photo किंवा PDF', 'Photo या PDF') : w3('Photo', 'Photo', 'Photo'), style: TextStyle(fontSize: 13.5, color: sk.muted, height: 1.35)),
              const SizedBox(height: DS.s5),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                one('camera', 'camera', Icons.photo_camera_rounded, w3('Camera', 'Camera', 'Camera'), w3('Take a photo', 'Photo काढा', 'Photo लें'), false),
                one('gallery', 'gallery', Icons.photo_library_rounded, w3('Gallery', 'Gallery', 'Gallery'), w3('Choose photos', 'Photo निवडा', 'Photo चुनें'), true),
                if (pdf) one('pdf', 'files', Icons.picture_as_pdf_rounded, w3('Files', 'Files', 'Files'), w3('PDF or image', 'PDF किंवा photo', 'PDF या photo'), false),
              ]),
              const SizedBox(height: DS.s5),
              rkButton(w3('Cancel', 'नको', 'रद्द करें'), key: const Key('att-no'), kind: RK.line, onTap: () => Navigator.of(c).pop()),
            ]),
          ),
        );
      },
    );

/// What is attached and not sent yet, each with ✕; its fault under it.
class FilesRow extends StatelessWidget {
  const FilesRow(this.hold, {super.key, this.button = false});
  final FileHold hold;

  /// with its own "Attach a photo or PDF" (a request's question / answer; a conversation has the clip beside the box)
  final bool button;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: hold,
        builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (button) _tiles(context),
          if (!button && hold.files.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: DS.s2),
              child: Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
                for (final (i, f) in hold.files.indexed)
                  Container(
                    constraints: const BoxConstraints(maxWidth: 220, minHeight: 44),
                    padding: const EdgeInsets.only(left: DS.s2),
                    decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(DS.s3)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      f.path.isEmpty ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(f.pdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded, size: 19, color: sk.link),
                      const SizedBox(width: 7),
                      Flexible(child: m.Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.ink))),
                      IconButton(key: Key('held-x-$i'), tooltip: w3('Remove', 'काढा', 'हटाएँ'), iconSize: 18, onPressed: () => hold.remove(f), icon: Icon(Icons.close_rounded, color: sk.muted)),
                    ]),
                  ),
              ]),
            ),
          if (hold.err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s1), child: m.Text(hold.err, key: const Key('held-err'), style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.error))),
        ]),
      );

  Widget _tiles(BuildContext context) => AttachTiles(
        key: const Key('held-tiles'),
        files: [for (final f in hold.files) (name: f.name, pdf: f.pdf, bytes: f.bytes, ready: f.path.isNotEmpty)],
        room: hold.files.length < FileHold.max,
        removeKey: 'held-x',
        addKey: 'att-add',
        onRemove: (i) => hold.remove(hold.files[i]),
        onAdd: () async {
          final h = await askAttach(context);
          if (h != null) await hold.pick(h);
        },
      );
}

/// (3.267.0 – his approved picture "Attachments") each file a tile with its ✕ and its name, a dashed gold "Add" after them.
/// A NEW form with files takes this (or [FilesRow]) – never a row of its own.
class AttachTiles extends StatelessWidget {
  const AttachTiles({super.key, required this.files, required this.onAdd, required this.onRemove, this.room = true, this.enabled = true, this.removeKey = 'at-x', this.addKey = 'at-add', this.need = false});
  final List<({String name, bool pdf, Uint8List? bytes, bool ready})> files;
  final VoidCallback onAdd;
  final void Function(int) onRemove;
  final bool room, enabled, need;
  final String removeKey, addKey;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: DS.s1),
        child: Wrap(spacing: DS.s3, runSpacing: DS.s3, children: [
          for (final (i, f) in files.indexed)
            SizedBox(
              width: 92,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          color: f.pdf ? const Color(0xFFB9473B) : sk.blank,
                          alignment: Alignment.center,
                          child: !f.ready
                              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                              : f.pdf
                                  ? const Icon(Icons.picture_as_pdf_rounded, size: 36, color: Colors.white)
                                  : f.bytes == null
                                      ? Icon(Icons.image_rounded, size: 34, color: sk.muted)
                                      : Image.memory(f.bytes!, width: 92, height: 92, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => Icon(Icons.image_rounded, size: 34, color: sk.muted)),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -8,
                      top: -8,
                      child: Semantics(
                        button: true,
                        label: w3('Remove', 'काढा', 'हटाएँ'),
                        child: GestureDetector(
                          key: Key('$removeKey-$i'),
                          behavior: HitTestBehavior.opaque,
                          onTap: enabled ? () => onRemove(i) : null,
                          child: Padding(padding: const EdgeInsets.all(4), child: Container(width: 27, height: 27, decoration: BoxDecoration(shape: BoxShape.circle, color: sk.card, border: Border.all(color: sk.line), boxShadow: sk.shadow), child: Icon(Icons.close_rounded, size: 16, color: lateInk()))),
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: DS.s1),
                m.Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: sk.muted)),
              ]),
            ),
          if (room)
            Semantics(
              button: true,
              label: w3('Add attachment', 'Photo / PDF जोडा', 'Photo / PDF जोड़ें'),
              child: GestureDetector(
                key: Key(addKey),
                behavior: HitTestBehavior.opaque,
                onTap: enabled ? onAdd : null,
                child: CustomPaint(
                  painter: _Dashes(need ? const Color(0xFFB3261E) : const Color(0xFFD9A93F)),
                  child: SizedBox(
                    width: 92,
                    height: 92,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_rounded, size: 26, color: waitInk()), FittedBox(child: m.Text(w3('Add', 'जोडा', 'जोड़ें'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: waitInk())))]),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// a dashed gold edge
class _Dashes extends CustomPainter {
  const _Dashes(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final x in (Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), const Radius.circular(20)))).computeMetrics()) {
      for (var d = 0.0; d < x.length; d += 11) {
        canvas.drawPath(x.extractPath(d, d + 6.5), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.c != c;
}

/// The files of a message that was sent – pressed: opened inside the app.
class ChatFiles extends StatelessWidget {
  const ChatFiles(this.files, {super.key, this.light = false});
  final List<Map> files;
  final bool light;
  @override
  Widget build(BuildContext context) => files.isEmpty
      ? const SizedBox.shrink()
      : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          for (final (i, f) in files.indexed)
            if (f['k'] == 'voice') _VoicePlay(f, light: light) else GestureDetector(
              key: Key('chat-file-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final s = SessionScope.read(context);
                Navigator.of(context).push(MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => FileViewer(title: w3('Attached', 'जोडलेले', 'जुड़ा हुआ'), start: i, files: [
                          for (final x in files) ViewFile(name: _s(x['n']).isEmpty ? 'Photo' : _s(x['n']), mime: x['k'] == 'pdf' ? 'application/pdf' : 'image/jpeg', sub: '', link: () async => _s((await hrAsk(s, {'action': 'chatFile', 't': x['t']}))['url']), data: x['key'] == null ? null : () => _bytes(s, x)),
                        ])));
              },
              child: f['key'] != null && f['k'] == 'photo' ? _SealedPic(f) : Container(
                constraints: const BoxConstraints(minHeight: 44),
                margin: const EdgeInsets.only(top: DS.s1 + 2),
                padding: const EdgeInsets.symmetric(horizontal: DS.s2 + 2, vertical: DS.s2),
                decoration: BoxDecoration(color: light ? const Color(0x24FFFFFF) : sk.blank, borderRadius: BorderRadius.circular(DS.s3)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(f['k'] == 'pdf' ? Icons.picture_as_pdf_rounded : Icons.image_rounded, size: 21, color: light ? const Color(0xFFF1D27A) : sk.link),
                  const SizedBox(width: DS.s2),
                  Flexible(child: m.Text(_s(f['n']).isEmpty ? 'Photo' : _s(f['n']), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: light ? Colors.white : sk.ink))),
                ]),
              ),
            ),
        ]);
}

final _opened = <String, Uint8List>{};

/// a sealed file: fetched, opened on this phone; the last few stay in memory
Future<Uint8List> _bytes(Session s, Map f) async {
  final k = _s(f['key']), had = _opened[k];
  if (had != null) return had;
  final u = await hrAsk(s, {'action': 'chatFile', 't': f['t']}), b = await ChatSeal.openFile(await s.api.fileBytes(_s(u['url'])), k);
  if (_opened.length > 24) _opened.remove(_opened.keys.first);
  return _opened[k] = b;
}

class _SealedPic extends StatefulWidget {
  const _SealedPic(this.f);
  final Map f;
  @override
  State<_SealedPic> createState() => _SealedPicState();
}

class _SealedPicState extends State<_SealedPic> {
  Uint8List? b;
  bool bad = false;
  @override
  void initState() {
    super.initState();
    _bytes(SessionScope.read(context), widget.f).then((x) {
      if (mounted) setState(() => b = x);
    }, onError: (_) {
      if (mounted) setState(() => bad = true);
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 220, height: 165, child: b != null ? Image.memory(b!, fit: BoxFit.cover, gaplessPlayback: true) : ColoredBox(color: const Color(0x22808FB5), child: Icon(bad ? Icons.refresh_rounded : Icons.image_outlined, color: const Color(0xFF8FA0CC))))),
      );
}

class _VoicePlay extends StatefulWidget {
  const _VoicePlay(this.f, {required this.light});
  final Map f;
  final bool light;
  @override
  State<_VoicePlay> createState() => _VoicePlayState();
}

class _VoicePlayState extends State<_VoicePlay> {
  VideoPlayerController? v;
  File? file;
  bool busy = false;
  @override
  void dispose() {
    v?.dispose();
    file?.delete().catchError((Object _) => file!);
    super.dispose();
  }

  Future<void> _press() async {
    if (busy) return;
    if (v != null) {
      if (v!.value.isPlaying) {
        await v!.pause();
      } else {
        if (v!.value.position >= v!.value.duration) await v!.seekTo(Duration.zero);
        await v!.play();
      }
      if (mounted) setState(() {});
      return;
    }
    setState(() => busy = true);
    try {
      final b = await _bytes(SessionScope.read(context), widget.f), p = File('${(await getTemporaryDirectory()).path}/play_${DateTime.now().microsecondsSinceEpoch}.m4a');
      await p.writeAsBytes(b, flush: true);
      file = p;
      final c = VideoPlayerController.file(p);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      c.addListener(() {
        if (mounted) setState(() {});
      });
      v = c;
      await c.play();
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.light ? Colors.white : sk.ink, on = v?.value.isPlaying == true, all = _i(widget.f['d']), at = v?.value.position.inSeconds ?? 0, len = v?.value.duration.inMilliseconds ?? 0;
    return SizedBox(
      width: 210,
      child: Row(children: [
        IconButton(
          key: const Key('voice-play'),
          tooltip: on ? w3('Stop', 'थांबवा', 'रोकें') : w3('Listen', 'ऐका', 'सुनें'),
          onPressed: _press,
          style: IconButton.styleFrom(backgroundColor: const Color(0xFFDDAD40), foregroundColor: Sk.goldInk),
          icon: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(on ? Icons.pause_rounded : Icons.play_arrow_rounded),
        ),
        const SizedBox(width: 6),
        Expanded(child: LinearProgressIndicator(value: len > 0 ? (v!.value.position.inMilliseconds / len).clamp(0, 1).toDouble() : 0, minHeight: 4, borderRadius: BorderRadius.circular(2), color: const Color(0xFFDDAD40), backgroundColor: ink.withValues(alpha: .2))),
        const SizedBox(width: 8),
        m.Text(_mmss(on ? at : all), style: TextStyle(fontSize: 12, color: ink)),
      ]),
    );
  }
}

String _mmss(int s) => '${s ~/ 60}:${_two(s % 60)}';

/// This phone's keys are there and the server knows the public one. false: the phone's safe does not answer.
Future<bool> _keysReady(Session s, HrAsk ask, String serverKid) async {
  try {
    await ChatSeal.i.open(s.email);
    if (serverKid != ChatSeal.i.kid) await ask({'action': 'chatKey', 'kid': ChatSeal.i.kid, 'pub': ChatSeal.i.pub});
    return true;
  } catch (_) {
    return false;
  }
}

/// messages opened on this phone (a sealed one that this phone cannot open: shut)
Future<List<Map>> _readMsgs(Object? l) async {
    final out = <Map>[];
    for (final x in _l(l)) {
      final o = x['enc'] is Map ? await ChatSeal.i.read(x['enc']) : null, inner = _l(o?['f']), f = _l(x['files']);
      out.add({
        ...x,
        if (x['enc'] is Map) 'shut': o == null,
        if (o != null) ...{
          'text': _s(o['t']),
          'reply': o['r'],
          'files': [for (var i = 0; i < f.length && i < inner.length; i++) {'k': inner[i]['t'], 'n': inner[i]['n'], 'd': inner[i]['d'], 'key': inner[i]['k'], 't': f[i]['t']}],
        } else if (x['enc'] is Map) 'files': const [],
      });
    }
    return out;
  }

/// (3.267.0) THE POP-UP (screens/pop_cards.dart): the chats with something he has not read, opened on this phone – nothing is marked as read by it
Future<List<Map>> chatPops(Session s, HrAsk ask) async {
  final r = await ask({'action': 'chatPop'}), l = _l(r['rows']);
  if (l.isEmpty) return const [];
  ChatSeal.i.learn(r['keys']);
  if (!await _keysReady(s, ask, _s(r['my_kid']))) return const [];
  return [for (final x in l) if (x['topic'] is Map) {...x, 'msgs': await _readMsgs(x['msgs']), 'quote': x['quote'] is Map ? (await _readMsgs([x['quote']])).first : null}];
}

/// his answer given on the pop-up: sealed for the other phone, as from the conversation itself
Future<void> chatAnswer(HrAsk ask, Map chat, String text, {FileHold? hold, required String cid}) async {
  final inner = hold?.inner ?? const <Map>[];
  await ask({'action': 'chatSend', 'v': 2, 'id': chat['id'], 'enc': await ChatSeal.i.seal({'t': text, if (inner.isNotEmpty) 'f': inner}, _s(chat['kid'])), 'kind': inner.isEmpty ? 'text' : _s(inner.first['t']), 'files': hold?.body ?? const <Map>[], 'client_id': cid});
}

String chatNewId() => _Out('', const [], const [], null, null).cid;

String _kindWord(String k) => switch (k) { 'photo' => 'Photo', 'pdf' => 'PDF', 'voice' => w3('Voice message', 'आवाजाचा message', 'आवाज़ का message'), _ => '' };
String lockedWords() => w3('Locked – it was sent to your other phone', 'Lock आहे – तुमच्या दुसऱ्या फोनवर आला होता', 'Lock है – आपके दूसरे फ़ोन पर आया था');

/* ───────── what a chat is about ───────── */
IconData topicIcon(String k) => switch (k) {
      'leave' => Icons.event_note_rounded,
      'attendance' || 'regularize' || 'outside_punch' => Icons.edit_calendar_rounded,
      'task' => Icons.task_alt_rounded,
      'quick' => Icons.timer_rounded,
      'document' => Icons.folder_rounded,
      'loan' => Icons.account_balance_wallet_rounded,
      _ => Icons.engineering_rounded
    };
String topicKind(String k) => switch (k) {
      'leave' => w3('Leave', 'रजा', 'छुट्टी'),
      'attendance' => w3('Attendance', 'हजेरी', 'हाज़िरी'),
      'regularize' => w3('Regularization', 'Regularization', 'Regularization'),
      'outside_punch' => w3('Outside punch', 'बाहेरून punch', 'बाहर से punch'),
      'task' => w3('Task', 'काम', 'काम'),
      'quick' => 'Quick chat',
      'document' => w3('Document', 'कागदपत्र', 'दस्तावेज़'),
      'loan' => w3('Advance or loan', 'Advance किंवा loan', 'Advance या loan'),
      _ => w3('Site work', 'साइटचे काम', 'साइट का काम')
    };

/// "4 – 5 January" / "28 December"
String topicDays(String a, [String b = '']) {
  final x = DateTime.tryParse('${a}T00:00:00Z'), y = DateTime.tryParse('${b}T00:00:00Z');
  if (x == null) return '';
  String full(DateTime d) => longDay(d).split(', ').last;
  if (y == null || b == a) return full(x);
  return x.month == y.month ? '${x.day} – ${full(y)}' : '${full(x)} – ${full(y)}';
}

/// what of it: the days, the task's words, the document …
String topicWhat(Map t) {
  final i = _m(t['info']);
  return switch (_s(t['kind'])) {
    'leave' => topicDays(_s(i['from']), _s(i['to'])),
    'attendance' => topicDays(_s(i['day'])),
    'loan' => i['k'] == 'advance' ? w3('Salary advance', 'पगार advance', 'वेतन advance') : 'Loan',
    _ => _s(t['title'])
  };
}

/// Pending · Approved · Rejected · Completed …
(String, String) topicState(Map t) {
  final c = _m(t['closed']);
  if (c.isEmpty) return (w3('Pending', 'बाकी', 'बाक़ी'), 'y');
  return switch (_s(c['why'])) {
    'approved' => (w3('Approved', 'मंजूर', 'मंज़ूर'), 'g'),
    'refused' => (w3('Rejected', 'नाकारले', 'नामंज़ूर'), 'r'),
    'cancelled' => (w3('Cancelled', 'रद्द', 'रद्द'), ''),
    _ => (w3('Completed', 'पूर्ण', 'पूरा'), 'g')
  };
}

/// The subject over a conversation and on a pop-up.
class TopicCard extends StatelessWidget {
  const TopicCard(this.t, {super.key});
  final Map t;
  @override
  Widget build(BuildContext context) {
    final k = _s(t['kind']), i = _m(t['info']), n = i['days'] is num ? i['days'] as num : 0, st = topicState(t), titled = _s(t['title']).isNotEmpty, days = n == n.roundToDouble() ? '${n.round()}' : '$n';
    final today = indiaDay(DateTime.now().millisecondsSinceEpoch), due = _s(i['due']);
    final sub = titled
        ? [topicKind(k), if (due.isNotEmpty) due == today ? w3('Due today', 'आजपर्यंत', 'आज तक') : w3('Due ${dayName(due)}', '${dayName(due)} पर्यंत', '${dayName(due)} तक')].join(' • ')
        : [topicWhat(t), if (k == 'leave' && n > 0) n == 1 ? w3('1 day', '1 दिवस', '1 दिन') : w3('$days days', '$days दिवस', '$days दिन')].where((x) => x.isNotEmpty).join(' • ');
    return Container(
      key: const Key('topic-card'),
      padding: const EdgeInsets.fromLTRB(13, 10, 11, 10),
      decoration: BoxDecoration(color: sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFFFAEE), borderRadius: BorderRadius.circular(16), border: Border.all(color: sk.dark ? const Color(0x55C8A664) : const Color(0xFFEBD9A6))),
      child: Row(children: [
        Icon(topicIcon(k), size: 23, color: waitInk()),
        const SizedBox(width: DS.s2 + 2),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(titled ? _s(t['title']) : k == 'leave' ? w3('Leave request', 'रजेचा अर्ज', 'छुट्टी की अर्ज़ी') : topicKind(k), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.ink, height: 1.25)),
            if (sub.isNotEmpty) m.Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
          ]),
        ),
        const SizedBox(width: DS.s2),
        rkTag(st.$1, st.$2, key: const Key('topic-state')),
      ]),
    );
  }
}

/// the last words of each chat of a list, opened on this phone
Future<Map> openLast(Map r) async {
  for (final x in _l(r['rows'])) {
    if (x['enc'] is! Map) continue;
    final o = await ChatSeal.i.read(x['enc']), t = _s(o?['t']);
    x['last'] = o == null ? lockedWords() : t.isNotEmpty ? t : _kindWord(_s(x['kind']));
  }
  return r;
}

/* ───────── the one place ───────── */
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, required this.ask, this.onRead, this.top});
  final HrAsk ask;

  /// what stands over the list (the tabs of My tasks)
  final Widget? top;

  /// how many are unread now (the bar's count)
  final void Function(int unread)? onRead;
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  Map? j;
  String err = '', q = '';
  String _known = '-';

  @override
  void initState() {
    super.initState();
    Notes.i.changed.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    Notes.i.changed.removeListener(_load);
    super.dispose();
  }

  bool _on = false, _more = false;
  Future<void> _load() async {
    if (_on) {
      _more = true;
      return;
    }
    _on = true;
    try {
      final r = await widget.ask({'action': 'chatList', 'v': 2});
      ChatSeal.i.learn(r['keys']);
      if (mounted) await _keysReady(SessionScope.read(context), widget.ask, _known);
      _known = ChatSeal.i.kid;
      await openLast(r);
      if (mounted) {
        setState(() {
          j = r;
          err = '';
        });
        widget.onRead?.call(_i(r['unread']));
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
    _on = false;
    if (_more && mounted) {
      _more = false;
      unawaited(_load());
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(hrRoute<void>(page));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final l = matesOf(j ?? const {}, q);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(key: const Key('msg-page'), physics: const AlwaysScrollableScrollPhysics(), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
        if (widget.top != null) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: widget.top),
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s2), child: InfoLine(err, bad: true, help: false, key: const Key('msg-err'))),
        if (j == null && err.isEmpty) const SkeletonList(tiles: 0, rows: 5),
        if (j != null && l.isEmpty && q.isEmpty)
          rkEmpty(Icons.forum_rounded, w3('No chat yet', 'अजून chat नाही', 'अभी कोई chat नहीं'), w3('Press New to assign a task or to start a chat.', 'New दाबा: काम द्या किंवा chat सुरू करा.', 'New दबाएँ: काम दें या chat शुरू करें।'), key: const Key('msg-none')),
        if (j != null && (l.isNotEmpty || q.isNotEmpty)) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: _searchBox(const Key('msg-q'), w3('Search a name, task or message', 'नाव, काम किंवा message शोधा', 'नाम, काम या message खोजें'), (v) => setState(() => q = v))),
        if (l.isNotEmpty)
          Container(
            decoration: sk.box(radius: 24),
            clipBehavior: Clip.antiAlias,
            child: Material(type: MaterialType.transparency, child: Column(children: [for (final (i, p) in l.indexed) _row(p, last: i == l.length - 1)])),
          ),
        // what was written: the words are opened and searched on this phone
        if (q.length >= 2 && j != null) FoundWords(key: const Key('msg-found'), ask: widget.ask, q: q, j: j!, titles: false, onOpen: (who, r) => _open(workPage(widget.ask, who, r))),
        if (j != null && l.isEmpty && q.isNotEmpty && q.length < 2) Padding(padding: const EdgeInsets.all(DS.s4), child: m.Text(w3('No one found.', 'कोणी सापडले नाही.', 'कोई नहीं मिला।'), key: const Key('msg-nobody'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: sk.muted))),
        if (j != null)
          Center(
            child: TextButton.icon(key: const Key('msg-lock'), onPressed: () => _open(PinScreen(ask: widget.ask)), icon: Icon(Icons.lock_outline_rounded, size: 17, color: sk.muted), label: m.Text(w3('Messages lock', 'Messages चा lock', 'Messages का lock'), style: TextStyle(fontSize: 13, color: sk.muted))),
          ),
      ]),
    );
  }

  /// one person, as on WhatsApp: his face, his last word with its tick, the time, what is unread
  Widget _row(Mate p, {bool last = false}) {
    final x = p.last, mine = x?['mine'] == true && x?['req'] != true, code = _s(p.who['code']).isEmpty ? p.id : _s(p.who['code']);
    final words = x == null ? (p.wait.isNotEmpty ? topicWhat(_m(p.wait.first['topic'])) : p.done.isNotEmpty ? topicWhat(_m(p.done.first['topic'])) : '') : _s(x['last']).replaceAll('\n', ' ');
    return InkWell(
      key: Key('mate-$code'),
      onTap: () => _open(MateScreen(ask: widget.ask, id: p.id, who: p.who, j: j ?? const {})),
      child: Container(
        padding: const EdgeInsets.fromLTRB(DS.s3 + 1, DS.s3 - 1, DS.s4 - 2, DS.s3 - 1),
        decoration: last ? null : BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [
          Stack(children: [
            rkFace(_s(p.who['name']), _s(p.who['photo']), size: 52),
            if (p.online) Positioned(right: 1, bottom: 1, child: Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFF1FA566), shape: BoxShape.circle, border: Border.all(color: sk.card, width: 2.4)))),
          ]),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: m.Text(_s(p.who['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink, height: 1.25))),
                const SizedBox(width: DS.s2),
                m.Text(chatWhen(p.at), style: TextStyle(fontSize: 11.8, fontWeight: p.n > 0 ? FontWeight.w600 : FontWeight.w400, color: p.n > 0 ? waitInk() : sk.muted)),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                if (mine) ...[tickIcon(seen: x?['seen'] == true, got: x?['got'] == true, old: x?.containsKey('got') != true), const SizedBox(width: 4)],
                Expanded(child: m.Text(words, key: Key('mate-$code-last'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.6, fontWeight: p.n > 0 ? FontWeight.w600 : FontWeight.w400, color: p.n > 0 ? sk.ink : sk.muted))),
                if (p.n > 0) Padding(padding: const EdgeInsets.only(left: DS.s2), child: countBadge(p.n, key: Key('mate-$code-n'))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/* (3.268.0, 29-12-2026 – his words: "whats app sarke thew, employee war click kel ki tyach task distil, task war click kel ki chat, pratek task chi wegli chat"; "pending warti completed khali"; "screen open full, half nahi"; his approved pictures 11 – 13)
 * A PERSON and everything with him: his chats, the tasks between the two without a chat, the questions of requests, the Quick chat. */
class Mate {
  Mate(this.id, this.who);
  final String id;
  Map who;
  final List<Map> wait = [], done = [];
  Map? last, quick;
  int n = 0;
  String at = '';
  bool online = false;
}

List<Mate> matesOf(Map j, [String q = '']) {
  final by = <String, Mate>{};
  void put(Map who, Map r) {
    final id = _s(who['id']).isNotEmpty ? _s(who['id']) : _s(who['name']);
    if (id.isEmpty) return;
    final p = by[id] ??= Mate(id, who), t = _m(r['topic']);
    if (_s(p.who['photo']).isEmpty && _s(who['photo']).isNotEmpty) p.who = who;
    if (_s(t['kind']) == 'quick') {
      p.quick = r;
    } else {
      (t.isEmpty || t['closed'] is Map ? p.done : p.wait).add(r);
    }
    p.n += _i(r['n']);
    if (r['online'] == true) p.online = true;
    if (_s(r['last']).isNotEmpty && _s(r['at']).compareTo(_s(p.last?['at'])) > 0) p.last = r;
    if (_s(r['at']).compareTo(p.at) > 0) p.at = _s(r['at']);
  }

  for (final x in _l(j['rows'])) {
    put(_m(x['who']), x);
  }
  for (final x in _l(j['works'])) {
    put(_m(x['who']), x);
  }
  for (final x in _l(j['reqs'])) {
    final over = _s(x['status']) != 'pending';
    put(_m(x['who']), {...x, 'req': true, 'n': x['waits'] == true ? 1 : 0, 'topic': {'kind': x['kind'], 'title': '', 'info': {'from': x['day'], 'to': x['to'], 'day': x['day']}, 'closed': over ? {'why': x['status'], 'at': x['at']} : null}});
  }
  int late(Map a, Map b) => _s(b['at']).compareTo(_s(a['at']));
  String end(Map x) => _s(_m(_m(x['topic'])['closed'])['at']);
  for (final p in by.values) {
    p.wait.sort(late);
    p.done.sort((a, b) => end(b).compareTo(end(a)));
  }
  final find = q.trim().toLowerCase();
  return [
    for (final p in by.values)
      if (find.isEmpty || '${p.who['name']} ${p.who['code']} ${[for (final x in [...p.wait, ...p.done]) topicWhat(_m(x['topic']))].join(' ')}'.toLowerCase().contains(find)) p,
  ]..sort((a, b) => b.at.compareTo(a.at));
}

/// what opens when a work of a person is pressed: its chat; a request's questions in the request itself
Widget workPage(HrAsk ask, Map who, Map r) {
  if (r['req'] == true) {
    final k = _s(r['kind']);
    return r['own'] == true ? MyRequestsScreen(ask: ask, type: const {'leave': 'leave', 'regularize': 'reg', 'outside_punch': 'outside'}[k] ?? '', openId: _s(r['id'])) : _ReqTalk(r, _m(r['topic']));
  }
  return _i(r['id']) > 0 ? ChatScreen(ask: ask, id: _i(r['id']), who: who) : ChatScreen(ask: ask, withId: _s(who['id']), who: who, topic: _m(r['topic']));
}

Widget _searchBox(Key key, String hint, void Function(String) on) => Container(
      constraints: const BoxConstraints(minHeight: 50),
      decoration: sk.box(radius: 25),
      padding: const EdgeInsets.symmetric(horizontal: DS.s4),
      child: Row(children: [
        Icon(Icons.search_rounded, size: 21, color: sk.muted),
        const SizedBox(width: DS.s2 + 2),
        Expanded(child: TextField(key: key, onChanged: (v) => on(v.trim()), textInputAction: TextInputAction.search, style: TextStyle(fontSize: 14.5, color: sk.ink), decoration: InputDecoration(isCollapsed: true, contentPadding: const EdgeInsets.symmetric(vertical: 14), border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: hint, hintStyle: TextStyle(fontSize: 14.5, color: sk.faint)))),
      ]),
    );

/// A PERSON, on the whole screen: search everything with him · Quick chat · Pending · Completed
class MateScreen extends StatefulWidget {
  const MateScreen({super.key, required this.ask, required this.id, required this.who, this.j = const {}});
  final HrAsk ask;
  final String id;
  final Map who, j;
  @override
  State<MateScreen> createState() => _MateScreenState();
}

class _MateScreenState extends State<MateScreen> {
  late Map j = widget.j;
  String q = '';
  bool whole = false, _on = false;

  @override
  void initState() {
    super.initState();
    Notes.i.changed.addListener(_load);
  }

  @override
  void dispose() {
    Notes.i.changed.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (_on || !mounted) return;
    _on = true;
    try {
      final r = await widget.ask({'action': 'chatList', 'v': 2});
      ChatSeal.i.learn(r['keys']);
      final l = await openLast(r);
      if (mounted) setState(() => j = l);
    } catch (_) {/* what is shown stays; pulled down: again */} finally {
      _on = false;
    }
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(hrRoute<void>(page));
    await _load();
  }

  Future<void> _new() async {
    final v = await askNewWork(context);
    if (v == null || !mounted) return;
    await _go(v == 'task' ? GiveTaskScreen(ask: widget.ask, to: widget.who) : v == 'quick' ? _quick(null) : TopicScreen(ask: widget.ask, who: widget.who));
  }

  Widget _quick(Mate? p) => ChatScreen(ask: widget.ask, withId: widget.id, who: widget.who, topic: const {'kind': 'quick'});

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final p = matesOf(j).where((x) => x.id == widget.id).firstOrNull ?? Mate(widget.id, widget.who), name = _s(p.who['name']), first = name.split(' ').first, qn = _i(p.quick?['n']), done = whole ? p.done : p.done.take(8).toList(), left = p.who['left'] == true, real = _s(p.who['id']).isNotEmpty;
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(
        title: name,
        titleSize: 18.5,
        sub: p.online ? w3('Online', 'Online', 'Online') : [_s(p.who['designation']), _s(p.who['code'])].where((x) => x.isNotEmpty).join(' • '),
        lead: rkFace(name, _s(p.who['photo']), size: 44),
        end: left || !real ? null : Builder(builder: (_) => hrIconBox(Icons.add_rounded, key: const Key('mate-new'), size: 42, icon: 24, tooltip: w3('New', 'नवीन', 'नया'), onTap: _new)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('mate-page'), physics: const AlwaysScrollableScrollPhysics(), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s8 + MediaQuery.paddingOf(context).bottom), children: [
          _searchBox(const Key('mate-q'), w3('Search everything with $first', '$first सोबतचे सगळे शोधा', '$first के साथ का सब खोजें'), (v) => setState(() => q = v)),
          const SizedBox(height: DS.s3),
          if (q.length >= 2)
            FoundWords(key: const Key('mate-found'), ask: widget.ask, q: q, j: j, withId: widget.id, onOpen: (who, r) => _go(workPage(widget.ask, who, r)))
          else ...[
            if (real && !left)
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: const Key('mate-quick'),
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _go(_quick(p)),
                  child: Ink(
                    decoration: sk.box(radius: 22),
                    padding: const EdgeInsets.all(DS.s3),
                    child: Row(children: [
                      Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.timer_rounded, size: 23, color: Sk.goldInk)),
                      const SizedBox(width: DS.s3),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          m.Text(w3('Quick chat', 'Quick chat', 'Quick chat'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 14.6, fontWeight: FontWeight.w800, color: sk.ink)),
                          m.Text(w3('Any talk. Disappears after ${ttlWord(_m(p.quick?['topic']))}', 'कोणतेही बोलणे. ${ttlWord(_m(p.quick?['topic']))} नंतर आपोआप जाते', 'कोई भी बात। ${ttlWord(_m(p.quick?['topic']))} बाद अपने आप हटती है'), style: TextStyle(fontSize: 12.6, color: sk.muted, height: 1.35)),
                        ]),
                      ),
                      const SizedBox(width: DS.s2),
                      if (qn > 0) countBadge(qn, key: const Key('mate-quick-n')) else Icon(Icons.chevron_right_rounded, size: 22, color: sk.faint),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: DS.s3),
            Container(
              decoration: sk.box(radius: 24),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _part(w3('Pending', 'बाकी', 'बाक़ी'), p.wait.length, false),
                  if (p.wait.isEmpty) _nothing(w3('Nothing is pending.', 'काही बाकी नाही.', 'कुछ बाक़ी नहीं।')),
                  for (final r in p.wait) _line(p, r, false),
                  if (p.done.isNotEmpty) _part(w3('Completed', 'पूर्ण', 'पूरे'), p.done.length, true),
                  for (final r in done) _line(p, r, true),
                  if (done.length < p.done.length)
                    InkWell(key: const Key('mate-all'), onTap: () => setState(() => whole = true), child: Padding(padding: const EdgeInsets.symmetric(vertical: DS.s3 + 2), child: m.Text(w3('Show all ${p.done.length}', 'सगळे ${p.done.length} दाखवा', 'सभी ${p.done.length} दिखाएँ'), textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: waitInk())))),
                ]),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _nothing(String t) => Padding(padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s4), child: m.Text(t, style: TextStyle(fontSize: 13.5, color: sk.muted)));

  Widget _part(String t, int n, bool done) => Container(
        color: done ? (sk.dark ? const Color(0xFF35C98A).withValues(alpha: .12) : const Color(0xFFE9F6EE)) : (sk.dark ? const Color(0x26C8A664) : const Color(0xFFFFF6DD)),
        padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s2 + 2),
        child: Row(children: [
          Icon(done ? Icons.check_circle_rounded : Icons.pending_actions_rounded, size: 20, color: done ? doneInk() : waitInk()),
          const SizedBox(width: DS.s2 + 2),
          Expanded(child: m.Text(t, style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, fontWeight: FontWeight.w800, color: sk.ink))),
          rkTag('$n', done ? 'g' : 'y', key: Key(done ? 'mate-done-n' : 'mate-wait-n')),
        ]),
      );

  Widget _line(Mate p, Map r, bool done) {
    final t = _m(r['topic']), what = topicWhat(t), k = _s(t['kind']), n = _i(r['n']), last = _s(r['last']).replaceAll('\n', ' '), mine = r['mine'] == true && r['req'] != true && last.isNotEmpty, st = workState2(t, done);
    return InkWell(
      key: Key(r['req'] == true ? 'work-req-${r['kind']}-${r['id']}' : _i(r['id']) > 0 ? 'work-${r['id']}' : 'work-t${t['ref']}'),
      onTap: () => _go(workPage(widget.ask, p.who, r)),
      child: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
        padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3 - 1, DS.s3, DS.s3 - 1),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: m.Text(k == 'task' || what.isEmpty ? (what.isEmpty ? (t.isEmpty ? w3('Old chat', 'जुना chat', 'पुराना chat') : topicKind(k)) : what) : k == 'work' || k == 'document' ? what : '${topicKind(k)}, $what', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.3, fontWeight: FontWeight.w600, color: done ? sk.muted : sk.ink, height: 1.3))),
            const SizedBox(width: DS.s2),
            rkTag(st.$1, st.$2),
          ]),
          const SizedBox(height: 3),
          Row(children: [
            if (mine) ...[tickIcon(seen: r['seen'] == true, got: r['got'] == true, old: !r.containsKey('got'), size: 16), const SizedBox(width: 4)],
            Expanded(child: m.Text(last.isEmpty ? w3('No message yet', 'अजून message नाही', 'अभी कोई message नहीं') : last, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: n > 0 ? FontWeight.w600 : FontWeight.w400, color: n > 0 ? sk.ink : sk.muted))),
            const SizedBox(width: DS.s2),
            if (last.isNotEmpty) m.Text(chatWhen(r['at']), style: TextStyle(fontSize: 11.5, color: sk.muted)),
            const SizedBox(width: 6),
            if (n > 0) countBadge(n, key: Key('work-${r['id']}-n')) else Icon(Icons.chevron_right_rounded, size: 20, color: sk.faint),
          ]),
        ]),
      ),
    );
  }
}

/// the pill of a work in a list: when a task is due, where a request stands, the day it was completed
(String, String) workState2(Map t, bool done) {
  final c = _m(t['closed']), why = _s(c['why']);
  if (t.isEmpty) return (w3('Read only', 'फक्त वाचा', 'केवल पढ़ें'), '');
  if (done) return why == 'refused' || why == 'cancelled' || _s(c['at']).isEmpty ? topicState(t) : (chatWhen(c['at'], day: true), 'g');
  return _s(t['kind']) == 'task' ? taskDue(_s(_m(t['info'])['due'])) : topicState(t);
}

/// "24 hours" of a Quick chat
String ttlWord(Map t) => switch (_i(_m(t['info'])['ttl'])) { 1 => w3('1 hour', '1 तास', '1 घंटे'), 168 => w3('7 days', '7 दिवस', '7 दिन'), _ => w3('24 hours', '24 तास', '24 घंटे') };

/// "+ New": 'task' · 'chat' · 'quick'
Future<String?> askNewWork(BuildContext context) => showSheet<String>(
      context: context,
      backgroundColor: sk.bg,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) {
        Widget way(String k, IconData i, String t, String s) => Padding(
              padding: const EdgeInsets.only(bottom: DS.s3),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: Key('new-$k'),
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => Navigator.of(c).pop(k),
                  child: Ink(
                    decoration: sk.box(radius: 22),
                    padding: const EdgeInsets.all(DS.s4 - 2),
                    child: Row(children: [
                      Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(16)), child: Icon(i, size: 26, color: Sk.goldInk)),
                      const SizedBox(width: DS.s3 + 1),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(t, style: royal(16.5, sk.ink)), m.Text(s, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35))])),
                      Icon(Icons.chevron_right_rounded, size: 22, color: sk.faint),
                    ]),
                  ),
                ),
              ),
            );
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s2),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, DS.s3), child: m.Text(w3('New', 'नवीन', 'नया'), style: royal(20, sk.ink))),
            way('task', Icons.add_task_rounded, w3('Assign a task', 'काम द्या', 'काम दें'), w3('To any employee, with a due date', 'कोणत्याही employee ला, मुदतीसह', 'किसी भी employee को, अंतिम तारीख के साथ')),
            way('chat', Icons.forum_rounded, w3('Work chat', 'कामाची chat', 'काम की chat'), w3('About a task, leave or attendance', 'काम, रजा किंवा हजेरीबद्दल', 'काम, छुट्टी या हाज़िरी के बारे में')),
            way('quick', Icons.timer_rounded, w3('Quick chat', 'Quick chat', 'Quick chat'), w3('Any talk. Disappears by itself', 'कोणतेही बोलणे. आपोआप जाते', 'कोई भी बात। अपने आप हट जाती है')),
          ]),
        );
      },
    );

/// what was chosen in "+ New", with the person asked first where he is not known yet
Future<void> openNewWork(BuildContext context, HrAsk ask, String v) async {
  final nav = Navigator.of(context);
  if (v == 'task') {
    await nav.push(hrRoute<bool>(GiveTaskScreen(ask: ask)));
    return;
  }
  final p = await nav.push(hrRoute<Map>(_PeopleScreen(ask: ask)));
  if (p != null) await nav.push(hrRoute<void>(v == 'quick' ? ChatScreen(ask: ask, withId: _s(p['id']), who: p, topic: const {'kind': 'quick'}) : TopicScreen(ask: ask, who: p)));
}

/// EVERYTHING ABOUT A WORD (his words: "keyword kahi pn takle tya related sagle dakhwayla hawa"): the messages, the files' names and the works' names of one person – or of everybody. The messages are locked: they are opened and searched on this phone.
class FoundWords extends StatefulWidget {
  const FoundWords({super.key, required this.ask, required this.q, required this.j, required this.onOpen, this.withId = '', this.titles = true});
  final HrAsk ask;
  final String q, withId;
  final Map j;

  /// also the works whose name has the word (the list of people shows them by itself)
  final bool titles;
  final void Function(Map who, Map row) onOpen;
  @override
  State<FoundWords> createState() => _FoundWordsState();
}

class _FoundWordsState extends State<FoundWords> {
  List<Map>? all;
  final Map<int, Map> chats = {};
  bool more = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  /// every message of theirs, page by page (at most 2,000)
  Future<void> _read() async {
    final out = <Map>[];
    var before = 0;
    try {
      for (var i = 0; i < 10; i++) {
        final r = await widget.ask({'action': 'chatAll', if (widget.withId.isNotEmpty) 'with': widget.withId, if (before > 0) 'before': before});
        ChatSeal.i.learn(r['keys']);
        if (!mounted || (i == 0 && !await _keysReady(SessionScope.read(context), widget.ask, _s(r['my_kid'])))) break;
        _m(r['chats']).forEach((k, v) => chats[_i(k)] = _m(v));
        final l = await _readMsgs(r['rows']);
        out.addAll(l);
        if (!mounted) return;
        setState(() {
          all = [...out];
          more = r['more'] == true;
        });
        if (!more || l.isEmpty) break;
        before = _i(l.last['id']);
      }
    } catch (_) {/* an HR server of before: the names of the works alone */}
    if (mounted) setState(() {
        all = out;
        more = false;
      });
  }

  Widget _mark(String t, TextStyle st, {int lines = 3}) {
    final low = t.toLowerCase(), f = widget.q.toLowerCase();
    var at = low.indexOf(f);
    if (at < 0 || low.length != t.length) return m.Text(t, maxLines: lines, overflow: TextOverflow.ellipsis, style: st);
    var from = 0;
    if (at > 60) from = at - 40; // a long message: the part with the word
    final parts = <InlineSpan>[if (from > 0) const TextSpan(text: '… ')];
    var i = from;
    while (at >= 0) {
      if (at > i) parts.add(TextSpan(text: t.substring(i, at)));
      parts.add(TextSpan(text: t.substring(at, at + f.length), style: TextStyle(backgroundColor: sk.dark ? const Color(0x66C8A664) : const Color(0xFFFCE7A8))));
      i = at + f.length;
      at = low.indexOf(f, i);
    }
    if (i < t.length) parts.add(TextSpan(text: t.substring(i)));
    return m.Text.rich(TextSpan(children: parts), maxLines: lines, overflow: TextOverflow.ellipsis, style: st);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.q.toLowerCase(), groups = <String, (Map, Map, List<(IconData, String, Map)>)>{};
    var n = 0;
    if (widget.titles) {
      for (final p in matesOf(widget.j).where((x) => widget.withId.isEmpty || x.id == widget.withId)) {
        for (final r in [...p.wait, ...p.done]) {
          if (topicWhat(_m(r['topic'])).toLowerCase().contains(f)) {
            groups[_i(r['id']) > 0 && r['req'] != true ? 'c${r['id']}' : 'x${groups.length}'] = (p.who, r, []);
            n++;
          }
        }
      }
    }
    for (final x in all ?? const <Map>[]) {
      final file = _l(x['files']).where((y) => _s(y['n']).toLowerCase().contains(f)).firstOrNull, hit = x['shut'] != true && _s(x['text']).toLowerCase().contains(f);
      if (!hit && file == null) continue;
      final c = chats[_i(x['chat'])] ?? const {}, g = groups['c${x['chat']}'] ??= (_m(c['who']), {'id': x['chat'], 'topic': c['topic']}, []);
      g.$3.add((hit ? Icons.chat_bubble_rounded : _s(file!['k']) == 'pdf' ? Icons.picture_as_pdf_rounded : Icons.image_rounded, hit ? _s(x['text']) : _s(file!['n']), x));
      n++;
    }
    if (all == null && groups.isEmpty) return const Padding(padding: EdgeInsets.all(DS.s5), child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6))));
    if (!widget.titles && groups.isEmpty && matesOf(widget.j, widget.q).isNotEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(3, DS.s2, 3, DS.s2 + 2),
        child: m.Text(n == 0 ? w3('Nothing found for "${widget.q}".', '"${widget.q}" बद्दल काही सापडले नाही.', '"${widget.q}" के बारे में कुछ नहीं मिला।') : w3('$n found', '$n सापडले', '$n मिले'), key: const Key('found-n'), style: TextStyle(fontSize: 13, color: sk.muted)),
      ),
      for (final g in groups.values.take(60))
        Padding(
          padding: const EdgeInsets.only(bottom: DS.s3),
          child: Container(
            decoration: sk.box(radius: 22),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => widget.onOpen(g.$1, g.$2),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s3, DS.s3),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _mark(() {
                            final t = _m(g.$2['topic']), w = topicWhat(t), k = _s(t['kind']);
                            return t.isEmpty ? w3('Old chat', 'जुना chat', 'पुराना chat') : w.isEmpty ? topicKind(k) : k == 'leave' || k == 'attendance' ? '${topicKind(k)}, $w' : w;
                          }(), TextStyle(fontSize: 14.4, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3), lines: 2),
                          if (widget.withId.isEmpty) m.Text(_s(g.$1['name']), style: TextStyle(fontSize: 12.3, color: sk.muted)),
                        ]),
                      ),
                      const SizedBox(width: DS.s2),
                      if (_s(_m(g.$2['topic'])['kind']) != 'quick') () {
                          final t = _m(g.$2['topic']), st = workState2(t, t['closed'] is Map);
                          return rkTag(t['closed'] is Map ? w3('Completed', 'पूर्ण', 'पूरा') : st.$1, st.$2);
                        }(),
                    ]),
                  ),
                  for (final x in g.$3.take(12))
                    Container(
                      padding: const EdgeInsets.fromLTRB(DS.s4, 9, DS.s4, 9),
                      decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(x.$1, size: 18, color: waitInk()),
                        const SizedBox(width: DS.s2 + 2),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            _mark(x.$2.replaceAll('\n', ' '), TextStyle(fontSize: 13.8, color: sk.ink, height: 1.35)),
                            m.Text('${x.$3['mine'] == true ? w3('You', 'तुम्ही', 'आप') : _s(g.$1['name']).split(' ').first}, ${_ChatScreenState._full(_s(x.$3['at']))}', style: TextStyle(fontSize: 11.8, color: sk.muted, height: 1.4)),
                          ]),
                        ),
                      ]),
                    ),
                ]),
              ),
            ),
          ),
        ),
      if (more) Center(child: Padding(padding: const EdgeInsets.all(DS.s2), child: m.Text(w3('Searching older messages…', 'जुने messages शोधत आहे…', 'पुराने messages खोज रहा है…'), style: TextStyle(fontSize: 12.5, color: sk.muted)))),
    ]);
  }
}

/// when a task is due, in one pill: "Due today" · "1 day late" · "2 Jan"
(String, String) taskDue(String due, [String today = '']) {
  final a = DateTime.tryParse('${due}T00:00:00Z'), b = DateTime.tryParse('${today.isEmpty ? indiaDay(DateTime.now().millisecondsSinceEpoch) : today}T00:00:00Z');
  if (a == null || b == null) return (w3('Pending', 'बाकी', 'बाक़ी'), 'y');
  final n = a.difference(b).inDays;
  if (n < -1) return (w3('${-n} days late', '${-n} दिवस उशीर', '${-n} दिन देर'), 'r');
  if (n == -1) return (w3('1 day late', '1 दिवस उशीर', '1 दिन देर'), 'r');
  if (n == 0) return (w3('Due today', 'आजपर्यंत', 'आज तक'), 'y');
  if (n == 1) return (w3('Tomorrow', 'उद्या', 'कल'), 'b');
  return (dayName(due), 'b');
}

/// the ticks, as on WhatsApp: sent ✓ · delivered ✓✓ · read ✓✓ blue. [old]: an HR server of before says nothing of "delivered"
Widget tickIcon({required bool seen, required bool got, bool old = false, bool onBlue = false, double size = 17}) => Icon(seen || got ? Icons.done_all_rounded : Icons.done_rounded,
    size: size,
    color: seen ? (onBlue ? const Color(0xFF6EC1FF) : const Color(0xFF1E63D6)) : onBlue ? const Color(0xFFC9D3EE) : sk.faint,
    semanticLabel: seen ? w3('Read', 'वाचले', 'पढ़ लिया') : got ? w3('Delivered', 'पोहोचले', 'पहुँच गया') : w3('Sent', 'पाठवले', 'भेजा'));

/// A question he asked about somebody's request: what was said; he decides it where it stands (Regularization › To approve, Approvals).
class _ReqTalk extends StatelessWidget {
  const _ReqTalk(this.r, this.t);
  final Map r, t;
  @override
  Widget build(BuildContext context) {
    final talk = _l(r['talk']);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: _s(_m(r['who'])['name']), lead: rkFace(_s(_m(r['who'])['name']), _s(_m(r['who'])['photo']), size: 42), titleSize: 18),
      body: ListView(key: const Key('msg-talk'), padding: const EdgeInsets.all(DS.s4), children: [
        TopicCard(t),
        const SizedBox(height: DS.s3),
        for (final t in talk) _Bubble(mine: t['who'] == 'asked', text: _s(t['note']), at: _s(t['at']), files: _l(t['files'])),
      ]),
    );
  }
}

class _PeopleScreen extends StatefulWidget {
  const _PeopleScreen({required this.ask});
  final HrAsk ask;
  @override
  State<_PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<_PeopleScreen> {
  List<Map>? people;
  int total = 0, _no = 0;
  String err = '';
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load(String q) async {
    final no = ++_no;
    try {
      final r = await widget.ask({'action': 'chatPeople', 'q': q});
      if (mounted && no == _no) setState(() {
          people = _l(r['people']);
          total = _i(r['total']);
          err = '';
        });
    } catch (e) {
      if (mounted && no == _no) setState(() => err = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: sk.bg,
        appBar: RoyalHead(title: w3('New chat', 'नवीन chat', 'नया chat'), sub: w3('Select a person', 'व्यक्ती निवडा', 'व्यक्ति चुनें')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s2),
            child: TextField(
              key: const Key('who-q'),
              onChanged: (v) {
                _t?.cancel();
                _t = Timer(const Duration(milliseconds: 350), () => _load(v.trim()));
              },
              decoration: InputDecoration(hintText: w3('Name or code', 'नाव किंवा code', 'नाम या code'), prefixIcon: const Icon(Icons.search_rounded), filled: true, fillColor: sk.card),
            ),
          ),
          Expanded(
            child: people == null && err.isEmpty
                ? const SkeletonList(tiles: 0, rows: 6)
                : ListView(key: const Key('who-page'), padding: EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s4 + MediaQuery.paddingOf(context).bottom), children: [
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
                    if (people != null && people!.isEmpty) InfoLine(w3('No one found. You can write to your team, your reporting manager and HR.', 'कोणी सापडले नाही. तुम्ही तुमची टीम, reporting manager आणि HR office यांना लिहू शकता.', 'कोई नहीं मिला। आप अपनी टीम, reporting manager और HR office को लिख सकते हैं।'), help: false),
                    for (final p in people ?? const <Map>[])
                      ListTile(
                        key: Key('who-${p['code']}'),
                        contentPadding: const EdgeInsets.symmetric(horizontal: DS.s1),
                        leading: hrFace(_s(p['name']), _s(p['photo']), size: 44, radius: 22),
                        title: m.Text(_s(p['name']), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)),
                        subtitle: m.Text([_s(p['code']), _s(p['designation']), if (p['why'] == 'manager') w3('Reporting Manager', 'Reporting manager', 'Reporting manager'), if (p['why'] == 'hr') 'HR'].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(fontSize: 12.5, color: sk.muted)),
                        onTap: () => Navigator.of(context).pop(p),
                      ),
                    if (people != null && total > people!.length) InfoLine(w3('${total - people!.length} more – search by name.', 'अजून ${total - people!.length} – नावाने शोधा.', 'और ${total - people!.length} – नाम से खोजें।'), help: false),
                  ]),
          ),
        ]),
      );
}

/// From My team: straight to him. [about] { day, in, late } – his IN of that day: the chat is about that day's attendance (the server keeps "late" only from who stands above him); nothing: the subject is asked first.
Future<void> openChat(BuildContext context, HrAsk ask, Map who, {Map? about}) => Navigator.of(context).push(hrRoute<void>(about != null && _s(about['day']).isNotEmpty
    ? ChatScreen(ask: ask, withId: _s(who['id']), who: who, about: about, topic: {'kind': 'attendance', 'day': about['day']})
    : TopicScreen(ask: ask, who: who)));

/* ───────── a new chat: to whom, about what ───────── */
class TopicScreen extends StatefulWidget {
  const TopicScreen({super.key, required this.ask, required this.who});
  final HrAsk ask;
  final Map who;
  @override
  State<TopicScreen> createState() => _TopicScreenState();
}

class _TopicScreenState extends State<TopicScreen> {
  late Map who = widget.who;
  Map? got; // chatTopics
  String err = '', kind = '', ref = '', day = '';
  final title = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'chatTopics', 'with': who['id']});
      if (mounted) {
        setState(() {
          got = r;
          err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  List<Map> _of(String k) => _l(_m(got?['items'])[k]);
  String _name(String k, Map x) => switch (k) {
        'leave' => '${x['mine'] == true ? w3('My leave', 'माझी रजा', 'मेरी छुट्टी') : w3('Leave of ${_first(_s(who['name']))}', '${_first(_s(who['name']))} यांची रजा', '${_first(_s(who['name']))} की छुट्टी')} • ${topicDays(_s(_m(x['info'])['from']), _s(_m(x['info'])['to']))}',
        'loan' => _m(x['info'])['k'] == 'advance' ? w3('Salary advance', 'पगार advance', 'वेतन advance') : 'Loan',
        _ => _s(x['title'])
      };
  static String _first(String n) => n.trim().split(RegExp(r'\s+')).first;

  void _pick(String k) => setState(() {
        kind = k;
        final l = _of(k);
        ref = l.length == 1 && k != 'document' ? _s(l.first['ref']) : '';
        day = k == 'attendance' ? _s(got?['today']) : '';
      });

  Future<void> _choose() async {
    if (kind == 'attendance') {
      final to = DateTime.parse('${_s(got?['today'])}T00:00:00'), d = await showDatePicker(context: context, initialDate: DateTime.tryParse('${day}T00:00:00') ?? to, firstDate: to.subtract(const Duration(days: 60)), lastDate: to);
      if (d != null && mounted) setState(() => day = _ymd(d));
      return;
    }
    final l = _of(kind), v = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .7),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s4), children: [
          for (final x in l)
            ListTile(key: Key('topic-ref-${x['ref']}'), leading: Icon(topicIcon(kind), color: waitInk()), title: m.Text(_name(kind, x), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)), trailing: ref == _s(x['ref']) ? Icon(Icons.check_circle_rounded, color: waitInk()) : null, onTap: () => Navigator.of(c).pop(_s(x['ref']))),
        ]),
      ),
    );
    if (v != null && mounted) setState(() => ref = v);
  }

  bool get _ready => switch (kind) { '' => false, 'attendance' => day.isNotEmpty, 'work' => title.text.trim().length >= 3, _ => ref.isNotEmpty };
  void _start() => Navigator.of(context).pushReplacement(hrRoute<void>(ChatScreen(ask: widget.ask, withId: _s(who['id']), who: who, topic: {'kind': kind, if (kind == 'attendance') 'day': day else if (kind == 'work') 'title': title.text.trim() else 'ref': ref})));

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    Widget tile(String k, String sub) {
      final on = kind == k, none = got != null && const ['leave', 'task', 'loan'].contains(k) && _of(k).isEmpty;
      return Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          key: Key('topic-$k'),
          behavior: HitTestBehavior.opaque,
          onTap: got == null || none ? null : () => _pick(k),
          child: Opacity(
            opacity: none ? .45 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: DS.s2, vertical: DS.s3),
              decoration: on ? BoxDecoration(color: sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFFFAEE), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFD9A93F), width: 2.2)) : sk.box(radius: 22),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                Container(width: 46, height: 46, alignment: Alignment.center, decoration: BoxDecoration(gradient: on ? sk.fill : (sk.dark ? Royal.graphite : Royal.blue), borderRadius: BorderRadius.circular(15)), child: Icon(topicIcon(k), size: 23, color: on ? Sk.goldInk : Royal.gold)),
                const SizedBox(height: DS.s2),
                FittedBox(child: m.Text(topicKind(k), maxLines: 1, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink))),
                FittedBox(child: m.Text(none ? w3('Nothing pending', 'काही बाकी नाही', 'कुछ बाक़ी नहीं') : sub, maxLines: 1, style: TextStyle(fontSize: 11.8, color: sk.muted))),
              ]),
            ),
          ),
        ),
      );
    }

    final tiles = [
      tile('leave', w3('Pending requests', 'बाकी अर्ज', 'बाक़ी अर्ज़ियाँ')),
      tile('attendance', w3('A date', 'एक तारीख', 'एक तारीख़')),
      tile('task', w3('Given or received', 'दिलेले किंवा मिळालेले', 'दिया या मिला')),
      tile('document', w3('Missing or wrong', 'नाही किंवा चुकीचे', 'नहीं या ग़लत')),
      tile('loan', w3('A request', 'एक अर्ज', 'एक अर्ज़ी')),
      tile('work', w3('Write the subject', 'विषय लिहा', 'विषय लिखें')),
    ];
    final one = kind.isEmpty || kind == 'work' ? null : kind == 'attendance' ? topicDays(day) : (_of(kind).where((x) => _s(x['ref']) == ref).map((x) => _name(kind, x)).firstOrNull ?? '');
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: w3('New chat', 'नवीन chat', 'नया chat'), sub: w3('Choose what it is about', 'कशाबद्दल आहे ते निवडा', 'किस बारे में है, चुनें')),
      body: Column(children: [
        Expanded(
          child: ListView(key: const Key('topic-page'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s4, DS.s4, DS.s4), children: [
            Container(
              padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2 + 2, DS.s1, DS.s2 + 2),
              decoration: sk.box(radius: 22),
              child: Row(children: [
                rkFace(_s(who['name']), _s(who['photo'])),
                const SizedBox(width: DS.s3),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [m.Text(w3('To', 'यांना', 'इन्हें'), style: TextStyle(fontSize: 12, color: sk.muted)), m.Text(_s(who['name']), key: const Key('topic-to'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink))])),
                TextButton(
                  key: const Key('topic-change'),
                  onPressed: () async {
                    final p = await Navigator.of(context).push(hrRoute<Map>(_PeopleScreen(ask: widget.ask)));
                    if (p == null || !mounted) return;
                    setState(() {
                      who = p;
                      got = null;
                      kind = ref = day = '';
                    });
                    await _load();
                  },
                  child: m.Text(w3('Change', 'बदला', 'बदलें'), style: TextStyle(fontWeight: FontWeight.w600, color: waitInk())),
                ),
              ]),
            ),
            rkDay(w3('What is it about?', 'कशाबद्दल आहे?', 'किस बारे में है?')),
            if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('topic-err')),
            for (var i = 0; i < tiles.length; i += 2) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: tiles[i]), const SizedBox(width: DS.s3), Expanded(child: tiles[i + 1])]))),
            if (one != null)
              GestureDetector(
                key: const Key('topic-which'),
                behavior: HitTestBehavior.opaque,
                onTap: _choose,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s2),
                  decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: one.isEmpty ? const Color(0xFFD9A93F) : sk.line, width: one.isEmpty ? 1.8 : 1.2)),
                  child: Row(children: [
                    Icon(topicIcon(kind), size: 22, color: waitInk()),
                    const SizedBox(width: DS.s3),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [m.Text(topicKind(kind), style: TextStyle(fontSize: 11.5, color: sk.muted)), m.Text(one.isEmpty ? w3('Choose', 'निवडा', 'चुनें') : one, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink))])),
                    Icon(Icons.expand_more_rounded, color: sk.muted),
                  ]),
                ),
              ),
            if (kind == 'work') TextField(key: const Key('topic-title'), controller: title, maxLength: 120, onChanged: (_) => setState(() {}), textCapitalization: TextCapitalization.sentences, decoration: hrInput(hint: w3('Subject, for example: Shuttering at pier P3', 'विषय, उदा. पिअर P3 चे shuttering', 'विषय, जैसे: पिअर P3 का shuttering'))),
          ]),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s3 + MediaQuery.paddingOf(context).bottom),
          decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.cardLine ?? sk.line))),
          child: rkButton(w3('Start chat', 'Chat सुरू करा', 'Chat शुरू करें'), key: const Key('topic-start'), onTap: _ready ? _start : null, height: 50),
        ),
      ]),
    );
  }
}

/* ───────── one conversation ───────── */
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.ask, this.id = 0, this.withId = '', this.who = const {}, this.about, this.topic});
  final HrAsk ask;
  final int id;
  final String withId;
  final Map who;
  final Map? about, topic;

  /// the conversation on the screen now (a message of it makes no pop-up)
  static int open = 0;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _Out {
  _Out(this.text, this.files, this.inner, this.about, this.reply);
  final String text;
  final List<Map> files, inner;
  final Map? reply;
  final Map? about;
  final String cid = 'c${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${math.Random().nextInt(1 << 30).toRadixString(36)}';
  String err = '';
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final c = TextEditingController();
  final _sc = ScrollController();
  FileHold? hold;
  late int id = widget.id;
  late Map who = widget.who;
  late Map? about = widget.about;
  final List<Map> msgs = [];
  final List<_Out> out = [];
  bool more = false, write = true, got = false, older = false;
  int seen = 0, reached = 0;
  String kid = '', myKid = '-', seenAt = '', find = '';
  bool safe = true, online = false, finding = false;
  Map? reply;
  final voice = ChatVoice();
  int rec = -1; // seconds of a recording that runs
  Timer? _recT;
  String err = '';
  Timer? _tick;

  Map? topic;
  bool mayClose = false, closing = false;
  final _box = FocusNode(); // (3.268.0 – his words: "type krtana mic yete te nahi ala pahije") while he writes there is only Send
  bool get _quick => _s(topic?['kind']) == 'quick';

  /* (3.268.0 – his words: "my task ani chat 2 thikani zale … solution") A TASK IS ONE SCREEN: the task on top – Details, Mark as done / Review – and its chat under it, from wherever it is opened */
  Map? task;
  bool _given = false;
  Future<void> _taskNow() async {
    final t = topic, ref = _s(t?['ref']);
    if (_s(t?['kind']) != 'task' || ref.isEmpty) return;
    final his = _s(_m(t!['info'])['emp']) == _s(who['id']);
    try {
      final r = await widget.ask({'action': 'workTasks', 'side': his ? 'given' : 'mine'}), x = _l(r['rows']).where((x) => _s(x['id']) == ref).firstOrNull;
      if (!mounted || x == null) return;
      setState(() {
        task = x;
        _given = his;
        _today = _s(r['today']);
      });
      if (!his && _s(x['status']) == 'open' && x.containsKey('opened') && _s(x['opened']).isEmpty) unawaited(widget.ask({'action': 'workTaskOpen', 'id': x['id']}).then((_) {}, onError: (_) {}));
    } catch (_) {/* the chat stands without its buttons */}
  }

  String _today = '';
  Future<void> _details() async {
    final ok = await Navigator.of(context).push<bool>(hrRoute<bool>(TaskScreen(ask: widget.ask, task: task!, given: _given, today: _today, chat: false)));
    if (ok == true) unawaited(_load());
    unawaited(_taskNow());
  }

  Future<void> _markDone() async {
    if (await askTaskDone(context, widget.ask, task!)) unawaited(_taskNow());
  }

  Widget _taskCard() {
    final t = topic!, x = task, st = x == null ? workState2(t, t['closed'] is Map) : taskPill(x, _given, _today), open = x != null && _s(x['status']) == 'open', review = x != null && _given && _s(x['status']) == 'done';
    final day = x == null ? '' : _s(_m(_l(x['road']).firstOrNull ?? const {})['at']);
    return Container(
      key: const Key('topic-card'),
      padding: const EdgeInsets.fromLTRB(13, 11, 11, 11),
      decoration: BoxDecoration(color: sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFFFAEE), borderRadius: BorderRadius.circular(18), border: Border.all(color: sk.dark ? const Color(0x55C8A664) : const Color(0xFFEBD9A6))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Icon(t['closed'] is Map ? Icons.check_circle_rounded : Icons.task_alt_rounded, size: 24, color: t['closed'] is Map ? doneInk() : waitInk()),
          const SizedBox(width: DS.s2 + 2),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(topicWhat(t), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3)),
              m.Text([x == null ? topicKind('task') : _given ? w3('You assigned', 'तुम्ही दिले', 'आपने दिया') : w3('From ${_s(who['name'])}', '${_s(who['name'])} यांच्याकडून', '${_s(who['name'])} की ओर से'), if (_india(day) != null) dayName(_ymd(_india(day)!))].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.35)),
            ]),
          ),
          const SizedBox(width: DS.s2),
          rkTag(st.$1, st.$2, key: const Key('topic-state')),
        ]),
        if (x != null)
          Padding(
            padding: const EdgeInsets.only(top: DS.s2 + 2),
            child: Row(children: [
              Expanded(child: rkButton(w3('Details', 'माहिती', 'जानकारी'), key: const Key('chat-task'), kind: RK.line, height: 42, size: 13.5, onTap: _details)),
              if (open && !_given || review) ...[
                const SizedBox(width: DS.s2),
                Expanded(child: rkButton(review ? w3('Review', 'तपासा', 'जाँचें') : w3('Mark as done', 'पूर्ण झाले', 'पूरा हुआ'), key: Key(review ? 'chat-review' : 'chat-done'), icon: review ? null : Icons.check_rounded, height: 42, size: 13.5, onTap: review ? _details : _markDone)),
              ],
            ]),
          ),
      ]),
    );
  }

  /* QUICK CHAT – its messages disappear; either of the two sets when */
  Future<void> _ttl() async {
    final now = _i(_m(topic?['info'])['ttl']) == 0 ? 24 : _i(_m(topic?['info'])['ttl']);
    final v = await showSheet<int>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      builder: (c) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s4),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          m.Text(w3('When should messages disappear?', 'Messages कधी जावेत?', 'Messages कब हटें?'), style: royal(19, sk.ink)),
          for (final h in const [1, 24, 168])
            ListTile(
              key: Key('ttl-$h'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(h == now ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded, color: waitInk()),
              title: m.Text(ttlWord({'info': {'ttl': h}}), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)),
              onTap: () => Navigator.of(c).pop(h),
            ),
          m.Text(w3('It counts for new messages, for both of you. Task chats never disappear.', 'नवीन messages साठी, दोघांनाही लागू. कामाच्या chat कधीच जात नाहीत.', 'नए messages के लिए, दोनों पर लागू। काम की chat कभी नहीं हटती।'), style: TextStyle(fontSize: 13, color: sk.muted, height: 1.4)),
        ]),
      ),
    );
    if (v == null || v == now || !mounted) return;
    try {
      final r = await widget.ask({'action': 'chatTtl', if (id > 0) 'id': id else 'with': _s(who['id']), 'hours': v});
      if (mounted) setState(() {
          topic = _m(r['topic']);
          id = _i(r['id']);
        });
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  Widget _ttlBar() => Container(
        key: const Key('chat-ttl'),
        padding: const EdgeInsets.fromLTRB(DS.s3 + 1, 4, DS.s1, 4),
        decoration: BoxDecoration(color: sk.dark ? const Color(0x1F8FA8E8) : const Color(0xFFEAF0FF), borderRadius: BorderRadius.circular(16), border: Border.all(color: sk.dark ? const Color(0x448FA8E8) : const Color(0xFFC9D6F7))),
        child: Row(children: [
          Icon(Icons.timer_rounded, size: 21, color: sk.link),
          const SizedBox(width: DS.s2 + 1),
          Expanded(child: m.Text(w3('Messages disappear after ${ttlWord(topic ?? const {})}', '${ttlWord(topic ?? const {})} नंतर messages आपोआप जातात', '${ttlWord(topic ?? const {})} बाद messages हट जाते हैं'), style: TextStyle(fontSize: 13, color: sk.ink, height: 1.35))),
          TextButton(key: const Key('ttl-change'), onPressed: write ? _ttl : null, style: TextButton.styleFrom(minimumSize: const Size(64, 40), foregroundColor: waitInk()), child: m.Text(w3('Change', 'बदला', 'बदलें'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
        ]),
      );

  /// "22 hours left" under a message of a Quick chat
  static String leftWord(String gone) {
    final d = DateTime.tryParse(gone)?.difference(DateTime.now());
    if (d == null) return '';
    if (d.inMinutes < 60) return w3('${math.max(1, d.inMinutes)} min left', '${math.max(1, d.inMinutes)} मिनिटे बाकी', '${math.max(1, d.inMinutes)} मिनट बाक़ी');
    if (d.inHours < 48) return d.inHours == 1 ? w3('1 hour left', '1 तास बाकी', '1 घंटा बाक़ी') : w3('${d.inHours} hours left', '${d.inHours} तास बाकी', '${d.inHours} घंटे बाक़ी');
    return w3('${d.inDays} days left', '${d.inDays} दिवस बाकी', '${d.inDays} दिन बाक़ी');
  }

  Map<String, dynamic> get _to => id > 0 ? {'v': 2, 'id': id} : {'v': 2, 'with': widget.withId, if (widget.topic != null) 'topic': widget.topic};

  @override
  void initState() {
    super.initState();
    _box.addListener(() => mounted ? setState(() {}) : null);
    WidgetsBinding.instance.addObserver(this);
    ChatScreen.open = widget.id;
    Notes.i.changed.addListener(_load);
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && _front && ModalRoute.of(context)?.isCurrent != false) _load();
    });
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    hold ??= FileHold(widget.ask, (a, b, c) => SessionScope.read(context).api.hrFile(a, b, c), locked: true);
  }

  bool _front = true;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _front = state == AppLifecycleState.resumed;
    if (_front) _load();
  }

  @override
  void dispose() {
    if (ChatScreen.open == id) ChatScreen.open = 0;
    WidgetsBinding.instance.removeObserver(this);
    Notes.i.changed.removeListener(_load);
    _box.dispose();
    _tick?.cancel();
    _recT?.cancel();
    unawaited(voice.dispose());
    c.dispose();
    _sc.dispose();
    hold?.dispose();
    super.dispose();
  }

  /// what is sealed is opened here, before it is drawn
  void _put(List<Map> l) {
    for (final x in l) {
      final i = msgs.indexWhere((m) => m['id'] == x['id']);
      if (i < 0) {
        msgs.add(x);
      } else {
        msgs[i] = x;
      }
    }
    msgs.sort((a, b) => _i(a['id']).compareTo(_i(b['id'])));
  }

  bool _on = false;
  Future<void> _load() async {
    if (_on || !mounted) return;
    _on = true;
    try {
      final r = await widget.ask({'action': 'chatOpen', ..._to});
      ChatSeal.i.learn(r['keys']);
      if (!mounted) return;
      final ok = await _keysReady(SessionScope.read(context), widget.ask, _s(r['my_kid'])), l = await _readMsgs(r['msgs']), before = got;
      if (mounted) {
        setState(() {
          final first = !got;
          got = true;
          err = '';
          id = _i(r['id']) > 0 ? _i(r['id']) : id;
          ChatScreen.open = id;
          topic = r['topic'] is Map ? r['topic'] as Map : null;
          mayClose = r['may_close'] == true;
          who = _m(r['who']);
          write = r['write'] != false;
          seen = _i(r['seen']);
          reached = _i(r['got']);
          if (first) more = r['more'] == true;
          _put(l);
          safe = ok;
          kid = _s(r['kid']);
          online = r['online'] == true;
          seenAt = _s(r['seen_at']);
        });
        if (!before) unawaited(_taskNow());
      }
    } catch (e) {
      if (mounted && !got) setState(() => err = errText(e));
    } finally {
      _on = false;
    }
  }

  Future<void> _older() async {
    if (older || msgs.isEmpty) return;
    setState(() => older = true);
    try {
      final r = await widget.ask({'action': 'chatOpen', ..._to, 'before': msgs.first['id']});
      ChatSeal.i.learn(r['keys']);
      final l = await _readMsgs(r['msgs']);
      if (mounted) setState(() {
          more = r['more'] == true;
          _put(l);
        });
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => older = false);
  }

  Future<void> _send([_Out? again]) async {
    final h = hold!;
    var o = again;
    if (o == null) {
      final t = c.text.trim();
      if (h.busy || (t.isEmpty && h.files.isEmpty)) return;
      o = _Out(t, h.body, h.inner, about, reply);
      reply = null;
      c.clear();
      h.clear();
      out.add(o);
    }
    final now = o;
    setState(() => now.err = '');
    if (_sc.hasClients) _sc.jumpTo(0);
    try {
      Future<Map<String, dynamic>> go() async => widget.ask({'action': 'chatSend', ..._to, 'enc': await ChatSeal.i.seal({'t': now.text, if (now.inner.isNotEmpty) 'f': now.inner, if (now.reply != null) 'r': now.reply}, kid), 'kind': now.inner.isEmpty ? 'text' : _s(now.inner.first['t']), 'files': now.files, if (now.about != null) 'about': now.about, 'client_id': now.cid});
      Map<String, dynamic> r;
      try {
        r = await go();
      } on ApiError catch (e) {
        if (e.code != 'key') rethrow;
        await _load(); // his phone (or mine) changed: sealed again for the key of now
        r = await go();
      }
      final l = await _readMsgs([r['msg']]);
      if (!mounted) return;
      setState(() {
        out.remove(now);
        if (id == 0) mayClose = true;
        id = _i(r['id']) > 0 ? _i(r['id']) : id;
        ChatScreen.open = id;
        if (r['topic'] is Map) topic = r['topic'] as Map;
        about = null;
        _put(l);
      });
    } catch (e) {
      if (mounted) setState(() => now.err = errText(e));
      if (e is ApiError && e.code == 'closed') await _load();
    }
  }

  /// "Mark as completed" – who began the chat; asked first
  Future<void> _close() async {
    if (closing || !await ask(context, w3('Mark this chat as completed?', 'हा chat पूर्ण झाला?', 'यह chat पूरा हुआ?'), w3('It can still be read. New messages are closed for both of you.', 'तो वाचता येईल. दोघांनाही नवीन message पाठवता येणार नाही.', 'इसे पढ़ सकेंगे। दोनों नया message नहीं भेज सकेंगे।')) || !mounted) return;
    setState(() => closing = true);
    try {
      final r = await widget.ask({'action': 'chatClose', 'id': id});
      if (mounted) {
        setState(() {
          topic = _m(r['topic']);
          write = mayClose = false;
        });
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => closing = false);
  }

  String _closedLine() {
    final c = _m(topic?['closed']), k = _s(topic?['kind']), at = _india(c['at']), what = switch (_s(c['why'])) {
      'approved' => k == 'leave' ? w3('Leave approved', 'रजा मंजूर', 'छुट्टी मंज़ूर') : w3('Approved', 'मंजूर', 'मंज़ूर'),
      'refused' => k == 'leave' ? w3('Leave rejected', 'रजा नाकारली', 'छुट्टी नामंज़ूर') : w3('Rejected', 'नाकारले', 'नामंज़ूर'),
      'cancelled' => w3('Cancelled', 'रद्द', 'रद्द'),
      'accepted' => w3('Task accepted', 'काम स्वीकारले', 'काम स्वीकार'),
      _ => w3('Marked as completed', 'पूर्ण केले', 'पूरा किया')
    };
    return [what, if (at != null) '${chatWhen(c['at'], day: true)} ${_clock(at)}', w3('Chat closed', 'Chat बंद', 'Chat बंद')].join(' • ');
  }

  Future<void> _mic() async {
    try {
      if (!await voice.start()) {
        if (mounted) toast(context, w3('Allow the microphone for a voice message.', 'आवाजाच्या message साठी microphone ची परवानगी द्या.', 'आवाज़ के message के लिए microphone की अनुमति दें।'), bad: true);
        return;
      }
      if (!mounted) return;
      setState(() => rec = 0);
      _recT = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => rec++);
        if (rec >= ChatVoice.maxSeconds) unawaited(_micEnd(true));
      });
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  Future<void> _micEnd(bool send) async {
    final n = rec;
    if (n < 0) return;
    _recT?.cancel();
    setState(() => rec = -1);
    final b = await voice.stop().catchError((_) => null);
    if (!send || b == null || !mounted) return;
    await hold!.voice(b, n);
    if (mounted && hold!.err.isEmpty) await _send();
  }

  Future<void> _react(Map x, String k) async {
    final had = _m(x['react']), now = had['me'] == k ? '' : k;
    setState(() => _put([{...x, 'react': {...had, 'me': now}}]));
    try {
      await widget.ask({'action': 'chatReact', 'id': x['id'], 'r': now});
    } catch (e) {
      if (!mounted) return;
      setState(() => _put([x]));
      toast(context, errText(e), bad: true);
    }
  }

  static const signs = {'like': Icons.thumb_up_rounded, 'love': Icons.favorite_rounded, 'laugh': Icons.sentiment_very_satisfied_rounded, 'ok': Icons.check_circle_rounded};

  void _press(Map x) {
    HapticFeedback.selectionClick();
    final text = _s(x['text']);
    showSheet<void>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      builder: (b) => Padding(
        padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (final e in signs.entries)
              IconButton(
                key: Key('sign-${e.key}'),
                tooltip: e.key,
                iconSize: 29,
                style: IconButton.styleFrom(fixedSize: const Size(56, 56), backgroundColor: _m(x['react'])['me'] == e.key ? const Color(0xFFDDAD40) : sk.blank, foregroundColor: _m(x['react'])['me'] == e.key ? Sk.goldInk : const Color(0xFFC08E27)),
                onPressed: () {
                  Navigator.of(b).pop();
                  _react(x, e.key);
                },
                icon: Icon(e.value),
              ),
          ]),
          const SizedBox(height: DS.s2),
          ListTile(
              key: const Key('msg-reply'),
              leading: Icon(Icons.reply_rounded, color: sk.link),
              title: m.Text(w3('Reply', 'उत्तर द्या', 'जवाब दें')),
              onTap: () {
                Navigator.of(b).pop();
                final t = text.isNotEmpty ? text : _kindWord(_s(x['kind']));
                setState(() => reply = {'id': x['id'], 't': t.length > 140 ? t.substring(0, 140) : t, 'me': x['mine'] == true});
              }),
          // (3.268.0) when it reached his phone, when he read it
          if (x['mine'] == true && x.containsKey('got'))
            ListTile(
                key: const Key('chat-info'),
                leading: Icon(Icons.info_outline_rounded, color: sk.link),
                title: m.Text(w3('Info', 'माहिती', 'जानकारी')),
                onTap: () {
                  Navigator.of(b).pop();
                  _info(x);
                }),
          if (text.isNotEmpty)
            ListTile(
                leading: Icon(Icons.copy_rounded, color: sk.link),
                title: m.Text(w3('Copy', 'Copy करा', 'Copy करें')),
                onTap: () {
                  Navigator.of(b).pop();
                  Clipboard.setData(ClipboardData(text: text));
                }),
        ]),
      ),
    );
  }

  /// "Message info": sent, delivered and read – each with its time (rcl-hr `got`, `read`)
  void _info(Map x) {
    final id = _i(x['id']), got = _s(x['got']), read = _s(x['read']), wasRead = read.isNotEmpty || seen >= id, wasGot = wasRead || got.isNotEmpty || reached >= id;
    Widget line(Key k, Widget sign, String t, String v) => Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
          child: Row(children: [sign, const SizedBox(width: DS.s3), m.Text(t, style: TextStyle(fontSize: 14.5, color: sk.muted)), const SizedBox(width: DS.s3), Expanded(child: m.Text(v, key: k, textAlign: TextAlign.end, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)))]),
        );
    String at(String v, bool was) => v.isNotEmpty ? _full(v) : was ? w3('Yes', 'हो', 'हाँ') : w3('Not yet', 'अजून नाही', 'अभी नहीं');
    unawaited(showSheet<void>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      builder: (b) => Padding(
        padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s5),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          m.Text(w3('Message info', 'Message ची माहिती', 'Message की जानकारी'), key: const Key('info-title'), style: royal(20, sk.ink)),
          const SizedBox(height: DS.s2),
          line(const Key('info-read'), tickIcon(seen: true, got: true, size: 22), w3('Read', 'वाचले', 'पढ़ा'), at(read, wasRead)),
          line(const Key('info-got'), tickIcon(seen: false, got: true, size: 22), w3('Delivered', 'पोहोचले', 'पहुँचा'), at(got.isEmpty ? read : got, wasGot)),
          line(const Key('info-sent'), tickIcon(seen: false, got: false, size: 22), w3('Sent', 'पाठवले', 'भेजा'), _full(_s(x['at']))),
          const SizedBox(height: DS.s4),
          rkButton(w3('Close', 'बंद करा', 'बंद करें'), key: const Key('info-close'), kind: RK.line, onTap: () => Navigator.of(b).pop()),
        ]),
      ),
    ));
  }

  static String _full(String at) {
    final d = _india(at), now = _india(DateTime.now().toUtc().toIso8601String());
    if (d == null) return '';
    return '${now != null && _ymd(d) == _ymd(now) ? w3('Today', 'आज', 'आज') : dayName(_ymd(d))}, ${ampm(_clock(d))}';
  }

  static String aboutWords(Map a) => [if (_s(a['in']).isNotEmpty) 'IN ${a['in']}' else dayName(_s(a['day'])), if (_i(a['late']) > 0) w3('${a['late']} min late', '${a['late']} मिनिटे उशीर', '${a['late']} मिनट देर')].join(' · ');

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final list = <Widget>[]; // the newest at the foot (reversed)
    for (final o in out.reversed) {
      list.add(_Bubble(mine: true, text: o.text, at: '', files: const [], waiting: o.err.isEmpty, fault: o.err, held: o.files.length, reply: o.reply, onAgain: () => _send(o)));
    }
    for (var i = msgs.length - 1; i >= 0; i--) {
      if (find.isNotEmpty && !_s(msgs[i]['text']).toLowerCase().contains(find.toLowerCase())) continue;
      if (_s(msgs[i]['gone']).isNotEmpty && DateTime.tryParse(_s(msgs[i]['gone']))?.isAfter(DateTime.now()) == false) continue; // (a Quick chat) its time is over
      final x = msgs[i], shut = x['shut'] == true, day = _india(x['at']), before = i > 0 ? _india(msgs[i - 1]['at']) : null, a = x['about'];
      list.add(_Bubble(key: Key('chat-${x['id']}'), mine: x['mine'] == true, text: shut ? lockedWords() : _s(x['text']), shut: shut, reply: x['reply'] is Map ? x['reply'] as Map : null, react: _m(x['react']), onLong: shut ? null : () => _press(x), onTap: shut ? () => Navigator.of(context).push(hrRoute<void>(PinScreen(ask: widget.ask))).then((_) => _load()) : null, at: _s(x['at']), files: _l(x['files']), seen: x['mine'] == true && (_s(x['read']).isNotEmpty || _i(x['id']) <= seen), got: x['mine'] == true && (_s(x['got']).isNotEmpty || _i(x['id']) <= reached), left: _s(x['gone']).isEmpty ? '' : leftWord(_s(x['gone']))));
      if (a is Map) list.add(_tag(aboutWords(a), gold: true));
      if (day != null && (before == null || _ymd(before) != _ymd(day))) list.add(_tag(chatWhen(x['at'], day: true)));
    }
    if (got && safe && msgs.isEmpty) list.add(Padding(padding: const EdgeInsets.only(top: DS.s4), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.lock_rounded, size: 15, color: sk.muted), const SizedBox(width: 6), Flexible(child: m.Text(w3('Only the two of you can read this conversation.', 'हे संभाषण फक्त तुम्ही दोघेच वाचू शकता.', 'यह बातचीत केवल आप दोनों पढ़ सकते हैं।'), style: TextStyle(fontSize: 12.5, color: sk.muted)))])));
    if (more) list.add(Center(child: TextButton(key: const Key('chat-older'), onPressed: older ? null : _older, child: m.Text(older ? w3('Loading…', 'उघडत आहे…', 'खुल रहा है…') : w3('Older messages', 'जुने messages', 'पुराने messages')))));
    final sub = _quick ? 'Quick chat' : online ? w3('Online', 'Online', 'Online') : seenAt.isNotEmpty ? '${w3('Last seen', 'शेवटचे दिसले', 'आख़िरी बार')} ${chatWhen(seenAt)}' : [_s(who['code']), _s(who['designation'])].where((x) => x.isNotEmpty).join(' · '), nokey = got && write && kid.isEmpty;
    if (topic?['closed'] is Map) list.insert(0, Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: DS.s3), child: rkTag(_closedLine(), _s(_m(topic?['closed'])['why']) == 'refused' ? 'r' : 'g', key: const Key('chat-closed')))));
    else if (mayClose && got && id > 0 && !_quick && _s(topic?['kind']) != 'task') {
      list.insert(0, Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: DS.s3), child: SizedBox(width: 230, child: rkButton(w3('Mark as completed', 'पूर्ण झाले', 'पूरा हुआ'), key: const Key('chat-close'), kind: RK.line, icon: Icons.check_circle_rounded, height: 44, size: 14, busy: closing, onTap: _close)))));
    }
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(
        title: _s(who['name']),
        titleSize: 18.5,
        sub: sub,
        lead: rkFace(_s(who['name']), _s(who['photo']), size: 44),
        end: Builder(builder: (_) => hrIconBox(finding ? Icons.close_rounded : Icons.search_rounded, key: const Key('chat-find'), size: 42, icon: 20, tooltip: w3('Search', 'शोधा', 'खोजें'), onTap: () => setState(() {
              finding = !finding;
              find = '';
            }))),
      ),
      body: Column(children: [
        if (topic != null) Padding(padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s1), child: _quick ? _ttlBar() : _s(topic!['kind']) == 'task' ? _taskCard() : TopicCard(topic!)),
        if (finding) Padding(padding: const EdgeInsets.fromLTRB(DS.s4, DS.s1, DS.s4, DS.s1), child: TextField(key: const Key('chat-find-box'), autofocus: true, onChanged: (v) => setState(() => find = v.trim()), decoration: InputDecoration(hintText: w3('Search in this conversation', 'या संभाषणात शोधा', 'इस बातचीत में खोजें'), isDense: true, prefixIcon: const Icon(Icons.search_rounded), filled: true, fillColor: sk.card))),
        Expanded(
          child: err.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(DS.s4), child: InfoLine(err, bad: true, help: false, key: const Key('chat-err')))
              : !got
                  ? const SkeletonList(tiles: 0, rows: 4)
                  : ListView(key: const Key('chat-page'), controller: _sc, reverse: true, padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s3), children: list),
        ),
        if (got && !write)
          Container(
            key: const Key('chat-over'),
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s3 + MediaQuery.paddingOf(context).bottom),
            decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.cardLine ?? sk.line))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.lock_rounded, size: 18, color: sk.muted), const SizedBox(width: 6), Flexible(child: m.Text(topic?['closed'] is Map ? w3('This chat is completed', 'हा chat पूर्ण झाला', 'यह chat पूरा हुआ') : topic == null ? w3('An old chat without a subject', 'विषय नसलेला जुना chat', 'बिना विषय का पुराना chat') : w3('No message can be sent to this person any more', 'या व्यक्तीला आता message पाठवता येत नाही', 'इस व्यक्ति को अब message नहीं भेज सकते'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)))]),
              m.Text(topic == null ? w3('You can read it. For new work start a new chat.', 'तो वाचता येतो. नवीन कामासाठी नवीन chat सुरू करा.', 'इसे पढ़ सकते हैं। नए काम के लिए नया chat शुरू करें।') : w3('You can read it. New messages are closed.', 'तो वाचता येतो. नवीन message बंद आहेत.', 'इसे पढ़ सकते हैं। नए message बंद हैं।'), textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.4)),
            ]),
          ),
        if (got && !safe) Padding(padding: const EdgeInsets.all(DS.s3), child: InfoLine(w3('This phone did not give its safe – close the app and open it again to write.', 'फोनने key दिली नाही – app बंद करून पुन्हा उघडा, मग लिहा.', 'फ़ोन ने key नहीं दी – app बंद करके फिर खोलें, फिर लिखें।'), bad: true, help: false)),
        if (nokey && safe) Padding(padding: const EdgeInsets.all(DS.s3), child: InfoLine(w3('${_s(who['name'])} has not opened the new app yet. You can write once the app is updated on that phone.', '${_s(who['name'])} यांनी अजून नवीन app उघडले नाही. त्यांच्या फोनवर app update झाले की लिहिता येईल.', '${_s(who['name'])} ने अभी नया app नहीं खोला। उनके फ़ोन पर app update होने पर लिख सकेंगे।'), help: false, key: const Key('chat-nokey'))),
        if (got && write && safe && !nokey) _foot(),
      ]),
    );
  }

  Widget _tag(String t, {bool gold = false}) => Center(
        child: Container(
          margin: const EdgeInsets.only(top: DS.s3, bottom: DS.s1),
          padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: 5),
          decoration: BoxDecoration(color: gold ? (sk.dark ? const Color(0x33C8A664) : const Color(0xFFFFF1CF)) : sk.blank, borderRadius: BorderRadius.circular(99)),
          child: m.Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: gold ? (sk.dark ? const Color(0xFFE6CF9A) : const Color(0xFF7A5205)) : sk.muted)),
        ),
      );

  Widget _foot() => Container(
        decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.line))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2, DS.s3, DS.s2),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              if (about != null) Align(alignment: Alignment.centerLeft, child: InputChip(key: const Key('chat-about'), avatar: const Icon(Icons.schedule_rounded, size: 16), label: m.Text(aboutWords(about!), style: const TextStyle(fontSize: 12.5)), onDeleted: () => setState(() => about = null))),
              FilesRow(hold!),
              if (reply != null)
                Container(
                  key: const Key('chat-reply'),
                  margin: const EdgeInsets.only(bottom: DS.s1),
                  padding: const EdgeInsets.only(left: DS.s3),
                  decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12), border: const Border(left: BorderSide(color: Color(0xFFDDAD40), width: 4))),
                  child: Row(children: [Expanded(child: m.Text(_s(reply!['t']), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted))), IconButton(tooltip: w3('Remove', 'काढा', 'हटाएँ'), onPressed: () => setState(() => reply = null), icon: Icon(Icons.close_rounded, size: 18, color: sk.muted))]),
                ),
              const SizedBox(height: DS.s1),
              if (rec >= 0)
                Row(children: [
                  IconButton(key: const Key('mic-x'), tooltip: w3('Delete', 'काढून टाका', 'हटाएँ'), onPressed: () => _micEnd(false), icon: Icon(Icons.delete_outline_rounded, color: Theme.of(context).colorScheme.error)),
                  const SizedBox(width: DS.s2),
                  const Icon(Icons.mic_rounded, color: Color(0xFFDDAD40)),
                  const SizedBox(width: DS.s2),
                  Expanded(child: m.Text('${w3('Recording', 'आवाज घेत आहे', 'रिकॉर्ड हो रहा है')}  ${_mmss(rec)}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink))),
                  IconButton(key: const Key('mic-send'), tooltip: w3('Send', 'पाठवा', 'भेजें'), style: IconButton.styleFrom(backgroundColor: const Color(0xFFDDAD40), foregroundColor: Sk.goldInk, fixedSize: const Size(46, 46)), onPressed: () => _micEnd(true), icon: const Icon(Icons.send_rounded, size: 21)),
                ])
              else Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                IconButton(
                  key: const Key('chat-clip'),
                  tooltip: w3('Attach', 'जोडा', 'जोड़ें'),
                  style: IconButton.styleFrom(backgroundColor: sk.blank, fixedSize: const Size(46, 46)),
                  onPressed: () async {
                    final h = await askAttach(context);
                    if (h != null) await hold!.pick(h);
                  },
                  icon: Icon(Icons.attach_file_rounded, size: 21, color: sk.ink),
                ),
                const SizedBox(width: DS.s2),
                Expanded(
                  child: TextField(
                    key: const Key('chat-box'),
                    controller: c,
                    focusNode: _box,
                    minLines: 1,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(hintText: topic?['kind'] == 'task' ? w3('Write about this task', 'या कामाबद्दल लिहा', 'इस काम के बारे में लिखें') : w3('Type a message', 'Message लिहा', 'Message लिखें'), isDense: true, filled: true, fillColor: sk.blank, contentPadding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: 13), border: OutlineInputBorder(borderRadius: BorderRadius.circular(23), borderSide: BorderSide.none), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(23), borderSide: BorderSide.none)),
                  ),
                ),
                const SizedBox(width: DS.s2),
                ListenableBuilder(
                  listenable: Listenable.merge([c, hold!]),
                  builder: (_, __) {
                    final ok = !hold!.busy && (c.text.trim().isNotEmpty || hold!.files.isNotEmpty);
                    if (c.text.trim().isEmpty && hold!.files.isEmpty && !_box.hasFocus) return IconButton(key: const Key('chat-mic'), tooltip: w3('Voice message', 'आवाजाचा message', 'आवाज़ का message'), style: IconButton.styleFrom(backgroundColor: const Color(0xFFDDAD40), foregroundColor: Sk.goldInk, fixedSize: const Size(46, 46)), onPressed: _mic, icon: const Icon(Icons.mic_rounded, size: 22));
                    return IconButton(key: const Key('chat-send'), tooltip: w3('Send', 'पाठवा', 'भेजें'), style: IconButton.styleFrom(backgroundColor: const Color(0xFFDDAD40), disabledBackgroundColor: sk.blank, foregroundColor: Sk.goldInk, fixedSize: const Size(46, 46)), onPressed: ok ? _send : null, icon: const Icon(Icons.send_rounded, size: 21));
                  },
                ),
              ]),
            ]),
          ),
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.mine, required this.text, required this.at, required this.files, this.seen = false, this.got = false, this.waiting = false, this.fault = '', this.held = 0, this.onAgain, this.shut = false, this.reply, this.react = const {}, this.onLong, this.onTap, this.left = ''});

  /// a Quick chat: how long it stays
  final String left;
  final bool mine, seen, got, waiting, shut;
  final Map? reply;
  final Map react;
  final VoidCallback? onLong, onTap;
  final String text, at, fault;
  final List<Map> files;
  final int held;
  final VoidCallback? onAgain;
  @override
  Widget build(BuildContext context) {
    final d = _india(at), ink = mine ? Colors.white : sk.ink, soft = mine ? const Color(0xB3FFFFFF) : sk.muted;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
        GestureDetector(
          onLongPress: onLong,
          onTap: onTap,
          child: Container(
          constraints: BoxConstraints(maxWidth: math.min(520, MediaQuery.sizeOf(context).width * .78)),
          margin: const EdgeInsets.only(top: DS.s2),
          padding: const EdgeInsets.fromLTRB(13, 9, 13, 7),
          decoration: BoxDecoration(
            color: mine ? (sk.dark ? const Color(0xFF24408A) : const Color(0xFF14275C)) : sk.card,
            border: mine ? null : Border.all(color: sk.line),
            borderRadius: BorderRadius.circular(18).copyWith(bottomRight: mine ? const Radius.circular(5) : null, bottomLeft: mine ? null : const Radius.circular(5)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (reply != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(color: mine ? const Color(0x24FFFFFF) : sk.blank, borderRadius: BorderRadius.circular(9), border: const Border(left: BorderSide(color: Color(0xFFDDAD40), width: 3))),
                child: m.Text(_s(reply!['t']), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: soft)),
              ),
            if (shut)
              Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.lock_rounded, size: 16, color: soft), const SizedBox(width: 6), Flexible(child: m.Text(text, style: TextStyle(fontSize: 13.5, fontStyle: FontStyle.italic, color: soft)))])
            else if (text.isNotEmpty)
              onLong == null ? SelectableText(text, style: TextStyle(fontSize: 14.5, height: 1.4, color: ink)) : m.Text(text, style: TextStyle(fontSize: 14.5, height: 1.4, color: ink)),
            ChatFiles(files, light: mine),
            if (held > 0) Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.attach_file_rounded, size: 16, color: soft), m.Text('$held', style: TextStyle(fontSize: 13, color: soft))]),
            const SizedBox(height: 3),
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (d != null) m.Text(_clock(d), style: TextStyle(fontSize: 11, color: soft)),
              if (waiting) ...[m.Text(w3('Sending…', 'पाठवत आहे…', 'भेज रहा है…'), style: TextStyle(fontSize: 11, color: soft)), const SizedBox(width: 4), Icon(Icons.schedule_rounded, size: 14, color: soft)],
              if (mine && d != null) ...[const SizedBox(width: 4), tickIcon(seen: seen, got: got, onBlue: true, size: 17)],
            ]),
          ]),
        )),
        if (left.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(4, 3, 4, 0), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.timer_outlined, size: 13, color: sk.muted), const SizedBox(width: 3), m.Text(left, style: TextStyle(fontSize: 11.4, color: sk.muted))])),
        if (_s(react['me']).isNotEmpty || _s(react['other']).isNotEmpty)
          Transform.translate(
            offset: const Offset(0, -5),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: sk.line)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [for (final k in {_s(react['me']), _s(react['other'])}) if (_ChatScreenState.signs[k] != null) Icon(_ChatScreenState.signs[k], key: Key('react-$k'), size: 16, color: const Color(0xFFC08E27))]),
            ),
          ),
        if (fault.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: m.Text(fault, textAlign: TextAlign.end, style: TextStyle(fontSize: 12, color: sk.muted))),
        if (fault.isNotEmpty)
          TextButton.icon(
            key: const Key('chat-again'),
            onPressed: onAgain,
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: m.Text(w3('Not sent – send again', 'गेले नाही – पुन्हा पाठवा', 'नहीं गया – फिर भेजें'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }
}

/* ───────── the PIN: the old messages on a new phone ───────── */
class PinScreen extends StatefulWidget {
  const PinScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final a = TextEditingController(), b = TextEditingController(), o = TextEditingController();
  bool? has;
  String salt = '', err = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _look();
  }

  Future<void> _look() async {
    try {
      await ChatSeal.i.open(SessionScope.read(context).email);
      final r = await widget.ask({'action': 'chatPinOpen'});
      if (mounted) setState(() {
          has = r['has'] == true;
          salt = _s(r['s']);
        });
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  @override
  void dispose() {
    a.dispose();
    b.dispose();
    o.dispose();
    super.dispose();
  }

  Future<void> _do(Future<void> Function() go, String done) async {
    if (busy) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await go();
      if (!mounted) return;
      toast(context, done);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() {
          busy = false;
          err = errText(e);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    Widget box(String key, String t, TextEditingController c) => Padding(
        padding: const EdgeInsets.only(top: DS.s3),
        child: TextField(key: Key(key), controller: c, obscureText: true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)], onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: t, filled: true, fillColor: sk.blank, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))));
    Widget btn(String key, String t, bool on, VoidCallback go) => Padding(padding: const EdgeInsets.only(top: DS.s4), child: FilledButton(key: Key(key), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: const Color(0xFF14275C), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), onPressed: on && !busy ? go : null, child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4)) : m.Text(t, style: const TextStyle(fontWeight: FontWeight.w600))));
    Widget card(String t, String d, List<Widget> l) => Container(margin: const EdgeInsets.only(bottom: DS.s3), padding: const EdgeInsets.all(DS.s4), decoration: sk.box(radius: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [m.Text(t, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: sk.ink)), const SizedBox(height: 5), m.Text(d, style: TextStyle(fontSize: 13.5, height: 1.45, color: sk.muted)), ...l]));
    final easy = RegExp(r'^(\d)\1{5}$').hasMatch(a.text) || a.text == '123456' || a.text == '654321';
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: w3('Messages lock', 'Messages चा lock', 'Messages का lock')),
      body: ListView(key: const Key('pin-page'), padding: EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s6 + MediaQuery.paddingOf(context).bottom), children: [
        card(w3('Only the two of you can read a message', 'Message फक्त तुम्ही दोघेच वाचू शकता', 'Message केवल आप दोनों पढ़ सकते हैं'), w3('Every message, photo and voice is locked on your phone and opens only on the other phone. The company and the server cannot read it.', 'प्रत्येक message, photo आणि आवाज तुमच्या फोनवर lock होतो आणि फक्त समोरच्या फोनवर उघडतो. Company किंवा server तो वाचू शकत नाही.', 'हर message, photo और आवाज़ आपके फ़ोन पर lock होती है और केवल सामने वाले फ़ोन पर खुलती है। Company या server उसे नहीं पढ़ सकता।'), const []),
        if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('pin-err')),
        if (has == true)
          card(w3('Old messages on this phone', 'जुने messages या फोनवर', 'पुराने messages इस फ़ोन पर'), w3('You changed your phone? Enter your PIN to open the older messages here.', 'फोन बदलला? जुने messages इथे उघडायला तुमचा PIN टाका.', 'फ़ोन बदला? पुराने messages यहाँ खोलने के लिए अपना PIN डालें।'), [
            box('pin-old', 'PIN', o),
            btn('pin-open', w3('Open the old messages', 'जुने messages उघडा', 'पुराने messages खोलें'), o.text.length == 6, () => _do(() async {
                  final r = await widget.ask({'action': 'chatPinOpen', 'p': await ChatSeal.i.proof(o.text, salt)});
                  await ChatSeal.i.addRing(r);
                  await widget.ask({'action': 'chatPinSave', 'box': await ChatSeal.i.lockRing(o.text)}); // this phone's own key goes with it
                }, w3('Old messages are open', 'जुने messages उघडले', 'पुराने messages खुल गए'))),
          ]),
        if (has != null)
          card(has! ? w3('Change the PIN', 'PIN बदला', 'PIN बदलें') : w3('Set a PIN (if you wish)', 'PIN ठेवा (हवा असेल तर)', 'PIN रखें (चाहें तो)'), w3('With a 6-digit PIN your older messages open on a new phone. Nobody can tell you a forgotten PIN.', '6 अंकी PIN ठेवला तर नवीन फोनवर जुने messages उघडतात. विसरलेला PIN कोणीही सांगू शकत नाही.', '6 अंकों का PIN रखने पर नए फ़ोन पर पुराने messages खुलते हैं। भूला हुआ PIN कोई नहीं बता सकता।'), [
            box('pin-a', w3('New PIN', 'नवीन PIN', 'नया PIN'), a),
            box('pin-b', w3('The same PIN again', 'तोच PIN पुन्हा', 'वही PIN फिर से'), b),
            if (easy) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(w3('Choose a PIN that is harder to guess.', 'ओळखायला कठीण असा PIN निवडा.', 'ऐसा PIN चुनें जो आसानी से न पहचाना जाए।'), style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.error))),
            btn('pin-save', w3('Save the PIN', 'PIN save करा', 'PIN save करें'), a.text.length == 6 && a.text == b.text && !easy, () async {
              if (has! && !await ask(context, w3('Change the PIN?', 'PIN बदलायचा?', 'PIN बदलें?'), w3('If old messages from another phone are not opened here yet, open them with the old PIN first – after this they cannot be opened.', 'दुसऱ्या फोनवरचे जुने messages इथे अजून उघडले नसतील तर आधी जुन्या PIN ने उघडा – नंतर ते उघडणार नाहीत.', 'दूसरे फ़ोन के पुराने messages यहाँ नहीं खोले हों तो पहले पुराने PIN से खोलें – इसके बाद वे नहीं खुलेंगे।'), yes: w3('Change', 'बदला', 'बदलें'))) return;
              if (mounted) await _do(() async => widget.ask({'action': 'chatPinSave', 'box': await ChatSeal.i.lockRing(a.text)}), w3('PIN saved', 'PIN save झाला', 'PIN save हुआ'));
            }),
          ]),
      ]),
    );
  }
}
