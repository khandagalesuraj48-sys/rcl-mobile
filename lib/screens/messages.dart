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
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../core/attend.dart' show AttendKit, indiaDay;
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
import 'my_tasks.dart' show HandOverScreen, TaskScreen, askTaskDone, remindTask, taskPill;
import 'work_team.dart' show GiveTaskScreen, PickPeopleScreen, WorkFiles;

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
  List<Map> get body => [for (final f in files) {'path': f.path, 'name': f.name, 'size': f.bytes?.length ?? 0, if (via == 'workFileUrl') 'kind': f.taskKind, if (via == 'workFileUrl' && f.voice > 0) 'seconds': f.voice}];

  /// what stands of them INSIDE the sealed message, in the same order
  List<Map> get inner => [for (final f in files) {'k': f.key, 'n': f.name, 't': f.kind, if (f.voice > 0) 'd': f.voice, if (f.kind != 'photo' && f.kind != 'voice') 's': f.bytes?.length ?? 0}];

  Future<void> pick(String how) async {
    err = '';
    try {
      for (final x in await pickAttFiles(how, max - files.length)) {
        if (files.length >= max) break;
        final f = HeldFile(x.name.length > 100 ? x.name.substring(x.name.length - 100) : x.name, how == 'pdf' || x.name.toLowerCase().endsWith('.pdf') || (x.bytes.length > 4 && x.bytes[0] == 0x25 && x.bytes[1] == 0x50 && x.bytes[2] == 0x44 && x.bytes[3] == 0x46), x.bytes);
        if (f.kind != 'photo' && x.bytes.length > kFileMax) {
          err = tooBig(f.name);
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
      final b = f.kind == 'photo' ? await workJpg(f.bytes!) : f.bytes!;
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
      final k = via == 'workFileUrl' ? f.taskKind : f.pdf ? 'pdf' : 'photo', u = await ask({'action': via, 'kind': k, if (k == 'file') 'ext': f.ext, if (k == 'voice') 'ext': 'm4a'});
      await put(_s(u['url']), b, switch (k) { 'pdf' => 'application/pdf', 'file' => 'application/octet-stream', 'voice' => 'audio/mp4', _ => 'image/jpeg' });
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

  /// (3.270.0 – his words: "attachment every type ni add krta yeil") photo · pdf · voice · video · audio · file – by its name
  String get kind => voice > 0 ? 'voice' : pdf ? 'pdf' : fileKind(name);
  String get ext => RegExp(r'\.([A-Za-z0-9]{2,5})$').firstMatch(name)?.group(1)?.toLowerCase() ?? 'bin';

  /// HR's store of a task knows photo, PDF, voice – and any other file
  String get taskKind => const {'photo', 'pdf', 'voice'}.contains(kind) ? kind : 'file';

  /// its own key (a conversation) · how many seconds (a voice)
  String key = '';
  int voice = 0;

  /// where it lies in HR's store ('' – still on its way)
  String path = '';
}

/// the most one file may be (HR's store takes 10 MB; a sealed one is a little bigger than the file)
const kFileMax = 10 * 1024 * 1024 - 4096;
String tooBig(String n) => w3('$n is over 10 MB. Please send a smaller one.', '$n 10 MB पेक्षा मोठी आहे. लहान file पाठवा.', '$n 10 MB से बड़ी है। छोटी file भेजें।');

String fileKind(String name) => switch (RegExp(r'\.([A-Za-z0-9]{2,5})$').firstMatch(name)?.group(1)?.toLowerCase()) {
      null || 'jpg' || 'jpeg' || 'png' || 'webp' || 'heic' || 'heif' || 'gif' || 'bmp' => 'photo',
      'pdf' => 'pdf',
      'mp4' || 'mov' || '3gp' || 'mkv' || 'webm' || 'avi' || 'm4v' => 'video',
      'm4a' || 'mp3' || 'aac' || 'wav' || 'ogg' || 'opus' || 'amr' => 'audio',
      _ => 'file',
    };
IconData fileSign(String kind, [String name = '']) => switch (kind) {
      'pdf' => Icons.picture_as_pdf_rounded,
      'photo' => Icons.image_rounded,
      'video' => Icons.movie_rounded,
      'audio' || 'voice' => Icons.audio_file_rounded,
      _ => RegExp(r'\.(xls|xlsx|csv)$', caseSensitive: false).hasMatch(name) ? Icons.table_chart_rounded : Icons.description_rounded,
    };
String fileSize(num b) => b <= 0 ? '' : b < 1 << 20 ? '${math.max(1, (b / 1024).round())} KB' : '${(b / (1 << 20)).toStringAsFixed(1)} MB';

/// A file put in the phone's Downloads (its notification opens it).
Future<void> saveFile(BuildContext context, String name, Future<Uint8List> Function() get) async {
  try {
    final n = name.isEmpty ? 'File' : name, ext = RegExp(r'\.([A-Za-z0-9]{2,5})$').firstMatch(n)?.group(1)?.toLowerCase() ?? '';
    final mime = const {'pdf': 'application/pdf', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'mp4': 'video/mp4', 'mov': 'video/quicktime', '3gp': 'video/3gpp', 'mp3': 'audio/mpeg', 'm4a': 'audio/mp4', 'wav': 'audio/x-wav', 'csv': 'text/csv', 'txt': 'text/plain', 'doc': 'application/msword', 'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'xls': 'application/vnd.ms-excel', 'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'ppt': 'application/vnd.ms-powerpoint', 'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation', 'zip': 'application/zip'}[ext] ?? 'application/octet-stream';
    final ok = await AttendKit.kit.saveDownload(await get(), n, mime, w3('Downloaded – touch to open', 'Download झाले – उघडण्यासाठी दाबा', 'Download हुआ – खोलने के लिए दबाएँ'));
    if (context.mounted) toast(context, ok ? w3('Saved in Downloads: $n', 'Downloads मध्ये ठेवले: $n', 'Downloads में रखा: $n') : w3('This phone could not save the file.', 'या फोनवर file ठेवता आली नाही.', 'इस फ़ोन पर file नहीं रखी जा सकी।'), bad: !ok);
  } catch (e) {
    if (context.mounted) toast(context, errText(e), bad: true);
  }
}

/// (3.270.0, his approved picture 25) ATTACH ANYTHING – a task and a chat: Camera · Photos · Video · PDF, Word, Excel · Audio · Voice note · Location · Any file. Gives the way, or null.
Future<String?> askAttachAny(BuildContext context, {bool place = true, bool voice = true}) => showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30)), side: BorderSide(color: Color(0xFFD9A93F), width: 1.5)),
      builder: (c) {
        final l = [
          ('camera', Icons.photo_camera_rounded, w3('Camera', 'Camera', 'Camera')),
          ('gallery', Icons.image_rounded, w3('Photos', 'Photos', 'Photos')),
          ('video', Icons.videocam_rounded, w3('Video', 'Video', 'Video')),
          ('docs', Icons.description_rounded, w3('PDF, Word, Excel', 'PDF, Word, Excel', 'PDF, Word, Excel')),
          ('audio', Icons.audio_file_rounded, w3('Audio', 'Audio', 'Audio')),
          if (voice) ('voice', Icons.mic_rounded, w3('Voice Note', 'आवाज', 'आवाज़')),
          if (place) ('place', Icons.place_rounded, w3('Location', 'जागा', 'जगह')),
          ('any', Icons.folder_rounded, w3('Any File', 'कोणतीही file', 'कोई भी file')),
        ];
        Widget one(int i, double w) {
          final (k, icon, t) = l[i];
          final gold = i.isEven;
          return SizedBox(
            width: w,
            child: Semantics(
              button: true,
              child: GestureDetector(
                key: Key('att-$k'),
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(c).pop(k),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 62, height: 62, alignment: Alignment.center, decoration: BoxDecoration(gradient: gold ? sk.fill : (sk.dark ? Royal.graphite : Royal.blue), borderRadius: BorderRadius.circular(20)), child: Icon(icon, size: 27, color: gold ? Sk.goldInk : Royal.gold)),
                  const SizedBox(height: DS.s2),
                  m.Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: sk.ink, height: 1.25)),
                ]),
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s5),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, DS.s4), child: m.Text(w3('Attach', 'जोडा', 'जोड़ें'), style: royal(20, sk.ink))),
            LayoutBuilder(builder: (_, b) {
              final n = b.maxWidth < 270 ? 3 : 4, w = (b.maxWidth - (n - 1) * 6) / n;
              return Wrap(spacing: 6, runSpacing: DS.s4, children: [for (var i = 0; i < l.length; i++) one(i, w)]);
            }),
          ]),
        );
      },
    );

/// where he stands now, for a message: { lat, lng, acc }
Future<Map<String, Object>> Function() herePlace = () async {
  final f = await AttendKit.kit.where();
  return {'lat': double.parse(f.lat.toStringAsFixed(6)), 'lng': double.parse(f.lng.toStringAsFixed(6)), 'acc': f.acc.round()};
};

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
  const FilesRow(this.hold, {super.key, this.button = false, this.any});
  final FileHold hold;

  /// (a task) its own sheet: any kind of file
  final Future<void> Function()? any;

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
                      f.path.isEmpty ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(fileSign(f.kind, f.name), size: 19, color: sk.link),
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
        files: [for (final f in hold.files) (name: f.voice > 0 ? '${w3('Voice Note', 'आवाज', 'आवाज़')} ${_mmss(f.voice)}' : f.name, pdf: f.pdf, bytes: f.kind == 'photo' || f.pdf ? f.bytes : null, ready: f.path.isNotEmpty)],
        room: hold.files.length < FileHold.max,
        removeKey: 'held-x',
        addKey: 'att-add',
        onRemove: (i) => hold.remove(hold.files[i]),
        onAdd: () async {
          if (any != null) return any!();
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
                                      ? Icon(fileSign(fileKind(f.name), f.name), size: 34, color: waitInk())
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
            if (f['k'] == 'voice' || f['k'] == 'audio') _VoicePlay(f, light: light) else if (f['k'] == 'video' || f['k'] == 'file') _FileTile(f, light: light) else GestureDetector(
              key: Key('chat-file-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final s = SessionScope.read(context);
                final seen = [for (final x in files) if (x['k'] != 'voice' && x['k'] != 'audio' && x['k'] != 'video' && x['k'] != 'file') x];
                Navigator.of(context).push(MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => FileViewer(title: w3('Attached', 'जोडलेले', 'जुड़ा हुआ'), start: math.max(0, seen.indexOf(f)), files: [
                          for (final x in seen) ViewFile(name: _s(x['n']).isEmpty ? 'Photo' : _s(x['n']), mime: x['k'] == 'pdf' ? 'application/pdf' : 'image/jpeg', sub: '', link: () async => _s((await hrAsk(s, {'action': 'chatFile', 't': x['t']}))['url']), data: x['key'] == null ? null : () => _bytes(s, x)),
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
                  if (f['key'] != null) IconButton(key: Key('chat-save-$i'), tooltip: w3('Download', 'Download', 'Download'), onPressed: () => saveFile(context, _s(f['n']), () => _bytes(SessionScope.read(context), f)), icon: Icon(Icons.download_rounded, size: 20, color: light ? Colors.white : sk.muted)),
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

/// a video, a Word / Excel … of a conversation: its name and size; pressed – into the phone's Downloads
class _FileTile extends StatefulWidget {
  const _FileTile(this.f, {required this.light});
  final Map f;
  final bool light;
  @override
  State<_FileTile> createState() => _FileTileState();
}

class _FileTileState extends State<_FileTile> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final f = widget.f, n = _s(f['n']), ink = widget.light ? Colors.white : sk.ink, soft = widget.light ? const Color(0xB3FFFFFF) : sk.muted;
    return GestureDetector(
      key: const Key('chat-doc'),
      behavior: HitTestBehavior.opaque,
      onTap: busy
          ? null
          : () async {
              setState(() => busy = true);
              final s = SessionScope.read(context);
              await saveFile(context, n, () => _bytes(s, f));
              if (mounted) setState(() => busy = false);
            },
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        margin: const EdgeInsets.only(top: DS.s1 + 2),
        padding: const EdgeInsets.symmetric(horizontal: DS.s2 + 2, vertical: DS.s2),
        decoration: BoxDecoration(color: widget.light ? const Color(0x24FFFFFF) : sk.blank, borderRadius: BorderRadius.circular(DS.s3)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(fileSign(_s(f['k']), n), size: 26, color: widget.light ? const Color(0xFFF1D27A) : sk.link),
          const SizedBox(width: DS.s2 + 2),
          Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [m.Text(n.isEmpty ? 'File' : n, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: ink, height: 1.25)), if (_i(f['s']) > 0) m.Text(fileSize(_i(f['s'])), style: TextStyle(fontSize: 11.8, color: soft))])),
          const SizedBox(width: DS.s2 + 2),
          busy ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: soft)) : Icon(Icons.download_rounded, size: 21, color: soft),
        ]),
      ),
    );
  }
}

/// a place sent in a chat: pressed – the phone's map
class _PlaceTile extends StatelessWidget {
  const _PlaceTile(this.p, {required this.light});
  final Map p;
  final bool light;
  @override
  Widget build(BuildContext context) => GestureDetector(
        key: const Key('chat-place'),
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          try {
            await launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${p['lat']},${p['lng']}'), mode: LaunchMode.externalApplication);
          } catch (_) {/* no map on this phone */}
        },
        child: Container(
          width: 224,
          margin: const EdgeInsets.only(top: DS.s1),
          padding: const EdgeInsets.all(DS.s2 + 2),
          decoration: BoxDecoration(color: light ? const Color(0x24FFFFFF) : sk.blank, borderRadius: BorderRadius.circular(DS.s3)),
          child: Row(children: [
            Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.place_rounded, size: 24, color: Sk.goldInk)),
            const SizedBox(width: DS.s2 + 2),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(w3('Location', 'जागा', 'जगह'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: light ? Colors.white : sk.ink)), m.Text(w3('Open On The Map', 'Map वर उघडा', 'Map पर खोलें'), style: TextStyle(fontSize: 12, color: light ? const Color(0xB3FFFFFF) : sk.muted))])),
          ]),
        ),
      );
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
          if (o['loc'] is Map) 'loc': o['loc'],
          if (o['fw'] is Map) 'fw': o['fw'],
          'files': [for (var i = 0; i < f.length && i < inner.length; i++) {'k': inner[i]['t'], 'n': inner[i]['n'], 'd': inner[i]['d'], 's': inner[i]['s'] ?? f[i]['s'], 'key': inner[i]['k'], 't': f[i]['t']}],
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

String _kindWord(String k) => switch (k) { 'photo' => 'Photo', 'pdf' => 'PDF', 'voice' => w3('Voice message', 'आवाजाचा message', 'आवाज़ का message'), 'video' => 'Video', 'audio' => 'Audio', 'file' => 'File', 'place' => w3('Location', 'जागा', 'जगह'), _ => '' };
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

Widget searchBox(Key key, String hint, void Function(String) on, {TextEditingController? controller}) => Container(
      constraints: const BoxConstraints(minHeight: 50),
      decoration: sk.box(radius: 25),
      padding: const EdgeInsets.symmetric(horizontal: DS.s4),
      child: Row(children: [
        Icon(Icons.search_rounded, size: 21, color: sk.muted),
        const SizedBox(width: DS.s2 + 2),
        Expanded(child: TextField(key: key, controller: controller, onChanged: (v) => on(v.trim()), textInputAction: TextInputAction.search, style: TextStyle(fontSize: 14.5, color: sk.ink), decoration: InputDecoration(isCollapsed: true, contentPadding: const EdgeInsets.symmetric(vertical: 14), border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: hint, hintStyle: TextStyle(fontSize: 14.5, color: sk.faint)))),
      ]),
    );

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
  return (w3('Due ${dayName(due)}', '${dayName(due)} पर्यंत', '${dayName(due)} तक'), 'b');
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

  /// (3.270.0) a task of several people: the conversations under its one chat
  static final Set<int> opens = {};
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _Out {
  _Out(this.text, this.files, this.inner, this.about, this.reply, {this.loc});
  final Map? loc;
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

  /* (3.270.0 – his words: "jya task war click krel te task chat screen madhe open … pratek task chi chat screen"; "ekach task multiple loka madhe") ONE CHAT A TASK: with the other one, or with everybody who has the same task.
   * Under it stand the locked chats of two, one with each (rcl-hr chatTask): a message is sealed for each phone and shown here once ([_putTask]). */
  bool _tm = false;
  int _tid = 0;
  List<Map> people = [];
  final Map<int, Map> _raw = {};
  bool get _many => people.length > 1;
  void _putTask(List<Map> l) {
    for (final x in l) {
      _raw[_i(x['id'])] = x;
    }
    final out = <String, Map>{};
    for (final k in _raw.keys.toList()..sort()) {
      final x = _raw[k]!, g = x['mine'] == true && _s(x['g']).isNotEmpty ? 'g${x['g']}' : '$k', had = out[g];
      if (had == null) {
        out[g] = {...x, 'ids': [k]};
        continue;
      }
      (had['ids'] as List).add(k);
      for (final f in const ['got', 'read']) {
        had[f] = _s(had[f]).isEmpty || _s(x[f]).isEmpty ? '' : (_s(had[f]).compareTo(_s(x[f])) > 0 ? had[f] : x[f]); // reached / read by ALL of them
      }
      if (had['shut'] == true && x['shut'] != true) out[g] = {...x, 'ids': had['ids'], 'got': had['got'], 'read': had['read']};
      if (_s(_m(had['react'])['other']).isEmpty && _s(_m(x['react'])['other']).isNotEmpty) had['react'] = x['react'];
    }
    msgs
      ..clear()
      ..addAll(out.values);
  }

  Future<void> _loadTask({int before = 0}) async {
    final r = await widget.ask({'action': 'chatTask', 'task': _tid, if (before > 0) 'before': before});
    ChatSeal.i.learn(r['keys']);
    if (!mounted) return;
    final ok = await _keysReady(SessionScope.read(context), widget.ask, _s(r['my_kid'])), l = await _readMsgs(r['msgs']), first = !got;
    if (!mounted) return;
    setState(() {
      got = true;
      err = '';
      people = _l(r['people']);
      if (people.isNotEmpty) who = people.first;
      ChatScreen.opens
        ..clear()
        ..addAll([for (final p in people) if (_i(p['chat']) > 0) _i(p['chat'])]);
      write = people.any((p) => p['write'] == true);
      kid = _s(people.where((p) => p['write'] == true && _s(p['kid']).isNotEmpty).firstOrNull?['kid']);
      online = people.any((p) => p['online'] == true);
      if (first || before > 0) more = r['more'] == true;
      _putTask(l);
      safe = ok;
    });
    if (first) unawaited(_taskNow());
  }

  /// one message to everybody who can read it; who did not get it is said by name
  Future<void> _sendTask(_Out now) async {
    Future<Map<String, dynamic>> go(List<Map> to) async => widget.ask({
          'action': 'chatTaskSend',
          'client_id': now.cid,
          'kind': now.loc != null ? 'place' : now.inner.isEmpty ? 'text' : _s(now.inner.first['t']),
          'files': now.files,
          'to': [for (final p in to) {'with': p['id'], 'topic': p['topic'], 'enc': await ChatSeal.i.seal({'t': now.text, if (now.inner.isNotEmpty) 'f': now.inner, if (now.reply != null) 'r': now.reply, if (now.loc != null) 'loc': now.loc}, _s(p['kid']))}],
        });
    List<Map> can() => [for (final p in people) if (p['write'] == true && _s(p['kid']).isNotEmpty) p];
    Map<String, dynamic> r;
    try {
      r = await go(can());
    } on ApiError catch (e) {
      if (e.code != 'key') rethrow;
      await _loadTask();
      r = await go(can());
    }
    var sent = _l(r['sent']);
    final moved = {for (final x in sent) if (x['ok'] != true && x['code'] == 'key') _s(x['with'])};
    if (moved.isNotEmpty) {
      await _loadTask();
      sent = [for (final x in sent) if (!moved.contains(_s(x['with']))) x, ..._l((await go([for (final p in can()) if (moved.contains(_s(p['id']))) p]))['sent'])];
    }
    final l = await _readMsgs([for (final x in sent) if (x['ok'] == true) {..._m(x['msg']), 'g': now.cid, 'chat': x['chat']}]);
    if (!mounted) return;
    setState(() {
      out.remove(now);
      _putTask(l);
    });
    final not = [for (final x in sent) if (x['ok'] != true) _s(people.where((p) => p['id'] == x['with']).firstOrNull?['name'])].where((x) => x.isNotEmpty).join(', ');
    if (not.isNotEmpty) toast(context, w3('Not sent to $not.', '$not यांना गेले नाही.', '$not को नहीं गया।'), bad: true);
  }

  List<Map> _same = []; // every row of this task (several people): who gave it sees where each stands
  Future<void> _taskNow() async {
    final t = topic, ref = _s(t?['ref']);
    if (_s(t?['kind']) != 'task' || ref.isEmpty) return;
    final his = !people.any((p) => p['giver'] == true);
    try {
      final r = await widget.ask({'action': 'workTasks', 'side': his ? 'given' : 'mine'}), rows = _l(r['rows']), x = rows.where((x) => _s(x['id']) == ref).firstOrNull ?? rows.where((x) => _s(x['id']) == '$_tid').firstOrNull;
      if (!mounted || x == null) return;
      setState(() {
        task = x;
        _same = _s(x['grp']).isEmpty ? [x] : [for (final y in rows) if (y['grp'] == x['grp'] && _s(y['status']) != 'cancelled') y];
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

  /// who gave it: the first of those who are done – to check
  Map? get _toCheck => _given ? _same.where((x) => _s(x['status']) == 'done').firstOrNull : null;
  bool _telling = false;
  Future<void> _remind() async {
    setState(() => _telling = true);
    var ok = false;
    for (final x in _same.where((x) => _s(x['status']) == 'open')) {
      if (!mounted) return;
      ok = await remindTask(context, widget.ask, x) || ok;
    }
    if (mounted) setState(() => _telling = false);
  }

  Future<void> _check() async {
    await Navigator.of(context).push<bool>(hrRoute<bool>(TaskScreen(ask: widget.ask, task: _toCheck!, given: true, today: _today, chat: false)));
    if (mounted) unawaited(_load());
    unawaited(_taskNow());
  }

  /// ⋮ – his own task: Edit · Add people · Hand over · Remind · Delete; for everybody: Details, Search
  Future<void> _menu() async {
    final x = task, mine = _given && x != null && _same.any((y) => const {'open', 'done'}.contains(_s(y['status'])));
    final v = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30)), side: BorderSide(color: Color(0xFFD9A93F), width: 1.5)),
      builder: (c) {
        Widget way(String k, IconData i, String t, String sub, {bool red = false}) => InkWell(
              key: Key('tm-$k'),
              onTap: () => Navigator.of(c).pop(k),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: DS.s3 + 1),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))),
                child: Row(children: [
                  SizedBox(width: 40, child: Icon(i, size: 24, color: red ? lateInk() : waitInk())),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [m.Text(t, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: red ? lateInk() : sk.ink)), if (sub.isNotEmpty) m.Text(sub, style: TextStyle(fontSize: 13, color: sk.muted, height: 1.35))])),
                  Icon(Icons.chevron_right_rounded, size: 21, color: sk.faint),
                ]),
              ),
            );
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DS.s5, 0, DS.s5, DS.s4),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            m.Text(topicWhat(topic ?? const {}), maxLines: 2, overflow: TextOverflow.ellipsis, style: royal(18.5, sk.ink)),
            const SizedBox(height: DS.s2),
            if (mine) ...[
              way('edit', Icons.edit_rounded, w3('Edit Task', 'काम बदला', 'काम बदलें'), w3('Name, details, date, files', 'नाव, माहिती, तारीख, files', 'नाम, जानकारी, तारीख, files')),
              way('add', Icons.group_add_rounded, w3('Add People', 'आणखी लोक जोडा', 'और लोग जोड़ें'), w3('The same task for more people', 'हेच काम आणखी लोकांना', 'यही काम और लोगों को')),
              way('move', Icons.swap_horiz_rounded, w3('Hand Over', 'दुसऱ्याला द्या', 'दूसरे को सौंपें'), w3('Shift it to another person', 'हे काम दुसऱ्या व्यक्तीकडे', 'यह काम दूसरे व्यक्ति को')),
              if (_same.any((y) => _s(y['status']) == 'open')) way('remind', Icons.notifications_active_rounded, w3('Remind', 'आठवण द्या', 'याद दिलाएँ'), ''),
            ],
            if (x != null) way('details', Icons.info_outline_rounded, w3('Details', 'माहिती', 'जानकारी'), ''),
            way('find', Icons.search_rounded, w3('Search In This Chat', 'या chat मध्ये शोधा', 'इस chat में खोजें'), ''),
            if (mine) way('off', Icons.delete_rounded, w3('Delete Task', 'काम काढा', 'काम हटाएँ'), _same.length > 1 ? w3('It goes for everyone', 'सगळ्यांसाठी जाते', 'सबके लिए हटता है') : '', red: true),
          ]),
        );
      },
    );
    if (v == null || !mounted) return;
    final nav = Navigator.of(context);
    switch (v) {
      case 'edit':
        if (await nav.push<bool>(hrRoute<bool>(GiveTaskScreen(ask: widget.ask, edit: x))) == true) await _again();
      case 'add':
        final l = await nav.push<List<Map>>(hrRoute<List<Map>>(PickPeopleScreen(ask: widget.ask, not: {for (final p in people) _s(p['id'])})));
        if (l != null && l.isNotEmpty && mounted) await _do({'action': 'workTaskAdd', 'id': x!['id'], 'tos': [for (final p in l) p['id']]}, l.length == 1 ? w3('${_s(l.first['name'])} was added.', '${_s(l.first['name'])} यांना जोडले.', '${_s(l.first['name'])} को जोड़ा।') : w3('${l.length} people were added.', '${l.length} जणांना जोडले.', '${l.length} लोगों को जोड़ा।'));
      case 'move':
        final open = [for (final y in _same) if (const {'open', 'done'}.contains(_s(y['status']))) y];
        final y = open.length == 1 ? open.first : await showSheet<Map>(
            context: context,
            backgroundColor: sk.card,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (c) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s4),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Padding(padding: const EdgeInsets.only(left: 4, bottom: DS.s2), child: m.Text(w3('Whose Task?', 'कोणाचे काम?', 'किसका काम?'), style: royal(19, sk.ink))),
                    for (final z in open) ListTile(key: Key('mv-${_m(z['who'])['code']}'), leading: rkFace(_s(_m(z['who'])['name']), _s(_m(z['who'])['photo'])), title: m.Text(_s(_m(z['who'])['name']), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)), onTap: () => Navigator.of(c).pop(z)),
                  ]),
                ));
        if (y == null || !mounted) return;
        final done = await nav.push<bool>(hrRoute<bool>(HandOverScreen(ask: widget.ask, task: y, old: [for (final z in _raw.keys.toList()..sort()) if (!_many || _i(_raw[z]!['chat']) == _i(people.where((p) => _s(p['id']) == _s(_m(y['who'])['id'])).firstOrNull?['chat'])) _raw[z]!], me: _myName())));
        if (done == true && mounted) await _again();
      case 'remind':
        await _remind();
      case 'details':
        await _details();
      case 'find':
        setState(() {
          finding = !finding;
          find = '';
        });
      case 'off':
        if (!await ask(context, w3('Delete this task?', 'हे काम काढायचे?', 'यह काम हटाएँ?'), _same.length > 1 ? w3('It goes for all ${_same.length} people. They will be informed.', 'सगळ्या ${_same.length} जणांसाठी जाईल. त्यांना कळवले जाईल.', 'सभी ${_same.length} लोगों के लिए हटेगा। उन्हें बताया जाएगा।') : w3('${_s(who['name'])} will be informed.', '${_s(who['name'])} यांना कळवले जाईल.', '${_s(who['name'])} को बताया जाएगा।'), yes: w3('Delete', 'काढा', 'हटाएँ'), danger: true) || !mounted) return;
        if (await _do({'action': 'workTaskCancel', 'id': x!['id'], 'all': true}, w3('Task deleted.', 'काम काढले.', 'काम हटाया।'), stay: false) && mounted) nav.pop();
    }
  }

  String _myName() => _s(_m(_l(task?['road']).firstOrNull ?? const {})['name']);
  Future<bool> _do(Map<String, dynamic> body, String said, {bool stay = true}) async {
    try {
      await widget.ask(body);
      if (!mounted) return true;
      toast(context, said);
      if (stay) await _again();
      return true;
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
      return false;
    }
  }

  /// the task was changed: the people, the messages and the card are read again
  Future<void> _again() async {
    _raw.clear();
    await _load();
    await _taskNow();
    final x = task;
    if (mounted && x != null) setState(() => topic = {...?topic, 'title': _s(x['what'])});
  }

  static String _dueWords(Map x, String today) {
    final t = taskPill(x, false, today).$1, at = _s(x['time']);
    return const {'open'}.contains(_s(x['status'])) && at.isNotEmpty ? '$t, ${ampm(at)}' : t;
  }

  Widget _taskCard() {
    final x = task, giver = people.where((p) => p['giver'] == true).firstOrNull, mine = giver != null, open = x != null && _s(x['status']) == 'open', check = _toCheck, done = _same.where((y) => _s(y['status']) != 'open').length;
    final face = mine ? giver : who, name = _s(face['name']);
    final head = mine ? w3('Assigned by $name', '$name यांनी दिले', '$name ने दिया') : _many ? w3('${people.length} people', '${people.length} जण', '${people.length} लोग') : w3('$name has it', '$name यांच्याकडे', '$name के पास');
    final sub = x == null ? '' : !mine && _many ? w3('$done of ${_same.length} done, ${_dueWords(x, _today)}', '${_same.length} पैकी $done झाले, ${_dueWords(x, _today)}', '${_same.length} में से $done हुए, ${_dueWords(x, _today)}') : check != null ? w3('Says it is done', 'पूर्ण झाले म्हणतात', 'पूरा बताया') : _dueWords(x, _today), late = x?['over'] == true;
    final end = x == null
        ? null
        : mine
            ? (open ? rkButton(w3('Done', 'झाले', 'हो गया'), key: const Key('chat-done'), icon: Icons.check_rounded, height: 42, size: 14, onTap: _markDone) : null)
            : check != null
                ? rkButton(w3('Check', 'तपासा', 'जाँचें'), key: const Key('chat-review'), height: 42, size: 14, onTap: _check)
                : _same.any((y) => _s(y['status']) == 'open')
                    ? rkButton(w3('Remind', 'आठवण', 'याद'), key: const Key('chat-remind'), height: 42, size: 14, busy: _telling, onTap: _remind)
                    : null;
    return GestureDetector(
      key: const Key('topic-card'),
      behavior: HitTestBehavior.opaque,
      onTap: x == null ? null : _details,
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
        decoration: BoxDecoration(color: sk.dark ? const Color(0x1FC8A664) : const Color(0xFFFFFAEE), borderRadius: BorderRadius.circular(20), border: Border.all(color: sk.dark ? const Color(0x55C8A664) : const Color(0xFFEBD9A6))),
        child: Row(children: [
          rkFace(name, _s(face['photo']), size: 40),
          const SizedBox(width: DS.s2 + 2),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              m.Text(head, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.25)),
              if (sub.isNotEmpty) m.Text(sub, key: const Key('topic-state'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: late ? lateInk() : sk.muted, height: 1.35)),
            ]),
          ),
          if (end != null) ...[const SizedBox(width: DS.s2), ConstrainedBox(constraints: const BoxConstraints(maxWidth: 118), child: end)],
        ]),
      ),
    );
  }

  /// what was asked: the details and the files given with it – the first thing of the chat
  Widget? _asked() {
    final x = task;
    if (x == null || (_s(x['details']).isEmpty && _i(x['papers']) == 0)) return null;
    return Align(
      alignment: _given ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        key: const Key('chat-asked'),
        constraints: BoxConstraints(maxWidth: math.min(520, MediaQuery.sizeOf(context).width * .82)),
        margin: const EdgeInsets.only(top: DS.s2),
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
        decoration: BoxDecoration(color: sk.card, border: Border.all(color: sk.line), borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (_s(x['details']).isNotEmpty) m.Text(_s(x['details']), style: TextStyle(fontSize: 14.5, height: 1.4, color: sk.ink)),
          if (_i(x['papers']) > 0) Padding(padding: EdgeInsets.only(top: _s(x['details']).isEmpty ? 0 : DS.s2), child: WorkFiles(key: ValueKey('wf-${x['id']}-${x['papers']}'), ask: widget.ask, of: {'task': x['id'], 'part': 'given'}, title: _s(x['what']))),
        ]),
      ),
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
    if (_s(widget.topic?['kind']) == 'task') _asTask(widget.topic!);
    Notes.i.changed.addListener(_load);
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && _front && ModalRoute.of(context)?.isCurrent != false) _load();
    });
    _load();
  }

  void _asTask(Map t) {
    _tm = true;
    _tid = int.tryParse(_s(t['ref'])) ?? 0;
    topic = t;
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
    if (_tm) ChatScreen.opens.clear();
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
      if (_tm) {
        await _loadTask();
        return;
      }
      final r = await widget.ask({'action': 'chatOpen', ..._to});
      // (3.270.0) a message's notification of a task: the task's one chat (not his any more: the old chat, to read)
      final tp = _m(r['topic']);
      if (!got && _s(tp['kind']) == 'task' && tp['closed'] is! Map) {
        _asTask(tp);
        try {
          await _loadTask();
          return;
        } on ApiError catch (e) {
          if (e.status != 403 && e.status != 404) rethrow;
          _tm = false;
        }
      }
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
      if (_tm) {
        await _loadTask(before: (_raw.keys.toList()..sort()).first);
        if (mounted) setState(() => older = false);
        return;
      }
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

  Future<void> _send([_Out? again, Map? loc]) async {
    final h = hold!;
    var o = again;
    if (o == null) {
      final t = c.text.trim();
      if (loc == null && (h.busy || (t.isEmpty && h.files.isEmpty))) return;
      o = loc != null ? _Out('', const [], const [], null, null, loc: loc) : _Out(t, h.body, h.inner, about, reply);
      if (loc == null) {
        reply = null;
        c.clear();
        h.clear();
      }
      out.add(o);
    }
    final now = o;
    setState(() => now.err = '');
    if (_sc.hasClients) _sc.jumpTo(0);
    try {
      if (_tm) return await _sendTask(now);
      Future<Map<String, dynamic>> go() async => widget.ask({'action': 'chatSend', ..._to, 'enc': await ChatSeal.i.seal({'t': now.text, if (now.inner.isNotEmpty) 'f': now.inner, if (now.reply != null) 'r': now.reply, if (now.loc != null) 'loc': now.loc}, kid), 'kind': now.loc != null ? 'place' : now.inner.isEmpty ? 'text' : _s(now.inner.first['t']), 'files': now.files, if (now.about != null) 'about': now.about, 'client_id': now.cid});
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
    final ids = x['ids'] is List ? x['ids'] as List : [x['id']];
    void show(String k) => setState(() => _tm ? _putTask([for (final i in ids) {..._raw[_i(i)]!, 'react': {..._m(_raw[_i(i)]!['react']), 'me': k}}]) : _put([{...x, 'react': {...had, 'me': k}}]));
    show(now);
    try {
      for (final i in ids) {
        await widget.ask({'action': 'chatReact', 'id': i, 'r': now});
      }
    } catch (e) {
      if (!mounted) return;
      show(_s(had['me']));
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
      list.add(_Bubble(mine: true, text: o.text, at: '', files: const [], waiting: o.err.isEmpty, fault: o.err, held: o.files.length, reply: o.reply, loc: o.loc, onAgain: () => _send(o)));
    }
    for (var i = msgs.length - 1; i >= 0; i--) {
      if (find.isNotEmpty && !_s(msgs[i]['text']).toLowerCase().contains(find.toLowerCase())) continue;
      if (_s(msgs[i]['gone']).isNotEmpty && DateTime.tryParse(_s(msgs[i]['gone']))?.isAfter(DateTime.now()) == false) continue; // (a Quick chat) its time is over
      final x = msgs[i], shut = x['shut'] == true, day = _india(x['at']), before = i > 0 ? _india(msgs[i - 1]['at']) : null, a = x['about'];
      list.add(_Bubble(key: Key('chat-${x['id']}'), from: fromWords(x), loc: x['loc'] is Map ? x['loc'] as Map : null, mine: x['mine'] == true, text: shut ? lockedWords() : _s(x['text']), shut: shut, reply: x['reply'] is Map ? x['reply'] as Map : null, react: _m(x['react']), onLong: shut ? null : () => _press(x), onTap: shut ? () => Navigator.of(context).push(hrRoute<void>(PinScreen(ask: widget.ask))).then((_) => _load()) : null, at: _s(x['at']), files: _l(x['files']), seen: x['mine'] == true && (_s(x['read']).isNotEmpty || _i(x['id']) <= seen), got: x['mine'] == true && (_s(x['got']).isNotEmpty || _i(x['id']) <= reached), left: _s(x['gone']).isEmpty ? '' : leftWord(_s(x['gone']))));
      if (a is Map) list.add(_tag(aboutWords(a), gold: true));
      if (day != null && (before == null || _ymd(before) != _ymd(day))) list.add(_tag(chatWhen(x['at'], day: true)));
    }
    final asked = more ? null : _asked();
    if (asked != null) list.add(asked);
    if (got && safe && msgs.isEmpty && (!_tm || write)) list.add(Padding(padding: const EdgeInsets.only(top: DS.s4), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.lock_rounded, size: 15, color: sk.muted), const SizedBox(width: 6), Flexible(child: m.Text(_many ? w3('Only the people of this task can read this chat.', 'हा chat फक्त या कामातले लोकच वाचू शकतात.', 'यह chat केवल इस काम के लोग पढ़ सकते हैं।') : w3('Only the two of you can read this conversation.', 'हे संभाषण फक्त तुम्ही दोघेच वाचू शकता.', 'यह बातचीत केवल आप दोनों पढ़ सकते हैं।'), style: TextStyle(fontSize: 12.5, color: sk.muted)))])));
    if (more) list.add(Center(child: TextButton(key: const Key('chat-older'), onPressed: older ? null : _older, child: m.Text(older ? w3('Loading…', 'उघडत आहे…', 'खुल रहा है…') : w3('Older messages', 'जुने messages', 'पुराने messages')))));
    final sub = _quick ? 'Quick chat' : online ? w3('Online', 'Online', 'Online') : seenAt.isNotEmpty ? '${w3('Last seen', 'शेवटचे दिसले', 'आख़िरी बार')} ${chatWhen(seenAt)}' : [_s(who['code']), _s(who['designation'])].where((x) => x.isNotEmpty).join(' · '), nokey = got && write && kid.isEmpty;
    final names = [for (final p in people) _s(p['name']).split(' ').first];
    if (topic?['closed'] is Map) list.insert(0, Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: DS.s3), child: rkTag(_closedLine(), _s(_m(topic?['closed'])['why']) == 'refused' ? 'r' : 'g', key: const Key('chat-closed')))));
    else if (mayClose && got && id > 0 && !_quick && _s(topic?['kind']) != 'task') {
      list.insert(0, Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: DS.s3), child: SizedBox(width: 230, child: rkButton(w3('Mark as completed', 'पूर्ण झाले', 'पूरा हुआ'), key: const Key('chat-close'), kind: RK.line, icon: Icons.check_circle_rounded, height: 44, size: 14, busy: closing, onTap: _close)))));
    }
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(
        title: _tm ? topicWhat(topic ?? const {}) : _s(who['name']),
        titleSize: _tm ? 17 : 18.5,
        sub: !_tm ? sub : people.isEmpty ? '' : _many ? '${names.take(3).join(', ')}${names.length > 3 ? ' +${names.length - 3}' : ''}' : online ? '${_s(who['name'])}, online' : _s(who['name']),
        lead: _tm ? null : rkFace(_s(who['name']), _s(who['photo']), size: 44),
        end: _tm ? Builder(builder: (_) => hrIconBox(Icons.more_vert_rounded, key: const Key('chat-menu'), size: 42, icon: 22, tooltip: w3('More', 'आणखी', 'और'), onTap: _menu)) : Builder(builder: (_) => hrIconBox(finding ? Icons.close_rounded : Icons.search_rounded, key: const Key('chat-find'), size: 42, icon: 20, tooltip: w3('Search', 'शोधा', 'खोजें'), onTap: () => setState(() {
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
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.lock_rounded, size: 18, color: sk.muted), const SizedBox(width: 6), Flexible(child: m.Text(topic?['closed'] is Map || _tm ? w3('This chat is completed', 'हा chat पूर्ण झाला', 'यह chat पूरा हुआ') : topic == null ? w3('An old chat without a subject', 'विषय नसलेला जुना chat', 'बिना विषय का पुराना chat') : w3('No message can be sent to this person any more', 'या व्यक्तीला आता message पाठवता येत नाही', 'इस व्यक्ति को अब message नहीं भेज सकते'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink)))]),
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

  Future<void> _attach() async {
    final h = await askAttachAny(context);
    if (h == null || !mounted) return;
    if (h == 'voice') return _mic();
    if (h != 'place') return hold!.pick(h);
    toast(context, w3('Finding your location…', 'तुमची जागा शोधत आहे…', 'आपकी जगह खोज रहा है…'));
    try {
      final at = await herePlace();
      if (mounted) await _send(null, at);
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  /// over a message: who wrote it (several people); an old one that was shared when the task was handed over
  String fromWords(Map x) {
    final fw = _m(x['fw']), d = _india(fw['at']);
    if (fw.isNotEmpty) return [_s(fw['by']), if (d != null) '${dayName(_ymd(d))} ${_clock(d)}'].where((v) => v.isNotEmpty).join(', ');
    return _many && x['mine'] != true ? _s(people.where((p) => p['id'] == x['by']).firstOrNull?['name']) : '';
  }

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
                  onPressed: _attach,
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
  const _Bubble({super.key, required this.mine, required this.text, required this.at, required this.files, this.seen = false, this.got = false, this.waiting = false, this.fault = '', this.held = 0, this.onAgain, this.shut = false, this.reply, this.react = const {}, this.onLong, this.onTap, this.left = '', this.from = '', this.loc});

  /// a task of several people: who wrote it
  final String from;
  final Map? loc;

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
            if (from.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 3), child: m.Text(from, key: const Key('msg-from'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.4, fontWeight: FontWeight.w600, color: mine ? const Color(0xFFF1D27A) : waitInk()))),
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
            if (loc != null) _PlaceTile(loc!, light: mine),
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
