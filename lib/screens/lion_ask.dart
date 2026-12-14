/* (3.215.0, 14-12-2026) LION ASK IN HR – "My HR" and the HR office ask Lion too (the audit of 14-12-2026: a person who has only "My HR"
 * had no Ask in the app). His briefs "MASTER PROMPT – COMPLETE ERP INTELLIGENT ASK ASSISTANT" and "PERMANENT AUTOMATIC ERP KNOWLEDGE
 * SYNCHRONIZATION"; his answers: one brain in the Portal, his own payslip and its working (never on WhatsApp), no ready-question cards.
 * Only the Portal's one door (Api.askStream – rcl-portal api/ask.js): HR's guide, messages and look-ups (his month, leave, requests,
 * papers, payslips, policies, places, team; the office's lists by his own access) are known there and every look-up runs AS HIM through
 * HR's own door. Nothing runs on the phone and Ask saves nothing. Shown only when the Portal says Lion Ask is on for him (Portal console
 * → Notifications → Lion Ask: Nobody by default) – the HR menu's row "Ask Lion" ([LionAskRow]).
 * The conversation is kept while the app runs (this person, this site); New chat starts again. A page named in an answer
 * ([[open:<module>:<page>|Label]]) is shown by its name. What is on his screen goes with the question: the app, its version, HR / My HR,
 * the page he came from, the site. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/api.dart' show ApiError, apiAppTag;
import '../core/ds.dart';
import '../core/session.dart';
import '../ui/help.dart' show helpLangOf;
import '../ui/hr_skin.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import 'attendance.dart' show hrModule, hrSite;
import 'consent_gate.dart' show aiConsent;

/// Is Lion Ask's one door on for him (the Portal asked at most once in 2 minutes, for this person and site).
class LionDoor {
  static bool? _on;
  static DateTime? _at;
  static String _who = '';

  static Future<bool> on(Session s) async {
    final who = '${s.email}|${s.site?.code ?? ''}', at = _at;
    if (_on != null && at != null && who == _who && DateTime.now().difference(at).inSeconds < 120) return _on!;
    _who = who;
    _on = await s.api.askOn();
    _at = DateTime.now();
    return _on!;
  }

  /// (tests, a new sign-in) asked again next time
  static void forget() {
    _on = null;
    _at = null;
    _who = '';
  }
}

class _Msg {
  _Msg(this.me, this.text, {this.err = false, this.wait = false});
  final bool me, err;
  bool wait;
  String text;
}

/// The conversation of this person at this site – kept while the app runs.
class _Chat {
  _Chat(this.key);
  final String key;
  final msgs = <_Msg>[];
  final turns = <Map<String, Object?>>[];
}

_Chat? _chat;

/// (tests) a new conversation next time.
void forgetLionChat() => _chat = null;

/// What the screen asks with – made from his session ([LionAskWay.of]); a test gives its own.
class LionAskWay {
  const LionAskWay({required this.key, required this.ask, required this.consent, required this.lang, required this.context});

  /// whose conversation (this person, this site)
  final String key;

  /// Api.askStream
  final Future<Map<String, dynamic>?> Function(Map<String, dynamic> body, void Function(Map<String, dynamic> line) onLine) ask;

  /// his "Allow" before the first question goes to the Lion service (kept on the phone)
  final Future<bool> Function(BuildContext context) consent;

  /// 'en' · 'mr' · 'hi'
  final String Function() lang;

  /// what is on his screen (the app, its version, HR / My HR, the site)
  final Map<String, Object?> Function() context;

  static LionAskWay of(Session s) => LionAskWay(
        key: '${identityHashCode(s)}|${s.email}|${s.site?.code ?? ''}',
        ask: s.api.askStream,
        consent: (c) => aiConsent(c, s),
        lang: () => helpLangOf(s),
        context: () {
          final mod = hrModule(s), h = hrSite(s) ?? s.site;
          return {'platform': 'app', if (apiAppTag.isNotEmpty) 'app_version': apiAppTag, 'module': mod?.key ?? 'hr', 'site': h?.code ?? ''};
        },
      );
}

/// Opens Ask Lion; [page] / [title]: the HR page he came from (it goes with his question).
Future<void> openLionAsk(BuildContext context, {String page = '', String title = ''}) {
  final way = LionAskWay.of(SessionScope.read(context));
  return Navigator.of(context).push(hrRoute<void>(LionAskScreen(way: way, page: page, title: title)));
}

class LionAskScreen extends StatefulWidget {
  const LionAskScreen({super.key, required this.way, this.page = '', this.title = ''});
  final LionAskWay way;
  final String page, title;
  @override
  State<LionAskScreen> createState() => _LionAskScreenState();
}

class _LionAskScreenState extends State<LionAskScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  late _Chat c;
  bool busy = false;

  String _l(String en, String mr, String hi) {
    final l = widget.way.lang();
    return l == 'en' ? en : l == 'hi' ? hi : mr;
  }

  @override
  void initState() {
    super.initState();
    final had = _chat, key = widget.way.key;
    c = had != null && had.key == key ? had : (_chat = _Chat(key));
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      });

  Map<String, Object?> _ctx() => {
        ...widget.way.context(),
        if (widget.page.isNotEmpty) 'page': widget.page,
        if (widget.title.isNotEmpty) 'page_title': widget.title,
      };

  void _newChat() {
    if (busy) return;
    setState(() {
      c.msgs.clear();
      c.turns.clear();
    });
  }

  Future<void> _send() async {
    final q = input.text.trim();
    if (q.isEmpty || busy) return;
    // (20-11-2026) once, before the first question goes to the Lion service: his "Allow" (kept on this phone)
    if (!await widget.way.consent(context) || !mounted) return;
    input.clear();
    final wait = _Msg(false, '…', wait: true);
    setState(() {
      busy = true;
      c.msgs
        ..add(_Msg(true, q))
        ..add(wait);
    });
    _bottom();
    final keep = c.turns.length;
    c.turns.add({'role': 'user', 'parts': [{'text': q}]});
    var text = '';
    try {
      final end = await widget.way.ask({'contents': List.of(c.turns), 'context': _ctx(), 'client': const <String>[]}, (j) {
        if (!mounted) return;
        final t = j['t'];
        if (t == 'd' && '${j['x'] ?? ''}'.isNotEmpty) {
          text += '${j['x']}';
          setState(() => wait.text = text);
          _bottom();
        } else if (t == 'clear') {
          text = '';
          setState(() => wait.text = '…');
        } else if (t == 'look') {
          setState(() => wait.text = _l('Looking up…', 'पाहत आहे…', 'देख रहा है…'));
        }
      });
      if (end == null) throw ApiError(_l('The answer stopped half-way – please ask again.', 'उत्तर मध्येच थांबले – कृपया पुन्हा विचारा.', 'जवाब बीच में रुक गया – कृपया फिर से पूछें।'));
      if (end['t'] == 'err') throw ApiError('${end['e'] ?? ''}');
      final parts = end['parts'] is List ? end['parts'] as List : const [];
      final ans = parts.map((p) => p is Map && p['text'] != null ? '${p['text']}' : '').join().trim();
      c.turns.add({'role': 'model', 'parts': [{'text': ans}]});
      if (mounted) {
        setState(() {
          wait
            ..wait = false
            ..text = ans.isEmpty ? '–' : ans;
        });
      }
    } catch (e) {
      c.turns.removeRange(keep, c.turns.length);
      final off = e is ApiError && e.code == 'askoff';
      if (off) LionDoor.forget();
      final why = e is ApiError
          ? (e.sessionEnded ? _l('The sign-in ended – sign in again.', 'Sign-in संपले – पुन्हा sign in करा.', 'Sign-in खत्म हो गया – फिर से sign in करें।') : e.message)
          : '$e';
      if (mounted) {
        setState(() {
          c.msgs
            ..remove(wait)
            ..add(_Msg(false, why.isEmpty ? _l('Lion could not answer now.', 'Lion आत्ता उत्तर देऊ शकला नाही.', 'Lion अभी जवाब नहीं दे सका।') : why, err: true));
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
      _bottom();
    }
  }

  /// an answer's words: **bold**, a page link as its name in bold
  List<InlineSpan> _spans(String t, TextStyle base) {
    final s = t.replaceAllMapped(RegExp(r'\[\[open:[^|\]\n]*\|([^\]\n]{1,60})\]\]'), (x) => '**${x[1]}**');
    final out = <InlineSpan>[];
    final parts = s.split('**');
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      out.add(TextSpan(text: parts[i], style: i.isOdd ? base.copyWith(fontWeight: FontWeight.w700) : base));
    }
    return out;
  }

  Widget _bubble(_Msg x, double w) {
    final dark = sk.dark;
    final bg = x.me ? sk.accent : x.err ? (dark ? const Color(0xFF3A1F1D) : const Color(0xFFFDE8E6)) : sk.card;
    final ink = x.me ? sk.onAccent : x.err ? (dark ? const Color(0xFFFF9A90) : const Color(0xFFB3261E)) : sk.ink;
    final base = TextStyle(fontSize: DS.fs, height: 1.4, color: x.wait && x.text.length < 20 ? sk.faint : ink);
    return Align(
      alignment: x.me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: w * (x.me ? .82 : .92)),
        margin: const EdgeInsets.only(bottom: DS.s2),
        padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(DS.rCard), border: x.me ? null : Border.all(color: sk.line)),
        child: m.Text.rich(TextSpan(children: _spans(x.text, base))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width, pad = DS.page(w);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: AppBar(
        backgroundColor: sk.bg,
        foregroundColor: sk.ink,
        elevation: 0,
        title: const Text('Ask Lion', mr: 'Lion ला विचारा'),
        actions: [
          IconButton(key: const Key('la-new'), tooltip: 'New chat', onPressed: busy ? null : _newChat, icon: const Icon(Icons.add_comment_outlined)),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: c.msgs.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(pad),
                      child: m.Text(
                        _l('Ask anything about HR – your attendance, leave, requests, papers, payslips, policies, or how to do something.',
                            'HR बद्दल काहीही विचारा – तुमची हजेरी, रजा, requests, कागदपत्रे, payslips, policies, किंवा एखादे काम कसे करायचे.',
                            'HR के बारे में कुछ भी पूछें – आपकी हाज़िरी, छुट्टी, requests, कागज़ात, payslips, policies, या कोई काम कैसे करें।'),
                        key: const Key('la-hello'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: DS.fs, height: 1.45, color: sk.muted),
                      ),
                    ),
                  )
                : ListView(
                    key: const Key('la-list'),
                    controller: scroll,
                    padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s3),
                    children: [for (final x in c.msgs) _bubble(x, w - 2 * pad)],
                  ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(pad, DS.s2, pad, DS.s2),
            decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.line))),
            child: Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('la-in'),
                  controller: input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: TextStyle(fontSize: DS.fs, color: sk.ink),
                  decoration: InputDecoration(
                    hintText: _l('Type your question', 'तुमचा प्रश्न लिहा', 'अपना सवाल लिखें'),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(DS.rCtl)),
                  ),
                ),
              ),
              const SizedBox(width: DS.s2),
              SizedBox(
                width: DS.ctlTouch,
                height: DS.ctlTouch,
                child: IconButton.filled(key: const Key('la-send'), tooltip: 'Send', onPressed: busy ? null : _send, icon: const Icon(Icons.send_rounded, size: 20)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The HR menu's row "Ask Lion" – only when the Portal says Lion Ask is on for him (nothing shown while it asks or when it is off).
class LionAskRow extends StatefulWidget {
  const LionAskRow({super.key, required this.row});

  /// the menu's own row ([onTap] opens Ask Lion)
  final Widget Function(VoidCallback onTap) row;
  @override
  State<LionAskRow> createState() => _LionAskRowState();
}

class _LionAskRowState extends State<LionAskRow> {
  bool on = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final s = SessionScope.read(context);
      bool v;
      try {
        v = await LionDoor.on(s);
      } catch (_) {
        v = false;
      }
      if (mounted && v != on) setState(() => on = v);
    });
  }

  @override
  Widget build(BuildContext context) => on ? widget.row(() => openLionAsk(context, page: 'menu', title: 'HR menu')) : const SizedBox.shrink();
}
