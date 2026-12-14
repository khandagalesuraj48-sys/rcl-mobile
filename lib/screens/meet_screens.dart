/* LION MEET – THE APP'S SCREENS (3.216.0, 15-12-2026): the app's own (never the web's): Lion Meet (people of his company – search, voice,
 * video; missed calls), a call coming in (whole screen – Accept / Decline), the call (his name, the time, the picture, the controls).
 * [MeetLayer] over every screen opens them when the engine (core/meet.dart) rings or a call starts – the call goes on while he moves
 * between screens; "back" from the call keeps it on (the notification "Call is on" brings him back). Off for him: nothing of it is shown. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../core/meet.dart';
import '../ui/scope.dart';
import '../ui/t.dart';

const _navy = Color(0xFF0F1F3D), _graphite = Color(0xFF0E0E10), _card = Color(0xFF1F1F23), _gold = Color(0xFFC9A25C), _red = Color(0xFFDC2626), _green = Color(0xFF16A34A);

String _initials(String n) {
  final p = n.trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
}

Widget _avatar(String name, double size) => Container(
      key: const Key('meet-avatar'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFF2B3A5C + (name.hashCode.abs() % 6) * 0x0A0A00)),
      child: Text(_initials(name), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .36)),
    );

const _states = {
  'calling': 'Calling…', 'ringing': 'Ringing…', 'connecting': 'Connecting…', 'reconnecting': 'Reconnecting…', 'ended': 'Call ended',
  'cancelled': 'Cancelled', 'declined': 'Declined', 'busy': 'Busy on another call', 'missed': 'Missed', 'failed': 'Could not connect', 'unanswered': 'No answer',
};

/// Over every screen: a call that rings → [MeetIncomingScreen]; a call that starts → [MeetCallScreen].
class MeetLayer extends StatefulWidget {
  const MeetLayer({super.key, required this.nav, required this.child});
  final GlobalKey<NavigatorState> nav;
  final Widget child;
  @override
  State<MeetLayer> createState() => _MeetLayerState();
}

class _MeetLayerState extends State<MeetLayer> {
  LionMeet? _m;
  String _ringShown = '', _callShown = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = SessionScope.of(context).meet;
    if (m != _m) {
      _m?.removeListener(_on);
      _m = m;
      m?.addListener(_on);
    }
  }

  @override
  void dispose() {
    _m?.removeListener(_on);
    super.dispose();
  }

  void _on() {
    final m = _m, nav = widget.nav.currentState;
    if (m == null || nav == null || !mounted) return;
    final r = m.rings.values.where((x) => !x.ended).toList();
    if (r.isNotEmpty && _ringShown != r.first.id && (m.call == null || m.call!.ended)) {
      _ringShown = r.first.id;
      nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => MeetIncomingScreen(meet: m, ring: r.first)));
    }
    final c = m.call;
    if (c != null && !c.ended && _callShown != c.id) {
      _callShown = c.id;
      nav.push(MaterialPageRoute<void>(builder: (_) => MeetCallScreen(meet: m, call: c)));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Lion Meet – the people of his company: voice or video.
class MeetHomeScreen extends StatefulWidget {
  const MeetHomeScreen({super.key, required this.meet});
  final LionMeet meet;
  @override
  State<MeetHomeScreen> createState() => _MeetHomeScreenState();
}

class _MeetHomeScreenState extends State<MeetHomeScreen> {
  String _q = '', _err = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.meet.addListener(_redraw);
    widget.meet.loadPeople().then((_) => _done(''), onError: (Object e) => _done('$e'));
  }

  void _done(String e) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _err = e;
    });
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.meet.removeListener(_redraw);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = widget.meet.people.where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.sites.any((s) => s.toLowerCase().contains(q))).toList();
    final missed = widget.meet.missed.take(5).toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(backgroundColor: _navy, foregroundColor: Colors.white, title: const Text('Lion Meet')),
      body: SafeArea(
        child: ListView(key: const Key('meet-home'), padding: const EdgeInsets.all(16), children: [
          TextField(
            key: const Key('meet-search'),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search a name or a site', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _q = v),
          ),
          if (missed.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Missed calls', style: TextStyle(fontWeight: FontWeight.w700, color: _red)),
            for (final c in missed) _row(c.peer, missed: true),
          ],
          const SizedBox(height: 16),
          Text('People · ${list.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
          if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          if (_err.isNotEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(_err, style: const TextStyle(color: _red))),
          if (!_loading && list.isEmpty && _err.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nobody of your company has Lion Meet yet.')),
          for (final p in list) _row(p),
        ]),
      ),
    );
  }

  Widget _row(MeetPerson p, {bool missed = false}) => Card(
        key: Key('meet-p-${p.uid}'),
        margin: const EdgeInsets.only(top: 8),
        child: ListTile(
          leading: _avatar(p.name, 40),
          title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(missed ? 'Missed call' : p.sites.take(2).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(key: Key('meet-audio-${p.uid}'), tooltip: 'Voice call', icon: const Icon(Icons.call, color: _green), onPressed: () => widget.meet.dial(p, 'audio')),
            IconButton(key: Key('meet-video-${p.uid}'), tooltip: 'Video call', icon: const Icon(Icons.videocam, color: _navy), onPressed: () => widget.meet.dial(p, 'video')),
          ]),
        ),
      );
}

/// A call coming in: the whole screen.
class MeetIncomingScreen extends StatefulWidget {
  const MeetIncomingScreen({super.key, required this.meet, required this.ring});
  final LionMeet meet;
  final MeetCall ring;
  @override
  State<MeetIncomingScreen> createState() => _MeetIncomingScreenState();
}

class _MeetIncomingScreenState extends State<MeetIncomingScreen> {
  @override
  void initState() {
    super.initState();
    widget.meet.addListener(_on);
  }

  void _on() {
    if (!mounted) return;
    if (widget.ring.ended || widget.ring.accepted) {
      Navigator.of(context).maybePop();
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.meet.removeListener(_on);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.ring;
    return Scaffold(
      key: const Key('meet-incoming'),
      backgroundColor: _navy,
      body: SafeArea(
        child: Column(children: [
          const Spacer(),
          _avatar(r.peer.name, 112),
          const SizedBox(height: 18),
          Text(r.peer.name, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          if (r.peer.sites.isNotEmpty) Text(r.peer.sites.first, style: const TextStyle(color: Color(0xFFB8C4DA))),
          const SizedBox(height: 6),
          Text(r.kind == 'video' ? 'Video call · Lion Meet' : 'Voice call · Lion Meet', style: const TextStyle(color: _gold)),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _round(const Key('meet-decline'), Icons.call_end, _red, 'Decline', () => widget.meet.decline(r)),
              _round(const Key('meet-accept'), r.kind == 'video' ? Icons.videocam : Icons.call, _green, 'Accept', () => widget.meet.accept(r)),
            ]),
          ),
        ]),
      ),
    );
  }
}

Widget _round(Key k, IconData i, Color c, String label, VoidCallback f) => Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 72,
        height: 72,
        child: Material(color: c, shape: const CircleBorder(), child: InkWell(key: k, customBorder: const CircleBorder(), onTap: f, child: Icon(i, color: Colors.white, size: 32))),
      ),
      const SizedBox(height: 8),
      Text(label, style: const TextStyle(color: Colors.white)),
    ]);

/// The call.
class MeetCallScreen extends StatefulWidget {
  const MeetCallScreen({super.key, required this.meet, required this.call});
  final LionMeet meet;
  final MeetCall call;
  @override
  State<MeetCallScreen> createState() => _MeetCallScreenState();
}

class _MeetCallScreenState extends State<MeetCallScreen> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    widget.meet.addListener(_on);
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _on());
  }

  void _on() {
    if (!mounted) return;
    setState(() {});
    if (widget.call.ended) {
      _t?.cancel();
      Future<void>.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    widget.meet.removeListener(_on);
    super.dispose();
  }

  String get _status {
    final c = widget.call;
    if (c.state == 'connected' && c.connAt != null) {
      final s = (DateTime.now().millisecondsSinceEpoch - c.connAt!) ~/ 1000;
      return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
    }
    return _states[c.state] ?? c.state;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.call, m = widget.meet;
    final video = c.remote.where((x) => x.id.isNotEmpty).toList();
    final showVideo = c.kind == 'video' && video.isNotEmpty && c.state == 'connected';
    return Scaffold(
      key: const Key('meet-call'),
      backgroundColor: _graphite,
      body: SafeArea(
        child: Stack(children: [
          if (showVideo) Positioned.fill(child: m.kit.view(video.last, cover: true)),
          if (!showVideo)
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _avatar(c.peer.name, 112),
                const SizedBox(height: 16),
                Text(c.peer.name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(_status, key: const Key('meet-status'), style: const TextStyle(color: Color(0xFFA1A1AA))),
              ]),
            ),
          if (showVideo)
            Positioned(
              top: 12,
              left: 16,
              child: Text('${c.peer.name} · $_status', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, shadows: [Shadow(blurRadius: 6)])),
            ),
          if (c.cam != null && !c.camOff)
            Positioned(right: 16, top: 48, width: 110, height: 160, child: ClipRRect(borderRadius: BorderRadius.circular(14), child: m.kit.view(c.cam!, mirror: true, cover: true))),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _ctl(const Key('meet-mute'), c.muted ? Icons.mic_off : Icons.mic, c.muted, () => m.mute(c, !c.muted)),
              const SizedBox(width: 14),
              _ctl(const Key('meet-speaker'), c.speaker ? Icons.volume_up : Icons.hearing, c.speaker, () => m.speaker(c, !c.speaker)),
              if (c.kind == 'video') ...[const SizedBox(width: 14), _ctl(const Key('meet-cam'), c.camOff ? Icons.videocam_off : Icons.videocam, c.camOff, () => m.camera(c, c.camOff))],
              const SizedBox(width: 14),
              SizedBox(
                width: 64,
                height: 64,
                child: Material(color: _red, shape: const CircleBorder(), child: InkWell(key: const Key('meet-end'), customBorder: const CircleBorder(), onTap: () => m.hangup(c), child: const Icon(Icons.call_end, color: Colors.white, size: 30))),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _ctl(Key k, IconData i, bool on, VoidCallback f) => SizedBox(
        width: 52,
        height: 52,
        child: Material(color: on ? Colors.white : _card, shape: const CircleBorder(), child: InkWell(key: k, customBorder: const CircleBorder(), onTap: f, child: Icon(i, color: on ? Colors.black : Colors.white))),
      );
}
