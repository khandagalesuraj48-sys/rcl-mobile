/* MESSAGES (3.265.0, 28-12-2026 – his words: "my team madhe koni attendace he mrk kelet tith diste late aahe … tithun direct message pn deta yawa … pratek gosti sathi direct employe sobat connect krta yaw kuthun pn ani te mesages eka thikani
 * chat sarke store hotil … nuste chat nahi tr attchment pn add krta ywet … jithe jithe chatting hoil tithe"; his approved pictures). The server: rcl-hr lib/act_chat.js – who may write to whom, who reads what.
 *   MessagesScreen – one place: his conversations (the unread first in bold), and the questions / answers of his requests (leave, a day set right, a punch from outside) – one pressed opens the request itself
 *   ChatScreen     – one conversation: older messages on "Older messages", what a message is about ("IN 09:22 · 22 min late"), photos and PDFs opened inside the app; a message that did not go stays with "Send again" (the same number: never twice)
 *   openChat       – from My team: straight to that person
 *   FileHold, FilesRow, ChatFiles – attachments, the same in EVERY chat (also req_talk.dart: the question of "Send back" and its answer – [FileHold.lines] carries them in the text, lib/chatfile.js takes them off)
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
  FileHold(this.ask, this.put, {this.locked = false});

  /// a conversation: each file is sealed on this phone before it is sent
  final bool locked;
  final HrAsk ask;
  final Future<void> Function(String url, List<int> bytes, String type) put;
  static const max = 6;
  final List<HeldFile> files = [];
  String err = '';
  bool get busy => files.any((f) => f.path.isEmpty);
  String get lines => files.map((f) => '\n[[file:${f.path}|${f.name.replaceAll(RegExp(r'[\[\]|\r\n]'), ' ')}]]').join();
  List<Map> get body => [for (final f in files) {'path': f.path, 'name': f.name, 'size': f.bytes?.length ?? 0}];

  /// what stands of them INSIDE the sealed message, in the same order
  List<Map> get inner => [for (final f in files) {'k': f.key, 'n': f.name, 't': f.voice > 0 ? 'voice' : f.pdf ? 'pdf' : 'photo', if (f.voice > 0) 'd': f.voice}];

  Future<void> pick(String how) async {
    err = '';
    try {
      for (final x in await pickAttFiles(how, max - files.length)) {
        if (files.length >= max) break;
        final f = HeldFile(x.name.length > 100 ? x.name.substring(0, 100) : x.name, how == 'pdf' || x.name.toLowerCase().endsWith('.pdf'), x.bytes);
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
      final u = await ask({'action': 'chatFileUrl', 'kind': f.pdf ? 'pdf' : 'photo'});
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

/// Camera · Photos · PDF
Future<String?> askAttach(BuildContext context) => showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      showDragHandle: true,
      builder: (c) {
        Widget one(String k, IconData icon, String t) => Expanded(
              child: GestureDetector(
                key: Key('att-$k'),
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(c).pop(k),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 58, height: 58, alignment: Alignment.center, decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(20)), child: Icon(icon, size: 27, color: sk.ink)),
                  const SizedBox(height: DS.s2),
                  m.Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: sk.ink)),
                ]),
              ),
            );
        return Padding(
          padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s6),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Attach', mr: 'जोडा', style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: sk.ink)),
            const SizedBox(height: DS.s4),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              one('camera', Icons.photo_camera_rounded, w3('Camera', 'Camera', 'Camera')),
              one('gallery', Icons.photo_library_rounded, w3('Photos', 'Photos', 'Photos')),
              one('pdf', Icons.picture_as_pdf_rounded, w3('PDF file', 'PDF file', 'PDF file')),
            ]),
          ]),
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
          if (hold.files.isNotEmpty)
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
          if (button && hold.files.length < FileHold.max)
            TextButton.icon(
              key: const Key('att-add'),
              style: TextButton.styleFrom(minimumSize: Size(0, DS.ctl()), padding: const EdgeInsets.symmetric(horizontal: DS.s2), foregroundColor: sk.link),
              onPressed: () async {
                final h = await askAttach(context);
                if (h != null) await hold.pick(h);
              },
              icon: const Icon(Icons.attach_file_rounded, size: 19),
              label: m.Text(w3('Attach a photo or PDF', 'Photo किंवा PDF जोडा', 'Photo या PDF जोड़ें'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
        ]),
      );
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

String _kindWord(String k) => switch (k) { 'photo' => 'Photo', 'pdf' => 'PDF', 'voice' => w3('Voice message', 'आवाजाचा message', 'आवाज़ का message'), _ => '' };
String lockedWords() => w3('Locked – it was sent to your other phone', 'Lock आहे – तुमच्या दुसऱ्या फोनवर आला होता', 'Lock है – आपके दूसरे फ़ोन पर आया था');

/* ───────── the one place ───────── */
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  Map? j;
  String err = '', q = '';
  String _known = '-';
  int part = 0; // 0 all · 1 unread · 2 requests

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
      final r = await widget.ask({'action': 'chatList'});
      ChatSeal.i.learn(r['keys']);
      if (mounted) await _keysReady(SessionScope.read(context), widget.ask, _known);
      _known = ChatSeal.i.kid;
      for (final x in _l(r['rows'])) {
        if (x['enc'] is! Map) continue;
        final o = await ChatSeal.i.read(x['enc']), t = _s(o?['t']);
        x['last'] = o == null ? lockedWords() : t.isNotEmpty ? t : _kindWord(_s(x['kind']));
      }
      if (mounted) setState(() {
          j = r;
          err = '';
        });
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

  Future<void> _new() async {
    final p = await Navigator.of(context).push(hrRoute<Map>(_PeopleScreen(ask: widget.ask)));
    if (p != null && mounted) await _open(ChatScreen(ask: widget.ask, withId: _s(p['id']), who: p));
  }

  static String kind(String k) => switch (k) { 'leave' => w3('Leave', 'रजा', 'छुट्टी'), 'regularize' => 'Regularize', _ => w3('Outside punch', 'बाहेरून punch', 'बाहर से punch') };

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final rows = _l(j?['rows']), reqs = _l(j?['reqs']), un = _i(j?['unread']);
    bool hit(Map x) => q.isEmpty || '${_s(_m(x['who'])['name'])} ${_s(_m(x['who'])['code'])} ${_s(x['last'])}'.toLowerCase().contains(q.toLowerCase());
    final all = <(String, Widget)>[
      if (part != 2)
        for (final r in rows)
          if (hit(r) && (part == 0 || _i(r['n']) > 0))
            (
              _s(r['at']),
              _row('msg-${r['id']}', _m(r['who']), '${r['mine'] == true ? '${w3('You', 'तुम्ही', 'आप')}: ' : ''}${_s(r['last'])}', _s(r['at']), _i(r['n']), '', () => _open(ChatScreen(ask: widget.ask, id: _i(r['id']), who: _m(r['who']))), online: r['online'] == true)
            ),
      if (part != 1)
        for (final r in reqs)
          if (hit(r))
            (
              _s(r['at']),
              _row('msg-req-${r['kind']}-${r['id']}', _m(r['who']), _s(r['last']), _s(r['at']), r['waits'] == true ? 1 : 0, kind(_s(r['kind'])),
                  () => _open(r['own'] == true ? MyRequestsScreen(ask: widget.ask, type: const {'leave': 'leave', 'regularize': 'reg', 'outside_punch': 'outside'}[_s(r['kind'])] ?? '', openId: _s(r['id'])) : _ReqTalk(r)))
            ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    Widget tab(int i, String t) => Padding(
          padding: const EdgeInsets.only(right: DS.s2),
          child: ChoiceChip(
            key: Key('msg-part-$i'),
            label: m.Text(t, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: part == i ? sk.onAccent : sk.muted)),
            selected: part == i,
            showCheckmark: false,
            selectedColor: sk.accent,
            backgroundColor: sk.card,
            side: BorderSide(color: part == i ? sk.accent : sk.line),
            shape: const StadiumBorder(),
            onSelected: (_) => setState(() => part = i),
          ),
        );
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: Sk.goldFill, title: 'Messages', mr: 'Messages', height: 64, pill: IconButton(key: const Key('msg-lock'), tooltip: w3('Messages lock', 'Messages चा lock', 'Messages का lock'), onPressed: () => _open(PinScreen(ask: widget.ask)), icon: const Icon(Icons.lock_outline_rounded, color: Color(0xFFF1D27A)))),
      floatingActionButton: FloatingActionButton(key: const Key('msg-new'), tooltip: w3('New message', 'नवीन message', 'नया message'), backgroundColor: const Color(0xFFDDAD40), foregroundColor: Sk.goldInk, onPressed: _new, child: const Icon(Icons.add_comment_rounded)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(key: const Key('msg-page'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, 96), children: [
          TextField(
            key: const Key('msg-q'),
            onChanged: (v) => setState(() => q = v.trim()),
            decoration: InputDecoration(hintText: w3('Search a person', 'नाव शोधा', 'नाम खोजें'), prefixIcon: const Icon(Icons.search_rounded), filled: true, fillColor: sk.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: sk.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: sk.line))),
          ),
          const SizedBox(height: DS.s2),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [tab(0, w3('All', 'सगळे', 'सभी')), tab(1, '${w3('Unread', 'न वाचलेले', 'नहीं पढ़े')}${un > 0 ? ' $un' : ''}'), tab(2, w3('Requests', 'विनंत्या', 'अनुरोध'))])),
          const SizedBox(height: DS.s2),
          if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('msg-err')),
          if (j == null && err.isEmpty) const SkeletonList(tiles: 0, rows: 5),
          if (j != null && all.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DS.s8),
              child: Column(children: [
                Icon(Icons.forum_outlined, size: 44, color: sk.faint),
                const SizedBox(height: DS.s2),
                m.Text(part == 1 ? w3('Everything is read.', 'सगळे वाचले आहे.', 'सब पढ़ लिया है।') : w3('No messages yet. Press + to write.', 'अजून message नाही. लिहायला + दाबा.', 'अभी कोई message नहीं। लिखने के लिए + दबाएँ।'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: sk.muted)),
              ]),
            ),
          if (all.isNotEmpty)
            Container(
              decoration: sk.box(radius: 20),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [for (final (i, x) in all.indexed) ...[if (i > 0) Divider(height: 1, indent: 76, color: sk.hair), x.$2]]),
            ),
        ]),
      ),
    );
  }

  Widget _row(String key, Map who, String last, String at, int n, String tag, VoidCallback go, {bool online = false}) => Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key(key),
          onTap: go,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s3),
            child: Row(children: [
              Stack(children: [hrFace(_s(who['name']), _s(who['photo']), size: 50, radius: 25, letters: 16), if (online) Positioned(right: 1, bottom: 1, child: Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFFDDAD40), shape: BoxShape.circle, border: Border.all(color: sk.card, width: 2.5))))]),
              const SizedBox(width: DS.s3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Expanded(child: m.Text(_s(who['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: sk.ink))),
                    const SizedBox(width: DS.s2),
                    m.Text(chatWhen(at), style: TextStyle(fontSize: 12, color: n > 0 ? sk.link : sk.muted)),
                  ]),
                  const SizedBox(height: 4),
                  Row(children: [
                    if (tag.isNotEmpty) ...[
                      Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: sk.dark ? const Color(0x33C8A664) : const Color(0xFFFFF1CF), borderRadius: BorderRadius.circular(9)), child: m.Text(tag, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: sk.dark ? const Color(0xFFE6CF9A) : const Color(0xFF7A5205)))),
                      const SizedBox(width: 6),
                    ],
                    Expanded(child: m.Text(last.replaceAll('\n', ' '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: n > 0 ? FontWeight.w600 : FontWeight.w400, color: n > 0 ? sk.ink : sk.muted))),
                    if (n > 0) ...[const SizedBox(width: DS.s2), countBadge(n, key: Key('$key-n'))],
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// A question he asked about somebody's request: what was said; he decides it where it stands (Regularization › To approve, Approvals).
class _ReqTalk extends StatelessWidget {
  const _ReqTalk(this.r);
  final Map r;
  @override
  Widget build(BuildContext context) {
    final talk = _l(r['talk']);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: Sk.goldFill, title: _s(_m(r['who'])['name']), height: 64),
      body: ListView(key: const Key('msg-talk'), padding: const EdgeInsets.all(DS.s4), children: [
        m.Text('${_MessagesScreenState.kind(_s(r['kind']))} · ${dayName(_s(r['day']))}${_s(r['to']).isNotEmpty && _s(r['to']) != _s(r['day']) ? ' – ${dayName(_s(r['to']))}' : ''}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.muted)),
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
        appBar: hrHead(context, sky: Sk.goldFill, title: 'New message', mr: 'नवीन message', height: 64),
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
                    if (people != null && people!.isEmpty) InfoLine(w3('Nobody found. You write to your team, your reporting manager and the HR office.', 'कोणी सापडले नाही. तुम्ही तुमची टीम, reporting manager आणि HR office यांना लिहू शकता.', 'कोई नहीं मिला। आप अपनी टीम, reporting manager और HR office को लिख सकते हैं।'), help: false),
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

/// From My team: straight to him; [about] { day, in, late } – what it is about (the server keeps it only from who stands above him).
Future<void> openChat(BuildContext context, HrAsk ask, Map who, {Map? about}) => Navigator.of(context).push(hrRoute<void>(ChatScreen(ask: ask, withId: _s(who['id']), who: who, about: about)));

/* ───────── one conversation ───────── */
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.ask, this.id = 0, this.withId = '', this.who = const {}, this.about});
  final HrAsk ask;
  final int id;
  final String withId;
  final Map who;
  final Map? about;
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
  int seen = 0;
  String kid = '', myKid = '-', seenAt = '', find = '';
  bool safe = true, online = false, finding = false;
  Map? reply;
  final voice = ChatVoice();
  int rec = -1; // seconds of a recording that runs
  Timer? _recT;
  String err = '';
  Timer? _tick;

  Map<String, dynamic> get _to => id > 0 ? {'id': id} : {'with': widget.withId};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Notes.i.changed.addListener(_load);
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && _front && ModalRoute.of(context)?.isCurrent != false) _load();
    });
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    hold ??= FileHold(widget.ask, SessionScope.read(context).api.hrFile, locked: true);
  }

  bool _front = true;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _front = state == AppLifecycleState.resumed;
    if (_front) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Notes.i.changed.removeListener(_load);
    _tick?.cancel();
    _recT?.cancel();
    unawaited(voice.dispose());
    c.dispose();
    _sc.dispose();
    hold?.dispose();
    super.dispose();
  }

  /// what is sealed is opened here, before it is drawn
  Future<List<Map>> _read(Object? l) async {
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
      final ok = await _keysReady(SessionScope.read(context), widget.ask, _s(r['my_kid'])), l = await _read(r['msgs']);
      if (mounted) {
        setState(() {
          final first = !got;
          got = true;
          err = '';
          id = _i(r['id']) > 0 ? _i(r['id']) : id;
          who = _m(r['who']);
          write = r['write'] != false;
          seen = _i(r['seen']);
          if (first) more = r['more'] == true;
          _put(l);
          safe = ok;
          kid = _s(r['kid']);
          online = r['online'] == true;
          seenAt = _s(r['seen_at']);
        });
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
      final l = await _read(r['msgs']);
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
      final l = await _read([r['msg']]);
      if (!mounted) return;
      setState(() {
        out.remove(now);
        id = _i(r['id']) > 0 ? _i(r['id']) : id;
        about = null;
        _put(l);
      });
    } catch (e) {
      if (mounted) setState(() => now.err = errText(e));
    }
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
      final x = msgs[i], shut = x['shut'] == true, day = _india(x['at']), before = i > 0 ? _india(msgs[i - 1]['at']) : null, a = x['about'];
      list.add(_Bubble(key: Key('chat-${x['id']}'), mine: x['mine'] == true, text: shut ? lockedWords() : _s(x['text']), shut: shut, reply: x['reply'] is Map ? x['reply'] as Map : null, react: _m(x['react']), onLong: shut ? null : () => _press(x), onTap: shut ? () => Navigator.of(context).push(hrRoute<void>(PinScreen(ask: widget.ask))).then((_) => _load()) : null, at: _s(x['at']), files: _l(x['files']), seen: x['mine'] == true && _i(x['id']) <= seen));
      if (a is Map) list.add(_tag(aboutWords(a), gold: true));
      if (day != null && (before == null || _ymd(before) != _ymd(day))) list.add(_tag(chatWhen(x['at'], day: true)));
    }
    if (got && safe && msgs.isEmpty) list.add(Padding(padding: const EdgeInsets.only(top: DS.s4), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.lock_rounded, size: 15, color: sk.muted), const SizedBox(width: 6), Flexible(child: m.Text(w3('Only the two of you can read this conversation.', 'हे संभाषण फक्त तुम्ही दोघेच वाचू शकता.', 'यह बातचीत केवल आप दोनों पढ़ सकते हैं।'), style: TextStyle(fontSize: 12.5, color: sk.muted)))])));
    if (more) list.add(Center(child: TextButton(key: const Key('chat-older'), onPressed: older ? null : _older, child: m.Text(older ? w3('Loading…', 'उघडत आहे…', 'खुल रहा है…') : w3('Older messages', 'जुने messages', 'पुराने messages')))));
    final sub = online ? w3('Online', 'Online', 'Online') : seenAt.isNotEmpty ? '${w3('Last seen', 'शेवटचे दिसले', 'आख़िरी बार')} ${chatWhen(seenAt)}' : [_s(who['code']), _s(who['designation'])].where((x) => x.isNotEmpty).join(' · '), nokey = got && write && kid.isEmpty;
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(66),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s2),
            child: Row(children: [
              hrIconBox(Icons.arrow_back_ios_new_rounded, key: const Key('hr-back'), size: 44, icon: 17, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: () => Navigator.of(context).maybePop()),
              const SizedBox(width: DS.s3),
              hrFace(_s(who['name']), _s(who['photo']), size: 42, radius: 21),
              const SizedBox(width: DS.s2 + 2),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  m.Text(_s(who['name']), key: const Key('chat-name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: sk.ink)),
                  if (sub.isNotEmpty) m.Text(sub, key: const Key('chat-sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: online ? FontWeight.w600 : FontWeight.w400, color: online ? const Color(0xFFB98A20) : sk.muted)),
                ]),
              ),
              IconButton(key: const Key('chat-find'), tooltip: w3('Search', 'शोधा', 'खोजें'), onPressed: () => setState(() {
                    finding = !finding;
                    find = '';
                  }), icon: Icon(finding ? Icons.close_rounded : Icons.search_rounded, color: sk.ink)),
            ]),
          ),
        ),
      ),
      body: Column(children: [
        if (finding) Padding(padding: const EdgeInsets.fromLTRB(DS.s4, DS.s1, DS.s4, DS.s1), child: TextField(key: const Key('chat-find-box'), autofocus: true, onChanged: (v) => setState(() => find = v.trim()), decoration: InputDecoration(hintText: w3('Search in this conversation', 'या संभाषणात शोधा', 'इस बातचीत में खोजें'), isDense: true, prefixIcon: const Icon(Icons.search_rounded), filled: true, fillColor: sk.card))),
        Expanded(
          child: err.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(DS.s4), child: InfoLine(err, bad: true, help: false, key: const Key('chat-err')))
              : !got
                  ? const SkeletonList(tiles: 0, rows: 4)
                  : ListView(key: const Key('chat-page'), controller: _sc, reverse: true, padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s3), children: list),
        ),
        if (got && !write) Padding(padding: const EdgeInsets.all(DS.s3), child: InfoLine(w3('No message can be sent to this person any more.', 'या व्यक्तीला आता message पाठवता येत नाही.', 'इस व्यक्ति को अब message नहीं भेजा जा सकता।'), help: false)),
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
                    minLines: 1,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(hintText: w3('Write a message', 'Message लिहा', 'Message लिखें'), isDense: true, filled: true, fillColor: sk.blank, contentPadding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: 13), border: OutlineInputBorder(borderRadius: BorderRadius.circular(23), borderSide: BorderSide.none), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(23), borderSide: BorderSide.none)),
                  ),
                ),
                const SizedBox(width: DS.s2),
                ListenableBuilder(
                  listenable: Listenable.merge([c, hold!]),
                  builder: (_, __) {
                    final ok = !hold!.busy && (c.text.trim().isNotEmpty || hold!.files.isNotEmpty);
                    if (c.text.trim().isEmpty && hold!.files.isEmpty) return IconButton(key: const Key('chat-mic'), tooltip: w3('Voice message', 'आवाजाचा message', 'आवाज़ का message'), style: IconButton.styleFrom(backgroundColor: const Color(0xFFDDAD40), foregroundColor: Sk.goldInk, fixedSize: const Size(46, 46)), onPressed: _mic, icon: const Icon(Icons.mic_rounded, size: 22));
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
  const _Bubble({super.key, required this.mine, required this.text, required this.at, required this.files, this.seen = false, this.waiting = false, this.fault = '', this.held = 0, this.onAgain, this.shut = false, this.reply, this.react = const {}, this.onLong, this.onTap});
  final bool mine, seen, waiting, shut;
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
              if (waiting) m.Text(w3('Sending…', 'पाठवत आहे…', 'भेज रहा है…'), style: TextStyle(fontSize: 11, color: soft)),
              if (mine && d != null) ...[const SizedBox(width: 4), Icon(seen ? Icons.done_all_rounded : Icons.done_rounded, size: 14, color: seen ? const Color(0xFFF1D27A) : soft, semanticLabel: seen ? w3('Read', 'वाचले', 'पढ़ लिया') : w3('Sent', 'पाठवले', 'भेजा'))],
            ]),
          ]),
        )),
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
      appBar: hrHead(context, sky: Sk.goldFill, title: w3('Messages lock', 'Messages चा lock', 'Messages का lock'), height: 64),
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
