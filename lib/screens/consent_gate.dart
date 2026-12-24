/* THE APP'S TERMS / LOCATION NOTICE on the screen (20-11-2026 – see lib/core/app_consent.dart). [ConsentGate] wraps the app at
 * Stage.ready: when the Portal still wants it and this phone has not shown this version, the notice is shown once with Allow / Decline.
 * On Allow it is recorded on the Portal; on Decline the app opens anyway (attendance is blocked until he allows). The same notice is
 * opened again from the attendance screen (before a punch, when consent is not in force) and from Me. The notice says, in plain words,
 * that location is used for attendance and for the live tracking of a vehicle with a driver, and is shared with the person's HR /
 * employer – the full policy is on the website, linked here. In the app, while he is on duty, nothing says "you are being tracked".
 * [aiConsent] is the one-time "may we send this to an AI service" asked before the first AI feature is used. */
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_consent.dart';
import '../core/iphone.dart';
import '../core/lang.dart' show Lang, tr;
import '../core/session.dart';
import '../ui/scope.dart';
import 'account_delete.dart' show AccountDeleteScreen;

/// The iPhone's own words (English, मराठी, हिंदी).
String _w(String en, String mr, String hi) => switch (Lang.i.code) { 'mr' => mr, 'hi' => hi, _ => en };

const _privacyUrl = 'https://sketchline.si/privacy-policy';
const _termsUrl = 'https://sketchline.si/terms-and-conditions';

Future<void> _open(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {/* no browser / offline: nothing to do */}
}

/// Shows the notice as its own screen (from the attendance screen or Me). Returns true only when he allowed.
Future<bool> showConsent(BuildContext context) async {
  final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => const _ConsentPage(),
  ));
  return ok == true;
}

/// Wraps the app at Stage.ready: the notice once on opening when it is wanted, then the app.
class ConsentGate extends StatefulWidget {
  const ConsentGate({super.key, required this.child});
  final Widget child;
  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends State<ConsentGate> {
  bool _show = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    if (!mounted) return;
    final s = SessionScope.read(context);
    if (await AppConsent.popupOnOpen(s) && mounted) setState(() => _show = true);
  }

  @override
  Widget build(BuildContext context) => _show
      ? _ConsentView(
          onDone: (allowed) async {
            final s = SessionScope.read(context);
            if (!allowed) await AppConsent.markSeen(s); // shown; do not nag on open again (attendance stays blocked until allowed)
            if (mounted) setState(() => _show = false);
          })
      : widget.child;
}

/// The notice as a pushed screen (its own Scaffold + a back as Decline).
class _ConsentPage extends StatelessWidget {
  const _ConsentPage();
  @override
  Widget build(BuildContext context) => _ConsentView(menu: true, onDone: (allowed) => Navigator.of(context).pop(allowed));
}

/// The notice itself. [onDone] is called with true when he allowed (already recorded on the Portal), false when he declined.
class _ConsentView extends StatefulWidget {
  const _ConsentView({required this.onDone, this.menu = false});

  /// opened from the menu / the attendance page (not the notice at the opening): "Delete my account…" is there
  final bool menu;
  final void Function(bool allowed) onDone;
  @override
  State<_ConsentView> createState() => _ConsentViewState();
}

class _ConsentViewState extends State<_ConsentView> {
  bool _busy = false;
  String _err = '';

  Future<void> _allow() async {
    setState(() {
      _busy = true;
      _err = '';
    });
    try {
      await AppConsent.accept(SessionScope.read(context));
      if (mounted) widget.onDone(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = tr('Could not save your choice – check your network and try again.');
        });
      }
    }
  }

  Widget _point(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: const Color(0xFF4C1D95)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.35, color: Color(0xFF26324A)))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // a back press is a Decline, handled below (so attendance stays blocked, not an accidental allow)
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) widget.onDone(false);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 28, 22, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: const Color(0xFFEDE8FF), borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.verified_user_rounded, color: Color(0xFF4C1D95), size: 28),
                  ),
                  const SizedBox(height: 16),
                  Text(tr('Before you start'),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0F1830))),
                  const SizedBox(height: 8),
                  // (24-12-2026) an iPhone: this is OUR notice, not the phone's permission – its buttons say so (App Review 5.1.1 iv)
                  Text(onIphone()
                          ? _w('Please read how this app uses your information. The phone asks for each permission itself, when it is needed.', 'हे app तुमची माहिती कशी वापरते ते वाचा. प्रत्येक परवानगी phone स्वतः, गरज असेल तेव्हा विचारतो.', 'यह app आपकी जानकारी कैसे इस्तेमाल करता है, पढ़ें। हर अनुमति phone खुद, ज़रूरत पर पूछता है।')
                          : tr('Please read how this app uses your information, and allow it to continue.'),
                      style: const TextStyle(fontSize: 14.5, height: 1.4, color: Color(0xFF59647E))),
                  const SizedBox(height: 22),
                  _point(Icons.location_on_rounded,
                      tr('Location for attendance: while you are on duty (after you mark IN, until you mark OUT), the app records your location and shares it with your HR / employer. This continues while the app is in the background.')),
                  _point(Icons.local_shipping_rounded,
                      tr('Live vehicle tracking: for drivers and operators, while a vehicle is with you the app shares its location, also in the background, until the vehicle is released.')),
                  _point(Icons.photo_camera_front_rounded,
                      tr('Camera and face: a photo is taken with each attendance entry, and where your site uses it, your face is checked to confirm it is you.')),
                  if (onIphone())
                    _point(
                        Icons.smart_toy_rounded,
                        _w(
                            'Helper (Lion, an AI helper): what you ask, say, or let Lion read – a paper or a photo – goes to the AI services of Anthropic and Google, only to give you the result. You are asked before the first time.',
                            'मदतनीस (Lion, AI helper): तुम्ही जे विचारता, बोलता किंवा Lion ला वाचायला देता – कागद किंवा photo – ते फक्त उत्तर देण्यासाठी Anthropic आणि Google च्या AI services कडे जाते. पहिल्या वेळी आधी विचारले जाते.',
                            'सहायक (Lion, AI helper): आप जो पूछते, बोलते या Lion को पढ़ने देते हैं – कागज़ या photo – वह सिर्फ़ जवाब देने के लिए Anthropic और Google की AI services को जाता है। पहली बार से पहले पूछा जाता है।'))
                  else
                  _point(Icons.smart_toy_rounded,
                      tr('Helper (Lion): when you use the assistant or ask it to read a document, what you send is passed to the Lion service only to produce the result.')),
                  const SizedBox(height: 4),
                  Wrap(spacing: 18, runSpacing: 6, children: [
                    GestureDetector(
                        onTap: () => _open(_privacyUrl),
                        child: Text(tr('Privacy Policy'),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF2563EB), decoration: TextDecoration.underline))),
                    GestureDetector(
                        onTap: () => _open(_termsUrl),
                        child: Text(tr('Terms & Conditions'),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF2563EB), decoration: TextDecoration.underline))),
                  ]),
                  // (24-12-2026) his account deleted on his word – asked in the app itself (App Review 5.1.1 v); on every phone
                  if (widget.menu) ...[
                    const SizedBox(height: 18),
                    GestureDetector(
                        key: const Key('acc-del'),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AccountDeleteScreen())),
                        child: Text(_w('Delete my account…', 'माझे account काढून टाका…', 'मेरा account हटाएँ…'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFFB91C1C)))),
                  ],
                  if (_err.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(_err, style: const TextStyle(fontSize: 13.5, color: Color(0xFFB91C1C))),
                  ],
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
              child: Column(children: [
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    key: const Key('consent-allow'),
                    onPressed: _busy ? null : _allow,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4C1D95),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: _busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                        : Text(onIphone() ? _w('I agree', 'मला मान्य आहे', 'मुझे मंज़ूर है') : tr('Allow'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  key: const Key('consent-decline'),
                  onPressed: _busy ? null : () => widget.onDone(false),
                  child: Text(onIphone() ? _w('Not now – attendance needs this', 'आत्ता नाही – हजेरीसाठी हे लागते', 'अभी नहीं – हाज़िरी के लिए यह चाहिए') : tr('Decline – I cannot mark attendance until I allow'),
                      style: const TextStyle(fontSize: 13.5, color: Color(0xFF59647E))),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// (24-12-2026) Before anything of his goes to an outside AI service on an IPHONE – his words, his voice, a paper, a photo: asked once,
/// the services named (App Review 5.1.2: "clearly disclose where personal data will be shared … and obtain explicit permission"). False:
/// he said not now – nothing is sent. Another phone: true at once (as before – there [aiConsent] asks before the assistant alone).
Future<bool> lionMay(BuildContext context) async {
  if (!onIphone()) return true;
  final Session s;
  try {
    s = SessionScope.read(context);
  } catch (_) {
    return true; // (no session here – nothing of a person to send)
  }
  return aiConsent(context, s);
}

/// What is said where a paper cannot go on without Lion.
String lionNoWords() => _w('Nothing was sent. Without Lion, give this paper to your HR office – they add it for you.', 'काहीही पाठवले नाही. Lion शिवाय हवे असेल तर हा कागद HR office ला द्या – ते जोडतील.',
    'कुछ नहीं भेजा गया। Lion के बिना यह कागज़ HR office को दें – वे जोड़ देंगे।');

/// One-time "may we send this to an AI service?" before the first AI feature is used. Returns true to go ahead.
Future<bool> aiConsent(BuildContext context, Session s) async {
  if (await AppConsent.aiOk(s)) return true;
  if (!context.mounted) return false;
  final ip = onIphone();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const Key('lion-consent'),
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(ip ? _w('Send this to Lion?', 'हे Lion ला पाठवायचे?', 'यह Lion को भेजें?') : tr('Use the helper (Lion)?')),
      content: ip
          ? Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  _w(
                      'Lion is an AI helper. What you ask, what you say, and the paper or photo you give Lion to read are sent to the AI services of Anthropic and Google, only to give you the result.\n\nYou can use the rest of the app without Lion.',
                      'Lion हा AI helper आहे. तुम्ही जे विचारता, जे बोलता आणि जो कागद किंवा photo Lion ला वाचायला देता, तो फक्त उत्तर देण्यासाठी Anthropic आणि Google च्या AI services कडे जातो.\n\nLion शिवाय बाकीचे app वापरता येते.',
                      'Lion एक AI helper है। आप जो पूछते हैं, जो बोलते हैं और जो कागज़ या photo Lion को पढ़ने देते हैं, वह सिर्फ़ जवाब देने के लिए Anthropic और Google की AI services को जाता है।\n\nLion के बिना बाकी app चलता है।'),
                  key: const Key('lion-consent-who'),
                  style: const TextStyle(fontSize: 14.5, height: 1.4)),
              const SizedBox(height: 10),
              GestureDetector(
                  onTap: () => _open(_privacyUrl),
                  child: Text(tr('Privacy Policy'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF2563EB), decoration: TextDecoration.underline))),
            ])
          : Text(tr('To help you, what you type or the document you choose is sent to the Lion service and is not used for anything else. You can use the rest of the app without it.'),
              style: const TextStyle(fontSize: 14.5, height: 1.4)),
      actions: [
        TextButton(key: const Key('lion-consent-no'), onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('Not now'))),
        FilledButton(key: const Key('lion-consent-yes'), onPressed: () => Navigator.of(ctx).pop(true), child: Text(ip ? _w('I agree', 'मला मान्य आहे', 'मुझे मंज़ूर है') : tr('Allow'))),
      ],
    ),
  );
  if (ok == true) {
    await AppConsent.aiAccept(s);
    return true;
  }
  return false;
}
